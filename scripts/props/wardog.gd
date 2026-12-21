@tool
class_name Wardog
extends Hexapod
## Wardog : robot quadrupède de reconnaissance et d'attaque (`WardogModel`),
## trois places dans le torse (pilote, tireur de la tourelle, passager).
##
## Reprend de l'`Hexapod` l'embarquement (clic droit), la marche au clic
## droit au sol (pieds plantés, pivot sur place, marche arrière), l'équipage
## enfermé et protégé, le radar (ici la tête de capteurs, qui balaie), le
## blindage et la patte touchée qui ralentit. Diffère par :
## - le trot, plus rapide (`DOG_SPEED`) et plus vif dans les virages ;
## - la tourelle en caisson sur le dos (mitrailleuse de 12,7 mm) ;
## - deux missiles antichar le long des flancs (`missiles`), tirés depuis le
##   menu de bord par le tireur ou le passager, robot à l'arrêt ; le gauche
##   part le premier, chacun disparaît de son rail ;
## - un gabarit plus étroit (1,9 m) : il passe où l'hexapode ne passe pas.

const DOG_SPEED := 4.2
const DOG_TURN := 1.4
const DOG_MISSILES := 2
const DOG_GUN_RANGE := 45.0
const DOG_GUN_DAMAGE := 45.0
const DOG_GUN_BURST := 6
const DOG_GUN_INTERVAL := 0.11
const DOG_GUN_PAUSE := 1.0
const DOG_GUN_SPREAD := 0.03
const DOG_GUN_NOISE := 55.0
## Montée et descente : derrière la croupe.
const DOG_EXIT := Vector3(0.0, 0.0, 3.2)


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	walk_speed = DOG_SPEED
	walk_turn = DOG_TURN
	missiles = DOG_MISSILES
	_gun.reach = DOG_GUN_RANGE
	_gun.damage = DOG_GUN_DAMAGE
	_gun.burst = DOG_GUN_BURST
	_gun.round_interval = DOG_GUN_INTERVAL
	_gun.burst_pause = DOG_GUN_PAUSE
	_gun.spread = DOG_GUN_SPREAD
	_gun.noise = DOG_GUN_NOISE
	_gun.turn_speed = 2.0
	_gun.tracer_color = Color(1.0, 0.75, 0.35)


func _dog() -> WardogModel:
	return model as WardogModel


func _new_model() -> HexapodModel:
	return WardogModel.new()


## Torse, missiles, cou et tête, tourelle, pattes.
func _add_collisions() -> void:
	var y := WardogModel.BODY_Y
	_add_box(AABB(Vector3(-0.65, y - 0.6, -2.05), Vector3(1.3, 1.05, 4.2)))
	_add_box(AABB(Vector3(-0.98, y + 0.12, -2.4), Vector3(1.96, 0.36, 3.15)))
	_add_box(AABB(Vector3(-0.32, y + 0.45, -3.1), Vector3(0.64, 0.85, 1.45)))
	_add_box(AABB(Vector3(-0.45, y + 0.6, -0.8), Vector3(0.9, 1.05, 1.1)))
	_add_leg_boxes(WardogModel.DOG_HIPS, y)


## Phares : le bandeau lumineux de la tête.
func _place_lamps() -> void:
	for i in _lamps.size():
		_lamps[i].position = Vector3(-0.1 + 0.2 * i, WardogModel.BODY_Y + 0.99, -3.1)


func _rear_exit() -> Vector3:
	return DOG_EXIT


func _seat_order() -> Array[int]:
	return [0, 2, 1] as Array[int]


func _vip_seat_order() -> Array[int]:
	return [2] as Array[int]


func _physics_process(delta: float) -> void:
	super(delta)
	if not Engine.is_editor_hint():
		_dog().show_missiles(missiles)


# --- Missiles ---------------------------------------------------------------------

## Comme le `Sabre` : un passager (pas le pilote), robot à l'arrêt.
func missile_problem(unit: Commando) -> String:
	if missiles <= 0:
		return "plus de missile"
	if seat_of(unit) < 0:
		return "pas à bord"
	if seat_of(unit) == DRIVER_SEAT:
		return "le pilote conduit"
	if is_wrecked:
		return "épave"
	if is_driving:
		return "à l'arrêt seulement"
	if _missile_gunner:
		return "visée en cours"
	return ""


## Nez du prochain missile : gauche, puis droit.
func _missile_tube() -> Vector3:
	var side := -1.0 if missiles >= 2 else 1.0
	return to_global(Vector3(side * WardogModel.MISSILE_X, WardogModel.BODY_Y + WardogModel.MISSILE_Y, WardogModel.MISSILE_NOSE - 0.2))


# --- Gabarit ----------------------------------------------------------------------

func footprint() -> AABB:
	return AABB(Vector3(-1.0, 0.15, -3.15), Vector3(2.0, 3.1, 5.45))


func half_extent() -> Vector2:
	return Vector2(1.0, 2.7)


func nav_radius() -> float:
	return 1.8


func vehicle_label() -> String:
	return "Wardog"

@tool
class_name Wardog
extends Hexapod
## Wardog : robot quadrupède géant de reconnaissance et d'attaque
## (`WardogModel`, torse de la taille du fuselage du Convertible), quatre
## places dans le torse (pilote, tireur de la tourelle, deux passagers).
##
## Reprend de l'`Hexapod` l'embarquement (clic droit), la marche au clic
## droit au sol (pieds plantés, pivot sur place, marche arrière), l'équipage
## enfermé et protégé, le radar (ici la tête de capteurs, qui balaie), le
## blindage et la patte touchée qui ralentit. Diffère par :
## - le trot, plus rapide (`DOG_SPEED`), mais il pivote lentement (`DOG_TURN`) ;
## - la course (`running`, ordre donné d'un double clic) : `RUN_SPEED`,
##   foulées plus rapides, pas qui s'entendent de plus loin (`RUN_NOISE`) ;
##   il reprend le pas à l'arrivée ;
## - la tourelle en caisson sur le dos (mitrailleuse de 12,7 mm) ;
## - deux missiles antichar le long des flancs (`missiles`), tirés depuis le
##   menu de bord par le tireur ou un passager, robot à l'arrêt ; le gauche
##   part le premier, chacun disparaît de son rail ;
## - son gabarit : 23 m de long, 9 m de large aux épaulières ; on passe à pied
##   sous son ventre (à plus de 6 m du sol), mais il lui faut de larges passages.

const DOG_SPEED := 8.0
const DOG_TURN := 0.5
const RUN_SPEED := 18.0
const RUN_NOISE := 40.0
const WALK_NOISE := 22.0
const DOG_MISSILES := 2
const DOG_GUN_RANGE := 45.0
const DOG_GUN_DAMAGE := 45.0
const DOG_GUN_BURST := 6
const DOG_GUN_INTERVAL := 0.11
const DOG_GUN_PAUSE := 1.0
const DOG_GUN_SPREAD := 0.03
const DOG_GUN_NOISE := 55.0
## Montée et descente : derrière la croupe (repère du véhicule).
const DOG_EXIT := Vector3(0.0, 0.0, 12.5)
## Agrandissement et allongement du modèle (`WardogModel`).
const S := WardogModel.SIZE
const K := WardogModel.STRETCH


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


## Il court jusqu'au bout de l'ordre en cours.
var running: bool = false


func _dog() -> WardogModel:
	return model as WardogModel


func _new_model() -> HexapodModel:
	return WardogModel.new()


## Torse, missiles, cou et tête, tourelle, pattes (mesures du modèle avant
## agrandissement).
func _add_collisions() -> void:
	var y := WardogModel.BODY_Y
	_add_model_box(AABB(Vector3(-0.55, y - 0.6, -1.97 * K), Vector3(1.1, 1.0, 3.93 * K)))
	_add_model_box(AABB(Vector3(-0.92, y + 0.12, -2.4 * K), Vector3(1.84, 0.36, 3.15 * K)))
	_add_model_box(AABB(Vector3(-0.36, y + 0.42, -1.94 * K - 0.45), Vector3(0.72, 0.75, 1.85)))
	_add_model_box(AABB(Vector3(-0.45, y + 0.6, -0.25 * K - 0.6), Vector3(0.9, 1.15, 1.2)))
	for i in WardogModel.DOG_HIPS.size():
		var hip := WardogModel.DOG_HIPS[i] + Vector3.UP * y
		var foot := WardogModel.DOG_FEET[i]
		var low := Vector3(minf(hip.x, foot.x), LEG_FLOOR / S, minf(hip.z, foot.z) - 0.25)
		var high := Vector3(maxf(hip.x, foot.x), hip.y, maxf(hip.z, foot.z) + 0.25)
		_add_model_box(AABB(low, high - low))


## Boîte donnée dans le repère du modèle, agrandie.
func _add_model_box(box: AABB) -> void:
	_add_box(AABB(box.position * S, box.size * S))


## Phares : le bandeau lumineux de la tête.
func _place_lamps() -> void:
	for i in _lamps.size():
		_lamps[i].position = Vector3(-0.1 + 0.2 * i, WardogModel.BODY_Y + 0.86, -1.94 * K - 0.46) * S


func _rear_exit() -> Vector3:
	return DOG_EXIT


func _seat_order() -> Array[int]:
	return [0, 2, 3, 1] as Array[int]


func _vip_seat_order() -> Array[int]:
	return [3, 2] as Array[int]


func _physics_process(delta: float) -> void:
	if not Engine.is_editor_hint():
		if not is_driving:
			running = false
		walk_speed = RUN_SPEED if running else DOG_SPEED
	super(delta)
	if not Engine.is_editor_hint():
		_dog().show_missiles(missiles)


func _step_noise() -> float:
	return RUN_NOISE if running else WALK_NOISE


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
	return to_global(Vector3(side * WardogModel.MISSILE_X, WardogModel.BODY_Y + WardogModel.MISSILE_Y, WardogModel.MISSILE_NOSE * K - 0.2) * S)


# --- Gabarit ----------------------------------------------------------------------

func footprint() -> AABB:
	return AABB(Vector3(-0.85 * S, 0.5, -12.6), Vector3(1.7 * S, 3.2 * S, 23.4))


func half_extent() -> Vector2:
	return Vector2(0.85 * S, 11.7)


func nav_radius() -> float:
	return 4.6


func vehicle_label() -> String:
	return "Wardog"

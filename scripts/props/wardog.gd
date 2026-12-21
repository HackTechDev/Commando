@tool
class_name Wardog
extends Hexapod
## Wardog : robot quadrupède géant de reconnaissance et d'attaque
## (`WardogModel`, torse de la taille du fuselage du Convertible), quatre
## places dans le torse (pilote, tireur de la tourelle, deux passagers).
##
## Montée à bord (clic droit) : il se baisse, ouvre les portes des flancs
## et déplie les rampes ; chacun monte par la rampe la plus proche
## (`boarding_point`, au pied), à pied (`CLIMB_SPEED`), puis il referme et
## se relève une fois tout le monde à bord. Pour descendre, de même : on
## sort par la rampe du côté de sa place. Il ne repart que rampes repliées.
##
## Reprend de l'`Hexapod` la marche au clic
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
##   sous son ventre (à plus de 6 m du sol, debout), mais il lui faut de larges
##   passages ; rampes dépliées, 13 m de chaque côté.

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
## Pied des rampes, de chaque côté (repère du véhicule, m).
const RAMP_FOOT := Vector3(13.0, 0.0, 0.0)
## Montée et descente des rampes (m/s) ; distance au pied d'où l'on monte.
const CLIMB_SPEED := 2.2
const RAMP_REACH := 1.8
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
## Sur les rampes : opérateur → {"side", "up", "at" (m parcourus), "from"}.
var _climbers: Dictionary = {}
## Collisions du torse, de la tête et de la tourelle, et leur hauteur debout :
## elles descendent avec lui.
var _hull_shapes: Array[CollisionShape3D] = []
var _hull_heights: Array[float] = []


func _dog() -> WardogModel:
	return model as WardogModel


func _new_model() -> HexapodModel:
	return WardogModel.new()


## Torse, missiles, cou et tête, tourelle, pattes (mesures du modèle avant
## agrandissement).
func _add_collisions() -> void:
	var y := WardogModel.BODY_Y
	var before := get_child_count()
	_add_model_box(AABB(Vector3(-0.55, y - 0.6, -1.97 * K), Vector3(1.1, 1.0, 3.93 * K)))
	_add_model_box(AABB(Vector3(-0.92, y + 0.12, -2.4 * K), Vector3(1.84, 0.36, 3.15 * K)))
	_add_model_box(AABB(Vector3(-0.36, y + 0.42, -1.94 * K - 0.45), Vector3(0.72, 0.75, 1.85)))
	_add_model_box(AABB(Vector3(-0.45, y + 0.6, -0.25 * K - 0.6), Vector3(0.9, 1.15, 1.2)))
	for index in range(before, get_child_count()):
		var shape := get_child(index) as CollisionShape3D
		if shape:
			_hull_shapes.append(shape)
			_hull_heights.append(shape.position.y)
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


# --- Montée et descente par les rampes --------------------------------------------

func _side_of(point: Vector3) -> float:
	return 1.0 if to_local(point).x >= 0.0 else -1.0


func _ramp_foot(side: float) -> Vector3:
	return _on_navmesh(to_global(Vector3(side * RAMP_FOOT.x, 0.0, RAMP_FOOT.z)))


## Au pied de la rampe la plus proche.
func boarding_point(from: Vector3) -> Vector3:
	return _ramp_foot(_side_of(from))


func _rear_exit() -> Vector3:
	return RAMP_FOOT


## Les arrivés au pied d'une rampe ouverte montent ; ils restent comptés
## dans `_boarders` jusqu'à leur place.
func _update_boarders() -> void:
	for unit: Commando in _boarders.keys():
		if not is_instance_valid(unit) or unit.is_dead:
			_boarders.erase(unit)
			continue
		if _climbers.has(unit):
			continue
		if unit.riding != null:
			_boarders.erase(unit)
			continue
		var foot := boarding_point(unit.global_position)
		if unit._agent.target_position.distance_to(foot) > 1.5 and not unit.is_walking():
			_boarders.erase(unit)
			continue
		if unit.global_position.distance_to(foot) <= RAMP_REACH and _dog().is_hatch_open():
			_start_climb(unit, _side_of(unit.global_position), true)


func _start_climb(unit: Commando, side: float, up: bool) -> void:
	unit.stop()
	unit.riding = self
	unit.posture = SoldierModel.Posture.STANDING
	_climbers[unit] = {"side": side, "up": up, "at": 0.0, "from": unit.global_position}


## Descend par la rampe du côté de sa place, une fois la rampe au sol.
func dismount(unit: Commando) -> bool:
	var index := seat_of(unit)
	if index < 0 or is_driving or _climbers.has(unit):
		return false
	seats[index] = null
	if index == GUNNER_SEAT:
		set_gun_firing(false)
	_start_climb(unit, -1.0 if WardogModel.DOG_SEATS[index].x < 0.0 else 1.0, false)
	unit.global_position = _seat_point(index)
	unit.visible = false
	return true


## Chemin d'un opérateur sur la rampe (monde), dans son sens de marche.
func _climb_path(climb: Dictionary) -> Array[Vector3]:
	var points := _dog().ramp_points(climb["side"])
	if climb["up"]:
		return [climb["from"], points[0], points[1], points[2]] as Array[Vector3]
	return [points[2], points[1], points[0], _ramp_foot(climb["side"])] as Array[Vector3]


func _update_climbers(delta: float) -> void:
	var open := _dog().is_hatch_open()
	for unit: Commando in _climbers.keys():
		var climb: Dictionary = _climbers[unit]
		if not is_instance_valid(unit) or unit.is_dead:
			if is_instance_valid(unit):
				unit.riding = null
				unit.visible = true
			_climbers.erase(unit)
			_boarders.erase(unit)
			continue
		unit.velocity = Vector3.ZERO
		var path := _climb_path(climb)
		# Descente : il attend à sa place que la rampe soit au sol.
		if not open:
			unit.global_position = path[0]
			continue
		unit.visible = true
		climb["at"] = float(climb["at"]) + CLIMB_SPEED * delta
		var left: float = climb["at"]
		var done := true
		for k in range(1, path.size()):
			var leg := path[k].distance_to(path[k - 1])
			if left <= leg:
				var direction := (path[k] - path[k - 1]).normalized()
				unit.global_position = path[k - 1] + direction * left
				if Vector2(direction.x, direction.z).length() > 0.01:
					unit.global_rotation = Vector3(0.0, atan2(-direction.x, -direction.z), 0.0)
				done = false
				break
			left -= leg
		if not done:
			continue
		_climbers.erase(unit)
		unit.riding = null
		if climb["up"] and seat(unit):
			continue
		_boarders.erase(unit)
		# Arrivé en bas (ou plus de place en haut) : debout au pied.
		unit.global_position = _ramp_foot(climb["side"])
		unit.visible = true
		unit.posture = SoldierModel.Posture.STANDING


## Ne repart que rampes repliées et relevé ; en attendant, il garde son
## équipage.
func _drive(delta: float) -> void:
	if not _climbers.is_empty() or not _dog().is_hatch_closed():
		_carry_crew()
		return
	super(delta)


func _seat_order() -> Array[int]:
	return [0, 2, 3, 1] as Array[int]


func _vip_seat_order() -> Array[int]:
	return [3, 2] as Array[int]


func _physics_process(delta: float) -> void:
	if not Engine.is_editor_hint():
		if not is_driving:
			running = false
		walk_speed = RUN_SPEED if running else DOG_SPEED
		_dog().hatch_goal = not _climbers.is_empty() or (not is_driving and not _boarders.is_empty())
	super(delta)
	if not Engine.is_editor_hint():
		_dog().show_missiles(missiles)
		_update_climbers(delta)
		# Les collisions du torse suivent sa hauteur.
		var drop := (_dog().body.position.y - WardogModel.BODY_Y) * S
		for index in _hull_shapes.size():
			_hull_shapes[index].position.y = _hull_heights[index] + drop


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

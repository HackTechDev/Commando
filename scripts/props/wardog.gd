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
## À bord, chacun est assis et visible à sa place dans la cabine du torse
## (`WardogModel._build_interior`) ; le corps seul (torse, bassin, portes)
## s'estompe (`ABOARD_FADE`) et laisse voir l'aménagement, ou redevient
## opaque (`toggle_aircraft_hull`, touche [O]). En vue subjective, l'opérateur
## choisi se lève et marche dans la cabine (`cabin_step`) ; il se rassied en
## quittant la vue.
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
## - il enjambe rochers, murs, murets et talus plus bas que son ventre
##   (`STEP_OVER`) : son chemin passe par-dessus (`nav_climb`), son gabarit
##   ne commence qu'au-dessus (`footprint`), ses pieds se posent sur les
##   rochers et le haut des murs, et sa hauteur suit celle de ses pieds ;
## - il saute par-dessus un obstacle trop haut pour l'enjamber mais plus bas
##   que `JUMP_MAX` (son chemin passe par-dessus) : arrivé devant, il
##   s'accroupit, bondit en arc pattes repliées et se reçoit en amortissant,
##   si l'endroit où il retombe est libre (`_leap`) ;
## - il se dresse sur ses pattes arrière (menu du pilote, `set_reared`), à
##   l'arrêt ; il retombe sur quatre pattes pour marcher ou embarquer ;
## - son gabarit : 23 m de long, 9 m de large aux épaulières ; on passe à pied
##   sous son ventre (à plus de 6 m du sol, debout), mais il lui faut de larges
##   passages ; rampes dépliées, 14,6 m de chaque côté.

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
## Obstacles enjambés (m) : plus bas que le ventre debout.
const STEP_OVER := 4.5
## Saut : obstacle le plus haut (m), regard devant le nez (m), marge de
## réception derrière l'obstacle, vitesse au sol en l'air (m/s), durées de
## l'appel et de la réception (s), hauteur libre sous le ventre pattes
## repliées (m), bruit de la réception.
const JUMP_MAX := 9.0
const JUMP_LOOK := 4.0
const JUMP_MARGIN := 13.0
const JUMP_SPEED := 16.0
const JUMP_SQUAT_TIME := 0.5
const JUMP_LAND_TIME := 0.6
const JUMP_CLEARANCE := 5.0
const JUMP_NOISE := 55.0
## Pieds : ce sur quoi ils se posent (sol et obstacles), portée de la
## recherche au-dessus et au-dessous de leur place (m).
const FOOT_MASK := 0b11
const FOOT_REACH_UP := 6.0
const FOOT_REACH_DOWN := 8.0
## Pied des rampes, de chaque côté (repère du véhicule, m).
const RAMP_FOOT := Vector3(14.6, 0.0, 0.0)
## Montée et descente des rampes (m/s) ; distance au pied d'où l'on monte.
const CLIMB_SPEED := 2.2
## Opacité retirée au corps quand il a un équipage.
const ABOARD_FADE := 0.82
## Marche dans la cabine (m/s) ; plancher praticable (repère du torse,
## x de part et d'autre de l'axe, z de l'avant à l'arrière).
const CABIN_WALK := 1.6
const CABIN_RUN := 3.0
const CABIN_HALF_X := 0.3
const CABIN_FRONT := -1.45
const CABIN_BACK := 0.7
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
	var legs := _dog()
	legs.ground_mask = FOOT_MASK
	legs.ground_up = FOOT_REACH_UP
	legs.ground_down = FOOT_REACH_DOWN
	legs.ground_exclude = body_rids()
	legs.step_margin = 0.8
	legs.foot_radius = 1.4
	legs.landing_tries = [1.5, 3.0, -1.5]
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
## Corps estompé sur son équipage (bascule : `toggle_hull`).
var hull_see_through: bool = true
var _fade_meshes: Array[MeshInstance3D] = []
var _fade_shown: float = -1.0
## Saut en cours : {from, to, apex, flight, time, goal}.
var _jump: Dictionary = {}
## Debout dans la cabine (vue subjective) : opérateur → position au
## plancher (repère du torse).
var _standing: Dictionary = {}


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


## Place libre que personne ne gagne déjà par la rampe.
func _free_climb_seat() -> int:
	for index in _seat_order():
		if seats[index] != null or vip_seats[index] != null:
			continue
		var taken := false
		for climb: Dictionary in _climbers.values():
			taken = taken or (climb["up"] and climb["seat"] == index)
		if not taken:
			return index
	return -1


func _start_climb(unit: Commando, side: float, up: bool, index: int = -1) -> void:
	unit.stop()
	unit.riding = self
	unit.add_collision_exception_with(self)
	if up:
		unit.posture = SoldierModel.Posture.STANDING
	_climbers[unit] = {"side": side, "up": up, "at": 0.0, "from": unit.global_position, "seat": _free_climb_seat() if up else index}


## Descend par la rampe du côté de sa place, une fois la rampe au sol.
func dismount(unit: Commando) -> bool:
	var index := seat_of(unit)
	if index < 0 or is_driving or _climbers.has(unit):
		return false
	seats[index] = null
	if index == GUNNER_SEAT:
		set_gun_firing(false)
	_start_climb(unit, -1.0 if WardogModel.DOG_SEATS[index].x < 0.0 else 1.0, false, index)
	return true


## Chemin d'un opérateur sur la rampe (monde), dans son sens de marche.
func _climb_path(climb: Dictionary) -> Array[Vector3]:
	var points := _dog().ramp_points(climb["side"])
	var seat_point: Vector3 = _seat_point(climb["seat"]) if climb["seat"] >= 0 else points[2]
	if climb["up"]:
		return [climb["from"], points[0], points[1], points[2], seat_point] as Array[Vector3]
	return [seat_point, points[2], points[1], points[0], _ramp_foot(climb["side"])] as Array[Vector3]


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
		# Descente : il attend assis à sa place que la rampe soit au sol.
		if not open:
			unit.global_position = path[0]
			continue
		if unit.seated:
			unit.seated = false
			unit.posture = SoldierModel.Posture.STANDING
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
		var index: int = climb["seat"]
		if climb["up"] and (seat(unit, index) if index >= 0 and seats[index] == null and vip_seats[index] == null else seat(unit)):
			continue
		unit.remove_collision_exception_with(self)
		_boarders.erase(unit)
		# Arrivé en bas (ou plus de place en haut) : debout au pied.
		unit.global_position = _ramp_foot(climb["side"])
		unit.visible = true
		unit.posture = SoldierModel.Posture.STANDING


## Assis à sa place, visible dans la cabine.
func _place(unit: Commando, index: int) -> void:
	unit.add_collision_exception_with(self)
	unit.posture = SoldierModel.Posture.CROUCHED
	unit.seated = true
	unit.visible = true
	_hold(unit, index)


func _place_vip(vip: Vip, index: int) -> void:
	vip.add_collision_exception_with(self)
	vip.posture = SoldierModel.Posture.CROUCHED
	vip.seated = true
	vip.visible = true
	_hold(vip, index)


func _hold(unit: Unit, index: int) -> void:
	unit.velocity = Vector3.ZERO
	if _standing.has(unit):
		unit.global_position = _dog().body.to_global(_standing[unit])
		return
	unit.global_position = _seat_point(index)
	unit.global_rotation = Vector3(0.0, global_rotation.y + WardogModel.DOG_SEAT_YAWS[index], 0.0)


## Vue subjective : `unit` se lève et fait un pas dans la cabine, dans
## `direction` (monde), sans quitter le plancher.
func cabin_step(unit: Commando, direction: Vector3, delta: float, run: bool) -> void:
	if seat_of(unit) < 0:
		return
	var body := _dog().body
	if not _standing.has(unit):
		var start := body.to_local(unit.global_position)
		_standing[unit] = Vector3(start.x, WardogModel.FLOOR_Y, start.z)
		unit.seated = false
		unit.posture = SoldierModel.Posture.STANDING
	var step := body.global_basis.orthonormalized().inverse() * direction.normalized() * (CABIN_RUN if run else CABIN_WALK) * delta / S
	var at: Vector3 = _standing[unit] + Vector3(step.x, 0.0, step.z)
	at.x = clampf(at.x, -CABIN_HALF_X, CABIN_HALF_X)
	at.z = clampf(at.z, CABIN_FRONT, CABIN_BACK)
	_standing[unit] = at
	unit.global_position = body.to_global(at)


## Hors de la vue subjective (ou descendu) : il se rassied à sa place.
func _update_standing() -> void:
	for unit: Commando in _standing.keys():
		var index := seat_of(unit) if is_instance_valid(unit) else -1
		var watched := OcclusionFader.first_person and unit in SelectionManager.selected
		if index >= 0 and watched and not unit.is_dead:
			continue
		_standing.erase(unit)
		if index >= 0 and not unit.is_dead:
			_place(unit, index)


## Estompe le corps (torse, bassin, portes) quand il a un équipage ; pattes,
## tête, tourelle et missiles restent opaques.
func _update_hull_fade() -> void:
	var fade := ABOARD_FADE if hull_see_through and not crew().is_empty() else 0.0
	if fade == _fade_shown:
		return
	_fade_shown = fade
	if _fade_meshes.is_empty():
		_fade_meshes = _dog().hull_meshes()
	for mesh in _fade_meshes:
		MeshFade.apply(mesh, fade)


## Robot opaque, ou à nouveau estompé (`toggle_aircraft_hull`). Vrai s'il a
## un équipage.
func toggle_hull() -> bool:
	if crew().is_empty() or is_wrecked:
		return false
	hull_see_through = not hull_see_through
	return true


## Bascule tous les Wardog occupés. Vrai si au moins un a changé.
static func toggle_hulls(tree: SceneTree) -> bool:
	var done := false
	for node in tree.get_nodes_in_group(GROUP):
		var dog := node as Wardog
		if dog and dog.toggle_hull():
			done = true
	return done


## L'équipage suit le torse, à l'arrêt comme en marche.
func _carry_crew() -> void:
	for index in seats.size():
		if seats[index] and is_instance_valid(seats[index]) and not seats[index].is_dead:
			_hold(seats[index], index)
		if vip_seats[index] and is_instance_valid(vip_seats[index]):
			_hold(vip_seats[index], index)


func dismount_vip(vip: Vip) -> bool:
	if not super(vip):
		return false
	vip.seated = false
	vip.remove_collision_exception_with(self)
	return true


## Ne repart que rampes repliées et relevé (assis : il se lève d'abord) ; en attendant, il garde son
## équipage.
func _drive(delta: float) -> void:
	if not _jump.is_empty():
		_update_jump(delta)
		return
	if not _climbers.is_empty() or not _dog().is_ready_to_walk():
		_carry_crew()
		return
	if _path_index < _path.size() and driver() and not driver().is_dead:
		var landing: Variant = _leap()
		if landing != null:
			_start_jump(landing)
			return
	super(delta)


# --- Dressé -----------------------------------------------------------------------

## Raison pour laquelle il ne peut pas se dresser (vide : c'est possible).
func rear_problem() -> String:
	if is_wrecked:
		return "épave"
	if is_driving:
		return "en route"
	if not _boarders.is_empty() or not _climbers.is_empty():
		return "embarquement en cours"
	return ""


func is_reared() -> bool:
	return _dog().rear_goal


## Se dresse sur ses pattes arrière, ou retombe sur quatre pattes.
func set_reared(value: bool) -> bool:
	if value and rear_problem() != "":
		return false
	_dog().rear_goal = value
	if value:
		Sfx.play_at(&"stomp", global_position, -2.0, 0.1)
	return true


# --- Saut -------------------------------------------------------------------------

## Point de réception si un obstacle à sauter est juste devant le nez (le
## chemin va droit devant), null sinon : trop bas (il l'enjambe), trop haut,
## ou réception encombrée.
func _leap() -> Variant:
	var forward := -global_basis.z
	var to_next := _path[_path_index] - global_position
	to_next.y = 0.0
	if to_next.length() > 0.5 and forward.angle_to(to_next.normalized()) > 0.35:
		return null
	var nose := global_position + forward * 12.0
	var width := half_extent().x * 1.6
	var low := _band_hit(nose, forward, JUMP_LOOK, width, STEP_OVER + 0.3, JUMP_MAX)
	if low < 0.0:
		return null
	# Plus haut que ce qu'il saute : il reste bloqué.
	if _band_hit(nose, forward, low + 1.0, width, JUMP_MAX, JUMP_MAX + 20.0) >= 0.0:
		return null
	# Face arrière de l'obstacle : on revient vers lui depuis loin derrière.
	var beyond := nose + forward * (low + 30.0)
	var back := _band_hit(beyond, -forward, 30.0, width, STEP_OVER + 0.3, JUMP_MAX)
	var thickness := 30.0 - back - low if back >= 0.0 else 1.0
	var landing := global_position + forward * (12.0 + low + thickness + JUMP_MARGIN)
	if _band_hit(landing - forward * 11.0, forward, 22.0, width, STEP_OVER + 0.3, JUMP_MAX + 6.0) >= 0.0:
		return null
	landing.y = _ground_height_at(landing + Vector3.UP * JUMP_MAX)
	return landing


## Distance (m) à laquelle une boîte de largeur `width`, entre `low` et
## `high` au-dessus du sol, touche un obstacle en avançant de `reach` depuis
## `start` dans `direction` ; -1 si rien.
func _band_hit(start: Vector3, direction: Vector3, reach: float, width: float, low: float, high: float) -> float:
	var box := BoxShape3D.new()
	box.size = Vector3(width, high - low, 0.5)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = 0b10
	query.exclude = body_rids()
	query.transform = Transform3D(global_basis.orthonormalized(), Vector3(start.x, global_position.y + (low + high) * 0.5, start.z))
	query.motion = direction * reach
	var space := get_world_3d().direct_space_state
	if not space.intersect_shape(query, 1).is_empty():
		return 0.0
	var fractions := space.cast_motion(query)
	if fractions.is_empty() or fractions[1] >= 1.0:
		return -1.0
	return fractions[1] * reach


func _start_jump(landing: Vector3) -> void:
	var flight := global_position.distance_to(landing) / JUMP_SPEED
	# Hauteur de l'arc : le ventre, pattes repliées, passe au-dessus de
	# l'obstacle avec de la marge.
	var apex := maxf(2.0, JUMP_MAX + 1.0 - JUMP_CLEARANCE)
	_jump = {"from": global_position, "to": landing, "apex": apex, "flight": flight, "time": 0.0}
	Sfx.play_at(&"stomp", global_position, 0.0, 0.1)


func _update_jump(delta: float) -> void:
	var dog := _dog()
	_jump["time"] = float(_jump["time"]) + delta
	var time: float = _jump["time"]
	var flight: float = _jump["flight"]
	if time < JUMP_SQUAT_TIME:
		# Appel : il se ramasse, nez un peu bas.
		var k := time / JUMP_SQUAT_TIME
		dog.jump_squat = 0.35 * k
		dog.jump_pitch = -0.06 * k
	elif time < JUMP_SQUAT_TIME + flight:
		var t := (time - JUMP_SQUAT_TIME) / flight
		var from: Vector3 = _jump["from"]
		var to: Vector3 = _jump["to"]
		var at := from.lerp(to, t)
		at.y += 4.0 * float(_jump["apex"]) * t * (1.0 - t)
		global_position = at
		dog.jump_squat = lerpf(0.35, 0.0, minf(1.0, t * 5.0))
		dog.jump_pitch = lerpf(0.22, -0.16, t)
		dog.airborne = minf(1.0, minf(t, 1.0 - t) * 6.0)
	elif time < JUMP_SQUAT_TIME + flight + JUMP_LAND_TIME:
		if dog.airborne > 0.0:
			dog.airborne = 0.0
			global_position = _jump["to"]
			Sfx.play_at(&"stomp", global_position, 4.0, 0.1)
			EventBus.noise_emitted.emit(global_position, JUMP_NOISE, &"distraction")
		# Réception : il amortit puis se redresse.
		var k := (time - JUMP_SQUAT_TIME - flight) / JUMP_LAND_TIME
		dog.jump_squat = 0.4 * sin(k * PI)
		dog.jump_pitch = lerpf(-0.16, 0.0, k)
	else:
		dog.jump_squat = 0.0
		dog.jump_pitch = 0.0
		_jump = {}
		# Le chemin reprend de là où il s'est reçu.
		if is_driving and not _path.is_empty() and _set_path(_path[_path.size() - 1]) != "":
			stop_driving()
	_carry_crew()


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
		_dog().wants_walk = is_driving
		_dog().bounding = running and is_driving
		if is_driving or _dog().hatch_goal:
			_dog().rear_goal = false
		# Arrêté en plein saut : il finit son bond.
		if not _jump.is_empty() and not is_driving:
			_update_jump(delta)
	super(delta)
	if not Engine.is_editor_hint():
		_dog().show_missiles(missiles)
		_update_climbers(delta)
		_update_standing()
		_carry_crew()
		_update_hull_fade()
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

## Au-dessus de ce qu'il enjambe.
func footprint() -> AABB:
	return AABB(Vector3(-0.85 * S, STEP_OVER + 0.3, -12.6), Vector3(1.7 * S, 3.2 * S - STEP_OVER, 23.4))


## Marche que son chemin franchit (m).
func nav_climb() -> float:
	return STEP_OVER


## Obstacles que son chemin traverse (m) : il les enjambe ou les saute.
func nav_obstacle_height() -> float:
	return JUMP_MAX


## Hauteur de ses pieds (moyenne) : il passe au-dessus d'un muret sans y
## monter, et monte sur un talus quand ses pieds y sont.
func _ground_height() -> float:
	var feet := _dog()._feet
	if feet.is_empty():
		return super()
	var height := 0.0
	for foot in feet:
		height += foot.y
	return height / feet.size()


func half_extent() -> Vector2:
	return Vector2(0.85 * S, 11.7)


func nav_radius() -> float:
	return 4.6


func vehicle_label() -> String:
	return "Wardog"

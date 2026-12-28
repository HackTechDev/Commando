@tool
class_name PatrolBoat
extends Sabre
## Vedette de patrouille (`PatrolBoatModel`), amarrée à un quai : cible de
## sabotage, et bateau que l'équipe peut prendre. À poser dans l'eau
## profonde (`Water`), l'origine à la flottaison, bâbord (-X) contre le
## quai, dont l'arête est à `PatrolBoatModel.QUAY` m de l'axe.
##
## Reprend du `Sabre` l'embarquement (clic droit), le menu de bord, la
## conduite par clic droit avec points de passage, l'arme servie en tir à
## volonté ou désigné, les phares et la sauvegarde. Diffère par :
## - les places : la barre et un siège dans la timonerie (dont le toit
##   s'efface quand on y est), le canon de 20 mm à l'avant, trois sur la
##   plage arrière ;
## - on monte par la passerelle, à bâbord arrière ; au large, depuis l'eau,
##   au même endroit (à la nage) ; on redescend là ;
## - la navigation : en eau profonde seulement, droit vers le point visé ou
##   en contournant la terre (`CraftRoute`). Amarrée, elle déborde d'abord du quai (`CAST_OFF`), amarres
##   larguées ; elle vire lentement (`BOAT_TURN`) ;
## - l'accostage : un clic sur un quai (ou dans l'eau tout contre) lui
##   trouve une place bâbord à quai (`_find_berth`) ; elle s'y range en
##   arrivant par l'arrière, dans l'axe du quai, puis s'amarre ;
## - les dégâts : ni pneus ni moteur à toucher ; les balles l'entament à
##   peine (`BULLET_SHARE`), une charge contre la coque l'envoie par le fond
##   (`blast`). Coulée, elle prend de la gîte, s'enfonce, et l'objectif
##   `objective_id` est rempli.
## Ni plateau, ni missile, ni 7,62, ni transport aérien, ni VIP.
##
## Équipage de départ (`start_crew`) : ces opérateurs sont à bord au début
## de la partie, le premier à la barre ; la vedette est alors au large.
##
## Sa coque arrête les nageurs. Volée, elle remplit aussi son objectif en
## emmenant l'équipe dans la zone d'exfiltration (`SwimExit`).

const BOAT_SPEED := 7.0
## Recherche de route : rayon de la vedette (m), pas de la grille (m), points
## sondés autour d'elle (tous en eau profonde).
const ROUTE_RADIUS := 3.5
const ROUTE_STEP := 4.0
const ROUTE_PROBES: Array[Vector3] = [Vector3.ZERO, Vector3(4, 0, 0), Vector3(-4, 0, 0), Vector3(0, 0, 4), Vector3(0, 0, -4)]
const BOAT_TURN := 0.55
const BOAT_STRUCTURE := 1500.0
## Part des dégâts d'une balle qui entame la coque.
const BULLET_SHARE := 0.05
## Part du rayon d'une explosion qui coule la vedette (distance à la coque).
const BLAST_SHARE := 0.8
## Distance (m) dont elle s'écarte du quai avant de faire route, vitesse.
const CAST_OFF := 4.0
const CAST_OFF_SPEED := 1.2
## Coulée : gîte (rad), enfoncement (m).
const SINK_LIST := Vector3(0.07, 0.0, 0.3)
const SINK_DEPTH := 0.9
const HALF := Vector2(1.8, 7.0)
## Places (repère du véhicule) : barre, canon, siège de la timonerie, plage
## arrière (panneau des machines, bâbord, tribord).
const HELM_SEAT := 0
const HOUSE_SEAT := 2
const BOAT_SEAT_ORDER: Array[int] = [0, 2, 3, 4, 5, 1]
## Pied de la passerelle (sur le quai), par où l'on monte et descend.
const GANGWAY := Vector3(-3.4, 0.0, 4.25)
## Accostage : distance (m) où l'on cherche le bord du quai autour du point
## visé, et longueur (m) de la dernière ligne droite le long du quai.
const BERTH_SEARCH := 8.0
const BERTH_RUN := 14.0
## Canon de 20 mm : portée, dégâts, rafale.
const CANNON_RANGE := 60.0
const CANNON_DAMAGE := 90.0
const CANNON_BURST := 4
## Demi-champ de tir du canon (rad, de part et d'autre de l'avant).
const CANNON_ARC := 2.2

## Objectif rempli quand elle est coulée (ou volée, `SwimExit`).
@export var objective_id: StringName = &""
## Numéro de coque.
@export var hull_number: String = "P 21"
## Opérateurs à bord au début de la partie (le premier à la barre).
@export var start_crew: Array[NodePath] = []

## Reste à s'écarter du quai (m).
var _cast_off_left: float = 0.0
## Place à quai visée (`_berthing`) : elle s'y range à l'arrivée.
var _berth: Transform3D
var _berthing: bool = false


func _ready() -> void:
	var boat := PatrolBoatModel.new()
	boat.name = "Model"
	boat.hull_number = hull_number
	model = boat
	add_child(model)
	if Engine.is_editor_hint():
		return
	seats.resize(6)
	vip_seats.resize(6)
	missiles = 0
	structure = BOAT_STRUCTURE
	collision_layer = LAYER_OCCLUDERS
	collision_mask = 0
	# Coque, roufle, timonerie.
	_add_box(AABB(Vector3(-1.7, -0.3, -5.2), Vector3(3.4, 1.5, 12.2)))
	_add_box(AABB(Vector3(-0.9, -0.3, -6.9), Vector3(1.8, 1.9, 1.7)))
	_add_box(AABB(Vector3(-1.15, 1.2, -1.3), Vector3(2.3, 0.75, 4.7)))
	_add_box(AABB(Vector3(-1.0, 1.95, -0.75), Vector3(2.0, 1.1, 3.2)))
	_gun = MountedGun.new(self, model.gun_pivot, PatrolBoatModel.MUZZLE)
	_gun.reach = CANNON_RANGE
	_gun.damage = CANNON_DAMAGE
	_gun.burst = CANNON_BURST
	_gun.round_interval = 0.16
	_gun.burst_pause = 1.2
	_gun.spread = GUN_SPREAD
	_gun.noise = GUN_NOISE + 10.0
	_gun.excluded = body_rids
	_gun.covers = _cannon_covers
	_watch_night()
	_build_headlights()
	if not start_crew.is_empty() and not QuickSave.is_resuming():
		_board_start_crew.call_deferred()
	# Au large : ni amarres ni passerelle.
	_sync_moorings.call_deferred()


func _sync_moorings() -> void:
	if is_inside_tree():
		_boat_model().moored = is_moored()


func _board_start_crew() -> void:
	for i in start_crew.size():
		var unit := get_node_or_null(start_crew[i]) as Commando
		if unit and not unit.is_dead:
			seat(unit, HELM_SEAT if i == 0 else -1)


func _boat_model() -> PatrolBoatModel:
	return model as PatrolBoatModel


## Le canon ne tire pas à travers la timonerie.
func _cannon_covers(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(Vector2(local.x, local.z).angle_to(Vector2(0, -1))) <= CANNON_ARC


# --- Places ---------------------------------------------------------------------

func _seat_order() -> Array[int]:
	return BOAT_SEAT_ORDER


func _vip_seat_order() -> Array[int]:
	return []


## Places dans le repère du véhicule.
static func seat_local(index: int) -> Vector3:
	match index:
		HELM_SEAT:
			return Vector3(0.3, PatrolBoatModel.HOUSE_FLOOR, 0.3)
		GUNNER_SEAT:
			return Vector3(0.0, PatrolBoatModel.deck_height(2.7), -2.65)
		HOUSE_SEAT:
			return Vector3(-0.35, PatrolBoatModel.HOUSE_FLOOR, 1.55)
		3:
			return Vector3(0.0, PatrolBoatModel.deck_height(-4.75) + 0.14, 4.75)
		4:
			return Vector3(-0.6, PatrolBoatModel.deck_height(-6.4), 6.4)
	return Vector3(0.6, PatrolBoatModel.deck_height(-6.4), 6.4)


func _seat_point(index: int) -> Vector3:
	return to_global(seat_local(index))


## Debout à la barre et au canon, un genou à terre ailleurs. La coque ne le
## repousse pas (exception de collision, levée à la descente).
func _place(unit: Commando, index: int) -> void:
	unit.add_collision_exception_with(self)
	unit.velocity = Vector3.ZERO
	unit.global_position = _seat_point(index)
	unit.global_rotation = Vector3(0.0, global_rotation.y, 0.0)
	var standing := index == HELM_SEAT or index == GUNNER_SEAT
	unit.posture = SoldierModel.Posture.STANDING if standing else SoldierModel.Posture.CROUCHED
	_show_house()


func _carry_crew() -> void:
	for index in seats.size():
		var unit := seats[index]
		if unit:
			unit.global_position = _seat_point(index)
			unit.global_rotation = Vector3(0.0, global_rotation.y, 0.0)
			unit.velocity = Vector3.ZERO


## Toit de la timonerie effacé tant qu'il y a quelqu'un dedans.
func _show_house() -> void:
	_boat_model().open = seats[HELM_SEAT] != null or seats[HOUSE_SEAT] != null


## On monte par la passerelle ; au large, au même endroit, depuis l'eau.
func boarding_point(_from: Vector3) -> Vector3:
	return _on_navmesh(to_global(GANGWAY))


## Personne ne monte sur une épave.
func request_board(unit: Commando, run: bool) -> bool:
	return not is_wrecked and super(unit, run)


func seat(unit: Commando, index: int = -1) -> bool:
	return not is_wrecked and super(unit, index)


func dismount(unit: Commando) -> bool:
	var index := seat_of(unit)
	if index < 0 or is_driving:
		return false
	release(unit)
	unit.global_position = _on_navmesh(to_global(GANGWAY + Vector3(0.0, 0.0, (index - 2.5) * 0.5)))
	unit.velocity = Vector3.ZERO
	return true


## Libère la place de `unit` sans le poser nulle part (exfiltration).
func release(unit: Commando) -> void:
	var index := seat_of(unit)
	if index < 0:
		return
	seats[index] = null
	if index == GUNNER_SEAT:
		set_gun_firing(false)
	unit.riding = null
	unit.process_mode = Node.PROCESS_MODE_INHERIT
	unit.remove_collision_exception_with(self)
	_show_house()


func _physics_process(delta: float) -> void:
	super(delta)
	if not Engine.is_editor_hint():
		# La coque ne porte pas l'équipage (exception de collision) : on le
		# tient à sa place, à l'arrêt aussi.
		_carry_crew()
		_show_house()


# --- Navigation -----------------------------------------------------------------

func _top_speed() -> float:
	return BOAT_SPEED * SeaWeather.speed_factor(get_tree())


func _turn_rate() -> float:
	return BOAT_TURN


func footprint() -> AABB:
	return AABB(Vector3(-HALF.x, 0.2, -HALF.y), Vector3(HALF.x * 2.0, 2.8, HALF.y * 2.0))


func nav_radius() -> float:
	return 2.0


func half_extent() -> Vector2:
	return HALF


func vehicle_label() -> String:
	return "Vedette"


func _headlight_mounts() -> Array[Vector3]:
	return [Vector3(-0.5, 1.75, -6.3), Vector3(0.5, 1.75, -6.3)]


## Vrai si `point` est en eau profonde.
func _deep(point: Vector3) -> bool:
	var water := Water.at(get_tree(), point)
	# Un haut-fond (`Reef`) : pas assez d'eau sous la quille ; un ouvrage
	# posé sur l'eau (piste flottante, navire) : on ne passe pas dessous.
	return water != null and water.is_deep() and Reef.at(get_tree(), point) == null and not Water.under_blocker(get_tree(), point)


## Vrai si la vedette placée en `frame` flotte : milieu, étrave et poupe en
## eau profonde.
func _afloat(frame: Transform3D) -> bool:
	for z: float in [-HALF.y, 0.0, HALF.y - 1.0]:
		if not _deep(frame * Vector3(0.0, 0.0, z)):
			return false
	return true


## Vrai tant qu'elle est le long d'un quai (terre à bâbord).
func is_moored() -> bool:
	return not _deep(to_global(Vector3(-HALF.x - 1.5, 0.0, 0.0)))


## Route jusqu'à `target` ; sur un quai, ou si l'eau visée est trop près
## de la terre pour y mener, jusqu'à une place à quai.
func _set_path(target: Vector3) -> String:
	target.y = global_position.y
	_berthing = false
	if _deep(target):
		var problem := _route_to(target)
		if problem == "":
			return ""
		var near: Variant = _find_berth(target)
		return problem if near == null else _set_berth_path(near)
	var berth: Variant = _find_berth(target)
	if berth == null:
		return "la vedette ne navigue qu'en eau profonde"
	return _set_berth_path(berth)


## Route droite jusqu'à `target`, en eau profonde d'un bout à l'autre (à
## partir du point où elle aura débordé du quai).
func _route_to(target: Vector3) -> String:
	var cast_off := CAST_OFF if is_moored() else 0.0
	var from := global_position + global_basis.x * cast_off
	if cast_off > 0.0 and not _afloat(Transform3D(global_basis, from)):
		return "pas la place de déborder du quai"
	# Droit au but, ou en contournant la terre et les obstacles.
	var exclude := body_rids()
	var free := func(point: Vector3) -> bool:
		for offset: Vector3 in ROUTE_PROBES:
			if not _deep(point + offset):
				return false
		return CraftRoute.disc_clear(self, point, ROUTE_RADIUS, 0.3, 4.0, exclude)
	var route := CraftRoute.find(from, target, ROUTE_STEP, free)
	if route.size() < 2:
		return "la terre barre la route"
	_cast_off_left = cast_off
	route[0] = global_position
	_path = route
	_path_index = 1
	_blocked_left = BLOCK_GIVE_UP
	_stuck_left = STUCK_GIVE_UP
	_reverse_left = 0.0
	_maneuvers = 0
	return ""


func _begin_driving() -> void:
	super()
	# Amarres larguées, passerelle rentrée.
	_boat_model().moored = false


## Arrivée à sa place à quai : elle s'y range et s'amarre.
func stop_driving() -> void:
	var arrived := is_driving and _berthing and global_position.distance_to(_berth.origin) < 4.0
	_berthing = false
	super()
	if arrived:
		global_transform = Transform3D(_berth.basis, Vector3(_berth.origin.x, global_position.y, _berth.origin.z))
		_boat_model().moored = true
		_carry_crew()


# --- Accostage ------------------------------------------------------------------

## Point le plus proche de `from` (16 directions, pas de 0,5 m, jusqu'à
## `reach` m) en eau profonde si `deep`, hors de l'eau sinon ; null si aucun.
func _nearest(from: Vector3, deep: bool, reach: float) -> Variant:
	var distance := 0.5
	while distance <= reach:
		for k in 16:
			var angle := TAU * k / 16.0
			var point := from + Vector3(cos(angle), 0.0, sin(angle)) * distance
			if _deep(point) == deep:
				return point
		distance += 0.5
	return null


## Bord du quai : premier point en eau profonde de `from` vers `normal`.
func _edge(from: Vector3, normal: Vector3) -> Variant:
	var distance := 0.0
	while distance <= BERTH_SEARCH:
		var point := from + normal * distance
		if _deep(point):
			return point
		distance += 0.25
	return null


## Place à quai près de `target` (sur le quai, ou dans l'eau tout contre) :
## bâbord contre le bord, l'axe à `PatrolBoatModel.QUAY` m, à flot et
## dégagée ; null si aucune.
func _find_berth(target: Vector3) -> Variant:
	var land := target
	if _deep(target):
		var shore: Variant = _nearest(target, false, 4.0)
		if shore == null:
			return null
		land = shore
	var water: Variant = _nearest(land, true, BERTH_SEARCH)
	if water == null:
		return null
	var normal := ((water as Vector3) - land) * Vector3(1, 0, 1)
	normal = normal.normalized()
	# Direction du bord : deux points du bord de part et d'autre.
	var side := Vector3.UP.cross(normal)
	var a: Variant = _edge(land - side * 3.0 - normal * 2.0, normal)
	var b: Variant = _edge(land + side * 3.0 - normal * 2.0, normal)
	if a != null and b != null and (a as Vector3).distance_to(b as Vector3) > 1.0:
		var along := ((b as Vector3) - (a as Vector3)).normalized()
		var refined := Vector3(along.z, 0.0, -along.x)
		normal = refined if refined.dot(normal) > 0.0 else -refined
	var edge: Variant = _edge(land - normal * 2.0, normal)
	if edge == null:
		return null
	var origin := (edge as Vector3) + normal * PatrolBoatModel.QUAY
	origin.y = global_position.y
	var berth := Transform3D(Basis(normal, Vector3.UP, normal.cross(Vector3.UP)), origin)
	if not _afloat(berth) or VehicleClearance.hits(self, berth, footprint(), body_rids()):
		return null
	return berth


## Chemin d'accostage : route jusqu'au large de la place, dans l'axe du quai,
## puis ligne droite jusqu'à elle.
func _set_berth_path(berth: Transform3D) -> String:
	var back := berth.basis.z
	var lineup := berth.origin + back * BERTH_RUN
	var offing := berth.origin + back * (BERTH_RUN * 2.0) + berth.basis.x * 2.0
	var steps := 12
	for k in steps + 1:
		var frame := Transform3D(berth.basis, berth.origin.lerp(lineup, float(k) / steps))
		if not _afloat(frame) or VehicleClearance.hits(self, frame, footprint(), body_rids()):
			return "pas la place d'accoster"
	if global_position.distance_to(lineup) > BERTH_RUN:
		var problem := _route_to(offing)
		if problem != "":
			return problem
		_path.append(lineup)
	else:
		_cast_off_left = CAST_OFF if is_moored() else 0.0
		_path = PackedVector3Array([global_position, lineup])
		_path_index = 1
		_blocked_left = BLOCK_GIVE_UP
		_stuck_left = STUCK_GIVE_UP
		_reverse_left = 0.0
		_maneuvers = 0
	_path.append(berth.origin - back * (WAYPOINT_REACH + 1.0))
	_berth = berth
	_berthing = true
	return ""


## Un pas de navigation : elle déborde du quai, puis vire vers le point et
## avance ; elle ne quitte pas l'eau profonde et ne passe pas à travers un
## obstacle.
func _drive(delta: float) -> void:
	if driver() == null or driver().is_dead:
		stop_driving()
		return
	_noise_left -= delta
	if _noise_left <= 0.0:
		_noise_left = NOISE_INTERVAL
		EventBus.noise_emitted.emit(global_position, ENGINE_NOISE, &"distraction")
	if _path_index >= _path.size():
		stop_driving()
		return
	var frame := global_transform
	if _cast_off_left > 0.0:
		var slide := minf(CAST_OFF_SPEED * delta, _cast_off_left)
		_cast_off_left -= slide
		frame.origin += global_basis.x * slide
	else:
		var to_next := _path[_path_index] - global_position
		to_next.y = 0.0
		if to_next.length() <= WAYPOINT_REACH + 1.0:
			_path_index += 1
			if _path_index >= _path.size() and not _next_waypoint():
				stop_driving()
			return
		var turn := (-global_basis.z).signed_angle_to(to_next.normalized(), Vector3.UP)
		var sharpness := clampf(absf(turn) / 1.2, 0.0, 1.0)
		var speed := _top_speed() * lerpf(1.0, 0.35, sharpness)
		if _night and not headlights:
			speed *= NIGHT_DARK_SHARE
		if waypoints.is_empty() and _path_index == _path.size() - 1:
			speed = minf(speed, maxf(to_next.length() * 0.8, 1.2))
		frame = frame.rotated_local(Vector3.UP, clampf(turn, -_turn_rate() * delta, _turn_rate() * delta))
		frame.origin += -frame.basis.z * speed * delta
	if not _afloat(frame) or VehicleClearance.hits(self, frame, footprint(), body_rids()):
		_stuck_left -= delta
		if _stuck_left <= 0.0:
			driver().flash_message("Passage bloqué")
			stop_driving()
		_carry_crew()
		return
	_stuck_left = STUCK_GIVE_UP
	global_transform = frame
	_carry_crew()


# --- Dégâts ---------------------------------------------------------------------

func max_structure() -> float:
	return BOAT_STRUCTURE


## Les balles entament à peine la coque.
func take_shot(damage: float, _at: Vector3, _from: Vector3) -> void:
	if is_wrecked:
		return
	_damage(damage * BULLET_SHARE)


func shields_rider(damage: float, from: Vector3) -> bool:
	if is_wrecked or GameRng.of(self).randf() >= RIDER_COVER:
		return false
	take_shot(damage, global_position, from)
	return true


## Distance (m, à plat) de `point` à la coque.
func hull_distance(point: Vector3) -> float:
	var local := to_local(point)
	return Vector2(maxf(absf(local.x) - HALF.x, 0.0), maxf(absf(local.z) - HALF.y, 0.0)).length()


## Une explosion contre la coque la coule ; plus loin, elle l'abîme.
func blast(at: Vector3, radius: float) -> void:
	if is_wrecked:
		return
	var distance := hull_distance(at)
	if distance <= radius * BLAST_SHARE:
		_damage(structure)
	elif distance < radius * 2.0:
		_damage(BOAT_STRUCTURE * 0.25 * (1.0 - distance / (radius * 2.0)))


## Coulée : l'équipage est jeté à l'eau, les munitions sautent, l'objectif
## est rempli.
func _wreck() -> void:
	if is_wrecked:
		return
	super()
	_show_house()
	if objective_id != &"":
		EventBus.objective_completed.emit(objective_id)


## Noircie, elle prend de la gîte et s'enfonce.
func _set_wreck_look() -> void:
	var boat := _boat_model()
	boat.wrecked = true
	boat.moored = false
	boat.transform = Transform3D(Basis.from_euler(SINK_LIST), Vector3.DOWN * SINK_DEPTH)


func repair_problem() -> String:
	return "rien à réparer à flot"


func cover_points(_count: int) -> Array[Vector3]:
	return []


func cover_problem() -> String:
	return "pas d'abri derrière une vedette"


# --- Ce que la vedette ne fait pas ----------------------------------------------

func supply_place() -> String:
	return "à la passerelle"


func supply_point() -> Vector3:
	return boarding_point(global_position)


func has_bed() -> bool:
	return false


func side_gun_of(_unit: Commando) -> int:
	return -1


func missile_problem(_unit: Commando) -> String:
	return "pas de missile"


func bed_problem(_unit: Commando) -> String:
	return "pas de plateau"


func unload_problem() -> String:
	return "pas de plateau"


func load_problem(_aircraft: Tiltrotor) -> String:
	return "une vedette ne monte pas dans une soute"


func idle_problem() -> String:
	return "pas de ralenti à quai"


func _make_engine_sound() -> EngineSound:
	return EngineSound.new(self, &"diesel", Vector3(0.0, 1.0, 4.5), BOAT_SPEED, 80.0).tune(-8.0, 1.0, 0.8, 1.1)


# --- Sauvegarde -----------------------------------------------------------------

func save_state() -> Dictionary:
	var data := super()
	data["moored"] = _boat_model().moored
	return data


func load_state(data: Dictionary) -> void:
	super(data)
	_boat_model().moored = data.get("moored", true) and not is_wrecked
	_show_house()

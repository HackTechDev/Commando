@tool
class_name CommandCenter
extends Node3D
## Centre de commandement mobile (images de référence :
## `CommandoAsset/vehicles/commandcenter`) : deux porteurs blindés 8 × 8
## côte à côte, en tête, et une longue remorque sur vérins. Décor fixe,
## construit en code, en deux versions :
## - **replié** (`deployed` faux) : le module de commandement, à section
##   hexagonale, perché sur des colonnes au-dessus du plateau de la
##   remorque, avec ses deux gros caissons d'extrémité (celui de l'avant
##   au-dessus des cabines), sa tour de contrôle et ses antennes. Deux
##   escaliers mènent au plateau, couvert par le module ; un troisième, sur
##   le plateau, mène à la coursive du flanc, devant les portes éclairées ;
## - **déployé** (`deployed` vrai) : les flancs rabattus forment un grand
##   pont de 34 × 20 m sur vérins, bordé de garde-corps jaunes et de jupes,
##   où l'on monte par quatre escaliers. Sur le pont, la salle des
##   opérations (un `Tower` d'un étage : portes, fenêtres, escalier
##   intérieur, coupe) porte un toit-terrasse avec la tourelle de défense
##   rapprochée, la tour de contrôle et un mât d'antennes. On peut se glisser
##   sous le pont (2,1 m de haut) par les bouts et entre les jupes.
##
## En mission, il change d'état (`set_deployed_live`) : les flancs se
## rabattent ou se relèvent avec leurs vérins en `TRANSFORM_TIME` s, puis
## le véhicule est reconstruit dans l'autre version et la navigation
## recalculée. Il faut un opérateur au poste de manœuvre (`POST`, pupitre à
## l'avant du plateau), personne d'autre à bord ni sous les flancs. Replié,
## il roule (`roll`) le long de `route` (un `Path3D`) : vérins relevés,
## escaliers du sol remontés, à `ROLL_SPEED` m/s, phares allumés la nuit ;
## il emporte ceux qui sont à bord et s'arrête devant qui lui barre la
## route. Au bout (ou sur `halt`), il repose ses vérins. `trigger` (zone de
## déclenchement) et `flee_on_alarm` (alerte générale) le replient et le
## font partir. Le joueur le commande au clic milieu sur le véhicule.
##
## Lumières (`Lamps`) : projecteurs du pont et lampes des portes sont de
## vraies lampes (`StreetLamp`) : allumées la nuit, elles font voir comme
## de jour, se brisent d'une balle, se coupent (`set_lights`, ou groupe
## électrogène dont `lights` désigne `Lamps`).
##
## Repère : centré sur le milieu du véhicule, au sol ; porteurs vers -X.
## Plateau, pont, coursive et escaliers sont des sols (couches 1 et 2 : la
## navigation les suit, ils arrêtent la vue) ; le reste arrête le passage, la
## vue et les balles (couche 2). Chaque pièce est un corps à part, pour que
## l'occlusion (`OcclusionFader`) n'estompe que celle qui cache un opérateur.

## Sols (marche, clics, navigation) et obstacles (vue, balles).
const LAYER_FLOOR := 0b11
const LAYER_OBSTACLE := 0b10
## Dessus du plateau (replié) ou du pont (déployé), et épaisseur.
const DECK_TOP := 2.4
const DECK_THICKNESS := 0.3
## Plateau replié : x de -12 à 21, z de -4,2 à 4,2.
const BED := Rect2(-12.0, -4.2, 33.0, 8.4)
## Pont déployé : x de -12 à 22, z de -10 à 10.
const DECK := Rect2(-12.0, -10.0, 34.0, 20.0)
## Coursive du module replié (dessus) et son emprise (x, z).
const BALCONY_TOP := 5.0
const BALCONY := Rect2(-9.0, 2.0, 15.0, 1.8)
const RAIL_HEIGHT := 1.0
## Escaliers : pente (degrés, sous celle de la navigation) et largeur (m).
const STAIR_SLOPE := 31.0
const STAIR_WIDTH := 1.6
## Salle des opérations du pont déployé : centre (x, z), emprise, hauteur.
const OPS_CENTER := Vector2(4.0, -4.0)
const OPS_SIZE := Vector2(20.0, 9.0)
const OPS_HEIGHT := 3.2

const OLIVE := Color(0.37, 0.39, 0.25)
const OLIVE_DARK := Color(0.27, 0.29, 0.19)
const STEEL := Color(0.42, 0.43, 0.44)
const DARK := Color(0.1, 0.1, 0.1)
const YELLOW := Color(0.92, 0.72, 0.12)
const LAMP := Color(1.0, 0.68, 0.25)
const GLASS := Color(0.16, 0.22, 0.26)
const GROUP := &"command_centers"
## Poste de manœuvre : zone du plateau (x, z), libre dans les deux versions.
const POST := Rect2(-11.6, 0.2, 4.4, 3.8)
## Durée (s) du déploiement ou du repli, de la manœuvre des vérins.
const TRANSFORM_TIME := 6.0
const JACK_TIME := 3.0
## Roulage : vitesse (m/s), accélération (m/s²), virage (rad/s), écart
## entre les deux points du tracé qui portent le véhicule (m), bruit (m).
const ROLL_SPEED := 3.5
const ROLL_ACCEL := 0.7
const ROLL_TURN := 0.35
const WHEELBASE := 24.0
const ROLL_NOISE := 45.0
const NO_POST := "aucun opérateur au poste de manœuvre"
enum Phase { IDLE, DEPLOYING, FOLDING, JACKS_UP, ROLLING }

## Pont déployé (vrai) ou module replié sur la remorque (faux).
@export var deployed: bool = false:
	set(value):
		deployed = value
		_queue_rebuild()
## Numéro peint sur les caissons et les porteurs.
@export var hull_number: String = "07":
	set(value):
		hull_number = value
		_queue_rebuild()

## Lampes réelles (projecteurs, portes) ; sans elles, seuls les feux brillent.
@export var lamps: bool = true:
	set(value):
		lamps = value
		_queue_rebuild()
## Tracé (`Path3D`) suivi en roulant, replié.
@export var route: NodePath
## Alerte générale : il se replie et part le long de `route`.
@export var flee_on_alarm: bool = false
## Objectif rempli quand il arrive au bout de `route` (vide : aucun).
@export var arrival_objective: StringName = &""

## Salle des opérations (déployé seulement).
var ops_room: Tower
## Vérins relevés et escaliers du sol remontés (replié, prêt à rouler).
var travel: bool = false
var phase: Phase = Phase.IDLE
var lights_on: bool = true
var _phase_left: float = 0.0
var _silent: bool = false
var _lamps: Node3D
var _headlights: Array[SpotLight3D] = []
var _flanks: Node3D
var _roll_after: bool = false
var _flee_pending: bool = false
var _flee_left: float = 0.0
var _offset: float = 0.0
var _speed: float = 0.0
var _noise_left: float = 0.0
## Unités à bord emportées en roulant : {node, offset}.
var _riders: Array[Dictionary] = []
var _engine: EngineSound

var _rebuild_queued: bool = false
var _materials: Dictionary = {}


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP)
	add_to_group(QuickSave.GROUP)
	GameState.alert_level_changed.connect(_on_alert)


## Centre de commandement dont le sol porte `point` (monde), ou null.
static func at(tree: SceneTree, point: Vector3) -> CommandCenter:
	for node in tree.get_nodes_in_group(GROUP):
		var center := node as CommandCenter
		if center and center.floor_at(point) != -INF and center.to_local(point).y > 1.5:
			return center
	return null


## Hauteur du sol praticable du véhicule sous (x, z) du monde (plateau, pont,
## coursive, toit de la salle), ou -INF (pose des unités et des objets).
func floor_at(point: Vector3) -> float:
	var local := to_local(point)
	var at := Vector2(local.x, local.z)
	if deployed:
		var ops := Rect2(OPS_CENTER - OPS_SIZE * 0.5, OPS_SIZE)
		if ops.has_point(at) and local.y > DECK_TOP + OPS_HEIGHT - 0.5:
			return global_position.y + DECK_TOP + OPS_HEIGHT
		return global_position.y + DECK_TOP if DECK.has_point(at) else -INF
	if BALCONY.has_point(at) and local.y > BALCONY_TOP - 0.5:
		return global_position.y + BALCONY_TOP
	return global_position.y + DECK_TOP if BED.has_point(at) else -INF


## Réglage changé dans l'éditeur : reconstruit.
func _queue_rebuild() -> void:
	if not is_node_ready() or _rebuild_queued or _silent:
		return
	_rebuild_queued = true
	_rebuild.call_deferred()


func _rebuild() -> void:
	_rebuild_queued = false
	# Courant coupé par un groupe électrogène : il le reste.
	var powered := _lamps == null or _lamps.visible
	_lamps = null
	_flanks = null
	_headlights.clear()
	for child in get_children():
		if child.owner == null:
			remove_child(child)
			child.queue_free()
	ops_room = null
	_build()
	if _lamps:
		_lamps.visible = powered and lights_on


func _build() -> void:
	for z: float in [-2.0, 2.0]:
		_build_truck(z)
	_build_chassis()
	if deployed:
		_build_deck()
	else:
		_build_bed()
		_build_module()
	_build_post()
	_build_lamps()
	_show_headlights()


# --- Lumières et poste de manœuvre ----------------------------------------------

## Pupitre du poste de manœuvre, à l'avant du plateau, et son cadre jaune.
func _build_post() -> void:
	var post := _body("Post", LAYER_OBSTACLE)
	var center := POST.get_center()
	_box(post, Vector3(0.4, 1.0, 0.7), Vector3(POST.position.x + 0.25, DECK_TOP + 0.5, center.y), _mat(OLIVE_DARK))
	_mesh(post, Vector3(0.06, 0.3, 0.55), Vector3(POST.position.x + 0.47, DECK_TOP + 0.95, center.y), _glow(Color(0.35, 0.7, 1.0), 0.6))
	var yellow := _mat(YELLOW)
	for z: float in [POST.position.y, POST.end.y]:
		_mesh(post, Vector3(POST.size.x, 0.025, 0.1), Vector3(center.x, DECK_TOP + 0.013, z), yellow)
	_mesh(post, Vector3(0.1, 0.025, POST.size.y), Vector3(POST.end.x, DECK_TOP + 0.013, center.y), yellow)


## Lampes réelles : projecteurs aux coins du pont et lampes des portes de
## la salle (déployé), lampes des portes de la coursive et sous le caisson
## arrière (replié) ; phares des porteurs (allumés en roulant, la nuit).
func _build_lamps() -> void:
	_lamps = Node3D.new()
	_lamps.name = "Lamps"
	add_child(_lamps)
	if lamps:
		if deployed:
			for corner: Vector2 in [Vector2(-11.0, -9.3), Vector2(-11.0, 9.3), Vector2(21.0, -9.3), Vector2(21.0, 9.3)]:
				var foot := Vector3(corner.x, DECK_TOP, corner.y)
				_mesh(_lamps, Vector3(0.12, 3.6, 0.12), foot + Vector3.UP * 1.8, _mat(STEEL, 0.5))
				var inward := Vector3(signf(5.0 - corner.x), 0.0, -signf(corner.y)).normalized()
				_lamp(foot + Vector3.UP * 3.6 + inward * 0.2, 16.0, inward)
			for x: float in [-2.0, 10.0]:
				_lamp(Vector3(x, DECK_TOP + 2.7, 0.75), 7.0)
		else:
			for x: float in [-7.0, -2.5, 2.0]:
				_lamp(Vector3(x, 7.3, 2.25), 6.0)
			for side: float in [-1.0, 1.0]:
				_lamp(Vector3(17.0, 4.3, side * 2.4), 8.0)
	for z: float in [-2.0, 2.0]:
		for side: float in [-0.95, 0.95]:
			var beam := SpotLight3D.new()
			beam.name = "Headlight"
			beam.position = Vector3(-21.6, 1.25, z + side)
			beam.rotation = Vector3(-0.1, PI * 0.5, 0.0)
			beam.light_color = Color(0.8, 0.9, 1.0)
			beam.light_energy = 4.0
			beam.spot_range = 22.0
			beam.spot_angle = 26.0
			beam.visible = false
			add_child(beam)
			_headlights.append(beam)


## Lampe : omnidirectionnelle, ou projecteur tourné vers `aim` (horizontal)
## et vers le bas. En jeu, un `StreetLamp` la gère (nuit, balle, lumière vue).
func _lamp(at: Vector3, reach: float, aim: Vector3 = Vector3.ZERO) -> void:
	var holder := Node3D.new()
	holder.name = "Lamp%d" % _lamps.get_child_count()
	holder.position = at
	_lamps.add_child(holder)
	var light: Light3D
	if aim == Vector3.ZERO:
		var omni := OmniLight3D.new()
		omni.omni_range = reach
		light = omni
	else:
		var spot := SpotLight3D.new()
		spot.spot_range = reach
		spot.spot_angle = 55.0
		spot.basis = Basis.looking_at((aim * 0.6 + Vector3.DOWN).normalized(), Vector3.UP if absf(aim.y) < 0.9 else Vector3.RIGHT)
		light = spot
	light.name = "Light"
	light.light_color = Color(1.0, 0.9, 0.7)
	light.light_energy = 2.2
	holder.add_child(light)
	var bulb := MeshInstance3D.new()
	bulb.name = "Bulb"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.3, 0.14, 0.3)
	bulb.mesh = mesh
	bulb.material_override = _glow(Color(1.0, 0.9, 0.7), 2.0)
	holder.add_child(bulb)
	if not Engine.is_editor_hint():
		var controller := StreetLamp.new()
		controller.name = "StreetLamp"
		holder.add_child(controller)


## Coupe ou rétablit les lampes (les phares ne dépendent que du roulage).
func set_lights(on: bool) -> bool:
	lights_on = on
	if _lamps:
		_lamps.visible = on
		for node in _lamps.find_children("StreetLamp", "StreetLamp", true, false):
			(node as StreetLamp)._show()
	return true


func _show_headlights() -> void:
	var lit := (travel or phase == Phase.ROLLING) and not Engine.is_editor_hint() and LevelRoot.is_night(self)
	for beam in _headlights:
		beam.visible = lit


# --- Déploiement et repli -------------------------------------------------------

## Vrai pendant une manœuvre (flancs, vérins) ou en roulant.
func is_busy() -> bool:
	return phase != Phase.IDLE


func is_rolling() -> bool:
	return phase == Phase.ROLLING or phase == Phase.JACKS_UP


## Opérateur vivant au poste de manœuvre, ou null.
func operator_at_post() -> Commando:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and _in_post(unit.global_position):
			return unit
	return null


func _in_post(point: Vector3) -> bool:
	var local := to_local(point)
	return local.y > 1.5 and local.y < DECK_TOP + 1.0 and POST.has_point(Vector2(local.x, local.z))


## Vrai si un opérateur vivant est à bord.
func crew_aboard() -> bool:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and is_aboard(unit.global_position):
			return true
	return false


## Vrai si `point` (monde) est à bord : sur un sol du véhicule.
func is_aboard(point: Vector3) -> bool:
	return floor_at(point) != -INF and to_local(point).y > 1.5


## Ce qui empêche de déployer ou de replier, ou "" : manœuvre en cours,
## quelqu'un à bord ailleurs qu'au poste, quelqu'un sous les flancs.
## `crewed` : il faut un opérateur au poste (ordre du joueur).
func transform_problem(crewed: bool = true) -> String:
	if phase != Phase.IDLE:
		return "en route" if is_rolling() else "manœuvre en cours"
	if travel:
		return "vérins relevés"
	if crewed and operator_at_post() == null:
		return NO_POST
	var reach := DECK.grow(1.0)
	for unit in _units():
		var local := to_local(unit.global_position)
		if is_aboard(unit.global_position):
			if not _in_post(unit.global_position):
				return "pont occupé : tout le monde au poste de manœuvre"
		elif local.y < DECK_TOP and reach.has_point(Vector2(local.x, local.z)):
			return "quelqu'un sous les flancs"
	return ""


## Opérateurs et ennemis vivants.
func _units() -> Array[Unit]:
	var result: Array[Unit] = []
	for group: StringName in [&"commandos", &"enemies"]:
		for node in get_tree().get_nodes_in_group(group):
			var unit := node as Unit
			if unit and not unit.is_dead and not result.has(unit):
				result.append(unit)
	return result


## Déploie (`value` vrai) ou replie en mission : les flancs et leurs vérins
## manœuvrent pendant `TRANSFORM_TIME` s. Renvoie faux si c'est impossible.
func set_deployed_live(value: bool, crewed: bool = true) -> bool:
	if value == deployed or transform_problem(crewed) != "":
		return false
	EventBus.noise_emitted.emit(global_position, ROLL_NOISE * 0.6, &"engine")
	Sfx.play_at(&"clink", global_position + Vector3.UP * 2.0, 2.0)
	if value:
		phase = Phase.DEPLOYING
	else:
		# Replié tout de suite ; les flancs remontent par-dessus.
		phase = Phase.FOLDING
		_apply_state(false, false)
	_phase_left = TRANSFORM_TIME
	_build_flanks()
	_pose_flanks()
	return true


## Reconstruit dans l'état donné, recalcule navigation et lignes de vue,
## range ce que la carte a posé là où il n'y a plus de sol.
func _apply_state(now_deployed: bool, now_travel: bool) -> void:
	_silent = true
	deployed = now_deployed
	_silent = false
	travel = now_travel
	_rebuild()
	_stow_guests()
	EventBus.navigation_obstacle_moved.emit()
	EventBus.sight_blockers_changed.emit()


## Objets posés par la carte sur le véhicule : cachés et sans collision là
## où la version courante n'a pas de sol.
func _stow_guests() -> void:
	for child in get_children():
		var guest := child as Node3D
		if guest == null or guest.owner == null:
			continue
		var kept := floor_at(guest.global_position + Vector3.UP * 0.5) != -INF
		guest.visible = kept
		var body := guest as CollisionObject3D
		if body:
			if not body.has_meta(&"cc_layer"):
				body.set_meta(&"cc_layer", body.collision_layer)
			body.collision_layer = int(body.get_meta(&"cc_layer")) if kept else 0


## Flancs en manœuvre : deux panneaux articulés au bord du plateau, leurs
## vérins repliés contre eux.
func _build_flanks() -> void:
	_flanks = Node3D.new()
	_flanks.name = "Flanks"
	add_child(_flanks)
	var reach := DECK.size.y * 0.5 - BED.size.y * 0.5
	for side: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.name = "Hinge"
		hinge.position = Vector3(DECK.get_center().x, DECK_TOP - DECK_THICKNESS * 0.5, side * BED.size.y * 0.5)
		hinge.set_meta(&"side", side)
		_flanks.add_child(hinge)
		_mesh(hinge, Vector3(DECK.size.x, DECK_THICKNESS, reach), Vector3(0, 0, side * reach * 0.5), _mat(OLIVE_DARK))
		_mesh(hinge, Vector3(DECK.size.x - 0.2, 0.02, reach - 0.2), Vector3(0, DECK_THICKNESS * 0.5 + 0.01, side * reach * 0.5), _mat(Color(0.5, 0.5, 0.48), 0.7))
		var drop := DECK_TOP - DECK_THICKNESS
		for x: float in [-10.5, -1.0, 8.5, 20.5]:
			var at := Vector3(x - DECK.get_center().x, -DECK_THICKNESS * 0.5 - drop * 0.5, side * (reach - 0.7))
			_cylinder(hinge, 0.3, drop * 0.55, at + Vector3.UP * drop * 0.225, _mat(OLIVE_DARK))
			_cylinder(hinge, 0.17, drop, at, _mat(Color(0.7, 0.71, 0.72), 0.25))
			_mesh(hinge, Vector3(1.1, 0.2, 1.1), at - Vector3.UP * (drop * 0.5 - 0.1), _mat(DARK))


## Angle des flancs selon l'avancement : debout (repliés) ou à plat.
func _pose_flanks() -> void:
	if _flanks == null:
		return
	var done := 1.0 - clampf(_phase_left / TRANSFORM_TIME, 0.0, 1.0)
	var eased := smoothstep(0.0, 1.0, done)
	var raised := 1.0 - eased if phase == Phase.DEPLOYING else eased
	for hinge: Node3D in _flanks.get_children():
		hinge.rotation.x = -float(hinge.get_meta(&"side")) * raised * PI * 0.5


func _finish_transform() -> void:
	var was := phase
	phase = Phase.IDLE
	if was == Phase.DEPLOYING:
		_apply_state(true, false)
	elif _flanks:
		_flanks.queue_free()
		_flanks = null
	Sfx.play_at(&"clink", global_position + Vector3.UP * 2.0, 2.0)
	if _roll_after and was == Phase.FOLDING:
		_roll_after = false
		roll(false)


# --- Roulage ---------------------------------------------------------------------

func _route_path() -> Path3D:
	var path := get_node_or_null(route) as Path3D if not route.is_empty() else null
	return path if path and path.curve and path.curve.get_baked_length() > 1.0 else null


## Ce qui empêche de partir, ou "".
func roll_problem(crewed: bool = true) -> String:
	if phase != Phase.IDLE:
		return "déjà en route" if is_rolling() else "manœuvre en cours"
	if deployed:
		return "à replier d'abord"
	if _route_path() == null:
		return "pas d'itinéraire"
	if crewed and operator_at_post() == null:
		return NO_POST
	return ""


## Part le long de `route` : vérins relevés (`JACK_TIME` s), puis roulage
## jusqu'au bout. Ceux qui sont à bord sont emportés.
func roll(crewed: bool = true) -> bool:
	if roll_problem(crewed) != "":
		return false
	var path := _route_path()
	_offset = clampf(path.curve.get_closest_offset(path.to_local(global_position)), WHEELBASE * 0.5, path.curve.get_baked_length())
	_speed = 0.0
	_take_riders()
	phase = Phase.JACKS_UP
	_phase_left = JACK_TIME
	_apply_state(false, true)
	Sfx.play_at(&"clink", global_position + Vector3.UP * 2.0, 2.0)
	return true


## Arrêt : vérins reposés, navigation recalculée, passagers libérés.
func halt() -> bool:
	if not is_rolling():
		return false
	phase = Phase.IDLE
	_speed = 0.0
	_carry_riders()
	_release_riders()
	_apply_state(false, false)
	if _engine:
		_engine.stop()
	return true


func _take_riders() -> void:
	_riders.clear()
	for unit in _units():
		if not is_aboard(unit.global_position):
			continue
		if unit.has_method(&"stop"):
			unit.call(&"stop")
		unit.process_mode = Node.PROCESS_MODE_DISABLED
		_riders.append({"node": unit, "offset": global_transform.affine_inverse() * unit.global_transform})


func _carry_riders() -> void:
	for entry in _riders:
		var unit := entry["node"] as Node3D
		if is_instance_valid(unit):
			unit.global_transform = global_transform * (entry["offset"] as Transform3D)


func _release_riders() -> void:
	for entry in _riders:
		var unit := entry["node"] as Node3D
		if is_instance_valid(unit):
			unit.process_mode = Node.PROCESS_MODE_INHERIT
	_riders.clear()


## Vrai si quelqu'un ou un véhicule barre la route, juste devant les
## porteurs.
func _road_blocked() -> bool:
	var ahead := Rect2(-29.0, -4.0, 7.0, 8.0)
	for unit in _units():
		var local := to_local(unit.global_position)
		if local.y < 2.0 and ahead.has_point(Vector2(local.x, local.z)):
			return true
	for node in get_tree().get_nodes_in_group(Sabre.GROUP):
		var local := to_local((node as Node3D).global_position)
		if ahead.has_point(Vector2(local.x, local.z)):
			return true
	return false


func _roll(delta: float) -> void:
	var path := _route_path()
	if path == null:
		halt()
		return
	var curve := path.curve
	var length := curve.get_baked_length()
	var front := path.to_global(curve.sample_baked(minf(_offset + WHEELBASE * 0.5, length)))
	var rear := path.to_global(curve.sample_baked(maxf(_offset - WHEELBASE * 0.5, 0.0)))
	var goal := (front + rear) * 0.5
	var along := front - rear
	var wanted := _speed
	wanted = move_toward(wanted, 0.0 if _road_blocked() else ROLL_SPEED, ROLL_ACCEL * delta)
	_speed = wanted
	var flat := Vector3(goal.x - global_position.x, 0.0, goal.z - global_position.z)
	global_position += flat.limit_length(maxf(_speed, 0.5) * delta)
	if Vector2(along.x, along.z).length() > 0.5:
		rotation.y = rotate_toward(rotation.y, atan2(along.z, -along.x), ROLL_TURN * delta)
	# Le point visé n'avance que si le véhicule le suit de près.
	if flat.length() < 2.0:
		_offset += _speed * delta
	_carry_riders()
	_noise_left -= delta
	if _noise_left <= 0.0:
		_noise_left = 1.0
		EventBus.noise_emitted.emit(global_position, ROLL_NOISE, &"engine")
	if _offset >= length - WHEELBASE * 0.5 and flat.length() < 1.0:
		halt()
		if arrival_objective != &"":
			EventBus.objective_completed.emit(arrival_objective)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _flee_pending and phase == Phase.IDLE:
		_flee_left -= delta
		if _flee_left <= 0.0:
			_flee_left = 2.0
			_try_flee()
	match phase:
		Phase.IDLE:
			return
		Phase.DEPLOYING, Phase.FOLDING:
			_phase_left -= delta
			_pose_flanks()
			if _phase_left <= 0.0:
				_finish_transform()
		Phase.JACKS_UP:
			_phase_left -= delta
			_carry_riders()
			if _phase_left <= 0.0:
				phase = Phase.ROLLING
				_show_headlights()
		Phase.ROLLING:
			_roll(delta)
	if _engine == null and is_rolling():
		_engine = EngineSound.new(self, &"car_engine", Vector3(-17.0, 1.5, 0.0), ROLL_SPEED, 90.0).tune(-6.0, 3.0, 0.5, 0.75)
	if _engine:
		_engine.update(delta, is_rolling())


## Zone de déclenchement (`TriggerZone.event`) ou alerte : il se replie
## s'il le faut, puis part le long de `route`.
func trigger(_zone: Node = null) -> void:
	_flee_pending = true
	_flee_left = 0.0


func _on_alert(level: GameState.AlertLevel) -> void:
	if flee_on_alarm and level == GameState.AlertLevel.ALARM:
		trigger()


## Repli puis départ, dès que plus personne ne gêne.
func _try_flee() -> void:
	if deployed:
		if set_deployed_live(false, false):
			_roll_after = _route_path() != null
			_flee_pending = false
	elif roll(false) or _route_path() == null:
		_flee_pending = false


# --- Sauvegarde rapide ----------------------------------------------------------

## Sauvegarde rapide (`QuickSave`) : une manœuvre en cours est tenue pour
## finie, un roulage pour arrêté sur place.
func save_state() -> Dictionary:
	var settled := deployed or phase == Phase.DEPLOYING
	return {"deployed": settled, "lights": lights_on, "offset": _offset,
		"at": [global_position.x, global_position.y, global_position.z, rotation.y]}


func load_state(data: Dictionary) -> void:
	_release_riders()
	phase = Phase.IDLE
	_roll_after = false
	_flee_pending = false
	_speed = 0.0
	var at: Array = data.get("at", [])
	if at.size() == 4:
		global_position = Vector3(at[0], at[1], at[2])
		rotation.y = at[3]
	_offset = data.get("offset", 0.0)
	lights_on = data.get("lights", true)
	var saved: bool = data.get("deployed", deployed)
	if saved != deployed or travel or _flanks:
		_apply_state(saved, false)
	set_lights(lights_on)


# --- Porteurs et remorque -------------------------------------------------------

## Porteur 8 × 8 blindé, centré en z, de x = -21,5 à -12,5.
func _build_truck(z: float) -> void:
	var body := _body("Truck%s" % ("L" if z < 0.0 else "R"), LAYER_OBSTACLE)
	body.position = Vector3(-17.0, 0.0, z)
	_collide(body, Vector3(9.0, 3.3, 3.1), Vector3(0, 1.65, 0))
	# Châssis, caisse à nez anguleux, toit à pans coupés.
	_mesh(body, Vector3(8.8, 0.5, 2.5), Vector3(0.1, 0.95, 0), _mat(OLIVE_DARK))
	var profile := PackedVector2Array([Vector2(-4.5, 1.15), Vector2(-4.5, 2.0), Vector2(-3.3, 2.85), Vector2(-1.4, 3.2), Vector2(4.4, 3.2), Vector2(4.4, 1.15)])
	_prism(body, profile, -1.35, 1.35, [Vector3.RIGHT, Vector3.UP, Vector3.BACK], _mat(OLIVE))
	var roof := PackedVector2Array([Vector2(-1.15, 3.2), Vector2(-0.7, 3.45), Vector2(0.7, 3.45), Vector2(1.15, 3.2)])
	_prism(body, roof, -1.6, 4.2, [Vector3.BACK, Vector3.UP, Vector3.RIGHT], _mat(OLIVE))
	# Pare-brise étroit, calandre, phares bleutés, feux orange.
	_mesh(body, Vector3(0.08, 0.32, 2.2), Vector3(-3.95, 2.48, 0), _mat(GLASS, 0.2), Basis(Vector3.BACK, deg_to_rad(-55.0)))
	_mesh(body, Vector3(0.08, 0.35, 2.0), Vector3(-4.53, 1.55, 0), _mat(DARK))
	for side: float in [-1.0, 1.0]:
		_mesh(body, Vector3(0.06, 0.1, 0.32), Vector3(-4.54, 1.25, side * 0.95), _glow(Color(0.55, 0.8, 1.0)))
		_mesh(body, Vector3(0.06, 0.08, 0.2), Vector3(-4.54, 1.95, side * 1.1), _glow(LAMP))
		_label(body, hull_number, Vector3(-2.6, 2.35, side * 1.37), side, 0.012)
	# Quatre essieux.
	for x: float in [-2.7, -1.25, 1.0, 2.45]:
		for side: float in [-1.0, 1.0]:
			_wheel(body, Vector3(x, 0.72, side * 1.12), 0.72)


## Poutre de la remorque et ses huit roues arrière, sous le plateau ou le pont.
func _build_chassis() -> void:
	var body := _body("Chassis", LAYER_OBSTACLE)
	_collide(body, Vector3(33.0, 1.4, 5.0), Vector3(4.5, 1.2, 0))
	_mesh(body, Vector3(33.0, 0.8, 2.2), Vector3(4.5, 1.45, 0), _mat(OLIVE_DARK))
	_mesh(body, Vector3(33.0, 0.25, 4.8), Vector3(4.5, 1.78, 0), _mat(OLIVE_DARK))
	# Attelage vers les porteurs.
	_mesh(body, Vector3(1.6, 0.6, 1.0), Vector3(-12.3, 1.4, -2.0), _mat(STEEL, 0.5))
	_mesh(body, Vector3(1.6, 0.6, 1.0), Vector3(-12.3, 1.4, 2.0), _mat(STEEL, 0.5))
	for x: float in [10.5, 12.0, 13.5, 15.0]:
		for side: float in [-1.0, 1.0]:
			_wheel(body, Vector3(x, 0.72, side * 2.05), 0.72)


# --- Version repliée ------------------------------------------------------------

## Plateau de la remorque : sol en quatre dalles, garde-corps, vérins, deux
## escaliers depuis le sol.
func _build_bed() -> void:
	var tiles := 4
	var width := BED.size.x / tiles
	for i in tiles:
		var tile := _body("Bed%d" % i, LAYER_FLOOR)
		var x := BED.position.x + width * (i + 0.5)
		_box(tile, Vector3(width, DECK_THICKNESS, BED.size.y), Vector3(x, DECK_TOP - DECK_THICKNESS * 0.5, BED.get_center().y), _mat(OLIVE_DARK))
		_mesh(tile, Vector3(width - 0.1, 0.02, BED.size.y - 0.4), Vector3(x, DECK_TOP + 0.01, BED.get_center().y), _mat(STEEL, 0.6))
		# Feux sous la tranche.
		for side: float in [-1.0, 1.0]:
			_mesh(tile, Vector3(0.5, 0.08, 0.04), Vector3(x, DECK_TOP - 0.3, side * (BED.size.y * 0.5 + 0.01)), _glow(LAMP))
	var near_z := BED.end.y
	var far_z := BED.position.y
	# Escaliers : flanc +Z à x = -6, flanc -Z à x = 16 (remontés en route).
	if not travel:
		_stair(Vector3(-6.0, DECK_TOP, near_z), Vector3.BACK, DECK_TOP)
		_stair(Vector3(16.0, DECK_TOP, far_z), Vector3.FORWARD, DECK_TOP)
	var gap := 0.0 if travel else STAIR_WIDTH + 0.2
	_rail_run("RailBedR", Vector3(BED.position.x, DECK_TOP, near_z - 0.06), Vector3(BED.end.x, DECK_TOP, near_z - 0.06), [Vector2(-6.0 - BED.position.x - gap * 0.5, -6.0 - BED.position.x + gap * 0.5)])
	_rail_run("RailBedL", Vector3(BED.position.x, DECK_TOP, far_z + 0.06), Vector3(BED.end.x, DECK_TOP, far_z + 0.06), [Vector2(16.0 - BED.position.x - gap * 0.5, 16.0 - BED.position.x + gap * 0.5)])
	_rail_run("RailBedBack", Vector3(BED.end.x - 0.06, DECK_TOP, far_z), Vector3(BED.end.x - 0.06, DECK_TOP, near_z), [])
	# Vérins sous le plateau (relevés en route : le fût seul).
	var legs := _body("BedLegs", LAYER_OBSTACLE)
	for x: float in [-10.5, 3.5, 19.5]:
		for side: float in [-1.0, 1.0]:
			if travel:
				_cylinder(legs, 0.3, 0.9, Vector3(x, DECK_TOP - DECK_THICKNESS - 0.45, side * 3.9), _mat(OLIVE_DARK))
			else:
				_leg(legs, Vector3(x, 0, side * 3.9), DECK_TOP - DECK_THICKNESS)


## Module de commandement replié, au-dessus du plateau : corps central,
## caissons d'extrémité, colonnes, coursive et son escalier, tour, antennes.
func _build_module() -> void:
	var olive := _mat(OLIVE)
	# Corps central à section hexagonale, en retrait côté +Z (coursive).
	var core := _body("Module", LAYER_OBSTACLE)
	_collide(core, Vector3(24.0, 4.2, 5.6), Vector3(1.0, 7.1, -0.8))
	var section := PackedVector2Array([Vector2(-3.6, 5.6), Vector2(-3.0, 5.0), Vector2(1.4, 5.0), Vector2(2.0, 5.6), Vector2(2.0, 8.6), Vector2(1.4, 9.2), Vector2(-3.0, 9.2), Vector2(-3.6, 8.6)])
	_prism(core, section, -11.0, 13.0, [Vector3.BACK, Vector3.UP, Vector3.RIGHT], olive)
	# Joints des panneaux, portes éclairées sur la coursive, hublots côté -Z.
	for x: float in [-6.0, -1.0, 4.0, 9.0]:
		_mesh(core, Vector3(0.08, 4.0, 5.7), Vector3(x, 7.1, -0.8), _mat(OLIVE_DARK))
	for x: float in [-7.0, -2.5, 2.0]:
		_mesh(core, Vector3(1.3, 2.2, 0.06), Vector3(x, 6.1, 2.03), _mat(DARK))
		_mesh(core, Vector3(1.0, 2.0, 0.06), Vector3(x, 6.05, 2.05), _glow(Color(0.95, 0.75, 0.5), 0.8))
		_mesh(core, Vector3(0.3, 0.1, 0.08), Vector3(x, 7.35, 2.05), _glow(LAMP))
	for x: float in [-8.0, -3.0, 2.0, 7.0, 11.0]:
		_mesh(core, Vector3(1.2, 0.5, 0.06), Vector3(x, 7.8, -3.63), _mat(GLASS, 0.2))
	# Panneaux solaires, climatiseurs et antennes sur le toit.
	for x: float in [-5.0, -1.0, 3.0]:
		_mesh(core, Vector3(3.2, 0.08, 2.4), Vector3(x, 9.26, -1.5), _mat(Color(0.12, 0.15, 0.25), 0.3))
	_mesh(core, Vector3(1.4, 0.7, 1.2), Vector3(-9.0, 9.55, -2.0), _mat(OLIVE_DARK))
	_mesh(core, Vector3(1.4, 0.7, 1.2), Vector3(5.5, 9.55, 0.6), _mat(OLIVE_DARK))
	for spot: Vector3 in [Vector3(-3.0, 9.2, 1.0), Vector3(-2.2, 9.2, 1.0), Vector3(6.0, 9.2, -3.0)]:
		_antenna(core, spot, 2.6)
	# Caissons d'extrémité, plus larges et plus hauts, chanfreinés au bout.
	var pod := PackedVector2Array([Vector2(-4.2, 5.4), Vector2(-3.2, 4.4), Vector2(3.2, 4.4), Vector2(4.2, 5.4), Vector2(4.2, 9.4), Vector2(3.2, 10.4), Vector2(-3.2, 10.4), Vector2(-4.2, 9.4)])
	var cap := PackedVector2Array()
	for point in pod:
		cap.append(Vector2(point.x * 0.78, 7.4 + (point.y - 7.4) * 0.78))
	# [nom, début, fin, début et fin du chanfrein].
	for spec: Array in [["PodFront", -21.5, -11.0, -22.5, -21.5], ["PodBack", 13.0, 21.5, 21.5, 22.5]]:
		var box := _body(spec[0], LAYER_OBSTACLE)
		var x0: float = spec[1]
		var x1: float = spec[2]
		_collide(box, Vector3(x1 - x0, 6.0, 8.4), Vector3((x0 + x1) * 0.5, 7.4, 0))
		_prism(box, pod, x0, x1, [Vector3.BACK, Vector3.UP, Vector3.RIGHT], olive)
		_prism(box, cap, spec[3], spec[4], [Vector3.BACK, Vector3.UP, Vector3.RIGHT], olive)
		var middle := (x0 + x1) * 0.5
		for side: float in [-1.0, 1.0]:
			_label(box, hull_number, Vector3(middle - 1.0, 7.6, side * 4.23), side, 0.03)
			_mesh(box, Vector3(1.2, 0.9, 0.06), Vector3(middle + 2.2, 7.6, side * 4.23), _mat(DARK))
			# Feux sous le caisson.
			for k in 3:
				_mesh(box, Vector3(0.4, 0.06, 0.2), Vector3(x0 + 1.5 + k * 3.0, 4.38, side * 2.4), _glow(LAMP))
		_mesh(box, Vector3(2.4, 0.5, 0.06), Vector3(middle, 9.8, 4.15), _mat(DARK))
	# Colonnes du module et du caisson arrière, posées sur le plateau ;
	# vérins obliques du caisson avant, sur les cabines.
	var columns := _body("ModuleColumns", LAYER_OBSTACLE)
	for spot: Vector2 in [Vector2(-8.0, -3.3), Vector2(0.0, -3.3), Vector2(8.0, -3.3), Vector2(14.0, -3.5), Vector2(20.0, -3.5), Vector2(14.0, 3.5), Vector2(20.0, 3.5)]:
		var bottom := DECK_TOP
		var top := 5.0 if spot.x < 13.0 else 4.4
		_collide(columns, Vector3(0.5, top - bottom, 0.5), Vector3(spot.x, (top + bottom) * 0.5, spot.y))
		_cylinder(columns, 0.22, top - bottom, Vector3(spot.x, (top + bottom) * 0.5, spot.y), _mat(STEEL, 0.4))
		_cylinder(columns, 0.3, 0.6, Vector3(spot.x, bottom + 0.3, spot.y), _mat(OLIVE_DARK))
	for z: float in [-2.0, 2.0]:
		for x: float in [-19.5, -14.5]:
			var from := Vector3(x, 3.3, z)
			var to := Vector3(x + 1.2, 4.4, z * 1.4)
			_strut(columns, from, to, 0.13, _mat(STEEL, 0.4))
	# Coursive et escalier depuis le plateau.
	var balcony := _body("Balcony", LAYER_FLOOR)
	_box(balcony, Vector3(BALCONY.size.x, 0.25, BALCONY.size.y), Vector3(BALCONY.get_center().x, BALCONY_TOP - 0.125, BALCONY.get_center().y), _mat(OLIVE_DARK))
	_mesh(balcony, Vector3(BALCONY.size.x, 0.02, BALCONY.size.y - 0.1), Vector3(BALCONY.get_center().x, BALCONY_TOP + 0.01, BALCONY.get_center().y), _mat(STEEL, 0.6))
	for k in 4:
		_mesh(balcony, Vector3(0.4, 0.05, 0.15), Vector3(BALCONY.position.x + 2.0 + k * 3.8, BALCONY_TOP - 0.27, BALCONY.end.y - 0.3), _glow(LAMP))
	_rail_run("RailBalcony", Vector3(BALCONY.position.x, BALCONY_TOP, BALCONY.end.y - 0.06), Vector3(BALCONY.end.x, BALCONY_TOP, BALCONY.end.y - 0.06), [])
	_rail_run("RailBalconyEnd", Vector3(BALCONY.position.x + 0.06, BALCONY_TOP, BALCONY.position.y), Vector3(BALCONY.position.x + 0.06, BALCONY_TOP, BALCONY.end.y), [])
	_stair(Vector3(BALCONY.end.x, BALCONY_TOP, BALCONY.get_center().y), Vector3.RIGHT, BALCONY_TOP - DECK_TOP, BALCONY.size.y - 0.1)
	# Tour de contrôle sur l'arrière du module.
	var tower := _body("ControlTower", LAYER_OBSTACLE)
	_box(tower, Vector3(5.0, 3.4, 4.8), Vector3(10.0, 10.9, -0.8), olive)
	_cab(tower, Vector3(10.0, 12.6, -0.8), Vector2(6.0, 5.6))


# --- Version déployée -----------------------------------------------------------

## Pont déployé : sol en huit dalles, jupes, garde-corps, vérins, escaliers,
## salle des opérations et son toit équipé, conteneurs.
func _build_deck() -> void:
	var tiles_x := 4
	var width := DECK.size.x / tiles_x
	var half := DECK.size.y * 0.5
	for i in tiles_x:
		for j in 2:
			var tile := _body("Deck%d_%d" % [i, j], LAYER_FLOOR)
			var x := DECK.position.x + width * (i + 0.5)
			var z := DECK.position.y + half * (j + 0.5)
			_box(tile, Vector3(width, DECK_THICKNESS, half), Vector3(x, DECK_TOP - DECK_THICKNESS * 0.5, z), _mat(OLIVE_DARK))
			_mesh(tile, Vector3(width - 0.12, 0.02, half - 0.12), Vector3(x, DECK_TOP + 0.01, z), _mat(Color(0.5, 0.5, 0.48), 0.7))
			# Bandes de circulation.
			_mesh(tile, Vector3(width - 0.12, 0.025, 0.12), Vector3(x, DECK_TOP + 0.012, z + (half * 0.5 - 0.6) * (1.0 if j == 1 else -1.0)), _mat(YELLOW))
	# Jupes (flancs rabattus) sous les bords ±Z, entre les vérins.
	var skirt_mat := _mat(OLIVE)
	for side: float in [-1.0, 1.0]:
		for span: Vector2 in [Vector2(-8.0, -3.5), Vector2(1.5, 6.0), Vector2(11.0, 15.5)]:
			var skirt := _body("Skirt", LAYER_OBSTACLE)
			var mid := (span.x + span.y) * 0.5
			var length := span.y - span.x
			_collide(skirt, Vector3(length, 1.0, 1.0), Vector3(mid, 1.4, side * 9.5))
			var trapeze := PackedVector2Array([Vector2(9.0, 0.9), Vector2(9.7, 0.9), Vector2(10.25, DECK_TOP - DECK_THICKNESS), Vector2(9.0, DECK_TOP - DECK_THICKNESS)])
			if side < 0.0:
				trapeze = PackedVector2Array([Vector2(-9.0, 0.9), Vector2(-9.0, DECK_TOP - DECK_THICKNESS), Vector2(-10.25, DECK_TOP - DECK_THICKNESS), Vector2(-9.7, 0.9)])
			_prism(skirt, trapeze, span.x, span.y, [Vector3.BACK, Vector3.UP, Vector3.RIGHT], skirt_mat)
			for k in int(length / 1.5):
				_mesh(skirt, Vector3(0.35, 0.08, 0.05), Vector3(span.x + 0.75 + k * 1.5, 1.6, side * 9.98), _glow(LAMP))
	# Vérins sur le pourtour et sous la poutre.
	var legs := _body("DeckLegs", LAYER_OBSTACLE)
	for x: float in [-10.5, -1.0, 8.5, 20.5]:
		for side: float in [-1.0, 1.0]:
			_leg(legs, Vector3(x, 0, side * 9.3), DECK_TOP - DECK_THICKNESS)
	# Escaliers : deux sur le flanc +Z, un sur le flanc -Z, deux à l'avant.
	var gap := STAIR_WIDTH + 0.2
	var front := DECK.position.x
	var back := DECK.end.x
	_stair(Vector3(-6.0, DECK_TOP, half), Vector3.BACK, DECK_TOP)
	_stair(Vector3(18.0, DECK_TOP, half), Vector3.BACK, DECK_TOP)
	_stair(Vector3(17.5, DECK_TOP, -half), Vector3.FORWARD, DECK_TOP)
	_stair(Vector3(front, DECK_TOP, 7.0), Vector3.LEFT, DECK_TOP)
	_stair(Vector3(front, DECK_TOP, -7.0), Vector3.LEFT, DECK_TOP)
	_rail_run("RailDeckR", Vector3(front, DECK_TOP, half - 0.06), Vector3(back, DECK_TOP, half - 0.06), [_gap_at(-6.0 - front, gap), _gap_at(18.0 - front, gap)])
	_rail_run("RailDeckL", Vector3(front, DECK_TOP, -half + 0.06), Vector3(back, DECK_TOP, -half + 0.06), [_gap_at(17.5 - front, gap)])
	_rail_run("RailDeckBack", Vector3(back - 0.06, DECK_TOP, -half), Vector3(back - 0.06, DECK_TOP, half), [])
	_rail_run("RailDeckFront", Vector3(front + 0.06, DECK_TOP, -half), Vector3(front + 0.06, DECK_TOP, half), [_gap_at(3.0, gap), _gap_at(17.0, gap)])
	_build_ops_room()
	# Conteneurs et caisses fixes sur le pont.
	var cargo := _body("Containers", LAYER_OBSTACLE)
	_container(cargo, Vector3(-9.0, DECK_TOP, -3.0), Vector3(2.4, 2.5, 4.0))
	_container(cargo, Vector3(18.5, DECK_TOP, -5.0), Vector3(5.0, 2.5, 2.4))
	_container(cargo, Vector3(20.0, DECK_TOP, 4.5), Vector3(2.4, 1.3, 2.4))
	_container(cargo, Vector3(-1.0, DECK_TOP, 6.5), Vector3(2.0, 1.1, 1.3))
	_container(cargo, Vector3(9.0, DECK_TOP, 7.2), Vector3(1.3, 1.1, 2.0))


## Salle des opérations (immeuble d'un étage, toit-terrasse) et ce qui
## équipe son toit.
func _build_ops_room() -> void:
	ops_room = Tower.new()
	ops_room.name = "OpsRoom"
	ops_room.storeys = 1
	ops_room.storey_height = OPS_HEIGHT
	ops_room.size = OPS_SIZE
	ops_room.doors = [Vector3(0, -5.0, 0), Vector3(0, 5.0, 0), Vector3(1, 0.0, 0)]
	ops_room.windows = [Vector2(0, -8.0), Vector2(0, 0.0), Vector2(0, 8.0), Vector2(2, -6.0), Vector2(2, 2.0), Vector2(2, 7.0), Vector2(3, 0.0)]
	ops_room.wall_color = OLIVE
	ops_room.wall_texture = ""
	ops_room.floor_color = Color(0.3, 0.31, 0.29)
	ops_room.roof_color = Color(0.4, 0.41, 0.36)
	ops_room.stair_color = STEEL
	ops_room.position = Vector3(OPS_CENTER.x, DECK_TOP, OPS_CENTER.y)
	add_child(ops_room)
	var roof := DECK_TOP + OPS_HEIGHT
	# Pupitres le long du mur sud (repère du véhicule).
	var desks := _body("Consoles", LAYER_OBSTACLE)
	for x: float in [3.5, 6.0, 12.0]:
		_box(desks, Vector3(2.4, 0.8, 0.7), Vector3(x, DECK_TOP + 0.4, -0.15), _mat(OLIVE_DARK))
		_mesh(desks, Vector3(2.0, 0.5, 0.06), Vector3(x, DECK_TOP + 1.1, 0.12), _glow(Color(0.35, 0.7, 1.0), 0.6))
	# Tourelle de défense rapprochée (canon rotatif sur affût).
	var ciws := _body("Ciws", LAYER_OBSTACLE)
	var at := Vector3(-3.0, roof, -1.4)
	_box(ciws, Vector3(2.4, 2.6, 2.4), at + Vector3(0, 1.3, 0), _mat(OLIVE))
	_cylinder(ciws, 0.9, 0.5, at + Vector3(0, 2.85, 0), _mat(STEEL, 0.4))
	_mesh(ciws, Vector3(1.0, 1.6, 1.0), at + Vector3(0, 3.8, 0), _mat(Color(0.82, 0.83, 0.84), 0.4))
	_cylinder(ciws, 0.5, 0.9, at + Vector3(0, 4.9, 0), _mat(Color(0.82, 0.83, 0.84), 0.4))
	_strut(ciws, at + Vector3(0.3, 3.6, 0), at + Vector3(2.4, 4.4, 0), 0.1, _mat(DARK))
	_rail_ring(ciws, at + Vector3(0, 2.6, 0), Vector2(2.4, 2.4))
	# Tour de contrôle et mât d'antennes.
	var tower := _body("ControlTower", LAYER_OBSTACLE)
	var foot := Vector3(10.5, roof, -5.5)
	_box(tower, Vector3(3.2, 4.2, 3.2), foot + Vector3(0, 2.1, 0), _mat(OLIVE))
	_mesh(tower, Vector3(1.0, 2.0, 0.06), foot + Vector3(0, 1.0, 1.63), _mat(DARK))
	_cab(tower, foot + Vector3(0, 4.2, 0), Vector2(4.4, 4.4))
	var mast := _body("Mast", LAYER_OBSTACLE)
	var base := Vector3(5.5, roof, -7.0)
	_collide(mast, Vector3(0.6, 9.0, 0.6), base + Vector3(0, 4.5, 0))
	# Pylône en treillis : quatre montants, entretoises.
	for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		_strut(mast, base + Vector3(corner.x * 0.35, 0, corner.y * 0.35), base + Vector3(corner.x * 0.12, 9.0, corner.y * 0.12), 0.04, _mat(STEEL, 0.5))
	for k in 9:
		var spread := 0.35 - 0.23 * k / 9.0
		_mesh(mast, Vector3(spread * 2.0, 0.04, spread * 2.0), base + Vector3(0, k * 1.0 + 0.5, 0), _mat(STEEL, 0.5))
	for k in 4:
		_mesh(mast, Vector3(1.6 - k * 0.25, 0.08, 0.08), base + Vector3(0, 3.0 + k * 2.0, 0), _mat(STEEL, 0.5))
		_mesh(mast, Vector3(0.2, 0.6, 0.2), base + Vector3(0.7 - k * 0.12, 3.3 + k * 2.0, 0), _mat(OLIVE_DARK))
	_mesh(mast, Vector3(0.15, 0.15, 0.15), base + Vector3(0, 9.1, 0), _glow(Color(1.0, 0.15, 0.1)))
	# Coffres sur le toit (abri).
	var lockers := _body("RoofLockers", LAYER_OBSTACLE)
	_container(lockers, Vector3(1.0, roof, -0.8), Vector3(2.2, 1.0, 1.1))


# --- Pièces ---------------------------------------------------------------------

## Escalier métallique : du bord `head` (au niveau du haut), il descend de
## `rise` m vers `out` (horizontal). Rampe invisible pour la marche et la
## navigation, marches ajourées, limons et mains courantes jaunes.
func _stair(head: Vector3, out: Vector3, rise: float, width: float = STAIR_WIDTH) -> void:
	var run := rise / tan(deg_to_rad(STAIR_SLOPE))
	var foot := head + out * run - Vector3.UP * rise
	var down := (foot - head).normalized()
	var across := out.cross(Vector3.UP).normalized()
	var normal := down.cross(across).normalized()
	if normal.y < 0.0:
		across = -across
		normal = -normal
	var basis := Basis(across, normal, down)
	var length := head.distance_to(foot)
	var body := _body("Stair", LAYER_FLOOR)
	# Prolongée sous le sol au pied, pas au-dessus du palier.
	_collide(body, Vector3(width, 0.2, length + 0.4), (head + foot) * 0.5 + down * 0.2 - normal * 0.1, basis)
	var steel := _mat(Color(0.25, 0.26, 0.27), 0.5)
	var steps := maxi(4, roundi(rise / 0.2))
	for i in steps:
		var center := head + out * (run / steps * (i + 0.5)) - Vector3.UP * (rise / steps * i + 0.03)
		_mesh(body, Vector3(width, 0.06, run / steps + 0.04) if absf(out.x) < 0.5 else Vector3(run / steps + 0.04, 0.06, width), center, steel)
	var yellow := _mat(YELLOW, 0.6)
	for side: float in [-0.5, 0.5]:
		var offset := across * side * width
		_strut(body, head + offset - Vector3.UP * 0.12, foot + offset - Vector3.UP * 0.12, 0.06, steel)
		_strut(body, head + offset + Vector3.UP * RAIL_HEIGHT, foot + offset + Vector3.UP * RAIL_HEIGHT, 0.035, yellow)
		for k in 3:
			var point := head.lerp(foot, (k + 0.5) / 3.0) + offset
			_mesh(body, Vector3(0.05, RAIL_HEIGHT, 0.05), point + Vector3.UP * RAIL_HEIGHT * 0.5, yellow)


## Écart `[début, fin]` de `width` m centré à `at` m le long d'un garde-corps.
func _gap_at(at: float, width: float) -> Vector2:
	return Vector2(at - width * 0.5, at + width * 0.5)


## Garde-corps de `from` à `to` (au niveau du sol qu'il borde), interrompu
## par les écarts `gaps` (distances depuis `from`). Arrête le passage.
func _rail_run(name_hint: String, from: Vector3, to: Vector3, gaps: Array) -> void:
	var body := _body(name_hint, LAYER_OBSTACLE)
	var length := from.distance_to(to)
	var direction := (to - from) / length
	var cuts: Array[Vector2] = []
	var cursor := 0.0
	var sorted := gaps.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for gap: Vector2 in sorted:
		cuts.append(Vector2(cursor, clampf(gap.x, 0.0, length)))
		cursor = clampf(gap.y, 0.0, length)
	cuts.append(Vector2(cursor, length))
	var yellow := _mat(YELLOW, 0.6)
	var basis := Basis(Vector3.UP.cross(direction).normalized(), Vector3.UP, direction)
	for cut in cuts:
		var span := cut.y - cut.x
		if span < 0.2:
			continue
		var middle := from + direction * (cut.x + cut.y) * 0.5
		_collide(body, Vector3(0.12, RAIL_HEIGHT, span), middle + Vector3.UP * RAIL_HEIGHT * 0.5, basis)
		_mesh(body, Vector3(0.06, 0.06, span), middle + Vector3.UP * RAIL_HEIGHT, yellow, basis)
		_mesh(body, Vector3(0.04, 0.04, span), middle + Vector3.UP * RAIL_HEIGHT * 0.5, yellow, basis)
		var posts := maxi(1, ceili(span / 1.6))
		for k in posts + 1:
			var point := from + direction * (cut.x + span * k / posts)
			_mesh(body, Vector3(0.06, RAIL_HEIGHT, 0.06), point + Vector3.UP * RAIL_HEIGHT * 0.5, yellow)


## Garde-corps décoratif autour d'un toit de `size` (x, z) posé en `at`.
func _rail_ring(parent: Node3D, at: Vector3, size_: Vector2) -> void:
	var yellow := _mat(YELLOW, 0.6)
	var y := at.y + RAIL_HEIGHT
	_mesh(parent, Vector3(size_.x, 0.05, 0.05), Vector3(at.x, y, at.z + size_.y * 0.5), yellow)
	_mesh(parent, Vector3(size_.x, 0.05, 0.05), Vector3(at.x, y, at.z - size_.y * 0.5), yellow)
	_mesh(parent, Vector3(0.05, 0.05, size_.y), Vector3(at.x + size_.x * 0.5, y, at.z), yellow)
	_mesh(parent, Vector3(0.05, 0.05, size_.y), Vector3(at.x - size_.x * 0.5, y, at.z), yellow)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		_mesh(parent, Vector3(0.05, RAIL_HEIGHT, 0.05), Vector3(at.x + corner.x * size_.x * 0.5, at.y + RAIL_HEIGHT * 0.5, at.z + corner.y * size_.y * 0.5), yellow)


## Cabine vitrée de tour de contrôle (pans vitrés éclairés, toit, garde-corps,
## antennes, radôme), posée en `at`, d'emprise `size_`.
func _cab(body: StaticBody3D, at: Vector3, size_: Vector2) -> void:
	_box(body, Vector3(size_.x, 1.5, size_.y), at + Vector3(0, 0.75, 0), _mat(OLIVE))
	_mesh(body, Vector3(size_.x + 0.04, 0.7, size_.y + 0.04), at + Vector3(0, 0.85, 0), _glow(Color(0.85, 0.7, 0.45), 0.35))
	_mesh(body, Vector3(size_.x + 0.5, 0.2, size_.y + 0.5), at + Vector3(0, 1.6, 0), _mat(OLIVE_DARK))
	_mesh(body, Vector3(size_.x + 0.6, 0.12, size_.y + 0.6), at + Vector3(0, 0.0, 0), _mat(OLIVE_DARK))
	_rail_ring(body, at + Vector3(0, 1.7, 0), size_ + Vector2(0.3, 0.3))
	_antenna(body, at + Vector3(-size_.x * 0.3, 1.7, -size_.y * 0.3), 3.2)
	_antenna(body, at + Vector3(size_.x * 0.25, 1.7, -size_.y * 0.35), 2.4)
	_antenna(body, at + Vector3(0.0, 1.7, size_.y * 0.3), 3.8)
	var dome := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	dome.mesh = sphere
	dome.material_override = _mat(Color(0.75, 0.74, 0.68))
	dome.position = at + Vector3(size_.x * 0.25, 2.3, size_.y * 0.2)
	body.add_child(dome)


## Antenne fouet de `height` m, feu rouge au sommet.
func _antenna(parent: Node3D, at: Vector3, height: float) -> void:
	_cylinder(parent, 0.05, height, at + Vector3.UP * height * 0.5, _mat(DARK))
	_cylinder(parent, 0.12, 0.4, at + Vector3.UP * 0.2, _mat(OLIVE_DARK))
	_mesh(parent, Vector3(0.1, 0.1, 0.1), at + Vector3.UP * (height + 0.05), _glow(Color(1.0, 0.15, 0.1)))


## Vérin : fût, tige chromée, patin rayé jaune et noir ; arrête le passage.
func _leg(body: StaticBody3D, at: Vector3, top: float) -> void:
	_collide(body, Vector3(0.8, top, 0.8), at + Vector3(0, top * 0.5, 0))
	_cylinder(body, 0.3, top * 0.55, at + Vector3(0, top - top * 0.275, 0), _mat(OLIVE_DARK))
	_cylinder(body, 0.17, top * 0.6, at + Vector3(0, top * 0.35, 0), _mat(Color(0.7, 0.71, 0.72), 0.25))
	_mesh(body, Vector3(1.1, 0.2, 1.1), at + Vector3(0, 0.1, 0), _mat(DARK))
	_mesh(body, Vector3(1.12, 0.07, 1.12), at + Vector3(0, 0.17, 0), _mat(YELLOW))


## Conteneur ou caisse fixe : boîte de `size_` posée en `at` (au sol).
func _container(body: StaticBody3D, at: Vector3, size_: Vector3) -> void:
	_box(body, size_, at + Vector3(0, size_.y * 0.5, 0), _mat(OLIVE_DARK))
	var ribs := maxi(2, roundi(maxf(size_.x, size_.z) / 0.8))
	var long_x := size_.x >= size_.z
	for k in ribs:
		var t := (k + 0.5) / ribs - 0.5
		var offset := Vector3(t * size_.x, 0, 0) if long_x else Vector3(0, 0, t * size_.z)
		_mesh(body, Vector3(0.06, size_.y - 0.1, size_.z + 0.04) if long_x else Vector3(size_.x + 0.04, size_.y - 0.1, 0.06), at + offset + Vector3(0, size_.y * 0.5, 0), _mat(OLIVE))


## Roue : pneu, jante.
func _wheel(parent: Node3D, at: Vector3, radius: float) -> void:
	var tilt := Basis(Vector3.RIGHT, PI * 0.5)
	_cylinder(parent, radius, 0.5, at, _mat(Color(0.08, 0.08, 0.08), 0.95), tilt)
	var outward := signf(at.z) if absf(at.z) > 0.01 else 1.0
	_cylinder(parent, radius * 0.55, 0.06, at + Vector3(0, 0, outward * 0.25), _mat(OLIVE), tilt)


# --- Outils ---------------------------------------------------------------------

func _body(name_hint: String, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = name_hint
	body.collision_layer = layer
	body.collision_mask = 0
	add_child(body)
	return body


func _collide(body: StaticBody3D, size_: Vector3, at: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size_
	shape.shape = box
	shape.transform = Transform3D(basis, at)
	body.add_child(shape)


## Boîte solide : collision et maillage.
func _box(body: StaticBody3D, size_: Vector3, at: Vector3, material: Material) -> void:
	_collide(body, size_, at)
	_mesh(body, size_, at, material)


func _mesh(parent: Node3D, size_: Vector3, at: Vector3, material: Material, basis: Basis = Basis.IDENTITY) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size_
	mesh.mesh = cube
	mesh.material_override = material
	mesh.transform = Transform3D(basis, at)
	parent.add_child(mesh)
	return mesh


func _cylinder(parent: Node3D, radius: float, height: float, at: Vector3, material: Material, basis: Basis = Basis.IDENTITY) -> void:
	var mesh := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = height
	tube.radial_segments = 12
	tube.rings = 1
	mesh.mesh = tube
	mesh.material_override = material
	mesh.transform = Transform3D(basis, at)
	parent.add_child(mesh)


## Barre ronde de `from` à `to`.
func _strut(parent: Node3D, from: Vector3, to: Vector3, radius: float, material: Material) -> void:
	var axis := to - from
	var length := axis.length()
	if length < 0.01:
		return
	var up := axis / length
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var basis := Basis(side, up, side.cross(up))
	_cylinder(parent, radius, length, (from + to) * 0.5, material, basis)


## Prisme : le polygone convexe `shape` (plan u, v) extrudé le long de w, de
## `w0` à `w1` ; `axes` = [u, v, w] dans le repère du parent.
func _prism(parent: Node3D, shape: PackedVector2Array, w0: float, w1: float, axes: Array, material: Material) -> void:
	var u: Vector3 = axes[0]
	var v: Vector3 = axes[1]
	var w: Vector3 = axes[2]
	var count := shape.size()
	var center := Vector2.ZERO
	for point in shape:
		center += point
	center /= count
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low: Array[Vector3] = []
	var high: Array[Vector3] = []
	for point in shape:
		low.append(u * point.x + v * point.y + w * w0)
		high.append(u * point.x + v * point.y + w * w1)
	for i in count:
		var j := (i + 1) % count
		# Normale de la face : perpendiculaire à l'arête, vers l'extérieur.
		var edge := shape[j] - shape[i]
		var flat := Vector2(edge.y, -edge.x)
		if flat.dot((shape[i] + shape[j]) * 0.5 - center) < 0.0:
			flat = -flat
		var outward := (u * flat.x + v * flat.y).normalized()
		_triangle(tool, low[i], low[j], high[j], outward)
		_triangle(tool, low[i], high[j], high[i], outward)
	var back := -w if w1 > w0 else w
	for i in range(1, count - 1):
		_triangle(tool, low[0], low[i], low[i + 1], back)
		_triangle(tool, high[0], high[i], high[i + 1], -back)
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = material
	parent.add_child(mesh)


## Triangle tourné vers `normal` (sens horaire vu de face, convention Godot).
func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	if (b - a).cross(c - a).dot(normal) > 0.0:
		var swap := b
		b = c
		c = swap
	for point in [a, b, c]:
		tool.set_normal(normal)
		tool.add_vertex(point)


## Numéro peint sur un flanc tourné vers ±Z (`side`).
func _label(parent: Node3D, text: String, at: Vector3, side: float, pixel: float, tilt: Basis = Basis.IDENTITY) -> void:
	var label := Label3D.new()
	label.text = text
	label.pixel_size = pixel
	label.font_size = 96
	label.outline_size = 0
	label.modulate = Color(0.92, 0.92, 0.88)
	label.double_sided = false
	label.shaded = true
	label.transform = Transform3D(tilt * (Basis.IDENTITY if side > 0.0 else Basis(Vector3.UP, PI)), at)
	parent.add_child(label)


func _mat(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
	var key := "%s/%s" % [color, roughness]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = 0.15 if roughness < 0.7 else 0.0
	_materials[key] = material
	return material


func _glow(color: Color, energy: float = 1.6) -> StandardMaterial3D:
	var key := "glow/%s/%s" % [color, energy]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	_materials[key] = material
	return material

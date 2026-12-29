@tool
class_name HangarTow
extends Node3D
## Remorquage d'un convertible entre sa zone de pose et son hangar, par un
## tracteur de piste. Un opérateur qui se tient sur le disque jaune du poste
## de commande (contre le mur du hangar, `post`) lance la manœuvre : le
## tracteur quitte sa place, s'attelle au nez de l'appareil, le tire dans
## le hangar ou l'en sort, puis revient se garer. Les opérateurs à bord
## restent dans la soute et voyagent avec lui.
##
## Un ordre de décollage (ou de vol stationnaire) donné dans le hangar sort
## d'abord l'appareil, puis il décolle (`Tiltrotor.hangar`).
##
## Les points sont dans le repère du monde ; l'appareil est garé nez vers
## `inside` (de la zone de pose vers le fond du hangar).

## États de la manœuvre.
enum Phase { IDLE, HITCH, TOW, RETURN }

const GROUP := &"hangar_tows"
## Vitesses (m/s) du tracteur seul et de l'attelage.
const DRIVE_SPEED := 4.0
const TOW_SPEED := 1.8
## Avance du point d'attelage devant le centre de l'appareil (m).
const HITCH_AHEAD := 11.8
## Temps sur le poste avant que la manœuvre parte (s), rayon du poste.
const POST_DWELL := 0.8
const POST_REACH := 0.7
const CHECK_INTERVAL := 0.2
## Demi-largeur du passage de l'appareil, gardé libre (m).
const LANE_HALF_WIDTH := 10.5
## Distance (m) en deçà de laquelle un autre appareil au sol occupe la zone
## de pose.
const PAD_CLEARANCE := 12.0

## Centre de l'appareil garé sur la zone de pose, et dans le hangar.
@export var pad_point: Vector3
@export var inside_point: Vector3
## Poste de commande (disque jaune) et place du tracteur (cap : vers -Z).
@export var post: Vector3
@export var park: Vector3

var aircraft: Tiltrotor
var phase: Phase = Phase.IDLE
var tractor: Node3D

var _goal: Vector3
var _after: Callable
var _check_left: float = 0.0
var _post_time: float = 0.0
var _post_latched: bool = false
var _riders: Array[Commando] = []


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group(GROUP)
		add_to_group(QuickSave.GROUP)


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		return
	_find_aircraft.call_deferred()


## Le convertible le plus proche de la zone de pose ou du hangar (un
## hélicoptère posé là ne se remorque pas : il gêne seulement la sortie).
func _find_aircraft() -> void:
	var best := 30.0
	for node in get_tree().get_nodes_in_group(Tiltrotor.GROUP):
		var craft := node as Tiltrotor
		if craft == null or craft.airframe == Tiltrotor.Airframe.DAP:
			continue
		for point: Vector3 in [pad_point, inside_point]:
			var gap := Vector2(craft.global_position.x - point.x, craft.global_position.z - point.z).length()
			if gap < best:
				best = gap
				aircraft = craft
	if aircraft:
		aircraft.hangar = self
		# Posé sur la zone de pose : il y reviendra à cette place.
		if not holds(aircraft):
			pad_point = Vector3(aircraft.global_position.x, pad_point.y, aircraft.global_position.z)


## Vrai si l'appareil est rangé dans le hangar.
func holds(craft: Tiltrotor) -> bool:
	if craft != aircraft or craft == null:
		return false
	var at := craft.global_position
	return Vector2(at.x - inside_point.x, at.z - inside_point.z).length() < Vector2(at.x - pad_point.x, at.z - pad_point.z).length()


## Vrai si un autre appareil, au sol, occupe la zone de pose : l'appareil
## rangé ne peut pas sortir.
func pad_blocked() -> bool:
	for node in get_tree().get_nodes_in_group(Tiltrotor.GROUP):
		var craft := node as Tiltrotor
		if craft == null or craft == aircraft or craft.is_flying or craft.is_away or craft.is_inbound:
			continue
		if Vector2(craft.global_position.x - pad_point.x, craft.global_position.z - pad_point.z).length() < PAD_CLEARANCE:
			return true
	return false


## Vrai pendant l'attelage et le remorquage (le retour du tracteur à sa
## place ne gêne rien).
func is_towing() -> bool:
	return phase == Phase.HITCH or phase == Phase.TOW


## Raison pour laquelle on ne peut pas remorquer (vide : c'est possible).
## `crewed` : un opérateur est au poste (il ne gêne pas).
func tow_problem() -> String:
	if aircraft == null:
		return "pas d'appareil"
	if is_towing():
		return "remorquage en cours"
	if aircraft.is_destroyed:
		return "appareil détruit"
	if aircraft.is_flying or aircraft.is_airborne or aircraft.is_moving or aircraft.is_away or aircraft.is_inbound:
		return "appareil en vol"
	if holds(aircraft) and pad_blocked():
		return "zone de pose occupée"
	var from := aircraft.global_position
	var to := pad_point if holds(aircraft) else inside_point
	var aboard := aircraft.passengers()
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead or aboard.has(unit) or _on_post(unit):
			continue
		if _in_lane(unit.global_position, from, to):
			return "quelqu'un sur le passage"
	return ""


## Rentre ou sort l'appareil. Renvoie faux si c'est impossible.
func toggle() -> bool:
	if tow_problem() != "":
		return false
	_start(pad_point if holds(aircraft) else inside_point, Callable())
	return true


## Sort l'appareil du hangar, puis appelle `then` (décollage). Renvoie faux
## si c'est impossible.
func tow_out_then(then: Callable) -> bool:
	if not holds(aircraft) or tow_problem() != "":
		return false
	_start(pad_point, then)
	return true


func _start(goal: Vector3, then: Callable) -> void:
	_goal = Vector3(goal.x, aircraft.global_position.y, goal.z)
	_after = then
	phase = Phase.HITCH
	var going_in := goal.is_equal_approx(inside_point)
	EventBus.radio_message.emit("Tracteur de piste : « Je %s l'appareil. »" % ("rentre" if going_in else "sors"))


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or aircraft == null:
		return
	match phase:
		Phase.IDLE:
			_watch_post(delta)
		Phase.HITCH:
			if _drive_tractor(_hitch_point(), _forward(), DRIVE_SPEED, delta):
				_riders = aircraft.passengers()
				for unit in _riders:
					unit.stop()
				phase = Phase.TOW
		Phase.TOW:
			var at := aircraft.global_position
			var step := at.move_toward(_goal, TOW_SPEED * delta)
			var shift := step - at
			aircraft.global_position = step
			for unit in _riders:
				if is_instance_valid(unit) and not unit.is_dead:
					unit.global_position += shift
			_place_tractor(_hitch_point(), _forward())
			if step.is_equal_approx(_goal):
				_riders.clear()
				phase = Phase.RETURN
				EventBus.navigation_obstacle_moved.emit()
				if _after.is_valid():
					var then := _after
					_after = Callable()
					then.call()
		Phase.RETURN:
			if _drive_tractor(park, Vector3.FORWARD, DRIVE_SPEED, delta):
				phase = Phase.IDLE


## Opérateur sur le poste : la manœuvre part après `POST_DWELL` s ; il doit
## en descendre pour en relancer une.
func _watch_post(delta: float) -> void:
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var unit := _unit_on_post()
	if unit == null:
		_post_time = 0.0
		_post_latched = false
		return
	if _post_latched:
		return
	_post_time += CHECK_INTERVAL
	if _post_time < POST_DWELL:
		return
	_post_latched = true
	var problem := tow_problem()
	if problem != "":
		EventBus.radio_message.emit("%s : « Remorquage impossible : %s. »" % [unit.display_name, problem])
		return
	toggle()


func _unit_on_post() -> Commando:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and _on_post(unit):
			return unit
	return null


func _on_post(unit: Node3D) -> bool:
	var offset := unit.global_position - post
	return absf(offset.y) < 1.0 and Vector2(offset.x, offset.z).length() < POST_REACH


## Vrai si `point` est sur le passage de l'appareil de `from` à `to`.
func _in_lane(point: Vector3, from: Vector3, to: Vector3) -> bool:
	if absf(point.y - from.y) > 2.0:
		return false
	var axis := Vector2(to.x - from.x, to.z - from.z)
	var length := axis.length()
	if length < 0.1:
		return false
	axis /= length
	var rel := Vector2(point.x - from.x, point.z - from.z)
	var along := rel.dot(axis)
	var across := absf(rel.dot(Vector2(-axis.y, axis.x)))
	return along > -HITCH_AHEAD and along < length + HITCH_AHEAD and across < LANE_HALF_WIDTH


## Nez de l'appareil, côté hangar.
func _forward() -> Vector3:
	var axis := inside_point - pad_point
	axis.y = 0.0
	return axis.normalized()


func _hitch_point() -> Vector3:
	return aircraft.global_position + _forward() * HITCH_AHEAD


## Avance le tracteur vers `goal`, cap `facing` ; vrai une fois arrivé.
func _drive_tractor(goal: Vector3, facing: Vector3, speed: float, delta: float) -> bool:
	var at := tractor.global_position
	var target := Vector3(goal.x, at.y, goal.z)
	var step := at.move_toward(target, speed * delta)
	var heading := target - at
	heading.y = 0.0
	_place_tractor(step, heading.normalized() if heading.length() > 0.3 else facing)
	return step.is_equal_approx(target)


func _place_tractor(at: Vector3, facing: Vector3) -> void:
	tractor.global_position = Vector3(at.x, tractor.global_position.y, at.z)
	if facing.length() > 0.01:
		tractor.global_basis = Basis.looking_at(facing, Vector3.UP)


# --- Sauvegarde -----------------------------------------------------------------

## L'appareil garde sa place (sa propre sauvegarde) : une manœuvre en cours
## est abandonnée au chargement, le tracteur rendu à sa place.
func save_state() -> Dictionary:
	return {}


func load_state(_data: Dictionary) -> void:
	phase = Phase.IDLE
	_after = Callable()
	_riders.clear()
	_place_tractor(park, Vector3.FORWARD)


# --- Modèle ---------------------------------------------------------------------

func _build() -> void:
	var yellow := _material(Color(0.92, 0.72, 0.1), 0.6, 0.2)
	var dark := _material(Color(0.15, 0.16, 0.17), 0.7, 0.4)
	var black := _material(Color(0.06, 0.06, 0.06), 0.9, 0.0)
	var steel := _material(Color(0.45, 0.46, 0.47), 0.6, 0.6)
	var disc_color := _material(Color(1.0, 0.8, 0.1), 0.6, 0.0)
	disc_color.emission_enabled = true
	disc_color.emission = Color(1.0, 0.8, 0.1)
	disc_color.emission_energy_multiplier = 0.4
	tractor = Node3D.new()
	tractor.name = "Tractor"
	add_child(tractor)
	tractor.global_position = park
	_mesh(tractor, _box_mesh(Vector3(1.8, 0.8, 3.0)), Transform3D(Basis(), Vector3(0, 0.6, 0)), yellow)
	_mesh(tractor, _box_mesh(Vector3(1.4, 0.6, 1.0)), Transform3D(Basis(), Vector3(0, 1.3, 0.6)), dark)
	_mesh(tractor, _box_mesh(Vector3(1.9, 0.25, 0.3)), Transform3D(Basis(), Vector3(0, 0.45, -1.6)), black)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.35
		wheel.bottom_radius = 0.35
		wheel.height = 0.3
		_mesh(tractor, wheel, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(corner.x * 0.95, 0.35, corner.y * 1.0)), black)
	var bar := CylinderMesh.new()
	bar.top_radius = 0.06
	bar.bottom_radius = 0.06
	bar.height = 2.2
	_mesh(tractor, bar, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.4, 2.5)), steel)
	# Poste de commande : boîtier au mur, disque au sol.
	var panel := Node3D.new()
	panel.name = "Post"
	add_child(panel)
	panel.global_position = post
	_mesh(panel, _box_mesh(Vector3(0.5, 0.7, 0.25)), Transform3D(Basis(), Vector3(0.6, 1.3, 0)), dark)
	_mesh(panel, _box_mesh(Vector3(0.1, 0.1, 0.05)), Transform3D(Basis(), Vector3(0.6, 1.4, -0.14)), disc_color)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.4
	disc.bottom_radius = 0.4
	disc.height = 0.02
	_mesh(panel, disc, Transform3D(Basis(), Vector3(0, 0.03, 0)), disc_color)


func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _box_mesh(size: Vector3) -> BoxMesh:
	var cube := BoxMesh.new()
	cube.size = size
	return cube


func _mesh(parent: Node3D, mesh: Mesh, frame: Transform3D, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.transform = frame
	parent.add_child(instance)

@tool
class_name AircraftLift
extends HangarTow
## Ascenseur d'appareil (soute du `RequinShip`) : un plateau de `size` m qui
## monte un convertible de la soute (`inside_point`) au pont d'envol
## (`pad_point`, même x et z) ou l'y redescend. Reprend du remorquage
## (`HangarTow`) le poste de commande (disque jaune dans la soute), les
## ordres (un décollage donné dans la soute monte d'abord l'appareil) et le
## passage gardé libre : personne sur le plateau ni dessous.
##
## Vide, le plateau reste en haut, au ras du pont : le puits n'est ouvert que
## quand un appareil est descendu.

const LIFT_SPEED := 1.6
const PLATE := 0.3
const LAYER_FLOOR := 0b11

## Plateau (x, z), en m.
@export var size := Vector2(16.0, 18.0)

var plate: StaticBody3D


func _build() -> void:
	var steel := _material(Color(0.3, 0.32, 0.32), 0.85, 0.3)
	var paint := _material(Color(0.9, 0.9, 0.88), 0.8, 0.0)
	var yellow := _material(Color(0.95, 0.75, 0.1), 0.7, 0.0)
	plate = StaticBody3D.new()
	plate.name = "Plate"
	plate.collision_layer = LAYER_FLOOR
	plate.collision_mask = 0
	add_child(plate)
	plate.global_position = pad_point
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, PLATE, size.y)
	shape.shape = box
	shape.position = Vector3(0, -PLATE * 0.5, 0)
	plate.add_child(shape)
	_mesh(plate, _box_mesh(Vector3(size.x, PLATE, size.y)), Transform3D(Basis(), Vector3(0, -PLATE * 0.5, 0)), steel)
	# Aire de pose : cercle (seize segments), croix, bordure jaune.
	for k in 16:
		var angle := TAU * k / 16.0
		_mesh(plate, _box_mesh(Vector3(2.6, 0.02, 0.35)), Transform3D(Basis(Vector3.UP, -angle + PI * 0.5), Vector3(cos(angle), 0, sin(angle)) * 6.0 + Vector3.UP * 0.01), paint)
	_mesh(plate, _box_mesh(Vector3(0.6, 0.02, 6.0)), Transform3D(Basis(), Vector3(0, 0.01, 0)), paint)
	_mesh(plate, _box_mesh(Vector3(4.0, 0.02, 0.6)), Transform3D(Basis(), Vector3(0, 0.01, 0)), paint)
	for side: float in [-1.0, 1.0]:
		_mesh(plate, _box_mesh(Vector3(0.3, 0.02, size.y)), Transform3D(Basis(), Vector3(side * (size.x * 0.5 - 0.2), 0.01, 0)), yellow)
		_mesh(plate, _box_mesh(Vector3(size.x, 0.02, 0.3)), Transform3D(Basis(), Vector3(0, 0.01, side * (size.y * 0.5 - 0.2))), yellow)
	# Poste de commande, sans tracteur.
	var dark := _material(Color(0.15, 0.16, 0.17), 0.7, 0.4)
	var disc_color := _material(Color(1.0, 0.8, 0.1), 0.6, 0.0)
	disc_color.emission_enabled = true
	disc_color.emission = Color(1.0, 0.8, 0.1)
	disc_color.emission_energy_multiplier = 0.4
	var panel := Node3D.new()
	panel.name = "Post"
	add_child(panel)
	panel.global_position = post
	_mesh(panel, _box_mesh(Vector3(0.25, 0.7, 0.5)), Transform3D(Basis(), Vector3(-0.6, 1.3, 0)), dark)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.4
	disc.bottom_radius = 0.4
	disc.height = 0.02
	_mesh(panel, disc, Transform3D(Basis(), Vector3(0, 0.03, 0)), disc_color)


## Le plateau suit l'appareil trouvé (en bas s'il est garé dans la soute).
func _find_aircraft() -> void:
	super._find_aircraft()
	if aircraft:
		pad_point = Vector3(inside_point.x, pad_point.y, inside_point.z)
		aircraft.global_position = Vector3(inside_point.x, aircraft.global_position.y, inside_point.z)
	_sync_plate()


func holds(craft: Tiltrotor) -> bool:
	return craft != null and craft == aircraft and craft.global_position.y < (pad_point.y + inside_point.y) * 0.5


func _start(goal: Vector3, then: Callable) -> void:
	_goal = Vector3(aircraft.global_position.x, goal.y, aircraft.global_position.z)
	_after = then
	_riders = aircraft.passengers()
	for unit in _riders:
		unit.stop()
	phase = Phase.TOW
	var going_down := goal.y < aircraft.global_position.y
	EventBus.radio_message.emit("Ascenseur : « Je %s l'appareil. »" % ("descends" if going_down else "monte"))


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or aircraft == null:
		return
	if phase != Phase.TOW:
		phase = Phase.IDLE
		_watch_post(delta)
		return
	var at := aircraft.global_position
	var step := at.move_toward(_goal, LIFT_SPEED * delta)
	var shift := step - at
	aircraft.global_position = step
	for unit in _riders:
		if is_instance_valid(unit) and not unit.is_dead:
			unit.global_position += shift
	_sync_plate()
	if step.is_equal_approx(_goal):
		_riders.clear()
		phase = Phase.IDLE
		EventBus.navigation_obstacle_moved.emit()
		if _after.is_valid():
			var then := _after
			_after = Callable()
			then.call()


## Quelqu'un sur le plateau, ou dans le puits dessous.
func _in_lane(point: Vector3, from: Vector3, to: Vector3) -> bool:
	var rel := point - Vector3(from.x, 0.0, from.z)
	if absf(rel.x) > size.x * 0.5 + 0.5 or absf(rel.z) > size.y * 0.5 + 0.5:
		return false
	return point.y > minf(from.y, to.y) - 0.5 and point.y < maxf(from.y, to.y) + 3.0


func load_state(_data: Dictionary) -> void:
	phase = Phase.IDLE
	_after = Callable()
	_riders.clear()
	_sync_plate()


## Plateau sous l'appareil, en haut s'il n'y en a pas (ou plus : détruit,
## parti).
func _sync_plate() -> void:
	if plate == null:
		return
	var y := pad_point.y
	if aircraft and not aircraft.is_destroyed and not aircraft.is_flying and not aircraft.is_airborne and _over_plate(aircraft.global_position):
		y = clampf(aircraft.global_position.y, inside_point.y, pad_point.y)
	plate.global_position = Vector3(pad_point.x, y, pad_point.z)


func _over_plate(at: Vector3) -> bool:
	return absf(at.x - pad_point.x) < size.x * 0.5 and absf(at.z - pad_point.z) < size.y * 0.5

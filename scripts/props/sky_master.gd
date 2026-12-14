@tool
class_name SkyMaster
extends StaticBody3D
## HCA-40 Sky Master posé (`SkyMasterModel`) : corps de collision (fuselage,
## ailes, nacelles, dérives, jambes du train) dans la couche des occultants.
## Le ventre est à 3 m du sol : on passe dessous, entre les jambes du train.
## La soute est creuse : plancher praticable (couche du sol), parois et
## plafond ; portes ouvertes, on y monte à pied par la rampe avant ou la
## porte-rampe arrière, et on la traverse. Portes fermées, le nez et la
## porte arrière la bouchent.
##
## Le nez-soute et la porte-rampe arrière s'ouvrent et se ferment en
## `OPEN_TIME` s (`open_cargo`, `close_cargo`), ou sont réglés d'emblée
## (`cargo_open`, `rear_open`). Les rampes deviennent praticables une fois
## au sol et cessent de l'être dès qu'elles se relèvent ; la navigation est
## recalculée à chaque fois. Un `TriggerZone` qui le désigne (pupitre d'une
## carte d'essai) ouvre la soute si elle est fermée, la ferme sinon.

const LAYER_FLOOR := 1 << 0
const LAYER_OCCLUDERS := 1 << 1
const OPEN_TIME := 6.0
## Bas du fuselage (dessous du ventre), haut du dos.
const BELLY := 3.0
const BACK := 10.0
## Demi-largeur du fuselage, de la praticable des rampes.
const HULL_HALF := 6.5
const RAMP_HALF := 3.6
## Avant du nez, épaisseur des portes fermées.
const NOSE_TIP := -27.0
const DOOR_THICK := 0.6

@export_range(0.0, 1.0) var cargo_open: float = 0.0:
	set(value):
		cargo_open = value
		if model:
			model.cargo_open = value
@export_range(0.0, 1.0) var rear_open: float = 0.0:
	set(value):
		rear_open = value
		if model:
			model.rear_open = value

## Objectif accompli quand la soute a fini de s'ouvrir.
@export var open_objective: StringName = &""

var model: SkyMasterModel
var _tween: Tween
## Sols des rampes, bouchons du nez et de l'arrière (portes fermées).
var _nose_floor: StaticBody3D
var _rear_floor: StaticBody3D
var _nose_plug: StaticBody3D
var _rear_plug: StaticBody3D


func _ready() -> void:
	for child in get_children():
		child.free()
	model = SkyMasterModel.new()
	model.name = "Model"
	add_child(model)
	model.cargo_open = cargo_open
	model.rear_open = rear_open
	collision_layer = LAYER_OCCLUDERS
	collision_mask = 0
	for box: AABB in hull_boxes():
		_add_box(self, box)
	_build_floors()
	_apply_doors(cargo_open >= 1.0, rear_open >= 1.0)


## Volumes de collision du fuselage, soute exceptée (repère de l'appareil).
static func hull_boxes() -> Array[AABB]:
	var floor_y := SkyMasterModel.HOLD_FLOOR
	var top := SkyMasterModel.HOLD_TOP
	var half := SkyMasterModel.HOLD_HALF
	var front := SkyMasterModel.HOLD_FRONT
	var back := SkyMasterModel.HOLD_BACK
	var boxes: Array[AABB] = [
		# Dessous du plancher, plafond.
		AABB(Vector3(-half, BELLY, front), Vector3(half * 2.0, floor_y - 0.05 - BELLY, back - front)),
		AABB(Vector3(-half, top, front), Vector3(half * 2.0, BACK - top, back - front)),
		# Atterrisseur avant.
		AABB(Vector3(-0.9, 0.0, -19.3), Vector3(1.8, BELLY, 1.6)),
	]
	for side: float in [-1.0, 1.0]:
		# Parois de la soute (flancs du fuselage).
		var inner := half if side > 0.0 else -HULL_HALF
		boxes.append(AABB(Vector3(inner, BELLY, front), Vector3(HULL_HALF - half, BACK - BELLY, back - front)))
		# Aile, train principal, nacelle basse, dérive.
		var x0: float = HULL_HALF if side > 0.0 else -22.5
		boxes.append(AABB(Vector3(x0, 3.6, -10.0), Vector3(16.0, 3.4, 28.0)))
		boxes.append(AABB(Vector3(side * SkyMasterModel.MAIN_GEAR_X - 1.4, 0.0, -1.9), Vector3(2.8, BELLY, 7.2)))
		boxes.append(AABB(Vector3(side * 17.0 - 3.3, 2.3, -9.0), Vector3(6.6, 3.4, 14.5)))
		boxes.append(AABB(Vector3(side * 22.8 - 0.6, 1.4, 1.0), Vector3(1.2, 13.0, 13.8)))
	return boxes


## Bout au sol d'une rampe : `-1` vers l'avant, `1` vers l'arrière.
static func ramp_foot(direction: float) -> float:
	var hinge := SkyMasterModel.HOLD_FRONT if direction < 0.0 else SkyMasterModel.HOLD_BACK
	var length := SkyMasterModel.NOSE_RAMP.x if direction < 0.0 else SkyMasterModel.REAR_RAMP.x
	var floor_y := SkyMasterModel.HOLD_FLOOR
	return hinge + direction * sqrt(length * length - floor_y * floor_y)


## Le point `at` (repère de l'appareil) est-il dans la soute ?
static func in_hold(at: Vector3) -> bool:
	return absf(at.x) <= SkyMasterModel.HOLD_HALF and at.z >= SkyMasterModel.HOLD_FRONT and at.z <= SkyMasterModel.HOLD_BACK and at.y >= SkyMasterModel.HOLD_FLOOR - 0.5


func _build_floors() -> void:
	var floor_y := SkyMasterModel.HOLD_FLOOR
	var half := SkyMasterModel.HOLD_HALF
	var front := SkyMasterModel.HOLD_FRONT
	var back := SkyMasterModel.HOLD_BACK
	var faces := PackedVector3Array()
	_floor_quad(faces, Vector3(-half, floor_y, front), Vector3(half, floor_y, front), Vector3(half, floor_y, back), Vector3(-half, floor_y, back))
	_floor_body("HoldFloor", faces)
	var nose := PackedVector3Array()
	var tip := ramp_foot(-1.0)
	_floor_quad(nose, Vector3(-RAMP_HALF, 0.0, tip), Vector3(RAMP_HALF, 0.0, tip), Vector3(RAMP_HALF, floor_y, front), Vector3(-RAMP_HALF, floor_y, front))
	_nose_floor = _floor_body("NoseRampFloor", nose)
	var rear := PackedVector3Array()
	tip = ramp_foot(1.0)
	_floor_quad(rear, Vector3(-RAMP_HALF, floor_y, back), Vector3(RAMP_HALF, floor_y, back), Vector3(RAMP_HALF, 0.0, tip), Vector3(-RAMP_HALF, 0.0, tip))
	_rear_floor = _floor_body("RearRampFloor", rear)
	# Portes fermées : le nez (jusqu'à sa pointe) et la porte arrière.
	_nose_plug = _plug("NosePlug", AABB(Vector3(-HULL_HALF + 0.5, BELLY + 0.4, NOSE_TIP), Vector3(HULL_HALF * 2.0 - 1.0, 5.5, front - NOSE_TIP)))
	_rear_plug = _plug("RearPlug", AABB(Vector3(-half, BELLY, back - DOOR_THICK), Vector3(half * 2.0, BACK - BELLY, DOOR_THICK)))


## Quadrilatère d'un sol, face praticable vers le haut (sens horaire vu
## d'en haut : la navigation ne marche que sur l'avant des faces).
static func _floor_quad(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for tri: Array in [[a, b, c], [a, c, d]]:
		var p: Vector3 = tri[0]
		var q: Vector3 = tri[1]
		var r: Vector3 = tri[2]
		if (q - p).cross(r - p).y > 0.0:
			faces.append_array([p, r, q])
		else:
			faces.append_array([p, q, r])


func _floor_body(body_name: String, faces: PackedVector3Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = LAYER_FLOOR
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var mesh := ConcavePolygonShape3D.new()
	mesh.backface_collision = true
	mesh.set_faces(faces)
	shape.shape = mesh
	body.add_child(shape)
	add_child(body)
	return body


func _plug(body_name: String, box: AABB) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_mask = 0
	_add_box(body, box)
	add_child(body)
	return body


static func _add_box(body: Node3D, box: AABB) -> void:
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = box.size
	shape.shape = box_shape
	shape.position = box.get_center()
	body.add_child(shape)


## Rampes praticables (au sol) ou portes fermées, à l'avant et à l'arrière.
func _apply_doors(nose_down: bool, rear_down: bool) -> void:
	if _nose_floor == null:
		return
	_nose_floor.collision_layer = LAYER_FLOOR if nose_down else 0
	_nose_plug.collision_layer = 0 if nose_down else LAYER_OCCLUDERS
	_rear_floor.collision_layer = LAYER_FLOOR if rear_down else 0
	_rear_plug.collision_layer = 0 if rear_down else LAYER_OCCLUDERS
	if is_inside_tree() and not Engine.is_editor_hint():
		EventBus.navigation_obstacle_moved.emit()


## Vrai si les deux rampes sont au sol (on entre à pied dans la soute).
func ramps_down() -> bool:
	return _nose_floor != null and _nose_floor.collision_layer != 0


## Ouvre le nez-soute (puis la rampe avant) et la porte-rampe arrière.
func open_cargo() -> void:
	_animate(1.0)
	_tween.chain().tween_callback(_apply_doors.bind(true, true))


## Referme : les rampes cessent d'être praticables dès qu'elles se relèvent.
func close_cargo() -> void:
	_apply_doors(false, false)
	_animate(0.0)


## Pupitre (`TriggerZone`) : ouvre ou ferme la soute.
func trigger(_zone: Node) -> void:
	if cargo_open < 0.5:
		open_cargo()
		_tween.chain().tween_callback(_opened)
	else:
		close_cargo()


func _opened() -> void:
	if open_objective != &"":
		EventBus.objective_completed.emit(open_objective)


func _animate(goal: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "cargo_open", goal, OPEN_TIME * absf(goal - cargo_open))
	_tween.tween_property(self, "rear_open", goal, OPEN_TIME * 0.7 * absf(goal - rear_open))

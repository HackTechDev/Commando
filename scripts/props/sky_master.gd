@tool
class_name SkyMaster
extends StaticBody3D
## HCA-40 Sky Master posé (`SkyMasterModel`) : corps de collision (fuselage,
## ailes, nacelles, dérives, jambes du train) dans la couche des occultants.
## Le ventre est à 3 m du sol : on passe dessous, entre les jambes du train.
## Le nez-soute et la porte-rampe arrière s'ouvrent et se ferment en
## `OPEN_TIME` s (`open_cargo`, `close_cargo`), ou sont réglés d'emblée
## (`cargo_open`, `rear_open`). Un `TriggerZone` qui le désigne (pupitre
## d'une carte d'essai) ouvre la soute si elle est fermée, la ferme sinon.

const LAYER_OCCLUDERS := 1 << 1
const OPEN_TIME := 6.0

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
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = box.size
		shape.shape = box_shape
		shape.position = box.get_center()
		add_child(shape)


## Volumes de collision (repère de l'appareil).
static func hull_boxes() -> Array[AABB]:
	var boxes: Array[AABB] = [
		# Fuselage (du nez à la queue), au-dessus du passage sous le ventre.
		AABB(Vector3(-6.5, 3.0, -26.5), Vector3(13.0, 7.0, 48.0)),
		# Atterrisseur avant.
		AABB(Vector3(-0.9, 0.0, -19.3), Vector3(1.8, 3.0, 1.6)),
	]
	for side: float in [-1.0, 1.0]:
		var x0: float = 6.5 if side > 0.0 else -22.5
		boxes.append(AABB(Vector3(x0, 3.6, -10.0), Vector3(16.0, 3.4, 28.0)))
		# Train principal, nacelle basse, dérive.
		boxes.append(AABB(Vector3(side * SkyMasterModel.MAIN_GEAR_X - 1.4, 0.0, -1.9), Vector3(2.8, 3.0, 7.2)))
		boxes.append(AABB(Vector3(side * 17.0 - 3.3, 2.3, -9.0), Vector3(6.6, 3.4, 14.5)))
		boxes.append(AABB(Vector3(side * 22.8 - 0.6, 1.4, 1.0), Vector3(1.2, 13.0, 13.8)))
	return boxes


## Ouvre le nez-soute (puis la rampe avant) et la porte-rampe arrière.
func open_cargo() -> void:
	_animate(1.0)


func close_cargo() -> void:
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

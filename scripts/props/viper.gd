@tool
class_name Viper
extends StaticBody3D
## Viper (blindé lourd à coupole, `ViperModel`) posé en décor : obstacle
## (caisse, cou, plateau, bras et roues ; la navigation le contourne et
## passe sous le plateau), coupole qui balaie lentement de part et d'autre
## de l'axe si `sweep`. Pas encore conduit ni armé.

## Couche des obstacles qui arrêtent les balles et masquent la vue.
const LAYER_OCCLUDERS := 0b10
## Balayage de la coupole : amplitude (rad) et période (s) ; site des canons.
const SWEEP_ARC := 0.7
const SWEEP_PERIOD := 24.0
const SWEEP_PITCH := 0.08

@export var livery: ViperModel.Livery = ViperModel.Livery.DESERT:
	set(value):
		livery = value
		if model:
			model.livery = value
@export var sweep: bool = true

var model: ViperModel
var _time: float = 0.0


func _ready() -> void:
	model = ViperModel.new()
	model.name = "Model"
	model.livery = livery
	add_child(model)
	if Engine.is_editor_hint():
		set_process(false)
		return
	collision_layer = LAYER_OCCLUDERS
	collision_mask = 0
	# Caisse avant (sans le glacis), poste, épaulements.
	_add_box(AABB(Vector3(-2.8, 2.0, -8.7), Vector3(5.6, 4.0, 11.1)))
	_add_box(AABB(Vector3(-2.8, 6.0, -4.6), Vector3(5.6, 1.9, 6.2)))
	for s: float in [-1.0, 1.0]:
		_add_box(AABB(Vector3(minf(s * 2.6, s * 5.1), 3.6, -8.5), Vector3(2.5, 2.4, 4.5)))
	# Cou.
	_add_box(AABB(Vector3(-2.5, 7.9, -1.0), Vector3(5.0, 1.8, 6.6)))
	# Plateau arrière (on passe dessous), garde-boue.
	_add_box(AABB(Vector3(-3.0, 3.2, 1.4), Vector3(6.0, 1.9, 12.9)))
	for s: float in [-1.0, 1.0]:
		for z: float in [2.1, 12.95]:
			_add_box(AABB(Vector3(minf(s * 3.0, s * 6.2), 3.7, z - 0.85), Vector3(3.2, 1.3, 1.7)))
	# Roues avant et paires arrière, bras avant.
	for hub: Vector2 in ViperModel.FRONT_WHEELS:
		for s: float in [-1.0, 1.0]:
			var r := ViperModel.FRONT_RADIUS
			_add_box(AABB(Vector3(s * hub.x - 0.5, 0.0, hub.y - r), Vector3(1.0, r * 2.0, r * 2.0)))
	for z: float in ViperModel.REAR_AXLES:
		for s: float in [-1.0, 1.0]:
			var r := ViperModel.REAR_RADIUS
			_add_box(AABB(Vector3(s * ViperModel.REAR_TRACK - 0.96, 0.0, z - r), Vector3(1.92, r * 2.0, r * 2.0)))
	for s: float in [-1.0, 1.0]:
		var tip := ViperModel.ARM_TIP
		_add_box(AABB(Vector3(minf(s * 3.0, s * 4.7), 1.4, tip.z - 0.6), Vector3(1.7, 3.0, 4.0)))
	set_process(sweep)


func _process(delta: float) -> void:
	_time += delta
	model.aim(sin(_time * TAU / SWEEP_PERIOD) * SWEEP_ARC, SWEEP_PITCH)


func _add_box(box: AABB) -> void:
	var shape := CollisionShape3D.new()
	var cube := BoxShape3D.new()
	cube.size = box.size
	shape.shape = cube
	shape.position = box.get_center()
	add_child(shape)

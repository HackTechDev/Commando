@tool
class_name FlightLog
extends Node3D
## Registre des vols posé sur un bureau : un opérateur qui passe à
## `REACH` m le prend. Il compte comme des documents (`Commando.has_documents`,
## à rapporter à bord du convertible : `Tiltrotor.documents_objective`), et
## remplit `objective_id` s'il y en a un.
##
## Repère : sur le plateau du bureau.

const REACH := 1.3
const CHECK_INTERVAL := 0.25

@export var objective_id: StringName = &""

var taken: bool = false
var _check_left: float = 0.0
var _book: MeshInstance3D


func _ready() -> void:
	for child in get_children():
		child.queue_free()
	var cover := StandardMaterial3D.new()
	cover.albedo_color = Color(0.45, 0.12, 0.1)
	_book = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.32, 0.06, 0.45)
	_book.mesh = mesh
	_book.material_override = cover
	_book.position = Vector3(0, 0.03, 0)
	add_child(_book)
	if not Engine.is_editor_hint():
		add_to_group(QuickSave.GROUP)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or taken:
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and unit.global_position.distance_to(global_position) <= REACH + 0.9:
			_take(unit)
			return


func _take(unit: Commando) -> void:
	taken = true
	_book.visible = false
	unit.has_documents = true
	unit.flash_message("Registre des vols récupéré")
	EventBus.unit_ammo_changed.emit(unit)
	if objective_id != &"":
		EventBus.objective_completed.emit(objective_id)


func save_state() -> Dictionary:
	return {"taken": taken}


func load_state(data: Dictionary) -> void:
	taken = data.get("taken", false)
	_book.visible = not taken

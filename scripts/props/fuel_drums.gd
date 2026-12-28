@tool
class_name FuelDrums
extends Node3D
## Palette de fûts de kérosène (`count` fûts verts à bande jaune) : une
## explosion qui l'atteint (`Explosion`, groupe des véhicules) la fait
## sauter à son tour, plus fort et plus loin, et il ne reste que la palette
## noircie.
##
## Repère : au sol, au milieu de la palette.

const LAYER_SOLID := 0b10
const BLAST_RADIUS := 7.0
const BLAST_DAMAGE := 160.0
const BLAST_NOISE := 70.0
const DRUM_RADIUS := 0.42
const DRUM_HEIGHT := 1.2

@export_range(1, 9) var count: int = 6

var exploded: bool = false
var _drums: Node3D


func _ready() -> void:
	for child in get_children():
		child.queue_free()
	var pallet := StandardMaterial3D.new()
	pallet.albedo_color = Color(0.4, 0.3, 0.2)
	_mesh(self, _box(Vector3(2.8, 0.15, 2.0)), Vector3(0, 0.075, 0), pallet)
	_drums = Node3D.new()
	_drums.name = "Drums"
	add_child(_drums)
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.2, 0.34, 0.22)
	green.metallic = 0.4
	var band := StandardMaterial3D.new()
	band.albedo_color = Color(0.95, 0.75, 0.1)
	for k in count:
		var at := Vector3(-0.95 + (k % 3) * 0.95, 0.15, -0.45 + (k / 3) * 0.95)
		var drum := CylinderMesh.new()
		drum.top_radius = DRUM_RADIUS
		drum.bottom_radius = DRUM_RADIUS
		drum.height = DRUM_HEIGHT
		_mesh(_drums, drum, at + Vector3.UP * DRUM_HEIGHT * 0.5, green)
		var ring := CylinderMesh.new()
		ring.top_radius = DRUM_RADIUS + 0.01
		ring.bottom_radius = DRUM_RADIUS + 0.01
		ring.height = 0.12
		_mesh(_drums, ring, at + Vector3.UP * DRUM_HEIGHT * 0.7, band)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = LAYER_SOLID
	body.collision_mask = 0
	add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.8, DRUM_HEIGHT + 0.15, 2.0)
	shape.shape = box
	shape.position = Vector3(0, (DRUM_HEIGHT + 0.15) * 0.5, 0)
	body.add_child(shape)
	if not Engine.is_editor_hint():
		add_to_group(Explosion.VEHICLES_GROUP)
		add_to_group(QuickSave.GROUP)


func blast(at: Vector3, radius: float) -> void:
	if exploded or at.distance_to(global_position + Vector3.UP * 0.7) > radius + 1.2:
		return
	exploded = true
	_drums.visible = false
	# Les fûts sautent un instant après : l'explosion ne se rappelle pas
	# elle-même pendant qu'elle parcourt le groupe.
	_detonate.call_deferred()


func _detonate() -> void:
	EventBus.radio_message.emit("Les fûts de kérosène s'embrasent !")
	Explosion.detonate(get_parent(), global_position + Vector3.UP * 0.8, BLAST_RADIUS, BLAST_DAMAGE, BLAST_NOISE)


func save_state() -> Dictionary:
	return {"exploded": exploded}


func load_state(data: Dictionary) -> void:
	exploded = data.get("exploded", false)
	_drums.visible = not exploded


func _box(size: Vector3) -> BoxMesh:
	var cube := BoxMesh.new()
	cube.size = size
	return cube


func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)

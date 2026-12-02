@tool
class_name LowWall
extends StaticBody3D
## Muret qu'on enjambe : il arrête la marche (et les balles comme la vue
## d'une unité accroupie derrière), mais des liens de navigation
## (`TraversalLink`) le traversent tous les `link_spacing` mètres. Centré sur
## son origine, sa longueur suit X.

@export var length: float = 4.0:
	set(value):
		length = value
		_rebuild()
@export var height: float = 1.0:
	set(value):
		height = value
		_rebuild()
@export var thickness: float = 0.3:
	set(value):
		thickness = value
		_rebuild()
@export var link_spacing: float = 2.0
## Distance des extrémités des liens à l'axe du muret.
@export var link_reach: float = 0.8
## Texture (chemin relatif au dossier de textures externe, `TextureLibrary`).
@export var texture: String = "tex_ctp1/bricks_g_1.jpg"

const GROUP := &"low_walls"
## Couleur des gravats.
const RUBBLE_COLOR := Color(0.62, 0.56, 0.5)

## Écrasé par un blindé lourd (`crush`) : plus de forme, plus de passages.
var is_broken: bool = false


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	if not Engine.is_editor_hint():
		add_to_group(GROUP)
		add_to_group(QuickSave.GROUP)
	_rebuild()


## Écrasé par un véhicule venant de `from` : gravats, fracas.
func crush(from: Vector3) -> void:
	if is_broken:
		return
	var box := global_transform * AABB(Vector3(-length * 0.5, 0.0, -thickness * 0.5), Vector3(length, height, thickness))
	Debris.burst(get_parent(), box, from, RUBBLE_COLOR, 18)
	_set_broken(true)


func _set_broken(broken: bool) -> void:
	if broken == is_broken:
		return
	is_broken = broken
	_rebuild()
	EventBus.navigation_obstacle_moved.emit()


## Sauvegarde rapide (`QuickSave`) : muret debout ou écrasé.
func save_state() -> Dictionary:
	return {"broken": is_broken}


func load_state(data: Dictionary) -> void:
	_set_broken(data.get("broken", false))


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		if child.name.begins_with("Link") or child.name in [&"Shape", &"Mesh"]:
			remove_child(child)
			child.queue_free()
	# Écrasé : hors des couches lues par la navigation, plus rien à bâtir.
	collision_layer = 0 if is_broken else 2
	if is_broken:
		return
	var size := Vector3(length, height, thickness)
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = height * 0.5
	add_child(shape)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.72, 0.66, 0.6)
	material.roughness = 0.95
	material.uv1_scale = Vector3(0.9, 0.9, 0.9)
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not texture.is_empty():
		material.set_meta(&"albedo_source", texture)
	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	box_mesh.material = material
	mesh.mesh = box_mesh
	mesh.position.y = height * 0.5
	add_child(mesh)
	if Engine.is_editor_hint():
		return
	var ends := link_ends()
	for i in ends.size():
		var link := TraversalLink.new()
		link.name = "Link%d" % i
		link.kind = TraversalLink.Kind.VAULT
		link.height = height
		link.start_position = ends[i][0]
		link.end_position = ends[i][1]
		add_child(link)


## Extrémités, dans le repère du nœud, des passages (`TraversalLink`) que
## le jeu crée ici ; la vérification de l'éditeur de mission s'en sert aussi.
func link_ends() -> Array[PackedVector3Array]:
	var ends: Array[PackedVector3Array] = []
	var count := maxi(1, int(length / link_spacing))
	for i in count:
		var x := (float(i) + 0.5) / count * length - length * 0.5
		ends.append(PackedVector3Array([Vector3(x, 0.0, link_reach), Vector3(x, 0.0, -link_reach)]))
	return ends

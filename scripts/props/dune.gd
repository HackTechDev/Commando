@tool
class_name Dune
extends Node3D
## Relief : dune allongée aux pentes douces, de `length` m le long de son
## axe X, `width` m de large, `height` m de haut, arrondie aux deux bouts.
## Tout le dessus est un sol (marche, navigation ; l'aéroglisseur passe
## par-dessus, `Hovercraft`) ; sa masse arrête la vue et les balles de part
## et d'autre : une sentinelle ne voit pas ce qui se passe derrière.
##
## Repère : centrée sur l'origine, au sol. Profil en demi-cosinus de la
## crête au pied, comme `Hill`.

## Relief que les gros engins franchissent au lieu de le contourner.
const GROUP := &"relief"
const LAYER := 0b11
## Pas du maillage (m) ; le pied s'enfonce un peu sous le sol.
const CELL := 1.5
const SKIRT := 0.15

@export var length: float = 60.0:
	set(value):
		length = maxf(value, 4.0)
		_queue_rebuild()
@export var width: float = 36.0:
	set(value):
		width = maxf(value, 4.0)
		_queue_rebuild()
@export var height: float = 2.5:
	set(value):
		height = maxf(value, 0.2)
		_queue_rebuild()
@export var color := Color(0.78, 0.72, 0.55):
	set(value):
		color = value
		_queue_rebuild()
@export var texture: String = "tex_nature/dirt002.png":
	set(value):
		texture = value
		_queue_rebuild()

var _rebuild_queued: bool = false


func _ready() -> void:
	_build()


func _queue_rebuild() -> void:
	if not is_node_ready() or _rebuild_queued:
		return
	_rebuild_queued = true
	_rebuild.call_deferred()


func _rebuild() -> void:
	_rebuild_queued = false
	for child in get_children():
		if child.owner == null:
			remove_child(child)
			child.queue_free()
	_build()


## Hauteur de la dune (m) au point `local` (x, z) de son repère.
func height_at(local: Vector2) -> float:
	var half := width * 0.5
	var reach := maxf(length * 0.5 - half, 0.0)
	var distance := Vector2(maxf(absf(local.x) - reach, 0.0), local.y).length()
	if distance >= half:
		return 0.0
	return height * 0.5 * (1.0 + cos(PI * distance / half))


## Pente la plus forte (degrés), à mi-flanc.
func max_slope() -> float:
	return rad_to_deg(atan(height * PI / width))


func _build() -> void:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = LAYER
	body.collision_mask = 0
	body.add_to_group(GROUP)
	add_child(body)
	var mesh := _surface()
	var instance := MeshInstance3D.new()
	instance.name = "Mesh"
	instance.mesh = mesh
	instance.material_override = _material()
	body.add_child(instance)
	var shape := CollisionShape3D.new()
	var faces := ConcavePolygonShape3D.new()
	faces.set_faces(mesh.get_faces())
	shape.shape = faces
	body.add_child(shape)


func _surface() -> ArrayMesh:
	var columns := maxi(2, ceili(length / CELL))
	var rows := maxi(2, ceili(width / CELL))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for row in rows + 1:
		for column in columns + 1:
			var at := Vector2(lerpf(-length * 0.5, length * 0.5, float(column) / columns), lerpf(-width * 0.5, width * 0.5, float(row) / rows))
			var y := height_at(at)
			tool.add_vertex(Vector3(at.x, y if y > 0.0 else -SKIRT, at.y))
	for row in rows:
		for column in columns:
			var a := row * (columns + 1) + column
			var b := a + 1
			var c := a + columns + 1
			var d := c + 1
			for index: int in [a, b, d, a, d, c]:
				tool.add_index(index)
	tool.generate_normals()
	return tool.commit()


func _material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3(0.3, 0.3, 0.3)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if not texture.is_empty():
		material.set_meta(&"albedo_source", texture)
	return material

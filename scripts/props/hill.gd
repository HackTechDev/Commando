@tool
class_name Hill
extends Node3D
## Relief : colline ronde aux pentes douces, de `height` m, avec un replat
## au sommet (`plateau`). Tout le dessus est un sol où l'on marche et où
## l'on roule (la navigation le suit, les véhicules épousent la pente) ; sa
## masse arrête la vue et les balles de part et d'autre.
##
## Repère : centrée sur l'origine, au sol. Le profil descend du replat au
## pied en demi-cosinus : pente nulle en haut et en bas, la plus forte à
## mi-pente (`max_slope`), à garder sous celle de la navigation.

## Sol (marche, clics) et obstacle (vue, balles), comme `Terrace`.
const LAYER := 0b11
## Finesse du maillage : anneaux du replat au pied, quartiers.
const RINGS := 14
const SEGMENTS := 48
## Le pied s'enfonce un peu sous le sol (pas de liseré au raccord).
const SKIRT := 0.15

## Rayon au pied, rayon du replat du sommet, hauteur (m).
@export var radius: float = 30.0:
	set(value):
		radius = maxf(value, 1.0)
		_queue_rebuild()
@export var plateau: float = 7.0:
	set(value):
		plateau = maxf(value, 0.0)
		_queue_rebuild()
@export var height: float = 6.0:
	set(value):
		height = maxf(value, 0.1)
		_queue_rebuild()
@export var color := Color(0.58, 0.55, 0.44):
	set(value):
		color = value
		_queue_rebuild()
## Texture du sol (chemin dans le dossier des textures, voir
## `assets/TEXTURES.md`) ; vide : couleur seule.
@export var texture: String = "tex_nature/dirt002.png":
	set(value):
		texture = value
		_queue_rebuild()

var _rebuild_queued: bool = false


func _ready() -> void:
	_build()


## Réglage changé dans l'éditeur (inspecteur, annulation) : reconstruit.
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
	update_gizmos()


## Hauteur de la colline (m) à `distance` m de son axe.
func height_at(distance: float) -> float:
	return profile(distance, radius, plateau, height)


## Profil : `height_` sur le replat, 0 au-delà du pied, demi-cosinus entre
## les deux.
static func profile(distance: float, radius_: float, plateau_: float, height_: float) -> float:
	var top := minf(plateau_, radius_ - 0.5)
	if distance <= top:
		return height_
	if distance >= radius_:
		return 0.0
	return height_ * 0.5 * (1.0 + cos(PI * (distance - top) / (radius_ - top)))


## Pente la plus forte (degrés), à mi-pente.
func max_slope() -> float:
	var run := radius - minf(plateau, radius - 0.5)
	return rad_to_deg(atan(height * PI / (2.0 * run)))


func _build() -> void:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = LAYER
	body.collision_mask = 0
	# Relief que les gros engins franchissent (`Dune.GROUP`).
	body.add_to_group(&"relief")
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


## Dessus de la colline : éventail sur le replat, anneaux jusqu'au pied.
func _surface() -> ArrayMesh:
	var top := minf(plateau, radius - 0.5)
	# Rayons des anneaux : le bord du replat, puis des pas égaux.
	var radii: Array[float] = []
	if top > 0.01:
		radii.append(top)
	for ring in range(1, RINGS + 1):
		radii.append(lerpf(top, radius, float(ring) / RINGS))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	tool.add_vertex(Vector3(0, height, 0))
	for ring in radii.size():
		var last := ring == radii.size() - 1
		for segment in SEGMENTS:
			var angle := TAU * segment / SEGMENTS
			var y := -SKIRT if last else height_at(radii[ring])
			tool.add_vertex(Vector3(cos(angle) * radii[ring], y, sin(angle) * radii[ring]))
	for segment in SEGMENTS:
		var next := (segment + 1) % SEGMENTS
		tool.add_index(0)
		tool.add_index(1 + segment)
		tool.add_index(1 + next)
	for ring in radii.size() - 1:
		var inner := 1 + ring * SEGMENTS
		var outer := inner + SEGMENTS
		for segment in SEGMENTS:
			var next := (segment + 1) % SEGMENTS
			tool.add_index(inner + segment)
			tool.add_index(outer + next)
			tool.add_index(inner + next)
			tool.add_index(inner + segment)
			tool.add_index(outer + segment)
			tool.add_index(outer + next)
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

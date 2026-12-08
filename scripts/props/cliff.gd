@tool
class_name Cliff
extends Node3D
## Relief : falaise, massif rocheux à pic de `height` m sur une emprise
## `size`. Son dessus est un replat où l'on marche, mais aucune pente n'y
## mène : on y monte au grappin (`GrapnelRope`) ou à l'échelle. Ses flancs
## arrêtent le passage, la vue et les balles ; l'aéroglisseur et les
## véhicules la contournent.
##
## Repère : centrée sur l'origine, au sol. Les flancs sont taillés à
## facettes (irréguliers d'une `seed` à l'autre), en retrait vers le haut ;
## des éboulis en habillent le pied. La collision est une boîte : celle du
## replat.

const LAYER := 0b11
## Écart (m) entre deux points du contour, débord des facettes au pied.
const FACET := 3.0
const BULGE := 3.2
## Retrait (m) le plus fort du bord du replat, par endroits.
const NOTCH := 2.2

@export var size := Vector2(40.0, 30.0):
	set(value):
		size = value.max(Vector2(4.0, 4.0))
		_queue_rebuild()
@export var height: float = 8.0:
	set(value):
		height = maxf(value, 1.0)
		_queue_rebuild()
@export var seed: int = 1:
	set(value):
		seed = value
		_queue_rebuild()
@export var color := Color(0.36, 0.33, 0.3):
	set(value):
		color = value
		_queue_rebuild()
@export var top_color := Color(0.47, 0.46, 0.36):
	set(value):
		top_color = value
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


## Hauteur du replat sous (x, z) du monde, ou -INF hors de la falaise.
func top_at(point: Vector3) -> float:
	var local := to_local(point)
	if absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.y * 0.5:
		return global_position.y + height
	return -INF


func _build() -> void:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = LAYER
	body.collision_mask = 0
	add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, height, size.y)
	shape.shape = box
	shape.position.y = height * 0.5
	body.add_child(shape)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	# Contour du replat, puis trois ceintures de plus en plus larges vers
	# le pied, chacune bosselée.
	var rim := _outline()
	# Bord ébréché : chaque point recule plus ou moins vers l'intérieur
	# (jamais au-delà de la boîte de collision).
	for i in rim.size():
		var inward := -Vector3(rim[i].x, 0.0, rim[i].z).normalized()
		rim[i] += inward * NOTCH * rng.randf() + Vector3.UP * rng.randf_range(-0.5, 0.3)
	var rings: Array[PackedVector3Array] = []
	for level in 4:
		var share := level / 3.0
		var ring := PackedVector3Array()
		for point in rim:
			var out := Vector3(point.x, 0.0, point.z).normalized()
			var bulge := 0.0 if level == 0 else BULGE * share * rng.randf_range(0.3, 1.0)
			var y := point.y * (1.0 - share)
			if level == 1 or level == 2:
				y += rng.randf_range(-0.12, 0.12) * height
			ring.append(Vector3(point.x, y, point.z) + out * bulge)
		rings.append(ring)
	var rock := SurfaceTool.new()
	rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	for level in 3:
		var upper := rings[level]
		var lower := rings[level + 1]
		for i in upper.size():
			var j := (i + 1) % upper.size()
			_facet(rock, upper[i], upper[j], lower[j])
			_facet(rock, upper[i], lower[j], lower[i])
	var walls := MeshInstance3D.new()
	walls.name = "Walls"
	walls.mesh = rock.commit()
	walls.material_override = _material(color)
	body.add_child(walls)
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rim.size():
		var j := (i + 1) % rim.size()
		for point: Vector3 in [Vector3(0, height, 0), rim[j], rim[i]]:
			cap.set_normal(Vector3.UP)
			cap.add_vertex(point)
	var top := MeshInstance3D.new()
	top.name = "Top"
	top.mesh = cap.commit()
	top.material_override = _material(top_color)
	body.add_child(top)
	# Éboulis au pied.
	var count := int((size.x + size.y) / 2.5)
	for k in count:
		var along := rng.randf()
		var edge := rim[int(along * rim.size()) % rim.size()]
		var out := Vector3(edge.x, 0.0, edge.z).normalized()
		var boulder := MeshInstance3D.new()
		boulder.name = "Boulder"
		var mesh := SphereMesh.new()
		var radius := rng.randf_range(0.7, 2.2)
		mesh.radius = radius
		mesh.height = radius * 1.3
		mesh.radial_segments = 6
		mesh.rings = 3
		boulder.mesh = mesh
		boulder.material_override = _material(color.darkened(rng.randf_range(0.0, 0.2)))
		boulder.position = Vector3(edge.x, radius * 0.35, edge.z) + out * (BULGE + rng.randf_range(0.2, 1.2))
		boulder.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
		body.add_child(boulder)


## Contour du replat, dans le sens horaire vu de dessus, un point tous les
## `FACET` m.
func _outline() -> PackedVector3Array:
	var half := size * 0.5
	var corners: Array[Vector3] = [Vector3(-half.x, height, -half.y), Vector3(half.x, height, -half.y), Vector3(half.x, height, half.y), Vector3(-half.x, height, half.y)]
	var points := PackedVector3Array()
	for i in 4:
		var from := corners[i]
		var to := corners[(i + 1) % 4]
		var steps := maxi(2, roundi(from.distance_to(to) / FACET))
		# Les coins sont abattus : on ne garde pas le sommet de l'angle.
		for k in range(1, steps):
			points.append(from.lerp(to, float(k) / steps))
	return points


## Triangle à facette plate, visible des deux côtés.
func _facet(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	for point: Vector3 in [a, b, c]:
		tool.set_normal(normal)
		tool.add_vertex(point)


func _material(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material

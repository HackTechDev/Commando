@tool
class_name TargetPontoon
extends Node3D
## Ponton-cible d'un stand de tir en mer : un pont en caillebotis de
## `length` × `WIDTH` m posé sur des flotteurs, à `DECK` m au-dessus de
## l'eau, des panneaux-cibles aux deux bouts, des bouées d'ancrage. On y
## pose des gardes désarmés et immobiles pour essayer les tourelles.
##
## Repère : centre du ponton au niveau de la mer ; sa longueur selon X.

const LAYER_FLOOR := 0b11
const LAYER_SOLID := 0b10
const WIDTH := 5.0
const DECK := 0.6
const SLAB := 0.25
const FLOAT_RADIUS := 0.45
const BOARD := Vector2(2.0, 2.0)

@export var length: float = 30.0:
	set(value):
		length = maxf(value, 6.0)
		if is_inside_tree():
			_build()


func _ready() -> void:
	_build()


## Places des cibles (monde, sur le pont), régulièrement le long du ponton.
func stand_points(count: int) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for k in count:
		var x := -length * 0.5 + 3.0 + (length - 6.0) * (k + 0.5) / count
		points.append(to_global(Vector3(x, DECK, 0.0)))
	return points


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var grating := _material(Color(0.32, 0.33, 0.33), 0.8, 0.4)
	var float_color := _material(Color(0.95, 0.5, 0.08), 0.6, 0.0)
	var white := _material(Color(0.92, 0.92, 0.9), 0.7, 0.0)
	var red := _material(Color(0.8, 0.12, 0.1), 0.6, 0.0)
	var dark := _material(Color(0.12, 0.12, 0.13), 0.7, 0.3)
	var yellow := _material(Color(0.95, 0.75, 0.1), 0.6, 0.0)
	var body := StaticBody3D.new()
	body.name = "Deck"
	body.collision_layer = LAYER_FLOOR
	body.collision_mask = 0
	add_child(body)
	_box(body, Vector3(length, SLAB, WIDTH), Vector3(0, DECK - SLAB * 0.5, 0), grating, true)
	# Bordure jaune, flotteurs sous le pont.
	for side: float in [-1.0, 1.0]:
		_box(body, Vector3(length, 0.12, 0.15), Vector3(0, DECK + 0.06, side * (WIDTH * 0.5 - 0.075)), yellow, false)
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = FLOAT_RADIUS
		cylinder.bottom_radius = FLOAT_RADIUS
		cylinder.height = length - 0.4
		_mesh(body, cylinder, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, DECK - SLAB - FLOAT_RADIUS + 0.1, side * (WIDTH * 0.5 - 0.8))), float_color)
	# Panneaux-cibles aux deux bouts : cadre, disque, cercles.
	for end: float in [-1.0, 1.0]:
		var at := Vector3(end * (length * 0.5 - 0.6), DECK, 0.0)
		_box(body, Vector3(0.15, BOARD.y + 0.6, 0.15), at + Vector3(0, (BOARD.y + 0.6) * 0.5, -BOARD.x * 0.5), dark, false)
		_box(body, Vector3(0.15, BOARD.y + 0.6, 0.15), at + Vector3(0, (BOARD.y + 0.6) * 0.5, BOARD.x * 0.5), dark, false)
		_box(body, Vector3(0.06, BOARD.y, BOARD.x), at + Vector3(0, 0.6 + BOARD.y * 0.5, 0), white, true)
		for ring in 3:
			var disc := CylinderMesh.new()
			disc.top_radius = 0.85 - ring * 0.3
			disc.bottom_radius = disc.top_radius
			disc.height = 0.02
			for face: float in [-1.0, 1.0]:
				_mesh(body, disc, Transform3D(Basis(Vector3.BACK, PI * 0.5), at + Vector3(face * (0.04 + ring * 0.005), 0.6 + BOARD.y * 0.5, 0)), red if ring % 2 == 0 else white)
	# Bouées d'ancrage aux quatre coins, chaînes tendues vers le ponton.
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			var buoy := Vector3(cx * (length * 0.5 + 4.0), 0.2, cz * (WIDTH * 0.5 + 4.0))
			var sphere := SphereMesh.new()
			sphere.radius = 0.5
			sphere.height = 1.0
			_mesh(body, sphere, Transform3D(Basis(), buoy), float_color)
			var corner := Vector3(cx * length * 0.5, DECK - SLAB, cz * WIDTH * 0.5)
			var chain := BoxMesh.new()
			chain.size = Vector3(0.05, 0.05, buoy.distance_to(corner))
			_mesh(body, chain, Transform3D(Basis.looking_at((corner - buoy).normalized(), Vector3.UP), (buoy + corner) * 0.5), dark)
	# Fanion rouge au milieu.
	_box(body, Vector3(0.06, 3.0, 0.06), Vector3(0, DECK + 1.5, WIDTH * 0.5 - 0.3), dark, false)
	_box(body, Vector3(0.9, 0.55, 0.02), Vector3(0.48, DECK + 2.7, WIDTH * 0.5 - 0.3), red, false)


func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _mesh(parent: Node3D, mesh: Mesh, frame: Transform3D, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.transform = frame
	parent.add_child(instance)


func _box(body: StaticBody3D, size: Vector3, at: Vector3, material: Material, collide: bool) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	_mesh(body, cube, Transform3D(Basis(), at), material)
	if collide:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.position = at
		body.add_child(shape)

@tool
class_name HovercraftDock
extends Node3D
## Quai d'amarrage de l'aéroglisseur : un ponton flottant en béton au ras de
## l'eau, à la mesure du grand aéroglisseur de débarquement. Le long du bord
## +Z, la zone hachurée où il pose sa rampe, entre deux grosses bittes et des
## défenses ; au fond, un poste de carburant (citerne, pompe, enrouleur),
## une guérite du chef de quai, une manche à air, des lampadaires et une
## bouée. Le bord +X reste nu : on y accole un autre quai (le ponton d'une
## plateforme), les deux sols se rejoignent.
##
## Repère : centre du quai, au niveau de la mer ; l'aéroglisseur arrive par
## +Z, rampe vers -Z, son axe sur x = 0 (`berth_point`).

## Dalle : sol (marche, clics, navigation) ; guérite, citerne : obstacles.
const LAYER_FLOOR := 0b11
const LAYER_SOLID := 0b10
## Dessus du quai au-dessus de l'eau, tirant sous l'eau.
const TOP := 0.25
const DRAFT := 0.9
## Profondeur de la zone hachurée, depuis le bord +Z.
const BERTH_DEPTH := 10.0
## Groupe des quais d'aéroglisseur.
const GROUP := &"hovercraft_docks"

## Emprise du quai (x, z), en mètres.
@export var size: Vector2 = Vector2(40.0, 16.0)
## Largeur de la zone hachurée (la rampe de l'aéroglisseur y tient).
@export var berth_width: float = 20.0

var _materials: Dictionary = {}


func _ready() -> void:
	add_to_group(GROUP)
	_materials = {
		"concrete": _material(Color(0.55, 0.55, 0.52), 0.95, 0.0),
		"dark": _material(Color(0.2, 0.21, 0.22), 0.8, 0.3),
		"steel": _material(Color(0.45, 0.46, 0.47), 0.6, 0.6),
		"yellow": _material(Color(0.92, 0.72, 0.1), 0.6, 0.1),
		"black": _material(Color(0.08, 0.08, 0.08), 0.9, 0.0),
		"red": _material(Color(0.75, 0.12, 0.1), 0.6, 0.2),
		"white": _material(Color(0.9, 0.9, 0.88), 0.7, 0.0),
		"orange": _material(Color(1.0, 0.45, 0.05), 0.7, 0.0),
		"fuel": _material(Color(0.25, 0.4, 0.3), 0.6, 0.4),
		"glass": _material(Color(0.25, 0.35, 0.42), 0.2, 0.3),
		"lamp": _emissive(Color(1.0, 0.92, 0.7)),
	}
	var half := size * 0.5
	var slab := _new_body("Slab", LAYER_FLOOR)
	_box(slab, Vector3(size.x, TOP + DRAFT, size.y), Vector3(0, (TOP - DRAFT) * 0.5, 0), "concrete", true)
	var deco := _new_body("Decor", 0)
	# Liserés jaunes au bord (sauf +X, accolé), défenses noires sur les
	# bords exposés à l'eau.
	for edge: Array in [[Vector2(-half.x, half.y), Vector2(half.x, half.y)], [Vector2(-half.x, -half.y), Vector2(half.x, -half.y)], [Vector2(-half.x, -half.y), Vector2(-half.x, half.y)]]:
		var a: Vector2 = edge[0]
		var b: Vector2 = edge[1]
		var inward := -((a + b) * 0.5).normalized()
		if absf(a.x - b.x) > 0.1:
			inward = Vector2(0, -signf(a.y))
		else:
			inward = Vector2(-signf(a.x), 0)
		var sa := a + inward * 0.35
		var sb := b + inward * 0.35
		_beam(deco, Vector3(sa.x, TOP + 0.01, sa.y), Vector3(sb.x, TOP + 0.01, sb.y), 0.3, "yellow", 0.02)
		var count := maxi(1, int(a.distance_to(b) / 3.0))
		for k in count + 1:
			var at := a.lerp(b, float(k) / count) - inward * 0.3
			_cylinder(deco, 0.35, 1.4, Vector3(at.x, -0.2, at.y), "black", false)
	# Zone hachurée de la rampe, au bord +Z : cadre, chevrons, flèche.
	var bw := berth_width * 0.5
	var z0 := half.y - BERTH_DEPTH
	for edge: Array in [[Vector2(-bw, z0), Vector2(bw, z0)], [Vector2(-bw, z0), Vector2(-bw, half.y)], [Vector2(bw, z0), Vector2(bw, half.y)]]:
		var a: Vector2 = edge[0]
		var b: Vector2 = edge[1]
		_beam(deco, Vector3(a.x, TOP + 0.02, a.y), Vector3(b.x, TOP + 0.02, b.y), 0.4, "yellow", 0.02)
	var x := -bw + 1.2
	while x < bw - 1.0:
		_box(deco, Vector3(0.45, 0.02, 2.4), Vector3(x, TOP + 0.02, z0 + 1.4), "yellow", false, Basis(Vector3.UP, 0.7))
		x += 2.0
	for k in 3:
		var tip := Vector3(0, TOP + 0.02, half.y - 2.0 - k * 2.4)
		_beam(deco, tip + Vector3(-1.6, 0, 1.2), tip, 0.35, "white", 0.02)
		_beam(deco, tip + Vector3(1.6, 0, 1.2), tip, 0.35, "white", 0.02)
	# Grosses bittes de part et d'autre de la zone, et aux angles.
	var bollards := _new_body("Bollards", LAYER_SOLID)
	for at: Vector2 in [Vector2(-bw - 2.0, half.y - 1.0), Vector2(bw + 2.0, half.y - 1.0), Vector2(-half.x + 1.0, half.y - 1.0), Vector2(half.x - 1.0, half.y - 1.0), Vector2(-half.x + 1.0, -half.y + 1.0)]:
		_cylinder(bollards, 0.35, 0.8, Vector3(at.x, TOP + 0.4, at.y), "black", true)
		_cylinder(deco, 0.5, 0.15, Vector3(at.x, TOP + 0.85, at.y), "black", false)
	# Poste de carburant au fond : citerne sur berceau, pompe, enrouleur.
	var fuel := _new_body("FuelStation", LAYER_SOLID)
	var fx := -half.x + 5.0
	var fz := -half.y + 2.4
	_box(fuel, Vector3(7.0, 0.5, 2.6), Vector3(fx, TOP + 0.25, fz), "dark", true)
	var tank := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 1.15
	cylinder.bottom_radius = 1.15
	cylinder.height = 6.4
	tank.mesh = cylinder
	tank.material_override = _materials["fuel"]
	tank.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(fx, TOP + 1.65, fz))
	fuel.add_child(tank)
	_box(fuel, Vector3(6.4, 2.3, 2.3), Vector3(fx, TOP + 1.65, fz), "fuel", true, Basis(), false)
	_box(deco, Vector3(1.2, 0.08, 0.3), Vector3(fx, TOP + 2.82, fz), "red", false)
	_box(fuel, Vector3(1.0, 1.6, 0.8), Vector3(fx + 5.0, TOP + 0.8, fz), "red", true)
	_box(deco, Vector3(0.6, 0.4, 0.05), Vector3(fx + 5.0, TOP + 1.2, fz + 0.43), "white", false)
	_cylinder(deco, 0.45, 0.5, Vector3(fx + 5.0, TOP + 1.85, fz), "dark", false)
	_beam(deco, Vector3(fx + 5.4, TOP + 1.0, fz + 0.3), Vector3(fx + 7.5, TOP + 0.05, fz + 3.0), 0.1, "black")
	# Guérite du chef de quai, vitrée vers la zone.
	var hut := _new_body("DockmasterHut", LAYER_SOLID)
	var hx := half.x - 6.0
	var hz := -half.y + 2.0
	_box(hut, Vector3(3.6, 2.6, 2.6), Vector3(hx, TOP + 1.3, hz), "white", true)
	_box(deco, Vector3(4.0, 0.2, 3.0), Vector3(hx, TOP + 2.7, hz), "dark", false)
	_box(deco, Vector3(2.6, 0.9, 0.04), Vector3(hx, TOP + 1.7, hz + 1.31), "glass", false)
	_box(deco, Vector3(0.9, 2.0, 0.04), Vector3(hx - 1.81, TOP + 1.0, hz), "dark", false, Basis(Vector3.UP, PI * 0.5))
	# Manche à air.
	var pole := Vector3(-half.x + 1.0, TOP, half.y - 4.0)
	_beam(deco, pole, pole + Vector3.UP * 5.0, 0.1, "white")
	var sock := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.15
	cone.bottom_radius = 0.4
	cone.height = 2.0
	sock.mesh = cone
	sock.material_override = _materials["orange"]
	sock.transform = Transform3D(Basis(Vector3.FORWARD, -PI * 0.5 + 0.25), pole + Vector3(1.05, 4.85, 0))
	deco.add_child(sock)
	# Lampadaires et bouée.
	for at: Vector2 in [Vector2(-half.x + 0.8, -half.y + 0.8), Vector2(-bw - 3.5, half.y - 0.8), Vector2(bw + 3.5, half.y - 0.8)]:
		_beam(deco, Vector3(at.x, TOP, at.y), Vector3(at.x, TOP + 5.5, at.y), 0.14, "steel")
		_box(deco, Vector3(0.6, 0.25, 0.6), Vector3(at.x, TOP + 5.5, at.y), "lamp", false)
	var ring := Vector3(half.x - 1.2, TOP, -half.y + 4.6)
	_beam(deco, ring, ring + Vector3.UP * 1.6, 0.08, "steel")
	var buoy := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.25
	torus.outer_radius = 0.4
	buoy.mesh = torus
	buoy.material_override = _materials["red"]
	buoy.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), ring + Vector3(0, 1.3, 0.1))
	deco.add_child(buoy)


## Où mettre l'aéroglisseur pour que sa rampe abaissée tombe au milieu de la
## zone hachurée : sa position (repère du monde), cap vers -Z du quai.
func berth_point() -> Vector3:
	var tip_z := size.y * 0.5 - BERTH_DEPTH * 0.5
	return to_global(Vector3(0.0, 0.0, tip_z + HovercraftModel.RAMP_TIP))


## Vrai si `point` (repère du monde) est sur la zone hachurée.
func in_berth(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) <= berth_width * 0.5 and local.z >= size.y * 0.5 - BERTH_DEPTH and local.z <= size.y * 0.5 + 0.5


func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _emissive(color: Color) -> StandardMaterial3D:
	var material := _material(color, 0.5, 0.0)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 2.0
	return material


func _new_body(body_name: String, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	add_child(body)
	return body


func _box(body: StaticBody3D, box_size: Vector3, at: Vector3, material: String, collide: bool, basis: Basis = Basis(), visible_mesh: bool = true) -> void:
	if visible_mesh:
		var mesh := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = box_size
		mesh.mesh = cube
		mesh.material_override = _materials[material]
		mesh.transform = Transform3D(basis, at)
		body.add_child(mesh)
	if collide:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = box_size
		shape.shape = box
		shape.transform = Transform3D(basis, at)
		body.add_child(shape)


func _cylinder(body: StaticBody3D, radius: float, length: float, at: Vector3, material: String, collide: bool) -> void:
	var mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = length
	mesh.mesh = cylinder
	mesh.material_override = _materials[material]
	mesh.position = at
	body.add_child(mesh)
	if collide:
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = radius
		cyl.height = length
		shape.shape = cyl
		shape.position = at
		body.add_child(shape)


## Poutre (décor) de `a` à `b` ; `height` aplatit la section (marquage au sol).
func _beam(body: StaticBody3D, a: Vector3, b: Vector3, width: float, material: String, height: float = -1.0) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var direction := (b - a) / length
	var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var basis := Basis.looking_at(direction, up)
	_box(body, Vector3(width, height if height > 0.0 else width, length), (a + b) * 0.5, material, false, basis)

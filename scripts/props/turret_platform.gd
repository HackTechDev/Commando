@tool
class_name TurretPlatform
extends Node3D
## Petite plateforme de défense en mer : quatre jambes, un pont carré en
## caillebotis à `height` m au-dessus de l'eau, bordé de garde-corps, une
## tourelle à mitrailleuse lourde (`DefenseTurret`) tournée vers le large
## (-Z), un abri de sacs de sable et une échelle de nage côté +Z : les
## nageurs y montent depuis la mer.
##
## Repère : centre de la plateforme, au niveau de la mer ; le large vers -Z.

## Pont et jambes : sol (marche, clics) et obstacle.
const LAYER_FLOOR := 0b11
const LAYER_SOLID := 0b10
const SLAB := 0.3
const LEG_RADIUS := 0.55
const RAIL_HEIGHT := 1.1

## Côté du pont (m) et hauteur au-dessus de l'eau.
@export var deck_size: float = 9.0
@export var height: float = 5.0
## Demi-champ de tir de la tourelle (degrés).
@export_range(20.0, 180.0, 1.0) var arc: float = 120.0

var turret: DefenseTurret
var _materials: Dictionary = {}


func _ready() -> void:
	_materials = {
		"steel": _material(Color(0.42, 0.43, 0.44), 0.6, 0.6),
		"yellow": _material(Color(0.9, 0.7, 0.1), 0.6, 0.2),
		"grating": _material(Color(0.32, 0.33, 0.33), 0.8, 0.5),
		"sand": _material(Color(0.62, 0.55, 0.4), 1.0, 0.0),
		"leg": _material(Color(0.55, 0.36, 0.2), 0.7, 0.4),
	}
	var half := deck_size * 0.5
	var floor_body := _new_body("Deck", LAYER_FLOOR)
	_box(floor_body, Vector3(deck_size, SLAB, deck_size), Vector3(0, height - SLAB * 0.5, 0), "grating", true)
	var legs := _new_body("Legs", LAYER_SOLID)
	var inset := half - 0.8
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at := Vector3(corner.x * inset, 0.0, corner.y * inset)
		_cylinder(legs, LEG_RADIUS, height + 3.0, at + Vector3.UP * (height - SLAB - (height + 3.0) * 0.5), "leg", true)
		_cylinder(legs, LEG_RADIUS + 0.05, 1.6, at + Vector3.UP * 0.4, "yellow", false)
	# Ceintures et croix entre les jambes.
	for i in 4:
		var a := Vector3(-inset, 0, -inset).rotated(Vector3.UP, i * PI * 0.5)
		var b := Vector3(-inset, 0, -inset).rotated(Vector3.UP, (i + 1) * PI * 0.5)
		_beam(legs, a + Vector3.UP * 1.2, b + Vector3.UP * 1.2, 0.18, "leg")
		_beam(legs, a + Vector3.UP * 1.2, b + Vector3.UP * (height - SLAB - 0.4), 0.14, "leg")
		_beam(legs, a + Vector3.UP * (height - SLAB - 0.3), b + Vector3.UP * (height - SLAB - 0.3), 0.3, "steel")
	# Garde-corps, sauf au haut de l'échelle (côté +Z).
	var deco := _new_body("Rails", 0)
	var corners: Array[Vector2] = [Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]
	for i in 4:
		var p0 := corners[i]
		var p1 := corners[(i + 1) % 4]
		var count := ceili(p0.distance_to(p1) / 1.5)
		for k in count:
			var a := p0.lerp(p1, float(k) / count)
			var b := p0.lerp(p1, float(k + 1) / count)
			var mid := (a + b) * 0.5
			if mid.y > half - 0.1 and absf(mid.x) < 1.0:
				continue
			var y := height
			_beam(deco, Vector3(a.x, y, a.y), Vector3(a.x, y + RAIL_HEIGHT, a.y), 0.05, "yellow")
			_beam(deco, Vector3(a.x, y + RAIL_HEIGHT, a.y), Vector3(b.x, y + RAIL_HEIGHT, b.y), 0.05, "yellow")
			_beam(deco, Vector3(a.x, y + RAIL_HEIGHT * 0.5, a.y), Vector3(b.x, y + RAIL_HEIGHT * 0.5, b.y), 0.04, "yellow")
	# Abri de sacs de sable à l'arrière, contre le garde-corps.
	var sandbags := _new_body("Sandbags", LAYER_SOLID)
	for k in 3:
		_box(sandbags, Vector3(2.4, 0.3, 0.6), Vector3(-half + 1.8, height + 0.15 + k * 0.3, half - 1.2), "sand", true)
	_box(sandbags, Vector3(0.8, 0.9, 0.8), Vector3(half - 1.4, height + 0.45, half - 1.4), "steel", true)
	if not Engine.is_editor_hint():
		var ladder := Ladder.new()
		ladder.name = "SwimLadder"
		ladder.height = height
		ladder.top_inset = 0.8
		ladder.foot_distance = 0.8
		ladder.transform = Transform3D(Basis.looking_at(Vector3(0, 0, -1), Vector3.UP), Vector3(0, 0, half + 0.3))
		add_child(ladder)
	turret = DefenseTurret.new()
	turret.name = "Turret"
	turret.arc = arc
	turret.position = Vector3(0.0, height, -0.6)
	add_child(turret)


func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _new_body(body_name: String, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	add_child(body)
	return body


func _box(body: StaticBody3D, size: Vector3, at: Vector3, material: String, collide: bool, basis: Basis = Basis()) -> void:
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	mesh.mesh = cube
	mesh.material_override = _materials[material]
	mesh.transform = Transform3D(basis, at)
	body.add_child(mesh)
	if collide:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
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


## Poutre (décor) de `a` à `b`.
func _beam(body: StaticBody3D, a: Vector3, b: Vector3, width: float, material: String) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var direction := (b - a) / length
	var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var basis := Basis.looking_at(direction, up)
	_box(body, Vector3(width, width, length), (a + b) * 0.5, material, false, basis)

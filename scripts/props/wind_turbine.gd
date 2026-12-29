@tool
class_name WindTurbine
extends Node3D
## Grande éolienne en mer : monopieu jaune, plateforme de service en
## caillebotis à `DECK_Y` (échelle de nage côté +Z, porte du mât),
## mât blanc effilé, nacelle à `HUB_Y` m, rotor tripale de `BLADE` m face
## au vent (-Z) qui tourne lentement, feu d'obstacle rouge clignotant sur la
## nacelle. Seuls le pieu, la plateforme et le mât ont des collisions.
##
## Repère : axe du mât, au niveau de la mer ; le rotor vers -Z.

const LAYER_FLOOR := 0b11
const LAYER_SOLID := 0b10
const SLAB := 0.3
const RAIL := 1.1
## Plateforme de service : hauteur et côté.
const DECK_Y := 18.0
const DECK_SIZE := 13.0
const PILE_RADIUS := 3.4
## Mât : rayons au pied et en tête.
const TOWER_BASE := 2.8
const TOWER_TOP := 1.9
const HUB_Y := 95.0
const BLADE := 56.0
## Avance du moyeu devant l'axe du mât.
const HUB_AHEAD := 7.5

## Vitesse du rotor (tours par minute) ; 0 : à l'arrêt.
@export_range(0.0, 20.0, 0.5) var rpm: float = 11.0
## Décalage de phase du rotor (degrés), pour que les éoliennes d'un parc ne
## tournent pas en cadence.
@export_range(0.0, 120.0, 1.0) var phase: float = 0.0

var rotor: Node3D
var _beacon: MeshInstance3D
var _blink: float = 0.0
var _materials: Dictionary = {}


func _ready() -> void:
	_materials = {
		"white": _material(Color(0.9, 0.91, 0.92), 0.5, 0.1),
		"yellow": _material(Color(0.9, 0.7, 0.1), 0.6, 0.2),
		"steel": _material(Color(0.42, 0.43, 0.44), 0.6, 0.6),
		"grating": _material(Color(0.32, 0.33, 0.33), 0.8, 0.5),
		"dark": _material(Color(0.12, 0.12, 0.13), 0.8, 0.2),
		"grey": _material(Color(0.7, 0.72, 0.74), 0.5, 0.2),
		"red": _material(Color(0.75, 0.12, 0.1), 0.6, 0.1),
	}
	var beacon := _material(Color(1.0, 0.1, 0.05), 0.4, 0.0)
	beacon.emission_enabled = true
	beacon.emission = Color(1.0, 0.1, 0.05)
	beacon.emission_energy_multiplier = 4.0
	_materials["beacon"] = beacon
	_build_foundation()
	_build_tower()
	_build_nacelle()
	_build_rotor()


# --- Fondation et plateforme ------------------------------------------------------

func _build_foundation() -> void:
	var solid := _body("Pile", LAYER_SOLID)
	# Monopieu sombre sous l'eau, pièce de transition jaune au-dessus.
	_cyl(self, "dark", Vector3(0, -4.0, 0), Vector3(0, 0.5, 0), PILE_RADIUS + 0.15, 24)
	_cyl(self, "yellow", Vector3(0, 0.5, 0), Vector3(0, DECK_Y - SLAB, 0), PILE_RADIUS, 24)
	_cyl_shape(solid, Vector3(0, (DECK_Y - 4.0) * 0.5, 0), PILE_RADIUS, DECK_Y + 4.0)
	# Bandes de repérage et numéro.
	for y: float in [3.0, 3.6]:
		_cyl(self, "dark", Vector3(0, y, 0), Vector3(0, y + 0.25, 0), PILE_RADIUS + 0.03, 24)
	# Accostage : deux tubes verticaux devant l'échelle.
	var half := DECK_SIZE * 0.5
	for x: float in [-1.2, 1.2]:
		_cyl(self, "yellow", Vector3(x, -1.0, PILE_RADIUS + 0.9), Vector3(x, 6.0, PILE_RADIUS + 0.9), 0.22, 10)
		_beam(self, "yellow", Vector3(x, 2.0, PILE_RADIUS + 0.9), Vector3(x * 0.6, 2.0, PILE_RADIUS), 0.18)
	# Consoles sous la plateforme.
	for k in 8:
		var a := TAU * k / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		_beam(self, "steel", out * PILE_RADIUS + Vector3(0, DECK_Y - 5.0, 0), out * (half - 0.5) + Vector3(0, DECK_Y - SLAB - 0.2, 0), 0.35)
	# Plateforme carrée en caillebotis.
	var deck := _body("Deck", LAYER_FLOOR)
	_shape(deck, Vector3(0, DECK_Y - SLAB * 0.5, 0), Vector3(DECK_SIZE, SLAB, DECK_SIZE))
	_box(self, "grating", Vector3(0, DECK_Y - SLAB * 0.5, 0), Vector3(DECK_SIZE, SLAB, DECK_SIZE))
	var rails := _body("Rails", LAYER_SOLID)
	var corners: Array[Vector2] = [Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]
	for side in 4:
		var a := corners[side]
		var b := corners[(side + 1) % 4]
		_beam(self, "steel", Vector3(a.x, DECK_Y - SLAB - 0.3, a.y), Vector3(b.x, DECK_Y - SLAB - 0.3, b.y), 0.5)
		var count := ceili(a.distance_to(b) / 1.6)
		for k in count:
			var p := a.lerp(b, float(k) / count)
			var q := a.lerp(b, float(k + 1) / count)
			var m := (p + q) * 0.5
			# Ouverture de l'échelle, côté +Z.
			if m.y > half - 0.1 and absf(m.x) < 1.0:
				continue
			_beam(self, "yellow", Vector3(p.x, DECK_Y + RAIL, p.y), Vector3(q.x, DECK_Y + RAIL, q.y), 0.06)
			_beam(self, "yellow", Vector3(p.x, DECK_Y + 0.55, p.y), Vector3(q.x, DECK_Y + 0.55, q.y), 0.05)
			_beam(self, "yellow", Vector3(p.x, DECK_Y, p.y), Vector3(p.x, DECK_Y + RAIL, p.y), 0.05)
			_shape(rails, Vector3(m.x, DECK_Y + RAIL * 0.5, m.y), Vector3(maxf(absf(q.x - p.x), 0.1), RAIL, maxf(absf(q.y - p.y), 0.1)))
	# Grue d'avitaillement (potence) et armoire, dans un coin.
	_cyl(self, "yellow", Vector3(-half + 1.2, DECK_Y, -half + 1.2), Vector3(-half + 1.2, DECK_Y + 4.0, -half + 1.2), 0.2, 10)
	_beam(self, "yellow", Vector3(-half + 1.2, DECK_Y + 3.9, -half + 1.2), Vector3(-half - 1.5, DECK_Y + 3.9, -half + 1.2), 0.22)
	_box(self, "grey", Vector3(half - 1.2, DECK_Y + 0.9, -half + 1.0), Vector3(1.6, 1.8, 0.8))
	_shape(rails, Vector3(half - 1.2, DECK_Y + 0.9, -half + 1.0), Vector3(1.6, 1.8, 0.8))
	var ladder := Ladder.new()
	ladder.name = "SwimLadder"
	ladder.height = DECK_Y
	ladder.top_inset = 0.8
	ladder.foot_distance = 0.8
	ladder.transform = Transform3D(Basis.looking_at(Vector3(0, 0, -1), Vector3.UP), Vector3(0, 0, half + 0.3))
	add_child(ladder)


# --- Mât, nacelle, rotor ----------------------------------------------------------

func _build_tower() -> void:
	var solid := _body("Tower", LAYER_SOLID)
	_cyl_shape(solid, Vector3(0, DECK_Y + 4.0, 0), TOWER_BASE + 0.1, 8.0)
	# Mât effilé en tronçons ; bride sombre à chaque joint.
	var sections := 5
	for k in sections:
		var y0 := lerpf(DECK_Y, HUB_Y - 2.2, float(k) / sections)
		var y1 := lerpf(DECK_Y, HUB_Y - 2.2, float(k + 1) / sections)
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = lerpf(TOWER_BASE, TOWER_TOP, float(k) / sections)
		mesh.top_radius = lerpf(TOWER_BASE, TOWER_TOP, float(k + 1) / sections)
		mesh.height = y1 - y0
		mesh.radial_segments = 24
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.material_override = _materials["white"]
		instance.position = Vector3(0, (y0 + y1) * 0.5, 0)
		add_child(instance)
		if k > 0:
			var r := mesh.bottom_radius + 0.04
			_cyl(self, "grey", Vector3(0, y0 - 0.1, 0), Vector3(0, y0 + 0.1, 0), r, 24)
	# Bande jaune et porte au pied du mât, face à l'échelle.
	_cyl(self, "yellow", Vector3(0, DECK_Y, 0), Vector3(0, DECK_Y + 0.6, 0), TOWER_BASE + 0.03, 24)
	_box(self, "grey", Vector3(0, DECK_Y + 1.3, TOWER_BASE - 0.05), Vector3(1.1, 2.2, 0.3))
	_box(self, "dark", Vector3(0.35, DECK_Y + 1.3, TOWER_BASE + 0.11), Vector3(0.08, 0.25, 0.05))
	_box(self, "grating", Vector3(0, DECK_Y + 0.05, TOWER_BASE + 0.8), Vector3(1.6, 0.1, 1.4))


func _build_nacelle() -> void:
	var y := HUB_Y
	# Nacelle : caisson long, toit arrondi par un second caisson, arrière.
	_box(self, "white", Vector3(0, y, 1.0), Vector3(4.6, 4.4, 13.0))
	_box(self, "white", Vector3(0, y + 2.3, 1.4), Vector3(4.0, 0.4, 11.5))
	_box(self, "grey", Vector3(0, y - 2.25, 1.0), Vector3(4.2, 0.1, 12.0))
	_box(self, "grey", Vector3(0, y - 0.4, 7.55), Vector3(4.2, 3.4, 0.1))
	# Échangeurs sur le toit, anémomètre et girouette, feu d'obstacle.
	_box(self, "grey", Vector3(0, y + 3.0, 6.0), Vector3(3.6, 1.0, 1.6))
	_beam(self, "steel", Vector3(0, y + 2.5, 5.0), Vector3(0, y + 5.0, 5.0), 0.12)
	_beam(self, "steel", Vector3(-0.8, y + 5.0, 5.0), Vector3(0.8, y + 5.0, 5.0), 0.08)
	_box(self, "dark", Vector3(0.8, y + 5.2, 5.0), Vector3(0.25, 0.25, 0.25))
	_box(self, "dark", Vector3(-0.8, y + 5.1, 5.3), Vector3(0.05, 0.3, 0.6))
	_beacon = MeshInstance3D.new()
	var lamp := SphereMesh.new()
	lamp.radius = 0.35
	lamp.height = 0.7
	_beacon.mesh = lamp
	_beacon.material_override = _materials["beacon"]
	_beacon.position = Vector3(0, y + 2.9, 3.0)
	add_child(_beacon)
	# Bride entre la nacelle et le mât.
	_cyl(self, "grey", Vector3(0, y - 2.5, 0), Vector3(0, y - 2.2, 0), TOWER_TOP + 0.3, 24)


func _build_rotor() -> void:
	rotor = Node3D.new()
	rotor.name = "Rotor"
	rotor.position = Vector3(0, HUB_Y, -HUB_AHEAD + 1.0)
	rotor.rotation.z = deg_to_rad(phase)
	add_child(rotor)
	# Moyeu et cône (axe Z).
	_cyl(rotor, "white", Vector3(0, 0, 1.0), Vector3(0, 0, -1.6), 2.0, 20)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.2
	cone.bottom_radius = 2.0
	cone.height = 2.6
	cone.radial_segments = 20
	var spinner := MeshInstance3D.new()
	spinner.mesh = cone
	spinner.material_override = _materials["white"]
	spinner.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, -2.9))
	rotor.add_child(spinner)
	# Trois pales : corde qui s'amincit, bout rouge, légèrement vrillées.
	var stations: Array[Vector2] = [Vector2(1.5, 2.2), Vector2(8.0, 4.4), Vector2(18.0, 3.6), Vector2(30.0, 2.6), Vector2(42.0, 1.8), Vector2(52.0, 1.1), Vector2(BLADE, 0.5)]
	for b in 3:
		var blade := Node3D.new()
		blade.rotation.z = TAU * b / 3.0
		rotor.add_child(blade)
		for k in stations.size() - 1:
			var r0 := stations[k].x
			var r1 := stations[k + 1].x
			var chord := (stations[k].y + stations[k + 1].y) * 0.5
			var twist := lerpf(0.35, 0.05, (r0 + r1) * 0.5 / BLADE)
			var thick := lerpf(1.2, 0.25, (r0 + r1) * 0.5 / BLADE)
			var material := "red" if r0 >= 42.0 and k % 2 == 1 else "white"
			if r1 > BLADE - 0.1:
				material = "red"
			_box(blade, material, Vector3(chord * 0.15, (r0 + r1) * 0.5, -0.6), Vector3(chord, r1 - r0 + 0.05, thick), Basis(Vector3.UP, twist))


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or rotor == null:
		return
	rotor.rotation.z = wrapf(rotor.rotation.z + rpm / 60.0 * TAU * delta, 0.0, TAU)
	_blink = fmod(_blink + delta, 1.5)
	_beacon.visible = _blink < 0.5


# --- Outils ---------------------------------------------------------------------

func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _body(body_name: String, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	add_child(body)
	return body


func _shape(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = center
	body.add_child(shape)


func _cyl_shape(body: StaticBody3D, center: Vector3, radius: float, height: float) -> void:
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = height
	shape.shape = cylinder
	shape.position = center
	body.add_child(shape)


func _box(parent: Node3D, material: String, center: Vector3, size: Vector3, basis: Basis = Basis()) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = cube
	instance.material_override = _materials[material]
	instance.transform = Transform3D(basis, center)
	parent.add_child(instance)


func _beam(parent: Node3D, material: String, a: Vector3, b: Vector3, width: float) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var dir := (b - a) / length
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	_box(parent, material, (a + b) * 0.5, Vector3(width, width, length), Basis.looking_at(dir, up))


func _cyl(parent: Node3D, material: String, a: Vector3, b: Vector3, radius: float, sides: int) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = sides
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _materials[material]
	var dir := (b - a) / length
	var side := dir.cross(Vector3.FORWARD if absf(dir.z) < 0.95 else Vector3.RIGHT).normalized()
	instance.transform = Transform3D(Basis(side, dir, side.cross(dir)), (a + b) * 0.5)
	parent.add_child(instance)

@tool
class_name OffshoreAirstrip
extends Node3D
## Piste d'atterrissage flottante : plateforme d'acier de `LENGTH` × `WIDTH`
## m, pont à `DECK_Y` m au-dessus de l'eau, posée sur des flotteurs. La piste
## (`RUNWAY_WIDTH` m, dans l'axe x) est peinte : seuils en touches de piano,
## axe en tirets, marques de toucher, balisage lumineux des bords (vert aux
## seuils). Sur le côté (+Z), un parking et trois hangars ouverts vers la
## piste (portes coulissantes en partie ouvertes), une ligne jaune de
## roulage vers chacun, une tour de contrôle au bout. Un appontement
## à hauteur de bastingage et une rampe montent au pont, côté -Z.
##
## Pont, rampe, ponton : sol (marche, clics) ; murs, tour : obstacles.
##
## Repère : centre de la plateforme au niveau de la mer ; piste selon x.

const LAYER_FLOOR := 0b11
const LAYER_SOLID := 0b10
const LENGTH := 220.0
const WIDTH := 46.0
const DECK_Y := 4.0
const DECK_THICKNESS := 1.2
const RUNWAY_WIDTH := 30.0
## Bord de la piste côté hangars (z local) : la bande de hangars va de là au
## bord du pont.
const RUNWAY_EDGE := 8.0
const HANGAR_SIZE := Vector3(30.0, 11.0, 14.0)
const HANGAR_X: Array[float] = [-60.0, -18.0, 24.0]
const TOWER := Vector3(78.0, 0.0, 15.0)
## Ponton et rampe d'accès (côté -Z).
const PONTOON := Rect2(-52.0, -WIDTH * 0.5 - 13.4, 10.0, 6.0)
const PONTOON_Y := 1.6
const RAMP_WIDTH := 3.0
const SWIM_MARGIN := 0.6

var _materials: Dictionary = {}


func _ready() -> void:
	_materials = {
		"deck": _material(Color(0.24, 0.25, 0.26), 0.9, 0.2),
		"steel": _material(Color(0.46, 0.47, 0.47), 0.6, 0.5),
		"paint": _material(Color(0.92, 0.92, 0.9), 0.8, 0.0),
		"yellow": _material(Color(0.95, 0.75, 0.1), 0.7, 0.0),
		"float": _material(Color(0.7, 0.25, 0.12), 0.8, 0.2),
		"wall": _material(Color(0.62, 0.66, 0.7), 0.7, 0.3),
		"roof": _material(Color(0.3, 0.33, 0.36), 0.7, 0.4),
		"door": _material(Color(0.5, 0.54, 0.58), 0.6, 0.4),
		"dark": _material(Color(0.1, 0.1, 0.11), 0.8, 0.2),
		"glass": _material(Color(0.25, 0.45, 0.55), 0.2, 0.6),
	}
	for child in get_children():
		child.queue_free()
	_build_deck()
	_build_markings()
	_build_lights()
	for x in HANGAR_X:
		_build_hangar(x)
	_build_tower()
	_build_access()
	if not Engine.is_editor_hint():
		add_to_group(Water.SWIM_BLOCKERS)


## Emprise retirée de la zone de nage (`Water`) : le pont, avec la rampe et
## le ponton qui en dépassent côté -Z.
func swim_footprint() -> PackedVector2Array:
	var half := Vector2(LENGTH * 0.5, WIDTH * 0.5) + Vector2.ONE * SWIM_MARGIN
	var left := PONTOON.position.x - SWIM_MARGIN
	var right := PONTOON.end.x + SWIM_MARGIN
	var bottom := PONTOON.position.y - SWIM_MARGIN
	var out := PackedVector2Array()
	for corner: Vector2 in [Vector2(-half.x, -half.y), Vector2(left, -half.y), Vector2(left, bottom), Vector2(right, bottom),
			Vector2(right, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]:
		var at := to_global(Vector3(corner.x, 0.0, corner.y))
		out.append(Vector2(at.x, at.z))
	return out


func _build_deck() -> void:
	var floor_body := _body("Deck", LAYER_FLOOR)
	_box(floor_body, Vector3(LENGTH, DECK_THICKNESS, WIDTH), Vector3(0, DECK_Y - DECK_THICKNESS * 0.5, 0), "deck", true)
	# Flotteurs et jambes sous le pont.
	var under := _body("Floats", LAYER_SOLID)
	for x in range(-100, 101, 25):
		for z: float in [-WIDTH * 0.5 + 4.0, WIDTH * 0.5 - 4.0]:
			_box(under, Vector3(6.0, 2.4, 6.0), Vector3(x, 0.2, z), "float", false)
			_box(under, Vector3(1.2, DECK_Y - 1.2, 1.2), Vector3(x, 0.8 + (DECK_Y - 1.2) * 0.5, z), "steel", false)
	# Bordure d'acier et lisse basse.
	for z: float in [-WIDTH * 0.5, WIDTH * 0.5]:
		_box(under, Vector3(LENGTH, 0.3, 0.3), Vector3(0, DECK_Y + 0.15, z), "yellow", false)
	for x: float in [-LENGTH * 0.5, LENGTH * 0.5]:
		_box(under, Vector3(0.3, 0.3, WIDTH), Vector3(x, DECK_Y + 0.15, 0), "yellow", false)


func _build_markings() -> void:
	var paint := Node3D.new()
	paint.name = "Markings"
	add_child(paint)
	var y := DECK_Y + 0.01
	var center := RUNWAY_EDGE - RUNWAY_WIDTH * 0.5
	var half := LENGTH * 0.5
	# Bords de piste.
	for z: float in [RUNWAY_EDGE - 0.6, RUNWAY_EDGE - RUNWAY_WIDTH + 0.6]:
		_paint(paint, Vector3(LENGTH - 6.0, 0.02, 0.5), Vector3(0, y, z), "paint")
	# Seuils : touches de piano.
	for side: float in [-1.0, 1.0]:
		for k in 8:
			var z := center - RUNWAY_WIDTH * 0.5 + 2.6 + k * 3.55
			_paint(paint, Vector3(12.0, 0.02, 1.6), Vector3(side * (half - 10.0), y, z), "paint")
		# Marques de toucher.
		for z: float in [center - 6.0, center + 6.0]:
			_paint(paint, Vector3(16.0, 0.02, 3.0), Vector3(side * (half - 42.0), y, z), "paint")
		# Numéros simplifiés : deux barres.
		_paint(paint, Vector3(1.2, 0.02, 7.0), Vector3(side * (half - 24.0), y, center - 2.5), "paint")
		_paint(paint, Vector3(1.2, 0.02, 7.0), Vector3(side * (half - 24.0), y, center + 2.5), "paint")
	# Axe en tirets.
	var x := -half + 34.0
	while x < half - 34.0:
		_paint(paint, Vector3(7.0, 0.02, 0.6), Vector3(x + 3.5, y, center), "paint")
		x += 13.0
	# Lignes de roulage jaunes, de l'axe vers chaque hangar.
	for hx in HANGAR_X:
		_paint(paint, Vector3(0.4, 0.02, WIDTH * 0.5 - center - HANGAR_SIZE.z * 0.5), Vector3(hx, y, (center + WIDTH * 0.5 - HANGAR_SIZE.z) * 0.5), "yellow")
	_paint(paint, Vector3(LENGTH - 40.0, 0.02, 0.4), Vector3(0, y, RUNWAY_EDGE + 1.5), "yellow")


func _build_lights() -> void:
	var lights := Node3D.new()
	lights.name = "EdgeLights"
	add_child(lights)
	var white := _glow(Color(1.0, 0.95, 0.8))
	var green := _glow(Color(0.2, 1.0, 0.3))
	var red := _glow(Color(1.0, 0.15, 0.1))
	var half := LENGTH * 0.5
	var x := -half + 4.0
	while x <= half - 4.0:
		for z: float in [RUNWAY_EDGE, RUNWAY_EDGE - RUNWAY_WIDTH]:
			_lamp(lights, Vector3(x, DECK_Y + 0.12, z), white)
		x += 10.0
	for k in 7:
		var z := RUNWAY_EDGE - RUNWAY_WIDTH + 3.0 + k * 4.0
		_lamp(lights, Vector3(-half + 1.0, DECK_Y + 0.12, z), green)
		_lamp(lights, Vector3(half - 1.0, DECK_Y + 0.12, z), red)


func _build_hangar(x: float) -> void:
	var body := _body("Hangar%d" % int(x), LAYER_SOLID)
	var size := HANGAR_SIZE
	var back := WIDTH * 0.5 - 0.3
	var front := back - size.z
	var y := DECK_Y
	var cz := (back + front) * 0.5
	# Mur du fond, murs latéraux (le devant est ouvert vers la piste).
	_box(body, Vector3(size.x, size.y, 0.4), Vector3(x, y + size.y * 0.5, back), "wall", true)
	for side: float in [-1.0, 1.0]:
		_box(body, Vector3(0.4, size.y, size.z), Vector3(x + side * size.x * 0.5, y + size.y * 0.5, cz), "wall", true)
	# Toit cintré : trois pans.
	var span := size.x / 3.0
	for k in 3:
		var tilt := (float(k) - 1.0) * -0.18
		var rise := 1.2 if k == 1 else 0.6
		_box(body, Vector3(span + 0.6, 0.35, size.z + 0.8), Vector3(x + (float(k) - 1.0) * span, y + size.y + rise, cz), "roof", false, Basis(Vector3.BACK, tilt))
	# Fronton au-dessus des portes, portes coulissantes ouvertes aux deux
	# tiers (rangées contre les murs latéraux).
	_box(body, Vector3(size.x, 2.0, 0.4), Vector3(x, y + size.y - 1.0, front), "wall", false)
	for side: float in [-1.0, 1.0]:
		_box(body, Vector3(size.x * 0.17, size.y - 2.0, 0.3), Vector3(x + side * (size.x * 0.5 - size.x * 0.085), y + (size.y - 2.0) * 0.5, front - 0.4), "door", true)
	# Numéro du hangar, bandeau sombre au fronton.
	_box(body, Vector3(6.0, 1.2, 0.05), Vector3(x, y + size.y - 1.0, front - 0.23), "dark", false)
	# Lampe intérieure.
	if not Engine.is_editor_hint():
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.92, 0.75)
		light.light_energy = 1.2
		light.omni_range = 16.0
		light.position = Vector3(x, y + size.y - 1.5, cz)
		add_child(light)


func _build_tower() -> void:
	var body := _body("Tower", LAYER_SOLID)
	var base := Vector3(TOWER.x, DECK_Y, TOWER.z)
	_box(body, Vector3(5.0, 12.0, 5.0), base + Vector3(0, 6.0, 0), "wall", true)
	_box(body, Vector3(7.0, 3.0, 7.0), base + Vector3(0, 13.5, 0), "glass", false)
	_box(body, Vector3(7.6, 0.4, 7.6), base + Vector3(0, 15.2, 0), "roof", false)
	_box(body, Vector3(7.6, 0.3, 7.6), base + Vector3(0, 12.0, 0), "roof", false)
	_box(body, Vector3(0.15, 4.0, 0.15), base + Vector3(2.0, 17.4, 2.0), "steel", false)
	# Manche à air au bout du mât.
	_box(body, Vector3(0.6, 0.6, 2.2), base + Vector3(2.0, 19.2, 3.1), "float", false)


func _build_access() -> void:
	var floor_body := _body("Access", LAYER_FLOOR)
	# Appontement sur flotteurs, à hauteur de bastingage.
	var pontoon_center := Vector3(PONTOON.get_center().x, PONTOON_Y - 0.25, PONTOON.get_center().y)
	_box(floor_body, Vector3(PONTOON.size.x, 0.5, PONTOON.size.y), pontoon_center, "steel", true)
	for dx: float in [-PONTOON.size.x * 0.35, PONTOON.size.x * 0.35]:
		_box(floor_body, Vector3(2.0, PONTOON_Y + 0.4, PONTOON.size.y - 1.0), pontoon_center + Vector3(dx, -PONTOON_Y * 0.5 - 0.2, 0), "float", false)
	# Rampe perpendiculaire au bord -Z : du ponton au pont, de face.
	var x := PONTOON.get_center().x
	var rise := DECK_Y - PONTOON_Y
	var run := rise / tan(deg_to_rad(18.0))
	var start := Vector3(x, PONTOON_Y, PONTOON.end.y)
	var end := Vector3(x, DECK_Y, PONTOON.end.y + run)
	var mid := (start + end) * 0.5
	var slope := atan2(rise, run)
	var tilt := Basis(Vector3.RIGHT, -slope)
	_box(floor_body, Vector3(RAMP_WIDTH, 0.3, run / cos(slope) + 0.4), mid + Vector3(0, -0.15, 0), "steel", true, tilt)
	var rails := _body("AccessRails", LAYER_SOLID)
	for side: float in [-1.0, 1.0]:
		_box(rails, Vector3(0.08, 0.08, run / cos(slope)), mid + Vector3(side * RAMP_WIDTH * 0.5, 1.0, 0), "yellow", false, tilt)


# --- Outils ---------------------------------------------------------------------

func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 2.5
	return material


func _body(body_name: String, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	add_child(body)
	return body


func _box(parent: Node3D, size: Vector3, at: Vector3, material: String, collide: bool, basis: Basis = Basis()) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = cube
	instance.material_override = _materials[material]
	instance.transform = Transform3D(basis, at)
	parent.add_child(instance)
	if collide:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.transform = Transform3D(basis, at)
		parent.add_child(shape)


func _paint(parent: Node3D, size: Vector3, at: Vector3, material: String) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = cube
	instance.material_override = _materials[material]
	instance.position = at
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)


func _lamp(parent: Node3D, at: Vector3, material: Material) -> void:
	var dot := SphereMesh.new()
	dot.radius = 0.18
	dot.height = 0.3
	var instance := MeshInstance3D.new()
	instance.mesh = dot
	instance.material_override = material
	instance.position = at
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)

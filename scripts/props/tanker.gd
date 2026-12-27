@tool
class_name Tanker
extends Node3D
## Pétrolier amarré à une bouée de chargement (en tête, vers -Z) : une
## coque de `LENGTH` m, pont à `DECK_HEIGHT` m au-dessus de l'eau, que l'on
## visite. Sur le pont : collecteur et tuyauteries au milieu, passerelle
## surélevée dans l'axe, grues à manches, treuils, gaillard d'avant ; à
## l'arrière, le château (`Tower` de trois niveaux : escalier intérieur,
## portes sur le pont, toit-terrasse) et sa cheminée. Deux échelles de
## pilote, une par bord, montent de l'eau au pont.
##
## La coque, haute et longue, cache ce qui passe derrière elle : une
## embarcation peut s'en servir pour approcher sans être vue. La bouée,
## sa manche flottante et l'aussière de tête sont à `BUOY_DISTANCE` m
## devant l'étrave.
##
## Repère : milieu de la coque au niveau de la mer, étrave vers -Z.
##
## Objectifs (vides : aucun) : `bridge_objective`, un opérateur sur la
## passerelle (dernier étage du château) sans garde debout dans le château ;
## `loading_objective`, un opérateur qui reste `CUT_TIME` s contre la bouée
## (à la nage) largue la manche de chargement.

## Coque et pont : sol (marche, clics) et obstacle ; superstructures :
## obstacle.
const LAYER_FLOOR := 0b11
const LAYER_SOLID := 0b10
const LENGTH := 140.0
const BEAM := 24.0
const DECK_HEIGHT := 9.0
const DRAFT := 8.0
## Longueur de l'étrave effilée, à l'avant de la partie droite (m).
const BOW := 16.0
const BUOY_DISTANCE := 40.0
const BUOY_RADIUS := 5.0
## Château : emprise, centre (repère du nœud, sur le pont).
const CASTLE := Vector2(20.0, 12.0)
const CASTLE_Z := 54.0

## Marge (m) autour de la coque, retirée de la zone de nage.
const SWIM_MARGIN := 0.6
## Bouée : distance (m) au bord où l'on travaille, temps pour larguer la
## manche (s) ; intervalle des vérifications (s).
const CUT_REACH := 3.0
const CUT_TIME := 4.0
const CHECK_INTERVAL := 0.5

@export var bridge_objective: StringName = &""
@export var loading_objective: StringName = &""

var bridge_taken: bool = false
var loading_cut: bool = false
var _hose: Node3D
var _cut_held: float = 0.0
var _check_left: float = 0.0

var castle: Tower
var _materials: Dictionary = {}


func _ready() -> void:
	_materials = {
		"hull": _material(Color(0.12, 0.16, 0.2), 0.7, 0.3),
		"boot": _material(Color(0.5, 0.12, 0.1), 0.8, 0.1),
		"deck": _material(Color(0.42, 0.18, 0.14), 0.85, 0.1),
		"white": _material(Color(0.88, 0.88, 0.85), 0.7, 0.0),
		"pipe": _material(Color(0.55, 0.56, 0.5), 0.6, 0.5),
		"yellow": _material(Color(0.9, 0.7, 0.1), 0.6, 0.2),
		"dark": _material(Color(0.12, 0.12, 0.13), 0.7, 0.3),
		"red": _material(Color(0.75, 0.15, 0.1), 0.6, 0.2),
		"orange": _material(Color(1.0, 0.45, 0.05), 0.7, 0.0),
		"hose": _material(Color(0.08, 0.08, 0.08), 0.9, 0.0),
	}
	_build_hull()
	_build_deck_gear()
	_build_castle()
	_build_buoy()
	if not Engine.is_editor_hint():
		add_to_group(Water.SWIM_BLOCKERS)
		add_to_group(QuickSave.GROUP)


## Centre de la bouée, à la surface (global).
func buoy_point() -> Vector3:
	return to_global(Vector3(0, 0, -LENGTH * 0.5 - BUOY_DISTANCE))


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or (bridge_objective == &"" and loading_objective == &""):
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	if bridge_objective != &"" and not bridge_taken:
		_check_bridge()
	if loading_objective != &"" and not loading_cut:
		_check_buoy()


func _check_bridge() -> void:
	var taker: Commando = null
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and castle.storey_of(unit.global_position + Vector3.UP * 0.3) == castle.storeys - 1:
			taker = unit
	if taker == null:
		return
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy and not enemy.is_dead and not enemy.is_stunned() and castle.storey_of(enemy.global_position + Vector3.UP * 0.3) >= 0:
			return
	bridge_taken = true
	EventBus.objective_completed.emit(bridge_objective)
	EventBus.radio_message.emit("%s : « Passerelle du pétrolier prise. Le navire est à nous. »" % taker.display_name)


func _check_buoy() -> void:
	var center := buoy_point()
	var worker: Commando = null
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead or absf(unit.global_position.y - center.y) > 1.5:
			continue
		if Vector2(unit.global_position.x - center.x, unit.global_position.z - center.z).length() <= BUOY_RADIUS + CUT_REACH:
			worker = unit
	if worker == null:
		_cut_held = 0.0
		return
	if _cut_held == 0.0:
		worker.flash_message("Largage de la manche…")
	_cut_held += CHECK_INTERVAL
	if _cut_held >= CUT_TIME:
		cut_loading()
		EventBus.radio_message.emit("%s : « Manche larguée, le chargement est coupé. »" % worker.display_name)


## Largue la manche de chargement (elle disparaît).
func cut_loading() -> void:
	loading_cut = true
	if _hose:
		_hose.visible = false
	if loading_objective != &"":
		EventBus.objective_completed.emit(loading_objective)


func save_state() -> Dictionary:
	return {"bridge": bridge_taken, "cut": loading_cut}


func load_state(data: Dictionary) -> void:
	bridge_taken = data.get("bridge", false)
	loading_cut = data.get("cut", false)
	if _hose:
		_hose.visible = not loading_cut
		for side: float in [-1.0, 1.0]:
			var ladder := Ladder.new()
			ladder.name = "PilotLadder%s" % ("Port" if side < 0.0 else "Starboard")
			ladder.height = DECK_HEIGHT
			ladder.top_inset = 0.8
			ladder.foot_distance = 0.9
			ladder.transform = Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(side * BEAM * 0.5, 0.0, 8.0))
			add_child(ladder)


## Contour de la coque au ras de l'eau (monde, (x, z)), marge comprise :
## la zone de nage le contourne (`Water.SWIM_BLOCKERS`). La bouée aussi.
func swim_footprint() -> PackedVector2Array:
	var half := BEAM * 0.5 + SWIM_MARGIN
	var stern := LENGTH * 0.5 + SWIM_MARGIN
	var z0 := -LENGTH * 0.5 + BOW
	var local: Array[Vector3] = [Vector3(-half, 0, stern), Vector3(half, 0, stern), Vector3(half, 0, z0), Vector3(0, 0, -LENGTH * 0.5 - SWIM_MARGIN), Vector3(-half, 0, z0)]
	var outline := PackedVector2Array()
	for point in local:
		var at := to_global(point)
		outline.append(Vector2(at.x, at.z))
	return outline


# --- Coque ----------------------------------------------------------------------

func _build_hull() -> void:
	var hull := _body("Hull", LAYER_FLOOR)
	var half := BEAM * 0.5
	var straight := LENGTH - BOW
	var z0 := -LENGTH * 0.5 + BOW
	var mid := Vector3(0, (DECK_HEIGHT - DRAFT) * 0.5, z0 + straight * 0.5)
	_box(hull, Vector3(BEAM, DECK_HEIGHT + DRAFT, straight), mid, "hull", true)
	_box(hull, Vector3(BEAM + 0.05, 1.6, straight + 0.05), Vector3(0, 0.2, mid.z), "boot", false)
	_box(hull, Vector3(BEAM - 0.4, 0.1, straight - 0.4), Vector3(0, DECK_HEIGHT + 0.01, mid.z), "deck", false)
	# Étrave : prisme effilé (pont triangulaire), collision convexe.
	var tip := Vector3(0, 0, -LENGTH * 0.5)
	var points := PackedVector3Array()
	for y: float in [-DRAFT, DECK_HEIGHT]:
		points.append(Vector3(-half, y, z0))
		points.append(Vector3(half, y, z0))
		points.append(Vector3(tip.x, y, tip.z if y > 0.0 else tip.z + 4.0))
	var shape := CollisionShape3D.new()
	var convex := ConvexPolygonShape3D.new()
	convex.points = points
	shape.shape = convex
	hull.add_child(shape)
	var bow := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := [[0, 1, 2], [3, 5, 4], [0, 2, 5], [0, 5, 3], [1, 4, 5], [1, 5, 2]]
	for tri: Array in tris:
		var a: Vector3 = points[tri[0]]
		var b: Vector3 = points[tri[1]]
		var c: Vector3 = points[tri[2]]
		var normal := (b - a).cross(c - a).normalized()
		for p: Vector3 in [a, c, b]:
			st.set_normal(-normal)
			st.add_vertex(p)
	bow.mesh = st.commit()
	bow.material_override = _materials["hull"]
	hull.add_child(bow)
	var deck_tip := MeshInstance3D.new()
	var dst := SurfaceTool.new()
	dst.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in [Vector3(-half + 0.2, DECK_HEIGHT + 0.01, z0), Vector3(0, DECK_HEIGHT + 0.01, tip.z + 0.4), Vector3(half - 0.2, DECK_HEIGHT + 0.01, z0)]:
		dst.set_normal(Vector3.UP)
		dst.add_vertex(p)
	deck_tip.mesh = dst.commit()
	deck_tip.material_override = _materials["deck"]
	hull.add_child(deck_tip)
	# Pavois bas le long des bords (décor) et lisse.
	var deco := _body("Bulwark", 0)
	for side: float in [-1.0, 1.0]:
		_box(deco, Vector3(0.15, 1.0, straight - 4.0), Vector3(side * (half - 0.1), DECK_HEIGHT + 0.5, mid.z + 2.0), "white", false)
		var bow_a := Vector3(side * (half - 0.1), DECK_HEIGHT + 0.5, z0)
		var bow_b := Vector3(0, DECK_HEIGHT + 0.5, tip.z + 0.6)
		_beam(deco, bow_a, bow_b, 0.15, "white", 1.0)
	_box(deco, Vector3(BEAM - 0.2, 1.0, 0.15), Vector3(0, DECK_HEIGHT + 0.5, LENGTH * 0.5 - 0.1), "white", false)
	# Nom et marques.
	for side: float in [-1.0, 1.0]:
		var name_plate := Label3D.new()
		name_plate.text = "NORDIC SPIRIT"
		name_plate.font_size = 220
		name_plate.pixel_size = 0.01
		name_plate.modulate = Color(0.92, 0.92, 0.9)
		name_plate.outline_size = 0
		name_plate.position = Vector3(side * (half + 0.03), DECK_HEIGHT - 2.0, z0 + 6.0)
		name_plate.rotation.y = side * PI * 0.5
		deco.add_child(name_plate)


# --- Équipement du pont -------------------------------------------------------------

func _build_deck_gear() -> void:
	var y := DECK_HEIGHT
	var solid := _body("DeckGear", LAYER_SOLID)
	var deco := _body("DeckDecor", 0)
	# Passerelle surélevée dans l'axe (décor, on passe dessous).
	var z_start := -LENGTH * 0.5 + BOW + 2.0
	var z_end := CASTLE_Z - CASTLE.y * 0.5 - 1.0
	_box(deco, Vector3(1.4, 0.1, z_end - z_start), Vector3(-3.0, y + 2.4, (z_start + z_end) * 0.5), "yellow", false)
	var z := z_start
	while z < z_end:
		_beam(deco, Vector3(-3.6, y, z), Vector3(-3.6, y + 2.4, z), 0.12, "yellow")
		_beam(deco, Vector3(-2.4, y, z), Vector3(-2.4, y + 2.4, z), 0.12, "yellow")
		z += 6.0
	# Nappes de tuyaux le long du pont (couvert bas).
	for k in 4:
		var x := 1.0 + k * 0.7
		_cylinder_z(solid, 0.25, z_end - z_start, Vector3(x, y + 0.5, (z_start + z_end) * 0.5), "pipe", k == 0)
	# Collecteur au milieu : blocs de vannes, bras de chargement.
	for side: float in [-1.0, 1.0]:
		for k in 4:
			var at := Vector3(side * 7.0, y + 0.8, -6.0 + k * 3.0)
			_box(solid, Vector3(4.0, 1.6, 1.0), at, "red" if k % 2 == 0 else "pipe", true)
		_beam(deco, Vector3(side * 5.0, y, 6.0), Vector3(side * 8.0, y + 7.0, 2.0), 0.4, "white")
		_beam(deco, Vector3(side * 8.0, y + 7.0, 2.0), Vector3(side * 11.0, y + 4.0, 0.0), 0.3, "white")
	_box(solid, Vector3(10.0, 2.0, 3.0), Vector3(0, y + 1.0, 0.0), "pipe", true)
	# Treuils et bittes à l'avant, gaillard.
	for side: float in [-1.0, 1.0]:
		_cylinder_x(solid, 0.9, 2.4, Vector3(side * 4.0, y + 0.9, -LENGTH * 0.5 + BOW + 6.0), "dark", true)
		for k in 3:
			var bollard := Vector3(side * 9.5, y + 0.4, -30.0 + k * 30.0)
			_box(solid, Vector3(0.6, 0.8, 1.4), bollard, "dark", true)
	# Grues à manches.
	for zc: float in [-20.0, 20.0]:
		_box(solid, Vector3(1.2, 6.0, 1.2), Vector3(-9.0, y + 3.0, zc), "white", true)
		_beam(deco, Vector3(-9.0, y + 6.0, zc), Vector3(-2.0, y + 9.0, zc + 4.0), 0.35, "white")


# --- Château --------------------------------------------------------------------

func _build_castle() -> void:
	castle = Tower.new()
	castle.name = "Castle"
	castle.storeys = 3
	castle.storey_height = 3.0
	castle.size = CASTLE
	castle.wall_texture = ""
	castle.wall_color = Color(0.9, 0.9, 0.87)
	castle.floor_color = Color(0.5, 0.5, 0.48)
	castle.roof_color = Color(0.35, 0.36, 0.36)
	castle.doors = [Vector3(1, 2.0, 0), Vector3(3, -2.0, 0), Vector3(0, -6.0, 0)]
	castle.windows = [Vector2(2, 3.0), Vector2(2, 7.0), Vector2(0, -6.0), Vector2(0, 0.0), Vector2(0, 6.0), Vector2(1, -3.0), Vector2(3, 3.0)]
	castle.position = Vector3(0.0, DECK_HEIGHT, CASTLE_Z)
	add_child(castle)
	var deco := _body("Funnel", LAYER_SOLID)
	var y := DECK_HEIGHT + castle.storeys * castle.storey_height
	# Passerelle de navigation : ailerons de part et d'autre du toit.
	_box(deco, Vector3(BEAM - 1.0, 0.3, 2.5), Vector3(0, y + 0.15, CASTLE_Z - CASTLE.y * 0.5 + 1.0), "white", false)
	# Cheminée, en arrière du château.
	_box(deco, Vector3(4.0, 8.0, 5.0), Vector3(0, DECK_HEIGHT + 4.0, CASTLE_Z + CASTLE.y * 0.5 + 3.5), "red", true)
	_box(deco, Vector3(4.2, 1.2, 5.2), Vector3(0, DECK_HEIGHT + 7.6, CASTLE_Z + CASTLE.y * 0.5 + 3.5), "dark", false)
	# Mât radar.
	_beam(deco, Vector3(0, y, CASTLE_Z + 2.0), Vector3(0, y + 6.0, CASTLE_Z + 2.0), 0.2, "white")
	_box(deco, Vector3(3.0, 0.2, 0.4), Vector3(0, y + 5.0, CASTLE_Z + 2.0), "dark", false)
	# Canot de sauvetage en chute libre, sur la poupe.
	_box(deco, Vector3(3.0, 3.0, 7.0), Vector3(0, DECK_HEIGHT + 2.0, LENGTH * 0.5 - 4.0), "orange", true, Basis(Vector3.RIGHT, -0.5))


# --- Bouée de chargement --------------------------------------------------------

func _build_buoy() -> void:
	var buoy := _body("Buoy", LAYER_SOLID)
	var at := Vector3(0, 0, -LENGTH * 0.5 - BUOY_DISTANCE)
	var drum := CylinderMesh.new()
	drum.top_radius = BUOY_RADIUS
	drum.bottom_radius = BUOY_RADIUS + 0.5
	drum.height = 4.0
	_mesh(buoy, drum, Transform3D(Basis(), at + Vector3(0, 0.5, 0)), "orange")
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = BUOY_RADIUS
	cylinder.height = 6.0
	shape.shape = cylinder
	shape.position = at
	buoy.add_child(shape)
	var turntable := CylinderMesh.new()
	turntable.top_radius = 2.0
	turntable.bottom_radius = 2.4
	turntable.height = 1.6
	_mesh(buoy, turntable, Transform3D(Basis(), at + Vector3(0, 3.3, 0)), "dark")
	_box(buoy, Vector3(0.8, 2.0, 0.8), at + Vector3(0, 5.0, 0), "yellow", false)
	# Aussière de tête (tendue) et manche flottante (en arcs sur l'eau).
	var bow := Vector3(0, DECK_HEIGHT - 1.0, -LENGTH * 0.5 + 1.0)
	_beam(buoy, at + Vector3(0, 3.0, BUOY_RADIUS - 1.0), bow, 0.18, "dark")
	var start := at + Vector3(2.0, 0.3, BUOY_RADIUS)
	var end := Vector3(BEAM * 0.5 + 2.0, 0.3, -2.0)
	var previous := start
	_hose = Node3D.new()
	_hose.name = "Hose"
	add_child(_hose)
	for k in range(1, 15):
		var t := k / 14.0
		var point := start.lerp(end, t) + Vector3(sin(t * PI) * 8.0, 0.0, 0.0)
		_beam(_hose, previous, point, 0.5, "hose")
		previous = point
	_beam(_hose, end, Vector3(BEAM * 0.5 - 1.0, DECK_HEIGHT + 0.6, -2.0), 0.5, "hose")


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


func _mesh(parent: Node3D, mesh: Mesh, frame: Transform3D, material: String) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _materials[material]
	instance.transform = frame
	parent.add_child(instance)


func _box(body: StaticBody3D, size: Vector3, at: Vector3, material: String, collide: bool, basis: Basis = Basis()) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	_mesh(body, cube, Transform3D(basis, at), material)
	if collide:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.transform = Transform3D(basis, at)
		body.add_child(shape)


func _cylinder_z(body: StaticBody3D, radius: float, length: float, at: Vector3, material: String, collide: bool) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = length
	_mesh(body, cylinder, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), material)
	if collide:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(radius * 2.0 + 2.1, radius * 2.0, length)
		shape.shape = box
		shape.position = at + Vector3(1.05, 0, 0)
		body.add_child(shape)


func _cylinder_x(body: StaticBody3D, radius: float, length: float, at: Vector3, material: String, collide: bool) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = length
	_mesh(body, cylinder, Transform3D(Basis(Vector3.BACK, PI * 0.5), at), material)
	if collide:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(length, radius * 2.0, radius * 2.0)
		shape.shape = box
		shape.position = at
		body.add_child(shape)


## Poutre de `a` à `b` (décor) ; `height` aplatit la section.
func _beam(body: Node3D, a: Vector3, b: Vector3, width: float, material: String, height: float = -1.0) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var direction := (b - a) / length
	var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var cube := BoxMesh.new()
	cube.size = Vector3(width, height if height > 0.0 else width, length)
	_mesh(body, cube, Transform3D(Basis.looking_at(direction, up), (a + b) * 0.5), material)

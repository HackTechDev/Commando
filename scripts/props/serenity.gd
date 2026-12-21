@tool
class_name Serenity
extends StaticBody3D
## Le Serenity, cargo de classe Firefly, posé (décor solide, 164 m de long).
## Modèle Blender converti en scène Godot native (`tools/godot/serenity_scene.gd`,
## voir `assets/TEXTURES.md`), lue depuis `AssetPaths.models_dir()` :
## `serenity/serenity.scn` contient les pièces déjà peintes, orientées (avant
## vers -Z), posées au sol et centrées (`Model`), et la collision tirée d'une
## version très simplifiée (`Body/Hull`, couche des occultants) : on passe sous
## les ailes et entre les pieds, pas à travers la coque.
##
## Soute praticable : le corps principal (plancher à `BAY_FLOOR`, de
## `BAY_FRONT` à `BAY_BACK`) est creusé dans la collision et fermé par des
## parois simples. La porte avant inclinée, sous le cou, s'abaisse en rampe
## jusqu'au sol (`cargo_open`, pupitre `TriggerZone` à méta
## `serenity_action` = "cargo") ; la rampe n'est praticable qu'une fois au
## sol. Vu du dessus, la coque s'estompe quand elle cache un opérateur
## (`OcclusionFader`), presque entièrement s'il est à bord (`ABOARD_FADE`) ;
## l'aménagement de la soute (nœud `Interior`) reste net.
##
## Fichier manquant : un pavé gris marqué « Modèle manquant » le remplace
## (collision comprise).

const LAYER_FLOOR := 1 << 0
const LAYER_OCCLUDERS := 1 << 1
const SCENE_FILE := "serenity/serenity.scn"
## Teinte de la rampe, celle de la coque.
const HULL_COLOR := Color(0.53, 0.5, 0.45)
## Soute (repère du nœud, mètres) : plancher, demi-largeur praticable,
## avant (porte), fond et plafond.
const BAY_FLOOR := 5.6
const BAY_HALF := 12.8
const BAY_FRONT := -15.6
const BAY_BACK := 22.0
const BAY_TOP := 32.0
const WALL := 0.8
## Porte-rampe : charnière basse, demi-largeur, longueur, épaisseur, et
## pièce du modèle qu'elle remplace une fois en mouvement.
const HINGE := Vector3(0.0, BAY_FLOOR, BAY_FRONT)
const RAMP_HALF := 7.2
const RAMP_LENGTH := 9.5
const RAMP_THICK := 0.4
const DOOR_PART := "BodyCargoBayDoors"
## Haut de l'ouverture de la porte.
const DOOR_TOP := 13.8
## Inclinaison de la porte fermée (le haut penché vers l'avant).
const DOOR_ANGLE := deg_to_rad(59.7)
## Collision du modèle retirée autour de la soute (remplacée par les parois).
const BAY_CUT := AABB(Vector3(-18.0, 2.0, -21.0), Vector3(36.0, 36.0, 46.0))
const OPEN_TIME := 7.0
## Opacité retirée à la coque quand un opérateur est à bord.
const ABOARD_FADE := 0.95
## Aménagement : passerelle en U (côtés et fond) à `CATWALK_HEIGHT` au-dessus
## du plancher, large de `CATWALK_WIDTH`, garde-corps de `RAIL_HEIGHT` ; un
## escalier de chaque côté, de `STAIR_FOOT` (z, au plancher) jusqu'à la
## passerelle du fond.
const CATWALK_HEIGHT := 8.0
const CATWALK_WIDTH := 3.0
const CATWALK_THICK := 0.3
const RAIL_HEIGHT := 1.1
const STAIR_WIDTH := 2.6
const STAIR_FOOT := 5.0
## Piles de caisses (repère du nœud, au plancher) : coin, colonnes (x) ×
## rangées (z) × étages.
const CRATE_STACKS: Array[Array] = [
	[Vector3(-6.0, 0.0, -6.0), Vector3i(3, 2, 2)],
	[Vector3(4.5, 0.0, -2.0), Vector3i(2, 2, 1)],
	[Vector3(-3.0, 0.0, 10.0), Vector3i(4, 2, 3)],
	[Vector3(3.0, 0.0, 15.0), Vector3i(2, 3, 2)],
	[Vector3(-10.5, 0.0, -2.0), Vector3i(1, 3, 1)],
]
const CRATE_SCENE := preload("res://scenes/props/crate.tscn")
const CRATE_SIZE := 1.2
## Pavé de remplacement : longueur, largeur, hauteur (m).
const PLACEHOLDER := Vector3(100.0, 24.0, 164.0)

## Objectif rempli quand un opérateur entre dans une zone (`TriggerZone`)
## qui désigne le vaisseau (carte d'essai) ; "" : aucun.
@export var zone_objective: StringName = &""

## Porte-rampe : 0 fermée, 1 au sol.
@export_range(0.0, 1.0) var cargo_open: float = 0.0:
	set(value):
		cargo_open = clampf(value, 0.0, 1.0)
		_pose_ramp()

## Modèle (nœud `Model` de la scène convertie), ou null.
var model: Node3D
## Boîte du modèle dans le repère du nœud.
var bounds := AABB()

var _ramp: Node3D
var _door_part: MeshInstance3D
var _ramp_floor: StaticBody3D
var _door_plug: StaticBody3D
var _tween: Tween
## Aménagement de la soute (plancher, passerelles, rampe, éclairage) : jamais
## estompé.
var _interior: Node3D


func _ready() -> void:
	for child in get_children():
		child.free()
	collision_layer = LAYER_OCCLUDERS
	collision_mask = 0
	var scene := load_scene(AssetPaths.models_dir().path_join(SCENE_FILE))
	if scene == null:
		_placeholder()
		return
	model = scene.get_node("Model") as Node3D
	_door_part = model.find_child(DOOR_PART, true, false) as MeshInstance3D
	# Le vaisseau porte lui-même la collision : c'est lui que touchent les
	# rayons (clics, estompage).
	for part: Node in [model, scene.get_node("Body/Hull")]:
		part.owner = null
		for child in part.find_children("*", "", true, false):
			child.owner = null
		part.get_parent().remove_child(part)
		add_child(part)
	scene.free()
	bounds = mesh_bounds(model)
	_build_bay()
	_pose_ramp()
	_apply_door(cargo_open >= 1.0)


## Scène convertie, ou null (fichier absent ou illisible).
static func load_scene(path: String) -> Node3D:
	if not FileAccess.file_exists(path):
		push_warning("Serenity : scène introuvable, %s (tools/godot/serenity_scene.gd)" % path)
		return null
	var packed := load(path) as PackedScene
	return packed.instantiate() as Node3D if packed else null


static func make_material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


## Boîte des maillages de `root`, dans le repère de son parent.
static func mesh_bounds(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		var local := relative(mesh, root)
		var part := (root.transform * local) * mesh.mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box


## Transformation de `node` dans le repère de `root`.
static func relative(node: Node3D, root: Node3D) -> Transform3D:
	var xform := Transform3D.IDENTITY
	var current: Node = node
	while current and current != root:
		xform = (current as Node3D).transform * xform
		current = current.get_parent()
	return xform


func _add_box(box: AABB) -> void:
	var shape := BoxShape3D.new()
	shape.size = box.size
	var collision := CollisionShape3D.new()
	collision.name = "Box"
	collision.shape = shape
	collision.position = box.get_center()
	add_child(collision)


# --- Soute ------------------------------------------------------------------

## Vrai si `at` (repère du nœud) est dans la soute.
static func in_bay(at: Vector3) -> bool:
	return absf(at.x) <= BAY_HALF and at.z >= BAY_FRONT and at.z <= BAY_BACK and at.y >= BAY_FLOOR - 0.5


## Bout de la rampe au sol (z).
static func ramp_foot() -> float:
	return HINGE.z - sqrt(RAMP_LENGTH * RAMP_LENGTH - HINGE.y * HINGE.y)


## Plancher, parois, plafond, rampe et bouchon de porte, éclairage.
func _build_bay() -> void:
	_interior = Node3D.new()
	_interior.name = "Interior"
	_interior.set_meta(OcclusionFader.KEEP_META, true)
	add_child(_interior)
	var outer := BAY_HALF + WALL
	var height := BAY_TOP - BAY_FLOOR
	# Parois (couche des occultants, sur le corps du vaisseau).
	for box: AABB in [
		AABB(Vector3(-outer, BAY_FLOOR, BAY_FRONT - WALL), Vector3(WALL, height, BAY_BACK - BAY_FRONT + WALL * 2.0)),
		AABB(Vector3(BAY_HALF, BAY_FLOOR, BAY_FRONT - WALL), Vector3(WALL, height, BAY_BACK - BAY_FRONT + WALL * 2.0)),
		AABB(Vector3(-outer, BAY_FLOOR, BAY_BACK), Vector3(outer * 2.0, height, WALL)),
		AABB(Vector3(-outer, BAY_FLOOR, BAY_FRONT - WALL), Vector3(outer - RAMP_HALF, height, WALL)),
		AABB(Vector3(RAMP_HALF, BAY_FLOOR, BAY_FRONT - WALL), Vector3(outer - RAMP_HALF, height, WALL)),
		AABB(Vector3(-RAMP_HALF, DOOR_TOP, BAY_FRONT - WALL), Vector3(RAMP_HALF * 2.0, BAY_TOP - DOOR_TOP, WALL)),
		AABB(Vector3(-outer, BAY_TOP, BAY_FRONT - WALL), Vector3(outer * 2.0, WALL, BAY_BACK - BAY_FRONT + WALL * 2.0)),
	]:
		_add_box(box)
	var faces := PackedVector3Array()
	_floor_quad(faces, Vector3(-BAY_HALF, BAY_FLOOR, BAY_FRONT), Vector3(BAY_HALF, BAY_FLOOR, BAY_FRONT), Vector3(BAY_HALF, BAY_FLOOR, BAY_BACK), Vector3(-BAY_HALF, BAY_FLOOR, BAY_BACK))
	_floor_body("BayFloor", faces)
	var ramp := PackedVector3Array()
	var foot := ramp_foot()
	_floor_quad(ramp, Vector3(-RAMP_HALF, 0.0, foot), Vector3(RAMP_HALF, 0.0, foot), Vector3(RAMP_HALF, BAY_FLOOR, BAY_FRONT), Vector3(-RAMP_HALF, BAY_FLOOR, BAY_FRONT))
	_ramp_floor = _floor_body("RampFloor", ramp)
	_door_plug = StaticBody3D.new()
	_door_plug.name = "DoorPlug"
	_door_plug.collision_mask = 0
	add_child(_door_plug)
	var plug := CollisionShape3D.new()
	var plug_box := BoxShape3D.new()
	plug_box.size = Vector3(RAMP_HALF * 2.0, DOOR_TOP - BAY_FLOOR, WALL)
	plug.shape = plug_box
	plug.position = Vector3(0.0, (BAY_FLOOR + DOOR_TOP) * 0.5, BAY_FRONT - WALL * 0.5)
	_door_plug.add_child(plug)
	# Intérieur : plancher sombre et éclairage chaud.
	var deck := MeshInstance3D.new()
	deck.name = "BayDeck"
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(BAY_HALF * 2.0, 0.1, BAY_BACK - BAY_FRONT)
	deck_mesh.material = make_material(Color(0.24, 0.23, 0.21), 0.8, 0.4)
	deck.mesh = deck_mesh
	deck.position = Vector3(0.0, BAY_FLOOR - 0.05, (BAY_FRONT + BAY_BACK) * 0.5)
	_interior.add_child(deck)
	var lamp := OmniLight3D.new()
	lamp.name = "BayLight"
	lamp.light_color = Color(1.0, 0.85, 0.65)
	lamp.light_energy = 1.4
	lamp.omni_range = 24.0
	lamp.position = Vector3(0.0, BAY_FLOOR + 6.0, (BAY_FRONT + BAY_BACK) * 0.5)
	_interior.add_child(lamp)
	_furnish()
	# Rampe : pivot à la charnière, plateau le long de -Z.
	_ramp = Node3D.new()
	_ramp.name = "Ramp"
	_ramp.position = HINGE
	_interior.add_child(_ramp)
	var plate := MeshInstance3D.new()
	var plate_mesh := BoxMesh.new()
	plate_mesh.size = Vector3(RAMP_HALF * 2.0, RAMP_THICK, RAMP_LENGTH)
	plate_mesh.material = make_material(HULL_COLOR, 0.75, 0.3)
	plate.mesh = plate_mesh
	plate.position = Vector3(0.0, -RAMP_THICK * 0.5, -RAMP_LENGTH * 0.5)
	_ramp.add_child(plate)


## Passerelle en U, escaliers, garde-corps, caisses et plafonniers, d'après
## les plans de la soute du vaisseau de la série.
func _furnish() -> void:
	var deck := BAY_FLOOR + CATWALK_HEIGHT
	var inner := BAY_HALF - CATWALK_WIDTH
	var back := BAY_BACK - CATWALK_WIDTH
	var metal := make_material(Color(0.2, 0.2, 0.19), 0.6, 0.6)
	var rail := make_material(Color(0.75, 0.6, 0.2), 0.5, 0.5)
	# Passerelles : sol praticable (couche 1) et plateau visible.
	var faces := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		_floor_quad(faces, Vector3(side * inner, deck, BAY_FRONT), Vector3(side * BAY_HALF, deck, BAY_FRONT), Vector3(side * BAY_HALF, deck, back), Vector3(side * inner, deck, back))
		_slab(Vector3(side * (inner + BAY_HALF) * 0.5, deck, (BAY_FRONT + back) * 0.5), Vector3(CATWALK_WIDTH, CATWALK_THICK, back - BAY_FRONT), metal)
	_floor_quad(faces, Vector3(-BAY_HALF, deck, back), Vector3(BAY_HALF, deck, back), Vector3(BAY_HALF, deck, BAY_BACK), Vector3(-BAY_HALF, deck, BAY_BACK))
	_slab(Vector3(0.0, deck, (back + BAY_BACK) * 0.5), Vector3(BAY_HALF * 2.0, CATWALK_THICK, CATWALK_WIDTH), metal)
	# Escaliers : du plancher (z = STAIR_FOOT) au bord de la passerelle du
	# fond, le long de la passerelle latérale.
	var stair_in := inner - STAIR_WIDTH
	var run := back - STAIR_FOOT
	var slope := sqrt(run * run + CATWALK_HEIGHT * CATWALK_HEIGHT)
	var tilt := atan2(CATWALK_HEIGHT, run)
	var middle_y := (BAY_FLOOR + deck) * 0.5
	var middle_z := (STAIR_FOOT + back) * 0.5
	for side: float in [-1.0, 1.0]:
		_floor_quad(faces, Vector3(side * stair_in, BAY_FLOOR, STAIR_FOOT), Vector3(side * inner, BAY_FLOOR, STAIR_FOOT), Vector3(side * inner, deck, back), Vector3(side * stair_in, deck, back))
		var flight := MeshInstance3D.new()
		var flight_mesh := BoxMesh.new()
		flight_mesh.size = Vector3(STAIR_WIDTH, CATWALK_THICK, slope)
		flight_mesh.material = metal
		flight.mesh = flight_mesh
		flight.position = Vector3(side * (stair_in + inner) * 0.5, middle_y - CATWALK_THICK * 0.5, middle_z)
		# Montée vers +Z : rotation négative autour de X.
		flight.rotation.x = -tilt
		_interior.add_child(flight)
		# Garde-corps de l'escalier, côté vide.
		_rail_box(Vector3(side * stair_in, middle_y + RAIL_HEIGHT * 0.5, middle_z), Vector3(0.1, RAIL_HEIGHT, slope), rail, -tilt)
	_floor_body("Catwalks", faces)
	# Garde-corps des passerelles, côté vide (ouvert au débouché des escaliers).
	for side: float in [-1.0, 1.0]:
		_rail(Vector3(side * inner, deck, BAY_FRONT), Vector3(side * inner, deck, back), rail)
	_rail(Vector3(-stair_in, deck, back), Vector3(stair_in, deck, back), rail)
	# Caisses.
	for stack: Array in CRATE_STACKS:
		var corner: Vector3 = stack[0]
		var count: Vector3i = stack[1]
		for x in count.x:
			for z in count.y:
				for y in count.z:
					var crate := CRATE_SCENE.instantiate() as Node3D
					crate.position = Vector3(corner.x + x * CRATE_SIZE, BAY_FLOOR + y * CRATE_SIZE, corner.z + z * CRATE_SIZE)
					add_child(crate)
	# Plafonniers.
	for z: float in [BAY_FRONT + 8.0, (BAY_FRONT + BAY_BACK) * 0.5, BAY_BACK - 8.0]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.85, 0.65)
		lamp.light_energy = 1.2
		lamp.omni_range = 18.0
		lamp.position = Vector3(0.0, deck + 4.0, z)
		_interior.add_child(lamp)


## Plateau visible, `center` au niveau de sa face supérieure.
func _slab(center: Vector3, size: Vector3, material: Material) -> void:
	var slab := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	slab.mesh = box
	slab.position = center - Vector3(0.0, size.y * 0.5, 0.0)
	_interior.add_child(slab)


## Garde-corps droit de `a` à `b` (au niveau du sol) : barre visible et
## paroi de collision (couche des occultants) qui borde la navigation.
func _rail(a: Vector3, b: Vector3, material: Material) -> void:
	var size := (b - a).abs() + Vector3(0.1, 0.0, 0.1)
	_rail_box((a + b) * 0.5 + Vector3(0.0, RAIL_HEIGHT * 0.5, 0.0), Vector3(size.x, RAIL_HEIGHT, size.z), material, 0.0)


## Boîte de garde-corps (centre, taille, inclinaison autour de X) : barre
## visible en haut, collision pleine.
func _rail_box(center: Vector3, size: Vector3, material: Material, tilt: float) -> void:
	var basis := Basis(Vector3.RIGHT, tilt)
	var bar := MeshInstance3D.new()
	var bar_mesh := BoxMesh.new()
	bar_mesh.size = Vector3(size.x, 0.08, size.z)
	bar_mesh.material = material
	bar.mesh = bar_mesh
	bar.transform = Transform3D(basis, center + basis * Vector3(0.0, size.y * 0.5, 0.0))
	_interior.add_child(bar)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = Transform3D(basis, center)
	add_child(shape)


## Estompage de la coque (`OcclusionFader`) : presque entière si un
## opérateur est à bord, comme les autres décors sinon.
func occlusion_fade() -> float:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Node3D
		if unit and in_bay(to_local(unit.global_position)):
			return ABOARD_FADE
	return OcclusionFader.FADE


## Pose la rampe selon `cargo_open` ; la porte du modèle ne s'affiche que
## fermée.
func _pose_ramp() -> void:
	if _ramp == null:
		return
	var down := -asin(HINGE.y / RAMP_LENGTH)
	_ramp.rotation.x = lerpf(DOOR_ANGLE, down, ease(cargo_open, -2.0))
	_ramp.visible = cargo_open > 0.0 or _door_part == null
	if _door_part:
		_door_part.visible = cargo_open <= 0.0


## Rampe praticable (au sol) ou porte fermée ; recalcule la navigation.
func _apply_door(down: bool) -> void:
	if _ramp_floor == null:
		return
	_ramp_floor.collision_layer = LAYER_FLOOR if down else 0
	_door_plug.collision_layer = 0 if down else LAYER_OCCLUDERS
	if is_inside_tree() and not Engine.is_editor_hint():
		EventBus.navigation_obstacle_moved.emit()


## Vrai si la rampe est au sol (on entre à pied).
func ramp_down() -> bool:
	return _ramp_floor != null and _ramp_floor.collision_layer != 0


func open_cargo() -> void:
	_animate(1.0)
	_tween.tween_callback(_apply_door.bind(true))


## Referme : la rampe cesse d'être praticable dès qu'elle se relève.
func close_cargo() -> void:
	_apply_door(false)
	_animate(0.0)


func _animate(goal: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "cargo_open", goal, OPEN_TIME * absf(goal - cargo_open))


func _floor_body(body_name: String, faces: PackedVector3Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = LAYER_FLOOR
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	concave.backface_collision = true
	concave.set_faces(faces)
	shape.shape = concave
	body.add_child(shape)
	add_child(body)
	return body


## Quadrilatère d'un sol, face praticable vers le haut.
static func _floor_quad(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for tri: Array in [[a, b, c], [a, c, d]]:
		var p: Vector3 = tri[0]
		var q: Vector3 = tri[1]
		var r: Vector3 = tri[2]
		if (q - p).cross(r - p).y > 0.0:
			faces.append_array([p, r, q])
		else:
			faces.append_array([p, q, r])


## Modèle manquant : pavé gris et étiquette, de la taille du vaisseau.
func _placeholder() -> void:
	bounds = AABB(Vector3(-PLACEHOLDER.x * 0.5, 0.0, -PLACEHOLDER.z * 0.5), PLACEHOLDER)
	var mesh := MeshInstance3D.new()
	mesh.name = "Placeholder"
	var box := BoxMesh.new()
	box.size = PLACEHOLDER
	mesh.mesh = box
	mesh.position = bounds.get_center()
	add_child(mesh)
	var label := Label3D.new()
	label.text = "Modèle manquant : %s" % AssetPaths.models_dir().path_join(SCENE_FILE)
	label.font_size = 64
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0.0, PLACEHOLDER.y + 4.0, 0.0)
	add_child(label)
	_add_box(bounds)


## Zone (`TriggerZone`) atteinte : pupitre de la soute (méta
## `serenity_action` = "cargo") qui ouvre ou ferme, ou objectif rempli (méta
## `serenity_objective`, sinon `zone_objective`).
func trigger(zone: Node) -> void:
	if zone and String(zone.get_meta(&"serenity_action", "")) == "cargo":
		if cargo_open < 0.5:
			open_cargo()
		else:
			close_cargo()
		return
	var id: StringName = zone.get_meta(&"serenity_objective", zone_objective) if zone else zone_objective
	if id != &"":
		EventBus.objective_completed.emit(id)

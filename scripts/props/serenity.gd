@tool
class_name Serenity
extends StaticBody3D
## Le Serenity, cargo de classe Firefly, posé (décor solide). Modèle externe,
## converti depuis Blender en glTF (`tools/blender/resize_model.py`, voir
## `assets/TEXTURES.md`) et lu à la volée depuis `AssetPaths.models_dir()` :
##
## - `serenity/serenity.glb` : le modèle affiché (82 m de long, allégé) ;
## - `serenity/serenity_collision.glb` : une version très simplifiée, dont
##   les faces forment la collision (couche des occultants) : on passe
##   sous les ailes et entre les pieds, pas à travers la coque.
##
## Le modèle d'origine n'a ni texture ni couleur (gris clair partout) : il
## est repeint au chargement d'après le nom de ses matériaux (`PAINT`) :
## coque gris chaud patiné, pièces de détail plus sombres, hublots, feux de
## position lumineux.
##
## Soute praticable : le corps principal (plancher à `BAY_FLOOR`, de
## `BAY_FRONT` à `BAY_BACK`) est creusé dans la collision et fermé par des
## parois simples. La porte avant inclinée, sous le cou, s'abaisse en rampe
## jusqu'au sol (`cargo_open`, pupitre `TriggerZone` à méta
## `serenity_action` = "cargo") ; la rampe n'est praticable qu'une fois au
## sol. Vu du dessus, le vaisseau s'estompe quand un opérateur est dedans
## (`OcclusionFader`).
##
## Le modèle est remis dans le repère du jeu : avant vers -Z, posé au sol
## (y = 0), centré sur le nœud. Fichier manquant : un pavé gris marqué
## « Modèle manquant » le remplace (collision comprise).

const LAYER_FLOOR := 1 << 0
const LAYER_OCCLUDERS := 1 << 1
const MODEL_FILE := "serenity/serenity.glb"
const COLLISION_FILE := "serenity/serenity_collision.glb"
## Le modèle Blender a son avant vers -X : quart de tour pour le mettre
## vers -Z.
const TURN := -PI * 0.5
## Peinture : préfixe du nom de matériau → [couleur, rugosité, métal,
## lumineux]. Le premier préfixe qui convient l'emporte.
const PAINT: Array[Array] = [
	["ClearGlass", Color(0.08, 0.1, 0.13), 0.1, 0.5, false],
	["GreenGlass", Color(0.15, 1.0, 0.35), 0.4, 0.0, true],
	["RedGlass", Color(1.0, 0.15, 0.1), 0.4, 0.0, true],
	["WhiteGlass", Color(1.0, 0.95, 0.82), 0.4, 0.0, true],
	["Glass", Color(0.36, 0.33, 0.3), 0.8, 0.35, false],
	["Black", Color(0.07, 0.07, 0.07), 0.85, 0.2, false],
	["SolarPanel", Color(0.12, 0.14, 0.32), 0.3, 0.5, false],
	["Material", Color(0.53, 0.5, 0.45), 0.75, 0.3, false],
]
## Soute (repère du nœud, mètres) : plancher, demi-largeur praticable,
## avant (porte), fond et plafond.
const BAY_FLOOR := 2.8
const BAY_HALF := 6.4
const BAY_FRONT := -7.8
const BAY_BACK := 11.0
const BAY_TOP := 16.0
const WALL := 0.8
## Porte-rampe : charnière basse, demi-largeur, longueur, épaisseur, et
## pièce du modèle qu'elle remplace une fois en mouvement.
const HINGE := Vector3(0.0, BAY_FLOOR, BAY_FRONT)
const RAMP_HALF := 3.6
const RAMP_LENGTH := 4.75
const RAMP_THICK := 0.25
const DOOR_PART := "BodyCargoBayDoors"
## Haut de l'ouverture de la porte.
const DOOR_TOP := 6.9
## Inclinaison de la porte fermée (le haut penché vers l'avant).
const DOOR_ANGLE := deg_to_rad(59.7)
## Collision du modèle retirée autour de la soute (remplacée par les parois).
const BAY_CUT := AABB(Vector3(-9.0, 1.0, -10.5), Vector3(18.0, 18.0, 23.0))
const OPEN_TIME := 5.0
## Pavé de remplacement : longueur, largeur, hauteur (m).
const PLACEHOLDER := Vector3(50.0, 12.0, 82.0)

## Objectif rempli quand un opérateur entre dans une zone (`TriggerZone`)
## qui désigne le vaisseau (carte d'essai) ; "" : aucun.
@export var zone_objective: StringName = &""

## Porte-rampe : 0 fermée, 1 au sol.
@export_range(0.0, 1.0) var cargo_open: float = 0.0:
	set(value):
		cargo_open = clampf(value, 0.0, 1.0)
		_pose_ramp()

## Modèle chargé (nœud racine de la scène glTF), ou null.
var model: Node3D
## Boîte du modèle dans le repère du nœud.
var bounds := AABB()

var _ramp: Node3D
var _door_part: MeshInstance3D
var _ramp_floor: StaticBody3D
var _door_plug: StaticBody3D
var _tween: Tween
var _materials := {}


func _ready() -> void:
	for child in get_children():
		child.free()
	collision_layer = LAYER_OCCLUDERS
	collision_mask = 0
	var dir := AssetPaths.models_dir()
	model = load_glb(dir.path_join(MODEL_FILE))
	if model == null:
		_placeholder()
		return
	model.name = "Model"
	add_child(model)
	_repaint(model)
	var door := model.find_child(DOOR_PART, true, false)
	_door_part = door as MeshInstance3D
	model.rotation.y = TURN
	# Posé au sol, centré : décalage tiré de la boîte du modèle tourné.
	var box := _mesh_bounds(model)
	model.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	bounds = _mesh_bounds(model)
	var hull := load_glb(dir.path_join(COLLISION_FILE))
	if hull:
		hull.rotation.y = TURN
		hull.position = model.position
		add_child(hull)
		_add_collision(hull)
		hull.queue_free()
	else:
		_add_box(bounds)
	_build_bay()
	_pose_ramp()
	_apply_door(cargo_open >= 1.0)


## Scène glTF lue à la volée, ou null (fichier absent ou illisible).
static func load_glb(path: String) -> Node3D:
	if not FileAccess.file_exists(path):
		push_warning("Serenity : modèle introuvable, %s" % path)
		return null
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(path, state) != OK:
		push_warning("Serenity : modèle illisible, %s" % path)
		return null
	return document.generate_scene(state) as Node3D


## Repeint chaque surface d'après le nom de son matériau (`PAINT`).
func _repaint(root: Node3D) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for i in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(i)
			var name := source.resource_name if source else ""
			for paint: Array in PAINT:
				if not name.begins_with(paint[0]):
					continue
				mesh.set_surface_override_material(i, _paint_material(paint))
				break


## Matériau d'une entrée de `PAINT`, partagé par nom.
func _paint_material(paint: Array) -> StandardMaterial3D:
	if _materials.has(paint[0]):
		return _materials[paint[0]]
	var material := StandardMaterial3D.new()
	material.albedo_color = paint[1]
	material.roughness = paint[2]
	material.metallic = paint[3]
	if paint[4]:
		material.emission_enabled = true
		material.emission = paint[1]
		material.emission_energy_multiplier = 3.0
	_materials[paint[0]] = material
	return material


## Boîte des maillages de `root`, dans le repère du nœud.
func _mesh_bounds(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		var local := _relative(mesh, root)
		var part := (root.transform * local) * mesh.mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box


## Transformation de `node` dans le repère de `root`.
static func _relative(node: Node3D, root: Node3D) -> Transform3D:
	var xform := Transform3D.IDENTITY
	var current: Node = node
	while current and current != root:
		xform = (current as Node3D).transform * xform
		current = current.get_parent()
	return xform


## Collision : toutes les faces des maillages de `hull`, en une forme
## concave (repère du nœud).
func _add_collision(hull: Node3D) -> void:
	var faces := PackedVector3Array()
	for node in hull.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		var xform := hull.transform * _relative(mesh, hull)
		var points := mesh.mesh.get_faces()
		for i in range(0, points.size(), 3):
			var a := xform * points[i]
			var b := xform * points[i + 1]
			var c := xform * points[i + 2]
			# La soute est creusée : ses parois sont des boîtes (`_build_bay`).
			if BAY_CUT.has_point((a + b + c) / 3.0):
				continue
			faces.append_array([a, b, c])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.name = "Hull"
	collision.shape = shape
	add_child(collision)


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
	deck_mesh.material = _paint_material(["Deck", Color(0.24, 0.23, 0.21), 0.8, 0.4, false])
	deck.mesh = deck_mesh
	deck.position = Vector3(0.0, BAY_FLOOR - 0.05, (BAY_FRONT + BAY_BACK) * 0.5)
	add_child(deck)
	var lamp := OmniLight3D.new()
	lamp.name = "BayLight"
	lamp.light_color = Color(1.0, 0.85, 0.65)
	lamp.light_energy = 1.4
	lamp.omni_range = 16.0
	lamp.position = Vector3(0.0, BAY_FLOOR + 6.0, (BAY_FRONT + BAY_BACK) * 0.5)
	add_child(lamp)
	# Rampe : pivot à la charnière, plateau le long de -Z.
	_ramp = Node3D.new()
	_ramp.name = "Ramp"
	_ramp.position = HINGE
	add_child(_ramp)
	var plate := MeshInstance3D.new()
	var plate_mesh := BoxMesh.new()
	plate_mesh.size = Vector3(RAMP_HALF * 2.0, RAMP_THICK, RAMP_LENGTH)
	plate_mesh.material = _paint_material(PAINT[PAINT.size() - 1])
	plate.mesh = plate_mesh
	plate.position = Vector3(0.0, -RAMP_THICK * 0.5, -RAMP_LENGTH * 0.5)
	_ramp.add_child(plate)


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
	label.text = "Modèle manquant : %s" % AssetPaths.models_dir().path_join(MODEL_FILE)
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

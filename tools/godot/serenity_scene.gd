extends SceneTree
## Convertit le Serenity en scène Godot native. Lit les deux glTF tirés de
## Blender (`tools/blender/resize_model.py`) dans
## `AssetPaths.models_dir()/serenity` et écrit à côté `serenity.scn` :
##
## - `Model` : les pièces, orientées (avant vers -Z), posées au sol, centrées
##   et peintes (matériaux partagés, nommés, modifiables dans l'éditeur) ;
## - `Body/Hull` : la collision, creusée à l'emplacement des salles
##   (`SerenityInterior.ROOMS`).
##
## À relancer après une nouvelle conversion du `.blend` (les retouches faites
## à la scène dans l'éditeur sont alors perdues). Usage :
##     $G --headless --path . --script tools/godot/serenity_scene.gd

const MODEL_FILE := "serenity/serenity.glb"
const COLLISION_FILE := "serenity/serenity_collision.glb"
## Le modèle Blender a son avant vers -X : quart de tour pour le mettre
## vers -Z.
const TURN := -PI * 0.5
## Peinture, le modèle d'origine n'ayant ni texture ni couleur : préfixe du nom
## de matériau → [nom, couleur, rugosité, métal, lumineux]. Le premier préfixe
## qui convient l'emporte.
const PAINT: Array[Array] = [
	["ClearGlass", "Hublots", Color(0.08, 0.1, 0.13), 0.1, 0.5, false],
	["GreenGlass", "FeuVert", Color(0.15, 1.0, 0.35), 0.4, 0.0, true],
	["RedGlass", "FeuRouge", Color(1.0, 0.15, 0.1), 0.4, 0.0, true],
	["WhiteGlass", "FeuBlanc", Color(1.0, 0.95, 0.82), 0.4, 0.0, true],
	["Glass", "Details", Color(0.36, 0.33, 0.3), 0.8, 0.35, false],
	["Black", "Noir", Color(0.07, 0.07, 0.07), 0.85, 0.2, false],
	["SolarPanel", "PanneauxSolaires", Color(0.12, 0.14, 0.32), 0.3, 0.5, false],
	["Material", "Coque", Color(0.53, 0.5, 0.45), 0.75, 0.3, false],
]

var _materials := {}
## Script `Serenity`, chargé à l'exécution : compilé avec celui-ci, il ne
## trouverait pas encore les autoloads.
var _ship: GDScript
var _rooms: Array[AABB] = []


func _initialize() -> void:
	_ship = load("res://scripts/props/serenity.gd")
	_rooms.assign(load("res://scripts/vehicles/serenity_interior.gd").ROOMS)
	# Marge : rien de la coque ne doit affleurer dans une salle.
	for i in _rooms.size():
		_rooms[i] = _rooms[i].grow(0.4)
	quit(0 if _convert(AssetPaths.models_dir()) else 1)


func _convert(dir: String) -> bool:
	var model := _load_glb(dir.path_join(MODEL_FILE))
	var hull := _load_glb(dir.path_join(COLLISION_FILE))
	if model == null or hull == null:
		return false
	var scene := Node3D.new()
	scene.name = "Serenity"
	model.name = "Model"
	scene.add_child(model)
	_paint(model)
	model.rotation.y = TURN
	# Posé au sol, centré : décalage tiré de la boîte du modèle tourné.
	var box: AABB = _ship.mesh_bounds(model)
	model.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	hull.transform = model.transform
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = _ship.LAYER_OCCLUDERS
	body.collision_mask = 0
	scene.add_child(body)
	body.add_child(_hull_shape(hull))
	hull.free()
	for node in scene.find_children("*", "", true, false):
		node.owner = scene
	var packed := PackedScene.new()
	var error := packed.pack(scene)
	scene.free()
	var path := dir.path_join(_ship.SCENE_FILE)
	if error == OK:
		error = ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_error("Écriture impossible (%s) : %s" % [error_string(error), path])
		return false
	print("%s : %.1f Mo" % [path, FileAccess.get_file_as_bytes(path).size() / 1e6])
	return true


## Vrai si le triangle passe dans une salle (échantillonné tous les 1/24).
func _crosses(a: Vector3, b: Vector3, c: Vector3) -> bool:
	if _ship.BAY_CUT.has_point((a + b + c) / 3.0):
		return true
	var box := AABB(a, Vector3.ZERO).expand(b).expand(c)
	for room: AABB in _rooms:
		if not room.intersects(box.grow(0.01)):
			continue
		for i in 25:
			for j in 25 - i:
				if room.has_point(a + (b - a) * (i / 24.0) + (c - a) * (j / 24.0)):
					return true
	return false


func _load_glb(path: String) -> Node3D:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if not FileAccess.file_exists(path) or document.append_from_file(path, state) != OK:
		push_error("glTF introuvable ou illisible : %s (voir assets/TEXTURES.md)" % path)
		return null
	return document.generate_scene(state) as Node3D


## Peint chaque surface d'après le nom de son matériau (`PAINT`).
func _paint(root_node: Node3D) -> void:
	for node in root_node.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		for i in (mesh.get_surface_count() if mesh else 0):
			var source := mesh.surface_get_material(i)
			for paint: Array in PAINT:
				if source and source.resource_name.begins_with(paint[0]):
					mesh.surface_set_material(i, _material(paint))
					break


func _material(paint: Array) -> StandardMaterial3D:
	if not _materials.has(paint[1]):
		var material: StandardMaterial3D = _ship.make_material(paint[2], paint[3], paint[4])
		material.resource_name = paint[1]
		if paint[5]:
			material.emission_enabled = true
			material.emission = paint[2]
			material.emission_energy_multiplier = 3.0
		_materials[paint[1]] = material
	return _materials[paint[1]]


## Collision : toutes les faces des maillages de `hull`, en une forme concave,
## sauf celles qui traversent la soute ou une salle (leurs parois sont des
## boîtes, `Serenity`).
func _hull_shape(hull: Node3D) -> CollisionShape3D:
	var faces := PackedVector3Array()
	for node in hull.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		var xform: Transform3D = hull.transform * _ship.relative(mesh, hull)
		var points := mesh.mesh.get_faces()
		for i in range(0, points.size(), 3):
			var a := xform * points[i]
			var b := xform * points[i + 1]
			var c := xform * points[i + 2]
			if not _crosses(a, b, c):
				faces.append_array([a, b, c])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.name = "Hull"
	collision.shape = shape
	return collision

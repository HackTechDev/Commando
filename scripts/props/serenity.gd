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
## Le modèle est remis dans le repère du jeu : avant vers -Z, posé au sol
## (y = 0), centré sur le nœud. Fichier manquant : un pavé gris marqué
## « Modèle manquant » le remplace (collision comprise).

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
## Pavé de remplacement : longueur, largeur, hauteur (m).
const PLACEHOLDER := Vector3(50.0, 12.0, 82.0)

## Objectif rempli quand un opérateur entre dans une zone (`TriggerZone`)
## qui désigne le vaisseau (carte d'essai) ; "" : aucun.
@export var zone_objective: StringName = &""

## Modèle chargé (nœud racine de la scène glTF), ou null.
var model: Node3D
## Boîte du modèle dans le repère du nœud.
var bounds := AABB()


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
	var cache := {}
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
				if not cache.has(paint[0]):
					var material := StandardMaterial3D.new()
					material.albedo_color = paint[1]
					material.roughness = paint[2]
					material.metallic = paint[3]
					if paint[4]:
						material.emission_enabled = true
						material.emission = paint[1]
						material.emission_energy_multiplier = 3.0
					cache[paint[0]] = material
				mesh.set_surface_override_material(i, cache[paint[0]])
				break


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
		for point in mesh.mesh.get_faces():
			faces.append(xform * point)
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


## Zone (`TriggerZone`) atteinte : objectif `zone_objective` rempli.
func trigger(_zone: Node) -> void:
	if zone_objective != &"":
		EventBus.objective_completed.emit(zone_objective)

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
## Intérieur praticable (`SerenityInterior`) : soute, infirmerie, chambres,
## quartiers de l'équipage, réfectoire, machines et poste de pilotage, reliés
## par des escaliers. La porte avant inclinée, sous le cou, s'abaisse en rampe
## jusqu'au sol (`cargo_open`, pupitre `TriggerZone` à méta `serenity_action`
## = "cargo") ; la rampe n'est praticable qu'une fois au sol.
##
## Vu du dessus, la coque s'estompe quand elle cache un opérateur
## (`OcclusionFader`), presque entièrement s'il est à bord (`ABOARD_FADE`) ;
## les hauts de cloisons sont retirés, et les ponts plus hauts que l'équipe
## sélectionnée sont cachés (`_update_cutaway`), clics compris. En vue
## subjective à bord, la coque ne fait plus que son ombre : ses pièces
## internes traverseraient les salles, et les baies restent dégagées.
##
## Fichier manquant : un pavé gris marqué « Modèle manquant » le remplace
## (collision comprise).

const LAYER_FLOOR := 1 << 0
const LAYER_OCCLUDERS := 1 << 1
const SCENE_FILE := "serenity/serenity.scn"
## Teinte de la rampe, celle de la coque.
const HULL_COLOR := Color(0.53, 0.5, 0.45)
## Porte-rampe : charnière basse, demi-largeur, longueur, épaisseur, et
## pièce du modèle qu'elle remplace une fois en mouvement.
const HINGE := Vector3(0.0, SerenityInterior.HOLD, SerenityInterior.FRONT)
const RAMP_HALF := SerenityInterior.DOOR_HALF
const RAMP_LENGTH := 9.5
const RAMP_THICK := 0.4
const DOOR_PART := "BodyCargoBayDoors"
## Inclinaison de la porte fermée (le haut penché vers l'avant).
const DOOR_ANGLE := deg_to_rad(59.7)
## Collision du modèle retirée autour de la soute (remplacée par les parois).
const BAY_CUT := AABB(Vector3(-18.0, 2.0, -21.0), Vector3(36.0, 36.0, 46.0))
const OPEN_TIME := 7.0
## Opacité retirée à la coque quand un opérateur est à bord.
const ABOARD_FADE := 0.95
## Ponts cachés un à un en vue de dessus, du plus haut au plus bas, et hauteur
## (repère du nœud) à partir de laquelle un opérateur les fait apparaître.
const DECKS := {"Upper": SerenityInterior.TOP - 1.6, "Mid": SerenityInterior.MID - 0.6, "Aft": -INF}
const CHECK_INTERVAL := 0.1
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
## Aménagement, jamais estompé ; sols de chaque pont.
var _interior: SerenityInterior
var _floors := {}
var _check_left := 0.0
var _hull_shown := true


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
	_build_interior()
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


func _add_box(box: AABB) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = box.size
	var collision := CollisionShape3D.new()
	collision.name = "Box"
	collision.shape = shape
	collision.position = box.get_center()
	add_child(collision)
	return collision


# --- Aménagement ------------------------------------------------------------

## Vrai si `at` (repère du nœud) est à bord.
static func is_aboard(at: Vector3) -> bool:
	for room in SerenityInterior.ROOMS:
		if room.grow(0.6).has_point(at):
			return true
	return false


## Bout de la rampe au sol (z).
static func ramp_foot() -> float:
	return HINGE.z - sqrt(RAMP_LENGTH * RAMP_LENGTH - HINGE.y * HINGE.y)


func _build_interior() -> void:
	_interior = SerenityInterior.new()
	_interior.name = "Interior"
	_interior.set_meta(OcclusionFader.KEEP_META, true)
	add_child(_interior)
	_interior.build()
	for box in _interior.solids:
		_add_box(box)
	for slope: Array in _interior.slopes:
		var rail := _add_box(AABB((slope[1] as Vector3) * -0.5, slope[1]))
		rail.transform = Transform3D(Basis(Vector3.RIGHT, slope[2]), slope[0])
	for turn in _interior.turns:
		var obstacle := NavigationObstacle3D.new()
		obstacle.avoidance_enabled = false
		obstacle.affect_navigation_mesh = true
		obstacle.vertices = PackedVector3Array([Vector3(-0.3, 0, -0.3), Vector3(0.3, 0, -0.3), Vector3(0.3, 0, 0.4), Vector3(-0.3, 0, 0.4)])
		obstacle.height = 1.0
		obstacle.position = turn - Vector3.UP * 0.5
		add_child(obstacle)
	for deck: String in _interior.floors:
		_floors[deck] = _floor_body(deck + "Floor", _interior.floors[deck])
	_build_ramp()
	_build_lights()
	for stack: Array in CRATE_STACKS:
		var corner: Vector3 = stack[0]
		var count: Vector3i = stack[1]
		for x in count.x:
			for z in count.y:
				for y in count.z:
					var crate := CRATE_SCENE.instantiate() as Node3D
					crate.position = Vector3(corner.x + x * CRATE_SIZE, HINGE.y + y * CRATE_SIZE, corner.z + z * CRATE_SIZE)
					crate.set_meta(OcclusionFader.KEEP_META, true)
					add_child(crate)


## Rampe : sol praticable une fois abaissée, bouchon de porte, plateau animé
## (pivot à la charnière, le long de -Z).
func _build_ramp() -> void:
	var ramp := PackedVector3Array()
	var foot := ramp_foot()
	_floor_quad(ramp, Vector3(-RAMP_HALF, 0.0, foot), Vector3(RAMP_HALF, 0.0, foot), Vector3(RAMP_HALF, HINGE.y, HINGE.z), Vector3(-RAMP_HALF, HINGE.y, HINGE.z))
	_ramp_floor = _floor_body("RampFloor", ramp)
	_door_plug = StaticBody3D.new()
	_door_plug.name = "DoorPlug"
	_door_plug.collision_mask = 0
	add_child(_door_plug)
	var plug := CollisionShape3D.new()
	var plug_box := BoxShape3D.new()
	plug_box.size = Vector3(RAMP_HALF * 2.0, SerenityInterior.DOOR_TOP - HINGE.y, 0.8)
	plug.shape = plug_box
	plug.position = Vector3(0.0, (HINGE.y + SerenityInterior.DOOR_TOP) * 0.5, HINGE.z - 0.4)
	_door_plug.add_child(plug)
	_ramp = Node3D.new()
	_ramp.name = "Ramp"
	_ramp.position = HINGE
	_interior.add_child(_ramp)
	var hull := make_material(HULL_COLOR, 0.75, 0.3)
	var steel := make_material(Color(0.2, 0.21, 0.21), 0.6, 0.6)
	_plate(Vector3(0.0, -RAMP_THICK * 0.5, -RAMP_LENGTH * 0.5), Vector3(RAMP_HALF * 2.0, RAMP_THICK, RAMP_LENGTH), hull)
	for n in 14:
		_plate(Vector3(0.0, 0.02, -0.5 - n * 0.65), Vector3(RAMP_HALF * 2.0 - 1.2, 0.04, 0.1), steel)


func _plate(at: Vector3, size: Vector3, material: Material) -> void:
	var plate := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	plate.mesh = mesh
	plate.position = at
	_ramp.add_child(plate)


## Éclairage (sans ombres), éteint avec son pont : [position, portée, énergie,
## couleur].
func _build_lights() -> void:
	var warm := Color(1.0, 0.84, 0.62)
	var cold := Color(0.65, 0.82, 1.0)
	var low := SerenityInterior.HOLD + 3.2
	var mid := SerenityInterior.MID + 3.4
	var top := SerenityInterior.TOP + 3.2
	var helm := SerenityInterior.BRIDGE + 3.2
	var lamps := {
		"Lower": [
			[Vector3(0, 12.0, -9.0), 20.0, 2.4, warm], [Vector3(0, 12.0, 4.0), 20.0, 2.4, warm], [Vector3(0, 12.0, 16.0), 20.0, 2.4, warm], [Vector3(0, 21.0, 3.0), 22.0, 1.8, cold],
		],
		"Aft": [
			[Vector3(-1.2, low, 27.0), 9.0, 1.1, warm], [Vector3(-1.2, low, 36.0), 9.0, 1.1, warm], [Vector3(7.2, low, 30.8), 9.0, 1.5, Color(0.85, 0.95, 1.0)],
			[Vector3(-8.2, 12.0, 33.0), 12.0, 0.9, warm], [Vector3(-8.2, 23.0, 33.0), 12.0, 0.9, warm],
			[Vector3(-6.3, low, 46.0), 9.0, 0.9, warm], [Vector3(6.3, low, 46.0), 9.0, 0.9, warm], [Vector3(-6.3, low, 54.0), 9.0, 0.9, warm], [Vector3(6.3, low, 54.0), 9.0, 0.9, warm],
		],
		"Mid": [
			[Vector3(-4.8, mid, -19.0), 8.0, 1.1, warm], [Vector3(4.8, mid, -19.0), 8.0, 1.1, warm], [Vector3(-4.8, mid, -25.8), 8.0, 1.1, warm], [Vector3(4.8, mid, -25.8), 8.0, 1.1, warm],
			[Vector3(-4.8, mid, -32.6), 8.0, 1.1, warm], [Vector3(4.8, mid, -32.6), 8.0, 1.1, cold], [Vector3(0, 24.5, -40.0), 7.0, 0.8, cold],
		],
		"Upper": [
			[Vector3(0, top, -45.0), 9.0, 1.1, cold], [Vector3(0, top, -33.0), 9.0, 1.1, cold], [Vector3(0, top, -21.0), 9.0, 1.1, cold],
			[Vector3(-1.0, top, -1.0), 13.0, 1.5, warm], [Vector3(7.0, top, -6.0), 9.0, 0.9, warm], [Vector3(-5.0, top, 14.0), 13.0, 1.4, warm], [Vector3(6.0, top, 13.0), 10.0, 0.9, warm],
			[Vector3(0, top, 28.0), 10.0, 1.0, warm], [Vector3(-2.0, top, 40.0), 10.0, 1.0, warm],
			[Vector3(0, top + 1.6, 47.0), 13.0, 1.7, Color(1.0, 0.72, 0.55)], [Vector3(-6.0, top, 54.0), 11.0, 1.3, Color(1.0, 0.75, 0.6)], [Vector3(6.0, top, 54.0), 11.0, 1.3, Color(1.0, 0.75, 0.6)],
			[Vector3(0, helm, -62.0), 10.0, 1.1, cold], [Vector3(0, helm, -71.0), 9.0, 0.8, cold],
		],
	}
	for deck: String in lamps:
		for light: Array in lamps[deck]:
			var lamp := OmniLight3D.new()
			lamp.position = light[0]
			lamp.omni_range = light[1]
			lamp.light_energy = light[2]
			lamp.light_color = light[3]
			_interior.get_node(deck).add_child(lamp)


## Opérateurs vivants à bord.
func passengers() -> Array[Commando]:
	var found: Array[Commando] = []
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and is_aboard(to_local(unit.global_position)):
			found.append(unit)
	return found


## Estompage de la coque (`OcclusionFader`) : presque entière si un
## opérateur est à bord, comme les autres décors sinon.
func occlusion_fade() -> float:
	return ABOARD_FADE if not passengers().is_empty() else OcclusionFader.FADE


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _interior == null:
		return
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		_update_cutaway()


## Coupe des ponts en vue de dessus : on ne voit que jusqu'au pont du plus
## haut des opérateurs sélectionnés à bord.
func _update_cutaway() -> void:
	var aboard := passengers()
	var cut := not aboard.is_empty() and not OcclusionFader.first_person
	var chosen := aboard.filter(func(unit: Commando) -> bool: return unit in SelectionManager.selected)
	_show_hull(not OcclusionFader.first_person or chosen.is_empty())
	var height := -INF
	for unit: Commando in (aboard if chosen.is_empty() else chosen):
		height = maxf(height, to_local(unit.global_position).y)
	for tops: String in ["Lower", "Aft", "Mid", "Upper"]:
		(_interior.get_node(tops + "Tops") as Node3D).visible = not cut and (tops == "Lower" or not aboard.is_empty())
	for deck: String in DECKS:
		var shown: bool = not cut or height > DECKS[deck]
		# Personne à bord : seule la soute se voit, par la rampe ; les autres
		# salles affleurent la coque.
		(_interior.get_node(deck) as Node3D).visible = shown and not aboard.is_empty()
		# Pont caché : les clics le traversent.
		(_floors[deck] as StaticBody3D).set_meta(OcclusionFader.FADED_META, not shown)


func _show_hull(shown: bool) -> void:
	if shown == _hull_shown:
		return
	_hull_shown = shown
	for node in model.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shown else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_pose_ramp()


# --- Porte-rampe ------------------------------------------------------------

## Pose la rampe selon `cargo_open` ; la porte du modèle ne s'affiche que
## fermée.
func _pose_ramp() -> void:
	if _ramp == null:
		return
	var down := -asin(HINGE.y / RAMP_LENGTH)
	_ramp.rotation.x = lerpf(DOOR_ANGLE, down, ease(cargo_open, -2.0))
	_ramp.visible = cargo_open > 0.0 or _door_part == null or not _hull_shown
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

class_name VehicleTracks
extends Node3D
## Ornières des roues des véhicules (Viper, MRAP) sur sol meuble
## (`LevelRoot.soft_ground`, ou carte enneigée) : chaque ligne de roues marque le sol tous les `STEP` m,
## d'une bande sombre de sa largeur. Le vent et le sable les effacent peu à
## peu (`LIFETIME`). Un garde au calme ou méfiant qui voit des ornières
## fraîches (`NOTICE_AGE`) de nos véhicules va voir, et remonte ainsi la piste
## (`Enemy._look_for_tracks`) ; celles du Viper ennemi ne l'inquiètent pas.
##
## Créé à la demande dans la scène en cours (`of`), sauvegardé avec elle.

const GROUP := &"vehicle_tracks"
## Pas (m) entre deux marques d'une même ligne de roues.
const STEP := 1.5
## Durée (s) avant effacement, et âge au-delà duquel un garde ne la
## remarque plus.
const LIFETIME := 240.0
const NOTICE_AGE := 120.0
## Marques gardées au plus.
const MAX_MARKS := 900
## Marques examinées au plus par un garde, à chaque regard.
const LOOK_LIMIT := 8
const COLOR := Color(0.18, 0.15, 0.11)

## Marques : {"at": Vector3, "yaw": float, "width": float, "time": float,
## "friendly": bool}.
var marks: Array[Dictionary] = []
var _time: float = 0.0
var _mesh: MultiMeshInstance3D
var _dirty: bool = false
var _refresh_left: float = 0.0


## Ornières de la scène en cours ; créées si `create` (null sans scène).
static func of(tree: SceneTree, create: bool = false) -> VehicleTracks:
	if tree == null:
		return null
	var found := tree.get_first_node_in_group(GROUP) as VehicleTracks
	if found or not create or tree.current_scene == null:
		return found
	found = VehicleTracks.new()
	found.name = "VehicleTracks"
	tree.current_scene.add_child(found)
	return found


## Vrai si le sol de la scène de `node` garde la trace des roues.
static func soft_ground(node: Node) -> bool:
	var tree := node.get_tree()
	if tree == null or tree.current_scene == null:
		return false
	if tree.current_scene.get(&"soft_ground") == true:
		return true
	return not tree.get_nodes_in_group(SnowTracks.GROUP).is_empty()


## Temps de jeu (s) des ornières.
func now() -> float:
	return _time


func _enter_tree() -> void:
	add_to_group(GROUP)
	add_to_group(QuickSave.GROUP)


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_mesh = MultiMeshInstance3D.new()
	_mesh.name = "Marks"
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	var band := QuadMesh.new()
	band.size = Vector2(1.0, STEP + 0.1)
	band.orientation = PlaneMesh.FACE_Y
	var look := StandardMaterial3D.new()
	look.albedo_color = COLOR
	look.vertex_color_use_as_albedo = true
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.roughness = 1.0
	band.material = look
	multi.mesh = band
	_mesh.multimesh = multi
	add_child(_mesh)


func _physics_process(delta: float) -> void:
	_time += delta
	_refresh_left -= delta
	if _dirty or _refresh_left <= 0.0:
		_refresh_left = 3.0
		_dirty = false
		_rebuild()


## Marque en `at` (au sol), orientée selon `yaw`, de largeur `width` (m) ;
## `friendly` : laissée par l'un de nos véhicules.
func add_mark(at: Vector3, yaw: float, width: float, friendly: bool) -> void:
	marks.append({"at": at, "yaw": yaw, "width": width, "time": _time, "friendly": friendly})
	if marks.size() > MAX_MARKS:
		marks.pop_front()
	_dirty = true


## Marques affichées : les effacées disparaissent, les autres pâlissent avec
## l'âge.
func _rebuild() -> void:
	while not marks.is_empty() and _time - float(marks[0]["time"]) > LIFETIME:
		marks.pop_front()
	var multi := _mesh.multimesh
	multi.instance_count = marks.size()
	for i in marks.size():
		var entry := marks[i]
		var basis := Basis(Vector3.UP, entry["yaw"]).scaled(Vector3(entry["width"], 1.0, 1.0))
		multi.set_instance_transform(i, Transform3D(basis, (entry["at"] as Vector3) + Vector3.UP * 0.02))
		var age := clampf((_time - float(entry["time"])) / LIFETIME, 0.0, 1.0)
		multi.set_instance_color(i, Color(1, 1, 1, 0.55 * (1.0 - age)))


## Ornière fraîche de nos véhicules, plus récente que `newer_than`, que voit
## `enemy` : la plus récente parmi les plus proches de lui ; vide sinon.
func freshest_seen_by(enemy: Enemy, newer_than: float) -> Dictionary:
	var reach := enemy._vision.config.far_range if enemy._vision.config else 10.0
	var here := enemy.global_position
	var candidates: Array[Dictionary] = []
	for entry in marks:
		var time: float = entry["time"]
		if time <= newer_than or _time - time > NOTICE_AGE or not entry["friendly"]:
			continue
		if (entry["at"] as Vector3).distance_to(here) <= reach:
			candidates.append(entry)
	# Les plus proches d'abord (rayons limités), puis la plus récente vue.
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["at"] as Vector3).distance_squared_to(here) < (b["at"] as Vector3).distance_squared_to(here))
	var best: Dictionary = {}
	for i in mini(candidates.size(), LOOK_LIMIT):
		var entry := candidates[i]
		if not best.is_empty() and float(entry["time"]) <= float(best["time"]):
			continue
		if enemy._vision.sees_point((entry["at"] as Vector3) + Vector3.UP * 0.05):
			best = entry
	return best


## Sauvegarde rapide : les marques et l'heure des ornières.
func save_state() -> Dictionary:
	return {"time": _time, "marks": marks.duplicate(true)}


func load_state(data: Dictionary) -> void:
	_time = data.get("time", _time)
	marks.clear()
	for entry: Dictionary in data.get("marks", []):
		marks.append(entry)
	_dirty = true

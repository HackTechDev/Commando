class_name MissionReport
extends Node
## Relevé de la mission en cours, pour le compte rendu de fin
## (`EndScreen`) : ennemis neutralisés (tués ou assommés, et où), repérages
## de l'équipe, corps découverts, niveau d'alerte (le plus haut et l'heure
## de la première alerte), tirs et touches, trajet de chaque opérateur
## (un point par `SAMPLE_INTERVAL`). `grade` en tire l'appréciation de
## l'état-major.

enum Grade { REVIEW, EFFECTIVE, SURGICAL, GHOST }

const GROUP := &"mission_report"
## Intervalle entre deux points du trajet d'un opérateur (s).
const SAMPLE_INTERVAL := 1.0
## Un même opérateur repéré plusieurs fois de suite ne compte qu'une fois
## par intervalle (s).
const SPOTTED_INTERVAL := 5.0
const GRADE_NAMES: Array[String] = ["À REVOIR", "BRUYANT MAIS EFFICACE", "CHIRURGICAL", "FANTÔME"]
const GRADE_WORDS: Array[String] = [
	"Objectifs non atteints. L'opération sera reprise.",
	"Objectifs atteints, mais toute la région sait que vous êtes passés.",
	"Travail propre : objectifs atteints sans alerte générale ni perte.",
	"Personne ne saura jamais que vous étiez là. Remarquable.",
]

## Ennemi neutralisé → [position, temps].
var _down: Dictionary = {}
## Positions où l'équipe a été repérée.
var spotted_at: Array[Vector3] = []
var spotted: int = 0
var bodies_found: int = 0
var max_alert: GameState.AlertLevel = GameState.AlertLevel.CALM
## Temps de mission (s) de la première alerte générale (-1 : jamais).
var first_alarm: float = -1.0
var shots: int = 0
var aimed_shots: int = 0
var hits: int = 0
## Opérateur (nom) → [positions].
var paths: Dictionary = {}
## Opérateur (nom) → points de vie au départ.
var _start_health: Dictionary = {}
var _last_spotted: Dictionary = {}
## Toute l'équipe vue depuis le début (un opérateur tué ou évacué quitte le
## groupe « commandos »).
var _members: Array[Commando] = []
var _time: float = 0.0
var _sample_left: float = 0.0


func _enter_tree() -> void:
	add_to_group(QuickSave.GROUP)


## Sauvegarde rapide (`QuickSave`, qui le rend en dernier, comme les
## objectifs).
func save_state() -> Dictionary:
	var down: Array = []
	for enemy: Variant in _down:
		if is_instance_valid(enemy):
			down.append([String(get_path_to(enemy)), _down[enemy]])
	return {"time": _time, "down": down, "spotted_at": spotted_at.duplicate(), "spotted": spotted,
		"bodies_found": bodies_found, "max_alert": max_alert, "first_alarm": first_alarm,
		"shots": shots, "aimed_shots": aimed_shots, "hits": hits,
		"paths": paths.duplicate(true), "start_health": _start_health.duplicate()}


func load_state(data: Dictionary) -> void:
	_time = data.get("time", _time)
	_down.clear()
	for entry: Array in data.get("down", []):
		var enemy := get_node_or_null(NodePath(entry[0])) as Node3D
		if enemy:
			_down[enemy] = entry[1]
	spotted_at.assign(data.get("spotted_at", []))
	spotted = data.get("spotted", 0)
	bodies_found = data.get("bodies_found", 0)
	max_alert = data.get("max_alert", GameState.AlertLevel.CALM)
	first_alarm = data.get("first_alarm", -1.0)
	shots = data.get("shots", 0)
	aimed_shots = data.get("aimed_shots", 0)
	hits = data.get("hits", 0)
	paths = (data.get("paths", {}) as Dictionary).duplicate(true)
	_start_health = (data.get("start_health", {}) as Dictionary).duplicate()
	_last_spotted.clear()


func _ready() -> void:
	name = "MissionReport"
	add_to_group(GROUP)
	# Équipe relevée dès le départ : un opérateur évacué dans la partie
	# rechargée quitte aussitôt le groupe.
	_team()
	EventBus.enemy_killed.connect(_on_enemy_down)
	EventBus.enemy_knocked_out.connect(_on_enemy_down)
	EventBus.unit_spotted.connect(_on_spotted)
	EventBus.body_discovered.connect(func(_body: Node3D, _by: Node3D) -> void: bodies_found += 1)
	EventBus.shot_fired.connect(_on_shot)
	GameState.alert_level_changed.connect(_on_alert)


static func of(tree: SceneTree) -> MissionReport:
	return tree.get_first_node_in_group(GROUP) as MissionReport


func _process(delta: float) -> void:
	_time += delta
	_sample_left -= delta
	if _sample_left > 0.0:
		return
	_sample_left = SAMPLE_INTERVAL
	for unit in _team():
		if unit.is_dead or unit.is_evacuated:
			continue
		var key := String(unit.name)
		if not _start_health.has(key):
			_start_health[key] = unit.health.health
		var path: Array = paths.get(key, [])
		var at := unit.global_position
		if path.is_empty() or (path[path.size() - 1] as Vector3).distance_to(at) > 0.5:
			path.append(at)
		paths[key] = path


func _team() -> Array[Commando]:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		if node is Commando and not _members.has(node):
			_members.append(node)
	var team: Array[Commando] = []
	for unit in _members:
		if is_instance_valid(unit):
			team.append(unit)
	team.sort_custom(func(a: Commando, b: Commando) -> bool: return a.unit_index < b.unit_index)
	return team


func _on_enemy_down(enemy: Node3D) -> void:
	if is_instance_valid(enemy) and not _down.has(enemy):
		_down[enemy] = [enemy.global_position, _time]


func _on_spotted(unit: Node3D, _by: Node3D) -> void:
	if not unit is Commando or not is_instance_valid(unit):
		return
	if _time - float(_last_spotted.get(unit, -INF)) < SPOTTED_INTERVAL:
		return
	_last_spotted[unit] = _time
	spotted += 1
	spotted_at.append(unit.global_position)


func _on_shot(unit: Node3D, aimed: bool, hit: bool) -> void:
	if not unit is Commando:
		return
	shots += 1
	if aimed:
		aimed_shots += 1
		if hit:
			hits += 1


func _on_alert(level: GameState.AlertLevel) -> void:
	if level > max_alert:
		max_alert = level
	if level == GameState.AlertLevel.ALARM and first_alarm < 0.0:
		first_alarm = _time


## Ennemis neutralisés : [tués, assommés] (un ennemi assommé puis tué
## compte comme tué).
func neutralized() -> Vector2i:
	var killed := 0
	var stunned := 0
	for enemy: Node3D in _down:
		if not is_instance_valid(enemy) or (enemy as Enemy).is_dead:
			killed += 1
		else:
			stunned += 1
	return Vector2i(killed, stunned)


## Positions des ennemis neutralisés : [[position, tué]].
func neutralized_at() -> Array:
	var out: Array = []
	for enemy: Node3D in _down:
		var killed := not is_instance_valid(enemy) or (enemy as Enemy).is_dead
		out.append([_down[enemy][0], killed])
	return out


## Appréciation de l'état-major pour une mission réussie (`success`) ou non.
func grade(success: bool) -> Grade:
	if not success:
		return Grade.REVIEW
	var lost := false
	for unit in _team():
		lost = lost or unit.is_dead
	if lost or max_alert == GameState.AlertLevel.ALARM:
		return Grade.EFFECTIVE
	if max_alert == GameState.AlertLevel.CALM and neutralized().x == 0 and spotted == 0:
		return Grade.GHOST
	return Grade.SURGICAL


## État de chaque opérateur : [{"name", "index", "state", "health",
## "max_health"}] ; état : « INDEMNE », « BLESSÉ », « TUÉ ».
func team_status() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for unit in _team():
		var state := "INDEMNE"
		if unit.is_dead:
			state = "TUÉ"
		elif unit.health.health < float(_start_health.get(String(unit.name), unit.health.max_health)) - 0.5:
			state = "BLESSÉ"
		out.append({"name": String(unit.name), "index": unit.unit_index, "state": state,
				"health": maxf(unit.health.health, 0.0), "max_health": unit.health.max_health})
	return out


## Précision des tirs visés (0 à 1), ou -1 sans tir visé.
func accuracy() -> float:
	return float(hits) / float(aimed_shots) if aimed_shots > 0 else -1.0


func elapsed() -> float:
	return _time

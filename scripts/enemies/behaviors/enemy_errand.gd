class_name EnemyErrand
extends EnemyBehavior
## Mission au calme, donnée par le décor ou un événement (`Enemy.send_on_errand`) :
## il marche jusqu'à un point (même un garde fixe), y travaille un moment
## (réparer une lampe, prendre la relève, voir pourquoi un poste ne répond
## plus) en regardant vers `look_at`, puis prévient (`on_done`) et rentre
## (`EnemyReturn`) ; s'il doit rester sur place (`stay`), il en fait son
## nouveau poste. Méfiant en route, il s'arrête pour regarder ; une alerte
## l'interrompt (`on_done` n'est alors jamais appelé).

## Distance (m) au point à partir de laquelle il est arrivé.
const ARRIVE_DISTANCE := 1.3

var goal := Vector3.ZERO
var look_at := Vector3.INF
var work_time: float = 0.0
var work_left: float = 0.0
## Reste sur place une fois le travail fini (nouveau poste, garde fixe).
var stay: bool = false
var on_done: Callable
## Arrivé, il travaille.
var arrived: bool = false


func activity() -> Enemy.Activity:
	return Enemy.Activity.ERRAND


func begin(at: Vector3, look: Vector3, seconds: float, keep: bool, done: Callable) -> void:
	goal = at
	look_at = look
	work_time = seconds
	work_left = seconds
	stay = keep
	on_done = done
	arrived = false
	enemy._agent.target_position = at


func update(delta: float) -> Vector3:
	if enemy.state == Enemy.State.SUSPICIOUS:
		enemy._face(enemy._last_seen - enemy.global_position, delta)
		return Vector3.ZERO
	var flat := Vector3(goal.x - enemy.global_position.x, 0.0, goal.z - enemy.global_position.z)
	if not arrived:
		# Arrivé, ou au plus près si le point n'est pas atteignable.
		if flat.length() > ARRIVE_DISTANCE:
			if enemy._agent.target_position.distance_to(goal) > 0.3:
				enemy._agent.target_position = goal
			if not enemy._agent.is_navigation_finished():
				var direction := enemy._path_direction(delta)
				if direction != Vector3.ZERO:
					return direction * enemy.stats.patrol_speed
		arrived = true
	if look_at != Vector3.INF:
		enemy._face(look_at - enemy.global_position, delta)
	work_left -= delta
	if work_left > 0.0:
		return Vector3.ZERO
	var done := on_done
	on_done = Callable()
	if stay:
		enemy._home = enemy.global_position
		enemy._home_yaw = enemy.rotation.y
		enemy._end_activity()
	else:
		enemy.walking_home = enemy.stationary
		enemy._begin_return()
	if done.is_valid():
		done.call()
	return Vector3.ZERO


## État de la mission pour la sauvegarde rapide : point, regard, travail,
## et l'appel de fin (`on_done`) s'il se retrouve après rechargement (voir
## `pack_call`).
func save_state() -> Dictionary:
	return {"goal": goal, "look": look_at, "time": work_time, "left": work_left,
		"stay": stay, "arrived": arrived, "done": pack_call(on_done, enemy)}


func load_state(data: Dictionary) -> void:
	begin(data.get("goal", enemy.global_position), data.get("look", Vector3.INF), data.get("time", 0.0),
		data.get("stay", false), unpack_call(data.get("done", {}), enemy))
	work_left = data.get("left", work_time)
	arrived = data.get("arrived", false)


## Appel `call` mis en données : méthode d'un nœud de la scène (chemin
## relatif à `from`) ou fonction statique d'un script, et ses arguments liés
## (les nœuds par leur chemin). Vide si l'appel ne se retrouverait pas (une
## fonction anonyme, un objet hors de la scène) : la mission est alors
## reprise sans lui.
static func pack_call(call: Callable, from: Node) -> Dictionary:
	if not call.is_valid() or call.get_method().begins_with("<"):
		return {}
	var target := call.get_object()
	var data := {"method": String(call.get_method()), "args": []}
	if target is Node and (target as Node).is_inside_tree():
		data["node"] = String(from.get_path_to(target))
	elif target is Script and not (target as Script).resource_path.is_empty():
		data["script"] = (target as Script).resource_path
	else:
		return {}
	for argument: Variant in call.get_bound_arguments():
		if argument is Node:
			if not (argument as Node).is_inside_tree():
				return {}
			(data["args"] as Array).append({"node_arg": String(from.get_path_to(argument))})
		elif argument is Object:
			return {}
		else:
			(data["args"] as Array).append(argument)
	return data


## Appel rendu par `pack_call` (invalide s'il ne se retrouve pas).
static func unpack_call(data: Dictionary, from: Node) -> Callable:
	if data.is_empty():
		return Callable()
	var target: Object = null
	if data.has("node"):
		target = from.get_node_or_null(NodePath(data["node"]))
	elif data.has("script"):
		target = load(data["script"])
	if target == null:
		return Callable()
	var args: Array = []
	for argument: Variant in data.get("args", []):
		if argument is Dictionary and (argument as Dictionary).has("node_arg"):
			var node := from.get_node_or_null(NodePath((argument as Dictionary)["node_arg"]))
			if node == null:
				return Callable()
			args.append(node)
		else:
			args.append(argument)
	var call := Callable(target, StringName(data["method"]))
	return call.bindv(args) if not args.is_empty() else call

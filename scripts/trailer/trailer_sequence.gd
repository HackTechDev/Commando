class_name TrailerSequence
extends Node
## Séquence du trailer, rendue seule par `tools/trailer/render.sh` (mode
## Movie Maker de Godot) puis assemblée avec les autres et la musique par
## `tools/trailer/assemble.sh`.
##
## Charge une carte, règle des nœuds avant son entrée dans l'arbre
## (`settings`), attend le démarrage de sa cinématique (`cinematic`) et la
## laisse jouer `duration` s, puis ferme le jeu. Les images qui précèdent
## (chargement, navigation) sont coupées au montage : la séquence imprime
## celle où elle commence et celle où elle finit (« TRAILER_START n »,
## « TRAILER_END n »).
##
## Les enfants du nœud (cinématique filmée en jeu, `ShipCinematic`, avec
## ses plans) sont posés dans la carte, à sa racine. La musique du jeu (bus
## « Musique ») est coupée : celle du trailer est posée au montage.

## Carte filmée.
@export_file("*.tscn") var level: String = ""
## Durée de la séquence (s), à partir du démarrage de la cinématique.
@export_range(0.5, 300.0, 0.05, "or_greater", "suffix:s") var duration: float = 20.0
## Propriétés posées sur des nœuds de la carte avant son entrée dans
## l'arbre : { "chemin du nœud": { "propriété": valeur } }.
@export var settings: Dictionary = {}
## Nœuds de la carte retirés avant son entrée dans l'arbre (cinématique
## d'origine remplacée…).
@export var remove: Array[NodePath] = []
## La séquence commence à cet instant (s) de la cinématique (`_time`).
@export_range(0.0, 300.0, 0.05, "or_greater", "suffix:s") var start_at: float = 0.0
## Actions pendant la séquence, en jeu : [instant (s), chemin du nœud,
## méthode, [arguments]] (ordres aux opérateurs, caméra…) ; un argument
## « @chemin » désigne un nœud de la carte.
@export var actions: Array = []
## Nœud de la carte dont le démarrage (`is_running`) ouvre la séquence ;
## vide ou absent : dès que la carte est prête.
@export var cinematic: NodePath = ^"IntroCinematic"

var _level: Node
## Nœuds à poser dans la carte, détachés dès l'instanciation (avant leur
## `_ready`, qui les verrait hors de la carte).
var _to_level: Array[Node] = []
var _clock: float = 0.0
var _started: bool = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_SCENE_INSTANTIATED:
		for child in get_children():
			remove_child(child)
			_to_level.append(child)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Profils d'opérateurs propres au trailer : les mêmes d'une séquence à
	# l'autre, sans toucher à ceux du joueur.
	OperatorRoster.save_path = "user://trailer_operators.json"
	OperatorRoster._current = null
	IntroCinematic.enabled = true
	var bus := AudioServer.get_bus_index(&"Musique")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, true)
	_level = (load(level) as PackedScene).instantiate()
	for path in remove:
		var gone := _level.get_node_or_null(path)
		if gone:
			gone.get_parent().remove_child(gone)
			gone.free()
	for child in _to_level:
		_level.add_child(child)
		child.owner = _level
	for path: String in settings:
		var target := _level.get_node_or_null(path)
		if target == null:
			push_error("Trailer : nœud absent %s" % path)
			continue
		var values: Dictionary = settings[path]
		for property: String in values:
			target.set(property, values[property])
	var tree := get_tree()
	(func() -> void:
		tree.root.add_child(_level)
		tree.current_scene = _level).call_deferred()


func _process(delta: float) -> void:
	if _level == null or not _level.is_inside_tree():
		return
	if not _started:
		if not _ready_to_film():
			return
		_started = true
		var node := _level.get_node_or_null(cinematic) if not cinematic.is_empty() else null
		if start_at > 0.0 and node and &"_time" in node:
			node.set(&"_time", start_at)
		print("TRAILER_START ", Engine.get_frames_drawn())
	_clock += delta
	_act()
	if _clock >= duration:
		print("TRAILER_END ", Engine.get_frames_drawn())
		set_process(false)
		get_tree().quit()


var _done: int = 0


func _act() -> void:
	while _done < actions.size():
		var action: Array = actions[_done]
		if _clock < float(action[0]):
			return
		_done += 1
		var target := _level.get_node_or_null(NodePath(String(action[1])))
		if target == null or not target.has_method(StringName(action[2])):
			push_error("Trailer : action impossible %s" % [action])
			continue
		var arguments: Array = []
		for argument: Variant in (action[3] if action.size() > 3 else []):
			# « @chemin » : un nœud de la carte (opérateur à faire monter…).
			if argument is String and (argument as String).begins_with("@"):
				argument = _level.get_node_or_null(NodePath((argument as String).substr(1)))
			arguments.append(argument)
		target.callv(StringName(action[2]), arguments)


func _ready_to_film() -> bool:
	var node := _level.get_node_or_null(cinematic) if not cinematic.is_empty() else null
	if node and node.has_method(&"is_running"):
		return node.call(&"is_running")
	var root := _level as LevelRoot
	return root == null or root.is_level_ready

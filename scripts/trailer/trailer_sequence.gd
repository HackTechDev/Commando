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

## Carte filmée.
@export_file("*.tscn") var level: String = ""
## Durée de la séquence (s), à partir du démarrage de la cinématique.
@export_range(0.5, 300.0, 0.05, "or_greater", "suffix:s") var duration: float = 20.0
## Propriétés posées sur des nœuds de la carte avant son entrée dans
## l'arbre : { "chemin du nœud": { "propriété": valeur } }.
@export var settings: Dictionary = {}
## Nœud de la carte dont le démarrage (`is_running`) ouvre la séquence ;
## vide ou absent : dès que la carte est prête.
@export var cinematic: NodePath = ^"IntroCinematic"

var _level: Node
var _clock: float = 0.0
var _started: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Profils d'opérateurs propres au trailer : les mêmes d'une séquence à
	# l'autre, sans toucher à ceux du joueur.
	OperatorRoster.save_path = "user://trailer_operators.json"
	OperatorRoster._current = null
	IntroCinematic.enabled = true
	_level = (load(level) as PackedScene).instantiate()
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
		print("TRAILER_START ", Engine.get_frames_drawn())
	_clock += delta
	if _clock >= duration:
		print("TRAILER_END ", Engine.get_frames_drawn())
		set_process(false)
		get_tree().quit()


func _ready_to_film() -> bool:
	var node := _level.get_node_or_null(cinematic) if not cinematic.is_empty() else null
	if node and node.has_method(&"is_running"):
		return node.call(&"is_running")
	var root := _level as LevelRoot
	return root == null or root.is_level_ready

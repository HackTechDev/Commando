@tool
class_name TutorialStation
extends Area3D
## Atelier du didacticiel : quand un opérateur entre dans la zone, une petite
## fenêtre (`TutorialPanel`) explique l'exercice. L'exercice est réussi
## selon `goal` :
## - REACH : un opérateur atteint le cercle `goal_offset` (au-dessus de
##   `goal_min_height` s'il faut grimper) ;
## - TARGETS_DOWN : les ennemis `targets` ont tous été neutralisés (morts
##   ou assommés, au moins une fois) ;
## - FINISH : fin du didacticiel, une fois tous les autres ateliers réussis ;
## - SIMULTANEOUS : les cercles `goal_points` sont occupés chacun par un
##   opérateur différent, arrivés à moins de `goal_window` s d'écart ;
## - SEQUENCE : un opérateur passe par les cercles `goal_points` dans
##   l'ordre, porté par un enchaînement d'ordres (ordres simultanés) ;
## - SIGNAL : un opérateur atteint le cercle B (`goal_points[1]`) après
##   avoir attendu, au signal, qu'un autre soit sur le cercle A.
## REACH avec `goal_posture` : l'opérateur doit être dans cette posture.
## Réussi, il remplit l'objectif `objective_id` du journal ; au-dessus de
## l'atelier, un « ? » jaune devient un « ✓ » vert.

enum Goal { NONE, REACH, TARGETS_DOWN, FINISH, SIMULTANEOUS, SEQUENCE, SIGNAL }

const GROUP := &"tutorial_stations"
const PENDING_COLOR := Color(1.0, 0.85, 0.3)
const DONE_COLOR := Color(0.45, 0.95, 0.5)
const GOAL_COLOR := Color(0.3, 0.85, 1.0)
## Intervalle (s) de vérification des cibles.
const CHECK_INTERVAL := 0.25
## Hauteur (m) du repère « ? » au-dessus de l'atelier.
const SIGN_HEIGHT := 3.2

@export var title: String = ""
## Texte de l'astuce ; `{action}` : nom de la touche de cette action.
@export_multiline var text: String = ""
## Texte affiché à la réussite (la suite).
@export_multiline var done_text: String = ""
## Numéro de l'atelier (ordre de passage), affiché « n / total ».
@export var step: int = 0
@export var objective_id: StringName = &""
@export var size := Vector2(12.0, 6.0)
@export var goal: Goal = Goal.NONE
@export var goal_offset := Vector3.ZERO
@export var goal_radius: float = 1.5
@export var goal_min_height: float = -INF
@export var targets: Array[NodePath] = []
## Cercles des ateliers SIMULTANEOUS, SEQUENCE et SIGNAL (repère de l'atelier).
@export var goal_points: PackedVector3Array = PackedVector3Array()
## Écart maximal (s) entre les arrivées d'un atelier SIMULTANEOUS.
@export var goal_window: float = 1.5
## Posture exigée sur le cercle d'un atelier REACH (-1 : toutes).
@export_enum("Toutes:-1", "Debout:0", "Accroupi:1", "Couché:2") var goal_posture: int = -1
## Astuce affichée dès le début du niveau.
@export var show_at_start: bool = false
## Nom sous lequel retenir que le joueur a masqué l'astuce : elle reste alors
## fermée au début des parties suivantes ("" : elle s'ouvre toujours).
@export var remember_as: StringName = &""

var is_done: bool = false
var _down: Dictionary = {}
var _check_left: float = 0.0
var _sign: Label3D
var _goal_marker: Node3D
## Fin refusée : rappel déjà affiché (jusqu'à ce qu'on sorte du cercle).
var _reminded: bool = false
## SIMULTANEOUS : {indice du cercle: [Commando, instant d'arrivée]}.
var _arrivals: Dictionary = {}
## SEQUENCE : {Commando: indice du prochain cercle}.
var _progress: Dictionary = {}
## SIGNAL : opérateurs qui attendaient le signal pendant qu'un autre était
## sur le cercle A.
var _waited: Array[Commando] = []
## Temps de jeu écoulé (s), pour les arrivées d'un atelier SIMULTANEOUS.
var _clock: float = 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		_build_sign()
		if goal == Goal.REACH or goal == Goal.FINISH or not goal_points.is_empty():
			_build_goal_marker()
		return
	add_to_group(GROUP)
	collision_layer = 0
	# Couche des unités du joueur.
	collision_mask = 0b100
	monitorable = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 3.0, size.y)
	shape.shape = box
	shape.position.y = 1.5
	add_child(shape)
	body_entered.connect(_on_body_entered)
	_build_sign()
	if goal == Goal.REACH or goal == Goal.FINISH or not goal_points.is_empty():
		_build_goal_marker()
	if show_at_start:
		_show_first_tip.call_deferred()
	# Une cible assommée peut se relever avant la vérification suivante.
	for path in targets:
		var enemy := get_node_or_null(path) as Enemy
		if enemy:
			enemy.state_changed.connect(func(state: Enemy.State) -> void:
				if state == Enemy.State.STUNNED:
					_down[path] = true)
			enemy.health.died.connect(func() -> void: _down[path] = true)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if is_done:
		return
	_clock += delta
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	match goal:
		Goal.REACH:
			if _someone_at_goal():
				complete()
		Goal.TARGETS_DOWN:
			if _targets_down():
				complete()
		Goal.FINISH:
			if _someone_at_goal():
				_try_finish()
			else:
				_reminded = false
		Goal.SIMULTANEOUS:
			if _together():
				complete()
		Goal.SEQUENCE:
			if _in_sequence():
				complete()
		Goal.SIGNAL:
			if _after_signal():
				complete()


## Point visé (cercle au sol) d'un atelier REACH ou FINISH.
func goal_point() -> Vector3:
	return global_transform * goal_offset


## Réussit l'exercice : objectif rempli, repère vert, astuce de la suite.
func complete() -> void:
	if is_done:
		return
	is_done = true
	if objective_id != &"":
		EventBus.objective_completed.emit(objective_id)
	_sign.text = "✓"
	_sign.modulate = DONE_COLOR
	if _goal_marker:
		_goal_marker.visible = false
	Sfx.play_ui(&"order")
	var panel := TutorialPanel.instance(get_tree())
	if panel:
		panel.show_done(title, done_text)


## Ateliers du niveau, dans l'ordre de passage.
static func all_in(tree: SceneTree) -> Array[TutorialStation]:
	var stations: Array[TutorialStation] = []
	for node in tree.get_nodes_in_group(GROUP):
		if node is TutorialStation:
			stations.append(node)
	stations.sort_custom(func(a: TutorialStation, b: TutorialStation) -> bool: return a.step < b.step)
	return stations


## Astuce du début : fermée si le joueur l'a masquée une autre fois (le bouton
## « ? » reste).
func _show_first_tip() -> void:
	var hidden := remember_as != &"" and Settings.tip_hidden(remember_as)
	_show_tip()
	var panel := TutorialPanel.instance(get_tree())
	if hidden and panel:
		panel.hide_tip(false)


func _show_tip() -> void:
	var panel := TutorialPanel.instance(get_tree())
	if panel == null:
		return
	var total := TutorialStation.all_in(get_tree()).size()
	panel.show_tip(title, text, "%d / %d" % [step, total] if step > 0 else "", remember_as)


func _on_body_entered(body: Node3D) -> void:
	if body is Commando and not is_done:
		_show_tip()


func _someone_at_goal() -> bool:
	var point := goal_point()
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		if unit.global_position.y < goal_min_height:
			continue
		if goal_posture >= 0 and unit.posture != goal_posture:
			continue
		if _on(unit, point):
			return true
	return false


## Vrai si `unit` est dans le cercle centré sur `point`.
func _on(unit: Commando, point: Vector3) -> bool:
	var offset := unit.global_position - point
	return Vector2(offset.x, offset.z).length() <= goal_radius


## Opérateur vivant dans le cercle `index` de `goal_points` (null sinon).
func _unit_on(index: int) -> Commando:
	var point := global_transform * goal_points[index]
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and _on(unit, point):
			return unit
	return null


## SIMULTANEOUS : chaque cercle occupé par un opérateur différent, arrivés
## à moins de `goal_window` s d'écart (un cercle quitté est oublié).
func _together() -> bool:
	var now := _clock
	var units: Array[Commando] = []
	for index in goal_points.size():
		var unit := _unit_on(index)
		if unit == null or units.has(unit):
			_arrivals.erase(index)
			continue
		units.append(unit)
		if not _arrivals.has(index) or _arrivals[index][0] != unit:
			_arrivals[index] = [unit, now]
	if _arrivals.size() < goal_points.size() or goal_points.is_empty():
		return false
	var first := INF
	var last := -INF
	for index: int in _arrivals:
		first = minf(first, _arrivals[index][1])
		last = maxf(last, _arrivals[index][1])
	return last - first <= goal_window


## SEQUENCE : un opérateur passe par les cercles dans l'ordre ; il doit
## suivre un enchaînement d'ordres en atteignant le premier, et ne pas en
## sortir avant le dernier (sinon il recommence au premier).
func _in_sequence() -> bool:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		var next: int = _progress.get(unit, 0)
		var point := global_transform * goal_points[next]
		if not _on(unit, point):
			continue
		if next == 0:
			if SelectionManager.is_chaining(unit):
				_progress[unit] = 1
		elif next < goal_points.size() - 1:
			_progress[unit] = next + 1 if SelectionManager.is_chaining(unit) else 0
		else:
			return true
	return false


## SIGNAL : un opérateur sur le cercle A pendant qu'un autre attend le
## signal ; ce dernier atteint ensuite le cercle B.
func _after_signal() -> bool:
	var on_a := _unit_on(0)
	if on_a:
		for node in get_tree().get_nodes_in_group(&"commandos"):
			var unit := node as Commando
			if unit and unit != on_a and SelectionManager.is_waiting_signal(unit) and not _waited.has(unit):
				_waited.append(unit)
	var on_b := _unit_on(1)
	return on_b != null and _waited.has(on_b)


func _targets_down() -> bool:
	if targets.is_empty():
		return false
	for path in targets:
		var enemy := get_node_or_null(path) as Enemy
		if enemy == null:
			continue
		if enemy.is_dead or enemy.is_stunned():
			_down[path] = true
		if not _down.has(path):
			return false
	return true


## Fin du didacticiel : seulement si tous les autres ateliers sont réussis ;
## sinon, la fenêtre dit lesquels restent.
func _try_finish() -> void:
	var missing: PackedStringArray = []
	for station in TutorialStation.all_in(get_tree()):
		if station != self and not station.is_done and station.goal != Goal.NONE:
			missing.append(station.title)
	if not missing.is_empty():
		if not _reminded:
			_reminded = true
			var panel := TutorialPanel.instance(get_tree())
			if panel:
				panel.show_tip(title, "Il reste des exercices à réussir : %s. Le journal ({toggle_objectives}) les liste." % ", ".join(missing))
		return
	complete()
	EventBus.mission_ended.emit(true, "DIDACTICIEL TERMINÉ")


func _build_sign() -> void:
	_sign = Label3D.new()
	_sign.name = "Sign"
	_sign.text = "?"
	_sign.modulate = PENDING_COLOR
	_sign.font_size = 160
	_sign.outline_size = 24
	_sign.pixel_size = 0.006
	_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign.no_depth_test = false
	_sign.shaded = false
	_sign.position = Vector3(0.0, SIGN_HEIGHT, 0.0)
	add_child(_sign)


## Cercles lumineux au sol (ou sur le toit) des points à atteindre :
## `goal_offset`, ou les `goal_points` numérotés (lettres pour SIGNAL).
func _build_goal_marker() -> void:
	_goal_marker = Node3D.new()
	_goal_marker.name = "Goal"
	add_child(_goal_marker)
	if goal_points.is_empty():
		_build_ring(goal_offset, "FIN" if goal == Goal.FINISH else "")
		return
	for index in goal_points.size():
		var label := ("A" if index == 0 else "B") if goal == Goal.SIGNAL else str(index + 1)
		_build_ring(goal_points[index], label)


func _build_ring(at: Vector3, text: String) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = goal_radius - 0.15
	ring.outer_radius = goal_radius
	ring.rings = 48
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(GOAL_COLOR, 0.85)
	var mesh := MeshInstance3D.new()
	mesh.mesh = ring
	mesh.material_override = material
	mesh.scale = Vector3(1.0, 0.1, 1.0)
	mesh.position = at + Vector3(0.0, 0.05, 0.0)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_goal_marker.add_child(mesh)
	if text != "":
		var label := Label3D.new()
		label.text = text
		label.modulate = GOAL_COLOR
		label.font_size = 96
		label.pixel_size = 0.011
		label.rotation.x = -PI / 2.0
		label.position = at + Vector3(0.0, 0.06, 0.0)
		label.shaded = false
		_goal_marker.add_child(label)

class_name GuardReveal
extends Node3D
## Positions des gardes connues (salle de commandement prise, écrans des
## caméras) : pendant `duration` s, un repère rouge flotte au-dessus de
## chaque garde vivant, vu à travers les murs, les ponts et les étages
## effacés. Les repères suivent les gardes ; tout disparaît au bout du
## temps.

const GROUP := &"guard_reveals"
## Hauteur du repère au-dessus des pieds (m).
const MARK_HEIGHT := 2.4
const COLOR := Color(1.0, 0.3, 0.25)

var duration: float = 60.0
var left: float = 0.0
var _marks: Dictionary = {}


## Lance un repérage de `seconds` s dans `parent` (le niveau) ; un repérage
## en cours est prolongé.
static func start(parent: Node, seconds: float) -> GuardReveal:
	for node in parent.get_tree().get_nodes_in_group(GROUP):
		var running := node as GuardReveal
		running.left = maxf(running.left, seconds)
		return running
	var reveal := GuardReveal.new()
	reveal.name = "GuardReveal"
	reveal.duration = seconds
	reveal.left = seconds
	parent.add_child(reveal)
	return reveal


func _enter_tree() -> void:
	add_to_group(GROUP)


func _process(delta: float) -> void:
	left -= delta
	if left <= 0.0:
		queue_free()
		return
	var alive := {}
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead:
			continue
		alive[enemy] = true
		var mark: Label3D = _marks.get(enemy)
		if mark == null:
			mark = _new_mark()
			_marks[enemy] = mark
		mark.global_position = enemy.global_position + Vector3.UP * MARK_HEIGHT
		# Clignote dans les dernières secondes.
		mark.visible = left > 5.0 or fmod(left, 0.5) < 0.3
	for enemy in _marks.keys():
		if not alive.has(enemy):
			(_marks[enemy] as Label3D).queue_free()
			_marks.erase(enemy)


func _new_mark() -> Label3D:
	var mark := Label3D.new()
	mark.text = "▼"
	mark.font_size = 48
	mark.outline_size = 10
	mark.modulate = COLOR
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.fixed_size = true
	mark.pixel_size = 0.0012
	add_child(mark)
	return mark

class_name HudMover
extends Node
## Rend un bloc du HUD (`target`) déplaçable à la souris : on le saisit
## n'importe où, boutons compris, et on glisse. En deçà de `THRESHOLD`, c'est un
## clic ordinaire ; au-delà, le bouton saisi ne se déclenche pas. Le bloc garde
## son ancrage (il grandit dans le même sens) et reste en entier à l'écran.
##
## Le décalage est retenu dans les réglages (`Settings`, section `SECTION`,
## clé `key`) ; vider la section remet tout en place.

const SECTION := "layout"
const THRESHOLD := 8.0

var target: Control
var key: String = ""
## Le dernier appui a servi à déplacer le bloc (jusqu'à l'appui suivant).
var dragged: bool = false

## Décalage voulu, et celui appliqué (réduit pour rester à l'écran).
var _shift := Vector2.ZERO
var _applied := Vector2.ZERO
var _held: bool = false
var _from := Vector2.ZERO
var _from_shift := Vector2.ZERO
## Bouton saisi, muet pendant le déplacement, et son état d'avant.
var _muted: BaseButton
var _was_pressed: bool = false


static func attach(control: Control, setting: String) -> HudMover:
	var mover := HudMover.new()
	mover.name = "Mover_" + setting
	mover.target = control
	mover.key = setting
	return mover


func _ready() -> void:
	_shift = Settings.value(SECTION, key, Vector2.ZERO)
	target.resized.connect(_apply)
	target.get_parent_control().resized.connect(_apply)
	Settings.changed.connect(_reload)
	_apply.call_deferred()


func _reload() -> void:
	if not _held:
		_shift = Settings.value(SECTION, key, Vector2.ZERO)
		_apply()


func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			dragged = false
			_held = _is_over()
			_from = click.position
			_from_shift = _applied
		elif _held:
			_held = false
			if dragged:
				_shift = _applied
				Settings.set_value(SECTION, key, _shift)
				# Après que le bouton a reçu ce relâchement.
				_unmute_button.call_deferred()
		return
	var move := event as InputEventMouseMotion
	if move == null or not _held:
		return
	if not dragged and move.position.distance_to(_from) > THRESHOLD:
		dragged = true
		_mute_button()
	if dragged:
		_shift = _from_shift + move.position - _from
		_apply()


## Vrai si le curseur est sur le bloc, sans rien par-dessus.
func _is_over() -> bool:
	var hovered := get_viewport().gui_get_hovered_control()
	return target.is_visible_in_tree() and hovered != null and (hovered == target or target.is_ancestor_of(hovered))


## Le bouton saisi ne se déclenchera pas au relâchement.
func _mute_button() -> void:
	var button := get_viewport().gui_get_hovered_control() as BaseButton
	if button and target.is_ancestor_of(button):
		_muted = button
		_was_pressed = button.button_pressed
		button.set_block_signals(true)


func _unmute_button() -> void:
	if is_instance_valid(_muted):
		if _muted.toggle_mode:
			_muted.set_pressed_no_signal(_was_pressed)
		_muted.set_block_signals(false)
	_muted = null


func _apply() -> void:
	var area := target.get_parent_area_size()
	var home := target.position - _applied
	var room := (area - target.size - home).max(-home)
	var wanted := _shift.clamp(-home, room)
	var change := wanted - _applied
	if change.is_zero_approx():
		return
	_applied = wanted
	target.offset_left += change.x
	target.offset_right += change.x
	target.offset_top += change.y
	target.offset_bottom += change.y

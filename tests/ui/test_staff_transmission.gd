extends GutTest
## Transmission d'état-major pendant le chargement d'une mission
## (`StaffTransmission`).

const LEVEL := {"title": "Convoi de nuit", "scene": "res://scenes/levels/convoy/convoy.tscn", "time": "03:10",
		"objectives": [{"id": "sabotage", "text": "Détruire le dépôt"}]}

var _screen: StaffTransmission


func after_each() -> void:
	if is_instance_valid(_screen):
		_screen.free()


func _open() -> StaffTransmission:
	_screen = StaffTransmission.new()
	add_child(_screen)
	_screen.setup(LEVEL)
	return _screen


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)


func test_message_comes_from_the_mission() -> void:
	var text := StaffTransmission.message_for(LEVEL)
	assert_string_contains(text, "OPÉRATION CONVOI DE NUIT")
	assert_string_contains(text, "HEURE H : 03:10")
	assert_string_contains(text, "DÉTRUIRE LE DÉPÔT")
	assert_string_contains(text, "AUTORISATION ACCORDÉE")


func test_waits_for_both_the_text_and_the_mission() -> void:
	var screen := _open()
	watch_signals(screen)
	_press(&"ui_accept")
	await wait_physics_frames(2)
	assert_true(screen.is_typed(), "le reste du message tapé d'un coup")
	await wait_seconds(StaffTransmission.HOLD + 0.3)
	assert_signal_not_emitted(screen, "done", "mission pas encore chargée")
	screen.set_loaded()
	await wait_seconds(0.2)
	assert_signal_emitted(screen, "done")


func test_skip_closes_once_loaded() -> void:
	var screen := _open()
	watch_signals(screen)
	screen.set_loaded()
	_press(&"skip_cinematic")
	await wait_physics_frames(2)
	_press(&"skip_cinematic")
	await wait_physics_frames(2)
	assert_signal_emitted(screen, "done", "deux appuis : tout le texte, puis fermer")


func test_letters_click_but_not_blanks() -> void:
	assert_eq(StaffTransmission.type_sound("AB", 0, 1, 1.0, -INF), 1.0, "une lettre : frappe")
	assert_eq(StaffTransmission.type_sound("A \nB", 1, 3, 1.0, 0.0), 0.0, "blancs : rien")
	assert_eq(StaffTransmission.type_sound("AB", 1, 2, 1.01, 1.0), 1.0, "trop tôt après la précédente")
	assert_eq(StaffTransmission.type_sound("AB", 1, 1, 2.0, 1.0), 1.0, "aucune lettre nouvelle")

class_name OptionsPanel
extends Control
## Options (menu pause) : volumes, plein écran, défilement de la caméra par
## le bord de l'écran, parade automatique, touches du clavier
## (`KeyBindingsPanel`). Enregistrées par `Settings`.

signal closed

var _was_paused: bool = false


func _ready() -> void:
	name = "OptionsPanel"
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func open() -> void:
	if visible:
		return
	_was_paused = get_tree().paused
	get_tree().paused = true
	visible = true
	(find_child("Close", true, false) as Button).grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = _was_paused
	closed.emit()


func is_open() -> bool:
	return visible


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.09, 0.11, 0.96)
	style.border_color = Color(0.35, 0.55, 0.75, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override(&"panel", style)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	column.custom_minimum_size = Vector2(380, 0)
	panel.add_child(column)
	var title := Label.new()
	title.text = "Options"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 26)
	column.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 16)
	grid.add_theme_constant_override(&"v_separation", 10)
	column.add_child(grid)
	for bus: StringName in Settings.BUSES:
		var label := Label.new()
		label.text = Settings.BUSES[bus]
		grid.add_child(label)
		var slider := HSlider.new()
		slider.name = "Volume%s" % bus
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.custom_minimum_size = Vector2(200, 0)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.value = Settings.volume(bus)
		slider.value_changed.connect(func(value: float) -> void: Settings.set_value("audio", String(bus), value))
		grid.add_child(slider)
	var fullscreen := CheckBox.new()
	fullscreen.name = "Fullscreen"
	fullscreen.text = "Plein écran"
	fullscreen.button_pressed = Settings.fullscreen()
	fullscreen.toggled.connect(func(on: bool) -> void: Settings.set_value("display", "fullscreen", on))
	column.add_child(fullscreen)
	var edge := CheckBox.new()
	edge.name = "EdgeScroll"
	edge.text = "Déplacer la caméra au bord de l'écran"
	edge.button_pressed = Settings.edge_scroll()
	edge.toggled.connect(func(on: bool) -> void: Settings.set_value("display", "edge_scroll", on))
	column.add_child(edge)
	var follow := CheckBox.new()
	follow.name = "FollowVehicle"
	follow.text = "La caméra suit le véhicule en route"
	follow.button_pressed = Settings.follow_vehicle()
	follow.toggled.connect(func(on: bool) -> void: Settings.set_value("display", "follow_vehicle", on))
	column.add_child(follow)
	var look := CheckBox.new()
	look.name = "FreeLook"
	look.text = "Vues subjectives : regard libre à la souris (touche %s)" % KeyNames.label(&"free_look")
	look.button_pressed = Settings.free_look()
	look.toggled.connect(func(on: bool) -> void: Settings.set_value("gameplay", "free_look", on))
	# La touche change aussi le réglage en jeu.
	# (Une méthode, pas une lambda : l'abonnement disparaît avec le panneau.)
	Settings.changed.connect(_show_free_look)
	column.add_child(look)
	var parry := CheckBox.new()
	parry.name = "AutoParry"
	parry.text = "Parade automatique (au hasard, sans la touche %s)" % KeyNames.label(&"parry")
	parry.button_pressed = Settings.auto_parry()
	parry.toggled.connect(func(on: bool) -> void: Settings.set_value("gameplay", "auto_parry", on))
	column.add_child(parry)
	var intro := CheckBox.new()
	intro.name = "IntroCinematic"
	intro.text = "Cinématique d'ouverture (%s pour la passer)" % KeyNames.label(&"skip_cinematic")
	intro.button_pressed = Settings.intro_cinematic()
	intro.toggled.connect(func(on: bool) -> void: Settings.set_value("gameplay", "intro_cinematic", on))
	column.add_child(intro)
	var credits := CheckBox.new()
	credits.name = "OpeningCredits"
	credits.text = "Générique au lancement du jeu"
	credits.button_pressed = Settings.opening_credits()
	credits.toggled.connect(func(on: bool) -> void: Settings.set_value("gameplay", "opening_credits", on))
	column.add_child(credits)
	var closing := CheckBox.new()
	closing.name = "ClosingCredits"
	closing.text = "Cinématique en quittant le jeu"
	closing.button_pressed = Settings.closing_credits()
	closing.toggled.connect(func(on: bool) -> void: Settings.set_value("gameplay", "closing_credits", on))
	column.add_child(closing)
	var transmission := CheckBox.new()
	transmission.name = "StaffTransmission"
	transmission.text = "Transmission d'état-major avant les missions"
	transmission.button_pressed = Settings.staff_transmission()
	transmission.toggled.connect(func(on: bool) -> void: Settings.set_value("gameplay", "staff_transmission", on))
	column.add_child(transmission)
	var hangar := CheckBox.new()
	hangar.name = "MenuHangar"
	hangar.text = "Hangar animé derrière le menu (au prochain retour au menu)"
	hangar.button_pressed = Settings.menu_hangar()
	hangar.toggled.connect(func(on: bool) -> void: Settings.set_value("gameplay", "menu_hangar", on))
	column.add_child(hangar)
	var keys_button := Button.new()
	keys_button.name = "KeyBindings"
	keys_button.text = "Touches du clavier…"
	var keys_panel := KeyBindingsPanel.new()
	add_child(keys_panel)
	keys_button.pressed.connect(keys_panel.open)
	keys_panel.closed.connect(func() -> void: keys_button.grab_focus())
	column.add_child(keys_button)
	var layout_button := Button.new()
	layout_button.name = "ResetLayout"
	layout_button.text = "Remettre l'interface en place"
	layout_button.tooltip_text = "Opérateurs, commandes et fenêtre d'astuce reviennent à leur place d'origine"
	layout_button.pressed.connect(func() -> void: Settings.clear_section(HudMover.SECTION))
	column.add_child(layout_button)
	var close_button := Button.new()
	close_button.name = "Close"
	close_button.text = "Retour"
	close_button.pressed.connect(close)
	column.add_child(close_button)


func _show_free_look() -> void:
	var look := find_child("FreeLook", true, false) as CheckBox
	if look:
		look.set_pressed_no_signal(Settings.free_look())

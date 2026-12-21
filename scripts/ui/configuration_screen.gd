class_name ConfigurationScreen
extends Control
## Page « Configuration » du menu de démarrage : réglages du jeu,
## enregistrés par `Settings` : son activé ou coupé et, son activé, volume
## général (barre) ; dézoom maximal et vue la plus rasante de la
## carte (barres) ; touches du clavier
## (`KeyBindingsPanel`).

signal closed


func _ready() -> void:
	name = "Configuration"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func open() -> void:
	(find_child("Sound", true, false) as CheckButton).set_pressed_no_signal(Settings.sound_enabled())
	(find_child("Volume", true, false) as HSlider).set_value_no_signal(Settings.volume(&"Master"))
	_show_volume()
	(find_child("MapZoom", true, false) as HSlider).set_value_no_signal(Settings.map_zoom())
	_show_map_zoom()
	(find_child("LowAngle", true, false) as HSlider).set_value_no_signal(Settings.low_angle())
	_show_low_angle()
	visible = true
	(find_child("Sound", true, false) as Control).grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## La barre de volume n'apparaît que son activé.
func _show_volume() -> void:
	var row := find_child("VolumeRow", true, false) as Control
	if row:
		row.visible = Settings.sound_enabled()
		var percent := row.find_child("VolumePercent", true, false) as Label
		percent.text = "%d %%" % roundi((row.find_child("Volume", true, false) as HSlider).value * 100.0)


func _show_map_zoom() -> void:
	var slider := find_child("MapZoom", true, false) as HSlider
	var shown := find_child("MapZoomValue", true, false) as Label
	if slider and shown:
		shown.text = "%d m" % roundi(slider.value)


func _show_low_angle() -> void:
	var slider := find_child("LowAngle", true, false) as HSlider
	var shown := find_child("LowAngleValue", true, false) as Label
	if slider and shown:
		shown.text = "%d°" % roundi(slider.value)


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
	column.add_theme_constant_override(&"separation", 14)
	column.custom_minimum_size = Vector2(380, 0)
	panel.add_child(column)
	var title := Label.new()
	title.text = "Configuration"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 26)
	column.add_child(title)
	var heading := Label.new()
	heading.text = "SON"
	heading.add_theme_color_override(&"font_color", Color(0.55, 0.75, 0.95))
	column.add_child(heading)
	var sound := CheckButton.new()
	sound.name = "Sound"
	sound.text = "Son activé"
	sound.tooltip_text = "Coupé, le jeu est muet (musique et effets), quels que soient les volumes des options."
	sound.button_pressed = Settings.sound_enabled()
	sound.toggled.connect(func(on: bool) -> void:
		Settings.set_value("audio", "enabled", on)
		_show_volume())
	column.add_child(sound)
	# Volume général : seulement quand le son est activé.
	var row := HBoxContainer.new()
	row.name = "VolumeRow"
	row.add_theme_constant_override(&"separation", 12)
	column.add_child(row)
	var label := Label.new()
	label.text = "Volume"
	row.add_child(label)
	var slider := HSlider.new()
	slider.name = "Volume"
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value = Settings.volume(&"Master")
	slider.tooltip_text = "Volume général (le même que « Volume général » des options)."
	row.add_child(slider)
	var percent := Label.new()
	percent.name = "VolumePercent"
	percent.custom_minimum_size = Vector2(44, 0)
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	percent.text = "%d %%" % roundi(slider.value * 100.0)
	row.add_child(percent)
	slider.value_changed.connect(func(value: float) -> void:
		percent.text = "%d %%" % roundi(value * 100.0)
		Settings.set_value("audio", "Master", value))
	_show_volume()
	var map_heading := Label.new()
	map_heading.text = "CARTE"
	map_heading.add_theme_color_override(&"font_color", Color(0.55, 0.75, 0.95))
	column.add_child(map_heading)
	# Dézoom maximal de la molette (hauteur de vue).
	var zoom_row := HBoxContainer.new()
	zoom_row.name = "MapZoomRow"
	zoom_row.add_theme_constant_override(&"separation", 12)
	column.add_child(zoom_row)
	var zoom_label := Label.new()
	zoom_label.text = "Dézoom maximal"
	zoom_row.add_child(zoom_label)
	var zoom := HSlider.new()
	zoom.name = "MapZoom"
	zoom.min_value = Settings.MAP_ZOOM_MIN
	zoom.max_value = Settings.MAP_ZOOM_MAX
	zoom.step = 10.0
	zoom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zoom.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	zoom.value = Settings.map_zoom()
	zoom.tooltip_text = "Jusqu'où la molette dézoome (hauteur de la vue, en mètres). %d m : comme avant ; une carte qui permet de dézoomer plus loin garde sa limite." % int(Settings.MAP_ZOOM_MIN)
	zoom_row.add_child(zoom)
	var zoom_value := Label.new()
	zoom_value.name = "MapZoomValue"
	zoom_value.custom_minimum_size = Vector2(56, 0)
	zoom_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	zoom_row.add_child(zoom_value)
	zoom.value_changed.connect(func(value: float) -> void:
		Settings.set_value("display", "map_zoom", value)
		_show_map_zoom())
	_show_map_zoom()
	# Vue la plus rasante (touche « descendre la caméra »).
	var low_row := HBoxContainer.new()
	low_row.name = "LowAngleRow"
	low_row.add_theme_constant_override(&"separation", 12)
	column.add_child(low_row)
	var low_label := Label.new()
	low_label.text = "Vue la plus rasante"
	low_row.add_child(low_label)
	var low := HSlider.new()
	low.name = "LowAngle"
	low.min_value = Settings.LOW_ANGLE_MIN
	low.max_value = Settings.LOW_ANGLE_MAX
	low.step = 1.0
	low.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	low.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	low.value = Settings.low_angle()
	low.tooltip_text = "Jusqu'où la touche %s descend la caméra, en degrés au-dessus du sol. Plus la valeur est petite, plus la vue est rasante ; %d° : la caméra ne descend pas sous sa position de départ." % [KeyNames.label(&"camera_tilt_down"), int(Settings.LOW_ANGLE_MAX)]
	low_row.add_child(low)
	var low_value := Label.new()
	low_value.name = "LowAngleValue"
	low_value.custom_minimum_size = Vector2(56, 0)
	low_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	low_row.add_child(low_value)
	low.value_changed.connect(func(value: float) -> void:
		Settings.set_value("display", "low_angle", value)
		_show_low_angle())
	_show_low_angle()
	var keys_button := Button.new()
	keys_button.name = "KeyBindings"
	keys_button.text = "Touches du clavier…"
	var keys_panel := KeyBindingsPanel.new()
	add_child(keys_panel)
	keys_button.pressed.connect(keys_panel.open)
	keys_panel.closed.connect(func() -> void: keys_button.grab_focus())
	column.add_child(keys_button)
	var close_button := Button.new()
	close_button.name = "Close"
	close_button.text = "Retour"
	close_button.pressed.connect(close)
	column.add_child(close_button)

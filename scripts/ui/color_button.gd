class_name ColorButton
extends Button
## Bouton de couleur du jeu, à la place de `ColorPickerButton` : le
## sélecteur s'ouvre dans un `OverlayPanel` au lieu d'une fenêtre
## surgissante (qui fait écrire des erreurs « disconnect … focus_entered »
## au jeu exporté).

## Couleur changée au sélecteur (pas en affectant `color`).
signal color_changed(color: Color)

var color: Color = Color.BLACK:
	set(value):
		color = value
		queue_redraw()
## Réglage de l'opacité dans le sélecteur.
var edit_alpha: bool = true

var _panel: OverlayPanel


func _init() -> void:
	pressed.connect(_open)


func _draw() -> void:
	# Pastille de la couleur, dans le cadre du bouton.
	var inset := Rect2(Vector2(4.0, 4.0), size - Vector2(8.0, 8.0))
	draw_rect(inset, Color(color, 1.0))
	if not text.is_empty():
		var font := get_theme_font(&"font")
		var font_size := get_theme_font_size(&"font_size")
		var ink := Color.BLACK if color.get_luminance() > 0.5 else Color.WHITE
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(font, Vector2((size.x - width) * 0.5, (size.y + font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)


func _open() -> void:
	if is_instance_valid(_panel):
		return
	var picker := ColorPicker.new()
	picker.name = "Picker"
	picker.color = color
	picker.edit_alpha = edit_alpha
	# Ni échantillons, ni modes, ni pipette : pas de fenêtre surgissante.
	picker.presets_visible = false
	picker.can_add_swatches = false
	picker.color_modes_visible = false
	picker.sampler_visible = false
	picker.color_changed.connect(func(value: Color) -> void:
		color = value
		color_changed.emit(value))
	_panel = OverlayPanel.open(self, picker, 300.0)
	_panel.closed.connect(func() -> void: _panel = null)

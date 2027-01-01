class_name OverlayPanel
extends CanvasLayer
## Panneau surgissant dessiné dans un calque de l'interface, sans fenêtre :
## liste d'une `Dropdown`, sélecteur d'un `ColorButton`.
##
## Les fenêtres surgissantes de Godot (PopupMenu, PopupPanel) font écrire au
## jeu exporté en version finale (Godot 4.7.2), à chaque ouverture et
## fermeture, « Attempt to disconnect a nonexistent connection … focus_entered
## / tree_exited » et « Signal … is already connected » : défaut du modèle
## d'export, absent de l'éditeur et de l'export de débogage. Ce panneau n'est
## qu'un calque : il se place sous (ou au-dessus de) son contrôle d'origine,
## se ferme au clic à côté, à Échap (`ui_cancel`) ou quand l'origine
## disparaît.

signal closed

## Écart entre le contrôle d'origine et le panneau (px).
const GAP := 2.0
## Marge gardée au bord de l'écran (px).
const MARGIN := 8.0

var _anchor: Control
var _panel: PanelContainer
var _closing: bool = false


## Ouvre `content` dans un panneau sous `anchor`, au moins aussi large que
## lui ; `min_width` force une largeur.
static func open(anchor: Control, content: Control, min_width: float = 0.0) -> OverlayPanel:
	var overlay := OverlayPanel.new()
	overlay._anchor = anchor
	anchor.get_tree().root.add_child(overlay)
	overlay._build(content, maxf(min_width, anchor.size.x * anchor.get_global_transform_with_canvas().get_scale().x))
	return overlay


func _build(content: Control, width: float) -> void:
	layer = 127
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Écran entier, transparent : un clic à côté du panneau le ferme.
	var blocker := Control.new()
	blocker.name = "Blocker"
	blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			close())
	add_child(blocker)
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	# Fond opaque des menus du thème (un PanelContainer n'en a pas d'office).
	var style := _panel.get_theme_stylebox(&"panel", &"PopupMenu")
	if style == null or style is StyleBoxEmpty:
		var flat := StyleBoxFlat.new()
		flat.bg_color = Color(0.13, 0.14, 0.16)
		flat.border_color = Color(0.35, 0.37, 0.4)
		flat.set_border_width_all(1)
		flat.set_content_margin_all(4)
		style = flat
	_panel.add_theme_stylebox_override(&"panel", style)
	_panel.add_child(content)
	add_child(_panel)
	_panel.custom_minimum_size.x = width
	_place.call_deferred()


## Sous l'origine, ou au-dessus si la place manque ; dans l'écran.
func _place() -> void:
	if not is_instance_valid(_anchor) or _panel == null:
		return
	var screen := get_viewport().get_visible_rect().size
	var origin := _anchor.get_global_transform_with_canvas()
	var top_left := origin.origin
	var height := _anchor.size.y * origin.get_scale().y
	var size := _panel.get_combined_minimum_size()
	size.y = minf(size.y, screen.y - 2.0 * MARGIN)
	_panel.size = size
	var y := top_left.y + height + GAP
	if y + size.y > screen.y - MARGIN and top_left.y - GAP - size.y >= MARGIN:
		y = top_left.y - GAP - size.y
	y = clampf(y, MARGIN, maxf(screen.y - MARGIN - size.y, MARGIN))
	var x := clampf(top_left.x, MARGIN, maxf(screen.x - MARGIN - size.x, MARGIN))
	_panel.position = Vector2(x, y)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _process(_delta: float) -> void:
	if not is_instance_valid(_anchor) or not _anchor.is_visible_in_tree():
		close()


func close() -> void:
	if _closing:
		return
	_closing = true
	closed.emit()
	queue_free()

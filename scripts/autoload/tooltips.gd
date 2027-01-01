extends CanvasLayer
## Infobulles du jeu, dessinées dans un calque de l'interface au lieu des
## infobulles natives de Godot (désactivées : `gui/timers/tooltip_delay_sec`
## très long dans `project.godot`).
##
## Une infobulle native est une fenêtre surgissante : ouverte quand une autre
## fenêtre prend le focus, se ferme ou que la scène change, Godot débranche
## ou rebranche deux fois ses signaux de la fenêtre principale (erreurs
## « Attempt to disconnect a nonexistent connection … focus_entered /
## tree_exited »). Celle-ci n'est qu'un panneau : elle lit le même texte
## (`Control.get_tooltip`) et garde le style du thème.

## Délai avant l'affichage (s), comme les infobulles natives.
const DELAY := 0.5
## Écart entre la souris et l'infobulle (px).
const OFFSET := Vector2(14.0, 20.0)

var _panel: PanelContainer
var _label: Label
var _hovered: Control
var _text: String = ""
var _wait: float = 0.0
## Clic sur le contrôle survolé : plus d'infobulle avant d'en sortir.
var _dismissed: bool = false


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = PanelContainer.new()
	_panel.name = "Tooltip"
	_panel.theme_type_variation = &"TooltipPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	add_child(_panel)
	_label = Label.new()
	_label.theme_type_variation = &"TooltipLabel"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_label)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_dismissed = true
		_panel.visible = false
	elif event is InputEventKey and (event as InputEventKey).pressed:
		_panel.visible = false


func _process(delta: float) -> void:
	var viewport := get_viewport()
	var hovered := viewport.gui_get_hovered_control()
	var text := ""
	if hovered and hovered.is_visible_in_tree():
		text = hovered.get_tooltip(hovered.get_local_mouse_position())
	if hovered != _hovered or text != _text:
		_hovered = hovered
		_text = text
		_wait = DELAY
		_dismissed = false
		_panel.visible = false
	if _text.is_empty() or _dismissed:
		return
	if _wait > 0.0:
		_wait -= delta
		if _wait > 0.0:
			return
		_label.text = _text
		_panel.reset_size()
		_panel.visible = true
	# Suit la souris, sans sortir de l'écran.
	var area := viewport.get_visible_rect().size
	var at := viewport.get_mouse_position() + OFFSET
	var size := _panel.get_combined_minimum_size()
	if at.x + size.x > area.x:
		at.x = maxf(0.0, area.x - size.x)
	if at.y + size.y > area.y:
		at.y = maxf(0.0, viewport.get_mouse_position().y - size.y - 4.0)
	_panel.position = at

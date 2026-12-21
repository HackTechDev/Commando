class_name TutorialPanel
extends PanelContainer
## Petite fenêtre d'astuce du didacticiel, à gauche de l'écran : titre,
## numéro d'étape, texte où les touches (`{action}`) sont remplacées par leur
## nom sur le clavier du joueur. Le jeu continue pendant qu'elle est
## affichée. × la ferme ; le bouton « ? » qui reste alors la rouvre ; la touche
## `toggle_tip` fait les deux. Une astuce à `memory` garde ce choix d'une partie
## à l'autre (`Settings.tip_hidden`).
##
## Elle se déplace par son titre et se redimensionne en hauteur par la poignée
## du bas ; le texte défile s'il ne tient pas. Place et hauteur sont retenues ;
## un double clic sur le titre rend celles d'origine.

const KEY_COLOR := Color(1.0, 0.85, 0.4)
const TITLE_COLOR := Color(0.55, 0.8, 1.0)
const DONE_COLOR := Color(0.45, 0.95, 0.5)
const WIDTH := 380.0
## Marge au bord de l'écran, plus petite hauteur du texte, place gardée pour la
## barre de défilement, hauteur de la poignée (px).
const MARGIN := 16.0
const TEXT_MIN := 60.0
const BAR := 14.0
const GRIP := 12.0
const GROUP := &"tutorial_panel"

var _title: Label
var _step: Label
var _body: RichTextLabel
var _scroll: ScrollContainer
## Place et hauteur du texte choisies par le joueur (INF, 0 : d'origine).
var _spot := Vector2.INF
var _text_height: float = 0.0
## Déplacement ou redimensionnement en cours : curseur et valeur de départ.
var _held_from := Vector2.ZERO
var _held_spot := Vector2.ZERO
var _held_height: float = 0.0
var _reopen: Button
var _close: Button
## Nom sous lequel le choix de masquer l'astuce est retenu ("" : il ne l'est
## pas).
var _memory: StringName = &""
## Dernière astuce affichée : [titre, texte, étape].
var _last: Array = []


## Fenêtre du HUD de la scène en cours, créée à la première demande.
static func instance(tree: SceneTree) -> TutorialPanel:
	var existing := tree.get_first_node_in_group(GROUP) as TutorialPanel
	if existing:
		return existing
	var host := tree.current_scene.get_node_or_null(^"HUD/PlayerController") as Control
	if host == null:
		return null
	var panel := TutorialPanel.new()
	host.add_child(panel)
	return panel


## Remplace `{action}` par le nom de la touche de cette action, en couleur.
static func format(text: String) -> String:
	var result := ""
	var rest := text
	while true:
		var open := rest.find("{")
		var close := rest.find("}", open + 1)
		if open < 0 or close < 0:
			result += rest
			break
		var action := StringName(rest.substr(open + 1, close - open - 1))
		result += rest.substr(0, open)
		result += "[color=#%s][b]%s[/b][/color]" % [KEY_COLOR.to_html(false), KeyNames.label(action)]
		rest = rest.substr(close + 1)
	return result


func _ready() -> void:
	name = "TutorialPanel"
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Au bout du texte, la molette ne zoome pas la carte.
	mouse_force_pass_scroll_events = false
	custom_minimum_size = Vector2(WIDTH, 0.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.09, 0.11, 0.9)
	style.border_color = Color(0.35, 0.55, 0.75, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(14)
	add_theme_stylebox_override(&"panel", style)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override(&"separation", 8)
	add_child(layout)
	var header := HBoxContainer.new()
	header.name = "Header"
	header.mouse_filter = Control.MOUSE_FILTER_STOP
	header.mouse_default_cursor_shape = Control.CURSOR_MOVE
	header.tooltip_text = "Glisser : déplacer. Double clic : place et taille d'origine."
	header.gui_input.connect(_on_header_input)
	layout.add_child(header)
	_title = Label.new()
	_title.name = "Title"
	_title.add_theme_font_size_override(&"font_size", 18)
	_title.add_theme_color_override(&"font_color", TITLE_COLOR)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	_step = Label.new()
	_step.add_theme_color_override(&"font_color", Color(0.7, 0.7, 0.7))
	header.add_child(_step)
	var close := Button.new()
	close.name = "Close"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func() -> void: hide_tip())
	header.add_child(close)
	_close = close
	_body = RichTextLabel.new()
	_body.name = "Body"
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.custom_minimum_size = Vector2(WIDTH - 28.0 - BAR, 0.0)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.add_child(_body)
	layout.add_child(_scroll)
	var grip := Control.new()
	grip.name = "Grip"
	grip.custom_minimum_size = Vector2(0.0, GRIP)
	grip.mouse_default_cursor_shape = Control.CURSOR_VSIZE
	grip.tooltip_text = "Glisser : changer la hauteur"
	grip.gui_input.connect(_on_grip_input)
	grip.draw.connect(func() -> void:
		for k in 2:
			var y := GRIP * 0.5 + k * 4.0
			grip.draw_line(Vector2(grip.size.x * 0.5 - 18.0, y), Vector2(grip.size.x * 0.5 + 18.0, y), Color(0.6, 0.7, 0.8, 0.8), 2.0))
	layout.add_child(grip)
	# Le texte prend sa hauteur une fois mis en page.
	_body.minimum_size_changed.connect(_place)
	get_parent_control().resized.connect(_place)
	# À gauche, sous la minicarte.
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	_reopen = Button.new()
	_reopen.name = "TutorialReopen"
	_reopen.tooltip_text = "Rouvrir la dernière astuce"
	_reopen.focus_mode = Control.FOCUS_NONE
	_reopen.pressed.connect(reopen)
	get_parent().add_child.call_deferred(_reopen)
	_reopen.visible = false
	visible = false
	_read_settings()
	Settings.changed.connect(_read_settings)


## Place et hauteur retenues ; touche affichée sur les deux boutons (elle se
## règle dans les options).
func _read_settings() -> void:
	_spot = Settings.value(HudMover.SECTION, "tip_spot", Vector2.INF)
	_text_height = Settings.value(HudMover.SECTION, "tip_height", 0.0)
	_place()
	var key := KeyNames.label(&"toggle_tip")
	_close.text = "%s  ×" % key
	_close.tooltip_text = "Masquer l'astuce (%s)" % key
	_reopen.text = "?  Astuce [%s]" % key


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_tip") and not _last.is_empty():
		if visible:
			hide_tip()
		else:
			reopen()
		get_viewport().set_input_as_handled()


## Affiche l'astuce `title` / `text` ; `step` (ex. « 2 / 7 ») en haut à droite ;
## `memory` : nom sous lequel retenir qu'elle est masquée.
func show_tip(title: String, text: String, step: String = "", memory: StringName = &"") -> void:
	_last = [title, text, step]
	_memory = memory
	_title.text = title
	_step.text = step
	_body.text = format(text)
	visible = true
	_reopen.visible = false
	_scroll.scroll_vertical = 0
	_place()
	Sfx.play_ui(&"select")


## Affiche un exercice réussi, puis `text` (la suite).
func show_done(title: String, text: String) -> void:
	show_tip(title, "[color=#%s][b]✓ Exercice réussi.[/b][/color] %s" % [DONE_COLOR.to_html(false), text], _last[2] if _last.size() > 2 else "")


## Masque l'astuce ; `remember` : le joueur l'a voulu, on s'en souvient.
func hide_tip(remember: bool = true) -> void:
	visible = false
	_reopen.visible = not _last.is_empty()
	_place()
	if remember and _memory != &"":
		Settings.set_tip_hidden(_memory, true)


## Rouvre la dernière astuce masquée.
func reopen() -> void:
	if _last.is_empty():
		return
	visible = true
	_reopen.visible = false
	if _memory != &"":
		Settings.set_tip_hidden(_memory, false)


## Texte affiché (sans balises), pour les tests.
func shown_text() -> String:
	return _body.get_parsed_text() if visible else ""


func shown_title() -> String:
	return _title.text if visible else ""


## Hauteur et place : celles du joueur, sinon tout le texte (s'il tient à
## l'écran), à gauche sous la minicarte. Toujours en entier dans l'écran.
func _place() -> void:
	var area := get_parent_area_size()
	var content := _body.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = 0.0
	var frame := get_combined_minimum_size().y
	var room := maxf(area.y - frame - MARGIN * 2.0, TEXT_MIN)
	var wanted := minf(content, _text_height if _text_height > 0.0 else content)
	_scroll.custom_minimum_size.y = minf(wanted, room)
	reset_size()
	var height := frame + _scroll.custom_minimum_size.y
	var at := _spot
	if at == Vector2.INF:
		at = Vector2(MARGIN, maxf(240.0, (area.y - height) * 0.5))
	position = at.clamp(Vector2.ZERO, (area - Vector2(WIDTH, height)).max(Vector2.ZERO))
	if _reopen and _reopen.is_inside_tree():
		_reopen.position = position.min(area - _reopen.size)


## Titre : glisser déplace, double clic remet la place et la taille d'origine.
func _on_header_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		if click.double_click:
			_spot = Vector2.INF
			_text_height = 0.0
			_place()
			_remember_place()
		elif click.pressed:
			_held_from = click.global_position
			_held_spot = position
		elif _spot != Vector2.INF:
			_spot = position
			_remember_place()
		return
	var move := event as InputEventMouseMotion
	if move and move.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_spot = _held_spot + move.global_position - _held_from
		_place()


## Poignée du bas : le haut de la fenêtre ne bouge pas.
func _on_grip_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			_held_from = click.global_position
			_held_height = _scroll.custom_minimum_size.y
			_held_spot = position
		else:
			_remember_place()
		return
	var move := event as InputEventMouseMotion
	if move and move.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_spot = _held_spot
		var lowest := get_parent_area_size().y - _held_spot.y - (size.y - _scroll.custom_minimum_size.y)
		_text_height = clampf(_held_height + move.global_position.y - _held_from.y, TEXT_MIN, maxf(lowest, TEXT_MIN))
		_place()


func _remember_place() -> void:
	# Chaque réglage enregistré fait relire les deux.
	var spot := _spot
	var height := _text_height
	Settings.set_value(HudMover.SECTION, "tip_spot", spot)
	Settings.set_value(HudMover.SECTION, "tip_height", height)

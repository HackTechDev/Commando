class_name MainMenu
extends Control
## Menu de démarrage : choix de la carte (`LevelCatalog`, puis les autres
## cartes UFO:AI du dossier), avec aperçu et dernière carte jouée en tête de
## liste ; préparation de la mission (tenues et camouflage conseillé),
## chargement en arrière-plan puis lancement du niveau ; accès à l'écran
## « Opérateurs » et à la page « Configuration ».

## Taille des vignettes d'aperçu.
const THUMB_SIZE := Vector2(150, 96)

@onready var _levels: VBoxContainer = %Levels
@onready var _status: Label = %Status
@onready var _quit: Button = %Quit
@onready var _operators: Button = %Operators
@onready var _short_film_button: Button = %ShortFilm
@onready var _configuration_button: Button = %Configuration

## Scène en cours de chargement, ou vide.
var _loading: String = ""
## Confirmation avant de quitter.
var quit_dialog: ConfirmDialog
## Lecteur du court-métrage (trailer), ouvert par « Court-métrage ».
var short_film: ShortFilm
## Préparation de la mission, ouverte par « Jouer ».
var briefing: Control
var _briefing_level: Dictionary = {}
var _briefing_rows: VBoxContainer
var _briefing_camo: Label
## Heure de départ d'une carte d'essai (`LevelRoot.trial_hour`).
var _trial_hour_row: HBoxContainer
var _trial_hour: OptionButton
var _suggest_all: Button
var _briefing_preview: Control
var _briefing_objectives: VBoxContainer
var _briefing_text: Label
## Page « Configuration » (son…), ouverte par son bouton.
var configuration: ConfigurationScreen
## Écran « Opérateurs » ouvert depuis la préparation, ou null.
var operator_editor: OperatorScreen

## Lignes de description affichées sur chaque carte de la liste.
const CARD_LINES := 3
## Marge (px) gardée en haut et en bas de l'écran autour du menu.
const SCREEN_MARGIN := 40.0
## Hauteur maximale de la description dans la préparation.
const BRIEFING_TEXT_HEIGHT := 130.0

## Taille de l'aperçu de la carte dans la préparation.
const BRIEFING_PREVIEW_SIZE := Vector2(320, 200)


func _ready() -> void:
	# Revenir au menu remet l'alerte à zéro (elle ne se recalcule qu'en jeu).
	GameState.alert_level = GameState.AlertLevel.CALM
	_status.text = ""
	_add_hangar()
	_fit_list()
	get_viewport().size_changed.connect(_fit_list)
	quit_dialog = ConfirmDialog.for_quit(self)
	add_child(quit_dialog)
	_quit.pressed.connect(quit_dialog.ask)
	_operators.pressed.connect(open_operators)
	short_film = ShortFilm.new()
	add_child(short_film)
	short_film.closed.connect(_short_film_button.grab_focus)
	_short_film_button.pressed.connect(short_film.open)
	_short_film_button.disabled = not ShortFilm.available()
	_short_film_button.tooltip_text = "Le trailer du jeu." if ShortFilm.available() else \
			"Vidéo absente : %s" % ShortFilm.video_path()
	configuration = ConfigurationScreen.new()
	add_child(configuration)
	configuration.closed.connect(_configuration_button.grab_focus)
	_configuration_button.pressed.connect(configuration.open)
	_add_version()
	var last: Button = null
	var last_key := Settings.last_level()
	var extras_shown := false
	var start_tab := Tab.MISSION
	for level in LevelCatalog.all_levels():
		if level.get("extra", false) and not extras_shown:
			extras_shown = true
			var heading := Label.new()
			heading.name = "ExtraHeading"
			heading.text = "AUTRES CARTES UFO:AI DU DOSSIER (non adaptées)"
			heading.add_theme_font_size_override(&"font_size", 16)
			heading.set_meta(&"tab", Tab.TEST)
			_levels.add_child(heading)
		var button := _add_level(level, LevelCatalog.key_of(level) == last_key)
		if LevelCatalog.key_of(level) == last_key:
			start_tab = Tab.TEST if LevelCatalog.is_test(level) else Tab.MISSION
			if not button.disabled:
				last = button
	# La dernière carte jouée passe en tête de liste, sélectionnée, dans son
	# onglet.
	if last:
		_levels.move_child(last.get_parent().get_parent(), 0)
	campaign_panel = CampaignPanel.new()
	campaign_panel.name = "CampaignPanel"
	campaign_panel.set_meta(&"tab", Tab.CAMPAIGNS)
	campaign_panel.campaign_opened.connect(open_campaign)
	_levels.add_child(campaign_panel)
	_add_tabs()
	show_tab(start_tab)
	var focus := last if last else _first_play_button()
	if focus:
		focus.grab_focus()


# --- Onglets « Mission », « Test » et « Campagnes » ----------------------------

enum Tab {MISSION, TEST, CAMPAIGNS}
const TAB_NAMES: Array[String] = ["Mission", "Test", "Campagnes"]
## Heures proposées pour une carte d'essai : libellé, heure (vide : celle
## de la carte).
const TRIAL_HOURS: Array = [
	["Heure de la carte", ""],
	["Jour (12:00)", "12:00"],
	["Crépuscule (19:00)", "19:00"],
	["Nuit (01:00)", "01:00"],
]

## Contenu de l'onglet « Campagnes ».
var campaign_panel: CampaignPanel

## Onglet affiché.
var tab: Tab = Tab.MISSION
var _tab_buttons: Array[Button] = []


## Barre d'onglets au-dessus de la liste : les cartes à scénario, les cartes
## d'essai (`LevelCatalog.is_test`), avec leur nombre.
func _add_tabs() -> void:
	var scroll := _levels.get_parent() as ScrollContainer
	var column := scroll.get_parent() as VBoxContainer
	var bar := HBoxContainer.new()
	bar.name = "Tabs"
	bar.add_theme_constant_override(&"separation", 6)
	column.add_child(bar)
	column.move_child(bar, scroll.get_index())
	var group := ButtonGroup.new()
	for index in TAB_NAMES.size():
		var count := 0
		for card in _levels.get_children():
			if card is PanelContainer and card.get_meta(&"tab", Tab.MISSION) == index:
				count += 1
		if index == Tab.CAMPAIGNS:
			count = campaign_panel.campaigns.size() if campaign_panel else 0
		var button := Button.new()
		button.name = TAB_NAMES[index] + "Tab"
		button.text = "%s (%d)" % [TAB_NAMES[index], count]
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(150, 34)
		button.add_theme_font_size_override(&"font_size", 17)
		button.pressed.connect(_on_tab_pressed.bind(index))
		bar.add_child(button)
		_tab_buttons.append(button)
	_fit_list()


func _on_tab_pressed(index: int) -> void:
	show_tab(index as Tab)
	var first := _first_play_button()
	if first:
		first.grab_focus()


## N'affiche que les cartes de l'onglet `which`.
func show_tab(which: Tab) -> void:
	tab = which
	for index in _tab_buttons.size():
		_tab_buttons[index].set_pressed_no_signal(index == which)
	for child in _levels.get_children():
		(child as Control).visible = child.get_meta(&"tab", Tab.MISSION) == which
	(_levels.get_parent() as ScrollContainer).scroll_vertical = 0


## Premier bouton « Jouer » actif de l'onglet affiché, ou null.
func _first_play_button() -> Button:
	for card in _levels.get_children():
		if not (card as Control).visible:
			continue
		var play := card.find_child("Play", true, false) as Button
		if play and not play.disabled:
			return play
	return null


## Scène du hangar derrière le menu (`MenuHangar`).
const HANGAR_SCENE := "res://scenes/ui/menu_hangar.tscn"
## Part gauche de l'écran laissée au menu quand le hangar est montré.
const HANGAR_MENU_SHARE := 0.5

var hangar: MenuHangar
## Montée à bord de l'équipe du hangar en cours (mission lancée).
var _boarding: bool = false
## Mission en cours de lancement.
var _starting_level: Dictionary = {}
## Transmission d'état-major pendant le chargement (`StaffTransmission`).
var transmission: StaffTransmission
var _loaded_scene: PackedScene


## Hangar animé derrière le menu (option `Settings.menu_hangar`) : le menu
## passe à gauche, sur un voile sombre, l'équipe reste visible à droite.
## Juste après le générique, fondu depuis le noir.
func _add_hangar() -> void:
	if Settings.menu_hangar():
		hangar = (load(HANGAR_SCENE) as PackedScene).instantiate() as MenuHangar
		add_child(hangar)
		move_child(hangar, 0)
		$Background.visible = false
		var shade := TextureRect.new()
		shade.name = "Shade"
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.stretch_mode = TextureRect.STRETCH_SCALE
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.42, 0.66])
		gradient.colors = PackedColorArray([Color(0.02, 0.03, 0.03, 0.9), Color(0.02, 0.03, 0.03, 0.78), Color(0.02, 0.03, 0.03, 0.0)])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.width = 256
		texture.height = 4
		shade.texture = texture
		add_child(shade)
		move_child(shade, 2)
		var center := $Center as Control
		center.anchor_right = HANGAR_MENU_SHARE
		center.offset_right = 0.0
	if OpeningCredits.fade_menu_in:
		OpeningCredits.fade_menu_in = false
		var fade := ColorRect.new()
		fade.name = "FadeIn"
		fade.color = Color.BLACK
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(fade)
		var tween := create_tween()
		tween.tween_property(fade, ^"color:a", 0.0, 1.2)
		tween.tween_callback(fade.queue_free)


## Version de build (`BuildInfo`) en bas à droite de l'écran, discrète.
func _add_version() -> void:
	var label := Label.new()
	label.name = "Version"
	label.text = BuildInfo.text()
	label.add_theme_font_size_override(&"font_size", 13)
	label.modulate = Color(1, 1, 1, 0.5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	label.offset_right = -12.0
	label.offset_bottom = -8.0
	add_child(label)


## La liste des cartes occupe la hauteur de la fenêtre (moins le titre et
## les boutons).
func _fit_list() -> void:
	var scroll := _levels.get_parent() as ScrollContainer
	var column := scroll.get_parent() as VBoxContainer
	# Hauteur du reste de la colonne : titre, sous-titre, statut, boutons.
	var others := 0.0
	var shown := 0
	for child in column.get_children():
		var control := child as Control
		if control and control.visible and control != scroll:
			others += control.get_combined_minimum_size().y
			shown += 1
	others += column.get_theme_constant(&"separation") * shown
	scroll.custom_minimum_size.y = maxf(300.0, get_viewport_rect().size.y - others - SCREEN_MARGIN * 2.0)


## Bouton « Jouer » de la carte de clé `key` (tests), ou null.
func play_button(key: String) -> Button:
	for card in _levels.get_children():
		if card.get_meta(&"key", "") == key:
			return card.find_child("Play", true, false) as Button
	return null


func _add_level(level: Dictionary, is_last: bool = false) -> Button:
	var card := PanelContainer.new()
	card.set_meta(&"key", LevelCatalog.key_of(level))
	card.set_meta(&"tab", Tab.TEST if LevelCatalog.is_test(level) else Tab.MISSION)
	# Mission survolée : sa carte au tableau du hangar, l'équipe lève la tête.
	card.mouse_entered.connect(_on_mission_hovered.bind(true, level))
	card.mouse_exited.connect(_on_mission_hovered.bind(false, level))
	_levels.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	card.add_child(row)
	row.add_child(preview_of(level, THUMB_SIZE))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var title := Label.new()
	title.text = level["title"] + ("   — dernière partie" if is_last else "")
	title.add_theme_font_size_override(&"font_size", 22)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override(&"separation", 12)
	texts.add_child(heading)
	heading.add_child(title)
	var badge := record_badge(LevelCatalog.key_of(level))
	if badge:
		heading.add_child(badge)
	# Résumé de trois lignes au plus : le texte complet est dans la
	# préparation de la mission. Pas d'infobulle : en faisant défiler la
	# liste, la fenêtre de l'infobulle faisait écrire à Godot « Attempt to
	# disconnect a nonexistent connection … 'focus_entered' / 'tree_exited' ».
	var description := Label.new()
	description.name = "Description"
	description.text = level["description"]
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.max_lines_visible = CARD_LINES
	description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	description.mouse_filter = Control.MOUSE_FILTER_PASS
	description.modulate = Color(1, 1, 1, 0.75)
	texts.add_child(description)
	var button := Button.new()
	button.name = "Play"
	button.text = "Jouer"
	button.custom_minimum_size = Vector2(110, 0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(button)
	var reason := LevelCatalog.unavailable_reason(level)
	if reason.is_empty():
		button.pressed.connect(open_briefing.bind(level))
	else:
		button.disabled = true
		button.tooltip_text = reason
		var warning := Label.new()
		warning.text = reason
		warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warning.add_theme_color_override(&"font_color", Color(1.0, 0.6, 0.3))
		warning.add_theme_font_size_override(&"font_size", 13)
		texts.add_child(warning)
	return button


## Couleurs des insignes, de « À revoir » à « Fantôme ».
const BADGE_COLORS: Array[Color] = [Color(0.6, 0.6, 0.6), Color(0.8, 0.55, 0.3), Color(0.75, 0.82, 0.9), Color(1.0, 0.82, 0.3)]


## Insigne de la mission `key` réussie (meilleure appréciation et meilleur
## temps, `MissionRecords`), ou null.
static func record_badge(key: String) -> Label:
	var best := MissionRecords.best(key)
	if best.is_empty():
		return null
	var badge := Label.new()
	badge.name = "Record"
	var grade := clampi(int(best["grade"]), 0, MissionReport.GRADE_NAMES.size() - 1)
	badge.text = "★ %s — %s" % [MissionReport.GRADE_NAMES[grade].substr(0, 1) + MissionReport.GRADE_NAMES[grade].substr(1).to_lower(), OperationClock.format_duration(best["time"])]
	badge.tooltip_text = "Meilleure appréciation et meilleur temps (%d réussite%s)" % [best["wins"], "s" if int(best["wins"]) > 1 else ""]
	badge.mouse_filter = Control.MOUSE_FILTER_PASS
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_font_size_override(&"font_size", 15)
	badge.add_theme_color_override(&"font_color", BADGE_COLORS[grade])
	return badge


## Vignette d'aperçu du niveau `level` (vue du dessus enregistrée après une
## première partie), ou cadre d'attente.
static func preview_of(level: Dictionary, size: Vector2) -> Control:
	var texture := LevelPreview.load_texture(LevelCatalog.key_of(level))
	if texture:
		var picture := TextureRect.new()
		picture.name = "Preview"
		picture.texture = texture
		picture.custom_minimum_size = size
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		return picture
	var frame := PanelContainer.new()
	frame.name = "NoPreview"
	frame.custom_minimum_size = size
	var hint := Label.new()
	hint.text = "Aperçu après\nune première partie"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override(&"font_size", 12)
	hint.modulate = Color(1, 1, 1, 0.5)
	frame.add_child(hint)
	return frame


## Ouvre la campagne de l'emplacement `save` : sa carte d'opérations.
func open_campaign(save: CampaignSave) -> void:
	if not _loading.is_empty() or save == null:
		return
	CampaignSession.active = save
	if ResourceLoader.exists(CampaignSession.OPERATIONS_SCENE):
		get_tree().change_scene_to_file(CampaignSession.OPERATIONS_SCENE)
	else:
		_status.text = "Campagne « %s » ouverte (carte d'opérations à venir)." % save.campaign().title


## Ouvre l'écran de personnalisation des opérateurs.
func open_operators() -> void:
	if _loading.is_empty():
		get_tree().change_scene_to_file(OperatorScreen.SCENE)


## Ouvre la préparation de la mission `level` : tenue de chaque opérateur
## (tenues enregistrées) et camouflage conseillé pour la carte.
func open_briefing(level: Dictionary) -> void:
	if not _loading.is_empty():
		return
	if briefing == null:
		_build_briefing()
	_briefing_level = level
	var camo := LevelCatalog.suggested_camo(level)
	var camo_name: String = GearCatalog.CAMOS[camo]["name"]
	(briefing.find_child("BriefingTitle", true, false) as Label).text = "Préparation — %s" % level["title"]
	_briefing_text.text = level["description"]
	_briefing_camo.text = "Camouflage conseillé pour cette carte : %s" % camo_name
	# Date et heure de l'opération, si la mission en a.
	if level.has("date") or level.has("time"):
		var when := "Opération"
		if level.has("date"):
			when += " le %s" % level["date"]
		if level.has("time"):
			when += " à %s" % level["time"]
		_briefing_camo.text = "%s\n%s" % [when, _briefing_camo.text]
	for child in _briefing_preview.get_children():
		child.queue_free()
	_briefing_preview.add_child(preview_of(level, BRIEFING_PREVIEW_SIZE))
	for child in _briefing_objectives.get_children():
		if child.name != "ObjectivesTitle":
			child.queue_free()
	for objective in LevelCatalog.objectives_of(level):
		var line := Label.new()
		line.text = "•  " + String(objective["text"])
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_briefing_objectives.add_child(line)
	_suggest_all.text = "Toute l'équipe en %s" % camo_name
	_trial_hour_row.visible = LevelCatalog.is_test(level)
	if LevelRoot.trial_hour.is_empty():
		_trial_hour.select(0)
	else:
		for index in TRIAL_HOURS.size():
			if TRIAL_HOURS[index][1] == LevelRoot.trial_hour:
				_trial_hour.select(index)
	_refresh_briefing()
	briefing.visible = true
	if hangar:
		hangar.set_attention(true)
		hangar.show_mission(level)
	(briefing.find_child("Launch", true, false) as Button).grab_focus()


## Lance la mission préparée (l'équipe est sauvegardée).
func launch_mission() -> void:
	if _briefing_level.is_empty():
		return
	OperatorRoster.current().save()
	briefing.visible = false
	LevelRoot.trial_hour = TRIAL_HOURS[_trial_hour.selected][1] if _trial_hour_row.visible else ""
	_start(_briefing_level)


func close_briefing() -> void:
	if briefing:
		briefing.visible = false
	if hangar:
		hangar.set_attention(false)


## Mission survolée dans la liste (`on`) : l'équipe du hangar regarde le
## joueur, tant que la préparation n'est pas ouverte.
func _on_mission_hovered(on: bool, level: Dictionary) -> void:
	if hangar and not (briefing and briefing.visible):
		hangar.set_attention(on)
		if on:
			hangar.show_mission(level)


## Donne le camouflage conseillé à l'opérateur `index`, ou à toute l'équipe
## (-1).
func apply_suggested_camo(index: int = -1) -> void:
	var camo := LevelCatalog.suggested_camo(_briefing_level)
	var roster := OperatorRoster.current()
	for i in roster.operators.size():
		if index < 0 or index == i:
			roster.operators[i].set_camo(camo)
	roster.save()
	_refresh_briefing()


func _unhandled_input(event: InputEvent) -> void:
	if briefing and briefing.visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close_briefing()


func _build_briefing() -> void:
	briefing = Control.new()
	briefing.name = "Briefing"
	briefing.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(briefing)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	briefing.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	briefing.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(980, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.1, 0.98)
	style.border_color = Color(0.35, 0.55, 0.75, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override(&"panel", style)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	margin.add_child(column)
	var title := Label.new()
	title.name = "BriefingTitle"
	title.add_theme_font_size_override(&"font_size", 26)
	column.add_child(title)
	# Description complète de la mission, défilante si elle est longue.
	var text_scroll := ScrollContainer.new()
	text_scroll.name = "BriefingTextScroll"
	text_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	text_scroll.custom_minimum_size = Vector2(0, BRIEFING_TEXT_HEIGHT)
	column.add_child(text_scroll)
	_briefing_text = Label.new()
	_briefing_text.name = "BriefingText"
	_briefing_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_briefing_text.modulate = Color(1, 1, 1, 0.8)
	text_scroll.add_child(_briefing_text)
	# Aperçu de la carte et objectifs.
	var overview := HBoxContainer.new()
	overview.add_theme_constant_override(&"separation", 18)
	column.add_child(overview)
	_briefing_preview = CenterContainer.new()
	_briefing_preview.name = "BriefingPreview"
	overview.add_child(_briefing_preview)
	_briefing_objectives = VBoxContainer.new()
	_briefing_objectives.name = "Objectives"
	_briefing_objectives.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_briefing_objectives.add_theme_constant_override(&"separation", 6)
	overview.add_child(_briefing_objectives)
	var objectives_title := Label.new()
	objectives_title.name = "ObjectivesTitle"
	objectives_title.text = "OBJECTIFS"
	objectives_title.add_theme_font_size_override(&"font_size", 16)
	objectives_title.add_theme_color_override(&"font_color", Color(0.55, 0.8, 1.0))
	_briefing_objectives.add_child(objectives_title)
	var camo_row := HBoxContainer.new()
	_briefing_camo = Label.new()
	_briefing_camo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	camo_row.add_child(_briefing_camo)
	_suggest_all = Button.new()
	_suggest_all.name = "SuggestAll"
	_suggest_all.pressed.connect(apply_suggested_camo.bind(-1))
	camo_row.add_child(_suggest_all)
	column.add_child(camo_row)
	_trial_hour_row = HBoxContainer.new()
	_trial_hour_row.name = "TrialHourRow"
	_trial_hour_row.add_theme_constant_override(&"separation", 10)
	var hour_label := Label.new()
	hour_label.text = "Heure de l'essai"
	_trial_hour_row.add_child(hour_label)
	_trial_hour = OptionButton.new()
	_trial_hour.name = "TrialHour"
	_trial_hour.custom_minimum_size = Vector2(240, 0)
	for choice: Array in TRIAL_HOURS:
		_trial_hour.add_item(choice[0])
	_trial_hour_row.add_child(_trial_hour)
	column.add_child(_trial_hour_row)
	_briefing_rows = VBoxContainer.new()
	_briefing_rows.add_theme_constant_override(&"separation", 8)
	column.add_child(_briefing_rows)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override(&"separation", 10)
	var cancel := Button.new()
	cancel.name = "CancelBriefing"
	cancel.text = "Annuler"
	cancel.pressed.connect(close_briefing)
	buttons.add_child(cancel)
	var launch := Button.new()
	launch.name = "Launch"
	launch.text = "Lancer la mission"
	launch.pressed.connect(launch_mission)
	buttons.add_child(launch)
	column.add_child(buttons)


## Une ligne par opérateur : indicatif, tenue et charge, tenues enregistrées,
## camouflage conseillé.
func _refresh_briefing() -> void:
	for child in _briefing_rows.get_children():
		_briefing_rows.remove_child(child)
		child.queue_free()
	var roster := OperatorRoster.current()
	var camo := LevelCatalog.suggested_camo(_briefing_level)
	for i in roster.operators.size():
		var operator := roster.operators[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 10)
		var label := Label.new()
		label.name = "Summary%d" % (i + 1)
		var weight := GearCatalog.load_of(operator)
		label.text = "%d  %s — %s, %s, %.1f kg" % [i + 1, operator.callsign,
				"uni" if operator.camo.is_empty() else GearCatalog.CAMOS[operator.camo]["name"],
				GearCatalog.PRIMARY[operator.primary]["short"], weight]
		if operator.camo != camo:
			label.add_theme_color_override(&"font_color", Color(1.0, 0.75, 0.4))
			label.tooltip_text = "Camouflage différent de celui conseillé."
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var outfits := OptionButton.new()
		outfits.name = "Outfit%d" % (i + 1)
		outfits.custom_minimum_size = Vector2(200, 0)
		outfits.add_item("Tenue actuelle")
		for entry in operator.saved_outfits:
			outfits.add_item(entry["name"])
		outfits.disabled = operator.saved_outfits.is_empty()
		outfits.tooltip_text = "Tenues enregistrées dans l'écran « Opérateurs »."
		# Liste refaite à l'image suivante : la liste déroulante se referme
		# d'abord (la libérer pendant sa fermeture fait débrancher deux fois
		# ses signaux de la fenêtre).
		outfits.item_selected.connect(func(item: int) -> void:
			if item > 0:
				operator.wear_outfit(operator.saved_outfits[item - 1]["outfit"])
				roster.save()
				_refresh_briefing.call_deferred())
		row.add_child(outfits)
		var edit := Button.new()
		edit.name = "Edit%d" % (i + 1)
		edit.text = "Modifier la tenue…"
		edit.tooltip_text = "Tenue, accessoires, armement et équipement de %s." % operator.callsign
		edit.pressed.connect(open_operator_editor.bind(i))
		row.add_child(edit)
		var suggest := Button.new()
		suggest.name = "Camo%d" % (i + 1)
		suggest.text = "Camouflage conseillé"
		suggest.disabled = operator.camo == camo
		suggest.pressed.connect(apply_suggested_camo.bind(i))
		row.add_child(suggest)
		_briefing_rows.add_child(row)


## Ouvre l'écran « Opérateurs » par-dessus la préparation, sur l'opérateur
## `index` ; à sa fermeture, la préparation reflète les changements.
func open_operator_editor(index: int) -> void:
	if operator_editor:
		return
	operator_editor = (load(OperatorScreen.SCENE) as PackedScene).instantiate() as OperatorScreen
	operator_editor.embedded = true
	operator_editor.start_index = index
	operator_editor.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(operator_editor)
	operator_editor.closed.connect(func() -> void:
		operator_editor = null
		_refresh_briefing()
		(briefing.find_child("Launch", true, false) as Button).grab_focus())


func _start(level: Dictionary) -> void:
	if not _loading.is_empty():
		return
	_loading = level["scene"]
	if level.get("extra", false):
		UfoMapLevel.requested_map = level["map"]
	Settings.set_last_level(LevelCatalog.key_of(level))
	Sfx.play_ui(&"order")
	_status.text = "Chargement de « %s »…" % level["title"]
	for button in _levels.find_children("*", "Button", true, false):
		(button as Button).disabled = true
	_starting_level = level
	ResourceLoader.load_threaded_request(_loading)
	# L'équipe du hangar monte d'abord à bord (le chargement avance) ; la
	# transmission suit.
	if hangar:
		_boarding = true
		hangar.set_attention(false)
		hangar.boarded.connect(_after_boarding, CONNECT_ONE_SHOT)
		hangar.board()
	else:
		_after_boarding()


## Équipe à bord (ou pas de hangar) : transmission d'état-major, ou
## entrée dans la mission si elle est chargée.
func _after_boarding() -> void:
	_boarding = false
	if StaffTransmission.enabled and Settings.staff_transmission():
		transmission = StaffTransmission.new()
		add_child(transmission)
		transmission.setup(_starting_level)
		transmission.done.connect(_enter_mission)
		if _loaded_scene:
			transmission.set_loaded()
	elif _loaded_scene:
		_enter_mission()


## Mission chargée (et transmission finie) : on y entre.
func _enter_mission() -> void:
	if _loaded_scene:
		get_tree().change_scene_to_packed(_loaded_scene)


func _process(_delta: float) -> void:
	if _loading.is_empty():
		return
	var progress := []
	match ResourceLoader.load_threaded_get_status(_loading, progress):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_status.text = "Chargement… %d %%" % int(progress[0] * 100.0)
			if transmission:
				transmission.set_progress(progress[0])
		ResourceLoader.THREAD_LOAD_LOADED:
			_loaded_scene = ResourceLoader.load_threaded_get(_loading) as PackedScene
			_loading = ""
			# Transmission en cours : on entre dans la mission à sa fin ;
			# équipe du hangar en train de monter à bord : à la fin de la
			# montée (`_after_boarding`).
			if transmission:
				transmission.set_loaded()
			elif not _boarding:
				_enter_mission()
		_:
			_status.text = "Échec du chargement de %s" % _loading
			_loading = ""
			if transmission:
				transmission.queue_free()
				transmission = null
			for button in _levels.find_children("*", "Button", true, false):
				(button as Button).disabled = not (button as Button).tooltip_text.is_empty()

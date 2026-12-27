class_name OperationsMap
extends Control
## Carte d'opérations de la campagne en cours (`CampaignSession.active`) :
## les missions en points reliés, une colonne par chapitre, colorées selon
## leur état ; le briefing de la mission choisie ; l'équipe (remplaçants des
## morts) et le mémorial.

## Le joueur lance `mission` (confirmations faites, équipe complète).
signal launch_requested(mission: CampaignMission)

const BUTTON_SIZE := Vector2(176, 50)
const STATUS_TEXT := {
	CampaignInfo.Status.LOCKED: "Verrouillée",
	CampaignInfo.Status.AVAILABLE: "Jouable",
	CampaignInfo.Status.CLOSED: "Fermée",
	CampaignInfo.Status.SUCCEEDED: "Réussie",
	CampaignInfo.Status.FAILED: "Ratée",
}
const STATUS_COLOR := {
	CampaignInfo.Status.LOCKED: Color(0.45, 0.45, 0.45),
	CampaignInfo.Status.AVAILABLE: Color(1.0, 0.82, 0.3),
	CampaignInfo.Status.CLOSED: Color(0.35, 0.3, 0.3),
	CampaignInfo.Status.SUCCEEDED: Color(0.45, 0.85, 0.45),
	CampaignInfo.Status.FAILED: Color(0.9, 0.4, 0.35),
}

var save: CampaignSave
var campaign: CampaignInfo
var team: CampaignRoster
## Mission affichée dans le briefing.
var selected: CampaignMission
## Boutons des missions, par identifiant.
var mission_buttons: Dictionary = {}
## Confirmation (choix exclusif, retour au menu).
var confirm: ConfirmDialog

var _graph: Control
var _title: Label
var _status: Label
var _brief_title: Label
var _brief_state: Label
var _brief_text: Label
var _launch: Button
var _team_box: VBoxContainer
var _memorial: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	save = CampaignSession.active
	campaign = save.campaign() if save else null
	team = CampaignRoster.from_dict(save.roster) if save else CampaignRoster.new()
	confirm = ConfirmDialog.new("Campagne", "", "OK")
	add_child(confirm)
	launch_requested.connect(_start_mission)
	_build()
	if campaign == null:
		_status.text = "Aucune campagne en cours."
		return
	_build_graph()
	refresh()
	var open := campaign.available(save.facts)
	select(open[0] if not open.is_empty() else campaign.missions[0])
	if not outcome().is_empty():
		show_ending()


# --- Construction ---------------------------------------------------------------

func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.07, 0.06)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override(&"separation", 20)
	margin.add_child(columns)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	_title = Label.new()
	_title.add_theme_font_size_override(&"font_size", 28)
	left.add_child(_title)
	_status = Label.new()
	_status.modulate = Color(1, 1, 1, 0.8)
	left.add_child(_status)
	_graph = Control.new()
	_graph.name = "Graph"
	_graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_graph.draw.connect(_draw_links)
	_graph.resized.connect(_place_buttons)
	left.add_child(_graph)
	var back := Button.new()
	back.name = "Back"
	back.text = "Retour au menu"
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(back_to_menu)
	left.add_child(back)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(400, 0)
	right.add_theme_constant_override(&"separation", 8)
	columns.add_child(right)
	_brief_title = Label.new()
	_brief_title.add_theme_font_size_override(&"font_size", 22)
	right.add_child(_brief_title)
	_brief_state = Label.new()
	right.add_child(_brief_state)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 170)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_brief_text = Label.new()
	_brief_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_brief_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_brief_text.modulate = Color(1, 1, 1, 0.85)
	scroll.add_child(_brief_text)
	_launch = Button.new()
	_launch.name = "Launch"
	_launch.text = "Lancer la mission"
	_launch.custom_minimum_size = Vector2(0, 38)
	_launch.pressed.connect(ask_launch)
	right.add_child(_launch)
	var team_title := Label.new()
	team_title.text = "ÉQUIPE"
	team_title.add_theme_font_size_override(&"font_size", 16)
	right.add_child(team_title)
	_team_box = VBoxContainer.new()
	_team_box.name = "Team"
	right.add_child(_team_box)
	_memorial = Label.new()
	_memorial.name = "Memorial"
	_memorial.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_memorial.modulate = Color(1, 1, 1, 0.7)
	right.add_child(_memorial)


func _build_graph() -> void:
	for entry in campaign.missions:
		if entry == null:
			continue
		var button := Button.new()
		button.name = String(entry.id)
		button.custom_minimum_size = BUTTON_SIZE
		button.size = BUTTON_SIZE
		button.clip_text = true
		button.pressed.connect(select.bind(entry))
		_graph.add_child(button)
		mission_buttons[entry.id] = button
	for chapter in range(1, _chapters() + 1):
		var label := Label.new()
		label.name = "Chapter%d" % chapter
		label.text = "Chapitre %d" % chapter
		label.modulate = Color(1, 1, 1, 0.6)
		_graph.add_child(label)


func _chapters() -> int:
	var count := 1
	for entry in campaign.missions:
		if entry:
			count = maxi(count, entry.chapter)
	return count


## Une colonne par chapitre, missions réparties en hauteur.
func _place_buttons() -> void:
	if campaign == null:
		return
	var chapters := _chapters()
	var column := _graph.size.x / chapters
	for chapter in range(1, chapters + 1):
		var in_column: Array[CampaignMission] = []
		for entry in campaign.missions:
			if entry and entry.chapter == chapter:
				in_column.append(entry)
		var label := _graph.get_node("Chapter%d" % chapter) as Label
		label.position = Vector2(column * (chapter - 0.5) - 40.0, 4.0)
		var step := (_graph.size.y - 40.0) / maxf(in_column.size(), 1)
		for i in in_column.size():
			var button := mission_buttons[in_column[i].id] as Button
			button.size = Vector2(minf(BUTTON_SIZE.x, column - 12.0), BUTTON_SIZE.y)
			button.position = Vector2(column * (chapter - 0.5) - button.size.x * 0.5, 34.0 + step * (i + 0.5) - BUTTON_SIZE.y * 0.5)
	_graph.queue_redraw()


## Missions dont un fait débloque `entry` (liens du graphe).
func sources_of(entry: CampaignMission) -> Array[CampaignMission]:
	var result: Array[CampaignMission] = []
	for fact in entry.requires_all + entry.requires_any:
		for source in producers_of(fact):
			if not result.has(source[0]):
				result.append(source[0])
	return result


## Missions qui produisent le fait `fact` : [[mission, "success"|"failure"|"played"|"both"]].
func producers_of(fact: StringName) -> Array:
	var result := []
	for entry in campaign.missions:
		if entry == null:
			continue
		if fact == entry.success_fact():
			result.append([entry, "success"])
		elif fact == entry.failure_fact():
			result.append([entry, "failure"])
		elif fact == entry.played_fact():
			result.append([entry, "played"])
		else:
			var on_win := entry.on_success.has(fact)
			var on_loss := entry.on_failure.has(fact)
			if on_win or on_loss:
				result.append([entry, "both" if on_win and on_loss else ("success" if on_win else "failure")])
	return result


func _draw_links() -> void:
	if campaign == null:
		return
	for entry in campaign.missions:
		if entry == null or not mission_buttons.has(entry.id):
			continue
		if campaign.status_of(entry, save.facts) == CampaignInfo.Status.CLOSED:
			continue
		var to := mission_buttons[entry.id] as Button
		for source in sources_of(entry):
			if campaign.status_of(source, save.facts) == CampaignInfo.Status.CLOSED:
				continue
			var from := mission_buttons[source.id] as Button
			var color := Color(1, 1, 1, 0.18)
			if entry.requires_all.has(source.failure_fact()) or entry.requires_any.has(source.failure_fact()):
				color = Color(0.9, 0.4, 0.35, 0.45)
			if source.chapter == entry.chapter:
				# Même colonne (branche d'échec) : du bas de l'une au haut de l'autre.
				_graph.draw_line(from.position + Vector2(from.size.x * 0.5, from.size.y), to.position + Vector2(to.size.x * 0.5, 0), color, 2.0, true)
			else:
				_graph.draw_line(from.position + Vector2(from.size.x, from.size.y * 0.5), to.position + Vector2(0, to.size.y * 0.5), color, 2.0, true)


# --- État -----------------------------------------------------------------------

## Met à jour les boutons, l'en-tête, l'équipe et le mémorial.
func refresh() -> void:
	_title.text = campaign.title
	if campaign.is_won(save.facts):
		_status.text = "Campagne gagnée."
	elif team.is_exhausted():
		_status.text = "Campagne perdue : plus assez d'opérateurs en vie."
	elif campaign.is_stuck(save.facts):
		_status.text = "Campagne perdue : plus aucune mission possible."
	else:
		_status.text = "Chapitre %d — choisissez la prochaine mission." % save.chapter()
	for entry in campaign.missions:
		if entry == null:
			continue
		var status := campaign.status_of(entry, save.facts)
		var button := mission_buttons[entry.id] as Button
		button.text = "%s%s\n%s" % [entry.title(), " (fac.)" if entry.optional else "", STATUS_TEXT[status]]
		button.add_theme_color_override(&"font_color", STATUS_COLOR[status])
		button.add_theme_color_override(&"font_hover_color", STATUS_COLOR[status].lightened(0.3))
		button.tooltip_text = condition_text(entry) if status == CampaignInfo.Status.LOCKED else ""
	_refresh_team()
	_place_buttons()


## Ce qu'il faut pour débloquer `entry` (« Réussir « La Tour » et … »).
func condition_text(entry: CampaignMission) -> String:
	var parts: Array[String] = []
	for fact in entry.requires_all:
		parts.append(_fact_text(fact))
	var any: Array[String] = []
	for fact in entry.requires_any:
		any.append(_fact_text(fact))
	if not any.is_empty():
		parts.append(" ou ".join(any))
	return "Pour la débloquer : %s." % " ; ".join(parts) if not parts.is_empty() else ""


func _fact_text(fact: StringName) -> String:
	var options: Array[String] = []
	for source: Array in producers_of(fact):
		var verb: String = {"success": "réussir", "failure": "échouer à", "played": "jouer", "both": "terminer"}[source[1]]
		options.append("%s « %s »" % [verb, (source[0] as CampaignMission).title()])
	return " ou ".join(options) if not options.is_empty() else String(fact)


## Missions que lancer `entry` fermerait (choix exclusif encore ouvert).
func closed_by(entry: CampaignMission) -> Array[CampaignMission]:
	var result: Array[CampaignMission] = []
	for other in campaign.missions:
		if other and other != entry and other.excludes.has(entry.played_fact()) \
				and campaign.status_of(other, save.facts) == CampaignInfo.Status.AVAILABLE:
			result.append(other)
	return result


## Affiche le briefing de `entry`.
func select(entry: CampaignMission) -> void:
	selected = entry
	var status := campaign.status_of(entry, save.facts)
	_brief_title.text = entry.title()
	_brief_state.text = "Chapitre %d — %s%s" % [entry.chapter, STATUS_TEXT[status], " — facultative" if entry.optional else ""]
	_brief_state.add_theme_color_override(&"font_color", STATUS_COLOR[status])
	var text := entry.briefing
	var info_path := MissionInfo.path_for(entry.scene)
	if ResourceLoader.exists(info_path):
		var info := load(info_path) as MissionInfo
		if info:
			text = (text + "\n\n" if not text.is_empty() else "") + info.description
	match status:
		CampaignInfo.Status.SUCCEEDED:
			if not entry.success_text.is_empty():
				text = entry.success_text + "\n\n" + text
		CampaignInfo.Status.FAILED:
			if not entry.failure_text.is_empty():
				text = entry.failure_text + "\n\n" + text
		CampaignInfo.Status.LOCKED:
			text = condition_text(entry) + "\n\n" + text
	if status == CampaignInfo.Status.AVAILABLE or status == CampaignInfo.Status.LOCKED:
		var watch := CampaignInfo.vigilance_for(entry, save.facts)
		if absf(watch - 1.0) > 0.001:
			text = "%s (vigilance des sentinelles : %d %%).\n\n%s" % ["Ennemi sur ses gardes" if watch > 1.0 else "Ennemi désorganisé", roundi(watch * 100.0), text]
	var closing := closed_by(entry)
	if status == CampaignInfo.Status.AVAILABLE and not closing.is_empty():
		var names: Array[String] = []
		for other in closing:
			names.append("« %s »" % other.title())
		text = "Choix exclusif : lancer cette mission ferme définitivement %s.\n\n%s" % [", ".join(names), text]
	_brief_text.text = text
	_refresh_launch()


func _refresh_launch() -> void:
	var playable := selected != null and campaign.status_of(selected, save.facts) == CampaignInfo.Status.AVAILABLE and outcome().is_empty()
	_launch.disabled = not playable or not team.can_deploy()
	_launch.tooltip_text = "" if team.can_deploy() else "Choisissez un remplaçant pour chaque place vide (il faut au moins %d opérateurs)." % CampaignRoster.TEAM_SIZE


func _refresh_team() -> void:
	for child in _team_box.get_children():
		_team_box.remove_child(child)
		child.queue_free()
	for place in team.team.size():
		var row := HBoxContainer.new()
		row.name = "Place%d" % place
		_team_box.add_child(row)
		var slot_name := Label.new()
		slot_name.text = "Place %d" % (place + 1)
		slot_name.custom_minimum_size = Vector2(70, 0)
		slot_name.modulate = Color(1, 1, 1, 0.6)
		row.add_child(slot_name)
		var member := team.team[place]
		if member >= 0:
			var who := Label.new()
			var profile := team.profile(member)
			who.text = "%s — %s%s" % [profile.callsign, profile.name, "  (blessé)" if profile.wound > 0.0 else ""]
			row.add_child(who)
		elif team.reserve().is_empty():
			var empty := Label.new()
			empty.name = "Vacant"
			empty.text = "— vide : personne en réserve, l'équipe part sans lui —"
			empty.modulate = Color(1, 1, 1, 0.6)
			row.add_child(empty)
		else:
			var pick := OptionButton.new()
			pick.name = "Replacement"
			pick.add_item("— choisir un remplaçant —", -1)
			for free in team.reserve():
				var profile := team.profile(free)
				pick.add_item("%s — %s" % [profile.callsign, profile.name], free)
			# Différé : la liste déroulante se referme avant que la rangée
			# ne soit refaite (sinon Godot débranche deux fois ses signaux).
			pick.item_selected.connect(func(index: int) -> void:
				replace.call_deferred(place, pick.get_item_id(index)))
			row.add_child(pick)
	if team.can_add_place():
		# Place de plus (jusqu'à sept) pour un membre de la réserve.
		var row := HBoxContainer.new()
		row.name = "NewPlace"
		_team_box.add_child(row)
		var slot_name := Label.new()
		slot_name.text = "Place %d" % (team.team.size() + 1)
		slot_name.custom_minimum_size = Vector2(70, 0)
		slot_name.modulate = Color(1, 1, 1, 0.6)
		row.add_child(slot_name)
		var pick := OptionButton.new()
		pick.name = "AddMember"
		pick.add_item("— ajouter un opérateur de la réserve (%d au plus) —" % CampaignRoster.MAX_PLACES, -1)
		for free in team.reserve():
			var profile := team.profile(free)
			pick.add_item("%s — %s" % [profile.callsign, profile.name], free)
		pick.item_selected.connect(func(index: int) -> void:
			add_member.call_deferred(pick.get_item_id(index)))
		row.add_child(pick)
	var reserve: Array[String] = []
	for free in team.reserve():
		reserve.append(team.profile(free).callsign)
	var lines: Array[String] = ["Réserve : %s" % (", ".join(reserve) if not reserve.is_empty() else "personne")]
	for member in team.dead():
		var profile := team.profile(member)
		lines.append("✝ %s (%s) — tombé pendant « %s », le %s" % [profile.callsign, profile.name, team.members[member]["died_in"], team.members[member]["died_on"]])
	_memorial.text = "\n".join(lines)
	_refresh_launch()


## Met le membre `member` à la place vide `place` et enregistre.
func replace(place: int, member: int) -> void:
	if member < 0 or not team.assign(place, member):
		return
	save.roster = team.to_dict()
	save.save()
	_refresh_team()


## Ouvre une place de plus pour le membre `member` de la réserve et
## enregistre.
func add_member(member: int) -> void:
	if member < 0 or not team.add_place(member):
		return
	save.roster = team.to_dict()
	save.save()
	_refresh_team()


# --- Fin de campagne ------------------------------------------------------------

## Panneau de conclusion, ou null.
var ending: Control


## « won », « lost », ou vide tant que la campagne continue.
func outcome() -> String:
	if campaign == null:
		return ""
	if campaign.is_won(save.facts):
		return "won"
	if team.is_exhausted() or campaign.is_stuck(save.facts):
		return "lost"
	return ""


## Bilan : [missions jouées, réussies, morts, temps de jeu « H:MM:SS »].
func tally() -> Array:
	var played := 0
	var won := 0
	for entry in campaign.missions:
		if entry and save.facts.has(entry.played_fact()):
			played += 1
			won += 1 if save.facts.has(entry.success_fact()) else 0
	var seconds := int(save.play_time)
	return [played, won, team.dead().size(), "%d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60]]


## Conclusion de la campagne : victoire ou défaite, dernier texte de
## liaison, bilan et mémorial ; on peut encore revoir la carte.
func show_ending() -> void:
	if ending:
		ending.visible = true
		return
	var won := outcome() == "won"
	ending = Control.new()
	ending.name = "Ending"
	ending.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ending)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.8)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	ending.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ending.add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(640, 0)
	column.add_theme_constant_override(&"separation", 12)
	center.add_child(column)
	var title := Label.new()
	title.name = "EndingTitle"
	title.text = ("CAMPAGNE GAGNÉE" if won else "CAMPAGNE PERDUE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 40)
	title.add_theme_color_override(&"font_color", Color(0.45, 0.85, 0.45) if won else Color(0.9, 0.4, 0.35))
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = campaign.title
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override(&"font_size", 22)
	column.add_child(subtitle)
	var text := Label.new()
	text.name = "EndingText"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.text = _ending_text(won)
	column.add_child(text)
	var numbers := tally()
	var summary := Label.new()
	summary.name = "Tally"
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.modulate = Color(1, 1, 1, 0.85)
	summary.text = "%d missions jouées, %d réussies — %d opérateur%s tombé%s — %s en mission" % [numbers[0], numbers[1], numbers[2], "s" if numbers[2] > 1 else "", "s" if numbers[2] > 1 else "", numbers[3]]
	column.add_child(summary)
	var fallen: Array[String] = []
	for member in team.dead():
		fallen.append("✝ %s (%s) — « %s »" % [team.profile(member).callsign, team.profile(member).name, team.members[member]["died_in"]])
	if not fallen.is_empty():
		var memorial := Label.new()
		memorial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		memorial.modulate = Color(1, 1, 1, 0.7)
		memorial.text = "En mémoire de :\n" + "\n".join(fallen)
		column.add_child(memorial)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 12)
	column.add_child(buttons)
	var review := Button.new()
	review.name = "Review"
	review.text = "Revoir la carte"
	review.pressed.connect(func() -> void: ending.visible = false)
	buttons.add_child(review)
	var menu := Button.new()
	menu.name = "EndingMenu"
	menu.text = "Retour au menu"
	menu.pressed.connect(back_to_menu)
	buttons.add_child(menu)
	menu.grab_focus()


func _ending_text(won: bool) -> String:
	if won:
		for entry in campaign.missions:
			if entry and entry.final and save.facts.has(entry.success_fact()) and not entry.success_text.is_empty():
				return entry.success_text
		return "Tous les objectifs de la campagne sont atteints."
	for entry in campaign.missions:
		if entry and entry.final and save.facts.has(entry.played_fact()) and not save.facts.has(entry.success_fact()) and not entry.failure_text.is_empty():
			return entry.failure_text
	if team.is_exhausted():
		return "Il ne reste plus assez d'opérateurs pour partir en mission. L'unité est dissoute."
	return "Plus aucune mission n'est possible : l'ennemi a pris l'avantage."


# --- Actions --------------------------------------------------------------------

## Lance la mission choisie, après confirmation d'un choix exclusif.
func ask_launch() -> void:
	if selected == null or _launch.disabled:
		return
	var closing := closed_by(selected)
	if closing.is_empty():
		launch_requested.emit(selected)
		return
	var names: Array[String] = []
	for other in closing:
		names.append("« %s »" % other.title())
	confirm.dialog_text = "Lancer « %s » ?\n%s sera fermée définitivement." % [selected.title(), ", ".join(names)]
	confirm.ok_button_text = "Lancer"
	confirm.action = func() -> void: launch_requested.emit(selected)
	confirm.ask()


## Lance la mission avec l'équipe de campagne (`CampaignSession`).
func _start_mission(entry: CampaignMission) -> void:
	_status.text = "Chargement de « %s »…" % entry.title()
	_launch.disabled = true
	var error := CampaignSession.start_mission(get_tree(), entry)
	if error != OK:
		_status.text = "Lancement impossible (%s)." % error_string(error)
		_refresh_launch()


func back_to_menu() -> void:
	CampaignSession.close()
	get_tree().change_scene_to_file(LevelCatalog.MENU_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back_to_menu()

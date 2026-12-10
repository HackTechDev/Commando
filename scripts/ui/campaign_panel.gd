class_name CampaignPanel
extends VBoxContainer
## Contenu de l'onglet « Campagnes » du choix de carte (`MainMenu`) : les
## campagnes disponibles (`CampaignInfo.all`), puis les emplacements de
## sauvegarde (`CampaignSave`) avec « Continuer », « Nouvelle campagne » et
## « Effacer ».

## Le joueur reprend (ou vient de commencer) la campagne de `save`.
signal campaign_opened(save: CampaignSave)

const CARD_LINES := 3

## Campagnes listées, campagne choisie pour « Nouvelle campagne ».
var campaigns: Array[CampaignInfo] = []
var chosen: CampaignInfo
## Confirmation avant d'écraser ou d'effacer un emplacement.
var confirm: ConfirmDialog

var _slots: VBoxContainer
var _choice_group := ButtonGroup.new()


func _ready() -> void:
	add_theme_constant_override(&"separation", 8)
	campaigns = CampaignInfo.all()
	chosen = campaigns[0] if not campaigns.is_empty() else null
	confirm = ConfirmDialog.new("Campagne", "", "OK")
	add_child(confirm)
	add_child(_heading("CAMPAGNES"))
	if campaigns.is_empty():
		add_child(_dim("Aucune campagne dans « %s »." % CampaignInfo.DIR))
	for campaign in campaigns:
		add_child(_campaign_card(campaign))
	add_child(_heading("EMPLACEMENTS DE SAUVEGARDE"))
	_slots = VBoxContainer.new()
	_slots.name = "Slots"
	_slots.add_theme_constant_override(&"separation", 8)
	add_child(_slots)
	refresh()


## Reconstruit les cartes des emplacements.
func refresh() -> void:
	for child in _slots.get_children():
		_slots.remove_child(child)
		child.queue_free()
	for which in range(1, CampaignSave.SLOTS + 1):
		_slots.add_child(_slot_card(which, CampaignSave.read(which)))


func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", 16)
	label.modulate = Color(1, 1, 1, 0.8)
	return label


func _dim(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.modulate = Color(1, 1, 1, 0.75)
	return label


func _campaign_card(campaign: CampaignInfo) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Campaign_" + campaign.resource_path.get_file().get_basename()
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	card.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var title := Label.new()
	title.text = campaign.title
	title.add_theme_font_size_override(&"font_size", 22)
	texts.add_child(title)
	var description := _dim(campaign.description)
	description.max_lines_visible = CARD_LINES
	description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	description.tooltip_text = campaign.description
	description.mouse_filter = Control.MOUSE_FILTER_PASS
	texts.add_child(description)
	texts.add_child(_dim(summary_of(campaign)))
	var pick := Button.new()
	pick.name = "Choose"
	pick.toggle_mode = true
	pick.button_group = _choice_group
	pick.button_pressed = campaign == chosen
	pick.text = "Choisie" if campaign == chosen else "Choisir"
	pick.custom_minimum_size = Vector2(110, 0)
	pick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pick.toggled.connect(func(on: bool) -> void:
		pick.text = "Choisie" if on else "Choisir"
		if on:
			chosen = campaign)
	row.add_child(pick)
	return card


## « 16 missions, 5 chapitres (2 facultatives) ».
static func summary_of(campaign: CampaignInfo) -> String:
	var chapters := 0
	var optional := 0
	for entry in campaign.missions:
		if entry:
			chapters = maxi(chapters, entry.chapter)
			optional += 1 if entry.optional else 0
	var text := "%d missions, %d chapitres" % [campaign.missions.size(), chapters]
	if optional > 0:
		text += " (%d facultative%s)" % [optional, "s" if optional > 1 else ""]
	return text


## État d'un emplacement occupé, sur une ligne.
static func describe(save: CampaignSave) -> String:
	var campaign := save.campaign()
	if campaign == null:
		return "Campagne introuvable (%s)" % save.campaign_path
	var team := CampaignRoster.from_dict(save.roster)
	var parts: Array[String] = [campaign.title]
	if campaign.is_won(save.facts):
		parts.append("campagne gagnée")
	elif team.is_exhausted() or campaign.is_stuck(save.facts):
		parts.append("campagne perdue")
	else:
		parts.append("chapitre %d" % save.chapter())
	var lost := team.dead().size()
	parts.append("%d en vie%s" % [team.alive().size(), (", %d mort%s" % [lost, "s" if lost > 1 else ""]) if lost > 0 else ""])
	parts.append(save.updated.replace("T", " ").left(16))
	return " — ".join(parts)


func _slot_card(which: int, save: CampaignSave) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Slot%d" % which
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	card.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var title := Label.new()
	title.text = "Emplacement %d" % which
	title.add_theme_font_size_override(&"font_size", 20)
	texts.add_child(title)
	texts.add_child(_dim(describe(save) if save else "Vide"))
	if save and save.campaign():
		var resume := _button("Play", "Continuer", row)
		resume.pressed.connect(func() -> void: campaign_opened.emit(save))
	var fresh := _button("New" if save else "Play", "Nouvelle campagne", row)
	fresh.disabled = chosen == null
	fresh.pressed.connect(_ask_new.bind(which, save != null))
	if save:
		var erase := _button("Erase", "Effacer", row)
		erase.pressed.connect(_ask.bind("Effacer l'emplacement %d ?\nLa campagne et son effectif seront perdus." % which, "Effacer", erase_slot.bind(which)))
	return card


func _button(button_name: String, text: String, row: HBoxContainer) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(button)
	return button


func _ask(text: String, ok_text: String, action: Callable) -> void:
	confirm.dialog_text = text
	confirm.ok_button_text = ok_text
	confirm.action = action
	confirm.ask()


func _ask_new(which: int, occupied: bool) -> void:
	if occupied:
		_ask("Commencer « %s » dans l'emplacement %d ?\nLa campagne qui s'y trouve sera perdue." % [chosen.title, which], "Commencer", start_campaign.bind(which))
	else:
		start_campaign(which)


## Nouvelle campagne (`chosen`) dans l'emplacement `which` : effectif de
## départ copié des opérateurs du joueur, puis ouverture.
func start_campaign(which: int) -> CampaignSave:
	if chosen == null:
		return null
	var save := CampaignSave.create(which, chosen)
	save.roster = CampaignRoster.start(OperatorRoster.current(), chosen.recruits, randi()).to_dict()
	save.save()
	refresh()
	campaign_opened.emit(save)
	return save


func erase_slot(which: int) -> void:
	CampaignSave.erase(which)
	refresh()

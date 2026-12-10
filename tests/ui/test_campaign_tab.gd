extends GutTest
## Onglet « Campagnes » du choix de carte (`CampaignPanel`) : campagnes
## listées, emplacements, nouvelle campagne, effacement.

const SETTINGS := "user://test_settings.cfg"
const SAVE_DIR := "user://test_campaign_tab"

var _menu: MainMenu


func before_each() -> void:
	Settings.use_file(SETTINGS)
	OperatorRoster.save_path = "user://test_campaign_operators.json"
	OperatorRoster._current = null
	CampaignSave.dir = SAVE_DIR
	for which in range(1, CampaignSave.SLOTS + 1):
		CampaignSave.erase(which)
	CampaignSession.close()


func after_each() -> void:
	if is_instance_valid(_menu):
		_menu.free()
	for which in range(1, CampaignSave.SLOTS + 1):
		CampaignSave.erase(which)
	CampaignSave.dir = CampaignSave.DEFAULT_DIR
	CampaignSession.close()
	OperatorRoster.save_path = OperatorRoster.DEFAULT_PATH
	OperatorRoster._current = null
	Settings.use_file(Settings.PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))


func _open_menu() -> MainMenu:
	_menu = (load(LevelCatalog.MENU_SCENE) as PackedScene).instantiate() as MainMenu
	add_child(_menu)
	return _menu


func test_first_campaign_is_valid() -> void:
	var campaigns := CampaignInfo.all()
	assert_gt(campaigns.size(), 0)
	var sirocco := campaigns[0]
	assert_eq(sirocco.title, "Opération Sirocco")
	assert_eq(sirocco.problems(), [] as Array[String])
	var first: Array[StringName] = []
	for entry in sirocco.available([]):
		first.append(entry.id)
	assert_eq(first, [&"tower", &"rainy"] as Array[StringName], "deux missions au début, dans l'ordre voulu")


func test_tab_lists_campaigns_and_empty_slots() -> void:
	var menu := _open_menu()
	menu.show_tab(MainMenu.Tab.CAMPAIGNS)
	var panel := menu.campaign_panel
	assert_true(panel.is_visible_in_tree())
	assert_eq(panel.campaigns.size(), CampaignInfo.all().size())
	var slots := panel.find_child("Slots", true, false)
	assert_eq(slots.get_child_count(), CampaignSave.SLOTS)
	assert_null(slots.get_child(0).find_child("Erase", true, false), "pas d'effacement d'un emplacement vide")
	var tab_button := menu.find_child("CampagnesTab", true, false) as Button
	assert_eq(tab_button.text, "Campagnes (%d)" % panel.campaigns.size())


func test_new_campaign_creates_the_slot_and_its_roster() -> void:
	var menu := _open_menu()
	var save := menu.campaign_panel.start_campaign(2)
	assert_not_null(save)
	assert_true(CampaignSave.exists(2))
	var back := CampaignSave.read(2)
	assert_eq(back.campaign_path, menu.campaign_panel.chosen.resource_path)
	var team := CampaignRoster.from_dict(back.roster)
	assert_eq(team.members.size(), 3 + menu.campaign_panel.chosen.recruits, "équipe et recrues")
	assert_eq(CampaignSession.active, save, "campagne ouverte")
	var card := menu.campaign_panel.find_child("Slot2", true, false)
	assert_not_null(card.find_child("Erase", true, false))
	assert_string_contains((card.get_child(0).get_child(0).get_child(1) as Label).text, "Opération Sirocco")


func test_erase_empties_the_slot() -> void:
	var menu := _open_menu()
	menu.campaign_panel.start_campaign(1)
	menu.campaign_panel.erase_slot(1)
	assert_false(CampaignSave.exists(1))

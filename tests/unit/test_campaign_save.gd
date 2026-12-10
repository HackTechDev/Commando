extends GutTest
## Emplacements de sauvegarde de campagne (`CampaignSave`) : écriture,
## relecture, mission enregistrée au lancement, effacement.

const TEST_DIR := "user://test_campaign"


func before_each() -> void:
	CampaignSave.dir = TEST_DIR
	for which in range(1, CampaignSave.SLOTS + 1):
		CampaignSave.erase(which)


func after_all() -> void:
	for which in range(1, CampaignSave.SLOTS + 1):
		CampaignSave.erase(which)
	CampaignSave.dir = CampaignSave.DEFAULT_DIR


func _campaign() -> CampaignInfo:
	var campaign := CampaignInfo.new()
	var first := CampaignMission.new()
	first.id = &"first"
	first.scene = "res://scenes/levels/tower/tower.tscn"
	first.on_success = [&"bonus:intel"]
	var second := CampaignMission.new()
	second.id = &"second"
	second.scene = "res://scenes/levels/rainy_district/rainy_district.tscn"
	second.chapter = 2
	second.requires_all = [&"first:success"]
	second.final = true
	campaign.missions = [first, second]
	return campaign


func test_slots_start_empty() -> void:
	assert_false(CampaignSave.exists(1))
	assert_null(CampaignSave.read(1))
	assert_eq(CampaignSave.all().size(), CampaignSave.SLOTS)


func test_save_and_read_back() -> void:
	var data := CampaignSave.create(2, _campaign())
	data.campaign_path = "res://campaigns/none.tres"
	data.facts = [&"first:played"]
	data.roster = {"alive": 3}
	data.play_time = 12.5
	assert_eq(data.save(), OK)
	assert_true(CampaignSave.exists(2))
	assert_false(FileAccess.file_exists(CampaignSave.path_of(2) + ".tmp"), "pas de fichier temporaire laissé")
	var back := CampaignSave.read(2)
	assert_not_null(back)
	assert_eq(back.slot, 2)
	assert_eq(back.campaign_path, "res://campaigns/none.tres")
	assert_eq(back.facts, [&"first:played"] as Array[StringName])
	assert_eq(int(back.roster["alive"]), 3)
	assert_almost_eq(back.play_time, 12.5, 0.001)
	assert_false(back.updated.is_empty())


func test_launch_is_saved_at_once_as_a_failure_until_finished() -> void:
	var campaign := _campaign()
	var data := CampaignSave.create(1, campaign)
	data.launch(&"first")
	var back := CampaignSave.read(1)
	assert_eq(back.current, &"first", "mission en cours enregistrée")
	assert_eq(campaign.status_of(campaign.mission(&"first"), back.facts), CampaignInfo.Status.FAILED, "abandon : ratée")
	data.finish(true, 30.0)
	back = CampaignSave.read(1)
	assert_eq(back.current, &"")
	assert_true(back.facts.has(&"first:success"))
	assert_true(back.facts.has(&"bonus:intel"), "effets de la réussite")
	assert_eq(campaign.status_of(campaign.mission(&"first"), back.facts), CampaignInfo.Status.SUCCEEDED)
	assert_almost_eq(back.play_time, 30.0, 0.001)
	assert_eq(data.chapter(), 2, "le chapitre suivant est ouvert")


func test_unreadable_file_is_an_empty_slot() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	var file := FileAccess.open(CampaignSave.path_of(3), FileAccess.WRITE)
	file.store_string("pas du json")
	file.close()
	assert_null(CampaignSave.read(3))


func test_erase() -> void:
	CampaignSave.create(1, _campaign()).save()
	CampaignSave.erase(1)
	assert_false(CampaignSave.exists(1))

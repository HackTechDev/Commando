extends GutTest
## Graphe d'une campagne (`CampaignInfo`, `CampaignMission`) : missions
## débloquées, choix exclusifs, branches d'échec, fin de campagne.

const SCENE := "res://scenes/levels/tower/tower.tscn"


func _mission(id: StringName, requires_all: Array[StringName] = [], excludes: Array[StringName] = []) -> CampaignMission:
	var entry := CampaignMission.new()
	entry.id = id
	entry.scene = SCENE
	entry.requires_all = requires_all
	entry.excludes = excludes
	return entry


## Début → choix exclusif col / front ; échec du col → embuscade ;
## final après le col, l'embuscade ou le front ; bonus facultatif.
func _campaign() -> CampaignInfo:
	var campaign := CampaignInfo.new()
	var start := _mission(&"start")
	start.on_success = [&"bonus:intel"]
	var col := _mission(&"col", [&"start:success"], [&"front:played"])
	var front := _mission(&"front", [&"start:success"], [&"col:played"])
	var ambush := _mission(&"ambush", [&"col:failure"])
	var extra := _mission(&"extra", [&"bonus:intel"])
	extra.optional = true
	var last := _mission(&"last")
	last.requires_any = [&"col:success", &"front:success", &"ambush:success", &"ambush:failure"]
	last.final = true
	campaign.missions = [start, col, front, ambush, extra, last]
	return campaign


func _ids(list: Array[CampaignMission]) -> Array[StringName]:
	var result: Array[StringName] = []
	for entry in list:
		result.append(entry.id)
	return result


func test_only_the_first_mission_is_open_at_start() -> void:
	var campaign := _campaign()
	assert_eq(_ids(campaign.available([])), [&"start"] as Array[StringName])
	assert_eq(campaign.status_of(campaign.mission(&"col"), []), CampaignInfo.Status.LOCKED)
	assert_false(campaign.is_won([]))
	assert_false(campaign.is_stuck([]))


func test_success_opens_the_choice_and_the_bonus_mission() -> void:
	var campaign := _campaign()
	var facts: Array[StringName] = [&"start:played"]
	facts.append_array(CampaignInfo.result_facts(campaign.mission(&"start"), true))
	assert_eq(campaign.status_of(campaign.mission(&"start"), facts), CampaignInfo.Status.SUCCEEDED)
	assert_eq(_ids(campaign.available(facts)), [&"col", &"front", &"extra"] as Array[StringName])


func test_launching_one_side_of_a_choice_closes_the_other() -> void:
	var campaign := _campaign()
	var facts: Array[StringName] = [&"start:played", &"start:success", &"col:played"]
	assert_eq(campaign.status_of(campaign.mission(&"front"), facts), CampaignInfo.Status.CLOSED)
	assert_false(_ids(campaign.available(facts)).has(&"front"))


func test_a_mission_launched_without_result_counts_as_failed() -> void:
	var campaign := _campaign()
	var facts: Array[StringName] = [&"start:played"]
	assert_eq(campaign.status_of(campaign.mission(&"start"), facts), CampaignInfo.Status.FAILED)


func test_failure_opens_its_own_branch() -> void:
	var campaign := _campaign()
	var facts: Array[StringName] = [&"start:played", &"start:success", &"col:played"]
	facts.append_array(CampaignInfo.result_facts(campaign.mission(&"col"), false))
	var open := _ids(campaign.available(facts))
	assert_true(open.has(&"ambush"), "l'échec du col mène à l'embuscade")
	assert_false(open.has(&"last"), "pas encore le final")
	facts.append_array([&"ambush:played", &"ambush:failure"])
	assert_true(_ids(campaign.available(facts)).has(&"last"), "le final, même après un second échec")


func test_any_condition_and_final_victory() -> void:
	var campaign := _campaign()
	var facts: Array[StringName] = [&"start:played", &"start:success", &"front:played", &"front:success"]
	assert_eq(campaign.status_of(campaign.mission(&"last"), facts), CampaignInfo.Status.AVAILABLE)
	facts.append_array([&"last:played", &"last:success"])
	assert_true(campaign.is_won(facts))
	assert_false(campaign.is_stuck(facts))


func test_stuck_when_nothing_is_left() -> void:
	var campaign := _campaign()
	var facts: Array[StringName] = [&"start:played", &"start:failure"]
	assert_true(campaign.is_stuck(facts), "premier échec sans branche : la campagne s'arrête")


func test_problems_spot_unknown_facts_and_missing_final() -> void:
	var campaign := _campaign()
	assert_eq(campaign.problems(), [] as Array[String])
	campaign.mission(&"col").requires_all = [&"nowhere:success"]
	campaign.mission(&"last").final = false
	var problems := campaign.problems()
	assert_eq(problems.size(), 2, str(problems))


func test_title_comes_from_the_catalogue() -> void:
	assert_eq(_mission(&"tower").title(), "La Tour")


func test_vigilance_follows_hardening_and_easing_facts() -> void:
	var entry := _mission(&"x")
	entry.hardened_by = [&"alert:a", &"alert:b"]
	entry.eased_by = [&"bonus:c"]
	assert_eq(CampaignInfo.vigilance_for(entry, []), 1.0)
	assert_almost_eq(CampaignInfo.vigilance_for(entry, [&"alert:a"]), 1.25, 0.001)
	assert_almost_eq(CampaignInfo.vigilance_for(entry, [&"alert:a", &"alert:b", &"bonus:c"]), 1.3, 0.001)
	assert_almost_eq(CampaignInfo.vigilance_for(entry, [&"bonus:c"]), 0.8, 0.001)
	assert_true(CampaignInfo.vigilance_note(1.25).contains("gardes"))
	assert_eq(CampaignInfo.vigilance_note(1.0), "")


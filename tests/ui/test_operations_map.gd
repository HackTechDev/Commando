extends GutTest
## Carte d'opérations (`OperationsMap`) : état des missions, conditions,
## choix exclusif confirmé, remplaçant d'un mort.

const SAVE_DIR := "user://test_operations_map"

var _map: OperationsMap
var _campaign: CampaignInfo
var _save: CampaignSave


func before_each() -> void:
	CampaignSave.dir = SAVE_DIR
	_campaign = load("res://campaigns/sirocco.tres") as CampaignInfo
	_save = CampaignSave.create(1, _campaign)
	var team := CampaignRoster.start(OperatorRoster.new(), 3, 1)
	_save.roster = team.to_dict()
	CampaignSession.active = _save


func after_each() -> void:
	if is_instance_valid(_map):
		_map.free()
	CampaignSave.erase(1)
	CampaignSave.dir = CampaignSave.DEFAULT_DIR
	CampaignSession.close()


func _open() -> OperationsMap:
	_map = (load(CampaignSession.OPERATIONS_SCENE) as PackedScene).instantiate() as OperationsMap
	add_child(_map)
	return _map


func test_buttons_show_each_mission_status() -> void:
	_save.facts = [&"tower:played", &"tower:failure"]
	var map := _open()
	assert_eq(map.mission_buttons.size(), _campaign.missions.size())
	assert_string_contains((map.mission_buttons[&"tower"] as Button).text, "Ratée")
	assert_string_contains((map.mission_buttons[&"snatch"] as Button).text, "Jouable", "la branche d'échec s'ouvre")
	assert_string_contains((map.mission_buttons[&"harbor"] as Button).text, "Verrouillée")
	assert_string_contains((map.mission_buttons[&"blackout"] as Button).text, "(fac.)")


func test_condition_names_the_missions_to_finish() -> void:
	var map := _open()
	var text := map.condition_text(_campaign.mission(&"harbor"))
	assert_string_contains(text, "réussir « La Tour »")
	assert_string_contains(text, "« Quartier sous la pluie »")


func test_exclusive_choice_asks_before_launching() -> void:
	_save.facts = [&"ch3:airlift"]
	var map := _open()
	var col := _campaign.mission(&"silentpass")
	assert_eq(map.closed_by(col), [_campaign.mission(&"frontline")] as Array[CampaignMission])
	map.select(col)
	# Pas de vrai lancement dans ce test.
	map.launch_requested.disconnect(map._start_mission)
	watch_signals(map)
	map.ask_launch()
	assert_signal_not_emitted(map, "launch_requested", "confirmation d'abord")
	assert_true(map.confirm.visible)
	map.confirm.action.call()
	map.confirm.hide()
	get_tree().paused = false
	assert_signal_emitted_with_parameters(map, "launch_requested", [col])


func test_dead_operator_must_be_replaced_before_launch() -> void:
	var team := CampaignRoster.from_dict(_save.roster)
	team.record_death(1, "La Tour")
	_save.roster = team.to_dict()
	var map := _open()
	map.select(_campaign.mission(&"rainy"))
	var launch := map.find_child("Launch", true, false) as Button
	assert_true(launch.disabled, "place vide")
	assert_not_null(map.find_child("Replacement", true, false))
	map.replace(1, 3)
	assert_false(launch.disabled)
	assert_eq(CampaignRoster.from_dict(CampaignSave.read(1).roster).team, [0, 3, 2] as Array[int], "remplaçant enregistré")
	assert_string_contains((map.find_child("Memorial", true, false) as Label).text, "La Tour")


func test_reserve_member_joins_a_new_place() -> void:
	var map := _open()
	assert_not_null(map.find_child("AddMember", true, false))
	map.add_member(4)
	assert_eq(CampaignRoster.from_dict(CampaignSave.read(1).roster).team, [0, 1, 2, 4] as Array[int], "place ajoutée enregistrée")
	assert_not_null(map.find_child("Place3", true, false))


func test_victory_shows_the_ending_and_blocks_launch() -> void:
	for id: StringName in [&"tower", &"rainy", &"harbor", &"beachhead", &"airlift", &"silentpass", &"steamroller", &"walker_valley", &"last_flight", &"mantis_lz", &"prometheus_raid"]:
		_save.facts.append(CampaignMission.fact(id, "played"))
		_save.facts.append_array(CampaignInfo.result_facts(_campaign.mission(id), true))
	var map := _open()
	assert_eq(map.outcome(), "won")
	assert_not_null(map.ending)
	assert_eq((map.find_child("EndingTitle", true, false) as Label).text, "CAMPAGNE GAGNÉE")
	assert_string_contains((map.find_child("EndingText", true, false) as Label).text, "Prometheus")
	assert_eq(map.tally()[0], 11)
	assert_true((map.find_child("Launch", true, false) as Button).disabled)


func test_exhausted_team_loses_the_campaign() -> void:
	var team := CampaignRoster.start(OperatorRoster.new(), 0, 1)
	team.record_death(0, "La Tour")
	_save.roster = team.to_dict()
	var map := _open()
	assert_eq(map.outcome(), "lost")
	assert_eq((map.find_child("EndingTitle", true, false) as Label).text, "CAMPAGNE PERDUE")
	assert_string_contains((map.find_child("EndingText", true, false) as Label).text, "opérateurs")

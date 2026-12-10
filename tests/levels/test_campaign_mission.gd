extends LevelTest
## Mission de campagne (`CampaignSession`) : équipe de campagne en jeu, mort
## définitive, blessure et résultat enregistrés, abandon compté comme échec,
## fichier des opérateurs du joueur intact.

const SAVE_DIR := "user://test_campaign_mission"
const OPERATORS := "user://test_campaign_mission_operators.json"
const TOWER := "res://scenes/levels/tower/tower.tscn"

var _campaign: CampaignInfo
var _save: CampaignSave
var _team: CampaignRoster


func before_each() -> void:
	super.before_each()
	CampaignSave.dir = SAVE_DIR
	OperatorRoster.save_path = OPERATORS
	OperatorRoster._current = null
	DirAccess.remove_absolute(ProjectSettings.globalize_path(OPERATORS))
	_campaign = load("res://campaigns/sirocco.tres") as CampaignInfo
	_save = CampaignSave.create(1, _campaign)
	_team = CampaignRoster.start(OperatorRoster.new(), 3, 5)
	_save.roster = _team.to_dict()
	CampaignSession.active = _save


func after_each() -> void:
	CampaignSession.close()
	CampaignSave.erase(1)
	CampaignSave.dir = CampaignSave.DEFAULT_DIR
	OperatorRoster.save_path = OperatorRoster.DEFAULT_PATH
	OperatorRoster._current = null
	super.after_each()


## Ce que fait `CampaignSession.start_mission`, sans changer de scène.
func _start(id: StringName) -> void:
	var entry := _campaign.mission(id)
	CampaignSession._team = CampaignRoster.from_dict(_save.roster)
	OperatorRoster.use(CampaignSession._team.mission_roster())
	CampaignSession.mission = entry
	_save.launch(id)
	await load_level(entry.scene)


func test_death_is_recorded_and_the_player_file_untouched() -> void:
	await _start(&"tower")
	var bravo := node("Units/Bravo") as Commando
	assert_eq(bravo.display_name, _team.profile(1).callsign, "équipe de campagne en jeu")
	bravo.health.take_damage(1000.0)
	await wait_physics_frames(5)
	EventBus.mission_ended.emit(false, "ÉCHEC — test")
	await wait_physics_frames(5)
	assert_false(CampaignSession.in_mission(), "mission terminée")
	var back := CampaignSave.read(1)
	assert_true(back.facts.has(&"tower:failure"))
	var team := CampaignRoster.from_dict(back.roster)
	assert_true(team.is_dead(1), "Bravo mort pour la campagne")
	assert_eq(team.members[1]["died_in"], "La Tour")
	assert_eq(team.vacancies(), [1] as Array[int])
	assert_false(FileAccess.file_exists(OPERATORS), "fichier des opérateurs du joueur non écrit")
	var pause_menu := level.get_node(^"HUD").get("pause_menu") as Node
	assert_false((pause_menu.find_child("Restart", true, false) as Control).visible, "pas de « Recommencer »")


func test_success_keeps_the_wound() -> void:
	await _start(&"tower")
	(node("Units/Alpha") as Commando).health.take_damage(30.0)
	EventBus.mission_ended.emit(true, "RÉUSSITE — test")
	await wait_physics_frames(5)
	var back := CampaignSave.read(1)
	assert_true(back.facts.has(&"tower:success"))
	assert_true(back.facts.has(&"ch1:tower"), "effets de la réussite")
	var team := CampaignRoster.from_dict(back.roster)
	assert_gt(team.profile(0).wound, 0.0, "blessure gardée")
	assert_eq(team.profile(0).missions, 1, "bilan de l'opérateur")


func test_abandon_counts_as_failure() -> void:
	await _start(&"rainy")
	CampaignSession.end_mission(level.get_tree(), false)
	var back := CampaignSave.read(1)
	assert_true(back.facts.has(&"rainy:failure"))
	assert_true(back.facts.has(&"alert:city"), "effets de l'échec")


func test_vigilance_lengthens_the_enemy_sight() -> void:
	await load_level(SANDBOX)
	var enemy := level.get_tree().get_first_node_in_group(&"enemies") as Enemy
	var normal := enemy._vision.config.far_range
	Enemy.vigilance = 1.25
	enemy._refresh_sight()
	assert_almost_eq(enemy._vision.config.far_range, normal * 1.25, 0.01, "vue plus longue")
	Enemy.vigilance = 1.0
	enemy._refresh_sight()
	assert_almost_eq(enemy._vision.config.far_range, normal, 0.01)


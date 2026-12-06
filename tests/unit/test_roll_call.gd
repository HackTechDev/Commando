extends GutTest
## Bilan de campagne : compte des missions dans le profil, sauvegarde,
## fiches de la cinématique de sortie.

const FILE := "user://test_roll_call_operators.json"


func after_each() -> void:
	OperatorRoster.use(OperatorRoster.new())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))


func test_profile_records_missions_and_best_grade() -> void:
	var profile := OperatorProfile.defaults(0)
	assert_eq(profile.campaign_text(), "Aucune mission pour l'instant")
	profile.record_mission(true, MissionReport.Grade.SURGICAL)
	profile.record_mission(false, MissionReport.Grade.REVIEW)
	profile.record_mission(true, MissionReport.Grade.EFFECTIVE)
	assert_eq(profile.missions, 3)
	assert_eq(profile.successes, 2)
	assert_eq(profile.best_grade, int(MissionReport.Grade.SURGICAL), "la meilleure reste")
	assert_eq(profile.campaign_text(), "3 missions, 2 réussies")


func test_campaign_is_saved_and_survives_a_reset() -> void:
	var roster := OperatorRoster.new()
	roster.operators[1].record_mission(true, MissionReport.Grade.GHOST)
	roster.save(FILE)
	var loaded := OperatorRoster.load_file(FILE)
	assert_eq(loaded.operators[1].missions, 1)
	assert_eq(loaded.operators[1].best_grade, int(MissionReport.Grade.GHOST))
	loaded.reset(1)
	assert_eq(loaded.operators[1].missions, 1, "réinitialiser l'apparence garde le bilan")


func test_bad_campaign_values_are_clamped() -> void:
	var profile := OperatorProfile.from_dict({"missions": 2, "successes": 9, "best_grade": 42}, 0)
	assert_eq(profile.successes, 2)
	assert_eq(profile.best_grade, MissionReport.GRADE_NAMES.size() - 1)


func test_cards_show_one_operator_at_a_time() -> void:
	var roster := OperatorRoster.new()
	roster.operators[0].record_mission(true, MissionReport.Grade.GHOST)
	OperatorRoster.use(roster)
	var call := RollCall.new(10.0)
	add_child_autofree(call)
	assert_eq(call._cards.size(), OperatorRoster.SIZE)
	call.update(5.0)
	assert_false(call._cards[0].visible, "rien avant le défilé")
	call.update(10.0 + RollCall.CARD_TIME * 0.5)
	assert_true(call._cards[0].visible)
	assert_false(call._cards[1].visible)
	call.update(10.0 + RollCall.CARD_TIME * 1.5)
	assert_false(call._cards[0].visible)
	assert_true(call._cards[1].visible)
	assert_almost_eq(call.end(), 10.0 + RollCall.CARD_TIME * 3.0, 0.001)
	var texts: Array[String] = []
	for label in call._cards[0].find_children("*", "Label", true, false):
		texts.append((label as Label).text)
	assert_has(texts, "Meilleure appréciation : FANTÔME")

extends GutTest
## Records des missions réussies (`MissionRecords`) et insigne du menu.

const KEY := "res://scenes/levels/test/test_level.tscn"


func before_each() -> void:
	MissionRecords.clear()


func after_all() -> void:
	MissionRecords.clear()


func test_first_success_is_a_record() -> void:
	assert_true(MissionRecords.best(KEY).is_empty(), "jamais réussie")
	assert_eq(MissionRecords.record(KEY, MissionReport.Grade.SURGICAL, 300.0), {"grade": true, "time": true})
	assert_eq(MissionRecords.best(KEY), {"grade": MissionReport.Grade.SURGICAL, "time": 300.0, "wins": 1})


func test_only_better_results_replace_the_records() -> void:
	MissionRecords.record(KEY, MissionReport.Grade.SURGICAL, 300.0)
	assert_eq(MissionRecords.record(KEY, MissionReport.Grade.EFFECTIVE, 200.0), {"grade": false, "time": true}, "plus rapide, moins propre")
	assert_eq(MissionRecords.record(KEY, MissionReport.Grade.GHOST, 400.0), {"grade": true, "time": false}, "plus propre, plus lent")
	assert_eq(MissionRecords.best(KEY), {"grade": MissionReport.Grade.GHOST, "time": 200.0, "wins": 3})


func test_menu_badge_shows_the_best_result() -> void:
	assert_null(MainMenu.record_badge(KEY), "pas d'insigne sans réussite")
	MissionRecords.record(KEY, MissionReport.Grade.GHOST, 125.0)
	var badge := MainMenu.record_badge(KEY)
	assert_not_null(badge)
	assert_eq(badge.text, "★ Fantôme — 00:02:05")
	badge.free()

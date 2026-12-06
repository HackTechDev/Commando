extends LevelTest
## Compte rendu de fin de mission (`EndScreen`, `MissionReport`,
## `DebriefMap`).

var hud: Hud


func _setup() -> void:
	EndScreen.enabled = true
	MissionRecords.clear()
	await load_level()
	hud = node("HUD")
	park(node("Enemies/Soldier1"))
	park(node("Enemies/TrainingDummy"))


func after_each() -> void:
	EndScreen.enabled = false
	get_tree().paused = false
	MissionRecords.clear()
	super()


func _wait_open() -> bool:
	for i in 300:
		await get_tree().process_frame
		if hud.end_screen.is_open():
			return true
	return false


func test_report_counts_the_mission_events() -> void:
	await _setup()
	var report := MissionReport.of(get_tree())
	assert_not_null(report, "relevé créé avec le HUD")
	var alpha: Commando = node("Units/Alpha")
	EventBus.shot_fired.emit(alpha, true, true)
	EventBus.shot_fired.emit(alpha, true, false)
	EventBus.shot_fired.emit(alpha, false, false)
	assert_eq(report.shots, 3)
	assert_almost_eq(report.accuracy(), 0.5, 0.001, "précision des tirs visés")
	EventBus.unit_spotted.emit(alpha, node("Enemies/Soldier1"))
	EventBus.unit_spotted.emit(alpha, node("Enemies/Soldier1"))
	assert_eq(report.spotted, 1, "un repérage continu ne compte qu'une fois")
	var soldier: Enemy = node("Enemies/Soldier1")
	soldier.knock_out()
	assert_eq(report.neutralized(), Vector2i(0, 1), "assommé")
	soldier.health.take_damage(1000.0)
	await frames(2)
	assert_eq(report.neutralized(), Vector2i(1, 0), "assommé puis tué : tué")
	GameState.alert_level = GameState.AlertLevel.ALARM
	assert_eq(report.max_alert, GameState.AlertLevel.ALARM)
	assert_true(report.first_alarm >= 0.0)
	assert_eq(report.grade(true), MissionReport.Grade.EFFECTIVE, "alerte générale : bruyant mais efficace")
	assert_eq(report.grade(false), MissionReport.Grade.REVIEW)


func test_quiet_success_is_a_ghost_run() -> void:
	await _setup()
	var report := MissionReport.of(get_tree())
	assert_eq(report.grade(true), MissionReport.Grade.GHOST, "ni alerte, ni mort, ni repérage")
	(node("Enemies/Soldier1") as Enemy).knock_out()
	assert_eq(report.grade(true), MissionReport.Grade.GHOST, "assommer reste discret")
	EventBus.unit_spotted.emit(node("Units/Alpha"), node("Enemies/Soldier1"))
	assert_eq(report.grade(true), MissionReport.Grade.SURGICAL)


func test_success_shows_the_report_and_records_it() -> void:
	await _setup()
	await frames(80)
	EventBus.mission_ended.emit(true, "RÉUSSITE — test")
	assert_true(await _wait_open())
	var screen := hud.end_screen
	assert_eq(screen.grade, MissionReport.Grade.GHOST)
	assert_eq(screen.new_records, {"grade": true, "time": true}, "première réussite")
	for part in ["OBJECTIFS", "CHRONOLOGIE", "ÉQUIPE", "ALPHA", "BILAN", "FANTÔME", "NOUVEAU RECORD"]:
		assert_string_contains(screen.report_text, part)
	assert_false(screen.is_typed(), "le texte se tape")
	screen.finish_typing()
	assert_true(screen.is_typed())
	var map := screen.find_child("Map", true, false) as DebriefMap
	assert_eq(map.paths.size(), 3, "un trajet par opérateur")
	assert_gt((map.paths[0][2] as Array).size(), 0, "trajet relevé")
	assert_false(MissionRecords.best(level.level_key()).is_empty(), "record enregistré")


func test_no_exit_scene_without_an_extraction_aircraft() -> void:
	await _setup()
	ExitCinematic.enabled = true
	assert_null(ExitCinematic.for_tree(get_tree()), "pas d'appareil d'extraction reparti")
	ExitCinematic.enabled = false

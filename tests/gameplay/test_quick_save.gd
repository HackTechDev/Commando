extends LevelTest
## Sauvegarde rapide : l'état capturé puis rendu à un niveau rechargé est le
## même.

const ESCORT := "res://scenes/levels/escort/escort.tscn"
const FILE := "user://test_quick_save.sav"
const PROMETHEUS := "res://scenes/levels/prometheus_raid/prometheus_raid.tscn"


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	super()


func test_operators_enemies_and_crates_are_restored() -> void:
	await load_level()
	var alpha: Commando = node("Units/Alpha")
	var bravo: Commando = node("Units/Bravo")
	var soldier: Enemy = node("Enemies/Soldier1")
	var dummy: Enemy = node("Enemies/TrainingDummy")
	var crate: Climbable = node("NavigationRegion3D/Crate1")
	park(soldier)
	alpha.global_position = Vector3(3.0, 0.0, 6.0)
	alpha.rotation.y = 1.2
	alpha.ammo_in_magazine = 4
	alpha.ammo_reserve = 7
	alpha.grenades = 0
	alpha.toggle_posture(SoldierModel.Posture.CROUCHED)
	alpha.health.take_damage(30.0)
	bravo.health.take_damage(1000.0)
	dummy.knock_out()
	soldier.detection = 0.4
	soldier.ammo = 3
	crate.global_position += Vector3(1.0, 0.0, 0.0)
	await frames(5)
	var saved := QuickSave.capture(level)
	assert_true(QuickSave.write(FILE, saved), "fichier écrit")
	var expected_alpha := alpha.global_position
	var expected_soldier := soldier.global_position
	var expected_crate := crate.global_position

	await load_level()
	var data := QuickSave.read(FILE)
	assert_gt(QuickSave.restore(level, data), 5, "nœuds restaurés")
	alpha = node("Units/Alpha")
	bravo = node("Units/Bravo")
	soldier = node("Enemies/Soldier1")
	dummy = node("Enemies/TrainingDummy")
	crate = node("NavigationRegion3D/Crate1")
	assert_lt(alpha.global_position.distance_to(expected_alpha), 0.05, "place d'Alpha")
	assert_almost_eq(alpha.rotation.y, 1.2, 0.01)
	assert_eq(alpha.posture, SoldierModel.Posture.CROUCHED)
	assert_eq(alpha.health.health, alpha.health.max_health - 30.0)
	assert_eq(Vector2i(alpha.ammo_in_magazine, alpha.ammo_reserve), Vector2i(4, 7))
	assert_eq(alpha.grenades, 0)
	assert_true(bravo.is_dead, "Bravo reste mort")
	assert_eq(dummy.state, Enemy.State.STUNNED, "mannequin inconscient")
	assert_lt(soldier.global_position.distance_to(expected_soldier), 0.05)
	assert_almost_eq(soldier.detection, 0.4, 0.001)
	assert_eq(soldier.ammo, 3, "cartouches de l'ennemi")
	assert_lt(crate.global_position.distance_to(expected_crate), 0.01, "caisse déplacée")


func test_vip_leader_and_alert_are_restored() -> void:
	await load_level(ESCORT)
	var vip: Vip = node("Units/Vip")
	var alpha: Commando = node("Units/Alpha")
	assert_true(vip.follow(alpha))
	GameState.alert_level = GameState.AlertLevel.CALM
	var saved := QuickSave.capture(level)
	assert_eq(saved["nodes"]["Units/Vip"]["leader"], String(alpha.get_path()))

	await load_level(ESCORT)
	vip = node("Units/Vip")
	assert_null(vip.leader, "au départ, le VIP attend")
	QuickSave.restore(level, saved)
	assert_eq(vip.leader, node("Units/Alpha"), "il suit de nouveau Alpha")


func test_a_save_from_another_version_is_ignored() -> void:
	await load_level()
	var saved := QuickSave.capture(level)
	saved["version"] = QuickSave.VERSION + 1
	assert_eq(QuickSave.restore(level, saved), 0)


## Lampe du HK45 allumée et garde parti changer une ampoule brisée : rendus
## tels quels ; le garde finit sa mission (l'ampoule est changée).
func test_hk45_lamp_and_guard_errand_are_restored() -> void:
	await load_level(PROMETHEUS)
	var alpha: Commando = node("Units/Alpha")
	alpha.profile.secondary = &"hk45"
	assert_true(alpha.toggle_lamp(), "lampe allumée")
	var lamp: StreetLamp = node("Lamps/Lamp1/StreetLamp")
	var guard := StreetLamp.nearest_guard(get_tree(), lamp.lamp.global_position, StreetLamp.CALL_RADIUS)
	assert_not_null(guard, "un garde à portée de la lampe")
	lamp.take_shot(1.0, lamp.global_position, Vector3.ZERO)
	assert_gt(await frames_until(func() -> bool: return guard.is_on_errand(), 600), -1, "il part changer l'ampoule")
	var guard_path := level.get_path_to(guard)
	var saved := QuickSave.capture(level)

	await load_level(PROMETHEUS)
	assert_gt(QuickSave.restore(level, saved), 5)
	alpha = node("Units/Alpha")
	guard = level.get_node(guard_path) as Enemy
	lamp = node("Lamps/Lamp1/StreetLamp")
	assert_true(alpha.lamp_on, "lampe toujours allumée")
	assert_true(lamp.broken)
	assert_true(guard.is_on_errand(), "mission reprise")
	assert_gt(await frames_until(func() -> bool: return not lamp.broken, 1800), -1, "ampoule changée")


## Appel de fin d'une mission : méthode d'un nœud ou fonction statique, et
## leurs arguments liés (nœuds compris), retrouvés ; une fonction anonyme
## ne se garde pas.
func test_errand_callback_is_packed() -> void:
	await load_level()
	var soldier: Enemy = node("Enemies/Soldier1")
	var dummy: Enemy = node("Enemies/TrainingDummy")
	var packed := EnemyErrand.pack_call(dummy.knock_out, soldier)
	var call := EnemyErrand.unpack_call(packed, soldier)
	assert_eq(call.get_object(), dummy)
	assert_eq(call.get_method(), &"knock_out")
	packed = EnemyErrand.pack_call(GuardRadio._search.bind(dummy, Vector3(1, 0, 2)), soldier)
	call = EnemyErrand.unpack_call(packed, soldier)
	assert_true(call.is_valid(), "fonction statique retrouvée")
	assert_eq(call.get_bound_arguments(), [dummy, Vector3(1, 0, 2)])
	assert_true(EnemyErrand.pack_call(func() -> void: pass, soldier).is_empty(), "fonction anonyme")


## Objets créés en jeu : charge (poseur, retard restant), nuage, couteau.
func test_spawned_objects_are_restored() -> void:
	await load_level()
	var alpha: Commando = node("Units/Alpha")
	ExplosiveCharge.plant(level, Vector3(20, 0, 20), alpha, 9.0)
	SmokeCloud.spawn(level, Vector3(-20, 0, 20))
	await frames(30)
	var fuse := ExplosiveCharge.planted_by(get_tree(), alpha)[0].fuse
	QuickSave.write(FILE, QuickSave.capture(level))

	await load_level()
	QuickSave.restore(level, QuickSave.read(FILE))
	var charges := ExplosiveCharge.planted_by(get_tree(), node("Units/Alpha"))
	assert_eq(charges.size(), 1, "charge rendue à son poseur")
	assert_almost_eq(charges[0].fuse, fuse, 0.05, "retard entamé")
	assert_eq(get_tree().get_nodes_in_group(SmokeCloud.GROUP).size(), 1, "fumigène")


## Otage et perchoir rendus, sans déclencher d'alerte.
func test_hostage_and_perch_are_restored() -> void:
	await load_level()
	var bravo: Commando = node("Units/Bravo")
	var charlie: Commando = node("Units/Charlie")
	var soldier: Enemy = node("Enemies/Soldier1")
	var crate: Climbable = node("NavigationRegion3D/Crate1")
	soldier.blind = true
	soldier.global_position = bravo.global_position + Vector3(0, 0, -1)
	bravo.take_hostage(soldier)
	assert_eq(bravo.hostage, soldier, "otage pris")
	charlie.global_position = crate.get_top_position()
	charlie.perched_on = crate
	crate.occupant = charlie
	await frames(5)
	var saved := QuickSave.capture(level)

	await load_level()
	QuickSave.restore(level, saved)
	assert_eq((node("Units/Bravo") as Commando).hostage, node("Enemies/Soldier1"), "otage gardé")
	assert_eq((node("Units/Charlie") as Commando).perched_on, node("NavigationRegion3D/Crate1"), "Charlie perché")
	assert_ne(GameState.alert_level, GameState.AlertLevel.ALARM, "pas de fausse alerte")


## Ordre en cours et ordre préparé repris ; objectifs et relevé rendus.
func test_orders_objectives_and_report_are_restored() -> void:
	await load_level()
	var alpha: Commando = node("Units/Alpha")
	_blind_enemies()
	var goal := alpha.global_position + Vector3(4, 0, 0)
	alpha.move_to(goal, false)
	SelectionManager.set_planning(true)
	SelectionManager.select([node("Units/Charlie")] as Array[Commando])
	SelectionManager.order_move(Vector3(0, 0, 8), false)
	var hud: Hud = node("HUD")
	hud.report.spotted = 3
	await frames(5)
	var saved := QuickSave.capture(level)
	SelectionManager.set_planning(false)

	await load_level()
	_blind_enemies()
	QuickSave.restore(level, saved)
	await frames(QuickSave.ORDER_FRAMES)
	QuickSave.restore_orders(level, saved)
	alpha = node("Units/Alpha")
	assert_eq((node("HUD") as Hud).report.spotted, 3, "relevé")
	assert_true(SelectionManager.planned_orders().has(node("Units/Charlie")), "ordre préparé gardé")
	assert_false(alpha.is_idle(), "Alpha a repris son ordre")
	SelectionManager.set_planning(false)
	assert_gt(await frames_until(func() -> bool: return alpha.global_position.distance_to(goal) < 1.0, 600), -1, "il arrive")


## Un projectile en vol fait attendre la sauvegarde ; pas de sauvegarde en
## campagne.
func test_save_waits_for_projectiles_and_is_refused_in_campaign() -> void:
	var folder := QuickSave.dir
	QuickSave.dir = "user://test_quick_saves"
	await load_level()
	var saver := (node("HUD") as Hud).quick_saver
	assert_eq(QuickSave.blocker(level), "")
	var dummy: Enemy = node("Enemies/TrainingDummy")
	var at := dummy.global_position + Vector3(4, 0, 0)
	ThrownKnife.spawn(level, at + Vector3.UP * 1.5, dummy, true, at)
	assert_false(saver.request_save(), "couteau en vol")
	assert_gt(saver.waiting, 0.0, "sauvegarde en attente")
	assert_gt(await frames_until(func() -> bool: return saver.waiting <= 0.0, 300), -1)
	assert_true(saver.has_save(), "faite ensuite")
	CampaignSession.active = CampaignSave.new()
	assert_false(saver.request_save(), "refusée en campagne")
	CampaignSession.active = null
	DirAccess.remove_absolute(QuickSave.path_for((level as LevelRoot).level_key()))
	DirAccess.remove_absolute(QuickSave.dir)
	QuickSave.dir = folder


func _blind_enemies() -> void:
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.blind = true

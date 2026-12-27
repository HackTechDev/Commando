extends "res://tests/helpers/level_test.gd"
## Mission « Complexe pétrolier : sabotage silencieux ».

const MAP := "res://scenes/levels/oil_rig_sabotage/oil_rig_sabotage.tscn"


func _team() -> Array[Commando]:
	var boat := node("NavigationRegion3D/Vedette") as PatrolBoat
	var out: Array[Commando] = []
	for unit: Commando in get_tree().get_nodes_in_group(&"commandos"):
		boat.release(unit)
		out.append(unit)
	return out


func test_charges_on_the_annex_legs_then_swim_out() -> void:
	await load_level(MAP)
	# Les zones de nage se construisent quelques secondes après le chargement.
	await frames(480)
	var team := _team()
	var charges := node("NavigationRegion3D/DemolitionCharges") as DemolitionCharges
	var map := level.get_world_3d().navigation_map
	watch_signals(EventBus)
	for i in charges.sites.size():
		var site := charges.sites[i]
		var spot := site + (Vector3(-3.0, 0.0, 0.0) if site.x < 80.0 else Vector3(3.0, 0.0, 0.0))
		team[0].global_position = NavigationServer3D.map_get_closest_point(map, spot)
		await frames_until(func() -> bool: return charges.planted.has(i), 400)
		assert_true(charges.planted.has(i), "charge %d posée" % i)
	assert_true(charges.is_armed(), "minuterie lancée")
	assert_signal_emitted_with_parameters(EventBus, "objective_completed", [&"sabotage"])
	var exit := node("NavigationRegion3D/SwimExit") as SwimExit
	var out := NavigationServer3D.map_get_closest_point(map, exit.global_position)
	for unit in team:
		unit.global_position = out
	await frames_until(func() -> bool: return exit.is_over, 300)
	assert_true(exit.is_over, "équipe exfiltrée")


func test_an_alarm_fails_the_mission() -> void:
	await load_level(MAP)
	watch_signals(EventBus)
	EventBus.alarm_raised.emit(Vector3(80.0, OilRig.MAIN_Y, 0.0))
	assert_signal_emitted_with_parameters(EventBus, "mission_ended", [false, "ÉCHEC — l'alerte est donnée : le sabotage est éventé"])


func test_charges_kill_whoever_stays_on_the_annex() -> void:
	await load_level(MAP)
	var team := _team()
	var charges := node("NavigationRegion3D/DemolitionCharges") as DemolitionCharges
	team[0].global_position = Vector3(84.0, OilRig.MAIN_Y, 14.0)
	await frames(5)
	charges.detonate()
	assert_true(team[0].is_dead, "resté sur l'annexe")

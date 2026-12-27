extends "res://tests/helpers/level_test.gd"
## Mission « Complexe pétrolier : le pétrolier détourné ».

const MAP := "res://scenes/levels/oil_rig_tanker/oil_rig_tanker.tscn"


func test_bridge_buoy_and_pump_shaft_exit() -> void:
	await load_level(MAP)
	# Les zones de nage se construisent quelques secondes après le chargement.
	await frames(480)
	var boat := node("NavigationRegion3D/Vedette") as PatrolBoat
	var team: Array[Commando] = []
	for unit: Commando in get_tree().get_nodes_in_group(&"commandos"):
		boat.release(unit)
		team.append(unit)
	var tanker := node("NavigationRegion3D/Tanker") as Tanker
	var map := level.get_world_3d().navigation_map
	(node("Enemies/TankerRoofGuard") as Enemy).take_hit(500.0, Vector3.ZERO)
	var bridge := tanker.castle.to_global(Vector3(3.0, 6.0, 0.0))
	team[0].global_position = NavigationServer3D.map_get_closest_point(map, bridge)
	await frames_until(func() -> bool: return tanker.bridge_taken, 200)
	assert_true(tanker.bridge_taken, "passerelle prise")
	team[0].global_position = NavigationServer3D.map_get_closest_point(map, tanker.buoy_point() + Vector3(0.0, 0.0, 7.0))
	await frames_until(func() -> bool: return tanker.loading_cut, 500)
	assert_true(tanker.loading_cut, "manche larguée")
	var exit := node("NavigationRegion3D/SwimExit") as SwimExit
	var out := NavigationServer3D.map_get_closest_point(map, exit.global_position)
	var from := NavigationServer3D.map_get_closest_point(map, Vector3(73.0, OilRig.CELLAR_Y, -5.5))
	var path := NavigationServer3D.map_get_path(map, from, out, true, 0b11)
	assert_lt(path[path.size() - 1].distance_to(out), 1.0, "de la salle des pompes à la sortie")
	for unit in team:
		unit.global_position = out
	await frames_until(func() -> bool: return exit.is_over, 300)
	assert_true(exit.is_over, "équipe exfiltrée")

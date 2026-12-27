extends "res://tests/helpers/level_test.gd"
## Mission « Complexe pétrolier : relève de nuit ».

const MAP := "res://scenes/levels/oil_rig_relief/oil_rig_relief.tscn"


func test_team_arrives_disguised_by_the_supply_helicopter() -> void:
	await load_level(MAP)
	var heli := node("NavigationRegion3D/SupplyHelicopter") as SupplyHelicopter
	await frames_until(func() -> bool: return heli.is_landed(), 300)
	assert_true(heli.is_landed(), "déjà posé")
	for unit: Commando in get_tree().get_nodes_in_group(&"commandos"):
		assert_true(unit.disguised, "%s en uniforme" % unit.display_name)
		assert_true(unit.passes_as_guard(), "%s passe pour un garde" % unit.display_name)
	await frames(180)
	assert_eq(GameState.alert_level, GameState.AlertLevel.CALM, "personne ne s'inquiète")


func test_command_room_then_leave_with_the_next_flight() -> void:
	await load_level(MAP)
	var rig := node("NavigationRegion3D/OilRig") as OilRig
	var next := node("NavigationRegion3D/SupplyHelicopter2") as SupplyHelicopter
	var alpha := node("Units/Alpha") as Commando
	await frames(10)
	assert_ne(next.board_problem(), "", "pas encore là")
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if rig.quarters_block.room_at(enemy.global_position + Vector3.UP * 0.3) == "salle de commandement":
			enemy.take_hit(500.0, enemy.global_position)
	var start := alpha.global_position
	alpha.global_position = Vector3(76.0, OilRig.QUARTERS_BLOCK.y + 6.4, 6.0)
	await frames_until(func() -> bool: return rig.command_taken, 200)
	assert_true(rig.command_taken, "salle de commandement relevée")
	alpha.global_position = start
	watch_signals(EventBus)
	next.arrive_after = 0.0
	await frames_until(func() -> bool: return next.phase == SupplyHelicopter.Phase.STOLEN, 3000)
	assert_signal_emitted_with_parameters(EventBus, "objective_completed", [&"rig_flown"])

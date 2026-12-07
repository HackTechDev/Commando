extends LevelTest
## Mission « Eaux noires » : port de nuit, vedette à couler à la nage,
## exfiltration par la mer.

const HARBOR := "res://scenes/levels/harbor/harbor.tscn"


func test_team_wears_the_diver_outfit_with_charges() -> void:
	await load_level(HARBOR)
	for unit_name: String in ["Alpha", "Bravo", "Charlie"]:
		var unit := node("Units/" + unit_name) as Commando
		assert_true(unit.can_swim, unit_name + " : nageur")
		assert_true(unit.profile.is_diver())
	assert_eq((node("Units/Alpha") as Commando).explosives, 1)
	assert_eq((node("Units/Bravo") as Commando).explosives, 1)


func test_boat_floats_in_deep_water_against_the_quay() -> void:
	await load_level(HARBOR)
	var boat := node("NavigationRegion3D/Boat") as PatrolBoat
	assert_not_null(boat)
	assert_eq(boat.objective_id, &"sabotage")
	var water := Water.at(get_tree(), boat.global_position)
	assert_not_null(water, "la vedette est dans l'eau")
	assert_true(water.is_deep())
	assert_true(boat.is_moored(), "le quai à bâbord")
	assert_null(Water.at(get_tree(), boat.boarding_point(Vector3.ZERO)), "pied de la passerelle sur le quai")


func test_hull_stops_a_swimmer() -> void:
	await load_level(HARBOR)
	var alpha := node("Units/Alpha") as Commando
	var boat := node("NavigationRegion3D/Boat") as PatrolBoat
	hide_from_enemies(alpha)
	alpha.global_position = boat.global_position + Vector3(0, 0, 6)
	await wait_physics_frames(10)
	alpha.move_to(boat.global_position + Vector3(0, 0, -1), false)
	await wait_physics_frames(300)
	assert_gt(alpha.global_position.z, boat.global_position.z + PatrolBoat.HALF.x - 0.2, "il bute contre la coque")


func test_charge_against_the_hull_sinks_the_boat_then_the_team_leaves_by_sea() -> void:
	await load_level(HARBOR)
	var alpha := node("Units/Alpha") as Commando
	var bravo := node("Units/Bravo") as Commando
	var charlie := node("Units/Charlie") as Commando
	var boat := node("NavigationRegion3D/Boat") as PatrolBoat
	var exit := node("SwimExit") as SwimExit
	var objectives := get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	# Port vidé de ses gardes : les opérateurs restent comptés par la zone.
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	await wait_physics_frames(2)
	watch_signals(EventBus)
	var model := boat.get_node(^"Model") as Node3D
	alpha.global_position = boat.global_position + Vector3(-1, 0, 3.2)
	await wait_physics_frames(10)
	assert_true(alpha.is_swimming())
	assert_true(alpha.toggle_underwater())
	assert_true(alpha.plant_explosive())
	var planted := await frames_until(func() -> bool: return not ExplosiveCharge.planted_by(get_tree(), alpha).is_empty(), 300)
	assert_gt(planted, -1)
	# Avant le sabotage, la zone ne prend personne.
	bravo.global_position = exit.global_position
	await wait_physics_frames(40)
	assert_false(bravo.is_evacuated)
	alpha.global_position = boat.global_position + Vector3(-22, 0, 18)
	await wait_physics_frames(5)
	assert_eq(alpha.detonate_explosives(), 1)
	await wait_physics_frames(30)
	assert_true(boat.is_wrecked, "vedette coulée")
	assert_lt(model.position.y, -0.5, "elle s'enfonce")
	assert_eq(objectives.status_of("sabotage"), Objectives.Status.DONE)
	assert_signal_not_emitted(EventBus, "mission_ended")
	await wait_physics_frames(40)
	assert_true(bravo.is_evacuated, "Bravo, déjà dans la zone, part")
	assert_eq(exit.remaining(), 2)
	assert_signal_not_emitted(EventBus, "mission_ended")
	alpha.global_position = exit.global_position + Vector3(1.5, 0, 0)
	charlie.global_position = exit.global_position + Vector3(-1.5, 0, 0)
	await wait_physics_frames(60)
	assert_eq(exit.remaining(), 0)
	assert_eq(objectives.status_of("swim_exit"), Objectives.Status.DONE)
	assert_signal_emitted_with_parameters(EventBus, "mission_ended", [true, "RÉUSSITE — équipe exfiltrée par l'eau"])


func test_boat_model_is_built_and_blackens_when_sunk() -> void:
	await load_level(HARBOR)
	var boat := node("NavigationRegion3D/Boat") as PatrolBoat
	var model := boat.get_node(^"Model") as PatrolBoatModel
	assert_not_null(model)
	for part: String in ["Topside", "Deck", "Wheelhouse", "Radar", "Barrel", "Gangway", "MooringLine", "HullNumber"]:
		assert_not_null(model.find_child(part, true, false), part)
	# Tracé : le plat-bord se resserre et se relève vers l'étrave.
	assert_lt(PatrolBoatModel.gunwale(6.5).x, PatrolBoatModel.gunwale(0.0).x * 0.4)
	assert_gt(PatrolBoatModel.gunwale(6.5).y, PatrolBoatModel.gunwale(0.0).y + 0.3)
	assert_almost_eq(PatrolBoatModel.gunwale(0.0).x, PatrolBoatModel.HALF_BEAM, 0.01)
	var topside := (model.find_child("Topside", true, false) as MeshInstance3D).material_override as StandardMaterial3D
	var paint := topside.albedo_color
	boat.blast(boat.global_position, 5.0)
	assert_true(boat.is_wrecked)
	assert_true(model.wrecked)
	assert_lt(topside.albedo_color.v, paint.v * 0.5, "coque noircie")


func test_operators_board_by_the_gangway_and_go_inside() -> void:
	await load_level(HARBOR)
	var boat := node("NavigationRegion3D/Boat") as PatrolBoat
	var model := boat.get_node(^"Model") as PatrolBoatModel
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	var team: Array[Commando] = []
	for unit_name: String in ["Alpha", "Bravo", "Charlie"]:
		var unit := node("Units/" + unit_name) as Commando
		unit.global_position = Vector3(22.0 + team.size(), 0.0, 6.0)
		team.append(unit)
	await wait_physics_frames(10)
	assert_true((model.find_child("Top", true, false) as Node3D).visible, "toit en place, timonerie vide")
	for unit in team:
		assert_true(boat.request_board(unit, true))
	var aboard := await frames_until(func() -> bool: return boat.crew().size() == 3, 600)
	assert_gt(aboard, -1, "tous à bord")
	# Le premier à la barre, le deuxième dans la timonerie, sur son plancher.
	assert_not_null(boat.seats[PatrolBoat.HELM_SEAT])
	assert_not_null(boat.seats[PatrolBoat.HOUSE_SEAT])
	await wait_physics_frames(20)
	assert_almost_eq(boat.driver().global_position.y, PatrolBoatModel.HOUSE_FLOOR, 0.05, "tenu à sa place")
	assert_false(boat.driver().is_swimming(), "au sec à bord")
	assert_false((model.find_child("Top", true, false) as Node3D).visible, "toit effacé")
	# Il redescend par la passerelle, sur le quai.
	var helm := boat.driver()
	assert_true(boat.dismount(helm))
	await wait_physics_frames(10)
	assert_null(Water.at(get_tree(), helm.global_position))


func test_stolen_boat_sails_deep_water_only_and_wins_the_mission_at_the_exit() -> void:
	await load_level(HARBOR)
	var boat := node("NavigationRegion3D/Boat") as PatrolBoat
	var model := boat.get_node(^"Model") as PatrolBoatModel
	var exit := node("SwimExit") as SwimExit
	var objectives := get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	node("Enemies/BoatPatrol").queue_free()
	await wait_physics_frames(2)
	watch_signals(EventBus)
	assert_ne(boat.drive_to(exit.global_position), "", "personne à la barre")
	for unit_name: String in ["Alpha", "Bravo", "Charlie"]:
		assert_true(boat.seat(node("Units/" + unit_name) as Commando))
	assert_ne(boat.drive_to(Vector3(0, 0, -10)), "", "pas à terre")
	assert_eq(boat.drive_to(exit.global_position), "")
	assert_false(model.moored, "amarres larguées")
	var start := boat.global_position
	await wait_physics_frames(120)
	assert_gt(boat.global_position.z, start.z + 1.0, "elle déborde du quai")
	Engine.time_scale = 4.0
	var arrived := await frames_until(func() -> bool: return exit.remaining() == 0, 2400)
	Engine.time_scale = 1.0
	assert_gt(arrived, -1, "équipe partie avec la vedette")
	assert_false(boat.is_wrecked)
	assert_eq(objectives.status_of("sabotage"), Objectives.Status.DONE, "vedette volée")
	assert_signal_emitted_with_parameters(EventBus, "mission_ended", [true, "RÉUSSITE — équipe exfiltrée par l'eau"])


func test_bullets_barely_scratch_the_hull_and_nobody_boards_a_wreck() -> void:
	await load_level(HARBOR)
	var boat := node("NavigationRegion3D/Boat") as PatrolBoat
	var alpha := node("Units/Alpha") as Commando
	boat.take_shot(40.0, boat.global_position, Vector3.ZERO)
	assert_almost_eq(boat.structure, PatrolBoat.BOAT_STRUCTURE - 40.0 * PatrolBoat.BULLET_SHARE, 0.01)
	assert_true(boat.seat(alpha))
	boat.blast(boat.global_position + boat.global_basis.x * 2.4, 5.0)
	assert_true(boat.is_wrecked)
	assert_null(alpha.riding, "jeté à l'eau")
	assert_false(boat.request_board(alpha, true))
	assert_ne(boat.drive_problem(), "")

extends "res://tests/helpers/level_test.gd"
## Mission « Tête de pont » : l'équipe part du large sur l'aéroglisseur,
## débarque le MRAP, fait sauter le dépôt et repart en mer.

const MAP := "res://scenes/levels/beachhead/beachhead.tscn"


func _craft() -> Hovercraft:
	return node("NavigationRegion3D/Hovercraft") as Hovercraft


func test_team_starts_at_sea_on_the_deck() -> void:
	await load_level(MAP)
	var craft := _craft()
	await frames(30)
	assert_true(craft.on_water(), "au large")
	assert_true(craft.team_aboard(), "toute l'équipe sur le pont")
	assert_true(craft.is_aboard(node("NavigationRegion3D/Mrap").global_position), "MRAP sur le pont")
	assert_almost_eq((node("Units/Bravo") as Commando).global_position.y, HovercraftModel.DECK, 0.3)


func test_starting_aboard_at_sea_does_not_end_the_mission() -> void:
	await load_level(MAP)
	var craft := _craft()
	watch_signals(EventBus)
	assert_true(craft.seat(node("Units/Alpha") as Commando, Hovercraft.HELM_SEAT))
	await frames(30)
	assert_eq(craft.drive_to(Vector3(0, 0, 80)), "")
	await frames_until(func() -> bool: return not craft.is_driving and not craft.is_settling(), 6000)
	await frames(60)
	assert_signal_not_emitted(EventBus, "mission_ended", "le dépôt n'a pas sauté")


func test_beach_then_depot_then_back_to_sea_wins() -> void:
	await load_level(MAP)
	var craft := _craft()
	watch_signals(EventBus)
	assert_true(craft.seat(node("Units/Alpha") as Commando, Hovercraft.HELM_SEAT))
	await frames(30)
	assert_eq(craft.drive_to(Vector3(-95, 0, 56)), "", "plage de l'ouest, au-delà de la pointe")
	await frames_until(func() -> bool: return not craft.is_driving and not craft.is_settling(), 8000)
	assert_almost_eq(craft.global_position.x, -95.0, 3.0)
	# MRAP à terre devant la rampe : objectif de débarquement.
	(node("NavigationRegion3D/Mrap") as Node3D).global_position = craft.global_position + Vector3(0, 0.1, -70)
	await frames(90)
	assert_signal_emitted_with_parameters(EventBus, "objective_completed", [&"beach_unload"])
	EventBus.objective_completed.emit(&"depot")
	await frames(90)
	assert_signal_not_emitted(EventBus, "mission_ended", "encore à la plage")
	assert_eq(craft.drive_to(Vector3(-95, 0, 150)), "")
	await frames_until(func() -> bool: return not craft.is_driving and not craft.is_settling(), 8000)
	await frames(60)
	assert_signal_emitted_with_parameters(EventBus, "mission_ended", [true, "RÉUSSITE — équipe repartie en mer"])


func test_operator_left_ashore_blocks_the_departure() -> void:
	await load_level(MAP)
	var craft := _craft()
	watch_signals(EventBus)
	# Loin de toute sentinelle, dans le coin nord-ouest.
	(node("Units/Charlie") as Commando).global_position = Vector3(-170, 0.1, -185)
	assert_true(craft.seat(node("Units/Alpha") as Commando, Hovercraft.HELM_SEAT))
	EventBus.objective_completed.emit(&"depot")
	await frames(60)
	assert_false(craft.team_aboard())
	assert_eq(craft.drive_to(Vector3(0, 0, 70)), "")
	await frames_until(func() -> bool: return not craft.is_driving and not craft.is_settling(), 8000)
	await frames(60)
	assert_signal_not_emitted(EventBus, "mission_ended")


func test_disabled_craft_fails_the_mission() -> void:
	await load_level(MAP)
	var craft := _craft()
	watch_signals(EventBus)
	await frames(60)
	craft._hit_fan(0, 1.0e6)
	craft._hit_fan(1, 1.0e6)
	await frames(40)
	assert_signal_emitted_with_parameters(EventBus, "mission_ended", [false, "ÉCHEC — aéroglisseur hors d'usage"])


# --- Trois plages (12.10 e) ------------------------------------------------------

func _route_to(craft: Hovercraft, target: Vector3) -> PackedVector3Array:
	var exclude := craft._route_exclusions()
	var free := func(point: Vector3) -> bool:
		return craft.on_map(point) and CraftRoute.disc_clear(craft, point, Hovercraft.ROUTE_RADIUS, 0.4, 12.0, exclude) and not craft.too_steep(point)
	return CraftRoute.find(craft.global_position, target, Hovercraft.ROUTE_STEP, free)


func test_three_beaches_differ() -> void:
	await load_level(MAP)
	var craft := _craft()
	assert_gt(_route_to(craft, Vector3(-125, 0, 22)).size(), 1, "plage de l'ouest ouverte")
	assert_gt(_route_to(craft, Vector3(0, 0, 14)).size(), 1, "crique : par-dessus le haut-fond")
	assert_not_null(Reef.at(get_tree(), Vector3(0, 0, 48)))
	assert_eq(_route_to(craft, Vector3(120, 0, 18)).size(), 0, "plage de l'est fermée par les hérissons")
	Explosion.detonate(level, Vector3(126, 0.5, 41), 4.0, 100.0, 20.0)
	await frames(3)
	assert_gt(_route_to(craft, Vector3(120, 0, 18)).size(), 1, "ouverte par la brèche")
	assert_eq(craft._set_path(Vector3(47, 0, 5)), Hovercraft.TOO_STEEP, "pas sur la falaise")


func test_cliff_top_is_reached_by_grapnel() -> void:
	await load_level(MAP)
	var bravo := node("Units/Bravo") as Commando
	bravo.global_position = Vector3(40, 0, -30)
	await frames(30)
	assert_true(bravo.grapple_route(Vector3(40, 8, -16))["ok"])
	assert_almost_eq((node("Enemies/CoveWatch") as Enemy).global_position.y, 8.0, 0.3, "le guetteur tient le replat")


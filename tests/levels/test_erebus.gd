extends LevelTest
## Erebus : coque solide, monte-charge qui emporte l'équipe, soute
## praticable, vol complet, coupe vue de dessus.

const MAP := "res://scenes/levels/test_erebus/test_erebus.tscn"


func _ship() -> Erebus:
	return node("NavigationRegion3D/Erebus") as Erebus


## Vol écourté : mêmes étapes, en quelques secondes.
func _quick(ship: Erebus) -> void:
	ship.open_time = 0.5
	ship.spool_time = 0.3
	ship.lift_time = 0.8
	ship.descent_time = 0.8
	ship.hover_height = 6.0
	ship.circuit_height = 10.0
	ship.leg = 20.0
	ship.turn_radius = 15.0
	ship.top_speed = 30.0
	ship.accel = 20.0
	ship.brake = 20.0
	ship.tilt_rate = 4.0


func test_model_to_node_frame_puts_the_nose_forward() -> void:
	assert_eq(Erebus.from_model(Vector3(-62.0, 10.0, 0.0)), Vector3(0.0, 10.0, -62.0))
	assert_eq(Erebus.from_model(Vector3(30.0, 32.0, 49.0)), Vector3(-49.0, 32.0, 30.0))


func test_map_has_the_ship_hills_and_buildings() -> void:
	await load_level(MAP)
	var ship := _ship()
	assert_not_null(ship.model)
	assert_eq(ship.model.rotation.y, -PI * 0.5)
	assert_gt(get_tree().current_scene.find_children("*", "Hill", true, false).size(), 5, "collines")
	assert_gt(get_tree().current_scene.find_children("*", "Building", true, false).size(), 10, "petits bâtiments")
	# Coque solide au-dessus des têtes : la navigation passe sous le ventre.
	assert_eq(ship.collision_layer, FlyingShip.LAYER_OCCLUDERS)
	var map := ship.get_world_3d().navigation_map
	var alpha := node("Units/Alpha") as Commando
	var under := ship.to_global(Vector3(0.0, 0.0, 30.0))
	var path := NavigationServer3D.map_get_path(map, alpha.global_position, under, true)
	assert_gt(path.size(), 1)
	assert_lt(path[path.size() - 1].distance_to(under), 1.0, "chemin jusque sous la soute")


func test_lift_takes_the_team_up_and_brings_it_down() -> void:
	await load_level(MAP)
	var ship := _ship()
	_quick(ship)
	var alpha := node("Units/Alpha") as Commando
	ship.toggle_cargo()
	await frames_until(func() -> bool: return ship.ramp_down(), 120)
	assert_true(ship.ramp_down())
	assert_almost_eq(ship.model.lift_down, 1.0, 0.001)
	alpha.global_position = ship.to_global(Vector3(0.0, ErebusModel.LIFT_LOW, 30.0))
	await frames(5)
	ship.toggle_cargo()
	await frames_until(func() -> bool: return ship.cargo_open <= 0.0, 120)
	await frames(10)
	assert_almost_eq(ship.to_local(alpha.global_position).y, ErebusModel.DECK, 0.3, "monté dans la soute")
	assert_ne(alpha.process_mode, Node.PROCESS_MODE_DISABLED, "libre dans la soute")
	assert_false(ship.passengers().is_empty())
	ship.toggle_cargo()
	await frames_until(func() -> bool: return ship.ramp_down(), 120)
	await frames(2)
	assert_lt(ship.to_local(alpha.global_position).y, 0.3, "redescendu")
	assert_ne(alpha.process_mode, Node.PROCESS_MODE_DISABLED, "libre une fois au sol")


func test_hold_has_its_own_navigation_with_a_hole_when_the_lift_is_down() -> void:
	await load_level(MAP)
	var ship := _ship()
	_quick(ship)
	await frames_until(func() -> bool: return ship.hold_nav.navigation_mesh.get_polygon_count() > 0, 120)
	assert_false(ship.hold_nav.is_ancestor_of(ship), "hors de la navigation de la carte")
	assert_false(node("NavigationRegion3D").is_ancestor_of(ship.hold_nav))
	var map := ship.get_world_3d().navigation_map
	var start := ship.to_global(Vector3(0.0, ErebusModel.DECK, 25.0))
	for goal_local: Vector3 in [Erebus.HOLD_CARGO, Erebus.HOLD_CIRCUIT, Vector3(-10.0, ErebusModel.DECK, 40.0)]:
		var goal := ship.to_global(goal_local)
		var path := NavigationServer3D.map_get_path(map, start, goal, true)
		assert_gt(path.size(), 0)
		assert_lt(path[path.size() - 1].distance_to(goal), 1.0, "chemin dans la soute jusqu'à %s" % goal_local)
	var closed := ship.hold_nav.navigation_mesh.get_polygon_count()
	ship.toggle_cargo()
	await frames_until(func() -> bool: return ship.ramp_down(), 120)
	await frames(10)
	var hole := NavigationServer3D.map_get_closest_point(map, start)
	assert_gt(hole.distance_to(start), 1.0, "trou du monte-charge descendu")
	assert_ne(ship.hold_nav.navigation_mesh.get_polygon_count(), closed)


func test_flies_a_circuit_with_the_team_in_the_hold() -> void:
	await load_level(MAP)
	var ship := _ship()
	_quick(ship)
	var alpha := node("Units/Alpha") as Commando
	var done: Array[StringName] = []
	EventBus.objective_completed.connect(func(id: StringName) -> void: done.append(id))
	ship.toggle_cargo()
	await frames_until(func() -> bool: return ship.ramp_down(), 120)
	alpha.global_position = ship.to_global(Vector3(0.0, ErebusModel.LIFT_LOW, 30.0))
	await frames(5)
	assert_true(ship.fly_circuit())
	await frames_until(func() -> bool: return ship.flight == FlyingShip.Flight.LIFTING, 240)
	assert_almost_eq(ship.model.thrust, 1.0, 0.05, "propulseurs dressés pour décoller")
	assert_eq(ship.collision_layer, 0, "pas de collision en vol")
	assert_false(ship.hold_nav.enabled, "navigation de la soute coupée en vol")
	await frames_until(func() -> bool: return ship.flight == FlyingShip.Flight.CRUISING and ship.airframe.position.y > 5.0, 240)
	assert_gt(ship.model.burn, 0.5, "réacteurs allumés")
	assert_gt(alpha.global_position.y, 10.0, "emporté")
	await frames_until(func() -> bool: return ship.flight == FlyingShip.Flight.PARKED, 1200)
	assert_eq(ship.flight, FlyingShip.Flight.PARKED)
	assert_has(done, &"erebus_flight")
	await frames(5)
	assert_almost_eq(ship.to_local(alpha.global_position).y, ErebusModel.DECK, 0.3, "de retour dans la soute")
	assert_ne(alpha.process_mode, Node.PROCESS_MODE_DISABLED)
	assert_eq(ship.cargo_open, 0.0, "monte-charge resté en haut")
	assert_true(ship.hold_nav.enabled)
	assert_eq(ship.collision_layer, FlyingShip.LAYER_OCCLUDERS, "coque solide une fois posé")


func test_hull_is_cut_over_an_operator_beneath() -> void:
	await load_level(MAP)
	var ship := _ship()
	var alpha := node("Units/Alpha") as Commando
	await frames(10)
	assert_false(is_finite(ship.model.cut_height), "personne dessous : coque entière")
	alpha.global_position = ship.to_global(Vector3(0.0, 0.0, -20.0))
	await frames(12)
	assert_eq(ship.model.cut_height, Erebus.CUT_GROUND)
	alpha.global_position = ship.to_global(Vector3(-90.0, 0.0, 0.0))
	await frames(12)
	assert_false(is_finite(ship.model.cut_height))


func test_operator_at_a_gun_station_mans_its_turrets() -> void:
	await load_level(MAP)
	var ship := _ship()
	var alpha := node("Units/Alpha") as Commando
	var target := node("Enemies/Target0") as Enemy
	var start: float = target.health.health
	assert_eq(ship.guns.size(), ErebusModel.GUN_MOUNTS.size(), "une arme par tourelle")
	assert_null(ship.gunners[0])
	alpha.global_position = ship.to_global(Erebus.GUN_STATIONS[0][1] + Vector3.UP * 0.05)
	await frames(5)
	assert_eq(ship.gunners[0], alpha, "poste des tourelles du dessus servi")
	await frames_until(func() -> bool: return target.is_dead or target.health.health < start, 900)
	assert_true(target.is_dead or target.health.health < start, "la cible devant le nez est touchée")
	alpha.global_position = ship.to_global(Vector3(0.0, ErebusModel.DECK, 25.0))
	await frames(5)
	assert_null(ship.gunners[0], "poste quitté")


func test_turrets_cover_only_their_side() -> void:
	await load_level(MAP)
	var ship := _ship()
	var mounts := {}
	for mount: Array in ErebusModel.GUN_MOUNTS:
		mounts[mount[0]] = mount
	var port := ship.to_global(Vector3(-100.0, 0.0, 0.0))
	var starboard := ship.to_global(Vector3(100.0, 0.0, 0.0))
	# Bâbord : +Z du modèle, donc -X du nœud.
	assert_true(ship._gun_covers(port, mounts[&"SideFrontL"]))
	assert_false(ship._gun_covers(starboard, mounts[&"SideFrontL"]))
	assert_true(ship._gun_covers(starboard, mounts[&"SideFrontR"]))
	var above := ship.to_global(Vector3(0.0, 120.0, -150.0))
	assert_true(ship._gun_covers(above, mounts[&"TopFrontL"]))
	assert_false(ship._gun_covers(above, mounts[&"BellyFront"]), "le dessous ne tire pas en l'air")

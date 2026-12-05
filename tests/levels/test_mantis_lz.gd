extends LevelTest
## Carte « Le Mantis » : le transporteur lourd (`Mantis`), sa soute
## perchée au-dessus des turbines (ascenseur arrière et passerelle de la
## porte latérale), la coupe du toit, l'ascenseur manœuvré sur la plateforme
## ou au tableau, le décollage avec l'équipe et les véhicules, et le second
## Mantis qui arrive avec des renforts.

const MAP := "res://scenes/levels/mantis_lz/mantis_lz.tscn"
const START := Vector3(-60, 0, 58)

var ship: Mantis


func before_each() -> void:
	super()
	await load_level(MAP)
	ship = node("NavigationRegion3D/Mantis")


## Point de navigation le plus proche de `to`, et fin du chemin depuis le
## départ des opérateurs : un chemin complet finit sur ce point.
func _reach(to: Vector3) -> Array[Vector3]:
	var map := (level as Node3D).get_world_3d().navigation_map
	var from := NavigationServer3D.map_get_closest_point(map, START)
	var goal := NavigationServer3D.map_get_closest_point(map, to)
	var path := NavigationServer3D.map_get_path(map, from, goal, true)
	var end := path[path.size() - 1] if not path.is_empty() else Vector3.INF
	return [goal, end]


func test_hold_and_lift_are_reachable() -> void:
	var spots := {
		"avant de la soute (passerelle)": Vector3(-7, Mantis.FLOOR_TOP, 0),
		"bord du puits": Vector3(9.5, Mantis.FLOOR_TOP, 0),
		"seuil de la porte": Vector3(7.8, Mantis.FLOOR_TOP, 4.8),
		"plateforme descendue": Vector3(Mantis.LIFT.get_center().x, Mantis.LIFT_BOTTOM, 0),
	}
	for name: String in spots:
		var spot: Vector3 = spots[name]
		var reach := _reach(spot)
		assert_lt(absf(reach[0].y - spot.y), 0.6, "%s : navigation à la bonne hauteur" % name)
		assert_lt(reach[1].distance_to(reach[0]), 0.1, "%s : chemin complet depuis le départ" % name)


func test_hold_contains_and_floor() -> void:
	assert_true(ship.contains(Vector3(0, Mantis.FLOOR_TOP + 0.4, 0)))
	assert_false(ship.contains(Vector3(0, 1, 0)), "sous la soute, entre les turbines")
	assert_false(ship.contains(Vector3(0, Mantis.FLOOR_TOP + 0.4, 8)), "hors des flancs")
	assert_false(ship.contains(Vector3(0, Mantis.ROOF_TOP + 0.5, 0)), "sur le toit")
	assert_almost_eq(ship.floor_at(Vector3(5, Mantis.FLOOR_TOP + 1.0, 2)), Mantis.FLOOR_TOP, 0.01)
	assert_eq(ship.floor_at(Vector3(30, 0, 0)), -INF)
	assert_true(ship.on_lift(Vector3(14, 0.3, 0)), "plateforme descendue au départ")
	assert_true(ship.is_in_group(Mantis.GROUP))


func test_operator_in_the_hold_cuts_the_roof() -> void:
	# La coupe suit le groupe des opérateurs : Alpha reste visible.
	var alpha := node("Units/Alpha") as Commando
	assert_false(ship.is_cut)
	alpha.global_position = Vector3(6, Mantis.FLOOR_TOP, 1)
	await frames_until(func() -> bool: return ship.is_cut, 60)
	assert_true(ship.is_cut, "soute en coupe")
	var roof := ship.get_node("Roof")
	assert_true(Mantis.is_revealed_body(roof), "le toit laisse passer les clics")
	assert_false(Mantis.is_revealed_body(ship.get_node("WallsLow")), "le bas des flancs reste")


## Opérateurs et ennemis hors jeu, pour les manœuvres sans alerte.
func _clear_enemies() -> void:
	for enemy in level.get_tree().get_nodes_in_group(Enemy.ALL_GROUP):
		park(enemy as Enemy)
	var truck := node("Enemies/Technical") as Node3D
	truck.process_mode = Node.PROCESS_MODE_DISABLED
	truck.global_position = Vector3(-60, 0, 70)


## Chaque véhicule : chemin jusqu'à la plateforme descendue, montée avec
## elle (recentré, redressé), puis chemin jusqu'à sa place dans la soute.
func test_vehicles_ride_the_lift_into_the_hold() -> void:
	_clear_enemies()
	await frames(5)
	var pad := Vector3(Mantis.LIFT.get_center().x, Mantis.LIFT_BOTTOM, 0)
	var parking := {"NavigationRegion3D/Hexapod": Vector3(-4, Mantis.FLOOR_TOP, 0), "NavigationRegion3D/Sabre": Vector3(4, Mantis.FLOOR_TOP, -2.5)}
	for path: String in parking:
		var vehicle := node(path) as Sabre
		var goal: Vector3 = parking[path]
		assert_false(ship.contains(vehicle.global_position + Vector3.UP * 0.3), "%s dehors au départ" % vehicle.name)
		var route := VehicleNavigation.path(vehicle, vehicle.global_position, pad, vehicle.nav_radius())
		assert_false(route.is_empty(), "%s : chemin" % vehicle.name)
		var end := route[route.size() - 1]
		assert_lt(Vector2(end.x - pad.x, end.z - pad.z).length(), 1.0, "%s : jusqu'à la plateforme" % vehicle.name)
		# Posé de biais sur la plateforme : elle le redresse en montant.
		vehicle.global_transform = Transform3D(Basis(Vector3.UP, 0.4), pad + Vector3(1.0, 0, 0.5))
		await frames(2)
		assert_eq(ship.lift_problem(), "")
		assert_true(ship.set_lift_down(false), "%s : l'ascenseur monte" % vehicle.name)
		await frames_until(func() -> bool: return not ship.lift_moving, 60 * 8)
		assert_almost_eq(vehicle.global_position.y, Mantis.FLOOR_TOP, 0.05, "%s : en haut" % vehicle.name)
		assert_true(ship.contains(vehicle.global_position + Vector3.UP * 0.3), "%s : dans la soute" % vehicle.name)
		assert_lt(absf(sin(vehicle.global_rotation.y * 2.0)), 0.02, "%s : redressé" % vehicle.name)
		await frames(10)
		route = VehicleNavigation.path(vehicle, vehicle.global_position, goal, vehicle.nav_radius())
		assert_false(route.is_empty(), "%s : chemin dans la soute" % vehicle.name)
		end = route[route.size() - 1]
		assert_lt(Vector2(end.x - goal.x, end.z - goal.z).length(), 1.0, "%s : jusqu'à sa place" % vehicle.name)
		vehicle.global_position = goal
		await frames(2)
		assert_true(ship.set_lift_down(true), "l'ascenseur redescend")
		await frames_until(func() -> bool: return not ship.lift_moving, 60 * 8)


func test_lift_is_worked_from_platform_or_panel() -> void:
	_clear_enemies()
	var alpha := node("Units/Alpha") as Commando
	var bravo := node("Units/Bravo") as Commando
	alpha.global_position = Vector3(2, Mantis.FLOOR_TOP, 2)
	await frames(2)
	assert_eq(ship.lift_problem(alpha), "sur la plateforme ou au tableau")
	assert_false(ship.set_lift_down(false, alpha))
	alpha.global_position = ship.panel_point() + Vector3(-0.6, 0, -0.4)
	await frames(2)
	assert_eq(ship.lift_problem(alpha), "")
	assert_true(ship.set_lift_down(false, alpha), "monte depuis le tableau")
	assert_eq(ship.lift_problem(alpha), "ascenseur en mouvement")
	await frames_until(func() -> bool: return not ship.lift_moving, 60 * 8)
	assert_false(ship.lift_down)
	assert_almost_eq(ship.lift_body.position.y, Mantis.FLOOR_TOP, 0.01)
	assert_eq(ship.lift_body.collision_layer, Mantis.LAYER_FLOOR, "en haut : un sol")
	# Quelqu'un dessous : elle ne descend pas.
	bravo.global_position = Vector3(14, 0, 1)
	await frames(2)
	assert_eq(ship.lift_problem(alpha), "quelqu'un sous l'ascenseur")
	# Bravo monte dessus, dans la soute, et la fait descendre avec lui.
	bravo.global_position = Vector3(14, Mantis.FLOOR_TOP, 1)
	await frames(2)
	assert_true(ship.on_lift(bravo.global_position + Vector3.UP * 0.3))
	assert_true(ship.set_lift_down(true, bravo), "descend depuis la plateforme")
	await frames_until(func() -> bool: return not ship.lift_moving, 60 * 8)
	assert_true(ship.lift_down)
	assert_lt(bravo.global_position.y, 0.6, "Bravo descendu avec elle")


func test_take_off_needs_team_cargo_and_objectives() -> void:
	_clear_enemies()
	assert_true(ship.extraction)
	assert_eq(ship.take_off_problem(), "tous les opérateurs à bord")
	var spots := [Vector3(2, Mantis.FLOOR_TOP, 3), Vector3(3, Mantis.FLOOR_TOP, 3), Vector3(4, Mantis.FLOOR_TOP, 3)]
	var units := level.get_tree().get_nodes_in_group(&"commandos")
	for i in units.size():
		(units[i] as Node3D).global_position = spots[i]
	await frames(2)
	assert_eq(ship.take_off_problem(), "Sabre dans la soute")
	var sabre := node("NavigationRegion3D/Sabre") as Node3D
	var hexapod := node("NavigationRegion3D/Hexapod") as Node3D
	hexapod.global_position = Vector3(-4, Mantis.FLOOR_TOP, 0)
	sabre.global_position = Vector3(4, Mantis.FLOOR_TOP, -2.5)
	await frames(2)
	assert_eq(ship.take_off_problem(), "objectifs en cours", "la citerne d'abord")
	var fuel := node("NavigationRegion3D/FuelBowser") as SabotageTarget
	fuel.blast(fuel.global_position, 4.0)
	assert_eq(ship.take_off_problem(), "")
	var ended := []
	EventBus.mission_ended.connect(func(ok: bool, _message: String) -> void: ended.append(ok))
	assert_false(ship.engines_running(), "moteurs coupés au sol")
	assert_true(ship.take_off(units[0] as Commando))
	assert_true(ship.engines_running(), "moteurs lancés")
	# L'ascenseur remonte d'abord (il était descendu).
	assert_true(ship.lift_moving, "l'ascenseur remonte")
	assert_lt(ship.stair_out, 1.0, "l'escalier rentre")
	await frames(560)
	assert_false(ship.lift_down)
	assert_eq(ship.stair_out, 0.0, "escalier rentré en vol")
	assert_gt(ship.global_position.y, 3.0, "il décolle")
	assert_gt(sabre.global_position.y, Mantis.FLOOR_TOP + 3.0, "le Sabre part avec lui")
	assert_gt((units[0] as Node3D).global_position.y, Mantis.FLOOR_TOP + 3.0, "l'équipe aussi")
	await frames_until(func() -> bool: return not ended.is_empty(), 900)
	assert_eq(ended, [true], "mission réussie")
	var objectives := level.get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	assert_eq(objectives.status_of("mantis_stolen"), Objectives.Status.DONE)


func test_side_stair_folds_and_unfolds() -> void:
	assert_eq(ship.stair_out, 1.0, "sorti au sol")
	var gangway := ship.get_node(^"Gangway") as StaticBody3D
	assert_eq(gangway.collision_layer, Mantis.LAYER_FLOOR, "on y marche")
	ship.set_stair_out(false)
	await frames(2)
	assert_eq(gangway.collision_layer, 0, "pas pendant la manœuvre")
	await wait_seconds(Mantis.STAIR_TIME + 0.3)
	assert_eq(ship.stair_out, 0.0)
	var stair := ship.get_node(^"StairLanding") as Node3D
	assert_lt(stair.position.y, Mantis.FLOOR_TOP - Mantis.FLOOR_THICKNESS, "rangé sous le plancher")
	assert_lt(stair.position.z, Mantis.HOLD.size.y * 0.5 - 3.0, "à l'intérieur du Mantis")
	assert_false(stair.visible)
	assert_eq((ship.get_node(^"SideDoor") as Node3D).position, Vector3.ZERO, "porte fermée")
	ship.set_stair_out(true, false)
	assert_eq(gangway.collision_layer, Mantis.LAYER_FLOOR, "ressorti")


func test_second_mantis_lands_with_reinforcements() -> void:
	var m7 := node("NavigationRegion3D/Mantis7") as Mantis
	assert_true(m7.is_away, "absent au début")
	assert_false(m7.visible)
	assert_false(m7.contains(m7.to_global(Vector3(0, 1, 0))))
	var radio := []
	EventBus.radio_message.connect(func(text: String) -> void: radio.append(text))
	m7.arrival_left = 1.0
	await frames_until(func() -> bool: return m7.arrived, 60 * 30)
	assert_true(m7.arrived, "posé")
	assert_true(m7.visible)
	assert_eq(m7._spawned.size(), 4, "quatre renforts")
	assert_true(radio.any(func(text: String) -> bool: return text.contains("M-7")), "annoncé par radio")
	await frames_until(func() -> bool: return m7.lift_down and not m7.lift_moving, 60 * 8)
	await frames(60 * 16)  # descendus par l'ascenseur, en route vers leur poste
	var goal := m7.reinforcement_goal()
	for enemy in m7._spawned:
		assert_false(m7.contains(enemy.global_position + Vector3.UP * 0.3), "%s a quitté la soute" % enemy.name)
		assert_lt(enemy.home_position().distance_to(goal), Mantis.POST_SPREAD + 0.1, "%s : poste autour du point visé" % enemy.name)


func test_alarm_brings_the_second_mantis_sooner() -> void:
	var m7 := node("NavigationRegion3D/Mantis7") as Mantis
	assert_gt(m7.arrival_left, Mantis.ALARM_DELAY)
	m7._on_alert_changed(GameState.AlertLevel.ALARM)
	assert_almost_eq(m7.arrival_left, Mantis.ALARM_DELAY, 0.01)


func test_fuel_bowser_completes_its_objective() -> void:
	var objectives := level.get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	var target := node("NavigationRegion3D/FuelBowser") as SabotageTarget
	assert_eq(objectives.status_of("fuel"), Objectives.Status.PENDING)
	target.blast(target.global_position, 4.0)
	assert_eq(objectives.status_of("fuel"), Objectives.Status.DONE)

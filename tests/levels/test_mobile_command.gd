extends LevelTest
## Carte « Centre mobile 07 » : les deux versions du centre de commandement
## (`CommandCenter`), praticables par la navigation, et leurs objectifs.

const MAP := "res://scenes/levels/mobile_command/mobile_command.tscn"
const START := Vector3(-64, 0, 66)

var deployed: CommandCenter
var closed: CommandCenter


func before_each() -> void:
	super()
	await load_level(MAP)
	deployed = node("NavigationRegion3D/CommandCenter07")
	closed = node("NavigationRegion3D/CommandCenter12")


## Point de navigation le plus proche de `to`, et fin du chemin depuis le
## départ des opérateurs : un chemin complet finit sur ce point.
func _reach(to: Vector3) -> Array[Vector3]:
	var map := (level as Node3D).get_world_3d().navigation_map
	var from := NavigationServer3D.map_get_closest_point(map, START)
	var goal := NavigationServer3D.map_get_closest_point(map, to)
	var path := NavigationServer3D.map_get_path(map, from, goal, true)
	var end := path[path.size() - 1] if not path.is_empty() else Vector3.INF
	return [goal, end]


func test_two_versions_of_the_command_center() -> void:
	assert_true(deployed.deployed)
	assert_false(closed.deployed)
	assert_not_null(deployed.ops_room, "salle des opérations sur le pont")
	assert_null(closed.ops_room)
	assert_true(deployed.ops_room.is_in_group(Tower.GROUP))


func test_decks_room_roof_and_balcony_are_reachable() -> void:
	var spots := {
		"pont": Vector3(5, CommandCenter.DECK_TOP, -14),
		"salle": Vector3(10.5, CommandCenter.DECK_TOP, -24),
		"toit": Vector3(12, CommandCenter.DECK_TOP + CommandCenter.OPS_HEIGHT, -21.5),
		"sous le pont": Vector3(5, 0, -14),
		"plateau replié": Vector3(46, CommandCenter.DECK_TOP, 30),
		"coursive": Vector3(45.1, CommandCenter.BALCONY_TOP, 26),
	}
	for name: String in spots:
		var spot: Vector3 = spots[name]
		var reach := _reach(spot)
		assert_lt(absf(reach[0].y - spot.y), 0.6, "%s : navigation à la bonne hauteur" % name)
		assert_lt(reach[1].distance_to(reach[0]), 0.1, "%s : chemin complet depuis le départ" % name)


func test_floor_heights() -> void:
	assert_almost_eq(deployed.floor_at(Vector3(5, 3, -14)), CommandCenter.DECK_TOP, 0.01)
	assert_almost_eq(deployed.floor_at(Vector3(10, 6, -24)), CommandCenter.DECK_TOP + CommandCenter.OPS_HEIGHT, 0.01)
	assert_eq(deployed.floor_at(Vector3(5, 0, 20)), -INF)
	# Centre replié tourné d'un quart de tour : la coursive est à l'ouest.
	assert_almost_eq(closed.floor_at(Vector3(45.1, 5.5, 26)), CommandCenter.BALCONY_TOP, 0.01)


func test_guards_stand_on_the_decks() -> void:
	frames(30)
	assert_gt((node("Enemies/DeckSentry") as Node3D).global_position.y, 2.2)
	assert_gt((node("Enemies/RoofSentry") as Node3D).global_position.y, 5.4)
	assert_gt((node("Enemies/ClosedBalconyGuard") as Node3D).global_position.y, 4.8)


func test_generators_complete_their_objectives() -> void:
	var objectives := level.get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	for spec: Array in [["NavigationRegion3D/CommandCenter07/OpsGenerator", "power_deployed"], ["NavigationRegion3D/CommandCenter12/BedGenerator", "power_closed"]]:
		var target := node(spec[0]) as SabotageTarget
		assert_eq(objectives.status_of(spec[1]), Objectives.Status.PENDING)
		target.blast(target.global_position, 4.0)
		assert_eq(objectives.status_of(spec[1]), Objectives.Status.DONE, spec[1])


# --- Centre mobile en mission (2.16 h) ------------------------------------------

## Écarte les gardes et pose Alpha au poste de manœuvre de `center`.
func _man_the_post(center: CommandCenter) -> Commando:
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		(enemy as Node3D).global_position += Vector3(0, 0, 400)
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = center.to_global(Vector3(-9.5, CommandCenter.DECK_TOP + 0.05, 2.0))
	await frames(20)
	return alpha


func _route_for(center: CommandCenter, length: float) -> Path3D:
	var path := Path3D.new()
	var curve := Curve3D.new()
	var forward := -center.global_basis.x
	for d: float in [-12.0, length * 0.5, length]:
		curve.add_point(center.global_position + forward * d)
	path.curve = curve
	level.add_child(path)
	center.route = center.get_path_to(path)
	return path


func test_command_center_has_real_lamps() -> void:
	for center: CommandCenter in [deployed, closed]:
		var lamps := center.get_node("Lamps")
		var controllers := lamps.find_children("StreetLamp", "StreetLamp", true, false)
		assert_gt(controllers.size(), 3, "lampes gérées comme des lampadaires")
		for controller: StreetLamp in controllers:
			assert_not_null(controller.light)
	assert_true(closed.set_lights(false))
	assert_false(closed.get_node("Lamps").visible, "courant coupé")
	for controller: StreetLamp in closed.get_node("Lamps").find_children("StreetLamp", "StreetLamp", true, false):
		assert_false(controller.is_lit())


func test_transform_needs_an_operator_at_the_post_and_a_clear_deck() -> void:
	assert_eq(closed.transform_problem(), CommandCenter.NO_POST)
	var alpha := await _man_the_post(closed)
	assert_eq(closed.operator_at_post(), alpha)
	assert_eq(closed.transform_problem(), "")
	var bravo := node("Units/Bravo") as Commando
	bravo.global_position = closed.to_global(Vector3(12.0, 0.1, 8.0))
	await frames(5)
	assert_eq(closed.transform_problem(), "quelqu'un sous les flancs")
	bravo.global_position = closed.to_global(Vector3(10.0, CommandCenter.DECK_TOP + 0.05, 0.0))
	await frames(5)
	assert_eq(closed.transform_problem(), "pont occupé : tout le monde au poste de manœuvre")


func test_folded_center_deploys_then_folds_back() -> void:
	var alpha := await _man_the_post(closed)
	assert_true(closed.set_deployed_live(true))
	assert_true(closed.is_busy())
	assert_false(closed.deployed, "encore replié pendant la manœuvre")
	assert_not_null(closed.get_node_or_null("Flanks"))
	await frames_until(func() -> bool: return not closed.is_busy(), 600)
	assert_true(closed.deployed)
	assert_not_null(closed.ops_room, "salle des opérations construite")
	assert_true(closed.is_aboard(closed.to_global(Vector3(0, CommandCenter.DECK_TOP + 0.1, 8.0))), "le pont s'étend sur les flancs")
	assert_true(closed.is_aboard(alpha.global_position), "l'opérateur du poste est resté à bord")
	assert_true(closed.set_deployed_live(false))
	assert_false(closed.deployed, "replié dès le début, les flancs remontent")
	await frames_until(func() -> bool: return not closed.is_busy(), 600)
	assert_null(closed.ops_room)
	assert_false(closed.is_aboard(closed.to_global(Vector3(0, CommandCenter.DECK_TOP + 0.1, 8.0))))


func test_folded_center_rolls_along_its_route_with_its_passengers() -> void:
	var alpha := await _man_the_post(closed)
	assert_eq(closed.roll_problem(), "pas d'itinéraire")
	_route_for(closed, 60.0)
	assert_eq(closed.roll_problem(), "")
	var start := closed.global_position
	var seat := closed.to_local(alpha.global_position)
	assert_true(closed.roll())
	assert_true(closed.travel, "vérins relevés")
	assert_null(closed.get_node_or_null("Stair"), "escaliers du sol remontés")
	await frames_until(func() -> bool: return not closed.is_rolling(), 3000)
	assert_gt(closed.global_position.distance_to(start), 30.0, "il a roulé")
	assert_false(closed.travel, "vérins reposés à l'arrivée")
	assert_not_null(closed.get_node_or_null("Stair"))
	assert_almost_eq(closed.to_local(alpha.global_position).distance_to(seat), 0.0, 0.3, "passager emporté")
	assert_eq(alpha.process_mode, Node.PROCESS_MODE_INHERIT, "et libéré")


func test_deployed_center_cannot_roll_and_halt_stops_it() -> void:
	_route_for(deployed, 60.0)
	assert_eq(deployed.roll_problem(false), "à replier d'abord")
	await _man_the_post(closed)
	_route_for(closed, 80.0)
	assert_true(closed.roll())
	await frames(int(CommandCenter.JACK_TIME * 60.0) + 120)
	assert_true(closed.is_rolling())
	assert_true(closed.halt())
	var at := closed.global_position
	await frames(60)
	assert_almost_eq(closed.global_position.distance_to(at), 0.0, 0.01)
	assert_false(closed.travel)


func test_center_flees_on_alarm() -> void:
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		(enemy as Node3D).global_position += Vector3(0, 0, 400)
	_route_for(closed, 60.0)
	closed.flee_on_alarm = true
	closed.arrival_objective = &"center_gone"
	watch_signals(EventBus)
	GameState.alert_level = GameState.AlertLevel.ALARM
	await frames(30)
	assert_true(closed.is_rolling(), "il part sans opérateur au poste")
	await frames_until(func() -> bool: return not closed.is_rolling(), 3000)
	assert_signal_emitted_with_parameters(EventBus, "objective_completed", [&"center_gone"])


func test_center_state_survives_a_quick_save() -> void:
	await _man_the_post(closed)
	assert_true(closed.set_deployed_live(true))
	await frames_until(func() -> bool: return not closed.is_busy(), 600)
	closed.set_lights(false)
	var data := closed.save_state()
	closed.load_state({"deployed": false, "lights": true, "at": [closed.global_position.x, 0.0, closed.global_position.z, closed.rotation.y]})
	assert_false(closed.deployed)
	closed.load_state(data)
	assert_true(closed.deployed)
	assert_false(closed.lights_on)


func test_command_center_menu_options() -> void:
	var ids := func(center: CommandCenter) -> Array:
		return PlayerController.command_center_options(center).map(func(option: Dictionary) -> StringName: return option["id"])
	assert_eq(ids.call(deployed), [&"fold", &"lights"])
	assert_eq(ids.call(closed), [&"deploy", &"roll", &"lights"])
	assert_false(PlayerController.command_center_options(closed)[0]["enabled"], "personne au poste")
	await _man_the_post(closed)
	assert_true(PlayerController.command_center_options(closed)[0]["enabled"])

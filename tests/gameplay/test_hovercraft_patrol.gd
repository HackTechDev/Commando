extends LevelTest
## Aéroglisseur ennemi en patrouille côtière (`HovercraftPatrol`), sur la
## carte d'essai de l'aéroglisseur.

const MAP := "res://scenes/levels/test_hovercraft/test_hovercraft.tscn"


func _patrol() -> HovercraftPatrol:
	return node("HovercraftPatrol") as HovercraftPatrol


func test_patrol_sails_its_route_with_halts() -> void:
	await load_level(MAP)
	var patrol := _patrol()
	assert_not_null(patrol)
	assert_eq(patrol.path_points().size(), 3)
	assert_false(patrol.is_loop(), "tracé ouvert : va-et-vient")
	assert_eq(patrol.leg, 1, "il part vers le point le plus proche")
	Engine.time_scale = 4.0
	var frame := await frames_until(func() -> bool: return patrol.halt_left > 0.0, 2400)
	var halted := frame >= 0
	Engine.time_scale = 1.0
	assert_true(halted, "halte au point")
	var point := patrol.path_points()[1]
	assert_lt(Vector2(patrol.global_position.x - point.x, patrol.global_position.z - point.z).length(), HovercraftPatrol.ARRIVE + 3.0, "arrêté au point du tracé")
	assert_almost_eq(patrol.global_position.y, HovercraftPatrol.LIFT_HEIGHT, 0.01, "jupe gonflée sur l'eau")
	assert_not_null(Water.at(get_tree(), Vector3(patrol.global_position.x, 0.0, patrol.global_position.z)))


func test_patrol_goes_round_an_obstacle() -> void:
	await load_level(MAP)
	var patrol := _patrol()
	var block := StaticBody3D.new()
	block.collision_layer = 0b10
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 10, 20)
	shape.shape = box
	block.add_child(shape)
	get_tree().current_scene.add_child(block)
	block.global_position = Vector3(45, 5, 115)
	patrol.global_position = Vector3(0, patrol.global_position.y, 125)
	patrol.leg = 2
	patrol.halt_left = 0.0
	patrol._plan_route()
	assert_gt(patrol._route.size(), 2, "route avec des coudes")
	for index in patrol._route.size() - 1:
		var a := Vector2(patrol._route[index].x, patrol._route[index].z)
		var b := Vector2(patrol._route[index + 1].x, patrol._route[index + 1].z)
		var closest := Geometry2D.get_closest_point_to_segment(Vector2(45, 115), a, b)
		assert_gt(closest.distance_to(Vector2(45, 115)), HovercraftPatrol.ROUTE_RADIUS, "route au large de l'obstacle")


func test_patrol_state_is_saved() -> void:
	await load_level(MAP)
	var patrol := _patrol()
	patrol.leg = 2
	patrol.direction = -1
	var data := patrol.save_state()
	patrol.leg = 0
	patrol.direction = 1
	patrol.global_position.x += 30.0
	patrol.load_state(data)
	assert_eq(patrol.leg, 2)
	assert_eq(patrol.direction, -1)
	assert_almost_eq(patrol.global_position.x, float(data["at"][0]), 0.01)


## Opérateur loin de la mer, sur la plage.
func _send_away(unit: Commando) -> void:
	unit.global_position = Vector3(-150, 0, -150)


func _stop(patrol: HovercraftPatrol) -> void:
	patrol.speed = 0.0
	patrol.halt_time = 0.0
	patrol.current_speed = 0.0


func test_day_watch_spots_a_swimmer_ahead_and_alerts_the_coast() -> void:
	await load_level(MAP)
	var patrol := _patrol()
	_stop(patrol)
	var alpha := node("Units/Alpha") as Commando
	var guard := (load("res://scenes/enemies/enemy.tscn") as PackedScene).instantiate() as Enemy
	get_tree().current_scene.add_child(guard)
	guard.global_position = Vector3(0, 0, 10)
	for unit_name: String in ["Bravo", "Charlie"]:
		_send_away(node("Units/" + unit_name) as Commando)
	alpha.global_position = patrol.global_position - patrol.global_basis.z * 60.0
	alpha.global_position.y = 0.0
	await frames(10)
	assert_true(alpha.is_swimming())
	assert_false(patrol.lamp_on(), "de jour, projecteur éteint")
	assert_true(patrol.watches(alpha.global_position), "devant lui, à portée")
	var frame := await frames_until(func() -> bool: return patrol.target == alpha, 240)
	assert_gt(frame, -1, "nageur repéré")
	assert_gt(patrol.hold_left, 0.0, "il le tient")
	assert_ne(guard.state, Enemy.State.PATROL, "garde de la côte alerté")


func test_day_watch_misses_what_is_behind() -> void:
	await load_level(MAP)
	var patrol := _patrol()
	_stop(patrol)
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = patrol.global_position + patrol.global_basis.z * 70.0
	alpha.global_position.y = 0.0
	await frames(10)
	assert_false(patrol.watches(alpha.global_position), "derrière lui, loin de la coque")
	assert_true(patrol.watches(patrol.global_position + patrol.global_basis.x * (HovercraftModel.HALF_BEAM + 3.0)), "tout près du flanc")


func test_night_watch_sees_only_in_the_spot() -> void:
	await load_level(MAP)
	var patrol := _patrol()
	(get_tree().current_scene as LevelRoot).night = true
	_stop(patrol)
	assert_true(patrol.lamp_on(), "la nuit, projecteur allumé")
	var ahead := patrol.global_position - patrol.global_basis.z * 60.0
	var spot := patrol.spot_point()
	assert_true(patrol.watches(spot), "dans la tache")
	assert_false(patrol.watches(spot + patrol.global_basis.x * (HovercraftPatrol.SPOT_RADIUS + 12.0)), "à côté de la tache, rien")
	assert_false(patrol.watches(ahead + patrol.global_basis.x * 30.0), "devant mais dans le noir")


func test_player_craft_on_the_water_is_spotted() -> void:
	await load_level(MAP)
	var patrol := _patrol()
	_stop(patrol)
	var hovercraft := node("NavigationRegion3D/Hovercraft") as Hovercraft
	for unit_name: String in ["Alpha", "Bravo", "Charlie"]:
		_send_away(node("Units/" + unit_name) as Commando)
	hovercraft.global_position = patrol.global_position - patrol.global_basis.z * 80.0
	await frames(2)
	assert_not_null(Water.at(get_tree(), hovercraft.global_position))
	var frame := await frames_until(func() -> bool: return patrol.target == hovercraft, 240)
	assert_gt(frame, -1, "aéroglisseur du joueur repéré")


func test_guns_fire_on_a_spotted_swimmer() -> void:
	await load_level(MAP)
	var patrol := _patrol()
	_stop(patrol)
	var alpha := node("Units/Alpha") as Commando
	for unit_name: String in ["Bravo", "Charlie"]:
		_send_away(node("Units/" + unit_name) as Commando)
	alpha.global_position = patrol.global_position - patrol.global_basis.z * 45.0
	alpha.global_position.y = 0.0
	var frame := await frames_until(func() -> bool: return alpha.health.health < alpha.health.max_health, 900)
	assert_gt(frame, -1, "touché par les tourelles")
	var fired := 0
	for gun in patrol.guns:
		fired += gun.rounds_fired
	assert_gt(fired, 0)
	assert_true(patrol.gun_covers(patrol.guns[0], alpha.global_position), "tourelle : vers l'avant")
	assert_false(patrol.gun_covers(patrol.guns[3], alpha.global_position), "mitrailleuse bâbord : son bord seulement")


func test_unarmed_patrol_holds_fire() -> void:
	await load_level(MAP)
	var patrol := _patrol()
	_stop(patrol)
	patrol.armed = false
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = patrol.global_position - patrol.global_basis.z * 45.0
	alpha.global_position.y = 0.0
	await frames(600)
	assert_eq(patrol.target, alpha, "repéré quand même")
	assert_eq(alpha.health.health, alpha.health.max_health, "pas un coup")


func test_missiles_against_the_player_craft() -> void:
	await load_level(MAP)
	var patrol := _patrol()
	_stop(patrol)
	var hovercraft := node("NavigationRegion3D/Hovercraft") as Hovercraft
	for unit_name: String in ["Alpha", "Bravo", "Charlie"]:
		_send_away(node("Units/" + unit_name) as Commando)
	hovercraft.global_position = patrol.global_position - patrol.global_basis.z * 90.0
	var missiles := patrol.missiles
	var frame := await frames_until(func() -> bool: return patrol.missiles < missiles, 600)
	assert_gt(frame, -1, "missile lancé")
	await frames(300)
	assert_lt(hovercraft.structure, hovercraft.max_structure(), "l'engin du joueur encaisse")


func test_alert_sends_it_to_the_nearest_beach_to_land_its_troops() -> void:
	await load_level(MAP)
	var patrol := _patrol()
	for unit_name: String in ["Alpha", "Bravo", "Charlie"]:
		_send_away(node("Units/" + unit_name) as Commando)
	assert_eq(patrol.nearest_beach(), node("BeachWest"), "plage la plus proche")
	patrol.call_landing(Vector3(-60, 0, -40))
	assert_eq(patrol.landing, HovercraftPatrol.Landing.OFFING)
	Engine.time_scale = 4.0
	var frame := await frames_until(func() -> bool: return patrol.delivered >= patrol.troops, 6000)
	Engine.time_scale = 1.0
	assert_gt(frame, -1, "soldats débarqués")
	assert_almost_eq(patrol.model.ramp_angle, 0.0, 0.01, "rampe abaissée")
	assert_almost_eq(patrol.model.lift, 0.0, 0.01, "échoué, dégonflé")
	var soldier := get_tree().current_scene.find_child(patrol.soldier_name(0), true, false) as Enemy
	assert_not_null(soldier)
	assert_lt(soldier.global_position.z, 0.0, "à terre, au pied de la rampe")


func test_landing_happens_once() -> void:
	await load_level(MAP)
	var patrol := _patrol()
	patrol.delivered = patrol.troops
	patrol.call_landing(Vector3.ZERO)
	assert_eq(patrol.landing, HovercraftPatrol.Landing.NONE, "plus personne à bord")
	patrol.delivered = 0
	patrol.beaches.clear()
	patrol.call_landing(Vector3.ZERO)
	assert_eq(patrol.landing, HovercraftPatrol.Landing.NONE, "sans plage, il reste en mer")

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

extends LevelTest
## Guetteurs liés à l'eau (11.8) : projecteur, patrouille en canot, traces
## mouillées ; sur la carte « Eaux noires ».

const HARBOR := "res://scenes/levels/harbor/harbor.tscn"


func _swimmer(at: Vector3) -> Commando:
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = at
	await wait_physics_frames(10)
	return alpha


func test_searchlight_sweeps_and_spots_a_surface_swimmer_but_not_a_diver() -> void:
	await load_level(HARBOR)
	var light := node("Searchlight") as Searchlight
	assert_true(light.is_lit(), "allumé la nuit")
	var first := light.spot_point()
	await wait_physics_frames(60)
	assert_gt(light.spot_point().distance_to(first), 0.5, "le faisceau balaie")
	var alpha := await _swimmer(light.spot_point())
	assert_true(alpha.toggle_underwater())
	for i in int(Searchlight.DETECT_TIME * 60.0) + 40:
		alpha.global_position = light.spot_point()
		await wait_physics_frames(1)
	assert_eq(GameState.alert_level, GameState.AlertLevel.CALM, "plongeur : rien")
	alpha.toggle_underwater()
	var spotted := await frames_until(func() -> bool:
		if light._locked == null:
			alpha.global_position = light.spot_point()
		return GameState.alert_level == GameState.AlertLevel.ALARM, 300)
	assert_gt(spotted, -1, "nageur en surface : repéré")
	assert_eq(alpha.hint_text(), Searchlight.SPOTTED)
	assert_eq(light._locked, alpha, "le faisceau le suit")


func test_shot_puts_the_searchlight_out() -> void:
	await load_level(HARBOR)
	var light := node("Searchlight") as Searchlight
	var lantern := light.get_node(^"Head/Lantern")
	lantern.call(&"take_shot", 10.0, lantern.global_position, Vector3.ZERO)
	await wait_physics_frames(2)
	assert_true(light.broken)
	assert_false(light.is_lit())
	assert_false((light.get_node(^"Head/Beam") as Light3D).visible)
	var alpha := await _swimmer(light.spot_point())
	await wait_physics_frames(int(Searchlight.DETECT_TIME * 60.0) + 40)
	assert_ne(alpha.hint_text(), Searchlight.SPOTTED, "éteint : il ne repère plus")


func test_boat_patrol_follows_its_path_and_spots_a_surface_swimmer() -> void:
	await load_level(HARBOR)
	var boat := node("Enemies/BoatPatrol") as BoatPatrol
	var start := boat.global_position
	await wait_physics_frames(120)
	assert_almost_eq(boat.global_position.distance_to(start), boat.speed * 2.0, 1.0, "il avance sur son tracé")
	assert_not_null(Water.at(get_tree(), boat.global_position), "sur l'eau")
	var ahead := boat.global_position - boat.global_basis.z * 9.0
	assert_true(boat.watches(ahead), "devant, dans le cône")
	assert_false(boat.watches(boat.global_position + boat.global_basis.z * 9.0), "derrière : hors de vue")
	assert_true(boat.watches(boat.global_position + boat.global_basis.z * 3.0), "tout près : vu")
	var alpha := await _swimmer(ahead + Vector3(0, 0, 6))
	assert_true(alpha.toggle_underwater())
	alpha.global_position = boat.global_position - boat.global_basis.z * 9.0
	await wait_physics_frames(int(BoatPatrol.DETECT_TIME * 60.0) + 60)
	assert_false(boat.is_holding(), "plongeur : rien")
	alpha.toggle_underwater()
	alpha.global_position = boat.global_position - boat.global_basis.z * 9.0
	var spotted := await frames_until(func() -> bool: return boat.is_holding(), 300)
	assert_gt(spotted, -1, "nageur en surface : repéré")
	assert_eq(alpha.hint_text(), BoatPatrol.SPOTTED)
	assert_eq(GameState.alert_level, GameState.AlertLevel.ALARM)


func test_swimmer_leaves_wet_prints_until_dry() -> void:
	await load_level(HARBOR)
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	var wet := WetTracks.wet_of(get_tree())
	assert_not_null(wet, "posées par l'eau de la carte")
	assert_eq(get_tree().get_nodes_in_group(WetTracks.WET_GROUP).size(), 1)
	var alpha := await _swimmer(Vector3(-20, 0, 12))
	assert_false(alpha.is_dripping(), "dans l'eau : pas de traces")
	alpha.move_to(Vector3(-20, 0, 0), true)
	var out := await frames_until(func() -> bool: return alpha.global_position.z < 5.0, 900)
	assert_gt(out, -1)
	assert_true(alpha.is_dripping(), "il ruisselle")
	assert_gt(wet.prints.size(), 2, "traces sur le quai")
	# Sec : plus de traces.
	alpha.stop()
	await wait_physics_frames(int(Water.DRIP_TIME * 60.0) + 30)
	assert_false(alpha.is_dripping())
	var count := wet.prints.size()
	alpha.move_to(Vector3(-22, 0, -6), true)
	await wait_physics_frames(120)
	assert_eq(wet.prints.size(), count, "sec : il ne marque plus")


func test_guard_follows_fresh_wet_prints() -> void:
	await load_level(HARBOR)
	var guard := node("Enemies/GangwaySentry") as Enemy
	var wet := WetTracks.wet_of(get_tree())
	guard.global_position = Vector3(-20, 0, -40)
	guard.rotation.y = PI
	await wait_physics_frames(5)
	for i in 4:
		wet.add_print(guard.global_position + Vector3(0, 0, 3.0 + i * 0.75), 0.0)
	var noticed := await frames_until(func() -> bool: return guard.state == Enemy.State.SUSPICIOUS, 120)
	assert_gt(noticed, -1, "il remarque les traces")
	assert_eq(guard.last_heard, &"tracks")

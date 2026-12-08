extends LevelTest
## Convertible quadrirotor : nacelles basculantes, vol rapide, porte
## d'équipage, potence de corde (`IMPROVEMENTS.md` 10.10).

const CITY := "res://scenes/levels/command_center/command_center.tscn"
const TRACK := "res://scenes/levels/patrol/patrol.tscn"


func _quad() -> TiltrotorModel:
	var model := TiltrotorModel.new()
	model.use_quad_flight()
	add_child_autofree(model)
	return model


func test_nacelles_tilt_with_speed_and_stand_up_near_the_ground() -> void:
	var model := _quad()
	assert_eq(model.quad_pivots.size(), 4, "une nacelle par rotor, sur pivot")
	for k in 120:
		model.update_flight(Vector3(0, 0, -35.0), Vector3.ZERO, 0.0, 20.0, 0.05)
	assert_almost_eq(model.quad_tilt, TiltrotorModel.QUAD_TILT_MAX, 0.5, "couchées à grande vitesse")
	assert_almost_eq(model.quad_pivots[0].rotation.x, -deg_to_rad(model.quad_tilt), 0.001)
	for k in 120:
		model.update_flight(Vector3.ZERO, Vector3.ZERO, 0.0, 20.0, 0.05)
	assert_almost_eq(model.quad_tilt, 0.0, 0.01, "dressées en stationnaire")
	for k in 120:
		model.update_flight(Vector3(0, 0, -35.0), Vector3.ZERO, 0.0, 1.0, 0.05)
	assert_almost_eq(model.quad_tilt, 0.0, 0.01, "dressées près du sol")


func test_rotors_ride_their_nacelles() -> void:
	var model := _quad()
	for i in model.rotors.size():
		assert_true(model.quad_pivots[i].is_ancestor_of(model.rotors[i]), "rotor %d sur sa nacelle" % i)


func test_quad_has_a_crew_door_and_a_hoist_boom() -> void:
	var model := _quad()
	var entry := model.crew_door_entry()
	assert_eq(entry.size(), 2)
	assert_lt(entry[0].x, -TiltrotorModel.CABIN_HALF_WIDTH, "devant la porte, à bâbord")
	assert_almost_eq(entry[1].y, TiltrotorModel.FLOOR, 0.01, "seuil au plancher")
	assert_ne(model.rope_anchor(), Vector3.INF, "la corde pend à la potence")
	assert_eq(model.hover_reference(), model.rope_anchor())
	assert_gt(model.cruise_speed, 0.0, "vol rapide")


func test_fast_flight_lays_the_nacelles_down_and_ends_rope_over_the_point() -> void:
	await load_level(CITY)
	var aircraft := node("NavigationRegion3D/Insertion") as Tiltrotor
	await frames_until(func() -> bool: return aircraft.is_airborne and not aircraft.is_moving, 1200)
	assert_eq(aircraft.fast_fly_problem(), "")
	var target := aircraft.global_position + Vector3(170, 0, -60)
	target.y = 0.0
	assert_true(aircraft.fly_fast_to(target))
	var peak := [0.0]
	await frames_until(func() -> bool:
		peak[0] = maxf(peak[0], aircraft.model.quad_tilt)
		return not aircraft.is_moving, 3000)
	assert_gt(peak[0], 30.0, "nacelles basculées en route")
	assert_almost_eq(aircraft.model.quad_tilt, 0.0, 1.0, "redressées à l'arrivée")
	var foot := aircraft.rope_foot()
	assert_lt(Vector2(foot.x - target.x, foot.z - target.z).length(), 0.6, "corde au-dessus du point")


func test_timed_pickup_keeps_the_rope_where_the_ramp_tip_hung() -> void:
	await load_level(CITY)
	var aircraft := node("NavigationRegion3D/Extraction") as Tiltrotor
	var old := aircraft.global_position + aircraft.global_basis.orthonormalized() * (aircraft.model.ramp_tip_local() * aircraft.frame_scale)
	assert_true(aircraft.call_in())
	await frames_until(func() -> bool: return aircraft.pickup_left > 0.0, 2400)
	await frames(30)
	var foot := aircraft.rope_foot()
	assert_lt(Vector2(foot.x - old.x, foot.z - old.z).length(), 0.3, "corde sur la terrasse, comme avant")


func test_operator_boards_and_leaves_by_the_crew_door() -> void:
	await load_level(TRACK)
	var aircraft := node("NavigationRegion3D/Insertion") as Tiltrotor
	await frames(60)
	assert_true(aircraft.crew_door_open())
	var unit := get_tree().get_nodes_in_group(&"commandos")[0] as Commando
	unit.global_position = aircraft.to_global(Vector3(-9, 0, -9))
	await frames(10)
	assert_true(aircraft.door_is_closer(unit))
	assert_true(aircraft.request_door_board(unit, true))
	await frames_until(func() -> bool: return aircraft.cabin_contains(unit.global_position + Vector3.UP * 0.3), 1500)
	assert_true(aircraft.cabin_contains(unit.global_position + Vector3.UP * 0.3), "à bord par la porte")
	await frames(60)
	var target := aircraft.to_global(Vector3(-10, 0, -4))
	assert_true(aircraft.request_door_exit(unit, target, true))
	await frames_until(func() -> bool: return unit.global_position.distance_to(target) < 1.0, 1500)
	assert_lt(unit.global_position.distance_to(target), 1.0, "sorti par la porte")

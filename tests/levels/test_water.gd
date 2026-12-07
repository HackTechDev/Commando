extends LevelTest
## Eau (`Water`) : gué franchi au ralenti et à grand bruit, eau profonde
## retirée de la navigation ; carte d'essai de l'eau.

const TEST_WATER := "res://scenes/levels/test_water/test_water.tscn"

var _noises: Array = []


func _on_noise(at: Vector3, radius: float, kind: StringName) -> void:
	_noises.append([at, radius, kind])


func after_each() -> void:
	if EventBus.noise_emitted.is_connected(_on_noise):
		EventBus.noise_emitted.disconnect(_on_noise)
	_noises.clear()
	super.after_each()


func test_ford_and_deep_water() -> void:
	var water := Water.new()
	water.size = Vector2(10, 20)
	water.depth = 0.4
	add_child_autofree(water)
	assert_false(water.is_deep(), "gué")
	assert_null(water.get_node_or_null(^"Deep"), "un gué reste navigable")
	assert_true(water.contains(Vector3(4, 0, -9)))
	assert_false(water.contains(Vector3(6, 0, 0)), "hors de la nappe")
	assert_eq(Water.ford_at(get_tree(), Vector3(0, 0, 0)), 0.4)
	assert_eq(Water.ford_at(get_tree(), Vector3(30, 0, 0)), 0.0, "au sec")
	water.depth = 2.0
	await wait_physics_frames(2)
	assert_true(water.is_deep())
	assert_not_null(water.get_node_or_null(^"Deep"), "eau profonde : obstacle de navigation")
	assert_eq(Water.ford_at(get_tree(), Vector3(0, 0, 0)), 0.0, "pas un gué")


func test_deep_water_is_cut_out_of_the_navigation() -> void:
	await load_level(TEST_WATER)
	var map := (level as Node3D).get_world_3d().navigation_map
	var deep := Vector3(0, 0, -40)
	var bank := NavigationServer3D.map_get_closest_point(map, deep)
	assert_gt(absf(bank.x), 8.0, "le point le plus proche est sur la berge")
	var ford := Vector3(0, 0, 0)
	var in_ford := NavigationServer3D.map_get_closest_point(map, ford)
	assert_lt(Vector2(in_ford.x, in_ford.z).length(), 0.5, "le gué est navigable")


func test_operator_wades_slowly_and_loudly() -> void:
	await load_level(TEST_WATER)
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = Vector3(-6, 0, 0)
	await wait_physics_frames(5)
	EventBus.noise_emitted.connect(_on_noise)
	alpha.move_to(Vector3(6, 0, 0), false)
	await wait_physics_frames(60)
	assert_true(alpha.is_wading(), "de l'eau aux jambes")
	assert_almost_eq(alpha._model.position.y, -0.45, 0.05, "enfoncé jusqu'au fond du gué")
	var speed := Vector2(alpha.velocity.x, alpha.velocity.z).length()
	assert_almost_eq(speed, alpha.stats.walk_speed * Water.WADE_SPEED, 0.2, "au ralenti")
	var splashes := _noises.filter(func(noise: Array) -> bool: return noise[2] == &"run" and is_equal_approx(noise[1], Water.WADE_NOISE))
	assert_gt(splashes.size(), 0, "ses pas dans l'eau s'entendent, même au pas")
	var out := await frames_until(func() -> bool: return not alpha.is_wading(), 900)
	assert_gt(out, -1, "il ressort de l'autre côté")
	await wait_physics_frames(30)
	assert_almost_eq(alpha._model.position.y, 0.0, 0.02, "au sec, le modèle remonte")


func test_sabre_fords_the_river() -> void:
	await load_level(TEST_WATER)
	var sabre := node("NavigationRegion3D/Sabre") as Sabre
	var alpha := node("Units/Alpha") as Commando
	assert_true(sabre.request_board(alpha, true))
	var aboard := await frames_until(func() -> bool: return sabre.driver() == alpha, 1200)
	assert_gt(aboard, -1, "conducteur à bord")
	assert_eq(sabre.drive_to(sabre.arrival_point), "")
	var in_ford := await frames_until(func() -> bool: return absf(sabre.global_position.x) < 3.0, 3000)
	assert_gt(in_ford, -1, "il s'engage dans le gué")
	assert_lt(absf(sabre.global_position.z), 8.0, "par le gué, pas par l'eau profonde")
	await wait_physics_frames(40)
	assert_lt(sabre.model.position.y, -0.3, "la caisse dans l'eau")
	var arrived := await frames_until(func() -> bool: return not sabre.is_driving, 3000)
	assert_gt(arrived, -1)
	assert_lt(sabre.global_position.distance_to(sabre.arrival_point), Sabre.ARRIVAL_RADIUS, "sur la rive est")
	assert_almost_eq(sabre.model.position.y, 0.0, 0.05)

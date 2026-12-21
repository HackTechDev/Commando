extends LevelTest
## Colline (`Hill`) et carte d'essai du MRAP : un quartier de petits
## immeubles autour d'une colline, le but au sommet.

const TEST_MRAP := "res://scenes/levels/test_mrap/test_mrap.tscn"


func test_hill_profile() -> void:
	assert_eq(Hill.profile(0.0, 30.0, 8.0, 6.0), 6.0, "replat")
	assert_eq(Hill.profile(8.0, 30.0, 8.0, 6.0), 6.0)
	assert_almost_eq(Hill.profile(19.0, 30.0, 8.0, 6.0), 3.0, 0.01, "mi-pente")
	assert_eq(Hill.profile(30.0, 30.0, 8.0, 6.0), 0.0, "pied")
	assert_eq(Hill.profile(45.0, 30.0, 8.0, 6.0), 0.0)
	var hill := Hill.new()
	hill.radius = 30.0
	hill.plateau = 8.0
	hill.height = 6.0
	assert_lt(hill.max_slope(), 30.0, "sous la pente de la navigation")
	hill.free()


func test_hill_is_ground_facing_up() -> void:
	var hill := Hill.new()
	add_child_autofree(hill)
	await wait_physics_frames(2)
	var body := hill.get_node(^"Body") as StaticBody3D
	assert_eq(body.collision_layer, Hill.LAYER)
	# Un rayon tombé du ciel s'arrête sur la colline, à la hauteur du profil.
	for distance: float in [0.0, 12.0, 22.0]:
		var from := hill.global_position + Vector3(distance, 20.0, 0.0)
		var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 30.0, 1)
		var hit := hill.get_world_3d().direct_space_state.intersect_ray(query)
		assert_false(hit.is_empty(), "sol à %.0f m de l'axe" % distance)
		if not hit.is_empty():
			assert_almost_eq((hit["position"] as Vector3).y, hill.height_at(distance), 0.15)
			assert_gt((hit["normal"] as Vector3).y, 0.8, "face tournée vers le haut")


func test_district_has_buildings_and_a_hill() -> void:
	await load_level(TEST_MRAP)
	var towers := 0
	for child in node("NavigationRegion3D").get_children():
		if child is Tower:
			towers += 1
	assert_gt(towers, 6, "plusieurs petits immeubles")
	var hill := node("NavigationRegion3D/Hill") as Hill
	var mrap := node("NavigationRegion3D/Mrap") as Mrap
	assert_almost_eq(mrap.arrival_point.y, hill.height, 0.01, "but au sommet")
	assert_lt(Vector2(mrap.arrival_point.x - hill.position.x, mrap.arrival_point.z - hill.position.z).length(), hill.plateau)
	# La navigation couvre le sommet.
	var map: RID = level.get_world_3d().navigation_map
	var top := hill.global_position + Vector3.UP * hill.height
	assert_lt(NavigationServer3D.map_get_closest_point(map, top).distance_to(top), 1.0, "sommet navigable")


func test_mrap_climbs_the_hill() -> void:
	await load_level(TEST_MRAP)
	var mrap := node("NavigationRegion3D/Mrap") as Mrap
	var alpha := node("Units/Alpha") as Commando
	var hill := node("NavigationRegion3D/Hill") as Hill
	assert_true(mrap.request_board(alpha, true))
	var aboard := await frames_until(func() -> bool: return mrap.driver() == alpha, 1200)
	assert_gt(aboard, -1, "conducteur à bord")
	assert_eq(mrap.drive_to(mrap.arrival_point), "")
	var climbing := await frames_until(func() -> bool: return mrap.global_position.y > 2.5, 3000)
	assert_gt(climbing, -1, "il gravit la pente")
	assert_gt(mrap.model.rotation.x, 0.15, "nez levé dans la montée")
	var arrived := await frames_until(func() -> bool: return not mrap.is_driving, 1500)
	assert_gt(arrived, -1)
	assert_almost_eq(mrap.global_position.y, hill.height, 0.3, "au sommet")
	assert_lt(mrap.global_position.distance_to(mrap.arrival_point), Sabre.ARRIVAL_RADIUS)

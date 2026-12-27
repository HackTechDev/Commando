extends LevelTest
## Complexe pétrolier : la plateforme et son annexe reliées par une
## passerelle, infiltration en vedette par l'appontement de l'annexe.

const MAP := "res://scenes/levels/oil_rig_complex/oil_rig_complex.tscn"
const LANDING := Vector3(107.0, OilRig.PONTOON_Y, 0.0)
const CONTROL_ROOM := Vector3(-14.0, OilRig.UPPER_Y, -14.0)


func _rig() -> OilRig:
	return node("NavigationRegion3D/OilRig") as OilRig


func _boat() -> PatrolBoat:
	return node("NavigationRegion3D/Vedette") as PatrolBoat


func _freeze_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		(enemy as Node).process_mode = Node.PROCESS_MODE_DISABLED


func _path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var map := level.get_world_3d().navigation_map
	return NavigationServer3D.map_get_path(map, NavigationServer3D.map_get_closest_point(map, from), to, true)


func test_map_holds_the_annex_the_boat_with_the_team_and_the_garrison() -> void:
	await load_level(MAP)
	assert_true(_rig().annex, "annexe")
	assert_not_null(_rig().accommodation, "quartiers d'habitation")
	assert_not_null(_rig().galley, "cantine")
	assert_null(level.find_child("Hovercraft", true, false), "pas d'aéroglisseur")
	await frames(5)
	assert_eq(_boat().seat_of(node("Units/Alpha") as Commando), PatrolBoat.HELM_SEAT, "Alpha à la barre")
	for unit_name in ["Bravo", "Charlie"]:
		assert_gt(_boat().seat_of(node("Units/" + unit_name) as Commando), 0, "%s à bord" % unit_name)
	assert_false(_boat().is_moored(), "au large")
	assert_eq(get_tree().get_nodes_in_group(&"enemies").size(), 23, "vingt-trois gardes")
	var level_info := LevelCatalog.find((level as LevelRoot).level_key())
	var ids := LevelCatalog.objectives_of(level_info).map(func(objective: Dictionary) -> String: return objective["id"])
	for id: String in ["rig_landing", "rig_control", "all_enemies_down", "rig_extracted", "no_operator_lost"]:
		assert_has(ids, id)


func test_annex_points_belong_to_the_rig_levels() -> void:
	await load_level(MAP)
	assert_eq(_rig().level_of(LANDING + Vector3.UP * 0.1), 0, "appontement")
	assert_eq(_rig().level_of(Vector3(80, OilRig.CELLAR_Y + 0.1, -4)), 1, "pont inférieur de l'annexe")
	assert_eq(_rig().level_of(Vector3(80, OilRig.MAIN_Y + 0.1, 0)), 2, "pont principal de l'annexe")
	assert_eq(_rig().level_of(Vector3(49, OilRig.MAIN_Y + 0.1, 0)), 2, "passerelle")
	assert_eq(_rig().all_legs().size(), 8, "huit jambes")


func test_from_the_landing_on_foot_across_the_bridge_to_the_control_room() -> void:
	await load_level(MAP)
	for goal: Vector3 in [Vector3(80, OilRig.CELLAR_Y, -4), Vector3(81, OilRig.MAIN_Y, -10), Vector3(20, OilRig.MAIN_Y, 0), CONTROL_ROOM, Vector3(16, OilRig.PONTOON_Y, 34)]:
		var path := _path(LANDING, goal)
		assert_gt(path.size(), 1, "chemin vers %s" % goal)
		assert_lt(path[path.size() - 1].distance_to(goal), 1.0, "jusqu'au bout (%s)" % goal)


func test_boat_berths_at_the_annex_landing_and_the_team_steps_ashore() -> void:
	await load_level(MAP)
	_freeze_enemies()
	await frames(5)
	var boat := _boat()
	assert_eq(boat.drive_to(LANDING), "", "clic sur l'appontement")
	Engine.time_scale = 4.0
	var arrived := await frames_until(func() -> bool: return not boat.is_driving, 6000)
	Engine.time_scale = 1.0
	assert_gt(arrived, -1, "arrivée")
	assert_true(boat.is_moored(), "amarrée")
	assert_almost_eq(boat.global_position.x, OilRig.ANNEX_LANDING.end.x + PatrolBoatModel.QUAY, 0.1, "bâbord à quai")
	var bravo := node("Units/Bravo") as Commando
	assert_true(boat.dismount(bravo))
	assert_true(OilRig.ANNEX_LANDING.has_point(Vector2(bravo.global_position.x, bravo.global_position.z)), "descendu sur l'appontement")
	var done: Array[StringName] = []
	EventBus.objective_completed.connect(func(id: StringName) -> void: done.append(id))
	await frames(20)
	assert_has(done, &"rig_landing", "débarqué")


func test_grapnels_wait_on_the_landing_and_reach_the_annex_cellar() -> void:
	await load_level(MAP)
	var pickups := level.find_children("Grapnel*", "SupplyPickup", true, false)
	assert_eq(pickups.size(), 2, "deux grappins")
	for pickup in pickups:
		var at := (pickup as Node3D).global_position
		assert_true(OilRig.ANNEX_LANDING.has_point(Vector2(at.x, at.z)), "sur l'appontement")
	var plan := GrapnelRope.plan(level.get_world_3d(), Vector3(103.5, OilRig.PONTOON_Y, -6.0), Vector3(100.8, OilRig.CELLAR_Y, -6.0))
	assert_true(plan["ok"], "de l'appontement au pont inférieur de l'annexe : %s" % plan["reason"])


func test_annex_cellar_fades_the_decks_above() -> void:
	await load_level(MAP)
	_freeze_enemies()
	var alpha := node("Units/Alpha") as Commando
	_boat().release(alpha)
	alpha.global_position = Vector3(80, OilRig.CELLAR_Y, -4)
	await frames(30)
	assert_eq(_rig().cut_level, 1)
	assert_true(_rig().is_hidden_level(2), "ponts principaux effacés, annexe comprise")


func test_opening_cinematic_films_the_boat_approach() -> void:
	var state := (load(MAP) as PackedScene).get_state()
	var names: Array[String] = []
	for i in state.get_node_count():
		names.append(String(state.get_node_path(i)))
	assert_has(names, "./ShipCinematic")
	assert_has(names, "./BoatApproach")
	await load_level(MAP)
	# Sans cinématique (tests) : la vedette reste à sa place.
	assert_null(level.find_child("BoatApproach", false, false))
	assert_almost_eq(_boat().global_position.z, 140.0, 0.01)

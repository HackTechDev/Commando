extends LevelTest
## Aéroglisseur de débarquement : modèle, pont praticable, passerelle,
## pilotage avec sa cargaison.

const MAP := "res://scenes/levels/test_hovercraft/test_hovercraft.tscn"


func _craft() -> Hovercraft:
	return node("NavigationRegion3D/Hovercraft") as Hovercraft


func test_outline_is_a_stadium_with_a_round_bow_and_square_stern() -> void:
	var rim := HovercraftModel.outline(0.0, 200)
	var bow := -INF
	var stern := INF
	var beam := 0.0
	for point in rim:
		bow = maxf(bow, point.x)
		stern = minf(stern, point.x)
		beam = maxf(beam, absf(point.y))
	assert_almost_eq(bow, HovercraftModel.HALF_LENGTH, 0.05)
	assert_almost_eq(stern, -HovercraftModel.HALF_LENGTH, 0.05)
	assert_almost_eq(beam, HovercraftModel.HALF_BEAM, 0.05)
	assert_true(HovercraftModel.inside(0.0, 0.0))
	assert_true(HovercraftModel.inside(-36.0, 0.0), "arrière carré")
	assert_false(HovercraftModel.inside(36.0, 14.0), "étrave arrondie")


func test_model_has_its_main_parts() -> void:
	await load_level(MAP)
	var model := _craft().model as HovercraftModel
	for part: StringName in [&"Hull", &"Ramp", &"HouseR", &"HouseL", &"RoofR", &"RoofL", &"Pad", &"Fans"]:
		assert_true(model.parts.has(part), String(part))
		assert_gt((model.parts[part] as Node3D).find_children("*", "MeshInstance3D", true, false).size(), 0, String(part))
	assert_not_null(_craft().find_child("Radar", true, false))
	assert_not_null(_craft().find_child("RotorR", true, false))
	assert_not_null(model.gun_pivot)


func test_operators_walk_up_the_ramp_to_the_deck_the_pad_and_the_stern() -> void:
	await load_level(MAP)
	var craft := _craft()
	var alpha := node("Units/Alpha") as Commando
	var map := craft.get_world_3d().navigation_map
	var goals: Array[Vector3] = [
		craft.door_point(),
		craft.to_global(HovercraftModel.at(HovercraftModel.PAD_CENTER, 6.0, HovercraftModel.PAD)),
		craft.to_global(HovercraftModel.at(-32.0, -10.0, HovercraftModel.DECK)),
	]
	for goal in goals:
		var path := NavigationServer3D.map_get_path(map, alpha.global_position, goal, true)
		assert_gt(path.size(), 1)
		assert_lt(path[path.size() - 1].distance_to(goal), 1.0, "chemin jusqu'à %s" % goal)


func test_crew_enters_the_bridge_and_its_top_opens() -> void:
	await load_level(MAP)
	var craft := _craft()
	var model := craft.model as HovercraftModel
	var alpha := node("Units/Alpha") as Commando
	var roof := model.parts[&"RoofR"] as Node3D
	assert_true(roof.visible)
	alpha.global_position = craft.door_point() + Vector3(0, 0.2, 0)
	await wait_physics_frames(10)
	assert_true(craft.request_board(alpha, false))
	var seated := await frames_until(func() -> bool: return alpha.riding == craft, 300)
	assert_gt(seated, -1)
	assert_eq(craft.seat_of(alpha), Hovercraft.HELM_SEAT)
	await wait_physics_frames(5)
	assert_false(roof.visible, "haut de la passerelle effacé")
	assert_true((model.parts[&"RoofL"] as Node3D).visible)
	assert_true(craft.dismount(alpha))
	await wait_physics_frames(5)
	assert_true(roof.visible)
	assert_true(craft.is_aboard(alpha.global_position), "il redescend sur le pont")


func test_it_sails_with_its_cargo_and_drops_the_ramp_on_arrival() -> void:
	await load_level(MAP)
	var craft := _craft()
	var mrap := node("NavigationRegion3D/Mrap") as Mrap
	var dap := node("NavigationRegion3D/Dap") as Tiltrotor
	var alpha := node("Units/Alpha") as Commando
	var bravo := node("Units/Bravo") as Commando
	assert_true(craft.is_aboard(mrap.global_position))
	assert_true(craft.is_aboard(dap.global_position))
	assert_ne(craft.drive_to(Vector3(0, 0, 60)), "", "personne aux commandes")
	assert_true(craft.seat(alpha))
	bravo.global_position = craft.to_global(HovercraftModel.at(28.0, 0.0, HovercraftModel.DECK + 0.2))
	await wait_physics_frames(10)
	var mrap_place := craft.to_local(mrap.global_position)
	var dap_place := craft.to_local(dap.global_position)
	var bravo_place := craft.to_local(bravo.global_position)
	assert_true(craft.ramp_down())
	assert_eq(craft.drive_to(Vector3(0, 0, 60)), "")
	Engine.time_scale = 4.0
	var raised := await frames_until(func() -> bool: return craft.global_position.z > 5.0, 1200)
	assert_gt(raised, -1, "il part")
	assert_false(craft.ramp_down(), "rampe relevée en route")
	var arrived := await frames_until(func() -> bool: return not craft.is_driving, 3000)
	assert_gt(arrived, -1)
	var lowered := await frames_until(func() -> bool: return craft.ramp_down(), 600)
	Engine.time_scale = 1.0
	assert_gt(lowered, -1, "rampe abaissée à l'arrêt")
	assert_gt(craft.global_position.z, 50.0)
	assert_lt(craft.to_local(mrap.global_position).distance_to(mrap_place), 0.1, "MRAP emporté")
	assert_lt(craft.to_local(dap.global_position).distance_to(dap_place), 0.1, "hélicoptère emporté")
	assert_lt(craft.to_local(bravo.global_position).distance_to(bravo_place), 0.5, "piéton emporté")
	assert_eq(bravo.process_mode, Node.PROCESS_MODE_INHERIT, "il reprend la main")


func test_bullets_barely_scratch_it() -> void:
	await load_level(MAP)
	var craft := _craft()
	craft.take_shot(50.0, craft.global_position, Vector3.ZERO)
	assert_almost_eq(craft.structure, Hovercraft.HOVER_STRUCTURE - 50.0 * Hovercraft.BULLET_SHARE, 0.01)


func test_mrap_drives_down_the_ramp_and_back_up() -> void:
	await load_level(MAP)
	var mrap := node("NavigationRegion3D/Mrap") as Sabre
	var unit := node("Units/Alpha") as Commando
	assert_true(mrap.seat(unit))
	assert_eq(mrap.drive_to(Vector3(8, 0, -70)), "")
	await frames_until(func() -> bool: return not mrap.is_driving, 2400)
	assert_almost_eq(mrap.global_position.y, 0.0, 0.1, "sur la plage")
	assert_lt(mrap.global_position.distance_to(Vector3(8, 0, -70)), 3.0)
	assert_eq(mrap.drive_to(Vector3(0, HovercraftModel.DECK, -5)), "")
	await frames_until(func() -> bool: return not mrap.is_driving, 3000)
	assert_almost_eq(mrap.global_position.y, HovercraftModel.DECK, 0.1, "remonté sur le pont")
	assert_true(_craft().is_aboard(mrap.global_position))


func test_it_does_not_leave_with_someone_on_the_ramp() -> void:
	await load_level(MAP)
	var craft := _craft()
	var pilot := node("Units/Alpha") as Commando
	var walker := node("Units/Bravo") as Commando
	assert_true(craft.seat(pilot))
	walker.global_position = craft.to_global(HovercraftModel.at(42.0, 0.0, 3.8))
	await frames(5)
	assert_true(craft.ramp_occupied())
	assert_eq(craft.drive_problem(), "quelqu'un sur la rampe")


func test_gunship_takes_off_from_the_pad_and_lands_back_on_it() -> void:
	await load_level(MAP)
	var craft := _craft()
	var dap := node("NavigationRegion3D/Dap") as Tiltrotor
	var team := get_tree().get_nodes_in_group(&"commandos")
	for i in team.size():
		(team[i] as Commando).global_position = dap.cabin_point(i)
	await frames(30)
	assert_true(dap.rise(), dap.rise_problem())
	await frames_until(func() -> bool: return dap.is_airborne and not dap.is_moving, 2400)
	assert_true(dap.fly_to(Vector3(30, 0, -70)))
	await frames_until(func() -> bool: return not dap.is_moving, 2400)
	assert_true(dap.fly_to(craft.to_global(Vector3(4, HovercraftModel.PAD, 6))))
	await frames_until(func() -> bool: return not dap.is_moving, 2400)
	var spot := craft.pad_spot()
	assert_lt(Vector2(dap.global_position.x - spot.x, dap.global_position.z - spot.z).length(), 0.5, "centré sur l'hélipont")
	assert_eq(dap.land_problem(), "")
	assert_true(dap.land())
	await frames_until(func() -> bool: return not dap.is_airborne and not dap.is_moving, 2400)
	assert_almost_eq(dap.global_position.y, HovercraftModel.PAD, 0.1, "apponté")


func test_it_finds_its_way_round_an_obstacle() -> void:
	await load_level(MAP)
	var craft := _craft()
	var wall := StaticBody3D.new()
	wall.collision_layer = 2
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(50, 10, 10)
	shape.shape = box
	wall.add_child(shape)
	add_child_autofree(wall)
	wall.global_position = Vector3(0, 5, -85)
	await frames(3)
	assert_true(craft.seat(node("Units/Alpha") as Commando))
	assert_eq(craft.drive_to(Vector3(0, 0, -135)), "")
	assert_gt(craft._path.size(), 2, "route coudée autour du mur")
	await frames_until(func() -> bool: return not craft.is_driving, 6000)
	assert_lt(craft.global_position.distance_to(Vector3(0, 0, -135)), 6.0, "arrivé derrière le mur")


func test_it_inflates_gathers_speed_slowly_and_settles_back() -> void:
	await load_level(MAP)
	var craft := _craft()
	var mrap := node("NavigationRegion3D/Mrap") as Node3D
	assert_true(craft.seat(node("Units/Alpha") as Commando))
	assert_eq(craft.drive_to(Vector3(40, 0, 130)), "")
	await frames_until(func() -> bool: return absf(craft._speed) > 0.2, 1200)
	assert_almost_eq(craft.global_position.y, Hovercraft.LIFT_HEIGHT, 0.02, "jupe gonflée : il se soulève")
	assert_almost_eq(mrap.global_position.y, HovercraftModel.DECK + Hovercraft.LIFT_HEIGHT, 0.05, "la cargaison monte avec lui")
	assert_almost_eq(craft.model.lift, 1.0, 0.01)
	await frames(60)
	assert_lt(absf(craft._speed), Hovercraft.HOVER_SPEED * 0.6, "pas à pleine vitesse en une seconde")
	await frames_until(func() -> bool: return not craft.is_driving, 6000)
	assert_true(craft.is_settling(), "il finit sa course sur son élan")
	assert_false(craft.dismount(node("Units/Alpha") as Commando), "on ne descend pas avant l'arrêt")
	await frames_until(func() -> bool: return not craft.is_settling(), 1200)
	assert_almost_eq(craft.global_position.y, 0.0, 0.01, "dégonflé : reposé")
	assert_almost_eq(mrap.global_position.y, HovercraftModel.DECK, 0.05)
	assert_lt(craft.global_position.distance_to(Vector3(40, 0, 130)), 5.0)


func test_it_backs_up_to_a_near_point_behind_and_pivots_for_a_far_one() -> void:
	await load_level(MAP)
	var craft := _craft()
	assert_true(craft.seat(node("Units/Alpha") as Commando))
	assert_eq(craft.drive_to(Vector3(0, 0, 40)), "")
	await frames_until(func() -> bool: return craft._speed < -0.5, 1200)
	assert_lt(craft._speed, 0.0, "marche arrière")
	assert_almost_eq(craft.global_rotation.y, 0.0, 0.05, "sans se retourner")
	await frames_until(func() -> bool: return not craft.is_driving and not craft.is_settling(), 6000)
	assert_lt(craft.global_position.distance_to(Vector3(0, 0, 40)), 5.0)
	# Loin derrière : il pivote sur place avant d'avancer.
	var before := craft.global_position
	assert_eq(craft.drive_to(Vector3(0, 0, 150)), "")
	await frames_until(func() -> bool: return absf(wrapf(craft.global_rotation.y, -PI, PI)) > 2.0, 3000)
	assert_lt(craft.global_position.distance_to(before + Vector3.UP * Hovercraft.LIFT_HEIGHT), 3.0, "pivot sur place")


func test_rudders_turn_and_fans_spool_up() -> void:
	var model := HovercraftModel.new()
	add_child_autofree(model)
	assert_eq(model._rudders.size(), 6, "trois gouvernails par hélice")
	model.rudder = 2.0
	assert_almost_eq(model._rudders[0].rotation.y, HovercraftModel.RUDDER_MAX, 0.001, "braquage borné")
	model.running = true
	model.throttle = 1.0
	model._process(0.5)
	assert_gt(model.fan_speed, 0.0)
	assert_lt(model.fan_speed, 0.5, "les hélices montent en régime peu à peu")
	model.lift = 1.0
	assert_gt(model._skirt.scale.y, 1.0, "jupe étirée jusqu'au sol")


func test_boarding_from_port_takes_the_port_bridge() -> void:
	await load_level(MAP)
	var craft := _craft()
	var unit := node("Units/Alpha") as Commando
	unit.global_position = craft.to_global(HovercraftModel.at(12.0, -4.0, HovercraftModel.DECK))
	await frames(10)
	assert_lt(craft.nearest_side(unit.global_position), 0.0)
	assert_true(craft.request_board(unit, true))
	await frames_until(func() -> bool: return unit.riding == craft, 1500)
	assert_true(Hovercraft.PORT_SEATS.has(craft.seat_of(unit)), "place de la passerelle bâbord")
	assert_true(craft.dismount(unit))
	assert_lt(craft.to_local(unit.global_position).x, 0.0, "il ressort par la porte bâbord")


func test_operator_walks_into_a_bridge_and_its_roof_opens() -> void:
	await load_level(MAP)
	var craft := _craft()
	var unit := node("Units/Alpha") as Commando
	unit.global_position = craft.to_global(HovercraftModel.at(20.0, 0.0, HovercraftModel.DECK))
	await frames(10)
	var inside := craft.to_global(HovercraftModel.at(9.0, 10.0, HovercraftModel.DECK))
	unit.move_to(inside, false)
	await frames_until(func() -> bool: return craft.in_bridge(unit.global_position, 1.0), 2400)
	assert_true(craft.in_bridge(unit.global_position, 1.0), "entré à pied par la porte")
	await frames(3)
	assert_false((craft.model.parts[&"RoofR"] as Node3D).visible, "toit effacé")
	assert_true((craft.model.parts[&"RoofL"] as Node3D).visible)


func test_weapon_posts_and_roof_missiles() -> void:
	await load_level(MAP)
	var craft := _craft()
	var unit := node("Units/Alpha") as Commando
	assert_true(craft.seat(unit, 2))
	var labels := PlayerController.sabre_options(craft, unit).map(func(option: Dictionary) -> String: return option["label"])
	for label: String in ["Tourelle bâbord", "Mitrailleuse tribord", "Mitrailleuse bâbord", "Missile antichar (%d)" % Hovercraft.HOVER_MISSILES]:
		assert_true(labels.has(label), label)
	for post in Hovercraft.POST_SEATS:
		assert_true(craft.move_seat(unit, post), "poste %d" % post)
		assert_eq(craft.side_gun_of(unit), Hovercraft.POST_SEATS.find(post))
		assert_true(craft.set_side_firing(unit, true))
		assert_true(craft.set_side_firing(unit, false))
	assert_eq(craft.fire_missile(unit, craft.global_position + Vector3(40, 0, -60)), "")
	await frames_until(func() -> bool: return craft.missiles < Hovercraft.HOVER_MISSILES, 600)
	assert_eq(craft.missiles, Hovercraft.HOVER_MISSILES - 1)


func test_ramp_is_raised_and_lowered_from_the_menu() -> void:
	await load_level(MAP)
	var craft := _craft()
	var pilot := node("Units/Alpha") as Commando
	assert_true(craft.seat(pilot, Hovercraft.HELM_SEAT))
	assert_true(craft.set_ramp(false))
	await frames_until(func() -> bool: return craft.ramp_up(), 600)
	assert_true(craft.ramp_up())
	assert_eq(craft._ramp_body.collision_layer, 0, "plus un sol")
	assert_true(craft.set_ramp(true))
	await frames_until(func() -> bool: return craft.ramp_down(), 600)
	assert_eq(craft._ramp_body.collision_layer, Hovercraft.LAYER_FLOOR)


func test_a_charge_on_a_fan_destroys_it_and_the_craft_only_turns_one_way() -> void:
	await load_level(MAP)
	var craft := _craft()
	assert_true(craft.seat(node("Units/Alpha") as Commando, Hovercraft.HELM_SEAT))
	craft.blast(craft.to_global(HovercraftModel.at(HovercraftModel.FAN_AT, HovercraftModel.FAN_SIDE, HovercraftModel.FAN_HEIGHT)), 3.0)
	assert_eq(craft.fans_out, [true, false] as Array[bool])
	assert_almost_eq(craft._top_speed(), Hovercraft.HOVER_SPEED * Hovercraft.ONE_FAN_SPEED, 0.01)
	# Point à gauche : il ne peut virer qu'à droite, vers l'hélice morte.
	assert_eq(craft.drive_to(craft.to_global(Vector3(-80, 0, -20))), "")
	await frames_until(func() -> bool: return absf(craft.global_rotation.y) > 0.3, 2400)
	assert_lt(craft.global_rotation.y, 0.0, "il part à droite")
	craft.blast(craft.to_global(HovercraftModel.at(HovercraftModel.FAN_AT, -HovercraftModel.FAN_SIDE, HovercraftModel.FAN_HEIGHT)), 3.0)
	await frames_until(func() -> bool: return not craft.is_driving, 600)
	assert_eq(craft.drive_problem(), "hélices détruites")
	assert_true(craft.is_immobilized())


func test_torn_skirt_strands_it_ashore_and_completes_the_sabotage() -> void:
	await load_level(MAP)
	var craft := _craft()
	craft.objective_id = &"craft_sabotaged"
	watch_signals(EventBus)
	assert_true(craft.seat(node("Units/Alpha") as Commando, Hovercraft.HELM_SEAT))
	craft.blast(craft.to_global(Vector3(HovercraftModel.HALF_BEAM + 0.5, 1.0, 0.0)), 3.0)
	assert_true(craft.skirt_torn())
	assert_eq(craft.drive_problem(), "jupe crevée : échoué")
	assert_signal_emitted_with_parameters(EventBus, "objective_completed", [&"craft_sabotaged"])


func test_bullets_wear_the_skirt_and_a_deck_blast_starts_a_fire() -> void:
	await load_level(MAP)
	var craft := _craft()
	craft.take_shot(100.0, craft.to_global(Vector3(16.0, 2.0, 0.0)), Vector3.ZERO)
	assert_almost_eq(craft.skirt_damage, 100.0 * Hovercraft.SKIRT_BULLET / Hovercraft.SKIRT_HEALTH, 0.001)
	var before := craft.structure
	craft.blast(craft.to_global(Vector3(0.0, HovercraftModel.DECK, -30.0)), 3.0)
	assert_true(craft.on_fire())
	var after := craft.structure
	await frames(120)
	assert_lt(craft.structure, after, "le feu ronge la structure")
	assert_lt(after, before)


func test_slow_mode_is_quieter() -> void:
	await load_level(MAP)
	var craft := _craft()
	assert_almost_eq(craft.noise_radius(), Hovercraft.LOUD_NOISE, 0.01)
	assert_true(craft.set_slow(true))
	assert_almost_eq(craft.noise_radius(), Hovercraft.SLOW_NOISE, 0.01)
	assert_almost_eq(craft._top_speed(), Hovercraft.SLOW_SPEED, 0.01)


func test_enemy_landing_craft_beaches_unloads_and_leaves() -> void:
	await load_level(MAP)
	var exits: Array[Vector3] = []
	var boat := EnemyLandingCraft.dispatch(node("NavigationRegion3D"), Transform3D(Basis.IDENTITY, Vector3(70, 0, -5)), func(points: Array[Vector3]) -> void: exits.append_array(points))
	assert_gt(boat.global_position.z, 150.0, "il part du large")
	boat._trip.custom_step(2.0 * EnemyLandingCraft.APPROACH_DISTANCE / EnemyLandingCraft.APPROACH_SPEED + EnemyLandingCraft.LIFT_TIME + EnemyLandingCraft.RAMP_TIME + 0.5)
	assert_eq(exits.size(), 1, "rampe abaissée : les soldats sortent")
	assert_almost_eq(boat.global_position.z, -5.0, 0.1)
	assert_almost_eq(exits[0].z, -5.0 - HovercraftModel.RAMP_TIP - EnemyLandingCraft.EXIT_AHEAD, 0.1)
	boat.blast(boat.global_position + Vector3(0, 3, 0), 3.0)
	assert_true(boat.destroyed)


func test_markings_lights_and_details() -> void:
	var model := HovercraftModel.new()
	model.paint = HovercraftModel.Paint.CAMO
	model.hull_number = "417"
	add_child_autofree(model)
	var number := model.find_child("HullNumberR", true, false) as Label3D
	assert_not_null(number)
	assert_eq(number.text, "417")
	assert_not_null(model._m_hull.albedo_texture, "camouflage")
	assert_false(model._nav_lights.visible, "feux éteints par défaut")
	model.lights_on = true
	model.pad_lit = true
	assert_true(model._nav_lights.visible)
	assert_true(model._pad_lights.visible)
	assert_not_null(model._pad_lights.find_child("PadLamp", true, false))


func test_test_map_has_its_own_objectives() -> void:
	await load_level(MAP)
	var craft := _craft()
	watch_signals(EventBus)
	assert_true(craft.seat(node("Units/Alpha") as Commando, Hovercraft.HELM_SEAT))
	await frames(40)
	assert_signal_emitted_with_parameters(EventBus, "objective_completed", [&"hover_helm"])
	assert_eq(craft.drive_to(Vector3(30, 0, 120)), "")
	await frames_until(func() -> bool: return not craft.is_driving and not craft.is_settling(), 8000)
	assert_true(craft.on_water())
	assert_signal_emitted_with_parameters(EventBus, "objective_completed", [&"hover_sail"])


func test_operator_walks_the_deck_under_way() -> void:
	await load_level(MAP)
	var craft := _craft()
	var bravo := node("Units/Bravo") as Commando
	var deck := HovercraftModel.DECK
	bravo.global_position = craft.to_global(Vector3(6, deck + 0.05, -8))
	assert_true(craft.seat(node("Units/Alpha") as Commando, Hovercraft.HELM_SEAT))
	await frames(30)
	assert_eq(craft.drive_to(Vector3(30, 0, 140)), "")
	await frames(120)
	assert_eq(Hovercraft.carrying_walker(bravo), craft, "emporté à pied")
	bravo.move_to(craft.to_global(Vector3(-6, deck, 14)), false)
	assert_true(craft.is_walking_on_deck(bravo))
	await frames_until(func() -> bool: return not craft.is_walking_on_deck(bravo), 1500)
	assert_true(craft.is_driving, "arrivé avant la fin du trajet")
	var local := craft.to_local(bravo.global_position)
	assert_almost_eq(local.x, -6.0, 0.2)
	assert_almost_eq(local.z, 14.0, 0.2)


func test_deck_walk_stays_aboard_and_off_obstacles() -> void:
	await load_level(MAP)
	var craft := _craft()
	var deck := HovercraftModel.DECK
	assert_true(craft.deck_free(Vector3(-6, deck, 14), false))
	assert_false(craft.deck_free(Vector3(0, deck, 80), false), "hors du contour")
	assert_false(craft.deck_free(Vector3(HovercraftModel.PAD_HALF + 2.0, HovercraftModel.PAD, -HovercraftModel.PAD_CENTER), true), "hors de l'hélipont")
	var bravo := node("Units/Bravo") as Commando
	bravo.global_position = craft.to_global(Vector3(6, deck + 0.05, -8))
	assert_true(craft.seat(node("Units/Alpha") as Commando, Hovercraft.HELM_SEAT))
	await frames(30)
	assert_eq(craft.drive_to(Vector3(30, 0, 140)), "")
	await frames(60)
	assert_false(craft.walk_on_deck(bravo, craft.to_global(Vector3(60, deck, 0)), false), "pas par-dessus bord")


# --- Pont vivant en route (12.9) ------------------------------------------------

## Bravo et Charlie sur le pont avant, Alpha à la barre, engin parti vers
## le large au régime lent. Renvoie [bravo, charlie].
func _under_way(craft: Hovercraft) -> Array[Commando]:
	var deck := HovercraftModel.DECK
	var bravo := node("Units/Bravo") as Commando
	var charlie := node("Units/Charlie") as Commando
	bravo.global_position = craft.to_global(Vector3(3, deck + 0.05, -12))
	charlie.global_position = craft.to_global(Vector3(-3, deck + 0.05, -12))
	assert_true(craft.seat(node("Units/Alpha") as Commando, Hovercraft.HELM_SEAT))
	await frames(30)
	craft.set_slow(true)
	assert_eq(craft.drive_to(Vector3(0, 0, 150)), "")
	await frames(90)
	return [bravo, charlie]


func _deck_enemy(craft: Hovercraft, local: Vector3, armed: bool) -> Enemy:
	var foe := (load("res://scenes/enemies/enemy.tscn") as PackedScene).instantiate() as Enemy
	foe.stationary = true
	foe.armed = armed
	level.add_child(foe)
	foe.global_position = craft.to_global(local)
	return foe


func test_carried_walkers_stay_active() -> void:
	await load_level(MAP)
	var craft := _craft()
	var team := await _under_way(craft)
	assert_eq(team[0].deck_of, craft)
	assert_eq(team[0].process_mode, Node.PROCESS_MODE_INHERIT, "ni figé ni désactivé")
	var seat := craft.to_local(team[0].global_position)
	await frames(120)
	assert_almost_eq(craft.to_local(team[0].global_position).distance_to(seat), 0.0, 0.05, "il suit le pont")
	await frames_until(func() -> bool: return not craft.is_under_way(), 6000)
	await frames(10)
	assert_null(team[0].deck_of, "libéré à l'arrêt")


func test_walker_takes_the_stairs_to_the_pad_under_way() -> void:
	await load_level(MAP)
	var craft := _craft()
	var team := await _under_way(craft)
	var route := craft.deck_route(craft.to_local(team[0].global_position), Vector3(7, HovercraftModel.PAD, 4))
	assert_gt(route.size(), 3, "par un escalier")
	team[0].move_to(craft.to_global(Vector3(7, HovercraftModel.PAD, 4)), true)
	assert_true(craft.is_walking_on_deck(team[0]))
	await frames_until(func() -> bool: return not craft.is_walking_on_deck(team[0]), 1500)
	assert_true(craft.is_driving, "arrivé avant la fin du trajet")
	assert_almost_eq(craft.to_local(team[0].global_position).y, HovercraftModel.PAD, 0.1)
	team[0].move_to(craft.to_global(Vector3(3, HovercraftModel.DECK, -12)), true)
	await frames_until(func() -> bool: return not craft.is_walking_on_deck(team[0]), 1500)
	assert_almost_eq(craft.to_local(team[0].global_position).y, HovercraftModel.DECK, 0.1, "et redescendu")


func test_operator_fires_from_the_deck_under_way() -> void:
	await load_level(MAP)
	var craft := _craft()
	var foe := _deck_enemy(craft, Vector3(-3, HovercraftModel.DECK + 0.05, -5), false)
	var team := await _under_way(craft)
	assert_eq(foe.carried_by, craft)
	assert_lt(craft.steadiness(), 1.0, "précision réduite en route")
	assert_eq(team[1].steadiness(), craft.steadiness())
	team[1].attack(foe, false)
	await frames_until(func() -> bool: return foe.is_dead, 900)
	assert_true(foe.is_dead)
	assert_true(craft.is_under_way())
	# Tout autre ordre attend l'arrêt.
	team[1].throw_grenade(craft.to_global(Vector3(0, HovercraftModel.DECK, 5)))
	assert_eq(team[1].hint_text(), "En route : déplacement et tir seulement")


func test_enemy_carried_on_the_deck_fights_from_his_place() -> void:
	await load_level(MAP)
	var craft := _craft()
	var foe := _deck_enemy(craft, Vector3(3, HovercraftModel.DECK + 0.05, 0), true)
	foe.look_at(craft.to_global(Vector3(3, HovercraftModel.DECK + 0.05, -12)))
	var team := await _under_way(craft)
	var seat := craft.to_local(foe.global_position)
	var before := team[0].health.health
	await frames_until(func() -> bool: return team[0].health.health < before or team[0].is_dead, 900)
	assert_lt(team[0].health.health, before, "l'opérateur emporté est vu et touché")
	assert_true(craft.is_under_way())
	assert_almost_eq(craft.to_local(foe.global_position).distance_to(seat), 0.0, 0.2, "le garde reste à sa place")


func test_boarding_the_mrap_and_the_bridge_under_way() -> void:
	await load_level(MAP)
	var craft := _craft()
	var mrap := node("NavigationRegion3D/Mrap") as Sabre
	var team := await _under_way(craft)
	var charlie := team[1]
	assert_true(mrap.request_board(charlie, true))
	await frames_until(func() -> bool: return charlie.riding == mrap, 900)
	assert_eq(charlie.riding, mrap)
	assert_null(charlie.deck_of)
	assert_true(mrap.dismount(charlie))
	assert_eq(charlie.deck_of, craft, "redevenu piéton du pont")
	assert_true(charlie.visible)
	assert_almost_eq(craft.to_local(charlie.global_position).y, HovercraftModel.DECK, 0.1)
	assert_true(craft.request_board(charlie, true))
	await frames_until(func() -> bool: return charlie.riding == craft, 900)
	assert_eq(charlie.riding, craft)
	assert_true(craft.dismount(charlie), "on sort de la passerelle en route")
	assert_eq(charlie.deck_of, craft)
	assert_true(craft.is_under_way())


func test_standing_at_the_rail_exposes_and_frees_the_shot() -> void:
	await load_level(MAP)
	var craft := _craft()
	var team := await _under_way(craft)
	var bravo := team[0]
	assert_false(craft.at_rail(bravo), "au milieu du pont")
	assert_eq(bravo.sight_exclusions().size(), 0)
	bravo.move_to(craft.to_global(Vector3(12.6, HovercraftModel.DECK, -24)), true)
	await frames_until(func() -> bool: return not craft.is_walking_on_deck(bravo), 1500)
	assert_true(craft.at_rail(bravo), "au pavois")
	assert_true(bravo.fires_over_rail())
	assert_gt(bravo.sight_exclusions().size(), 0, "la coque ne compte plus, dans les deux sens")
	bravo.posture = SoldierModel.Posture.CROUCHED
	assert_false(bravo.fires_over_rail(), "accroupi derrière le pavois : à couvert")
	assert_eq(bravo.sight_exclusions().size(), 0)


# --- Relief des plages (12.10) -------------------------------------------------

func test_craft_reads_the_relief() -> void:
	await load_level(MAP)
	var craft := _craft()
	var dune := node("NavigationRegion3D/Dune") as Dune
	assert_lt(dune.max_slope(), rad_to_deg(atan(Hovercraft.MAX_GRADE)), "dune franchissable")
	assert_almost_eq(craft.ground_at(dune.global_position), dune.height, 0.1)
	assert_false(craft.too_steep(dune.global_position + Vector3(0, 0, 8)), "pente douce")
	assert_true(craft.too_steep(Vector3(96, 0, -70)), "pied de la falaise")
	assert_false(craft.too_steep(Vector3(0, 0, -100)), "sol plat")
	assert_false(craft.on_map(Vector3(400, 0, 0)), "hors de la carte")


func test_craft_climbs_a_dune_and_refuses_a_cliff() -> void:
	await load_level(MAP)
	var craft := _craft()
	assert_true(craft.seat(node("Units/Alpha") as Commando, Hovercraft.HELM_SEAT))
	await frames(20)
	assert_eq(craft.drive_to(Vector3(120, 0, -70)), Hovercraft.TOO_STEEP, "replat de la falaise")
	assert_eq(craft.drive_to(Vector3(-100, 0, -60)), "")
	await frames_until(func() -> bool: return not craft.is_under_way(), 6000)
	assert_gt(craft.global_position.y, 1.0, "posé sur la dune")
	assert_almost_eq(craft.global_position.x, -100.0, 3.0)
	assert_false(craft.is_wrecked)


func test_hedgehogs_close_the_beach_until_breached() -> void:
	await load_level(MAP)
	var craft := _craft()
	var hogs := node("NavigationRegion3D/Hedgehogs") as BeachObstacle
	var spot := hogs.global_position
	var exclude := craft._route_exclusions()
	assert_false(CraftRoute.disc_clear(craft, spot, Hovercraft.ROUTE_RADIUS, 0.4, 12.0, exclude), "rangée fermée")
	assert_false(hogs.is_breached())
	Explosion.detonate(level, spot + Vector3(0, 0.5, 30), 4.0, 100.0, 20.0)
	await frames(3)
	assert_false(hogs.is_breached(), "trop loin")
	Explosion.detonate(level, spot + Vector3(0, 0.5, 1), 4.0, 100.0, 20.0)
	await frames(3)
	assert_true(hogs.is_breached())
	assert_true(CraftRoute.disc_clear(craft, spot, Hovercraft.ROUTE_RADIUS, 0.4, 12.0, exclude), "brèche à sa taille")
	var saved := hogs.save_state()
	assert_eq((saved["fallen"] as Array).count(true), hogs.count() - hogs.standing())


func test_reef_marks_shallow_water() -> void:
	await load_level(MAP)
	var reef := node("NavigationRegion3D/Reef") as Reef
	assert_eq(Reef.at(get_tree(), reef.global_position), reef)
	assert_null(Reef.at(get_tree(), reef.global_position + Vector3(60, 0, 0)))
	# L'aéroglisseur, lui, y passe : ce n'est pas un obstacle.
	var craft := _craft()
	assert_true(CraftRoute.disc_clear(craft, reef.global_position, Hovercraft.ROUTE_RADIUS, 0.4, 12.0, craft._route_exclusions()))


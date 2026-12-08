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


func test_swimmer_crosses_deep_water() -> void:
	await load_level(TEST_WATER)
	var alpha := node("Units/Alpha") as Commando
	var charlie := node("Units/Charlie") as Commando
	assert_true(alpha.can_swim)
	assert_false(charlie.can_swim)
	assert_not_null(node("NavigationRegion3D/RiverNorth").get_node_or_null(^"Swim"), "zone de nage de l'eau profonde")
	# Chemins : le nageur coupe par la rivière, l'autre fait le tour par le gué.
	var map := (level as Node3D).get_world_3d().navigation_map
	var from := Vector3(-14, 0, -40)
	var to := Vector3(14, 0, -40)
	var swim := _length(NavigationServer3D.map_get_path(map, from, to, true, 1 | Water.NAV_LAYER))
	var walk := _length(NavigationServer3D.map_get_path(map, from, to, true, 1))
	assert_almost_eq(swim, 28.0, 1.0, "tout droit à la nage")
	assert_gt(walk, 60.0, "à pied, par le gué")
	alpha.global_position = from
	charlie.global_position = from + Vector3(0, 0, 3)
	await wait_physics_frames(5)
	alpha.move_to(to, true)
	charlie.move_to(to + Vector3(0, 0, 3), true)
	var in_water := await frames_until(func() -> bool: return alpha.is_swimming() and absf(alpha.global_position.x) < 3.0, 900)
	assert_gt(in_water, -1, "il nage au milieu de la rivière")
	assert_false(alpha.is_wading())
	assert_almost_eq(alpha._model.position.y, -Water.SWIM_SINK, 0.05, "allongé à la surface")
	assert_almost_eq(Vector2(alpha.velocity.x, alpha.velocity.z).length(), Water.FIN_SPEED, 0.1, "à la palme, même en courant")
	assert_false(alpha.fire_at(to), "arme inutilisable à la nage")
	assert_false(charlie.is_swimming(), "le non-nageur reste au sec")
	assert_lt(charlie.global_position.x, -8.0)
	var landed := await frames_until(func() -> bool: return not alpha.is_swimming() and alpha.global_position.x > 8.0, 1500)
	assert_gt(landed, -1, "il aborde sur l'autre rive")
	# Sur la berge : le temps de sortir son arme du sac étanche.
	assert_true(alpha.is_landing())
	assert_false(alpha.fire_at(to + Vector3(10, 0, 0)), "arme encore dans le sac")
	var armed := await frames_until(func() -> bool: return not alpha.is_landing(), int(Water.SHORE_TIME * 60.0) + 60)
	assert_gt(armed, -1)
	assert_true(alpha.fire_at(to + Vector3(10, 0, 0)), "arme en main")


func test_swimmer_is_seen_like_a_prone_target() -> void:
	await load_level(TEST_WATER)
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = Vector3(0, 0, -40)
	await wait_physics_frames(10)
	assert_true(alpha.is_swimming())
	assert_eq(alpha.posture, SoldierModel.Posture.STANDING)
	assert_eq(VisionComponent.seen_posture(alpha), SoldierModel.Posture.PRONE, "tête seule hors de l'eau")
	# Loin devant, dans l'axe : un homme debout serait vu, pas un nageur.
	var config := VisionConfig.new()
	var far := Vector3(0, 0, -(config.near_range + config.far_range) * 0.5)
	assert_eq(VisionComponent.zone_for(far, VisionComponent.seen_posture(alpha), config), VisionComponent.Zone.NONE)
	assert_eq(VisionComponent.zone_for(far, alpha.posture, config), VisionComponent.Zone.FAR)
	var charlie := node("Units/Charlie") as Commando
	assert_eq(VisionComponent.seen_posture(charlie), charlie.posture, "au sec : sa posture")


func test_diver_outfit() -> void:
	var profile := OperatorProfile.defaults(1)
	assert_false(profile.can_swim(), "en treillis : pas nageur")
	profile.set_clothing(&"diver")
	assert_true(profile.is_diver())
	assert_true(profile.can_swim())
	assert_false(profile.vest, "ni gilet")
	assert_false(profile.backpack, "ni sac à dos")
	assert_false(profile.is_civilian(), "tenue militaire")
	profile.vest = true
	assert_false(profile.can_swim(), "avec un gilet, il ne nage pas")
	profile.vest = false
	# Aller et retour par le fichier des profils.
	assert_true(OperatorProfile.from_dict(profile.to_dict(), 1).can_swim())


func test_diver_carries_half_the_reserve_and_swims_without_the_map_flag() -> void:
	await load_level(TEST_WATER)
	var alpha := node("Units/Alpha") as Commando
	var charlie := node("Units/Charlie") as Commando
	assert_eq(alpha.profile.clothing, &"diver", "tenue imposée par la carte")
	assert_true(alpha.can_swim, "nageur par sa tenue")
	assert_false(charlie.can_swim)
	if alpha.profile.primary == charlie.profile.primary:
		assert_eq(alpha.stats.reserve_ammo, ceili(charlie.stats.reserve_ammo * GearCatalog.SWIM_RESERVE), "sac étanche : moitié de la réserve")
	else:
		assert_lt(alpha.stats.reserve_ammo, GearCatalog.apply_weapon(charlie.stats, alpha.profile.primary).reserve_ammo)


func test_diver_goes_underwater_until_the_air_runs_out() -> void:
	await load_level(TEST_WATER)
	var alpha := node("Units/Alpha") as Commando
	assert_false(alpha.toggle_underwater(), "à terre : pas de plongée")
	alpha.global_position = Vector3(0, 0, -40)
	await wait_physics_frames(10)
	assert_true(alpha.is_swimming())
	# Les touches de posture font plonger et remonter.
	alpha.toggle_posture(SoldierModel.Posture.CROUCHED)
	assert_true(alpha.is_underwater(), "il plonge")
	assert_eq(alpha.posture, SoldierModel.Posture.STANDING, "la posture ne change pas")
	assert_false(alpha.dive(Vector3(5, 0, -40)), "pas de roulade dans l'eau")
	await wait_physics_frames(120)
	assert_almost_eq(alpha._model.position.y, -Water.DIVE_SINK, 0.05, "sous la surface")
	assert_lt(alpha.air, 1.0, "l'air se consomme")
	assert_true(alpha.get_node(^"DiveShadow").visible, "reflet qui le montre au joueur")
	alpha.toggle_posture(SoldierModel.Posture.PRONE)
	assert_false(alpha.is_underwater(), "il remonte")
	# Réserve vide : il remonte de lui-même et ne replonge pas aussitôt.
	alpha.toggle_underwater()
	alpha.air = 0.01
	var up := await frames_until(func() -> bool: return not alpha.is_underwater(), 120)
	assert_gt(up, -1, "plus d'air : il remonte")
	assert_false(alpha.toggle_underwater(), "pas assez d'air pour replonger")
	var again := await frames_until(func() -> bool: return alpha.air > Commando.AIR_TO_DIVE + 0.02, int(Water.AIR_RECOVERY_TIME * 60.0))
	assert_gt(again, -1, "l'air se refait en surface")
	assert_true(alpha.toggle_underwater())
	# Sorti de l'eau, il n'est plus en plongée.
	alpha.global_position = Vector3(-20, 0, -40)
	await wait_physics_frames(10)
	assert_false(alpha.is_underwater())


func test_guards_do_not_see_a_diver() -> void:
	await load_level(TEST_WATER)
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = Vector3(0, 0, -40)
	await wait_physics_frames(10)
	var eye := VisionComponent.new()
	eye.config = VisionConfig.new()
	level.add_child(eye)
	eye.global_position = alpha.global_position + Vector3(0, 0, 3)
	await wait_physics_frames(2)
	assert_eq(eye.check(alpha), VisionComponent.Zone.NEAR, "en surface, de près : vu")
	assert_true(alpha.toggle_underwater())
	assert_eq(eye.check(alpha), VisionComponent.Zone.NONE, "en plongée : invisible")
	assert_eq(eye.check(alpha, true), VisionComponent.Zone.NONE, "même pour un garde en alerte")
	eye.queue_free()


func test_swimmer_without_the_outfit_dives_in_apnea_with_bubbles() -> void:
	await load_level(TEST_WATER)
	var charlie := node("Units/Charlie") as Commando
	charlie.can_swim = true
	charlie._diver = false
	charlie.global_position = Vector3(0, 0, -40)
	await wait_physics_frames(10)
	assert_true(charlie.is_swimming())
	assert_true(charlie.toggle_underwater(), "apnée")
	assert_eq(charlie.hint_text(), Commando.DIVE_APNEA)
	assert_true(charlie.leaves_bubbles())
	assert_true((charlie.get_node("Bubbles") as CPUParticles3D).emitting)
	assert_true(Searchlight.exposed(charlie), "bulles visibles sous un projecteur")
	var before := charlie.air
	await wait_physics_frames(60)
	assert_almost_eq(before - charlie.air, 1.0 / Water.APNEA_AIR_TIME, 0.02, "l'air file vite")
	charlie.toggle_underwater()
	assert_false(charlie.leaves_bubbles())
	assert_false((charlie.get_node("Bubbles") as CPUParticles3D).emitting)


func test_diver_with_rebreather_leaves_no_bubbles() -> void:
	await load_level(TEST_WATER)
	var alpha := node("Units/Alpha") as Commando
	alpha.can_swim = true
	alpha._diver = true
	alpha.global_position = Vector3(0, 0, -40)
	await wait_physics_frames(10)
	assert_true(alpha.toggle_underwater())
	assert_false(alpha.leaves_bubbles())
	assert_false(Searchlight.exposed(alpha))


func test_guard_notices_bubbles_and_comes_to_look() -> void:
	await load_level(TEST_WATER)
	var charlie := node("Units/Charlie") as Commando
	charlie.can_swim = true
	charlie._diver = false
	charlie.global_position = Vector3(0, 0, -40)
	await wait_physics_frames(10)
	assert_true(charlie.toggle_underwater())
	var guard := (load("res://scenes/enemies/enemy.tscn") as PackedScene).instantiate() as Enemy
	guard.stationary = true
	get_tree().current_scene.add_child(guard)
	guard.global_position = charlie.global_position + Vector3(0, 0, 6)
	guard.look_at(Vector3(charlie.global_position.x, guard.global_position.y, charlie.global_position.z))
	var noticed := await frames_until(func() -> bool: return guard.state != Enemy.State.PATROL, 300)
	assert_true(noticed, "le garde a vu les bulles")
	assert_ne(guard.state, Enemy.State.ALERT, "méfiant, pas en alerte")
	assert_eq(charlie.hint_text(), Commando.BUBBLES_SEEN)


func test_swimmer_lies_flat_with_fins_and_mask() -> void:
	await load_level(TEST_WATER)
	var alpha := node("Units/Alpha") as Commando
	var model := alpha._model
	var fin := model.find_child("Fin", true, false) as Node3D
	var mask := model.find_child("DiveMask", true, false) as Node3D
	assert_not_null(fin, "palmes de la tenue de nageur")
	assert_not_null(mask, "masque")
	assert_not_null(model.find_child("Rebreather", true, false), "recycleur sur la poitrine")
	assert_false(fin.visible, "à terre : palmes ôtées")
	alpha.global_position = Vector3(0, 0, -40)
	await wait_physics_frames(90)
	assert_true(model.swimming)
	assert_true(fin.visible, "palmes aux pieds dans l'eau")
	assert_true(mask.visible)
	assert_almost_eq(model._body.rotation.x, -PI / 2.0 + SoldierModel.SWIM_PITCH, 0.1, "corps allongé")
	assert_true(model.weapon_slung, "arme à la bretelle")
	# De retour à terre : debout, sans palmes.
	alpha.global_position = Vector3(-20, 0, -40)
	await wait_physics_frames(90)
	assert_false(fin.visible)
	assert_almost_eq(model._body.rotation.x, 0.0, 0.1, "debout")


func test_other_outfits_have_no_diving_gear() -> void:
	await load_level(TEST_WATER)
	var charlie := node("Units/Charlie") as Commando
	assert_null(charlie._model.find_child("Fin", true, false))
	assert_null(charlie._model.find_child("Rebreather", true, false))


func test_swimmer_plants_a_charge_under_water() -> void:
	await load_level(TEST_WATER)
	var alpha := node("Units/Alpha") as Commando
	var target := SabotageTarget.new()
	target.objective_id = &""
	level.add_child(target)
	target.global_position = Vector3(10.5, 0, -40)
	alpha.explosives = 1
	alpha.global_position = Vector3(6.5, 0, -40)
	await wait_physics_frames(10)
	assert_true(alpha.is_swimming())
	assert_true(alpha.plant_explosive(), "pose à la nage")
	assert_eq(alpha.posture, SoldierModel.Posture.STANDING, "sans s'accroupir")
	var planted := await frames_until(func() -> bool: return not ExplosiveCharge.planted_by(get_tree(), alpha).is_empty(), 300)
	assert_gt(planted, -1)
	var charge := ExplosiveCharge.planted_by(get_tree(), alpha)[0]
	assert_almost_eq(charge.global_position.y, alpha.global_position.y - PlantGesture.UNDERWATER, 0.01, "sous la surface")
	alpha.global_position = Vector3(-6, 0, -40)
	await wait_physics_frames(5)
	assert_eq(alpha.detonate_explosives(), 1)
	await wait_physics_frames(30)
	assert_true(target.is_destroyed, "la cible sur la berge saute")


func test_swimmer_comes_out_behind_a_sentry_unheard() -> void:
	await load_level(TEST_WATER)
	var bravo := node("Units/Bravo") as Commando
	var enemy := (load("res://scenes/enemies/enemy.tscn") as PackedScene).instantiate() as Enemy
	level.add_child(enemy)
	enemy.global_position = Vector3(10.5, 0, -28)
	# Dos à la rivière.
	enemy.rotation.y = -PI / 2.0
	bravo.global_position = Vector3(2, 0, -28)
	await wait_physics_frames(10)
	assert_true(bravo.toggle_underwater())
	assert_true(bravo.melee(enemy, Commando.MeleeKind.KNIFE))
	var out := await frames_until(func() -> bool: return not bravo.is_swimming(), 600)
	assert_gt(out, -1, "il prend pied")
	assert_false(bravo.is_wading(), "sorti de l'eau profonde : pas de pataugeage")
	await wait_physics_frames(5)
	assert_gt(Vector2(bravo.velocity.x, bravo.velocity.z).length(), bravo.stats.walk_speed * Water.SHORE_SPEED + 0.1, "sans s'attarder sur la berge")
	var down := await frames_until(func() -> bool: return enemy.is_dead, 600)
	assert_gt(down, -1, "sentinelle neutralisée")
	assert_ne(GameState.alert_level, GameState.AlertLevel.ALARM, "sans alerte")


func test_swim_exit_takes_the_team_once_objectives_are_done() -> void:
	await load_level(TEST_WATER)
	var alpha := node("Units/Alpha") as Commando
	var bravo := node("Units/Bravo") as Commando
	var charlie := node("Units/Charlie") as Commando
	var exit := SwimExit.new()
	level.add_child(exit)
	exit.global_position = Vector3(0, 0, -60)
	watch_signals(EventBus)
	alpha.global_position = Vector3(0, 0, -60)
	await wait_physics_frames(40)
	assert_false(exit.can_leave(), "objectif de la carte encore à remplir")
	assert_false(alpha.is_evacuated)
	assert_eq(alpha.hint_text(), SwimExit.NOT_YET)
	(get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives).complete("sabre_arrive", "")
	await wait_physics_frames(40)
	assert_true(alpha.is_evacuated, "il part par l'eau")
	assert_eq(exit.remaining(), 2)
	assert_signal_not_emitted(EventBus, "mission_ended")
	# Un opérateur à pied sur la berge de la zone ne part pas.
	charlie.can_swim = true
	bravo.global_position = Vector3(1, 0, -60)
	charlie.global_position = Vector3(-1, 0, -61)
	await wait_physics_frames(40)
	assert_eq(exit.remaining(), 0)
	assert_signal_emitted_with_parameters(EventBus, "mission_ended", [true, "RÉUSSITE — équipe exfiltrée par l'eau"])


func _length(path: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	return total

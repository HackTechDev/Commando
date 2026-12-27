extends LevelTest
## Plateforme pétrolière : niveaux et escaliers praticables, coupe des
## ponts couvrants, accostage en aéroglisseur, objectifs.

const MAP := "res://scenes/levels/oil_rig/oil_rig.tscn"
const PONTOON := Vector3(24.0, OilRig.PONTOON_Y, 34.0)
const CONTROL_ROOM := Vector3(-14.0, OilRig.UPPER_Y, -14.0)


func _rig() -> OilRig:
	return node("NavigationRegion3D/OilRig") as OilRig


## Gardes figés sur place : ils ne tirent pas et ne bougent pas.
func _freeze_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		(enemy as Node).process_mode = Node.PROCESS_MODE_DISABLED


func _path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var map := level.get_world_3d().navigation_map
	return NavigationServer3D.map_get_path(map, NavigationServer3D.map_get_closest_point(map, from), to, true)


func test_map_holds_the_rig_the_hovercraft_and_the_garrison() -> void:
	await load_level(MAP)
	assert_not_null(_rig())
	assert_not_null(node("NavigationRegion3D/Hovercraft") as Hovercraft)
	assert_eq(get_tree().get_nodes_in_group(&"enemies").size(), 17, "dix-sept gardes")
	assert_not_null(_rig().control_room, "salle de contrôle")
	var level_info := LevelCatalog.find((level as LevelRoot).level_key())
	var ids := LevelCatalog.objectives_of(level_info).map(func(objective: Dictionary) -> String: return objective["id"])
	for id: String in ["rig_landing", "rig_control", "all_enemies_down", "rig_extracted", "no_operator_lost"]:
		assert_has(ids, id)


func test_levels_are_told_apart_by_height() -> void:
	await load_level(MAP)
	var rig := _rig()
	assert_eq(rig.level_of(PONTOON), 0)
	assert_eq(rig.level_of(Vector3(0, OilRig.CELLAR_Y, 0)), 1)
	assert_eq(rig.level_of(Vector3(0, OilRig.MAIN_Y, 0)), 2)
	assert_eq(rig.level_of(CONTROL_ROOM), 3)
	assert_eq(rig.level_of(Vector3(-43, OilRig.HELI_Y, 0)), 4)
	assert_eq(rig.level_of(Vector3(0, 0, 150)), -1, "en mer, hors de la plateforme")


func test_every_level_is_reached_on_foot_from_the_pontoon() -> void:
	await load_level(MAP)
	for goal: Vector3 in [Vector3(0, OilRig.CELLAR_Y, 10), Vector3(-26, OilRig.MAIN_Y, 8), CONTROL_ROOM, Vector3(-43, OilRig.HELI_Y, 0)]:
		var path := _path(PONTOON, goal)
		assert_gt(path.size(), 1, "chemin vers %s" % goal)
		assert_lt(path[path.size() - 1].distance_to(goal), 1.0, "jusqu'au bout (%s)" % goal)


func test_covering_decks_fade_above_the_lowest_operator() -> void:
	await load_level(MAP)
	_freeze_enemies()
	var rig := _rig()
	var alpha := node("Units/Alpha") as Commando
	var main_guard := node("Enemies/CraneGuard") as Enemy
	alpha.global_position = Vector3(0, OilRig.CELLAR_Y, 10)
	await frames(20)
	assert_eq(rig.cut_level, 1)
	assert_true(rig.is_hidden_level(2), "pont principal effacé")
	assert_true(rig.is_hidden_level(3), "pont supérieur effacé")
	assert_false(main_guard.visible, "garde du pont principal masqué")
	assert_true(OilRig.is_revealed_body(rig.get_node(^"MainDeck")), "les clics traversent le pont effacé")
	alpha.global_position = Vector3(-10, OilRig.UPPER_Y, 0)
	await frames(20)
	assert_eq(rig.cut_level, -1, "rien au-dessus du pont supérieur")
	assert_true(main_guard.visible)
	assert_false(OilRig.is_revealed_body(rig.get_node(^"MainDeck")))


func test_view_keys_pick_the_deck_shown() -> void:
	await load_level(MAP)
	assert_eq(Roof.storey_count(get_tree()), OilRig.view_count())
	Roof.view_level = 1
	await frames(10)
	assert_eq(_rig().cut_level, 2, "niveau de vue 1 : pont principal")
	Roof.view_level = -1


func test_stepping_on_the_pontoon_completes_the_landing() -> void:
	await load_level(MAP)
	_freeze_enemies()
	var done: Array[StringName] = []
	EventBus.objective_completed.connect(func(id: StringName) -> void: done.append(id))
	(node("Units/Alpha") as Commando).global_position = PONTOON
	await frames(20)
	assert_has(done, &"rig_landing")


func test_control_room_is_taken_once_its_guards_are_down() -> void:
	await load_level(MAP)
	_freeze_enemies()
	var done: Array[StringName] = []
	EventBus.objective_completed.connect(func(id: StringName) -> void: done.append(id))
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = CONTROL_ROOM
	await frames(20)
	assert_does_not_have(done, &"rig_control", "gardes encore debout")
	for guard: String in ["ControlGuard", "ControlOperator"]:
		node("Enemies/" + guard).queue_free()
	await frames(20)
	assert_has(done, &"rig_control")


func test_hovercraft_berths_and_the_team_walks_off_onto_the_pontoon() -> void:
	await load_level(MAP)
	_freeze_enemies()
	var craft := node("NavigationRegion3D/Hovercraft") as Hovercraft
	var bravo := node("Units/Bravo") as Commando
	assert_true(craft.seat(node("Units/Alpha") as Commando, Hovercraft.HELM_SEAT))
	assert_eq(craft.drive_to(Vector3(35, 0, 85)), "")
	Engine.time_scale = 4.0
	await frames_until(func() -> bool: return craft.is_driving, 300)
	var arrived := await frames_until(func() -> bool: return not craft.is_driving and craft.ramp_down(), 6000)
	Engine.time_scale = 1.0
	assert_gt(arrived, -1, "arrivé, rampe baissée")
	var tip := craft.to_global(HovercraftModel.at(HovercraftModel.RAMP_TIP, 0.0, 0.0))
	assert_true(OilRig.PONTOON.has_point(Vector2(tip.x, tip.z)), "rampe posée sur le ponton")
	await frames_until(func() -> bool: return (level as LevelRoot).is_level_ready, 600)
	await frames(30)
	var path := _path(bravo.global_position, PONTOON)
	assert_gt(path.size(), 1)
	assert_lt(path[path.size() - 1].distance_to(PONTOON), 1.0, "du pont de l'aéroglisseur au ponton à pied")


func test_extraction_helicopter_lands_on_the_helideck() -> void:
	await load_level(MAP)
	_freeze_enemies()
	var heli := node("NavigationRegion3D/Extraction") as Tiltrotor
	assert_true(heli.extraction)
	assert_eq(heli.objective_id, &"rig_extracted")
	assert_eq(_rig().level_of(heli.global_position + Vector3.UP * 0.3), 4, "sa place est sur l'hélipont")
	assert_true(heli.call_in())
	Engine.time_scale = 3.0
	var landed := await frames_until(func() -> bool: return not heli.is_inbound, 4000)
	Engine.time_scale = 1.0
	assert_gt(landed, -1, "posé")
	assert_almost_eq(heli.global_position.y, OilRig.HELI_Y, 0.05, "sur l'hélipont")
	await frames(120)
	var path := _path(Vector3(-10, OilRig.UPPER_Y, 0), heli.global_position)
	assert_gt(path.size(), 1)
	assert_lt(path[path.size() - 1].distance_to(heli.global_position), 2.0, "on le rejoint à pied")


func test_night_searchlights_sweep_the_sea_below_their_deck() -> void:
	await load_level(MAP)
	assert_true(LevelRoot.is_night(level), "de nuit")
	var count := 0
	for node in level.find_children("*", "Searchlight", true, false):
		var light := node as Searchlight
		count += 1
		assert_true(light.is_lit())
		assert_almost_eq(light.spot_point().y, 0.0, 0.01, "tache sur la mer (%s)" % light.name)
	assert_eq(count, 4)
	assert_gt(_rig().find_children("*", "OmniLight3D", true, false).size(), 10, "plateforme éclairée")


func test_patrol_boat_circles_the_rig_and_the_cannon_can_take_it() -> void:
	await load_level(MAP)
	var boat := node("Enemies/BoatPatrol") as BoatPatrol
	assert_not_null(boat)
	assert_true(Water.at(get_tree(), boat.global_position) != null, "sur l'eau")
	assert_true(MountedGun.designation_alive(boat), "cible pour les armes montées")
	boat.is_neutralized = true
	assert_false(MountedGun.designation_alive(boat), "neutralisé : plus une cible")


func test_swimmers_leave_the_hovercraft_at_sea_and_climb_a_leg_ladder() -> void:
	await load_level(MAP)
	_freeze_enemies()
	var craft := node("NavigationRegion3D/Hovercraft") as Hovercraft
	assert_not_null(craft.swim_link, "rampe baissée en mer : passage vers l'eau")
	assert_eq(_rig().find_children("SwimLadder*", "Ladder", true, false).size(), 2)
	await frames(120)
	var map := level.get_world_3d().navigation_map
	var deck := (node("Units/Bravo") as Node3D).global_position
	var goal := Vector3(-28, OilRig.CELLAR_Y, -10)
	var start := NavigationServer3D.map_get_closest_point(map, deck)
	var swim := NavigationServer3D.map_get_path(map, start, goal, true, 0b11)
	assert_gt(swim.size(), 1)
	assert_lt(swim[swim.size() - 1].distance_to(goal), 1.0, "un nageur va du pont au pont inférieur")
	var walk := NavigationServer3D.map_get_path(map, start, goal, true, 0b01)
	assert_true(walk.is_empty() or walk[walk.size() - 1].distance_to(goal) > 5.0, "à pied, pas de chemin")


func test_driving_off_removes_the_swim_link() -> void:
	await load_level(MAP)
	_freeze_enemies()
	var craft := node("NavigationRegion3D/Hovercraft") as Hovercraft
	assert_true(craft.seat(node("Units/Alpha") as Commando, Hovercraft.HELM_SEAT))
	assert_eq(craft.drive_to(Vector3(35, 0, 110)), "")
	await frames(5)
	assert_null(craft.swim_link, "rampe relevée : plus de passage")


func test_grapnel_reaches_the_cellar_deck_from_the_pontoon() -> void:
	await load_level(MAP)
	var craft := node("NavigationRegion3D/Hovercraft") as Node
	var pickups := craft.find_children("Grapnel*", "SupplyPickup", true, false)
	assert_eq(pickups.size(), 2, "deux grappins à bord")
	assert_eq((pickups[0] as SupplyPickup).kind, SupplyPickup.Kind.GRAPNEL)
	var plan := GrapnelRope.plan(level.get_world_3d(), Vector3(20, OilRig.PONTOON_Y, 25.5), Vector3(20, OilRig.CELLAR_Y, 22.8))
	assert_true(plan["ok"], "grappin du ponton au pont inférieur : %s" % plan["reason"])
	var alpha := node("Units/Alpha") as Commando
	alpha.grapnels = 0
	assert_eq(alpha.take_supplies(SupplyPickup.Kind.GRAPNEL, 1), 1)
	assert_eq(alpha.take_supplies(SupplyPickup.Kind.GRAPNEL, 1), 0, "un grappin au plus")


func test_general_alarm_wakes_the_rig_and_calls_reinforcements() -> void:
	await load_level(MAP)
	var rig := _rig()
	var guard := node("Enemies/StairGuard") as Enemy
	guard.hear_alarm(guard.global_position + Vector3(3, 0, 0))
	assert_true(await frames_until(func() -> bool: return rig.alarm_raised, 60 * 8), "sirène")
	var far := node("Enemies/CellarGuard") as Enemy
	assert_eq(far.state, Enemy.State.ALERT, "toute la garnison accourt")
	for group in rig.reinforcements:
		assert_true(group.time_left >= 0.0 or group.arrived, "renforts en route (%s)" % group.name)


func test_no_siren_once_the_control_room_is_taken() -> void:
	await load_level(MAP)
	var rig := _rig()
	rig._control_taken = true
	var guard := node("Enemies/StairGuard") as Enemy
	guard.hear_alarm(guard.global_position + Vector3(3, 0, 0))
	await frames(int(60 * (OilRig.ALARM_DELAY + 1.0)))
	assert_false(rig.alarm_raised, "salle de contrôle prise : pas de sirène")


func test_radio_room_calls_a_helicopter_until_an_operator_takes_it() -> void:
	await load_level(MAP)
	var rig := _rig()
	assert_eq(rig.radio_call.aircraft, 2, "renforts par DAP")
	var guard := node("Enemies/StairGuard") as Enemy
	guard.hear_alarm(guard.global_position + Vector3(3, 0, 0))
	assert_true(await frames_until(func() -> bool: return rig.alarm_raised, 60 * 8))
	assert_true(rig.radio_call.is_counting(), "appel radio lancé")
	(node("Enemies/RadioGuard") as Node).free()
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = Vector3(-20, OilRig.UPPER_Y, 12)
	assert_true(await frames_until(func() -> bool: return not rig.radio_call.is_counting(), 30), "local pris : appel coupé")
	assert_false(rig.radio_call.arrived)


func test_chatting_guards_and_pontoon_relief() -> void:
	await load_level(MAP)
	var a := node("Enemies/ChatterA") as Enemy
	var b := node("Enemies/ChatterB") as Enemy
	assert_eq(a.talk_partner, b)
	assert_eq(b.talk_partner, a)
	var relief := level.find_child("GuardRelief", false, false) as GuardRelief
	assert_eq(relief.post, node("Enemies/PontoonGuard"))
	assert_eq(relief.relief, node("Enemies/PontoonRelief"))
	var map := level.get_world_3d().navigation_map
	await frames(60)
	var route := NavigationServer3D.map_get_path(map, relief.relief.global_position, relief.post.global_position, true)
	assert_lt(route[route.size() - 1].distance_to(relief.post.global_position), 1.0, "le remplaçant descend au ponton")


func test_sniper_on_the_derrick_overlooks_the_main_deck() -> void:
	await load_level(MAP)
	var sniper := node("Enemies/DerrickSniper") as Enemy
	await frames(10)
	assert_true(sniper.is_on_floor(), "debout sur la plate-forme d'accrochage")
	_freeze_enemies()
	assert_almost_eq(sniper.global_position.y, OilRig.MONKEY_BOARD.y, 0.2)
	assert_eq(_rig().level_of(sniper.global_position), 2, "s'efface avec le pont principal")
	assert_gt(sniper.stats.fire_range, 30.0, "tir de loin")
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = Vector3(8, OilRig.MAIN_Y, 4)
	await frames(5)
	var vision := sniper.get_node("VisionComponent") as VisionComponent
	assert_ne(vision.check(alpha, true), VisionComponent.Zone.NONE, "il voit le pont principal")


func test_charges_on_wellheads_and_separators_blow_the_rig_after_evacuation() -> void:
	await load_level(MAP)
	_freeze_enemies()
	var rig := _rig()
	var done: Array[StringName] = []
	EventBus.objective_completed.connect(func(id: StringName) -> void: done.append(id))
	Explosion.detonate(level, Vector3(18, OilRig.CELLAR_Y + 0.3, -4.0), 5.0, 100.0, 40.0)
	assert_eq(rig.sabotaged, [0] as Array[int], "têtes de puits en feu")
	assert_lt(rig.evacuation_left, 0.0, "pas encore d'évacuation")
	Explosion.detonate(level, Vector3(-15.5, OilRig.MAIN_Y + 0.3, -10.0), 5.0, 100.0, 40.0)
	assert_eq(rig.sabotaged.size(), 2)
	assert_has(done, &"rig_sabotage")
	assert_almost_eq(rig.evacuation_left, OilRig.EVACUATION_TIME, 0.1)
	var alpha := node("Units/Alpha") as Commando
	var bravo := node("Units/Bravo") as Commando
	bravo.global_position = Vector3(0, OilRig.MAIN_Y, 0)
	rig.evacuation_left = 0.05
	await frames(10)
	assert_true(rig.is_blown)
	assert_true(bravo.is_dead, "resté sur la plateforme")
	assert_false(alpha.is_dead, "au large, sur l'aéroglisseur")
	assert_true((node("Enemies/ControlGuard") as Enemy).is_dead)


func test_hostages_wait_in_the_radio_room_until_an_operator_takes_them() -> void:
	await load_level(MAP)
	_freeze_enemies()
	var rig := _rig()
	var morel := node("Units/Morel") as Vip
	var lambert := node("Units/Lambert") as Vip
	for hostage: Vip in [morel, lambert]:
		assert_true(hostage.captive)
		assert_true(rig.radio_room.contains(hostage.global_position + Vector3.UP * 0.3), "%s au local radio" % hostage.name)
		assert_eq(hostage.headwear, &"helmet", "casque de chantier")
	assert_false(Unit.targets(get_tree()).has(morel), "otage : pas une cible")
	assert_true(morel.follow(node("Units/Alpha") as Commando))
	assert_false(morel.captive)
	assert_true(Unit.targets(get_tree()).has(morel), "pris en charge : une cible")
	var helideck := Vector3(-38, OilRig.HELI_Y, 6)
	var route := _path(lambert.global_position, helideck)
	assert_lt(route[route.size() - 1].distance_to(helideck), 1.0, "chemin du local radio à l'hélipont")


func test_emergency_valve_puts_out_the_flare() -> void:
	await load_level(MAP)
	_freeze_enemies()
	var rig := _rig()
	var done: Array[StringName] = []
	EventBus.objective_completed.connect(func(id: StringName) -> void: done.append(id))
	assert_true(rig.flare_lit)
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = rig.to_global(OilRig.VALVE)
	await frames(int(60 * (OilRig.VALVE_TIME + 0.5)))
	assert_true(rig.flare_lit, "garde debout dans la salle : rien")
	for name in ["ControlGuard", "ControlOperator"]:
		(node("Enemies/" + name) as Node).free()
	assert_true(await frames_until(func() -> bool: return not rig.flare_lit, int(60 * (OilRig.VALVE_TIME + 1.0))), "vanne fermée")
	assert_false((rig.get_node("Decor2/FlareFlame") as Node3D).visible, "flamme éteinte")
	assert_has(done, &"rig_valve")


func test_sea_swells_foam_beats_the_legs_and_gulls_take_off() -> void:
	await load_level(MAP)
	_freeze_enemies()
	for sea in level.find_children("Sea*", "Water", true, false):
		assert_gt((sea as Water).swell, 0.0, "houle (%s)" % sea.name)
	var ambience := _rig().get_node("Ambience") as RigAmbience
	assert_eq(ambience.find_children("Foam", "MeshInstance3D", false, false).size(), OilRig.LEGS.size(), "écume à chaque jambe")
	assert_not_null(ambience.get_node("Wind") as AudioStreamPlayer)
	assert_not_null(Sfx.stream(&"machinery"))
	var count := ambience.gulls.size()
	assert_eq(count, RigAmbience.PERCHES.size())
	var gull := ambience.gulls[0]
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = gull.global_position + Vector3(2, 0, 0)
	await frames(30)
	assert_false(ambience.gulls.has(gull), "elle s'envole")
	var start := gull.global_position
	await frames(30)
	assert_gt(gull.global_position.y, start.y, "elle monte")


func test_crew_quarters_and_workshop_are_furnished_and_reachable() -> void:
	await load_level(MAP)
	_freeze_enemies()
	var rig := _rig()
	assert_not_null(rig.quarters)
	var inside := Vector3(-4.5, OilRig.MAIN_Y, -2.5)
	assert_true(rig.quarters.contains(inside + Vector3.UP * 0.3), "quartiers sous le pont supérieur")
	assert_true(rig.quarters.contains((node("Enemies/MessGuard") as Node3D).global_position + Vector3.UP * 0.3), "garde à la cantine")
	var route := _path(Vector3(8.5, OilRig.MAIN_Y, -10), inside)
	assert_lt(route[route.size() - 1].distance_to(inside), 1.0, "on entre dans les quartiers")
	var nook := rig.get_node("LockerNook") as HidingSpot
	assert_eq(nook.kind, HidingSpot.Kind.SHELTER)
	assert_eq(rig.level_of(nook.global_position + Vector3.UP * 0.3), 1, "cachette au pont inférieur")
	var to_nook := _path(Vector3(-26, OilRig.CELLAR_Y, -20), nook.global_position)
	assert_lt(to_nook[to_nook.size() - 1].distance_to(nook.global_position), 1.0, "on y porte un corps")


func test_cranes_slew_the_load_swings_and_the_goods_lift_runs() -> void:
	await load_level(MAP)
	_freeze_enemies()
	var rig := _rig()
	var slew := rig.get_node("CraneSouth/Slew") as Node3D
	var swing := slew.get_node("Swing") as Node3D
	rig._motion_time = 0.0
	rig._animate_motion(OilRig.CRANE_PERIOD * 0.25)
	var turned := slew.rotation.y
	var tilted := swing.rotation.x
	rig._animate_motion(OilRig.CRANE_PERIOD * 0.25)
	assert_ne(slew.rotation.y, turned, "la grue pivote")
	assert_ne(swing.rotation.x, tilted, "la charge se balance")
	assert_lt(absf(slew.rotation.y), OilRig.CRANE_SLEW + 0.01)
	rig._motion_time = 0.0
	rig._animate_motion(0.0)
	assert_almost_eq(rig.lift_height(), OilRig.PONTOON_Y + 0.05, 0.01, "en bas")
	rig._animate_motion(OilRig.LIFT_WAIT + OilRig.LIFT_TRAVEL + 1.0)
	assert_almost_eq(rig.lift_height(), OilRig.CELLAR_Y + 0.05, 0.01, "en haut")
	var map := level.get_world_3d().navigation_map
	var shaft := Vector3(OilRig.LIFT.get_center().x, OilRig.PONTOON_Y, OilRig.LIFT.get_center().y)
	var near := NavigationServer3D.map_get_closest_point(map, shaft)
	assert_gt(Vector2(near.x - shaft.x, near.z - shaft.z).length(), 1.0, "on n'entre pas dans le puits")


func test_storm_covers_noise_and_hampers_fire() -> void:
	await load_level(MAP)
	_freeze_enemies()
	var rain := level.find_child("Rainfall", false, false) as Rainfall
	assert_not_null(rain, "averse")
	assert_lt(WeatherParticles.hearing_factor_of(get_tree()), 0.6, "elle couvre les bruits (aéroglisseur compris)")
	assert_lt(WeatherParticles.aim_factor_of(get_tree()), 1.0)
	assert_almost_eq((node("Units/Alpha") as Commando).steadiness(), rain.aim_factor, 0.001, "le tir en souffre")
	assert_gt((level as LevelRoot).wind.length(), 3.0, "vent fort")


func test_view_banner_names_the_decks() -> void:
	await load_level(MAP)
	assert_eq(PlayerController.view_level_name(0, get_tree()), "pont inférieur")
	assert_eq(PlayerController.view_level_name(1, get_tree()), "pont principal")
	assert_eq(PlayerController.view_level_name(2, get_tree()), "pont supérieur")
	assert_eq(PlayerController.view_level_name(1), "étage 1", "ailleurs : étages")


func test_opening_cinematic_films_the_hovercraft_approach() -> void:
	var state := (load(MAP) as PackedScene).get_state()
	var names: Array[String] = []
	for i in state.get_node_count():
		names.append(String(state.get_node_path(i)))
	assert_has(names, "./ShipCinematic", "cinématique d'ouverture")
	assert_has(names, "./HovercraftApproach", "approche de l'aéroglisseur")
	for shot in ["Large", "Torchere", "Approche", "Pont"]:
		assert_has(names, "./ShipCinematic/Shots/" + shot)
	await load_level(MAP)
	# Sans cinématique (tests) : l'engin reste à sa place, personne à la barre.
	assert_null(level.find_child("HovercraftApproach", false, false))
	var craft := node("NavigationRegion3D/Hovercraft") as Hovercraft
	assert_almost_eq(craft.global_position.z, 150.0, 0.01)
	assert_eq(craft.seat_of(node("Units/Alpha") as Commando), -1)

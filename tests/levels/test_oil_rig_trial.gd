extends LevelTest
## Essai du complexe pétrolier : sans ennemi armé (stand de tir), en plein jour ; bloc
## d'habitation à étages, armurerie, machinerie, tourelles de défense,
## plateformes armées, hélipont de l'annexe et hangar du convertible, aéroglisseur et navire-base Requin,
## grue de l'annexe, pétrolier amarré.

const MAP := "res://scenes/levels/test_oil_rig/test_oil_rig.tscn"
const START := Vector3(76.0, OilRig.MAIN_Y, 12.0)


func _rig() -> OilRig:
	return node("NavigationRegion3D/OilRig") as OilRig


func _reach(to: Vector3) -> float:
	var map := level.get_world_3d().navigation_map
	var path := NavigationServer3D.map_get_path(map, START, to, true)
	return INF if path.is_empty() else path[path.size() - 1].distance_to(to)


func test_map_is_a_daylight_trial_without_armed_enemies() -> void:
	await load_level(MAP)
	var guards := get_tree().get_nodes_in_group(&"enemies")
	assert_eq(guards.size(), 6, "six cibles au stand de tir")
	for guard: Enemy in guards:
		assert_false(guard.armed, "%s désarmé" % guard.name)
		assert_true(guard.stationary, "%s immobile" % guard.name)
	assert_false((level as LevelRoot).night, "plein jour")
	var info := LevelCatalog.find((level as LevelRoot).level_key())
	assert_true(info != null and info.test, "carte d'essai")
	assert_not_null(level.find_child("Hovercraft", true, false), "aéroglisseur")
	assert_not_null(node("NavigationRegion3D/Requin") as RequinShip, "navire-base au mouillage")


func test_crewed_turret_shoots_the_range_targets() -> void:
	await load_level(MAP)
	var turret := node("NavigationRegion3D/TurretMainSE") as DefenseTurret
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = turret.to_global(DefenseTurret.STATION)
	var first := node("Enemies/Target0") as Enemy
	assert_almost_eq(first.global_position.y, TargetPontoon.DECK, 0.3, "debout sur le ponton")
	var guards := get_tree().get_nodes_in_group(&"enemies")
	await frames_until(func() -> bool: return guards.any(func(g: Enemy) -> bool: return g.is_dead), 1200)
	assert_true(guards.any(func(g: Enemy) -> bool: return g.is_dead), "la tourelle abat une cible")


func test_trial_hour_sets_night_on_a_test_map() -> void:
	LevelRoot.trial_hour = "01:00"
	await load_level(MAP)
	LevelRoot.trial_hour = ""
	assert_not_null((level as LevelRoot).day_cycle, "cycle du jour")
	assert_almost_eq(OperationClock.of(get_tree()).current_hour(), 1.0, 0.01, "une heure du matin")
	assert_almost_eq((level as LevelRoot).darkness(), 1.0, 0.01, "pleine nuit")


func test_trial_hour_dusk_is_half_light() -> void:
	LevelRoot.trial_hour = "19:00"
	await load_level(MAP)
	LevelRoot.trial_hour = ""
	var dark := (level as LevelRoot).darkness()
	assert_between(dark, 0.1, 0.5, "crépuscule")


func test_quarters_block_has_every_room_on_three_storeys() -> void:
	await load_level(MAP)
	var block := _rig().quarters_block
	assert_not_null(block, "bloc d'habitation")
	assert_eq(block.storeys, 3, "trois niveaux")
	var names := []
	for room in block.rooms:
		names.append(room["name"])
	for wanted in ["armurerie", "douches", "cantine", "cuisine", "chambre 1", "dortoir", "salle de commandement", "salle de repos"]:
		assert_has(names, wanted, wanted)
	assert_null(_rig().accommodation, "plus de quartiers de plain-pied")
	assert_not_null(_rig().machinery, "machinerie")


func test_rooms_helideck_and_turrets_are_reachable() -> void:
	await load_level(MAP)
	var block := _rig().quarters_block
	for room in block.rooms:
		if room["name"] == "salle de commandement":
			continue
		var r: Rect2 = room["rect"]
		var at := block.to_global(Vector3(r.get_center().x, int(room["storey"]) * block.storey_height, r.get_center().y))
		assert_lt(_reach(at), 1.0, "%s (niveau %d)" % [room["name"], room["storey"]])
	assert_lt(_reach(Vector3(72.0, OilRig.UPPER_Y, -22.0)), 1.0, "hélipont")
	assert_lt(_reach(_rig().machinery.global_position + Vector3(-2.0, 0.0, 0.0)), 1.0, "machinerie")
	for pickup in block.find_children("ArmorySupply*", "", false, false):
		assert_lt(_reach((pickup as Node3D).global_position), 1.0, "ravitaillement de l'armurerie")
	for turret in get_tree().get_nodes_in_group(DefenseTurret.GROUP):
		if turret.get_parent() is TurretPlatform:
			continue
		assert_lt(_reach((turret as Node3D).to_global(DefenseTurret.STATION)), 1.0, "poste de %s" % turret.name)


func test_turrets_and_sea_platforms_are_armed() -> void:
	await load_level(MAP)
	var turrets := get_tree().get_nodes_in_group(DefenseTurret.GROUP)
	assert_eq(turrets.size(), 9, "cinq tourelles et quatre plateformes")
	var platforms := level.find_children("Platform*", "TurretPlatform", true, false)
	assert_eq(platforms.size(), 4, "quatre plateformes armées")
	var turret := node("NavigationRegion3D/TurretMainSE") as DefenseTurret
	var bravo := node("Units/Bravo") as Commando
	bravo.global_position = turret.to_global(DefenseTurret.STATION)
	await frames(10)
	assert_eq(turret.gunner, bravo, "Bravo sert la tourelle")


func test_hangar_opens_on_the_helideck_and_shows_its_inside() -> void:
	await load_level(MAP)
	var hangar := OilRig.ANNEX_HANGAR
	# Le long du convertible rangé au milieu.
	var inside := Vector3(hangar.position.x + 2.5, OilRig.UPPER_Y, hangar.get_center().y)
	assert_lt(_reach(inside), 1.0, "dans le hangar")
	assert_lt(_reach(Vector3(hangar.position.x + 3.0, OilRig.UPPER_Y, hangar.position.y + 3.0)), 1.0, "au fond du hangar")
	assert_true(_rig().hangar_shell.visible, "toit visible")
	(node("Units/Alpha") as Commando).global_position = inside
	await frames_until(func() -> bool: return not _rig().hangar_shell.visible, 60)
	assert_false(_rig().hangar_shell.visible, "toit effacé, opérateur dedans")


func test_tractor_tows_the_convertible_in_and_out_for_take_off() -> void:
	await load_level(MAP)
	var tow := _rig().hangar_tow
	var craft := node("NavigationRegion3D/Convertible") as Tiltrotor
	await frames(5)
	assert_eq(tow.aircraft, craft, "appareil attelé au hangar (pas l'hélicoptère)")
	assert_true(tow.holds(craft), "rangé au hangar")
	var units: Array[Commando] = [node("Units/Alpha") as Commando, node("Units/Bravo") as Commando, node("Units/Charlie") as Commando]
	for i in 3:
		units[i].global_position = craft.cabin_point(i)
	await frames(20)
	assert_true(tow.pad_blocked(), "hélicoptère sur la zone de pose")
	assert_eq(craft.take_off_problem(), "zone de pose occupée", "sortie impossible")
	assert_false(craft.take_off(units[0]), "pas de décollage")
	node("NavigationRegion3D/AnnexDap").free()
	await frames(5)
	assert_false(tow.pad_blocked(), "zone de pose libre")
	assert_true(craft.take_off(units[0]), "décollage ordonné dans le hangar")
	await frames_until(func() -> bool: return craft.is_flying, 1800)
	assert_true(craft.is_flying, "sorti puis parti")
	assert_false(tow.holds(craft), "sorti du hangar")


func test_hovercraft_rests_at_its_dock_with_the_ramp_on_the_berth() -> void:
	await load_level(MAP)
	var dock := node("NavigationRegion3D/HovercraftDock") as HovercraftDock
	var craft := node("NavigationRegion3D/Hovercraft") as Hovercraft
	var tip := craft.to_global(HovercraftModel.at(HovercraftModel.RAMP_TIP, 0.0, 0.0))
	assert_true(dock.in_berth(tip), "rampe sur la zone hachurée")
	assert_true(craft.ramp_down(), "rampe abaissée")
	assert_lt(_reach(dock.to_global(Vector3(-15.0, HovercraftDock.TOP, -3.0))), 1.0, "quai relié au ponton")
	assert_lt(_reach(tip), 1.0, "bas de la rampe")


func test_enemy_crew_fires_the_turret_until_it_is_blown_up() -> void:
	await load_level(MAP)
	var turret := node("NavigationRegion3D/TurretMainSE") as DefenseTurret
	var guard := (load("res://scenes/enemies/enemy.tscn") as PackedScene).instantiate() as Enemy
	guard.stationary = true
	guard.armed = false
	level.add_child(guard)
	guard.global_position = turret.to_global(DefenseTurret.STATION)
	await frames(30)
	assert_eq(turret.crew_at_station(), guard, "garde au poste")
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = Vector3(60.0, 0.0, 70.0)
	guard.hear_alarm(alpha.global_position)
	await frames_until(func() -> bool: return alpha.health.health < 100.0, 600)
	assert_lt(alpha.health.health, 100.0, "la tourelle tire sur l'opérateur")
	turret.blast(turret.global_position + Vector3(1.0, 0.5, 1.0), 3.0)
	assert_true(turret.is_destroyed, "détruite par l'explosion")


func test_switchboard_and_generators_cut_the_power_for_a_while() -> void:
	await load_level(MAP)
	var rig := _rig()
	var post := rig.to_global(rig.switchboard_point())
	assert_lt(_reach(post), 1.0, "tableau électrique accessible")
	var turret := node("NavigationRegion3D/TurretMainSE") as DefenseTurret
	var platform := node("NavigationRegion3D/PlatformNW") as TurretPlatform
	(node("Units/Alpha") as Commando).global_position = post
	await frames_until(func() -> bool: return not rig.is_powered(), 120)
	assert_false(rig.is_powered(), "courant coupé au tableau")
	assert_false(turret.powered, "tourelle de la plateforme éteinte")
	assert_true(platform.turret.powered, "plateforme en mer : son propre courant")
	rig.power_left = 0.1
	await frames(20)
	assert_true(rig.is_powered(), "le courant revient")
	assert_true(turret.powered, "tourelle rallumée")
	rig.blast(rig.to_global(Vector3(OilRig.MACHINERY.position.x + 6.5, OilRig.CELLAR_Y + 1.0, OilRig.MACHINERY.position.y + 2.6)), 3.0)
	assert_almost_eq(rig.power_left, OilRig.GENERATOR_CUT_TIME, 0.1, "charge sur les turbogénérateurs : longue coupure")


func test_armory_key_unlocks_the_armory_door() -> void:
	await load_level(MAP)
	var door := _rig().quarters_block.armory_door
	assert_not_null(door, "porte de l'armurerie")
	assert_true(door.is_locked, "fermée à clé")
	var key := node("NavigationRegion3D/ArmoryKey") as KeyPickup
	assert_lt(_reach(key.global_position), 1.0, "clé accessible")
	(node("Units/Alpha") as Commando).global_position = key.global_position
	await frames_until(func() -> bool: return not door.is_locked, 60)
	assert_false(door.is_locked, "déverrouillée par la clé")


func test_guard_drops_his_key_when_knocked_out() -> void:
	await load_level(MAP)
	var guard := (load("res://scenes/enemies/enemy.tscn") as PackedScene).instantiate() as Enemy
	guard.key_id = &"test"
	level.add_child(guard)
	guard.global_position = Vector3(76.0, OilRig.MAIN_Y, 14.0)
	await frames(10)
	guard.knock_out()
	await frames(5)
	var dropped := get_tree().get_nodes_in_group(KeyPickup.GROUP).filter(func(k: Node) -> bool: return (k as KeyPickup).key_id == &"test")
	assert_eq(dropped.size(), 1, "clé laissée au sol")


func test_command_room_reveals_the_guards() -> void:
	await load_level(MAP)
	var guard := (load("res://scenes/enemies/enemy.tscn") as PackedScene).instantiate() as Enemy
	level.add_child(guard)
	guard.global_position = Vector3(16.0, OilRig.PONTOON_Y, 34.0)
	var block := _rig().quarters_block
	var room: Rect2
	for entry in block.rooms:
		if entry["name"] == "salle de commandement":
			room = entry["rect"]
	(node("Units/Alpha") as Commando).global_position = block.to_global(Vector3(room.position.x + 1.0, 2.0 * block.storey_height, room.position.y + 1.0))
	await frames_until(func() -> bool: return _rig().command_taken, 120)
	assert_true(_rig().command_taken, "salle de commandement prise")
	assert_eq(get_tree().get_nodes_in_group(GuardReveal.GROUP).size(), 1, "gardes repérés")


func test_dive_locker_suits_up_and_the_shaft_leads_to_the_sea() -> void:
	await load_level(MAP)
	var rig := _rig()
	assert_not_null(rig.pump_room, "salle des pompes")
	var locker := rig.dive_locker
	assert_lt(_reach(locker.post_point()), 1.0, "local de plongée accessible")
	var alpha := node("Units/Alpha") as Commando
	assert_false(alpha.is_diver(), "pas en tenue au départ")
	var before := locker.suits
	assert_true(locker.dress(alpha), "tenue enfilée")
	assert_true(alpha.is_diver() and alpha.can_swim, "nageur")
	assert_eq(locker.suits, before - 1, "une tenue de moins")
	assert_false(locker.dress(alpha), "pas deux fois")
	var sea := node("NavigationRegion3D/SeaLandingWest")
	await frames_until(func() -> bool: return sea.has_node(^"Swim"), 600)
	await frames(10)
	var map := level.get_world_3d().navigation_map
	var water := Vector3(60.0, 0.0, OilRig.PUMP_SHAFT.y)
	var path := NavigationServer3D.map_get_path(map, locker.post_point(), water, true, 1 | Water.NAV_LAYER)
	assert_lt(path[path.size() - 1].distance_to(water), 1.0, "jusqu'à la mer")
	var length := 0.0
	for i in path.size() - 1:
		length += path[i].distance_to(path[i + 1])
	assert_lt(length, 30.0, "par le puits, pas par l'escalier de l'appontement")


func test_swimmers_reach_the_tanker_deck_and_castle_roof() -> void:
	await load_level(MAP)
	var tanker := node("NavigationRegion3D/Tanker") as Tanker
	assert_not_null(tanker, "pétrolier")
	var sea := node("NavigationRegion3D/SeaNorth")
	await frames_until(func() -> bool: return sea.has_node(^"Swim"), 600)
	await frames(10)
	var map := level.get_world_3d().navigation_map
	var swim := 1 | Water.NAV_LAYER
	var water := Vector3(30.0, 0.0, -10.0)
	var deck := tanker.to_global(Vector3(0.0, Tanker.DECK_HEIGHT, -20.0))
	var roof := tanker.to_global(Vector3(-5.0, Tanker.DECK_HEIGHT + 9.0, Tanker.CASTLE_Z))
	var to_deck := NavigationServer3D.map_get_path(map, water, deck, true, swim)
	assert_lt(to_deck[to_deck.size() - 1].distance_to(deck), 1.0, "à la nage puis par l'échelle de pilote")
	var to_roof := NavigationServer3D.map_get_path(map, deck, roof, true, 1)
	assert_lt(to_roof[to_roof.size() - 1].distance_to(roof), 1.0, "toit du château par l'escalier")
	var walk := NavigationServer3D.map_get_path(map, START, deck, true, 1)
	assert_gt(walk[walk.size() - 1].distance_to(deck), 5.0, "pas à pied depuis la plateforme")
	# La zone de nage contourne la coque.
	var port := tanker.to_global(Vector3(-Tanker.BEAM * 0.5 - 3.0, 0.0, 0.0))
	var starboard := tanker.to_global(Vector3(Tanker.BEAM * 0.5 + 3.0, 0.0, 0.0))
	var around := NavigationServer3D.map_get_path(map, port, starboard, true, Water.NAV_LAYER)
	var length := 0.0
	for i in around.size() - 1:
		length += around[i].distance_to(around[i + 1])
	assert_gt(length, Tanker.LENGTH * 0.5, "on fait le tour de la coque")


func test_lifeboat_lowers_the_team_and_comes_back() -> void:
	await load_level(MAP)
	var boat := node("NavigationRegion3D/Lifeboat") as Lifeboat
	var units := get_tree().get_nodes_in_group(&"commandos")
	assert_lt(_reach(boat.helm_point()), 1.0, "barre accessible depuis le pont")
	for i in units.size():
		(units[i] as Commando).global_position = boat.boat.to_global(Vector3(-1.0 + i * 1.0, 0.05, 0.3))
	await frames(10)
	assert_eq(boat.launch_problem(), "", "tout le monde à bord")
	assert_true(boat.launch(), "descente")
	await frames_until(func() -> bool: return boat.phase == Lifeboat.Phase.WAITING, 3000)
	assert_almost_eq(boat.boat.global_position.y, Lifeboat.SEA_Y, 0.05, "à la mer")
	assert_almost_eq((units[0] as Node3D).global_position.y, Lifeboat.SEA_Y + 0.05, 0.3, "passagers emportés")


func test_freight_lift_carries_a_body_up_and_makes_noise() -> void:
	await load_level(MAP)
	var lift := node("NavigationRegion3D/FreightLift") as FreightLift
	for index in lift.levels.size():
		assert_lt(_reach(lift.call_disc(index)), 1.0, "disque d'appel %d accessible" % index)
	assert_lt(_reach(lift.car_disc()), 1.0, "plate-forme accessible")
	var body := (load("res://scenes/enemies/enemy.tscn") as PackedScene).instantiate() as Enemy
	body.armed = false
	level.add_child(body)
	body.global_position = lift.car.to_global(Vector3(-0.6, 0.05, -0.6))
	await frames(5)
	body.take_hit(500.0, body.global_position)
	watch_signals(EventBus)
	assert_true(lift.send_to(2), "départ vers le pont supérieur")
	assert_signal_emitted(EventBus, "noise_emitted", "le moteur s'entend")
	await frames_until(func() -> bool: return not lift.is_moving(), 900)
	assert_almost_eq(body.global_position.y, OilRig.UPPER_Y, 0.2, "le corps est monté")


func test_supply_helicopter_lands_and_can_be_stolen() -> void:
	await load_level(MAP)
	var supply := node("NavigationRegion3D/SupplyHelicopter") as SupplyHelicopter
	supply.arrive_after = 1.0
	await frames_until(func() -> bool: return supply.is_landed(), 3000)
	assert_true(supply.is_landed(), "posé sur le pont d'envol")
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy.global_position.distance_to(supply.transport.global_position) < 16.0:
			enemy.take_hit(500.0, enemy.global_position)
	var i := 0
	for unit: Commando in get_tree().get_nodes_in_group(&"commandos"):
		unit.global_position = supply.global_position + Vector3(3.0, 0.05, -2.0 + i)
		i += 1
	await frames(10)
	assert_eq(supply.board_problem(), "", "rien n'empêche de le prendre")
	await frames_until(func() -> bool: return supply.phase == SupplyHelicopter.Phase.STOLEN, 600)
	assert_eq(supply.phase, SupplyHelicopter.Phase.STOLEN, "volé")
	assert_eq(get_tree().get_nodes_in_group(&"commandos").size(), 0, "l'équipe est partie")


func test_enemy_diver_spots_swimmers_and_falls_to_a_combat_diver() -> void:
	await load_level(MAP)
	var diver := node("NavigationRegion3D/DiverMain") as EnemyDiver
	await frames(30)
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = diver.global_position + diver.facing() * 6.0
	await frames(20)
	assert_true(alpha.is_swimming(), "Alpha nage")
	assert_true(diver.sees(alpha), "un nageur en surface se voit")
	var bravo := node("Units/Bravo") as Commando
	bravo.suit_up_diver()
	bravo.global_position = diver.global_position - diver.facing() * 6.0
	await frames(20)
	assert_true(bravo.toggle_underwater(), "Bravo plonge")
	assert_false(diver.sees(bravo), "au recycleur, hors de portée proche")
	bravo.global_position = diver.global_position - diver.facing() * 1.2
	await frames(10)
	assert_true(diver.is_dead, "neutralisé par derrière")


func test_storm_slows_boats_and_grounds_the_convertible() -> void:
	await load_level(MAP)
	var weather := node("SeaWeather") as SeaWeather
	weather.change_after = 0.5
	weather.ramp_time = 0.5
	weather.storm_time = 30.0
	await frames_until(func() -> bool: return weather.wind >= 1.0, 300)
	assert_almost_eq(SeaWeather.speed_factor(get_tree()), SeaWeather.STORM_SPEED, 0.01, "bateaux ralentis")
	node("NavigationRegion3D/AnnexDap").free()
	var convertible := node("NavigationRegion3D/Convertible") as Tiltrotor
	assert_eq(convertible.take_off_problem(), "vent trop fort", "convertible au sol")


func test_tanker_is_guarded_and_its_searchlight_sweeps_the_rig() -> void:
	await load_level(MAP)
	var light := node("NavigationRegion3D/TankerSearchlight") as Searchlight
	var spot := light.spot_point()
	assert_true(OilRig.DECK.grow(12.0).has_point(Vector2(spot.x, spot.z)), "la tache balaie la plateforme")
	var guard := node("Enemies/TankerDeckGuard") as Enemy
	var start := guard.global_position
	await frames(240)
	assert_gt(guard.global_position.distance_to(start), 1.0, "ronde sur le pont du pétrolier")
	assert_true((node("NavigationRegion3D/TankerCrew1") as RigWorker).visible, "équipage à bord")


func test_crane_container_closes_the_bridge() -> void:
	await load_level(MAP)
	var crane := _rig().crane
	assert_not_null(crane, "grue de l'annexe")
	var post := crane.to_global(RigCrane.POST)
	assert_lt(_reach(post), 1.0, "plate-forme de la grue accessible")
	var map := level.get_world_3d().navigation_map
	var bridge := Vector3(50.0, OilRig.MAIN_Y, 0.0)
	var open_path := NavigationServer3D.map_get_path(map, bridge, START, true, 1)
	assert_lt(open_path[open_path.size() - 1].distance_to(START), 1.0, "passerelle ouverte")
	assert_true(crane.move_container(), "manœuvre lancée")
	await frames_until(func() -> bool: return not crane.is_busy(), 3000)
	assert_true(crane.at_b, "conteneur en travers de la passerelle")
	await frames(120)
	var closed := NavigationServer3D.map_get_path(map, bridge, START, true, 1)
	assert_gt(closed[closed.size() - 1].distance_to(START), 3.0, "passerelle fermée")


func test_convertible_in_the_hangar_helicopter_on_the_annex_helideck() -> void:
	await load_level(MAP)
	var craft := node("NavigationRegion3D/Convertible") as Tiltrotor
	assert_false(craft.ends_mission, "ne termine pas la mission")
	assert_true(OilRig.ANNEX_HANGAR.has_point(Vector2(craft.global_position.x, craft.global_position.z)), "convertible au hangar")
	var dap := node("NavigationRegion3D/AnnexDap") as Tiltrotor
	assert_eq(dap.airframe, Tiltrotor.Airframe.DAP, "hélicoptère")
	assert_true(OilRig.ANNEX_HELI.has_point(Vector2(dap.global_position.x, dap.global_position.z)), "hélicoptère sur l'hélipont")
	assert_false(dap.ends_mission, "sa perte ne termine pas l'essai")


func test_airstrip_is_walkable_from_its_pontoon() -> void:
	await load_level(MAP)
	var strip := node("NavigationRegion3D/Airstrip") as OffshoreAirstrip
	await frames(480)
	var map := strip.get_world_3d().navigation_map
	var pontoon := strip.to_global(Vector3(OffshoreAirstrip.PONTOON.get_center().x, OffshoreAirstrip.PONTOON_Y, OffshoreAirstrip.PONTOON.get_center().y))
	for x: float in OffshoreAirstrip.HANGAR_X:
		var hangar := strip.to_global(Vector3(x, OffshoreAirstrip.DECK_Y, 16.0))
		var path := NavigationServer3D.map_get_path(map, pontoon, hangar, true, 1)
		assert_gt(path.size(), 1, "chemin vers le hangar %d" % int(x))
		assert_lt(path[path.size() - 1].distance_to(hangar), 1.0, "jusque dans le hangar %d" % int(x))


func test_requin_decks_and_lifts() -> void:
	await load_level(MAP)
	var ship := node("NavigationRegion3D/Requin") as RequinShip
	await frames(480)
	var map := ship.get_world_3d().navigation_map
	var hold := ship.to_global(Vector3(-15.0, RequinModel.MAIN, 40.0))
	for local: Vector3 in [Vector3(0, RequinModel.MAIN, -55), Vector3(12, RequinModel.MAIN, -24), Vector3(0, RequinModel.BRIDGE, -40), Vector3(14, RequinModel.TOP, 60)]:
		var goal := ship.to_global(local)
		var path := NavigationServer3D.map_get_path(map, hold, goal, true, 1)
		assert_gt(path.size(), 1, "chemin vers %s" % local)
		assert_lt(path[path.size() - 1].distance_to(goal), 1.0, "jusqu'à %s" % local)
	assert_eq(ship.lifts.size(), 3, "trois ascenseurs")
	var lift := ship.lifts[0]
	assert_true(lift.holds(lift.aircraft), "Stingray garé dans la soute")
	assert_true(lift.toggle(), "on le monte")
	await frames_until(func() -> bool: return not lift.is_towing(), 900)
	assert_almost_eq(lift.aircraft.global_position.y, ship.to_global(Vector3(0, RequinModel.TOP, 0)).y, 0.05, "sur le pont d'envol")
	assert_false(lift.holds(lift.aircraft))


func test_airstrip_hangar_contents() -> void:
	await load_level(MAP)
	var strip := node("NavigationRegion3D/Airstrip") as OffshoreAirstrip
	await frames(60)
	var alpha := node("Units/Alpha") as Commando
	var flight_log := strip.get_node("FlightLog") as FlightLog
	alpha.global_position = flight_log.global_position + Vector3(1.0, -0.75, 0.0)
	await frames_until(func() -> bool: return flight_log.taken, 120)
	assert_true(alpha.has_documents, "registre des vols récupéré")
	var drums := strip.get_node("FuelDrums") as FuelDrums
	Explosion.detonate(strip, drums.global_position + Vector3(3.0, 0.5, 0.0), 4.0, 50.0, 30.0)
	await frames(10)
	assert_true(drums.exploded, "les fûts sautent")


func test_airstrip_tower_is_walkable_and_taken() -> void:
	await load_level(MAP)
	var strip := node("NavigationRegion3D/Airstrip") as OffshoreAirstrip
	await frames(480)
	var map := strip.get_world_3d().navigation_map
	var cab := strip.to_global(Vector3(OffshoreAirstrip.TOWER.x + 1.0, OffshoreAirstrip.CAB_Y, OffshoreAirstrip.TOWER.z + 1.0))
	var path := NavigationServer3D.map_get_path(map, strip.to_global(Vector3(60, OffshoreAirstrip.DECK_Y, 0)), cab, true, 1)
	assert_gt(path.size(), 1, "chemin vers la cabine")
	assert_lt(path[path.size() - 1].distance_to(cab), 1.0, "jusqu'en haut")
	(node("Units/Alpha") as Commando).global_position = cab
	await frames_until(func() -> bool: return strip.tower_taken, 120)
	assert_true(strip.tower_taken, "tour prise")
	assert_false(strip.runway_lit, "balisage éteint")


func test_airstrip_lights_switch_from_power_box() -> void:
	await load_level(MAP)
	var strip := node("NavigationRegion3D/Airstrip") as OffshoreAirstrip
	await frames(30)
	assert_true(strip.runway_lit)
	(node("Units/Alpha") as Commando).global_position = strip.to_global(OffshoreAirstrip.SWITCH_BOX)
	await frames_until(func() -> bool: return not strip.runway_lit, 240)
	assert_false(strip.runway_lit, "balisage éteint depuis le coffret")


func test_shuttle_sails_to_the_airstrip() -> void:
	await load_level(MAP)
	var boat := node("NavigationRegion3D/Shuttle") as ShuttleBoat
	await frames(30)
	assert_eq(boat._berths.size(), 2, "deux escales")
	assert_true(boat.is_moored(), "à quai au départ")
	boat._wait_left = 0.1
	await frames_until(func() -> bool: return boat._sailing, 60)
	await frames_until(func() -> bool: return not boat._sailing, 4800)
	assert_eq(boat.stop_index, 1, "arrivée à la piste")
	assert_true(boat.is_moored(), "amarrée")


func test_pipeline_charge_by_a_swimmer() -> void:
	await load_level(MAP)
	var pipe := node("NavigationRegion3D/Pipeline") as SubseaPipeline
	await frames(480)
	var alpha := node("Units/Alpha") as Commando
	alpha.global_position = pipe.junction_point() + Vector3(0.5, 0.0, 0.0)
	await frames_until(func() -> bool: return pipe.planted, 600)
	assert_true(pipe.planted, "charge posée à la nage")
	pipe.fuse_left = 0.1
	await frames(10)
	assert_true(pipe.ruptured, "conduite crevée")


func test_production_platform_five_decks_linked() -> void:
	await load_level(MAP)
	var pf := node("NavigationRegion3D/ProductionPlatform") as ProductionPlatform
	await frames(60)
	var map := (node("NavigationRegion3D") as NavigationRegion3D).get_navigation_map()
	var from := Vector3(85.0, OilRig.MAIN_Y, 13.0)
	for level in ProductionPlatform.LEVELS.size():
		var goal := pf.to_global(Vector3(-20.0, ProductionPlatform.LEVELS[level], 0.0))
		var path := NavigationServer3D.map_get_path(map, from, goal, true, 1)
		assert_lt(path[path.size() - 1].distance_to(goal), 1.0, "pont %d atteint depuis l'annexe" % level)
	assert_eq(pf.level_at(pf.to_global(Vector3(0.0, ProductionPlatform.LEVELS[2] + 0.1, 0.0))), 2, "pont des machines")
	pf._apply_cut(1)
	assert_false(pf._levels[3].visible, "ponts du dessus effacés")


func test_first_person_keeps_decks_whole() -> void:
	await load_level(MAP)
	var ship := node("NavigationRegion3D/Requin") as RequinShip
	var pf := node("NavigationRegion3D/ProductionPlatform") as ProductionPlatform
	var alpha := node("Units/Alpha") as Commando
	var bravo := node("Units/Bravo") as Commando
	alpha.global_position = ship.to_global(Vector3(-15.0, RequinModel.MAIN + 0.1, 40.0))
	bravo.global_position = pf.to_global(Vector3(0.0, ProductionPlatform.LEVELS[1] + 0.1, 10.0))
	var picked: Array[Commando] = [alpha]
	SelectionManager.select(picked)
	await frames(60)
	assert_true(ship._top_floor.get_meta(OcclusionFader.FADED_META, false), "Requin coupé vu de dessus")
	assert_false(pf._levels[3].visible, "plateforme coupée vu de dessus")
	FirstPersonView.toggle(alpha)
	await frames(60)
	assert_false(ship._top_floor.get_meta(OcclusionFader.FADED_META, false), "Requin entier en vue subjective")
	assert_true(pf._levels[3].visible, "plateforme entière en vue subjective")
	FirstPersonView.toggle(alpha)
	await frames(60)
	assert_false(pf._levels[3].visible, "coupe rétablie")


func test_two_more_platforms_linked() -> void:
	await load_level(MAP)
	await frames(60)
	var map := (node("NavigationRegion3D") as NavigationRegion3D).get_navigation_map()
	var from := Vector3(85.0, OilRig.MAIN_Y, 13.0)
	for pname: String in ["ProductionPlatformSouth", "ProductionPlatformNorth"]:
		var pf := node("NavigationRegion3D/" + pname) as ProductionPlatform
		for level in ProductionPlatform.LEVELS.size():
			var goal := pf.to_global(Vector3(-20.0, ProductionPlatform.LEVELS[level], 0.0))
			var path := NavigationServer3D.map_get_path(map, from, goal, true, 1)
			assert_lt(path[path.size() - 1].distance_to(goal), 1.0, "%s : pont %d atteint depuis l'annexe" % [pname, level])


func test_prometheus_pad_raised_and_linked() -> void:
	await load_level(MAP)
	await frames(60)
	var pad := node("NavigationRegion3D/PrometheusPad") as PrometheusPad
	var ship := node("NavigationRegion3D/Prometheus") as Prometheus
	assert_almost_eq(ship.global_position.distance_to(pad.landing_point()), 0.0, 0.01, "vaisseau posé au centre de l'aire")
	assert_false(ship.in_flight, "posé")
	var map := (node("NavigationRegion3D") as NavigationRegion3D).get_navigation_map()
	var from := Vector3(0.0, OilRig.MAIN_Y, -10.0)
	for local: Vector3 in [Vector3(40, 18, -10), Vector3(-20, 10, 30), Vector3(0, 26, 30), Vector3(50, PrometheusPad.PAD_Y, -46)]:
		var goal := pad.to_global(local)
		var path := NavigationServer3D.map_get_path(map, from, goal, true, 1)
		assert_lt(path[path.size() - 1].distance_to(goal), 1.0, "aire : %s atteint depuis le complexe" % local)


func test_wind_turbines_spin_and_reachable() -> void:
	await load_level(MAP)
	var map := (node("NavigationRegion3D") as NavigationRegion3D).get_navigation_map()
	for i in 3:
		var turbine := node("NavigationRegion3D/WindTurbine%d" % (i + 1)) as WindTurbine
		var before := turbine.rotor.rotation.z
		await frames(30)
		assert_ne(turbine.rotor.rotation.z, before, "rotor %d qui tourne" % (i + 1))
		var goal := turbine.to_global(Vector3(3.0, WindTurbine.DECK_Y, 3.0))
		var path := NavigationServer3D.map_get_path(map, Vector3(-20.0, 0.2, 30.0), goal, true, 0b11)
		assert_lt(path[path.size() - 1].distance_to(goal), 1.0, "plateforme de l'éolienne %d atteinte à la nage" % (i + 1))


func test_north_platform_heliport_reachable() -> void:
	await load_level(MAP)
	await frames(60)
	var platform := node("NavigationRegion3D/ProductionPlatformNorth") as ProductionPlatform
	assert_true(platform.heliport, "hélipont surélevé")
	var map := (node("NavigationRegion3D") as NavigationRegion3D).get_navigation_map()
	var goal := platform.to_global(Vector3(ProductionPlatform.HELIPORT.get_center().x, ProductionPlatform.HELIPORT_Y, ProductionPlatform.HELIPORT.get_center().y))
	var path := NavigationServer3D.map_get_path(map, Vector3(0.0, OilRig.MAIN_Y, -10.0), goal, true, 1)
	assert_lt(path[path.size() - 1].distance_to(goal), 1.0, "hélipont atteint depuis le complexe")
	assert_eq(platform.level_at(goal), ProductionPlatform.LEVELS.size() - 1, "sur l'hélipont : pont supérieur")
	var dap := node("NavigationRegion3D/HeliportDap") as Tiltrotor
	assert_eq(dap.airframe, Tiltrotor.Airframe.DAP, "hélicoptère")
	assert_lt(dap.global_position.distance_to(goal), 0.5, "posé au centre de l'hélipont")


func test_rig_helideck_helicopter() -> void:
	await load_level(MAP)
	var dap := node("NavigationRegion3D/HelideckDap") as Tiltrotor
	assert_eq(dap.airframe, Tiltrotor.Airframe.DAP, "hélicoptère")
	var center := Vector3(OilRig.HELI.get_center().x, OilRig.HELI_Y, OilRig.HELI.get_center().y)
	assert_lt(dap.global_position.distance_to(center), 0.5, "posé au centre de l'hélipont")
	assert_false(dap.ends_mission, "sa perte ne termine pas l'essai")


func test_production_platform_helicopters() -> void:
	await load_level(MAP)
	for pair: Array in [["ProductionPlatformSouth", "SouthPlatformDap"], ["ProductionPlatform", "MainPlatformDap"]]:
		var platform := node("NavigationRegion3D/" + pair[0]) as ProductionPlatform
		var dap := node("NavigationRegion3D/" + pair[1]) as Tiltrotor
		assert_eq(dap.airframe, Tiltrotor.Airframe.DAP, "%s : hélicoptère" % pair[1])
		var pad := platform.to_global(Vector3(-12.0, ProductionPlatform.LEVELS[4], 12.0))
		assert_lt(dap.global_position.distance_to(pad), 0.5, "%s : posé sur l'aire peinte du pont supérieur" % pair[1])
		assert_false(dap.ends_mission, "%s : sa perte ne termine pas l'essai" % pair[1])

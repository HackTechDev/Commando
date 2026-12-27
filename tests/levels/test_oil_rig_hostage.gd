extends LevelTest
## Complexe pétrolier, l'otage du dortoir : de nuit, gardes endormis au
## dortoir, tourelles servies, otage à ramener en convertible.

const MAP := "res://scenes/levels/oil_rig_hostage/oil_rig_hostage.tscn"


func test_night_mission_with_sleepers_and_turret_crews() -> void:
	await load_level(MAP)
	assert_true((level as LevelRoot).darkness() > 0.9, "de nuit")
	await frames(5)
	assert_true((node("Enemies/SleeperA") as Enemy).blind, "dormeur A")
	assert_true((node("Enemies/SleeperB") as Enemy).blind, "dormeur B")
	assert_false((node("Enemies/DormGuard") as Enemy).blind, "le veilleur")
	assert_eq((node("Enemies/DormGuard") as Enemy).key_id, &"armory", "clé de l'armurerie")
	var roof := node("NavigationRegion3D/TurretRoofNE") as DefenseTurret
	assert_eq(roof.crew_at_station(), node("Enemies/RoofGunner"), "tireur au toit")
	var annex := node("NavigationRegion3D/TurretAnnexNE") as DefenseTurret
	assert_eq(annex.crew_at_station(), node("Enemies/AnnexGunner"), "tireur de l'annexe")


func test_hostage_is_in_the_dorm_and_reaches_the_convertible() -> void:
	await load_level(MAP)
	var rig := node("NavigationRegion3D/OilRig") as OilRig
	var garnier := node("Units/Garnier") as Vip
	assert_true(garnier.captive, "otage")
	var block := rig.quarters_block
	assert_eq(block.room_at(garnier.global_position), "dortoir", "au dortoir")
	var map := level.get_world_3d().navigation_map
	var landing := Vector3(106.0, OilRig.PONTOON_Y, 0.0)
	var to_dorm := NavigationServer3D.map_get_path(map, landing, garnier.global_position, true, 1)
	assert_lt(to_dorm[to_dorm.size() - 1].distance_to(garnier.global_position), 1.0, "de l'appontement au dortoir")
	var craft := node("NavigationRegion3D/Convertible") as Tiltrotor
	var ramp := craft.to_global(Vector3(0.0, 0.0, 9.0))
	var to_craft := NavigationServer3D.map_get_path(map, garnier.global_position, ramp, true, 1)
	assert_lt(to_craft[to_craft.size() - 1].distance_to(ramp), 1.5, "du dortoir au convertible")


func test_gas_leak_evacuates_guards_and_a_shot_ignites_it() -> void:
	await load_level(MAP)
	var leak := node("NavigationRegion3D/GasLeak") as GasLeak
	assert_true(leak.start_leak(), "fuite ouverte")
	var leaving := get_tree().get_nodes_in_group(&"enemies").filter(func(e: Enemy) -> bool: return e.behavior == e.errand_behavior)
	assert_gt(leaving.size(), 3, "les gardes évacuent")
	var guard := node("Enemies/CraneGuard") as Enemy
	guard.global_position = leak.global_position + Vector3(2.0, 0.0, 1.5)
	await frames(400)
	EventBus.noise_emitted.emit(leak.cloud_center(), 30.0, &"gunshot")
	await frames(5)
	assert_eq(leak.phase, GasLeak.Phase.BURNED, "embrasé")
	assert_true(guard.is_dead, "le garde dans le nuage brûle")


func test_lifeboat_alerts_the_coast_unless_guarded() -> void:
	await load_level(MAP)
	var boat := node("NavigationRegion3D/Lifeboat") as Lifeboat
	EventBus.alarm_raised.emit(Vector3(0.0, OilRig.MAIN_Y, 0.0))
	assert_gt(boat.coast_left, 0.0, "le canot est préparé")
	boat.coast_left = 0.1
	await frames(30)
	assert_ne(boat.phase, Lifeboat.Phase.HANGING, "parti alerter la côte")


func test_cameras_spot_and_the_guard_desk_cuts_them() -> void:
	await load_level(MAP)
	var camera := node("NavigationRegion3D/CameraBridge") as SecurityCamera
	var boat := node("NavigationRegion3D/Vedette") as PatrolBoat
	var alpha := node("Units/Alpha") as Commando
	for unit: Commando in get_tree().get_nodes_in_group(&"commandos"):
		boat.release(unit)
	alpha.global_position = Vector3(55.0, OilRig.MAIN_Y, 0.0)
	await frames_until(func() -> bool: return GameState.alert_level != GameState.AlertLevel.CALM, 1200)
	assert_ne(GameState.alert_level, GameState.AlertLevel.CALM, "repéré sur la passerelle")
	var rig := node("NavigationRegion3D/OilRig") as OilRig
	rig.cut_power(20.0)
	await frames(2)
	assert_false(camera.is_watching(), "éteinte sans courant")
	rig.cut_cameras()
	assert_true(camera.cut, "coupée au poste de garde")


func test_jammer_in_transmissions_blocks_the_radio_call() -> void:
	await load_level(MAP)
	var boat := node("NavigationRegion3D/Vedette") as PatrolBoat
	var alpha := node("Units/Alpha") as Commando
	for unit: Commando in get_tree().get_nodes_in_group(&"commandos"):
		boat.release(unit)
	var rig := node("NavigationRegion3D/OilRig") as OilRig
	var call := node("Enemies/RadioCall") as Reinforcements
	alpha.jammers = 1
	alpha.global_position = Vector3(88.0, OilRig.QUARTERS_BLOCK.y + 6.4, -11.0)
	await frames(5)
	assert_true(alpha.use_jammer(), "charge utilisée")
	assert_gt(rig.radio_jam_left, 0.0, "radio brouillée")
	rig.raise_general_alarm(Vector3(0.0, OilRig.MAIN_Y, 0.0))
	await frames(2)
	assert_false(call.is_counting(), "pas d'appel de renforts")


func test_wounded_hostage_needs_the_infirmary_kit() -> void:
	await load_level(MAP)
	var boat := node("NavigationRegion3D/Vedette") as PatrolBoat
	var alpha := node("Units/Alpha") as Commando
	for unit: Commando in get_tree().get_nodes_in_group(&"commandos"):
		boat.release(unit)
	var garnier := node("Units/Garnier") as Vip
	assert_true(garnier.wounded, "blessé")
	assert_false(garnier.follow(alpha), "ne suit pas, blessé")
	var infirmary := get_tree().get_first_node_in_group(Infirmary.GROUP) as Infirmary
	var rig := node("NavigationRegion3D/OilRig") as OilRig
	assert_eq(rig.quarters_block.room_at(infirmary.global_position + Vector3.UP * 0.3), "infirmerie", "à l'infirmerie")
	alpha.global_position = infirmary.global_position
	await frames_until(func() -> bool: return infirmary.carrier == alpha, 300)
	assert_eq(infirmary.carrier, alpha, "trousse prise")
	alpha.global_position = garnier.global_position + Vector3(1.0, 0.0, 0.0)
	await frames_until(func() -> bool: return not garnier.wounded, 400)
	assert_false(garnier.wounded, "soigné")
	assert_true(garnier.follow(alpha), "il suit")


func test_flare_lights_the_north_east_and_burns_aircraft() -> void:
	await load_level(MAP)
	var rig := node("NavigationRegion3D/OilRig") as OilRig
	assert_true(StreetLamp.lit_at(get_tree(), Vector3(30.0, OilRig.MAIN_Y + 1.0, -22.0)), "nord-est éclairé")
	assert_false(StreetLamp.lit_at(get_tree(), Vector3(-30.0, OilRig.MAIN_Y + 1.0, 20.0)), "sud-ouest dans le noir")
	var transport := EnemyTransport.dispatch(level, Transform3D(Basis.IDENTITY, Vector3(300.0, 0.0, 300.0)), EnemyTransport.Airframe.DAP, Callable())
	transport.depart()
	transport._flight.kill()
	transport.global_position = rig.to_global(OilRig.FLARE_MOUTH + Vector3(0.0, 6.0, 6.0))
	await frames(30)
	assert_lt(transport.structure, EnemyTransport.STRUCTURE, "la chaleur entame la coque")
	rig.close_valve(false)
	assert_false(StreetLamp.lit_at(get_tree(), Vector3(30.0, OilRig.MAIN_Y + 1.0, -22.0)), "éteinte : plus de lumière")


func test_worker_shouts_cowers_and_must_not_be_hurt() -> void:
	await load_level(MAP)
	var boat := node("NavigationRegion3D/Vedette") as PatrolBoat
	for unit: Commando in get_tree().get_nodes_in_group(&"commandos"):
		boat.release(unit)
	var deck := node("NavigationRegion3D/WorkerDeck") as RigWorker
	var annex := node("NavigationRegion3D/WorkerAnnex") as RigWorker
	assert_true(deck.visible, "de quart la nuit")
	assert_false((node("NavigationRegion3D/WorkerCellar") as RigWorker).visible, "pas encore de quart")
	watch_signals(EventBus)
	(node("Units/Alpha") as Commando).global_position = deck.global_position - deck.global_basis.z * 5.0
	await frames_until(func() -> bool: return deck.shouted, 200)
	assert_true(deck.shouted, "il crie")
	assert_signal_emitted(EventBus, "noise_emitted", "les gardes l'entendent")
	(node("Units/Bravo") as Commando).global_position = annex.global_position + annex.global_basis.z * 1.5
	await frames(10)
	assert_true(annex.cowering and not annex.shouted, "réduit au silence de près")
	annex.blast(annex.global_position, 4.0)
	var objectives := get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	var entry: Dictionary = objectives.entries.filter(func(e: Dictionary) -> bool: return e["id"] == "no_civilian_hurt")[0]
	assert_eq(entry["status"], Objectives.Status.FAILED, "bonus manqué")


func test_convertible_waits_for_the_hostage() -> void:
	await load_level(MAP)
	var craft := node("NavigationRegion3D/Convertible") as Tiltrotor
	var boat := node("NavigationRegion3D/Vedette") as PatrolBoat
	var units := get_tree().get_nodes_in_group(&"commandos")
	for unit: Commando in units:
		boat.release(unit)
	await frames(2)
	for i in units.size():
		(units[i] as Commando).global_position = craft.cabin_point(i)
	await frames(10)
	assert_eq(craft.take_off_problem(), "Garnier n'est pas à bord", "attend l'otage")
	var garnier := node("Units/Garnier") as Vip
	garnier.global_position = craft.cabin_point(units.size())
	await frames(10)
	assert_eq(craft.take_off_problem(), "", "tout le monde à bord")
	watch_signals(EventBus)
	assert_true(craft.take_off(units[0] as Commando), "décollage")
	await frames_until(func() -> bool: return get_signal_emit_count(EventBus, "objective_completed") > 0, 3000)
	assert_signal_emitted_with_parameters(EventBus, "objective_completed", [&"rig_flown"])

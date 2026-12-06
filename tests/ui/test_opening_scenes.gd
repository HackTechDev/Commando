extends GutTest
## Générique au lancement (`OpeningCredits`) et hangar derrière le menu
## (`MenuHangar`).

const FILE := "user://test_settings.cfg"
const CREDITS := "res://scenes/ui/opening_credits.tscn"

var _scene: Node


func before_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	Settings.use_file(FILE)
	OpeningCredits.played = false
	OpeningCredits.fade_menu_in = false


func after_each() -> void:
	get_tree().paused = false
	if is_instance_valid(_scene):
		_scene.free()
	OpeningCredits.played = false
	OpeningCredits.fade_menu_in = false
	Settings.use_file(Settings.PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))


func _open(path: String) -> Node:
	_scene = (load(path) as PackedScene).instantiate()
	add_child(_scene)
	return _scene


func test_credits_play_then_hand_over_to_menu() -> void:
	var credits := _open(CREDITS) as OpeningCredits
	var cinematic := credits.get_node(^"Cinematic") as IntroCinematic
	await wait_physics_frames(3)
	assert_true(cinematic.is_running(), "générique lancé sans équipe")
	assert_true(OpeningCredits.played)
	await wait_seconds(2.0)
	var aircraft := cinematic.get_node(^"Aircraft") as Node3D
	assert_lt(aircraft.global_position.x, -350.0, "l'appareil file vers l'est")
	assert_lt((aircraft.get_node(^"Model") as OspreyModel).nacelle_angle, 20.0, "en mode avion")
	watch_signals(credits)
	var skip := InputEventAction.new()
	skip.action = &"skip_cinematic"
	skip.pressed = true
	Input.parse_input_event(skip)
	await wait_physics_frames(3)
	assert_signal_emitted(credits, "done")
	assert_true(OpeningCredits.fade_menu_in, "le menu s'ouvrira sur un fondu")
	assert_false(get_tree().paused)


func test_dap_escorts_the_osprey() -> void:
	var credits := _open(CREDITS) as OpeningCredits
	var cinematic := credits.get_node(^"Cinematic") as IntroCinematic
	await wait_physics_frames(3)
	await wait_seconds(1.5)
	var lead := cinematic.get_node(^"Aircraft") as Node3D
	var escort := cinematic.get_node_or_null(^"EscortDap") as Node3D
	assert_not_null(escort, "escorte construite")
	assert_true(escort.get_node(^"Model") is DapModel, "un MH-60L DAP")
	var offset := lead.global_basis.inverse() * (escort.global_position - lead.global_position)
	assert_lt(offset.x, -10.0, "à gauche de l'Osprey")
	assert_gt(offset.z, 0.0, "en arrière")
	assert_gt(offset.y, 0.0, "plus haut")
	var rotor := escort.get_node_or_null(^"RotorSound") as AudioStreamPlayer3D
	assert_not_null(rotor, "bruit de rotor du DAP")
	assert_true(rotor.playing)
	assert_eq(rotor.stream, Sfx.stream(&"helicopter"), "son d'hélicoptère, pas celui de l'Osprey")
	assert_gt(rotor.volume_db, Tiltrotor.ROTOR_VOLUME, "plus fort que la tête, plus loin de la caméra")
	assert_not_null(escort.get_node_or_null(^"BladeSlap"), "claquement des pales")
	var second := cinematic.get_node_or_null(^"EscortDap2") as Node3D
	assert_not_null(second, "second DAP")
	var right := lead.global_basis.inverse() * (second.global_position - lead.global_position)
	assert_gt(right.x, 5.0, "à droite de l'Osprey")


func test_aircraft_fly_with_their_lights_on() -> void:
	var credits := _open(CREDITS) as OpeningCredits
	var cinematic := credits.get_node(^"Cinematic") as IntroCinematic
	await wait_physics_frames(3)
	assert_true(cinematic.aircraft_lights)
	assert_eq(cinematic._beacons.size(), 3, "feux anticollision sur l'Osprey et les deux DAP")
	var seen := {}
	for i in 40:
		await wait_physics_frames(2)
		seen[(cinematic._beacons[0]["meshes"][0] as Node3D).visible] = true
	assert_eq(seen.size(), 2, "ils clignotent")


func test_escorts_break_formation_at_the_title() -> void:
	var credits := _open(CREDITS) as OpeningCredits
	for name in ["Dap", "Dap2"]:
		var escort := credits.get_node(NodePath("Cinematic/Escorts/" + name)) as CinematicEscort
		assert_gt(escort.break_time, 0.0, "%s rompt la formation" % name)
		assert_eq(escort.offset_at(0.0), escort.position, "en formation au départ")
		assert_eq(escort.offset_at(escort.break_time + escort.break_duration), escort.break_offset, "écarté à la fin")
		assert_ne(escort.turn_at(escort.break_time + escort.break_duration), 0.0, "en virage")
	var first := credits.get_node(^"Cinematic/Escorts/Dap") as CinematicEscort
	var second := credits.get_node(^"Cinematic/Escorts/Dap2") as CinematicEscort
	assert_lt(first.break_offset.x * second.break_offset.x, 0.0, "chacun de son côté")


func test_rotor_wash_pushes_away_from_the_aircraft() -> void:
	var craft := Node3D.new()
	add_child(craft)
	craft.global_position = Vector3(0, 20, 0)
	var aircraft: Array[Node3D] = [craft]
	var near := OpeningCredits.wash_at(aircraft, Vector3(10, 0, 0))
	assert_gt(near.w, 0.0, "souffle sous l'appareil")
	assert_gt(near.x, 0.0, "il pousse vers l'extérieur")
	assert_eq(OpeningCredits.wash_at(aircraft, Vector3(80, 0, 0)).w, 0.0, "rien au loin")
	craft.global_position.y = 70.0
	assert_eq(OpeningCredits.wash_at(aircraft, Vector3(10, 0, 0)).w, 0.0, "rien sous un appareil trop haut")
	craft.free()


func test_cars_stop_under_low_aircraft() -> void:
	var credits := _open(CREDITS) as OpeningCredits
	await wait_physics_frames(2)
	assert_gt(credits._cars.size(), 10, "des voitures sur le boulevard")
	assert_not_null(credits.get_node_or_null(^"World/TrafficSedan"), "berlines")
	assert_not_null(credits.get_node_or_null(^"World/TrafficVan"), "utilitaires")
	assert_not_null(credits.get_node_or_null(^"World/ParkedSuv"), "SUV garés")
	var craft := Node3D.new()
	add_child(craft)
	craft.global_position = Vector3(20, 20, 15)
	var aircraft: Array[Node3D] = [craft]
	assert_true(OpeningCredits.must_stop(aircraft, 0.0, 15.5, 1.0), "appareil bas devant")
	assert_false(OpeningCredits.must_stop(aircraft, 0.0, 15.5, -1.0), "appareil derrière")
	craft.global_position.y = 80.0
	assert_false(OpeningCredits.must_stop(aircraft, 0.0, 15.5, 1.0), "appareil haut")
	craft.free()


func test_credits_end_with_a_fast_rope_onto_a_roof() -> void:
	var credits := _open(CREDITS) as OpeningCredits
	var cinematic := credits.get_node(^"Cinematic") as IntroCinematic
	await wait_physics_frames(3)
	assert_eq(cinematic.ending, IntroCinematic.Ending.FAST_ROPE)
	assert_almost_eq(cinematic.rope_floor, OpeningCredits.roof_height(), 0.01, "corde jusqu'au toit de l'immeuble")
	assert_eq(cinematic._crew.size(), 3, "trois opérateurs")
	for entry in cinematic._crew:
		var outfit := (entry["figure"] as SoldierModel).outfit
		assert_eq(outfit.headwear, &"helmet", "casqués")
		assert_true(outfit.vest and outfit.backpack and outfit.headset, "équipés")
		assert_false(outfit.is_civilian(), "en treillis")
	# Fin de la scène : stationnaire, train rentré, nacelles verticales,
	# chacun à sa place sur le toit, un genou à terre, en joue.
	for k in 40:
		cinematic._update(cinematic.duration - 0.5, 0.1)
	var model := cinematic._model as OspreyModel
	assert_eq(model.gear_out, 0.0, "train rentré")
	assert_almost_eq(model.nacelle_angle, 90.0, 8.0, "nacelles relevées")
	var top := cinematic.rope_top()
	assert_gt(top.y - cinematic.ramp_end().y, 1.5, "corde accrochée sous la queue, au-dessus du bout de la rampe")
	var roof := OpeningCredits.ROOF_CENTER
	for entry in cinematic._crew:
		var body := entry["body"] as Node3D
		var figure := entry["figure"] as SoldierModel
		assert_almost_eq(body.global_position.distance_to((entry["home"] as Transform3D).origin), 0.0, 0.05, "à sa place")
		assert_almost_eq(body.global_position.y, OpeningCredits.roof_height(), 0.05, "sur le toit")
		assert_lt(absf(body.global_position.x - roof.x), OpeningCredits.ROOF_SIZE.x * 0.5, "dans l'emprise")
		assert_lt(absf(body.global_position.z - roof.z), OpeningCredits.ROOF_SIZE.y * 0.5, "dans l'emprise")
		assert_eq(figure.posture, SoldierModel.Posture.CROUCHED)
		assert_true(figure.aiming, "en joue")


func test_assault_kit_keeps_the_person() -> void:
	var casual := OperatorProfile.defaults(0)
	casual.set_clothing(&"casual")
	casual.sunglasses = true
	var kit := casual.assault_kit()
	assert_false(kit.is_civilian())
	assert_eq(kit.headwear, &"helmet")
	assert_true(kit.vest and kit.nvg and kit.knee_pads)
	assert_false(kit.sunglasses)
	assert_eq(kit.name, casual.name, "même personne")
	assert_eq(casual.clothing, &"casual", "profil d'origine intact")


func test_towers_carry_blinking_obstacle_lights() -> void:
	var credits := _open(CREDITS) as OpeningCredits
	await wait_physics_frames(2)
	var lights := credits.get_node_or_null(^"World/ObstacleLights") as MultiMeshInstance3D
	assert_not_null(lights)
	assert_gt(lights.multimesh.instance_count, 10, "un balisage par tour")
	assert_true(OpeningCredits.obstacle_lit(0.2))
	assert_false(OpeningCredits.obstacle_lit(1.2), "ils clignotent")


func test_city_details_bridge_boat_and_birds() -> void:
	var credits := _open(CREDITS) as OpeningCredits
	await wait_physics_frames(2)
	assert_not_null(credits.get_node_or_null(^"World/Bridge"), "pont")
	assert_not_null(credits.get_node_or_null(^"World/Boat"), "bateau")
	assert_gt(OpeningCredits.boat_at(10.0).z, OpeningCredits.boat_at(0.0).z, "il remonte le fleuve")
	assert_eq(credits._bird_state.size(), OpeningCredits.BIRDS)
	var craft := Node3D.new()
	add_child(craft)
	craft.global_position = credits._bird_state[0]["rest"] + Vector3(0, 20, 0)
	var aircraft: Array[Node3D] = [craft]
	for k in 30:
		credits._fly_birds(0.1, aircraft)
	assert_true(credits._bird_state[0]["flying"], "envol au passage d'un appareil")
	assert_gt((credits._bird_state[0]["at"] as Vector3).y, (credits._bird_state[0]["rest"] as Vector3).y, "il monte")
	craft.free()


func test_cockpit_shot_sees_through_the_canopy() -> void:
	var credits := _open(CREDITS) as OpeningCredits
	var cinematic := credits.get_node(^"Cinematic") as IntroCinematic
	await wait_physics_frames(3)
	var cockpit := credits.get_node(^"Cinematic/Shots/Cockpit") as CinematicShot
	assert_true(cockpit.inside)
	assert_eq(cockpit.frame, CinematicShot.Frame.AIRCRAFT)
	assert_not_null(credits.get_node_or_null(^"Cinematic/Shots/Travelling"), "travelling le long des façades")
	var glass := cinematic._model._materials[&"glass"] as StandardMaterial3D
	cinematic._update(cockpit.start + 0.5, 0.05)
	assert_eq(glass.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA, "vitrage transparent dans le cockpit")
	cinematic._update(cockpit.start + 2.5, 0.05)
	assert_eq(glass.transparency, BaseMaterial3D.TRANSPARENCY_DISABLED, "opaque dans les plans extérieurs")


func test_city_fades_and_music_rises_to_the_title() -> void:
	var sound := CreditsSound.new()
	add_child_autofree(sound)
	sound.update(1.0)
	var city_start := sound._city.volume_db
	var drone_start := sound._drone.volume_db
	sound.update(sound.city_fade.y + 1.0)
	assert_false(sound._city.playing, "la rumeur s'est effacée à l'arrivée de la formation")
	sound.update(sound.title_time)
	assert_gt(sound._drone.volume_db, drone_start + 15.0, "la nappe monte jusqu'au titre")
	assert_gt(city_start, -20.0)
	sound.update(sound.end)
	assert_false(sound._drone.playing, "tout s'éteint à la fin")


func test_radio_lines_crackle_once() -> void:
	var credits := _open(CREDITS) as OpeningCredits
	var cinematic := credits.get_node(^"Cinematic") as IntroCinematic
	await wait_physics_frames(3)
	var radio: Array[CinematicLine] = []
	for line in cinematic.subtitles:
		if line.radio:
			radio.append(line)
	assert_gt(radio.size(), 3, "échanges radio sous-titrés")
	assert_true(radio.any(func(line: CinematicLine) -> bool: return line.text.contains("Venom 07 et 12 en position")))
	var crackles: Array[StringName] = []
	var listen := func(sound: StringName, _at: Vector3) -> void: crackles.append(sound)
	Sfx.played.connect(listen)
	cinematic._dress(radio[0].start + 0.1)
	cinematic._dress(radio[0].start + 0.5)
	Sfx.played.disconnect(listen)
	assert_eq(crackles.count(&"radio"), 1, "un grésillement par message")


func test_title_is_written_then_swept() -> void:
	var credits := _open(CREDITS) as OpeningCredits
	var cinematic := credits.get_node(^"Cinematic") as IntroCinematic
	await wait_physics_frames(3)
	assert_gt(cinematic.title_reveal, 0.0)
	cinematic._dress(cinematic.title_time.x + cinematic.title_reveal * 0.5)
	assert_between(cinematic._title.visible_ratio, 0.3, 0.7, "titre à moitié écrit")
	cinematic._dress(cinematic.title_time.x + cinematic.title_reveal + 0.55)
	assert_eq(cinematic._title.visible_ratio, 1.0)
	var sweep: float = (cinematic._title.material as ShaderMaterial).get_shader_parameter(&"sweep")
	assert_between(sweep, 0.2, 0.8, "le reflet traverse le titre")
	var credit := false
	for line in cinematic.subtitles:
		credit = credit or line.text.begins_with("Un jeu ")
	assert_true(credit, "crédits « Un jeu de… »")


func test_closing_credits_lift_off_then_tilt_the_nacelles() -> void:
	var closing := _open("res://scenes/ui/closing_credits.tscn") as OpeningCredits
	var cinematic := closing.get_node(^"Cinematic") as IntroCinematic
	await wait_physics_frames(3)
	var model := cinematic._model as OspreyModel
	var lift_off: float = cinematic._keys(&"Departure")[0][0]
	assert_gt(cinematic.vertical_climb, 0.0)
	var t := lift_off - 1.0
	while t < lift_off + cinematic.vertical_climb:
		t += 0.1
		cinematic._update(t, 0.1)
		assert_almost_eq(model.nacelle_angle, 90.0, 0.5, "nacelles verticales à %.1f s" % t)
	assert_gt(cinematic._holder.global_position.y - 28.2, 3.0, "il a quitté le toit")
	var last := model.nacelle_angle
	while t < lift_off + cinematic.vertical_climb + cinematic.conversion_time:
		t += 0.1
		cinematic._update(t, 0.1)
		assert_true(model.nacelle_angle <= last + 0.01, "les nacelles basculent vers l'avant sans revenir")
		last = model.nacelle_angle
	assert_lt(model.nacelle_angle, 5.0, "mode avion, hélices face à la route")


func test_closing_credits_board_the_team_and_fly_away() -> void:
	var closing := _open("res://scenes/ui/closing_credits.tscn") as OpeningCredits
	var cinematic := closing.get_node(^"Cinematic") as IntroCinematic
	await wait_physics_frames(3)
	assert_true(closing.closing)
	assert_eq(cinematic.ending, IntroCinematic.Ending.BOARDING)
	assert_true(Settings.closing_credits(), "option cochée par défaut")
	cinematic._update(0.5, 0.05)
	var landed := cinematic._holder.global_position
	for entry in cinematic._crew:
		var figure := entry["figure"] as SoldierModel
		assert_true(figure.aiming, "en joue à sa place, en attendant")
		assert_almost_eq((entry["body"] as Node3D).global_position.distance_to((entry["home"] as Transform3D).origin), 0.0, 0.01)
	cinematic._update(cinematic.ramp_close, 0.05)
	for entry in cinematic._crew:
		assert_true((entry["figure"] as SoldierModel).seated, "tout le monde assis avant la fermeture de la rampe")
	# En vol, image par image : l'équipe reste à bord (le trajet de la
	# course ne s'allonge pas quand l'appareil s'élève).
	var t := cinematic.ramp_close
	while t < 20.0:
		t += 0.1
		cinematic._update(t, 0.1)
	for entry in cinematic._crew:
		assert_lt((entry["body"] as Node3D).global_position.distance_to(cinematic._holder.global_position), 5.0, "à bord en vol")
		assert_true((entry["figure"] as SoldierModel).seated)
	cinematic._update(cinematic.duration - 1.0, 0.05)
	assert_gt(cinematic._holder.global_position.distance_to(landed), 150.0, "l'appareil est reparti")
	var last_radio := ""
	for line in cinematic.subtitles:
		if line.radio:
			last_radio = line.text
	assert_string_contains(last_radio, "Fin de transmission")
	cinematic.finished.disconnect(get_tree().quit)


func test_pigeons_come_back_to_the_empty_roof() -> void:
	var closing := _open("res://scenes/ui/closing_credits.tscn") as OpeningCredits
	var cinematic := closing.get_node(^"Cinematic") as IntroCinematic
	await wait_physics_frames(3)
	cinematic.finished.disconnect(get_tree().quit)
	assert_gt(closing.birds_return, 0.0)
	var rest: Vector3 = closing._bird_state[0]["rest"]
	closing._land_birds(1.0)
	assert_gt(closing._birds.multimesh.get_instance_transform(0).origin.distance_to(rest), 50.0, "partis tant que l'appareil est là")
	closing._land_birds(closing.birds_return + 10.0)
	assert_almost_eq(closing._birds.multimesh.get_instance_transform(0).origin.distance_to(rest), 0.0, 0.01, "revenus sur le parapet")


func test_credits_play_once_per_launch() -> void:
	OpeningCredits.played = true
	var credits := _open(CREDITS) as OpeningCredits
	await wait_physics_frames(3)
	assert_null(credits.get_node_or_null(^"Cinematic"), "pas de second générique")
	assert_false(OpeningCredits.fade_menu_in)


func test_credits_can_be_turned_off() -> void:
	Settings.set_value("gameplay", "opening_credits", false)
	var credits := _open(CREDITS) as OpeningCredits
	await wait_physics_frames(3)
	assert_null(credits.get_node_or_null(^"Cinematic"))


func test_menu_shows_the_hangar_and_the_team() -> void:
	var menu := _open(LevelCatalog.MENU_SCENE) as MainMenu
	await wait_physics_frames(2)
	assert_not_null(menu.hangar, "hangar derrière le menu")
	assert_eq(menu.get_child(0), menu.hangar, "derrière tout le reste")
	assert_false((menu.get_node(^"Background") as CanvasItem).visible)
	assert_eq((menu.get_node(^"Center") as Control).anchor_right, MainMenu.HANGAR_MENU_SHARE, "menu à gauche")
	assert_eq(menu.hangar._figures.size(), 3, "trois opérateurs")
	assert_true(menu.hangar._figures[1].seated, "le deuxième est assis")
	var pacing := menu.hangar._holders[2].global_position
	await wait_seconds(1.0)
	assert_gt(menu.hangar._holders[2].global_position.distance_to(pacing), 0.5, "le troisième marche")
	assert_eq(get_viewport().get_camera_3d(), menu.hangar._view, "caméra du hangar")


func test_hangar_team_looks_up_when_a_mission_is_hovered() -> void:
	var menu := _open(LevelCatalog.MENU_SCENE) as MainMenu
	await wait_physics_frames(2)
	var hangar := menu.hangar
	var card := menu._levels.get_child(0) as Control
	card.mouse_entered.emit()
	await wait_seconds(1.0)
	assert_eq(hangar._attention, 1.0, "mission survolée : l'équipe s'interrompt")
	var eye := hangar._view.global_position
	for figure in hangar._figures:
		assert_eq(figure.look_target, eye, "chacun regarde le joueur")
	assert_false(hangar._figures[0].aiming)
	var pacing := hangar._holders[2].global_position
	await wait_seconds(0.5)
	assert_almost_eq(hangar._holders[2].global_position.distance_to(pacing), 0.0, 0.01, "le marcheur s'est arrêté")
	card.mouse_exited.emit()
	await wait_seconds(1.0)
	assert_eq(hangar._attention, 0.0, "il reprend")
	assert_eq(hangar._figures[2].look_target, Vector3.INF)


func test_hangar_team_boards_when_a_mission_is_launched() -> void:
	MenuHangar.boarding_enabled = true
	var menu := _open(LevelCatalog.MENU_SCENE) as MainMenu
	await wait_physics_frames(2)
	var hangar := menu.hangar
	var boarded := [false]
	hangar.boarded.connect(func() -> void: boarded[0] = true)
	hangar.board()
	assert_true(hangar.is_boarding())
	await wait_seconds(MenuHangar.BOARD_TIME + 0.3)
	MenuHangar.boarding_enabled = false
	assert_true(boarded[0], "montée à bord finie")
	var floor := hangar._osprey.to_global(Vector3(0, hangar._osprey.floor_height, hangar._osprey.cabin_back))
	for i in hangar._figures.size():
		assert_false(hangar._figures[i].seated, "debout")
		var inside := hangar._osprey.to_local(hangar._holders[i].global_position)
		assert_lt(inside.z, hangar._osprey.cabin_back, "dans la soute")
		assert_almost_eq(hangar._holders[i].global_position.y, floor.y, 0.05, "sur le plancher")


func test_hangar_board_shows_the_hovered_mission() -> void:
	var menu := _open(LevelCatalog.MENU_SCENE) as MainMenu
	await wait_physics_frames(2)
	var hangar := menu.hangar
	assert_not_null(hangar._board, "tableau de mission")
	assert_not_null(hangar._board_map.albedo_texture, "une carte (ou du papier quadrillé)")
	var card := menu._levels.get_child(1) as Control
	var level := LevelCatalog.find(card.get_meta(&"key"))
	card.mouse_entered.emit()
	await wait_physics_frames(1)
	assert_string_contains(hangar._board_title.text, String(level["title"]).to_upper())
	assert_true(hangar.board_focus().is_finite())


func test_hangar_rack_holds_weapons() -> void:
	var menu := _open(LevelCatalog.MENU_SCENE) as MainMenu
	await wait_physics_frames(2)
	var rack := menu.hangar._built.get_node(^"Rack")
	for kind in MenuHangar.RACK_WEAPONS:
		assert_not_null(rack.get_node_or_null(NodePath(String(kind).to_pascal_case())), "arme %s" % kind)
	var gun := SoldierModel.weapon_prop(&"dmr")
	assert_gt(gun.get_child_count(), 5, "arme seule construite")
	gun.free()


func test_menu_without_hangar() -> void:
	Settings.set_value("gameplay", "menu_hangar", false)
	var menu := _open(LevelCatalog.MENU_SCENE) as MainMenu
	await wait_physics_frames(2)
	assert_null(menu.hangar)
	assert_true((menu.get_node(^"Background") as CanvasItem).visible)
	assert_eq((menu.get_node(^"Center") as Control).anchor_right, 1.0)


func test_menu_fades_in_after_the_credits() -> void:
	OpeningCredits.fade_menu_in = true
	var menu := _open(LevelCatalog.MENU_SCENE) as MainMenu
	assert_not_null(menu.get_node_or_null(^"FadeIn"))
	assert_false(OpeningCredits.fade_menu_in, "une seule fois")

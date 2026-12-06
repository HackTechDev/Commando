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
	assert_not_null(credits.get_node_or_null(^"World/Headlights"), "phares")
	var craft := Node3D.new()
	add_child(craft)
	craft.global_position = Vector3(20, 20, 15)
	var aircraft: Array[Node3D] = [craft]
	assert_true(OpeningCredits.must_stop(aircraft, 0.0, 15.5, 1.0), "appareil bas devant")
	assert_false(OpeningCredits.must_stop(aircraft, 0.0, 15.5, -1.0), "appareil derrière")
	craft.global_position.y = 80.0
	assert_false(OpeningCredits.must_stop(aircraft, 0.0, 15.5, 1.0), "appareil haut")
	craft.free()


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

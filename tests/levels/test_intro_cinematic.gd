extends LevelTest
## Cinématique d'ouverture (`IntroCinematic`) de « Convoi de nuit » :
## jeu en pause pendant la scène, puis chacun à sa place de départ.

const CONVOY := "res://scenes/levels/convoy/convoy.tscn"


func after_each() -> void:
	IntroCinematic.enabled = false
	super.after_each()


func _homes() -> Dictionary:
	var homes := {}
	for node in level.get_tree().get_nodes_in_group(&"commandos"):
		homes[node.name] = (node as Node3D).global_position
	return homes


func test_disabled_cinematic_leaves_the_game_running() -> void:
	await load_level(CONVOY)
	assert_null(level.get_node_or_null(^"IntroCinematic"), "retirée")
	assert_false(level.get_tree().paused)


func test_cinematic_pauses_then_hands_over() -> void:
	IntroCinematic.enabled = true
	await load_level(CONVOY)
	var cine := level.get_node_or_null(^"IntroCinematic") as IntroCinematic
	assert_not_null(cine)
	assert_true(cine.is_running(), "lancée une fois la carte prête")
	assert_true(level.get_tree().paused, "jeu en pause")
	assert_false((level.get_node(^"HUD") as CanvasLayer).visible, "interface masquée")
	await wait_seconds(8.0)
	var alpha := node("Units/Alpha") as Commando
	assert_gt(alpha.global_position.y, 0.5, "dans la soute de l'appareil en vol")
	await wait_seconds(cine.duration - 8.0 + 0.5)
	assert_false(is_instance_valid(cine), "terminée")
	assert_false(level.get_tree().paused, "la partie commence")
	assert_true((level.get_node(^"HUD") as CanvasLayer).visible)
	assert_eq(alpha.global_position, Vector3(-32.5, 0, 42), "à sa place de départ")
	assert_eq(alpha.posture, SoldierModel.Posture.CROUCHED, "un genou à terre")


func test_skip_goes_straight_to_the_start() -> void:
	IntroCinematic.enabled = true
	await load_level(CONVOY)
	var cine := level.get_node(^"IntroCinematic") as IntroCinematic
	await wait_seconds(2.0)
	var escape := InputEventAction.new()
	escape.action = &"skip_cinematic"
	escape.pressed = true
	Input.parse_input_event(escape)
	await wait_physics_frames(3)
	assert_false(is_instance_valid(cine), "passée")
	assert_false(level.get_tree().paused)
	assert_eq((node("Units/Charlie") as Node3D).global_position, Vector3(-32.5, 0, 37))
	assert_eq(level.get_viewport().get_camera_3d(), (node("CameraRig") as Node).find_children("*", "Camera3D", true, false)[0], "caméra de jeu rendue")


func test_scene_holds_path_and_shots() -> void:
	IntroCinematic.enabled = true
	await load_level(CONVOY)
	var cine := level.get_node(^"IntroCinematic") as IntroCinematic
	var approach := cine._keys(&"Approach")
	assert_eq(approach.size(), 6, "points de l'arrivée")
	assert_eq((approach[approach.size() - 1][1] as Vector3), Vector3.ZERO, "dernier point : la pose")
	assert_eq(cine._shots().size(), 6, "plans")
	assert_eq(cine._shots()[0].start, 0.0)
	# Le nez vers l'est : la rampe (+Z) regarde l'équipe, à l'ouest.
	assert_lt((cine.to_global(Vector3(0, 0, 8)) - cine.global_position).x, 0.0)
	cine.skip()


func test_hover_insertion_ends_aboard_the_real_aircraft() -> void:
	IntroCinematic.enabled = true
	await load_level("res://scenes/levels/night/night.tscn")
	var cine := level.get_node(^"IntroCinematic") as IntroCinematic
	var aircraft := node("NavigationRegion3D/Extraction") as Tiltrotor
	assert_true(cine.is_running())
	assert_eq(cine.ending, IntroCinematic.Ending.HOVER)
	assert_false(aircraft.visible, "le vrai appareil masqué pendant la scène")
	assert_eq(cine.airframe, aircraft.airframe, "même cellule que le vrai")
	var seats := _homes()
	await wait_seconds(11.0)
	var shown := cine.get_node(^"Aircraft") as Node3D
	assert_almost_eq(shown.global_position, aircraft.global_position, Vector3.ONE * 0.6, "stationnaire à la place du vrai")
	assert_ne((node("Units/Alpha") as Node3D).global_position, seats["Alpha"], "levé dans l'allée")
	cine.skip()
	await wait_physics_frames(3)
	assert_true(aircraft.visible, "le vrai appareil rendu")
	assert_true(aircraft.is_airborne, "toujours en vol stationnaire")
	for name: String in seats:
		assert_almost_eq((node("Units/" + name) as Node3D).global_position, seats[name] as Vector3, Vector3.ONE * 0.05, "%s à sa place à bord" % name)
	assert_false(level.get_tree().paused)


# --- « Base aérienne » ------------------------------------------------------------

func test_airbase_lands_south_and_hands_over() -> void:
	IntroCinematic.enabled = true
	await load_level("res://scenes/levels/airbase/airbase.tscn")
	var cine := level.get_node_or_null(^"IntroCinematic") as IntroCinematic
	assert_not_null(cine)
	assert_true(cine.is_running())
	assert_eq(cine.ending, IntroCinematic.Ending.LANDING)
	# Posé au sud de la clôture, la rampe (+Z) tournée vers l'équipe, au nord.
	assert_gt(cine.global_position.z, 40.0)
	assert_lt(cine.to_global(Vector3(0, 0, 8)).z, cine.global_position.z)
	assert_eq(cine.subtitles.size(), 4)
	await wait_seconds(cine.duration + 0.5)
	assert_false(is_instance_valid(cine), "terminée")
	assert_false(level.get_tree().paused)
	assert_eq((node("Units/Alpha") as Node3D).global_position, Vector3(0, 0, 29), "à sa place de départ")

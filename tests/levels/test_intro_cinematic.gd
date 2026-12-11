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


# --- Cinématiques des cartes de l'onglet « Mission » ------------------------------

func test_hover_maps_end_aboard_their_insertion_aircraft() -> void:
	IntroCinematic.enabled = true
	for path: String in ["res://scenes/levels/command_center/command_center.tscn", "res://scenes/levels/blackout/blackout.tscn", "res://scenes/levels/hornets/hornets.tscn", "res://scenes/levels/airlift/airlift.tscn", "res://scenes/levels/frontline/frontline.tscn", "res://scenes/levels/mantis_lz/mantis_lz.tscn"]:
		await load_level(path)
		var cine := level.get_node_or_null(^"IntroCinematic") as IntroCinematic
		assert_not_null(cine, path)
		assert_true(cine.is_running(), path)
		assert_eq(cine.ending, IntroCinematic.Ending.HOVER, path)
		assert_eq(cine.subtitles.size(), 4, path)
		var seats := _homes()
		cine.skip()
		await wait_physics_frames(3)
		assert_false(level.get_tree().paused, path)
		for name: String in seats:
			assert_almost_eq((node("Units/" + name) as Node3D).global_position, seats[name] as Vector3, Vector3.ONE * 0.05, "%s à bord (%s)" % [name, path])


func test_landing_maps_set_down_south_of_the_team() -> void:
	IntroCinematic.enabled = true
	var starts := {
		"res://scenes/levels/polar_station/polar_station.tscn": Vector3(-2.5, 0, 41),
		"res://scenes/levels/rainy_district/rainy_district.tscn": Vector3(-2.5, 0, 55),
		"res://scenes/levels/silentpass/silentpass.tscn": Vector3(-32.5, 0, 40),
		"res://scenes/levels/snatch/snatch.tscn": Vector3(-34.5, 0, 40),
		"res://scenes/levels/tower/tower.tscn": Vector3(-4, 0, 38),
	}
	for path: String in starts:
		await load_level(path)
		var cine := level.get_node_or_null(^"IntroCinematic") as IntroCinematic
		assert_not_null(cine, path)
		assert_eq(cine.ending, IntroCinematic.Ending.LANDING, path)
		# Posé derrière l'équipe, la rampe (+Z) tournée vers elle, au nord.
		var alpha_start := starts[path] as Vector3
		assert_gt(cine.global_position.z, alpha_start.z, path)
		assert_lt(cine.to_global(Vector3(0, 0, 8)).z, cine.global_position.z, path)
		cine.skip()
		await wait_physics_frames(3)
		assert_eq((node("Units/Alpha") as Node3D).global_position, alpha_start, path)


func test_maps_set_down_north_of_the_team_ramp_towards_it() -> void:
	## Pas de place au sud : la mer (« Eaux noires »), le bord de la carte
	## (« Embuscade », « Passage en force », « Rouleau compresseur ») ; l'appareil se pose au nord,
	## rampe vers l'équipe.
	IntroCinematic.enabled = true
	var starts := {
		"res://scenes/levels/ambush/ambush.tscn": Vector3(-36, 0, 42),
		"res://scenes/levels/breakthrough/breakthrough.tscn": Vector3(-36, 0, 42),
		"res://scenes/levels/harbor/harbor.tscn": Vector3(-62, 0, 0),
		"res://scenes/levels/steamroller/steamroller.tscn": Vector3(-46, 0, 24),
	}
	for path: String in starts:
		await load_level(path)
		var cine := level.get_node_or_null(^"IntroCinematic") as IntroCinematic
		assert_not_null(cine, path)
		var alpha_start := starts[path] as Vector3
		assert_lt(cine.global_position.z, alpha_start.z, path)
		assert_gt(cine.to_global(Vector3(0, 0, 8)).z, cine.global_position.z, path)
		cine.skip()
		await wait_physics_frames(3)
		assert_eq((node("Units/Alpha") as Node3D).global_position, alpha_start, path)


func test_walker_valley_sets_down_west_of_the_team_ramp_towards_it() -> void:
	## Le marcheur au nord, le bord de la carte au sud : pose à l'ouest.
	IntroCinematic.enabled = true
	await load_level("res://scenes/levels/walker_valley/walker_valley.tscn")
	var cine := level.get_node_or_null(^"IntroCinematic") as IntroCinematic
	assert_not_null(cine)
	var alpha_start := Vector3(-2, 0, 38)
	assert_lt(cine.global_position.x, alpha_start.x)
	assert_gt(cine.to_global(Vector3(0, 0, 8)).x, cine.global_position.x)
	cine.skip()
	await wait_physics_frames(3)
	assert_eq((node("Units/Alpha") as Node3D).global_position, alpha_start)


func test_beachhead_fast_ropes_onto_the_hovercraft() -> void:
	## Pas de pose sur le pont encombré : stationnaire et descente en corde.
	IntroCinematic.enabled = true
	await load_level("res://scenes/levels/beachhead/beachhead.tscn")
	var cine := level.get_node_or_null(^"IntroCinematic") as IntroCinematic
	assert_not_null(cine)
	assert_eq(cine.ending, IntroCinematic.Ending.FAST_ROPE)
	assert_almost_eq(cine.global_position.y, 7.6, 0.01, "nœud sur le pont")
	assert_gt(cine.ramp_close, cine.run_start + 2.0 * cine.run_stagger + 3.0, "corde larguée après le dernier")
	var alpha_start := Vector3(-2, 7.65, 141)
	cine.skip()
	await wait_physics_frames(3)
	assert_eq((node("Units/Alpha") as Node3D).global_position, alpha_start)


func test_title_wording_follows_the_hour() -> void:
	assert_eq(IntroCinematic.insertion_label("02:30"), "insertion de nuit")
	assert_eq(IntroCinematic.insertion_label("22:30"), "insertion de nuit")
	assert_eq(IntroCinematic.insertion_label("18:20"), "insertion au crépuscule")
	assert_eq(IntroCinematic.insertion_label("07:10"), "insertion à l'aube")
	assert_eq(IntroCinematic.insertion_label("13:40"), "insertion de jour")

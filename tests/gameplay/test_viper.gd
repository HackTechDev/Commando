extends LevelTest
## Viper (blindé lourd à coupole) : montée et descente par l'échelle,
## coupole qui arrête les balles, caisse découpée autour des occupants (O),
## épave, et arrivée au drapeau de « Rouleau compresseur ».

const TEST_MAP := "res://scenes/levels/test_viper/test_viper.tscn"
const STEAMROLLER := "res://scenes/levels/steamroller/steamroller.tscn"

var viper: Viper
var alpha: Commando


func _load(path: String = TEST_MAP) -> void:
	await load_level(path)
	viper = node("NavigationRegion3D/Viper") as Viper
	alpha = node("Units/Alpha") as Commando


# --- Échelle ------------------------------------------------------------------

## Envoyé à bord, l'opérateur gagne le pied de l'échelle, grimpe et prend
## une place ; renvoyé à terre, il redescend par l'échelle.
func test_board_and_leave_by_the_ladder() -> void:
	await _load()
	assert_true(viper.request_board(alpha, true), "ordre de monter accepté")
	var frames_in := await frames_until(func() -> bool: return alpha.riding == viper, 1500)
	assert_gt(frames_in, -1, "Alpha monte à bord")
	assert_gt(viper.seat_of(alpha), -1, "Alpha a une place")
	assert_eq(viper.drive_problem(), "", "personne sur l'échelle une fois assis")
	assert_true(viper.dismount(alpha), "ordre de descendre accepté")
	assert_ne(viper.drive_problem(), "", "pas de départ pendant la descente")
	var frames_out := await frames_until(func() -> bool: return alpha.riding == null and alpha.visible and alpha.global_position.y < 0.5, 900)
	assert_gt(frames_out, -1, "Alpha redescend au sol")
	assert_eq(viper.seat_of(alpha), -1, "sa place est libérée")
	await frames_until(func() -> bool: return viper.drive_problem() == "", 300)
	assert_eq(viper.drive_problem(), "", "échelle libre après la descente")


## Huit places : le neuvième ne monte pas.
func test_no_boarding_when_full() -> void:
	await _load()
	var scene := load("res://scenes/units/commando.tscn") as PackedScene
	for index in viper.seats.size():
		var unit := alpha
		if index > 0:
			unit = scene.instantiate() as Commando
			unit.use_roster = false
			level.get_node("Units").add_child(unit)
			unit.global_position = Vector3(-20 - index, 0, 20)
		assert_true(viper.seat(unit), "place %d" % index)
	var bravo := node("Units/Bravo") as Commando
	assert_false(viper.request_board(bravo, false), "plus de place")


# --- Coupole --------------------------------------------------------------------

## La coupole a son propre corps, sur la couche des obstacles : un rayon
## tiré d'en haut sur son centre la touche, et ses coups abîment le Viper.
func test_dome_stops_bullets() -> void:
	await _load()
	var dome := (viper.model as ViperModel).dome_body
	assert_not_null(dome, "corps de la coupole")
	assert_true(dome.collision_layer & Door.LAYER_OCCLUDERS != 0, "la coupole masque la vue")
	assert_true(viper.body_rids().has(dome.get_rid()), "la coupole fait partie du Viper (tirs, visée)")
	var top := dome.to_global(Vector3(0.0, 2.45, ViperModel.DOME_HUB))
	var space := (level as Node3D).get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(top + Vector3.UP * 20.0, top + Vector3.DOWN * 3.0)
	var hit := space.intersect_ray(query)
	assert_false(hit.is_empty(), "le rayon touche quelque chose")
	assert_eq(hit.get("collider"), dome, "c'est la coupole qui arrête la balle")
	var before := viper.structure
	dome.take_shot(100.0, top, top + Vector3.UP * 20.0)
	assert_lt(viper.structure, before, "le coup sur la coupole abîme le Viper")
	assert_almost_eq(before - viper.structure, 100.0 * Viper.ARMOR, 0.01, "avec le blindage du Viper")


## La coupole tourne : son corps de collision la suit.
func test_dome_body_turns_with_the_dome() -> void:
	await _load()
	var model := viper.model as ViperModel
	var dome := model.dome_body
	var before := dome.global_basis
	model.turret.rotation.y += 1.2
	await frames(3)
	assert_false(dome.global_basis.is_equal_approx(before), "le corps a tourné avec la coupole")


# --- Caisse découpée (O) ------------------------------------------------------

func test_cutaway_shows_the_crew() -> void:
	await _load()
	assert_false(viper.toggle_cutaway(), "Viper vide : rien à montrer")
	assert_false(viper.crew_shown)
	assert_true(viper.seat(alpha))
	await frames(2)
	assert_false(alpha.visible, "équipage enfermé, caché")
	assert_true(viper.toggle_cutaway(), "O : caisse découpée")
	assert_true(viper.crew_shown)
	assert_true(alpha.visible, "Alpha visible à sa place")
	assert_eq(viper.shown_riders(), [alpha] as Array[Commando], "Alpha désignable")
	assert_true(viper.toggle_cutaway(), "O à nouveau : caisse opaque")
	assert_false(viper.crew_shown)
	assert_false(alpha.visible, "Alpha à nouveau caché")
	assert_true(viper.shown_riders().is_empty())


## Caisse découpée, le dernier occupant descend : elle redevient opaque.
func test_cutaway_closes_when_empty() -> void:
	await _load()
	assert_true(viper.seat(alpha))
	assert_true(viper.toggle_cutaway())
	assert_true(viper.dismount(alpha))
	var closed := await frames_until(func() -> bool: return not viper.crew_shown, 120)
	assert_gt(closed, -1, "caisse opaque une fois vide")


## O agit sur tous les Viper occupés, et seulement sur eux.
func test_toggle_cutaways_only_occupied() -> void:
	await _load()
	var olive := node("NavigationRegion3D/ViperOlive") as Viper
	assert_false(Viper.toggle_cutaways(get_tree()), "aucun Viper occupé")
	assert_true(viper.seat(alpha))
	assert_true(Viper.toggle_cutaways(get_tree()))
	assert_true(viper.crew_shown)
	assert_false(olive.crew_shown, "le Viper vide reste opaque")


# --- Épave ----------------------------------------------------------------------

func test_wreck_throws_the_crew_out() -> void:
	await _load()
	assert_true(viper.seat(alpha))
	assert_true(viper.toggle_cutaway())
	var health := alpha.health.health
	viper.take_shot(Viper.VIPER_STRUCTURE / Viper.ARMOR * 2.0, viper.global_position + Vector3(0, 4, 0), Vector3(30, 4, 0))
	assert_true(viper.is_wrecked, "épave")
	assert_eq(alpha.riding, null, "Alpha n'est plus à bord")
	assert_eq(viper.seat_of(alpha), -1)
	assert_lt(alpha.health.health, health, "Alpha est blessé par la destruction")
	await frames(2)
	assert_true(alpha.visible, "Alpha dehors, visible")
	assert_false(viper.crew_shown, "plus de caisse découpée sur l'épave")
	assert_false(viper.toggle_cutaway(), "O sans effet sur l'épave")
	assert_false(viper.request_board(alpha, false), "on ne remonte pas dans l'épave")
	var structure := viper.structure
	viper.take_shot(100.0, viper.global_position, Vector3(30, 4, 0))
	viper.blast(viper.global_position, 10.0)
	assert_eq(viper.structure, structure, "l'épave n'encaisse plus")


## Paliers de dégâts avant l'épave : touché sous 50 %, en feu sous 25 %.
func test_damage_stages() -> void:
	await _load()
	assert_eq(viper.damage_stage(), 0)
	viper.structure = Viper.VIPER_STRUCTURE * 0.4
	assert_eq(viper.damage_stage(), 1)
	viper.structure = Viper.VIPER_STRUCTURE * 0.2
	assert_eq(viper.damage_stage(), 2)
	assert_false(viper.is_wrecked)


# --- Arrivée au drapeau (« Rouleau compresseur ») --------------------------

## Conduit jusqu'au drapeau du ralliement, le Viper remplit l'objectif.
func test_steamroller_rally_flag() -> void:
	await _load(STEAMROLLER)
	for enemy in get_tree().get_nodes_in_group(Enemy.ALL_GROUP):
		park(enemy as Enemy, viper.arrival_point + Vector3(-60, 0, -60))
	for child in level.find_children("*", "", true, false):
		if child is Technical:
			(child as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var objectives := get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	assert_true(objectives.has_objective("viper_rally"))
	var completed: Array[StringName] = []
	var on_completed := func(id: StringName) -> void: completed.append(id)
	EventBus.objective_completed.connect(on_completed)
	# Le Viper attend à 20 m du drapeau, Alpha au volant.
	viper.global_position = viper.arrival_point + Vector3(-14, 0, 14)
	await frames(5)
	assert_true(viper.seat(alpha, Sabre.DRIVER_SEAT), "Alpha au volant")
	assert_eq(viper.drive_to(viper.arrival_point), "", "en route vers le drapeau")
	var arrived := await frames_until(func() -> bool: return completed.has(&"viper_rally"), 1800)
	EventBus.objective_completed.disconnect(on_completed)
	assert_gt(arrived, -1, "objectif du ralliement rempli")
	assert_lt(viper.global_position.distance_to(viper.arrival_point), Sabre.ARRIVAL_RADIUS + 0.5, "arrêté au drapeau")


## L'objectif ne se remplit qu'une fois, et pas loin du drapeau.
func test_steamroller_flag_not_reached() -> void:
	await _load(STEAMROLLER)
	var completed: Array[StringName] = []
	var on_completed := func(id: StringName) -> void: completed.append(id)
	EventBus.objective_completed.connect(on_completed)
	await frames(30)
	EventBus.objective_completed.disconnect(on_completed)
	assert_false(completed.has(&"viper_rally"), "pas d'objectif au départ, loin du drapeau")

extends LevelTest
## Cinématique filmée en jeu (« Pont du Prometheus ») : le jeu tourne,
## Échap pose le vaisseau d'un coup et rend la main.

const LEVEL := "res://scenes/levels/prometheus_raid/prometheus_raid.tscn"


func after_each() -> void:
	IntroCinematic.enabled = false
	super.after_each()


func test_disabled_by_default_in_tests() -> void:
	await load_level(LEVEL)
	assert_null(level.get_node_or_null(^"ShipCinematic"))


func test_films_the_real_arrival_without_pausing() -> void:
	IntroCinematic.enabled = true
	await load_level(LEVEL)
	var cine := level.get_node_or_null(^"ShipCinematic") as ShipCinematic
	assert_not_null(cine)
	await frames_until(func() -> bool: return cine.is_running(), 60)
	assert_true(cine.is_running())
	assert_false(get_tree().paused, "le jeu tourne")
	var ship := node("NavigationRegion3D/Prometheus") as Prometheus
	assert_true(ship.away or ship.in_flight, "le vaisseau n'est pas encore posé")


func test_skip_lands_the_ship_and_frees_the_team() -> void:
	IntroCinematic.enabled = true
	await load_level(LEVEL)
	var cine := level.get_node_or_null(^"ShipCinematic") as ShipCinematic
	await frames_until(func() -> bool: return cine.is_running(), 60)
	var ship := node("NavigationRegion3D/Prometheus") as Prometheus
	cine.skip()
	await frames(3)
	assert_false(ship.away)
	assert_false(ship.in_flight)
	var alpha := node("Units/Alpha") as Commando
	assert_ne(alpha.process_mode, Node.PROCESS_MODE_DISABLED, "équipe libérée")
	assert_true(alpha.visible)
	# La plateforme descend avec l'équipe, comme après un atterrissage.
	await frames_until(func() -> bool: return ship.lift_down and not ship.lift_moving, 900)
	assert_lt(alpha.global_position.y, 2.0)

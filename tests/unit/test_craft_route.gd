extends GutTest
## Route des gros engins (`CraftRoute`) : ligne droite, contournement,
## absence de route.


func _wall(point: Vector3) -> bool:
	# Mur de x = -30 à 30, épais de 10 m, en z = -50.
	return not (absf(point.x) < 30.0 and absf(point.z + 50.0) < 5.0)


func test_straight_when_nothing_is_in_the_way() -> void:
	var route := CraftRoute.find(Vector3.ZERO, Vector3(40, 0, 10), 5.0, func(_point: Vector3) -> bool: return true)
	assert_eq(route.size(), 2)
	assert_eq(route[1], Vector3(40, 0, 10))


func test_goes_round_a_wall() -> void:
	var route := CraftRoute.find(Vector3.ZERO, Vector3(0, 0, -100), 5.0, _wall)
	assert_gt(route.size(), 2, "au moins un coude")
	assert_eq(route[0], Vector3.ZERO)
	assert_eq(route[route.size() - 1], Vector3(0, 0, -100))
	for i in range(1, route.size()):
		assert_true(CraftRoute.segment_free(route[i - 1], route[i], 5.0, _wall), "tronçon %d libre" % i)


func test_no_route_to_a_blocked_point_or_an_enclosed_one() -> void:
	assert_eq(CraftRoute.find(Vector3.ZERO, Vector3(0, 0, -50), 5.0, _wall).size(), 0, "arrivée dans le mur")
	var pen := func(point: Vector3) -> bool: return point.length() < 20.0 or point.length() > 40.0
	assert_eq(CraftRoute.find(Vector3.ZERO, Vector3(100, 0, 0), 5.0, pen).size(), 0, "enfermé")

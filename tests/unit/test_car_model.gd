extends GutTest
## Gabarits de voitures civiles (`CarModel`) : proportions, peinture
## teintable, feux allumés ou non.


func test_every_kind_has_plausible_proportions() -> void:
	for kind: CarModel.Kind in CarModel.Kind.values():
		var mesh := CarModel.mesh_for(kind, true)
		var box := mesh.get_aabb()
		var name: String = CarModel.Kind.keys()[kind]
		assert_between(box.size.z, 3.8, 5.4, "%s : longueur" % name)
		assert_between(box.size.x, 1.6, 2.3, "%s : largeur (rétroviseurs compris)" % name)
		assert_between(box.size.y, 1.35, 2.25, "%s : hauteur" % name)
		assert_almost_eq(box.position.y, 0.0, 0.02, "%s : roues au sol" % name)


func test_paint_is_tinted_per_instance() -> void:
	var mesh := CarModel.mesh_for(CarModel.Kind.SEDAN, false)
	var paint := mesh.surface_get_material(CarModel._paint_surface(mesh)) as StandardMaterial3D
	assert_eq(mesh.surface_get_name(CarModel._paint_surface(mesh)), "paint")
	assert_true(paint.vertex_color_use_as_albedo, "couleur d'instance du MultiMesh")


func test_lights_glow_only_when_on() -> void:
	for lit: bool in [true, false]:
		var mesh := CarModel.mesh_for(CarModel.Kind.HATCHBACK, lit)
		for i in mesh.get_surface_count():
			if mesh.surface_get_name(i) == "head":
				assert_eq((mesh.surface_get_material(i) as StandardMaterial3D).emission_enabled, lit)


func test_kinds_differ() -> void:
	var van := CarModel.mesh_for(CarModel.Kind.VAN, true).get_aabb()
	var hatch := CarModel.mesh_for(CarModel.Kind.HATCHBACK, true).get_aabb()
	assert_gt(van.size.y, hatch.size.y + 0.4, "le fourgon est bien plus haut")
	assert_gt(van.size.z, hatch.size.z + 0.8, "et plus long")


func test_standalone_model_wears_its_paint() -> void:
	var car := CarModel.new()
	car.kind = CarModel.Kind.SUV
	car.paint = Color(0.5, 0.07, 0.07)
	add_child_autofree(car)
	var body := car.get_node(^"Body") as MeshInstance3D
	var surface := CarModel._paint_surface(body.mesh)
	assert_eq((body.get_surface_override_material(surface) as StandardMaterial3D).albedo_color, Color(0.5, 0.07, 0.07))


func test_wheels_apart_for_rolling_cars() -> void:
	var whole := CarModel.mesh_for(CarModel.Kind.SUV, true)
	var body := CarModel.body_mesh(CarModel.Kind.SUV, true)
	var surfaces: Array[String] = []
	for i in body.get_surface_count():
		surfaces.append(body.surface_get_name(i))
	assert_false(surfaces.has("tyre"), "caisse seule, sans pneus")
	assert_almost_eq(body.get_aabb().size.z, whole.get_aabb().size.z, 0.05)
	var points := CarModel.wheel_points(CarModel.Kind.SUV)
	assert_eq(points.size(), 4)
	var radius: float = CarModel.spec(CarModel.Kind.SUV)["wheel"][0]
	for point in points:
		assert_almost_eq(point.y, radius, 0.001, "roue posée au sol")
	var wheel := CarModel.wheel_mesh(CarModel.Kind.SUV, 1.0).get_aabb()
	assert_almost_eq(wheel.get_center().y, 0.0, 0.02, "roue centrée sur son moyeu")
	assert_almost_eq(wheel.size.z, radius * 2.0, 0.03)


func test_traffic_car_wears_a_car_model() -> void:
	var kinds := {}
	for seed in 24:
		var car := TrafficCar.new()
		car.look_seed = seed * 7919
		add_child_autofree(car)
		kinds[car.kind] = true
		assert_eq(car._wheels.size(), 4)
		assert_almost_eq(car.half_length, CarModel.footprint(car.kind).y, 0.001)
	assert_gt(kinds.size(), 3, "plusieurs gabarits dans la circulation")

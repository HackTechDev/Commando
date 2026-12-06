extends GutTest
## Bruit de moteur des véhicules à roues (`EngineSound`).

var _vehicle: Node3D


func before_each() -> void:
	_vehicle = Node3D.new()
	add_child(_vehicle)


func after_each() -> void:
	_vehicle.free()


func test_silent_until_the_engine_runs() -> void:
	var engine := EngineSound.new(_vehicle, &"car_engine", Vector3.ZERO, 8.0)
	assert_not_null(engine.player, "lecteur posé sur le véhicule")
	for i in 10:
		engine.update(0.1, false)
	assert_false(engine.player.playing, "moteur coupé : silence")
	for i in 10:
		engine.update(0.1, true)
	assert_true(engine.player.playing, "moteur en marche")
	assert_almost_eq(engine.player.volume_db, engine.idle_db, 0.1, "au ralenti à l'arrêt")
	assert_almost_eq(engine.player.pitch_scale, engine.idle_pitch, 0.01)


func test_revs_up_with_speed() -> void:
	var engine := EngineSound.new(_vehicle, &"car_engine", Vector3.ZERO, 8.0)
	engine.update(0.1, true)
	for i in 20:
		_vehicle.position.z -= 0.8
		engine.update(0.1, true)
	assert_almost_eq(engine.engine_load(), 1.0, 0.01, "plein régime à la vitesse maximale")
	assert_almost_eq(engine.player.volume_db, engine.drive_db, 0.1)
	assert_almost_eq(engine.player.pitch_scale, engine.drive_pitch, 0.01)


func test_unknown_sound_does_nothing() -> void:
	var engine := EngineSound.new(_vehicle, &"no_such_sound", Vector3.ZERO, 8.0)
	assert_null(engine.player)
	engine.update(0.1, true)
	pass_test("pas d'erreur sans son")

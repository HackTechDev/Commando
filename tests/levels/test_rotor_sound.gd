extends LevelTest
## Bruit des rotors des appareils en vol : convertible ennemi en patrouille
## (`EnemyAircraft`) et convertible de l'équipe (`Tiltrotor`).


func test_patrolling_enemy_aircraft_is_heard() -> void:
	await load_level("res://scenes/levels/blackout/blackout.tscn")
	await frames(5)
	var gunship := level.find_child("Gunship", true, false) as EnemyAircraft
	assert_not_null(gunship, "convertible ennemi dans la mission")
	var sound := gunship.get_node_or_null(^"RotorSound") as AudioStreamPlayer3D
	assert_not_null(sound, "son des rotors")
	assert_true(sound.playing, "il tourne tant qu'il patrouille")


func test_aircraft_rotor_sound_follows_its_rotors() -> void:
	await load_level("res://scenes/levels/blackout/blackout.tscn")
	await frames(5)
	var aircraft := level.find_child("Extraction", true, false) as Tiltrotor
	var sound := aircraft.get_node_or_null(^"RotorSound") as AudioStreamPlayer3D
	assert_not_null(sound)
	assert_eq(sound.playing, aircraft.model.rotor_speed > 0.03 * Tiltrotor.FLIGHT_ROTOR_SPEED, "son si les rotors tournent")

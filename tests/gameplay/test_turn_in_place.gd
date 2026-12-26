extends LevelTest
## Ctrl + A / Ctrl + Z : l'opérateur sélectionné, seul, se tourne sur place.


func _hold(action: StringName, frames_held: int) -> void:
	Input.action_press(action)
	await frames(frames_held)
	Input.action_release(action)
	await frames(2)


func test_selected_operator_turns_in_place() -> void:
	await load_level()
	park(node("Enemies/Soldier1"))
	park(node("Enemies/TrainingDummy"))
	var alpha: Commando = node("Units/Alpha")
	var bravo: Commando = node("Units/Bravo")
	var rig := node("CameraRig") as Node3D
	SelectionManager.select([alpha] as Array[Commando])
	var yaw := alpha.rotation.y
	var spot := alpha.global_position
	var camera_yaw := rig.rotation.y
	await _hold(&"unit_turn_left", 30)
	assert_gt(wrapf(alpha.rotation.y - yaw, -PI, PI), 0.3, "tourné à gauche")
	assert_lt(alpha.global_position.distance_to(spot), 0.05, "resté sur place")
	assert_almost_eq(rig.rotation.y, camera_yaw, 0.001, "la caméra ne pivote pas")
	yaw = alpha.rotation.y
	await _hold(&"unit_turn_right", 30)
	assert_lt(wrapf(alpha.rotation.y - yaw, -PI, PI), -0.3, "tourné à droite")
	# Un ordre de marche en cours est annulé.
	alpha.move_to(alpha.global_position + Vector3(6, 0, 0), false)
	await frames(10)
	await _hold(&"unit_turn_left", 10)
	spot = alpha.global_position
	await frames(30)
	assert_lt(alpha.global_position.distance_to(spot), 0.2, "arrêté")
	# Deux opérateurs sélectionnés : personne ne tourne.
	SelectionManager.select([alpha, bravo] as Array[Commando])
	var yaws := [alpha.rotation.y, bravo.rotation.y]
	await _hold(&"unit_turn_left", 30)
	assert_almost_eq(alpha.rotation.y, yaws[0], 0.001, "pas à plusieurs")
	assert_almost_eq(bravo.rotation.y, yaws[1], 0.001, "pas à plusieurs")

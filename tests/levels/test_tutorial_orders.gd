extends LevelTest
## Didacticiel des ordres simultanés : ateliers ensemble, enchaînement,
## gestes et signal (carte sans ennemis).

const MAP := "res://scenes/levels/tutorial_orders/tutorial_orders.tscn"

var alpha: Commando
var bravo: Commando


func before_each() -> void:
	super()
	await load_level(MAP)
	alpha = node("Units/Alpha")
	bravo = node("Units/Bravo")


func after_each() -> void:
	Input.action_release(&"queue_order")
	SelectionManager.set_planning(false)
	super()


func _station(station_name: String) -> TutorialStation:
	return node("Stations/" + station_name)


func _point(station_name: String, index: int) -> Vector3:
	var station := _station(station_name)
	return station.global_transform * station.goal_points[index]


func test_map_has_five_stations_and_no_enemy() -> void:
	assert_eq(TutorialStation.all_in(get_tree()).size(), 5)
	assert_eq(get_tree().get_nodes_in_group(&"enemies").size(), 0, "sans ennemis")
	var panel := get_tree().get_first_node_in_group(TutorialPanel.GROUP) as TutorialPanel
	assert_not_null(panel)
	assert_eq(panel.shown_title(), "Ordres simultanés", "première astuce au départ")


func test_together_needs_close_arrivals() -> void:
	var station := _station("Together")
	alpha.global_position = _point("Together", 0)
	await get_tree().create_timer(2.2).timeout
	bravo.global_position = _point("Together", 1)
	await frames(20)
	assert_false(station.is_done, "arrivées trop espacées")
	bravo.global_position = _point("Together", 1) + Vector3(0, 0, 6)
	alpha.global_position = _point("Together", 0) + Vector3(0, 0, 6)
	await frames(20)
	alpha.global_position = _point("Together", 0)
	bravo.global_position = _point("Together", 1)
	assert_gt(await frames_until(func() -> bool: return station.is_done, 60), -1, "arrivées ensemble")


func test_sequence_needs_a_chain() -> void:
	var station := _station("Chain")
	for index in 3:
		alpha.global_position = _point("Chain", index)
		await frames(20)
	assert_false(station.is_done, "sans enchaînement : non")
	alpha.global_position = _point("Chain", 0) + Vector3(0, 0, 4)
	await frames(5)
	SelectionManager.select([alpha] as Array[Commando])
	SelectionManager.set_planning(true)
	SelectionManager.order_move(_point("Chain", 0), true)
	Input.action_press(&"queue_order")
	SelectionManager.order_move(_point("Chain", 1), true)
	SelectionManager.order_move(_point("Chain", 2), true)
	Input.action_release(&"queue_order")
	SelectionManager.execute_plans()
	assert_gt(await frames_until(func() -> bool: return station.is_done, 900), -1, "par un enchaînement")


func test_gestures_need_the_posture() -> void:
	var station := _station("Gestures")
	var goal := station.global_transform * station.goal_offset
	alpha.global_position = goal
	await frames(20)
	assert_false(station.is_done, "debout : non")
	alpha.toggle_posture(SoldierModel.Posture.CROUCHED)
	assert_gt(await frames_until(func() -> bool: return station.is_done, 60), -1, "accroupi")


func test_signal_needs_bravo_to_wait() -> void:
	var station := _station("Signal")
	alpha.global_position = _point("Signal", 0)
	bravo.global_position = _point("Signal", 1)
	await frames(20)
	assert_false(station.is_done, "sans signal : non")
	bravo.global_position = _point("Signal", 1) + Vector3(-4, 0, 6)
	alpha.global_position = _point("Signal", 0) + Vector3(0, 0, 5)
	await frames(5)
	SelectionManager.set_planning(true)
	SelectionManager.select([alpha] as Array[Commando])
	SelectionManager.order_move(_point("Signal", 0), true)
	SelectionManager.plan_sync()
	SelectionManager.select([bravo] as Array[Commando])
	SelectionManager.plan_sync()
	Input.action_press(&"queue_order")
	SelectionManager.order_move(_point("Signal", 1), true)
	Input.action_release(&"queue_order")
	SelectionManager.execute_plans()
	assert_gt(await frames_until(func() -> bool: return station.is_done, 900), -1, "Bravo parti au signal")

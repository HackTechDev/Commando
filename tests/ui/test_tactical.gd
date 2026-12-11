extends LevelTest
## Pause tactique (ordres possibles pendant la pause) et ordres simultanés
## (préparés un par un, lancés ensemble).

var controller: PlayerController
var alpha: Commando
var bravo: Commando


func _setup() -> void:
	await load_level()
	controller = node("HUD/PlayerController")
	alpha = node("Units/Alpha")
	bravo = node("Units/Bravo")
	park(node("Enemies/Soldier1"))
	park(node("Enemies/TrainingDummy"))
	hide_from_enemies(node("Units/Charlie"))


func after_each() -> void:
	get_tree().paused = false
	SelectionManager.set_planning(false)
	super()


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	controller._unhandled_input(event)


func _process_frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func test_orders_given_during_the_tactical_pause_start_when_it_ends() -> void:
	await _setup()
	_press(&"tactical_pause")
	assert_true(get_tree().paused)
	assert_true(controller.tactical_paused)
	assert_true(controller.get_node("Banner").visible, "bandeau de pause")
	var start := alpha.global_position
	SelectionManager.select([alpha] as Array[Commando])
	SelectionManager.order_move(Vector3(0, 0, 8), false)
	await _process_frames(30)
	assert_lt(flat_distance(alpha.global_position, start), 0.01, "rien ne bouge en pause")
	_press(&"tactical_pause")
	assert_false(get_tree().paused)
	var moved := await frames_until(func() -> bool: return flat_distance(alpha.global_position, start) > 1.0, 300)
	assert_gt(moved, -1, "l'ordre part à la reprise")


func test_tactical_pause_does_not_override_another_pause() -> void:
	await _setup()
	get_tree().paused = true
	controller.set_tactical_pause(true)
	assert_false(controller.tactical_paused)
	get_tree().paused = false


func test_simultaneous_orders_are_planned_then_executed_together() -> void:
	await _setup()
	_press(&"plan_orders")
	assert_true(SelectionManager.planning)
	var alpha_start := alpha.global_position
	var bravo_start := bravo.global_position
	SelectionManager.select([alpha] as Array[Commando])
	SelectionManager.order_move(Vector3(-4, 0, 8), false)
	SelectionManager.select([bravo] as Array[Commando])
	SelectionManager.order_move(Vector3(4, 0, 8), false)
	# Un nouvel ordre remplace le précédent pour la même unité.
	SelectionManager.order_move(Vector3(5, 0, 8), true)
	assert_eq(SelectionManager.planned_orders().size(), 2)
	assert_eq(SelectionManager.planned_orders()[bravo]["point"], Vector3(5, 0, 8))
	await frames(20)
	assert_lt(flat_distance(alpha.global_position, alpha_start), 0.01, "ordres en attente")
	assert_lt(flat_distance(bravo.global_position, bravo_start), 0.01)
	_press(&"execute_orders")
	assert_false(SelectionManager.planning)
	assert_true(SelectionManager.planned_orders().is_empty())
	var both := await frames_until(func() -> bool:
		return flat_distance(alpha.global_position, alpha_start) > 1.0 and flat_distance(bravo.global_position, bravo_start) > 1.0, 300)
	assert_gt(both, -1, "les deux partent ensemble")


func test_queued_orders_run_one_after_another() -> void:
	await _setup()
	_press(&"plan_orders")
	SelectionManager.select([alpha] as Array[Commando])
	var first := alpha.global_position + Vector3(0, 0, 4)
	var second := first + Vector3(4, 0, 0)
	SelectionManager.order_move(first, true)
	Input.action_press(&"queue_order")
	SelectionManager.order_move(second, true)
	Input.action_release(&"queue_order")
	assert_eq(SelectionManager.planned_count(), 2, "enchaînement de deux ordres")
	assert_eq(SelectionManager.planned_orders()[alpha]["point"], second)
	_press(&"execute_orders")
	assert_true(SelectionManager.is_chaining(alpha))
	assert_gt(await frames_until(func() -> bool: return flat_distance(alpha.global_position, first) < 0.6, 400), -1, "premier point atteint")
	assert_gt(await frames_until(func() -> bool: return flat_distance(alpha.global_position, second) < 0.6, 400), -1, "puis le second")
	assert_gt(await frames_until(func() -> bool: return not SelectionManager.is_chaining(alpha), 60), -1, "enchaînement terminé")


func test_undo_removes_the_last_planned_step() -> void:
	await _setup()
	_press(&"plan_orders")
	SelectionManager.select([alpha] as Array[Commando])
	var first := alpha.global_position + Vector3(0, 0, 4)
	SelectionManager.order_move(first, false)
	Input.action_press(&"queue_order")
	SelectionManager.order_move(first + Vector3(4, 0, 0), false)
	Input.action_release(&"queue_order")
	_press(&"undo_order")
	assert_eq(SelectionManager.planned_count(), 1)
	assert_eq(SelectionManager.planned_orders()[alpha]["point"], first, "reste la première étape")
	_press(&"undo_order")
	assert_true(SelectionManager.planned_orders().is_empty())
	assert_true(SelectionManager.planning, "toujours en préparation")


func test_gestures_are_planned_in_the_chain() -> void:
	await _setup()
	_press(&"plan_orders")
	SelectionManager.select([alpha] as Array[Commando])
	var target := alpha.global_position + Vector3(0, 0, 4)
	SelectionManager.toggle_posture(SoldierModel.Posture.CROUCHED)
	Input.action_press(&"queue_order")
	SelectionManager.order_move(target, false)
	SelectionManager.toggle_posture(SoldierModel.Posture.CROUCHED)
	Input.action_release(&"queue_order")
	var chain: Array = SelectionManager.planned_chains()[alpha]
	assert_eq(chain.size(), 3)
	assert_eq(chain[2]["posture"], SoldierModel.Posture.STANDING, "bascule selon la posture prévue")
	assert_eq(chain[2]["point"], target, "geste au point d'arrivée")
	assert_eq(alpha.posture, SoldierModel.Posture.STANDING, "rien avant l'exécution")
	_press(&"execute_orders")
	assert_eq(alpha.posture, SoldierModel.Posture.CROUCHED, "accroupi d'abord")
	assert_gt(await frames_until(func() -> bool: return alpha.is_walking(), 60), -1, "puis avance")
	assert_eq(alpha.posture, SoldierModel.Posture.CROUCHED, "en avançant accroupi")
	assert_gt(await frames_until(func() -> bool:
		return flat_distance(alpha.global_position, target) < 0.6 and alpha.posture == SoldierModel.Posture.STANDING, 600), -1, "debout à l'arrivée")


func test_signal_makes_units_wait_for_each_other() -> void:
	await _setup()
	_press(&"plan_orders")
	var target := alpha.global_position + Vector3(0, 0, 6)
	var bravo_start := bravo.global_position
	SelectionManager.select([alpha] as Array[Commando])
	SelectionManager.order_move(target, false)
	_press(&"plan_sync")
	SelectionManager.select([bravo] as Array[Commando])
	_press(&"plan_sync")
	Input.action_press(&"queue_order")
	SelectionManager.order_move(bravo_start + Vector3(3, 0, 0), false)
	Input.action_release(&"queue_order")
	assert_eq(SelectionManager.planned_chains()[bravo][0]["kind"], &"sync", "Bravo commence par le signal")
	_press(&"execute_orders")
	await frames(30)
	assert_true(SelectionManager.is_waiting_signal(bravo), "Bravo attend Alpha")
	assert_lt(flat_distance(bravo.global_position, bravo_start), 0.05)
	assert_gt(await frames_until(func() -> bool: return flat_distance(alpha.global_position, target) < 0.6, 600), -1, "Alpha arrive")
	assert_gt(await frames_until(func() -> bool: return flat_distance(bravo.global_position, bravo_start) > 0.5, 120), -1, "puis Bravo part")


func test_running_chains_are_shown_with_their_numbers() -> void:
	await _setup()
	_press(&"plan_orders")
	SelectionManager.select([alpha] as Array[Commando])
	SelectionManager.order_move(alpha.global_position + Vector3(0, 0, 6), false)
	_press(&"plan_sync")
	SelectionManager.select([bravo] as Array[Commando])
	_press(&"plan_sync")
	_press(&"execute_orders")
	await frames(5)
	var remaining: Array = SelectionManager.running_chains()[alpha]
	assert_eq(remaining.size(), 1, "reste le signal d'Alpha")
	assert_eq(remaining[0]["step"], 2, "numéro d'origine")
	assert_eq(SelectionManager.waiting_signal(bravo), 1, "Bravo attend le signal 1")


func test_signal_does_not_wait_for_a_cancelled_unit() -> void:
	await _setup()
	_press(&"plan_orders")
	SelectionManager.select([alpha] as Array[Commando])
	SelectionManager.order_move(alpha.global_position + Vector3(0, 0, 6), false)
	_press(&"plan_sync")
	SelectionManager.select([bravo] as Array[Commando])
	_press(&"plan_sync")
	Input.action_press(&"queue_order")
	SelectionManager.order_move(bravo.global_position + Vector3(3, 0, 0), false)
	Input.action_release(&"queue_order")
	_press(&"execute_orders")
	await frames(10)
	SelectionManager.select([alpha] as Array[Commando])
	SelectionManager.stop()
	assert_gt(await frames_until(func() -> bool: return not SelectionManager.is_waiting_signal(bravo), 60), -1, "Alpha repris en main : Bravo ne l'attend plus")


func test_direct_order_cancels_the_chain() -> void:
	await _setup()
	_press(&"plan_orders")
	SelectionManager.select([alpha] as Array[Commando])
	SelectionManager.order_move(alpha.global_position + Vector3(0, 0, 4), false)
	Input.action_press(&"queue_order")
	SelectionManager.order_move(alpha.global_position + Vector3(4, 0, 4), false)
	Input.action_release(&"queue_order")
	_press(&"execute_orders")
	assert_true(SelectionManager.is_chaining(alpha))
	SelectionManager.stop()
	assert_false(SelectionManager.is_chaining(alpha), "arrêt : enchaînement abandonné")


func test_leaving_planning_discards_the_orders() -> void:
	await _setup()
	_press(&"plan_orders")
	SelectionManager.select([alpha] as Array[Commando])
	var start := alpha.global_position
	SelectionManager.order_move(Vector3(0, 0, 8), false)
	_press(&"plan_orders")
	assert_false(SelectionManager.planning)
	assert_true(SelectionManager.planned_orders().is_empty())
	_press(&"execute_orders")
	await frames(30)
	assert_lt(flat_distance(alpha.global_position, start), 0.01, "abandonnés")


func test_detonation_and_dive_are_planned_too() -> void:
	await _setup()
	alpha.explosives = 1
	assert_true(alpha.plant_explosive())
	assert_gt(await frames_until(func() -> bool: return not ExplosiveCharge.planted_by(get_tree(), alpha).is_empty(), 300), -1, "charge posée")
	await frames(5)
	alpha.global_position += Vector3(0, 0, 12)
	bravo.global_position += Vector3(0, 0, 14)
	await frames(5)
	_press(&"plan_orders")
	SelectionManager.select([alpha] as Array[Commando])
	assert_gt(SelectionManager.detonate_explosives(), 0, "mise à feu préparée")
	SelectionManager.select([bravo] as Array[Commando])
	assert_true(SelectionManager.dive(bravo.global_position + Vector3(3, 0, 0)), "roulade préparée")
	assert_eq(SelectionManager.planned_orders()[alpha]["kind"], &"detonate")
	assert_eq(SelectionManager.planned_orders()[bravo]["kind"], &"dive")
	await frames(10)
	assert_eq(ExplosiveCharge.planted_by(get_tree(), alpha).size(), 1, "pas encore sautée")
	assert_ne(bravo.posture, SoldierModel.Posture.PRONE, "pas encore plongé")
	_press(&"execute_orders")
	assert_true(bravo.is_diving(), "roulade lancée")
	assert_eq(ExplosiveCharge.planted_by(get_tree(), alpha).size(), 0, "sautée")
	assert_gt(await frames_until(func() -> bool: return bravo.posture == SoldierModel.Posture.PRONE, 200), -1, "plongé en même temps")

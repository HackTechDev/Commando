extends LevelTest
## Emploi du temps des gardes (`GuardSchedule`) : place au lancement selon
## l'heure, changement de créneau à pied, dormeur réveillé par l'alerte.

const MAP := "res://scenes/levels/test_oil_rig/test_oil_rig.tscn"


func _marker(at: Vector3) -> Marker3D:
	var marker := Marker3D.new()
	level.add_child(marker)
	marker.global_position = at
	return marker


func _guard(at: Vector3) -> Enemy:
	var guard := (load("res://scenes/enemies/enemy.tscn") as PackedScene).instantiate() as Enemy
	guard.armed = false
	level.add_child(guard)
	guard.global_position = at
	return guard


func _shift(schedule: GuardSchedule, guard: Enemy, from: float, to: float, post: Node3D, sleeping: bool = false) -> GuardShift:
	var shift := GuardShift.new()
	shift.guard = guard
	shift.from_hour = from
	shift.to_hour = to
	shift.post = post
	shift.sleeping = sleeping
	schedule.add_child(shift)
	return shift


func test_shift_covers_hours_across_midnight() -> void:
	var shift := GuardShift.new()
	shift.from_hour = 22.0
	shift.to_hour = 6.0
	assert_true(shift.covers(23.0), "avant minuit")
	assert_true(shift.covers(2.0), "après minuit")
	assert_false(shift.covers(12.0), "à midi")
	shift.free()


func test_guards_start_at_the_place_of_their_shift_and_walk_to_the_next() -> void:
	await load_level(MAP)
	var sleeper := _guard(Vector3(16.0, OilRig.PONTOON_Y, 34.0))
	var cook := _guard(Vector3(18.0, OilRig.PONTOON_Y, 34.0))
	var schedule := GuardSchedule.new()
	var bunk := _marker(Vector3(76.0, 21.2, 2.0))
	var canteen := _marker(Vector3(77.0, OilRig.MAIN_Y, 1.5))
	var dock := _marker(Vector3(-20.0, OilRig.PONTOON_Y, 36.0))
	_shift(schedule, sleeper, 0.0, 24.0, bunk, true)
	var lunch := _shift(schedule, cook, 11.0, 13.0, canteen)
	var after := _shift(schedule, cook, 13.0, 11.0, dock)
	level.add_child(schedule)
	await frames(5)
	assert_almost_eq(sleeper.global_position.distance_to(bunk.global_position), 0.0, 0.3, "endormi au dortoir")
	assert_true(sleeper.blind, "il dort")
	assert_almost_eq(cook.global_position.distance_to(canteen.global_position), 0.0, 0.3, "à la cantine à midi")
	lunch.to_hour = 11.5
	after.from_hour = 11.5
	await frames_until(func() -> bool: return cook.home_position().is_equal_approx(dock.global_position), 300)
	assert_true(cook.home_position().is_equal_approx(dock.global_position), "nouveau poste")
	sleeper.hear_alarm(sleeper.global_position + Vector3(3.0, 0.0, 0.0))
	await frames_until(func() -> bool: return not sleeper.blind, 300)
	assert_false(sleeper.blind, "réveillé par l'alerte")

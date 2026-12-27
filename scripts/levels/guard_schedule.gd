class_name GuardSchedule
extends Node
## Vie à bord : emploi du temps des gardes, d'après l'heure de la mission
## (`OperationClock`). Chaque créneau est un enfant `GuardShift` : un garde,
## des heures, un poste ou une ronde, endormi ou non.
##
## Au lancement, chaque garde est déjà à la place de son créneau : les
## pièces (cantine, dortoir, postes) sont pleines ou vides selon l'heure.
## Quand l'heure tourne (`LevelRoot.time_flow`) et qu'un créneau change, le
## garde au calme gagne à pied sa nouvelle place (sinon, il ira plus tard).
## Un garde endormi ne voit rien ; un bruit qui l'inquiète, ou l'alerte, le
## réveille pour de bon (jusqu'à son prochain créneau de sommeil). Celui qui
## part dormir ne s'endort qu'arrivé à sa couchette.

const CHECK_INTERVAL := 2.0
## Distance (m) au poste à laquelle un garde s'endort.
const ASLEEP_REACH := 1.0
## Repère au-dessus d'un dormeur.
const SLEEP_MARK := "z z z"

var _current: Dictionary = {}
var _marks: Dictionary = {}
## Gardes réveillés pendant leur créneau de sommeil : ils ne se rendorment
## pas avant le suivant.
var _woken: Dictionary = {}
var _check_left: float = 0.0


func _ready() -> void:
	add_to_group(QuickSave.GROUP)
	# Après les gardes (leur `_ready` fixe leur poste).
	_apply.call_deferred(true)


func _physics_process(delta: float) -> void:
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	_apply(false)


## Heure de la mission maintenant.
func hour() -> float:
	var clock := OperationClock.of(get_tree())
	return clock.current_hour() if clock else 12.0


## Créneau de `guard` à l'heure `at`, ou null.
func shift_of(guard: Enemy, at: float) -> GuardShift:
	for child in get_children():
		var shift := child as GuardShift
		if shift and shift.guard == guard and shift.covers(at):
			return shift
	return null


func _guards() -> Array[Enemy]:
	var guards: Array[Enemy] = []
	for child in get_children():
		var shift := child as GuardShift
		if shift and is_instance_valid(shift.guard) and not guards.has(shift.guard):
			guards.append(shift.guard)
	return guards


## Met chaque garde à la place de son créneau : d'un coup (`instant`, au
## lancement), sinon à pied s'il est au calme.
func _apply(instant: bool) -> void:
	var now := hour()
	for guard in _guards():
		if guard.is_dead:
			_set_mark(guard, false)
			continue
		var shift := shift_of(guard, now)
		var current := _current.get(guard) as GuardShift
		# Réveillé par un bruit ou l'alerte.
		if guard.blind and guard.state != Enemy.State.PATROL and current and current.sleeping:
			guard.blind = false
			_woken[guard] = true
			_set_mark(guard, false)
		# Arrivé à sa couchette : il s'endort.
		if current and current.sleeping and not guard.blind and not _woken.has(guard) and guard.state == Enemy.State.PATROL and current.post and guard.global_position.distance_to(current.post.global_position) < ASLEEP_REACH:
			guard.blind = true
			_set_mark(guard, true)
		if shift == null or current == shift:
			continue
		if not instant and not guard.can_take_errand():
			continue
		_current[guard] = shift
		_take(guard, shift, instant)


func _take(guard: Enemy, shift: GuardShift, instant: bool) -> void:
	_woken.erase(guard)
	# Au lancement, il dort déjà ; sinon, il s'endormira arrivé (`_apply`).
	guard.blind = shift.sleeping and instant
	_set_mark(guard, guard.blind)
	if shift.post == null:
		return
	var points := shift.patrol_points()
	if not points.is_empty():
		if instant:
			guard.global_position = points[0]
		guard.set_patrol(points)
		return
	var at := shift.post.global_position
	var yaw := shift.post.global_rotation.y
	guard.set_post(at, yaw)
	guard.stationary = true
	if instant:
		guard.global_position = at
		guard.rotation.y = yaw
	else:
		guard.walking_home = true
		guard._begin_return()
		if shift.activity != "":
			EventBus.radio_message.emit("Écoute : %s." % shift.activity)


func _set_mark(guard: Enemy, on: bool) -> void:
	var mark: Label3D = _marks.get(guard)
	if on and mark == null:
		mark = Label3D.new()
		mark.text = SLEEP_MARK
		mark.font_size = 28
		mark.outline_size = 6
		mark.modulate = Color(0.8, 0.85, 1.0, 0.85)
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mark.fixed_size = true
		mark.pixel_size = 0.0012
		mark.position = Vector3.UP * 2.1
		guard.add_child(mark)
		_marks[guard] = mark
	elif not on and mark:
		mark.queue_free()
		_marks.erase(guard)


## Les gardes rendent eux-mêmes leur place ; on retrouve leur créneau sans
## les déplacer.
func save_state() -> Dictionary:
	var asleep: Array[String] = []
	for guard in _guards():
		if guard.blind:
			asleep.append(String(get_path_to(guard)))
	return {"asleep": asleep}


func load_state(data: Dictionary) -> void:
	var asleep: Array = data.get("asleep", [])
	var now := hour()
	for guard in _guards():
		_current[guard] = shift_of(guard, now)
		var sleeping := asleep.has(String(get_path_to(guard)))
		guard.blind = sleeping
		_set_mark(guard, sleeping and not guard.is_dead)

@tool
class_name ShuttleBoat
extends PatrolBoat
## Vedette de liaison : sans opérateur à la barre, elle fait la navette
## toute seule entre ses escales (`stops`, points sur les quais), amarrée
## `wait_time` s à chacune. Un opérateur assis à bord (la timonerie cache)
## voyage avec elle ; un opérateur à la barre la prend : elle devient une
## vedette ordinaire (`PatrolBoat`) et ne fait plus la navette.
##
## Les places à quai sont cherchées au lancement (`PatrolBoat._find_berth`) ;
## elle part amarrée à la première.

## Allure de la navette (part de `PatrolBoat.BOAT_SPEED`), virage (rad/s).
const SHUTTLE_SHARE := 0.7
const SHUTTLE_TURN := 0.6

## Escales (monde), sur les quais ou tout contre.
@export var stops: PackedVector3Array = PackedVector3Array()
## Temps à quai à chaque escale (s).
@export var wait_time: float = 60.0

## Vrai une fois prise par l'équipe (un opérateur à la barre).
var taken: bool = false
var stop_index: int = 0
var _berths: Array[Transform3D] = []
var _wait_left: float = 0.0
var _route := PackedVector3Array()
var _route_index: int = 0
var _sailing: bool = false


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	_wait_left = wait_time
	_find_berths.call_deferred()


func _find_berths() -> void:
	_berths.clear()
	for point in stops:
		var berth: Variant = _find_berth(point)
		if berth != null:
			_berths.append(berth as Transform3D)
	if _berths.is_empty() or QuickSave.is_resuming():
		return
	global_transform = Transform3D(_berths[0].basis, Vector3(_berths[0].origin.x, global_position.y, _berths[0].origin.z))
	_boat_model().moored = true


func _physics_process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint() or taken or is_wrecked or _berths.size() < 2:
		return
	if driver() != null:
		taken = true
		_sailing = false
		return
	if _sailing:
		_sail(delta)
		return
	_wait_left -= delta
	if _wait_left <= 0.0:
		_depart()


## Route vers l'escale suivante, par le large de sa place à quai.
func _depart() -> void:
	var next := (stop_index + 1) % _berths.size()
	var berth := _berths[next]
	var back := berth.basis.z
	var lineup := berth.origin + back * BERTH_RUN
	var offing := lineup + back * BERTH_RUN + berth.basis.x * 2.0
	var exclude := body_rids()
	var free := func(point: Vector3) -> bool:
		for offset: Vector3 in ROUTE_PROBES:
			if not _deep(point + offset):
				return false
		return CraftRoute.disc_clear(self, point, ROUTE_RADIUS, 0.3, 4.0, exclude)
	var start := global_position + global_basis.x * CAST_OFF
	var route := CraftRoute.find(start, offing, ROUTE_STEP, free)
	if route.size() < 2:
		# Route barrée (un bateau, un engin) : nouvel essai plus tard.
		_wait_left = 10.0
		return
	_route = PackedVector3Array([global_position, start])
	_route.append_array(route.slice(1))
	_route.append(lineup)
	_route.append(berth.origin)
	_route_index = 1
	stop_index = next
	_sailing = true
	_boat_model().moored = false


func _sail(delta: float) -> void:
	var goal := _route[_route_index]
	goal.y = global_position.y
	var to := goal - global_position
	var last := _route_index == _route.size() - 1
	var berthing := _route_index >= _route.size() - 2
	# Débord du quai : de côté, sans virer.
	if _route_index == 1:
		global_position = global_position.move_toward(goal, CAST_OFF_SPEED * delta)
	else:
		var heading := -global_basis.z
		var wanted := to.normalized() if to.length() > 0.01 else heading
		if berthing:
			wanted = -_berths[stop_index].basis.z
		var angle := heading.signed_angle_to(wanted, Vector3.UP)
		rotate_y(clampf(angle, -SHUTTLE_TURN * delta, SHUTTLE_TURN * delta))
		var speed := BOAT_SPEED * SHUTTLE_SHARE * (0.35 if berthing else 1.0)
		global_position = global_position.move_toward(goal, speed * delta)
	if global_position.distance_to(goal) > 0.05:
		return
	if not last:
		_route_index += 1
		return
	var berth := _berths[stop_index]
	global_transform = Transform3D(berth.basis, Vector3(berth.origin.x, global_position.y, berth.origin.z))
	_boat_model().moored = true
	_sailing = false
	_wait_left = wait_time
	EventBus.navigation_obstacle_moved.emit()


func save_state() -> Dictionary:
	var data := super()
	data["shuttle"] = {"taken": taken, "stop": stop_index, "wait": _wait_left}
	return data


func load_state(data: Dictionary) -> void:
	super(data)
	var shuttle: Dictionary = data.get("shuttle", {})
	taken = shuttle.get("taken", false)
	stop_index = shuttle.get("stop", 0)
	_wait_left = shuttle.get("wait", wait_time)
	# Un trajet en cours reprend à quai de l'escale visée.
	_sailing = false
	if not taken and stop_index < _berths.size():
		var berth := _berths[stop_index]
		global_transform = Transform3D(berth.basis, Vector3(berth.origin.x, global_position.y, berth.origin.z))
		_boat_model().moored = true

class_name EnemyTransport
extends Node3D
## Appareil ennemi qui amène des renforts (`Reinforcements.aircraft`) :
## Osprey ou DAP, en vol réaliste comme ceux du joueur. Il arrive de loin
## derrière le point de pose en freinant, descend, se pose, ouvre sa rampe
## (ou ses portes) ; les soldats en sortent un à un (`on_landed`, avec
## leurs points de sortie), puis il referme et repart vers l'avant avant
## de disparaître. On l'entend (son des rotors), mais il n'attire pas les
## gardes (c'est le leur) ; hors d'atteinte (décor sans collision).

enum Airframe { OSPREY = 1, DAP = 2 }

## Arrivée : recul (m), hauteur de départ au-dessus du stationnaire (m),
## vitesse de départ (m/s) ; stationnaire avant la pose (m), durée de la
## descente (s) ; attente rampe ouverte avant de repartir (s) ; départ :
## accélération (m/s²), montée (m/s²), durée (s).
const APPROACH_DISTANCE := 160.0
const APPROACH_RISE := 30.0
const APPROACH_SPEED := 26.0
const HOVER_HEIGHT := 8.0
const DESCENT_TIME := 5.0
const UNLOAD_TIME := 7.0
const DEPART_ACCEL := 3.5
const DEPART_CLIMB := 1.2
const DEPART_TIME := 11.0
## Sortie : distance au-delà du bout de la rampe ou du marchepied (m).
const EXIT_AHEAD := 1.5

var model: TiltrotorModel
## Appelé une fois posé, rampe ouverte : `on_landed(sorties: Array[Vector3])`.
var on_landed: Callable
var _landing: Vector3
var _last := Vector3.INF
var _velocity := Vector3.ZERO
var _acceleration := Vector3.ZERO
var _sound: AudioStreamPlayer3D


## Lance l'arrivée d'un appareil `airframe` qui se posera en `landing` (cap
## de son -Z) sous `parent`.
static func dispatch(parent: Node, landing: Transform3D, airframe: int, landed: Callable) -> EnemyTransport:
	var transport := EnemyTransport.new()
	transport.name = "EnemyTransport"
	transport.on_landed = landed
	parent.add_child(transport)
	transport._fly(landing, airframe)
	return transport


func _fly(landing: Transform3D, airframe: int) -> void:
	model = DapModel.new() if airframe == Airframe.DAP else OspreyModel.new()
	model.name = "Model"
	add_child(model)
	model.set_ramp_closed(true)
	model.rotor_speed = Tiltrotor.FLIGHT_ROTOR_SPEED
	var yaw := landing.basis.get_euler().y
	global_rotation = Vector3(0, yaw, 0)
	_landing = landing.origin
	_build_sound()
	var back := global_basis.z
	var hover := _landing + Vector3.UP * HOVER_HEIGHT
	var time := 2.0 * APPROACH_DISTANCE / APPROACH_SPEED
	var brake := APPROACH_SPEED / time
	var at := func(t: float) -> Vector3:
		var left := 0.5 * brake * (time - t) * (time - t)
		return hover + back * left + Vector3.UP * (APPROACH_RISE * left / APPROACH_DISTANCE)
	global_position = at.call(0.0)
	model.prepare_arrival(APPROACH_SPEED)
	var flight := create_tween()
	flight.tween_method(func(t: float) -> void: global_position = at.call(t), 0.0, time, time)
	flight.tween_property(self, "global_position", _landing, DESCENT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	flight.tween_callback(func() -> void:
		Sfx.play_at(&"clink", _landing + Vector3.UP, -4.0)
		model.set_ramp_closed(false, model.ramp_time))
	flight.tween_interval(model.ramp_time)
	flight.tween_callback(func() -> void:
		if on_landed.is_valid():
			on_landed.call(exit_points()))
	flight.tween_interval(UNLOAD_TIME)
	flight.tween_callback(func() -> void: model.set_ramp_closed(true, model.ramp_time))
	flight.tween_interval(model.ramp_time)
	var start := {}
	flight.tween_callback(func() -> void: start["from"] = global_position)
	flight.tween_method(func(t: float) -> void:
		if start.is_empty():
			return
		global_position = (start["from"] as Vector3) - global_basis.z * (0.5 * DEPART_ACCEL * t * t) \
			+ Vector3.UP * (0.5 * DEPART_CLIMB * t * t + minf(t, 2.0) * 2.0), 0.0, DEPART_TIME, DEPART_TIME)
	flight.tween_callback(queue_free)


## Points de sortie au sol (monde) : devant le bout de la rampe (Osprey) ou
## du marchepied de la porte (DAP).
func exit_points() -> Array[Vector3]:
	var tip := model.ramp_tip_local()
	var out := Vector3(tip.x, 0.0, tip.z - (model.cabin_front + model.cabin_back) * 0.5)
	var spot := tip + (out.normalized() if out.length() > 0.01 else Vector3.BACK) * EXIT_AHEAD
	spot.y = 0.0
	return [model.to_global(spot)]


func _build_sound() -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx == null:
		return
	_sound = AudioStreamPlayer3D.new()
	_sound.name = "RotorSound"
	_sound.stream = sfx.stream(model.rotor_sound)
	_sound.bus = &"SFX"
	_sound.position = Vector3(0, 4.5, 0)
	_sound.unit_size = 22.0
	_sound.max_distance = Tiltrotor.ROTOR_SOUND_RANGE
	_sound.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(_sound)
	_sound.play()


func _physics_process(delta: float) -> void:
	if model == null or delta <= 0.0:
		return
	# Assiette, nacelles, train et disque d'après le mouvement mesuré.
	var here := global_position
	if _last == Vector3.INF:
		_last = here
	var measured := (here - _last) / delta
	var smoothed := _velocity.lerp(measured, 1.0 - exp(-10.0 * delta))
	_acceleration = _acceleration.lerp((smoothed - _velocity) / delta, 1.0 - exp(-4.0 * delta))
	_velocity = smoothed
	_last = here
	var to_local := global_basis.inverse()
	model.update_flight(to_local * _velocity, to_local * _acceleration, 0.0, maxf(here.y - _landing.y, 0.0), delta)

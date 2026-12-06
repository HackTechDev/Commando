class_name ExitCinematic
extends Node3D
## Scène de départ, après une extraction réussie par appareil (`Tiltrotor`
## d'extraction reparti avec l'équipe) : l'appareil, déjà monté au-dessus
## de la place de pose, prend de la vitesse et s'éloigne, nacelles qui se
## couchent ; un plan large depuis le côté, puis un plan de poursuite, et
## fondu au noir. Le compte rendu (`EndScreen`) suit.
##
## Jeu en pause pendant la scène (comme `IntroCinematic`) : seuls
## l'appareil (son modèle) et ses passagers bougent. Échap
## (`skip_cinematic`) la passe.

signal finished

## Faux : pas de scène de départ (tests).
static var enabled: bool = true

const DURATION := 7.0
## Changement de plan, fondu de fin (s).
const CUT := 3.4
const FADE := 6.0
## Vitesse de départ et accélération (m/s, m/s²) ; montée (m/s).
const START_SPEED := 12.0
const ACCELERATION := 9.0
const CLIMB := 2.5
const LETTERBOX := 0.11

var aircraft: Tiltrotor
var _time: float = 0.0
var _start: Vector3
var _forward: Vector3
var _right: Vector3
var _camera: Camera3D
var _previous_camera: Camera3D
var _overlay: CanvasLayer
var _fade: ColorRect
var _rotor: AudioStreamPlayer3D
var _hidden_layers: Array[CanvasLayer] = []
var _model_mode: Node.ProcessMode = Node.PROCESS_MODE_INHERIT
var _done: bool = false


## Scène de départ pour l'appareil d'extraction reparti avec l'équipe, ou
## null s'il n'y en a pas.
static func for_tree(tree: SceneTree) -> ExitCinematic:
	if not enabled or tree.current_scene == null:
		return null
	for node in tree.current_scene.find_children("*", "Node3D", true, false):
		var candidate := node as Tiltrotor
		if candidate and candidate.extraction and candidate.is_flying and not candidate.is_destroyed:
			var exit := ExitCinematic.new()
			exit.aircraft = candidate
			return exit
	return null


func _ready() -> void:
	name = "ExitCinematic"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_start = aircraft.global_position
	_forward = -aircraft.global_basis.z
	_forward.y = 0.0
	_forward = _forward.normalized() if _forward.length() > 0.01 else Vector3.FORWARD
	_right = _forward.cross(Vector3.UP).normalized()
	get_tree().paused = true
	_hide_interface()
	_previous_camera = get_viewport().get_camera_3d()
	_camera = Camera3D.new()
	_camera.far = 1500.0
	add_child(_camera)
	_camera.make_current()
	_model_mode = aircraft.model.process_mode
	aircraft.model.process_mode = Node.PROCESS_MODE_ALWAYS
	_build_overlay()
	_build_sound()
	_update(0.0, 0.001)


func _hide_interface() -> void:
	for node in get_tree().current_scene.find_children("*", "CanvasLayer", true, false):
		var layer := node as CanvasLayer
		if layer is NightVision or not layer.visible:
			continue
		layer.visible = false
		_hidden_layers.append(layer)


func _build_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.layer = 90
	add_child(_overlay)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0 - LETTERBOX
		bar.anchor_bottom = LETTERBOX if top else 1.0
		_overlay.add_child(bar)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(_fade)


func _build_sound() -> void:
	if not Sfx.has_sound(aircraft.model.rotor_sound):
		return
	_rotor = AudioStreamPlayer3D.new()
	_rotor.stream = Sfx.stream(aircraft.model.rotor_sound)
	_rotor.bus = &"SFX"
	_rotor.unit_size = 22.0
	_rotor.max_distance = Tiltrotor.ROTOR_SOUND_RANGE
	_rotor.volume_db = Tiltrotor.ROTOR_VOLUME
	add_child(_rotor)
	_rotor.play()


func _process(delta: float) -> void:
	if _done:
		return
	_time += delta
	if _time >= DURATION:
		_finish()
		return
	_update(_time, delta)


func _input(event: InputEvent) -> void:
	if not _done and event.is_action_pressed(&"skip_cinematic"):
		get_viewport().set_input_as_handled()
		_finish()


## Distance parcourue à `t` (m).
static func distance_at(t: float) -> float:
	return START_SPEED * t + 0.5 * ACCELERATION * t * t


func _update(t: float, delta: float) -> void:
	var speed := START_SPEED + ACCELERATION * t
	var position := _start + _forward * distance_at(t) + Vector3.UP * CLIMB * t
	aircraft.global_position = position
	var to_local := aircraft.global_basis.inverse()
	var velocity := _forward * speed + Vector3.UP * CLIMB
	aircraft.model.update_flight(to_local * velocity, to_local * (_forward * ACCELERATION), 0.0, position.y, delta)
	for unit: Node3D in aircraft._passengers:
		if is_instance_valid(unit):
			unit.global_transform = aircraft.global_transform * (aircraft._passengers[unit] as Transform3D)
	if _rotor:
		_rotor.global_position = position
	# Plan large du côté, puis poursuite.
	var eye: Vector3
	if t < CUT:
		eye = _start + _right * 26.0 - _forward * 10.0 - Vector3.UP * 6.0
		_camera.fov = lerpf(45.0, 35.0, t / CUT)
	else:
		var back := position - _forward * lerpf(24.0, 34.0, (t - CUT) / (DURATION - CUT))
		eye = back + Vector3.UP * 4.0 + _right * 5.0
		_camera.fov = 50.0
	_camera.global_position = eye
	_camera.look_at(position + Vector3.UP * 2.0, Vector3.UP)
	_fade.color.a = maxf(1.0 - smoothstep(0.0, 0.5, t), smoothstep(FADE, DURATION - 0.1, t))


func _finish() -> void:
	if _done:
		return
	_done = true
	if _rotor:
		_rotor.stop()
	aircraft.model.process_mode = _model_mode
	for layer in _hidden_layers:
		if is_instance_valid(layer):
			layer.visible = true
	if is_instance_valid(_previous_camera):
		_previous_camera.make_current()
	finished.emit()
	queue_free()

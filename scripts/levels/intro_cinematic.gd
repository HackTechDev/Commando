class_name IntroCinematic
extends Node3D
## Cinématique d'ouverture : insertion de l'équipe par un Osprey, de nuit.
##
## Posé dans la scène d'un niveau, le nœud marque la place où l'appareil se
## pose (son -Z : le nez ; la rampe s'ouvre vers +Z, du côté de l'équipe).
## Au démarrage de la partie (navigation prête), le jeu est mis en pause et
## la cinématique joue sa propre scène, sans toucher aux règles :
##
## 1. l'Osprey arrive en rase-mottes, nacelles basculées, et passe au-dessus
##    de la caméra ;
## 2. dans la soute, sous la lumière rouge, les trois opérateurs attendent
##    puis se lèvent ; la rampe s'ouvre ;
## 3. l'appareil arrondit, pivote et se pose dans la poussière ;
## 4. les opérateurs dévalent la rampe et courent un par un jusqu'à leur
##    place de départ, où ils mettent un genou à terre, arme prête ;
## 5. l'Osprey referme la rampe et repart vers le sud, la caméra derrière
##    l'équipe ; elle s'élève, fondu, et la partie commence.
##
## L'appareil est un décor (`OspreyModel`, sans collision ni règles) ; les
## opérateurs sont les vrais, figés (arbre en pause), leur modèle animé par
## la cinématique. À la fin, chacun est à sa place de départ, accroupi.
## Échap (`skip_cinematic`) passe la cinématique ; l'option « Cinématique
## d'ouverture » (`Settings.intro_cinematic`) la désactive.

signal finished

## Faux : jamais de cinématique (tests, pilotes de rendu).
static var enabled: bool = true

## Livrée et immatriculation de l'appareil.
@export var livery: TiltrotorModel.Livery = TiltrotorModel.Livery.OLIVE
@export var tail_number: String = "21"

## Trajet de l'appareil (repère du nœud : +X, +Y, +Z ; cap en degrés, 0 :
## nez vers -Z, 90 : vers -X) : [temps (s), position, cap].
const APPROACH: Array = [
	[0.0, Vector3(125, 20, 6), 90.0],
	[3.0, Vector3(48, 12, 4), 90.0],
	[6.0, Vector3(13, 7, 1), 76.0],
	[8.6, Vector3(1.5, 3.4, 0), 24.0],
	[10.6, Vector3(0, 0.8, 0), 0.0],
	[11.8, Vector3.ZERO, 0.0],
]
const DEPARTURE: Array = [
	[19.2, Vector3.ZERO, 0.0],
	[21.0, Vector3(0, 4, 0), 0.0],
	[23.2, Vector3(3, 9, -12), -30.0],
	[26.2, Vector3(40, 18, -26), -80.0],
	[29.5, Vector3(115, 24, -22), -90.0],
]
## Moments clés (s) : lever dans la soute, rampe ouverte (début), départs
## des opérateurs (le premier, puis l'écart), rampe refermée, fin.
const STAND_UP := 6.9
const RAMP_OPEN := 7.6
const RUN_START := 12.3
const RUN_STAGGER := 0.55
const RAMP_CLOSE := 18.2
const FADE_OUT := 26.0
const END := 27.0
## Vitesse de course (m/s), sur la rampe et au sol.
const RAMP_SPEED := 3.6
const RUN_SPEED := 5.4
## Places des opérateurs dans la soute (indices de `OspreyModel.seat_points`).
const SEATS: Array[int] = [2, 3, 4]
const LETTERBOX := 0.11

var _time: float = 0.0
var _running: bool = false
var _holder: Node3D
var _model: OspreyModel
var _camera: Camera3D
var _previous_camera: Camera3D
var _dust: Downwash
var _rotor: AudioStreamPlayer3D
var _cabin_light: OmniLight3D
var _overlay: CanvasLayer
var _bars: Array[ColorRect] = []
var _fade: ColorRect
var _title: Label
var _subtitle: Label
var _hint: Label
## Calques d'interface masqués pendant la cinématique (pas la vue des
## jumelles).
var _hidden_layers: Array[CanvasLayer] = []
var _was_paused: bool = false
var _mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
## Opérateurs : [unité, place de départ (monde), éléments masqués].
var _crew: Array[Dictionary] = []
var _last_pos := Vector3.INF
var _last_vel := Vector3.ZERO
var _last_yaw: float = 0.0
var _ramp_opened: bool = false
var _ramp_closed: bool = false
var _subtitles: Array = []


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if not enabled or not Settings.intro_cinematic():
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_wait_for_level.call_deferred()


func _wait_for_level() -> void:
	var level := _level_root()
	if level and not level.is_level_ready:
		await level.level_ready
	if not is_inside_tree():
		return
	start()


func _level_root() -> LevelRoot:
	var node := get_parent()
	while node and not node is LevelRoot:
		node = node.get_parent()
	return node as LevelRoot


## Lance la cinématique : jeu en pause, interface masquée, décor construit.
func start() -> void:
	if _running:
		return
	_crew.clear()
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		_crew.append({"unit": unit, "home": unit.global_transform, "hidden": []})
	if _crew.is_empty():
		queue_free()
		return
	_crew.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["unit"] as Commando).unit_index < (b["unit"] as Commando).unit_index)
	_running = true
	_was_paused = get_tree().paused
	get_tree().paused = true
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_hide_interface()
	_previous_camera = get_viewport().get_camera_3d()
	_build_aircraft()
	_build_camera()
	_build_overlay()
	_prepare_crew()
	_subtitles = _script_lines()
	_update(0.0, 0.0)


func _hide_interface() -> void:
	_hidden_layers.clear()
	var scene := get_tree().current_scene
	if scene == null:
		return
	for node in scene.find_children("*", "CanvasLayer", true, false):
		var layer := node as CanvasLayer
		if layer is NightVision or not layer.visible:
			continue
		layer.visible = false
		_hidden_layers.append(layer)


func is_running() -> bool:
	return _running


## Passe directement à la fin.
func skip() -> void:
	if _running:
		_finish()


func _input(event: InputEvent) -> void:
	if _running and event.is_action_pressed(&"skip_cinematic"):
		get_viewport().set_input_as_handled()
		skip()


func _process(delta: float) -> void:
	if not _running:
		return
	_time += delta
	if _time >= END:
		_finish()
		return
	_update(_time, delta)


# --- Construction ------------------------------------------------------------------

func _build_aircraft() -> void:
	_holder = Node3D.new()
	_holder.name = "Aircraft"
	add_child(_holder)
	_model = OspreyModel.new()
	_model.name = "Model"
	_model.livery = livery
	_model.tail_number = tail_number
	_holder.add_child(_model)
	_model.rotor_speed = Tiltrotor.FLIGHT_ROTOR_SPEED
	_model.set_lights(false)
	_model.set_ramp_closed(true)
	_model.prepare_arrival(40.0)
	# Lumière rouge de la soute (vol tactique).
	_cabin_light = OmniLight3D.new()
	_cabin_light.light_color = Color(1.0, 0.18, 0.12)
	_cabin_light.light_energy = 0.35
	_cabin_light.omni_range = 3.2
	_cabin_light.position = Vector3(0, OspreyModel.OSPREY_FLOOR + 1.6, -0.6)
	_model.add_child(_cabin_light)
	_dust = Downwash.make(_model.downwash_radius, 18.0, 0.45)
	add_child(_dust)
	if Sfx.has_sound(_model.rotor_sound):
		_rotor = AudioStreamPlayer3D.new()
		_rotor.stream = Sfx.stream(_model.rotor_sound)
		_rotor.bus = &"SFX"
		_rotor.unit_size = 22.0
		_rotor.max_distance = Tiltrotor.ROTOR_SOUND_RANGE
		_rotor.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		_rotor.volume_db = Tiltrotor.ROTOR_VOLUME
		_rotor.position = Vector3(0, 4.5, 0)
		_holder.add_child(_rotor)
		_rotor.play()


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "CinematicCamera"
	_camera.top_level = true
	_camera.fov = 50.0
	_camera.near = 0.05
	_camera.far = 600.0
	add_child(_camera)
	_camera.make_current()


func _build_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.name = "CinematicOverlay"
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
		_bars.append(bar)
	_title = _label(34, Color(0.92, 0.95, 0.9))
	_title.anchor_left = 0.06
	_title.anchor_right = 0.94
	_title.anchor_top = 0.62
	_title.anchor_bottom = 0.8
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_subtitle = _label(22, Color(0.95, 0.93, 0.82))
	_subtitle.anchor_left = 0.1
	_subtitle.anchor_right = 0.9
	_subtitle.anchor_top = 1.0 - LETTERBOX - 0.09
	_subtitle.anchor_bottom = 1.0 - LETTERBOX - 0.01
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint = _label(14, Color(0.7, 0.7, 0.7))
	_hint.anchor_left = 0.6
	_hint.anchor_right = 0.98
	_hint.anchor_top = 0.015
	_hint.anchor_bottom = LETTERBOX - 0.015
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.text = "%s : passer" % KeyNames.label(&"skip_cinematic")
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.anchor_right = 1.0
	_fade.anchor_bottom = 1.0
	_overlay.add_child(_fade)


func _label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 6)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay.add_child(label)
	return label


## Opérateurs figés (arbre en pause), modèles animés par la cinématique ;
## anneau de sélection et étiquettes masqués.
func _prepare_crew() -> void:
	for entry in _crew:
		var unit := entry["unit"] as Commando
		unit.velocity = Vector3.ZERO
		var hidden: Array = []
		for child in unit.get_children():
			var shown := child as Node3D
			if shown and shown.name != &"SoldierModel" and shown.visible:
				shown.visible = false
				hidden.append(shown)
		entry["hidden"] = hidden
		var figure := _figure(unit)
		figure.process_mode = Node.PROCESS_MODE_ALWAYS
		figure.posture = SoldierModel.Posture.CROUCHED
		figure.seated = true
		figure.move_ratio = 0.0
		figure.aiming = false


func _figure(unit: Commando) -> SoldierModel:
	return unit.get_node(^"SoldierModel") as SoldierModel


## Sous-titres : [début, fin, texte].
func _script_lines() -> Array:
	var info := _mission_info()
	var title := info.title if info else ""
	var clock := info.time if info and not info.time.is_empty() else ""
	var heading := title.to_upper()
	if not clock.is_empty():
		heading += "\n%s — insertion de nuit" % clock
	_title.text = heading
	return [
		[4.6, 6.6, "Pilote : « Une minute. Préparez-vous. »"],
		[7.0, 9.6, "Pilote : « Rampe ouverte. Zone calme. »"],
		[11.9, 14.2, "Alpha : « Go, go, go ! »"],
		[19.6, 23.2, "Alpha : « Le taxi repart. Silence radio jusqu'à l'objectif. »"],
	]


func _mission_info() -> MissionInfo:
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path.is_empty():
		return null
	var path := scene.scene_file_path.get_base_dir().path_join(MissionInfo.FILE_NAME)
	return load(path) as MissionInfo if ResourceLoader.exists(path) else null


# --- Déroulement -------------------------------------------------------------------

func _update(t: float, delta: float) -> void:
	_fly(t, delta)
	_animate_crew(t)
	_shoot(t)
	_dress(t)


## Pose de l'appareil sur son trajet ; assiette, nacelles et train selon
## le mouvement ; souffle au sol ; rampe.
func _fly(t: float, delta: float) -> void:
	var key: Array = APPROACH if t < DEPARTURE[0][0] else DEPARTURE
	var at: Array = _sample(key, t)
	var local_pos: Vector3 = at[0]
	var yaw: float = at[1]
	_holder.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), local_pos)
	var here := _holder.global_position
	if delta > 0.0:
		var vel := (here - _last_pos) / delta if _last_pos != Vector3.INF else Vector3.ZERO
		var acc := (vel - _last_vel) / delta if _last_pos != Vector3.INF else Vector3.ZERO
		var yaw_rate := deg_to_rad(yaw - _last_yaw) / delta
		var to_local := _holder.global_basis.inverse()
		_model.update_flight(to_local * vel, (to_local * acc).limit_length(30.0), yaw_rate, local_pos.y, delta)
		_last_vel = vel
	_last_pos = here
	_last_yaw = yaw
	_dust.update_blow(here, 1.0, maxf(delta, 0.001))
	if not _ramp_opened and t >= RAMP_OPEN:
		_ramp_opened = true
		_model.set_ramp_closed(false, 3.0)
	if not _ramp_closed and t >= RAMP_CLOSE:
		_ramp_closed = true
		_model.set_ramp_closed(true, 2.2)
	_cabin_light.visible = t < RAMP_CLOSE


## Position et cap sur les points `keys`, à `t` (interpolation cubique).
func _sample(keys: Array, t: float) -> Array:
	if t <= keys[0][0]:
		return [keys[0][1], keys[0][2]]
	var last: int = keys.size() - 1
	if t >= keys[last][0]:
		return [keys[last][1], keys[last][2]]
	var i := 0
	while i < last - 1 and t > keys[i + 1][0]:
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var pre: Array = keys[maxi(i - 1, 0)]
	var post: Array = keys[mini(i + 2, last)]
	var span: float = b[0] - a[0]
	var weight: float = (t - a[0]) / span
	var pre_t: float = pre[0] - a[0] if i > 0 else -span
	var post_t: float = post[0] - a[0] if i + 2 <= last else span * 2.0
	var pos := (a[1] as Vector3).cubic_interpolate_in_time(b[1], pre[1], post[1], weight, span, pre_t, post_t)
	var yaw := cubic_interpolate_in_time(a[2], b[2], pre[2], post[2], weight, span, pre_t, post_t)
	return [pos, yaw]


## Opérateurs : assis, levés dans l'allée, puis course jusqu'à leur place.
func _animate_crew(t: float) -> void:
	var seats := _model.seat_points()
	var frame := _holder.global_transform * _model.transform
	for i in _crew.size():
		var entry := _crew[i]
		var unit := entry["unit"] as Commando
		var figure := _figure(unit)
		var seat: Transform3D = seats[SEATS[i] if SEATS[i] < seats.size() else i]
		var aisle := Transform3D(Basis(Vector3.UP, PI), Vector3(0, OspreyModel.OSPREY_FLOOR, 0.9 - 1.0 * i))
		var leave := RUN_START + RUN_STAGGER * i
		if t < STAND_UP + 0.15 * i:
			unit.global_transform = frame * seat
			continue
		figure.seated = false
		if t < leave:
			var blend := smoothstep(0.0, 1.0, clampf((t - STAND_UP - 0.15 * i) / 0.7, 0.0, 1.0))
			unit.global_transform = frame * seat.interpolate_with(aisle, blend)
			figure.move_ratio = 0.6 if blend < 1.0 else 0.0
			continue
		var path := _run_path(i, aisle.origin, entry["home"] as Transform3D)
		var run := t - leave
		var placed := _along(path, run)
		var point: Vector3 = placed[0]
		var heading: Vector3 = placed[1]
		var arrived: bool = placed[2]
		var home := entry["home"] as Transform3D
		if arrived:
			var settle := clampf((placed[3] as float) / 0.5, 0.0, 1.0)
			var facing := Basis.looking_at(heading, Vector3.UP).slerp(home.basis.orthonormalized(), smoothstep(0.0, 1.0, settle))
			unit.global_transform = Transform3D(facing, home.origin)
			figure.move_ratio = 0.0
			figure.posture = SoldierModel.Posture.CROUCHED
			figure.aiming = settle >= 1.0
		else:
			unit.global_transform = Transform3D(Basis.looking_at(heading, Vector3.UP), point)
			figure.posture = SoldierModel.Posture.STANDING
			figure.move_ratio = 1.9
			figure.aiming = false


## Chemin de course (monde) de l'opérateur `i` : allée, haut puis bas de la
## rampe, éventail derrière l'appareil, place de départ. [points, vitesses].
func _run_path(i: int, aisle: Vector3, home: Transform3D) -> Array:
	var spread := (float(i) - 1.0) * 1.4
	var local: Array[Vector3] = [
		aisle,
		Vector3(0, OspreyModel.OSPREY_FLOOR, OspreyModel.OSPREY_CABIN_BACK),
		Vector3(0, 0.02, OspreyModel.OSPREY_RAMP_END + 0.4),
		Vector3(spread, 0, OspreyModel.OSPREY_RAMP_END + 4.0),
	]
	var points: Array[Vector3] = []
	for p in local:
		points.append(global_transform * p)
	points.append(home.origin)
	var speeds: Array[float] = [RUN_SPEED * 0.7, RAMP_SPEED, RUN_SPEED, RUN_SPEED]
	return [points, speeds]


## Point atteint après `run` s sur `path` : [position, cap, arrivé, temps
## depuis l'arrivée].
func _along(path: Array, run: float) -> Array:
	var points: Array[Vector3] = path[0]
	var speeds: Array[float] = path[1]
	var left := run
	for k in points.size() - 1:
		var a := points[k]
		var b := points[k + 1]
		var leg := a.distance_to(b)
		var duration := leg / speeds[k]
		var flat := Vector3(b.x - a.x, 0, b.z - a.z)
		var heading := flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
		if left <= duration:
			return [a.lerp(b, left / maxf(duration, 0.001)), heading, false, 0.0]
		left -= duration
	var end := points[points.size() - 1]
	var before := points[points.size() - 2]
	var last_heading := Vector3(end.x - before.x, 0, end.z - before.z).normalized()
	return [end, last_heading, true, left]


## Plans de la caméra.
func _shoot(t: float) -> void:
	var aircraft := _holder.global_position
	var team := _team_center()
	var eye: Vector3
	var target: Vector3
	var fov := 50.0
	if t < 4.4:
		# Ras du sol, sur la route de l'appareil : il passe au-dessus.
		eye = _at(Vector3(24, 1.3, -16) + Vector3(-t * 0.6, 0, 0))
		target = aircraft + Vector3.UP * 1.5
		fov = lerpf(42.0, 60.0, smoothstep(2.4, 4.2, t))
	elif t < 8.6:
		# Dans la soute, au fond, vers l'avant ; la rampe s'ouvre derrière.
		var frame := _holder.global_transform * _model.transform
		var shake := Vector3(sin(t * 23.0), cos(t * 19.0), 0) * 0.012
		eye = frame * (Vector3(0.25, OspreyModel.OSPREY_FLOOR + 1.45, OspreyModel.OSPREY_CABIN_BACK - 0.25) + shake)
		target = frame * Vector3(-0.1, OspreyModel.OSPREY_FLOOR + 0.85, OspreyModel.OSPREY_CABIN_FRONT + 1.0)
		fov = 68.0
	elif t < 12.4:
		# De côté, au sol : arrondi, pivot, poser dans la poussière.
		var dolly := smoothstep(8.6, 12.4, t)
		eye = _at(Vector3(-22, 1.1, -14).lerp(Vector3(-15, 1.6, -11), dolly))
		target = aircraft + Vector3(0, 2.0, 0)
		fov = 46.0
	elif t < 17.6:
		# Derrière la rampe, au ras du sol : ils dévalent vers la caméra.
		var follow := smoothstep(12.6, 17.6, t)
		eye = _at(Vector3(4.5, 0.7, 13.5).lerp(Vector3(5.5, 1.0, 17.0), follow))
		var ramp := _at(Vector3(0, 1.3, 3.0))
		target = ramp.lerp(team + Vector3.UP * 0.9, smoothstep(13.2, 16.5, t))
		fov = 55.0
	elif t < 24.0:
		# Derrière l'équipe à genoux : l'appareil décolle et s'en va.
		var back := _team_back()
		eye = _team_eye()
		var look := aircraft + Vector3.UP * 2.0
		target = look.lerp(team + Vector3.UP * 0.6 - back * 6.0, smoothstep(22.0, 24.0, t))
		fov = 50.0
	else:
		# Grue : on s'élève au-dessus de l'équipe, vers la vue de jeu.
		var rise := smoothstep(24.0, END, t)
		var back := _team_back()
		var low := _team_eye()
		var high := team + _team_side() * 12.0 + back * 4.0 + Vector3.UP * 16.0
		eye = low.lerp(high, rise)
		target = team + Vector3.UP * lerpf(0.6, 0.0, rise) - back * lerpf(6.0, 2.0, rise)
		fov = 50.0
	_camera.fov = fov
	if eye.distance_to(target) > 0.01:
		_camera.look_at_from_position(eye, target, Vector3.UP)


func _at(local: Vector3) -> Vector3:
	return global_transform * local


func _team_center() -> Vector3:
	var sum := Vector3.ZERO
	for entry in _crew:
		sum += (entry["home"] as Transform3D).origin
	return sum / maxf(1.0, float(_crew.size()))


## Place de la caméra près de l'équipe : sur le côté, un peu en arrière.
func _team_eye() -> Vector3:
	return _team_center() + _team_side() * 6.5 + _team_back() * 2.0 + Vector3.UP * 1.3


## Direction (monde, à plat) de l'appareil vers l'équipe : derrière elle.
func _team_back() -> Vector3:
	var away := _team_center() - global_position
	away.y = 0.0
	return away.normalized() if away.length() > 0.1 else global_basis.z


func _team_side() -> Vector3:
	return Vector3.UP.cross(_team_back()).normalized()


## Bandes, titre, sous-titres, fondus.
func _dress(t: float) -> void:
	var fade := 1.0 - smoothstep(0.0, 1.2, t)
	fade = maxf(fade, smoothstep(FADE_OUT, END - 0.15, t))
	# Coupes entre les plans : un battement au noir.
	for cut: float in [4.4, 8.6, 12.4, 17.6]:
		fade = maxf(fade, 1.0 - clampf(absf(t - cut) / 0.12, 0.0, 1.0))
	_fade.color.a = fade
	_title.modulate.a = smoothstep(0.6, 1.4, t) * (1.0 - smoothstep(3.6, 4.3, t))
	_hint.modulate.a = 0.8 * (1.0 - smoothstep(5.0, 6.0, t))
	var line := ""
	for entry: Array in _subtitles:
		if t >= entry[0] and t < entry[1]:
			line = entry[2]
	_subtitle.text = line


# --- Fin ---------------------------------------------------------------------------

## Fin (ou cinématique passée) : chacun à sa place, accroupi ; caméra,
## interface et jeu rendus.
func _finish() -> void:
	if not _running:
		return
	_running = false
	for entry in _crew:
		var unit := entry["unit"] as Commando
		if not is_instance_valid(unit):
			continue
		unit.global_transform = entry["home"] as Transform3D
		unit.velocity = Vector3.ZERO
		var figure := _figure(unit)
		figure.process_mode = Node.PROCESS_MODE_INHERIT
		figure.seated = false
		figure.aiming = false
		figure.move_ratio = 0.0
		for shown in entry["hidden"] as Array:
			if is_instance_valid(shown):
				(shown as Node3D).visible = true
	for layer in _hidden_layers:
		if is_instance_valid(layer):
			layer.visible = true
	Input.mouse_mode = _mouse_mode
	if is_instance_valid(_previous_camera):
		_previous_camera.make_current()
	get_tree().paused = _was_paused
	for entry in _crew:
		var unit := entry["unit"] as Commando
		if is_instance_valid(unit) and unit.posture == SoldierModel.Posture.STANDING:
			unit.toggle_posture(SoldierModel.Posture.CROUCHED)
	if _dust:
		_dust.stop()
	finished.emit()
	queue_free()

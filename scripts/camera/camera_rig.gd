class_name CameraRig
extends Node3D
## Rig de caméra isométrique : pivot au sol + Camera3D orthographique.
##
## Déplacement (touches, bord d'écran, glisser molette), zoom sur `size`,
## rotation libre et continue tant que la touche est maintenue, limites de
## déplacement.
##
## Suivi du véhicule (option `Settings.follow_vehicle`) : tant qu'un Sabre
## roule avec un passager sélectionné, la caméra reste centrée sur lui. Un
## déplacement manuel suspend le suivi jusqu'à l'arrêt du véhicule. De même
## pour un vaisseau en vol qui emporte un opérateur sélectionné (`Pelican`),
## au-delà des limites de la carte.

@export var pitch_degrees: float = -35.264
@export var distance: float = 60.0
## Vitesse de déplacement, proportionnelle au zoom (en « tailles d'écran » par seconde).
@export var pan_speed: float = 1.1
@export var min_size: float = 5.0
@export var max_size: float = 40.0
@export var start_size: float = 18.0
@export var zoom_step: float = 1.15
@export var smoothing: float = 10.0
## Vitesse de rotation quand la touche est maintenue, en degrés par seconde.
@export var rotation_speed: float = 110.0
## Lissage de la rotation (plus petit = plus doux, avec plus d'inertie).
@export var rotation_smoothing: float = 8.0
## Inclinaison (touches `camera_tilt_up`, `camera_tilt_down`) : vitesse, en
## degrés par seconde, et vue la plus plongeante (la plus rasante est un
## réglage du joueur, `Settings.low_angle`).
@export var tilt_speed: float = 45.0
@export var steepest_pitch: float = -85.0
@export var edge_scroll_enabled: bool = true
@export var edge_margin: float = 10.0
## Limites de déplacement du pivot (seuls X et Z sont utilisés).
@export var bounds: AABB = AABB(Vector3(-28.0, 0.0, -28.0), Vector3(56.0, 0.0, 56.0))

var _target_position: Vector3
var _target_yaw: float = deg_to_rad(45.0)
var _target_pitch: float
var _lowest_pitch: float
var _target_size: float
## Écouteur audio au-dessus du centre de la vue, plus haut quand on dézoome :
## les sons dépendent de ce qu'on regarde, pas de la position de la caméra
## orthographique (très éloignée).
var _listener: AudioListener3D
## Véhicule suivi, et vrai si le joueur a repris la main sur la caméra
## pendant ce trajet.
var _followed: Node3D
var _follow_released: bool = false

## Recul et dézoom maximal propres à la carte (scène) : le réglage du
## joueur (`Settings.map_zoom`) peut dézoomer plus loin, jamais moins.
var _map_distance: float
var _map_max_size: float
var _map_far: float
var _suns: Array[DirectionalLight3D] = []

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	# La caméra se déplace aussi pendant la pause tactique.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_target_position = position
	_target_size = start_size
	rotation.y = _target_yaw
	_camera.rotation = Vector3(deg_to_rad(pitch_degrees), 0.0, 0.0)
	_map_distance = distance
	_map_max_size = max_size
	_map_far = _camera.far
	_target_pitch = pitch_degrees
	_apply_zoom_limit()
	Settings.changed.connect(_apply_zoom_limit)
	_camera.size = _target_size
	_listener = AudioListener3D.new()
	add_child(_listener)
	_listener.make_current()
	_update_listener()


func _process(delta: float) -> void:
	# Ctrl + A / Ctrl + Z tournent l'opérateur sélectionné : ni A ni Z ne
	# bougent alors la caméra.
	var turning_unit := Input.is_action_pressed(&"unit_turn_left") or Input.is_action_pressed(&"unit_turn_right")
	var input := Vector2.ZERO if turning_unit else Input.get_vector(&"camera_left", &"camera_right", &"camera_forward", &"camera_back")
	input += _edge_scroll()
	if input != Vector2.ZERO:
		var move := basis.x * input.x + basis.z * input.y
		_target_position += move * pan_speed * _camera.size * delta
		_follow_released = _followed != null
	_follow_vehicle()
	if not (_followed and not _follow_released and _followed == followed_ship()):
		_clamp_target()
	var turn := 0.0 if turning_unit else Input.get_axis(&"camera_rotate_left", &"camera_rotate_right")
	_target_yaw += turn * deg_to_rad(rotation_speed) * delta

	var tilt := Input.get_axis(&"camera_tilt_down", &"camera_tilt_up")
	_target_pitch = clampf(_target_pitch - tilt * tilt_speed * delta, steepest_pitch, _lowest_pitch)
	if absf(_target_pitch - pitch_degrees) > 0.01:
		pitch_degrees = lerpf(pitch_degrees, _target_pitch, 1.0 - exp(-rotation_smoothing * delta))
		_camera.rotation.x = deg_to_rad(pitch_degrees)
		_place_camera()

	var blend := 1.0 - exp(-smoothing * delta)
	position = position.lerp(_target_position, blend)
	_update_listener()
	rotation.y = lerpf(rotation.y, _target_yaw, 1.0 - exp(-rotation_smoothing * delta))
	_camera.size = lerpf(_camera.size, _target_size, blend)


## Vue (point visé, angles, zoom) pour la sauvegarde rapide.
func save_view() -> Dictionary:
	return {"at": _target_position, "yaw": _target_yaw, "pitch": _target_pitch, "size": _target_size}


## Rend aussitôt la vue de `save_view`, sans glisser jusqu'à elle.
func load_view(data: Dictionary) -> void:
	_target_position = data["at"]
	_target_yaw = data["yaw"]
	_target_pitch = clampf(data["pitch"], steepest_pitch, _lowest_pitch)
	set_zoom(data["size"])
	position = _target_position
	rotation.y = _target_yaw
	pitch_degrees = _target_pitch
	_camera.rotation.x = deg_to_rad(pitch_degrees)
	_camera.size = _target_size
	_place_camera()
	_update_listener()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"camera_zoom_in"):
		set_zoom(_target_size / zoom_step)
	elif event.is_action_pressed(&"camera_zoom_out"):
		set_zoom(_target_size * zoom_step)
	elif event is InputEventMouseMotion and Input.is_action_pressed(&"camera_drag"):
		var motion := event as InputEventMouseMotion
		var units_per_pixel := _camera.size / float(get_viewport().get_visible_rect().size.y)
		var depth_factor := 1.0 / sin(deg_to_rad(absf(pitch_degrees)))
		_target_position += (-basis.x * motion.relative.x - basis.z * motion.relative.y * depth_factor) * units_per_pixel
		_follow_released = _followed != null
		_clamp_target()


## Sabre en route avec un passager sélectionné, ou null.
func followed_vehicle() -> Sabre:
	for unit in SelectionManager.selected:
		var commando := unit as Commando
		if commando and is_instance_valid(commando) and commando.riding and commando.riding.is_driving:
			return commando.riding
	return null


## Vaisseau en vol qui emporte un opérateur sélectionné, ou null.
func followed_ship() -> Node3D:
	for unit in SelectionManager.selected:
		if is_instance_valid(unit) and unit.has_meta(Pelican.CARRIER_META):
			return unit.get_meta(Pelican.CARRIER_META) as Node3D
	return null


## Suit le véhicule en route (sauf si le joueur a repris la main).
func _follow_vehicle() -> void:
	var vehicle: Node3D = null
	if Settings.follow_vehicle():
		vehicle = followed_vehicle()
		if vehicle == null:
			vehicle = followed_ship()
	if vehicle != _followed:
		_followed = vehicle
		_follow_released = false
	_clear_ship(_followed.global_position.y if _followed and not _followed is Sabre else 0.0)
	if _followed and not _follow_released:
		_target_position = Vector3(_followed.global_position.x, 0.0, _followed.global_position.z)
		if not _followed is Sabre:
			# En l'air : le pivot, au sol, recule pour garder l'appareil au
			# centre de la vue plongeante.
			_target_position -= basis.z * _followed.global_position.y / tan(deg_to_rad(absf(pitch_degrees)))


## Recul de la caméra (m) devant un vaisseau en vol, et sa marge (demi-longueur
## du plus grand).
var _recoil := 0.0
const SHIP_MARGIN := 90.0


## Vaisseau suivi à la hauteur `height` (0 : aucun) : la caméra recule d'autant
## le long de son axe, sinon il passerait devant elle, puis derrière. En vue
## orthographique, le cadrage ne change pas.
func _clear_ship(height: float) -> void:
	var wanted := height / sin(deg_to_rad(absf(pitch_degrees))) + SHIP_MARGIN if height > 0.1 else 0.0
	if is_equal_approx(wanted, _recoil):
		return
	_recoil = wanted
	_place_camera()


## Dézoom maximal : celui de la carte ou celui du joueur, le plus grand.
## La caméra recule assez pour que le bas de la vue la plus large reste
## devant elle (`ZOOM_RECOIL`), sa portée va jusqu'au haut de cette vue, et
## les ombres du soleil portent jusque-là.
const ZOOM_RECOIL := 0.8
const ZOOM_MARGIN := 20.0
## Inclinaison d'origine (degrés), pour laquelle `ZOOM_RECOIL` est réglé.
const DEFAULT_PITCH := -35.264


func _apply_zoom_limit() -> void:
	max_size = maxf(_map_max_size, Settings.map_zoom())
	_lowest_pitch = -Settings.low_angle()
	_suns.clear()
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene:
		for node in scene.find_children("*", "DirectionalLight3D", true, false):
			var sun := node as DirectionalLight3D
			if not sun.has_meta(&"map_shadow_distance"):
				sun.set_meta(&"map_shadow_distance", sun.directional_shadow_max_distance)
			_suns.append(sun)
	_place_camera()
	_target_size = clampf(_target_size, min_size, max_size)


## Recule la caméra le long de son axe selon le dézoom, l'inclinaison (plus la
## vue est rasante, plus son bas passerait sous le sol) et le vaisseau suivi.
func _place_camera() -> void:
	# Du pivot au bord du sol vu, le long de l'axe (part de la hauteur de vue).
	var spread := 0.5 / tan(deg_to_rad(absf(pitch_degrees)))
	var recoil := maxf(ZOOM_RECOIL, spread + 0.1)
	if pitch_degrees <= DEFAULT_PITCH:
		recoil = ZOOM_RECOIL
	distance = maxf(_map_distance, max_size * recoil + ZOOM_MARGIN)
	_camera.position = _camera.basis.z * (distance + _recoil)
	# Portée : au-delà du pivot jusqu'au bord de la vue la plus large (carte
	# qui recule la caméra et dézoome loin, `distance`, `max_size`).
	var reach := distance + max_size * maxf(2.0, spread + 0.3)
	_camera.far = maxf(_map_far, reach) + _recoil
	for sun in _suns:
		if is_instance_valid(sun):
			sun.directional_shadow_max_distance = maxf(sun.get_meta(&"map_shadow_distance"), reach) + _recoil


## Hauteur (m) à partir de laquelle `focus_on` en tient compte.
const HIGH_FOCUS := 4.0


## Fixe le zoom (taille orthographique), borné.
func set_zoom(size: float) -> void:
	_target_size = clampf(size, min_size, max_size)


## Centre la caméra sur un point du monde. En hauteur (pont d'un vaisseau), le
## pivot, au sol, recule pour garder le point au centre de la vue plongeante.
func focus_on(world_position: Vector3) -> void:
	_target_position = Vector3(world_position.x, 0.0, world_position.z)
	if world_position.y > HIGH_FOCUS:
		var back := basis.z
		back.y = 0.0
		_target_position -= back.normalized() * world_position.y / tan(deg_to_rad(absf(pitch_degrees)))
	_clamp_target()


func _edge_scroll() -> Vector2:
	if not edge_scroll_enabled or not Settings.edge_scroll() or not get_window().has_focus():
		return Vector2.ZERO
	var viewport := get_viewport()
	var size := viewport.get_visible_rect().size
	var mouse := viewport.get_mouse_position()
	if not Rect2(Vector2.ZERO, size).has_point(mouse):
		return Vector2.ZERO
	var result := Vector2.ZERO
	if mouse.x < edge_margin:
		result.x = -1.0
	elif mouse.x > size.x - edge_margin:
		result.x = 1.0
	if mouse.y < edge_margin:
		result.y = -1.0
	elif mouse.y > size.y - edge_margin:
		result.y = 1.0
	return result


func _clamp_target() -> void:
	_target_position.x = clampf(_target_position.x, bounds.position.x, bounds.end.x)
	_target_position.z = clampf(_target_position.z, bounds.position.z, bounds.end.z)


func _update_listener() -> void:
	if _listener:
		_listener.position = Vector3(0.0, 4.0 + _camera.size * 0.5, 0.0)

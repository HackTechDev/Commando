class_name Downwash
extends CPUParticles3D
## Poussière soulevée au sol par le souffle d'un appareil (tuyères, turbines,
## panneaux-moteurs) : un anneau de bouffées qui s'étale autour du point
## sous l'appareil, d'autant plus dense que le souffle est fort et proche du
## sol. Même rendu que le souffle des rotors du convertible
## (`Tiltrotor._build_downwash`) : couleur selon le sol de la carte (sable,
## neige, herbe, poussière, embruns sur l'eau), et le sable ou la neige
## épais coupent la vue (`dust_blocks`, `SmokeCloud.DUST_GROUP`).
##
## Hors du repère de l'appareil (`top_level`) : il reste au sol. L'appareil
## appelle `update_blow` à chaque image.

## Bouffées au plus (sable, neige), pour un rayon de 15 m.
const BASE_AMOUNT := 220
const BASE_RADIUS := 15.0
## Sondage du sol sous l'appareil (s).
const PROBE_INTERVAL := 0.25

## Rayon du souffle au sol (m) et hauteur au-delà de laquelle il ne soulève
## plus rien (m).
var radius: float = 15.0
var reach_height: float = 25.0
## Force actuelle (0 à 1), pour `dust_blocks`.
var strength: float = 0.0

var _color: StandardMaterial3D
var _map_ground: StringName = &"dust"
var _kind: StringName = &""
var _probe_left: float = 0.0
var _ground_y: float = 0.0
var _amount_scale: float = 1.0


## Nuage de rayon `blow_radius` (m), soufflé jusqu'à `height` (m) au-dessus
## du sol ; `density` multiplie le nombre de bouffées.
static func make(blow_radius: float, height: float, density: float = 1.0) -> Downwash:
	var dust := Downwash.new()
	dust.name = "Downwash"
	dust.radius = blow_radius
	dust.reach_height = height
	dust._amount_scale = density * clampf(sqrt(blow_radius / BASE_RADIUS), 0.6, 3.0)
	return dust


func _ready() -> void:
	top_level = true
	emitting = false
	local_coords = false
	lifetime = 2.4 * clampf(sqrt(radius / BASE_RADIUS), 1.0, 2.0)
	emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	emission_ring_axis = Vector3.UP
	emission_ring_height = 0.2
	emission_ring_radius = radius * 0.6
	emission_ring_inner_radius = minf(2.0, radius * 0.2)
	direction = Vector3.UP
	spread = 25.0
	initial_velocity_min = 0.6
	initial_velocity_max = 2.0
	var push := radius / BASE_RADIUS
	radial_accel_min = 5.0 * push
	radial_accel_max = 9.0 * push
	gravity = Vector3(0, -0.4, 0)
	damping_min = 1.5
	damping_max = 3.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(1.0, 1.0))
	scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.15, Color(1, 1, 1, 0.9))
	color_ramp = fade
	var puff := QuadMesh.new()
	puff.size = Vector2(2.5, 2.5)
	_color = StandardMaterial3D.new()
	_color.albedo_color = Color(0.72, 0.66, 0.55, 0.6)
	_color.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_color.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_color.vertex_color_use_as_albedo = true
	_color.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Bouffée ronde, au bord estompé.
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 1))
	soft.set_color(1, Color(1, 1, 1, 0))
	var round_puff := GradientTexture2D.new()
	round_puff.gradient = soft
	round_puff.fill = GradientTexture2D.FILL_RADIAL
	round_puff.fill_from = Vector2(0.5, 0.5)
	round_puff.fill_to = Vector2(1.0, 0.5)
	round_puff.width = 64
	round_puff.height = 64
	_color.albedo_texture = round_puff
	puff.material = _color
	mesh = puff
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_map_ground = _ground_of_map()
	_set_kind(_map_ground)
	add_to_group(SmokeCloud.DUST_GROUP)


## Souffle de force `power` (0 à 1, régime des moteurs) depuis `source`
## (monde) : sol cherché dessous de temps en temps, force selon la hauteur,
## nuage placé au sol sous la source.
func update_blow(source: Vector3, power: float, delta: float) -> void:
	_probe_left -= delta
	if _probe_left <= 0.0:
		_probe_left = PROBE_INTERVAL
		_ground_y = _ground_below(source)
		var spot := HidingSpot.at(get_tree(), Vector3(source.x, _ground_y, source.z))
		var kind := &"water" if spot and spot.kind == HidingSpot.Kind.WATER else _map_ground
		if kind != _kind:
			_set_kind(kind)
	var height := source.y - _ground_y
	var blow := clampf(power, 0.0, 1.0)
	strength = blow * blow * clampf(1.0 - height / reach_height, 0.0, 1.0)
	var on := strength > 0.08
	if on != emitting:
		emitting = on
	if not on:
		strength = 0.0
	global_position = Vector3(source.x, _ground_y + 0.3, source.z)
	var look: Dictionary = Tiltrotor.GROUND_DUST[_kind]
	_color.albedo_color.a = look["alpha"] + (1.0 - look["alpha"]) * 0.75 * strength


## Coupe le souffle.
func stop() -> void:
	emitting = false
	strength = 0.0


## Vrai si le sable ou la neige soulevés, assez épais, coupent le segment
## `from`–`to` (ellipsoïde aplati autour du souffle).
func dust_blocks(from: Vector3, to: Vector3) -> bool:
	if strength < Tiltrotor.BROWNOUT_FROM or not Tiltrotor.GROUND_DUST[_kind]["blinds"]:
		return false
	var center := global_position + Vector3.UP * Tiltrotor.BROWNOUT_HEIGHT * (radius / BASE_RADIUS)
	var squash := Vector3(1.0, 1.0 / Tiltrotor.BROWNOUT_FLATTEN, 1.0)
	var a := (from - center) * squash
	var b := (to - center) * squash
	var segment := b - a
	var t := 0.0
	if segment.length_squared() > 0.0001:
		t = clampf(-a.dot(segment) / segment.length_squared(), 0.0, 1.0)
	return (a + segment * t).length() <= radius * Tiltrotor.BROWNOUT_RADIUS


func _set_kind(kind: StringName) -> void:
	_kind = kind
	var look: Dictionary = Tiltrotor.GROUND_DUST[kind]
	var tint: Color = look["color"]
	_color.albedo_color = Color(tint.r, tint.g, tint.b, _color.albedo_color.a)
	var size := float(look["size"]) * clampf(radius / BASE_RADIUS, 1.0, 3.0)
	scale_amount_min = 2.4 * size
	scale_amount_max = 4.5 * size
	# Le nombre de bouffées relance l'émission : on ne le change qu'au
	# changement de sol.
	var count := maxi(int(BASE_AMOUNT * _amount_scale * float(look["amount"])), 8)
	if amount != count:
		amount = count


## Sol de la carte d'après le camouflage de sa mission (poussière grise par
## défaut).
func _ground_of_map() -> StringName:
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene == null or scene.scene_file_path == "":
		return &"dust"
	var path := MissionInfo.path_for(scene.scene_file_path)
	if not ResourceLoader.exists(path):
		return &"dust"
	var info := load(path) as MissionInfo
	return Tiltrotor.CAMO_GROUND.get(info.camo, &"dust") if info else &"dust"


## Hauteur du sol (couche du sol et des murs) sous `point`.
func _ground_below(point: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.5, point + Vector3.DOWN * 400.0, 0b1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return (hit["position"] as Vector3).y if not hit.is_empty() else 0.0

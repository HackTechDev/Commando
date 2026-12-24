class_name Grenade
extends Node3D
## Grenade lancée par un opérateur : vole en cloche jusqu'au point visé,
## rebondit et roule selon le relief (pente, murs) jusqu'à la fin de sa
## mèche, puis explose (`Explosion`) ; fumigène (`smoke`), elle
## libère à la place un nuage (`SmokeCloud`) qui coupe la vue des ennemis ;
## assourdissante (`stun`), un éclair et une détonation qui sonnent les
## ennemis proches (`StunBurst`).

## Vitesse horizontale (m/s) et flèche de la cloche par mètre parcouru.
const SPEED := 10.0
const ARC_PER_METER := 0.22
const MIN_FLIGHT := 0.35
## Obus de 40 mm (lance-grenades M320) : plus rapide, trajectoire plus
## tendue, il éclate à l'impact (au sol ou contre un obstacle en vol).
const LAUNCHED_SPEED := 26.0
const LAUNCHED_ARC := 0.07
const LAUNCHED_RADIUS := 3.5
const LAUNCHED_DAMAGE := 140.0
## Ce qui arrête un obus en vol : sol et obstacles.
const MASK_IMPACT := 0b11
## Grenade à main au sol : vitesse gardée à la chute (m/s), premier rebond
## (m/s vers le haut) et part gardée à chaque rebond, freinage (m/s²),
## entraînement par la pente (m/s² par unité de pente : roulement d'une
## boule), part de vitesse gardée contre un mur, pesanteur, rayon.
const ROLL_SPEED := 2.0
const BOUNCE := 1.6
const BOUNCE_KEEP := 0.35
const ROLL_FRICTION := 1.5
const SLOPE_PULL := 7.0
const WALL_KEEP := 0.4
const GRAVITY := 9.8
const BALL_RADIUS := 0.05
## Obus de 40 mm en vol, par type : couleur du corps, de la bande d'ogive et
## de la traînée (explosif olive à bande jaune, fumigène clair à bande
## blanche, lacrymogène gris à bande rouge).
const SHELL_LOOKS := {
	Commando.SHELL_EXPLOSIVE: [Color(0.27, 0.31, 0.18), Color(0.95, 0.8, 0.15), Color(0.55, 0.53, 0.5, 0.45)],
	Commando.SHELL_SMOKE: [Color(0.72, 0.76, 0.7), Color(0.97, 0.97, 0.95), Color(0.92, 0.92, 0.9, 0.7)],
	Commando.SHELL_GAS: [Color(0.42, 0.44, 0.46), Color(0.85, 0.15, 0.12), Color(0.85, 0.82, 0.55, 0.6)],
}

var _from: Vector3
var _to: Vector3
var _duration: float = 1.0
var _time: float = 0.0
var _fuse: float = 1.0
var _radius: float = 4.0
var _damage: float = 150.0
var _noise: float = 30.0
var _landed: bool = false
var smoke: bool = false
var stun: bool = false
## Obus tiré au lance-grenades (`launch`).
var launched: bool = false
## Obus lacrymogène : libère un nuage de gaz (`GasCloud`).
var gas: bool = false
## Corps que l'obus traverse (véhicule du tireur).
var _exclude: Array[RID] = []
var _ball: MeshInstance3D
## Vitesse au sol (rebonds, roulement).
var _velocity := Vector3.ZERO


## Lance une grenade de `from` vers `to`, avec les réglages de `stats`.
static func spawn(parent: Node, from: Vector3, to: Vector3, stats: UnitStats, is_smoke: bool = false, is_stun: bool = false) -> Grenade:
	var grenade := Grenade.new()
	grenade.smoke = is_smoke
	grenade.stun = is_stun
	grenade._from = from
	grenade._to = to
	var flat := Vector2(to.x - from.x, to.z - from.z).length()
	grenade._duration = maxf(flat / SPEED, MIN_FLIGHT)
	grenade._fuse = stats.grenade_fuse
	grenade._radius = stats.grenade_radius
	grenade._damage = stats.grenade_damage
	grenade._noise = stats.explosion_noise_radius
	parent.add_child(grenade)
	grenade.global_position = from
	return grenade


## Tire un obus de 40 mm `kind` (`Commando.SHELLS`) de `from` vers `to`
## (lance-grenades M320) : il éclate à l'impact, ou y libère son nuage (il
## traverse les corps de `exclude`).
static func launch(parent: Node, from: Vector3, to: Vector3, stats: UnitStats, exclude: Array[RID] = [], kind: StringName = Commando.SHELL_EXPLOSIVE) -> Grenade:
	var shell := spawn(parent, from, to, stats, kind == Commando.SHELL_SMOKE)
	shell.gas = kind == Commando.SHELL_GAS
	shell.launched = true
	shell._exclude = exclude
	var flat := Vector2(to.x - from.x, to.z - from.z).length()
	shell._duration = maxf(flat / LAUNCHED_SPEED, 0.1)
	shell._fuse = 0.0
	shell._radius = LAUNCHED_RADIUS
	shell._damage = LAUNCHED_DAMAGE
	shell._dress_shell(kind)
	return shell


## Vrai une fois la grenade retombée (elle explose `fuse` secondes après).
func has_landed() -> bool:
	return _landed


## Vrai pour un obus en vol : la sauvegarde rapide attend son impact.
func is_in_flight() -> bool:
	return launched


## Sauvegarde rapide (`QuickSave`) : grenade à main, en l'air ou au sol.
func save_spawned(_root: Node) -> Dictionary:
	return {"type": &"grenade", "at": global_position, "from": _from, "to": _to, "duration": _duration,
		"time": _time, "fuse": _fuse, "radius": _radius, "damage": _damage, "noise": _noise,
		"landed": _landed, "smoke": smoke, "stun": stun, "velocity": _velocity}


## Rend la grenade `data` d'une sauvegarde, mèche entamée comprise.
static func load_spawned(root: Node, data: Dictionary) -> void:
	var grenade := Grenade.new()
	grenade._from = data["from"]
	grenade._to = data["to"]
	grenade._duration = data["duration"]
	grenade._time = data["time"]
	grenade._fuse = data["fuse"]
	grenade._radius = data["radius"]
	grenade._damage = data["damage"]
	grenade._noise = data["noise"]
	grenade._landed = data["landed"]
	grenade._velocity = data["velocity"]
	grenade.smoke = data["smoke"]
	grenade.stun = data["stun"]
	root.add_child(grenade)
	grenade.global_position = data["at"]


func _ready() -> void:
	add_to_group(QuickSave.SPAWNED)
	_ball = MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	if smoke or stun:
		var can := CylinderMesh.new()
		can.top_radius = 0.035
		can.bottom_radius = 0.035
		can.height = 0.14
		_ball.mesh = can
		material.albedo_color = Color(0.2, 0.22, 0.24) if stun else Color(0.42, 0.45, 0.4)
	else:
		var sphere := SphereMesh.new()
		sphere.radius = 0.045
		sphere.height = 0.09
		_ball.mesh = sphere
		material.albedo_color = Color(0.2, 0.24, 0.16)
	material.roughness = 0.6
	_ball.material_override = material
	add_child(_ball)


## Obus de 40 mm : corps à ogive dans l'axe du vol, bande de couleur et
## traînée selon le type (`SHELL_LOOKS`), à la place de la grenade.
func _dress_shell(kind: StringName) -> void:
	var look: Array = SHELL_LOOKS.get(kind, SHELL_LOOKS[Commando.SHELL_EXPLOSIVE])
	if _ball:
		_ball.queue_free()
	_ball = MeshInstance3D.new()
	_ball.name = "Shell"
	var body := CapsuleMesh.new()
	body.radius = 0.03
	body.height = 0.12
	body.radial_segments = 10
	body.rings = 3
	_ball.mesh = body
	# Capsule couchée dans l'axe -Z (sens du vol, `look_at`).
	_ball.rotation.x = PI * 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = look[0]
	material.roughness = 0.5
	material.metallic = 0.3
	_ball.material_override = material
	add_child(_ball)
	var band := MeshInstance3D.new()
	var ring := CylinderMesh.new()
	ring.top_radius = 0.032
	ring.bottom_radius = 0.032
	ring.height = 0.018
	ring.radial_segments = 10
	band.mesh = ring
	band.position.y = -0.03
	var paint := StandardMaterial3D.new()
	paint.albedo_color = look[1]
	paint.emission_enabled = true
	paint.emission = look[1]
	paint.emission_energy_multiplier = 0.4
	band.material_override = paint
	_ball.add_child(band)
	var trail := CPUParticles3D.new()
	trail.name = "Trail"
	trail.amount = 40 if kind == Commando.SHELL_EXPLOSIVE else 90
	trail.lifetime = 0.35 if kind == Commando.SHELL_EXPLOSIVE else 0.6
	trail.local_coords = false
	trail.direction = Vector3.UP
	trail.spread = 30.0
	trail.gravity = Vector3(0, 0.5, 0)
	trail.initial_velocity_min = 0.1
	trail.initial_velocity_max = 0.4
	trail.scale_amount_min = 0.6
	trail.scale_amount_max = 1.0
	var fade := Gradient.new()
	fade.set_color(0, look[2])
	fade.set_color(1, Color(look[2].r, look[2].g, look[2].b, 0.0))
	trail.color_ramp = fade
	var puff := SphereMesh.new()
	puff.radius = 0.05 if kind == Commando.SHELL_EXPLOSIVE else 0.08
	puff.height = puff.radius * 2.0
	puff.radial_segments = 6
	puff.rings = 3
	var smoke_material := StandardMaterial3D.new()
	smoke_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_material.vertex_color_use_as_albedo = true
	smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = smoke_material
	trail.mesh = puff
	add_child(trail)


func _physics_process(delta: float) -> void:
	_time += delta
	if not _landed:
		var t := minf(_time / _duration, 1.0)
		var flat := Vector2(_to.x - _from.x, _to.z - _from.z).length()
		var arc := LAUNCHED_ARC if launched else ARC_PER_METER
		var next := _from.lerp(_to, t) + Vector3.UP * 4.0 * flat * arc * t * (1.0 - t)
		if launched:
			var query := PhysicsRayQueryParameters3D.create(global_position, next, MASK_IMPACT, _exclude)
			var hit := get_world_3d().direct_space_state.intersect_ray(query)
			if not hit.is_empty():
				# Contre un mur : il éclate un peu en avant de la paroi.
				global_position = hit["position"] + (hit["normal"] as Vector3) * 0.15
				_burst()
				return
		if launched:
			# L'obus file dans l'axe de sa trajectoire.
			if next.distance_squared_to(global_position) > 1e-6:
				look_at(next, Vector3.UP if absf((next - global_position).normalized().y) < 0.99 else Vector3.RIGHT)
		else:
			_ball.rotation.x += delta * 15.0
		global_position = next
		if launched and t >= 1.0:
			_burst()
			return
		if t >= 1.0:
			_landed = true
			_time = 0.0
			var along := Vector3(_to.x - _from.x, 0.0, _to.z - _from.z)
			_velocity = (along.normalized() * ROLL_SPEED if along.length() > 0.01 else Vector3.ZERO) + Vector3.UP * BOUNCE
			Sfx.play_at(&"clink", global_position, -8.0)
		return
	if _time >= _fuse:
		_burst()
		return
	_roll(delta)


## Au sol : rebonds qui s'amortissent, roulement freiné, entraîné par la
## pente, renvoyé par les murs ; elle tombe d'un rebord.
func _roll(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var flat := Vector3(_velocity.x, 0.0, _velocity.z)
	var step := flat * delta
	if step.length() > 1e-5:
		var lift := Vector3.UP * BALL_RADIUS
		var query := PhysicsRayQueryParameters3D.create(global_position + lift, global_position + lift + step + step.normalized() * BALL_RADIUS, MASK_IMPACT)
		var hit := space.intersect_ray(query)
		var normal: Vector3 = hit.get("normal", Vector3.UP)
		if not hit.is_empty() and normal.y < 0.6:
			# Contre un mur : renvoyée, amortie.
			var wall := Vector3(normal.x, 0.0, normal.z).normalized()
			flat = flat.bounce(wall) * WALL_KEEP
			_velocity = Vector3(flat.x, _velocity.y, flat.z)
			step = Vector3.ZERO
			if flat.length() > 0.5:
				Sfx.play_at(&"clink", global_position, -14.0)
		global_position += step
	_velocity.y -= GRAVITY * delta
	global_position.y += _velocity.y * delta
	var down := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.5, global_position + Vector3.DOWN * 3.0, MASK_IMPACT)
	var ground := space.intersect_ray(down)
	if not ground.is_empty() and global_position.y <= (ground["position"] as Vector3).y + BALL_RADIUS:
		global_position.y = (ground["position"] as Vector3).y + BALL_RADIUS
		if _velocity.y < -1.0:
			_velocity.y = -_velocity.y * BOUNCE_KEEP
			Sfx.play_at(&"clink", global_position, -12.0)
		else:
			_velocity.y = 0.0
		# Pente : la composante horizontale de la normale pointe vers le bas.
		var n: Vector3 = ground["normal"]
		var downhill := Vector3(n.x, 0.0, n.z)
		flat = Vector3(_velocity.x, 0.0, _velocity.z) + downhill * SLOPE_PULL * delta
		var speed := flat.length()
		if speed > 0.0:
			flat *= maxf(speed - ROLL_FRICTION * delta, 0.0) / speed
		if downhill.length() < 0.05 and flat.length() < 0.05:
			flat = Vector3.ZERO
		_velocity = Vector3(flat.x, _velocity.y, flat.z)
	# Elle roule : rotation autour de l'axe perpendiculaire au mouvement.
	var rolling := Vector3(_velocity.x, 0.0, _velocity.z)
	if rolling.length() > 0.01:
		_ball.rotate(rolling.cross(Vector3.DOWN).normalized(), rolling.length() * delta / BALL_RADIUS)


## Fin de la grenade : explosion, nuage ou éclair, selon son type.
func _burst() -> void:
	if gas:
		GasCloud.spawn(get_parent(), global_position)
	elif smoke:
		SmokeCloud.spawn(get_parent(), global_position)
	elif stun:
		StunBurst.detonate(get_parent(), global_position, _noise)
	else:
		Explosion.detonate(get_parent(), global_position, _radius, _damage, _noise)
	queue_free()

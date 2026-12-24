class_name HealGesture
extends CommandoAction
## Soins de `patient` (l'opérateur lui-même ou un blessé à portée) avec une
## trousse. Abandonnés si le blessé s'éloigne ou meurt, ou sur nouvel ordre.

## Effet du soin : croix vertes qui montent autour du blessé (nombre,
## durée de vie en s, couleur).
const SPARKS := 14
const SPARK_LIFE := 1.3
const SPARK_COLOR := Color(0.35, 1.0, 0.45)

var patient: Commando
var left: float = 0.0
static var _cross: Texture2D


func _init(owner: Commando, wounded: Commando) -> void:
	super(owner)
	gesture = true
	patient = wounded


func as_call() -> Callable:
	return unit.use_medkit


func start() -> void:
	left = unit.stats.heal_time
	Sfx.play_at(&"bandage", unit.global_position + Vector3.UP, -6.0)


func hands_free() -> bool:
	return true


func update(delta: float) -> Vector3:
	if not is_instance_valid(patient) or patient.is_dead or patient.global_position.distance_to(unit.global_position) > unit.stats.heal_range + 0.5:
		finish()
		return Vector3.ZERO
	if patient != unit:
		unit._face(patient.global_position - unit.global_position, delta)
	left -= delta
	if left > 0.0:
		return Vector3.ZERO
	finish()
	unit.medkits -= 1
	patient.health.heal(unit.stats.heal_amount)
	sparkle(patient)
	EventBus.unit_ammo_changed.emit(unit)
	return Vector3.ZERO


## Croix vertes lumineuses qui montent autour de `patient`, une fois.
static func sparkle(patient: Node3D) -> void:
	var burst := CPUParticles3D.new()
	burst.name = "HealSparkle"
	burst.one_shot = true
	burst.amount = SPARKS
	burst.lifetime = SPARK_LIFE
	burst.explosiveness = 0.7
	burst.local_coords = false
	burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	burst.emission_sphere_radius = 0.45
	burst.direction = Vector3.UP
	burst.spread = 15.0
	burst.gravity = Vector3.ZERO
	burst.initial_velocity_min = 0.5
	burst.initial_velocity_max = 0.9
	burst.scale_amount_min = 0.7
	burst.scale_amount_max = 1.1
	var fade := Gradient.new()
	fade.set_color(0, SPARK_COLOR)
	fade.set_color(1, Color(SPARK_COLOR.r, SPARK_COLOR.g, SPARK_COLOR.b, 0.0))
	burst.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(0.14, 0.14)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _cross_texture()
	material.no_depth_test = true
	quad.material = material
	burst.mesh = quad
	patient.add_child(burst)
	burst.position = Vector3.UP * 1.0
	burst.emitting = true
	burst.finished.connect(burst.queue_free)


## Croix blanche sur fond transparent (teintée par la couleur des
## particules).
static func _cross_texture() -> Texture2D:
	if _cross:
		return _cross
	var size := 32
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var arm := (absi(x - 16) < 4 and absi(y - 16) < 13) or (absi(y - 16) < 4 and absi(x - 16) < 13)
			image.set_pixel(x, y, Color(1, 1, 1, 1) if arm else Color(1, 1, 1, 0))
	_cross = ImageTexture.create_from_image(image)
	return _cross

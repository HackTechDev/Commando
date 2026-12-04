class_name VehicleTrail
extends RefCounted
## Sur sol meuble (`VehicleTracks.soft_ground`), un véhicule à roues qui
## roule (Viper, MRAP) soulève un nuage de poussière (ou de neige) derrière
## ses roues arrière et laisse des ornières (`VehicleTracks`) : une ligne par
## rangée de roues de chaque côté.

## Viper : roues avant, roues arrière jumelées (voie plus large). Ligne de
## roues (repère du véhicule) : x, z de la roue qui marque, largeur de la
## bande (m).
const VIPER_LINES: Array[Vector3] = [
	Vector3(4.75, -8.3, 1.4), Vector3(-4.75, -8.3, 1.4),
	Vector3(ViperModel.REAR_TRACK, 9.7, 1.9), Vector3(-ViperModel.REAR_TRACK, 9.7, 1.9),
]
## Viper : nuages derrière les roues arrière (centre, demi-étendue de la
## zone d'émission, taille des bouffées).
const VIPER_DUST: Array[Vector3] = [Vector3(ViperModel.REAR_TRACK, 0.6, 11.0), Vector3(-ViperModel.REAR_TRACK, 0.6, 11.0)]
const VIPER_DUST_BOX := Vector3(1.0, 0.3, 0.8)
## MRAP : les trois essieux roulent dans la même trace ; poussière derrière
## les roues arrière.
const MRAP_LINES: Array[Vector3] = [
	Vector3(1.08, 2.59, 0.5), Vector3(-1.08, 2.59, 0.5),
]
const MRAP_DUST: Array[Vector3] = [Vector3(1.08, 0.4, 3.1), Vector3(-1.08, 0.4, 3.1)]
const MRAP_DUST_BOX := Vector3(0.35, 0.2, 0.35)
## Hauteur du sol (m) au-dessus de laquelle on ne marque plus (dalle, toit).
const GROUND_HEIGHT := 0.5
const DUST_SAND := Color(0.72, 0.63, 0.47, 0.45)
const DUST_SNOW := Color(0.92, 0.94, 0.97, 0.5)

var vehicle: Node3D
## Ornières laissées par l'un de nos véhicules (les gardes les remarquent).
var friendly: bool
var lines: Array[Vector3]
var dust_spots: Array[Vector3]
var dust_box: Vector3
## Taille des bouffées (1 : Viper).
var dust_size: float
var _soft: int = -1
var _last: Array[Vector3] = []
var _dust: Array[CPUParticles3D] = []


## Viper par défaut ; `MRAP_LINES`, `MRAP_DUST`… pour le MRAP.
func _init(carrier: Node3D, ours: bool, wheel_lines: Array[Vector3] = VIPER_LINES, dust: Array[Vector3] = VIPER_DUST, box: Vector3 = VIPER_DUST_BOX, puff: float = 1.0) -> void:
	vehicle = carrier
	friendly = ours
	lines = wheel_lines
	dust_spots = dust
	dust_box = box
	dust_size = puff


## Traces du MRAP.
static func for_mrap(carrier: Node3D, ours: bool) -> VehicleTrail:
	return VehicleTrail.new(carrier, ours, MRAP_LINES, MRAP_DUST, MRAP_DUST_BOX, 0.55)


## `moving` : il a roulé à cette image.
func update(moving: bool) -> void:
	if _soft < 0:
		if vehicle.get_tree().current_scene == null:
			return
		_soft = 1 if VehicleTracks.soft_ground(vehicle) else 0
		if _soft == 1:
			_build_dust()
	if _soft == 0:
		return
	var low := vehicle.global_position.y < GROUND_HEIGHT
	for dust in _dust:
		dust.emitting = moving and low
	if not moving or not low:
		_last.clear()
		return
	var tracks := VehicleTracks.of(vehicle.get_tree(), true)
	if tracks == null:
		return
	for i in lines.size():
		var line := lines[i]
		var here := vehicle.to_global(Vector3(line.x, 0.0, line.y))
		here.y = 0.0
		if _last.size() <= i:
			_last.append(here)
			continue
		var step := here - _last[i]
		if step.length() < VehicleTracks.STEP:
			continue
		tracks.add_mark(_last[i] + step * 0.5, atan2(-step.x, -step.z), line.z, friendly)
		_last[i] = here


## Épave, arrêt : plus de poussière.
func stop() -> void:
	for dust in _dust:
		dust.emitting = false
	_last.clear()


func _build_dust() -> void:
	var snow := not vehicle.get_tree().get_nodes_in_group(SnowTracks.GROUP).is_empty()
	for spot in dust_spots:
		var dust := CPUParticles3D.new()
		dust.name = "Dust"
		dust.emitting = false
		dust.amount = 36
		dust.lifetime = 2.2
		dust.position = spot
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		dust.emission_box_extents = dust_box
		dust.direction = Vector3(0.0, 1.0, 1.0)
		dust.spread = 35.0
		dust.initial_velocity_min = 0.8
		dust.initial_velocity_max = 2.0
		dust.gravity = Vector3(0.0, 0.25, 0.0)
		dust.damping_min = 0.6
		dust.damping_max = 1.2
		dust.scale_amount_min = 1.5 * dust_size
		dust.scale_amount_max = 3.5 * dust_size
		var puff := SphereMesh.new()
		puff.radius = 0.5
		puff.height = 1.0
		puff.radial_segments = 8
		puff.rings = 4
		var look := StandardMaterial3D.new()
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.vertex_color_use_as_albedo = true
		puff.material = look
		dust.mesh = puff
		var fade := Gradient.new()
		var tint := DUST_SNOW if snow else DUST_SAND
		fade.set_color(0, tint)
		fade.set_color(1, Color(tint.r, tint.g, tint.b, 0.0))
		dust.color_ramp = fade
		dust.local_coords = false
		vehicle.add_child(dust)
		_dust.append(dust)

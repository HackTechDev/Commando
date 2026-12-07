@tool
class_name BoatPatrol
extends Node3D
## Patrouille en canot : un semi-rigide et ses deux hommes suivent le tracé
## `patrol_path` sur l'eau, en boucle (tracé fermé) ou en va-et-vient. Son
## phare éclaire devant lui. Un opérateur exposé (`Searchlight.exposed`)
## dans son cône de vue, ou tout près du bord, pendant `DETECT_TIME` s est
## repéré : l'alerte est donnée aux gardes des environs
## (`Searchlight.raise_alarm`) et le canot vient tourner autour de lui.
##
## Un nageur en plongée lui échappe, même sous la coque. Le canot ne tire
## pas et ne se prend pas pour cible : c'est un guetteur, pas un `Enemy`.

const GROUP := &"boat_patrols"
const DETECT_TIME := 1.0
## Temps (s) passé sur place après avoir repéré quelqu'un.
const HOLD_TIME := 8.0
const SPOTTED := "Repéré par la patrouille en canot"
## Vitesse de virage (rad/s).
const TURN_RATE := 1.4

@export var patrol_path: Path3D
## Vitesse (m/s).
@export var speed: float = 3.0
## Portée (m) et demi-angle (degrés) du cône de vue, devant le canot.
@export var sight: float = 16.0
@export_range(5.0, 90.0) var half_angle: float = 35.0
## Rayon (m) où l'équipage voit tout autour, phare ou non.
@export var near: float = 4.5

var _offset: float = 0.0
var _direction: float = 1.0
var _seen: Dictionary = {}
var _hold_left: float = 0.0
var _time: float = 0.0
var _model: Node3D
var _lamp: SpotLight3D
var _wake: MeshInstance3D


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP)
	add_to_group(QuickSave.GROUP)


func _ready() -> void:
	_build()


## Vrai si l'équipage voit `point` : tout près, ou dans le cône du phare.
func watches(point: Vector3) -> bool:
	var to := Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	var distance := to.length()
	if distance <= near:
		return true
	if distance > sight:
		return false
	return (-global_basis.z).angle_to(to) <= deg_to_rad(half_angle)


## Vrai pendant qu'il tient quelqu'un sous son phare.
func is_holding() -> bool:
	return _hold_left > 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	_lamp.visible = LevelRoot.is_night(self)
	if _hold_left > 0.0:
		_hold_left -= delta
	else:
		_follow_path(delta)
	# Roulis et tangage légers.
	_model.rotation = Vector3(0.03 * sin(_time * 1.7), 0.0, 0.04 * sin(_time * 1.1))
	_wake.visible = _hold_left <= 0.0
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null:
			continue
		var held: float = _seen.get(unit, 0.0)
		if Searchlight.exposed(unit) and watches(unit.global_position):
			held += delta
			if held >= DETECT_TIME:
				held = 0.0
				_spot_unit(unit)
		else:
			held = maxf(held - delta, 0.0)
		_seen[unit] = held


func _spot_unit(unit: Commando) -> void:
	_hold_left = HOLD_TIME
	unit.flash_message(SPOTTED)
	Searchlight.raise_alarm(get_tree(), unit.global_position)
	var to := unit.global_position - global_position
	if Vector2(to.x, to.z).length() > 0.5:
		rotation.y = atan2(-to.x, -to.z)


func _follow_path(delta: float) -> void:
	if patrol_path == null or patrol_path.curve == null:
		return
	var curve := patrol_path.curve
	var length := curve.get_baked_length()
	if length < 0.5:
		return
	var closed := curve.point_count > 2 and curve.get_point_position(0).distance_to(curve.get_point_position(curve.point_count - 1)) < 0.5
	_offset += speed * delta * _direction
	if closed:
		_offset = fposmod(_offset, length)
	elif _offset >= length or _offset <= 0.0:
		_offset = clampf(_offset, 0.0, length)
		_direction = -_direction
	var at := patrol_path.global_transform * curve.sample_baked(_offset)
	var ahead_offset := _offset + 1.5 * _direction
	ahead_offset = fposmod(ahead_offset, length) if closed else clampf(ahead_offset, 0.0, length)
	var ahead := patrol_path.global_transform * curve.sample_baked(ahead_offset)
	global_position = Vector3(at.x, global_position.y, at.z)
	var heading := Vector2(ahead.x - at.x, ahead.z - at.z)
	if heading.length() > 0.05:
		rotation.y = rotate_toward(rotation.y, atan2(-heading.x, -heading.y), TURN_RATE * delta)


## Semi-rigide : boudins, étrave relevée, plancher, console, moteur
## hors-bord, deux hommes, phare à l'avant. L'avant vers -Z.
func _build() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)
	var rubber := _mat(Color(0.12, 0.13, 0.14), 0.85)
	var floor_mat := _mat(Color(0.3, 0.32, 0.33), 0.9)
	var steel := _mat(Color(0.22, 0.23, 0.24), 0.5)
	# Boudins latéraux et étrave en pointe relevée.
	for side: float in [-1.0, 1.0]:
		_tube(Vector3(side * 0.85, 0.32, 2.0), Vector3(side * 0.85, 0.34, -1.3), 0.3, rubber).name = "Tube"
		_tube(Vector3(side * 0.85, 0.34, -1.3), Vector3(0.0, 0.62, -2.9), 0.28, rubber)
		_tube(Vector3(side * 0.85, 0.32, 2.0), Vector3(side * 0.85, 0.3, 2.45), 0.3, rubber)
	_box(Vector3(1.4, 0.1, 4.2), Vector3(0, 0.12, -0.1), floor_mat).name = "Floor"
	_box(Vector3(1.5, 0.5, 0.12), Vector3(0, 0.33, 2.05), floor_mat).name = "Transom"
	# Console de pilotage, pare-brise, volant, arceau.
	_box(Vector3(0.7, 0.75, 0.5), Vector3(0, 0.55, 0.3), steel).name = "Console"
	_box(Vector3(0.66, 0.3, 0.03), Vector3(0, 1.05, 0.1), _mat(Color(0.1, 0.14, 0.17), 0.1)).rotation.x = -0.35
	for side: float in [-0.6, 0.6]:
		_tube(Vector3(side, 0.4, 1.7), Vector3(side, 1.75, 1.5), 0.03, steel)
	_tube(Vector3(-0.6, 1.75, 1.5), Vector3(0.6, 1.75, 1.5), 0.03, steel).name = "Arch"
	# Moteur hors-bord.
	_box(Vector3(0.42, 0.55, 0.6), Vector3(0, 0.85, 2.4), _mat(Color(0.07, 0.07, 0.08), 0.4)).name = "Outboard"
	_box(Vector3(0.14, 0.7, 0.2), Vector3(0, 0.3, 2.45), steel)
	# Sillage.
	_wake = _box(Vector3(1.3, 0.01, 3.2), Vector3(0, Water.SURFACE + 0.03, 4.2), _foam())
	_wake.name = "Wake"
	# Équipage : le barreur à la console, le guetteur à l'avant.
	for seat: Vector3 in [Vector3(0, 0.17, 0.85), Vector3(0, 0.17, -1.1)]:
		var man := SoldierModel.new()
		man.name = "Crew"
		man.position = seat
		man.rotation.y = 0.0
		_model.add_child(man)
		if seat.z < 0.0:
			man.posture = SoldierModel.Posture.CROUCHED
	# Phare.
	_tube(Vector3(0, 1.75, 1.5), Vector3(0, 1.95, 1.5), 0.02, steel)
	_tube(Vector3(0, 1.98, 1.58), Vector3(0, 1.98, 1.38), 0.1, steel).name = "Lamp"
	_lamp = SpotLight3D.new()
	_lamp.name = "Headlight"
	_lamp.position = Vector3(0, 1.98, 1.3)
	_lamp.rotation.x = -0.12
	_lamp.light_color = Color(1.0, 0.96, 0.85)
	_lamp.light_energy = 5.0
	_lamp.spot_range = sight + 2.0
	_lamp.spot_angle = half_angle
	_lamp.spot_attenuation = 0.5
	_model.add_child(_lamp)


func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _foam() -> StandardMaterial3D:
	var material := _mat(Color(0.85, 0.9, 0.95, 0.3), 1.0)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.render_priority = 1
	return material


func _box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	_model.add_child(instance)
	return instance


## Boudin ou tube de `from` à `to`.
func _tube(from: Vector3, to: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = from.distance_to(to) + radius * 2.0
	mesh.radial_segments = 12
	instance.mesh = mesh
	instance.material_override = material
	instance.transform = Transform3D(PatrolBoatModel._basis_along(to - from, Vector3.UP), (from + to) * 0.5)
	_model.add_child(instance)
	return instance


## Sauvegarde rapide (`QuickSave`).
func save_state() -> Dictionary:
	return {"offset": _offset, "direction": _direction}


func load_state(data: Dictionary) -> void:
	_offset = data.get("offset", _offset)
	_direction = data.get("direction", _direction)

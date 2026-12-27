@tool
class_name SecurityCamera
extends Node3D
## Caméra de surveillance sur potence : elle balaie (`sweep` degrés de part
## et d'autre de son -Z, en `period` s) un cône de `fov` degrés et `reach` m,
## dessiné en rouge translucide. Un opérateur à découvert dans le cône
## `DETECT_TIME` s donne l'alerte aux gardes alentour
## (`Searchlight.raise_alarm`) ; elle se tait ensuite `COOLDOWN` s.
##
## Éteinte sans courant (`powered`, coupure de la plateforme) ou coupée
## depuis le poste de garde (`cut`, salle de commandement ou transmissions
## de la plateforme pétrolière). Une explosion proche la détruit.
##
## Repère : pied de la potence, au sol ; la caméra regarde vers -Z.

const GROUP := &"security_cameras"
const MASK_SIGHT := 0b10
const DETECT_TIME := 1.2
const COOLDOWN := 10.0
const TILT := 0.45
const SPOTTED := "Repéré par une caméra !"

@export var height: float = 3.2
@export_range(10.0, 90.0, 1.0) var fov: float = 50.0
@export var reach: float = 18.0
@export_range(0.0, 170.0, 1.0) var sweep: float = 60.0
@export var period: float = 12.0

var powered: bool = true
var cut: bool = false
var is_destroyed: bool = false
var _head: Node3D
var _cone: MeshInstance3D
var _lamp: MeshInstance3D
var _time: float = 0.0
var _seen: Dictionary = {}
var _cooldown: float = 0.0


func _ready() -> void:
	_build()
	if not Engine.is_editor_hint():
		add_to_group(GROUP)
		add_to_group(Explosion.VEHICLES_GROUP)
		add_to_group(QuickSave.GROUP)


func is_watching() -> bool:
	return powered and not cut and not is_destroyed


func lens() -> Vector3:
	return _head.global_position


## Vrai si `unit` est dans le cône, à découvert et en vue.
func sees(unit: Commando) -> bool:
	if unit == null or unit.is_dead or unit.is_evacuated or unit.airborne_in or unit.riding:
		return false
	if unit.is_underwater() and not unit.leaves_bubbles():
		return false
	var chest := unit.global_position + Vector3.UP * 1.0
	var to := chest - lens()
	if to.length() > reach:
		return false
	var forward := -_head.global_basis.z
	if forward.angle_to(to) > deg_to_rad(fov * 0.5):
		return false
	var query := PhysicsRayQueryParameters3D.create(lens(), chest, MASK_SIGHT)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func blast(at: Vector3, radius: float) -> void:
	if not is_destroyed and at.distance_to(lens()) < radius + 1.5:
		is_destroyed = true
		_refresh()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_refresh()
	if not is_watching():
		_seen.clear()
		return
	_time += delta
	var swing := sin(_time * TAU / maxf(period, 0.1)) * deg_to_rad(sweep)
	_head.rotation = Vector3(-TILT, swing, 0.0)
	if _cooldown > 0.0:
		_cooldown -= delta
		return
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null:
			continue
		var held: float = _seen.get(unit, 0.0)
		if sees(unit):
			held += delta
			if held >= DETECT_TIME:
				_seen.clear()
				_cooldown = COOLDOWN
				unit.flash_message(SPOTTED)
				Searchlight.raise_alarm(get_tree(), unit.global_position)
				return
		else:
			held = maxf(held - delta, 0.0)
		_seen[unit] = held


func _refresh() -> void:
	var on := is_watching()
	_cone.visible = on
	(_lamp.material_override as StandardMaterial3D).emission_enabled = on


func save_state() -> Dictionary:
	return {"cut": cut, "destroyed": is_destroyed, "time": _time}


func load_state(data: Dictionary) -> void:
	cut = data.get("cut", false)
	is_destroyed = data.get("destroyed", false)
	_time = data.get("time", 0.0)
	_seen.clear()
	_refresh()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	var grey := _material(Color(0.75, 0.76, 0.75), 0.5, 0.4)
	var dark := _material(Color(0.12, 0.12, 0.13), 0.6, 0.3)
	_box(self, Vector3(0.12, height, 0.12), Vector3(0, height * 0.5, 0), grey)
	_box(self, Vector3(0.1, 0.1, 0.5), Vector3(0, height, -0.25), grey)
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0, height - 0.15, -0.5)
	_head.rotation.x = -TILT
	add_child(_head)
	_box(_head, Vector3(0.22, 0.2, 0.45), Vector3(0, 0, 0.05), grey)
	_box(_head, Vector3(0.28, 0.04, 0.55), Vector3(0, 0.12, 0.05), dark)
	var lamp_material := _material(Color(0.9, 0.1, 0.05), 0.4, 0.0)
	lamp_material.emission = Color(1.0, 0.1, 0.05)
	lamp_material.emission_energy_multiplier = 2.0
	lamp_material.emission_enabled = true
	_lamp = MeshInstance3D.new()
	var dot := SphereMesh.new()
	dot.radius = 0.03
	dot.height = 0.06
	_lamp.mesh = dot
	_lamp.material_override = lamp_material
	_lamp.position = Vector3(0.07, 0.06, -0.18)
	_head.add_child(_lamp)
	# Cône de vue translucide.
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = reach * tan(deg_to_rad(fov * 0.5))
	cone.height = reach
	cone.radial_segments = 24
	cone.cap_bottom = false
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.15, 0.1, 0.03)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cone = MeshInstance3D.new()
	_cone.mesh = cone
	_cone.material_override = glow
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -reach * 0.5))
	_head.add_child(_cone)


func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = cube
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)

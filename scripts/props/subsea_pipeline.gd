@tool
class_name SubseaPipeline
extends Node3D
## Conduite sous-marine qui relie deux ouvrages (`points`, tracé en
## coordonnées globales, à la surface) : on la devine sous l'eau (bande
## sombre à la surface), jalonnée d'anodes qui luisent faiblement, plus fort
## la nuit : un nageur la suit pour s'orienter.
##
## À mi-chemin (`junction`, sommet du tracé), un collecteur repéré par une
## bouée jaune. Un nageur qui reste `PLANT_TIME` s à moins de `PLANT_RANGE`
## m y pose une charge ; elle saute `FUSE` s plus tard : la conduite est
## crevée (bouillonnement et nappe sombre à la surface, bruit sourd) et
## l'objectif `objective_id` est rempli.

const PLANT_RANGE := 2.6
const PLANT_TIME := 4.0
const FUSE := 20.0
const NOISE_RADIUS := 45.0
const CHECK_INTERVAL := 0.25
const STRIP_WIDTH := 1.1
const ANODE_STEP := 10.0

@export var points: PackedVector3Array = PackedVector3Array()
## Sommet du tracé où se trouve le collecteur.
@export var junction: int = 1
@export var objective_id: StringName = &""

var planted: bool = false
var ruptured: bool = false
var fuse_left: float = -1.0
var _held: float = 0.0
var _check_left: float = 0.0
var _anode_glow: StandardMaterial3D
var _charge: Node3D
var _slick: Node3D


func _ready() -> void:
	for child in get_children():
		child.queue_free()
	if points.size() < 2:
		return
	var strip := _surface_material(Color(0.05, 0.07, 0.08, 0.35))
	_anode_glow = _surface_material(Color(0.4, 1.0, 0.7, 0.5))
	for i in points.size() - 1:
		var a := to_local(points[i])
		var b := to_local(points[i + 1])
		var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
		var length := flat.length()
		var band := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(STRIP_WIDTH, 0.01, length)
		band.mesh = mesh
		band.material_override = strip
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		band.transform = Transform3D(Basis(Vector3.UP, atan2(flat.x, flat.z)), Vector3((a.x + b.x) * 0.5, 0.02, (a.z + b.z) * 0.5))
		add_child(band)
		var count := int(length / ANODE_STEP)
		for k in count + 1:
			var at := a.lerp(b, float(k) / maxf(count, 1))
			var anode := MeshInstance3D.new()
			anode.mesh = _disc(0.35)
			anode.material_override = _anode_glow
			anode.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			anode.position = Vector3(at.x, 0.03, at.z)
			add_child(anode)
	_build_buoy()
	if not Engine.is_editor_hint():
		add_to_group(QuickSave.GROUP)
		_update_glow.call_deferred()


func junction_point() -> Vector3:
	return points[clampi(junction, 0, points.size() - 1)]


## Bouée de repérage du collecteur, charge (cachée tant qu'elle n'est pas
## posée), nappe (cachée tant que la conduite tient).
func _build_buoy() -> void:
	var at := to_local(junction_point())
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color(0.95, 0.75, 0.1)
	var buoy := MeshInstance3D.new()
	var body := CylinderMesh.new()
	body.top_radius = 0.25
	body.bottom_radius = 0.55
	body.height = 1.2
	buoy.mesh = body
	buoy.material_override = yellow
	buoy.position = at + Vector3(1.2, 0.4, 0.0)
	add_child(buoy)
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color(1.0, 0.8, 0.2)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.8, 0.2)
	var top := MeshInstance3D.new()
	var bulb := SphereMesh.new()
	bulb.radius = 0.12
	bulb.height = 0.24
	top.mesh = bulb
	top.material_override = lamp
	top.position = at + Vector3(1.2, 1.1, 0.0)
	add_child(top)
	_charge = Node3D.new()
	_charge.name = "Charge"
	_charge.visible = false
	add_child(_charge)
	var red := _surface_material(Color(1.0, 0.15, 0.1, 0.8))
	var blink := MeshInstance3D.new()
	blink.mesh = _disc(0.25)
	blink.material_override = red
	blink.position = at + Vector3(0, 0.05, 0)
	_charge.add_child(blink)
	_slick = Node3D.new()
	_slick.name = "Slick"
	_slick.visible = false
	add_child(_slick)
	var oil := MeshInstance3D.new()
	oil.mesh = _disc(9.0)
	oil.material_override = _surface_material(Color(0.03, 0.03, 0.03, 0.55))
	oil.scale = Vector3(1.6, 1.0, 1.0)
	oil.position = at + Vector3(0, 0.04, 0)
	_slick.add_child(oil)
	var foam := MeshInstance3D.new()
	foam.mesh = _disc(2.2)
	foam.material_override = _surface_material(Color(0.9, 0.95, 0.95, 0.45))
	foam.position = at + Vector3(0, 0.05, 0)
	_slick.add_child(foam)


## Anodes plus visibles la nuit.
func _update_glow() -> void:
	var night := LevelRoot.darkness_of(self)
	_anode_glow.albedo_color.a = lerpf(0.25, 0.7, night)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or ruptured or points.size() < 2:
		return
	if planted:
		fuse_left -= delta
		if fuse_left <= 0.0:
			rupture()
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	_update_glow()
	var site := junction_point()
	var diver: Commando = null
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and unit.is_swimming() and Vector2(unit.global_position.x - site.x, unit.global_position.z - site.z).length() <= PLANT_RANGE:
			diver = unit
			break
	if diver == null:
		_held = 0.0
		return
	_held += CHECK_INTERVAL
	if _held < PLANT_TIME:
		return
	planted = true
	fuse_left = FUSE
	_charge.visible = true
	EventBus.radio_message.emit("%s : « Charge posée sur le collecteur de la conduite. Mise à feu dans %d secondes. »" % [diver.display_name, int(FUSE)])


## La charge saute : conduite crevée.
func rupture() -> void:
	if ruptured:
		return
	ruptured = true
	planted = false
	_charge.visible = false
	_slick.visible = true
	var site := junction_point()
	EventBus.noise_emitted.emit(site, NOISE_RADIUS, &"explosion")
	EventBus.radio_message.emit("La conduite sous-marine est crevée : le pétrole remonte à la surface.")
	if objective_id != &"":
		EventBus.objective_completed.emit(objective_id)


func save_state() -> Dictionary:
	return {"planted": planted, "ruptured": ruptured, "fuse": fuse_left}


func load_state(data: Dictionary) -> void:
	planted = data.get("planted", false)
	ruptured = data.get("ruptured", false)
	fuse_left = data.get("fuse", -1.0)
	_charge.visible = planted
	_slick.visible = ruptured


func _surface_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.render_priority = 1
	return material


func _disc(radius: float) -> CylinderMesh:
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.01
	disc.radial_segments = 20
	return disc

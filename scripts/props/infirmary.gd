class_name Infirmary
extends Node3D
## Armoire de l'infirmerie (bloc d'habitation) : un opérateur qui reste
## `TAKE_TIME` s sur son disque refait ses trousses de soins (dotation de
## départ) et emporte une trousse d'urgence.
##
## Un VIP blessé (`Vip.wounded`) ne suit personne tant qu'il n'est pas
## soigné : l'opérateur qui porte la trousse reste `TREAT_TIME` s à moins de
## `TREAT_RANGE` m de lui, et il peut suivre.
##
## Repère : devant l'armoire, au sol ; le disque est à l'origine.

const GROUP := &"infirmaries"
const TAKE_TIME := 1.5
const TREAT_TIME := 3.0
const TREAT_RANGE := 1.6
const DISC_RADIUS := 0.6

## Opérateur qui porte la trousse d'urgence, ou null.
var carrier: Commando
var _held: Dictionary = {}
var _taken_by: Commando


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(QuickSave.GROUP)
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = DISC_RADIUS
	mesh.bottom_radius = DISC_RADIUS
	mesh.height = 0.02
	disc.mesh = mesh
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(1.0, 0.85, 0.1, 0.45)
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material_override = look
	disc.position.y = 0.02
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)


func _physics_process(delta: float) -> void:
	if _taken_by and (not is_instance_valid(_taken_by) or _taken_by.global_position.distance_to(global_position) > DISC_RADIUS + 0.3):
		_taken_by = null
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		_watch_cabinet(unit, delta)
		if unit == carrier:
			_watch_treatment(unit, delta)
	if carrier and (not is_instance_valid(carrier) or carrier.is_dead or carrier.is_evacuated):
		carrier = null


func _watch_cabinet(unit: Commando, delta: float) -> void:
	var flat := unit.global_position - global_position
	var on := absf(flat.y) < 1.0 and Vector2(flat.x, flat.z).length() <= DISC_RADIUS
	var key := "cab%d" % unit.get_instance_id()
	if not on or unit == _taken_by:
		_held.erase(key)
		return
	var held: float = _held.get(key, 0.0) + delta
	_held[key] = held
	if held < TAKE_TIME:
		return
	_held.erase(key)
	_taken_by = unit
	unit.medkits = maxi(unit.medkits, unit.stats.medkits)
	EventBus.unit_ammo_changed.emit(unit)
	var someone_wounded := false
	for node in get_tree().get_nodes_in_group(&"vips"):
		var vip := node as Vip
		if vip and vip.wounded and not vip.is_dead:
			someone_wounded = true
	if someone_wounded:
		carrier = unit
		unit.flash_message("Trousse d'urgence prise")
		EventBus.radio_message.emit("%s : « J'ai une trousse d'urgence de l'infirmerie. »" % unit.display_name)
	else:
		unit.flash_message("Trousses refaites à l'infirmerie")


func _watch_treatment(unit: Commando, delta: float) -> void:
	for node in get_tree().get_nodes_in_group(&"vips"):
		var vip := node as Vip
		if vip == null or not vip.wounded or vip.is_dead:
			continue
		var key := "vip%d" % vip.get_instance_id()
		if unit.global_position.distance_to(vip.global_position) > TREAT_RANGE:
			_held.erase(key)
			continue
		var held: float = _held.get(key, 0.0) + delta
		_held[key] = held
		if held >= TREAT_TIME:
			_held.erase(key)
			vip.treat()
			carrier = null
			EventBus.radio_message.emit("%s : « %s est soigné, il peut nous suivre. »" % [unit.display_name, vip.display_name])
			return


func save_state() -> Dictionary:
	return {"carrier": String(carrier.name) if carrier else ""}


func load_state(data: Dictionary) -> void:
	carrier = null
	_held.clear()
	var name_: String = data.get("carrier", "")
	if name_ == "":
		return
	for node in get_tree().get_nodes_in_group(&"commandos"):
		if node.name == name_:
			carrier = node as Commando

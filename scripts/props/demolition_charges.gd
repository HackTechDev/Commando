class_name DemolitionCharges
extends Node3D
## Charges de démolition à poser contre des piliers (`sites`, coordonnées
## globales du pied du pilier à la surface de l'eau). Un opérateur à moins
## de `PLANT_RANGE` m d'un site (à la nage ou sur un ponton), qui y reste
## `PLANT_TIME` s, y pose une charge (fournie) : boîtier et voyant rouge.
##
## Toutes posées : l'objectif `objective_id` est rempli et un compte à
## rebours de `fuse` s s'affiche. À zéro, les charges sautent ; tous ceux
## encore dans `zone` (opérateurs, gardes, VIP, au-dessus de l'eau) sont
## tués.
##
## `fail_on_alarm` : la moindre alerte avant l'explosion fait échouer la
## mission (le sabotage est éventé).

const PLANT_RANGE := 3.6
const PLANT_TIME := 4.0
const CHECK_INTERVAL := 0.25
const BLAST_RADIUS := 9.0

@export var sites: PackedVector3Array = PackedVector3Array()
@export var fuse: float = 240.0
@export var objective_id: StringName = &"sabotage"
## Emprise (x, z globaux) détruite par l'explosion.
@export var zone := Rect2(64, -20, 40, 40)
@export var fail_on_alarm: bool = false

var planted: Array[int] = []
var fuse_left: float = -1.0
var detonated: bool = false
var _held: Dictionary = {}
var _told: Dictionary = {}
var _boxes: Dictionary = {}
var _check_left: float = 0.0
var _layer: CanvasLayer
var _label: Label


func _ready() -> void:
	add_to_group(QuickSave.GROUP)
	EventBus.alarm_raised.connect(_on_alarm)
	for i in sites.size():
		_build_marker(i)


func is_armed() -> bool:
	return fuse_left >= 0.0 and not detonated


func _physics_process(delta: float) -> void:
	if detonated:
		return
	if fuse_left >= 0.0:
		fuse_left = maxf(fuse_left - delta, 0.0)
		_update_label()
		if fuse_left <= 0.0:
			detonate()
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	for i in sites.size():
		if planted.has(i):
			continue
		var site := sites[i]
		var worker: Commando = null
		for node in get_tree().get_nodes_in_group(&"commandos"):
			var unit := node as Commando
			if unit == null or unit.is_dead or unit.is_evacuated:
				continue
			var flat := Vector2(unit.global_position.x - site.x, unit.global_position.z - site.z)
			if flat.length() <= PLANT_RANGE and absf(unit.global_position.y - site.y) < 1.5:
				worker = unit
				break
		if worker == null:
			_held.erase(i)
			continue
		if not _told.has(i):
			_told[i] = true
			worker.flash_message("Pose de la charge…")
		var held: float = _held.get(i, 0.0) + CHECK_INTERVAL
		_held[i] = held
		if held >= PLANT_TIME:
			_plant(i, worker)


func _plant(index: int, unit: Commando) -> void:
	planted.append(index)
	_held.erase(index)
	_refresh_marker(index)
	Sfx.play_at(&"clink", sites[index] + Vector3.UP, -6.0)
	var left := sites.size() - planted.size()
	if left > 0:
		EventBus.radio_message.emit("%s : « Charge posée. Encore %d. »" % [unit.display_name, left])
		return
	EventBus.radio_message.emit("%s : « Dernière charge posée. Minuterie lancée, on dégage ! »" % unit.display_name)
	if objective_id != &"":
		EventBus.objective_completed.emit(objective_id)
	_start_fuse(fuse)


func _start_fuse(seconds: float) -> void:
	fuse_left = seconds
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.layer = 5
		add_child(_layer)
		_label = Label.new()
		_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_label.offset_top = 92.0
		_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.add_theme_font_size_override(&"font_size", 26)
		_label.add_theme_constant_override(&"outline_size", 8)
		_label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
		_label.add_theme_color_override(&"font_color", Color(1.0, 0.45, 0.2))
		_layer.add_child(_label)
	_update_label()


func _update_label() -> void:
	if _label == null:
		return
	_label.visible = is_armed()
	var seconds := ceili(fuse_left)
	_label.text = "Explosion des charges dans %d:%02d" % [seconds / 60, seconds % 60]


## Les charges sautent : explosions aux piliers, morts dans la zone.
func detonate() -> void:
	if detonated:
		return
	detonated = true
	_update_label()
	for i in sites.size():
		Explosion.detonate(get_parent(), sites[i] + Vector3.UP * 1.0, BLAST_RADIUS, 300.0, 150.0)
		if _boxes.has(i):
			(_boxes[i] as Node3D).visible = false
	for group: StringName in [&"commandos", &"enemies", &"vips"]:
		for node in get_tree().get_nodes_in_group(group):
			var unit := node as Node3D
			if unit == null or not zone.has_point(Vector2(unit.global_position.x, unit.global_position.z)):
				continue
			if unit.global_position.y < -1.0:
				continue
			var operator := unit as Commando
			if operator and (operator.is_dead or operator.is_evacuated):
				continue
			var health := unit.get(&"health") as HealthComponent
			if health and health.health > 0.0:
				health.take_damage(health.health + 1.0)
	EventBus.radio_message.emit("PC : « Les piliers de l'annexe ont sauté. Beau travail. »")


func _on_alarm(_at: Vector3) -> void:
	if not fail_on_alarm or detonated:
		return
	fail_on_alarm = false
	EventBus.mission_ended.emit(false, "ÉCHEC — l'alerte est donnée : le sabotage est éventé")


func _build_marker(index: int) -> void:
	var box := Node3D.new()
	box.name = "Charge%d" % index
	add_child(box)
	box.global_position = sites[index] + Vector3.UP * 0.6
	var case := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.5, 0.35, 0.3)
	case.mesh = mesh
	var olive := StandardMaterial3D.new()
	olive.albedo_color = Color(0.3, 0.32, 0.2)
	case.material_override = olive
	box.add_child(case)
	var lamp := MeshInstance3D.new()
	var dot := SphereMesh.new()
	dot.radius = 0.05
	dot.height = 0.1
	lamp.mesh = dot
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(1.0, 0.1, 0.05)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.1, 0.05)
	red.emission_energy_multiplier = 3.0
	lamp.material_override = red
	lamp.position = Vector3(0.15, 0.22, 0)
	box.add_child(lamp)
	# Repère de pose (disque jaune à la surface), tant que la charge manque.
	var disc := MeshInstance3D.new()
	disc.name = "Spot"
	var ring := TorusMesh.new()
	ring.inner_radius = 2.6
	ring.outer_radius = 2.8
	disc.mesh = ring
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color(1.0, 0.85, 0.1, 0.6)
	yellow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	yellow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	yellow.render_priority = 1
	disc.material_override = yellow
	disc.scale = Vector3(1.0, 0.05, 1.0)
	disc.position = Vector3(0, -0.5, 0)
	box.add_child(disc)
	_boxes[index] = box
	_refresh_marker(index)


func _refresh_marker(index: int) -> void:
	var box := _boxes.get(index) as Node3D
	if box == null:
		return
	var done := planted.has(index)
	for child in box.get_children():
		(child as Node3D).visible = done if child.name != &"Spot" else not done


func save_state() -> Dictionary:
	return {"planted": planted.duplicate(), "fuse": fuse_left, "detonated": detonated, "fail": fail_on_alarm}


func load_state(data: Dictionary) -> void:
	planted.clear()
	for index: int in data.get("planted", []):
		planted.append(index)
	for i in sites.size():
		_refresh_marker(i)
	detonated = data.get("detonated", false)
	fail_on_alarm = data.get("fail", fail_on_alarm)
	var left: float = data.get("fuse", -1.0)
	if left >= 0.0 and not detonated:
		_start_fuse(left)
	else:
		fuse_left = left
		_update_label()

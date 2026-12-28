@tool
class_name FreightLift
extends Node3D
## Monte-charge de chantier le long du bord des ponts : un mât, une
## plate-forme grillagée qui s'arrête au ras de chaque pont (`levels`,
## hauteurs au-dessus du repère). Disque jaune sur chaque pont : l'appeler
## (`CALL_TIME` s dessus) ; disque sur la plate-forme : partir au niveau
## suivant (on monte jusqu'en haut, puis on redescend).
##
## Il emporte tout ce qui est sur la plate-forme : opérateurs, VIP, gardes,
## corps, caisses. Son moteur fait du bruit à chaque départ et à chaque
## arrivée (`NOISE_RADIUS` m) : les gardes alentour viennent voir.
##
## Repère : au bord des ponts, au niveau de la mer ; le vide vers -Z.

const GROUP := &"freight_lifts"
const LAYER_FLOOR := 0b11
const SIZE := 3.0
const GAP := -0.05
## Seuil qui avance sur le pont (m).
const SILL := 1.2
const CALL_TIME := 1.0
const DISC_REACH := 0.6
const SPEED := 1.6
const NOISE_RADIUS := 22.0
const CHECK_INTERVAL := 0.2
## Disque de la plate-forme (repère de la plate-forme) ; disques d'appel
## (repère du nœud, au niveau de chaque pont).
const CAR_DISC := Vector3(0.9, 0.0, 0.9)
const CALL_DISC := Vector3(1.6, 0.0, 0.9)

@export var levels: Array[float] = [10.0, 18.0, 26.0]
@export var start_level: int = 1

var car: AnimatableBody3D
var level_index: int = 1
var target_index: int = 1
var _going_up: bool = true
var _cargo: Dictionary = {}
var _disc_time: Dictionary = {}
var _check_left: float = 0.0


func _ready() -> void:
	level_index = clampi(start_level, 0, levels.size() - 1)
	target_index = level_index
	_build()
	if not Engine.is_editor_hint():
		add_to_group(GROUP)
		add_to_group(QuickSave.GROUP)


func is_moving() -> bool:
	return target_index != level_index


func car_disc() -> Vector3:
	return car.to_global(CAR_DISC)


func call_disc(index: int) -> Vector3:
	return to_global(CALL_DISC + Vector3.UP * levels[index])


## Envoie la plate-forme au niveau `index`. Renvoie faux si elle y est ou
## roule déjà.
func send_to(index: int) -> bool:
	if is_moving() or index == level_index or index < 0 or index >= levels.size():
		return false
	target_index = index
	_going_up = index > level_index
	_load_cargo()
	EventBus.noise_emitted.emit(car.global_position, NOISE_RADIUS, &"distraction")
	return true


## Niveau suivant depuis la plate-forme : en haut, on redescend.
func next_level() -> int:
	if _going_up and level_index + 1 < levels.size():
		return level_index + 1
	if level_index - 1 >= 0:
		return level_index - 1
	return level_index + 1


func _load_cargo() -> void:
	_cargo.clear()
	for group in [&"commandos", &"vips", Enemy.ALL_GROUP, &"climbables"]:
		for node in get_tree().get_nodes_in_group(group):
			var thing := node as Node3D
			if thing == null:
				continue
			var local := car.to_local(thing.global_position)
			if absf(local.x) < SIZE * 0.5 and absf(local.z) < SIZE * 0.5 and local.y > -0.5 and local.y < 1.5:
				if thing is Commando:
					(thing as Commando).stop()
				_cargo[thing] = thing.global_position.y - car.global_position.y
				if thing is CharacterBody3D:
					thing.process_mode = Node.PROCESS_MODE_DISABLED


func _unload() -> void:
	for thing: Node3D in _cargo:
		if is_instance_valid(thing) and thing is CharacterBody3D:
			thing.process_mode = Node.PROCESS_MODE_INHERIT
	_cargo.clear()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if is_moving():
		var goal := global_position.y + levels[target_index]
		car.global_position.y = move_toward(car.global_position.y, goal, SPEED * delta)
		for thing: Node3D in _cargo:
			if is_instance_valid(thing):
				thing.global_position.y = car.global_position.y + (_cargo[thing] as float)
		if is_equal_approx(car.global_position.y, goal):
			level_index = target_index
			_unload()
			EventBus.noise_emitted.emit(car.global_position, NOISE_RADIUS, &"distraction")
			EventBus.navigation_obstacle_moved.emit()
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var present: Dictionary = {}
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		var wanted := -1
		if _on_disc(unit, car_disc()):
			wanted = next_level()
		else:
			for index in levels.size():
				if index != level_index and _on_disc(unit, call_disc(index)):
					wanted = index
		if wanted < 0:
			continue
		present[unit] = true
		var time: float = _disc_time.get(unit, 0.0) + CHECK_INTERVAL
		_disc_time[unit] = time
		if time >= CALL_TIME and time - CHECK_INTERVAL < CALL_TIME:
			send_to(wanted)
	for unit in _disc_time.keys():
		if not present.has(unit):
			_disc_time.erase(unit)


func _on_disc(unit: Node3D, disc: Vector3) -> bool:
	var offset := unit.global_position - disc
	return absf(offset.y) < 1.0 and Vector2(offset.x, offset.z).length() < DISC_REACH


func save_state() -> Dictionary:
	return {"level": target_index}


func load_state(data: Dictionary) -> void:
	_unload()
	level_index = data.get("level", level_index)
	target_index = level_index
	car.global_position.y = global_position.y + levels[level_index]
	EventBus.navigation_obstacle_moved.emit()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	var yellow := _material(Color(0.92, 0.7, 0.1), 0.6, 0.2)
	var grating := _material(Color(0.3, 0.31, 0.31), 0.8, 0.5)
	var steel := _material(Color(0.46, 0.47, 0.47), 0.5, 0.6)
	var post_color := _material(Color(1.0, 0.8, 0.1), 0.6, 0.0)
	post_color.emission_enabled = true
	post_color.emission = Color(1.0, 0.8, 0.1)
	post_color.emission_energy_multiplier = 0.4
	var top: float = levels.max() + 3.0
	var mast_z := -(SIZE + GAP + 0.4)
	# Mât en treillis, du pied (sous le premier pont) au-dessus du dernier,
	# ancré au bord de chaque pont par deux entretoises qui longent la
	# plate-forme.
	var foot: float = levels.min() - 1.5
	for x: float in [-0.4, 0.4]:
		for z: float in [mast_z - 0.4, mast_z + 0.4]:
			_beam(self, Vector3(x, foot, z), Vector3(x, top, z), 0.12, yellow)
	_beam(self, Vector3(0, foot, mast_z - 0.5), Vector3(0, foot, mast_z + 0.5), 0.5, steel)
	for level in levels:
		var tie := level - 0.45
		for side: float in [-1.0, 1.0]:
			var outer := side * (SIZE * 0.5 + 0.25)
			_beam(self, Vector3(side * 0.4, tie, mast_z), Vector3(outer, tie, mast_z), 0.1, steel)
			_beam(self, Vector3(outer, tie, mast_z), Vector3(outer, tie, 0.8), 0.1, steel)
	var y := foot
	while y < top:
		_beam(self, Vector3(-0.4, y, mast_z - 0.4), Vector3(0.4, y + 1.0, mast_z + 0.4), 0.05, yellow)
		y += 1.0
	# Disques d'appel sur chaque pont.
	var disc := CylinderMesh.new()
	disc.top_radius = 0.35
	disc.bottom_radius = 0.35
	disc.height = 0.02
	for level in levels:
		_mesh(self, disc, Transform3D(Basis(), CALL_DISC + Vector3.UP * (level + 0.02)), post_color)
	# Plate-forme : plancher, garde-corps sur trois côtés, toit.
	car = AnimatableBody3D.new()
	car.name = "Car"
	car.collision_layer = LAYER_FLOOR
	car.collision_mask = 0
	car.sync_to_physics = false
	car.position = Vector3(0, levels[level_index], -(SIZE * 0.5 + GAP))
	add_child(car)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(SIZE, 0.2, SIZE)
	shape.shape = box
	shape.position = Vector3(0, -0.1, 0)
	car.add_child(shape)
	# Seuil : une tôle qui avance sur le pont, pour que la navigation relie
	# la plate-forme au pont où elle s'arrête.
	var sill := CollisionShape3D.new()
	var sill_box := BoxShape3D.new()
	sill_box.size = Vector3(SIZE, 0.04, SILL)
	sill.shape = sill_box
	sill.position = Vector3(0, 0.0, SIZE * 0.5 + SILL * 0.5)
	car.add_child(sill)
	_box(car, Vector3(SIZE, 0.2, SIZE), Vector3(0, -0.1, 0), grating)
	_box(car, Vector3(SIZE, 0.03, SILL), Vector3(0, 0.0, SIZE * 0.5 + SILL * 0.5), yellow)
	var h := 1.1
	for side: float in [-1.0, 1.0]:
		_box(car, Vector3(0.06, h, SIZE), Vector3(side * SIZE * 0.5, h * 0.5, 0), steel)
		_box(car, Vector3(0.05, 0.05, SIZE), Vector3(side * SIZE * 0.5, h, 0), yellow)
	_box(car, Vector3(SIZE, h, 0.06), Vector3(0, h * 0.5, -SIZE * 0.5), steel)
	for cx: float in [-SIZE * 0.5, SIZE * 0.5]:
		for cz: float in [-SIZE * 0.5, SIZE * 0.5]:
			_box(car, Vector3(0.08, 2.4, 0.08), Vector3(cx, 1.2, cz), yellow)
	_box(car, Vector3(SIZE, 0.06, SIZE), Vector3(0, 2.4, 0), steel)
	_mesh(car, disc, Transform3D(Basis(), CAR_DISC + Vector3.UP * 0.02), post_color)


func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _mesh(parent: Node3D, mesh: Mesh, frame: Transform3D, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.transform = frame
	parent.add_child(instance)


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	_mesh(parent, cube, Transform3D(Basis(), at), material)


func _beam(parent: Node3D, a: Vector3, b: Vector3, width: float, material: Material) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var direction := (b - a) / length
	var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var cube := BoxMesh.new()
	cube.size = Vector3(width, width, length)
	_mesh(parent, cube, Transform3D(Basis.looking_at(direction, up), (a + b) * 0.5), material)

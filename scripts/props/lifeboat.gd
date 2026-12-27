@tool
class_name Lifeboat
extends Node3D
## Canot de sauvetage pendu à ses bossoirs, au bord d'un pont : sa coque
## est au ras du pont, on y monte à pied. Un opérateur qui reste
## `HELM_TIME` s sur le disque jaune de la barre, toute l'équipe (et les
## VIP vivants) à bord, le fait descendre jusqu'à la mer : il s'éloigne
## ensuite vers le large (son -Z), passagers à bord.
## - `ends_mission` : il file au loin, `objective_id` est rempli et la
##   mission réussie (une sortie par la mer) ;
## - sinon (carte d'essai), il s'arrête à `OUT_DISTANCE` m, attend
##   `WAIT_TIME` s, revient et remonte au pont, où les passagers débarquent.
##
## Alerte à la côte (`coast_alert`) : à l'alarme, l'équipage du canot le
## prépare ; si aucun opérateur ne s'en approche à moins de `GUARD_REACH` m
## dans les `COAST_DELAY` s, il part vide donner l'alerte : les renforts
## `coast_reinforcements` sont lancés.
##
## Repère : sur le bord du pont, à sa hauteur ; la mer vers -Z.

const GROUP := &"lifeboats"
const LAYER_FLOOR := 0b11
const LENGTH := 6.8
const WIDTH := 2.3
const GAP := 0.1
const HELM := Vector3(-2.3, 0.0, 0.0)
const HELM_REACH := 0.6
const HELM_TIME := 2.0
const LOWER_SPEED := 1.8
const SAIL_SPEED := 6.0
const OUT_DISTANCE := 35.0
const AWAY_DISTANCE := 180.0
const WAIT_TIME := 15.0
const SEA_Y := 0.3
const COAST_DELAY := 40.0
const GUARD_REACH := 8.0
const CHECK_INTERVAL := 0.25

enum Phase { HANGING, LOWERING, SAILING, WAITING, RETURNING, RAISING, GONE }

@export var objective_id: StringName = &""
@export var ends_mission: bool = false
@export var coast_alert: bool = false
@export var coast_reinforcements: Reinforcements

var phase: Phase = Phase.HANGING
var boat: AnimatableBody3D
var coast_left: float = -1.0
var _passengers: Dictionary = {}
var _helm_time: float = 0.0
var _check_left: float = 0.0
var _wait_left: float = 0.0
var _empty_run: bool = false


func _ready() -> void:
	_build()
	if not Engine.is_editor_hint():
		add_to_group(GROUP)
		add_to_group(QuickSave.GROUP)
		EventBus.alarm_raised.connect(_on_alarm)


func helm_point() -> Vector3:
	return boat.to_global(HELM)


## Opérateurs et VIP vivants dans le canot.
func aboard() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for group in [&"commandos", &"vips"]:
		for node in get_tree().get_nodes_in_group(group):
			var unit := node as Node3D
			if unit == null or unit.get(&"is_dead") == true or unit.get(&"is_evacuated") == true:
				continue
			var local := boat.to_local(unit.global_position)
			if absf(local.x) < LENGTH * 0.5 and absf(local.z) < WIDTH * 0.5 and absf(local.y) < 1.0:
				out.append(unit)
	return out


## Raison pour laquelle on ne peut pas partir (vide : c'est possible).
func launch_problem() -> String:
	if phase != Phase.HANGING:
		return "le canot n'est pas aux bossoirs"
	var inside := aboard()
	for group in [&"commandos", &"vips"]:
		for node in get_tree().get_nodes_in_group(group):
			var unit := node as Node3D
			if unit and unit.get(&"is_dead") != true and unit.get(&"is_evacuated") != true and not inside.has(unit):
				return "%s n'est pas à bord" % unit.get(&"display_name")
	return ""


## Descend le canot avec ses passagers. Renvoie faux si c'est impossible.
func launch() -> bool:
	if launch_problem() != "":
		return false
	_board()
	_empty_run = false
	coast_left = -1.0
	phase = Phase.LOWERING
	EventBus.noise_emitted.emit(global_position, 25.0, &"engine")
	return true


func _board() -> void:
	_passengers.clear()
	for unit in aboard():
		if unit is Commando:
			(unit as Commando).stop()
		_passengers[unit] = boat.global_transform.affine_inverse() * unit.global_transform
		unit.process_mode = Node.PROCESS_MODE_DISABLED


func _release() -> void:
	for unit: Node3D in _passengers:
		if is_instance_valid(unit):
			unit.process_mode = Node.PROCESS_MODE_INHERIT
	_passengers.clear()


func _on_alarm(_at: Vector3) -> void:
	if coast_alert and phase == Phase.HANGING and coast_left < 0.0:
		coast_left = COAST_DELAY
		EventBus.radio_message.emit("Un garde prépare un canot de sauvetage pour alerter la côte : empêchez-le de partir.")


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var top := global_position.y
	match phase:
		Phase.HANGING:
			_watch(delta)
		Phase.LOWERING:
			boat.global_position.y = move_toward(boat.global_position.y, SEA_Y, LOWER_SPEED * delta)
			if is_equal_approx(boat.global_position.y, SEA_Y):
				phase = Phase.SAILING
		Phase.SAILING:
			var goal := AWAY_DISTANCE if ends_mission or _empty_run else OUT_DISTANCE
			var out := -to_local(boat.global_position).z
			var step := minf(SAIL_SPEED * delta, goal - out)
			boat.global_position -= global_basis.z * step
			if goal - out <= 0.01:
				_arrived()
		Phase.WAITING:
			_wait_left -= delta
			if _wait_left <= 0.0:
				phase = Phase.RETURNING
		Phase.RETURNING:
			var out := -to_local(boat.global_position).z
			var back := minf(SAIL_SPEED * delta, out - WIDTH * 0.5 - GAP)
			boat.global_position += global_basis.z * back
			if back <= 0.01:
				phase = Phase.RAISING
		Phase.RAISING:
			boat.global_position.y = move_toward(boat.global_position.y, top, LOWER_SPEED * delta)
			if is_equal_approx(boat.global_position.y, top):
				phase = Phase.HANGING
				_release()
				EventBus.navigation_obstacle_moved.emit()
	_carry()


func _arrived() -> void:
	if _empty_run:
		phase = Phase.GONE
		boat.visible = false
		EventBus.radio_message.emit("Le canot file vers la côte : des renforts vont arriver.")
		if coast_reinforcements:
			coast_reinforcements.trigger()
		return
	if ends_mission:
		phase = Phase.GONE
		for unit: Node3D in _passengers:
			if unit is Vip:
				(unit as Vip).is_evacuated = true
		if objective_id != &"":
			EventBus.objective_completed.emit(objective_id)
		EventBus.mission_ended.emit(true, "RÉUSSITE — repartis en canot de sauvetage")
		return
	phase = Phase.WAITING
	_wait_left = WAIT_TIME
	EventBus.radio_message.emit("Le canot attend au large ; il remonte dans %d s." % int(WAIT_TIME))


func _carry() -> void:
	for unit: Node3D in _passengers:
		if is_instance_valid(unit):
			unit.global_transform = boat.global_transform * (_passengers[unit] as Transform3D)


## Disque de la barre ; alerte à la côte en cours.
func _watch(delta: float) -> void:
	_check_left -= delta
	if coast_left > 0.0:
		coast_left = maxf(coast_left - delta, 0.0)
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var helm := helm_point()
	var pilot: Commando = null
	var guarded := false
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		if unit.global_position.distance_to(boat.global_position) < GUARD_REACH:
			guarded = true
		var offset := unit.global_position - helm
		if absf(offset.y) < 1.0 and Vector2(offset.x, offset.z).length() < HELM_REACH:
			pilot = unit
	if coast_left >= 0.0:
		if guarded:
			coast_left = -1.0
			EventBus.radio_message.emit("Canot de sauvetage tenu : la côte ne sera pas prévenue.")
		elif coast_left <= 0.0:
			coast_left = -1.0
			_empty_run = true
			phase = Phase.LOWERING
			return
	if pilot == null:
		_helm_time = 0.0
		return
	_helm_time += CHECK_INTERVAL
	if _helm_time < HELM_TIME or _helm_time - CHECK_INTERVAL >= HELM_TIME:
		return
	var problem := launch_problem()
	if problem != "":
		EventBus.radio_message.emit("%s : « On ne part pas : %s. »" % [pilot.display_name, problem])
		return
	EventBus.radio_message.emit("%s : « Tout le monde est à bord, on descend. »" % pilot.display_name)
	launch()


func save_state() -> Dictionary:
	return {"phase": phase, "coast": coast_left}


func load_state(data: Dictionary) -> void:
	_release()
	phase = data.get("phase", Phase.HANGING)
	coast_left = data.get("coast", -1.0)
	# En route : remis aux bossoirs (on ne sauvegarde pas la traversée),
	# sauf parti pour de bon.
	if phase != Phase.GONE:
		phase = Phase.HANGING
	boat.visible = phase != Phase.GONE
	boat.global_position = to_global(Vector3(0, 0, -(WIDTH * 0.5 + GAP)))


func _build() -> void:
	for child in get_children():
		child.queue_free()
	var orange := _material(Color(1.0, 0.45, 0.05), 0.6, 0.0)
	var white := _material(Color(0.92, 0.92, 0.9), 0.7, 0.0)
	var steel := _material(Color(0.46, 0.47, 0.47), 0.5, 0.6)
	var dark := _material(Color(0.12, 0.12, 0.13), 0.7, 0.3)
	var post_color := _material(Color(1.0, 0.8, 0.1), 0.6, 0.0)
	post_color.emission_enabled = true
	post_color.emission = Color(1.0, 0.8, 0.1)
	post_color.emission_energy_multiplier = 0.4
	# Bossoirs : deux bras du pont au-dessus du canot.
	for s: float in [-LENGTH * 0.38, LENGTH * 0.38]:
		_beam(self, Vector3(s, 0, 0.3), Vector3(s, 2.6, 0.3), 0.25, steel)
		_beam(self, Vector3(s, 2.6, 0.3), Vector3(s, 2.6, -(WIDTH * 0.5 + GAP)), 0.25, steel)
	boat = AnimatableBody3D.new()
	boat.name = "Boat"
	boat.collision_layer = LAYER_FLOOR
	boat.collision_mask = 0
	boat.sync_to_physics = false
	boat.position = Vector3(0, 0, -(WIDTH * 0.5 + GAP))
	add_child(boat)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(LENGTH - 0.4, 0.2, WIDTH - 0.2)
	shape.shape = box
	shape.position = Vector3(0, -0.1, 0)
	boat.add_child(shape)
	# Coque, plancher, plats-bords, console de barre, garants.
	_box(boat, Vector3(LENGTH, 1.1, WIDTH), Vector3(0, -0.75, 0), orange)
	_box(boat, Vector3(LENGTH - 0.3, 0.05, WIDTH - 0.3), Vector3(0, -0.02, 0), white)
	for side: float in [-1.0, 1.0]:
		_box(boat, Vector3(LENGTH, 0.35, 0.1), Vector3(0, 0.17, side * (WIDTH * 0.5 - 0.05)), orange)
	_box(boat, Vector3(0.1, 0.35, WIDTH), Vector3(LENGTH * 0.5 - 0.05, 0.17, 0), orange)
	_box(boat, Vector3(0.1, 0.35, WIDTH), Vector3(-LENGTH * 0.5 + 0.05, 0.17, 0), orange)
	_box(boat, Vector3(0.5, 0.9, 0.6), HELM + Vector3(-0.6, 0.45, 0), dark)
	for s: float in [-LENGTH * 0.38, LENGTH * 0.38]:
		_beam(boat, Vector3(s, 0.3, 0), Vector3(s, 2.6, 0), 0.04, dark)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.35
	disc.bottom_radius = 0.35
	disc.height = 0.02
	_mesh(boat, disc, Transform3D(Basis(), HELM + Vector3.UP * 0.02), post_color)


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

@tool
class_name RigCrane
extends Node3D
## Grue sur colonne d'une plateforme : fût, plate-forme de manœuvre à
## `PLATFORM_HEIGHT` m (garde-corps, échelle côté +Z), cabine, flèche en
## treillis sur couronne d'orientation, câble et crochet. Elle porte un
## conteneur entre deux places (`spot_a`, `spot_b`, repère du monde) : un
## opérateur sur le disque jaune de la plate-forme lance la manœuvre — le
## conteneur monte, la flèche pivote, il se pose à l'autre place. Posé, il
## barre le passage (obstacle) ; la navigation est recalculée.
##
## La plate-forme de manœuvre est un point haut : on y voit loin et on y
## tire par-dessus le garde-corps.
##
## Repère : pied du fût, sur le pont ; l'échelle monte face à -Z, côté +Z.

## Couches : sol (marche, clics), obstacle (vue, balles, marche).
const LAYER_FLOOR := 0b11
const LAYER_SOLID := 0b10
const PLATFORM_HEIGHT := 8.0
const PLATFORM_SIZE := 4.0
const SLAB := 0.25
const RAIL_HEIGHT := 1.1
## Fût, cabine, axe de la flèche au-dessus de la plate-forme, longueur de
## la flèche (m).
const COLUMN_RADIUS := 1.0
const CAB := Vector3(1.8, 2.4, 2.2)
const PIVOT_HEIGHT := 3.0
const BOOM_LENGTH := 27.0
## Conteneur de 20 pieds (largeur, hauteur, longueur) ; hauteur de levage
## au-dessus du pont (m) ; vitesses de levage (m/s) et d'orientation (rad/s).
const CONTAINER := Vector3(2.44, 2.6, 6.06)
const LIFT_HEIGHT := 12.5
const LIFT_SPEED := 2.5
const SLEW_SPEED := 0.22
## Poste de manœuvre (repère du nœud, sur la plate-forme) et rayon.
const POST := Vector3(1.2, PLATFORM_HEIGHT, -1.2)
const POST_REACH := 0.7
const POST_DWELL := 0.8
const CHECK_INTERVAL := 0.2

enum Phase { IDLE, LIFT, SLEW, LOWER }

## Places du conteneur (monde) et cap (rad, longueur du conteneur selon Z à 0).
@export var spot_a: Vector3
@export var yaw_a: float = 0.0
@export var spot_b: Vector3
@export var yaw_b: float = 0.0
## Le conteneur est à la place B.
@export var at_b: bool = false

var container: StaticBody3D
var phase: Phase = Phase.IDLE
var _boom: Node3D
var _cable: MeshInstance3D
var _hook: MeshInstance3D
var _goal_b: bool = false
var _check_left: float = 0.0
var _post_time: float = 0.0
var _post_latched: bool = false


func _ready() -> void:
	_build()
	_place_container(spot_b if at_b else spot_a, yaw_b if at_b else yaw_a)
	if not Engine.is_editor_hint():
		add_to_group(QuickSave.GROUP)


func is_busy() -> bool:
	return phase != Phase.IDLE


## Raison pour laquelle on ne peut pas déplacer le conteneur (vide : c'est
## possible).
func move_problem() -> String:
	if is_busy():
		return "manœuvre en cours"
	var goal := spot_a if at_b else spot_b
	for group in [&"commandos", &"enemies"]:
		for node in get_tree().get_nodes_in_group(group):
			var unit := node as Node3D
			if unit == null or unit.get(&"is_dead") == true:
				continue
			var offset := unit.global_position - goal
			if absf(offset.y) < 3.0 and Vector2(offset.x, offset.z).length() < CONTAINER.z * 0.5 + 1.0:
				return "quelqu'un sous la charge"
	return ""


## Porte le conteneur à l'autre place. Renvoie faux si c'est impossible.
func move_container() -> bool:
	if move_problem() != "":
		return false
	_goal_b = not at_b
	phase = Phase.LIFT
	return true


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	match phase:
		Phase.IDLE:
			_watch_post(delta)
		Phase.LIFT:
			var spot := spot_b if at_b else spot_a
			var top := spot.y + LIFT_HEIGHT
			container.global_position.y = move_toward(container.global_position.y, top, LIFT_SPEED * delta)
			if is_equal_approx(container.global_position.y, top):
				phase = Phase.SLEW
		Phase.SLEW:
			var goal := spot_b if _goal_b else spot_a
			var goal_yaw := yaw_b if _goal_b else yaw_a
			var axis := global_position
			var from := Vector2(container.global_position.x - axis.x, container.global_position.z - axis.z)
			var to := Vector2(goal.x - axis.x, goal.z - axis.z)
			var angle := from.angle()
			var step := clampf(angle_difference(angle, to.angle()), -SLEW_SPEED * delta, SLEW_SPEED * delta)
			var radius := move_toward(from.length(), to.length(), SLEW_SPEED * delta * to.length())
			var turned := Vector2.from_angle(angle + step) * radius
			container.global_position = Vector3(axis.x + turned.x, container.global_position.y, axis.z + turned.y)
			container.global_rotation.y = lerp_angle(container.global_rotation.y, goal_yaw, minf(1.0, delta * 0.6))
			if absf(angle_difference(angle + step, to.angle())) < 0.002 and absf(radius - to.length()) < 0.02:
				container.global_position = Vector3(goal.x, container.global_position.y, goal.z)
				container.global_rotation.y = goal_yaw
				phase = Phase.LOWER
		Phase.LOWER:
			var goal := spot_b if _goal_b else spot_a
			container.global_position.y = move_toward(container.global_position.y, goal.y, LIFT_SPEED * delta)
			if is_equal_approx(container.global_position.y, goal.y):
				at_b = _goal_b
				phase = Phase.IDLE
				EventBus.navigation_obstacle_moved.emit()
	_pose_boom()


## Opérateur sur le poste : la manœuvre part après `POST_DWELL` s ; il doit
## en descendre pour en relancer une.
func _watch_post(delta: float) -> void:
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var post := to_global(POST)
	var operator: Commando = null
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead:
			var offset := unit.global_position - post
			if absf(offset.y) < 1.0 and Vector2(offset.x, offset.z).length() < POST_REACH:
				operator = unit
				break
	if operator == null:
		_post_time = 0.0
		_post_latched = false
		return
	if _post_latched:
		return
	_post_time += CHECK_INTERVAL
	if _post_time < POST_DWELL:
		return
	_post_latched = true
	var problem := move_problem()
	if problem != "":
		EventBus.radio_message.emit("%s : « La grue ne peut pas bouger : %s. »" % [operator.display_name, problem])
		return
	EventBus.radio_message.emit("%s : « Je déplace le conteneur. »" % operator.display_name)
	EventBus.noise_emitted.emit(global_position, 30.0, &"engine")
	move_container()


func _place_container(at: Vector3, yaw: float) -> void:
	container.global_position = at
	container.global_rotation = Vector3(0.0, yaw, 0.0)
	_pose_boom()


## Flèche tournée vers le conteneur et relevée pour que le crochet tombe
## à son aplomb ; câble du bout de la flèche au crochet.
func _pose_boom() -> void:
	if _boom == null or container == null:
		return
	var pivot := _boom.global_position
	var target := container.global_position + Vector3.UP * (CONTAINER.y + 0.6)
	var flat := Vector2(target.x - pivot.x, target.z - pivot.z)
	var reach := clampf(flat.length(), 2.0, BOOM_LENGTH * 0.98)
	var elevation := acos(reach / BOOM_LENGTH)
	_boom.global_rotation = Vector3(elevation, atan2(-flat.x, -flat.y), 0.0)
	var tip := _boom.to_global(Vector3(0, 0, -BOOM_LENGTH))
	var length := maxf(tip.y - target.y, 0.2)
	_cable.global_transform = Transform3D(Basis(), Vector3(target.x, target.y + length * 0.5, target.z))
	(_cable.mesh as BoxMesh).size = Vector3(0.05, length, 0.05)
	_hook.global_position = target


func save_state() -> Dictionary:
	return {"at_b": _goal_b if is_busy() else at_b}


func load_state(data: Dictionary) -> void:
	phase = Phase.IDLE
	at_b = data.get("at_b", at_b)
	_place_container(spot_b if at_b else spot_a, yaw_b if at_b else yaw_a)
	EventBus.navigation_obstacle_moved.emit()


# --- Modèle ---------------------------------------------------------------------

func _build() -> void:
	var yellow := _material(Color(0.9, 0.68, 0.08), 0.6, 0.3)
	var steel := _material(Color(0.42, 0.43, 0.44), 0.6, 0.6)
	var grating := _material(Color(0.3, 0.31, 0.31), 0.8, 0.5)
	var dark := _material(Color(0.14, 0.15, 0.16), 0.6, 0.4)
	var glass := _material(Color(0.25, 0.35, 0.42), 0.2, 0.3)
	var post_color := _material(Color(1.0, 0.8, 0.1), 0.6, 0.0)
	post_color.emission_enabled = true
	post_color.emission = Color(1.0, 0.8, 0.1)
	post_color.emission_energy_multiplier = 0.4
	var solid := _body("Column", LAYER_SOLID)
	_cylinder(solid, COLUMN_RADIUS, PLATFORM_HEIGHT - SLAB, Vector3(0, (PLATFORM_HEIGHT - SLAB) * 0.5, 0), yellow, true)
	_cylinder(solid, COLUMN_RADIUS + 0.4, 0.5, Vector3(0, 0.25, 0), dark, false)
	# Plate-forme de manœuvre : dalle, garde-corps (sauf le haut de l'échelle).
	var floor_body := _body("Platform", LAYER_FLOOR)
	var half := PLATFORM_SIZE * 0.5
	_box(floor_body, Vector3(PLATFORM_SIZE, SLAB, PLATFORM_SIZE), Transform3D(Basis(), Vector3(0, PLATFORM_HEIGHT - SLAB * 0.5, 0)), grating, true)
	var corners: Array[Vector2] = [Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]
	for i in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var count := 4
		for k in count:
			var p0 := a.lerp(b, float(k) / count)
			var p1 := a.lerp(b, float(k + 1) / count)
			var mid := (p0 + p1) * 0.5
			if mid.y > half - 0.1 and absf(mid.x) < 0.6:
				continue
			_beam(floor_body, Vector3(p0.x, PLATFORM_HEIGHT, p0.y), Vector3(p0.x, PLATFORM_HEIGHT + RAIL_HEIGHT, p0.y), 0.05, yellow)
			_beam(floor_body, Vector3(p0.x, PLATFORM_HEIGHT + RAIL_HEIGHT, p0.y), Vector3(p1.x, PLATFORM_HEIGHT + RAIL_HEIGHT, p1.y), 0.05, yellow)
			_beam(floor_body, Vector3(p0.x, PLATFORM_HEIGHT + RAIL_HEIGHT * 0.5, p0.y), Vector3(p1.x, PLATFORM_HEIGHT + RAIL_HEIGHT * 0.5, p1.y), 0.04, yellow)
	# Cabine (côté -X de la plate-forme) et couronne d'orientation.
	var cab := _body("Cab", LAYER_SOLID)
	var cab_at := Vector3(-half + CAB.x * 0.5 + 0.1, PLATFORM_HEIGHT + CAB.y * 0.5, -0.4)
	_box(cab, CAB, Transform3D(Basis(), cab_at), yellow, true)
	_box(cab, Vector3(0.05, 1.0, CAB.z - 0.4), Transform3D(Basis(), cab_at + Vector3(CAB.x * 0.5 + 0.01, 0.4, 0)), glass, false)
	_cylinder(cab, 0.9, PIVOT_HEIGHT - CAB.y + 0.3, Vector3(0, PLATFORM_HEIGHT + (PIVOT_HEIGHT + CAB.y) * 0.5 - 0.15, -0.4), dark, false)
	_box(cab, Vector3(0.6, 1.0, 0.4), Transform3D(Basis(), POST + Vector3(0.5, 0.5, -0.5)), dark, false)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.4
	disc.bottom_radius = 0.4
	disc.height = 0.02
	_mesh(cab, disc, Transform3D(Basis(), POST + Vector3.UP * 0.02), post_color)
	# Flèche en treillis : deux membrures hautes, une basse, treillis.
	_boom = Node3D.new()
	_boom.name = "Boom"
	add_child(_boom)
	_boom.position = Vector3(0, PLATFORM_HEIGHT + PIVOT_HEIGHT, -0.4)
	var top_l := Vector3(-0.5, 0.45, 0)
	var top_r := Vector3(0.5, 0.45, 0)
	var low := Vector3(0, -0.45, 0)
	var end := Vector3(0, 0, -BOOM_LENGTH)
	for chord: Vector3 in [top_l, top_r, low]:
		_beam(_boom, chord * 1.0, end + chord * 0.25, 0.14, yellow)
	var bays := 12
	for k in bays:
		var t0 := float(k) / bays
		var t1 := float(k + 1) / bays
		var a0 := top_l.lerp(top_l * 0.25, t0) + end * t0
		var b1 := top_r.lerp(top_r * 0.25, t1) + end * t1
		var l0 := low.lerp(low * 0.25, t0) + end * t0
		var l1 := low.lerp(low * 0.25, t1) + end * t1
		_beam(_boom, a0, b1, 0.06, yellow)
		_beam(_boom, l0, top_l.lerp(top_l * 0.25, t1) + end * t1, 0.06, yellow)
		_beam(_boom, l1, b1, 0.06, yellow)
	_box_on(_boom, Vector3(0.7, 0.7, 0.7), Transform3D(Basis(), end), dark)
	# Câble et crochet.
	_cable = MeshInstance3D.new()
	var cable := BoxMesh.new()
	cable.size = Vector3(0.05, 1.0, 0.05)
	_cable.mesh = cable
	_cable.material_override = dark
	add_child(_cable)
	_hook = MeshInstance3D.new()
	var hook := BoxMesh.new()
	hook.size = Vector3(0.5, 0.4, 0.3)
	_hook.mesh = hook
	_hook.material_override = yellow
	add_child(_hook)
	# Conteneur : caisson nervuré, obstacle.
	container = StaticBody3D.new()
	container.name = "Container"
	container.collision_layer = LAYER_SOLID
	container.collision_mask = 0
	add_child(container)
	var blue := _material(Color(0.12, 0.3, 0.55), 0.7, 0.3)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = CONTAINER
	shape.shape = box
	shape.position = Vector3(0, CONTAINER.y * 0.5, 0)
	container.add_child(shape)
	_box_on(container, CONTAINER, Transform3D(Basis(), Vector3(0, CONTAINER.y * 0.5, 0)), blue)
	for k in 12:
		var z := -CONTAINER.z * 0.5 + 0.25 + k * (CONTAINER.z - 0.5) / 11.0
		_box_on(container, Vector3(CONTAINER.x + 0.06, CONTAINER.y - 0.2, 0.08), Transform3D(Basis(), Vector3(0, CONTAINER.y * 0.5, z)), blue)
	for s: float in [-1.0, 1.0]:
		_box_on(container, Vector3(CONTAINER.x + 0.1, 0.18, 0.18), Transform3D(Basis(), Vector3(0, CONTAINER.y - 0.09, s * (CONTAINER.z * 0.5 - 0.09))), dark)
	# Échelle de la plate-forme, côté +Z.
	if not Engine.is_editor_hint():
		var ladder := Ladder.new()
		ladder.name = "Ladder"
		ladder.height = PLATFORM_HEIGHT
		ladder.top_inset = 0.7
		ladder.foot_distance = 0.7
		ladder.position = Vector3(0, 0, half)
		add_child(ladder)


func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _body(body_name: String, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	add_child(body)
	return body


func _mesh(parent: Node3D, mesh: Mesh, frame: Transform3D, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.transform = frame
	parent.add_child(instance)


func _box_on(parent: Node3D, size: Vector3, frame: Transform3D, material: Material) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	_mesh(parent, cube, frame, material)


func _box(body: StaticBody3D, size: Vector3, frame: Transform3D, material: Material, collide: bool) -> void:
	_box_on(body, size, frame, material)
	if collide:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.transform = frame
		body.add_child(shape)


func _cylinder(body: StaticBody3D, radius: float, height: float, at: Vector3, material: Material, collide: bool) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	_mesh(body, cylinder, Transform3D(Basis(), at), material)
	if collide:
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = radius
		cyl.height = height
		shape.shape = cyl
		shape.position = at
		body.add_child(shape)


## Poutre (décor) de `a` à `b`, dans le repère de `parent`.
func _beam(parent: Node3D, a: Vector3, b: Vector3, width: float, material: Material) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var direction := (b - a) / length
	var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	_box_on(parent, Vector3(width, width, length), Transform3D(Basis.looking_at(direction, up), (a + b) * 0.5), material)

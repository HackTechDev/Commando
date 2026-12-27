@tool
class_name GasLeak
extends Node3D
## Collecteur de gaz d'une plateforme : un bloc de vannes et son volant. Un
## opérateur qui reste `OPEN_TIME` s sur le disque jaune ouvre la vanne de
## purge ; une explosion tout près crève le collecteur. Le gaz fuit alors
## `LEAK_TIME` s : un nuage jaunâtre de `CLOUD_RADIUS` m, l'alarme gaz sur
## la radio, et les gardes au calme à moins de `EVAC_RANGE` m évacuent vers
## le point de rassemblement (`muster`, près des canots), le temps de la
## fuite, ce qui vide les ponts.
##
## Un coup de feu ou une explosion dans le nuage l'embrase : boule de feu
## (`Explosion`, `FIRE_DAMAGE` au centre) qui tue ou blesse tous ceux qui
## s'y trouvent, et la fuite cesse.
##
## Repère : au sol, le collecteur contre le mur derrière (vers -Z), le
## disque devant (+Z).

const GROUP := &"gas_leaks"
const LAYER_SOLID := 0b10
const OPEN_TIME := 2.0
const POST := Vector3(0.0, 0.0, 1.3)
const POST_REACH := 0.7
const BLAST_REACH := 3.5
const LEAK_TIME := 90.0
const CLOUD_RADIUS := 9.0
const GROW_TIME := 6.0
const EVAC_RANGE := 70.0
const FIRE_DAMAGE := 180.0
const FIRE_NOISE := 90.0
const CHECK_INTERVAL := 0.25

enum Phase { IDLE, LEAKING, BURNED }

## Point de rassemblement des gardes évacués (monde).
@export var muster: Vector3
@export var muster_look: Vector3 = Vector3.INF

var phase: Phase = Phase.IDLE
var leak_left: float = 0.0
var _cloud: Node3D
var _post_time: float = 0.0
var _check_left: float = 0.0
var _grow: float = 0.0


func _ready() -> void:
	_build()
	if not Engine.is_editor_hint():
		add_to_group(GROUP)
		add_to_group(Explosion.VEHICLES_GROUP)
		add_to_group(QuickSave.GROUP)
		EventBus.noise_emitted.connect(_on_noise)


func post_point() -> Vector3:
	return to_global(POST)


## Centre du nuage (monde).
func cloud_center() -> Vector3:
	return to_global(Vector3(0.0, 1.5, 0.0))


## Ouvre la fuite. Renvoie faux si elle fuit déjà ou a brûlé.
func start_leak() -> bool:
	if phase != Phase.IDLE:
		return false
	phase = Phase.LEAKING
	leak_left = LEAK_TIME
	_grow = 0.0
	_cloud.visible = true
	EventBus.radio_message.emit("Alarme gaz : fuite au collecteur. Les gardes évacuent vers les canots ; pas un coup de feu dans le nuage.")
	_evacuate()
	return true


## Embrase le nuage : boule de feu au centre, fin de la fuite.
func ignite() -> void:
	if phase != Phase.LEAKING:
		return
	phase = Phase.BURNED
	_cloud.visible = false
	EventBus.radio_message.emit("Le gaz s'embrase !")
	# Le gaz remplit tout : ceux qui sont dans le nuage brûlent, à couvert
	# ou non ; l'explosion fait le reste (bruit, décor, éclair).
	var center := cloud_center()
	var reach := CLOUD_RADIUS * _size()
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy and not enemy.is_dead and enemy.global_position.distance_to(center) < reach:
			enemy.take_hit(Explosion.damage_at(enemy.global_position.distance_to(center), reach * 1.4, FIRE_DAMAGE), center)
	for unit in Unit.targets(get_tree()):
		var distance := unit.global_position.distance_to(center)
		if distance < reach:
			unit.health.take_damage(Explosion.damage_at(distance, reach * 1.4, FIRE_DAMAGE))
	_build_burnt()
	Explosion.detonate(get_parent(), center, reach, 0.0, FIRE_NOISE)


## Explosion proche (`Explosion`) : le collecteur crève.
func blast(at: Vector3, radius: float) -> void:
	if phase == Phase.IDLE and at.distance_to(global_position) < radius + BLAST_REACH:
		start_leak()


func is_inside(point: Vector3) -> bool:
	return phase == Phase.LEAKING and point.distance_to(cloud_center()) < CLOUD_RADIUS * _size()


func _size() -> float:
	return clampf(_grow / GROW_TIME, 0.2, 1.0)


func _on_noise(at: Vector3, _radius: float, kind: StringName) -> void:
	if kind in [&"gunshot", &"explosion"] and is_inside(at):
		ignite.call_deferred()


## Gardes au calme alentour : au point de rassemblement le temps de la fuite.
func _evacuate() -> void:
	var k := 0
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead or enemy.global_position.distance_to(global_position) > EVAC_RANGE:
			continue
		var spot := muster + Vector3((k % 4) * 1.2 - 1.8, 0.0, (k / 4) * 1.2)
		if enemy.send_on_errand(spot, muster_look, leak_left):
			k += 1


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if phase == Phase.LEAKING:
		_grow += delta
		_cloud.scale = Vector3.ONE * _size()
		leak_left -= delta
		if leak_left <= 0.0:
			phase = Phase.IDLE
			_cloud.visible = false
			EventBus.radio_message.emit("Fuite de gaz résorbée.")
		return
	if phase != Phase.IDLE:
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var post := post_point()
	var operator: Commando = null
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead:
			var offset := unit.global_position - post
			if absf(offset.y) < 1.0 and Vector2(offset.x, offset.z).length() < POST_REACH:
				operator = unit
	if operator == null:
		_post_time = 0.0
		return
	_post_time += CHECK_INTERVAL
	if _post_time >= OPEN_TIME:
		_post_time = 0.0
		EventBus.radio_message.emit("%s : « J'ouvre la purge, ça va fuir. »" % operator.display_name)
		start_leak()


func save_state() -> Dictionary:
	return {"phase": phase, "left": leak_left, "grow": _grow}


func load_state(data: Dictionary) -> void:
	phase = data.get("phase", Phase.IDLE)
	leak_left = data.get("left", 0.0)
	_grow = data.get("grow", 0.0)
	_cloud.visible = phase == Phase.LEAKING
	_cloud.scale = Vector3.ONE * _size()
	_build_burnt()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	var red := _material(Color(0.7, 0.12, 0.08), 0.6, 0.3)
	var steel := _material(Color(0.5, 0.52, 0.52), 0.4, 0.7)
	var yellow := _material(Color(0.95, 0.75, 0.1), 0.5, 0.2)
	var post_color := _material(Color(1.0, 0.8, 0.1), 0.6, 0.0)
	post_color.emission_enabled = true
	post_color.emission = Color(1.0, 0.8, 0.1)
	post_color.emission_energy_multiplier = 0.4
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = LAYER_SOLID
	body.collision_mask = 0
	add_child(body)
	_box(body, Vector3(3.0, 1.4, 0.9), Vector3(0, 0.7, -0.45), red, true)
	for k in 3:
		var x := -1.0 + k * 1.0
		_cyl(body, Vector3(x, 1.4, -0.45), Vector3(x, 2.6, -0.45), 0.18, steel)
		_cyl(body, Vector3(x, 2.6, -0.45), Vector3(x, 2.6, -1.2), 0.18, steel)
	# Volant de la vanne de purge.
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.28
	wheel.outer_radius = 0.36
	_mesh(body, wheel, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.0, 0.06)), yellow)
	_box(body, Vector3(0.6, 0.35, 0.02), Vector3(1.0, 1.1, 0.01), yellow, false)
	var label := Label3D.new()
	label.text = "GAZ"
	label.font_size = 48
	label.pixel_size = 0.004
	label.modulate = Color(0.1, 0.1, 0.1)
	label.outline_size = 0
	label.position = Vector3(1.0, 1.1, 0.03)
	body.add_child(label)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.4
	disc.bottom_radius = 0.4
	disc.height = 0.02
	_mesh(self, disc, Transform3D(Basis(), POST + Vector3.UP * 0.02), post_color)
	# Nuage : sphères translucides superposées.
	_cloud = Node3D.new()
	_cloud.name = "Cloud"
	_cloud.position = Vector3(0, 1.5, 0)
	_cloud.visible = false
	add_child(_cloud)
	var gas := StandardMaterial3D.new()
	gas.albedo_color = Color(0.75, 0.8, 0.35, 0.16)
	gas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gas.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gas.cull_mode = BaseMaterial3D.CULL_DISABLED
	gas.no_depth_test = false
	for k in 5:
		var sphere := SphereMesh.new()
		var r := CLOUD_RADIUS * (0.55 + 0.1 * (k % 3))
		sphere.radius = r
		sphere.height = r * 0.9
		var offset := Vector3(cos(k * 1.3) * 3.0, -0.5 + k * 0.3, sin(k * 1.3) * 3.0) if k > 0 else Vector3.ZERO
		_mesh(_cloud, sphere, Transform3D(Basis(), offset), gas)


## Collecteur noirci après l'embrasement.
func _build_burnt() -> void:
	if phase != Phase.BURNED:
		return
	var soot := _material(Color(0.08, 0.07, 0.06), 0.9, 0.0)
	for child in find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if not _cloud.is_ancestor_of(mesh):
			mesh.material_override = soot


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


func _box(body: StaticBody3D, size: Vector3, at: Vector3, material: Material, collide: bool) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	_mesh(body, cube, Transform3D(Basis(), at), material)
	if collide:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.position = at
		body.add_child(shape)


func _cyl(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = a.distance_to(b)
	var direction := (b - a).normalized()
	var up := Vector3.FORWARD if absf(direction.dot(Vector3.FORWARD)) < 0.99 else Vector3.RIGHT
	var basis := Basis.looking_at(direction, up) * Basis(Vector3.RIGHT, PI * 0.5)
	_mesh(parent, cylinder, Transform3D(basis, (a + b) * 0.5), material)

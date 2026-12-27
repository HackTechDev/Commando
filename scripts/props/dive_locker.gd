@tool
class_name DiveLocker
extends Node3D
## Local de plongée : vestiaires grillagés, combinaisons pendues, bouteilles
## et recycleurs au râtelier, palmes, banc. Un opérateur qui se tient sur
## le disque jaune, devant, y enfile une tenue de nageur
## (`Commando.suit_up_diver`) : il laisse gilet et sac, nage avec des palmes
## et plonge au recycleur. `suits` tenues en tout.
##
## Repère : au sol, les vestiaires contre le mur derrière (vers -Z), le
## disque devant (+Z).

const LAYER_SOLID := 0b10
const WIDTH := 3.6
const DEPTH := 0.6
const HEIGHT := 2.1
## Poste (repère du nœud), rayon, temps pour se changer (s).
const POST := Vector3(0.0, 0.0, 1.3)
const POST_REACH := 0.7
const CHANGE_TIME := 2.0
const CHECK_INTERVAL := 0.2

@export_range(0, 8) var suits: int = 3:
	set(value):
		suits = value
		_show_suits()

var _suit_meshes: Array[Node3D] = []
var _post_time: Dictionary = {}
var _check_left: float = 0.0


func _ready() -> void:
	_build()
	_show_suits()
	if not Engine.is_editor_hint():
		add_to_group(QuickSave.GROUP)


func post_point() -> Vector3:
	return to_global(POST)


## Habille `unit` en nageur s'il reste une tenue. Renvoie vrai si c'est fait.
func dress(unit: Commando) -> bool:
	if suits <= 0 or not unit.suit_up_diver():
		return false
	suits -= 1
	return true


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var post := post_point()
	var present: Dictionary = {}
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead or unit.is_diver():
			continue
		var offset := unit.global_position - post
		if absf(offset.y) > 1.0 or Vector2(offset.x, offset.z).length() > POST_REACH:
			continue
		present[unit] = true
		var time: float = _post_time.get(unit, 0.0) + CHECK_INTERVAL
		_post_time[unit] = time
		if time < CHANGE_TIME or time - CHECK_INTERVAL >= CHANGE_TIME:
			continue
		if suits <= 0:
			EventBus.radio_message.emit("%s : « Plus de tenue de plongée ici. »" % unit.display_name)
		elif dress(unit):
			EventBus.radio_message.emit("%s : « En tenue de plongée, recycleur et palmes. »" % unit.display_name)
	for unit in _post_time.keys():
		if not present.has(unit):
			_post_time.erase(unit)


func save_state() -> Dictionary:
	return {"suits": suits}


func load_state(data: Dictionary) -> void:
	suits = data.get("suits", suits)
	_post_time.clear()


func _show_suits() -> void:
	for k in _suit_meshes.size():
		_suit_meshes[k].visible = k < suits


func _build() -> void:
	for child in get_children():
		child.queue_free()
	_suit_meshes.clear()
	var grey := _material(Color(0.5, 0.53, 0.55), 0.5, 0.6)
	var dark := _material(Color(0.05, 0.055, 0.06), 0.8, 0.0)
	var yellow := _material(Color(0.95, 0.75, 0.1), 0.5, 0.2)
	var steel := _material(Color(0.7, 0.72, 0.74), 0.3, 0.8)
	var wood := _material(Color(0.5, 0.36, 0.2), 0.8, 0.0)
	var post_color := _material(Color(1.0, 0.8, 0.1), 0.6, 0.0)
	post_color.emission_enabled = true
	post_color.emission = Color(1.0, 0.8, 0.1)
	post_color.emission_energy_multiplier = 0.4
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = LAYER_SOLID
	body.collision_mask = 0
	add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(WIDTH, HEIGHT, DEPTH)
	shape.shape = box
	shape.position = Vector3(0, HEIGHT * 0.5, -DEPTH * 0.5)
	body.add_child(shape)
	# Quatre casiers grillagés : cadre, fond, montants.
	var cells := 4
	var cell := WIDTH / cells
	_box(body, Vector3(WIDTH, HEIGHT, 0.04), Vector3(0, HEIGHT * 0.5, -DEPTH + 0.02), grey)
	_box(body, Vector3(WIDTH, 0.04, DEPTH), Vector3(0, HEIGHT - 0.02, -DEPTH * 0.5), grey)
	_box(body, Vector3(WIDTH, 0.06, DEPTH), Vector3(0, 0.03, -DEPTH * 0.5), grey)
	for k in cells + 1:
		_box(body, Vector3(0.04, HEIGHT, DEPTH), Vector3(-WIDTH * 0.5 + k * cell, HEIGHT * 0.5, -DEPTH * 0.5), grey)
	for k in cells:
		var x := -WIDTH * 0.5 + (k + 0.5) * cell
		# Combinaison pendue (tronc, jambes) dans les trois premiers ; le
		# dernier garde les bouteilles.
		if k < 3:
			var suit := Node3D.new()
			suit.position = Vector3(x, 0, -DEPTH * 0.5)
			body.add_child(suit)
			_box(suit, Vector3(0.12, 0.06, 0.06), Vector3(0, 1.95, 0), steel)
			_box(suit, Vector3(0.5, 0.7, 0.18), Vector3(0, 1.5, 0), dark)
			_box(suit, Vector3(0.18, 0.75, 0.15), Vector3(-0.12, 0.8, 0), dark)
			_box(suit, Vector3(0.18, 0.75, 0.15), Vector3(0.12, 0.8, 0), dark)
			_box(suit, Vector3(0.16, 0.06, 0.4), Vector3(-0.12, 0.25, 0.05), yellow)
			_box(suit, Vector3(0.16, 0.06, 0.4), Vector3(0.12, 0.25, 0.05), yellow)
			_suit_meshes.append(suit)
		else:
			for b in 3:
				var bottle := CylinderMesh.new()
				bottle.top_radius = 0.09
				bottle.bottom_radius = 0.09
				bottle.height = 0.7
				_mesh(body, bottle, Transform3D(Basis(), Vector3(x - 0.25 + b * 0.25, 0.42, -DEPTH * 0.5)), yellow if b != 1 else steel)
			_box(body, Vector3(0.6, 0.35, 0.3), Vector3(x, 1.5, -DEPTH * 0.5), dark)
	# Banc devant.
	_box(body, Vector3(WIDTH - 0.6, 0.06, 0.35), Vector3(0, 0.45, 0.45), wood)
	for s: float in [-1.0, 1.0]:
		_box(body, Vector3(0.06, 0.45, 0.3), Vector3(s * (WIDTH * 0.5 - 0.5), 0.22, 0.45), steel)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.4
	disc.bottom_radius = 0.4
	disc.height = 0.02
	_mesh(self, disc, Transform3D(Basis(), POST + Vector3.UP * 0.02), post_color)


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

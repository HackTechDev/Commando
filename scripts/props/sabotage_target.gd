@tool
class_name SabotageTarget
extends StaticBody3D
## Cible de sabotage : groupe électrogène sur patins (capot, réservoir,
## échappement, armoire électrique). Une charge qui explose tout près le
## détruit (`blast`) : objectif `objective_id` rempli, et les lumières
## alimentées (`lights`) s'éteignent.
##
## Lumières coupées : un garde au calme vient voir (`StreetLamp`).
##
## Variante dépôt de carburant (`fuel`) : citerne couchée et fûts ; détruit,
## il s'embrase dans une explosion secondaire qui s'entend de loin.
##
## Variante vedette (`boat`) : patrouilleur à quai, à poser dans l'eau
## (`Water`), l'origine à la flottaison, le bord -Z (passerelle) contre le
## quai. Sa coque arrête les nageurs ; une charge posée contre elle sous la
## surface (`PlantGesture`) l'envoie par le fond : elle prend de la gîte et
## s'enfonce, ses munitions sautent.

const GROUP := &"sabotage_targets"
## Part du rayon d'une explosion qui détruit la cible (en plus de sa
## demi-longueur).
const BLAST_SHARE := 0.8
const SIZE := Vector3(2.4, 1.6, 1.3)
const FUEL_SIZE := Vector3(3.2, 1.7, 2.4)
const BOAT_SIZE := Vector3(14.0, 3.0, 3.6)
## Vedette coulée : gîte (rad) et enfoncement (m).
const BOAT_LIST := Vector3(0.3, 0.0, 0.07)
const BOAT_SINK := 0.9

## Objectif rempli à sa destruction (vide : aucun).
@export var objective_id: StringName = &"sabotage"
## Nœud dont les lumières (OmniLight3D, SpotLight3D) et les ampoules
## (« Bulb ») s'éteignent avec lui.
@export var lights: NodePath
## Dépôt de carburant (citerne et fûts) plutôt que groupe électrogène.
@export var fuel: bool = false
## Vedette à quai plutôt que groupe électrogène.
@export var boat: bool = false

var is_destroyed: bool = false
var _parts: Array[MeshInstance3D] = []


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP)
	add_to_group(QuickSave.GROUP)


func _ready() -> void:
	# Couches réglées en jeu seulement : dans l'éditeur, elles seraient
	# enregistrées dans la scène.
	if not Engine.is_editor_hint():
		collision_layer = 0b10
		collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size()
	shape.shape = box
	shape.position = Vector3(0, box.size.y * 0.5, 0)
	add_child(shape)
	if boat:
		_build_boat()
		return
	if fuel:
		_build_fuel()
		return
	var olive := _mat(Color(0.32, 0.36, 0.26))
	var dark := _mat(Color(0.12, 0.12, 0.12))
	var steel := _mat(Color(0.45, 0.46, 0.47), 0.5)
	var warning := _mat(Color(0.85, 0.65, 0.1))
	_box(Vector3(2.5, 0.12, 1.35), Vector3(0, 0.06, 0), dark)
	_box(Vector3(1.6, 1.25, 1.2), Vector3(-0.35, 0.75, 0), olive)
	_box(Vector3(0.7, 1.1, 1.0), Vector3(0.8, 0.67, 0), olive)
	_box(Vector3(0.05, 0.6, 0.7), Vector3(1.16, 0.8, 0), steel)
	_box(Vector3(0.06, 0.18, 0.4), Vector3(1.18, 1.25, 0), warning)
	_box(Vector3(1.2, 0.08, 1.0), Vector3(-0.35, 1.42, 0), dark)
	for z: float in [-0.61, 0.61]:
		for x: float in [-0.9, -0.6, -0.3, 0.0, 0.3]:
			_box(Vector3(0.18, 0.7, 0.02), Vector3(x, 0.8, z), dark)
	_box(Vector3(0.1, 0.6, 0.1), Vector3(-0.9, 1.65, 0.35), dark)
	_box(Vector3(0.9, 0.35, 0.5), Vector3(-0.35, 0.3, 0.0), steel)


## Encombrement (m).
func size() -> Vector3:
	return BOAT_SIZE if boat else (FUEL_SIZE if fuel else SIZE)


## Vedette : coque grise à liston rouge, étrave en gradins, pont, passerelle
## vitrée, mât et radar, affût à l'avant, fûts à l'arrière, planche vers le
## quai.
func _build_boat() -> void:
	var hull := _mat(Color(0.3, 0.33, 0.36))
	var keel := _mat(Color(0.45, 0.12, 0.1))
	var deck := _mat(Color(0.42, 0.44, 0.45))
	var cabin := _mat(Color(0.62, 0.65, 0.66))
	var dark := _mat(Color(0.08, 0.09, 0.1), 0.3)
	var wood := _mat(Color(0.45, 0.34, 0.2))
	# Coque et étrave (l'avant vers +X), œuvres vives sous la flottaison.
	for part: Array in [[12.0, 3.6, -1.0], [1.2, 2.6, 5.6], [0.9, 1.4, 6.55]]:
		_box(Vector3(part[0], 1.2, part[1]), Vector3(part[2], 0.6, 0), hull)
		_box(Vector3(part[0] + 0.02, 0.7, part[1] + 0.02), Vector3(part[2], -0.3, 0), keel)
	_box(Vector3(11.8, 0.08, 3.4), Vector3(-1.0, 1.22, 0), deck)
	# Pavois.
	for z: float in [-1.74, 1.74]:
		_box(Vector3(12.0, 0.35, 0.08), Vector3(-1.0, 1.4, z), hull)
	_box(Vector3(0.08, 0.35, 3.5), Vector3(-6.96, 1.4, 0), hull)
	# Passerelle : vitres, toit, mât, radar.
	_box(Vector3(3.6, 1.7, 2.5), Vector3(-1.2, 2.1, 0), cabin)
	_box(Vector3(3.66, 0.5, 2.56), Vector3(-1.2, 2.45, 0), dark)
	_box(Vector3(3.9, 0.1, 2.8), Vector3(-1.2, 3.0, 0), hull)
	_box(Vector3(0.12, 2.0, 0.12), Vector3(-2.0, 4.0, 0), dark)
	_box(Vector3(0.2, 0.12, 1.0), Vector3(-2.0, 4.6, 0), cabin)
	# Affût et canon à l'avant.
	_box(Vector3(0.9, 0.5, 0.9), Vector3(3.4, 1.5, 0), hull)
	_box(Vector3(1.7, 0.1, 0.1), Vector3(4.4, 1.8, 0), dark)
	# Fûts et caisse à l'arrière.
	for i in 3:
		_box(Vector3(0.55, 0.8, 0.55), Vector3(-5.9 + i * 0.7, 1.66, 1.0), _mat(Color(0.5, 0.16, 0.1) if i % 2 == 0 else Color(0.2, 0.3, 0.45)))
	_box(Vector3(1.4, 0.7, 1.0), Vector3(-5.2, 1.6, -0.9), wood)
	# Planche vers le quai (bord -Z).
	_box(Vector3(0.9, 0.06, 2.4), Vector3(1.6, 1.0, -2.6), wood).rotation.x = -0.35


## Citerne couchée sur berceaux, échelle, et fûts alignés à côté.
func _build_fuel() -> void:
	var tank_mat := _mat(Color(0.36, 0.4, 0.3))
	var dark := _mat(Color(0.12, 0.12, 0.12))
	var warning := _mat(Color(0.85, 0.65, 0.1))
	var tank := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.7
	cylinder.bottom_radius = 0.7
	cylinder.height = 3.0
	tank.mesh = cylinder
	tank.material_override = tank_mat
	tank.rotation.z = PI * 0.5
	tank.position = Vector3(0, 0.95, -0.2)
	add_child(tank)
	_parts.append(tank)
	for x: float in [-1.0, 1.0]:
		_box(Vector3(0.25, 0.4, 1.3), Vector3(x, 0.2, -0.2), dark)
	_box(Vector3(0.5, 0.08, 0.5), Vector3(0, 1.68, -0.2), dark)
	_box(Vector3(0.6, 0.3, 0.02), Vector3(0, 0.95, 0.51), warning)
	for i in 4:
		var drum := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.3
		mesh.bottom_radius = 0.3
		mesh.height = 0.9
		drum.mesh = mesh
		drum.material_override = _mat(Color(0.55, 0.15, 0.1) if i % 2 == 0 else Color(0.2, 0.3, 0.5))
		drum.position = Vector3(-1.2 + i * 0.68, 0.45, 0.85)
		add_child(drum)
		_parts.append(drum)


func _box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.material_override = material
	mesh.position = at
	add_child(mesh)
	_parts.append(mesh)
	return mesh


func _mat(color: Color, metallic: float = 0.1) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.7
	return material


## Souffle d'une explosion à `at` : détruit tout près.
func blast(at: Vector3, radius: float) -> void:
	if is_destroyed:
		return
	var flat := Vector3(at.x - global_position.x, 0.0, at.z - global_position.z)
	if flat.length() <= radius * BLAST_SHARE + size().x * 0.5:
		destroy()


## Détruit : carcasse noircie, lumières éteintes, objectif rempli.
func destroy() -> void:
	if is_destroyed:
		return
	_set_destroyed(true)
	_call_guard()
	if fuel or boat:
		# Le carburant (les munitions) s'embrase : explosion secondaire,
		# entendue de loin.
		Explosion.detonate(get_parent(), global_position + Vector3.UP * 0.5, 5.0, 80.0, 70.0)
	if objective_id != &"":
		EventBus.objective_completed.emit(objective_id)


## Lumières coupées : un garde au calme vient constater (sans pouvoir
## réparer), après le même délai qu'une ampoule brisée.
func _call_guard() -> void:
	if get_node_or_null(lights) == null:
		return
	await get_tree().create_timer(StreetLamp.CALL_DELAY, false).timeout
	if not is_inside_tree():
		return
	var guard := StreetLamp.nearest_guard(get_tree(), global_position, StreetLamp.CALL_RADIUS * 1.5)
	if guard:
		var spot := global_position + (guard.global_position - global_position).normalized() * (size().x * 0.5 + 1.2)
		guard.send_on_errand(spot, global_position, StreetLamp.REPAIR_TIME)


func _set_destroyed(value: bool) -> void:
	is_destroyed = value
	for part in _parts:
		var material := part.material_override as StandardMaterial3D
		if material == null:
			continue
		if not part.has_meta(&"color"):
			part.set_meta(&"color", material.albedo_color)
		var color: Color = part.get_meta(&"color")
		material.albedo_color = color.darkened(0.75) if value else color
	if boat:
		# Coulée : elle prend de la gîte et s'enfonce.
		if not has_meta(&"afloat"):
			set_meta(&"afloat", transform)
		var afloat: Transform3D = get_meta(&"afloat")
		transform = afloat * Transform3D(Basis.from_euler(BOAT_LIST), Vector3.DOWN * BOAT_SINK) if value else afloat
	var source := get_node_or_null(lights)
	if source == null:
		return
	for node in source.find_children("*", "Light3D", true, false):
		(node as Light3D).visible = not value
	for node in source.find_children("Bulb", "MeshInstance3D", true, false):
		(node as MeshInstance3D).visible = not value
	# Lampadaires : ampoule éteinte de jour ou brisée, même avec le courant.
	for node in source.find_children("StreetLamp", "StreetLamp", true, false):
		(node as StreetLamp)._show()


## Sauvegarde rapide (`QuickSave`).
func save_state() -> Dictionary:
	return {"destroyed": is_destroyed}


func load_state(data: Dictionary) -> void:
	var destroyed: bool = data.get("destroyed", false)
	if destroyed != is_destroyed:
		_set_destroyed(destroyed)

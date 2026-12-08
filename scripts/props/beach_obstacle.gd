@tool
class_name BeachObstacle
extends Node3D
## Obstacles de plage : une rangée de hérissons d'acier (trois poutrelles
## en croix) le long de l'axe X, sur `length` m. Les hommes passent entre
## eux ; un engin de débarquement (aéroglisseur, véhicule) ne passe pas : sa
## route les contourne ou s'arrête devant.
##
## On ouvre la plage à l'explosif : les hérissons sont reliés par des
## câbles, et une charge, une grenade ou une roquette qui en atteint un
## couche la rangée sur `BREACH` m de part et d'autre : de quoi laisser
## passer l'aéroglisseur. Dès la première brèche, l'objectif
## `objective_id` est rempli.

const GROUP := &"beach_obstacles"
const LAYER := 0b10
## Écart entre deux hérissons, taille d'une poutrelle (m).
const SPACING := 4.0
const BEAM := 2.8
## Demi-largeur (m) de la brèche qu'ouvre une explosion.
const BREACH := 26.0

@export var length: float = 40.0:
	set(value):
		length = maxf(value, SPACING)
		_queue_rebuild()
@export var objective_id: StringName = &""

## Hérissons renversés (par indice).
var fallen: Array[bool] = []
var _bodies: Array[StaticBody3D] = []
var _rebuild_queued: bool = false


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP)
	add_to_group(Explosion.VEHICLES_GROUP)
	add_to_group(QuickSave.GROUP)


func _ready() -> void:
	_build()


func _queue_rebuild() -> void:
	if not is_node_ready() or _rebuild_queued:
		return
	_rebuild_queued = true
	_rebuild.call_deferred()


func _rebuild() -> void:
	_rebuild_queued = false
	for child in get_children():
		if child.owner == null:
			remove_child(child)
			child.queue_free()
	_build()


## Nombre de hérissons de la rangée.
func count() -> int:
	return maxi(1, int(length / SPACING) + 1)


## Hérissons encore debout.
func standing() -> int:
	return fallen.count(false)


func is_open() -> bool:
	return standing() == 0


## Vrai dès qu'une brèche est ouverte.
func is_breached() -> bool:
	return fallen.has(true)


func _spot(index: int) -> Vector3:
	return Vector3((index - (count() - 1) * 0.5) * SPACING, 0.0, 0.0)


func _build() -> void:
	_bodies.clear()
	fallen.resize(count())
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.42, 0.24, 0.16)
	steel.roughness = 0.8
	steel.metallic = 0.4
	for index in count():
		var body := StaticBody3D.new()
		body.name = "Hedgehog%d" % index
		body.collision_layer = LAYER
		body.collision_mask = 0
		body.position = _spot(index)
		add_child(body)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.0, 1.9, 2.0)
		shape.shape = box
		shape.position.y = 0.95
		body.add_child(shape)
		for tilt: Vector3 in [Vector3(0.62, 0.0, 0.62), Vector3(-0.62, 0.0, 0.62), Vector3(0.0, 0.0, -0.95)]:
			var beam := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.3, BEAM, 0.3)
			beam.mesh = mesh
			beam.material_override = steel
			beam.position.y = 0.95
			beam.rotation = tilt
			body.add_child(beam)
		_bodies.append(body)
		if fallen[index]:
			_drop(index)


## Souffle d'une explosion en `at`, de rayon `radius` : il renverse les
## hérissons qu'il atteint.
func blast(at: Vector3, radius: float) -> void:
	var touched := false
	for index in _bodies.size():
		var spot := to_global(_spot(index))
		if not fallen[index] and Vector2(at.x - spot.x, at.z - spot.z).length() <= radius + 0.8:
			touched = true
	if not touched:
		return
	var along := to_local(at).x
	for index in _bodies.size():
		if not fallen[index] and absf(_spot(index).x - along) <= BREACH:
			fallen[index] = true
			_drop(index)
	EventBus.navigation_obstacle_moved.emit()
	EventBus.sight_blockers_changed.emit()
	if objective_id != &"":
		EventBus.objective_completed.emit(objective_id)


## Hérisson renversé : à plat, enfoncé dans le sable, sans collision.
func _drop(index: int) -> void:
	var body := _bodies[index]
	body.collision_layer = 0
	body.rotation = Vector3(1.35, index * 1.7, 0.2)
	body.position = _spot(index) + Vector3(0.0, -0.75, 0.0)


## Sauvegarde rapide (`QuickSave`).
func save_state() -> Dictionary:
	return {"fallen": fallen.duplicate()}


func load_state(data: Dictionary) -> void:
	var saved: Array = data.get("fallen", [])
	for index in mini(saved.size(), _bodies.size()):
		if bool(saved[index]) and not fallen[index]:
			fallen[index] = true
			_drop(index)

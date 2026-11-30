@tool
class_name Prometheus
extends Node3D
## Vaisseau Prometheus en décor (`PrometheusModel`) : posé sur ses pieds
## ou en vol stationnaire au-dessus de son point (`in_flight`,
## `hover_height`). En jeu, `take_off` bascule en configuration de vol puis
## monte ; `land` descend puis se pose et redéploie le train. 111 m de long,
## 83 m d'envergure aux nacelles ; nez vers -X (l'ouest), tribord -Z.
##
## Posé, il est solide (coque, bas-flancs, plateforme ventrale, nacelles et
## jambes, en boîtes) : on passe sous le ventre (9 m), entre les jambes et la
## plateforme. En vol, plus de collision : il plane au-dessus des têtes.

## Collisions (couche des obstacles, comme les murs) : boîtes posées (m,
## repère du modèle).
const LAYER_OBSTACLE := 0b10
const BOXES: Array[AABB] = [
	# Nez, corps (noyau), bas-flancs entre les nacelles, queue.
	AABB(Vector3(-55.7, 9.2, -12.0), Vector3(31.7, 21.0, 24.0)),
	AABB(Vector3(-24.0, 9.2, -15.0), Vector3(72.0, 21.0, 30.0)),
	AABB(Vector3(4.0, 9.2, -24.4), Vector3(20.0, 17.0, 48.8)),
	AABB(Vector3(48.0, 9.2, -10.0), Vector3(7.7, 14.0, 20.0)),
	# Plateforme ventrale descendue.
	AABB(Vector3(-1.0, 0.0, -8.8), Vector3(22.0, 9.2, 17.6)),
]
## Nacelles posées (avec leurs jambes) : centre (x, z) et demi-côtés.
const POD_FEET: Array[Vector2] = [Vector2(-9.8, -33.2), Vector2(-9.8, 33.2), Vector2(36.2, -33.2), Vector2(36.2, 33.2)]
const POD_HALF := Vector3(12.0, 17.5, 9.0)
## Montée ou descente entre le sol et `hover_height` (m/s).
const CLIMB_SPEED := 4.0

## Configuration de départ : en vol (au-dessus de son point) ou posé.
@export var in_flight: bool = false:
	set(value):
		in_flight = value
		if is_node_ready() and not _steering:
			_place(value)
## Objectifs remplis une fois en vol stationnaire, une fois reposé ("" :
## aucun).
@export var takeoff_objective: StringName = &""
@export var landing_objective: StringName = &""
## Hauteur du vol stationnaire au-dessus de son point (m).
@export_range(20.0, 200.0, 1.0) var hover_height: float = 40.0:
	set(value):
		hover_height = value
		if is_node_ready():
			_place(in_flight)

var model: PrometheusModel
var _body: StaticBody3D
var _flight: Tween
## Manœuvre en cours de lancement : `in_flight` ne replace pas le modèle.
var _steering: bool = false


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group(QuickSave.GROUP)


func _ready() -> void:
	model = PrometheusModel.new()
	model.name = "Model"
	add_child(model)
	if not Engine.is_editor_hint():
		_build_body()
	_place(in_flight)


## Vrai pendant un décollage ou un atterrissage.
func is_moving() -> bool:
	return _flight != null and _flight.is_running()


## Décollage : configuration de vol (pieds repliés, nacelles basculées),
## puis montée à `hover_height`. Renvoie faux s'il vole déjà ou manœuvre.
func take_off() -> bool:
	if in_flight or is_moving():
		return false
	_steering = true
	in_flight = true
	_steering = false
	_set_solid(false)
	model.position.y = 0.0
	_flight = create_tween()
	# Il décolle à peine avant de replier son train, puis monte.
	_flight.tween_property(model, "position:y", 6.0, 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_flight.tween_property(model, "flight", 1.0, PrometheusModel.TRANSITION_TIME)
	_flight.tween_property(model, "position:y", hover_height, (hover_height - 6.0) / CLIMB_SPEED).set_trans(Tween.TRANS_SINE)
	_flight.tween_callback(_complete.bind(takeoff_objective))
	return true


## Atterrissage : descente jusqu'à quelques mètres du sol, configuration
## posée (nacelles dressées, pieds déployés), puis posé. Renvoie faux s'il
## est déjà posé ou manœuvre.
func land() -> bool:
	if not in_flight or is_moving():
		return false
	_steering = true
	in_flight = false
	_steering = false
	model.position.y = hover_height
	model.flight = 1.0
	_flight = create_tween()
	_flight.tween_property(model, "position:y", 6.0, (hover_height - 6.0) / CLIMB_SPEED).set_trans(Tween.TRANS_SINE)
	_flight.tween_property(model, "flight", 0.0, PrometheusModel.TRANSITION_TIME)
	_flight.tween_property(model, "position:y", 0.0, 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_flight.tween_callback(_set_solid.bind(true))
	_flight.tween_callback(_complete.bind(landing_objective))
	return true


## Zone de déclenchement (`TriggerZone`, pupitre d'une carte d'essai) :
## décolle s'il est posé, se pose s'il vole ; rien pendant une manœuvre.
func trigger(_zone: Node) -> void:
	if not take_off():
		land()


## Sauvegarde rapide (`QuickSave`) : la configuration visée (une manœuvre
## en cours est rendue achevée).
func save_state() -> Dictionary:
	return {"in_flight": in_flight}


func load_state(data: Dictionary) -> void:
	in_flight = data.get("in_flight", in_flight)
	_place(in_flight)


func _complete(id: StringName) -> void:
	if id != &"":
		EventBus.objective_completed.emit(id)


func _place(flying: bool) -> void:
	if _flight:
		_flight.kill()
		_flight = null
	if model == null:
		return
	model.flight = 1.0 if flying else 0.0
	model.position.y = hover_height if flying else 0.0
	_set_solid(not flying)


func _build_body() -> void:
	_body = StaticBody3D.new()
	_body.name = "Body"
	_body.collision_layer = LAYER_OBSTACLE
	_body.collision_mask = 0
	add_child(_body)
	var boxes := BOXES.duplicate()
	for foot in POD_FEET:
		boxes.append(AABB(Vector3(foot.x - POD_HALF.x, 0.0, foot.y - POD_HALF.z), Vector3(POD_HALF.x * 2.0, POD_HALF.y * 2.0, POD_HALF.z * 2.0)))
	for box: AABB in boxes:
		var shape := CollisionShape3D.new()
		var cube := BoxShape3D.new()
		cube.size = box.size
		shape.shape = cube
		shape.position = box.get_center()
		_body.add_child(shape)


func _set_solid(solid: bool) -> void:
	if _body:
		_body.collision_layer = LAYER_OBSTACLE if solid else 0

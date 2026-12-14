class_name FirstPersonView
extends Camera3D
## Vue subjective d'un opérateur (`first_person_view`, avec un seul
## opérateur sélectionné) : la caméra passe à hauteur de ses yeux, la
## caméra isométrique est suspendue.
##
## Les touches de la caméra (flèches, ZQSD) le dirigent : avant et arrière
## le font marcher (Maj : courir) par la navigation habituelle, gauche et
## droite le font tourner. À l'arrêt, il regarde où regarde la vue. Les
## clics marchent comme d'habitude, visés depuis cette vue.
##
## Retour à la vue isométrique : même touche, sélection changée, ou
## opérateur mort.

## Hauteur des yeux selon la posture (m).
const EYES := {
	SoldierModel.Posture.STANDING: 1.65,
	SoldierModel.Posture.CROUCHED: 1.05,
	SoldierModel.Posture.PRONE: 0.35,
}
## Vitesse de rotation (degrés par seconde) et inclinaison de la vue.
const TURN_SPEED := 120.0
const PITCH := -6.0
## Pas d'un ordre de marche devant l'opérateur, et délai entre deux ordres.
const STEP := 3.0
const ORDER_INTERVAL := 0.2

## Groupe de la vue en cours (une au plus).
const GROUP := &"first_person_view"

var unit: Commando
var yaw: float = 0.0

var _rig: CameraRig
var _rig_camera: Camera3D
var _model: Node3D
var _walking: bool = false
var _order_left: float = 0.0


## Passe en vue subjective sur `target`, ou en sort si elle est active.
## Renvoie la vue créée, ou null.
static func toggle(target: Commando) -> FirstPersonView:
	var active := target.get_tree().get_first_node_in_group(GROUP) as FirstPersonView if target else null
	if active:
		active.leave()
		return null
	if target == null or target.is_dead or not target.is_inside_tree():
		return null
	var view := FirstPersonView.new()
	view.name = "FirstPersonView"
	view.unit = target
	target.get_tree().current_scene.add_child(view)
	return view


func _ready() -> void:
	add_to_group(GROUP)
	fov = 75.0
	near = 0.05
	far = 800.0
	yaw = unit.rotation.y
	_rig_camera = get_viewport().get_camera_3d()
	_rig = _rig_camera.get_parent() as CameraRig if _rig_camera else null
	if _rig:
		_rig.set_process(false)
		_rig.set_process_unhandled_input(false)
	# Son propre corps cacherait la vue.
	_model = unit.get_node_or_null(^"SoldierModel") as Node3D
	if _model:
		_model.visible = false
	_place()
	make_current()


## Retour à la vue isométrique, centrée sur l'opérateur.
func leave() -> void:
	if _walking and is_instance_valid(unit):
		unit.stop()
	if is_instance_valid(_model):
		_model.visible = true
	if is_instance_valid(_rig):
		_rig.set_process(true)
		_rig.set_process_unhandled_input(true)
		if is_instance_valid(unit):
			_rig.focus_on(unit.global_position)
	if is_instance_valid(_rig_camera):
		_rig_camera.make_current()
	remove_from_group(GROUP)
	queue_free()


func _process(delta: float) -> void:
	if not is_instance_valid(unit) or unit.is_dead or SelectionManager.selected != [unit]:
		leave()
		return
	yaw += Input.get_axis(&"camera_right", &"camera_left") * deg_to_rad(TURN_SPEED) * delta
	var walk := Input.get_axis(&"camera_back", &"camera_forward")
	_order_left -= delta
	if not is_zero_approx(walk):
		if _order_left <= 0.0:
			_order_left = ORDER_INTERVAL
			var direction := Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, -signf(walk))
			unit.move_to(unit.global_position + direction * STEP, Input.is_action_pressed(&"action_variant"))
			_walking = true
	elif _walking:
		_walking = false
		_order_left = 0.0
		unit.stop()
	else:
		# À l'arrêt : l'opérateur regarde où regarde la vue.
		unit.rotation.y = yaw
	_place()


func _place() -> void:
	global_position = unit.global_position + Vector3.UP * float(EYES.get(unit.posture, EYES[SoldierModel.Posture.STANDING]))
	rotation = Vector3(deg_to_rad(PITCH), yaw, 0.0)

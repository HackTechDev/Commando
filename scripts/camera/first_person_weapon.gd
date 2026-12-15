class_name FirstPersonWeapon
extends Node3D
## Arme et mains de l'opérateur à la première personne, devant la caméra
## (enfant de `FirstPersonView`).
##
## L'arme est une copie de celle de son modèle (`SoldierModel`) : elle suit
## donc son équipement, et elle est refaite quand il en change. Les bras
## prennent les couleurs de sa tenue et de ses gants. Elle recule au tir, se
## balance à la marche, et descend hors de l'écran quand il recharge, change
## d'arme ou la met à la bretelle.
##
## Devant un mur, elle recule et se relève, canon vers le haut, pour ne pas
## le traverser à l'écran.

## Place de l'arme devant la caméra (m), et abaissement quand elle est
## rangée.
const REST := Vector3(0.15, -0.17, -0.42)
const LOWERED := 0.45
## En visée : l'arme monte dans l'axe du regard.
const SIGHTED := Vector3(0.0, -0.16, -0.38)
const SMOOTHING := 10.0
## Recul au tir (m) et relèvement du canon (radians), et retour au calme.
const KICK_BACK := 0.06
const KICK_UP := 0.07
const KICK_RECOVERY := 12.0
## Balancement à la marche (m) et sa cadence (radians par mètre).
const SWAY := 0.012
const SWAY_RATE := 4.0
## Mur devant lui : marge gardée au bout du canon (m), recul et relèvement
## (radians) les plus forts, et demi-largeur du faisceau qui le cherche.
const WALL_MARGIN := 0.06
const WALL_PULL := 0.2
const WALL_RAISE := 1.25
const WALL_PROBE := 0.14
const MASK_WALLS := 0b11
## Coudes, en bas de l'écran (repère de l'arme).
const RIGHT_ELBOW := Vector3(0.16, -0.26, 0.34)
const LEFT_ELBOW := Vector3(-0.26, -0.28, 0.2)

var unit: Commando
## En visée (`FirstPersonView`) ; cachée derrière la lunette.
var raised_to_eye: bool = false
var hidden_by_scope: bool = false

var _model: SoldierModel
var _holder: Node3D
## Arme du modèle dont `_holder` montre la copie.
var _source: Node3D
var _lowered: float = 1.0
var _kick: float = 0.0
var _steps: float = 0.0
## Arme relevée devant un mur (0 : en joue, 1 : canon en l'air).
var _raised: float = 0.0
## Du repère de l'arme au bout du canon (m).
var _length: float = 0.6
## 0 : à la hanche, 1 : dans l'axe du regard.
var _sighted: float = 0.0
var _last_position: Vector3


func _ready() -> void:
	_model = unit.get_node_or_null(^"SoldierModel") as SoldierModel
	_last_position = unit.global_position
	EventBus.shot_fired.connect(_on_shot_fired)


func _process(delta: float) -> void:
	if not is_instance_valid(_model):
		return
	if not is_instance_valid(_source) or _source != _model.held_weapon():
		_rebuild()
	var ready_to_show := _model.is_weapon_ready() and not unit.is_reloading() and _holder != null
	_lowered = lerpf(_lowered, 0.0 if ready_to_show else 1.0, 1.0 - exp(-SMOOTHING * delta))
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-KICK_RECOVERY * delta))
	var moved := unit.global_position - _last_position
	_last_position = unit.global_position
	moved.y = 0.0
	# Un saut de position (carte, véhicule) n'est pas un pas.
	if moved.length() < 1.0:
		_steps += moved.length() * SWAY_RATE
	_raised = lerpf(_raised, _wall_raise(), 1.0 - exp(-SMOOTHING * 1.5 * delta))
	_sighted = lerpf(_sighted, 1.0 if raised_to_eye else 0.0, 1.0 - exp(-SMOOTHING * delta))
	var sway := SWAY * (1.0 - _sighted * 0.7)
	visible = _lowered < 0.98 and not hidden_by_scope
	position = REST.lerp(SIGHTED, _sighted) + Vector3(sin(_steps) * sway, -absf(cos(_steps)) * sway - _lowered * LOWERED, _kick * KICK_BACK + _raised * WALL_PULL)
	rotation.x = _kick * KICK_UP - _lowered * 0.6 + _raised * WALL_RAISE


## Relèvement voulu (0 à 1) : le plus petit qui garde le canon en deçà du
## mur devant les yeux.
func _wall_raise() -> float:
	var camera := get_parent() as Node3D
	var reach := _reach(0.0) + WALL_MARGIN
	var space := get_world_3d().direct_space_state
	var free := reach
	for side: float in [-WALL_PROBE, 0.0, WALL_PROBE]:
		var from := camera.global_position
		var to := camera.global_transform * Vector3(REST.x + side, REST.y * 0.5, -reach)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, MASK_WALLS, [unit.get_rid()]))
		if not hit.is_empty():
			free = minf(free, -(camera.global_transform.affine_inverse() * (hit["position"] as Vector3)).z)
	if free >= reach:
		return 0.0
	for step in range(1, 11):
		if _reach(step * 0.1) + WALL_MARGIN <= free:
			return step * 0.1
	return 1.0


## Portée du canon devant les yeux (m), l'arme relevée de `raised`.
func _reach(raised: float) -> float:
	return -REST.z - raised * WALL_PULL + _length * cos(raised * WALL_RAISE)


func _on_shot_fired(shooter: Node3D, _aimed: bool, _hit: bool) -> void:
	if shooter == unit:
		_kick = 1.0


## Refait la copie de l'arme tenue et les bras.
func _rebuild() -> void:
	if _holder:
		_holder.queue_free()
		_holder = null
	_source = _model.held_weapon()
	if _source == null:
		return
	_holder = Node3D.new()
	_holder.name = "Held"
	add_child(_holder)
	var copy := _source.duplicate(0) as Node3D
	copy.transform = Transform3D.IDENTITY
	copy.visible = true
	_holder.add_child(copy)
	_length = 0.0
	for node in copy.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		_length = maxf(_length, -(global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()).position.z)
	var grips := _model.weapon_grips()
	_build_arm(grips[0], LEFT_ELBOW)
	_build_arm(grips[1], RIGHT_ELBOW)
	for node in _holder.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Main gantée sur la poignée `grip`, et avant-bras jusqu'à `elbow`.
func _build_arm(grip: Vector3, elbow: Vector3) -> void:
	var materials := _model.arm_materials()
	var hand := MeshInstance3D.new()
	var palm := BoxMesh.new()
	palm.size = Vector3(0.065, 0.085, 0.09)
	palm.material = materials[1]
	hand.mesh = palm
	hand.position = grip
	_holder.add_child(hand)
	var arm := MeshInstance3D.new()
	var sleeve := CylinderMesh.new()
	sleeve.top_radius = 0.036
	sleeve.bottom_radius = 0.055
	sleeve.height = grip.distance_to(elbow)
	sleeve.radial_segments = 12
	sleeve.material = materials[0]
	arm.mesh = sleeve
	# Axe du cylindre (Y) du coude vers la main.
	arm.transform = Transform3D(Basis(Quaternion(Vector3.UP, (grip - elbow).normalized())), (grip + elbow) * 0.5)
	_holder.add_child(arm)

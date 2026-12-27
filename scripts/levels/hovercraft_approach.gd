class_name HovercraftApproach
extends Node
## Approche de l'aéroglisseur pendant la cinématique d'ouverture filmée en
## jeu (`ShipCinematic`) : au début de la partie, l'engin (`hovercraft`) et
## l'équipe à son bord reculent de `distance` m vers le large ; à
## `drive_at` s, le pilote (`driver`) prend la barre et le ramène à sa
## place de départ, au régime lent si `slow`. Arrivé, le pilote quitte la
## barre, le régime normal revient et le nœud disparaît.
##
## Vaut aussi pour une vedette (`PatrolBoat`) : l'équipage, assis, suit la
## coque ; le pilote déjà à la barre y reste à l'arrivée.
##
## Sans cinématique (option décochée, tests, reprise d'une sauvegarde),
## rien ne bouge.

@export var hovercraft: NodePath
@export var driver: NodePath
@export_range(5.0, 80.0, 1.0, "suffix:m") var distance: float = 30.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var drive_at: float = 6.0
@export var slow: bool = true

## Vrai pendant l'approche (de l'arrivée au large jusqu'à la place).
var is_approaching: bool = false
var _craft: Sabre
## Vrai si le pilote a été mis à la barre par l'approche (il la quitte à
## l'arrivée).
var _seated_pilot: bool = false
var _pilot: Commando
var _goal: Vector3
var _time: float = 0.0
var _driving: bool = false


func _ready() -> void:
	_craft = get_node_or_null(hovercraft) as Sabre
	_pilot = get_node_or_null(driver) as Commando
	if _craft == null or _pilot == null or not IntroCinematic.enabled or QuickSave.is_resuming() or not Settings.intro_cinematic():
		queue_free()
		return
	_wait_for_level.call_deferred()


func _wait_for_level() -> void:
	var node := get_parent()
	while node and not node is LevelRoot:
		node = node.get_parent()
	var level := node as LevelRoot
	if level and not level.is_level_ready:
		await level.level_ready
	if is_inside_tree():
		begin()


## Recul au large : l'engin et ceux qui sont à son bord.
func begin() -> void:
	if is_approaching:
		return
	is_approaching = true
	_goal = _craft.global_position
	var back := _craft.global_basis.z.normalized() * distance
	back.y = 0.0
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and unit.riding == null and _craft is Hovercraft and (_craft as Hovercraft).is_aboard(unit.global_position):
			unit.global_position += back
	_craft.global_position += back
	EventBus.navigation_obstacle_moved.emit()


func _physics_process(delta: float) -> void:
	if not is_approaching:
		return
	_time += delta
	if not _driving:
		if _time < drive_at:
			return
		_driving = true
		if _pilot.is_dead:
			_finish()
			return
		if _craft.driver() != _pilot:
			if not _craft.seat(_pilot, Hovercraft.HELM_SEAT):
				_finish()
				return
			_seated_pilot = true
		if slow and _craft is Hovercraft:
			(_craft as Hovercraft).set_slow(true)
		if _craft.drive_to(_goal) != "":
			_finish()
		return
	if not _craft.is_driving and not (_craft is Hovercraft and (_craft as Hovercraft).is_settling()):
		_finish()


func _finish() -> void:
	is_approaching = false
	if _seated_pilot and is_instance_valid(_pilot) and _craft.seat_of(_pilot) >= 0:
		_craft.dismount(_pilot)
	if slow and _craft is Hovercraft:
		(_craft as Hovercraft).set_slow(false)
	queue_free()

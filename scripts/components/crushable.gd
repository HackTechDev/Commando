class_name Crushable
extends RefCounted
## Obstacles bas qu'un blindé lourd (Viper) écrase en roulant au pas :
## murets (`LowWall`) et caisses (`Climbable` déplaçables, sans personne
## dessus ni à la manœuvre). Ils ne comptent pas dans sa carte de
## navigation (`VehicleNavigation`) : son chemin passe à travers.

## Hauteur maximale d'un muret ou d'une caisse écrasé (m).
const MAX_HEIGHT := 1.5
## Couche des obstacles.
const MASK := 0b10
## Bruit du fracas (m).
const NOISE := 30.0


## Vrai si `node` peut être écrasé tout de suite.
static func can_crush(node: Node) -> bool:
	var wall := node as LowWall
	if wall:
		return not wall.is_broken and wall.height <= MAX_HEIGHT
	var crate := node as Climbable
	if crate:
		return crate.movable and not crate.is_broken and not crate.falling and crate.occupant == null \
			and crate.handler == null and crate.handlers.is_empty() and crate.top_height <= MAX_HEIGHT
	return false


## Tous les obstacles écrasables du niveau de `tree` (pour la carte de
## navigation).
static func all(tree: SceneTree) -> Array[CollisionObject3D]:
	var result: Array[CollisionObject3D] = []
	for group: StringName in [LowWall.GROUP, &"climbables"]:
		for node in tree.get_nodes_in_group(group):
			if can_crush(node):
				result.append(node as CollisionObject3D)
	return result


## Obstacles écrasables qui touchent `box` (repère de `vehicle`).
static func touching(vehicle: Node3D, box: AABB) -> Array[Node]:
	var shape := BoxShape3D.new()
	shape.size = box.size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = vehicle.global_transform * Transform3D(Basis(), box.get_center())
	query.collision_mask = MASK
	var result: Array[Node] = []
	for hit in vehicle.get_world_3d().direct_space_state.intersect_shape(query, 16):
		var node := hit["collider"] as Node
		if node and can_crush(node) and not result.has(node):
			result.append(node)
	return result


## Écrase `node` sous `vehicle` : gravats ou éclats, fracas, bruit.
static func crush(node: Node, vehicle: Node3D) -> void:
	var at := (node as Node3D).global_position
	if node is LowWall:
		(node as LowWall).crush(vehicle.global_position)
	elif node is Climbable:
		var crate := node as Climbable
		crate.take_shot(crate.toughness() + 1.0, at, vehicle.global_position)
	Sfx.play_at(&"fall", at + Vector3.UP * 0.5, 3.0)
	EventBus.noise_emitted.emit(at, NOISE, &"distraction")

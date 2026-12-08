@tool
class_name Reef
extends Node3D
## Haut-fond : zone de mer (`size`, x et z) où l'eau ne couvre presque pas
## le fond. Un bateau à tirant d'eau (`PatrolBoat`) n'y passe pas : sa route
## le contourne, et il refuse d'y aller. L'aéroglisseur, sur son coussin
## d'air, le franchit ; les nageurs aussi.
##
## Repère : centré sur l'origine, au niveau du sol. On le voit à son eau
## claire, à ses têtes de roche et à l'écume qui les entoure.

const GROUP := &"reefs"

@export var size := Vector2(40.0, 20.0):
	set(value):
		size = value.max(Vector2(2.0, 2.0))
		_queue_rebuild()
@export var seed: int = 1:
	set(value):
		seed = value
		_queue_rebuild()

var _rebuild_queued: bool = false


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group(GROUP)


func _ready() -> void:
	_build()


## Haut-fond qui couvre `point` (monde), ou null.
static func at(tree: SceneTree, point: Vector3) -> Reef:
	for node in tree.get_nodes_in_group(GROUP):
		var reef := node as Reef
		if reef and reef.covers(point):
			return reef
	return null


func covers(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.y * 0.5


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


func _build() -> void:
	var patch := MeshInstance3D.new()
	patch.name = "Shallows"
	var plane := PlaneMesh.new()
	plane.size = size
	patch.mesh = plane
	var clear := StandardMaterial3D.new()
	clear.albedo_color = Color(0.45, 0.75, 0.72, 0.45)
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	clear.render_priority = 1
	patch.material_override = clear
	patch.position.y = Water.SURFACE + 0.02
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(patch)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color(0.2, 0.2, 0.19)
	rock.roughness = 0.9
	var foam := StandardMaterial3D.new()
	foam.albedo_color = Color(0.92, 0.96, 1.0, 0.6)
	foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foam.render_priority = 2
	for k in maxi(3, int(size.x * size.y / 70.0)):
		var at := Vector3(rng.randf_range(-0.45, 0.45) * size.x, 0.0, rng.randf_range(-0.45, 0.45) * size.y)
		var radius := rng.randf_range(0.5, 1.4)
		var head := MeshInstance3D.new()
		head.name = "Rock"
		var ball := SphereMesh.new()
		ball.radius = radius
		ball.height = radius * 0.9
		ball.radial_segments = 6
		ball.rings = 3
		head.mesh = ball
		head.material_override = rock
		head.position = at + Vector3.UP * (Water.SURFACE - radius * 0.1)
		head.rotation.y = rng.randf() * TAU
		add_child(head)
		var ring := MeshInstance3D.new()
		ring.name = "Foam"
		var disc := CylinderMesh.new()
		disc.top_radius = radius * 1.5
		disc.bottom_radius = radius * 1.5
		disc.height = 0.01
		disc.radial_segments = 10
		ring.mesh = disc
		ring.material_override = foam
		ring.position = at + Vector3.UP * (Water.SURFACE + 0.04)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)

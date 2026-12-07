@tool
class_name SwimExit
extends Area3D
## Exfiltration par l'eau : zone balisée en eau profonde (`Water`). Un
## opérateur qui y arrive à la nage, objectifs remplis, quitte la mission
## (`Commando.evacuate`), comme l'équipage d'une vedette volée
## (`PatrolBoat`) qui y arrive ; quand il ne reste plus d'opérateur sur la carte,
## l'objectif `objective_id` est rempli et la mission réussie.
##
## Avant que les autres objectifs soient remplis, elle ne prend personne
## (`NOT_YET`). Seuls les nageurs l'atteignent : une équipe qui compte un
## non-nageur doit partir autrement.

const CHECK_INTERVAL := 0.3
const NOT_YET := "Exfiltration : objectifs à remplir d'abord"

@export var size := Vector2(8.0, 8.0)
@export var color := Color(1.0, 0.7, 0.15)
@export var objective_id: StringName = &"swim_exit"
## Faux : les opérateurs partent, la mission continue (carte d'essai).
@export var ends_mission: bool = true

## Mission terminée par cette zone.
var is_over: bool = false
var _check_left: float = 0.0


func _ready() -> void:
	_build_marking()
	if Engine.is_editor_hint():
		set_physics_process(false)
		return
	collision_layer = 0
	# Couche des unités du joueur.
	collision_mask = 0b100
	monitorable = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 4.0, size.y)
	shape.shape = box
	add_child(shape)


func _physics_process(delta: float) -> void:
	if is_over:
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var left := false
	for body in get_overlapping_bodies():
		var unit := body as Commando
		if unit == null or unit.is_dead or unit.is_evacuated or not unit.is_swimming():
			continue
		if not can_leave():
			unit.flash_message(NOT_YET)
			continue
		unit.evacuate()
		left = true
	# Vedette volée (`PatrolBoat`) arrivée dans la zone avec du monde à
	# bord : son objectif est rempli, son équipage part avec elle.
	for node in get_tree().get_nodes_in_group(Sabre.GROUP):
		var boat := node as PatrolBoat
		if boat == null or boat.is_wrecked or boat.crew().is_empty() or not contains(boat.global_position):
			continue
		if boat.objective_id != &"":
			EventBus.objective_completed.emit(boat.objective_id)
		if not can_leave():
			boat.crew()[0].flash_message(NOT_YET)
			continue
		boat.stop_driving()
		for unit in boat.crew():
			boat.release(unit)
			unit.evacuate()
			left = true
	if left and remaining() == 0:
		is_over = true
		if objective_id != &"":
			EventBus.objective_completed.emit(objective_id)
		if ends_mission:
			EventBus.mission_ended.emit(true, "RÉUSSITE — équipe exfiltrée par l'eau")


## Vrai si `point` est dans la zone (à plat).
func contains(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.y * 0.5


## Vrai quand les autres objectifs de la mission sont remplis.
func can_leave() -> bool:
	var objectives := get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	return objectives == null or objectives.done_except(String(objective_id))


## Opérateurs encore sur la carte (en vie, pas encore partis).
func remaining() -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and not unit.is_evacuated:
			count += 1
	return count


## Cadre et nom à la surface, bouées aux coins.
func _build_marking() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color, 0.85)
	# Par-dessus l'eau, transparente elle aussi.
	material.render_priority = 1
	var surface := Water.SURFACE
	var band := 0.18
	for side: Vector4 in [Vector4(0, -1, 1, 0), Vector4(0, 1, 1, 0), Vector4(-1, 0, 0, 1), Vector4(1, 0, 0, 1)]:
		var strip := PlaneMesh.new()
		strip.size = Vector2(size.x if side.z > 0.0 else band, size.y if side.w > 0.0 else band)
		var edge := MeshInstance3D.new()
		edge.mesh = strip
		edge.material_override = material
		edge.position = Vector3(side.x * (size.x - band) * 0.5, surface + 0.1, side.y * (size.y - band) * 0.5)
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(edge)
	var buoy_material := StandardMaterial3D.new()
	buoy_material.albedo_color = color
	buoy_material.roughness = 0.6
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var buoy := MeshInstance3D.new()
		buoy.name = "Buoy"
		var ball := SphereMesh.new()
		ball.radius = 0.22
		ball.height = 0.44
		buoy.mesh = ball
		buoy.material_override = buoy_material
		buoy.position = Vector3(corner.x * size.x * 0.5, surface + 0.08, corner.y * size.y * 0.5)
		add_child(buoy)
	var label := Label3D.new()
	label.name = "Label"
	label.text = "EXFILTRATION"
	label.modulate = color
	label.font_size = 96
	label.pixel_size = 0.009
	label.rotation.x = -PI / 2.0
	label.position = Vector3(0.0, surface + 0.1, 0.0)
	label.render_priority = 1
	label.shaded = false
	add_child(label)

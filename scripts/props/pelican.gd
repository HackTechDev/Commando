@tool
class_name Pelican
extends StaticBody3D
## Le Pélican, cargo original à décollage vertical, posé : extérieur
## (`PelicanModel`) et deux ponts aménagés (`PelicanInterior`), praticables à
## pied.
##
## On monte par la porte-rampe arrière (`cargo_open`), au pupitre
## (`TriggerZone` à méta `pelican_action` = "cargo") ; elle n'est praticable
## qu'une fois au sol. Une zone à méta `pelican_objective` remplit l'objectif
## de cet identifiant.
##
## Vue de dessus, avec un opérateur à bord : la coque s'estompe
## (`OcclusionFader`), les hauts de cloisons et plafonds sont retirés, et le
## pont supérieur est caché si l'équipe est en bas (opérateurs sélectionnés
## d'abord). À la première et à la troisième personne, tout reste en place.

const LAYER_FLOOR := 1 << 0
const LAYER_OCCLUDERS := 1 << 1
## Porte-rampe : charnière au seuil arrière, longueur, durée de la manœuvre.
const HINGE := Vector3(0.0, PelicanInterior.LOWER, PelicanModel.BACK)
const RAMP_LENGTH := 6.6
const OPEN_TIME := 5.0
## Opacité retirée à la coque quand un opérateur est à bord.
const ABOARD_FADE := 0.97
const CRATE := preload("res://scenes/props/crate.tscn")
const CHECK_INTERVAL := 0.1

@export_range(0.0, 1.0) var cargo_open: float = 0.0:
	set(value):
		cargo_open = clampf(value, 0.0, 1.0)
		_pose_ramp()

var model: PelicanModel
var interior: PelicanInterior
## Pont supérieur affiché (vue de dessus) ; toujours vrai sans personne à bord.
var upper_shown: bool = true

var _ramp: Node3D
var _ramp_floor: StaticBody3D
var _door_plug: StaticBody3D
var _upper_floor: StaticBody3D
var _tween: Tween
var _check_left: float = 0.0


func _ready() -> void:
	for child in get_children():
		child.free()
	collision_layer = LAYER_OCCLUDERS
	collision_mask = 0
	model = PelicanModel.new()
	model.name = "Model"
	add_child(model)
	interior = PelicanInterior.new()
	interior.name = "Interior"
	interior.set_meta(OcclusionFader.KEEP_META, true)
	add_child(interior)
	interior.build()
	_build_collision()
	_build_floors()
	_build_ramp()
	_build_lights()
	_load_crates()
	_pose_ramp()
	_apply_door(cargo_open >= 1.0)


# --- Construction -----------------------------------------------------------

func _build_collision() -> void:
	for box in interior.solids:
		_add_box(self, box)
	for slope in interior.slopes:
		var shape := _add_box(self, AABB(-(slope[1] as Vector3) * 0.5, slope[1]))
		shape.transform = Transform3D(Basis(Vector3.RIGHT, slope[2]), slope[0])
	var half := PelicanModel.HALF
	var front := PelicanModel.FRONT
	var back := PelicanModel.BACK
	# Ventre, dos, nez, poste de pilotage (dessous et dessus).
	_add_box(self, AABB(Vector3(-half, PelicanModel.BOTTOM, front), Vector3(half * 2.0, 0.65, back - front)))
	_add_box(self, AABB(Vector3(-half, PelicanInterior.CEILING + 0.05, front), Vector3(half * 2.0, 1.1, back - front)))
	_add_box(self, AABB(Vector3(-6.8, 2.2, front - 5.6), Vector3(13.6, 4.4, 5.5)))
	_add_box(self, AABB(Vector3(1.4, 11.1, front - 5.4), Vector3(6.6, 0.4, 5.4)))
	for side: float in [-1.0, 1.0]:
		for z in PelicanModel.THRUSTER_Z:
			var size := PelicanModel.THRUSTER_SIZE
			_add_box(self, AABB(Vector3(side * PelicanModel.THRUSTER_X, PelicanModel.THRUSTER_Y, z) - size * 0.5, size))
			_add_box(self, AABB(Vector3(minf(side * half, side * 11.0), PelicanModel.THRUSTER_Y - 0.8, z - 1.6), Vector3(2.4, 1.6, 3.2)))
		for leg in PelicanModel.LEGS:
			_add_box(self, AABB(Vector3(side * leg.x - 1.1, 0.0, leg.y - 1.7), Vector3(2.2, 2.0, 3.4)))


func _build_floors() -> void:
	var half := PelicanInterior.HALF
	var lower := PelicanInterior.LOWER
	var upper := PelicanInterior.UPPER
	var hold := PelicanInterior.HOLD
	var bridge := PelicanInterior.BRIDGE
	var front := PelicanInterior.FRONT
	var faces := PackedVector3Array()
	_floor(faces, Rect2(-half, front, half * 2.0, PelicanModel.BACK - front), lower)
	_floor_body("LowerFloor", faces)
	faces = PackedVector3Array()
	_floor(faces, Rect2(-half, hold, half * 2.0, bridge - hold), upper)
	for side: float in [-1.0, 1.0]:
		var walk := PelicanInterior.SIDE_WALK
		_floor(faces, Rect2(walk if side > 0.0 else -half, bridge, half - walk, PelicanInterior.SIDE_END - bridge), upper)
		var a := side * PelicanInterior.STAIR_IN
		var b := side * walk
		_quad(faces, Vector3(a, lower, PelicanInterior.STAIR_FOOT), Vector3(b, lower, PelicanInterior.STAIR_FOOT), Vector3(b, upper, bridge), Vector3(a, upper, bridge))
	_floor_body("Walkways", faces)
	faces = PackedVector3Array()
	_floor(faces, Rect2(-half, front, half * 2.0, hold - front), upper)
	_floor(faces, Rect2(PelicanInterior.COCKPIT.x, PelicanInterior.COCKPIT_FRONT, PelicanInterior.COCKPIT.y - PelicanInterior.COCKPIT.x, front - PelicanInterior.COCKPIT_FRONT), upper)
	_upper_floor = _floor_body("UpperFloor", faces)


func _build_ramp() -> void:
	var half := PelicanModel.DOOR_HALF
	var faces := PackedVector3Array()
	var foot := ramp_foot()
	_quad(faces, Vector3(-half, HINGE.y, HINGE.z), Vector3(half, HINGE.y, HINGE.z), Vector3(half, 0.0, foot), Vector3(-half, 0.0, foot))
	_ramp_floor = _floor_body("RampFloor", faces)
	_door_plug = StaticBody3D.new()
	_door_plug.name = "DoorPlug"
	_door_plug.collision_mask = 0
	add_child(_door_plug)
	_add_box(_door_plug, AABB(Vector3(-half, HINGE.y, HINGE.z - 0.3), Vector3(half * 2.0, PelicanModel.DOOR_TOP - HINGE.y, 0.4)))
	# Plateau le long de +Z, strié, bandes de bord.
	_ramp = Node3D.new()
	_ramp.name = "Ramp"
	_ramp.position = HINGE
	interior.add_child(_ramp)
	_slab(Vector3(0, -0.15, RAMP_LENGTH * 0.5), Vector3(half * 2.0, 0.3, RAMP_LENGTH), PelicanModel.HULL_DARK)
	for side: float in [-1.0, 1.0]:
		_slab(Vector3(side * (half - 0.2), 0.01, RAMP_LENGTH * 0.5), Vector3(0.3, 0.04, RAMP_LENGTH), PelicanModel.ORANGE)
	for n in 12:
		_slab(Vector3(0, 0.01, 0.4 + n * 0.52), Vector3(half * 2.0 - 1.0, 0.04, 0.08), PelicanModel.METAL)


func _slab(center: Vector3, size: Vector3, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.75
	box.material = material
	mesh.mesh = box
	mesh.position = center
	_ramp.add_child(mesh)


## Éclairage : soute, couloirs et salles (sans ombres).
func _build_lights() -> void:
	var warm := Color(1.0, 0.87, 0.7)
	var low := PelicanInterior.LOWER + 3.2
	var high := PelicanInterior.UPPER + 2.8
	for light: Array in [
		[Vector3(0, 8.5, 2.0), 14.0, 1.3, warm, true], [Vector3(0, 8.5, 12.0), 14.0, 1.3, warm, true], [Vector3(0, 8.5, 21.0), 14.0, 1.3, warm, true],
		[Vector3(-4.6, low, -11.5), 8.0, 1.6, Color(0.45, 1.0, 0.85), true], [Vector3(4.5, low, -11.5), 8.0, 1.2, warm, true],
		[Vector3(-4.6, low, -22.5), 8.0, 1.4, Color(0.85, 0.95, 1.0), true], [Vector3(4.5, low, -22.5), 8.0, 1.1, warm, true], [Vector3(0, low, -17.0), 9.0, 0.7, warm, true],
		[Vector3(-4.5, high, -9.5), 7.0, 0.9, warm, false], [Vector3(4.5, high, -9.5), 7.0, 0.9, warm, false],
		[Vector3(-4.5, high, -16.5), 7.0, 0.9, warm, false], [Vector3(4.5, high, -16.5), 7.0, 0.9, warm, false],
		[Vector3(-3.2, high, -24.5), 9.0, 1.2, warm, false], [Vector3(4.7, high, -25.5), 8.0, 0.8, Color(0.55, 0.8, 1.0), false],
	]:
		var lamp := OmniLight3D.new()
		lamp.position = light[0]
		lamp.omni_range = light[1]
		lamp.light_energy = light[2]
		lamp.light_color = light[3]
		# Les lampes du pont supérieur s'éteignent avec lui.
		(interior if light[4] else interior.get_node(^"Upper")).add_child(lamp)


## Cargaison : caisses escaladables, en piles, l'allée centrale libre.
func _load_crates() -> void:
	for at: Vector3 in [Vector3(-2.2, 0, 4.0), Vector3(-2.2, 0, 5.25), Vector3(-2.2, 1.2, 4.6), Vector3(2.2, 0, 10.5), Vector3(3.45, 0, 10.5), Vector3(2.2, 0, 11.75),
			Vector3(2.8, 1.2, 10.5), Vector3(-6.6, 0, 11.0), Vector3(-6.6, 0, 12.25), Vector3(-6.6, 0, 13.5), Vector3(-6.6, 1.2, 12.25), Vector3(-2.6, 0, 15.5), Vector3(6.7, 0, 15.5), Vector3(6.7, 0, 16.75)]:
		var crate := CRATE.instantiate() as Node3D
		crate.position = at + Vector3.UP * PelicanInterior.LOWER
		crate.set_meta(OcclusionFader.KEEP_META, true)
		add_child(crate)


# --- Porte-rampe ------------------------------------------------------------

## Bout de la rampe au sol (z).
static func ramp_foot() -> float:
	return HINGE.z + sqrt(RAMP_LENGTH * RAMP_LENGTH - HINGE.y * HINGE.y)


func _pose_ramp() -> void:
	if _ramp:
		_ramp.rotation.x = lerpf(-PI * 0.5, asin(HINGE.y / RAMP_LENGTH), ease(cargo_open, -2.0))


## Rampe praticable (au sol) ou porte fermée ; recalcule la navigation.
func _apply_door(down: bool) -> void:
	_ramp_floor.collision_layer = LAYER_FLOOR if down else 0
	_door_plug.collision_layer = 0 if down else LAYER_OCCLUDERS
	if is_inside_tree() and not Engine.is_editor_hint():
		EventBus.navigation_obstacle_moved.emit()


func ramp_down() -> bool:
	return _ramp_floor != null and _ramp_floor.collision_layer != 0


func open_cargo() -> void:
	_animate(1.0)
	_tween.tween_callback(_apply_door.bind(true))


func close_cargo() -> void:
	_apply_door(false)
	_animate(0.0)


func _animate(goal: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "cargo_open", goal, OPEN_TIME * absf(goal - cargo_open))


func trigger(zone: Node) -> void:
	if zone == null:
		return
	if String(zone.get_meta(&"pelican_action", "")) == "cargo":
		if cargo_open < 0.5:
			open_cargo()
		else:
			close_cargo()
	var id := StringName(zone.get_meta(&"pelican_objective", ""))
	if id != &"":
		EventBus.objective_completed.emit(id)


# --- À bord -----------------------------------------------------------------

## Vrai si `at` (repère du nœud) est à bord.
static func is_aboard(at: Vector3) -> bool:
	if at.y < PelicanInterior.LOWER - 0.5 or at.y > PelicanInterior.CEILING:
		return false
	if absf(at.x) <= PelicanInterior.HALF and at.z >= PelicanInterior.FRONT and at.z <= PelicanModel.BACK:
		return true
	return at.x >= PelicanInterior.COCKPIT.x and at.x <= PelicanInterior.COCKPIT.y \
			and at.z >= PelicanInterior.COCKPIT_FRONT and at.z <= PelicanInterior.FRONT and at.y >= PelicanInterior.UPPER - 0.5


## Opérateurs vivants à bord.
func passengers() -> Array[Commando]:
	var found: Array[Commando] = []
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and is_aboard(to_local(unit.global_position)):
			found.append(unit)
	return found


## Estompage de la coque (`OcclusionFader`).
func occlusion_fade() -> float:
	return ABOARD_FADE if not passengers().is_empty() else OcclusionFader.FADE


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		_update_cutaway()


## Coupe des ponts en vue de dessus.
func _update_cutaway() -> void:
	var aboard := passengers()
	var cut := not aboard.is_empty() and not OcclusionFader.first_person
	var chosen := aboard.filter(func(unit: Commando) -> bool: return unit in SelectionManager.selected)
	if chosen.is_empty():
		chosen = aboard
	upper_shown = not cut or chosen.any(func(unit: Commando) -> bool: return to_local(unit.global_position).y > PelicanInterior.UPPER - 0.6)
	(interior.get_node(^"Upper") as Node3D).visible = upper_shown
	for tops: NodePath in [^"LowerTops", ^"UpperTops"]:
		(interior.get_node(tops) as Node3D).visible = not cut
	model.markings.visible = not cut
	# Pont caché : les clics le traversent.
	_upper_floor.set_meta(OcclusionFader.FADED_META, not upper_shown)


# --- Outils -----------------------------------------------------------------

static func _add_box(body: Node3D, box: AABB) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = box.size
	shape.shape = box_shape
	shape.position = box.get_center()
	body.add_child(shape)
	return shape


func _floor_body(body_name: String, faces: PackedVector3Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = LAYER_FLOOR
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	concave.backface_collision = true
	concave.set_faces(faces)
	shape.shape = concave
	body.add_child(shape)
	add_child(body)
	return body


static func _floor(faces: PackedVector3Array, area: Rect2, y: float) -> void:
	_quad(faces, Vector3(area.position.x, y, area.position.y), Vector3(area.end.x, y, area.position.y), Vector3(area.end.x, y, area.end.y), Vector3(area.position.x, y, area.end.y))


## Quadrilatère d'un sol, face praticable vers le haut.
static func _quad(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for tri: Array in [[a, b, c], [a, c, d]]:
		var p: Vector3 = tri[0]
		var q: Vector3 = tri[1]
		var r: Vector3 = tri[2]
		faces.append_array([p, r, q] if (q - p).cross(r - p).y > 0.0 else [p, q, r])

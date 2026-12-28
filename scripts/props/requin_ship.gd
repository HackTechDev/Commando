@tool
class_name RequinShip
extends Node3D
## Le Requin au mouillage (`RequinModel`, `RequinInterior`) : navire-base de
## l'équipe, catamaran de 185 m. On s'y déplace à pied sur trois niveaux :
##
## - pont principal (`RequinModel.MAIN`) : plage avant, quartiers de
##   l'équipage, soute ;
## - pont de la passerelle (`RequinModel.BRIDGE`) : poste de commandement et
##   salles de l'état-major ;
## - dessus (`RequinModel.TOP`) : toit de la superstructure et pont d'envol,
##   trois aires de pose de convertible.
##
## Deux escaliers dans le couloir transversal, au fond des quartiers
## (`STAIR_Z`) : à tribord du pont principal à la passerelle, à bâbord de la
## passerelle au pont d'envol. Chaque aire de pose est le plateau d'un
## ascenseur (`AircraftLift`) qui descend son appareil dans la soute (trois
## Stingray y sont garés, à poser dans la scène à `LIFT_Z`).
##
## Coupe : quand un opérateur est à l'intérieur, la superstructure et le
## pont d'envol s'effacent (et laissent passer les clics) ; s'il est au pont
## principal, la passerelle aussi.
##
## Repère : celui du modèle (avant vers -Z, origine à la flottaison).

const LAYER_FLOOR := 0b11
const LAYER_SOLID := 0b10
const CHECK_INTERVAL := 0.15
## Escaliers : x du pied et du haut (tribord ; bâbord en miroir), z de l'axe,
## largeur.
const STAIR_FOOT_X := 10.0
const STAIR_HEAD_X := 17.5
const STAIR_Z := 8.4
const STAIR_WIDTH := 2.4
## Ascenseurs : z des centres (x = 0), taille du plateau (x, z).
const LIFT_Z: Array[float] = [28.0, 50.0, 72.0]
const LIFT_SIZE := Vector2(16.0, 18.0)
## Poste de commande d'un ascenseur, dans la soute (x).
const LIFT_POST_X := -10.5
const RAIL := 1.1
const SWIM_MARGIN := 0.8

var model: RequinModel
var interior: RequinInterior
var lifts: Array[AircraftLift] = []

var _bridge_floor: StaticBody3D
var _top_floor: StaticBody3D
var _check_left: float = 0.0
var _cut: int = -1


## Trémie de l'escalier qui part du niveau `side` (+1 : tribord, du pont
## principal ; -1 : bâbord, de la passerelle), en x et z.
static func stair_hole(side: float) -> Rect2:
	var x0 := minf(STAIR_FOOT_X * side, STAIR_HEAD_X * side)
	return Rect2(x0, STAIR_Z - STAIR_WIDTH * 0.5, STAIR_HEAD_X - STAIR_FOOT_X, STAIR_WIDTH)


static func lift_hole(z: float) -> Rect2:
	return Rect2(-LIFT_SIZE.x * 0.5, z - LIFT_SIZE.y * 0.5, LIFT_SIZE.x, LIFT_SIZE.y)


static func top_holes() -> Array[Rect2]:
	var out: Array[Rect2] = [stair_hole(-1.0)]
	for z in LIFT_Z:
		out.append(lift_hole(z))
	return out


func _ready() -> void:
	for child in get_children():
		child.queue_free()
	model = RequinModel.new()
	model.name = "Model"
	model.holes = top_holes()
	add_child(model)
	interior = RequinInterior.new()
	interior.name = "Interior"
	interior.set_meta(OcclusionFader.KEEP_META, true)
	add_child(interior)
	interior.build()
	_build_collisions()
	if Engine.is_editor_hint():
		return
	add_to_group(Water.SWIM_BLOCKERS)
	_build_lights()
	_build_lifts.call_deferred()
	_apply_cut(0)


# --- Collisions -------------------------------------------------------------------

func _build_collisions() -> void:
	var main := _body("MainFloor", LAYER_FLOOR)
	_slab(main, Rect2(-RequinModel.DECK_HALF, -60.0, 2.0 * RequinModel.DECK_HALF, RequinModel.STERN + 60.0), RequinModel.MAIN, 0.6)
	_bridge_floor = _body("BridgeFloor", LAYER_FLOOR)
	var bridge_area := Rect2(-RequinInterior.BRIDGE_HALF - 0.5, RequinInterior.BRIDGE_FRONT - 1.5, 2.0 * RequinInterior.BRIDGE_HALF + 1.0, RequinInterior.HOLD_WALL - RequinInterior.BRIDGE_FRONT + 1.5)
	for rect in RequinModel.split(bridge_area, [stair_hole(1.0)]):
		_slab(_bridge_floor, rect, RequinModel.BRIDGE, 0.3)
	_top_floor = _body("TopFloor", LAYER_FLOOR)
	for rect in RequinModel.split(RequinModel.top_area(), top_holes()):
		_slab(_top_floor, rect, RequinModel.TOP, 0.3)
	# Escaliers : rampes que la navigation suit.
	var stairs := _body("Stairs", LAYER_FLOOR)
	_ramp(stairs, 1.0, RequinModel.MAIN, RequinModel.BRIDGE)
	_ramp(stairs, -1.0, RequinModel.BRIDGE, RequinModel.TOP)
	# Cloisons et meubles.
	var solids := _body("Solids", LAYER_SOLID)
	for box in interior.solids:
		_shape(solids, box.get_center(), box.size)
	# Garde-corps : plage avant, toit et pont d'envol, trémie du haut.
	var rails := _body("Rails", LAYER_SOLID)
	var y := RequinModel.MAIN
	_rail(rails, Vector3(-RequinModel.DECK_HALF, y, -60.0), Vector3(RequinModel.DECK_HALF, y, -60.0))
	for side: float in [-1.0, 1.0]:
		_rail(rails, Vector3(side * RequinModel.DECK_HALF, y, -60.0), Vector3(side * RequinModel.DECK_HALF, y, RequinModel.HOUSE_FRONT))
	y = RequinModel.TOP
	var top := RequinModel.top_area()
	_rail(rails, Vector3(top.position.x, y, top.position.y), Vector3(top.end.x, y, top.position.y))
	_rail(rails, Vector3(top.position.x, y, top.end.y), Vector3(top.end.x, y, top.end.y))
	for side: float in [-1.0, 1.0]:
		_rail(rails, Vector3(side * top.end.x, y, top.position.y), Vector3(side * top.end.x, y, top.end.y))
	var hole := stair_hole(-1.0)
	_rail(rails, Vector3(hole.position.x, y, hole.position.y), Vector3(hole.end.x, y, hole.position.y))
	_rail(rails, Vector3(hole.position.x, y, hole.end.y), Vector3(hole.end.x, y, hole.end.y))
	_rail(rails, Vector3(hole.end.x, y, hole.position.y), Vector3(hole.end.x, y, hole.end.y))
	# Superstructure du toit (pyramide) et coques : obstacles.
	var hull := _body("Hull", LAYER_SOLID)
	var pyramid := RequinModel.PYRAMID
	_shape(hull, Vector3(pyramid.get_center().x, RequinModel.TOP + 2.0, pyramid.get_center().y), Vector3(pyramid.size.x, 4.0, pyramid.size.y))
	for side: float in [-1.0, 1.0]:
		_shape(hull, Vector3(side * RequinModel.HULL_X, (RequinModel.KEEL + RequinModel.MAIN - 0.6) * 0.5, 15.0), Vector3(2.0 * RequinModel.HULL_HALF, RequinModel.MAIN - 0.6 - RequinModel.KEEL, 150.0))
		# Flancs de la superstructure et de la soute (vue, balles).
		_shape(hull, Vector3(side * (RequinModel.DECK_HALF - 0.3), (RequinModel.MAIN + RequinModel.TOP) * 0.5, (RequinModel.HOUSE_FRONT + RequinModel.STERN) * 0.5), Vector3(0.6, RequinModel.TOP - RequinModel.MAIN - 0.4, RequinModel.STERN - RequinModel.HOUSE_FRONT))


func _ramp(body: StaticBody3D, side: float, from_y: float, to_y: float) -> void:
	var run := STAIR_HEAD_X - STAIR_FOOT_X
	var rise := to_y - from_y
	var slope := atan2(rise, run)
	var center := Vector3(side * (STAIR_FOOT_X + STAIR_HEAD_X) * 0.5, (from_y + to_y) * 0.5 - 0.15, STAIR_Z)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(run / cos(slope) + 0.3, 0.3, STAIR_WIDTH)
	shape.shape = box
	shape.transform = Transform3D(Basis(Vector3.BACK, slope * side), center)
	body.add_child(shape)


func _body(body_name: String, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	add_child(body)
	return body


func _shape(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = center
	body.add_child(shape)


## Dalle dont le dessus est à `top`.
func _slab(body: StaticBody3D, area: Rect2, top: float, thickness: float) -> void:
	_shape(body, Vector3(area.get_center().x, top - thickness * 0.5, area.get_center().y), Vector3(area.size.x, thickness, area.size.y))


func _rail(body: StaticBody3D, a: Vector3, b: Vector3) -> void:
	_shape(body, (a + b) * 0.5 + Vector3.UP * RAIL * 0.5, (b - a).abs() + Vector3(0.1, RAIL, 0.1))
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.85, 0.85, 0.82)
	for h: float in [0.55, RAIL]:
		var bar := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = (b - a).abs() + Vector3(0.06, 0.06, 0.06)
		bar.mesh = cube
		bar.material_override = material
		bar.position = (a + b) * 0.5 + Vector3.UP * h
		model.add_child(bar)


# --- Ascenseurs, lumières -------------------------------------------------------------

func _build_lifts() -> void:
	for z in LIFT_Z:
		var lift := AircraftLift.new()
		lift.name = "Lift%d" % (lifts.size() + 1)
		lift.size = LIFT_SIZE
		lift.pad_point = to_global(Vector3(0.0, RequinModel.TOP, z))
		lift.inside_point = to_global(Vector3(0.0, RequinModel.MAIN + AircraftLift.PLATE, z))
		lift.post = to_global(Vector3(LIFT_POST_X, RequinModel.MAIN, z))
		lift.park = lift.post
		add_child(lift)
		lifts.append(lift)


func _build_lights() -> void:
	var main := interior.get_node("Main") as Node3D
	var bridge := interior.get_node("Bridge") as Node3D
	for at: Vector3 in [Vector3(-11, 0, -40), Vector3(-11, 0, -20), Vector3(11, 0, -40), Vector3(11, 0, -22), Vector3(11, 0, -4), Vector3(-11, 0, -4), Vector3(0, 0, 7)]:
		_lamp(main, at + Vector3.UP * (RequinModel.MAIN + 3.6), 12.0)
	for z: float in [20.0, 40.0, 60.0, 80.0]:
		for x: float in [-14.0, 14.0]:
			_lamp(main, Vector3(x, RequinModel.TOP - 1.5, z), 16.0)
	for at: Vector3 in [Vector3(-10, 0, -40), Vector3(10, 0, -40), Vector3(0, 0, -24), Vector3(-11, 0, -6), Vector3(11, 0, -8)]:
		_lamp(bridge, at + Vector3.UP * (RequinModel.BRIDGE + 3.4), 12.0)


func _lamp(parent: Node3D, at: Vector3, reach: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.93, 0.8)
	light.light_energy = 1.1
	light.omni_range = reach
	light.position = at
	parent.add_child(light)


# --- Coupe -----------------------------------------------------------------------

## Vrai si `point` (monde) est à l'intérieur : quartiers, passerelle ou soute.
func is_inside(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) < RequinModel.DECK_HALF - 0.5 and local.z > RequinInterior.MAIN_FRONT - 0.5 and local.z < RequinInterior.HOLD_BACK + 0.5 \
			and local.y > RequinModel.MAIN - 0.6 and local.y < RequinModel.TOP - 0.4


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var level := 0
	var chosen := false
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead or not is_inside(unit.global_position):
			continue
		var selected := unit in SelectionManager.selected
		var here := 2 if to_local(unit.global_position).y > RequinModel.BRIDGE - 0.4 else 1
		# Les opérateurs choisis décident du niveau, sinon le plus haut.
		if selected and not chosen:
			chosen = true
			level = here
		elif selected == chosen:
			level = maxi(level, here)
	# Vue subjective : le navire reste entier.
	_apply_cut(0 if OcclusionFader.first_person else level)


## 0 : vu du dehors ; 1 : coupe au pont principal ; 2 : à la passerelle.
func _apply_cut(level: int) -> void:
	if level == _cut:
		return
	_cut = level
	(model.get_node("Upper") as Node3D).visible = level == 0
	for rail in model.get_children():
		if rail is MeshInstance3D and rail.name != "Hull" and rail.name != "Upper":
			(rail as Node3D).visible = level == 0
	(interior.get_node("Main") as Node3D).visible = level > 0
	(interior.get_node("MainTops") as Node3D).visible = false
	(interior.get_node("Bridge") as Node3D).visible = level == 2
	(interior.get_node("BridgeTops") as Node3D).visible = false
	_top_floor.set_meta(OcclusionFader.FADED_META, level > 0)
	_bridge_floor.set_meta(OcclusionFader.FADED_META, level == 1)


# --- Eau -----------------------------------------------------------------------

## Emprise retirée de la zone de nage : coques et étraves.
func swim_footprint() -> PackedVector2Array:
	var m := SWIM_MARGIN
	var half := RequinModel.HULL_X + RequinModel.HULL_HALF + 1.0 + m
	var inner := RequinModel.HULL_X - RequinModel.HULL_HALF - m
	var points: Array[Vector2] = [
		Vector2(-half, RequinModel.STERN + m), Vector2(half, RequinModel.STERN + m), Vector2(half, -62.0),
		Vector2(RequinModel.HULL_X + 1.0, RequinModel.BOW - m), Vector2(inner, -66.0), Vector2(-inner, -66.0),
		Vector2(-RequinModel.HULL_X - 1.0, RequinModel.BOW - m), Vector2(-half, -62.0),
	]
	var out := PackedVector2Array()
	for p in points:
		var at := to_global(Vector3(p.x, 0.0, p.y))
		out.append(Vector2(at.x, at.z))
	return out

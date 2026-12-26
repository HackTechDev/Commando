@tool
class_name Erebus
extends FlyingShip
## L'Erebus, remorqueur lourd à décollage vertical (`ErebusModel`), posé :
## 122 m de long, nez vers -Z (le modèle, nez vers -X, est tourné d'un quart
## de tour dans la cellule).
##
## Sa coque est solide (boîtes sur la couche des occultants) : on passe sous
## le ventre, entre les quatre jambes, pas à travers. L'intérieur se voit
## (coupe de `ErebusModel`) mais ne se visite pas encore. Vue de dessus,
## posé, la coque est coupée quand elle cacherait un opérateur : sous le
## ventre, au ras du sol (`CUT_GROUND`) ; dans la soute, au-dessus de son
## plancher (`CUT_HOLD`).
##
## Monte-charge ventral (`cargo_open`, pupitre `TriggerZone` à méta
## `erebus_action` = "cargo") : il descend au ras du sol, on y entre de
## plain-pied. Ce qui s'y tient quand il remonte (opérateurs, ennemis) monte
## avec lui et reste dans la soute, figé, jusqu'à ce qu'il redescende. Ni ses
## manœuvres ni le vol ne recalculent la navigation (sur une grande carte, le
## calcul dure plusieurs secondes) : le sol sous le ventre est toujours
## praticable, seuls les pieds des jambes y font des trous.
##
## Vol (`FlyingShip`, méta `erebus_action` = "circuit") : le monte-charge
## remonte, les deux propulseurs latéraux se dressent tuyère vers le sol
## (`ErebusModel.thrust`), il s'élève à la verticale, les recouche pour
## prendre de la vitesse sur ses trois tuyères arrière, fait un grand tour à
## gauche et revient se poser à sa place en les redressant. S'il emportait
## des opérateurs, le monte-charge redescend les déposer. Une zone à méta
## `erebus_objective` remplit l'objectif de cet identifiant.

## Poussière soulevée : rayon au sol, hauteur au-delà de laquelle elle cesse
## (m) ; point d'où souffle l'appareil, au-dessus de ses pieds (m).
const DUST_RADIUS := 45.0
const DUST_HEIGHT := 70.0
const DUST_SOURCE := 4.0
## Hauteur au-dessus du plateau où l'on compte comme dessus (m).
const RIDER_HEIGHT := 2.5
## Coupes de la coque (repère du nœud) : opérateur au sol sous le ventre,
## opérateur monté dans la soute.
const CUT_GROUND := 6.5
const CUT_HOLD := ErebusModel.DECK + 2.4
## Pastille du pupitre de décollage, sur le plateau du monte-charge (z,
## repère du nœud).
const LIFT_CONSOLE := 38.0

var model: ErebusModel

var _dust: Downwash
## Portés par le monte-charge : nœud → [hauteur au-dessus du plateau, mode de
## traitement d'origine]. Restent figés tant qu'il n'est pas redescendu.
var _riders: Dictionary = {}
var _check_left: float = 0.0


func _init() -> void:
	open_time = 8.0
	hover_height = 40.0
	circuit_height = 95.0
	top_speed = 42.0
	accel = 3.0
	brake = 2.5
	leg = 380.0
	turn_radius = 170.0
	spool_time = 5.0
	lift_time = 12.0
	descent_time = 14.0
	tilt_speeds = Vector2(4.0, 26.0)
	tilt_rate = 0.25
	# Au sol, propulseurs couchés.
	parked_tilt = 1.0
	_tilt = 1.0
	engine_volume = Vector2(-18.0, 7.0)
	engine_pitch = Vector2(0.45, 0.9)
	engine_range = 800.0
	engine_noise = 110.0


func _ready() -> void:
	for child in get_children():
		child.free()
	collision_layer = LAYER_OCCLUDERS
	collision_mask = 0
	airframe = Node3D.new()
	airframe.name = "Airframe"
	add_child(airframe)
	model = ErebusModel.new()
	model.name = "Model"
	model.rotation.y = -PI * 0.5
	airframe.add_child(model)
	_build_collision()
	_build_lift_floor()
	_build_lift_console()
	if not Engine.is_editor_hint():
		_build_engine_sound(Vector3(0.0, 20.0, 62.0))
		_dust = Downwash.make(DUST_RADIUS, DUST_HEIGHT)
		add_child(_dust)
	_set_tilt(_tilt)
	_pose_ramp()
	_apply_door(cargo_open >= 1.0)


# --- Construction -----------------------------------------------------------

## Point du modèle (nez vers -X) dans le repère du nœud (nez vers -Z).
static func from_model(at: Vector3) -> Vector3:
	return Vector3(-at.z, at.y, at.x)


## Coque en boîtes : une par tronçon entre deux sections, un peu en retrait
## des flancs chanfreinés ; bloc moteur, jambes, propulseurs couchés.
func _build_collision() -> void:
	var hull: Array = ErebusModel.HULL
	for i in hull.size() - 1:
		var a: Array = hull[i]
		var b: Array = hull[i + 1]
		var half := minf(a[1], b[1]) * 0.9
		var bottom := maxf(a[2], b[2])
		var top := minf(a[3], b[3])
		_add_box(AABB(Vector3(-half, bottom, a[0]), Vector3(half * 2.0, top - bottom, float(b[0]) - float(a[0]))))
	var engines := ErebusModel.ENGINE_RADIUS
	_add_box(AABB(Vector3(-31.0, ErebusModel.ENGINE_Y - engines, 61.0), Vector3(62.0, engines * 2.0, 8.0)))
	for leg: Vector2 in ErebusModel.LEGS:
		var foot := from_model(Vector3(leg.x, 0.0, leg.y))
		_add_box(AABB(foot + Vector3(-1.8, 0.0, -1.8), Vector3(3.6, 8.0, 3.6)))
	var pivot := ErebusModel.POD_PIVOT
	var r := ErebusModel.POD_RADIUS
	for side: float in [-1.0, 1.0]:
		var center := from_model(Vector3(pivot.x, pivot.y, side * pivot.z))
		_add_box(AABB(Vector3(center.x - r, pivot.y - r, pivot.x - ErebusModel.POD_FRONT), Vector3(r * 2.0, r * 2.0, ErebusModel.POD_FRONT + ErebusModel.POD_REAR)))


func _add_box(box: AABB) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	shape.name = "Box"
	var box_shape := BoxShape3D.new()
	box_shape.size = box.size
	shape.shape = box_shape
	shape.position = box.get_center()
	add_child(shape)
	return shape


## Monte-charge : rien à ajouter au sol (il descend au ras du sol) ; deux
## corps vides tiennent la place de la rampe et de son bouchon (`FlyingShip`).
func _build_lift_floor() -> void:
	_ramp_floor = StaticBody3D.new()
	_ramp_floor.name = "LiftFloor"
	_ramp_floor.collision_mask = 0
	add_child(_ramp_floor)
	_door_plug = StaticBody3D.new()
	_door_plug.name = "LiftPlug"
	_door_plug.collision_mask = 0
	add_child(_door_plug)


## État du monte-charge (`ramp_down`), sans recalcul de la navigation.
func _apply_door(down: bool) -> void:
	if _ramp_floor:
		_ramp_floor.collision_layer = LAYER_FLOOR if down else 0


## Coque solide au sol, aucune collision en vol ; la navigation n'est pas
## recalculée (la coque est au-dessus des têtes, sauf les jambes).
func _set_solid(solid: bool) -> void:
	collision_layer = LAYER_OCCLUDERS if solid else 0
	_apply_door(solid and cargo_open >= 1.0)


## Pastille bleue du pupitre de décollage, peinte sur le plateau : elle
## monte et descend avec lui (la zone de la carte reste au sol).
func _build_lift_console() -> void:
	var lift := model.get_node("Lift") as Node3D
	var disc := MeshInstance3D.new()
	disc.name = "ConsoleMark"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.5
	mesh.bottom_radius = 1.5
	mesh.height = 0.04
	mesh.radial_segments = 32
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 0.45, 0.95)
	material.roughness = 0.9
	mesh.material = material
	disc.mesh = mesh
	disc.position = Vector3(LIFT_CONSOLE, ErebusModel.DECK + 0.03, 0.0)
	lift.add_child(disc)


# --- Monte-charge -------------------------------------------------------------

## Hauteur du plateau du monte-charge (repère du nœud).
func lift_top() -> float:
	var travel := ErebusModel.DECK - ErebusModel.LIFT_LOW
	return ErebusModel.DECK - travel * smoothstep(0.0, 1.0, cargo_open)


## Vrai si `at` (repère du nœud) est sur le plateau du monte-charge.
func on_lift(at: Vector3) -> bool:
	var lift := ErebusModel.LIFT
	var top := lift_top()
	return absf(at.x) < lift.z and at.z > lift.x and at.z < lift.y and at.y > top - 0.6 and at.y < top + RIDER_HEIGHT


func _pose_ramp() -> void:
	if model == null:
		return
	model.lift_down = cargo_open
	if _riders.is_empty() or not is_inside_tree():
		return
	var top := lift_top()
	for body: Variant in _riders:
		if is_instance_valid(body):
			var node := body as Node3D
			var at := to_local(node.global_position)
			at.y = top + float(_riders[body][0])
			node.global_position = to_global(at)


## Le monte-charge part : en montant, il prend ce qui est sur le plateau ; en
## descendant, il ramène ce qu'il avait monté, libéré une fois au sol.
func _animate(goal: float) -> void:
	if goal < cargo_open and cargo_open >= 0.99:
		_board()
	super(goal)
	_tween.tween_callback(_lift_stopped.bind(goal))


func _board() -> void:
	var top := lift_top()
	for group: StringName in [&"commandos", Enemy.ALL_GROUP]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as Node3D
			if body == null or _riders.has(body) or not on_lift(to_local(body.global_position) + Vector3.UP * 0.3):
				continue
			if body is Commando:
				(body as Commando).stop()
			_riders[body] = [maxf(to_local(body.global_position).y - top, 0.0), body.process_mode]
			body.process_mode = Node.PROCESS_MODE_DISABLED


func _lift_stopped(goal: float) -> void:
	if goal >= 1.0:
		_unload()


## Rend leur liberté à ceux qu'il portait.
func _unload() -> void:
	for body: Variant in _riders:
		if is_instance_valid(body):
			(body as Node).process_mode = _riders[body][1]
	_riders.clear()


# --- Vol --------------------------------------------------------------------

## Vrai si `at` (repère du nœud) est sous la coque, ou dans son ombre vue de
## dessus.
static func under_hull(at: Vector3) -> bool:
	if at.z < -64.0 or at.z > 70.0:
		return false
	return absf(at.x) < ErebusModel.section(at.z).x + 1.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or model == null:
		return
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		_update_cut()


## Coupe vue de dessus, posé seulement (en vol, on voit le vaisseau entier) :
## au ras du sol si un opérateur est dessous (ceux de la soute se voient
## alors aussi), au-dessus de la soute s'il n'y en a que là.
func _update_cut() -> void:
	var under := false
	var aboard := false
	if flight == Flight.PARKED and not OcclusionFader.first_person:
		for node in get_tree().get_nodes_in_group(&"commandos"):
			var unit := node as Commando
			if unit == null or unit.is_dead:
				continue
			var at := to_local(unit.global_position)
			if _holds(at) or _riders.has(unit):
				aboard = true
			elif under_hull(at) and at.y < CUT_GROUND:
				under = true
	var cut := CUT_GROUND if under else (CUT_HOLD if aboard else INF)
	if cut != model.cut_height:
		model.cut_height = cut


func _holds(at: Vector3) -> bool:
	var hold := ErebusModel.HOLD
	return absf(at.x) < hold.z and at.z > hold.x and at.z < hold.y and at.y > ErebusModel.DECK - 1.5 and at.y < hold.w


## 0 : propulseurs dressés, 1 : couchés vers l'arrière.
func _set_tilt(amount: float) -> void:
	if model:
		model.thrust = 1.0 - amount


func _show_power(delta: float) -> void:
	model.burn = power
	if _dust == null:
		return
	if power > 0.05:
		_dust.update_blow(airframe.global_position + Vector3.UP * DUST_SOURCE, power * model.thrust, delta)
	elif _dust.emitting:
		_dust.stop()


## Zone (`TriggerZone`) atteinte : selon sa méta `erebus_action`, manœuvre du
## monte-charge ("cargo") ou tour de piste ("circuit") ; méta
## `erebus_objective` : objectif rempli.
func trigger(zone: Node) -> void:
	if zone == null:
		return
	var action := String(zone.get_meta(&"erebus_action", ""))
	if action != "" and is_ready():
		if action == "circuit":
			fly_circuit()
		elif action == "cargo":
			toggle_cargo()
	var id := StringName(zone.get_meta(&"erebus_objective", ""))
	if id != &"":
		EventBus.objective_completed.emit(id)


# --- Sauvegarde rapide ------------------------------------------------------

## Ceux que portait le monte-charge sont déposés au sol, sous la soute.
func load_state(data: Dictionary) -> void:
	for body: Variant in _riders:
		if is_instance_valid(body):
			var node := body as Node3D
			var at := to_local(node.global_position)
			at.y = ErebusModel.LIFT_LOW
			node.global_position = to_global(at)
	_unload()
	super(data)

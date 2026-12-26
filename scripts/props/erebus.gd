@tool
class_name Erebus
extends FlyingShip
## L'Erebus, remorqueur lourd à décollage vertical (`ErebusModel`), posé :
## 122 m de long, nez vers -Z (le modèle, nez vers -X, est tourné d'un quart
## de tour dans la cellule).
##
## Sa coque est solide (boîtes sur la couche des occultants) : on passe sous
## le ventre, entre les quatre jambes, pas à travers. La soute se visite à
## pied (le reste de l'intérieur ne se voit qu'en coupe) : plancher,
## établi, caisses, fûts et cage d'ascenseur solides, et sa propre
## navigation (`HoldNav`), petite et recalculée à chaque manœuvre du
## monte-charge. Elle vit hors de la navigation de la carte (nœud
## `ErebusHold`, frère de la `NavigationRegion3D`), dont le calcul dure
## plusieurs secondes sur une grande carte. Vue de dessus,
## posé, la coque est coupée quand elle cacherait un opérateur : sous le
## ventre, au ras du sol (`CUT_GROUND`) ; dans la soute, au-dessus de son
## plancher (`CUT_HOLD`).
##
## Monte-charge ventral (`cargo_open`, pupitre `TriggerZone` à méta
## `erebus_action` = "cargo") : il descend au ras du sol, on y entre de
## plain-pied. Ce qui s'y tient quand il part (opérateurs, ennemis) voyage
## avec lui, figé, et repart à pied à l'arrivée : dans la soute en haut, au
## sol en bas. En haut, son plateau complète le plancher de la soute ; en
## bas, il y laisse un trou. Deux pupitres dans la soute (`HOLD_CARGO`,
## `HOLD_CIRCUIT`, zones de la carte) le manœuvrent et font décoller. Ni ses
## manœuvres ni le vol ne recalculent la navigation de la carte : le sol sous
## le ventre est toujours praticable, seuls les pieds des jambes y font des
## trous.
##
## Vol (`FlyingShip`, méta `erebus_action` = "circuit") : le monte-charge
## remonte, les deux propulseurs latéraux se dressent tuyère vers le sol
## (`ErebusModel.thrust`), il s'élève à la verticale, les recouche pour
## prendre de la vitesse sur ses trois tuyères arrière, fait un grand tour à
## gauche et revient se poser à sa place en les redressant. Ceux de la
## soute sont emportés figés et la retrouvent à l'atterrissage ; le
## monte-charge reste en haut.
##
## Postes de tir (`GUN_STATIONS`) : trois pupitres rouges dans la soute. Un
## opérateur qui s'y tient sert un groupe de tourelles (dessus, flancs,
## dessous) : elles cherchent seules l'ennemi le plus proche dans leur champ
## (`MountedGun`), au sol comme en vol (il reste à son poste, emporté). La
## tourelle tourne autour de son axe ; la visée complète est portée par un
## nœud invisible (`_aims`). Une zone à méta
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
## Pupitres de la soute (repère du nœud, au plancher) : monte-charge
## (jaune, à l'avant), décollage (bleu, au fond).
const HOLD_CARGO := Vector3(-6.0, ErebusModel.DECK, 6.0)
const HOLD_CIRCUIT := Vector3(0.0, ErebusModel.DECK, 44.0)
## Équipements solides de la soute (repère du nœud) : établi, caisses, fûts,
## cage d'ascenseur, glissières du monte-charge.
const HOLD_GEAR: Array[AABB] = [
	AABB(Vector3(14.8, 9.0, 4.5), Vector3(1.6, 2.6, 5.0)),
	AABB(Vector3(-15.7, 9.0, 41.3), Vector3(1.6, 2.4, 3.0)),
	AABB(Vector3(14.9, 9.0, 37.1), Vector3(1.0, 1.3, 5.4)),
	AABB(Vector3(11.2, 9.0, 4.3), Vector3(2.6, 3.0, 2.6)),
	AABB(Vector3(-14.65, 9.0, 7.35), Vector3(0.5, 12.0, 0.5)),
	AABB(Vector3(14.15, 9.0, 7.35), Vector3(0.5, 12.0, 0.5)),
	AABB(Vector3(-14.65, 9.0, 42.15), Vector3(0.5, 12.0, 0.5)),
	AABB(Vector3(14.15, 9.0, 42.15), Vector3(0.5, 12.0, 0.5)),
]
## Postes de tir : nom affiché, pupitre (repère du nœud, au plancher),
## tourelles servies (`ErebusModel.GUN_MOUNTS`).
const GUN_STATIONS := [
	["tourelles du dessus", Vector3(-15.6, ErebusModel.DECK, 16.0), [&"TopFrontL", &"TopFrontR", &"TopRear"]],
	["tourelles des flancs", Vector3(-15.6, ErebusModel.DECK, 27.0), [&"SideFrontL", &"SideFrontR", &"SideRearL", &"SideRearR"]],
	["tourelles du dessous", Vector3(15.6, ErebusModel.DECK, 22.0), [&"BellyFront", &"BellyRear"]],
]
## Distance (horizontale) au pupitre pour le servir (m).
const STATION_REACH := 1.3
## Mitrailleuses lourdes : portée (m), dégâts, rafale, écart, bruit.
const GUN_RANGE := 120.0
const GUN_DAMAGE := 60.0
const GUN_BURST := 8
const GUN_SPREAD := 0.02
const GUN_NOISE := 90.0
## Bouche dans le repère de visée, et hauteur des armes sur la tourelle (m).
const GUN_MUZZLE := Vector3(0.0, 0.0, -4.9)
const GUN_HEIGHT := 1.35
## Champ de tir : abaissement le plus fort des tourelles du dessus, angle
## minimal vers le bas de celles du dessous, vers l'extérieur de celles des
## flancs (cosinus).
const TOP_DEPRESSION := -0.5
const BELLY_DEPRESSION := 0.08
const SIDE_OUTWARD := 0.1

## Couches : sol, occultants.
const LAYER_OBSTACLE := 1 << 1

## Objectif rempli quand plus aucun ennemi de la carte ne tient debout
## (champ de tir de la carte d'essai) ; "" : aucun.
@export var targets_objective: StringName = &""

var model: ErebusModel

var _dust: Downwash
## Portés par le monte-charge : nœud → [hauteur au-dessus du plateau, mode de
## traitement d'origine]. Restent figés tant qu'il n'est pas redescendu.
var _riders: Dictionary = {}
var _check_left: float = 0.0
## Soute praticable (hors de l'éditeur) : nœud racine, navigation, plateau
## du monte-charge en haut, plancher et équipements.
var _hold_root: Node3D
var hold_nav: NavigationRegion3D
var _lift_deck: StaticBody3D
var _hold_bodies: Array[StaticBody3D] = []
## Pastilles des pupitres (cachées sous la coupe).
var _marks: Array[Node3D] = []
## Tourelles : nom → arme (`MountedGun`), nœud de visée ; servant de chaque
## poste (ou null).
var guns: Dictionary = {}
var _aims: Dictionary = {}
var gunners: Array = [null, null, null]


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
		_build_hold.call_deferred()
		_build_guns()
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
	var hold := ErebusModel.HOLD
	for i in hull.size() - 1:
		var a: Array = hull[i]
		var b: Array = hull[i + 1]
		var half := minf(a[1], b[1]) * 0.9
		var bottom := maxf(a[2], b[2])
		var top := minf(a[3], b[3])
		var z0 := float(a[0])
		var z1 := float(b[0])
		# Hors de la soute : un bloc plein.
		for span: Vector2 in [Vector2(z0, minf(z1, hold.x)), Vector2(maxf(z0, hold.y), z1)]:
			if span.y > span.x:
				_add_box(AABB(Vector3(-half, bottom, span.x), Vector3(half * 2.0, top - bottom, span.y - span.x)))
		# Autour de la soute : toit et flancs, pas de ventre (son dessus
		# serait un sol dans la navigation de la carte).
		var inside := Vector2(maxf(z0, hold.x), minf(z1, hold.y))
		if inside.y > inside.x:
			var length := inside.y - inside.x
			half = minf(ErebusModel.section(inside.x).x, ErebusModel.section(inside.y).x) * 0.9
			_add_box(AABB(Vector3(-half, hold.w, inside.x), Vector3(half * 2.0, top - hold.w, length)))
			var wall := hold.z + 0.3
			for side: float in [-1.0, 1.0]:
				var x0 := wall if side > 0.0 else -half
				_add_box(AABB(Vector3(x0, ErebusModel.DECK - 0.3, inside.x), Vector3(half - wall, hold.w - ErebusModel.DECK + 0.3, length)))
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


## Pastilles des pupitres : décollage sur le plateau du monte-charge (elle
## monte et descend avec lui ; la zone de la carte reste au sol), monte-charge
## et décollage dans la soute.
func _build_lift_console() -> void:
	var lift := model.get_node("Lift") as Node3D
	var blue := Color(0.2, 0.45, 0.95)
	_marks.append(_mark(lift, Vector3(LIFT_CONSOLE, ErebusModel.DECK + 0.03, 0.0), blue))
	_marks.append(_mark(airframe, HOLD_CARGO + Vector3.UP * 0.03, Color(0.92, 0.82, 0.2)))
	_marks.append(_mark(airframe, HOLD_CIRCUIT + Vector3.UP * 0.03, blue))
	var red := Color(0.85, 0.18, 0.12)
	for station: Array in GUN_STATIONS:
		var at: Vector3 = station[1]
		_marks.append(_mark(airframe, at + Vector3.UP * 0.03, red))
		# Pupitre contre la paroi, écran rouge.
		var wall := signf(at.x) * (ErebusModel.HOLD.z - 0.1)
		var desk := _mark(airframe, Vector3(wall, at.y + 0.6, at.z), Color(0.3, 0.31, 0.32))
		var box := BoxMesh.new()
		box.size = Vector3(0.6, 1.2, 1.4)
		box.material = (desk.mesh as CylinderMesh).material
		desk.mesh = box
		var screen := _mark(desk, Vector3(-signf(at.x) * 0.31, 0.35, 0.0), red)
		var face := BoxMesh.new()
		face.size = Vector3(0.02, 0.4, 1.0)
		var glow := StandardMaterial3D.new()
		glow.albedo_color = red
		glow.emission_enabled = true
		glow.emission = red
		glow.emission_energy_multiplier = 2.0
		face.material = glow
		screen.mesh = face
		_marks.append(desk)


func _mark(parent: Node3D, at: Vector3, color: Color) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	disc.name = "ConsoleMark"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = 0.04
	mesh.radial_segments = 32
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	mesh.material = material
	disc.mesh = mesh
	disc.position = at
	parent.add_child(disc)
	return disc


# --- Soute ------------------------------------------------------------------

## Soute praticable, hors de la navigation de la carte : à côté de la
## `NavigationRegion3D` qui contient le vaisseau (ou de son parent), à sa
## place. Plancher et équipements dans une navigation à elle.
func _build_hold() -> void:
	var holder := get_parent()
	var region: Node = self
	while region and not region is NavigationRegion3D:
		region = region.get_parent()
	if region and region.get_parent():
		holder = region.get_parent()
	_hold_root = Node3D.new()
	_hold_root.name = "ErebusHold"
	holder.add_child(_hold_root)
	_hold_root.global_transform = global_transform
	hold_nav = NavigationRegion3D.new()
	hold_nav.name = "HoldNav"
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = LAYER_FLOOR | LAYER_OBSTACLE
	mesh.agent_height = 1.75
	mesh.agent_radius = 0.5
	if region is NavigationRegion3D and (region as NavigationRegion3D).navigation_mesh:
		var ground := (region as NavigationRegion3D).navigation_mesh
		mesh.cell_size = ground.cell_size
		mesh.cell_height = ground.cell_height
	hold_nav.navigation_mesh = mesh
	_hold_root.add_child(hold_nav)
	var hold := ErebusModel.HOLD
	var lift := ErebusModel.LIFT
	var deck := ErebusModel.DECK
	var planks := _hold_body("HoldFloor", LAYER_FLOOR)
	# Plancher en quatre bandes autour du puits.
	for box: AABB in [
		AABB(Vector3(-hold.z, deck - 0.3, hold.x), Vector3(hold.z * 2.0, 0.3, lift.x - hold.x)),
		AABB(Vector3(-hold.z, deck - 0.3, lift.y), Vector3(hold.z * 2.0, 0.3, hold.y - lift.y)),
		AABB(Vector3(-hold.z, deck - 0.3, lift.x), Vector3(hold.z - lift.z, 0.3, lift.y - lift.x)),
		AABB(Vector3(lift.z, deck - 0.3, lift.x), Vector3(hold.z - lift.z, 0.3, lift.y - lift.x)),
	]:
		_body_box(planks, box)
	var gear := _hold_body("HoldGear", LAYER_OBSTACLE)
	for box in HOLD_GEAR:
		_body_box(gear, box)
	_lift_deck = _hold_body("LiftDeck", LAYER_FLOOR)
	_body_box(_lift_deck, AABB(Vector3(-lift.z, deck - 0.3, lift.x), Vector3(lift.z * 2.0, 0.3, lift.y - lift.x)))
	_set_deck(cargo_open <= 0.0)
	_rebake_hold()


func _hold_body(body_name: String, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	body.set_meta(&"erebus", self)
	hold_nav.add_child(body)
	_hold_bodies.append(body)
	return body


static func _body_box(body: StaticBody3D, box: AABB) -> void:
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = box.size
	shape.shape = box_shape
	shape.position = box.get_center()
	body.add_child(shape)


## Plateau du monte-charge praticable dans la soute (il est en haut).
func _set_deck(up: bool) -> void:
	if _lift_deck:
		_lift_deck.collision_layer = LAYER_FLOOR if up else 0


## Navigation de la soute recalculée (quelques centièmes de seconde).
func _rebake_hold() -> void:
	if hold_nav and hold_nav.is_inside_tree() and not hold_nav.is_baking():
		hold_nav.bake_navigation_mesh(true)
	elif hold_nav:
		_rebake_hold.call_deferred()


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


## Le monte-charge part : il prend ce qui est sur son plateau, figé pendant
## le trajet, libéré à l'arrivée ; la soute perd son plateau en attendant.
func _animate(goal: float) -> void:
	if not is_equal_approx(goal, cargo_open):
		_board()
	_set_deck(false)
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
	_unload()
	_set_deck(goal <= 0.0)
	_rebake_hold()


## Rend leur liberté à ceux qu'il portait.
func _unload() -> void:
	for body: Variant in _riders:
		if is_instance_valid(body):
			(body as Node).process_mode = _riders[body][1]
	_riders.clear()


# --- Postes de tir ------------------------------------------------------------

## Une arme par tourelle, visée par un nœud invisible à la hauteur des
## armes ; champ de tir selon la place de la tourelle.
func _build_guns() -> void:
	for mount: Array in ErebusModel.GUN_MOUNTS:
		var turret := model.gun_turrets[mount[0]] as Node3D
		var up: Vector3 = mount[2]
		var aim := Node3D.new()
		aim.name = "Aim%s" % mount[0]
		aim.position = turret.position + up * GUN_HEIGHT
		aim.basis = Basis.looking_at(-turret.basis.z, Vector3.UP)
		model.add_child(aim)
		_aims[mount[0]] = aim
		var gun := MountedGun.new(self, aim, GUN_MUZZLE)
		gun.reach = GUN_RANGE
		gun.damage = GUN_DAMAGE
		gun.burst = GUN_BURST
		gun.spread = GUN_SPREAD
		gun.noise = GUN_NOISE
		gun.sound = &"shot"
		gun.excluded = _own_rids
		gun.covers = _gun_covers.bind(mount)
		guns[mount[0]] = gun


## Corps du vaisseau, que ses balles traversent.
func _own_rids() -> Array[RID]:
	var rids: Array[RID] = [get_rid()]
	for body in _hold_bodies:
		rids.append(body.get_rid())
	return rids


## Vrai si la tourelle `mount` peut viser `point` (monde) : au-dessus de
## l'horizon (ou un peu dessous) pour celles du dessus, vers le bas pour
## celles du dessous, de son côté pour celles des flancs.
func _gun_covers(point: Vector3, mount: Array) -> bool:
	var aim := _aims[mount[0]] as Node3D
	var direction := model.global_basis.inverse() * (point - aim.global_position).normalized()
	var up: Vector3 = mount[2]
	var at: Vector3 = mount[1]
	# À la verticale, la visée (`MountedGun`, haut du monde) n'a plus de sens.
	if absf(direction.y) > 0.97:
		return false
	if up.y < 0.0:
		return direction.dot(Vector3.DOWN) > BELLY_DEPRESSION
	if String(mount[0]).begins_with("Side"):
		return direction.z * signf(at.z) > SIDE_OUTWARD
	return direction.y > TOP_DEPRESSION


## Opérateur vivant qui se tient au pupitre `at` (repère du nœud), ou null ;
## en vol aussi (il est emporté à sa place).
func _gunner_at(at: Vector3) -> Commando:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		var local := airframe.to_local(unit.global_position)
		if absf(local.y - at.y) < 1.0 and Vector2(local.x - at.x, local.z - at.z).length() < STATION_REACH:
			return unit
	return null


## Servants des postes, armes, tourelles tournées vers leur visée.
func _update_guns(delta: float) -> void:
	for index in GUN_STATIONS.size():
		var station: Array = GUN_STATIONS[index]
		var unit := _gunner_at(station[1])
		if unit != gunners[index]:
			gunners[index] = unit
			if unit:
				EventBus.radio_message.emit("%s : « Aux %s. »" % [unit.display_name, station[0]])
		for name: StringName in station[2]:
			(guns[name] as MountedGun).update(delta, unit != null)
	for mount: Array in ErebusModel.GUN_MOUNTS:
		_turn_turret(mount)


## La tourelle tourne autour de son axe vers la visée (sans se cabrer).
func _turn_turret(mount: Array) -> void:
	var turret := model.gun_turrets[mount[0]] as Node3D
	var up: Vector3 = mount[2]
	var forward := -(_aims[mount[0]] as Node3D).basis.z
	forward -= up * forward.dot(up)
	if forward.length_squared() < 0.0001:
		return
	var z := -forward.normalized()
	turret.basis = Basis(up.cross(z), up, z)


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
		_watch_targets()


## Plus d'ennemi debout : `targets_objective` rempli, une fois.
func _watch_targets() -> void:
	if targets_objective == &"":
		return
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy and not enemy.is_dead:
			return
	EventBus.objective_completed.emit(targets_objective)
	targets_objective = &""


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
	for mark in _marks:
		mark.visible = to_local(mark.global_position).y < cut
	# Coupée au ras du sol, la soute laisse passer les clics vers le sol.
	for body in _hold_bodies:
		body.set_meta(OcclusionFader.FADED_META, under)


func _holds(at: Vector3) -> bool:
	var hold := ErebusModel.HOLD
	return absf(at.x) < hold.z and at.z > hold.x and at.z < hold.y and at.y > ErebusModel.DECK - 1.5 and at.y < hold.w


## En vol, la navigation de la soute est coupée (ceux qui y sont sont
## emportés, figés).
func _tick(delta: float) -> void:
	if hold_nav and hold_nav.enabled == is_flying():
		hold_nav.enabled = not is_flying()
	if not guns.is_empty():
		_update_guns(delta)


## Posé : comme `FlyingShip`, mais le monte-charge reste en haut (ceux de la
## soute repartent à pied).
func _land() -> void:
	airframe.transform = Transform3D.IDENTITY
	flight = Flight.PARKED
	_grace_left = LANDING_GRACE
	_set_solid(true)
	var travelled := _carried.keys().any(func(node: Variant) -> bool: return is_instance_valid(node) and node is Commando)
	_release()
	if travelled:
		EventBus.radio_message.emit("Pilote : « Posé. Le monte-charge est à votre disposition. »")
		if flight_objective != &"":
			EventBus.objective_completed.emit(flight_objective)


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

## Le monte-charge reprend sa place, sans personne à porter ; la soute suit.
func load_state(data: Dictionary) -> void:
	_unload()
	super(data)
	_set_deck(cargo_open <= 0.0)
	_rebake_hold()

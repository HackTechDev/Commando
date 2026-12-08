@tool
class_name Hovercraft
extends Sabre
## Grand aéroglisseur de débarquement (`HovercraftModel`) : un véhicule sur
## lequel on marche. À l'arrêt, rampe abaissée, son pont, ses escaliers et
## son hélipont sont des sols (la navigation de la carte les suit) : les
## opérateurs montent à pied par la rampe, les véhicules y roulent, un
## hélicoptère se pose sur l'hélipont.
##
## Reprend du `Sabre` l'embarquement (clic droit), le menu de bord, la
## conduite par clic droit avec points de passage, l'arme servie, les phares
## et la sauvegarde. Diffère par :
## - les places : six, dans les deux passerelles (dont le haut s'efface quand
##   on y est) et à la tourelle avant ; on y entre par la porte de la
##   passerelle tribord, côté pont ;
## - la marche : sur terre comme sur l'eau, droit vers le point visé ou en
##   contournant les obstacles (`CraftRoute`). Il relève
##   d'abord sa rampe, puis vire lentement ; à l'arrêt il la rabaisse et la
##   carte refait sa navigation ;
## - la cargaison : tout ce qui est à bord au départ (véhicules, aéronefs
##   posés, opérateurs et ennemis à pied sur le pont) voyage avec lui ; les
##   piétons ne bougent pas pendant le trajet ;
## - les dégâts : ni pneus ni moteur à toucher, les balles ne l'entament
##   presque pas.
## Ni plateau, ni missile, ni 7,62, ni transport aérien, ni VIP.
##
## Repère : l'avant vers -Z, l'origine au sol au milieu de l'engin.

const HOVER_SPEED := 6.0
const HOVER_TURN := 0.35
const HOVER_STRUCTURE := 6000.0
const BULLET_SHARE := 0.02
## Durée de la manœuvre de la rampe (s).
const RAMP_TIME := 2.5
## Sous la rampe, le flanc de la jupe s'arrête à cette distance (m) sous
## elle.
const RAMP_WALL_DROP := 3.0
## Point d'appontage, le long de l'engin (m vers l'avant).
const PAD_SPOT := -8.9
## Recherche de route : rayon de l'engin (m), pas de la grille (m).
const ROUTE_RADIUS := 19.0
const ROUTE_STEP := 10.0
const LAYER_FLOOR := 0b01
const HELM_SEAT := 0
const HOVER_SEAT_ORDER: Array[int] = [0, 2, 5, 3, 4, 1]
## Places de la passerelle tribord, de la passerelle bâbord.
const STARBOARD_SEATS: Array[int] = [0, 2, 5]
const PORT_SEATS: Array[int] = [3, 4]
## Canon de la tourelle avant.
const CANNON_RANGE := 70.0
const CANNON_DAMAGE := 110.0
const CANNON_ARC := 2.4

## Objets emportés pendant le trajet : {node, offset, frozen}.
var _cargo: Array[Dictionary] = []
var _parts: Array[CollisionObject3D] = []
var _floor: StaticBody3D
var _ramp_body: StaticBody3D
var _bow_tween: Tween


func _ready() -> void:
	var craft := HovercraftModel.new()
	craft.name = "Model"
	model = craft
	add_child(model)
	if Engine.is_editor_hint():
		return
	seats.resize(6)
	vip_seats.resize(6)
	missiles = 0
	structure = HOVER_STRUCTURE
	collision_layer = LAYER_OCCLUDERS
	collision_mask = 0
	_build_bodies()
	_gun = MountedGun.new(self, model.gun_pivot, HovercraftModel.MUZZLE)
	_gun.reach = CANNON_RANGE
	_gun.damage = CANNON_DAMAGE
	_gun.burst = 4
	_gun.round_interval = 0.16
	_gun.burst_pause = 1.2
	_gun.spread = GUN_SPREAD
	_gun.noise = GUN_NOISE + 10.0
	_gun.excluded = body_rids
	_gun.covers = _cannon_covers
	_watch_night()
	_build_headlights()


func _craft() -> HovercraftModel:
	return model as HovercraftModel


func _cannon_covers(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(Vector2(local.x, local.z).angle_to(Vector2(0, -1))) <= CANNON_ARC


# --- Corps ----------------------------------------------------------------------

## Boîte (repère du véhicule) de `s0` à `s1` vers l'avant, de `t0` à `t1`
## vers tribord, de `low` à `high`.
static func plan_box(s0: float, s1: float, t0: float, t1: float, low: float, high: float) -> AABB:
	return AABB(Vector3(minf(t0, t1), low, -maxf(s0, s1)), Vector3(absf(t1 - t0), high - low, absf(s1 - s0)))


## Sols (pont, escaliers, hélipont, rampe) et obstacles, pièce par pièce :
## chaque corps porte ses maillages, que l'occlusion estompe à part.
func _build_bodies() -> void:
	var craft := _craft()
	var deck := HovercraftModel.DECK
	var pad := HovercraftModel.PAD
	# Sols.
	var faces := PackedVector3Array()
	var rim := HovercraftModel.outline(HovercraftModel.HULL_INSET, 72)
	for i in rim.size():
		var a := rim[i]
		var b := rim[(i + 1) % rim.size()]
		_floor_tri(faces, Vector3(0, deck, 0), HovercraftModel.at(a.x, a.y, deck), HovercraftModel.at(b.x, b.y, deck))
	for piece in HovercraftModel.pad_pieces():
		for i in range(1, piece.size() - 1):
			_floor_tri(faces, HovercraftModel.at(piece[0].x, piece[0].y, pad), HovercraftModel.at(piece[i].x, piece[i].y, pad), HovercraftModel.at(piece[i + 1].x, piece[i + 1].y, pad))
	for side: float in [1.0, -1.0]:
		_quad(faces, HovercraftModel.at(HovercraftModel.STAIR_FOOT, HovercraftModel.STAIR_IN * side, deck), HovercraftModel.at(HovercraftModel.STAIR_FOOT, HovercraftModel.STAIR_OUT * side, deck),
			HovercraftModel.at(HovercraftModel.STAIR_HEAD, HovercraftModel.STAIR_OUT * side, pad), HovercraftModel.at(HovercraftModel.STAIR_HEAD, HovercraftModel.STAIR_IN * side, pad))
	_floor = _mesh_body("Floor", faces, LAYER_FLOOR)
	var ramp := PackedVector3Array()
	_quad(ramp, HovercraftModel.at(HovercraftModel.RAMP_HINGE - 1.5, -HovercraftModel.RAMP_HALF, deck), HovercraftModel.at(HovercraftModel.RAMP_HINGE - 1.5, HovercraftModel.RAMP_HALF, deck),
		HovercraftModel.at(HovercraftModel.RAMP_HINGE, HovercraftModel.RAMP_HALF, deck), HovercraftModel.at(HovercraftModel.RAMP_HINGE, -HovercraftModel.RAMP_HALF, deck))
	_quad(ramp, HovercraftModel.at(HovercraftModel.RAMP_HINGE, -HovercraftModel.RAMP_HALF, deck), HovercraftModel.at(HovercraftModel.RAMP_HINGE, HovercraftModel.RAMP_HALF, deck),
		HovercraftModel.at(HovercraftModel.RAMP_TIP, HovercraftModel.RAMP_HALF, 0.0), HovercraftModel.at(HovercraftModel.RAMP_TIP, -HovercraftModel.RAMP_HALF, 0.0))
	_ramp_body = _mesh_body("RampFloor", ramp, LAYER_FLOOR)
	# Coque : flanc de la jupe, pavois, entrées d'air, tourelles.
	var walls := PackedVector3Array()
	var skirt := HovercraftModel.outline(0.3, 72)
	for i in skirt.size():
		var a := skirt[i]
		var b := skirt[(i + 1) % skirt.size()]
		# Pas sous la rampe : elle traverse l'étrave.
		var top := deck - 0.05
		if minf(a.x, b.x) > 30.0 and minf(absf(a.y), absf(b.y)) < HovercraftModel.RAMP_HALF + 0.8:
			var slope := (deck - HovercraftModel.RAMP_TIP_HEIGHT) / (HovercraftModel.RAMP_TIP - HovercraftModel.RAMP_HINGE)
			# Bien plus bas que la rampe : l'emprise (horizontale) d'un
			# véhicule qui la gravit dépasse sous elle, vers l'avant.
			top = deck - (maxf(a.x, b.x) - HovercraftModel.RAMP_HINGE) * slope - RAMP_WALL_DROP
			if top < 0.2:
				continue
		_quad(walls, HovercraftModel.at(a.x, a.y, 0.0), HovercraftModel.at(b.x, b.y, 0.0), HovercraftModel.at(b.x, b.y, top), HovercraftModel.at(a.x, a.y, top))
	var coaming := HovercraftModel.outline(1.9, 120)
	for i in coaming.size():
		var a := coaming[i]
		var b := coaming[(i + 1) % coaming.size()]
		if minf(a.x, b.x) > 10.5 and minf(absf(a.y), absf(b.y)) > HovercraftModel.RAMP_HALF + 0.6:
			_quad(walls, HovercraftModel.at(a.x, a.y, deck), HovercraftModel.at(b.x, b.y, deck), HovercraftModel.at(b.x, b.y, deck + 1.1), HovercraftModel.at(a.x, a.y, deck + 1.1))
	var hull := _part("HullBody", [&"Hull", &"Ramp"])
	var shape := CollisionShape3D.new()
	var mesh := ConcavePolygonShape3D.new()
	mesh.backface_collision = true
	mesh.set_faces(walls)
	shape.shape = mesh
	hull.add_child(shape)
	for side: float in [1.0, -1.0]:
		hull.add_box(plan_box(-30.85, -26.35, 5.0 * side, 9.5 * side, deck, deck + 1.3))
		hull.add_box(plan_box(HovercraftModel.TURRET.x - 1.15, HovercraftModel.TURRET.x + 1.15, HovercraftModel.TURRET.y * side - 1.15, HovercraftModel.TURRET.y * side + 1.15, deck, deck + 1.6))
		hull.add_box(plan_box(19.5, 22.1, 7.75 * side, 13.45 * side, deck, deck + 1.0))
		# Roufs.
		var house := _part("HouseR" if side > 0.0 else "HouseL", [&"HouseR", &"RoofR"] if side > 0.0 else [&"HouseL", &"RoofL"])
		var inner := HovercraftModel.HOUSE_IN * side
		var outer := HovercraftModel.HOUSE_OUT * side
		house.add_box(plan_box(HovercraftModel.BRIDGE_BACK, HovercraftModel.BRIDGE_FRONT, inner, outer, deck, deck + HovercraftModel.BRIDGE_HEIGHT))
		house.add_box(plan_box(HovercraftModel.PAD_FRONT, HovercraftModel.BRIDGE_BACK, inner, outer, deck, deck + HovercraftModel.MID_HEIGHT))
		house.add_box(plan_box(HovercraftModel.PAD_BACK, HovercraftModel.PAD_FRONT, inner, outer, deck, pad - HovercraftModel.PAD_THICKNESS))
	# Hélipont (dessous de la dalle) et mât.
	var deck_body := _part("PadBody", [&"Pad"])
	var under := pad - HovercraftModel.PAD_THICKNESS
	deck_body.add_box(plan_box(HovercraftModel.PAD_BACK - 3.0, HovercraftModel.PAD_FRONT, -HovercraftModel.PAD_HALF, HovercraftModel.PAD_HALF, under, pad - 0.06))
	deck_body.add_box(plan_box(HovercraftModel.PAD_FRONT, 3.4, -4.8, 4.8, under, pad - 0.06))
	deck_body.add_box(plan_box(-25.0, -20.0, -3.3, 3.3, pad, pad + 12.0))
	for side: float in [1.0, -1.0]:
		deck_body.add_box(plan_box(-24.6, -18.0, HovercraftModel.PAD_HALF * side, 13.6 * side, under, pad - 0.06))
	# Hélices carénées, nacelles, gouvernails.
	var fans := _part("FanBody", [&"Fans"])
	for side: float in [1.0, -1.0]:
		var across := HovercraftModel.FAN_SIDE * side
		var radius := HovercraftModel.FAN_RADIUS
		fans.add_box(plan_box(HovercraftModel.FAN_AT - 4.4, HovercraftModel.FAN_AT + 1.5, across - radius, across + radius, HovercraftModel.FAN_HEIGHT - radius, HovercraftModel.FAN_HEIGHT + radius))
		fans.add_box(plan_box(HovercraftModel.FAN_AT + 1.5, -26.2, across - 1.05, across + 1.05, deck, HovercraftModel.FAN_HEIGHT + 1.05))


## Quadrilatère en deux triangles, face praticable vers le haut.
func _quad(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_floor_tri(faces, a, b, c)
	_floor_tri(faces, a, c, d)


## Triangle d'un sol : la navigation ne marche que sur les faces dont
## l'avant (sens horaire) regarde vers le haut.
func _floor_tri(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	if (b - a).cross(c - a).y > 0.0:
		faces.append_array([a, c, b])
	else:
		faces.append_array([a, b, c])


## Corps de sol fait de `faces` (triangles).
func _mesh_body(body_name: String, faces: PackedVector3Array, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var mesh := ConcavePolygonShape3D.new()
	mesh.backface_collision = true
	mesh.set_faces(faces)
	shape.shape = mesh
	body.add_child(shape)
	add_child(body)
	_parts.append(body)
	return body


## Corps d'obstacle qui prend sous lui les groupes `groups` du modèle.
func _part(part_name: String, groups: Array) -> VehiclePart:
	var part := VehiclePart.new()
	part.name = part_name
	part.vehicle = self
	part.collision_layer = LAYER_OCCLUDERS
	part.collision_mask = 0
	add_child(part)
	_parts.append(part)
	for group: StringName in groups:
		var node := _craft().parts.get(group) as Node3D
		if node:
			node.get_parent().remove_child(node)
			part.add_child(node)
	return part


func body_rids() -> Array[RID]:
	var rids: Array[RID] = [get_rid()]
	for part in _parts:
		rids.append(part.get_rid())
	return rids


# --- Places ---------------------------------------------------------------------

func _seat_order() -> Array[int]:
	return HOVER_SEAT_ORDER


func _vip_seat_order() -> Array[int]:
	return []


## Places dans le repère du véhicule : aux commandes et à côté dans la
## passerelle tribord, à la tourelle, deux dans la passerelle bâbord, une
## au fond de la passerelle tribord.
static func seat_local(index: int) -> Vector3:
	var deck := HovercraftModel.DECK
	match index:
		HELM_SEAT:
			return HovercraftModel.at(16.7, 9.1, deck)
		GUNNER_SEAT:
			return HovercraftModel.at(HovercraftModel.TURRET.x - 2.0, HovercraftModel.TURRET.y, deck)
		2:
			return HovercraftModel.at(16.7, 10.9, deck)
		3:
			return HovercraftModel.at(16.7, -9.1, deck)
		4:
			return HovercraftModel.at(16.7, -10.9, deck)
	return HovercraftModel.at(13.2, 10.6, deck)


func _seat_point(index: int) -> Vector3:
	return to_global(seat_local(index))


## Debout à son poste. Les cloisons ne le repoussent pas (exceptions de
## collision, levées à la descente).
func _place(unit: Commando, index: int) -> void:
	for part in _parts:
		unit.add_collision_exception_with(part)
	unit.velocity = Vector3.ZERO
	unit.global_position = _seat_point(index)
	unit.global_rotation = Vector3(0.0, global_rotation.y, 0.0)
	unit.posture = SoldierModel.Posture.STANDING
	_show_bridges()


func _carry_crew() -> void:
	for index in seats.size():
		var unit := seats[index]
		if unit:
			unit.global_position = _seat_point(index)
			unit.global_rotation = Vector3(0.0, global_rotation.y, 0.0)
			unit.velocity = Vector3.ZERO


## Haut d'une passerelle effacé tant qu'il y a quelqu'un dedans.
func _show_bridges() -> void:
	_craft().open_roof(1.0, STARBOARD_SEATS.any(func(index: int) -> bool: return seats[index] != null))
	_craft().open_roof(-1.0, PORT_SEATS.any(func(index: int) -> bool: return seats[index] != null))


## Porte de la passerelle tribord, côté pont.
func door_point() -> Vector3:
	return to_global(HovercraftModel.at(HovercraftModel.DOOR_AT, HovercraftModel.HOUSE_IN - 1.6, HovercraftModel.DECK))


func boarding_point(_from: Vector3) -> Vector3:
	return _on_navmesh(door_point())


func request_board(unit: Commando, run: bool) -> bool:
	return not is_wrecked and super(unit, run)


func dismount(unit: Commando) -> bool:
	var index := seat_of(unit)
	if index < 0 or is_driving:
		return false
	seats[index] = null
	if index == GUNNER_SEAT:
		set_gun_firing(false)
	unit.riding = null
	unit.process_mode = Node.PROCESS_MODE_INHERIT
	for part in _parts:
		unit.remove_collision_exception_with(part)
	unit.global_position = _on_navmesh(door_point() + global_basis.z * (index - 2.5) * 0.8)
	unit.velocity = Vector3.ZERO
	_show_bridges()
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint():
		return
	_carry_crew()
	_show_bridges()


# --- Marche ---------------------------------------------------------------------

func _top_speed() -> float:
	return HOVER_SPEED


func _turn_rate() -> float:
	return HOVER_TURN


## Emprise, rampe relevée : jupe, hélices et gouvernails.
func footprint() -> AABB:
	return AABB(Vector3(-17.0, 0.3, -37.4), Vector3(34.0, 26.0, 81.2))


func nav_radius() -> float:
	return 17.0


func half_extent() -> Vector2:
	return Vector2(HovercraftModel.HALF_BEAM, HovercraftModel.HALF_LENGTH)


func vehicle_label() -> String:
	return "Aéroglisseur"


func _headlight_mounts() -> Array[Vector3]:
	return [Vector3(-10.0, HovercraftModel.DECK + 2.2, -19.4), Vector3(10.0, HovercraftModel.DECK + 2.2, -19.4)]


## Vrai si la rampe est abaissée (on monte et on descend à pied).
func ramp_down() -> bool:
	return _craft().ramp_angle <= 0.01


## Vrai si un opérateur, un ennemi ou un véhicule est sur la rampe.
func ramp_occupied() -> bool:
	for group: StringName in [Sabre.GROUP, &"commandos", Enemy.ALL_GROUP]:
		for node in get_tree().get_nodes_in_group(group):
			var thing := node as Node3D
			if thing == null or thing == self:
				continue
			if thing is Commando and (thing as Commando).riding != null:
				continue
			var local := to_local(thing.global_position)
			if -local.z > HovercraftModel.RAMP_HINGE - 0.5 and -local.z < HovercraftModel.RAMP_TIP + 1.0 and absf(local.x) < HovercraftModel.RAMP_HALF + 0.8 and local.y < HovercraftModel.DECK + 1.0:
				return true
	return false


func drive_problem() -> String:
	var problem := super()
	if problem == "" and not is_driving and ramp_down() and ramp_occupied():
		return "quelqu'un sur la rampe"
	return problem


## Route jusqu'à `target`, sur terre comme sur l'eau : droit au but, ou en
## contournant les obstacles (`CraftRoute`).
func _set_path(target: Vector3) -> String:
	target.y = global_position.y
	if global_position.distance_to(target) < 2.0:
		return "trop près"
	var exclude := _route_exclusions()
	var free := func(point: Vector3) -> bool:
		return CraftRoute.disc_clear(self, point, ROUTE_RADIUS, 0.4, 12.0, exclude)
	var route := CraftRoute.find(global_position, target, ROUTE_STEP, free)
	if route.size() < 2:
		return "pas de route"
	_path = route
	_path_index = 1
	_blocked_left = BLOCK_GIVE_UP
	_stuck_left = STUCK_GIVE_UP
	_reverse_left = 0.0
	_maneuvers = 0
	return ""


## Corps à ignorer en cherchant la route : les siens et ceux de ce qui est à
## bord (la cargaison n'est prise en charge qu'au départ).
func _route_exclusions() -> Array[RID]:
	var rids := body_rids()
	for group: StringName in [Sabre.GROUP, Tiltrotor.GROUP]:
		for node in get_tree().get_nodes_in_group(group):
			var thing := node as Node3D
			if thing == null or thing == self or not is_aboard(thing.global_position):
				continue
			if thing is CollisionObject3D:
				rids.append((thing as CollisionObject3D).get_rid())
			for child in thing.find_children("*", "CollisionObject3D", true, false):
				rids.append((child as CollisionObject3D).get_rid())
	return rids


## Au départ : rampe relevée, hélices lancées, cargaison prise en charge.
func _begin_driving() -> void:
	if is_driving:
		return
	super()
	_take_cargo()
	_craft().running = true
	_move_ramp(HovercraftModel.RAMP_UP)


func stop_driving() -> void:
	if not is_driving:
		return
	super()
	_craft().running = false
	_release_cargo()
	_show_bridges()
	_move_ramp(0.0)


## Manœuvre la rampe ; abaissée, elle redevient un sol et la carte refait sa
## navigation.
func _move_ramp(angle: float) -> void:
	if _bow_tween:
		_bow_tween.kill()
	_ramp_body.collision_layer = 0
	_bow_tween = create_tween()
	_bow_tween.tween_property(model, "ramp_angle", angle, RAMP_TIME * absf(_craft().ramp_angle - angle) / HovercraftModel.RAMP_UP)
	if angle <= 0.0:
		_bow_tween.tween_callback(func() -> void:
			_ramp_body.collision_layer = LAYER_FLOOR
			EventBus.navigation_obstacle_moved.emit())


## Point d'appontage (monde) : milieu de l'hélipont.
func pad_spot() -> Vector3:
	return to_global(HovercraftModel.at(PAD_SPOT, 0.0, HovercraftModel.PAD))


## Vrai si `point` (monde) est sur l'hélipont ou au-dessus.
func over_pad(point: Vector3) -> bool:
	var local := to_local(point)
	return local.y > HovercraftModel.PAD - 1.0 and -local.z < HovercraftModel.PAD_FRONT and -local.z > HovercraftModel.PAD_BACK \
			and absf(local.x) < HovercraftModel.PAD_HALF


## Aéroglisseur dont l'hélipont est sous `point` (monde), ou null.
static func with_pad_under(tree: SceneTree, point: Vector3) -> Hovercraft:
	for node in tree.get_nodes_in_group(Sabre.GROUP):
		var craft := node as Hovercraft
		if craft and not craft.is_wrecked and craft.over_pad(point):
			return craft
	return null


## Vrai si `point` (monde) est à bord : au-dessus du pont, dans le contour.
func is_aboard(point: Vector3) -> bool:
	var local := to_local(point)
	return local.y > HovercraftModel.DECK - 1.0 and HovercraftModel.inside(-local.z, local.x, 1.0)


## Tout ce qui est à bord et n'est pas à une place du véhicule.
func _take_cargo() -> void:
	_cargo.clear()
	var tree := get_tree()
	for group: StringName in [Sabre.GROUP, Tiltrotor.GROUP, &"commandos", Enemy.ALL_GROUP]:
		for node in tree.get_nodes_in_group(group):
			var thing := node as Node3D
			if thing == null or thing == self or not is_aboard(thing.global_position):
				continue
			if _cargo.any(func(entry: Dictionary) -> bool: return entry["node"] == thing):
				continue
			var walker := thing is CharacterBody3D
			if thing is Commando and (thing as Commando).riding != null:
				continue
			if walker:
				if thing.has_method(&"stop"):
					thing.call(&"stop")
				thing.process_mode = Node.PROCESS_MODE_DISABLED
			_cargo.append({"node": thing, "offset": global_transform.affine_inverse() * thing.global_transform, "frozen": walker})


func _carry_cargo() -> void:
	for entry in _cargo:
		var thing := entry["node"] as Node3D
		if not is_instance_valid(thing):
			continue
		thing.global_transform = global_transform * (entry["offset"] as Transform3D)
		if thing is Sabre:
			(thing as Sabre)._carry_crew()


func _release_cargo() -> void:
	for entry in _cargo:
		var thing := entry["node"] as Node3D
		if is_instance_valid(thing) and entry["frozen"]:
			thing.process_mode = Node.PROCESS_MODE_INHERIT
	_cargo.clear()


## Corps à ignorer en avançant : les siens et ceux de sa cargaison.
func _own_rids() -> Array[RID]:
	var rids := body_rids()
	for entry in _cargo:
		var thing := entry["node"] as Node3D
		if not is_instance_valid(thing):
			continue
		if thing is CollisionObject3D:
			rids.append((thing as CollisionObject3D).get_rid())
		for child in thing.find_children("*", "CollisionObject3D", true, false):
			rids.append((child as CollisionObject3D).get_rid())
	return rids


## Un pas : rampe d'abord relevée, puis il vire vers le point et avance ; il
## ne passe pas à travers un obstacle.
func _drive(delta: float) -> void:
	if driver() == null or driver().is_dead:
		stop_driving()
		return
	_noise_left -= delta
	if _noise_left <= 0.0:
		_noise_left = NOISE_INTERVAL
		EventBus.noise_emitted.emit(global_position, ENGINE_NOISE * 2.0, &"distraction")
	if _path_index >= _path.size():
		stop_driving()
		return
	if _craft().ramp_angle < HovercraftModel.RAMP_UP - 0.02:
		_carry_cargo()
		return
	var to_next := _path[_path_index] - global_position
	to_next.y = 0.0
	if to_next.length() <= WAYPOINT_REACH + 1.5:
		_path_index += 1
		if _path_index >= _path.size() and not _next_waypoint():
			stop_driving()
		return
	var turn := (-global_basis.z).signed_angle_to(to_next.normalized(), Vector3.UP)
	var sharpness := clampf(absf(turn) / 1.0, 0.0, 1.0)
	var speed := _top_speed() * lerpf(1.0, 0.25, sharpness)
	if _night and not headlights:
		speed *= NIGHT_DARK_SHARE
	if waypoints.is_empty() and _path_index == _path.size() - 1:
		speed = minf(speed, maxf(to_next.length() * 0.6, 1.0))
	var frame := global_transform.rotated_local(Vector3.UP, clampf(turn, -_turn_rate() * delta, _turn_rate() * delta))
	frame.origin += -frame.basis.z * speed * delta
	if VehicleClearance.hits(self, frame, footprint(), _own_rids()):
		_stuck_left -= delta
		if _stuck_left <= 0.0:
			driver().flash_message("Passage bloqué")
			stop_driving()
		return
	_stuck_left = STUCK_GIVE_UP
	global_transform = frame
	_carry_crew()
	_carry_cargo()


# --- Dégâts ---------------------------------------------------------------------

func max_structure() -> float:
	return HOVER_STRUCTURE


func take_shot(damage: float, _at: Vector3, _from: Vector3) -> void:
	if is_wrecked:
		return
	_damage(damage * BULLET_SHARE)


func shields_rider(damage: float, from: Vector3) -> bool:
	if is_wrecked or GameRng.of(self).randf() >= RIDER_COVER:
		return false
	take_shot(damage, global_position, from)
	return true


func blast(at: Vector3, radius: float) -> void:
	if is_wrecked:
		return
	var local := to_local(at)
	var distance := Vector2(maxf(absf(local.x) - HovercraftModel.HALF_BEAM, 0.0), maxf(absf(local.z) - HovercraftModel.HALF_LENGTH, 0.0)).length()
	if distance < radius * 2.0:
		_damage(600.0 * (1.0 - distance / (radius * 2.0)))


func _wreck() -> void:
	if is_wrecked:
		return
	super()
	_show_bridges()


func _set_wreck_look() -> void:
	var char := StandardMaterial3D.new()
	char.albedo_color = Color(0.12, 0.11, 0.1)
	char.roughness = 1.0
	for node in find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = char


func repair_problem() -> String:
	return "trop gros pour une réparation de fortune"


func cover_points(_count: int) -> Array[Vector3]:
	return []


func cover_problem() -> String:
	return "pas d'abri derrière un aéroglisseur"


# --- Ce que l'aéroglisseur ne fait pas ------------------------------------------

func supply_place() -> String:
	return "à la porte de la passerelle"


func supply_point() -> Vector3:
	return boarding_point(global_position)


func has_bed() -> bool:
	return false


func side_gun_of(_unit: Commando) -> int:
	return -1


func missile_problem(_unit: Commando) -> String:
	return "pas de missile"


func bed_problem(_unit: Commando) -> String:
	return "pas de plateau"


func unload_problem() -> String:
	return "pas de plateau"


func load_problem(_aircraft: Tiltrotor) -> String:
	return "un aéroglisseur ne monte pas dans une soute"


func idle_problem() -> String:
	return "pas de ralenti"


func _make_engine_sound() -> EngineSound:
	return EngineSound.new(self, &"diesel", Vector3(0.0, 10.0, 36.0), HOVER_SPEED, 140.0).tune(-4.0, 1.0, 0.7, 1.0)


# --- Sauvegarde -----------------------------------------------------------------

func load_state(data: Dictionary) -> void:
	super(data)
	_release_cargo()
	if _bow_tween:
		_bow_tween.kill()
	_craft().ramp_angle = 0.0
	_ramp_body.collision_layer = LAYER_FLOOR
	_show_bridges()

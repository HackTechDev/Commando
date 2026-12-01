@tool
class_name Prometheus
extends Node3D
## Vaisseau Prometheus (`PrometheusModel`) : posé sur ses pieds au point du
## nœud, ou en vol. 111 m de long, 83 m d'envergure aux nacelles ; posé, nez
## vers -X (l'ouest), tribord -Z.
##
## En jeu :
## - `take_off` bascule en configuration de vol puis monte à `hover_height` ;
##   `land` revient au-dessus du point, se remet dans l'axe, descend et se
##   pose ;
## - `fly_to` / `fly_path` : déplacement en vol (accélération et virages
##   bornés), le nez dans le sens de la marche ; l'assiette suit le mouvement
##   (nez en avant à l'accélération et en croisière, cabré au freinage,
##   inclinaison dans les virages) ;
## - `depart` : décolle s'il le faut, puis s'en va par le bord de la carte
##   (cap `approach_heading`) en prenant de l'altitude, et disparaît ;
##   `arrive` : revient de ce bord et se pose. `start_away` : absent au
##   départ de la mission, il arrive au premier `arrive`.
##
## Posé, il est solide (coque, bas-flancs, plateforme ventrale, nacelles et
## jambes, en boîtes) : on passe sous le ventre (9 m), entre les jambes et la
## plateforme. En vol, plus de collision : il plane au-dessus des têtes.
##
## Zone de déclenchement (`trigger`) : l'action est la métadonnée
## `prometheus_action` de la zone : "toggle" (par défaut : décolle ou se
## pose), "tour" (tour de piste au-dessus de l'aire), "away" (s'en va, ou
## revient s'il est parti).

signal departed
signal arrived

## Collisions (couche des obstacles, comme les murs) : boîtes posées (m,
## repère du modèle).
const LAYER_OBSTACLE := 0b10
const BOXES: Array[AABB] = [
	# Nez, corps (noyau), bas-flancs entre les nacelles, queue.
	AABB(Vector3(-55.7, 9.2, -12.0), Vector3(31.7, 21.0, 24.0)),
	AABB(Vector3(-24.0, 9.2, -15.0), Vector3(72.0, 21.0, 30.0)),
	AABB(Vector3(4.0, 9.2, -24.4), Vector3(20.0, 17.0, 48.8)),
	AABB(Vector3(48.0, 9.2, -10.0), Vector3(7.7, 14.0, 20.0)),
	# Plateforme ventrale descendue.
	AABB(Vector3(-1.0, 0.0, -8.8), Vector3(22.0, 9.2, 17.6)),
]
## Nacelles posées (avec leurs jambes) : centre (x, z) et demi-côtés.
const POD_FEET: Array[Vector2] = [Vector2(-9.8, -33.2), Vector2(-9.8, 33.2), Vector2(36.2, -33.2), Vector2(36.2, 33.2)]
const POD_HALF := Vector3(12.0, 17.5, 9.0)
## Montée ou descente entre le sol et `hover_height` (m/s).
const CLIMB_SPEED := 4.0
## Atterrissage : marge autour des pieds et de la plateforme où personne ne
## doit rester (m).
const CLEAR_MARGIN := 1.0
## Vol : vitesse de croisière (m/s), accélération (m/s²), virage (degrés/s).
const CRUISE_SPEED := 30.0
const ACCEL := 3.0
const TURN_RATE := 18.0
## Point de passage atteint à moins de (m) ; arrêt au dernier.
const WAYPOINT_REACH := 30.0
const STOP_REACH := 0.4
## Assiette (degrés) : nez en avant par m/s² d'accélération, en croisière à
## pleine vitesse, au plus ; inclinaison par (degrés/s × m/s) de virage, au
## plus ; lissage (1/s).
const PITCH_PER_ACCEL := 2.5
const PITCH_CRUISE := 3.0
const PITCH_MAX := 9.0
const BANK_PER_TURN := 0.035
const BANK_MAX := 14.0
const ATTITUDE_SMOOTHING := 2.0
## L'assiette pivote autour du milieu de la coque (repère du modèle).
const ATTITUDE_PIVOT := Vector3(0.0, 20.0, 0.0)
## Départ et arrivée : distance au-delà des limites de la caméra (m), à
## défaut distance au point ; altitude gagnée sur le trajet (m).
const EDGE_MARGIN := 220.0
const EDGE_FALLBACK := 500.0
const EDGE_CLIMB := 80.0
## Tour de piste (action "tour") : points autour du point du nœud (m).
const TOUR: Array[Vector2] = [Vector2(-80.0, 70.0), Vector2(80.0, 70.0), Vector2(80.0, -70.0), Vector2(-80.0, -70.0)]

## Configuration de départ : en vol (au-dessus de son point) ou posé.
@export var in_flight: bool = false:
	set(value):
		in_flight = value
		if is_node_ready() and not _steering:
			_place(value)
## Absent au départ de la mission : il arrive au premier `arrive`.
@export var start_away: bool = false
## Cap du bord de la carte par où il arrive et s'en va (degrés, sens
## trigonométrique vu de dessus, 0 : l'est, +X ; 90 : le nord, -Z).
@export_range(0.0, 360.0, 1.0) var approach_heading: float = 0.0
## Se pose à l'arrivée (sinon reste en vol stationnaire au-dessus du point).
@export var land_on_arrival: bool = true
## Objectifs remplis une fois en vol stationnaire, une fois reposé, une fois
## parti, une fois revenu ("" : aucun).
@export var takeoff_objective: StringName = &""
@export var landing_objective: StringName = &""
@export var departure_objective: StringName = &""
@export var arrival_objective: StringName = &""
## Hauteur du vol stationnaire au-dessus de son point (m).
@export_range(20.0, 200.0, 1.0) var hover_height: float = 40.0:
	set(value):
		hover_height = value
		if is_node_ready():
			_place(in_flight)

var model: PrometheusModel
## Parti par le bord de la carte (invisible).
var away: bool = false
var _body: StaticBody3D
var _flight: Tween
## Manœuvre en cours de lancement : `in_flight` ne replace pas le modèle.
var _steering: bool = false
## Vol (repère du nœud) : position des pieds du modèle, vitesse, cap (0 :
## nez vers -X), assiette (radians).
var _pos := Vector3.ZERO
var _vel := Vector3.ZERO
var _heading: float = 0.0
var _pitch: float = 0.0
var _bank: float = 0.0
var _turn_rate: float = 0.0
## Trajet en cours (points, repère du nœud), cap visé à l'arrêt (NAN :
## aucun), suite une fois arrivé.
var _path: Array[Vector3] = []
var _final_heading: float = NAN
var _then: Callable = Callable()


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group(QuickSave.GROUP)


func _ready() -> void:
	model = PrometheusModel.new()
	model.name = "Model"
	add_child(model)
	if not Engine.is_editor_hint():
		_build_body()
	_place(in_flight)
	if start_away and not Engine.is_editor_hint():
		_vanish()
	set_physics_process(not Engine.is_editor_hint())


## Vrai pendant un décollage, un atterrissage ou un trajet en vol.
func is_moving() -> bool:
	return (_flight != null and _flight.is_running()) or not _path.is_empty() or not is_nan(_final_heading)


## Décollage : configuration de vol (pieds repliés, nacelles basculées),
## puis montée à `hover_height`. Renvoie faux s'il vole déjà, manœuvre ou
## est parti.
func take_off() -> bool:
	if in_flight or is_moving() or away:
		return false
	_steering = true
	in_flight = true
	_steering = false
	_set_solid(false)
	_pos = Vector3.ZERO
	_heading = 0.0
	_flight = create_tween()
	# Il décolle à peine avant de replier son train, puis monte.
	_flight.tween_method(_set_height, 0.0, 6.0, 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_flight.tween_property(model, "flight", 1.0, PrometheusModel.TRANSITION_TIME)
	_flight.tween_method(_set_height, 6.0, hover_height, (hover_height - 6.0) / CLIMB_SPEED).set_trans(Tween.TRANS_SINE)
	_flight.tween_callback(_complete.bind(takeoff_objective))
	return true


## Atterrissage : revient au-dessus de son point s'il en est loin, se remet
## dans l'axe, descend jusqu'à quelques mètres du sol, configuration posée
## (nacelles dressées, pieds déployés), puis posé. Renvoie faux s'il est
## déjà posé, manœuvre ou est parti.
func land() -> bool:
	if not in_flight or is_moving() or away:
		return false
	_fly([Vector3(0.0, hover_height, 0.0)], 0.0, _descend)
	return true


## Vol vers `target` (repère du nœud, hauteur comprise ; au moins
## `hover_height`), puis stationnaire. Renvoie faux s'il n'est pas en vol
## stationnaire.
func fly_to(target: Vector3) -> bool:
	return fly_path([target])


## Vol par les points `points` (repère du nœud), arrêt au dernier.
func fly_path(points: Array[Vector3]) -> bool:
	if not in_flight or is_moving() or away:
		return false
	var safe: Array[Vector3] = []
	for p in points:
		safe.append(Vector3(p.x, maxf(p.y, hover_height), p.z))
	_fly(safe, NAN, Callable())
	return true


## Départ par le bord de la carte : décolle s'il est posé, puis s'en va en
## prenant de l'altitude et disparaît (`departed`). Renvoie faux s'il
## manœuvre ou est déjà parti.
func depart() -> bool:
	if is_moving() or away:
		return false
	if not in_flight:
		take_off()
		_flight.tween_callback(_leave)
	else:
		_leave()
	return true


## Arrivée par le bord de la carte (cap `approach_heading`) : approche en
## descendant, s'arrête au-dessus de son point et se pose si
## `land_on_arrival`. Renvoie faux s'il n'est pas parti.
func arrive() -> bool:
	if not away:
		return false
	away = false
	model.visible = true
	_steering = true
	in_flight = true
	_steering = false
	model.flight = 1.0
	_set_solid(false)
	var edge := _edge_point()
	_pos = edge
	var inward := (Vector3(0.0, hover_height, 0.0) - edge).normalized()
	_vel = inward * CRUISE_SPEED
	_heading = _heading_of(inward)
	_fly([Vector3(0.0, hover_height, 0.0)], 0.0 if land_on_arrival else NAN, _on_arrived)
	return true


## Zone de déclenchement (`TriggerZone`) : action selon la métadonnée
## `prometheus_action` de la zone (voir l'en-tête). Rien pendant une
## manœuvre.
func trigger(zone: Node) -> void:
	if is_moving():
		return
	var action := String(zone.get_meta(&"prometheus_action", "toggle")) if zone else "toggle"
	match action:
		"tour":
			if away:
				return
			if not in_flight:
				take_off()
				_flight.tween_callback(_tour)
			else:
				_tour()
		"away":
			if away:
				arrive()
			else:
				depart()
		_:
			if not take_off():
				land()


## Sauvegarde rapide (`QuickSave`) : la configuration visée (une manœuvre
## en cours est rendue achevée ; un trajet en vol revient au-dessus du
## point).
func save_state() -> Dictionary:
	return {"in_flight": in_flight, "away": away}


func load_state(data: Dictionary) -> void:
	in_flight = data.get("in_flight", in_flight)
	_place(in_flight)
	if data.get("away", false):
		_vanish()


func _physics_process(delta: float) -> void:
	if model == null or away:
		return
	if not _path.is_empty():
		_steer(delta)
	elif not is_nan(_final_heading):
		_align(delta)
	else:
		_vel = Vector3.ZERO
		_turn_rate = 0.0
		# Stationnaire : l'assiette revient à plat.
		if in_flight and not (_flight != null and _flight.is_running()) and (_pitch != 0.0 or _bank != 0.0):
			_attitude(Vector3.ZERO, delta)
			_apply()
		return
	_apply()


## Lance un trajet : points, cap visé à l'arrêt (NAN : garder le sien),
## suite.
func _fly(points: Array[Vector3], final_heading: float, then: Callable) -> void:
	_path = points
	_final_heading = final_heading
	_then = then


## Pilotage vers le prochain point : vitesse visée bornée par la distance qui
## reste (freinage à `ACCEL`), changement de vitesse borné, cap dans le sens
## de la marche.
func _steer(delta: float) -> void:
	var target := _path[0]
	var to_target := target - _pos
	var remaining := to_target.length()
	for k in range(1, _path.size()):
		remaining += _path[k].distance_to(_path[k - 1])
	var last := _path.size() == 1
	if last and to_target.length() < STOP_REACH and _vel.length() < 0.6:
		_pos = target
		_vel = Vector3.ZERO
		_path.clear()
		if is_nan(_final_heading):
			_finish()
		return
	if not last and to_target.length() < WAYPOINT_REACH:
		_path.pop_front()
		return
	var speed := minf(CRUISE_SPEED, sqrt(2.0 * ACCEL * 0.8 * remaining))
	var wanted := to_target.normalized() * speed
	var before := _vel
	_vel = _vel.move_toward(wanted, ACCEL * delta)
	_pos += _vel * delta
	var flat := Vector3(_vel.x, 0.0, _vel.z)
	var old := _heading
	if flat.length() > 4.0:
		_heading = _rotate_toward(_heading, _heading_of(flat), deg_to_rad(TURN_RATE) * delta)
	_turn_rate = angle_difference(old, _heading) / delta
	_attitude((_vel - before) / delta, delta)


## À l'arrêt, se tourne vers `_final_heading`, puis la suite.
func _align(delta: float) -> void:
	_heading = _rotate_toward(_heading, _final_heading, deg_to_rad(TURN_RATE) * 0.6 * delta)
	_turn_rate = 0.0
	_attitude(Vector3.ZERO, delta)
	# Cap atteint et assiette revenue à plat.
	if absf(angle_difference(_heading, _final_heading)) < 0.002 and absf(_pitch) < 0.01 and absf(_bank) < 0.01:
		_heading = _final_heading
		_final_heading = NAN
		_finish()


func _finish() -> void:
	var then := _then
	_then = Callable()
	if then.is_valid():
		then.call()


## Assiette visée d'après l'accélération `accel` (repère du nœud), la
## vitesse et le virage, lissée.
func _attitude(accel: Vector3, delta: float) -> void:
	var forward := _forward()
	var along := accel.dot(forward)
	var speed := Vector3(_vel.x, 0.0, _vel.z).length()
	var pitch := clampf(along * PITCH_PER_ACCEL + PITCH_CRUISE * speed / CRUISE_SPEED, -PITCH_MAX, PITCH_MAX)
	var bank := clampf(rad_to_deg(_turn_rate) * speed * BANK_PER_TURN, -BANK_MAX, BANK_MAX)
	var blend := 1.0 - exp(-ATTITUDE_SMOOTHING * delta)
	# Tourner autour de +Z abaisse le nez (-X) ; autour de +X abaisse bâbord
	# (+Z), côté vers lequel il vire quand le cap augmente.
	_pitch = lerpf(_pitch, deg_to_rad(pitch), blend)
	_bank = lerpf(_bank, deg_to_rad(bank), blend)


## Place le modèle : position, cap, assiette autour du milieu de la coque.
func _apply() -> void:
	var basis := Basis(Vector3.UP, _heading) * Basis(Vector3.BACK, _pitch) * Basis(Vector3.RIGHT, _bank)
	model.transform = Transform3D(basis, _pos + ATTITUDE_PIVOT - basis * ATTITUDE_PIVOT)


func _set_height(y: float) -> void:
	_pos = Vector3(0.0, y, 0.0)
	_apply()


## Nez (-X du modèle) selon le cap.
func _forward() -> Vector3:
	return Vector3(-cos(_heading), 0.0, sin(_heading))


## Cap qui met le nez dans la direction `direction`.
static func _heading_of(direction: Vector3) -> float:
	return atan2(direction.z, -direction.x)


static func _rotate_toward(from: float, to: float, step: float) -> float:
	var diff := angle_difference(from, to)
	return from + clampf(diff, -step, step)


## Descente et pose, une fois au-dessus du point et dans l'axe.
func _descend() -> void:
	_steering = true
	in_flight = false
	_steering = false
	_heading = 0.0
	_pitch = 0.0
	_bank = 0.0
	model.flight = 1.0
	_flight = create_tween()
	_flight.tween_method(_set_height, _pos.y, 6.0, maxf(_pos.y - 6.0, 0.0) / CLIMB_SPEED).set_trans(Tween.TRANS_SINE)
	# Train qui se déploie : ceux qui sont dessous s'écartent.
	_flight.tween_callback(_clear_footprint.bind(false))
	_flight.tween_property(model, "flight", 0.0, PrometheusModel.TRANSITION_TIME)
	_flight.tween_callback(_clear_footprint.bind(false))
	_flight.tween_method(_set_height, 6.0, 0.0, 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_flight.tween_callback(_clear_footprint.bind(true))
	_flight.tween_callback(_set_solid.bind(true))
	_flight.tween_callback(_complete.bind(landing_objective))


func _tour() -> void:
	var points: Array[Vector3] = []
	for p in TOUR:
		points.append(Vector3(p.x, hover_height, p.y))
	points.append(Vector3(0.0, hover_height, 0.0))
	_fly(points, 0.0, Callable())


func _leave() -> void:
	var edge := _edge_point()
	var out := edge - _pos
	# Il prend de la vitesse au-dessus de l'aire, puis monte en s'éloignant.
	var first := _pos + Vector3(out.x, 0.0, out.z).normalized() * 60.0
	_fly([first, edge], NAN, _on_departed)


func _on_departed() -> void:
	_vanish()
	_complete(departure_objective)
	departed.emit()


func _on_arrived() -> void:
	_complete(arrival_objective)
	arrived.emit()
	if land_on_arrival:
		_descend()


## Disparaît (parti par le bord de la carte).
func _vanish() -> void:
	if _flight:
		_flight.kill()
		_flight = null
	_path.clear()
	_final_heading = NAN
	_then = Callable()
	away = true
	_steering = true
	in_flight = true
	_steering = false
	model.visible = false
	_set_solid(false)


## Point de départ ou d'arrivée (repère du nœud) : au-delà des limites de
## la caméra (`CameraRig.bounds`) dans la direction `approach_heading`, en
## altitude.
func _edge_point() -> Vector3:
	var angle := deg_to_rad(approach_heading)
	var direction := Vector3(cos(angle), 0.0, -sin(angle))
	var reach := EDGE_FALLBACK
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var rig := camera.get_parent() as CameraRig if camera else null
	if rig:
		var origin := global_position
		var bounds := rig.bounds
		var far := INF
		for axis in [0, 2]:
			var d: float = direction[axis]
			if absf(d) > 0.001:
				var limit: float = bounds.end[axis] if d > 0.0 else bounds.position[axis]
				far = minf(far, (limit - origin[axis]) / d)
		if far < INF:
			reach = maxf(far, 0.0) + EDGE_MARGIN
	var world := global_basis.inverse() * direction
	return Vector3(world.x, 0.0, world.z).normalized() * reach + Vector3.UP * (hover_height + EDGE_CLIMB)


func _complete(id: StringName) -> void:
	if id != &"":
		EventBus.objective_completed.emit(id)


func _place(flying: bool) -> void:
	if _flight:
		_flight.kill()
		_flight = null
	_path.clear()
	_final_heading = NAN
	_then = Callable()
	if model == null:
		return
	away = false
	model.visible = true
	model.flight = 1.0 if flying else 0.0
	_pos = Vector3(0.0, hover_height if flying else 0.0, 0.0)
	_vel = Vector3.ZERO
	_heading = 0.0
	_pitch = 0.0
	_bank = 0.0
	_apply()
	_set_solid(not flying)


func _build_body() -> void:
	_body = StaticBody3D.new()
	_body.name = "Body"
	_body.collision_layer = LAYER_OBSTACLE
	_body.collision_mask = 0
	add_child(_body)
	var boxes := BOXES.duplicate()
	for foot in POD_FEET:
		boxes.append(AABB(Vector3(foot.x - POD_HALF.x, 0.0, foot.y - POD_HALF.z), Vector3(POD_HALF.x * 2.0, POD_HALF.y * 2.0, POD_HALF.z * 2.0)))
	for box: AABB in boxes:
		var shape := CollisionShape3D.new()
		var cube := BoxShape3D.new()
		cube.size = box.size
		shape.shape = cube
		shape.position = box.get_center()
		_body.add_child(shape)


## Corps solides (posé) ou fantômes (en vol, parti) : au changement, la
## navigation est recalculée (la place des pieds et de la plateforme se
## libère ou se bloque) et les lignes de vue aussi.
func _set_solid(solid: bool) -> void:
	if _body == null:
		return
	var layer := LAYER_OBSTACLE if solid else 0
	if _body.collision_layer == layer:
		return
	_body.collision_layer = layer
	if is_inside_tree() and not Engine.is_editor_hint():
		EventBus.navigation_obstacle_moved.emit()
		EventBus.sight_blockers_changed.emit()


## Emprise au sol posé (boîtes de collision), élargie de `margin`, repère
## du nœud.
func _footprint() -> Array[AABB]:
	var boxes: Array[AABB] = []
	for box: AABB in BOXES:
		boxes.append(box)
	for foot in POD_FEET:
		boxes.append(AABB(Vector3(foot.x - POD_HALF.x, 0.0, foot.y - POD_HALF.z), Vector3(POD_HALF.x * 2.0, POD_HALF.y * 2.0, POD_HALF.z * 2.0)))
	return boxes


## Vrai si `point` (monde) est sous une partie qui touche le sol une fois
## posé (pieds, nacelles, plateforme : boîte qui part du sol).
func footprint_has(point: Vector3) -> bool:
	return _box_under(to_local(point)) != null


func _box_under(local: Vector3) -> Variant:
	for box: AABB in _footprint():
		if box.position.y > 0.5:
			continue
		if local.x > box.position.x - CLEAR_MARGIN and local.x < box.end.x + CLEAR_MARGIN \
				and local.z > box.position.z - CLEAR_MARGIN and local.z < box.end.z + CLEAR_MARGIN:
			return box
	return null


## Point libre le plus proche de `point` (monde) hors de l'emprise au sol.
func clear_point(point: Vector3) -> Vector3:
	var local := to_local(point)
	for attempt in 4:
		var box: Variant = _box_under(local)
		if box == null:
			break
		var b: AABB = box
		var exits := [
			Vector3(b.position.x - CLEAR_MARGIN - 0.5, local.y, local.z),
			Vector3(b.end.x + CLEAR_MARGIN + 0.5, local.y, local.z),
			Vector3(local.x, local.y, b.position.z - CLEAR_MARGIN - 0.5),
			Vector3(local.x, local.y, b.end.z + CLEAR_MARGIN + 0.5),
		]
		var best: Vector3 = exits[0]
		for exit: Vector3 in exits:
			if exit.distance_to(local) < best.distance_to(local):
				best = exit
		local = best
	return to_global(local)


## Avant de se poser : les opérateurs sous un pied ou la plateforme
## s'écartent en courant ; au contact (`force`), ceux qui y sont encore, et
## les ennemis, sont posés à côté.
func _clear_footprint(force: bool) -> void:
	for group: StringName in [&"commandos", Enemy.ALL_GROUP, &"vips"]:
		for node in get_tree().get_nodes_in_group(group):
			var unit := node as Node3D
			if unit == null or not unit.visible or not footprint_has(unit.global_position):
				continue
			var exit := clear_point(unit.global_position)
			if not force and unit is Commando and not (unit as Commando).is_dead:
				(unit as Commando).move_to(exit, true)
			elif force:
				unit.global_position = exit

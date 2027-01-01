@tool
class_name HovercraftPatrol
extends Node3D
## Aéroglisseur ennemi en patrouille côtière (`HovercraftModel`, livrée
## sable). Il fait sa ronde en mer : il rejoint l'un après l'autre les
## points du tracé `patrol_path`, en boucle (tracé fermé) ou en va-et-vient,
## marque une halte de `halt_time` s à chacun, et contourne ce qui barre la
## ligne droite (`CraftRoute` : il reste sur l'eau, à sa taille). Il
## accélère et freine lentement, pivote sur place avant un virage serré.
## Un obstacle qui surgit devant lui (un autre engin) : il cherche une autre
## route, ou attend que le passage se libère.
##
## Placer le nœud au niveau de la mer ; le tracé dans l'eau, assez loin des
## rives pour sa taille (74 × 33 m).
##
## Repère : l'avant vers -Z, l'origine au milieu de l'engin, au niveau de
## la mer.

const GROUP := &"hovercraft_patrols"
## Marche : vitesse de virage (rad/s), accélération et freinage (m/s²),
## part du freinage sur laquelle il compte pour s'arrêter au point, écart
## de cap (rad) au-delà duquel il pivote sur place.
const TURN_RATE := 0.3
const ACCEL := 0.8
const BRAKE := 1.0
const BRAKE_MARGIN := 0.55
const PIVOT_ANGLE := 0.8
## Distance (m) à laquelle un point du tracé est atteint, un coude de la
## route dépassé.
const ARRIVE := 6.0
const BEND_REACH := 10.0
## Recherche de route : rayon de l'engin (m), pas de la grille (m).
const ROUTE_RADIUS := 19.0
const ROUTE_STEP := 10.0
## Devant lui : distance (m) où il regarde si le passage est libre,
## intervalle entre deux coups d'œil (s), attente avant de réessayer une
## route quand il n'y en a pas (s).
const LOOK_AHEAD := 24.0
const LOOK_INTERVAL := 0.8
const RETRY_TIME := 3.0
## Jupe : hauteur gagnée gonflée (m).
const LIFT_HEIGHT := 0.6

@export var patrol_path: Path3D
## Vitesse de croisière (m/s).
@export var speed: float = 5.0
## Halte à chaque point du tracé (s ; 0 : aucune).
@export var halt_time: float = 6.0
@export var hull_number: String = "317"

var model: HovercraftModel
## Point du tracé visé, sens de parcours (va-et-vient), halte restante (s).
var leg: int = 0
var direction: int = 1
var halt_left: float = 0.0
## Vitesse le long du cap (m/s).
var current_speed: float = 0.0
## Route vers le point visé (monde, à plat) et coude suivant.
var _route := PackedVector3Array()
var _route_index: int = 0
var _sea_y: float = 0.0
var _look_left: float = 0.0
var _retry_left: float = 0.0
var _hull: VehiclePart
var _spray: CPUParticles3D


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP)
	add_to_group(QuickSave.GROUP)
	add_to_group(Explosion.VEHICLES_GROUP)


func _ready() -> void:
	model = HovercraftModel.new()
	model.name = "Model"
	model.paint = HovercraftModel.Paint.SAND
	model.hull_number = hull_number
	model.lift_height = LIFT_HEIGHT
	add_child(model)
	# En ronde, rampe relevée.
	model.ramp_angle = HovercraftModel.RAMP_UP
	if Engine.is_editor_hint():
		return
	_sea_y = global_position.y
	_hull = VehiclePart.new()
	_hull.name = "Hull"
	_hull.vehicle = self
	_hull.collision_layer = Tiltrotor.LAYER_OCCLUDERS
	_hull.collision_mask = 0
	add_child(_hull)
	_hull.add_box(EnemyLandingCraft.hull_box())
	_spray = EnemyLandingCraft.make_spray()
	add_child(_spray)
	model.running = true
	_set_lift(1.0)
	leg = _nearest_point()
	_plan_route.call_deferred()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_patrol(delta)


# --- Ronde ----------------------------------------------------------------------

## Points du tracé (monde).
func path_points() -> PackedVector3Array:
	var points := PackedVector3Array()
	if patrol_path == null or patrol_path.curve == null:
		return points
	var curve := patrol_path.curve
	for index in curve.point_count:
		points.append(patrol_path.global_transform * curve.get_point_position(index))
	# Tracé fermé : le dernier point redit le premier.
	if points.size() > 2 and points[0].distance_to(points[points.size() - 1]) < 0.5:
		points.remove_at(points.size() - 1)
	return points


## Vrai si le tracé est une boucle.
func is_loop() -> bool:
	if patrol_path == null or patrol_path.curve == null:
		return false
	var curve := patrol_path.curve
	return curve.point_count > 2 and curve.get_point_position(0).distance_to(curve.get_point_position(curve.point_count - 1)) < 0.5


func _nearest_point() -> int:
	var points := path_points()
	var best := 0
	for index in points.size():
		if _flat(points[index]).distance_to(_flat(global_position)) < _flat(points[best]).distance_to(_flat(global_position)):
			best = index
	return best


func _flat(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)


## Vrai si l'engin tient en `point` (monde) : sur l'eau, rien dans son
## rayon (hors lui-même).
func fits(point: Vector3) -> bool:
	return Water.at(get_tree(), Vector3(point.x, _sea_y, point.z)) != null and CraftRoute.disc_clear(self, point, ROUTE_RADIUS, 0.4, 12.0, [_hull.get_rid()])


## Route vers le point visé ; vide s'il n'y en a pas (il attend).
func _plan_route() -> void:
	var points := path_points()
	_route = PackedVector3Array()
	_route_index = 1
	if points.is_empty():
		return
	var goal := points[clampi(leg, 0, points.size() - 1)]
	goal.y = global_position.y
	var from := Vector3(global_position.x, global_position.y, global_position.z)
	_route = CraftRoute.find(from, goal, ROUTE_STEP, fits)
	if _route.size() < 2:
		_route = PackedVector3Array()
		_retry_left = RETRY_TIME


## Point suivant du tracé : en boucle, ou demi-tour au bout.
func _next_leg() -> void:
	var count := path_points().size()
	if count < 2:
		return
	if is_loop():
		leg = posmod(leg + 1, count)
		return
	if leg + direction < 0 or leg + direction >= count:
		direction = -direction
	leg += direction


func _patrol(delta: float) -> void:
	if halt_left > 0.0:
		halt_left -= delta
		_coast(delta)
		if halt_left <= 0.0:
			_next_leg()
			_plan_route()
		return
	if _route.is_empty():
		_coast(delta)
		_retry_left -= delta
		if _retry_left <= 0.0:
			_plan_route()
		return
	# Un obstacle surgit devant : autre route.
	_look_left -= delta
	if _look_left <= 0.0 and current_speed > 0.5:
		_look_left = LOOK_INTERVAL
		if not CraftRoute.disc_clear(self, global_position - global_basis.z * LOOK_AHEAD, ROUTE_RADIUS * 0.8, 0.4, 12.0, [_hull.get_rid()]):
			current_speed = 0.0
			_plan_route()
			return
	var target := _route[_route_index]
	var to := _flat(target) - _flat(global_position)
	var last := _route_index == _route.size() - 1
	if to.length() <= (ARRIVE if last else BEND_REACH):
		_route_index += 1
		if _route_index >= _route.size():
			_arrive()
		return
	var turn := (-global_basis.z).signed_angle_to(to.normalized(), Vector3.UP)
	var goal := 0.0
	if absf(turn) <= PIVOT_ANGLE:
		goal = speed * lerpf(1.0, 0.4, absf(turn) / PIVOT_ANGLE)
	# Halte au bout : il freine de loin.
	if last and halt_time > 0.0:
		goal = minf(goal, sqrt(2.0 * BRAKE * BRAKE_MARGIN * maxf(_remaining() - ARRIVE, 0.0)) + 0.3)
	current_speed = move_toward(current_speed, goal, (ACCEL if goal > current_speed else BRAKE) * delta)
	rotation.y += clampf(turn, -TURN_RATE * delta, TURN_RATE * delta)
	_advance(delta)
	model.throttle = clampf(maxf(goal, current_speed) / speed, 0.25, 1.0)
	model.rudder = lerpf(model.rudder, clampf(turn * 1.5, -1.0, 1.0) * HovercraftModel.RUDDER_MAX, minf(1.0, delta * 3.0))


## Distance restante (m) jusqu'au bout de la route.
func _remaining() -> float:
	var total := _flat(global_position).distance_to(_flat(_route[_route_index]))
	for index in range(_route_index, _route.size() - 1):
		total += _flat(_route[index]).distance_to(_flat(_route[index + 1]))
	return total


func _arrive() -> void:
	_route = PackedVector3Array()
	if halt_time > 0.0:
		halt_left = halt_time
	else:
		_next_leg()
		_plan_route()


## Sans route ou en halte : il ralentit sur son élan, hélices au ralenti.
func _coast(delta: float) -> void:
	current_speed = move_toward(current_speed, 0.0, BRAKE * delta)
	_advance(delta)
	model.throttle = 0.25
	model.rudder = lerpf(model.rudder, 0.0, minf(1.0, delta * 2.0))


func _advance(delta: float) -> void:
	if absf(current_speed) < 0.01:
		return
	var step := -global_basis.z * current_speed * delta
	global_position += Vector3(step.x, 0.0, step.z)


func _set_lift(value: float) -> void:
	model.lift = value
	global_position.y = _sea_y + value * LIFT_HEIGHT


# --- Dégâts ---------------------------------------------------------------------

## Balle : la coque l'arrête (dégâts localisés : 12.11 e).
func take_shot(_damage: float, _at: Vector3, _from: Vector3) -> void:
	pass


## Souffle d'une explosion (12.11 e).
func blast(_at: Vector3, _radius: float) -> void:
	pass


# --- Sauvegarde -----------------------------------------------------------------

func save_state() -> Dictionary:
	return {"leg": leg, "direction": direction, "halt": halt_left, "speed": current_speed,
		"at": [global_position.x, global_position.z, rotation.y]}


func load_state(data: Dictionary) -> void:
	leg = data.get("leg", leg)
	direction = data.get("direction", direction)
	halt_left = data.get("halt", 0.0)
	current_speed = data.get("speed", 0.0)
	var at: Array = data.get("at", [])
	if at.size() == 3:
		global_position = Vector3(at[0], global_position.y, at[1])
		rotation.y = at[2]
	if halt_left <= 0.0:
		_plan_route()

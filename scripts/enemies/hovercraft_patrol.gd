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
## Veille (même règle que `BoatPatrol` de jour, que `Searchlight` de
## nuit) : de jour, l'équipage voit devant lui (`SIGHT`, `HALF_ANGLE`) ; la
## nuit, seulement dans la tache de son projecteur, qui balaie la mer
## devant l'étrave. Tout près de la coque (`NEAR`), il voit de jour comme de
## nuit. Il repère en `DETECT_TIME` s (de nuit, le temps du projecteur
## fixe) un opérateur à découvert
## (`Searchlight.exposed` : un nageur en surface, pas en plongée) ou un
## engin du joueur sur l'eau (canot, vedette, aéroglisseur) : il s'arrête,
## se tourne vers lui, le tient sous son projecteur `HOLD_TIME` s et donne
## l'alerte à la côte (gardes à moins de `alert_radius` m).
##
## Armement : tant qu'il tient quelqu'un, ses deux tourelles (vers
## l'avant et les flancs) et ses mitrailleuses de rambarde (chacune son
## bord) tirent par rafales sur lui, s'il est à découvert et à portée ; sur
## un engin du joueur, elles tirent aussi, et ses lance-missiles de toit
## lancent un missile toutes les `MISSILE_PAUSE` s (`missiles` en tout).
##
## Débarquement : à l'alerte (il repère quelqu'un, ou l'alarme est donnée
## ailleurs), s'il a des soldats à bord (`troops`) et des plages
## (`beaches` : chaque repère au milieu de l'engin échoué, son -Z vers la
## terre), il rejoint le large de la plus proche, fonce dessus, s'échoue,
## se dégonfle, abaisse sa rampe et ses soldats descendent un à un, en
## alerte vers l'endroit de l'alerte. Puis il relève sa rampe, recule vers
## le large et reprend sa ronde. Une seule fois.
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
## Veille : vue de jour (m, depuis le milieu ; demi-angle en degrés devant
## l'étrave), rayon tout autour de la coque (m), temps pour repérer (s),
## temps passé à tenir ce qu'il a repéré (s).
const SIGHT := 75.0
const HALF_ANGLE := 45.0
const NEAR := 8.0
const DETECT_TIME := 1.5
const HOLD_TIME := 12.0
## Projecteur : position (repère de l'engin), distance de la tache à la
## lanterne, rayon de la tache (m), arc balayé (degrés) et durée d'un aller
## et retour (s).
const LAMP := Vector3(10.0, HovercraftModel.DECK + HovercraftModel.BRIDGE_HEIGHT + 0.9, -15.0)
const SPOT_REACH := 45.0
const SPOT_RADIUS := 10.0
const SWEEP := 70.0
const SWEEP_PERIOD := 24.0
const SPOTTED := "Repéré par l'aéroglisseur ennemi"
## Tourelles : portée (m), dégâts d'un obus, rafale (coups, intervalle,
## pause en s), chance de toucher (près, à portée max), champ (rad de part
## et d'autre de l'avant).
const CANNON_RANGE := 70.0
const CANNON_DAMAGE := 20.0
const CANNON_BURST := 4
const CANNON_INTERVAL := 0.16
const CANNON_PAUSE := 1.8
const CANNON_HIT := Vector2(0.3, 0.08)
const CANNON_ARC := 2.4
## Mitrailleuses de rambarde.
const RAIL_RANGE := 45.0
const RAIL_DAMAGE := 14.0
const RAIL_BURST := 5
const RAIL_INTERVAL := 0.1
const RAIL_PAUSE := 1.4
const RAIL_HIT := Vector2(0.5, 0.18)
## Visée avant la première rafale (s), bruit d'une rafale (m), vitesse de
## retour des armes au repos (par s).
const AIM_TIME := 1.5
const GUN_NOISE := 70.0
const GUN_REST := 1.5
## Missiles contre un engin : visée (s), pause entre deux (s), portée
## (plus courte, plus longue ; m), charge.
const MISSILE_AIM := 3.0
const MISSILE_PAUSE := 10.0
const MISSILE_MIN := 20.0
const MISSILE_RANGE := 105.0
const MISSILE_RADIUS := 5.0
const MISSILE_DAMAGE := 250.0
## Débarquement : distance du large d'une plage (m), vitesse de la course
## finale (m/s), gonflage et rampe (s), écart entre deux soldats (s),
## attente rampe abaissée après le dernier (s), marche arrière (m/s), pied
## de la rampe (m au-delà du bout).
const BEACH_OFFING := 70.0
const RUN_IN_SPEED := 4.0
const LIFT_TIME := 2.5
const RAMP_TIME := 2.5
const DISEMBARK_STAGGER := 0.7
const UNLOAD_WAIT := 6.0
const BACK_SPEED := 2.5
const EXIT_AHEAD := 1.5
const ENEMY_SCENE := "res://scenes/enemies/enemy.tscn"
enum Landing { NONE, OFFING, RUN_IN, UNLOADING, BACKING }
const UNDER_FIRE := "L'aéroglisseur ennemi ouvre le feu"
const MISSILE_WARNING := "Missile !"

@export var patrol_path: Path3D
## Vitesse de croisière (m/s).
@export var speed: float = 5.0
## Halte à chaque point du tracé (s ; 0 : aucune).
@export var halt_time: float = 6.0
@export var hull_number: String = "317"
## Rayon (m) dans lequel les gardes sont alertés quand il repère quelqu'un.
@export var alert_radius: float = 150.0
## Armé : tourelles, mitrailleuses et missiles tirent sur ce qu'il repère.
@export var armed: bool = true
## Missiles des lance-missiles de toit.
@export var missiles: int = 4
## Soldats à bord, débarqués à l'alerte ; plages où il peut s'échouer.
@export var troops: int = 6
@export var beaches: Array[Node3D] = []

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
## Veille : temps passé en vue par cible (opérateur ou engin), ce qu'il
## tient sous son projecteur et pour combien de temps (s).
var _seen: Dictionary = {}
var target: Node3D
var hold_left: float = 0.0
var _sweep_time: float = 0.0
var _lamp_pivot: Node3D
var _lamp: SpotLight3D
var guns: Array[Gun] = []
var _missile_left: float = 0.0
var _warned: bool = false
## Débarquement : étape, plage choisie (monde), temps de l'étape (s),
## soldats déjà à terre, point de l'alerte (vers lequel ils courent).
var landing: Landing = Landing.NONE
var _beach := Transform3D()
var _stage_time: float = 0.0
var delivered: int = 0
var _alarm_at := Vector3.INF
var _soldiers: Array[Enemy] = []


## Arme de bord : son pivot (bouche vers -Z), ses réglages, sa rafale.
class Gun:
	var pivot: Node3D
	var muzzle: Vector3
	## 0 : tourelle (avant et flancs) ; 1 tribord, -1 bâbord : rambarde.
	var side: float = 0.0
	var reach: float
	var damage: float
	var burst: int
	var interval: float
	var pause: float
	var hit: Vector2
	var aim_left: float = AIM_TIME
	var rounds_left: int = 0
	var cooldown: float = 0.0
	var rounds_fired: int = 0

	func _init(gun_pivot: Node3D, at: Vector3, gun_side: float) -> void:
		pivot = gun_pivot
		muzzle = at
		side = gun_side
		if side == 0.0:
			reach = CANNON_RANGE
			damage = CANNON_DAMAGE
			burst = CANNON_BURST
			interval = CANNON_INTERVAL
			pause = CANNON_PAUSE
			hit = CANNON_HIT
		else:
			reach = RAIL_RANGE
			damage = RAIL_DAMAGE
			burst = RAIL_BURST
			interval = RAIL_INTERVAL
			pause = RAIL_PAUSE
			hit = RAIL_HIT

	func reset() -> void:
		aim_left = AIM_TIME
		rounds_left = 0
		cooldown = 0.0

	func mouth() -> Vector3:
		return pivot.to_global(muzzle)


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
	_build_lamp()
	guns = [Gun.new(model.gun_pivot, HovercraftModel.MUZZLE, 0.0), Gun.new(model.port_gun_pivot, HovercraftModel.MUZZLE, 0.0),
		Gun.new(model.rail_gun_pivots[0], HovercraftModel.RAIL_MUZZLE, 1.0), Gun.new(model.rail_gun_pivots[1], HovercraftModel.RAIL_MUZZLE, -1.0)]
	model.running = true
	_set_lift(1.0)
	leg = _nearest_point()
	_plan_route.call_deferred()
	GameState.alert_level_changed.connect(_on_alert_level)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_watch(delta)
	if landing != Landing.NONE:
		hold_left = maxf(hold_left - delta, 0.0)
		if hold_left <= 0.0:
			target = null
		_land(delta)
	elif hold_left > 0.0:
		hold_left -= delta
		_hold(delta)
		if hold_left <= 0.0:
			target = null
			_plan_route()
	else:
		_patrol(delta)
	_aim_lamp(delta)
	_fight(delta)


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


# --- Veille ---------------------------------------------------------------------

## Lanterne sur le toit de la passerelle tribord, sur son pivot.
func _build_lamp() -> void:
	_lamp_pivot = Node3D.new()
	_lamp_pivot.name = "LampPivot"
	_lamp_pivot.position = LAMP
	add_child(_lamp_pivot)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.25, 0.26, 0.27)
	steel.roughness = 0.5
	var foot := MeshInstance3D.new()
	var post := CylinderMesh.new()
	post.top_radius = 0.12
	post.bottom_radius = 0.18
	post.height = 0.9
	post.radial_segments = 8
	foot.mesh = post
	foot.material_override = steel
	foot.position = LAMP + Vector3.DOWN * 0.45
	add_child(foot)
	var can := MeshInstance3D.new()
	can.name = "Lantern"
	var body := CylinderMesh.new()
	body.top_radius = 0.4
	body.bottom_radius = 0.45
	body.height = 0.8
	body.radial_segments = 10
	can.mesh = body
	can.material_override = steel
	can.rotation.x = PI * 0.5
	_lamp_pivot.add_child(can)
	_lamp = SpotLight3D.new()
	_lamp.name = "Beam"
	_lamp.light_color = Color(1.0, 0.96, 0.85)
	_lamp.light_energy = 12.0
	_lamp.spot_attenuation = 0.3
	_lamp.shadow_enabled = false
	_lamp.position = Vector3(0, 0, -0.45)
	_lamp_pivot.add_child(_lamp)


## Vrai la nuit : le projecteur est allumé.
func lamp_on() -> bool:
	return LevelRoot.is_night(self)


## Centre de la tache du projecteur, sur la mer : sur ce qu'il tient, ou
## balayant devant l'étrave.
func spot_point() -> Vector3:
	if hold_left > 0.0 and is_instance_valid(target):
		return Vector3(target.global_position.x, _sea_y, target.global_position.z)
	var angle := deg_to_rad(SWEEP * 0.5) * sin(_sweep_time * TAU / SWEEP_PERIOD)
	var lamp := to_global(LAMP)
	var ahead := (-global_basis.z).rotated(Vector3.UP, angle)
	return Vector3(lamp.x, _sea_y, lamp.z) + ahead * SPOT_REACH


func _aim_lamp(delta: float) -> void:
	_sweep_time += delta
	var lit := lamp_on()
	_lamp.visible = lit
	var spot := spot_point()
	var from := _lamp_pivot.global_position
	if from.distance_to(spot) > 1.0:
		_lamp_pivot.look_at(spot, Vector3.UP)
	_lamp.spot_range = from.distance_to(spot) + 8.0
	_lamp.spot_angle = rad_to_deg(atan(SPOT_RADIUS / maxf(from.distance_to(spot), 1.0))) + 2.0


## Distance (m) de `point` (monde) au bord de la coque, à plat.
func hull_gap(point: Vector3) -> float:
	var local := to_local(point)
	var box := EnemyLandingCraft.hull_box()
	return Vector2(maxf(absf(local.x) - box.end.x, 0.0), maxf(maxf(box.position.z - local.z, local.z - box.end.z), 0.0)).length()


## Vrai si l'équipage voit `point` (monde), à `size` m près (rayon d'un
## engin) : tout près de la coque ; de jour devant lui ; la nuit, dans la
## tache du projecteur.
func watches(point: Vector3, size: float = 0.0) -> bool:
	if hull_gap(point) <= NEAR + size:
		return true
	if lamp_on():
		var spot := spot_point()
		return Vector2(point.x - spot.x, point.z - spot.z).length() <= SPOT_RADIUS + size
	var to := Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	if to.length() > SIGHT + size:
		return false
	return (-global_basis.z).angle_to(to) <= deg_to_rad(HALF_ANGLE)


## Ce qu'il peut repérer : opérateurs à découvert, engins du joueur sur
## l'eau ; avec leur rayon (m).
func _watch_targets() -> Dictionary:
	var found: Dictionary = {}
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and Searchlight.exposed(unit):
			found[unit] = 0.0
	for node in get_tree().get_nodes_in_group(Sabre.GROUP):
		var vehicle := node as Sabre
		if vehicle == null or vehicle.is_wrecked:
			continue
		if Water.at(get_tree(), Vector3(vehicle.global_position.x, _sea_y, vehicle.global_position.z)) == null:
			continue
		var extent: Vector2 = vehicle.half_extent() if vehicle.has_method(&"half_extent") else Vector2(2.0, 3.0)
		found[vehicle] = minf(extent.x, extent.y)
	return found


func _watch(delta: float) -> void:
	var found := _watch_targets()
	for thing: Node3D in _seen.keys():
		if not is_instance_valid(thing) or not found.has(thing):
			_seen.erase(thing)
	for thing: Node3D in found:
		var held: float = _seen.get(thing, 0.0)
		if watches(thing.global_position, found[thing]):
			held += delta
			if held >= (Searchlight.DETECT_TIME if lamp_on() else DETECT_TIME):
				held = 0.0
				spot(thing)
		else:
			held = maxf(held - delta, 0.0)
		_seen[thing] = held


## Repère `thing` : il s'arrête, le tient sous son projecteur et donne
## l'alerte à la côte.
func spot(thing: Node3D) -> void:
	var fresh := hold_left <= 0.0 or target != thing
	hold_left = HOLD_TIME
	target = thing
	_route = PackedVector3Array()
	Searchlight.raise_alarm(get_tree(), thing.global_position, alert_radius)
	call_landing(thing.global_position)
	if not fresh:
		return
	for unit in _people_of(thing):
		unit.flash_message(SPOTTED)


## Opérateurs concernés : lui-même, ou ceux à bord de l'engin.
func _people_of(thing: Node3D) -> Array[Commando]:
	var people: Array[Commando] = []
	if thing is Commando:
		people.append(thing as Commando)
	else:
		for node in get_tree().get_nodes_in_group(&"commandos"):
			var unit := node as Commando
			if unit and unit.riding == thing:
				people.append(unit)
	return people


## Il tient ce qu'il a repéré : arrêté, tourné vers lui.
func _hold(delta: float) -> void:
	_coast(delta)
	if not is_instance_valid(target):
		return
	var to := _flat(target.global_position) - _flat(global_position)
	if to.length() > 1.0:
		var turn := (-global_basis.z).signed_angle_to(to.normalized(), Vector3.UP)
		rotation.y += clampf(turn, -TURN_RATE * delta, TURN_RATE * delta)


# --- Débarquement ---------------------------------------------------------------

func _on_alert_level(level: GameState.AlertLevel) -> void:
	if level == GameState.AlertLevel.ALARM:
		call_landing(Vector3.INF)


## Alerte : il part débarquer ses soldats sur la plage la plus proche
## (une fois) ; `at` : où l'alerte a été donnée (INF : inconnu).
func call_landing(at: Vector3) -> void:
	if at != Vector3.INF:
		_alarm_at = at
	if landing != Landing.NONE or troops <= delivered or not is_inside_tree():
		return
	var beach := nearest_beach()
	if beach == null:
		return
	_beach = Transform3D(beach.global_basis.orthonormalized(), beach.global_position)
	landing = Landing.OFFING
	halt_left = 0.0
	_route = CraftRoute.find(global_position, offing(), ROUTE_STEP, fits)
	if _route.size() < 2:
		_route = PackedVector3Array([global_position, offing()])
	_route_index = 1


## Plage la plus proche (ou null).
func nearest_beach() -> Node3D:
	var best: Node3D = null
	for beach in beaches:
		if beach == null:
			continue
		if best == null or _flat(beach.global_position).distance_to(_flat(global_position)) < _flat(best.global_position).distance_to(_flat(global_position)):
			best = beach
	return best


## Large de la plage choisie (monde, au niveau de l'engin).
func offing() -> Vector3:
	var point := _beach.origin + _beach.basis.z.normalized() * BEACH_OFFING
	return Vector3(point.x, global_position.y, point.z)


## Pied de la rampe abaissée (monde), où sortent les soldats.
func exit_point() -> Vector3:
	var foot := to_global(HovercraftModel.at(HovercraftModel.RAMP_TIP + EXIT_AHEAD, 0.0, 0.0))
	return Vector3(foot.x, _beach.origin.y, foot.z)


func _land(delta: float) -> void:
	match landing:
		Landing.OFFING:
			# Au large de la plage, par la route, puis face à la terre.
			if _route_index < _route.size():
				var to := _flat(_route[_route_index]) - _flat(global_position)
				if to.length() <= (ARRIVE if _route_index == _route.size() - 1 else BEND_REACH):
					_route_index += 1
					return
				_steer(to, speed, delta)
				return
			var facing := (-global_basis.z).signed_angle_to(-_beach.basis.z.normalized(), Vector3.UP)
			current_speed = move_toward(current_speed, 0.0, BRAKE * delta)
			_advance(delta)
			rotation.y += clampf(facing, -TURN_RATE * delta, TURN_RATE * delta)
			if absf(facing) < 0.05 and current_speed < 0.3:
				landing = Landing.RUN_IN
		Landing.RUN_IN:
			var to := _flat(_beach.origin) - _flat(global_position)
			var remaining := to.length()
			if remaining < 1.0 or to.dot(-global_basis.z) <= 0.0:
				current_speed = 0.0
				landing = Landing.UNLOADING
				_stage_time = 0.0
				model.throttle = 0.0
				return
			var goal := minf(RUN_IN_SPEED, sqrt(2.0 * BRAKE * BRAKE_MARGIN * remaining) + 0.3)
			current_speed = move_toward(current_speed, goal, (ACCEL if goal > current_speed else BRAKE) * delta)
			_advance(delta)
			model.throttle = clampf(current_speed / speed, 0.25, 1.0)
		Landing.UNLOADING:
			_unload(delta)
		Landing.BACKING:
			var back := _flat(offing()) - _flat(global_position)
			if back.length() < ARRIVE or back.dot(global_basis.z) <= 0.0:
				landing = Landing.NONE
				current_speed = 0.0
				leg = _nearest_point()
				_plan_route()
				return
			current_speed = move_toward(current_speed, -BACK_SPEED, ACCEL * delta)
			_advance(delta)
			model.throttle = 0.6


## Échoué : il se dégonfle, abaisse sa rampe, débarque ses soldats un à un,
## attend, relève sa rampe et se regonfle.
func _unload(delta: float) -> void:
	_stage_time += delta
	var t := _stage_time
	if t < LIFT_TIME:
		_set_lift(1.0 - t / LIFT_TIME)
		return
	_set_lift(0.0)
	model.running = false
	_spray.emitting = false
	var down_at := LIFT_TIME
	var out_at := down_at + RAMP_TIME
	if t < out_at:
		model.ramp_angle = lerpf(HovercraftModel.RAMP_UP, 0.0, (t - down_at) / RAMP_TIME)
		return
	model.ramp_angle = 0.0
	# Un soldat toutes les DISEMBARK_STAGGER s.
	var due := mini(troops, int((t - out_at) / DISEMBARK_STAGGER) + 1)
	while delivered < due:
		_disembark(delivered)
		delivered += 1
	var up_at := out_at + DISEMBARK_STAGGER * maxi(troops - 1, 0) + UNLOAD_WAIT
	if t < up_at:
		return
	model.running = true
	_spray.emitting = true
	if t < up_at + RAMP_TIME:
		model.ramp_angle = lerpf(0.0, HovercraftModel.RAMP_UP, (t - up_at) / RAMP_TIME)
		return
	model.ramp_angle = HovercraftModel.RAMP_UP
	if t < up_at + RAMP_TIME + LIFT_TIME:
		_set_lift((t - up_at - RAMP_TIME) / LIFT_TIME)
		return
	_set_lift(1.0)
	landing = Landing.BACKING


## Le soldat `index` descend la rampe, en alerte vers le point de l'alerte.
func _disembark(index: int, immediate: bool = false) -> Enemy:
	var enemy := (load(ENEMY_SCENE) as PackedScene).instantiate() as Enemy
	enemy.name = soldier_name(index)
	get_parent().add_child(enemy)
	var side := _beach.basis.x.normalized() * (float(index % 3) - 1.0) * 0.8
	var foot := exit_point() if not immediate else _beach.origin - _beach.basis.z.normalized() * (HovercraftModel.RAMP_TIP + EXIT_AHEAD + 2.0 + index * 1.2)
	enemy.global_position = Vector3(foot.x, _beach.origin.y, foot.z) + side
	var goal := _alarm_at if _alarm_at != Vector3.INF else _beach.origin - _beach.basis.z.normalized() * (HovercraftModel.RAMP_TIP + 30.0)
	enemy.look_at(Vector3(goal.x, enemy.global_position.y, goal.z) + Vector3(0.001, 0, 0))
	if immediate:
		enemy.hear_alarm(goal)
	else:
		enemy.hear_alarm.call_deferred(goal)
	_soldiers.append(enemy)
	return enemy


## Nom du soldat `index` : le même d'un chargement à l'autre, pour que la
## sauvegarde rapide lui rende son état.
func soldier_name(index: int) -> String:
	return "%sSoldier%d" % [name, index + 1]


## Vers `to` (à plat) à `top` m/s au plus, en pivotant si l'écart est grand.
func _steer(to: Vector3, top: float, delta: float) -> void:
	var turn := (-global_basis.z).signed_angle_to(to.normalized(), Vector3.UP)
	var goal := 0.0
	if absf(turn) <= PIVOT_ANGLE:
		goal = top * lerpf(1.0, 0.4, absf(turn) / PIVOT_ANGLE)
	current_speed = move_toward(current_speed, goal, (ACCEL if goal > current_speed else BRAKE) * delta)
	rotation.y += clampf(turn, -TURN_RATE * delta, TURN_RATE * delta)
	_advance(delta)
	model.throttle = clampf(maxf(goal, current_speed) / maxf(speed, 0.1), 0.25, 1.0)


# --- Armement -------------------------------------------------------------------

## Vrai si `gun` peut tirer sur `point` (monde) : portée et champ.
func gun_covers(gun: Gun, point: Vector3) -> bool:
	var from := gun.pivot.global_position
	if Vector2(point.x - from.x, point.z - from.z).length() > gun.reach:
		return false
	var local := to_local(point)
	if gun.side == 0.0:
		return absf(Vector2(local.x, local.z).angle_to(Vector2(0, -1))) <= CANNON_ARC
	local.y = 0.0
	return local.length() > HovercraftModel.HALF_BEAM and local.normalized().x * gun.side > 0.35


## Vrai si ce qu'il tient vaut qu'on tire : opérateur vivant à découvert,
## engin intact.
func _target_open() -> bool:
	if not is_instance_valid(target):
		return false
	if target is Commando:
		return Searchlight.exposed(target as Commando)
	if target is Sabre:
		return not (target as Sabre).is_wrecked
	return false


## Point visé sur la cible.
func _aim_point() -> Vector3:
	if target is Commando:
		return target.global_position + Vector3.UP * (0.2 if (target as Commando).is_swimming() else 1.0)
	# Aéroglisseur : le pont et ses passerelles, pas la jupe.
	if target is Hovercraft:
		return target.global_position + Vector3.UP * (HovercraftModel.DECK + 1.5)
	return target.global_position + Vector3.UP * 2.5


func _fight(delta: float) -> void:
	var engaged := armed and hold_left > 0.0 and _target_open()
	if not engaged:
		_warned = false
		_missile_left = MISSILE_AIM
		for gun in guns:
			gun.reset()
			gun.pivot.rotation = gun.pivot.rotation.lerp(Vector3.ZERO, minf(1.0, GUN_REST * delta))
		return
	if not _warned:
		_warned = true
		for unit in _people_of(target):
			unit.flash_message(UNDER_FIRE)
	var aim := _aim_point()
	for gun in guns:
		gun.cooldown = maxf(gun.cooldown - delta, 0.0)
		if not gun_covers(gun, aim):
			gun.reset()
			gun.pivot.rotation = gun.pivot.rotation.lerp(Vector3.ZERO, minf(1.0, GUN_REST * delta))
			continue
		gun.pivot.look_at(aim, Vector3.UP)
		gun.aim_left -= delta
		if gun.aim_left > 0.0 or gun.cooldown > 0.0:
			continue
		if gun.rounds_left <= 0:
			gun.rounds_left = gun.burst
			EventBus.noise_emitted.emit(gun.pivot.global_position, GUN_NOISE, &"gunshot")
		gun.rounds_left -= 1
		gun.cooldown = gun.interval if gun.rounds_left > 0 else gun.pause
		_fire_round(gun, aim)
	if target is Sabre and missiles > 0:
		_missile_left -= delta
		var distance := Vector2(target.global_position.x - global_position.x, target.global_position.z - global_position.z).length()
		if _missile_left <= 0.0 and distance >= MISSILE_MIN and distance <= MISSILE_RANGE:
			_launch_missile(aim)


func _scene() -> Node3D:
	var scene := get_tree().current_scene as Node3D
	return scene if scene else get_parent() as Node3D


func _fire_round(gun: Gun, aim: Vector3) -> void:
	var from := gun.mouth()
	var distance := from.distance_to(aim)
	var chance := lerpf(gun.hit.x, gun.hit.y, clampf(distance / gun.reach, 0.0, 1.0))
	var rng := GameRng.of(self)
	var end := aim + Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 0.6), rng.randf_range(-1, 1)) * (1.2 if gun.side == 0.0 else 0.8)
	gun.rounds_fired += 1
	if target is Commando:
		var unit := target as Commando
		var ignored: Array[RID] = [unit.get_rid(), _hull.get_rid()]
		chance *= Cover.measure(get_world_3d(), from, unit.global_position, VisionComponent.seen_posture(unit), ignored).hit_factor()
		if rng.randf() < chance:
			end = aim
			ShotImpact.hit(_scene(), unit, aim, from, gun.damage, false)
			unit.health.take_damage(gun.damage)
	elif rng.randf() < chance:
		end = aim
		target.call(&"take_shot", gun.damage, aim, from)
	Tracer.spawn(_scene(), from, end, Color(1.0, 0.55, 0.3))
	Sfx.play_at(&"shot", from, 2.0 if gun.side == 0.0 else 0.0)


func _launch_missile(aim: Vector3) -> void:
	var tubes := model.launchers
	if tubes.is_empty():
		return
	var from := to_global(tubes[missiles % tubes.size()])
	missiles -= 1
	_missile_left = MISSILE_PAUSE
	for unit in _people_of(target):
		unit.flash_message(MISSILE_WARNING)
	Rocket.launch(_scene(), from, aim, [_hull.get_rid()], MISSILE_RADIUS, MISSILE_DAMAGE, false)
	EventBus.noise_emitted.emit(global_position, GUN_NOISE, &"gunshot")


# --- Dégâts ---------------------------------------------------------------------

## Balle : la coque l'arrête (dégâts localisés : 12.11 e).
func take_shot(_damage: float, _at: Vector3, _from: Vector3) -> void:
	pass


## Souffle d'une explosion (12.11 e).
func blast(_at: Vector3, _radius: float) -> void:
	pass


# --- Sauvegarde -----------------------------------------------------------------

func save_state() -> Dictionary:
	var data := {"leg": leg, "direction": direction, "halt": halt_left, "speed": current_speed, "sweep": _sweep_time, "missiles": missiles,
		"landing": landing, "stage": _stage_time, "delivered": delivered,
		"at": [global_position.x, global_position.z, rotation.y]}
	if landing != Landing.NONE:
		data["beach"] = [_beach.origin.x, _beach.origin.y, _beach.origin.z, _beach.basis.get_euler().y]
	if _alarm_at != Vector3.INF:
		data["alarm"] = [_alarm_at.x, _alarm_at.y, _alarm_at.z]
	return data


func load_state(data: Dictionary) -> void:
	leg = data.get("leg", leg)
	direction = data.get("direction", direction)
	halt_left = data.get("halt", 0.0)
	current_speed = data.get("speed", 0.0)
	_sweep_time = data.get("sweep", 0.0)
	missiles = data.get("missiles", missiles)
	# Ce qu'il tenait n'est pas gardé : il reprend sa ronde et le repérera
	# de nouveau.
	hold_left = 0.0
	target = null
	_seen.clear()
	var at: Array = data.get("at", [])
	if at.size() == 3:
		global_position = Vector3(at[0], global_position.y, at[1])
		rotation.y = at[2]
	# Débarquement : soldats déjà à terre recréés (la sauvegarde leur rend
	# ensuite leur état), étape reprise.
	for soldier in _soldiers:
		if is_instance_valid(soldier):
			soldier.queue_free()
	_soldiers.clear()
	var alarm: Array = data.get("alarm", [])
	_alarm_at = Vector3(alarm[0], alarm[1], alarm[2]) if alarm.size() == 3 else Vector3.INF
	var beach: Array = data.get("beach", [])
	if beach.size() == 4:
		_beach = Transform3D(Basis(Vector3.UP, beach[3]), Vector3(beach[0], beach[1], beach[2]))
	delivered = data.get("delivered", 0)
	for index in delivered:
		_disembark(index, true)
	landing = int(data.get("landing", Landing.NONE)) as Landing
	_stage_time = data.get("stage", 0.0)
	_route = PackedVector3Array()
	if landing == Landing.OFFING:
		_route = PackedVector3Array([global_position, offing()])
		_route_index = 1
	elif landing == Landing.UNLOADING:
		# Reprise au début de la descente : dégonflé, rampe abaissée.
		_stage_time = maxf(_stage_time, LIFT_TIME + RAMP_TIME)
		_set_lift(0.0)
		model.ramp_angle = 0.0
	if landing == Landing.NONE and halt_left <= 0.0:
		_plan_route()

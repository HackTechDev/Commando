@tool
class_name EnemyViper
extends StaticBody3D
## Viper ennemi : le blindé lourd à coupole (`ViperModel`), piloté par
## l'ennemi le long d'un tracé (`route`, un `Path3D`), de son premier point
## au dernier (ou en boucle, `loop_route`). Une mission où il faut l'arrêter
## avant qu'il n'arrive (`fail_on_arrival` : échec de la mission).
##
## Il ne s'écarte jamais de sa route : il écrase murets et caisses
## (`Crushable`), s'arrête seulement devant un opérateur sur son passage,
## et tire en roulant. La coupole pivote vers l'opérateur visible le plus
## proche entre `Viper.CANNON_MIN_RANGE` et `Viper.CANNON_RANGE` m et tire
## des rafales d'obus explosifs ; plus près, les mitrailleuses des rotules
## tirent sur leur flanc. Quand il voit un opérateur, il donne l'alerte.
##
## Les balles ne l'entament presque pas (`BULLET_SHARE`) ; il faut des
## explosions : charges, roquettes du Sabre ou du Viper, mines
## (`MINE_DAMAGE` de plus quand il roule dessus). Il passe par les mêmes
## paliers de dégâts que le Viper (fumée, puis feu et roue de tête arrachée,
## plus lent et moins précis). Détruit : épave démembrée, objectif
## `objective_id` rempli.

const GROUP := &"enemy_vipers"
const SPEED := 4.0
const TURN_RATE := 0.45
const WAYPOINT_REACH := 3.0
const NAV_RADIUS := 7.0
const STRUCTURE := 1800.0
## Part des dégâts d'une balle qui porte ; part de la structure ôtée par
## une explosion au contact ; dégâts d'une mine sous ses roues.
const BULLET_SHARE := 0.05
const BLAST_SHARE := 0.22
const MINE_DAMAGE := 300.0
## Emprise (collisions en roulant, mines, opérateurs devant).
const FOOTPRINT := AABB(Vector3(-7.7, 0.3, -14.6), Vector3(15.4, 9.0, 29.0))
## Bloqué ce temps (s) : il recalcule son chemin.
const STUCK_REPATH := 2.0
## Vue (m) : de jour, de nuit ; hauteur des yeux (le tireur de la coupole).
const SIGHT := 60.0
const NIGHT_SIGHT := 30.0
const EYE_HEIGHT := 9.0
const SCAN_INTERVAL := 0.4
## Visée avant la première rafale (s) ; chance qu'un obus tombe sur la
## cible, de près et à portée maximale (sinon à côté), moindre si elle est
## couchée ou à couvert ; obus moins lourds
## que ceux du Viper de l'équipe (dégâts au centre, rayon).
const AIM_TIME := 2.5
const HIT_NEAR := 0.35
const HIT_FAR := 0.1
const SHELL_DAMAGE := 40.0
const SHELL_RADIUS := 2.5
## Mitrailleuses des rotules : portée, rafale, cadence, pause, dégâts,
## chance de toucher.
const SIDE_RANGE := 35.0
const SIDE_BURST := 6
const SIDE_INTERVAL := 0.1
const SIDE_PAUSE := 1.4
const SIDE_DAMAGE := 20.0
const SIDE_HIT := 0.4
## Alerte : rayon du cri, délai entre deux.
const ALARM_RADIUS := 60.0
const ALARM_COOLDOWN := 10.0
## Écrasement d'obstacles : vitesse gardée, durée (s).
const CRUSH_SHARE := 0.35
const CRUSH_SLOW_TIME := 1.2

@export var route: NodePath
## Vrai : il reprend la route au premier point ; faux : il s'arrête au bout.
@export var loop_route: bool = false
## Objectif rempli quand il est détruit (vide : aucun).
@export var objective_id: StringName = &""
## Vrai : arrivé au bout de la route, la mission échoue.
@export var fail_on_arrival: bool = true
## Livrée : sable par défaut, pour le distinguer du Viper de l'équipe (olive).
@export var livery: SabreModel.Livery = SabreModel.Livery.SAND
## Attente avant de prendre la route (s) : il s'y engage plus tôt s'il voit
## un opérateur ou s'il est touché.
@export var start_delay: float = 0.0

var model: ViperModel
var structure: float = STRUCTURE
var is_wrecked: bool = false
## Arrivé au bout de la route (et arrêté).
var arrived: bool = false
var _route: Array[Vector3] = []
var _route_index: int = 0
var _path := PackedVector3Array()
var _path_index: int = 0
var _repath_left: float = 0.0
var _stuck_for: float = 0.0
var _crush_slow: float = 0.0
var _scan_left: float = 0.0
var _alarm_left: float = 0.0
var _target: Unit
var _close_target: Unit
var _aim_left: float = 0.0
var _rounds_left: int = 0
var _cooldown: float = 0.0
var _side_rounds: int = 0
var _side_cooldown: float = 0.0
var _dome_yaw: float = 0.0
var _dome_pitch: float = 0.0
var _barrel: int = 0
var _stage_shown: int = 0
var _wait_left: float = 0.0
## Vrai pendant le souffle de ses propres obus (ils ne l'abîment pas).
var _own_blast: bool = false
## Diesel et moteur de la coupole ; vrai s'il a roulé à cette image.
var _sounds: ViperSounds
var _moving: bool = false
## Poussière et ornières (que les gardes ne prennent pas pour une menace).
var _trail: VehicleTrail
var _smoke: CPUParticles3D
var _fire: CPUParticles3D


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP)
	add_to_group(Explosion.VEHICLES_GROUP)
	add_to_group(QuickSave.GROUP)


func _ready() -> void:
	for child in get_children():
		if child.owner == null:
			child.free()
	model = ViperModel.new()
	model.name = "Model"
	model.livery = livery
	model.number = ""
	model.marking = ""
	add_child(model)
	if Engine.is_editor_hint():
		return
	collision_layer = Sabre.LAYER_OCCLUDERS
	collision_mask = 0
	for box in Viper.collision_boxes():
		var shape := CollisionShape3D.new()
		var cube := BoxShape3D.new()
		cube.size = box.size
		shape.shape = cube
		shape.position = box.get_center()
		add_child(shape)
	Viper.add_dome_shapes(model.dome_body, self)
	_sounds = ViperSounds.new(self)
	_trail = VehicleTrail.new(self, false)
	VehicleNavigation.prepare(self, NAV_RADIUS)
	var path := get_node_or_null(route) as Path3D
	if path and path.curve:
		for i in path.curve.point_count:
			_route.append(path.to_global(path.curve.get_point_position(i)))
	_wait_left = start_delay
	_next_point.call_deferred()


## Corps du véhicule et de sa coupole (ses propres tirs les ignorent).
func body_rids() -> Array[RID]:
	var rids: Array[RID] = [get_rid()]
	if model and model.dome_body:
		rids.append(model.dome_body.get_rid())
	return rids


## Il écrase les obstacles bas : sa carte de navigation les ignore.
func crushes_obstacles() -> bool:
	return true


# --- Route ----------------------------------------------------------------------

func _next_point() -> void:
	if _route.is_empty() or is_wrecked or arrived:
		return
	_set_goal(_route[_route_index])


func _set_goal(point: Vector3) -> void:
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		_path = PackedVector3Array()
		_path_index = 0
		_repath_left = 0.5
		return
	_repath_left = 0.0
	_path = VehicleNavigation.path(self, global_position, point, NAV_RADIUS)
	_path_index = 1 if _path.size() > 1 else _path.size()


## Point de route atteint : le suivant, ou l'arrivée.
func _reached_point() -> void:
	_route_index += 1
	if _route_index >= _route.size():
		if loop_route:
			_route_index = 0
		else:
			_route_index = _route.size() - 1
			_arrive()
			return
	_next_point()


func _arrive() -> void:
	arrived = true
	if fail_on_arrival:
		EventBus.mission_ended.emit(false, "ÉCHEC — le Viper ennemi est passé")


## Avance sur le chemin ; renvoie vrai au bout du chemin.
func _drive(delta: float) -> bool:
	if _repath_left > 0.0:
		_repath_left -= delta
		if _repath_left <= 0.0:
			_next_point()
		return false
	if _path_index >= _path.size():
		return true
	if _unit_ahead():
		return false
	var next := _path[_path_index]
	var to_next := next - global_position
	to_next.y = 0.0
	if to_next.length() <= WAYPOINT_REACH:
		_path_index += 1
		return _path_index >= _path.size()
	var forward := -global_basis.z
	var turn := forward.signed_angle_to(to_next.normalized(), Vector3.UP)
	var sharpness := clampf(absf(turn) / 1.2, 0.0, 1.0)
	var speed := SPEED * Viper.STAGE_SPEED[damage_stage()] * lerpf(1.0, 0.25, sharpness)
	_crush_slow = maxf(_crush_slow - delta, 0.0)
	var crushed := Crushable.touching(self, FOOTPRINT.grow(0.8))
	for node in crushed:
		Crushable.crush(node, self)
	if not crushed.is_empty():
		_crush_slow = CRUSH_SLOW_TIME
	if _crush_slow > 0.0:
		speed *= CRUSH_SHARE
	var distance := speed * delta
	var frame: Variant = VehicleClearance.step(self, FOOTPRINT, body_rids(), clampf(turn, -TURN_RATE * delta, TURN_RATE * delta), TURN_RATE * delta, distance, 0.25)
	var before := global_position
	if frame != null:
		global_transform = frame
	var moved := before.distance_to(global_position)
	if frame == null or moved < distance * 0.3:
		_stuck_for += delta
		if _stuck_for >= STUCK_REPATH:
			_stuck_for = 0.0
			_repath_left = 0.5
		return false
	_stuck_for = 0.0
	_moving = true
	model.steer(clampf(turn, -0.5, 0.5))
	model.roll(moved)
	_update_suspension(delta)
	_check_mines()
	return false


## Opérateur (ou VIP) debout juste devant : il attend qu'il s'écarte.
func _unit_ahead() -> bool:
	for unit in Unit.targets(get_tree()):
		if unit.get(&"riding") != null:
			continue
		var local := to_local(unit.global_position)
		if local.z < FOOTPRINT.position.z + 0.5 and local.z > FOOTPRINT.position.z - 2.0 and absf(local.x) < FOOTPRINT.size.x * 0.5 and absf(local.y) < 1.5:
			return true
	return false


## Mine armée sous ses roues : elle saute (le souffle l'atteint) et l'abîme
## en plus.
func _check_mines() -> void:
	for node in get_tree().get_nodes_in_group(Landmine.GROUP):
		var mine := node as Landmine
		if mine == null or not mine.is_armed():
			continue
		var local := to_local(mine.global_position)
		if absf(local.x) < FOOTPRINT.size.x * 0.5 - 0.5 and local.z > FOOTPRINT.position.z and local.z < FOOTPRINT.end.z and absf(local.y) < 1.0:
			mine.detonate()
			_damage(MINE_DAMAGE)
			return


## Sol sous chaque roue : la caisse s'incline, les bras avant pivotent.
func _update_suspension(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var heights := PackedFloat32Array()
	for contact in ViperModel.contacts():
		var from := to_global(Vector3(contact.x, 3.0, contact.y))
		var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 6.0, 1, body_rids())
		var hit := space.intersect_ray(query)
		heights.append(to_local(hit["position"]).y if not hit.is_empty() else 0.0)
	model.settle(heights, delta)


# --- Comportement ---------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or is_wrecked:
		return
	_alarm_left -= delta
	_cooldown -= delta
	_side_cooldown -= delta
	_scan_left -= delta
	if _scan_left <= 0.0:
		_scan_left = SCAN_INTERVAL
		_look()
	_moving = false
	if _wait_left > 0.0:
		_wait_left -= delta
		if _target or _close_target:
			_wait_left = 0.0
	elif not arrived and not _route.is_empty() and _drive(delta):
		_reached_point()
	_aim_dome(delta)
	_fire_cannon(delta)
	_fire_side_gun()
	_sounds.update(delta, true, _moving, model.turret.rotation.y)
	_trail.update(_moving)


## Cibles : l'opérateur visible le plus proche à portée du canon, et le plus
## proche trop près pour lui (mitrailleuses). Alerte à la première vue.
func _look() -> void:
	_target = null
	_close_target = null
	var night := LevelRoot.is_night(self)
	var reach := NIGHT_SIGHT if night else SIGHT
	var eye := global_position + Vector3.UP * EYE_HEIGHT
	var space := get_world_3d().direct_space_state
	var best := INF
	var best_close := INF
	for unit in Unit.targets(get_tree()):
		if unit.is_dead:
			continue
		var distance := unit.global_position.distance_to(global_position)
		if distance > reach:
			continue
		var exclude := body_rids()
		var riding := unit.get(&"riding") as Sabre
		if riding:
			exclude.append_array(riding.body_rids())
		var query := PhysicsRayQueryParameters3D.create(eye, unit.global_position + Vector3.UP * 1.0, Sabre.LAYER_OCCLUDERS, exclude)
		if not space.intersect_ray(query).is_empty():
			continue
		if _cannon_reaches(unit.global_position):
			if distance < best:
				best = distance
				_target = unit
		elif distance <= SIDE_RANGE and distance < best_close:
			best_close = distance
			_close_target = unit
	if (_target or _close_target) and _alarm_left <= 0.0:
		_alarm_left = ALARM_COOLDOWN
		EventBus.noise_emitted.emit(global_position, ALARM_RADIUS, &"help")
	if _target == null:
		_aim_left = AIM_TIME


## Vrai si le canon peut viser `point` (ni trop près, ni trop bas).
func _cannon_reaches(point: Vector3) -> bool:
	var local := to_local(point) - ViperModel.TURRET_PIVOT
	var flat := Vector2(local.x, local.z).length()
	return flat >= Viper.CANNON_MIN_RANGE and flat <= Viper.CANNON_RANGE \
		and atan2(local.y, flat) >= deg_to_rad(ViperModel.GUN_PITCH_MIN + 1.0)


## La coupole pivote vers la cible (ou revient vers l'avant), à la vitesse
## du canon (plus lente à mesure des dégâts).
func _aim_dome(delta: float) -> void:
	var yaw := 0.0
	var pitch := 0.0
	if _target and is_instance_valid(_target):
		var local := to_local(_target.global_position + Vector3.UP * 1.0) - ViperModel.TURRET_PIVOT
		yaw = atan2(-local.x, -local.z)
		pitch = atan2(local.y, Vector2(local.x, local.z).length())
	var turn := Viper.CANNON_TURN * Viper.STAGE_TURN[damage_stage()] * delta
	_dome_yaw += clampf(wrapf(yaw - _dome_yaw, -PI, PI), -turn, turn)
	_dome_pitch = move_toward(_dome_pitch, pitch, turn)
	model.aim(_dome_yaw, _dome_pitch)


## Rafales d'obus sur la cible, une fois la coupole pointée et la visée
## faite. Un obus tombe sur la cible, ou à côté (plus souvent de loin).
func _fire_cannon(delta: float) -> void:
	if _target == null or not is_instance_valid(_target) or _target.is_dead:
		return
	var local := to_local(_target.global_position) - ViperModel.TURRET_PIVOT
	if absf(wrapf(atan2(-local.x, -local.z) - _dome_yaw, -PI, PI)) > 0.08:
		return
	_aim_left -= delta
	if _aim_left > 0.0 or _cooldown > 0.0:
		return
	if _rounds_left <= 0:
		_rounds_left = Viper.CANNON_BURST
	_rounds_left -= 1
	_cooldown = Viper.CANNON_ROUND_INTERVAL if _rounds_left > 0 else Viper.CANNON_BURST_PAUSE
	var muzzles := model.muzzles()
	var from := model.to_global(muzzles[_barrel % muzzles.size()])
	_barrel += 1
	var aim := _target.global_position + Vector3.UP * 0.5
	var distance := from.distance_to(aim)
	var chance := lerpf(HIT_NEAR, HIT_FAR, clampf(distance / Viper.CANNON_RANGE, 0.0, 1.0)) / Viper.STAGE_SPREAD[damage_stage()]
	var ignored: Array[RID] = [_target.get_rid()]
	var riding := _target.get(&"riding") as Sabre
	if riding:
		ignored.append_array(riding.body_rids())
	chance *= Cover.measure(get_world_3d(), from, _target.global_position, _target.posture, ignored).hit_factor()
	var rng := GameRng.of(self)
	var end := aim
	if rng.randf() >= chance:
		var miss := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized()
		end = aim + miss * rng.randf_range(3.0, 3.0 + distance * 0.08)
		end.y = _target.global_position.y
	# Un mur ou une caisse sur la trajectoire arrête l'obus.
	var query := PhysicsRayQueryParameters3D.create(from, end, Sabre.LAYER_OCCLUDERS, body_rids())
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		end = hit["position"]
	var scene := _scene()
	Tracer.spawn(scene, from, end, Color(1.0, 0.85, 0.5))
	Sfx.play_at(&"autocannon", from, 6.0)
	EventBus.noise_emitted.emit(from, Viper.CANNON_NOISE, &"gunshot")
	_own_blast = true
	Explosion.detonate(scene, end, SHELL_RADIUS, SHELL_DAMAGE, Viper.SHELL_NOISE)
	_own_blast = false


## Mitrailleuse de la rotule du flanc de la cible trop proche du canon.
func _fire_side_gun() -> void:
	var target := _close_target
	if target == null or not is_instance_valid(target) or target.is_dead or _side_cooldown > 0.0:
		return
	if _side_rounds <= 0:
		_side_rounds = SIDE_BURST
		EventBus.noise_emitted.emit(global_position, Sabre.SIDE_NOISE, &"gunshot")
	_side_rounds -= 1
	_side_cooldown = SIDE_INTERVAL if _side_rounds > 0 else SIDE_PAUSE
	var side := 0 if to_local(target.global_position).x > 0.0 else 1
	var pivot := model.side_gun_pivots[side] if side < model.side_gun_pivots.size() else null
	var from := pivot.to_global(ViperModel.BALL_MUZZLE) if pivot else global_position + Vector3.UP * 8.0
	var aim := target.global_position + Vector3.UP * 1.0
	if pivot:
		pivot.look_at(aim, Vector3.UP)
	var rng := GameRng.of(self)
	var end := aim + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 0.6), rng.randf_range(-1, 1)) * 0.8
	var ignored: Array[RID] = [target.get_rid()]
	var riding := target.get(&"riding") as Sabre
	if riding:
		ignored.append_array(riding.body_rids())
	var chance := SIDE_HIT * Cover.measure(get_world_3d(), from, target.global_position, target.posture, ignored).hit_factor() / Viper.STAGE_SPREAD[damage_stage()]
	var scene := _scene()
	if rng.randf() < chance:
		end = aim
		if not (riding and riding.shields_rider(SIDE_DAMAGE, from)):
			ShotImpact.hit(scene, target, aim, from, SIDE_DAMAGE, false)
			target.health.take_damage(SIDE_DAMAGE)
	Tracer.spawn(scene, from, end, Color(1.0, 0.55, 0.3))
	Sfx.play_at(&"shot", from, 1.0)


func _scene() -> Node3D:
	var scene := get_tree().current_scene as Node3D
	return scene if scene else get_parent() as Node3D


# --- Dégâts ---------------------------------------------------------------------

## Palier de dégâts, comme le Viper : 0 intact, 1 touché, 2 en feu.
func damage_stage() -> int:
	if is_wrecked:
		return 0
	var share := structure / STRUCTURE
	if share < Viper.STAGE_BURNING:
		return 2
	if share < Viper.STAGE_TOUCHED:
		return 1
	return 0


## Balle reçue : le blindage n'en laisse passer qu'une infime part.
func take_shot(damage: float, _at: Vector3, _from: Vector3) -> void:
	_damage(damage * BULLET_SHARE)


## Souffle d'une explosion à `at`, de rayon `radius` (charge, roquette,
## mine, obus) : compté depuis la caisse, longue de près de 30 m.
func blast(at: Vector3, radius: float) -> void:
	if is_wrecked or _own_blast:
		return
	var local := to_local(at)
	var outside := Vector3(maxf(absf(local.x) - FOOTPRINT.size.x * 0.4, 0.0), 0.0, maxf(absf(local.z) - FOOTPRINT.size.z * 0.4, 0.0)).length()
	if outside > radius:
		return
	_damage(STRUCTURE * BLAST_SHARE * (1.0 - outside / radius))


func _damage(amount: float) -> void:
	if is_wrecked:
		return
	structure = maxf(structure - amount, 0.0)
	_wait_left = 0.0
	if structure <= 0.0:
		_wreck()
		return
	_show_damage()


## Fumée sous 50 %, feu et roue de tête arrachée sous 25 %.
func _show_damage() -> void:
	var stage := damage_stage()
	if stage >= 1 and _smoke == null:
		_smoke = Sabre.make_smoke()
		_smoke.position = Vector3(0.6, 6.0, 7.0)
		_smoke.amount = 40
		_smoke.lifetime = 4.0
		_smoke.emission_sphere_radius = 1.5
		_smoke.scale_amount_min = 2.5
		_smoke.scale_amount_max = 5.0
		add_child(_smoke)
	if _smoke:
		_smoke.emitting = stage >= 1 or is_wrecked
		_smoke.color = Color(0.1, 0.09, 0.08, 0.75) if stage >= 2 or is_wrecked else Color(0.4, 0.39, 0.37, 0.55)
	if stage >= 2 and _fire == null:
		_fire = Viper.make_fire()
		_fire.position = Vector3(-1.6, 5.3, 11.0)
		add_child(_fire)
	if _fire:
		_fire.emitting = stage >= 2
	model.lose_head_wheel(stage >= 2, get_parent() if stage > _stage_shown else null)
	_stage_shown = stage


## Épave : noircie, démembrée, fumante ; objectif rempli.
func _wreck() -> void:
	is_wrecked = true
	if _sounds:
		_sounds.stop()
	if _trail:
		_trail.stop()
	_target = null
	_close_target = null
	var char := StandardMaterial3D.new()
	char.albedo_color = Color(0.12, 0.11, 0.1)
	char.roughness = 1.0
	for node in model.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = char
	model.light_cabin(false)
	model.wreck()
	_show_damage()
	if _fire:
		_fire.emitting = false
	Explosion.detonate(get_parent(), global_position + Vector3.UP, 3.0, 0.0, 60.0)
	EventBus.sight_blockers_changed.emit()
	if objective_id != &"":
		EventBus.objective_completed.emit(objective_id)


# --- Sauvegarde -----------------------------------------------------------------

## Sauvegarde rapide (`QuickSave`).
func save_state() -> Dictionary:
	return {"position": global_position, "yaw": global_rotation.y, "structure": structure, "wrecked": is_wrecked,
		"route": _route_index, "arrived": arrived, "wait": _wait_left}


func load_state(data: Dictionary) -> void:
	global_position = data.get("position", global_position)
	global_rotation.y = data.get("yaw", global_rotation.y)
	structure = data.get("structure", STRUCTURE)
	_route_index = data.get("route", 0)
	arrived = data.get("arrived", false)
	_wait_left = data.get("wait", 0.0)
	_target = null
	_close_target = null
	if data.get("wrecked", false):
		if not is_wrecked:
			_wreck()
		return
	_show_damage()
	_next_point()

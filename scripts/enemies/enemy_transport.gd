class_name EnemyTransport
extends Node3D
## Appareil ennemi qui amène des renforts (`Reinforcements.aircraft`) :
## Osprey ou DAP, en vol réaliste comme ceux du joueur. Il arrive de loin
## derrière le point de pose en freinant, descend, se pose, ouvre sa rampe
## (ou ses portes) ; les soldats en sortent un à un (`on_landed`, avec
## leurs points de sortie), puis il referme et repart vers l'avant avant
## de disparaître. On l'entend (son des rotors), mais il n'attire pas les
## gardes (c'est le leur).
##
## Livrée ennemie (sable). Il survole le relief : son approche se relève
## au-dessus de ce qu'elle croise (`CLEARANCE`). Sa coque arrête les balles
## et les encaisse (`STRUCTURE`, comme celle du joueur) ; à zéro, ou soufflé
## par une explosion, il tombe là où il est et brûle : ceux encore à bord
## ne débarquent pas (`destroyed`, `on_destroyed`). L'épave reste en décor,
## sans collision.

enum Airframe { OSPREY = 1, DAP = 2 }

## Arrivée : recul (m), hauteur de départ au-dessus du stationnaire (m),
## vitesse de départ (m/s) ; stationnaire avant la pose (m), durée de la
## descente (s) ; attente rampe ouverte avant de repartir (s) ; départ :
## accélération (m/s²), montée (m/s²), durée (s).
const APPROACH_DISTANCE := 160.0
const APPROACH_RISE := 30.0
const APPROACH_SPEED := 26.0
const HOVER_HEIGHT := 8.0
const DESCENT_TIME := 5.0
const UNLOAD_TIME := 7.0
const DEPART_ACCEL := 3.5
const DEPART_CLIMB := 1.2
const DEPART_TIME := 11.0
## Sortie : distance au-delà du bout de la rampe ou du marchepied (m).
const EXIT_AHEAD := 1.5
## Survol du relief : marge au-dessus des obstacles (m), pente de la
## remontée (m par m parcouru), distance du point de pose en deçà de
## laquelle on ne regarde plus le sol (le stationnaire et la descente sont
## au mission designer), nombre de points examinés sur l'approche.
const CLEARANCE := 12.0
const CLIMB_SLOPE := 0.35
const CLEAR_UNTIL := 30.0
const TERRAIN_SAMPLES := 48
## Masque des rayons de survol : sol et obstacles.
const TERRAIN_MASK := 0b11
## Structure et dégâts : comme les appareils du joueur.
const STRUCTURE := Tiltrotor.STRUCTURE
## Chute d'un appareil abattu en vol (s).
const FALL_TIME := 2.4

var model: TiltrotorModel
## Appelé une fois posé, rampe ouverte : `on_landed(sorties: Array[Vector3])`.
var on_landed: Callable
## Appelé quand il est détruit (en vol ou posé).
var on_destroyed: Callable
## Attente posé, rampe ouverte, avant de repartir (s).
var stay_time: float = UNLOAD_TIME
## Vrai une fois reparti (`depart`).
var departing: bool = false
## Temps de vol déjà écoulé au départ (s), pour `elapsed`.
var _depart_offset: float = 0.0
var structure: float = STRUCTURE
var destroyed: bool = false
var _hull: VehiclePart
var _hull_boxes: Array[AABB] = []
var _flight: Tween
## Relèvement de l'approche au-dessus du relief (m), par point examiné.
var _lift: PackedFloat32Array = PackedFloat32Array()
var _landing: Vector3
var _last := Vector3.INF
var _velocity := Vector3.ZERO
var _acceleration := Vector3.ZERO
var _sound: AudioStreamPlayer3D


## Lance l'arrivée d'un appareil `airframe` qui se posera en `landing` (cap
## de son -Z) sous `parent`. `start_at` (s) : reprise d'un vol en cours
## (sauvegarde rapide), le vol est avancé d'autant.
static func dispatch(parent: Node, landing: Transform3D, airframe: int, landed: Callable, start_at: float = 0.0, stay: float = UNLOAD_TIME) -> EnemyTransport:
	var transport := EnemyTransport.new()
	transport.name = "EnemyTransport"
	transport.on_landed = landed
	transport.stay_time = stay
	parent.add_child(transport)
	transport._fly(landing, airframe)
	if start_at > 0.0 and transport._flight:
		transport._flight.custom_step(start_at)
	return transport


func _enter_tree() -> void:
	add_to_group(Explosion.VEHICLES_GROUP)


## Temps écoulé depuis le départ de l'approche (s), pour la sauvegarde.
func elapsed() -> float:
	return _depart_offset + (_flight.get_total_elapsed_time() if _flight and _flight.is_valid() else 0.0)


func _fly(landing: Transform3D, airframe: int) -> void:
	model = DapModel.new() if airframe == Airframe.DAP else OspreyModel.new()
	model.name = "Model"
	model.livery = TiltrotorModel.Livery.ENEMY
	model.tail_number = ""
	add_child(model)
	model.set_ramp_closed(true)
	model.rotor_speed = Tiltrotor.FLIGHT_ROTOR_SPEED
	var yaw := landing.basis.get_euler().y
	global_rotation = Vector3(0, yaw, 0)
	_landing = landing.origin
	_build_sound()
	var back := global_basis.z
	var hover := _landing + Vector3.UP * HOVER_HEIGHT
	var time := 2.0 * APPROACH_DISTANCE / APPROACH_SPEED
	var brake := APPROACH_SPEED / time
	var straight := func(t: float) -> Vector3:
		var left := 0.5 * brake * (time - t) * (time - t)
		return hover + back * left + Vector3.UP * (APPROACH_RISE * left / APPROACH_DISTANCE)
	_lift = _terrain_lift(straight, time, brake)
	var at := func(t: float) -> Vector3:
		return straight.call(t) + Vector3.UP * _lift_at(t / time)
	global_position = at.call(0.0)
	model.prepare_arrival(APPROACH_SPEED)
	_build_hull()
	var flight := create_tween()
	_flight = flight
	flight.tween_method(func(t: float) -> void: global_position = at.call(t), 0.0, time, time)
	flight.tween_property(self, "global_position", _landing, DESCENT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	flight.tween_callback(func() -> void:
		Sfx.play_at(&"clink", _landing + Vector3.UP, -4.0)
		model.set_ramp_closed(false, model.ramp_time))
	flight.tween_interval(model.ramp_time)
	flight.tween_callback(func() -> void:
		if on_landed.is_valid():
			on_landed.call(exit_points()))
	flight.tween_interval(stay_time)
	flight.tween_callback(depart)


## Referme la rampe et repart vers l'avant, puis disparaît. Posé, il peut
## partir plus tôt (vol interrompu) ; sans effet s'il est déjà reparti.
func depart() -> void:
	if departing or destroyed:
		return
	departing = true
	if _flight and _flight.is_valid():
		_depart_offset = _flight.get_total_elapsed_time()
		_flight.kill()
	var flight := create_tween()
	_flight = flight
	flight.tween_callback(func() -> void: model.set_ramp_closed(true, model.ramp_time))
	flight.tween_interval(model.ramp_time)
	var start := {}
	flight.tween_callback(func() -> void: start["from"] = global_position)
	flight.tween_method(func(t: float) -> void:
		if start.is_empty():
			return
		global_position = (start["from"] as Vector3) - global_basis.z * (0.5 * DEPART_ACCEL * t * t) \
			+ Vector3.UP * (0.5 * DEPART_CLIMB * t * t + minf(t, 2.0) * 2.0), 0.0, DEPART_TIME, DEPART_TIME)
	flight.tween_callback(queue_free)


## Relèvement de l'approche (m), point par point : de quoi passer
## `CLEARANCE` m au-dessus du sol et des obstacles croisés, en remontant
## assez tôt (pente `CLIMB_SLOPE`) ; rien près du point de pose.
func _terrain_lift(path: Callable, time: float, brake: float) -> PackedFloat32Array:
	var need := PackedFloat32Array()
	var along := PackedFloat32Array()
	need.resize(TERRAIN_SAMPLES + 1)
	along.resize(TERRAIN_SAMPLES + 1)
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	# Les autres appareils de renforts (en vol, ou en cours de remplacement
	# au chargement) ne sont pas du relief.
	var others: Array[RID] = []
	if is_inside_tree():
		for node in get_tree().get_nodes_in_group(Explosion.VEHICLES_GROUP):
			if node is EnemyTransport and (node as EnemyTransport)._hull:
				others.append((node as EnemyTransport)._hull.get_rid())
	for k in TERRAIN_SAMPLES + 1:
		var t := time * float(k) / TERRAIN_SAMPLES
		var left := 0.5 * brake * (time - t) * (time - t)
		along[k] = left
		need[k] = 0.0
		if space == null or left < CLEAR_UNTIL:
			continue
		var point: Vector3 = path.call(t)
		var query := PhysicsRayQueryParameters3D.create(Vector3(point.x, point.y + 400.0, point.z), Vector3(point.x, _landing.y - 50.0, point.z), TERRAIN_MASK, others)
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			need[k] = maxf((hit["position"] as Vector3).y + CLEARANCE - point.y, 0.0)
	var lift := PackedFloat32Array()
	lift.resize(TERRAIN_SAMPLES + 1)
	for k in TERRAIN_SAMPLES + 1:
		var best := 0.0
		for j in TERRAIN_SAMPLES + 1:
			if need[j] > 0.0:
				best = maxf(best, need[j] - absf(along[k] - along[j]) * CLIMB_SLOPE)
		lift[k] = best
	return lift


## Relèvement à l'avancement `share` (0 à 1) de l'approche.
func _lift_at(share: float) -> float:
	if _lift.is_empty():
		return 0.0
	var at := clampf(share, 0.0, 1.0) * (_lift.size() - 1)
	var k := mini(int(at), _lift.size() - 2)
	return lerpf(_lift[k], _lift[k + 1], at - k)


## Coque : boîtes de collision du modèle (couche des obstacles), qui suivent
## son assiette ; les balles qu'elle reçoit vont à l'appareil.
func _build_hull() -> void:
	_hull = VehiclePart.new()
	_hull.name = "Hull"
	_hull.vehicle = self
	_hull.collision_layer = Tiltrotor.LAYER_OCCLUDERS
	_hull.collision_mask = 0
	model.add_child(_hull)
	for box: AABB in model.collision_boxes()["hull"]:
		_hull.add_box(box)
		_hull_boxes.append(box)


## Chaleur d'une torchère (`OilRig`).
func take_heat(damage: float) -> void:
	if destroyed:
		return
	structure = maxf(structure - damage, 0.0)
	if structure <= 0.0:
		destroy()


## Balle reçue (tir libre, mitrailleuses de véhicule).
func take_shot(damage: float, _at: Vector3, _from: Vector3) -> void:
	if destroyed:
		return
	structure = maxf(structure - damage * Tiltrotor.BULLET_SHARE, 0.0)
	if structure <= 0.0:
		destroy()


## Souffle d'une explosion (`Explosion`) : détruit s'il touche la coque.
func blast(at: Vector3, radius: float) -> void:
	if destroyed or _hull == null:
		return
	var local := _hull.to_local(at)
	for box in _hull_boxes:
		if local.distance_to(local.clamp(box.position, box.end)) <= radius * Tiltrotor.BLAST_SHARE:
			destroy()
			return


## Détruit : il tombe là où il est (s'il vole), explose et brûle ; ceux
## encore à bord ne débarquent pas.
func destroy() -> void:
	if destroyed:
		return
	destroyed = true
	structure = 0.0
	if _flight:
		_flight.kill()
		_flight = null
	model.set_wrecked()
	if _sound:
		_sound.stop()
	if on_destroyed.is_valid():
		on_destroyed.call()
	var ground := _ground_below()
	if global_position.y - ground > 0.5:
		var fall := create_tween()
		fall.tween_property(self, "global_position:y", ground, FALL_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_callback(_crash)
	else:
		_crash()


## Hauteur du sol sous l'appareil (son point de pose à défaut).
func _ground_below() -> float:
	if not is_inside_tree():
		return _landing.y
	var from := global_position + Vector3.UP * 2.0
	var query := PhysicsRayQueryParameters3D.create(from, Vector3(from.x, _landing.y - 100.0, from.z), TERRAIN_MASK)
	if _hull:
		query.exclude = [_hull.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return (hit["position"] as Vector3).y if not hit.is_empty() else _landing.y


## Au sol : explosion des réservoirs, épave en feu, sans collision.
func _crash() -> void:
	Explosion.detonate(get_parent(), global_position + Vector3.UP * 1.5, Tiltrotor.FUEL_RADIUS, Tiltrotor.FUEL_DAMAGE, Tiltrotor.FUEL_NOISE)
	var fire := Viper.make_fire()
	fire.position = Vector3(0.0, 2.0, 0.0)
	add_child(fire)
	fire.emitting = true
	if _hull:
		_hull.collision_layer = 0
	remove_from_group(Explosion.VEHICLES_GROUP)


## Points de sortie au sol (monde) : devant le bout de la rampe (Osprey) ou
## du marchepied de la porte (DAP).
func exit_points() -> Array[Vector3]:
	var tip := model.ramp_tip_local()
	var out := Vector3(tip.x, 0.0, tip.z - (model.cabin_front + model.cabin_back) * 0.5)
	var spot := tip + (out.normalized() if out.length() > 0.01 else Vector3.BACK) * EXIT_AHEAD
	spot.y = 0.0
	return [model.to_global(spot)]


func _build_sound() -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx == null:
		return
	_sound = AudioStreamPlayer3D.new()
	_sound.name = "RotorSound"
	_sound.stream = sfx.stream(model.rotor_sound)
	_sound.bus = &"SFX"
	_sound.position = Vector3(0, 4.5, 0)
	_sound.unit_size = 22.0
	_sound.max_distance = Tiltrotor.ROTOR_SOUND_RANGE
	_sound.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(_sound)
	_sound.play()


func _physics_process(delta: float) -> void:
	if model == null or delta <= 0.0 or destroyed:
		return
	# Assiette, nacelles, train et disque d'après le mouvement mesuré.
	var here := global_position
	if _last == Vector3.INF:
		_last = here
	var measured := (here - _last) / delta
	var smoothed := _velocity.lerp(measured, 1.0 - exp(-10.0 * delta))
	_acceleration = _acceleration.lerp((smoothed - _velocity) / delta, 1.0 - exp(-4.0 * delta))
	_velocity = smoothed
	_last = here
	var to_local := global_basis.inverse()
	model.update_flight(to_local * _velocity, to_local * _acceleration, 0.0, maxf(here.y - _landing.y, 0.0), delta)

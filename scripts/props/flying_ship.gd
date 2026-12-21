@tool
class_name FlyingShip
extends StaticBody3D
## Vaisseau habitable à décollage vertical (`Pelican`, `Serenity`) : la
## porte-rampe, le vol et ce qu'il emporte.
##
## La cellule (`airframe`) porte le modèle et l'aménagement ; c'est elle qui
## vole. Les collisions restent au sol et sont coupées pendant le vol.
##
## Vol (`fly_circuit`) : la rampe se ferme, les réacteurs montent en régime,
## l'appareil s'élève à la verticale, bascule ses propulseurs, fait un tour à
## gauche et se repose à sa place. Tout ce qui est à bord (opérateurs,
## ennemis, caisses) est figé et emporté (`CARRIER_META`) : la caméra et les
## vues subjectives le suivent. Le vaisseau règle son vol dans `_init`
## (hauteurs, vitesse, durées, son) et dessine ses effets (`_set_tilt`,
## `_show_power`).

const GROUP := &"flying_ships"
const LAYER_FLOOR := 1 << 0
const LAYER_OCCLUDERS := 1 << 1
const CHECK_INTERVAL := 0.1
## Méta d'un opérateur emporté : la cellule (Node3D) qui le porte.
const CARRIER_META := &"carrier"
## Vitesse la plus faible sur le trajet (m/s), pas du trajet (m).
const CREEP_SPEED := 0.8
const PATH_STEP := 4.0
## Assiette : piqué par accélération (radians par m/s²), inclinaison par
## vitesse de virage (s), maximum (radians), lissage.
const PITCH_PER_ACCEL := 0.018
const BANK_PER_TURN := 1.1
const BANK_MAX := 0.42
const ATTITUDE_SMOOTHING := 1.8
## Hauteur où le bruit ne s'entend plus au sol (m), intervalle (s).
const NOISE_CEILING := 100.0
const NOISE_INTERVAL := 1.5
## Après l'atterrissage, les zones à bord voient les opérateurs « entrer » à
## nouveau : elles sont ignorées pendant ce temps (s).
const LANDING_GRACE := 1.0

enum Flight { PARKED, WARMING, CLOSING, SPOOLING, LIFTING, CRUISING, DESCENDING }

## Porte-rampe : 0 fermée, 1 au sol.
@export_range(0.0, 1.0) var cargo_open: float = 0.0:
	set(value):
		cargo_open = clampf(value, 0.0, 1.0)
		_pose_ramp()

## Objectif rempli après un tour avec au moins un opérateur à bord.
@export var flight_objective: StringName = &""

## Réglages du vaisseau : manœuvre de la rampe (s) ; hauteurs du stationnaire
## et du circuit (m), vitesse (m/s), accélération et freinage (m/s²),
## longueur des branches et rayon des virages (m).
var open_time: float = 5.0
var hover_height: float = 20.0
var circuit_height: float = 45.0
var top_speed: float = 32.0
var accel: float = 4.0
var brake: float = 3.0
var leg: float = 220.0
var turn_radius: float = 100.0
## Durées (s) : mise en régime, montée et descente à la verticale.
var spool_time: float = 2.5
var lift_time: float = 8.0
var descent_time: float = 10.0
## Bascule des propulseurs (0 : poussée verticale, 1 : vers l'arrière) :
## vitesses où elle commence et finit (m/s), rapidité (par s), et position
## au sol.
var tilt_speeds := Vector2(3.0, 24.0)
var tilt_rate: float = 0.35
var parked_tilt: float = 0.0
## Réacteurs : volume et hauteur du son, portée ; bruit au sol à plein
## régime (m).
var engine_volume := Vector2(-22.0, 4.0)
var engine_pitch := Vector2(0.75, 1.3)
var engine_range: float = 500.0
var engine_noise: float = 70.0

## Emplacement d'un petit appareil dans la soute (`Tiltrotor.dock`), nez vers
## l'avant, au plancher (repère du nœud ; INF : aucun) ; point d'alignement
## devant la porte (z), point d'attente sur le côté (x) ; nom affiché.
var dock_spot := Vector3.INF
var dock_gate: float = 0.0
var dock_side: float = 0.0
var dock_name: String = ""
## Appareil garé dans la soute, ou qui y manœuvre (`bay_busy`).
var hosted: Node3D
var bay_busy: bool = false

## Cellule mobile : modèle et aménagement.
var airframe: Node3D
var flight: Flight = Flight.PARKED
## Régime des réacteurs (0 à 1).
var power: float = 0.0
## Trajet sans retour : pas de freinage au bout (`_on_departed`).
var one_way: bool = false

var _ramp_floor: StaticBody3D
var _door_plug: StaticBody3D
var _tween: Tween
var _tilt: float = 0.0
var _path: Curve3D
var _travel: float = 0.0
var _phase_time: float = 0.0
var _last_speed: float = 0.0
var _yaw: float = 0.0
var _pitch: float = 0.0
var _bank: float = 0.0
## Emportés : nœud → [place dans la cellule, mode de traitement, couche].
var _carried: Dictionary = {}
var _engine: AudioStreamPlayer3D
var _noise_left: float = 0.0
var _grace_left: float = 0.0


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group(QuickSave.GROUP)
		add_to_group(GROUP)


# --- À définir par le vaisseau ----------------------------------------------

## Vrai si `at` (repère de la cellule) est à bord.
func _holds(_at: Vector3) -> bool:
	return false


## Pose la rampe selon `cargo_open`.
func _pose_ramp() -> void:
	pass


## Trajet du prochain vol (règle aussi `one_way`).
func _flight_path() -> Curve3D:
	return circuit_path()


## Bascule les propulseurs.
func _set_tilt(_amount: float) -> void:
	pass


## Régime au sol, rampe en mouvement comprise.
func _parked_power() -> float:
	return 0.0


## Effets des réacteurs selon `power`, à chaque image.
func _show_power(_delta: float) -> void:
	pass


## À chaque image physique, en vol ou non.
func _tick(_delta: float) -> void:
	pass


## Bout d'un trajet sans retour.
func _on_departed() -> void:
	pass


# --- Porte-rampe ------------------------------------------------------------

## Rampe praticable (au sol) ou porte fermée ; recalcule la navigation.
func _apply_door(down: bool) -> void:
	if _ramp_floor == null:
		return
	_ramp_floor.collision_layer = LAYER_FLOOR if down else 0
	_door_plug.collision_layer = 0 if down else LAYER_OCCLUDERS
	if is_inside_tree() and not Engine.is_editor_hint():
		EventBus.navigation_obstacle_moved.emit()


## Vrai si la rampe est au sol (on entre à pied).
func ramp_down() -> bool:
	return _ramp_floor != null and _ramp_floor.collision_layer != 0


func open_cargo() -> void:
	_animate(1.0)
	_tween.tween_callback(_apply_door.bind(true))


## Referme : la rampe cesse d'être praticable dès qu'elle se relève.
func close_cargo() -> void:
	_apply_door(false)
	_animate(0.0)


func toggle_cargo() -> void:
	# Un appareil entre ou sort : la rampe reste ouverte.
	if bay_busy:
		EventBus.radio_message.emit("Pilote : « Appareil en manœuvre dans la soute. La rampe reste ouverte. »")
		return
	if cargo_open < 0.5:
		open_cargo()
	else:
		close_cargo()


func _animate(goal: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "cargo_open", goal, open_time * absf(goal - cargo_open))


# --- Appareil dans la soute -------------------------------------------------

## Place de l'appareil garé (monde).
func dock_place() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, dock_spot)


## Raison pour laquelle `craft` ne peut ni entrer ni sortir (vide : il peut).
func dock_problem(craft: Node3D) -> String:
	if flight != Flight.PARKED:
		return dock_name + " est en vol"
	if bay_busy:
		return "manœuvre en cours dans la soute"
	if is_instance_valid(hosted) and hosted != craft:
		return "soute déjà occupée"
	for node in get_tree().get_nodes_in_group(&"climbables"):
		var crate := node as Climbable
		if crate and not crate.is_broken and _in_lane(crate.global_position, 1.0):
			return "caisse sur le passage"
	return ""


## Vrai si personne n'est sur la rampe ni sur le passage de `craft`.
func lane_clear(craft: Tiltrotor) -> bool:
	for group: StringName in [&"commandos", Enemy.ALL_GROUP, &"vips"]:
		for node in get_tree().get_nodes_in_group(group):
			var unit := node as Node3D
			if unit and _in_lane(unit.global_position, 0.6) and not craft.cabin_contains(unit.global_position + Vector3.UP * 0.3):
				return false
	return true


## Vrai si `point` (monde) est sur la rampe ou l'emplacement (demi-largeur
## d'un appareil : 6 m), à `margin` près.
func _in_lane(point: Vector3, margin: float) -> bool:
	var at := to_local(point)
	return absf(at.x) < 6.0 + margin and at.z > ramp_end() - margin and at.z < dock_spot.z + 8.4 + margin \
			and at.y > -0.5 and at.y < dock_spot.y + 7.0


## Bout de la rampe au sol (z).
func ramp_end() -> float:
	return 0.0


# --- Vol --------------------------------------------------------------------

## Vrai du décollage à l'atterrissage.
func is_flying() -> bool:
	return flight > Flight.CLOSING


## Vrai si l'appareil, posé, répond aux zones.
func is_ready() -> bool:
	return flight == Flight.PARKED and _grace_left <= 0.0


## Fait un tour de piste (refuse s'il est déjà parti) ; referme la rampe.
func fly_circuit() -> bool:
	if flight != Flight.PARKED or airframe == null:
		return false
	if bay_busy:
		EventBus.radio_message.emit("Pilote : « Appareil en manœuvre dans la soute. J'attends. »")
		return false
	flight = Flight.CLOSING
	EventBus.radio_message.emit("Pilote : « Je ferme la rampe. On décolle, accrochez-vous. »")
	if cargo_open > 0.0:
		close_cargo()
		_tween.tween_callback(_take_off)
	else:
		_take_off()
	return true


func _take_off() -> void:
	_path = _flight_path()
	_travel = 0.0
	_last_speed = 0.0
	_yaw = 0.0
	_pitch = 0.0
	_bank = 0.0
	_grab()
	_set_solid(false)
	_enter_phase(Flight.SPOOLING)


func _enter_phase(next: Flight) -> void:
	flight = next
	_phase_time = 0.0


## Trajet en croisière, du stationnaire au stationnaire : montée, demi-tour à
## gauche, vent arrière, demi-tour, descente (repère de l'appareil posé).
func circuit_path() -> Curve3D:
	return circuit_curve(turn_radius, leg, hover_height, circuit_height)


## Ce trajet pour un rayon de virage, des branches et des hauteurs donnés (m) ;
## sert aussi au tour de piste d'un convertible (`Tiltrotor.fly_tour`).
static func circuit_curve(r: float, length: float, low_height: float, high_height: float) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = 1.0
	var straight := func(x: float, from: float, to: float, low: float, high: float) -> void:
		var steps := ceili(absf(to - from) / PATH_STEP)
		for i in steps:
			var t := float(i) / steps
			curve.add_point(Vector3(x, lerpf(low, high, smoothstep(0.15, 1.0, t)), lerpf(from, to, t)))
	var turn := func(z: float, from: float) -> void:
		var steps := ceili(PI * r / PATH_STEP)
		for i in steps:
			var a := from + PI * i / steps
			curve.add_point(Vector3(-r + r * cos(a), high_height, z - r * sin(a)))
	straight.call(0.0, 0.0, -length, low_height, high_height)
	turn.call(-length, 0.0)
	straight.call(-2.0 * r, -length, length, high_height, high_height)
	turn.call(length, PI)
	# Symétrique de la montée : la descente finit en palier.
	var count := ceili(length / PATH_STEP)
	for i in count + 1:
		var t := float(i) / count
		curve.add_point(Vector3(0.0, lerpf(high_height, low_height, smoothstep(0.0, 0.85, t)), length * (1.0 - t)))
	return curve


## Vitesse à la distance `at` d'un trajet de longueur `total`.
func cruise_speed(at: float, total: float) -> float:
	return speed_at(at, total, top_speed, accel, brake)


static func speed_at(at: float, total: float, top: float, speeding: float, braking: float) -> float:
	var start := CREEP_SPEED * CREEP_SPEED
	return minf(top, minf(sqrt(start + 2.0 * speeding * maxf(at, 0.0)), sqrt(start + 2.0 * braking * maxf(total - at, 0.0))))


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or airframe == null:
		return
	_grace_left -= delta
	_update_engines(delta)
	_tick(delta)
	if not is_flying():
		_move_tilt(parked_tilt, delta)
		return
	_phase_time += delta
	var at := Vector3.ZERO
	var pitch_goal := 0.0
	var bank_goal := 0.0
	var tilt_goal := 0.0
	match flight:
		Flight.SPOOLING:
			if _phase_time >= spool_time:
				_enter_phase(Flight.LIFTING)
		Flight.LIFTING:
			at.y = hover_height * smoothstep(0.0, 1.0, _phase_time / lift_time)
			if _phase_time >= lift_time:
				_enter_phase(Flight.CRUISING)
		Flight.CRUISING:
			var total := _path.get_baked_length()
			var speed := cruise_speed(_travel, INF if one_way else total)
			_travel += speed * delta
			at = _path.sample_baked(_travel)
			var ahead := _path.sample_baked(minf(_travel + 5.0, total)) - _path.sample_baked(maxf(_travel - 5.0, 0.0))
			var yaw := atan2(-ahead.x, -ahead.z)
			bank_goal = clampf(wrapf(yaw - _yaw, -PI, PI) / delta * BANK_PER_TURN, -BANK_MAX, BANK_MAX)
			_yaw = yaw
			# Il pique en accélérant, se cabre en freinant.
			pitch_goal = -(speed - _last_speed) / delta * PITCH_PER_ACCEL
			_last_speed = speed
			tilt_goal = smoothstep(tilt_speeds.x, tilt_speeds.y, speed)
			if _travel >= total and one_way:
				_on_departed()
				return
			if _travel >= total:
				_yaw = 0.0
				_enter_phase(Flight.DESCENDING)
		Flight.DESCENDING:
			at.y = hover_height * (1.0 - smoothstep(0.0, 1.0, _phase_time / descent_time))
			if _phase_time >= descent_time:
				_land()
				return
	_move_tilt(tilt_goal, delta)
	var blend := 1.0 - exp(-ATTITUDE_SMOOTHING * delta)
	_pitch = lerpf(_pitch, pitch_goal, blend)
	_bank = lerpf(_bank, bank_goal, blend)
	airframe.transform = Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, _bank)), at)
	_carry()


func _move_tilt(goal: float, delta: float) -> void:
	if _tilt != goal:
		_tilt = move_toward(_tilt, goal, tilt_rate * delta)
		_set_tilt(_tilt)


func _land() -> void:
	airframe.transform = Transform3D.IDENTITY
	flight = Flight.PARKED
	_grace_left = LANDING_GRACE
	_set_solid(true)
	var travelled := _carried.keys().any(func(node: Variant) -> bool: return is_instance_valid(node) and node is Commando)
	_release()
	if travelled:
		EventBus.radio_message.emit("Pilote : « Posé. J'ouvre la rampe. »")
		open_cargo()
		if flight_objective != &"":
			EventBus.objective_completed.emit(flight_objective)


## Collisions de l'appareil : aucune en vol.
func _set_solid(solid: bool) -> void:
	collision_layer = LAYER_OCCLUDERS if solid else 0
	for body: Node in get_children():
		if body is StaticBody3D and body != _ramp_floor and body != _door_plug and not body is Climbable:
			(body as StaticBody3D).collision_layer = LAYER_FLOOR if solid else 0
	if solid:
		_apply_door(cargo_open >= 1.0)
	else:
		_ramp_floor.collision_layer = 0
		_door_plug.collision_layer = 0
		EventBus.navigation_obstacle_moved.emit()


## Emporte ce qui est à bord : opérateurs, ennemis et caisses.
func _grab() -> void:
	_carried.clear()
	for group: StringName in [&"commandos", Enemy.ALL_GROUP, &"climbables"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as CollisionObject3D
			if body == null or _carried.has(body) or not _holds(to_local(body.global_position)):
				continue
			if body is Commando:
				(body as Commando).stop()
				body.set_meta(CARRIER_META, airframe)
			_carried[body] = [airframe.global_transform.affine_inverse() * body.global_transform, body.process_mode, body.collision_layer]
			if body is Climbable:
				body.collision_layer = 0
			else:
				body.process_mode = Node.PROCESS_MODE_DISABLED
	# L'appareil garé dans la soute, arrimé.
	if is_instance_valid(hosted):
		_carried[hosted] = [airframe.global_transform.affine_inverse() * hosted.global_transform, hosted.process_mode, 0]
		hosted.process_mode = Node.PROCESS_MODE_DISABLED


func _carry() -> void:
	for body: Variant in _carried:
		if is_instance_valid(body):
			(body as Node3D).global_transform = airframe.global_transform * (_carried[body][0] as Transform3D)


func _release() -> void:
	_carry()
	for body: Variant in _carried:
		if not is_instance_valid(body):
			continue
		if body is Climbable:
			(body as Climbable).collision_layer = _carried[body][2]
		else:
			(body as Node).process_mode = _carried[body][1]
		if (body as Node).has_meta(CARRIER_META):
			(body as Node).remove_meta(CARRIER_META)
	_carried.clear()


## Opérateurs vivants à bord.
func passengers() -> Array[Commando]:
	var found: Array[Commando] = []
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and _holds(airframe.to_local(unit.global_position)):
			found.append(unit)
	return found


# --- Réacteurs --------------------------------------------------------------

func _build_engine_sound(at: Vector3) -> void:
	_engine = AudioStreamPlayer3D.new()
	_engine.name = "EngineSound"
	_engine.stream = Sfx.stream(&"jet")
	_engine.bus = &"SFX"
	_engine.position = at
	_engine.unit_size = 35.0
	_engine.max_distance = engine_range
	airframe.add_child(_engine)


## Régime, effets, son, et bruit au sol (il intrigue les gardes).
func _update_engines(delta: float) -> void:
	var goal := _parked_power()
	match flight:
		Flight.SPOOLING, Flight.LIFTING, Flight.DESCENDING:
			goal = 1.0
		Flight.CRUISING:
			goal = 0.75
	power = move_toward(power, goal, delta * (0.45 if goal > power else 0.25))
	_show_power(delta)
	_noise_left -= delta
	var reach := engine_noise * power * clampf(1.0 - airframe.position.y / NOISE_CEILING, 0.0, 1.0)
	if reach > 1.0 and _noise_left <= 0.0:
		_noise_left = NOISE_INTERVAL
		var under := airframe.global_position
		EventBus.noise_emitted.emit(Vector3(under.x, global_position.y, under.z), reach, &"distraction")
	if _engine == null:
		return
	if power > 0.0:
		_engine.volume_db = lerpf(engine_volume.x, engine_volume.y, power)
		_engine.pitch_scale = lerpf(engine_pitch.x, engine_pitch.y, power)
		if not _engine.playing:
			_engine.play()
	elif _engine.playing:
		_engine.stop()


# --- Sauvegarde rapide ------------------------------------------------------

## En vol, l'appareil est enregistré posé.
func save_state() -> Dictionary:
	return {"open": cargo_open >= 0.5}


func load_state(data: Dictionary) -> void:
	if _tween:
		_tween.kill()
	cargo_open = 1.0 if data.get("open", false) else 0.0
	_apply_door(cargo_open >= 1.0)
	_enter_phase(Flight.PARKED)
	_grace_left = LANDING_GRACE


# --- Outils -----------------------------------------------------------------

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


## Quadrilatère d'un sol, face praticable vers le haut.
static func _quad(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for tri: Array in [[a, b, c], [a, c, d]]:
		var p: Vector3 = tri[0]
		var q: Vector3 = tri[1]
		var r: Vector3 = tri[2]
		faces.append_array([p, r, q] if (q - p).cross(r - p).y > 0.0 else [p, q, r])

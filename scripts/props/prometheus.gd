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
## Posé, il est solide (coque, bas-flancs, nacelles et jambes, en boîtes) :
## on passe sous le ventre (8,6 m), entre les jambes. En vol, d'autres
## collisions suivent le modèle : on peut le viser, pas le traverser à pied.
##
## Soute visitable : la plateforme ventrale est un ascenseur entre le sol
## (tablier à 0,6 m, rives inclinées tout autour) et le plancher de la soute
## (15 m) ; ce qu'elle porte voyage avec elle (`set_lift_down`). Dans la
## soute, une galerie le long du flanc bâbord monte au poste de pilotage
## (mezzanine à 23 m, face aux hublots) : il faut un opérateur au poste pour
## piloter. Un opérateur à bord fait couper la coque (vue en coupe, comme le
## Mantis). Au décollage, la plateforme remonte et tout ce qui est à bord
## (unités, véhicules) est emporté, figé, jusqu'à l'atterrissage.
## Insertion (`start_aboard`) : opérateurs et véhicules à bord dès le
## départ ; posé à l'arrivée, il descend sa plateforme.
##
## Zone de déclenchement (`trigger`) : l'action est la métadonnée
## `prometheus_action` de la zone : "toggle" (par défaut : décolle ou se
## pose), "tour" (tour de piste au-dessus de l'aire), "away" (s'en va, ou
## revient s'il est parti).

signal departed
signal arrived

const GROUP := &"prometheus"
const ENEMY_SCENE := "res://scenes/enemies/enemy.tscn"
## Plateforme : course complète (s). Coupe de la coque : hauteur de
## départ (au-dessus du toit), vitesse (m/s), intervalle des vérifications
## (s).
const LIFT_TIME := 8.0
const CUT_TOP := 34.0
const CUT_SPEED := 40.0
const CHECK_INTERVAL := 0.1
## Garde-corps de la galerie : commence à cette distance de son pied (m).
## Il court jusqu'au pied : la galerie ne s'aborde que par son bout (de
## côté, le bord de la planche fait une marche où l'on se coince).
const RAIL_FROM_FOOT := 0.0
## Renforts : écart des postes autour du point visé (m), écart entre deux
## départs de la rampe (s) ; arrivée hâtée par l'alarme (s), annonce (s).
const POST_SPREAD := 5.0
const UNLOAD_STAGGER := 0.8
## Délai avant le premier départ (la navigation se recalcule à l'atterrissage).
const UNLOAD_DELAY := 3.0
const ALARM_DELAY := 15.0
const ARRIVAL_WARNING := 20.0

## Collisions posé (couche des obstacles, comme les murs) et en vol
## (couche des objets : on peut tirer dessus et cliquer, la navigation ne
## les voit pas). Boîtes de la coque (m, repère du modèle), au plus près des
## sections du modèle.
const LAYER_FLOOR := 0b01
const LAYER_OBSTACLE := 0b10
const LAYER_FLYING := 0b10000
const HULL_BOXES: Array[AABB] = [
	# Bout du nez, plateau du nez, quille du nez, col.
	AABB(Vector3(-55.7, 17.0, -8.0), Vector3(13.7, 9.0, 16.0)),
	AABB(Vector3(-42.0, 19.0, -12.4), Vector3(15.5, 12.0, 24.8)),
	AABB(Vector3(-50.0, 11.5, -5.2), Vector3(24.0, 9.5, 10.4)),
	AABB(Vector3(-27.0, 13.5, -9.5), Vector3(3.0, 15.0, 19.0)),
	# Corps avant, corps arrière, quille arrière.
	AABB(Vector3(-24.5, 6.0, -15.5), Vector3(26.5, 24.5, 31.0)),
	AABB(Vector3(2.0, 8.6, -15.2), Vector3(38.0, 20.4, 30.4)),
	AABB(Vector3(21.0, 4.8, -8.0), Vector3(19.0, 4.0, 16.0)),
	# Queue.
	AABB(Vector3(40.0, 6.0, -12.0), Vector3(8.0, 18.0, 24.0)),
	AABB(Vector3(48.0, 7.0, -8.0), Vector3(7.7, 16.0, 16.0)),
	# Bas-flancs entre les nacelles.
	AABB(Vector3(2.0, 15.0, -24.4), Vector3(23.0, 10.0, 11.2)),
	AABB(Vector3(2.0, 15.0, 13.2), Vector3(23.0, 10.0, 11.2)),
]
## Nacelle (cylindre, posé ; sphère en vol) : rayon, bas et haut (m) ;
## jambes : demi-côté du carré qu'elles couvrent au sol, hauteur.
const POD_RADIUS := 9.5
const POD_BOTTOM := 11.6
const POD_TOP := 34.7
const LEGS_HALF := 10.5
const LEGS_HEIGHT := 12.4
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
## Dégâts : structure, part des dégâts d'une balle (blindage), dégâts
## d'une explosion au contact (moins avec la distance), seuils de fumée et
## de feu (part de la structure), chute de l'épave (s).
const STRUCTURE := 2400.0
const BULLET_SHARE := 0.1
const BLAST_DAMAGE := 500.0
const SMOKE_SHARE := 0.6
const FIRE_SHARE := 0.3
const FALL_TIME := 4.5
## Explosions de l'épave : rayon, dégâts, bruit.
const WRECK_BLAST := 14.0
const WRECK_DAMAGE := 160.0
const WRECK_NOISE := 150.0
## Régime des moteurs : montée et baisse (par seconde), ralenti posé
## moteurs tournants (pendant une manœuvre au sol).
const SPOOL_RATE := 0.4
## Projecteurs d'atterrissage allumés en manœuvre et en vol sous cette
## hauteur (m).
const LANDING_LIGHTS_BELOW := 80.0
## Souffle au sol : rayon, hauteur au-delà de laquelle il ne soulève plus
## rien (m, depuis les tuyères). Son des moteurs : portée (m), volume et
## hauteur au ralenti puis à plein régime.
const DUST_RADIUS := 65.0
const DUST_HEIGHT := 60.0
const DUST_SOURCE := 12.0
const ENGINE_RANGE := 400.0
const ENGINE_VOLUME := Vector2(-24.0, 4.0)
const ENGINE_PITCH := Vector2(0.55, 1.0)
## Hauteur au-dessus de laquelle les collisions en vol prennent le relais.
const FLYING_BODY_FROM := 10.0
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
## Objectif rempli quand il est détruit ("" : aucun).
@export var destroyed_objective: StringName = &""
@export_group("Mission")
## Extraction : quand toute l'équipe est à bord et les autres objectifs
## remplis, « Partir » l'emmène et réussit la mission ; détruit, la mission
## échoue.
@export var extraction: bool = false
@export var extraction_objective: StringName = &""
## Renforts ennemis débarqués à l'arrivée (posé au pied de la rampe), qui
## prennent position autour de `reinforcement_target` (à défaut, devant le
## nez).
@export_range(0, 24) var reinforcements: int = 0
@export var reinforcement_target: NodePath
## Absent au départ (`start_away`) : arrive tout seul au bout de ce délai
## (s, négatif : seulement sur `arrive`), plus tôt à l'alarme si
## `arrive_on_alarm`.
@export var arrival_delay: float = -1.0
@export var arrive_on_alarm: bool = false
## Insertion : opérateurs et véhicules à bord au départ de la mission
## (tablier remonté) ; posé à l'arrivée, il descend sa plateforme si
## `unload_on_arrival`.
@export var start_aboard: Array[NodePath] = []
@export var unload_on_arrival: bool = true
@export_group("")
## Hauteur du vol stationnaire au-dessus de son point (m).
@export_range(20.0, 200.0, 1.0) var hover_height: float = 40.0:
	set(value):
		hover_height = value
		if is_node_ready():
			_place(in_flight)

var model: PrometheusModel
## Parti par le bord de la carte (invisible).
var away: bool = false
## Structure restante (`STRUCTURE` neuf) ; détruit (épave).
var structure: float = STRUCTURE
var destroyed: bool = false
## Corps posé (repère du nœud) et corps en vol (suit le modèle ; sert
## d'épave).
var _body: StaticBody3D
var _flight_body: StaticBody3D
var _pod_shapes: Array[CollisionShape3D] = []
var _gauge: Label3D
var _dust: Downwash
var _engine: AudioStreamPlayer3D
var _fires: Array[Node3D] = []
## Plateforme en bas (tablier au sol), en mouvement ; ce qu'elle porte
## pendant la course (chose → [place de départ, mode, place visée]).
var lift_down: bool = true
var lift_moving: bool = false
var _lift_from: float = 0.0
var _lift_riders: Dictionary = {}
## Cargaison emportée en vol (chose → [place dans le repère du modèle,
## mode de traitement]).
var _carried: Dictionary = {}
## Soute vue en coupe (un opérateur y est).
var is_cut: bool = false
var _check_left: float = 0.0
## Corps : enveloppe de la soute (effacée en coupe), planchers, tablier ;
## posé (couches à `_solid`).
var _shell: StaticBody3D
var _floor: StaticBody3D
var _lift_body: StaticBody3D
var _fittings: StaticBody3D
var _hold_root: Node3D
var _solid: bool = true
## Soute active en vol stationnaire : ses corps suivent le modèle, les
## passagers y marchent et tirent par les portes ouvertes.
var _hold_live: bool = false
## Renforts débarqués ; arrivée automatique (temps restant, annonce faite).
var _spawned: Array[Enemy] = []
var arrival_left: float = -1.0
var _warned: bool = false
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
		add_to_group(Explosion.VEHICLES_GROUP)
		add_to_group(GROUP)


func _ready() -> void:
	model = PrometheusModel.new()
	model.name = "Model"
	add_child(model)
	_build_body()
	if not Engine.is_editor_hint():
		_dust = Downwash.make(DUST_RADIUS, DUST_HEIGHT)
		add_child(_dust)
		_build_engine_sound()
	_place(in_flight)
	_set_lift(lift_down and not in_flight, false)
	if not Engine.is_editor_hint():
		if not start_aboard.is_empty():
			_insert_at_start.call_deferred()
		# Unités posées dans la soute à l'éditeur : emportées si le vaisseau
		# vole ou est absent au départ.
		_grab_at_start.call_deferred()
	if start_away and not Engine.is_editor_hint():
		_vanish()
		arrival_left = arrival_delay
		if arrive_on_alarm:
			GameState.alert_level_changed.connect(_on_alert_changed)
	set_physics_process(not Engine.is_editor_hint())


func _grab_at_start() -> void:
	if not (in_flight or away):
		return
	for thing in _hold_things():
		if _carried.has(thing):
			continue
		var feet := thing.global_position + Vector3.UP * 0.3
		if _in_hold_local(model.to_local(feet)) or _on_deck_local(model.to_local(feet)):
			if thing is Commando:
				(thing as Commando).stop()
			_carried[thing] = [model.global_transform.affine_inverse() * thing.global_transform, thing.process_mode]
			thing.process_mode = Node.PROCESS_MODE_DISABLED
	_carry()


func _insert_at_start() -> void:
	var things: Array[Node3D] = []
	for path in start_aboard:
		var thing := get_node_or_null(path) as Node3D
		if thing:
			things.append(thing)
	insert(things)


## Vrai pendant un décollage, un atterrissage ou un trajet en vol.
func is_moving() -> bool:
	return (_flight != null and _flight.is_running()) or not _path.is_empty() or not is_nan(_final_heading)


## Décollage : configuration de vol (pieds repliés, nacelles basculées),
## puis montée à `hover_height`. Renvoie faux s'il vole déjà, manœuvre ou
## est parti.
func take_off() -> bool:
	if in_flight or is_moving() or away or destroyed or lift_moving:
		return false
	if lift_down:
		if lift_blocker() != "":
			return false
		_set_lift(false, true)
	_pos = Vector3.ZERO
	_heading = 0.0
	_flight = create_tween()
	# Plateforme remontée, la cargaison est saisie, puis il décolle.
	_flight.tween_interval(LIFT_TIME + 0.2 if lift_moving else 0.01)
	_flight.tween_callback(func() -> void:
		_grab_cargo()
		_steering = true
		in_flight = true
		_steering = false
		_set_solid(false))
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
	if not in_flight or is_moving() or away or destroyed:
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
	if not in_flight or is_moving() or away or destroyed:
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
	if is_moving() or away or destroyed:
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
	_carry()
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


## Arrivée achevée d'un coup (cinématique d'ouverture passée) : posé à sa
## place, la cargaison reprend vie à bord, puis, comme après un
## atterrissage, renforts ou plateforme qui descend. Rien s'il est détruit
## ou déjà posé.
func land_now() -> void:
	if destroyed or not (away or in_flight):
		return
	_steering = true
	in_flight = false
	_steering = false
	_place(false)
	_carry()
	_complete(arrival_objective)
	arrived.emit()
	_clear_footprint(true)
	_release_cargo()
	_complete(landing_objective)
	if reinforcements > 0 and _spawned.is_empty():
		_spawn_reinforcements()
	elif unload_on_arrival and not start_aboard.is_empty():
		_lower_after_landing()


## Zone de déclenchement (`TriggerZone`) : action selon la métadonnée
## `prometheus_action` de la zone (voir l'en-tête). Rien pendant une
## manœuvre.
func trigger(zone: Node) -> void:
	if is_moving() or destroyed:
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
	# Cargaison emportée : sa place dans le repère du modèle.
	var cargo := {}
	for thing: Node3D in _carried:
		if is_instance_valid(thing):
			cargo[String(get_path_to(thing))] = _carried[thing][0]
	# En vol stationnaire, ceux qui marchent dans la soute aussi.
	if _hold_live:
		for thing in _hold_things():
			if contains(thing.global_position + Vector3.UP * 0.3) or on_lift(thing.global_position + Vector3.UP * 0.3):
				cargo[String(get_path_to(thing))] = model.global_transform.affine_inverse() * thing.global_transform
	return {"in_flight": in_flight, "away": away, "structure": structure, "destroyed": destroyed,
		"where": global_transform, "cargo": cargo, "left": arrival_left, "warned": _warned,
		"reinforced": not _spawned.is_empty(), "lift_down": lift_down if not lift_moving else not lift_down}


func load_state(data: Dictionary) -> void:
	for thing: Node3D in _carried:
		if is_instance_valid(thing):
			thing.process_mode = _carried[thing][1]
			thing.visible = true
	_carried.clear()
	_leave_lift()
	lift_moving = false
	in_flight = data.get("in_flight", in_flight)
	_place(in_flight)
	_set_lift(false if in_flight else bool(data.get("lift_down", lift_down)), false)
	var cargo: Dictionary = data.get("cargo", {})
	for path: String in cargo:
		var thing := get_node_or_null(path) as Node3D
		if thing:
			thing.global_transform = model.global_transform * (cargo[path] as Transform3D)
			if thing is Commando:
				(thing as Commando).stop()
			_carried[thing] = [cargo[path], Node.PROCESS_MODE_INHERIT]
			thing.process_mode = Node.PROCESS_MODE_DISABLED
	structure = data.get("structure", structure)
	if data.get("destroyed", false) and not destroyed:
		# Épave rechargée là où elle gît, sans nouvelles explosions.
		global_transform = data.get("where", global_transform)
		destroyed = true
		_wreck(false)
		_show_damage()
	elif structure < STRUCTURE:
		_show_damage()
	if data.get("away", false):
		_vanish()
	arrival_left = data.get("left", arrival_left)
	_warned = data.get("warned", _warned)
	# Renforts déjà débarqués : recréés à leur poste.
	if data.get("reinforced", false) and _spawned.is_empty() and reinforcements > 0:
		_spawn_reinforcements()
		for enemy in _spawned:
			enemy.global_position = reinforcement_goal() + (enemy.global_position - _deck_frame().origin)


func _physics_process(delta: float) -> void:
	if model == null:
		return
	if away:
		_quiet()
		_carry()
		_count_down(delta)
		return
	_update_flight_body()
	_update_engines(delta)
	_update_hold_live()
	_update_doors()
	_carry()
	_update_cut(delta)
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
	# Plateforme gardée dans la soute pendant que le train se déploie.
	lift_down = false
	model.lift_up = 1.0
	_flight = create_tween()
	_flight.tween_method(_set_height, _pos.y, 6.0, maxf(_pos.y - 6.0, 0.0) / CLIMB_SPEED).set_trans(Tween.TRANS_SINE)
	# Train qui se déploie : ceux qui sont dessous s'écartent.
	_flight.tween_callback(_clear_footprint.bind(false))
	_flight.tween_property(model, "flight", 0.0, PrometheusModel.TRANSITION_TIME)
	_flight.tween_callback(_clear_footprint.bind(false))
	_flight.tween_method(_set_height, 6.0, 0.0, 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_flight.tween_callback(_clear_footprint.bind(true))
	_flight.tween_callback(_set_solid.bind(true))
	_flight.tween_callback(_release_cargo)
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
	var extracted := extraction and team_aboard()
	_vanish()
	_complete(departure_objective)
	departed.emit()
	if extracted:
		_complete(extraction_objective)
		EventBus.mission_ended.emit(true, "RÉUSSITE — équipe extraite par le Prometheus")


func _on_arrived() -> void:
	_complete(arrival_objective)
	arrived.emit()
	if land_on_arrival:
		_descend()
		if reinforcements > 0 and _spawned.is_empty():
			_flight.tween_callback(_spawn_reinforcements)
		elif unload_on_arrival and not start_aboard.is_empty():
			_flight.tween_callback(_lower_after_landing)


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


# --- Soute, plateforme, menu de bord ------------------------------------------

## Prometheus dont la soute (poste compris) ou la plateforme porte `point`
## (monde), ou null.
static func at(tree: SceneTree, point: Vector3) -> Prometheus:
	for node in tree.get_nodes_in_group(GROUP):
		var ship := node as Prometheus
		if ship and not ship.away and not ship.destroyed and (ship.contains(point) or ship.on_lift(point)):
			return ship
	return null


## Vrai si `collider` est une partie de la coque effacée par la coupe
## (flancs, toit, bas-flancs) : les clics la traversent.
static func is_revealed_body(collider: Object) -> bool:
	var shell := collider as PrometheusHull
	return shell != null and shell.ship != null and shell == shell.ship._shell and shell.ship.is_cut


## Vrai si `collider` est l'enveloppe de la soute (flancs, toit, portes),
## coupe affichée ou non : la visée de l'éditeur de mission la traverse
## pour poser dans la soute.
static func is_cut_body(collider: Object) -> bool:
	var shell := collider as PrometheusHull
	return shell != null and shell.ship != null and shell == shell.ship._shell


## Vrai si `point` (monde) est dans la soute ou au poste de pilotage.
func contains(point: Vector3) -> bool:
	if model == null or away:
		return false
	return _in_hold_local(model.to_local(point))


func _in_hold_local(local: Vector3) -> bool:
	var area := PrometheusModel.HOLD
	# Seuils des portes compris.
	var at_door := local.x > PrometheusModel.DOOR.position.x and local.x < PrometheusModel.DOOR.end.x and absf(local.z) < PrometheusModel.DOOR_SILL
	return (area.has_point(Vector2(local.x, local.z)) or at_door) and local.y > PrometheusModel.HOLD_FLOOR - 0.8 and local.y < 29.0


## Vrai si `point` (monde) est au poste de pilotage.
func in_cockpit(point: Vector3) -> bool:
	if model == null or away:
		return false
	var local := model.to_local(point)
	return PrometheusModel.COCKPIT.has_point(Vector2(local.x, local.z)) and local.y > PrometheusModel.COCKPIT_FLOOR - 0.8


## Vrai si `point` (monde) est sur le tablier de la plateforme, où qu'il
## soit.
func on_lift(point: Vector3) -> bool:
	if model == null or away:
		return false
	return _on_deck_local(model.to_local(point))


func _on_deck_local(local: Vector3) -> bool:
	var top := model.deck_top()
	return PrometheusModel.SHAFT.grow(0.2).has_point(Vector2(local.x, local.z)) and local.y > top - 0.8 and local.y < top + 3.0


## Point du plancher de la soute (pour l'éditeur et les objectifs).
func objective_point() -> Vector3:
	return model.to_global(Vector3(-4.0, PrometheusModel.HOLD_FLOOR, 0.0))


## Opérateurs en vie à bord (soute, poste, tablier remonté), à pied ou
## dans un véhicule.
func passengers() -> Array[Commando]:
	var units: Array[Commando] = []
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and (_carried.has(unit) or contains(unit.global_position + Vector3.UP * 0.3)):
			units.append(unit)
	return units


## Vrai si toute l'équipe en vie est à bord (et au moins un opérateur), et
## les otages ou personnalités à évacuer aussi.
func team_aboard() -> bool:
	var aboard := passengers()
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and not aboard.has(unit):
			return false
	for node in get_tree().get_nodes_in_group(&"vips"):
		var vip := node as Vip
		if vip and not vip.is_dead and not vip.is_evacuated and not (_carried.has(vip) or contains(vip.global_position + Vector3.UP * 0.3)):
			return false
	return not aboard.is_empty()


## Raison pour laquelle la plateforme ne peut pas bouger ("" : possible).
func lift_problem() -> String:
	if destroyed:
		return "vaisseau détruit"
	if away or in_flight or is_moving():
		return "il doit être posé"
	if lift_moving:
		return "plateforme en mouvement"
	if passengers().is_empty() and _lift_crew().is_empty():
		return "personne à bord ni sur la plateforme"
	return lift_blocker()


## Opérateurs en vie sur le tablier.
func _lift_crew() -> Array[Commando]:
	var units: Array[Commando] = []
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and on_lift(unit.global_position + Vector3.UP * 0.3):
			units.append(unit)
	return units


## Ce qui empêche la plateforme de bouger : quelqu'un dessous quand elle
## est en haut, ou un véhicule à cheval sur son bord.
func lift_blocker() -> String:
	var top := model.deck_top()
	var area := PrometheusModel.SHAFT.grow(3.5)
	for thing in _hold_things():
		if thing is Commando and (thing as Commando).riding != null:
			continue
		var local := model.to_local(thing.global_position)
		if not area.has_point(Vector2(local.x, local.z)):
			continue
		if not lift_down and local.y < top - 1.0:
			return "quelqu'un sous la plateforme"
		if thing is Sabre and absf(local.y - top) < 1.0 and not PrometheusModel.SHAFT.has_point(Vector2(local.x, local.z)):
			return "%s à cheval sur le bord" % thing.name
	return ""


## Fait descendre (`down`) ou monter la plateforme. Renvoie faux si rien ne
## change ou si c'est impossible (`force` : sans condition d'équipage).
func set_lift_down(down: bool, force: bool = false) -> bool:
	if down == lift_down:
		return false
	var problem := lift_problem()
	if problem != "" and not (force and problem == "personne à bord ni sur la plateforme"):
		return false
	_set_lift(down, true)
	return true


func _set_lift(down: bool, animate: bool) -> void:
	lift_down = down
	var goal := 0.0 if down else 1.0
	if not animate:
		model.lift_up = goal
		_update_lift_body()
		_hold_changed()
		return
	# Pendant la course, le tablier n'est plus un sol : la navigation évite
	# le puits et ce qui est dessus voyage avec lui.
	lift_moving = true
	_lift_from = model.lift_up
	_board_lift()
	_update_lift_body()
	_hold_changed()
	Sfx.play_at(&"clink", model.to_global(Vector3(PrometheusModel.SHAFT.get_center().x, model.deck_top(), 0.0)), -2.0)
	var tween := create_tween()
	tween.tween_method(_move_lift, model.lift_up, goal, LIFT_TIME * absf(goal - model.lift_up)).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		lift_moving = false
		model.lift_up = goal
		_update_lift_body()
		_leave_lift()
		Sfx.play_at(&"clink", model.to_global(Vector3(PrometheusModel.SHAFT.get_center().x, model.deck_top(), 0.0)), -4.0)
		_hold_changed())


func _hold_changed() -> void:
	if is_inside_tree() and not Engine.is_editor_hint():
		EventBus.navigation_obstacle_moved.emit()
		EventBus.sight_blockers_changed.emit()


## Tablier à `up` ; ce qu'il porte suit, les véhicules glissant à leur
## place (recentrés, dans l'axe) pendant le premier tiers de la course.
func _move_lift(up: float) -> void:
	model.lift_up = up
	_update_lift_body()
	var travel := absf(up - _lift_from) / maxf(absf((0.0 if lift_down else 1.0) - _lift_from), 0.001)
	var blend := smoothstep(0.0, 0.3, travel)
	for thing: Node3D in _lift_riders:
		if is_instance_valid(thing):
			var entry: Array = _lift_riders[thing]
			var place := (entry[0] as Transform3D).interpolate_with(entry[2] as Transform3D, blend)
			thing.global_transform = _deck_frame() * place


## Repère du tablier (monde) : dessus, au centre du puits.
func _deck_frame() -> Transform3D:
	return model.global_transform * Transform3D(Basis.IDENTITY, Vector3(PrometheusModel.SHAFT.get_center().x, model.deck_top(), 0.0))


## Ce qui est sur le tablier au départ : figé, emporté avec lui. Un
## véhicule y est recentré et mis dans l'axe, son équipage avec lui.
func _board_lift() -> void:
	_lift_riders.clear()
	var to_deck := _deck_frame().affine_inverse()
	var goals := {}
	for thing in _hold_things():
		if thing is Sabre and on_lift(thing.global_position + Vector3.UP * 0.3):
			goals[thing] = _squared_on_deck(thing)
	for thing in _hold_things():
		var start := to_deck * thing.global_transform
		var goal := start
		if goals.has(thing):
			goal = goals[thing]
		elif thing is Commando and goals.has((thing as Commando).riding):
			var vehicle := (thing as Commando).riding
			goal = (goals[vehicle] as Transform3D) * (vehicle.global_transform.affine_inverse() * thing.global_transform)
		elif not on_lift(thing.global_position + Vector3.UP * 0.3):
			continue
		if thing is Commando:
			(thing as Commando).stop()
		_lift_riders[thing] = [start, thing.process_mode, goal]
		thing.process_mode = Node.PROCESS_MODE_DISABLED


## Place de `vehicle` sur le tablier (repère du tablier) : cap au quart de
## tour le plus proche, caisse entièrement dessus.
func _squared_on_deck(vehicle: Node3D) -> Transform3D:
	var local := _deck_frame().affine_inverse() * vehicle.global_transform
	var forward := local.basis.z
	var yaw := snappedf(atan2(forward.x, forward.z), PI * 0.5)
	var half := (vehicle as Sabre).half_extent()
	var along_x := is_zero_approx(fposmod(yaw, PI))
	var extent := Vector2(half.x, half.y) if along_x else Vector2(half.y, half.x)
	var size := PrometheusModel.SHAFT.size * 0.5
	var center := Vector2(clampf(local.origin.x, -size.x + extent.x + 0.2, size.x - extent.x - 0.2),
		clampf(local.origin.z, -size.y + extent.y + 0.2, size.y - extent.y - 0.2))
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(center.x, 0.0, center.y))


func _leave_lift() -> void:
	for thing: Node3D in _lift_riders:
		if is_instance_valid(thing):
			thing.process_mode = _lift_riders[thing][1]
	_lift_riders.clear()


## Unités, corps et véhicules qui peuvent être à bord ou sur le tablier.
func _hold_things() -> Array[Node3D]:
	var things: Array[Node3D] = []
	for group: StringName in [&"commandos", &"vips", Enemy.ALL_GROUP, Sabre.GROUP]:
		for node in get_tree().get_nodes_in_group(group):
			var thing := node as Node3D
			if thing and not things.has(thing):
				things.append(thing)
	return things


## Collisions du tablier : sol à l'arrêt, obstacle pendant la course,
## rien en vol.
func _update_lift_body() -> void:
	if _lift_body == null:
		return
	_lift_body.position = Vector3(0.0, model.deck_top() - PrometheusModel.DECK_LOW, 0.0)
	_lift_body.collision_layer = 0 if not _hold_active() else (LAYER_OBSTACLE if lift_moving else LAYER_FLOOR)


## Embarque la cargaison (soute et tablier) : figée, portée avec le
## vaisseau jusqu'à ce qu'il se pose.
func _grab_cargo() -> void:
	_carried.clear()
	for thing in _hold_things():
		if not contains(thing.global_position + Vector3.UP * 0.3) and not on_lift(thing.global_position + Vector3.UP * 0.3):
			continue
		if thing is Commando:
			(thing as Commando).stop()
		_carried[thing] = [model.global_transform.affine_inverse() * thing.global_transform, thing.process_mode]
		thing.process_mode = Node.PROCESS_MODE_DISABLED


func _carry() -> void:
	for thing: Node3D in _carried:
		if is_instance_valid(thing):
			thing.global_transform = model.global_transform * (_carried[thing][0] as Transform3D)
			thing.visible = not away


## Posé : la cargaison reprend vie là où elle est.
func _release_cargo() -> void:
	_carry()
	for thing: Node3D in _carried:
		if is_instance_valid(thing):
			thing.visible = true
			thing.process_mode = _carried[thing][1]
	_carried.clear()


## Raison pour laquelle on ne peut pas le piloter ("" : possible).
func pilot_problem() -> String:
	if destroyed:
		return "vaisseau détruit"
	if away:
		return "parti"
	if is_moving():
		return "manœuvre en cours"
	if lift_moving:
		return "plateforme en mouvement"
	for unit in passengers():
		if in_cockpit(unit.global_position + Vector3.UP * 0.3):
			return ""
	return "personne au poste de pilotage"


## Tour de piste au-dessus de son point (en vol).
func fly_tour() -> bool:
	if not in_flight or is_moving() or away or destroyed:
		return false
	_tour()
	return true


## Raison pour laquelle l'extraction n'est pas possible ("" : possible).
func extract_problem() -> String:
	if not extraction:
		return "pas d'extraction prévue"
	var problem := pilot_problem()
	if problem != "":
		return problem
	if not team_aboard():
		return "toute l'équipe doit être à bord"
	var objectives := get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	if objectives and not objectives.done_except(String(extraction_objective)):
		return "objectifs en cours"
	return ""


## Extraction : part par le bord de la carte avec l'équipe ; la mission est
## réussie à la sortie.
func extract() -> bool:
	if extract_problem() != "":
		return false
	return depart()


## Toute l'équipe en vie pas encore à bord va sur le tablier descendu (en
## courant), en rangs. Renvoie le nombre d'ordres donnés.
func request_team_board(run: bool) -> int:
	if lift_down == false or lift_moving or in_flight or away or destroyed:
		return 0
	var aboard := passengers()
	var count := 0
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead or unit.riding != null or aboard.has(unit) or on_lift(unit.global_position + Vector3.UP * 0.3):
			continue
		var spot := Vector3(PrometheusModel.SHAFT.position.x + 4.0 + float(count / 5) * 1.6, PrometheusModel.DECK_LOW, (count % 5 - 2) * 1.6)
		unit.move_to(model.to_global(spot), run)
		count += 1
	return count


## Coupe de la coque : un opérateur dans la soute la fait apparaître ; la
## coupe descend (ou remonte) en douceur.
func _update_cut(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		var occupied := false
		for node in get_tree().get_nodes_in_group(&"commandos"):
			var unit := node as Commando
			if unit and not unit.is_dead and contains(unit.global_position + Vector3.UP * 0.3):
				occupied = true
				break
		is_cut = occupied and not destroyed and not away and not OcclusionFader.first_person
	var goal := PrometheusModel.HOLD_FLOOR + PrometheusModel.CUT_ABOVE if is_cut else CUT_TOP
	var current := model.cut_height if is_finite(model.cut_height) else CUT_TOP
	if not is_equal_approx(current, goal):
		current = move_toward(current, goal, CUT_SPEED * delta)
		model.cut_height = INF if current >= CUT_TOP else current


## Insertion : `things` (opérateurs, véhicules) sont placés à bord, sur le
## tablier remonté (véhicules au milieu, opérateurs en rangs devant) ; s'il
## vole ou est parti, ils sont emportés.
func insert(things: Array[Node3D]) -> void:
	_set_lift(false, false)
	var vehicles: Array[Node3D] = []
	var units: Array[Node3D] = []
	for thing in things:
		if thing is Sabre:
			vehicles.append(thing)
		elif thing is Commando and (thing as Commando).riding == null:
			units.append(thing)
		elif thing and not thing is Commando:
			units.append(thing)
	var deck := _deck_frame()
	var placed: Array[Node3D] = []
	for i in vehicles.size():
		var vehicle := vehicles[i]
		var crew: Dictionary = {}
		for node in get_tree().get_nodes_in_group(&"commandos"):
			var unit := node as Commando
			if unit and unit.riding == vehicle:
				crew[unit] = vehicle.global_transform.affine_inverse() * unit.global_transform
		# Dans l'axe, nez vers l'avant du vaisseau (-X).
		var offset := (float(i) - (vehicles.size() - 1) * 0.5) * 6.5
		vehicle.global_transform = deck * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(2.0, 0.0, offset))
		for unit: Commando in crew:
			unit.global_transform = vehicle.global_transform * (crew[unit] as Transform3D)
			placed.append(unit)
		placed.append(vehicle)
	for i in units.size():
		var spot := Vector3(-8.5 - float(i / 6) * 1.6, 0.0, (i % 6 - 2.5) * 1.5)
		units[i].global_transform = deck * Transform3D(Basis(Vector3.UP, PI * 0.5), spot)
		if units[i] is Commando:
			(units[i] as Commando).stop()
		placed.append(units[i])
	if in_flight or away:
		for thing in placed:
			_carried[thing] = [model.global_transform.affine_inverse() * thing.global_transform, thing.process_mode]
			thing.process_mode = Node.PROCESS_MODE_DISABLED
		_carry()


# --- Renforts ---------------------------------------------------------------

func _count_down(delta: float) -> void:
	if arrival_left < 0.0 or destroyed:
		return
	arrival_left -= delta
	if not _warned and arrival_left <= ARRIVAL_WARNING and reinforcements > 0:
		_warned = true
		EventBus.radio_message.emit("(ennemie) un vaisseau arrive avec des renforts dans %d secondes." % ceili(maxf(arrival_left, 0.0)))
	if arrival_left <= 0.0:
		arrival_left = -1.0
		arrive()


func _on_alert_changed(level: GameState.AlertLevel) -> void:
	if level == GameState.AlertLevel.ALARM and away and (arrival_left < 0.0 or arrival_left > ALARM_DELAY):
		arrival_left = ALARM_DELAY
		_warned = true
		EventBus.radio_message.emit("(ennemie) alerte : un vaisseau décolle avec des renforts, arrivée dans %d secondes." % int(ALARM_DELAY))


## Point autour duquel les renforts prennent position.
func reinforcement_goal() -> Vector3:
	var target := get_node_or_null(reinforcement_target) as Node3D if not reinforcement_target.is_empty() else null
	return target.global_position if target else to_global(Vector3(-75.0, 0.0, 0.0))


## Descend la plateforme dès la fin de l'atterrissage (pendant sa dernière
## étape, la manœuvre est encore en cours).
func _lower_after_landing() -> void:
	get_tree().create_timer(0.2, false).timeout.connect(func() -> void:
		if not set_lift_down(true, true):
			push_warning("Prometheus : plateforme non descendue (%s)" % lift_problem()))


## Posé : les renforts paraissent sur le tablier, descendent avec la
## plateforme et vont l'un après l'autre à leur poste (ou vers l'alerte).
func _spawn_reinforcements() -> void:
	var scene := load(ENEMY_SCENE) as PackedScene
	var root := get_tree().current_scene
	var parent: Node = root.get_node_or_null(^"Enemies") if root else null
	if parent == null:
		parent = get_parent()
	var goal := reinforcement_goal()
	for i in reinforcements:
		var enemy := scene.instantiate() as Enemy
		enemy.stationary = true
		enemy.name = "%sTrooper%d" % [name, i + 1]
		parent.add_child(enemy)
		var spot := Vector3(-8.0 + float(i / 4) * 1.8, 0.0, (i % 4 - 1.5) * 1.8)
		enemy.global_transform = _deck_frame() * Transform3D(Basis(Vector3.UP, PI * 0.5), spot)
		_spawned.append(enemy)
		var angle := TAU * float(i) / maxf(1.0, float(reinforcements))
		var out := Vector3(cos(angle), 0, sin(angle))
		get_tree().create_timer(LIFT_TIME + UNLOAD_DELAY + UNLOAD_STAGGER * i, false).timeout.connect(Mantis._send_trooper.bind(enemy, goal + out * POST_SPREAD, atan2(-out.x, -out.z)))
	# Ils descendent avec la plateforme.
	_lower_after_landing()
	EventBus.radio_message.emit("(ennemie) le vaisseau s'est posé : %d hommes débarquent." % reinforcements)


# --- Dégâts --------------------------------------------------------------

## Balle qui frappe la coque (tir libre) : éclat, ricochet, un peu de
## structure (blindé).
func take_shot(damage: float, at: Vector3, from: Vector3) -> void:
	if destroyed or away:
		return
	ShotImpact.spark(get_parent() as Node3D, at, from)
	Sfx.play_at(&"ricochet", at, -4.0)
	# Tir parti de la soute (par une porte) : il frappe la coque sans
	# l'abîmer.
	if contains(from) or on_lift(from):
		return
	_damage(damage * BULLET_SHARE)


## Explosion (grenade, charge, roquette) : dégâts selon la distance à la
## coque.
func blast(at: Vector3, radius: float) -> void:
	if destroyed or away:
		return
	var distance := distance_to_hull(at)
	if distance <= radius:
		_damage(BLAST_DAMAGE * (1.0 - distance / maxf(radius, 0.1)))


## Distance (m) de `point` (monde) aux boîtes de la coque et aux nacelles,
## dans la configuration actuelle.
func distance_to_hull(point: Vector3) -> float:
	var local := model.to_local(point)
	var best := INF
	for box: AABB in HULL_BOXES:
		var closest := local.clamp(box.position, box.end)
		best = minf(best, closest.distance_to(local))
	for i in 4:
		best = minf(best, maxf(model.pod_center(i).distance_to(point) - POD_RADIUS, 0.0))
	return best


func _damage(amount: float) -> void:
	structure = maxf(structure - amount, 0.0)
	_show_damage()
	if structure <= 0.0:
		_destroy()


## Jauge dès le premier dégât ; fumée puis feu aux nacelles.
func _show_damage() -> void:
	if _gauge == null:
		_gauge = Label3D.new()
		_gauge.name = "Structure"
		_gauge.fixed_size = true
		_gauge.font_size = 26
		_gauge.outline_size = 8
		_gauge.pixel_size = 0.0012
		_gauge.outline_modulate = Color(0.0, 0.0, 0.0, 0.8)
		_gauge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_gauge.no_depth_test = true
		_gauge.shaded = false
		_gauge.position = Vector3(0.0, 40.0, 0.0)
		model.add_child(_gauge)
	var share := structure / STRUCTURE
	_gauge.text = "Détruit" if destroyed else "Structure %d %%" % ceili(share * 100.0)
	_gauge.modulate = Color(1.0, 0.35, 0.25) if share <= SMOKE_SHARE else Color(1.0, 0.85, 0.4)
	# Fumée sur deux nacelles, puis feu sur une, puis partout (épave).
	var wanted := 0
	if destroyed:
		wanted = 6
	elif share <= FIRE_SHARE:
		wanted = 3
	elif share <= SMOKE_SHARE:
		wanted = 2
	while _fires.size() < wanted:
		var k := _fires.size()
		var fire := _make_fire(k >= 2, 2.5 if k < 4 else 4.0)
		var spots := [_pod_landed(0) + Vector3(0, 22, 0), _pod_landed(3) + Vector3(0, 22, 0), _pod_landed(1) + Vector3(0, 22, 0),
			Vector3(10, 28, 0), Vector3(-30, 26, 0), Vector3(36, 24, 0)]
		model.add_child(fire)
		fire.position = spots[k]
		_fires.append(fire)


## Détruit : en vol, il tombe et s'écrase ; explosions, épave en feu
## (noircie, solide là où elle gît), objectif rempli.
func _destroy() -> void:
	if destroyed:
		return
	destroyed = true
	if _flight:
		_flight.kill()
		_flight = null
	_path.clear()
	_final_heading = NAN
	_then = Callable()
	_show_damage()
	if extraction:
		get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
			EventBus.mission_ended.emit(false, "ÉCHEC — vaisseau d'extraction détruit"))
	if _pos.y > 1.0:
		_flight = create_tween()
		var fall := _flight
		fall.tween_method(func(y: float) -> void:
			_pos.y = y
			_pitch = lerpf(_pitch, deg_to_rad(10.0), 0.02)
			_apply(), _pos.y, 0.0, FALL_TIME * sqrt(clampf(_pos.y / 40.0, 0.2, 2.0))).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_callback(_wreck)
	else:
		_wreck()


## L'épave au sol : là où elle est tombée, ventre au sol, à plat ;
## explosions sauf au rechargement (`explode` faux).
func _wreck(explode: bool = true) -> void:
	# Le nœud vient là où l'épave est tombée (les collisions la suivent).
	global_position = to_global(Vector3(_pos.x, 0.0, _pos.z))
	rotation.y += _heading
	var crashed := in_flight
	_pos = Vector3.ZERO
	_vel = Vector3.ZERO
	_heading = 0.0
	_pitch = 0.0
	_bank = 0.0
	if crashed:
		# Train replié : la quille touche le sol.
		_pos.y = -4.8
	_apply()
	model.set_wrecked()
	# Ce qui était à bord ne s'en sort pas : posé au sol sous sa place,
	# tué ou en épave.
	var inside: Array[Node3D] = []
	for thing in _hold_things():
		if _carried.has(thing) or contains(thing.global_position + Vector3.UP * 0.3) or on_lift(thing.global_position + Vector3.UP * 0.3):
			inside.append(thing)
	for thing in inside:
		if _carried.has(thing):
			thing.process_mode = _carried[thing][1]
			thing.visible = true
			if crashed:
				thing.global_position.y = global_position.y
	_carried.clear()
	_leave_lift()
	for thing in inside:
		if thing is Unit and not (thing as Unit).is_dead and (thing as Unit).health:
			(thing as Unit).health.take_damage(10000.0)
		elif thing is Sabre and not (thing as Sabre).is_wrecked:
			(thing as Sabre)._wreck()
	if _floor:
		_floor.collision_layer = 0
		_lift_body.collision_layer = 0
	_set_solid(not crashed)
	if crashed and _flight_body:
		for i in _pod_shapes.size():
			_pod_shapes[i].position = model.to_local(model.pod_center(i))
		_flight_body.collision_layer = LAYER_OBSTACLE
		EventBus.navigation_obstacle_moved.emit()
		EventBus.sight_blockers_changed.emit()
	if not explode:
		return
	var scene := get_parent()
	for spot: Vector3 in [Vector3(-30, 20, 0), Vector3(10, 18, 0), Vector3(40, 16, 0)]:
		Explosion.detonate(scene, model.to_global(spot), WRECK_BLAST, WRECK_DAMAGE, WRECK_NOISE)
	_complete(destroyed_objective)


## Feu (flammes, fumée, lueur) ou fumée seule, à l'échelle `size`.
func _make_fire(flames_too: bool, size: float) -> Node3D:
	var fire := Node3D.new()
	fire.name = "Fire"
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if flames_too:
		var flames := _puffs(material, 40, 0.9, 1.0 * size, Vector3(0, 2.5, 0), Color(1.0, 0.55, 0.12, 0.95), Color(0.9, 0.2, 0.05, 0.0))
		fire.add_child(flames)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.55, 0.2)
		light.light_energy = 3.0
		light.omni_range = 6.0 * size
		fire.add_child(light)
	var smoke := _puffs(material, 36, 6.0, 1.8 * size, Vector3(0.6, 1.4, 0), Color(0.12, 0.11, 0.1, 0.75), Color(0.3, 0.3, 0.3, 0.0))
	smoke.position.y = 1.5
	fire.add_child(smoke)
	return fire


static func _puffs(material: Material, count: int, life: float, size: float, lift: Vector3, from: Color, to: Color) -> CPUParticles3D:
	var puffs := CPUParticles3D.new()
	puffs.amount = count
	puffs.lifetime = life
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puffs.emission_sphere_radius = size
	puffs.direction = Vector3.UP
	puffs.spread = 15.0
	puffs.gravity = lift
	puffs.initial_velocity_min = 0.8 * size
	puffs.initial_velocity_max = 1.8 * size
	puffs.scale_amount_min = 0.8 * size
	puffs.scale_amount_max = 1.6 * size
	var ball := SphereMesh.new()
	ball.radius = 0.4
	ball.height = 0.8
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = material
	puffs.mesh = ball
	var ramp := Gradient.new()
	ramp.set_color(0, from)
	ramp.set_color(1, to)
	puffs.color_ramp = ramp
	return puffs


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
	_hold_live = false
	_set_solid(not flying)
	_set_hold_layers()
	model.power = 1.0 if flying else 0.0


func _build_body() -> void:
	# Coque extérieure posée (nez, col, quille, queue), dessous des
	# planchers creusé du puits de la plateforme, nacelles et jambes.
	_body = _hull_body("Body", self)
	for index in [0, 1, 2, 3, 6, 7, 8]:
		_add_box(_body, HULL_BOXES[index])
	for box in _under_floor_boxes():
		_add_box(_body, box)
	for i in 4:
		var center := _pod_landed(i)
		_add_box(_body, AABB(Vector3(center.x - LEGS_HALF, 0.0, center.z - LEGS_HALF), Vector3(LEGS_HALF * 2.0, LEGS_HEIGHT, LEGS_HALF * 2.0)))
		var shape := CollisionShape3D.new()
		var tube := CylinderShape3D.new()
		tube.radius = POD_RADIUS
		tube.height = POD_TOP - POD_BOTTOM
		shape.shape = tube
		shape.position = Vector3(center.x, (POD_BOTTOM + POD_TOP) * 0.5, center.z)
		_body.add_child(shape)
	# La soute : ses corps suivent le modèle (posé : le repère du nœud ; en
	# vol stationnaire : là où il plane).
	_hold_root = Node3D.new()
	_hold_root.name = "Hold"
	add_child(_hold_root)
	# Enveloppe (flancs percés des portes, toit, cloisons) et bas-flancs :
	# effacés par la coupe, les clics les traversent.
	_shell = _hull_body("Shell", _hold_root)
	for box in _shell_boxes():
		_add_box(_shell, box)
	# Mobilier, garde-corps du poste et de la galerie.
	_fittings = _hull_body("Fittings", _hold_root)
	for prop: AABB in PrometheusModel.INTERIOR_PROPS:
		_add_box(_fittings, prop)
	_add_box(_fittings, AABB(Vector3(PrometheusModel.COCKPIT.end.x - 0.25, PrometheusModel.COCKPIT_FLOOR, PrometheusModel.COCKPIT.position.y), Vector3(0.2, 1.1, PrometheusModel.GALLERY.z - PrometheusModel.COCKPIT.position.y)))
	# Planchers (couche du sol : navigation, véhicules) : soute autour du
	# puits, seuils des portes, poste de pilotage, galerie.
	_floor = StaticBody3D.new()
	_floor.name = "Floor"
	_floor.collision_mask = 0
	_floor.set_meta(&"prometheus", self)
	_hold_root.add_child(_floor)
	var hold := PrometheusModel.HOLD
	var shaft := PrometheusModel.SHAFT
	var under := PrometheusModel.HOLD_FLOOR - 0.4
	var slabs: Array[Rect2] = [
		Rect2(hold.position.x, hold.position.y, shaft.position.x - hold.position.x, hold.size.y),
		Rect2(shaft.end.x, hold.position.y, hold.end.x - shaft.end.x, hold.size.y),
		Rect2(shaft.position.x, shaft.end.y, shaft.size.x, hold.end.y - shaft.end.y),
		Rect2(shaft.position.x, hold.position.y, shaft.size.x, shaft.position.y - hold.position.y)]
	for s: float in [-1.0, 1.0]:
		var sill := PrometheusModel.DOOR_SILL - hold.end.y
		slabs.append(Rect2(PrometheusModel.DOOR.position.x, hold.end.y if s > 0.0 else -PrometheusModel.DOOR_SILL, PrometheusModel.DOOR.size.x, sill))
	for r in slabs:
		_add_box(_floor, AABB(Vector3(r.position.x, under, r.position.y), Vector3(r.size.x, 0.4, r.size.y)))
	_add_box(_floor, AABB(Vector3(PrometheusModel.COCKPIT.position.x, PrometheusModel.COCKPIT_FLOOR - 0.4, PrometheusModel.COCKPIT.position.y), Vector3(PrometheusModel.COCKPIT.size.x, 0.4, PrometheusModel.COCKPIT.size.y)))
	var a := Vector3(PrometheusModel.GALLERY.x, PrometheusModel.HOLD_FLOOR, PrometheusModel.GALLERY.z + PrometheusModel.GALLERY.w * 0.5)
	var b := Vector3(PrometheusModel.GALLERY.y, PrometheusModel.COCKPIT_FLOOR, PrometheusModel.GALLERY.z + PrometheusModel.GALLERY.w * 0.5)
	var along := b - a
	var ramp := CollisionShape3D.new()
	var plank := BoxShape3D.new()
	plank.size = Vector3(along.length(), 0.4, PrometheusModel.GALLERY.w)
	ramp.shape = plank
	var tilt := Basis(Vector3.BACK, -atan2(along.y, -along.x))
	ramp.transform = Transform3D(tilt, (a + b) * 0.5 - tilt.y * 0.2)
	_floor.add_child(ramp)
	# Garde-corps de la galerie côté soute (juste à l'extérieur de son bord) :
	# on n'y monte que par son pied.
	var rail := CollisionShape3D.new()
	var bar := BoxShape3D.new()
	var skip := RAIL_FROM_FOOT / along.length()
	bar.size = Vector3(along.length() * (1.0 - skip), 1.0, 0.1)
	rail.shape = bar
	var rail_mid := a.lerp(b, (1.0 + skip) * 0.5)
	rail.transform = Transform3D(tilt, rail_mid + tilt.y * 0.5 + Vector3(0.0, 0.0, -PrometheusModel.GALLERY.w * 0.5 - 0.05))
	_fittings.add_child(rail)
	# Tablier de la plateforme et ses rives (repère du tablier posé).
	_lift_body = StaticBody3D.new()
	_lift_body.name = "LiftDeck"
	_lift_body.collision_mask = 0
	_lift_body.set_meta(&"prometheus", self)
	_hold_root.add_child(_lift_body)
	_add_box(_lift_body, AABB(Vector3(shaft.position.x, PrometheusModel.DECK_LOW - 1.2, shaft.position.y), Vector3(shaft.size.x, 1.2, shaft.size.y)))
	# Rives tout autour : planches inclinées du bord du tablier au sol.
	var center := Vector3(shaft.get_center().x, 0.0, 0.0)
	var lip := PrometheusModel.LIP
	var angle := atan2(PrometheusModel.DECK_LOW, lip)
	for side in 4:
		var yaw := PI * 0.5 * side
		var out := Vector3(cos(yaw), 0.0, -sin(yaw))
		var half_out := shaft.size.x * 0.5 if side % 2 == 0 else shaft.size.y * 0.5
		var length := shaft.size.y if side % 2 == 0 else shaft.size.x
		var shape := CollisionShape3D.new()
		var board := BoxShape3D.new()
		board.size = Vector3(Vector2(lip, PrometheusModel.DECK_LOW).length(), 0.3, length + 2.0 * lip)
		shape.shape = board
		# Repère de la planche : X vers l'extérieur (pente descendante).
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -angle)
		var mid := center + out * (half_out + lip * 0.5) + Vector3.UP * PrometheusModel.DECK_LOW * 0.5
		shape.transform = Transform3D(basis, mid - basis.y * 0.15)
		_lift_body.add_child(shape)
	# En vol : la coque suit le modèle (cap, assiette), percée des portes
	# comme l'enveloppe de la soute ; une sphère par nacelle, replacée à
	# chaque image.
	_flight_body = _hull_body("FlightBody", model)
	for index in [0, 1, 2, 3, 6, 7, 8, 9, 10]:
		_add_box(_flight_body, HULL_BOXES[index])
	for box in _under_floor_boxes() + _shell_boxes():
		_add_box(_flight_body, box)
	for i in 4:
		var shape := CollisionShape3D.new()
		var ball := SphereShape3D.new()
		ball.radius = POD_RADIUS + 0.5
		shape.shape = ball
		_flight_body.add_child(shape)
		_pod_shapes.append(shape)


## Dessous des planchers de la soute, creusé du puits de la plateforme.
static func _under_floor_boxes() -> Array[AABB]:
	var shaft := PrometheusModel.SHAFT
	var under := PrometheusModel.HOLD_FLOOR - 0.4
	var belly := PrometheusModel.BELLY
	var boxes: Array[AABB] = [
		AABB(Vector3(-24.5, 6.0, -15.5), Vector3(shaft.position.x + 24.5, under - 6.0, 31.0)),
		AABB(Vector3(shaft.end.x, belly, -15.2), Vector3(40.0 - shaft.end.x, under - belly, 30.4)),
	]
	for s: float in [-1.0, 1.0]:
		var z0 := shaft.end.y if s > 0.0 else -15.2
		boxes.append(AABB(Vector3(shaft.position.x, belly, z0), Vector3(shaft.size.x, under - belly, 15.2 - shaft.end.y)))
	return boxes


## Enveloppe de la soute : flancs percés des portes latérales, toit,
## cloisons avant et arrière, bas-flancs.
static func _shell_boxes() -> Array[AABB]:
	var hold := PrometheusModel.HOLD
	var door := PrometheusModel.DOOR
	var under := PrometheusModel.HOLD_FLOOR - 0.4
	var boxes: Array[AABB] = []
	for s: float in [-1.0, 1.0]:
		var z0 := hold.end.y if s > 0.0 else -15.6
		var depth := 15.6 - hold.end.y
		boxes.append(AABB(Vector3(hold.position.x, under, z0), Vector3(door.position.x - hold.position.x, 31.0 - under, depth)))
		boxes.append(AABB(Vector3(door.end.x, under, z0), Vector3(hold.end.x - door.end.x, 31.0 - under, depth)))
		boxes.append(AABB(Vector3(door.position.x, door.end.y, z0), Vector3(door.size.x, 31.0 - door.end.y, depth)))
		boxes.append(AABB(Vector3(door.position.x, under, z0), Vector3(door.size.x, door.position.y - under, depth)))
	boxes.append(AABB(Vector3(hold.position.x, 28.6, hold.position.y), Vector3(hold.size.x, 2.4, hold.size.y)))
	boxes.append(AABB(Vector3(-24.5, under, -15.5), Vector3(hold.position.x + 24.5, 31.0 - under, 31.0)))
	boxes.append(AABB(Vector3(hold.end.x, under, -15.2), Vector3(40.0 - hold.end.x, 29.0 - under, 30.4)))
	boxes.append(HULL_BOXES[9])
	boxes.append(HULL_BOXES[10])
	return boxes


func _hull_body(body_name: String, parent: Node3D) -> StaticBody3D:
	var body := PrometheusHull.new()
	body.name = body_name
	body.ship = self
	body.collision_layer = 0
	body.collision_mask = 0
	parent.add_child(body)
	return body


static func _add_box(body: StaticBody3D, box: AABB) -> void:
	var shape := CollisionShape3D.new()
	var cube := BoxShape3D.new()
	cube.size = box.size
	shape.shape = cube
	shape.position = box.get_center()
	body.add_child(shape)


## Centre de la nacelle `index` posée (x, z ; repère du modèle).
static func _pod_landed(index: int) -> Vector3:
	var pod: Vector2 = PrometheusModel.PODS[index / 2]
	var side := -1.0 if index % 2 == 0 else 1.0
	return Vector3(pod.x * PrometheusModel.UNIT - 1.0, 0.0, side * (PrometheusModel.POD_Y * PrometheusModel.UNIT - PrometheusModel.POD_INWARD))


## Régime : plein en vol et pendant les manœuvres, coupé posé ou détruit.
func _update_engines(delta: float) -> void:
	var target := 1.0 if (in_flight or is_moving()) and not destroyed else 0.0
	model.power = move_toward(model.power, target, SPOOL_RATE * delta)
	model.landing_lights = not destroyed and (is_moving() or in_flight) and _pos.y < LANDING_LIGHTS_BELOW
	var power := model.power
	if _dust:
		if power > 0.0:
			_dust.update_blow(model.global_position + Vector3.UP * DUST_SOURCE, power, delta)
		elif _dust.emitting:
			_dust.stop()
	if _engine:
		if power > 0.0:
			_engine.volume_db = lerpf(ENGINE_VOLUME.x, ENGINE_VOLUME.y, power)
			_engine.pitch_scale = lerpf(ENGINE_PITCH.x, ENGINE_PITCH.y, power)
			if not _engine.playing:
				_engine.play()
		elif _engine.playing:
			_engine.stop()


## Parti : ni souffle ni son.
func _quiet() -> void:
	if _dust and _dust.emitting:
		_dust.stop()
	if _engine and _engine.playing:
		_engine.stop()


func _build_engine_sound() -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx == null:
		return
	_engine = AudioStreamPlayer3D.new()
	_engine.name = "EngineSound"
	_engine.stream = sfx.stream(&"thruster")
	_engine.bus = &"SFX"
	_engine.position = Vector3(5.0, 20.0, 0.0)
	_engine.unit_size = 40.0
	_engine.max_distance = ENGINE_RANGE
	_engine.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	model.add_child(_engine)


## Collisions en vol : actives assez haut (en dessous, les collisions
## posées ou rien) ; sphères des nacelles sur les nacelles.
func _update_flight_body() -> void:
	if _flight_body == null or destroyed:
		return
	var flying := in_flight and not away and _pos.y > FLYING_BODY_FROM
	_flight_body.collision_layer = LAYER_FLYING if flying else 0
	if flying:
		for i in _pod_shapes.size():
			_pod_shapes[i].position = model.to_local(model.pod_center(i))


## Corps solides (posé) ou fantômes (en vol, parti) : au changement, la
## navigation est recalculée (la place des pieds et de la plateforme se
## libère ou se bloque) et les lignes de vue aussi.
func _set_solid(solid: bool) -> void:
	if _body == null:
		return
	var layer := LAYER_OBSTACLE if solid else 0
	if _body.collision_layer == layer:
		return
	_solid = solid
	_body.collision_layer = layer
	_set_hold_layers()
	if is_inside_tree() and not Engine.is_editor_hint():
		EventBus.navigation_obstacle_moved.emit()
		EventBus.sight_blockers_changed.emit()


## Corps de la soute actifs : posé, en vol stationnaire, ou dans
## l'éditeur (pour y viser).
func _hold_active() -> bool:
	return _solid or _hold_live or Engine.is_editor_hint()


func _set_hold_layers() -> void:
	if _hold_root == null:
		return
	var on := _hold_active()
	_hold_root.transform = model.transform if (_hold_live or Engine.is_editor_hint()) else Transform3D.IDENTITY
	_shell.collision_layer = LAYER_OBSTACLE if on else 0
	_fittings.collision_layer = LAYER_OBSTACLE if on else 0
	_floor.collision_layer = LAYER_FLOOR if on else 0
	_update_lift_body()


## En vol stationnaire (à plat, sans manœuvre), la soute prend vie : ses
## corps viennent sous le modèle, la cargaison est libérée, les portes
## s'ouvrent, la navigation est recalculée. Dès qu'il manœuvre, tout est
## de nouveau figé et emporté.
func _update_hold_live() -> void:
	var flat := absf(_pitch) < 0.002 and absf(_bank) < 0.002
	var want := in_flight and not away and not destroyed and not is_moving() and flat and _pos.y > FLYING_BODY_FROM
	if want == _hold_live:
		return
	if want:
		_hold_live = true
		_set_hold_layers()
		_release_cargo()
	else:
		_grab_cargo()
		_hold_live = false
		_set_hold_layers()
	_hold_changed()


## Portes latérales ouvertes à l'arrêt (posé ou en vol stationnaire),
## fermées pendant les manœuvres (tout le monde est alors figé).
func _update_doors() -> void:
	var open := not destroyed and not away and (_hold_live or (not in_flight and not is_moving()))
	if open != model.doors_open:
		model.doors_open = open


## Emprise au sol posé (jambes ; la plateforme est dans la soute à
## l'atterrissage), repère du nœud.
func _footprint() -> Array[AABB]:
	var boxes: Array[AABB] = []
	for i in 4:
		var center := _pod_landed(i)
		boxes.append(AABB(Vector3(center.x - LEGS_HALF, 0.0, center.z - LEGS_HALF), Vector3(LEGS_HALF * 2.0, LEGS_HEIGHT, LEGS_HALF * 2.0)))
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

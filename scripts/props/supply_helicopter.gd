@tool
class_name SupplyHelicopter
extends Node3D
## Hélicoptère de ravitaillement : à heure fixe (`arrive_after` s de
## mission), un appareil ennemi (`EnemyTransport`, DAP) se pose au point du
## nœud (cap de son -Z) et y reste `stay_time` s, rampe ouverte. Une minute
## avant, la radio ennemie l'annonce. Une fois posé, jusqu'à `helpers`
## gardes au calme à moins de `call_radius` m viennent décharger : des
## caisses s'empilent à côté, ils laissent leur poste un moment
## (diversion).
##
## L'alerte avant son arrivée le détourne ; posé, il repart aussitôt.
##
## Volé : tous les opérateurs vivants (et les VIP) à moins de `BOARD_RANGE`
## m de l'appareil posé, sans garde debout à moins de `GUARD_RANGE` m,
## pendant `BOARD_TIME` s : il décolle avec eux. `objective_id` est rempli ;
## `ends_mission` : la mission est réussie. `wait_for_vips` : les otages
## encore captifs doivent être là aussi.

enum Phase { WAITING, INBOUND, LANDED, GONE, STOLEN }

const ANNOUNCE_AHEAD := 60.0
const BOARD_RANGE := 7.0
const GUARD_RANGE := 14.0
const BOARD_TIME := 3.0
const CHECK_INTERVAL := 0.5
## Une caisse déchargée toutes les `CRATE_EVERY` s, au plus `CRATE_MAX`.
const CRATE_EVERY := 12.0
const CRATE_MAX := 5
## Les caisses s'empilent à cette distance (m) sur le flanc droit.
const CRATE_SIDE := 7.0

@export var arrive_after: float = 300.0
@export var stay_time: float = 90.0
@export var helpers: int = 3
@export var call_radius: float = 50.0
@export var objective_id: StringName = &""
@export var ends_mission: bool = false
## Les VIP encore captifs doivent aussi monter (sinon on part sans eux).
@export var wait_for_vips: bool = false
## Faux : on ne peut pas le voler (simple diversion).
@export var can_be_stolen: bool = true
## Déjà posé au lancement de la mission (il a amené l'équipe).
@export var start_landed: bool = false
## Des gardes peuvent rester autour tant que toute l'équipe passe pour des
## leurs (`Commando.passes_as_guard`).
@export var disguised_board: bool = false

var phase: Phase = Phase.WAITING
var transport: EnemyTransport
var _elapsed: float = 0.0
var _announced: bool = false
var _landed_for: float = 0.0
var _crates: Array[Node3D] = []
var _board_held: float = 0.0
var _check_left: float = 0.0
var _told_board: bool = false


func _ready() -> void:
	if Engine.is_editor_hint():
		_build_preview()
		return
	add_to_group(QuickSave.GROUP)
	EventBus.alarm_raised.connect(_on_alarm)
	if start_landed:
		_announced = true
		_elapsed = arrive_after
		phase = Phase.INBOUND
		# Vol avancé jusqu'à la pose.
		_dispatch.call_deferred(2.0 * EnemyTransport.APPROACH_DISTANCE / EnemyTransport.APPROACH_SPEED + EnemyTransport.DESCENT_TIME)


## Aperçu dans l'éditeur : le DAP ennemi posé au point du nœud, rampe
## fermée (jamais enregistré : sans propriétaire).
func _build_preview() -> void:
	var preview := DapModel.new()
	preview.name = "Preview"
	preview.livery = TiltrotorModel.Livery.ENEMY
	preview.tail_number = ""
	add_child(preview)
	preview.set_ramp_closed(true)


## Heure d'arrivée à l'horloge de la mission (texte « 14 h 05 »), ou vide.
func arrival_text() -> String:
	var clock := OperationClock.of(get_tree())
	if clock == null or clock.time_flow <= 0.0:
		return ""
	var hour := fposmod(clock.start_hour() + (arrive_after * clock.time_flow) / 60.0, 24.0)
	return "%d h %02d" % [int(hour), int(fmod(hour, 1.0) * 60.0)]


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	match phase:
		Phase.WAITING:
			_elapsed += delta
			if not _announced and _elapsed >= arrive_after - ANNOUNCE_AHEAD:
				_announced = true
				var at := arrival_text()
				EventBus.radio_message.emit("Radio ennemie : « Ravitaillement %s. Une équipe au pont d'envol pour décharger. »" % ("à " + at if at != "" else "dans une minute"))
			if _elapsed >= arrive_after:
				_dispatch(0.0)
		Phase.LANDED:
			_landed_for += delta
			if _crates.size() < CRATE_MAX and _landed_for >= CRATE_EVERY * (_crates.size() + 1):
				_add_crate()
			_watch_boarding(delta)


## Vrai s'il est posé, rampe ouverte.
func is_landed() -> bool:
	return phase == Phase.LANDED


## Caisses déchargées.
func crate_count() -> int:
	return _crates.size()


func _dispatch(start_at: float) -> void:
	phase = Phase.INBOUND
	transport = EnemyTransport.dispatch(get_parent(), global_transform, EnemyTransport.Airframe.DAP, _on_landed, start_at, stay_time)
	transport.on_destroyed = func() -> void: phase = Phase.GONE
	transport.tree_exited.connect(_on_transport_gone)


func _on_landed(_exits: Array[Vector3]) -> void:
	if phase != Phase.INBOUND:
		return
	phase = Phase.LANDED
	_landed_for = 0.0
	_call_helpers()


## Envoie les gardes au calme les plus proches décharger, sur le flanc droit.
func _call_helpers() -> void:
	var guards: Array[Enemy] = []
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy and enemy.can_take_errand() and enemy.global_position.distance_to(global_position) <= call_radius:
			guards.append(enemy)
	guards.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	var side := global_basis.x.normalized()
	for i in mini(helpers, guards.size()):
		var spot := global_position + side * (CRATE_SIDE - 2.0) - global_basis.z.normalized() * (float(i) - 1.0) * 1.6
		guards[i].send_on_errand(spot, global_position, maxf(stay_time - 15.0, 10.0))


func _add_crate() -> void:
	var crate := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.1, 0.8, 0.9)
	crate.mesh = box
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.42, 0.36, 0.2)
	wood.roughness = 0.9
	crate.material_override = wood
	var index := _crates.size()
	add_child(crate)
	crate.position = Vector3(CRATE_SIDE + float(index & 1) * 1.2, 0.4 + float((index >> 1) & 1) * 0.8, float(index >> 2) - 0.5)
	_crates.append(crate)
	Sfx.play_at(&"clink", crate.global_position, -6.0)


func _on_alarm(_at: Vector3) -> void:
	match phase:
		Phase.WAITING:
			phase = Phase.GONE
			if _announced or _elapsed > arrive_after - ANNOUNCE_AHEAD * 3.0:
				EventBus.radio_message.emit("Radio ennemie : « Alerte ! Le ravitaillement fait demi-tour. »")
		Phase.INBOUND, Phase.LANDED:
			phase = Phase.GONE
			if is_instance_valid(transport):
				transport.depart()


func _on_transport_gone() -> void:
	if phase != Phase.STOLEN:
		phase = Phase.GONE


## Opérateurs et VIP vivants à prendre à bord.
func _team() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for group in [&"commandos", &"vips"]:
		for node in get_tree().get_nodes_in_group(group):
			var unit := node as Node3D
			if unit and unit.get(&"is_dead") != true and unit.get(&"is_evacuated") != true:
				if unit is Vip and (unit as Vip).captive and not wait_for_vips:
					continue
				out.append(unit)
	return out


## Raison pour laquelle on ne peut pas le prendre (vide : c'est possible).
func board_problem() -> String:
	if phase != Phase.LANDED:
		return "l'hélicoptère n'est pas posé"
	if not can_be_stolen:
		return "pas question de le prendre"
	var objectives := get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	if objective_id != &"" and objectives and objectives.has_objective(String(objective_id)) and not objectives.done_except(String(objective_id)):
		return "objectifs à remplir d'abord"
	var center := transport.global_position
	for unit in _team():
		if unit.global_position.distance_to(center) > BOARD_RANGE:
			return "%s n'est pas à l'hélicoptère" % unit.get(&"display_name")
	if disguised_board and _team().all(func(unit: Node3D) -> bool: return unit is Commando and (unit as Commando).passes_as_guard()):
		return ""
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy and not enemy.is_dead and not enemy.is_stunned() and enemy.global_position.distance_to(center) <= GUARD_RANGE:
			return "un garde est encore là"
	return ""


func _watch_boarding(delta: float) -> void:
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	if not can_be_stolen or not is_instance_valid(transport) or transport.destroyed:
		return
	var near := false
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and unit.global_position.distance_to(transport.global_position) <= BOARD_RANGE:
			near = true
	var problem := board_problem()
	if near and problem != "" and not _told_board:
		_told_board = true
		EventBus.radio_message.emit("Pour prendre l'hélicoptère : %s." % problem)
	if problem != "":
		_board_held = 0.0
		return
	_board_held += CHECK_INTERVAL
	if _board_held >= BOARD_TIME:
		steal()


## Décolle avec l'équipe (vérifier `board_problem` avant) : opérateurs et
## VIP quittent la mission, sauvés.
func steal() -> void:
	phase = Phase.STOLEN
	EventBus.radio_message.emit("On a l'hélicoptère du ravitaillement. Décollage !")
	if objective_id != &"":
		EventBus.objective_completed.emit(objective_id)
	for unit in _team():
		if unit is Vip:
			(unit as Vip).evacuate(unit.global_position)
			unit.visible = false
			unit.process_mode = Node.PROCESS_MODE_DISABLED
		elif unit is Commando:
			(unit as Commando).evacuate()
	transport.depart()
	if ends_mission:
		EventBus.mission_ended.emit(true, "RÉUSSITE — repartis dans l'hélicoptère du ravitaillement")


func save_state() -> Dictionary:
	var crates := _crates.size()
	return {"phase": phase, "elapsed": _elapsed, "announced": _announced, "landed_for": _landed_for, "crates": crates,
		"flight": transport.elapsed() if is_instance_valid(transport) else 0.0}


func load_state(data: Dictionary) -> void:
	if is_instance_valid(transport):
		transport.tree_exited.disconnect(_on_transport_gone)
		transport.queue_free()
		transport = null
	for crate in _crates:
		crate.queue_free()
	_crates.clear()
	_elapsed = data.get("elapsed", 0.0)
	_announced = data.get("announced", false)
	_landed_for = data.get("landed_for", 0.0)
	for i in int(data.get("crates", 0)):
		_add_crate()
	var saved: int = data.get("phase", Phase.WAITING)
	phase = Phase.WAITING if saved == Phase.WAITING else Phase.GONE
	if saved == Phase.INBOUND or saved == Phase.LANDED:
		_dispatch(data.get("flight", 0.0))
		if saved == Phase.LANDED:
			phase = Phase.LANDED

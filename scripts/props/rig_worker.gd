class_name RigWorker
extends Passerby
## Ouvrier civil de la plateforme, en combinaison (`overall_color`) : il fait sa
## tournée le long de `points` pendant ses heures de travail (`from_hour` à
## `to_hour`, heure de la mission), et n'est pas là le reste du temps.
##
## Il ne se bat pas. Un opérateur qu'il voit (`SIGHT_RANGE` m devant lui,
## sans obstacle) pendant `SHOUT_DELAY` s le fait crier à l'aide (bruit qui
## attire les gardes), puis il se terre, mains en l'air. Un opérateur qui
## arrive à `HUSH_RANGE` m avant qu'il crie le fait taire : il se terre sans
## bruit. L'alerte le fait aussi se terrer.
##
## Une explosion (ou le gaz enflammé) qui le touche le blesse : l'objectif
## `objective_id` (« aucun civil blessé ») est manqué.

const WORKER_GROUP := &"rig_workers"
const SIGHT_RANGE := 8.0
const SIGHT_ANGLE := 70.0
const SHOUT_DELAY := 1.0
const HUSH_RANGE := 2.0
const SHOUT_RADIUS := 25.0
const MASK_SIGHT := 0b10

@export var from_hour: float = 6.0
@export var to_hour: float = 22.0
@export var objective_id: StringName = &""
## Couleur de la combinaison (blanche : ouvriers de la plateforme ; orange :
## équipage d'un pétrolier).
@export var overall_color := Color(0.92, 0.92, 0.9)

var cowering: bool = false
var hurt: bool = false
var shouted: bool = false
var _seen: float = 0.0
var _on_shift: bool = true


func _ready() -> void:
	dress = &"casual"
	super()
	if Engine.is_editor_hint():
		return
	add_to_group(WORKER_GROUP)
	add_to_group(Explosion.VEHICLES_GROUP)
	add_to_group(QuickSave.GROUP)
	var look := model.outfit.copy()
	look.top_color = overall_color
	look.pants_color = overall_color
	look.sunglasses = false
	look.primary = &"none"
	model.outfit = look
	model.set_armed(false)
	EventBus.alarm_raised.connect(func(_at: Vector3) -> void: cower())
	_refresh_shift()


## Vrai s'il travaille à l'heure `hour`.
func works_at(hour: float) -> bool:
	if from_hour <= to_hour:
		return hour >= from_hour and hour < to_hour
	return hour >= from_hour or hour < to_hour


func _refresh_shift() -> void:
	var clock := OperationClock.of(get_tree())
	var on := works_at(clock.current_hour() if clock else 12.0)
	if on == _on_shift:
		return
	_on_shift = on
	visible = on and not hurt
	if on:
		_at = 0.0
		_dir = 1.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if hurt or cowering or not _on_shift:
		model.move_ratio = 0.0
		return
	super(delta)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or hurt:
		return
	_refresh_shift()
	if cowering or not _on_shift:
		return
	var nearest := INF
	var spotted := false
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead or unit.is_swimming():
			continue
		var to := unit.global_position - global_position
		if absf(to.y) > 2.0:
			continue
		var flat := Vector3(to.x, 0.0, to.z)
		nearest = minf(nearest, flat.length())
		if flat.length() <= SIGHT_RANGE and (-global_basis.z).angle_to(flat) <= deg_to_rad(SIGHT_ANGLE) and _clear(unit):
			spotted = true
	if nearest <= HUSH_RANGE:
		cower()
		return
	_seen = _seen + delta if spotted else maxf(_seen - delta, 0.0)
	if _seen >= SHOUT_DELAY:
		shout()


func _clear(unit: Commando) -> bool:
	var from := global_position + Vector3.UP * 1.6
	var query := PhysicsRayQueryParameters3D.create(from, unit.global_position + Vector3.UP * 1.0, MASK_SIGHT)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Il crie à l'aide (les gardes alentour l'entendent), puis se terre.
func shout() -> void:
	if shouted or hurt:
		return
	shouted = true
	EventBus.noise_emitted.emit(global_position + Vector3.UP, SHOUT_RADIUS, &"help")
	EventBus.radio_message.emit("Un ouvrier crie à l'aide !")
	cower()


## Il se terre : accroupi, mains en l'air, il ne bouge plus.
func cower() -> void:
	if cowering or hurt:
		return
	cowering = true
	model.move_ratio = 0.0
	model.posture = SoldierModel.Posture.CROUCHED
	model.hands_up = true


func blast(at: Vector3, radius: float) -> void:
	if hurt or not visible or at.distance_to(global_position + Vector3.UP) > radius:
		return
	hurt = true
	model.hands_up = false
	model.is_dead = true
	EventBus.radio_message.emit("PC : « Un ouvrier civil a été blessé ! »")
	if objective_id != &"":
		var objectives := get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
		if objectives:
			objectives.fail(String(objective_id))


func save_state() -> Dictionary:
	return {"at": _at, "dir": _dir, "cowering": cowering, "hurt": hurt, "shouted": shouted}


func load_state(data: Dictionary) -> void:
	_at = data.get("at", _at)
	_dir = data.get("dir", _dir)
	shouted = data.get("shouted", false)
	hurt = data.get("hurt", false)
	model.is_dead = hurt
	cowering = false
	model.hands_up = false
	model.posture = SoldierModel.Posture.STANDING
	if data.get("cowering", false) and not hurt:
		cower()
	var clock := OperationClock.of(get_tree())
	_on_shift = works_at(clock.current_hour() if clock else 12.0)
	visible = _on_shift and not hurt
	if points.size() >= 2:
		position = _place(_at) + _lane()

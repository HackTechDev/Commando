class_name Reinforcements
extends Node3D
## Renforts d'un raid éclair : quand l'objectif `start_objective` est rempli
## (dépôt détruit), un compte à rebours de `delay` s s'affiche en haut de
## l'écran. À zéro, `count` soldats en alerte (et un pick-up armé si
## `technical`) arrivent au point du nœud et foncent vers la cible
## (`target`) ; l'objectif bonus `objective_id` (« repartir avant les
## renforts ») est manqué. Partir avant (mission réussie) arrête tout.
##
## Une zone de déclenchement (`TriggerZone`, dont `event` désigne ce nœud)
## lance aussi le compte à rebours quand un opérateur y entre ;
## `start_objective` vide : seules les zones le lancent. Sans `target`, les
## renforts foncent vers la zone qui les a appelés. `count` à 0 avec
## `technical` : un pick-up seul qui arrive. `announce` décoché : pas de
## compte à rebours affiché (arrivée par surprise).
##
## `aircraft` (Osprey ou DAP) : à zéro, les soldats arrivent par les airs
## (`EnemyTransport`), l'appareil se pose au point du nœud (cap de son -Z ;
## prévoir la place), ouvre sa rampe ou ses portes et ils en sortent un à
## un ; pas de pick-up.
##
## `aircraft` Aéroglisseur : ils arrivent par la mer (`EnemyLandingCraft`) ;
## il vient du large derrière le point du nœud (son -Z vers la plage),
## s'échoue là, abaisse sa rampe et ils en descendent un à un, puis il
## repart. Prévoir 170 m d'eau ou de plage libre derrière, et sa place
## (74 × 33 m) ; pas de pick-up.
##
## `aircraft` Mantis : un Mantis ennemi (`Mantis`, renforts `count`, cible
## `target`), créé en attente au lancement de la mission, arrive et se pose
## au point du nœud, nez vers son -Z ; ses soldats descendent par
## l'ascenseur et prennent position autour de la cible. Il se sauvegarde
## lui-même. Prévoir sa place (35 × 13 m environ).

const ENEMY_SCENE := "res://scenes/enemies/enemy.tscn"
## Écart entre deux soldats à l'arrivée (m).
const SPREAD := 1.6
## Le pick-up arrive à cette distance (m) devant les soldats.
const TRUCK_AHEAD := 6.0
## Écart entre deux soldats qui sortent d'un appareil (s).
const DISEMBARK_STAGGER := 0.6
const MANTIS := 3
const HOVERCRAFT := 4

@export var start_objective: StringName = &"depot"
@export var objective_id: StringName = &"raid_in_time"
@export var delay: float = 120.0
@export var count: int = 4
@export var technical: bool = true
## Compte à rebours et arrivée affichés en haut de l'écran.
@export var announce: bool = true
## Appareil qui amène les renforts : aucun (à pied, pick-up), Osprey, DAP.
@export_enum("Aucun:0", "Osprey:1", "DAP:2", "Mantis:3", "Aéroglisseur:4") var aircraft: int = 0
## Point vers lequel les renforts foncent (le dépôt).
@export var target: NodePath

## Temps restant (s) ; négatif : compte à rebours pas commencé.
var time_left: float = -1.0
var arrived: bool = false
var _over: bool = false
## Point visé quand `target` est vide : centre de la zone déclenchée (INF :
## le nœud lui-même).
var _goal := Vector3.INF
var _spawned: Array[Node3D] = []
## Appareil en route (`aircraft`), et soldats déjà débarqués.
var _transport: Node3D
var _delivered: int = 0
## Mantis de renforts (`aircraft` Mantis), en attente jusqu'à l'arrivée.
var _mantis: Mantis
var _layer: CanvasLayer
var _label: Label
var _banner_left: float = 0.0


func _enter_tree() -> void:
	add_to_group(QuickSave.GROUP)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	EventBus.objective_completed.connect(_on_objective)
	EventBus.mission_ended.connect(func(_success: bool, _message: String) -> void:
		_over = true
		_update_label())
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_label.offset_top = 56.0
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override(&"font_size", 26)
	_label.add_theme_constant_override(&"outline_size", 8)
	_label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
	_layer.add_child(_label)
	_update_label()
	if aircraft == MANTIS:
		_prepare_mantis()


## Mantis en attente (absent, sans échéance) : sous la région de navigation
## si possible (solide une fois posé, il en sort les chemins), nez (-X du
## Mantis) vers le -Z du nœud. Créé à chaque lancement sous le même nom :
## la sauvegarde rapide le retrouve.
func _prepare_mantis() -> void:
	_mantis = Mantis.new()
	_mantis.name = "%sMantis" % name
	_mantis.hull_number = "M-9"
	_mantis.arrives = true
	_mantis.arrival_time = 1.0e9
	_mantis.arrive_on_alarm = false
	_mantis.reinforcements = mini(count, 8)
	var scene := get_tree().current_scene
	var region := scene.get_node_or_null(^"NavigationRegion3D") as Node3D if scene else null
	var parent: Node3D = region if region else get_parent() as Node3D
	var frame := global_transform * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)
	_mantis.transform = parent.global_transform.affine_inverse() * frame if parent else frame
	parent.add_child.call_deferred(_mantis)
	var aim := get_node_or_null(target) as Node3D if not target.is_empty() else null
	if aim:
		(func() -> void:
			if is_instance_valid(_mantis) and is_instance_valid(aim):
				_mantis.reinforcement_target = _mantis.get_path_to(aim)).call_deferred()


func _on_objective(id: StringName) -> void:
	if id != &"" and id == start_objective:
		_start()


## Une zone de déclenchement (`TriggerZone`) : un opérateur y est entré.
func trigger(zone: Node3D = null) -> void:
	if zone and _goal == Vector3.INF:
		_goal = zone.global_position
	_start()


## Annule les renforts pas encore arrivés (appel coupé) : plus de compte à
## rebours ni d'arrivée.
func cancel() -> void:
	if arrived:
		return
	_over = true
	time_left = -1.0
	_update_label()


## Vrai pendant le compte à rebours.
func is_counting() -> bool:
	return time_left >= 0.0 and not arrived and not _over


## Lance le compte à rebours (une seule fois).
func _start() -> void:
	if time_left < 0.0 and not arrived and not _over:
		time_left = delay
		_update_label()


func _process(delta: float) -> void:
	if _over:
		return
	if _banner_left > 0.0:
		_banner_left -= delta
		if _banner_left <= 0.0:
			_update_label()
	if time_left < 0.0 or arrived:
		return
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_arrive()
	_update_label()


func _update_label() -> void:
	if _label == null:
		return
	if not announce or _over or (time_left < 0.0 and not arrived) or (arrived and _banner_left <= 0.0):
		_label.visible = false
		return
	_label.visible = true
	if arrived:
		_label.text = "Les renforts sont là !"
		_label.add_theme_color_override(&"font_color", Color(1.0, 0.35, 0.25))
		return
	var seconds := ceili(time_left)
	_label.text = "Renforts dans %d:%02d" % [seconds / 60, seconds % 60]
	_label.add_theme_color_override(&"font_color", Color(1.0, 0.35, 0.25) if seconds <= 20 else Color(1.0, 0.85, 0.4))


## Les renforts arrivent : soldats en alerte et pick-up, vers la cible.
func _arrive() -> void:
	arrived = true
	_banner_left = 5.0
	var objectives := get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	if objectives and objective_id != &"":
		objectives.fail(String(objective_id))
	_spawn()
	if announce:
		Sfx.play_ui(&"alert")


## Point vers lequel foncent les renforts.
func _goal_point() -> Vector3:
	var goal := global_position if _goal == Vector3.INF else _goal
	var aim := get_node_or_null(target) as Node3D if not target.is_empty() else null
	if aim:
		goal = aim.global_position
	return goal


## Arrivée par les airs : l'appareil se pose ici, les soldats sortent un à
## un (ceux qui ne sont pas encore sortis). Abattu, il n'en débarque plus.
## `start_at` : vol repris d'une sauvegarde, avancé d'autant.
func _fly_in(start_at: float = 0.0) -> void:
	var landed := func(exits: Array[Vector3]) -> void:
		var scene := load(ENEMY_SCENE) as PackedScene
		var goal := _goal_point()
		for i in range(_delivered, count):
			get_tree().create_timer(DISEMBARK_STAGGER * (i - _delivered), false).timeout.connect(func() -> void:
				if _over or (is_instance_valid(_transport) and _transport.get(&"destroyed")):
					return
				var enemy := scene.instantiate() as Enemy
				enemy.name = _soldier_name(i)
				get_parent().add_child(enemy)
				var side := global_basis.x.normalized() * (float(i % 3) - 1.0) * 0.5
				enemy.global_position = exits[0] + side
				enemy.look_at(Vector3(goal.x, enemy.global_position.y, goal.z) + Vector3(0.001, 0, 0))
				enemy.hear_alarm.call_deferred(goal)
				_spawned.append(enemy)
				_delivered += 1)
	if aircraft == HOVERCRAFT:
		_transport = EnemyLandingCraft.dispatch(get_parent(), global_transform, landed, start_at)
		return
	var problem := OffshoreAirstrip.landing_problem(get_tree(), global_position)
	if problem != "":
		# Piste éteinte de nuit : l'appareil fait demi-tour, personne ne
		# débarque.
		_over = true
		EventBus.radio_message.emit("Radio ennemie : « %s, impossible de nous poser. Demi-tour. »" % (problem.left(1).to_upper() + problem.substr(1)))
	else:
		_transport = EnemyTransport.dispatch(get_parent(), global_transform, aircraft, landed, start_at)


## Nom du soldat `index` : le même après un chargement, pour que la
## sauvegarde rapide lui rende son état (mort, blessé, déplacé).
func _soldier_name(index: int) -> String:
	return "%sSoldier%d" % [name, index + 1]


## `immediate` : au chargement d'une sauvegarde, les renforts aéroportés
## déjà débarqués (`soldiers`, tous par défaut) sont remis au sol.
func _spawn(immediate: bool = false, soldiers: int = -1) -> void:
	if aircraft == MANTIS:
		# Le Mantis amène et recharge lui-même ses soldats.
		if not immediate and is_instance_valid(_mantis) and _mantis.is_away:
			_mantis._warned = true
			_mantis._fly_in()
		return
	if aircraft != 0 and not immediate:
		_fly_in()
		return
	var goal := _goal_point()
	var spots := spawn_spots(global_transform, count, technical)
	var scene := load(ENEMY_SCENE) as PackedScene
	for i in (count if soldiers < 0 else mini(soldiers, count)):
		var enemy := scene.instantiate() as Enemy
		enemy.name = _soldier_name(i)
		get_parent().add_child(enemy)
		enemy.global_position = spots[i]
		enemy.look_at(Vector3(goal.x, enemy.global_position.y, goal.z) + Vector3(0.001, 0, 0))
		if immediate:
			# Tout de suite : la sauvegarde rend ensuite son propre état.
			enemy.hear_alarm(goal)
		else:
			enemy.hear_alarm.call_deferred(goal)
		_spawned.append(enemy)
	if technical and aircraft == 0:
		var truck := Technical.new()
		truck.name = "%sTruck" % name
		get_parent().add_child(truck)
		truck.global_position = spots[count]
		truck.global_rotation.y = global_rotation.y
		truck.hunt.call_deferred(goal)
		_spawned.append(truck)


## Points d'arrivée (monde) pour un nœud placé en `frame` : les `count`
## soldats côte à côte, puis le pick-up (`technical`) devant eux. Aussi pour
## la vérification de l'éditeur de mission.
static func spawn_spots(frame: Transform3D, count: int, technical: bool) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var side := frame.basis.x.normalized()
	for i in count:
		spots.append(frame.origin + side * (float(i) - (count - 1) * 0.5) * SPREAD)
	if technical:
		spots.append(frame.origin - frame.basis.z.normalized() * TRUCK_AHEAD)
	return spots


## Sauvegarde rapide (`QuickSave`). Appareil en route : temps de vol écoulé
## et soldats déjà débarqués ; abattu : les débarqués seulement.
func save_state() -> Dictionary:
	var data := {"left": time_left, "arrived": arrived}
	if _goal != Vector3.INF:
		data["goal"] = [_goal.x, _goal.y, _goal.z]
	if aircraft != 0 and aircraft != MANTIS and arrived:
		data["delivered"] = _delivered
		if is_instance_valid(_transport) and not _transport.get(&"destroyed"):
			data["flight"] = _transport.call(&"elapsed")
		elif is_instance_valid(_transport):
			data["shot_down"] = true
	return data


func load_state(data: Dictionary) -> void:
	for node in _spawned:
		if is_instance_valid(node):
			node.queue_free()
	_spawned.clear()
	if is_instance_valid(_transport):
		_transport.queue_free()
	_transport = null
	time_left = data.get("left", -1.0)
	arrived = data.get("arrived", false)
	var goal: Array = data.get("goal", [])
	_goal = Vector3(goal[0], goal[1], goal[2]) if goal.size() == 3 else Vector3.INF
	_banner_left = 0.0
	if arrived:
		if data.has("delivered"):
			# Appareil en route : les débarqués au sol, et l'appareil reprend
			# son vol là où il en était (les autres sortiront à la pose).
			# Abattu : seuls les débarqués (l'épave n'est pas refaite).
			var out: int = data["delivered"]
			_spawn(true, out)
			_delivered = out
			if data.has("flight"):
				_fly_in(float(data["flight"]))
		else:
			_spawn(true)
			_delivered = count
	_update_label()

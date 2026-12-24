class_name MeleeOrder
extends CommandoAction
## S'approcher de `enemy` pour le neutraliser au corps à corps, puis frapper
## (`StrikeGesture`). Un ennemi en alerte qui le voit venir le repousse
## (`PushGesture`) ; un ennemi qui frappe le premier est attendu de pied
## ferme (parade, puis contre : voir `DefendGesture`). Un nageur sort de
## l'eau avant de frapper, sans s'attarder sur la berge.

const REPEL_DISTANCE := 1.0
const REPEL_TIME := 0.35

var enemy: Enemy
var kind: Commando.MeleeKind
var run: bool


func _init(owner: Commando, target: Enemy, how: Commando.MeleeKind, running: bool) -> void:
	super(owner)
	enemy = target
	kind = how
	run = running


func as_call() -> Callable:
	if not is_instance_valid(enemy):
		return Callable()
	return unit.melee.bind(enemy, kind, run)


func start() -> void:
	unit._running = run


func hands_free() -> bool:
	return kind != Commando.MeleeKind.KNOCKOUT


func look_point() -> Vector3:
	return enemy_point(enemy)


func update(delta: float) -> Vector3:
	if not is_instance_valid(enemy) or enemy.is_dead or (not Commando.reaches_downed(kind) and enemy.is_stunned()) \
			or (kind == Commando.MeleeKind.TIE and not Enemy.can_be_tied(enemy)) \
			or (kind == Commando.MeleeKind.DISGUISE and not Enemy.can_be_stripped(enemy)):
		finish()
		return Vector3.ZERO
	var to_enemy := enemy.global_position - unit.global_position
	to_enemy.y = 0.0
	# Encore dans l'eau : il prend pied avant de frapper (tant que le chemin
	# le rapproche).
	var afloat := unit.is_swimming() and not unit._agent.is_navigation_finished()
	if to_enemy.length() <= Commando.MELEE_RANGE and not afloat:
		if kind == Commando.MeleeKind.TIE:
			finish(TieGesture.new(unit, enemy))
			return Vector3.ZERO
		if kind == Commando.MeleeKind.DISGUISE:
			finish(DisguiseGesture.new(unit, enemy))
			return Vector3.ZERO
		if enemy.is_attacking() and kind != Commando.MeleeKind.DISARM:
			# Il frappe le premier : on attend l'issue (parade, puis contre).
			unit._face(to_enemy, delta)
			return Vector3.ZERO
		if kind == Commando.MeleeKind.HOSTAGE and not enemy.is_behind(unit.global_position):
			unit.flash_message("Bouclier humain : le saisir par derrière")
			finish()
			return Vector3.ZERO
		if kind == Commando.MeleeKind.DISARM and not enemy.can_be_disarmed():
			finish()
			return Vector3.ZERO
		# Pris de court, il se laisse arracher son arme, même de face.
		var surprised := kind == Commando.MeleeKind.DISARM and enemy.is_surprised()
		if not surprised and enemy.resists(unit.global_position):
			# Il l'a vu venir, garde levée : il le repousse, le coup échoue.
			unit.flash_message("En garde : parer son coup pour contrer, ou le prendre à revers")
			enemy.shove(unit)
			finish(PushGesture.new(unit, -to_enemy.normalized() * REPEL_DISTANCE, REPEL_TIME, enemy.stats.shove_time * 0.5, enemy.global_position))
			return Vector3.ZERO
		finish(StrikeGesture.new(unit, enemy, kind))
		return Vector3.ZERO
	if unit._agent.target_position.distance_to(enemy.global_position) > 0.3:
		unit._agent.target_position = enemy.global_position
	if unit._agent.is_navigation_finished():
		return Vector3.ZERO
	return unit._follow_path(delta)

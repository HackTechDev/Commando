class_name SnapShotOrder
extends CommandoAction
## Tir direct d'un seul coup sur `enemy`, en vue subjective (clic gauche au
## réticule) : pas de temps de visée, seulement la cadence de l'arme. Hors
## de portée, derrière un obstacle ou chargeur vide, il le signale (ou
## recharge) et s'arrête là.

## Temps laissé pour sortir l'arme ou finir un changement de posture (s).
const PATIENCE := 2.0

var enemy: Enemy
var _left: float = PATIENCE


func _init(owner: Commando, target: Enemy) -> void:
	super(owner)
	enemy = target


func look_point() -> Vector3:
	return enemy_point(enemy)


func is_aiming() -> bool:
	return is_instance_valid(enemy) and not enemy.is_dead


func update(delta: float) -> Vector3:
	_left -= delta
	if not is_aiming() or _left <= 0.0:
		finish()
		return Vector3.ZERO
	var to_target := enemy.global_position - unit.global_position
	to_target.y = 0.0
	var distance := to_target.length()
	if distance > unit.fire_range():
		unit.flash_hint(Commando.Hint.OUT_OF_RANGE)
		finish()
	elif not unit._has_line_of_fire(enemy):
		unit.flash_hint(Commando.Hint.OBSTACLE)
		finish()
	elif unit.shell_too_close(enemy.global_position):
		unit.flash_hint(Commando.Hint.TOO_CLOSE)
		finish()
	elif unit.ammo_in_magazine <= 0:
		unit.reload()
		finish()
	elif not unit.is_reloading() and unit._model.is_weapon_ready() and not unit._model.is_changing_posture() \
			and Engine.get_physics_frames() >= unit.snap_ready_frame:
		if distance > 0.01:
			unit.rotation.y = atan2(-to_target.x, -to_target.z)
		unit.snap_ready_frame = Engine.get_physics_frames() + ceili(unit.stats.fire_interval * Engine.physics_ticks_per_second)
		unit._fire(enemy, distance)
		finish()
	return Vector3.ZERO

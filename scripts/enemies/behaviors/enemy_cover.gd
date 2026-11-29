class_name EnemyCover
extends EnemyBehavior
## À couvert (`Enemy.take_cover`) : une canonnière pique sur lui, il court
## hors de la gerbe jusqu'à `Enemy.cover_point` sans tirer, puis s'y tasse,
## bras devant le visage, face à la menace, `Enemy.cover_left` secondes.
## Il voit et entend toujours ; ensuite, il repart en alerte vers la menace.

## Distance (m) au refuge à partir de laquelle il est arrivé.
const ARRIVE_DISTANCE := 1.0


func enter() -> void:
	enemy._model.aiming = false
	enemy._agent.target_position = enemy.cover_point


func exit() -> void:
	enemy._model.guard_up = false


func update(delta: float) -> Vector3:
	enemy.cover_left -= delta
	if enemy.cover_left <= 0.0:
		enemy._leave_cover()
		return Vector3.ZERO
	var away := enemy.cover_point - enemy.global_position
	away.y = 0.0
	if away.length() > ARRIVE_DISTANCE and not enemy._agent.is_navigation_finished():
		enemy._model.guard_up = false
		return enemy._path_direction(delta) * enemy.stats.chase_speed
	# Au refuge : tassé, face à la menace.
	var threat := enemy.cover_threat - enemy.global_position
	threat.y = 0.0
	enemy._face(threat, delta)
	enemy._model.guard_up = true
	return Vector3.ZERO

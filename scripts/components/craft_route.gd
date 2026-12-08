class_name CraftRoute
extends RefCounted
## Route des gros engins qui ne suivent pas le maillage de navigation
## (aéroglisseur, vedette) : ils vont droit au point visé ; si la ligne
## droite est barrée, recherche A* sur une grille posée autour du départ,
## puis lissage (on garde les seuls coudes nécessaires). `free` dit si
## l'engin tient en un point (monde) : obstacles pour l'aéroglisseur, eau
## profonde et obstacles pour la vedette.

## Cases explorées au plus : au-delà, pas de route.
const MAX_CELLS := 5000
## La grille déborde d'autant (m) du rectangle départ-arrivée.
const MARGIN := 120.0
const NEIGHBOURS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]


## Points de passage de `from` à `to` (les deux compris), à plat à la
## hauteur de `from` ; vide s'il n'y a pas de route. `step` : pas de la
## grille (m).
static func find(from: Vector3, to: Vector3, step: float, free: Callable) -> PackedVector3Array:
	to.y = from.y
	if not free.call(to):
		return PackedVector3Array()
	if segment_free(from, to, step, free):
		return PackedVector3Array([from, to])
	var goal := Vector2i(roundi((to.x - from.x) / step), roundi((to.z - from.z) / step))
	var reach := ceili(MARGIN / step)
	var low := Vector2i(mini(0, goal.x) - reach, mini(0, goal.y) - reach)
	var high := Vector2i(maxi(0, goal.x) + reach, maxi(0, goal.y) + reach)
	var known: Dictionary = {Vector2i.ZERO: true, goal: true}
	var is_free := func(cell: Vector2i) -> bool:
		if not known.has(cell):
			known[cell] = free.call(from + Vector3(cell.x, 0.0, cell.y) * step)
		return known[cell]
	var cost: Dictionary = {Vector2i.ZERO: 0.0}
	var came: Dictionary = {}
	var open: Array[Vector2i] = [Vector2i.ZERO]
	var done: Dictionary = {}
	var explored := 0
	while not open.is_empty():
		# File courte : on prend la meilleure case par balayage.
		var best := 0
		var best_score := INF
		for i in open.size():
			var score: float = cost[open[i]] + Vector2(goal - open[i]).length()
			if score < best_score:
				best_score = score
				best = i
		var cell := open[best]
		open.remove_at(best)
		if cell == goal:
			break
		if done.has(cell):
			continue
		done[cell] = true
		explored += 1
		if explored > MAX_CELLS:
			return PackedVector3Array()
		for move in NEIGHBOURS:
			var next := cell + move
			if next.x < low.x or next.y < low.y or next.x > high.x or next.y > high.y or done.has(next):
				continue
			if not is_free.call(next):
				continue
			# En diagonale : pas en rasant un coin.
			if move.x != 0 and move.y != 0 and not (is_free.call(cell + Vector2i(move.x, 0)) and is_free.call(cell + Vector2i(0, move.y))):
				continue
			var total: float = cost[cell] + Vector2(move).length()
			if total < float(cost.get(next, INF)):
				cost[next] = total
				came[next] = cell
				open.append(next)
	if not came.has(goal):
		return PackedVector3Array()
	var cells: Array[Vector3] = [to]
	var at := goal
	while came.has(at):
		at = came[at]
		cells.append(from + Vector3(at.x, 0.0, at.y) * step)
	cells.reverse()
	cells[0] = from
	# Lissage : de chaque point, droit au plus lointain qu'on atteint.
	var path := PackedVector3Array([from])
	var index := 0
	while index < cells.size() - 1:
		var far := cells.size() - 1
		while far > index + 1 and not segment_free(cells[index], cells[far], step, free):
			far -= 1
		path.append(cells[far])
		index = far
	return path


## Vrai si l'engin tient tout le long de `a` à `b` (sondé tous les demi-pas).
static func segment_free(a: Vector3, b: Vector3, step: float, free: Callable) -> bool:
	var length := a.distance_to(b)
	var count := maxi(ceili(length / (step * 0.5)), 1)
	for i in range(1, count + 1):
		if not free.call(a.lerp(b, float(i) / count)):
			return false
	return true


## Vrai si un disque de rayon `radius`, de `low` à `high` au-dessus de
## `point`, ne touche aucun obstacle (couche 2) hors `exclude`.
static func disc_clear(node: Node3D, point: Vector3, radius: float, low: float, high: float, exclude: Array[RID]) -> bool:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = high - low
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(), point + Vector3.UP * (low + high) * 0.5)
	query.collision_mask = VehicleClearance.MASK
	query.exclude = exclude
	query.margin = 0.0
	for result in node.get_world_3d().direct_space_state.intersect_shape(query, 8):
		var collider := result.get("collider") as Node
		if collider and (collider.get_parent() is Landmine or collider.get_parent() is Hill):
			continue
		return false
	return true

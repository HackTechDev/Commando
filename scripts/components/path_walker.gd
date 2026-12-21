class_name PathWalker
extends RefCounted
## Aide au suivi de chemin des unités (opérateurs et ennemis) sur un terrain
## inégal :
## - `next_point` : point suivant du `NavigationAgent3D`, en sautant un point
##   dont l'unité ne se rapproche plus (occupé par une unité immobile, ou
##   décalé en hauteur par rapport au sol sur une pente), ou en revenant au
##   coin coupé trop court quand un montant de porte bloque l'unité ;
## - `step_up` : franchit une marche basse que la navigation accepte mais que
##   le corps physique ne monte pas seul.

## Durée sans progrès vers le point suivant avant de le sauter, en secondes.
const STALL_TIME := 0.4
## Progrès minimal (m) qui remet ce délai à zéro.
const STALL_PROGRESS := 0.05
## Distance horizontale (m) en deçà de laquelle un point bloqué peut être sauté.
const SKIP_RANGE := 1.5
## Hauteur maximale d'une marche franchie automatiquement (m) : un peu plus que
## le dénivelé accepté par la navigation (0,3 m), arrondi des cellules compris.
const MAX_STEP := 0.35
## Avancée maximale (m) pour poser le pied à plat sur la marche.
const STEP_REACH := 0.3
## Temps (s) pour que le modèle affiché rattrape le corps après une marche.
const STEP_SMOOTH_TIME := 0.15
## Temps (s) laissé pour revenir au coin coupé trop court.
const RETAKE_TIME := 0.4
## Distance horizontale (m) en deçà de laquelle ce coin est repris : un peu plus
## que `SKIP_RANGE`, pour un point sauté à tort.
const RETAKE_RANGE := 2.5

var _point: Vector3 = Vector3.INF
var _best: float = INF
var _stall: float = 0.0
## Dernier point franchi, et temps restant à le viser de nouveau.
var _passed: Vector3 = Vector3.INF
var _retake: float = 0.0


## Point suivant du chemin de `agent`, pour `body`.
func next_point(agent: NavigationAgent3D, body: Node3D, delta: float) -> Vector3:
	var desired := agent.path_desired_distance
	var next := agent.get_next_path_position()
	if not next.is_equal_approx(_point):
		_passed = _point
		_retake = 0.0
		_point = next
		_best = INF
		_stall = 0.0
	if _retake > 0.0:
		_retake -= delta
		if _flat_distance(body.global_position, _passed) > 0.1:
			return _passed
		_retake = 0.0
	var distance := body.global_position.distance_to(next)
	if distance < _best - STALL_PROGRESS:
		_best = distance
		_stall = 0.0
		return next
	_stall += delta
	if _stall < STALL_TIME or agent.is_navigation_finished():
		return next
	if _flat_distance(body.global_position, next) > SKIP_RANGE:
		# Point franchi de loin (`path_desired_distance`) dans une embrasure ou
		# au bout d'une rampe : on bute de face sur le montant. On revient
		# d'abord au coin, puis on repart.
		if _passed != Vector3.INF and _flat_distance(body.global_position, _passed) < RETAKE_RANGE:
			_stall = 0.0
			_best = INF
			_retake = RETAKE_TIME
			return _passed
		return next
	# L'agent passe au point suivant dès qu'on en est plus près que la
	# distance voulue : on l'élargit le temps d'une requête.
	_stall = 0.0
	agent.path_desired_distance = distance + 0.05
	next = agent.get_next_path_position()
	agent.path_desired_distance = desired
	return next


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Après un `move_and_slide` qui n'a pas avancé comme voulu (`wanted` :
## déplacement horizontal visé pendant l'image), monte `body` sur la marche
## devant lui si elle fait au plus `MAX_STEP`. Renvoie la hauteur montée (0 si
## aucune), pour lisser l'affichage (`smooth_model`).
static func step_up(body: CharacterBody3D, wanted: Vector3) -> float:
	wanted.y = 0.0
	if wanted.length_squared() < 0.000001 or not body.is_on_floor():
		return 0.0
	var start := body.global_transform
	if body.test_move(start, Vector3.UP * MAX_STEP):
		return 0.0
	var raised := start.translated(Vector3.UP * MAX_STEP)
	# On avance pas à pas au-dessus de la marche jusqu'à un appui plat : au
	# premier pas, l'arrondi de la capsule ne touche que l'arête et glisserait.
	var direction := wanted.normalized()
	for distance in [wanted.length(), STEP_REACH * 0.5, STEP_REACH]:
		var motion: Vector3 = direction * maxf(distance, wanted.length())
		if body.test_move(raised, motion):
			return 0.0
		var ahead := raised.translated(motion)
		var landing := KinematicCollision3D.new()
		if not body.test_move(ahead, Vector3.DOWN * (MAX_STEP + 0.05), landing):
			return 0.0
		var landed := ahead.translated(landing.get_travel())
		if landed.origin.y - start.origin.y < 0.02:
			return 0.0
		if landing.get_normal().y >= cos(body.floor_max_angle):
			body.global_transform = landed
			return landed.origin.y - start.origin.y
	return 0.0


## Le corps monte une marche d'un coup ; le modèle affiché, lui, la rattrape
## en douceur : décalé vers le bas de la hauteur montée, il revient à sa
## place en `STEP_SMOOTH_TIME` environ.
static func smooth_model(model: Node3D, climbed: float, delta: float, sink_before: float = 0.0, sink: float = 0.0) -> void:
	# `sink_before`, `sink` : enfoncement dans l'eau (`Water`) à l'image
	# précédente et à celle-ci, mis de côté le temps du lissage.
	var offset := minf(model.position.y + sink_before - climbed, 0.0)
	offset *= exp(-delta / STEP_SMOOTH_TIME * 3.0)
	if offset > -0.001:
		offset = 0.0
	model.position.y = offset - sink

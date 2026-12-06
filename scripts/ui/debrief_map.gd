class_name DebriefMap
extends Control
## Carte du compte rendu : vue de dessus de la mission (`LevelPreview`),
## verdie comme une image satellite, avec le trajet de chaque opérateur à
## sa couleur, les ennemis neutralisés (croix rouge : tué ; jaune : assommé)
## et les points où l'équipe a été repérée (cercles rouges). Les trajets se
## dessinent peu à peu (`REVEAL_TIME`), comme une infiltration rejouée.

## Couleurs des opérateurs (1, 2, 3, puis en boucle).
const COLORS: Array[Color] = [Color(0.35, 0.7, 1.0), Color(1.0, 0.62, 0.2), Color(0.85, 0.45, 1.0), Color(0.4, 1.0, 0.6)]
const REVEAL_TIME := 4.0
const KILLED := Color(1.0, 0.3, 0.25)
const STUNNED := Color(1.0, 0.9, 0.3)

var texture: Texture2D
## Emprise au sol (x, z) de l'image.
var area: Rect2 = Rect2(-30, -30, 60, 60)
## Trajets : [[nom, index, [Vector3]]].
var paths: Array = []
## [[position, tué]].
var neutralized: Array = []
var spotted: Array[Vector3] = []
var _reveal: float = 0.0


## Remplit la carte depuis le relevé `report` du niveau `level`.
func setup(level: Node, report: MissionReport) -> void:
	area = LevelPreview.bounds_of(level)
	if level is LevelRoot:
		texture = LevelPreview.load_texture((level as LevelRoot).level_key())
	paths.clear()
	if report:
		for entry in report.team_status():
			paths.append([entry["name"], entry["index"], report.paths.get(entry["name"], [])])
		neutralized = report.neutralized_at()
		spotted = report.spotted_at
	_reveal = 0.0
	queue_redraw()


## Dessine tout d'un coup.
func reveal_all() -> void:
	_reveal = REVEAL_TIME
	queue_redraw()


func _process(delta: float) -> void:
	if _reveal < REVEAL_TIME and visible:
		_reveal = minf(_reveal + delta, REVEAL_TIME)
		queue_redraw()


## Cadre de l'image dans le contrôle (proportions gardées).
func image_rect() -> Rect2:
	var aspect := area.size.x / maxf(area.size.y, 0.01)
	var fit := size
	if fit.x / maxf(fit.y, 0.01) > aspect:
		fit.x = fit.y * aspect
	else:
		fit.y = fit.x / aspect
	return Rect2((size - fit) * 0.5, fit)


## Point du contrôle pour la position `world`.
func to_map(world: Vector3) -> Vector2:
	var frame := image_rect()
	var uv := Vector2((world.x - area.position.x) / area.size.x, (world.z - area.position.y) / area.size.y)
	return frame.position + uv * frame.size


func _draw() -> void:
	var frame := image_rect()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.06, 0.04))
	if texture:
		draw_texture_rect(texture, frame, false, Color(1.0, 1.7, 1.15))
	draw_rect(frame, StaffTransmission.DIM, false, 2.0)
	var share := _reveal / REVEAL_TIME
	for entry: Array in paths:
		var points: Array = entry[2]
		if points.size() < 2:
			continue
		var color: Color = COLORS[(int(entry[1]) - 1) % COLORS.size()]
		var shown := maxi(2, int(ceil(points.size() * share)))
		var line := PackedVector2Array()
		for k in mini(shown, points.size()):
			line.append(to_map(points[k]))
		draw_polyline(line, color, 2.5, true)
		draw_circle(line[0], 4.0, color)
		draw_circle(line[line.size() - 1], 5.0, Color(color, 0.6))
	if share < 1.0:
		return
	for at: Vector3 in spotted:
		draw_arc(to_map(at), 9.0, 0.0, TAU, 20, KILLED, 2.0)
	for entry: Array in neutralized:
		var center := to_map(entry[0])
		var color := KILLED if entry[1] else STUNNED
		draw_line(center + Vector2(-6, -6), center + Vector2(6, 6), color, 2.5)
		draw_line(center + Vector2(-6, 6), center + Vector2(6, -6), color, 2.5)

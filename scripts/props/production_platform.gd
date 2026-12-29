@tool
class_name ProductionPlatform
extends Node3D
## Grande plateforme de production : un carré de `HALF` × 2 m sur huit
## jambes, cinq ponts (`LEVELS`), reliés par des escaliers (rampes que la
## navigation suit) le long du bord nord. Une passerelle en treillis la
## relie, au pont principal, à l'ouvrage voisin (`bridge_to`, du bord qui
## lui fait face ; piles en mer si elle est longue) ; `open_edges` ouvre le
## garde-corps du pont principal où arrive la passerelle d'une voisine ;
## un appontement et une rampe montent de la mer au pont inférieur, au sud.
##
## - pont inférieur (10 m) : têtes de puits et pompes ;
## - pont principal (18 m) : séparateurs, rack de tuyauterie ;
## - pont des machines (26 m) : turbines, ateliers ;
## - pont de vie (34 m) : modules d'habitation, réfectoire ;
## - pont supérieur (42 m) : hélipont peint, grue, mât radio ; avec
##   `heliport`, un vrai hélipont (`HELIPORT`) en porte-à-faux au-dessus
##   du bord sud, à `HELIPORT_Y`, et son escalier depuis le pont supérieur.
##
## Coupe : un opérateur sur un pont efface les ponts au-dessus (ils laissent
## passer les clics).
##
## Repère : centre de la plateforme, au niveau de la mer.

const LAYER_FLOOR := 0b11
const LAYER_SOLID := 0b10
const HALF := 30.0
const LEVELS: Array[float] = [10.0, 18.0, 26.0, 34.0, 42.0]
const SLAB := 0.3
const RAIL := 1.1
const LEG_RADIUS := 2.0
const LEGS: Array[Vector2] = [Vector2(-26, -26), Vector2(0, -26), Vector2(26, -26), Vector2(-26, 0), Vector2(26, 0), Vector2(-26, 26), Vector2(0, 26), Vector2(26, 26)]
## Escaliers : x du bas et du haut (sens alterné), couloirs (z) A et B.
const STAIR_X := 6.5
const STAIR_LANES: Array[float] = [-27.8, -25.2]
const STAIR_WIDTH := 2.4
## Appontement et rampe d'accès depuis la mer (sud).
const PONTOON := Rect2(-14.0, HALF + 0.5, 6.0, 6.0)
const PONTOON_Y := 1.6
const RAMP_Z := HALF + 1.7
const RAMP_FROM_X := -8.0
const RAMP_TO_X := 5.5
## Passerelle : largeur.
const BRIDGE_WIDTH := 3.0
## Écart maximal (m) entre les piles d'une longue passerelle.
const PIER_STEP := 25.0
## Hélipont surélevé (`heliport`) : emprise (x, z locaux), hauteur ; son
## escalier monte du pont supérieur le long de `HELIPORT_STAIR_Z`, de
## `HELIPORT_STAIR_FROM_X` au bord ouest de l'hélipont.
const HELIPORT := Rect2(-3.0, 23.0, 26.0, 26.0)
const HELIPORT_Y := 46.5
const HELIPORT_STAIR_Z := 25.4
const HELIPORT_STAIR_FROM_X := -11.0
const CHECK_INTERVAL := 0.15

## Point du bord de l'ouvrage voisin (monde) où arrive la passerelle, au
## niveau de son pont ; vide (`Vector3.INF`) : pas de passerelle.
@export var bridge_to: Vector3 = Vector3.INF
## Points (monde) du bord de ce pont principal où arrivent les passerelles
## d'autres plateformes : ouvertures dans le garde-corps.
@export var open_edges: PackedVector3Array = PackedVector3Array()
## Hélipont surélevé en porte-à-faux au-dessus du bord sud (à la place de
## l'hélipont peint du pont supérieur).
@export var heliport: bool = false

var _materials: Dictionary = {}
var _levels: Array[Node3D] = []
var _floors: Array[StaticBody3D] = []
var _gaps: Dictionary = {}
var _check_left: float = 0.0
var _cut: int = -2


func _ready() -> void:
	for child in get_children():
		child.queue_free()
	_levels.clear()
	_floors.clear()
	_gaps.clear()
	_materials = {
		"steel": _material(Color(0.42, 0.43, 0.42), 0.6, 0.5),
		"leg": _material(Color(0.55, 0.52, 0.45), 0.7, 0.3),
		"grating": _material(Color(0.24, 0.25, 0.25), 0.85, 0.4),
		"yellow": _material(Color(0.92, 0.72, 0.1), 0.6, 0.2),
		"white": _material(Color(0.88, 0.88, 0.85), 0.7, 0.1),
		"orange": _material(Color(0.95, 0.45, 0.1), 0.6, 0.1),
		"red": _material(Color(0.7, 0.15, 0.1), 0.6, 0.2),
		"blue": _material(Color(0.2, 0.32, 0.55), 0.7, 0.2),
		"green": _material(Color(0.22, 0.4, 0.25), 0.6, 0.3),
		"pipe": _material(Color(0.6, 0.6, 0.55), 0.4, 0.7),
		"heli": _material(Color(0.25, 0.32, 0.28), 0.9, 0.1),
		"dark": _material(Color(0.1, 0.1, 0.11), 0.8, 0.2),
		"glass": _material(Color(0.25, 0.4, 0.5), 0.2, 0.6),
		"pad": _material(Color(0.3, 0.31, 0.32), 0.95, 0.05),
	}
	var levels := heights()
	var h := half()
	for i in levels.size():
		var node := Node3D.new()
		node.name = "Level%d" % i
		add_child(node)
		_levels.append(node)
	# Ouvertures des garde-corps : arrivées d'escalier, passerelle, rampe.
	_gap(0, Rect2(RAMP_TO_X - 0.2, h.y - 1.0, 3.0, 2.0))
	var bridge := _bridge_ends()
	if not bridge.is_empty():
		_open_edge(bridge[0])
	if is_inside_tree():
		for point in open_edges:
			var local := to_local(point)
			_open_edge(_edge_point(Vector2(local.x, local.z)))
	_build_legs()
	for i in levels.size():
		_build_deck(i)
	for k in levels.size() - 1:
		_build_stair(k)
	_build_access()
	if not bridge.is_empty():
		_build_bridge(bridge[0], bridge[1])
	_build_equipment()
	if heliport:
		_build_heliport(_levels[_levels.size() - 1])
	if not Engine.is_editor_hint():
		_build_lights()


## Équipement des ponts (une sous-classe le remplace).
func _build_equipment() -> void:
	_build_wells(_levels[0], LEVELS[0])
	_build_process(_levels[1], LEVELS[1])
	_build_power(_levels[2], LEVELS[2])
	_build_living(_levels[3], LEVELS[3])
	_build_top(_levels[4], LEVELS[4])


## Jambes (x, z locaux) et couloirs (z) des escaliers, le long du bord nord.
func legs() -> Array[Vector2]:
	return LEGS


func stair_lanes() -> Array[float]:
	var h := half()
	return [-h.y + 2.2, -h.y + 4.8]


## Coins du pont, dans l'ordre.
func _corners() -> Array[Vector2]:
	var h := half()
	return [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]


# --- Structure --------------------------------------------------------------------

func _build_legs() -> void:
	var levels := heights()
	var body := _body("Legs", LAYER_SOLID)
	for leg in legs():
		_cyl(self, "leg", Vector3(leg.x, -3.0, leg.y), Vector3(leg.x, levels[0] - SLAB, leg.y), LEG_RADIUS, 14)
		_cyl(self, "yellow", Vector3(leg.x, -0.6, leg.y), Vector3(leg.x, 3.0, leg.y), LEG_RADIUS + 0.05, 14)
		_cyl_shape(body, Vector3(leg.x, (levels[0] - 3.0) * 0.5, leg.y), LEG_RADIUS, levels[0] + 3.0)
		# Poteaux entre les ponts.
		for i in levels.size() - 1:
			_cyl(_levels[i + 1], "steel", Vector3(leg.x, levels[i], leg.y), Vector3(leg.x, levels[i + 1] - SLAB, leg.y), 0.7, 10)
			_cyl_shape(body, Vector3(leg.x, (levels[i] + levels[i + 1]) * 0.5, leg.y), 0.7, levels[i + 1] - levels[i])
	# Croix de Saint-André entre les jambes voisines du pourtour, sous le
	# pont inférieur.
	var outer: Array[Vector2] = []
	var reach := Vector2.ZERO
	for leg in legs():
		reach = Vector2(maxf(reach.x, absf(leg.x)), maxf(reach.y, absf(leg.y)))
	for leg in legs():
		if is_equal_approx(absf(leg.x), reach.x) or is_equal_approx(absf(leg.y), reach.y):
			outer.append(leg)
	for a in outer:
		for b in outer:
			if a >= b:
				continue
			var same_side := (is_equal_approx(a.x, b.x) and is_equal_approx(absf(a.x), reach.x)) or (is_equal_approx(a.y, b.y) and is_equal_approx(absf(a.y), reach.y))
			if not same_side:
				continue
			# Voisines : aucune autre jambe du pourtour entre elles.
			var between := outer.any(func(c: Vector2) -> bool: return c != a and c != b and absf(c.distance_to(a) + c.distance_to(b) - a.distance_to(b)) < 0.01)
			if between:
				continue
			_beam(self, "leg", Vector3(a.x, 1.5, a.y), Vector3(b.x, levels[0] - 1.0, b.y), 0.45)
			_beam(self, "leg", Vector3(a.x, levels[0] - 1.0, a.y), Vector3(b.x, 1.5, b.y), 0.45)
			_beam(self, "leg", Vector3(a.x, 1.5, a.y), Vector3(b.x, 1.5, b.y), 0.5)


## Trous d'un pont : arrivée de l'escalier du dessous.
func _holes(level: int) -> Array[Rect2]:
	if level == 0:
		return []
	var lane := stair_lanes()[(level - 1) % 2]
	return [Rect2(-STAIR_X, lane - STAIR_WIDTH * 0.5, 2.0 * STAIR_X, STAIR_WIDTH)]


func _build_deck(level: int) -> void:
	var y := heights()[level]
	var h := half()
	var node := _levels[level]
	var body := _body("Floor%d" % level, LAYER_FLOOR)
	_floors.append(body)
	var area := Rect2(-h.x, -h.y, 2.0 * h.x, 2.0 * h.y)
	for rect in RequinModel.split(area, _holes(level)):
		var center := Vector3(rect.get_center().x, y - SLAB * 0.5, rect.get_center().y)
		_shape(body, center, Vector3(rect.size.x, SLAB, rect.size.y))
		_box(node, _deck_material(level), center, Vector3(rect.size.x, SLAB, rect.size.y))
	# Poutres de rive ; garde-corps : pourtour (sauf ouvertures), bords des
	# trous.
	var corners := _corners()
	var rails := _body("Rails%d" % level, LAYER_SOLID)
	for side in 4:
		var a := corners[side]
		var b := corners[(side + 1) % 4]
		_beam(node, "steel", Vector3(a.x, y - SLAB - 0.4, a.y), Vector3(b.x, y - SLAB - 0.4, b.y), 0.8)
		_rail_line(node, rails, level, a, b, y)
	for hole in _holes(level):
		# Côté sud du trou (vers le pont) et bout bas de la rampe.
		var low_x := -STAIR_X if (level - 1) % 2 == 0 else STAIR_X
		_rail_line(node, rails, -1, Vector2(hole.position.x, hole.end.y), Vector2(hole.end.x, hole.end.y), y)
		_rail_line(node, rails, -1, Vector2(low_x, hole.position.y), Vector2(low_x, hole.end.y), y)


func _deck_material(_level: int) -> String:
	return "grating"


## Garde-corps de `a` à `b` (x, z) à la hauteur `y`, par tronçons de 2 m,
## sauf dans les ouvertures du pont `level`.
func _rail_line(node: Node3D, rails: StaticBody3D, level: int, a: Vector2, b: Vector2, y: float) -> void:
	var count := ceili(a.distance_to(b) / 2.0)
	for k in count:
		var p := a.lerp(b, float(k) / count)
		var q := a.lerp(b, float(k + 1) / count)
		var m := (p + q) * 0.5
		var skipped := false
		for gap: Rect2 in _gaps.get(level, []):
			if gap.has_point(m):
				skipped = true
		if skipped:
			continue
		_beam(node, "yellow", Vector3(p.x, y + RAIL, p.y), Vector3(q.x, y + RAIL, q.y), 0.06)
		_beam(node, "yellow", Vector3(p.x, y + 0.55, p.y), Vector3(q.x, y + 0.55, q.y), 0.05)
		_beam(node, "yellow", Vector3(p.x, y, p.y), Vector3(p.x, y + RAIL, p.y), 0.05)
		_shape(rails, Vector3(m.x, y + RAIL * 0.5, m.y), Vector3(maxf(absf(q.x - p.x), 0.1), RAIL, maxf(absf(q.y - p.y), 0.1)))


func _gap(level: int, rect: Rect2) -> void:
	if not _gaps.has(level):
		_gaps[level] = []
	(_gaps[level] as Array).append(rect)


## Rampe du pont `k` au pont `k + 1`, le long du bord nord ; sens alterné.
func _build_stair(k: int) -> void:
	var y0 := heights()[k]
	var y1 := heights()[k + 1]
	var lane := stair_lanes()[k % 2]
	var dir := 1.0 if k % 2 == 0 else -1.0
	var run := 2.0 * STAIR_X
	var rise := y1 - y0
	var slope := atan2(rise, run)
	var body := _body("Stair%d" % k, LAYER_FLOOR)
	var center := Vector3(0.0, (y0 + y1) * 0.5 - 0.15, lane)
	var size := Vector3(run / cos(slope) + 0.3, 0.3, STAIR_WIDTH)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = Transform3D(Basis(Vector3.BACK, slope * dir), center)
	body.add_child(shape)
	var node := _levels[k + 1]
	var steps := 20
	for s in steps:
		var x := lerpf(-STAIR_X * dir, STAIR_X * dir, (s + 0.5) / steps)
		_box(node, "steel", Vector3(x, y0 + rise * (s + 0.5) / steps - 0.1, lane), Vector3(run / steps + 0.02, 0.2, STAIR_WIDTH))
	for side: float in [-1.0, 1.0]:
		var z := lane + side * STAIR_WIDTH * 0.5
		_beam(node, "yellow", Vector3(-STAIR_X * dir, y0 + RAIL, z), Vector3(STAIR_X * dir, y1 + RAIL, z), 0.05)


## Appontement au sud et rampe jusqu'au pont inférieur.
func _build_access() -> void:
	var node := _levels[0]
	var bottom := heights()[0]
	var h := half()
	var p := Rect2(PONTOON.position.x, h.y + 0.5, PONTOON.size.x, PONTOON.size.y)
	var ramp_z := h.y + 1.7
	var body := _body("Access", LAYER_FLOOR)
	_shape(body, Vector3(p.get_center().x, PONTOON_Y - 0.25, p.get_center().y), Vector3(p.size.x, 0.5, p.size.y))
	_box(self, "grating", Vector3(p.get_center().x, PONTOON_Y - 0.25, p.get_center().y), Vector3(p.size.x, 0.5, p.size.y))
	for dx: float in [-1.8, 1.8]:
		_box(self, "orange", Vector3(p.get_center().x + dx, (PONTOON_Y - 0.5) * 0.5 - 0.2, p.get_center().y), Vector3(1.6, PONTOON_Y + 0.1, p.size.y - 0.8))
	var rise := bottom - PONTOON_Y
	var run := RAMP_TO_X - RAMP_FROM_X
	var slope := atan2(rise, run)
	var center := Vector3((RAMP_FROM_X + RAMP_TO_X) * 0.5, (PONTOON_Y + bottom) * 0.5 - 0.15, ramp_z)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(run / cos(slope) + 0.3, 0.3, STAIR_WIDTH)
	shape.shape = box
	shape.transform = Transform3D(Basis(Vector3.BACK, slope), center)
	body.add_child(shape)
	_box(self, "steel", center, box.size, Basis(Vector3.BACK, slope))
	# Palier contre le bord du pont.
	var landing_depth := ramp_z + STAIR_WIDTH * 0.5 - h.y + 0.5
	var landing := Vector3(RAMP_TO_X + 1.25, bottom - 0.15, h.y - 0.5 + landing_depth * 0.5)
	_shape(body, landing, Vector3(2.5, 0.3, landing_depth))
	_box(node, "grating", landing, Vector3(2.5, 0.3, landing_depth))
	_beam(self, "yellow", Vector3(RAMP_FROM_X, PONTOON_Y + RAIL, ramp_z + STAIR_WIDTH * 0.5), Vector3(RAMP_TO_X, bottom + RAIL, ramp_z + STAIR_WIDTH * 0.5), 0.05)
	# Poteaux sous la rampe.
	for t: float in [0.35, 0.7]:
		var x := lerpf(RAMP_FROM_X, RAMP_TO_X, t)
		_beam(self, "steel", Vector3(x, -1.0, ramp_z), Vector3(x, lerpf(PONTOON_Y, bottom, t) - 0.3, ramp_z), 0.25)


## Passerelle : point de départ sur le bord qui fait face à `bridge_to`, et
## point d'arrivée (x, z locaux) ; vide sans passerelle.
func _bridge_ends() -> Array[Vector2]:
	if bridge_to == Vector3.INF or not is_inside_tree():
		return []
	var target := to_local(bridge_to)
	var flat := Vector2(target.x, target.z)
	return [_edge_point(flat), flat]


## Demi-dimensions (x, z) et hauteurs des ponts ; une sous-classe
## (`PrometheusPad`) les redéfinit.
func half() -> Vector2:
	return Vector2(HALF, HALF)


func heights() -> Array[float]:
	return LEVELS


## Point du bord le plus proche dans la direction de `toward` (x, z locaux),
## à la même coordonnée transversale.
func _edge_point(toward: Vector2) -> Vector2:
	var h := half()
	if absf(toward.x) / h.x >= absf(toward.y) / h.y:
		return Vector2(signf(toward.x) * h.x, clampf(toward.y, -h.y + 2.0, h.y - 2.0))
	return Vector2(clampf(toward.x, -h.x + 2.0, h.x - 2.0), signf(toward.y) * h.y)


## Ouverture du garde-corps du pont principal en `edge` (sur un bord).
func _open_edge(edge: Vector2) -> void:
	var half := BRIDGE_WIDTH * 0.5 + 0.1
	if absf(edge.x) >= half().x - 0.01:
		_gap(1, Rect2(edge.x - 1.0, edge.y - half, 2.0, 2.0 * half))
	else:
		_gap(1, Rect2(edge.x - half, edge.y - 1.0, 2.0 * half, 2.0))


## Passerelle en treillis de `from` (sur notre bord) à `to` (bord voisin),
## au pont principal ; piles en mer tous les `PIER_STEP` m au plus.
func _build_bridge(from: Vector2, to: Vector2) -> void:
	var node := _levels[1]
	var y := heights()[1]
	var dir := (to - from).normalized()
	var side := Vector2(-dir.y, dir.x)
	var length := from.distance_to(to)
	var mid := (from + to) * 0.5
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
	var body := _body("Bridge", LAYER_FLOOR)
	var deck := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(BRIDGE_WIDTH, SLAB, length + 0.4)
	deck.shape = slab
	deck.transform = Transform3D(basis, Vector3(mid.x, y - SLAB * 0.5, mid.y))
	body.add_child(deck)
	_box(node, "grating", Vector3(mid.x, y - SLAB * 0.5, mid.y), Vector3(BRIDGE_WIDTH, SLAB, length + 0.4), basis)
	var rails := _body("BridgeRails", LAYER_SOLID)
	var panels := maxi(2, ceili(length / 7.0))
	for k: float in [-1.0, 1.0]:
		var a := from + side * k * BRIDGE_WIDTH * 0.5
		var b := to + side * k * BRIDGE_WIDTH * 0.5
		var a3 := Vector3(a.x, 0.0, a.y)
		var b3 := Vector3(b.x, 0.0, b.y)
		_beam(node, "steel", a3 + Vector3.UP * (y - 2.5), b3 + Vector3.UP * (y - 2.5), 0.3)
		_beam(node, "steel", a3 + Vector3.UP * (y + RAIL + 0.2), b3 + Vector3.UP * (y + RAIL + 0.2), 0.22)
		_beam(node, "yellow", a3 + Vector3.UP * (y + 0.55), b3 + Vector3.UP * (y + 0.55), 0.04)
		var rail := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.1, RAIL, length)
		rail.shape = box
		rail.transform = Transform3D(basis, (a3 + b3) * 0.5 + Vector3.UP * (y + RAIL * 0.5))
		rails.add_child(rail)
		for n in panels + 1:
			var p := a3.lerp(b3, float(n) / panels)
			_beam(node, "steel", p + Vector3.UP * (y - 2.5), p + Vector3.UP * (y + RAIL + 0.2), 0.2)
			if n < panels:
				var q := a3.lerp(b3, float(n + 1) / panels)
				_beam(node, "steel", p + Vector3.UP * (y - 2.5), q + Vector3.UP * (y - SLAB), 0.15)
	# Piles : deux poteaux et une entretoise, de la mer au bas du treillis.
	var piers := floori(length / PIER_STEP)
	var legs := _body("BridgePiers", LAYER_SOLID)
	for n in range(1, piers + 1):
		var at := from.lerp(to, float(n) / (piers + 1))
		for k: float in [-1.0, 1.0]:
			var foot := at + side * k * (BRIDGE_WIDTH * 0.5 + 0.4)
			_cyl(self, "leg", Vector3(foot.x, -3.0, foot.y), Vector3(foot.x, y - 2.5, foot.y), 0.6, 10)
			_cyl(self, "yellow", Vector3(foot.x, -0.6, foot.y), Vector3(foot.x, 2.0, foot.y), 0.65, 10)
			_cyl_shape(legs, Vector3(foot.x, (y - 5.5) * 0.5, foot.y), 0.6, y - 2.5 + 3.0)
		var l := at - side * (BRIDGE_WIDTH * 0.5 + 0.4)
		var r := at + side * (BRIDGE_WIDTH * 0.5 + 0.4)
		_beam(self, "leg", Vector3(l.x, 2.5, l.y), Vector3(r.x, y - 3.0, r.y), 0.3)
		_beam(self, "leg", Vector3(r.x, 2.5, r.y), Vector3(l.x, y - 3.0, l.y), 0.3)


# --- Équipements -----------------------------------------------------------------

func _build_wells(node: Node3D, y: float) -> void:
	var body := _body("Wells", LAYER_SOLID)
	# Têtes de puits (arbres de Noël) en grille, pompes.
	for i in 3:
		for j in 3:
			var at := Vector3(-12.0 + i * 8.0, y, -6.0 + j * 8.0)
			_cyl(node, "red", at, at + Vector3(0, 2.2, 0), 0.45, 10)
			_cyl(node, "steel", at + Vector3(-0.9, 1.2, 0), at + Vector3(0.9, 1.2, 0), 0.25, 8)
			_cyl(node, "yellow", at + Vector3(0, 2.2, 0), at + Vector3(0, 2.5, 0), 0.6, 10)
			_cyl_shape(body, at + Vector3(0, 1.25, 0), 0.7, 2.5)
	for k in 3:
		var at := Vector3(16.0, y, -10.0 + k * 9.0)
		_box(node, "blue", at + Vector3(0, 1.0, 0), Vector3(4.0, 2.0, 2.4))
		_cyl(node, "pipe", at + Vector3(-2.0, 1.0, 0), at + Vector3(-6.0, 1.0, 0), 0.3, 8)
		_shape(body, at + Vector3(0, 1.0, 0), Vector3(4.0, 2.0, 2.4))


func _build_process(node: Node3D, y: float) -> void:
	var body := _body("Process", LAYER_SOLID)
	# Séparateurs horizontaux sur berceaux.
	for k in 3:
		var z := -8.0 + k * 9.0
		_cyl(node, "white", Vector3(-14.0, y + 2.0, z), Vector3(2.0, y + 2.0, z), 1.6, 16)
		for x: float in [-11.0, -1.0]:
			_box(node, "steel", Vector3(x, y + 0.4, z), Vector3(0.6, 0.8, 2.6))
		_shape(body, Vector3(-6.0, y + 1.8, z), Vector3(16.0, 3.6, 3.2))
	# Rack de tuyauterie est-ouest au sud, colonnes vers l'est.
	for x in range(-24, 25, 6):
		_beam(node, "steel", Vector3(x, y, 22.0), Vector3(x, y + 4.0, 22.0), 0.3)
	for h: float in [3.0, 3.8]:
		for dz: float in [-0.6, 0.0, 0.6]:
			_cyl(node, "pipe" if dz != 0.0 else "green", Vector3(-24.0, y + h, 22.0 + dz), Vector3(24.0, y + h, 22.0 + dz), 0.22, 8)
	for k in 2:
		var at := Vector3(14.0 + k * 6.0, y, -6.0)
		_cyl(node, "white", at, at + Vector3(0, 9.0, 0), 1.3, 14)
		_cyl_shape(body, at + Vector3(0, 4.5, 0), 1.3, 9.0)


func _build_power(node: Node3D, y: float) -> void:
	var body := _body("Power", LAYER_SOLID)
	# Deux turbogénérateurs en caisson, cheminées.
	for k in 2:
		var at := Vector3(-12.0 + k * 16.0, y, -4.0)
		_box(node, "green", at + Vector3(0, 2.5, 0), Vector3(12.0, 5.0, 6.0))
		_box(node, "dark", at + Vector3(0, 2.5, 3.02), Vector3(10.0, 3.0, 0.05))
		_cyl(node, "steel", at + Vector3(4.0, 5.0, 0), at + Vector3(4.0, 15.0, 0), 0.8, 12)
		_shape(body, at + Vector3(0, 2.5, 0), Vector3(12.0, 5.0, 6.0))
	# Ateliers en conteneurs.
	for k in 3:
		var at := Vector3(-18.0 + k * 9.0, y, 16.0)
		_box(node, ["blue", "orange", "red"][k], at + Vector3(0, 1.3, 0), Vector3(6.0, 2.6, 2.5))
		_box(node, "dark", at + Vector3(0, 1.1, 1.27), Vector3(1.0, 2.1, 0.05))
		_shape(body, at + Vector3(0, 1.3, 0), Vector3(6.0, 2.6, 2.5))


func _build_living(node: Node3D, y: float) -> void:
	var body := _body("Living", LAYER_SOLID)
	# Modules d'habitation en deux rangées, réfectoire vitré.
	for row in 2:
		for k in 4:
			var at := Vector3(-18.0 + k * 9.0, y, -6.0 + row * 12.0)
			_box(node, "white", at + Vector3(0, 1.5, 0), Vector3(7.5, 3.0, 4.0))
			for wx: float in [-2.0, 2.0]:
				_box(node, "glass", at + Vector3(wx, 1.8, 2.02 * (1.0 if row == 1 else -1.0)), Vector3(1.0, 0.8, 0.05))
			_box(node, "dark", at + Vector3(0, 1.1, 2.02 * (-1.0 if row == 1 else 1.0)), Vector3(1.0, 2.1, 0.05))
			_shape(body, at + Vector3(0, 1.5, 0), Vector3(7.5, 3.0, 4.0))
	_box(node, "white", Vector3(18.0, y + 1.6, 18.0), Vector3(10.0, 3.2, 7.0))
	_box(node, "glass", Vector3(18.0, y + 1.8, 14.48), Vector3(8.0, 1.4, 0.05))
	_shape(body, Vector3(18.0, y + 1.6, 18.0), Vector3(10.0, 3.2, 7.0))


func _build_top(node: Node3D, y: float) -> void:
	var body := _body("Top", LAYER_SOLID)
	# Hélipont peint au sud-ouest (sans hélipont surélevé).
	if not heliport:
		_paint_pad(node, Vector3(-12.0, y + 0.01, 12.0), 22.0, 8.0)
	# Grue sur piédestal, flèche au repos ; mât radio.
	var crane := Vector3(16.0, y, 14.0)
	_cyl(node, "yellow", crane, crane + Vector3(0, 6.0, 0), 1.2, 14)
	_box(node, "yellow", crane + Vector3(0, 7.0, 0), Vector3(3.0, 2.0, 3.0))
	_beam(node, "yellow", crane + Vector3(0, 7.0, 0), crane + Vector3(-14.0, 14.0, -10.0), 0.6)
	_cyl_shape(body, crane + Vector3(0, 3.0, 0), 1.2, 6.0)
	var mast := Vector3(18.0, y, -14.0)
	for leg: Vector2 in [Vector2(-1.5, -1.5), Vector2(1.5, -1.5), Vector2(0, 1.5)]:
		_beam(node, "red", mast + Vector3(leg.x, 0, leg.y), mast + Vector3(0, 22.0, 0), 0.2)
	_box(node, "white", mast + Vector3(0, 16.0, 0), Vector3(1.2, 1.2, 0.3))
	_shape(body, mast + Vector3(0, 2.0, 0), Vector3(3.2, 4.0, 3.2))
	# Locaux techniques.
	_box(node, "blue", Vector3(14.0, y + 1.5, -4.0), Vector3(8.0, 3.0, 5.0))
	_shape(body, Vector3(14.0, y + 1.5, -4.0), Vector3(8.0, 3.0, 5.0))


## Aire peinte : carré vert de côté `size`, cercle jaune de rayon `radius`,
## H blanc.
func _paint_pad(node: Node3D, pad: Vector3, size: float, radius: float) -> void:
	_box(node, "heli", pad, Vector3(size, 0.02, size))
	var segments := 28
	for k in segments:
		var a0 := TAU * k / segments
		var a1 := TAU * (k + 1) / segments
		_beam(node, "yellow", pad + Vector3(cos(a0), 0, sin(a0)) * radius, pad + Vector3(cos(a1), 0, sin(a1)) * radius, 0.4)
	for dx: float in [-2.0, 2.0]:
		_box(node, "white", pad + Vector3(dx, 0.01, 0), Vector3(0.7, 0.02, 5.6))
	_box(node, "white", pad + Vector3(0, 0.01, 0), Vector3(4.0, 0.02, 0.7))


## Hélipont surélevé : dalle en porte-à-faux, jambes de force jusqu'au pont
## de vie, poteaux sur le pont supérieur, filet de sécurité incliné et
## garde-corps invisibles (sauf à l'arrivée de l'escalier), feux verts de
## périmètre, manche à air, escalier depuis le pont supérieur.
func _build_heliport(node: Node3D) -> void:
	var top := heights()[heights().size() - 1]
	var below := heights()[heights().size() - 2]
	var h := half()
	var y := HELIPORT_Y
	var r := HELIPORT
	var lamp := _material(Color(0.2, 1.0, 0.3), 0.4, 0.0)
	lamp.emission_enabled = true
	lamp.emission = Color(0.2, 1.0, 0.3)
	lamp.emission_energy_multiplier = 3.0
	_materials["lamp_green"] = lamp
	# Dalle : avec le sol du pont supérieur (même coupe).
	var floor_body := _floors[_floors.size() - 1]
	var center := Vector3(r.get_center().x, y - SLAB * 0.5, r.get_center().y)
	_shape(floor_body, center, Vector3(r.size.x, SLAB, r.size.y))
	_box(node, "heli", center, Vector3(r.size.x, SLAB, r.size.y))
	_box(node, "steel", center - Vector3(0, SLAB * 0.5 + 0.4, 0), Vector3(r.size.x - 0.6, 0.8, r.size.y - 0.6))
	var mid := Vector3(center.x, y + 0.01, center.z)
	_paint_pad(node, mid, r.size.x - 2.0, 8.5)
	# Bordure blanche, filet, feux, garde-corps invisibles.
	var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var rails := _body("HeliportRails", LAYER_SOLID)
	var arrival := Rect2(r.position.x - 0.5, HELIPORT_STAIR_Z - STAIR_WIDTH * 0.5, 1.0, STAIR_WIDTH)
	for side in 4:
		var a := corners[side]
		var b := corners[(side + 1) % 4]
		var inward := (r.get_center() - (a + b) * 0.5).normalized()
		var outward := -inward
		_beam(node, "white", Vector3(a.x + inward.x * 0.5, y + 0.015, a.y + inward.y * 0.5), Vector3(b.x + inward.x * 0.5, y + 0.015, b.y + inward.y * 0.5), 0.3)
		var count := ceili(a.distance_to(b) / 2.0)
		for k in count:
			var p0 := a.lerp(b, float(k) / count)
			var p1 := a.lerp(b, float(k + 1) / count)
			var m := (p0 + p1) * 0.5
			_box(node, "lamp_green", Vector3(p0.x + inward.x * 0.2, y + 0.08, p0.y + inward.y * 0.2), Vector3(0.2, 0.12, 0.2))
			if arrival.has_point(m):
				continue
			var net := m + outward * 0.75
			_box(node, "dark", Vector3(net.x, y - 0.15, net.y), Vector3(1.5, 0.03, p0.distance_to(p1)), Basis(Vector3.UP, atan2(p1.x - p0.x, p1.y - p0.y)) * Basis(Vector3.BACK, 0.17))
			_shape(rails, Vector3(m.x, y + RAIL * 0.5, m.y), Vector3(maxf(absf(p1.x - p0.x), 0.1), RAIL, maxf(absf(p1.y - p0.y), 0.1)))
	# Poteaux sur le pont supérieur, jambes de force jusqu'au bord du pont de
	# vie sous le porte-à-faux.
	var posts := _body("HeliportPosts", LAYER_SOLID)
	for x: float in [r.position.x + 1.0, r.get_center().x, r.end.x - 1.0]:
		var foot := Vector3(x, top, h.y - 1.0)
		_cyl(node, "steel", foot, Vector3(x, y - SLAB - 0.8, h.y - 1.0), 0.35, 8)
		_cyl_shape(posts, Vector3(x, (top + y) * 0.5, h.y - 1.0), 0.35, y - top)
		_beam(node, "steel", Vector3(x, below + 1.0, h.y), Vector3(x, y - SLAB - 0.8, r.end.y - 1.0), 0.45)
		_beam(node, "steel", Vector3(x, y - SLAB - 0.8, r.position.y + 0.5), Vector3(x, y - SLAB - 0.8, r.end.y - 0.5), 0.6)
	# Manche à air, au coin nord-est.
	var pole := Vector3(r.end.x - 1.0, y, r.end.y - 1.0)
	_beam(node, "white", pole, pole + Vector3.UP * 4.0, 0.08)
	_cyl(node, "orange", pole + Vector3(0.1, 3.9, 0), pole + Vector3(2.3, 3.6, 0.3), 0.32, 8)
	# Escalier depuis le pont supérieur, vers l'est.
	var body := _body("HeliportStair", LAYER_FLOOR)
	var run := r.position.x - HELIPORT_STAIR_FROM_X
	var rise := y - top
	var slope := atan2(rise, run)
	var stair_center := Vector3((HELIPORT_STAIR_FROM_X + r.position.x) * 0.5, (top + y) * 0.5 - 0.15, HELIPORT_STAIR_Z)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(run / cos(slope) + 0.3, 0.3, STAIR_WIDTH)
	shape.shape = box
	shape.transform = Transform3D(Basis(Vector3.BACK, slope), stair_center)
	body.add_child(shape)
	var steps := 14
	for s in steps:
		var t := (s + 0.5) / steps
		_box(node, "steel", Vector3(lerpf(HELIPORT_STAIR_FROM_X, r.position.x, t), top + rise * t - 0.1, HELIPORT_STAIR_Z), Vector3(run / steps + 0.02, 0.2, STAIR_WIDTH))
	for side: float in [-1.0, 1.0]:
		var z := HELIPORT_STAIR_Z + side * STAIR_WIDTH * 0.5
		_beam(node, "yellow", Vector3(HELIPORT_STAIR_FROM_X, top + RAIL, z), Vector3(r.position.x, y + RAIL, z), 0.05)
		_beam(node, "yellow", Vector3(r.position.x - 1.0, top, z), Vector3(r.position.x - 1.0, y - 0.5, z), 0.12)


func _build_lights() -> void:
	var h := half()
	var levels := heights()
	for i in levels.size():
		for at: Vector2 in [Vector2(-0.5, -0.33), Vector2(0.5, -0.33), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]:
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.9, 0.7)
			light.light_energy = 0.9
			light.omni_range = 14.0
			light.position = Vector3(at.x * h.x, levels[i] + 6.0, at.y * h.y)
			_levels[i].add_child(light)


# --- Coupe -----------------------------------------------------------------------

## Pont où se trouve `point` (monde), -1 : pas sur la plateforme.
func level_at(point: Vector3) -> int:
	var local := to_local(point)
	var h := half()
	var levels := heights()
	if heliport and local.y > HELIPORT_Y - 0.6 and HELIPORT.grow(0.5).has_point(Vector2(local.x, local.z)):
		return levels.size() - 1
	if absf(local.x) > h.x + 0.5 or absf(local.z) > h.y + 0.5:
		return -1
	for i in range(levels.size() - 1, -1, -1):
		if local.y > levels[i] - 0.6:
			return i
	return -1


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var level := -1
	var chosen := false
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		var here := level_at(unit.global_position)
		if here < 0:
			continue
		var selected := unit in SelectionManager.selected
		if selected and not chosen:
			chosen = true
			level = here
		elif selected == chosen:
			level = maxi(level, here)
	# Vue subjective : la plateforme reste entière.
	_apply_cut(-1 if OcclusionFader.first_person else level)


## Ponts au-dessus de `level` effacés (-1 : tout affiché).
func _apply_cut(level: int) -> void:
	if level == _cut:
		return
	_cut = level
	for i in _levels.size():
		var hidden := level >= 0 and i > level
		_levels[i].visible = not hidden
		_floors[i].set_meta(OcclusionFader.FADED_META, hidden)


# --- Outils ---------------------------------------------------------------------

func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _body(body_name: String, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	add_child(body)
	return body


func _shape(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = center
	body.add_child(shape)


func _cyl_shape(body: StaticBody3D, center: Vector3, radius: float, height: float) -> void:
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = height
	shape.shape = cylinder
	shape.position = center
	body.add_child(shape)


func _box(parent: Node3D, material: String, center: Vector3, size: Vector3, basis: Basis = Basis()) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = cube
	instance.material_override = _materials[material]
	instance.transform = Transform3D(basis, center)
	parent.add_child(instance)


func _beam(parent: Node3D, material: String, a: Vector3, b: Vector3, width: float) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var dir := (b - a) / length
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	var basis := Basis.looking_at(dir, up)
	_box(parent, material, (a + b) * 0.5, Vector3(width, width, length), basis)


func _cyl(parent: Node3D, material: String, a: Vector3, b: Vector3, radius: float, sides: int) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = sides
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _materials[material]
	var dir := (b - a) / length
	var side := dir.cross(Vector3.FORWARD if absf(dir.z) < 0.95 else Vector3.RIGHT).normalized()
	var basis := Basis(side, dir, side.cross(dir))
	instance.transform = Transform3D(basis, (a + b) * 0.5)
	parent.add_child(instance)

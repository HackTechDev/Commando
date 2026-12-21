@tool
class_name ShipInterior
extends FacetModel
## Base des aménagements de vaisseaux construits en code (`PelicanInterior`,
## `SerenityInterior`) : cloisons percées de portes, garde-corps, consoles,
## sièges, étagères. Le visible est réuni par pont (`_finish`) dans deux
## nœuds, `<pont>` et `<pont>Tops` : les hauts de cloisons, plafonds et
## enseignes, retirés en vue de dessus. Les volumes solides sont relevés dans
## `solids` et `slopes`, dont le vaisseau fait ses collisions.

const RAIL := 1.1
## Cloisons : épaisseur, hauteur gardée en vue de dessus, portes.
const WALL := 0.2
const CUT := 1.1
const DOOR := Vector2(1.8, 2.3)

var solids: Array[AABB] = []
## Escaliers et garde-corps inclinés : [centre, taille, inclinaison].
var slopes: Array[Array] = []

## Pièces du dessus (hauts de cloisons, plafonds) : [matériau, centre, taille],
## ou [matériau, début, fin, rayon] pour une pièce ronde.
var _tops: Array[Array] = []
var _signs: Array[Array] = []


## Réunit ce qui vient d'être construit dans `node_name` et `node_name`Tops.
func _finish(node_name: String) -> void:
	var node := Node3D.new()
	node.name = node_name
	add_child(node)
	_commit("Mesh", node)
	var tops := Node3D.new()
	tops.name = node_name + "Tops"
	add_child(tops)
	for top in _tops:
		if top.size() == 4:
			_cylinder(top[0], top[1], top[2], top[3], 24)
		else:
			_box(top[0], top[1], top[2])
	_tops.clear()
	_commit("Mesh", tops)
	for text in _signs:
		var label := Label3D.new()
		label.text = text[0]
		label.font_size = 48
		label.pixel_size = 0.004
		label.outline_size = 0
		label.double_sided = false
		label.modulate = Color(0.95, 0.75, 0.35)
		label.position = text[1]
		label.rotation.y = text[2]
		tops.add_child(label)
	_signs.clear()


# --- Outils -----------------------------------------------------------------

## Pavé posé sur `base` (milieu du dessous) ; solide si `solid`.
func _put(key: StringName, base: Vector3, size: Vector3, solid: bool = false) -> void:
	var center := base + Vector3(0.0, size.y * 0.5, 0.0)
	_box(key, center, size)
	if solid:
		_solid(center, size)


func _solid(center: Vector3, size: Vector3) -> void:
	solids.append(AABB(center - size * 0.5, size))


func _top(key: StringName, center: Vector3, size: Vector3) -> void:
	_tops.append([key, center, size])


func _top_round(key: StringName, from: Vector3, to: Vector3, radius: float) -> void:
	_tops.append([key, from, to, radius])


## Cloison droite de `a` à `b` (x, z) sur le sol `y`, percée de portes
## (distances depuis `a`). Le bas reste visible en vue de dessus.
func _wall(y: float, a: Vector2, b: Vector2, height: float, doors: Array = [], key: StringName = &"wall") -> void:
	var length := a.distance_to(b)
	var along := (b - a) / length
	var from := 0.0
	var stops := doors.duplicate()
	stops.sort()
	for door: float in stops:
		_panel(y, a + along * from, a + along * (door - DOOR.x * 0.5), 0.0, height, key)
		_panel(y, a + along * (door - DOOR.x * 0.5), a + along * (door + DOOR.x * 0.5), DOOR.y, height, key)
		# Encadrement orange, veilleuse au-dessus.
		for side: float in [-1.0, 1.0]:
			var jamb := a + along * (door + side * DOOR.x * 0.5)
			_put(&"orange", Vector3(jamb.x, y, jamb.y), Vector3(0.12, CUT, 0.12) + _across(along) * 0.2)
			_top(&"orange", Vector3(jamb.x, y + (CUT + DOOR.y) * 0.5, jamb.y), Vector3(0.12, DOOR.y - CUT, 0.12) + _across(along) * 0.2)
		var head := a + along * door
		_top(&"orange", Vector3(head.x, y + DOOR.y, head.y), Vector3(absf(along.x), 0.0, absf(along.y)) * DOOR.x + Vector3(0.12, 0.12, 0.12) + _across(along) * 0.2)
		_top(&"lamp", Vector3(head.x, y + DOOR.y + 0.25, head.y), Vector3(absf(along.x), 0.0, absf(along.y)) * 0.5 + Vector3(0.1, 0.08, 0.1) + _across(along) * 0.18)
		from = door + DOOR.x * 0.5
	_panel(y, a + along * from, b, 0.0, height, key)


static func _across(along: Vector2) -> Vector3:
	return Vector3(absf(along.y), 0.0, absf(along.x))


func _panel(y: float, a: Vector2, b: Vector2, low: float, high: float, key: StringName) -> void:
	if a.distance_to(b) < 0.01 or high <= low:
		return
	var middle := (a + b) * 0.5
	var size := Vector3(maxf(absf(b.x - a.x), WALL), 0.0, maxf(absf(b.y - a.y), WALL))
	_solid(Vector3(middle.x, y + (low + high) * 0.5, middle.y), size + Vector3(0.0, high - low, 0.0))
	if low < CUT:
		_box(key, Vector3(middle.x, y + (low + CUT) * 0.5, middle.y), size + Vector3(0.0, CUT - low, 0.0))
		# Plinthe et lisse de protection.
		_box(&"dark", Vector3(middle.x, y + low + 0.08, middle.y), size + Vector3(0.04, 0.16, 0.04))
	var from := maxf(low, CUT)
	_top(key, Vector3(middle.x, y + (from + high) * 0.5, middle.y), size + Vector3(0.0, high - from, 0.0))


func _sign(text: String, at: Vector3, yaw: float) -> void:
	_signs.append([text, at, yaw])


## Garde-corps droit : lisses, montants, et volume solide.
func _rail(a: Vector3, b: Vector3) -> void:
	var length := a.distance_to(b)
	var dir := (b - a) / length
	for h: float in [0.55, RAIL]:
		_cylinder(&"yellow", a + Vector3.UP * h, b + Vector3.UP * h, 0.035, 6)
	var posts := maxi(1, roundi(length / 1.8))
	for i in posts + 1:
		var at := a + dir * (length * i / posts)
		_cylinder(&"yellow", at, at + Vector3.UP * RAIL, 0.035, 6)
	if absf(dir.y) < 0.01:
		_solid((a + b) * 0.5 + Vector3.UP * RAIL * 0.5, (b - a).abs() + Vector3(0.08, RAIL, 0.08))


## Écran ou voyants sur un meuble.
func _console(at: Vector3, width: float, facing: float, key: StringName = &"cyan") -> void:
	var forward := Vector3(0.0, 0.0, facing)
	_put(&"dark", at, Vector3(width, 0.9, 0.7), true)
	_box(&"steel", at + Vector3(0, 0.95, 0) + forward * 0.08, Vector3(width, 0.08, 0.6))
	var n := maxi(1, int(width / 0.7))
	for i in n:
		var x := (i - (n - 1) * 0.5) * 0.7
		_box(&"dark", at + Vector3(x, 1.28, 0) - forward * 0.2, Vector3(0.62, 0.5, 0.08))
		_box(key, at + Vector3(x, 1.28, 0) - forward * 0.15, Vector3(0.52, 0.38, 0.04))
		for k in 4:
			_box([&"amber", &"alarm", &"reactor", &"cyan"][(i + k) % 4], at + Vector3(x - 0.2 + k * 0.13, 1.0, 0) + forward * 0.15, Vector3(0.06, 0.03, 0.06))


func _seat(at: Vector3, yaw: float, key: StringName = &"red_cloth") -> void:
	var back := Vector3(sin(yaw), 0.0, cos(yaw))
	_cylinder(&"steel", at, at + Vector3.UP * 0.42, 0.06, 8)
	_put(key, at + Vector3.UP * 0.42, Vector3(0.5, 0.12, 0.5))
	_put(key, at + Vector3.UP * 0.5 + back * 0.24, Vector3(0.5, 0.65, 0.5) - back.abs() * 0.38)


## Étagère garnie contre un mur ; `along` : sens de la longueur.
func _shelf(at: Vector3, length: float, along: Vector3, keys: Array[StringName]) -> void:
	var deep := Vector3(along.z, 0.0, along.x).abs() * 0.5
	for h: float in [0.1, 0.75, 1.4, 2.05]:
		_put(&"steel", at + Vector3.UP * h, along.abs() * length + deep + Vector3(0, 0.05, 0))
		if h > 2.0:
			continue
		var n := int(length / 0.55)
		for i in n:
			var tall := 0.25 + 0.06 * ((i * 7 + int(h * 10.0)) % 5)
			_put(keys[(i + int(h * 4.0)) % keys.size()], at + Vector3.UP * (h + 0.05) + along * ((i - (n - 1) * 0.5) * 0.55), along.abs() * 0.42 + deep * 0.75 + Vector3(0, tall, 0))
	for end: float in [-0.5, 0.5]:
		_put(&"dark", at + along * length * end, Vector3(0.06, 2.1, 0.06) + deep)
	_solid(at + Vector3.UP * 1.05, along.abs() * length + deep + Vector3(0, 2.1, 0))

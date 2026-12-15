@tool
class_name PelicanInterior
extends FacetModel
## Aménagement intérieur du Pélican (plan original), deux ponts praticables :
##
## - pont inférieur (`LOWER`) : soute à double hauteur, puis un couloir
##   central vers la salle des machines et l'infirmerie (bâbord), l'atelier et
##   l'armurerie (tribord) ;
## - pont supérieur (`UPPER`) : passerelles de la soute, quatre cabines, salle
##   commune avec cuisine, poste de pilotage à tribord.
##
## Construit le visible dans quatre nœuds, que `Pelican` montre ou cache :
## `Lower`, `LowerTops`, `Upper` et `UpperTops` (hauts de cloisons, plafonds,
## enseignes : retirés en vue de dessus). Il relève aussi les volumes solides
## (`solids`) ; les sols praticables sont faits par `Pelican`.

const LOWER := 2.4
const UPPER := 7.2
const CEILING := 11.0
## Demi-largeur intérieure, avant, cloison de la soute, arrière.
const HALF := 7.6
const FRONT := -28.0
const HOLD := -6.0
const BACK := 25.8
## Couloirs : demi-largeur ; avant du couloir supérieur ; cloison du pont
## inférieur ; cloison entre les cabines.
const AISLE := 1.4
const MESS := -20.0
const LOWER_SPLIT := -17.0
const CABIN_SPLIT := -13.0
## Poste de pilotage : avant et bords.
const COCKPIT_FRONT := -33.0
const COCKPIT := Vector2(1.5, 7.9)
## Place du pilote (repère bleu au sol) : y entrer fait décoller.
const PILOT := Vector3(2.5, UPPER, -30.6)
## Passerelles : bord de la coursive, bord des passerelles latérales et leur
## bout ; escaliers, de `STAIR_FOOT` (au plancher) à la coursive.
const BRIDGE := -3.0
const SIDE_WALK := 5.4
const SIDE_END := 22.0
const STAIR_IN := 3.2
const STAIR_FOOT := 9.0
const RAIL := 1.1

## Cloisons : épaisseur, hauteur gardée en vue de dessus, portes.
const WALL := 0.2
const CUT := 1.1
const DOOR := Vector2(1.8, 2.3)

var solids: Array[AABB] = []
## Escaliers et garde-corps inclinés : [centre, taille, inclinaison].
var slopes: Array[Array] = []

## Pièces du dessus (hauts de cloisons, plafonds) : [matériau, centre, taille].
var _tops: Array[Array] = []
var _signs: Array[Array] = []


func build() -> void:
	_materials = {
		&"wall": _plain(Color(0.5, 0.53, 0.52), 0.85, 0.1), &"hold": _plain(Color(0.27, 0.31, 0.32), 0.85, 0.25),
		&"floor": _plain(Color(0.24, 0.25, 0.26), 0.85, 0.3), &"deck": _plain(Color(0.33, 0.3, 0.26), 0.9, 0.1),
		&"grate": _plain(Color(0.17, 0.18, 0.19), 0.6, 0.6), &"steel": _plain(Color(0.45, 0.47, 0.48), 0.4, 0.7),
		&"dark": _plain(Color(0.09, 0.1, 0.11), 0.7, 0.3), &"orange": _plain(Color(0.86, 0.4, 0.08), 0.6, 0.1),
		&"yellow": _plain(Color(0.85, 0.68, 0.12), 0.6, 0.2), &"wood": _plain(Color(0.42, 0.28, 0.16), 0.8, 0.0),
		&"white": _plain(Color(0.85, 0.87, 0.87), 0.5, 0.1), &"blanket": _plain(Color(0.2, 0.36, 0.42), 1.0, 0.0),
		&"red_cloth": _plain(Color(0.5, 0.17, 0.13), 1.0, 0.0), &"green": _plain(Color(0.22, 0.42, 0.2), 1.0, 0.0),
		&"copper": _plain(Color(0.65, 0.36, 0.2), 0.35, 0.8),
		&"lamp": _glow(Color(1.0, 0.88, 0.68)), &"cyan": _glow(Color(0.25, 0.8, 0.95)), &"amber": _glow(Color(1.0, 0.6, 0.15)),
		&"reactor": _glow(Color(0.35, 1.0, 0.8)), &"alarm": _glow(Color(1.0, 0.15, 0.1)),
	}
	_build_hold()
	_build_lower_rooms()
	_finish("Lower")
	_build_upper_rooms()
	_build_cockpit()
	_finish("Upper")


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
	if a.distance_to(b) < 0.01:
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


# --- Soute ------------------------------------------------------------------

func _build_hold() -> void:
	var height := CEILING - LOWER
	var depth := BACK - HOLD
	var middle := (BACK + HOLD) * 0.5
	_put(&"floor", Vector3(0, LOWER - 0.15, middle), Vector3(HALF * 2.0, 0.15, depth))
	for side: float in [-1.0, 1.0]:
		_wall(LOWER, Vector2(side * HALF, HOLD), Vector2(side * HALF, BACK), height, [], &"hold")
		# Arrière, de part et d'autre de la porte.
		_wall(LOWER, Vector2(side * PelicanModel.DOOR_HALF, BACK), Vector2(side * HALF, BACK), height, [], &"hold")
		# Membrures et bandeaux lumineux.
		for n in 8:
			var z := HOLD + 2.0 + n * 4.0
			_put(&"dark", Vector3(side * (HALF - 0.2), LOWER, z), Vector3(0.3, CUT, 0.4))
			_top(&"dark", Vector3(side * (HALF - 0.2), LOWER + (CUT + height) * 0.5, z), Vector3(0.3, height - CUT, 0.4))
			_top(&"lamp", Vector3(side * (HALF - 0.38), LOWER + 3.6, z), Vector3(0.06, 0.9, 0.16))
			_top(&"dark", Vector3(side * 3.8, CEILING - 0.2, z), Vector3(7.6, 0.4, 0.35))
		# Passerelle latérale, au-dessus du vide.
		_put(&"grate", Vector3(side * (SIDE_WALK + HALF) * 0.5, UPPER - 0.15, (BRIDGE + SIDE_END) * 0.5), Vector3(HALF - SIDE_WALK, 0.15, SIDE_END - BRIDGE))
		_rail(Vector3(side * SIDE_WALK, UPPER, BRIDGE), Vector3(side * SIDE_WALK, UPPER, SIDE_END))
		_rail(Vector3(side * SIDE_WALK, UPPER, SIDE_END), Vector3(side * HALF, UPPER, SIDE_END))
		for z: float in [3.0, 9.0, 15.0, 21.0]:
			_cylinder(&"steel", Vector3(side * SIDE_WALK, UPPER - 0.1, z), Vector3(side * (HALF - 0.1), UPPER - 1.6, z), 0.07, 6)
		_build_stairs(side)
	# Porte-rampe : linteau.
	_panel(LOWER, Vector2(-PelicanModel.DOOR_HALF, BACK), Vector2(PelicanModel.DOOR_HALF, BACK), PelicanModel.DOOR_TOP - LOWER, height, &"hold")
	_top(&"hold", Vector3(0, CEILING + 0.1, middle), Vector3(HALF * 2.0, 0.2, depth))
	# Coursive devant la cloison, et cloison à deux portes superposées.
	_put(&"grate", Vector3(0, UPPER - 0.15, (HOLD + BRIDGE) * 0.5), Vector3(HALF * 2.0, 0.15, BRIDGE - HOLD))
	_rail(Vector3(-STAIR_IN, UPPER, BRIDGE), Vector3(STAIR_IN, UPPER, BRIDGE))
	_wall(LOWER, Vector2(-HALF, HOLD), Vector2(HALF, HOLD), UPPER - LOWER, [HALF], &"hold")
	_wall(UPPER, Vector2(-HALF, HOLD), Vector2(HALF, HOLD), CEILING - UPPER, [HALF], &"hold")
	_sign("PONT INFÉRIEUR", Vector3(0, LOWER + 3.0, HOLD + 0.12), 0.0)
	_sign("PONT SUPÉRIEUR", Vector3(0, UPPER + 2.9, HOLD + 0.12), 0.0)
	# Marquages au sol, anneaux d'arrimage.
	for side: float in [-1.0, 1.0]:
		_put(&"yellow", Vector3(side * 2.9, LOWER, 12.0), Vector3(0.12, 0.01, 26.0))
		for n in 6:
			_put(&"steel", Vector3(side * 2.4, LOWER, 1.0 + n * 4.4), Vector3(0.25, 0.04, 0.25))
	# Pont roulant au plafond.
	for side: float in [-1.0, 1.0]:
		_top(&"yellow", Vector3(side * 4.6, CEILING - 0.6, 11.0), Vector3(0.25, 0.4, 28.0))
	_top(&"yellow", Vector3(0, CEILING - 0.95, 14.0), Vector3(9.4, 0.4, 0.6))
	_top(&"dark", Vector3(1.0, CEILING - 1.4, 14.0), Vector3(1.0, 0.6, 0.9))
	_top(&"steel", Vector3(1.0, CEILING - 2.4, 14.0), Vector3(0.06, 1.5, 0.06))
	_top(&"orange", Vector3(1.0, CEILING - 3.2, 14.0), Vector3(0.3, 0.35, 0.15))
	# Fûts sanglés, bouteilles de gaz, établi de chargement.
	for n in 5:
		var at := Vector3(-6.6, LOWER, 19.5 + n * 1.0 if n < 3 else 20.0 + (n - 3) * 1.0)
		if n >= 3:
			at.x = -5.7
		_cylinder(&"orange" if n % 2 else &"blanket", at, at + Vector3.UP * 1.05, 0.42, 14)
		_solid(at + Vector3.UP * 0.52, Vector3(0.84, 1.05, 0.84))
	for n in 4:
		var at := Vector3(6.95, LOWER, 20.0 + n * 0.5)
		_cylinder(&"green" if n % 2 else &"white", at, at + Vector3.UP * 1.5, 0.19, 10)
	_solid(Vector3(6.95, LOWER + 0.75, 20.75), Vector3(0.45, 1.5, 2.0))
	_console(Vector3(6.4, LOWER, 24.6), 1.5, -1.0, &"amber")


func _build_stairs(side: float) -> void:
	var x := side * (STAIR_IN + SIDE_WALK) * 0.5
	var width := SIDE_WALK - STAIR_IN
	var steps := 20
	var run := (STAIR_FOOT - BRIDGE) / steps
	var rise := (UPPER - LOWER) / steps
	for i in steps:
		_put(&"grate", Vector3(x, LOWER + rise * (i + 1) - 0.06, STAIR_FOOT - run * (i + 0.5)), Vector3(width, 0.06, run * 0.95))
	for edge: float in [STAIR_IN, SIDE_WALK]:
		var foot := Vector3(side * edge, LOWER, STAIR_FOOT)
		var head := Vector3(side * edge, UPPER, BRIDGE)
		_cylinder(&"dark", foot, head, 0.1, 6)
		_rail(foot, head)
		slopes.append([(foot + head) * 0.5 + Vector3.UP * RAIL * 0.5, Vector3(0.08, RAIL, foot.distance_to(head)), atan2(UPPER - LOWER, STAIR_FOOT - BRIDGE)])


# --- Pont inférieur ---------------------------------------------------------

func _build_lower_rooms() -> void:
	var height := UPPER - LOWER - 0.15
	var middle := (FRONT + HOLD) * 0.5
	_put(&"floor", Vector3(0, LOWER - 0.15, middle), Vector3(HALF * 2.0, 0.15, HOLD - FRONT))
	_put(&"grate", Vector3(0, LOWER, middle), Vector3(1.4, 0.02, HOLD - FRONT))
	_wall(LOWER, Vector2(-HALF, FRONT), Vector2(HALF, FRONT), height)
	for side: float in [-1.0, 1.0]:
		_wall(LOWER, Vector2(side * HALF, FRONT), Vector2(side * HALF, HOLD), height)
		# Portes du couloir : une par salle.
		_wall(LOWER, Vector2(side * AISLE, FRONT), Vector2(side * AISLE, HOLD), height, [5.5, 16.5])
		_wall(LOWER, Vector2(side * AISLE, LOWER_SPLIT), Vector2(side * HALF, LOWER_SPLIT), height)
		# Tuyaux au plafond du couloir.
		for k in 2:
			_top(&"copper" if k else &"steel", Vector3(side * (0.8 + k * 0.25), LOWER + height - 0.25, middle), Vector3(0.14, 0.14, HOLD - FRONT))
	for n in 5:
		_top(&"lamp", Vector3(0, LOWER + height - 0.05, FRONT + 2.5 + n * 4.3), Vector3(0.4, 0.06, 1.4))
	for text: Array in [["INFIRMERIE", -1.0, -22.5], ["ARMURERIE", 1.0, -22.5], ["MACHINES", -1.0, -11.5], ["ATELIER", 1.0, -11.5]]:
		_sign(text[0], Vector3(text[1] * (AISLE - 0.13), LOWER + 2.75, text[2]), -text[1] * PI * 0.5)
	_put(&"dark", Vector3(0, LOWER, FRONT + 0.35), Vector3(1.6, 1.0, 0.4), true)
	_box(&"alarm", Vector3(0, LOWER + 0.8, FRONT + 0.57), Vector3(0.3, 0.12, 0.04))
	_build_machines()
	_build_infirmary()
	_build_workshop()
	_build_armoury()


## Salle des machines : réacteur vertical dans sa cuve, pompes, armoires.
func _build_machines() -> void:
	var core := Vector3(-4.6, LOWER, -11.5)
	_cylinder(&"dark", core, core + Vector3.UP * 0.4, 1.5, 18)
	_cylinder(&"reactor", core + Vector3.UP * 0.4, core + Vector3.UP * 2.6, 0.75, 16)
	for k in 5:
		_cylinder(&"steel", core + Vector3.UP * (0.45 + k * 0.5), core + Vector3.UP * (0.57 + k * 0.5), 1.0, 18)
	for k in 6:
		var off := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0)) * 1.05
		_cylinder(&"copper", core + off + Vector3.UP * 0.3, core + off + Vector3.UP * 2.7, 0.08, 8)
	_cylinder(&"dark", core + Vector3.UP * 2.6, core + Vector3.UP * 3.0, 1.4, 18)
	_top(&"steel", core + Vector3.UP * 3.8, Vector3(0.9, 1.6, 0.9))
	_solid(core + Vector3.UP * 1.5, Vector3(2.6, 3.0, 2.6))
	for z: float in [-15.4, -7.6]:
		_cylinder(&"steel", Vector3(-6.6, LOWER + 0.7, z - 0.9), Vector3(-6.6, LOWER + 0.7, z + 0.9), 0.6, 14)
		_put(&"dark", Vector3(-6.6, LOWER, z), Vector3(1.3, 0.35, 1.6))
		_cylinder(&"copper", Vector3(-6.6, LOWER + 1.2, z), Vector3(-6.6, LOWER + 2.6, z), 0.12, 8)
		_cylinder(&"copper", Vector3(-6.6, LOWER + 2.6, z), Vector3(core.x, LOWER + 2.6, core.z), 0.12, 8)
		_solid(Vector3(-6.6, LOWER + 0.65, z), Vector3(1.3, 1.3, 1.9))
	for n in 4:
		_put(&"wall", Vector3(-3.2 - n * 0.75, LOWER, HOLD - 0.45), Vector3(0.7, 2.0, 0.5), true)
		_box(&"amber" if n % 2 else &"reactor", Vector3(-3.2 - n * 0.75, LOWER + 1.6, HOLD - 0.72), Vector3(0.4, 0.15, 0.04))
	_console(Vector3(-4.2, LOWER, LOWER_SPLIT + 0.5), 2.2, 1.0, &"reactor")


func _build_infirmary() -> void:
	for z: float in [-25.6, -20.4]:
		_put(&"steel", Vector3(-5.0, LOWER, z), Vector3(0.5, 0.65, 1.2))
		_put(&"white", Vector3(-5.0, LOWER + 0.65, z), Vector3(0.9, 0.14, 2.1))
		_put(&"blanket", Vector3(-5.0, LOWER + 0.79, z + 0.35), Vector3(0.92, 0.04, 1.2))
		_put(&"white", Vector3(-5.0, LOWER + 0.79, z - 0.8), Vector3(0.6, 0.1, 0.35))
		_solid(Vector3(-5.0, LOWER + 0.45, z), Vector3(0.9, 0.9, 2.1))
		# Lampe scialytique, perfusion.
		_top(&"steel", Vector3(-5.0, LOWER + 3.6, z), Vector3(0.08, 1.8, 0.08))
		_top(&"lamp", Vector3(-5.0, LOWER + 2.65, z), Vector3(0.8, 0.12, 0.8))
		_cylinder(&"steel", Vector3(-4.2, LOWER, z - 0.9), Vector3(-4.2, LOWER + 1.8, z - 0.9), 0.03, 6)
		_box(&"cyan", Vector3(-4.2, LOWER + 1.65, z - 0.9), Vector3(0.14, 0.24, 0.06))
	_put(&"white", Vector3(-7.15, LOWER, -23.0), Vector3(0.7, 0.9, 3.4), true)
	_put(&"steel", Vector3(-7.1, LOWER + 0.9, -23.0), Vector3(0.6, 0.04, 0.7))
	_top(&"white", Vector3(-7.25, LOWER + 2.0, -23.0), Vector3(0.45, 0.8, 3.4))
	_top(&"alarm", Vector3(-7.0, LOWER + 2.0, -23.0), Vector3(0.04, 0.4, 0.12))
	_top(&"alarm", Vector3(-7.0, LOWER + 2.0, -23.0), Vector3(0.04, 0.12, 0.4))
	_shelf(Vector3(-3.4, LOWER, FRONT + 0.45), 2.6, Vector3.RIGHT, [&"white", &"blanket", &"red_cloth"])
	_seat(Vector3(-6.0, LOWER, -23.0), PI * 0.5, &"blanket")


func _build_workshop() -> void:
	_put(&"wood", Vector3(7.0, LOWER + 0.85, -11.5), Vector3(1.0, 0.1, 6.0))
	for z: float in [-14.2, -11.5, -8.8]:
		_put(&"steel", Vector3(7.0, LOWER, z), Vector3(0.8, 0.85, 0.15))
	_solid(Vector3(7.0, LOWER + 0.5, -11.5), Vector3(1.0, 1.0, 6.0))
	# Étau, pièces, panneau à outils.
	_put(&"blanket", Vector3(6.8, LOWER + 0.95, -13.6), Vector3(0.3, 0.3, 0.4))
	_put(&"orange", Vector3(7.0, LOWER + 0.95, -11.0), Vector3(0.5, 0.25, 0.8))
	_cylinder(&"steel", Vector3(6.9, LOWER + 1.1, -9.8), Vector3(6.9, LOWER + 1.1, -9.0), 0.15, 10)
	_top(&"dark", Vector3(7.45, LOWER + 2.0, -11.5), Vector3(0.06, 1.1, 5.0))
	for n in 10:
		_top([&"steel", &"orange", &"yellow"][n % 3], Vector3(7.4, LOWER + 2.0 + 0.12 * (n % 2), -13.6 + n * 0.46), Vector3(0.06, 0.45 + 0.1 * (n % 3), 0.09))
	# Perceuse à colonne et touret.
	_put(&"green", Vector3(3.2, LOWER, HOLD - 0.8), Vector3(0.6, 0.8, 0.6), true)
	_cylinder(&"steel", Vector3(3.2, LOWER + 0.8, HOLD - 0.65), Vector3(3.2, LOWER + 1.8, HOLD - 0.65), 0.06, 8)
	_put(&"green", Vector3(3.2, LOWER + 1.5, HOLD - 0.85), Vector3(0.35, 0.4, 0.6))
	_shelf(Vector3(4.6, LOWER, LOWER_SPLIT + 0.45), 4.2, Vector3.RIGHT, [&"orange", &"steel", &"dark", &"wood"])
	# Moteur de rechange sur chevalet.
	_put(&"yellow", Vector3(4.2, LOWER, -10.6), Vector3(1.2, 0.5, 1.8))
	_cylinder(&"steel", Vector3(4.2, LOWER + 1.0, -11.5), Vector3(4.2, LOWER + 1.0, -9.7), 0.5, 14)
	_cylinder(&"copper", Vector3(4.2, LOWER + 1.0, -11.7), Vector3(4.2, LOWER + 1.0, -11.5), 0.35, 14)
	_solid(Vector3(4.2, LOWER + 0.75, -10.6), Vector3(1.2, 1.5, 2.0))


func _build_armoury() -> void:
	# Râteliers d'armes contre le flanc.
	for bay in 3:
		var z := -26.2 + bay * 3.2
		_put(&"dark", Vector3(7.3, LOWER, z), Vector3(0.4, 1.9, 2.6), true)
		for n in 5:
			var at := Vector3(7.02, LOWER + 0.35, z - 1.0 + n * 0.5)
			_put(&"steel", at, Vector3(0.08, 1.15, 0.07))
			_put(&"wood", at, Vector3(0.1, 0.35, 0.12))
			_put(&"dark", at + Vector3(0, 0.5, 0.08), Vector3(0.07, 0.12, 0.18))
	# Table centrale, caisses de munitions, coffre.
	_put(&"steel", Vector3(4.3, LOWER, -23.4), Vector3(1.1, 0.9, 2.2), true)
	for n in 3:
		_put(&"green", Vector3(4.3, LOWER + 0.9, -24.1 + n * 0.7), Vector3(0.7, 0.25 + 0.1 * n, 0.45))
	for n in 4:
		_put(&"green", Vector3(2.4 + (n % 2) * 0.95, LOWER + (n / 2) * 0.5, FRONT + 0.6), Vector3(0.9, 0.48, 0.6))
		_put(&"yellow", Vector3(2.4 + (n % 2) * 0.95, LOWER + (n / 2) * 0.5 + 0.18, FRONT + 0.91), Vector3(0.5, 0.1, 0.02))
	_solid(Vector3(2.88, LOWER + 0.5, FRONT + 0.6), Vector3(1.9, 1.0, 0.6))
	_put(&"dark", Vector3(5.4, LOWER, LOWER_SPLIT - 0.6), Vector3(1.4, 1.6, 0.9), true)
	_box(&"amber", Vector3(5.4, LOWER + 1.1, LOWER_SPLIT - 1.07), Vector3(0.3, 0.12, 0.04))
	_cylinder(&"steel", Vector3(5.8, LOWER + 0.9, LOWER_SPLIT - 1.15), Vector3(5.8, LOWER + 0.9, LOWER_SPLIT - 1.05), 0.18, 12)


# --- Pont supérieur ---------------------------------------------------------

func _build_upper_rooms() -> void:
	var height := CEILING - UPPER
	var middle := (FRONT + HOLD) * 0.5
	_put(&"deck", Vector3(0, UPPER - 0.15, middle), Vector3(HALF * 2.0, 0.15, HOLD - FRONT))
	_top(&"wall", Vector3(0, CEILING + 0.1, middle), Vector3(HALF * 2.0, 0.2, HOLD - FRONT))
	_put(&"red_cloth", Vector3(0, UPPER, (MESS + HOLD) * 0.5), Vector3(1.2, 0.02, HOLD - MESS))
	_wall(UPPER, Vector2(-HALF, FRONT), Vector2(COCKPIT.x, FRONT), height)
	for side: float in [-1.0, 1.0]:
		_wall(UPPER, Vector2(side * HALF, FRONT), Vector2(side * HALF, HOLD), height)
		_wall(UPPER, Vector2(side * AISLE, MESS), Vector2(side * AISLE, HOLD), height, [3.5, 10.5])
		_wall(UPPER, Vector2(side * AISLE, CABIN_SPLIT), Vector2(side * HALF, CABIN_SPLIT), height)
		_wall(UPPER, Vector2(side * AISLE, MESS), Vector2(side * HALF, MESS), height)
	# Cloison du poste de pilotage, porte au milieu.
	_wall(UPPER, Vector2(COCKPIT.x, FRONT), Vector2(COCKPIT.x, MESS), height, [4.0])
	_sign("PILOTAGE", Vector3(COCKPIT.x - 0.13, UPPER + 2.75, -24.0), -PI * 0.5)
	for n in 3:
		_top(&"lamp", Vector3(0, CEILING - 0.05, MESS + 2.5 + n * 4.5), Vector3(0.4, 0.06, 1.4))
	var number := 1
	for z: float in [-16.5, -9.5]:
		for side: float in [-1.0, 1.0]:
			_sign("CABINE %d" % number, Vector3(side * (AISLE - 0.13), UPPER + 2.75, z), -side * PI * 0.5)
			_build_cabin(side, z, number)
			number += 1
	_build_mess()


## Cabine : couchette, bureau, armoire ; couleurs et objets propres à chacune.
func _build_cabin(side: float, z: float, number: int) -> void:
	var cloth: StringName = [&"blanket", &"red_cloth", &"green", &"orange"][number - 1]
	var bunk := Vector3(side * 6.9, UPPER, z - 1.9)
	_put(&"wood", bunk, Vector3(1.2, 0.45, 2.2))
	_put(&"white", bunk + Vector3.UP * 0.45, Vector3(1.1, 0.16, 2.1))
	_put(cloth, bunk + Vector3(0, 0.61, 0.3), Vector3(1.14, 0.06, 1.5))
	_put(&"white", bunk + Vector3(0, 0.61, -0.8), Vector3(0.7, 0.12, 0.4))
	_solid(bunk + Vector3.UP * 0.35, Vector3(1.2, 0.7, 2.2))
	_top(&"wood", bunk + Vector3(side * 0.35, 1.7, 0), Vector3(0.4, 0.06, 2.0))
	for n in 5:
		_top([&"red_cloth", &"blanket", &"green", &"white", &"wood"][(n + number) % 5], bunk + Vector3(side * 0.35, 1.88, -0.7 + n * 0.16), Vector3(0.24, 0.3, 0.1))
	var desk := Vector3(side * 7.05, UPPER, z + 1.4)
	_put(&"wood", desk + Vector3.UP * 0.7, Vector3(0.8, 0.06, 1.6))
	_put(&"wood", desk + Vector3(0, 0, 0.6), Vector3(0.7, 0.7, 0.3))
	_put(&"steel", desk + Vector3(0, 0, -0.7), Vector3(0.6, 0.7, 0.06))
	_solid(desk + Vector3.UP * 0.4, Vector3(0.8, 0.8, 1.6))
	_put(&"dark", desk + Vector3(side * 0.2, 0.76, 0.1), Vector3(0.06, 0.4, 0.6))
	_put(&"cyan", desk + Vector3(side * 0.15, 0.8, 0.1), Vector3(0.04, 0.3, 0.5))
	_put(&"lamp", desk + Vector3(0, 0.76, 0.6), Vector3(0.12, 0.3, 0.12))
	_seat(desk + Vector3(-side * 0.9, 0, 0.1), -side * PI * 0.5, cloth)
	_put(&"steel", Vector3(side * 3.0, UPPER, z - 3.05), Vector3(1.4, 1.9, 0.6), true)
	_put(&"dark", Vector3(side * 3.0, UPPER + 0.1, z - 2.74), Vector3(0.03, 1.7, 0.02))
	_put(cloth, Vector3(side * 4.6, UPPER, z + 0.2), Vector3(2.2, 0.02, 2.4))
	match number:
		1:  # Le mécanicien : pièces sur le sol.
			_put(&"copper", Vector3(side * 3.0, UPPER, z + 2.6), Vector3(0.5, 0.3, 0.4))
			_put(&"steel", Vector3(side * 3.7, UPPER, z + 2.7), Vector3(0.3, 0.2, 0.3))
		2:  # La botaniste : plantes sous lampe.
			for n in 3:
				_put(&"orange", Vector3(side * (3.2 + n * 0.6), UPPER, z + 2.8), Vector3(0.35, 0.3, 0.35))
				_put(&"green", Vector3(side * (3.2 + n * 0.6), UPPER + 0.3, z + 2.8), Vector3(0.45, 0.4 + 0.2 * n, 0.45))
		3:  # Le musicien : instrument et malle.
			_put(&"wood", Vector3(side * 3.2, UPPER, z + 2.8), Vector3(0.5, 0.9, 0.2))
			_put(&"wood", Vector3(side * 3.2, UPPER + 0.9, z + 2.8), Vector3(0.1, 0.6, 0.08))
			_put(&"dark", Vector3(side * 4.2, UPPER, z + 2.7), Vector3(0.9, 0.5, 0.5))
		4:  # La pilote : maquette et cartes.
			_put(&"wood", Vector3(side * 3.6, UPPER, z + 2.7), Vector3(1.2, 0.6, 0.6))
			_put(&"white", Vector3(side * 3.6, UPPER + 0.6, z + 2.7), Vector3(0.9, 0.01, 0.5))
			_put(&"orange", Vector3(side * 3.6, UPPER + 0.65, z + 2.7), Vector3(0.5, 0.12, 0.16))


func _build_mess() -> void:
	# Grande table et tabourets.
	var table := Vector3(-3.4, UPPER, -24.8)
	_put(&"steel", table, Vector3(0.5, 0.72, 1.6))
	_put(&"wood", table + Vector3.UP * 0.72, Vector3(1.4, 0.08, 3.2))
	_solid(table + Vector3.UP * 0.4, Vector3(1.4, 0.8, 3.2))
	for n in 4:
		for side: float in [-1.0, 1.0]:
			var at := table + Vector3(side * 1.1, 0, -1.2 + n * 0.8)
			_cylinder(&"steel", at, at + Vector3.UP * 0.42, 0.05, 6)
			_cylinder(&"orange" if (n + int(side)) % 2 else &"blanket", at + Vector3.UP * 0.42, at + Vector3.UP * 0.5, 0.2, 12)
		_put(&"white", table + Vector3(0.35 if n % 2 else -0.35, 0.8, -1.2 + n * 0.8), Vector3(0.26, 0.03, 0.26))
		_put(&"copper", table + Vector3(0.0, 0.8, -1.0 + n * 0.7), Vector3(0.09, 0.12, 0.09))
	_top(&"lamp", table + Vector3.UP * 2.6, Vector3(0.3, 0.1, 2.4))
	# Cuisine le long du flanc : plan de travail, plaques, évier, frigo.
	_put(&"steel", Vector3(-7.15, UPPER, -24.0), Vector3(0.75, 0.9, 5.0), true)
	_put(&"wood", Vector3(-7.15, UPPER + 0.9, -24.0), Vector3(0.8, 0.05, 5.0))
	for n in 2:
		_put(&"dark", Vector3(-7.1, UPPER + 0.95, -25.4 + n * 0.45), Vector3(0.36, 0.02, 0.36))
	_cylinder(&"copper", Vector3(-7.1, UPPER + 0.96, -25.4), Vector3(-7.1, UPPER + 1.2, -25.4), 0.16, 12)
	_put(&"dark", Vector3(-7.1, UPPER + 0.95, -23.4), Vector3(0.45, 0.02, 0.7))
	_top(&"blanket", Vector3(-7.3, UPPER + 2.1, -24.0), Vector3(0.45, 0.7, 5.0))
	_put(&"white", Vector3(-7.1, UPPER, -20.8), Vector3(0.8, 1.9, 0.9), true)
	# Coin détente : banquette d'angle, table basse, plante.
	_put(&"red_cloth", Vector3(-0.8, UPPER, FRONT + 0.6), Vector3(3.4, 0.42, 0.8), true)
	_put(&"red_cloth", Vector3(-0.8, UPPER + 0.42, FRONT + 0.3), Vector3(3.4, 0.5, 0.25))
	_put(&"wood", Vector3(-0.6, UPPER, FRONT + 1.9), Vector3(1.2, 0.38, 0.6))
	_put(&"orange", Vector3(-3.0, UPPER, FRONT + 0.55), Vector3(0.45, 0.45, 0.45))
	_put(&"green", Vector3(-3.0, UPPER + 0.45, FRONT + 0.55), Vector3(0.7, 0.9, 0.7))
	_shelf(Vector3(-4.0, UPPER, MESS - 0.4), 3.4, Vector3.RIGHT, [&"white", &"copper", &"wood", &"green"])


## Poste de pilotage : deux sièges avant, deux postes arrière, verrière.
func _build_cockpit() -> void:
	var x := (COCKPIT.x + COCKPIT.y) * 0.5
	var depth := FRONT - COCKPIT_FRONT
	_put(&"floor", Vector3(x, UPPER - 0.15, (FRONT + COCKPIT_FRONT) * 0.5), Vector3(COCKPIT.y - COCKPIT.x, 0.15, depth))
	# Bas de cloison seulement : la verrière au-dessus laisse voir dehors.
	for wall: Array in [[Vector3(x, 0, COCKPIT_FRONT), Vector3(COCKPIT.y - COCKPIT.x, 0, 0.2)], [Vector3(COCKPIT.x, 0, COCKPIT_FRONT + depth * 0.5), Vector3(0.2, 0, depth)], [Vector3(COCKPIT.y, 0, COCKPIT_FRONT + depth * 0.5), Vector3(0.2, 0, depth)]]:
		var base: Vector3 = wall[0]
		var size: Vector3 = wall[1]
		_put(&"wall", base + Vector3.UP * UPPER, size + Vector3(0, 0.7, 0))
		_solid(base + Vector3.UP * (UPPER + 1.9), size + Vector3(0, 3.8, 0))
	_console(Vector3(x, UPPER, COCKPIT_FRONT + 0.6), 5.2, 1.0)
	for side: float in [-1.0, 1.0]:
		var seat := Vector3(x + side * 1.4, UPPER, COCKPIT_FRONT + 2.1)
		_seat(seat, 0.0, &"orange")
		_put(&"dark", seat + Vector3(0, 0.95, -0.75), Vector3(0.4, 0.05, 0.08))
		_cylinder(&"dark", seat + Vector3(0, 0, -0.75), seat + Vector3(0, 0.95, -0.75), 0.04, 6)
	_cylinder(&"cyan", PILOT, PILOT + Vector3.UP * 0.02, 0.55, 24)
	# Pupitre central et manettes des quatre propulseurs.
	_put(&"dark", Vector3(x, UPPER, COCKPIT_FRONT + 1.7), Vector3(0.6, 0.75, 1.4), true)
	for n in 4:
		_put(&"orange", Vector3(x - 0.18 + n * 0.12, UPPER + 0.75, COCKPIT_FRONT + 1.6), Vector3(0.05, 0.2, 0.05))
	# Navigation et communications, à l'arrière.
	_console(Vector3(5.8, UPPER, MESS - 0.5), 3.2, -1.0, &"amber")
	_seat(Vector3(5.0, UPPER, MESS - 1.5), PI, &"blanket")
	_seat(Vector3(6.4, UPPER, MESS - 1.5), PI, &"blanket")
	# Table des cartes lumineuse.
	_put(&"dark", Vector3(5.2, UPPER, -25.4), Vector3(1.8, 0.85, 1.3), true)
	_put(&"cyan", Vector3(5.2, UPPER + 0.85, -25.4), Vector3(1.5, 0.03, 1.0))
	_top(&"dark", Vector3(x, CEILING - 0.3, FRONT + 0.6), Vector3(4.0, 0.5, 0.9))
	for n in 8:
		_top([&"amber", &"cyan", &"reactor", &"alarm"][n % 4], Vector3(x - 1.5 + n * 0.43, CEILING - 0.57, FRONT + 0.6), Vector3(0.14, 0.04, 0.14))

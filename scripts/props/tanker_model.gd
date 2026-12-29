@tool
class_name TankerModel
extends FacetModel
## Coque du pétrolier (`Tanker`), construite par couples (`stations`) :
##
## - avant : étrave inclinée vers l'avant (le haut en avance sur le pied),
##   flancs évasés sous un gaillard surélevé (`FORECASTLE_Y`, jusqu'à
##   `FORECASTLE_END`), bulbe d'étrave sous la flottaison ;
## - milieu : partie droite, fond plat, bouchain arrondi ;
## - arrière : coque qui se resserre et remonte vers le tableau, gouvernail.
##
## Liseré rouge à la flottaison, fond rouge, œuvres mortes sombres, pont
## brun-rouge, cloison blanche au bout du gaillard. Visuel seulement : les
## collisions sont posées par `Tanker` d'après les mêmes couples.
##
## Repère : celui du `Tanker` (milieu, au niveau de la mer, étrave vers -Z).

const DECK_Y := 9.0
const FORECASTLE_Y := 11.5
const FORECASTLE_END := -48.0
const KEEL := -8.0
## Bulbe : centre (hauteur), pointe (z), demi-hauteur et demi-largeur.
const BULB_Y := -5.2
const BULB_TIP := -72.0


## Couples, de l'étrave au tableau : pour chacun, cinq points tribord
## (x ≥ 0), du livet au fond (pont, flanc à 4 m, flottaison, bouchain, bord du
## fond plat). Le premier couple est l'étrave elle-même (x = 0, z variable :
## inclinée).
static func stations() -> Array[PackedVector3Array]:
	var rows: Array = [
		[Vector3(0.0, FORECASTLE_Y, -70.5), Vector3(0.0, 4.0, -68.6), Vector3(0.0, 0.0, -67.6), Vector3(0.0, -5.0, -66.4), Vector3(0.0, -6.5, -66.0)],
		_row(-64.0, FORECASTLE_Y, [5.6, 3.8, 2.4, 1.2, 0.4], -5.5, -7.2),
		_row(-58.0, FORECASTLE_Y, [8.8, 7.0, 5.6, 3.6, 1.6], -6.5, KEEL),
		_row(-50.0, FORECASTLE_Y, [10.9, 9.9, 8.9, 7.0, 4.5], -7.0, KEEL),
		_row(FORECASTLE_END, FORECASTLE_Y, [11.2, 10.4, 9.6, 7.8, 5.4], -7.0, KEEL),
		_row(FORECASTLE_END, DECK_Y, [11.2, 10.4, 9.6, 7.8, 5.4], -7.0, KEEL),
		_row(-40.0, DECK_Y, [12.0, 11.9, 11.6, 10.6, 8.6], -7.2, KEEL),
		_row(-30.0, DECK_Y, [12.0, 12.0, 12.0, 11.4, 10.0], -7.2, KEEL),
		_row(45.0, DECK_Y, [12.0, 12.0, 12.0, 11.4, 10.0], -7.2, KEEL),
		_row(55.0, DECK_Y, [11.9, 11.6, 11.0, 8.5, 5.0], -6.5, KEEL),
		_row(63.0, DECK_Y, [11.4, 10.6, 8.6, 4.0, 1.5], -4.5, -6.5),
		_row(68.0, DECK_Y, [10.6, 9.4, 6.0, 2.5, 1.0], -1.5, -3.0),
		[Vector3(10.0, DECK_Y, 70.0), Vector3(9.0, 4.0, 70.0), Vector3(5.0, 1.0, 70.0), Vector3(2.0, 0.6, 70.0), Vector3(0.5, 0.4, 70.0)],
	]
	var out: Array[PackedVector3Array] = []
	for row: Array in rows:
		out.append(PackedVector3Array(row))
	return out


static func _row(z: float, top: float, widths: Array, bilge_y: float, bottom_y: float) -> Array:
	return [Vector3(widths[0], top, z), Vector3(widths[1], 4.0, z), Vector3(widths[2], 0.0, z), Vector3(widths[3], bilge_y, z), Vector3(widths[4], bottom_y, z)]


## Couple complet (tribord, puis bâbord en sens inverse).
static func full_ring(side: PackedVector3Array) -> PackedVector3Array:
	var ring := side.duplicate()
	for k in range(side.size() - 1, -1, -1):
		var p := side[k]
		ring.append(Vector3(-p.x, p.y, p.z))
	return ring


## Contour de la flottaison (x, z), tribord de l'étrave au tableau puis
## bâbord en retour.
static func waterline() -> PackedVector2Array:
	var starboard := PackedVector2Array()
	for side in stations():
		starboard.append(Vector2(side[2].x, side[2].z))
	var outline := starboard.duplicate()
	for k in range(starboard.size() - 1, -1, -1):
		outline.append(Vector2(-starboard[k].x, starboard[k].y))
	return outline


func _ready() -> void:
	_build()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	_materials = {
		&"hull": _plain(Color(0.12, 0.16, 0.2), 0.7, 0.3),
		&"boot": _plain(Color(0.5, 0.12, 0.1), 0.8, 0.1),
		&"deck": _plain(Color(0.42, 0.18, 0.14), 0.85, 0.1),
		&"white": _plain(Color(0.88, 0.88, 0.85), 0.7, 0.0),
		&"dark": _plain(Color(0.08, 0.08, 0.09), 0.7, 0.3),
	}
	var sides := stations()
	var rings: Array[PackedVector3Array] = []
	for side in sides:
		rings.append(full_ring(side))
	var size := rings[0].size()
	_loft(rings, func(s: int, i: int) -> StringName:
		# Dernière facette : le pont (la cloison blanche au bout du gaillard).
		if i == size - 1:
			return &"white" if sides[s][0].z == sides[s + 1][0].z else &"deck"
		# Livet → flanc, flanc → flottaison : œuvres mortes ; dessous : rouge.
		if i <= 1 or i >= size - 3:
			return &"hull"
		return &"boot")
	_build_boot_stripe(sides)
	_build_bulb()
	_build_rudder()
	_commit("Shell")


## Liseré rouge de la flottaison à 0,9 m au-dessus, sur chaque bord.
func _build_boot_stripe(sides: Array[PackedVector3Array]) -> void:
	for s in sides.size() - 1:
		var a := sides[s]
		var b := sides[s + 1]
		if a[2].z == b[2].z:
			continue
		for mirror: float in [1.0, -1.0]:
			var flip := Vector3(mirror, 1.0, 1.0)
			var a0 := a[2] * flip
			var b0 := b[2] * flip
			var a1 := a[2].lerp(a[1], 0.9 / 4.0) * flip
			var b1 := b[2].lerp(b[1], 0.9 / 4.0) * flip
			var out := Vector3(mirror * 0.04, 0.0, 0.0)
			_quad(&"boot", a0 + out, b0 + out, b1 + out, a1 + out, Vector3(0.0, 0.4, (a0.z + b0.z) * 0.5))


## Bulbe d'étrave : un fuseau à huit pans sous la flottaison.
func _build_bulb() -> void:
	var rows: Array = [[BULB_TIP, 0.25, 0.25], [-71.0, 1.6, 1.4], [-69.5, 2.3, 1.9], [-67.5, 2.6, 2.1], [-64.0, 2.4, 1.7], [-60.0, 1.8, 1.2]]
	var rings: Array[PackedVector3Array] = []
	for row: Array in rows:
		var ring := PackedVector3Array()
		for k in 8:
			var angle := TAU * k / 8.0
			ring.append(Vector3(cos(angle) * row[2], BULB_Y + sin(angle) * row[1], row[0]))
		rings.append(ring)
	_loft(rings, func(_s: int, _i: int) -> StringName: return &"boot")


## Gouvernail suspendu sous la voûte arrière, et sa mèche.
func _build_rudder() -> void:
	_box(&"boot", Vector3(0.0, -4.2, 68.4), Vector3(0.7, 5.6, 3.6))
	_cylinder(&"dark", Vector3(0.0, -1.4, 68.0), Vector3(0.0, 0.5, 68.0), 0.35, 8)

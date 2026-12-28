@tool
class_name RequinModel
extends FacetModel
## Le Requin : grand catamaran furtif, d'après les images de
## `CommandoAsset/vehicles/requin`, construit en code et agrandi pour porter
## trois convertibles (1 unité = 1 m, environ 185 × 51 m) :
##
## - deux coques à étrave perce-vagues inversée (pointe à la flottaison,
##   arête du haut et pied qui reculent), avant haut à facettes, bouchain
##   saillant et flancs rentrants au-dessus, réunies par une structure dont
##   l'avant forme un chevron plongeant vers une voûte en ogive ;
## - plage avant avec la tourelle furtive du canon ;
## - superstructure à flancs rentrants : passerelle vitrée en bandeau,
##   pyramide de veille sur le toit, mât à plateformes et dôme radar ;
## - à l'arrière, le bloc de la soute monte droit jusqu'au pont d'envol, qui
##   s'étend jusqu'au tableau arrière.
##
## Deux parties : `Hull` (coques, structure, plage avant, toujours visibles)
## et `Upper` (superstructure, pont d'envol, mât), que le navire efface en
## coupe (`RequinShip`).
##
## Repère : l'avant vers -Z, l'origine à la flottaison, au milieu.

## Hauteurs : pont principal, pont de la passerelle, pont d'envol (dessus).
const MAIN := 8.0
const BRIDGE := 12.5
const TOP := 17.0
## Coques : écartement (axe), demi-largeur en haut, bouchain (y), fond.
const HULL_X := 18.0
const HULL_HALF := 7.5
const KNUCKLE_Y := 3.0
const KEEL := -4.0
## Bouts : pointe des étraves, tableau arrière.
const BOW := -95.0
const STERN := 90.0
## Structure entre les coques : dessous, avant de la voûte.
const DECK_UNDER := 4.5
const ARCH_FRONT := -60.0
const ARCH_BACK := -52.0
## Voûte avant entre les coques : hauteur au pied (contre les coques) et au
## sommet ; avant de la plage en chevron : pointe et coins (contre les
## coques, puis au bord).
const ARCH_SIDE_Y := 2.4
const ARCH_TOP_Y := 6.4
const CHEVRON_TIP := -67.0
const CHEVRON_SIDE := -63.5
const FOREDECK_SIDE := -61.0
## Superstructure : avant (pied, à la passerelle), arrière ; demi-largeur au
## pont principal et au toit ; vitrage de la passerelle.
const HOUSE_FRONT := -50.0
const HOUSE_BACK := 10.0
const HOUSE_HALF := 24.0
const ROOF_HALF := 22.5
const WINDOW_FOOT := -47.5
const WINDOW_HEAD := -44.0
## Bloc de la soute et pont d'envol.
const DECK_HALF := 25.0
## Pyramide de veille, mât.
const PYRAMID := Rect2(-9.0, -42.0, 18.0, 18.0)
const PYRAMID_TOP := 21.5
const MAST := Vector3(0.0, 21.5, -32.0)
const MAST_TOP := 31.0
## Tourelle du canon (plage avant).
const GUN := Vector3(0.0, MAIN, -57.0)

## Ouvertures du plateau du dessus (trémie, puits d'ascenseur), x et z ;
## renseignées par le navire avant la construction.
var holes: Array[Rect2] = []

## Numéro peint sur les flancs.
@export var hull_number: String = "R 01":
	set(value):
		hull_number = value
		if is_inside_tree():
			_build()


func _ready() -> void:
	_build()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	_materials = {
		&"hull": _plain(Color(0.42, 0.45, 0.48), 0.75, 0.35),
		&"hull_dark": _plain(Color(0.32, 0.35, 0.38), 0.75, 0.35),
		&"boot": _plain(Color(0.45, 0.12, 0.1), 0.8, 0.2),
		&"deck": _plain(Color(0.27, 0.29, 0.3), 0.9, 0.2),
		&"pad": _plain(Color(0.33, 0.36, 0.34), 0.95, 0.1),
		&"glass": _plain(Color(0.06, 0.08, 0.1), 0.15, 0.6),
		&"steel": _plain(Color(0.5, 0.52, 0.54), 0.5, 0.6),
		&"dark": _plain(Color(0.1, 0.11, 0.12), 0.7, 0.3),
		&"white": _plain(Color(0.9, 0.9, 0.88), 0.7, 0.0),
		&"yellow": _plain(Color(0.9, 0.72, 0.12), 0.7, 0.0),
		&"dome": _plain(Color(0.55, 0.55, 0.6), 0.4, 0.2),
		&"tan": _plain(Color(0.58, 0.5, 0.36), 0.9, 0.0),
		&"red": _glow(Color(1.0, 0.15, 0.1)),
		&"green": _glow(Color(0.2, 1.0, 0.3)),
	}
	for side: float in [-1.0, 1.0]:
		_build_hull(side)
	_build_cross_deck()
	_build_foredeck()
	_commit("Hull")
	_build_house()
	_build_hold_block()
	_build_pyramid()
	_build_mast()
	_build_details()
	var upper := _commit("Upper")
	_build_numbers(upper)


# --- Coques ---------------------------------------------------------------------

## Couple d'une coque à `z` : demi-largeur au bouchain `knuckle`, haut du
## pont `top`, fond `keel`, part `tuck` de la demi-largeur gardée au pont
## (flancs rentrants au-dessus du bouchain).
func _hull_ring(center: float, z: float, knuckle: float, top: float, keel: float, tuck: float) -> PackedVector3Array:
	var chine := minf(KNUCKLE_Y, top * 0.42)
	var flat: Array[Vector2] = [
		Vector2(knuckle * tuck, top), Vector2(knuckle, chine), Vector2(knuckle * 0.73, 0.0), Vector2(knuckle * 0.31, keel * 0.85), Vector2(0.0, keel),
		Vector2(-knuckle * 0.31, keel * 0.85), Vector2(-knuckle * 0.73, 0.0), Vector2(-knuckle, chine), Vector2(-knuckle * tuck, top),
	]
	var ring := PackedVector3Array()
	for p in flat:
		ring.append(Vector3(center + p.x, p.y, z))
	return ring


## Coque `side` : étrave perce-vagues inversée (la pointe à la flottaison,
## l'arête du haut et le pied qui reculent), avant haut à facettes, flancs
## rentrants au-dessus du bouchain, puis section pleine jusqu'au tableau.
func _build_hull(side: float) -> void:
	var center := side * HULL_X
	var wide := HULL_HALF * 1.12
	# [z, part de la demi-largeur, haut, fond, part gardée au pont]
	var stations: Array = [
		[BOW, 0.05, 3.6, -1.0, 1.0], [-90.0, 0.32, 4.9, -2.6, 0.66], [-82.0, 0.6, 6.1, -3.4, 0.66],
		[-73.0, 0.84, 7.1, KEEL, 0.74], [-65.0, 0.96, 7.7, KEEL, 0.84], [-59.0, 1.0, MAIN, KEEL, 0.89],
		[84.0, 1.0, MAIN, KEEL, 0.89], [STERN, 0.97, MAIN, -3.2, 0.89],
	]
	var rings: Array[PackedVector3Array] = []
	for k in stations.size():
		var st: Array = stations[k]
		var ring := _hull_ring(center, st[0], wide * st[1], st[2], st[3], st[4])
		if k == 0:
			# Étrave inversée : au-dessus de l'eau l'arête recule, dessous le
			# pied aussi ; la pointe reste à la flottaison.
			for n in ring.size():
				var y := ring[n].y
				ring[n].z += y * 0.9 if y > 0.0 else -y * 1.4
		rings.append(ring)
	var last_bow := 4
	_loft(rings, func(s: int, i: int) -> StringName:
		# Dessus : gris de coque sur l'étrave, platelage ensuite ; fond rouge
		# sous la flottaison, flancs gris.
		if i == 8:
			return &"hull" if s <= last_bow else &"deck"
		if i >= 2 and i <= 5:
			return &"boot"
		return &"hull" if i == 0 or i == 7 else &"hull_dark")
	# Ligne de flottaison : liseré clair (pas sur la pointe de l'étrave).
	for k in range(1, stations.size() - 1):
		var za: float = stations[k][0]
		var zb: float = stations[k + 1][0]
		var ha: float = wide * stations[k][1] * 0.73
		var hb: float = wide * stations[k + 1][1] * 0.73
		for edge: float in [-1.0, 1.0]:
			var pa := Vector3(center + edge * ha, 0.05, za)
			var pb := Vector3(center + edge * hb, 0.05, zb)
			_quad(&"white", pa, pb, pb + Vector3.UP * 0.25, pa + Vector3.UP * 0.25, Vector3(center, 0.1, (za + zb) * 0.5))


## Structure entre les coques : à l'avant, un chevron qui plonge du pont
## jusqu'à la voûte en ogive (sommet au milieu), puis le dessous en ogive
## jusqu'au tableau.
func _build_cross_deck() -> void:
	var inner := HULL_X - HULL_HALF + 0.2
	var top_l := Vector3(-inner, MAIN, CHEVRON_SIDE)
	var top_c := Vector3(0.0, MAIN, CHEVRON_TIP)
	var top_r := Vector3(inner, MAIN, CHEVRON_SIDE)
	var arch: Array[Vector3] = [Vector3(-inner, ARCH_SIDE_Y, ARCH_FRONT), Vector3(0.0, ARCH_TOP_Y, ARCH_FRONT + 2.0), Vector3(inner, ARCH_SIDE_Y, ARCH_FRONT)]
	var inside := Vector3(0.0, MAIN, -40.0)
	_quad(&"hull_dark", top_l, top_c, arch[1], arch[0], inside)
	_quad(&"hull_dark", top_c, top_r, arch[2], arch[1], inside)
	# Dessous en ogive : de la voûte avant à `ARCH_BACK`, puis au tableau.
	var under: Array = [arch]
	for z: float in [ARCH_BACK, STERN]:
		under.append([Vector3(-inner, DECK_UNDER, z), Vector3(0.0, DECK_UNDER + 1.4, z), Vector3(inner, DECK_UNDER, z)])
	for k in under.size() - 1:
		var a: Array = under[k]
		var b: Array = under[k + 1]
		for n in 2:
			_quad(&"hull_dark", a[n], a[n + 1], b[n + 1], b[n], Vector3(0.0, MAIN + 5.0, (a[0].z + b[0].z) * 0.5))
	# Tableau arrière entre les coques.
	var stern: Array = under[under.size() - 1]
	_quad(&"hull_dark", stern[0], stern[2], Vector3(inner, MAIN, STERN), Vector3(-inner, MAIN, STERN), Vector3(0.0, MAIN * 0.5, 0.0))
	_tri(&"hull_dark", stern[0], stern[1], stern[2], Vector3(0.0, MAIN, 0.0))


## Plage avant : platelage de bord à bord, son avant en chevron au-dessus de
## la voûte, bordé d'un liseré ; chasse-mer et tourelle furtive du canon.
func _build_foredeck() -> void:
	var front: Array[Vector2] = [
		Vector2(-DECK_HALF - 0.5, FOREDECK_SIDE), Vector2(-(HULL_X - HULL_HALF + 0.2), CHEVRON_SIDE), Vector2(0.0, CHEVRON_TIP),
		Vector2(HULL_X - HULL_HALF + 0.2, CHEVRON_SIDE), Vector2(DECK_HALF + 0.5, FOREDECK_SIDE),
	]
	var back := HOUSE_FRONT + 0.5
	var below := Vector3(0.0, 0.0, -55.0)
	for k in front.size() - 1:
		var a := front[k]
		var b := front[k + 1]
		_quad(&"deck", Vector3(a.x, MAIN, a.y), Vector3(b.x, MAIN, b.y), Vector3(b.x, MAIN, back), Vector3(a.x, MAIN, back), below)
		# Tranche du pont et liseré jaune le long du bord.
		_quad(&"hull", Vector3(a.x, MAIN, a.y), Vector3(b.x, MAIN, b.y), Vector3(b.x, MAIN - 0.35, b.y), Vector3(a.x, MAIN - 0.35, a.y), Vector3(0.0, MAIN, -40.0))
		var inward := 0.35
		_quad(&"yellow", Vector3(a.x, MAIN + 0.02, a.y + inward), Vector3(b.x, MAIN + 0.02, b.y + inward), Vector3(b.x, MAIN + 0.02, b.y + inward + 0.12), Vector3(a.x, MAIN + 0.02, a.y + inward + 0.12), below)
	for side: float in [-1.0, 1.0]:
		_quad(&"hull", Vector3(side * 4.0, MAIN, -62.5), Vector3(side * 13.0, MAIN, -59.5), Vector3(side * 13.0, MAIN + 0.9, -59.8), Vector3(side * 4.0, MAIN + 0.9, -62.8), Vector3(0, MAIN, -50))
	# Tourelle furtive : socle, masque à facettes, tube.
	_loft([
		_rect_ring(GUN + Vector3(0, 0.0, 0.3), 1.9, 2.4), _rect_ring(GUN + Vector3(0, 1.0, 0.2), 1.9, 2.3), _rect_ring(GUN + Vector3(0, 1.9, 0.6), 1.1, 1.5),
	], func(_s: int, _i: int) -> StringName: return &"hull")
	_cylinder(&"steel", GUN + Vector3(0, 1.2, -2.0), GUN + Vector3(0, 1.3, -6.5), 0.12, 8)
	_cylinder(&"hull", GUN + Vector3(0, 1.2, -1.9), GUN + Vector3(0, 1.22, -3.0), 0.3, 8)


## Rectangle horizontal à `center`, demi-largeur `half_x`, demi-longueur
## `half_z`, coins chanfreinés.
static func _rect_ring(center: Vector3, half_x: float, half_z: float) -> PackedVector3Array:
	var c := 0.35
	var flat: Array[Vector2] = [
		Vector2(-half_x + c, -half_z), Vector2(half_x - c, -half_z), Vector2(half_x, -half_z + c), Vector2(half_x, half_z - c),
		Vector2(half_x - c, half_z), Vector2(-half_x + c, half_z), Vector2(-half_x, half_z - c), Vector2(-half_x, -half_z + c),
	]
	var ring := PackedVector3Array()
	for p in flat:
		ring.append(center + Vector3(p.x, 0.0, p.y))
	return ring


# --- Superstructure ---------------------------------------------------------------

## Coupe de la superstructure à `z` : flancs rentrants du pont principal au
## toit, `front` : hauteur de la face avant (pied, vitrage, toit).
func _house_ring(z: float, floor_y: float, top_y: float) -> PackedVector3Array:
	var mid := lerpf(HOUSE_HALF, ROOF_HALF, (BRIDGE - MAIN) / (TOP - MAIN))
	return PackedVector3Array([
		Vector3(-ROOF_HALF, top_y, z), Vector3(ROOF_HALF, top_y, z), Vector3(mid, minf(BRIDGE, top_y), z), Vector3(HOUSE_HALF, floor_y, z),
		Vector3(-HOUSE_HALF, floor_y, z), Vector3(-mid, minf(BRIDGE, top_y), z),
	])


func _build_house() -> void:
	# Face avant : un pied incliné (pont principal -> passerelle), le bandeau
	# vitré (passerelle -> toit), le toit.
	var foot := _house_ring(HOUSE_FRONT, MAIN, MAIN + 0.01)
	var sill := _house_ring(WINDOW_FOOT, MAIN, BRIDGE)
	var head := _house_ring(WINDOW_HEAD, MAIN, TOP)
	var back := _house_ring(HOUSE_BACK + 1.0, MAIN, TOP)
	_loft([foot, sill, head, back], func(s: int, i: int) -> StringName:
		if i == 0:
			return &"deck"
		if s == 1 and (i == 0 or i == 1 or i == 5):
			return &"glass"
		if i == 3:
			return &""
		return &"hull")
	# Hublots du pont principal et de la passerelle, le long des flancs.
	var mid := lerpf(HOUSE_HALF, ROOF_HALF, (BRIDGE - MAIN) / (TOP - MAIN))
	for side: float in [-1.0, 1.0]:
		var z := -38.0
		while z < 6.0:
			for level: Vector2 in [Vector2(MAIN + 2.2, HOUSE_HALF), Vector2(BRIDGE + 2.0, mid)]:
				var x := side * (lerpf(HOUSE_HALF, ROOF_HALF, (level.x - MAIN) / (TOP - MAIN)) + 0.06)
				_box(&"glass", Vector3(x, level.x, z), Vector3(0.1, 0.7, 1.4))
			z += 7.0
		# Portes étanches sur les flancs.
		_box(&"hull_dark", Vector3(side * (HOUSE_HALF - 0.1), MAIN + 1.1, -18.0), Vector3(0.12, 2.2, 1.2))


func _build_hold_block() -> void:
	# Flancs droits du pont principal au pont d'envol, un peu rentrants.
	for side: float in [-1.0, 1.0]:
		var low := side * DECK_HALF
		var high := side * (DECK_HALF - 0.6)
		_quad(&"hull", Vector3(low, MAIN, HOUSE_BACK), Vector3(low, MAIN, STERN), Vector3(high, TOP, STERN), Vector3(high, TOP, HOUSE_BACK), Vector3(0, 12, 50))
		# Bandeau sombre (sabords de la soute fermés).
		for k in 4:
			var z := 22.0 + k * 18.0
			_quad(&"hull_dark", Vector3(low + side * 0.05, MAIN + 1.5, z - 6.0), Vector3(low + side * 0.05, MAIN + 1.5, z + 6.0),
				Vector3(side * (DECK_HALF - 0.25) + side * 0.05, MAIN + 6.0, z + 6.0), Vector3(side * (DECK_HALF - 0.25) + side * 0.05, MAIN + 6.0, z - 6.0), Vector3(0, 12, z))
		# Raccord avec la superstructure.
		_quad(&"hull", Vector3(side * HOUSE_HALF, MAIN, HOUSE_BACK + 1.0), Vector3(low, MAIN, HOUSE_BACK), Vector3(high, TOP, HOUSE_BACK), Vector3(side * ROOF_HALF, TOP, HOUSE_BACK + 1.0), Vector3(0, 12, 0))
	# Tableau arrière, au-dessus de la structure.
	_quad(&"hull", Vector3(-DECK_HALF, MAIN, STERN), Vector3(DECK_HALF, MAIN, STERN), Vector3(DECK_HALF - 0.6, TOP, STERN), Vector3(-DECK_HALF + 0.6, TOP, STERN), Vector3(0, 12, 0))
	# Pont d'envol et toit de la superstructure : un seul plateau, percé de
	# la trémie de l'escalier et des puits d'ascenseur (`holes`).
	for rect in split(top_area(), holes):
		_box(&"deck", Vector3(rect.get_center().x, TOP - 0.15, rect.get_center().y), Vector3(rect.size.x, 0.3, rect.size.y))
	# Aires de pose : cercle et croix peints sur chaque ascenseur (sur le
	# plateau de l'ascenseur, voir `AircraftLift`), numéros à côté.


func _build_pyramid() -> void:
	var base := PYRAMID
	var shrink := Vector2(5.0, 6.0)
	var bottom := _rect_ring(Vector3(base.get_center().x, TOP, base.get_center().y), base.size.x * 0.5, base.size.y * 0.5)
	var middle := _rect_ring(Vector3(0, TOP + 2.0, base.get_center().y + 0.5), base.size.x * 0.5 - 1.2, base.size.y * 0.5 - 1.0)
	var top := _rect_ring(Vector3(0, PYRAMID_TOP, base.get_center().y + 2.0), base.size.x * 0.5 - shrink.x, base.size.y * 0.5 - shrink.y)
	_loft([bottom, middle, top], func(s: int, i: int) -> StringName: return &"glass" if s == 0 and (i == 0 or i == 7 or i == 1) else &"hull")


func _build_mast() -> void:
	# Pied en tripode, fût, deux plateformes, vergue, dôme radar.
	for leg: Vector3 in [Vector3(-2.2, 0, 1.5), Vector3(2.2, 0, 1.5), Vector3(0, 0, -2.0)]:
		_cylinder(&"hull", MAST + leg, MAST + Vector3(0, 5.0, 0) + leg * 0.2, 0.25, 6)
	_cylinder(&"hull", MAST + Vector3(0, 4.5, 0), MAST + Vector3(0, MAST_TOP - MAST.y, 0), 0.35, 8)
	_box(&"hull", MAST + Vector3(0, 5.0, 0), Vector3(4.5, 0.3, 3.5))
	_box(&"hull", MAST + Vector3(0, 7.5, 0), Vector3(6.5, 0.25, 1.2))
	for side: float in [-1.0, 1.0]:
		_box(&"dome", MAST + Vector3(side * 2.4, 7.9, 0), Vector3(0.5, 0.6, 0.5))
	_cylinder(&"dome", MAST + Vector3(0, MAST_TOP - MAST.y, 0), MAST + Vector3(0, MAST_TOP - MAST.y + 1.6, 0), 1.0, 12)
	_cylinder(&"dark", MAST + Vector3(0, MAST_TOP - MAST.y + 1.6, 0), MAST + Vector3(0, MAST_TOP - MAST.y + 4.0, 0), 0.05, 4)
	# Feux de mât.
	_box(&"red", MAST + Vector3(0, MAST_TOP - MAST.y + 4.0, 0), Vector3(0.2, 0.2, 0.2))
	# Radar de surveillance sur le devant de la pyramide.
	var radar := Vector3(0, PYRAMID_TOP, PYRAMID.position.y + 5.0)
	_cylinder(&"hull", radar, radar + Vector3(0, 1.4, 0), 0.2, 6)
	_box(&"steel", radar + Vector3(0, 1.5, 0), Vector3(3.6, 0.25, 0.3))


func _build_details() -> void:
	# Antennes fouet sur le toit.
	for at: Vector3 in [Vector3(-14, TOP, -38), Vector3(14, TOP, -38), Vector3(-18, TOP, 4), Vector3(18, TOP, 4)]:
		_cylinder(&"dark", at, at + Vector3(0, 8.0, 0), 0.05, 4)
	# Tourelles de défense rapprochée et lanceurs aux angles du toit.
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 17.5, TOP, -40.0)
		_cylinder(&"hull", at, at + Vector3(0, 1.0, 0), 1.0, 8)
		_box(&"white", at + Vector3(0, 1.9, 0), Vector3(1.4, 1.8, 1.6))
		_cylinder(&"dark", at + Vector3(0, 1.6, -0.8), at + Vector3(0, 1.7, -2.8), 0.08, 6)
		# Conteneurs de radeaux de survie (bâchés).
		for k in 3:
			_box(&"tan", Vector3(side * (ROOF_HALF - 1.2), TOP + 0.45, -12.0 + k * 2.0), Vector3(1.4, 0.9, 1.6))
		# Feux de position.
		_box(&"green" if side > 0.0 else &"red", Vector3(side * (ROOF_HALF + 0.05), TOP - 1.0, WINDOW_HEAD + 3.0), Vector3(0.1, 0.4, 0.4))
	# Lisse jaune du pont d'envol.
	for side: float in [-1.0, 1.0]:
		_box(&"yellow", Vector3(side * (DECK_HALF - 0.7), TOP + 0.05, (HOUSE_BACK + STERN) * 0.5), Vector3(0.25, 0.1, STERN - HOUSE_BACK))
	_box(&"yellow", Vector3(0, TOP + 0.05, STERN - 0.2), Vector3(2.0 * (DECK_HALF - 0.6), 0.1, 0.25))


func _build_numbers(parent: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		var label := Label3D.new()
		label.text = hull_number
		label.font_size = 320
		label.pixel_size = 0.01
		label.outline_size = 0
		label.modulate = Color(0.95, 0.95, 0.95)
		label.double_sided = false
		label.position = Vector3(side * (HULL_X + HULL_HALF + 0.7), 4.8, -40.0)
		label.rotation.y = side * PI * 0.5
		parent.add_child(label)


## Plateau du dessus : toit de la superstructure et pont d'envol (x, z).
static func top_area() -> Rect2:
	return Rect2(-(DECK_HALF - 0.6), WINDOW_HEAD, 2.0 * (DECK_HALF - 0.6), STERN - WINDOW_HEAD)


## Découpe `area` en rectangles qui évitent les `holes` (bandes en z, puis
## morceaux en x).
static func split(area: Rect2, holes: Array[Rect2]) -> Array[Rect2]:
	var cuts: Array[float] = [area.position.y, area.end.y]
	for hole in holes:
		for z: float in [hole.position.y, hole.end.y]:
			if z > area.position.y and z < area.end.y:
				cuts.append(z)
	cuts.sort()
	var out: Array[Rect2] = []
	for i in cuts.size() - 1:
		var z0 := cuts[i]
		var z1 := cuts[i + 1]
		if z1 - z0 < 0.001:
			continue
		var mid := (z0 + z1) * 0.5
		var spans: Array[Vector2] = [Vector2(area.position.x, area.end.x)]
		for hole in holes:
			if mid <= hole.position.y or mid >= hole.end.y:
				continue
			var next: Array[Vector2] = []
			for span in spans:
				if hole.end.x <= span.x or hole.position.x >= span.y:
					next.append(span)
					continue
				if hole.position.x > span.x:
					next.append(Vector2(span.x, hole.position.x))
				if hole.end.x < span.y:
					next.append(Vector2(hole.end.x, span.y))
			spans = next
		for span in spans:
			if span.y - span.x > 0.001:
				out.append(Rect2(span.x, z0, span.y - span.x, z1 - z0))
	return out

@tool
class_name PelicanModel
extends FacetModel
## P-07 « Pélican », cargo à décollage vertical (conception originale) dont la
## silhouette est celle de l'oiseau, construit en code (1 unité = 1 m) :
##
## - corps rond et ventru, dos bleu pétrole, ventre crème, filet orange ;
## - tête ronde à verrière panoramique, prolongée d'un long bec orange à
##   poche ;
## - grandes ailes hautes en « M » (elles montent puis retombent), un gros
##   propulseur rond au bout, quatre rémiges au-delà ;
## - deux propulseurs plus petits sur des ailerons, à l'arrière ;
## - queue effilée au-dessus de la rampe, en éventail de plumes ;
## - pattes courtes à pieds palmés.
##
## Les propulseurs basculent (`thruster_tilt` : 0 vers le bas, 1 vers
## l'arrière). La porte-rampe est animée par `Pelican` ; l'intérieur est dans
## `PelicanInterior`, et la coque le contient partout.
##
## Repère : l'avant vers -Z, posé au sol (y = 0).

const BACK_BLUE := Color(0.1, 0.25, 0.31)
const BACK_WORN := Color(0.15, 0.31, 0.36)
const HULL_DARK := Color(0.07, 0.1, 0.12)
const BELLY := Color(0.74, 0.71, 0.62)
const ORANGE := Color(0.88, 0.42, 0.08)
const POUCH := Color(0.9, 0.62, 0.25)
const METAL := Color(0.38, 0.39, 0.4)

## Corps : avant (cloison de la tête) et arrière (z), demi-largeur, bas, haut.
const FRONT := -28.0
const BACK := 26.0
const HALF := 9.3
const BOTTOM := 0.7
const TOP := 13.1
## Sections du bec à l'arrière : z, demi-largeur, bas, haut, rondeur
## (2 : ellipse ; plus : plus carré).
const SECTIONS: Array[Array] = [
	[-52.0, 0.25, 4.1, 4.7, 2.0], [-50.5, 1.0, 4.2, 5.7, 2.0], [-47.0, 1.75, 3.7, 6.5, 2.0], [-43.0, 2.35, 2.8, 7.2, 2.0],
	[-39.5, 3.3, 2.5, 8.4, 2.1], [-37.0, 5.6, 2.5, 10.6, 2.3], [-34.0, 8.2, 1.9, 12.2, 2.7], [-28.0, 9.2, 1.0, 13.0, 3.1],
	[-14.0, 9.5, 0.65, 13.2, 3.0], [0.0, 9.5, 0.6, 13.2, 3.0], [14.0, 9.3, 0.75, 13.1, 3.1], [26.0, 8.9, 1.2, 12.9, 3.5],
]
const RING := 48
## Début du bec ; verrière : de z à z, et hauteur de son bord.
const BEAK := -38.0
const GLASS := Vector2(-37.2, -29.0)
const GLASS_SILL := 8.0
## Ouverture arrière : demi-largeur, seuil et haut.
const DOOR_HALF := 5.0
const DOOR_SILL := 2.4
const DOOR_TOP := 8.6
## Bout de la queue (z).
const TAIL := 39.0
## Ailes : |x|, hauteur, bord d'attaque, bord de fuite (z), épaisseur.
const WING: Array[Array] = [
	[6.0, 11.4, -19.0, 9.0, 2.8], [10.5, 13.2, -18.0, 7.5, 2.4], [15.5, 14.6, -16.0, 5.0, 1.9], [20.0, 13.4, -13.5, 2.5, 1.5], [24.0, 10.6, -11.0, 0.5, 1.2],
]
const STUB: Array[Array] = [[7.0, 9.4, 11.0, 22.0, 1.6], [13.0, 10.0, 13.5, 21.5, 1.0]]
## Propulseurs : |x|, hauteur, z, rayon, longueur.
const THRUSTERS: Array[Array] = [[27.4, 10.0, -5.5, 3.7, 5.6], [15.4, 10.0, 17.5, 2.5, 4.2]]
## Pattes (|x|, z).
const LEGS: Array[Vector2] = [Vector2(6.6, -21.0), Vector2(6.6, 19.0)]

@export_range(0.0, 1.0) var thruster_tilt: float = 0.0:
	set(value):
		thruster_tilt = clampf(value, 0.0, 1.0)
		for pivot in _thrusters:
			pivot.rotation.x = -thruster_tilt * PI * 0.5

## Régime (0 : arrêt, 1 : plein régime) : éclat des brûleurs.
var burn: float = 0.0:
	set(value):
		burn = value
		if _materials.has(&"burner"):
			(_materials[&"burner"] as StandardMaterial3D).emission_energy_multiplier = lerpf(0.4, 7.0, burn)

## Marquages au pochoir : l'occlusion n'estompe pas les textes, `Pelican` les
## cache avec la coque.
var markings: Node3D

var _thrusters: Array[Node3D] = []


func _ready() -> void:
	for child in get_children():
		child.free()
	_thrusters.clear()
	_materials = {
		&"hull": _plain(BACK_BLUE, 0.5, 0.35), &"worn": _plain(BACK_WORN, 0.65, 0.3), &"dark": _plain(HULL_DARK, 0.75, 0.3),
		&"belly": _plain(BELLY, 0.7, 0.15), &"orange": _plain(ORANGE, 0.55, 0.15), &"pouch": _plain(POUCH, 0.65, 0.05),
		&"metal": _plain(METAL, 0.4, 0.7), &"glass": _glass(),
		&"lit": _glow(Color(1.0, 0.86, 0.6)), &"red": _glow(Color(1.0, 0.15, 0.1)), &"green": _glow(Color(0.2, 1.0, 0.4)),
		&"burner": _glow(Color(1.0, 0.5, 0.15)),
	}
	_build_body()
	_build_rear()
	_build_tail()
	_build_canopy_frame()
	_build_details()
	for side: float in [-1.0, 1.0]:
		_build_wing(side, WING, &"hull")
		_build_wing(side, STUB, &"worn")
		_build_feathers(side)
		_build_legs(side)
	_commit("Hull")
	for at in THRUSTERS:
		for side: float in [-1.0, 1.0]:
			_build_thruster(side, at)
	_build_markings()
	thruster_tilt = thruster_tilt
	burn = burn


func _glass() -> StandardMaterial3D:
	var material := _plain(Color(0.3, 0.5, 0.56, 0.32), 0.05, 0.4)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


# --- Surfaces courbes -------------------------------------------------------

## Section du corps en `z` : [demi-largeur, bas, haut, rondeur], en courbe
## continue entre les `SECTIONS`.
static func body_section(z: float) -> PackedFloat32Array:
	var last := SECTIONS.size() - 1
	var i := 0
	while i < last - 1 and z > float(SECTIONS[i + 1][0]):
		i += 1
	var a := SECTIONS[i]
	var b := SECTIONS[i + 1]
	var pre := SECTIONS[maxi(i - 1, 0)]
	var post := SECTIONS[mini(i + 2, last)]
	var t := clampf(inverse_lerp(a[0], b[0], z), 0.0, 1.0)
	var span := float(b[0]) - float(a[0])
	var out := PackedFloat32Array()
	for k in range(1, 5):
		out.append(cubic_interpolate_in_time(a[k], b[k], pre[k], post[k], t, span, minf(float(pre[0]) - float(a[0]), -0.01), maxf(float(post[0]) - float(a[0]), span + 0.01)))
	return out


## Contour en superellipse, `RING` points, à partir du flanc droit et en
## montant.
static func contour(z: float, half: float, bottom: float, top: float, power: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in RING:
		var angle := TAU * i / RING
		var c := cos(angle)
		var s := sin(angle)
		points.append(Vector3(signf(c) * pow(absf(c), 2.0 / power) * half, (bottom + top) * 0.5 + signf(s) * pow(absf(s), 2.0 / power) * (top - bottom) * 0.5, z))
	return points


static func body_ring(z: float) -> PackedVector3Array:
	var s := body_section(z)
	return contour(z, s[0], s[1], s[2], s[3])


## Point de la peau du flanc `side` à la hauteur `y`, décollé de `off`.
static func flank(z: float, y: float, side: float, off: float = 0.0) -> Vector3:
	var s := body_section(z)
	var dy := clampf(absf(y - (s[1] + s[2]) * 0.5) / ((s[2] - s[1]) * 0.5), 0.0, 1.0)
	return Vector3(side * (s[0] * pow(1.0 - pow(dy, s[3]), 1.0 / s[3]) + off), y, z)


## Peau lisse tendue entre des contours de même taille ; `key_for(s, i)` donne
## le matériau d'une maille (vide : ouverte). `closed` : contours fermés.
func _smooth(rings: Array[PackedVector3Array], key_for: Callable, closed: bool = true) -> void:
	var count := rings[0].size()
	var normals: Array[PackedVector3Array] = []
	for s in rings.size():
		var middle := _centroid(rings[s])
		var line := PackedVector3Array()
		for i in count:
			var next := (i + 1) % count if closed else mini(i + 1, count - 1)
			var before := (i - 1 + count) % count if closed else maxi(i - 1, 0)
			var around := rings[s][next] - rings[s][before]
			var along := rings[mini(s + 1, rings.size() - 1)][i] - rings[maxi(s - 1, 0)][i]
			var normal := around.cross(along).normalized()
			line.append(normal if normal.dot(rings[s][i] - middle) >= 0.0 else -normal)
		normals.append(line)
	for s in rings.size() - 1:
		for i in (count if closed else count - 1):
			var key: StringName = key_for.call(s, i)
			if key == &"":
				continue
			var j := (i + 1) % count
			_smooth_tri(key, [rings[s][i], rings[s][j], rings[s + 1][j]], [normals[s][i], normals[s][j], normals[s + 1][j]])
			_smooth_tri(key, [rings[s][i], rings[s + 1][j], rings[s + 1][i]], [normals[s][i], normals[s + 1][j], normals[s + 1][i]])


func _smooth_tri(key: StringName, p: Array, n: Array) -> void:
	var face: Vector3 = ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0])
	if face.length_squared() < 1e-10:
		return
	# Face avant dans le sens des aiguilles d'une montre (Godot).
	var order: Array[int] = [0, 1, 2]
	if face.dot((n[0] as Vector3) + n[1] + n[2]) > 0.0:
		order = [0, 2, 1]
	if not _tools.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(_materials[key])
		_tools[key] = tool
	var surface: SurfaceTool = _tools[key]
	for i in order:
		var at: Vector3 = p[i]
		surface.set_normal(n[i])
		surface.set_uv(Vector2(at.x + at.z, at.y) * 0.5)
		surface.add_vertex(at)


## Pièce tournée autour de l'axe vertical : `profile` en (rayon, hauteur),
## parcouru l'extérieur à droite. Arêtes vives entre les segments.
func _lathe(key: StringName, profile: Array[Vector2], sides: int = 28) -> void:
	for s in profile.size() - 1:
		var a := profile[s]
		var b := profile[s + 1]
		var flat := Vector2(b.y - a.y, a.x - b.x).normalized()
		for i in sides:
			var u := Vector2.from_angle(TAU * i / sides)
			var v := Vector2.from_angle(TAU * (i + 1) / sides)
			var at := func(d: Vector2, p: Vector2) -> Vector3: return Vector3(d.x * p.x, p.y, d.y * p.x)
			var nu := Vector3(u.x * flat.x, flat.y, u.y * flat.x)
			var nv := Vector3(v.x * flat.x, flat.y, v.y * flat.x)
			_smooth_tri(key, [at.call(u, a), at.call(v, a), at.call(v, b)], [nu, nv, nv])
			_smooth_tri(key, [at.call(u, a), at.call(v, b), at.call(u, b)], [nu, nv, nu])


## Pièce plaquée sur le flanc, de `from` à `to` (z, y).
func _patch(key: StringName, side: float, from: Vector2, to: Vector2, off: float = 0.04) -> void:
	var columns := maxi(1, ceili(absf(to.x - from.x) / 1.5))
	var rows := maxi(1, ceili(absf(to.y - from.y) / 0.8))
	for c in columns:
		for r in rows:
			var z0 := lerpf(from.x, to.x, float(c) / columns)
			var z1 := lerpf(from.x, to.x, float(c + 1) / columns)
			var y0 := lerpf(from.y, to.y, float(r) / rows)
			var y1 := lerpf(from.y, to.y, float(r + 1) / rows)
			_quad(key, flank(z0, y0, side, off), flank(z1, y0, side, off), flank(z1, y1, side, off), flank(z0, y1, side, off), Vector3(0.0, (y0 + y1) * 0.5, z0))


# --- Corps ------------------------------------------------------------------

func _build_body() -> void:
	# Un contour par mètre, et de fins joints sombres entre les panneaux.
	var cuts: Array[float] = []
	var z := float(SECTIONS[0][0])
	while z < BACK - 0.01:
		cuts.append(z)
		z += 0.5 if z < FRONT else 1.0
	cuts.append(BACK)
	var seams: Array[float] = [BEAK, -28.0, -20.0, -11.0, -2.0, 7.0, 16.0]
	for seam in seams:
		cuts.append(seam + 0.14)
	cuts.sort()
	var rings: Array[PackedVector3Array] = []
	for cut in cuts:
		rings.append(body_ring(cut))
	_smooth(rings, func(s: int, i: int) -> StringName:
		var at := (cuts[s] + cuts[s + 1]) * 0.5
		var y := (rings[s][i].y + rings[s][(i + 1) % RING].y + rings[s + 1][i].y) / 3.0
		# Bas du contour : du tiers inférieur d'un flanc à l'autre.
		var low := i >= RING / 2 + 3 and i < RING - 3
		if at < -50.0:
			return &"dark"
		if at < BEAK:
			return &"pouch" if i >= RING / 2 else &"orange"
		for seam in seams:
			if at > seam and at < seam + 0.14:
				return &"dark"
		if at > GLASS.x and at < GLASS.y and y > GLASS_SILL:
			return &"glass"
		return &"belly" if low else &"hull")
	# Plancher sombre de la tête, à bâbord du poste : on ne voit pas le vide.
	_box(&"dark", Vector3(-3.2, 6.9, -31.2), Vector3(9.2, 0.2, 6.2))
	_box(&"metal", Vector3(-3.4, 7.5, -29.6), Vector3(6.0, 1.1, 1.8))


## Verrière : montants sur les contours et les génératrices.
func _build_canopy_frame() -> void:
	for at: float in [GLASS.x, -35.0, -32.0, GLASS.y]:
		var ring := body_ring(at)
		for i in RING:
			var j := (i + 1) % RING
			if ring[i].y > GLASS_SILL - 0.1 and ring[j].y > GLASS_SILL - 0.1:
				_cylinder(&"dark", ring[i], ring[j], 0.11, 6)
	for i: int in [4, 8, 12, 16, 20]:
		var at := GLASS.x
		while at < GLASS.y - 0.01:
			var a := body_ring(at)[i]
			var b := body_ring(minf(at + 1.0, GLASS.y))[i]
			if a.y > GLASS_SILL and b.y > GLASS_SILL:
				_cylinder(&"dark", a, b, 0.1, 6)
			at += 1.0
	for side: float in [-1.0, 1.0]:
		var at := GLASS.x
		while at < GLASS.y - 0.01:
			_cylinder(&"orange", flank(at, GLASS_SILL, side, 0.02), flank(minf(at + 0.8, GLASS.y), GLASS_SILL, side, 0.02), 0.13, 6)
			at += 0.8
		# Phares, comme des yeux, à la naissance du bec.
		var eye := flank(-36.2, 6.6, side, 0.0)
		_cylinder(&"dark", eye, eye + Vector3(side * 0.35, 0.0, -0.35), 0.85, 18)
		_cylinder(&"lit", eye, eye + Vector3(side * 0.42, 0.0, -0.42), 0.55, 18)


## Arrière : couronne entre la coque et la porte, hanches de part et d'autre
## de la rampe.
func _build_rear() -> void:
	var ring := body_ring(BACK)
	var inside := Vector3(0.0, 6.0, 0.0)
	for i in RING:
		var j := (i + 1) % RING
		var a := Vector3(clampf(ring[i].x, -DOOR_HALF, DOOR_HALF), clampf(ring[i].y, DOOR_SILL, DOOR_TOP), BACK)
		var b := Vector3(clampf(ring[j].x, -DOOR_HALF, DOOR_HALF), clampf(ring[j].y, DOOR_SILL, DOOR_TOP), BACK)
		_quad(&"dark", ring[i], ring[j], b, a, inside)
	for side: float in [-1.0, 1.0]:
		var rings: Array[PackedVector3Array] = []
		for step in 9:
			var t := step / 8.0
			var shrink := sqrt(1.0 - t * t)
			var around := PackedVector3Array()
			for point in contour(BACK + t * 6.5, 1.85 * shrink + 0.05, lerpf(1.7, 5.2, t * t), lerpf(10.2, 8.8, t * t), 2.5):
				around.append(point + Vector3(side * 7.0, 0.0, 0.0))
			rings.append(around)
		_smooth(rings, func(_s: int, i: int) -> StringName: return &"belly" if i >= RING / 2 + 3 and i < RING - 3 else &"hull")
		_box(&"orange", Vector3(side * (DOOR_HALF + 0.1), (DOOR_SILL + DOOR_TOP) * 0.5, BACK + 0.1), Vector3(0.25, DOOR_TOP - DOOR_SILL, 0.3))
		_box(&"red", Vector3(side * 7.0, 7.4, BACK + 6.1), Vector3(0.5, 0.5, 0.3))
	_box(&"orange", Vector3(0.0, DOOR_TOP + 0.1, BACK + 0.1), Vector3(DOOR_HALF * 2.0 + 0.4, 0.25, 0.3))


## Queue : le dos se prolonge au-dessus de la rampe et s'affine, puis
## s'ouvre en éventail.
func _build_tail() -> void:
	var rings: Array[PackedVector3Array] = []
	for step in 14:
		var t := step / 13.0
		var eased := smoothstep(0.0, 1.0, t)
		rings.append(contour(lerpf(BACK - 0.5, TAIL, t), lerpf(8.5, 1.6, eased), lerpf(DOOR_TOP + 0.2, 12.2, eased), lerpf(12.85, 13.3, t), lerpf(2.9, 2.2, t)))
	_smooth(rings, func(_s: int, i: int) -> StringName: return &"belly" if i >= RING / 2 + 2 and i < RING - 2 else &"hull")
	var root := Vector3(0.0, 12.8, TAIL - 4.0)
	for n in 7:
		var angle := (n - 3) * 0.26
		var length := 11.0 - absf(n - 3) * 0.9
		_feather(root + Vector3((n - 3) * 0.35, 0.05 * absf(n - 3), 0.0), Vector3(sin(angle), 0.05, cos(angle)), length, 2.3, &"orange" if n % 2 == 0 else &"worn")
	_box(&"red", Vector3(0.0, 13.5, TAIL - 1.0), Vector3(0.3, 0.3, 0.6))


## Plume : lame plate de `root` vers `dir`, à bout arrondi.
func _feather(root: Vector3, dir: Vector3, length: float, width: float, tip: StringName) -> void:
	dir = dir.normalized()
	var across := dir.cross(Vector3.UP).normalized()
	var up := across.cross(dir).normalized() * 0.11
	var marks: Array[Vector2] = [Vector2(0.0, 0.55), Vector2(0.45, 0.95), Vector2(0.78, 1.0), Vector2(0.93, 0.7), Vector2(1.0, 0.2)]
	for k in marks.size() - 1:
		var key := &"hull" if k < 2 else tip
		var a := root + dir * length * marks[k].x
		var b := root + dir * length * marks[k + 1].x
		var wa := across * width * 0.5 * marks[k].y
		var wb := across * width * 0.5 * marks[k + 1].y
		var inside := (a + b) * 0.5
		_quad(key, a - wa + up, a + wa + up, b + wb + up, b - wb + up, inside)
		_quad(key, a - wa - up, a + wa - up, b + wb - up, b - wb - up, inside)
		_quad(key, a - wa - up, a - wa + up, b - wb + up, b - wb - up, inside)
		_quad(key, a + wa - up, a + wa + up, b + wb + up, b + wb - up, inside)


# --- Ailes ------------------------------------------------------------------

## Profil d'aile à une station, du bord de fuite au bord d'attaque et retour.
static func _airfoil(station: PackedFloat32Array, side: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	var chord := station[3] - station[2]
	for i in 24:
		var angle := TAU * i / 24.0
		# Épais devant, fin derrière, dessous presque plat.
		var t := (cos(angle) + 1.0) * 0.5
		var thick := station[4] * 1.3 * sqrt(1.0 - t) * pow(t, 0.25) if t < 0.999 else 0.0
		points.append(Vector3(side * station[0], station[1] + sin(angle) / maxf(absf(sin(angle)), 0.001) * thick * (0.5 if sin(angle) > 0.0 else 0.28), station[2] + chord * t))
	return points


func _build_wing(side: float, stations: Array[Array], key: StringName) -> void:
	var rings: Array[PackedVector3Array] = []
	var steps := 5
	for s in stations.size() - 1:
		for k in steps + (1 if s == stations.size() - 2 else 0):
			var t := float(k) / steps
			var here := PackedFloat32Array()
			for v in 5:
				here.append(cubic_interpolate(stations[s][v], stations[s + 1][v], stations[maxi(s - 1, 0)][v], stations[mini(s + 2, stations.size() - 1)][v], t))
			rings.append(_airfoil(here, side))
	var last := rings.size() - 1
	_smooth(rings, func(s: int, i: int) -> StringName:
		# Dessous crème, bord d'attaque orange vers le bout.
		if i >= 10 and i < 14:
			return &"orange" if s > last / 2 else &"dark"
		return &"belly" if i >= 12 else key)
	var cap := rings[last]
	var middle := _centroid(cap)
	for i in cap.size():
		_tri(&"dark", middle, cap[i], cap[(i + 1) % cap.size()], middle - Vector3(side, 0.0, 0.0))


## Rémiges au-delà du propulseur, et volets en plumes au bord de fuite.
func _build_feathers(side: float) -> void:
	var tip := Vector3(side * 30.6, 9.8, -7.6)
	for n in 4:
		_feather(tip + Vector3(0.0, -0.12 * n, n * 1.35), Vector3(side, -0.2 - 0.05 * n, 0.12 + n * 0.2), 7.4 - n * 0.8, 1.6, &"orange" if n == 0 else &"worn")
	_cylinder(&"metal", Vector3(side * 23.6, 10.5, -5.5), Vector3(side * 30.9, 9.9, -5.5), 0.55, 12)
	for n in 7:
		var t := (n + 0.5) / 7.0
		var x := lerpf(10.5, 22.5, t)
		var s := 0
		while s < WING.size() - 2 and x > float(WING[s + 1][0]):
			s += 1
		var k := inverse_lerp(WING[s][0], WING[s + 1][0], x)
		_feather(Vector3(side * x, lerpf(WING[s][1], WING[s + 1][1], k) - 0.1, lerpf(WING[s][3], WING[s + 1][3], k) - 2.2), Vector3(side * 0.12, -0.12, 1.0), 4.6 - t, 1.85, &"worn" if n % 2 else &"hull")


## Propulseur : nacelle ronde creuse sur un pivot, aubes, moyeu et brûleur.
func _build_thruster(side: float, at: Array) -> void:
	var r: float = at[3]
	var h: float = float(at[4]) * 0.5
	var pivot := Node3D.new()
	pivot.name = "Thruster"
	pivot.position = Vector3(side * float(at[0]), at[1], at[2])
	add_child(pivot, true)
	_thrusters.append(pivot)
	# Capot galbé, lèvre d'entrée orange, intérieur sombre, tuyère métallique.
	_lathe(&"hull", [Vector2(r * 0.8, -h), Vector2(r * 0.95, -h * 0.45), Vector2(r, h * 0.25), Vector2(r * 0.97, h * 0.72)])
	_lathe(&"orange", [Vector2(r * 0.97, h * 0.72), Vector2(r * 0.9, h), Vector2(r * 0.8, h), Vector2(r * 0.74, h * 0.7)])
	_lathe(&"dark", [Vector2(r * 0.74, h * 0.7), Vector2(r * 0.74, -h)])
	_lathe(&"metal", [Vector2(r * 0.64, -h * 1.22), Vector2(r * 0.72, -h * 1.22), Vector2(r * 0.8, -h)])
	_lathe(&"dark", [Vector2(r * 0.7, -h), Vector2(r * 0.64, -h * 1.22)])
	_lathe(&"metal", [Vector2(0.01, -h * 1.1), Vector2(r * 0.2, -h * 0.5), Vector2(r * 0.22, h * 0.4), Vector2(0.01, h * 0.85)], 16)
	for n in 12:
		var d := Vector3(cos(TAU * n / 12.0), 0.0, sin(TAU * n / 12.0))
		var e := Vector3(-d.z, 0.0, d.x) * r * 0.1
		for face: float in [-1.0, 1.0]:
			_quad(&"metal", d * r * 0.2 - e + Vector3.UP * h * 0.2, d * r * 0.74 - e + Vector3.UP * h * 0.2, d * r * 0.74 + e + Vector3.UP * h * 0.45, d * r * 0.2 + e + Vector3.UP * h * 0.45, d * r * 0.5 + Vector3.UP * (h * 0.32 - face))
	_cylinder(&"burner", Vector3(0.0, -h * 0.35, 0.0), Vector3(0.0, -h * 0.25, 0.0), r * 0.7, 24)
	for n in 3:
		var d := Vector3(cos(TAU * n / 3.0 + 0.5), 0.0, sin(TAU * n / 3.0 + 0.5))
		_box(&"dark", d * r * 0.98, Vector3(0.5, h * 0.5, 0.5))
	_commit("Pod", pivot)


# --- Détails ----------------------------------------------------------------

func _build_details() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	for side: float in [-1.0, 1.0]:
		# Filet orange entre le dos et le ventre, panneaux usés.
		_patch(&"orange", side, Vector2(-27.6, 4.15), Vector2(25.8, 4.5), 0.05)
		for i in 26:
			var z := rng.randf_range(-26.0, 22.0)
			var y := rng.randf_range(5.2, 10.6)
			_patch(&"worn", side, Vector2(z, y), Vector2(z + rng.randf_range(1.0, 3.6), y + rng.randf_range(0.5, 1.7)), 0.025)
		# Hublots ronds : un rang par pont.
		for port: Array in [[-25.5, 9.1], [-22.5, 9.1], [-18.0, 9.1], [-15.0, 9.1], [-11.0, 9.1], [-8.0, 9.1], [-24.0, 5.6], [-20.5, 5.6], [-13.5, 5.6], [-9.0, 5.6]]:
			var at := flank(port[0], port[1], side)
			_cylinder(&"dark", at - Vector3(side * 0.3, 0, 0), at + Vector3(side * 0.12, 0, 0), 0.66, 18)
			_cylinder(&"lit", at, at + Vector3(side * 0.16, 0, 0), 0.46, 18)
		# Ouïes au flanc arrière.
		for n in 6:
			_patch(&"dark", side, Vector2(4.0 + n * 1.1, 6.0), Vector2(4.6 + n * 1.1, 8.0), 0.06)
		# Feux de position au bout des ailes.
		_box(&"red" if side < 0.0 else &"green", Vector3(side * 24.0, 11.4, -8.0), Vector3(0.5, 0.35, 0.9))
	# Arête dorsale basse, antennes.
	var rings: Array[PackedVector3Array] = []
	for step in 16:
		var t := step / 15.0
		var swell := sin(PI * clampf(t, 0.02, 0.98))
		rings.append(contour(lerpf(-27.0, 27.0, t), 0.5 + 1.6 * sqrt(swell), 12.2, 13.1 + 1.0 * sqrt(swell), 2.4))
	_smooth(rings, func(s: int, _i: int) -> StringName: return &"dark" if s % 5 == 2 else &"worn")
	_cylinder(&"metal", Vector3(0.0, 13.8, -18.0), Vector3(0.0, 17.2, -16.8), 0.08, 6)
	_box(&"red", Vector3(0.0, 17.3, -16.8), Vector3(0.22, 0.22, 0.22))


## Pattes courtes à pieds palmés : trois doigts et leur palmure.
func _build_legs(side: float) -> void:
	for leg in LEGS:
		var foot := Vector3(side * leg.x, 0.0, leg.y)
		_cylinder(&"metal", foot + Vector3(0, 0.4, 0.5), foot + Vector3(0, 2.6, 0.9), 0.42, 12)
		_cylinder(&"dark", foot + Vector3(0, 1.2, 0.65), foot + Vector3(0, 2.6, 0.9), 0.62, 12)
		var heel := foot + Vector3(0, 0.0, 0.9)
		var toes: Array[Vector3] = [foot + Vector3(-1.5, 0, -1.7), foot + Vector3(0, 0, -2.3), foot + Vector3(1.5, 0, -1.7)]
		for k in 3:
			_cylinder(&"orange", heel + Vector3.UP * 0.35, toes[k] + Vector3.UP * 0.2, 0.24, 8)
			if k < 2:
				var web := (heel + toes[k] + toes[k + 1]) / 3.0
				_tri(&"pouch", heel + Vector3.UP * 0.3, toes[k] + Vector3.UP * 0.16, toes[k + 1] + Vector3.UP * 0.16, web - Vector3.UP)


func _build_markings() -> void:
	markings = Node3D.new()
	markings.name = "Markings"
	add_child(markings)
	for side: float in [-1.0, 1.0]:
		for mark: Array in [["P-07", 18.5, 7.0, 380], ["PÉLICAN", -3.0, 6.3, 230]]:
			var label := Label3D.new()
			label.text = mark[0]
			label.font_size = mark[3]
			label.pixel_size = 0.006
			label.outline_size = 0
			label.modulate = Color(0.88, 0.86, 0.76)
			label.position = flank(mark[1], mark[2], side, 0.18)
			label.rotation.y = side * PI * 0.5
			label.double_sided = false
			markings.add_child(label)

class_name LowPolyHead
extends RefCounted
## Tête low poly (prototype) : grille de rangées posées sur les repères du
## visage (arcade, yeux, pommettes, nez, bouche, menton) et de colonnes sur
## ses traits (axe, coins de l'œil, pommette, tempe, oreille, crâne), dans le
## repère de la tête de `SoldierModel` (avant vers -Z, avant `SKULL_SCALE`).
## Nez d'un seul tenant avec le visage ; facettes à ombrage plat.

## Rangées, de haut en bas : y, puis (x, z) des colonnes de l'axe avant
## (C0) à l'axe arrière (C8), côté droit ; l'autre côté est reflété.
## C0 axe, C1 coin interne de l'œil / aile du nez, C2 centre de l'œil,
## C3 coin externe / pommette, C4 tempe, C5 devant de l'oreille / angle de
## la mâchoire, C6 à C8 arrière du crâne.
const ROWS: Array = [
	[0.29, [0.0, -0.045], [0.015, -0.044], [0.03, -0.04], [0.045, -0.033], [0.055, -0.022], [0.062, 0.005], [0.058, 0.035], [0.035, 0.055], [0.0, 0.062]],
	[0.262, [0.0, -0.08], [0.02, -0.079], [0.04, -0.074], [0.06, -0.062], [0.078, -0.042], [0.088, 0.005], [0.083, 0.06], [0.05, 0.095], [0.0, 0.102]],
	# Bas du front, puis arête de l'arcade.
	[0.226, [0.0, -0.096], [0.02, -0.095], [0.042, -0.09], [0.064, -0.077], [0.085, -0.05], [0.097, 0.005], [0.093, 0.07], [0.056, 0.11], [0.0, 0.117]],
	[0.21, [0.0, -0.101], [0.02, -0.104], [0.04, -0.102], [0.063, -0.089], [0.087, -0.055], [0.099, 0.005], [0.095, 0.072], [0.057, 0.112], [0.0, 0.118]],
	# Yeux : orbites en retrait sous l'arcade, racine du nez.
	[0.19, [0.0, -0.103], [0.016, -0.091], [0.036, -0.086], [0.059, -0.08], [0.084, -0.052], [0.099, 0.005], [0.095, 0.07], [0.057, 0.108], [0.0, 0.114]],
	# Pommettes, arête du nez.
	[0.168, [0.0, -0.12], [0.011, -0.101], [0.034, -0.095], [0.061, -0.087], [0.085, -0.05], [0.098, 0.005], [0.092, 0.065], [0.055, 0.1], [0.0, 0.106]],
	# Pointe et ailes du nez.
	[0.147, [0.0, -0.137], [0.018, -0.108], [0.037, -0.096], [0.058, -0.083], [0.08, -0.05], [0.094, 0.005], [0.086, 0.055], [0.05, 0.088], [0.0, 0.094]],
	# Base du nez, lèvre supérieure.
	[0.131, [0.0, -0.109], [0.014, -0.106], [0.034, -0.095], [0.056, -0.078], [0.076, -0.048], [0.088, 0.0], [0.078, 0.042], [0.045, 0.07], [0.0, 0.075]],
	# Bouche.
	[0.118, [0.0, -0.102], [0.013, -0.102], [0.029, -0.094], [0.05, -0.076], [0.07, -0.046], [0.083, -0.004], [0.07, 0.03], [0.04, 0.05], [0.0, 0.054]],
	# Lèvre inférieure ; angle de la mâchoire sous l'oreille.
	[0.1, [0.0, -0.094], [0.014, -0.094], [0.029, -0.09], [0.048, -0.072], [0.066, -0.042], [0.077, 0.0], [0.06, 0.02], [0.03, 0.03], [0.0, 0.032]],
	# Menton.
	[0.079, [0.0, -0.1], [0.014, -0.099], [0.027, -0.091], [0.04, -0.072], [0.055, -0.048], [0.066, -0.016], [0.05, 0.005], [0.025, 0.01], [0.0, 0.01]],
	# Dessous du menton.
	[0.063, [0.0, -0.084], [0.012, -0.082], [0.022, -0.075], [0.032, -0.06], [0.042, -0.04], [0.05, -0.02], [0.035, -0.005], [0.018, 0.0], [0.0, 0.0]],
]
const TOP := Vector3(0.0, 0.308, 0.01)
const BOTTOM := Vector3(0.0, 0.067, -0.03)
## Profondeur de la surface sur l'axe à la hauteur de la bouche.
const MOUTH_DEPTH := -0.102
## Centre et demi-hauteur basse de la tête actuelle (mâchoire).
const CENTER_Y := 0.195
const LOWER := 0.141

static var _cache: Dictionary = {}


## Maillage de la tête ; `flat` : une normale par facette, sinon lissé.
static func mesh(female: bool, jaw_shape: StringName = &"normal", flat: bool = true) -> ArrayMesh:
	var key := "%s/%s/%s" % [female, jaw_shape, flat]
	if _cache.has(key):
		return _cache[key]
	var jaw := SoldierModel.jaw_squeeze(female, jaw_shape)
	var reference := SoldierModel.jaw_squeeze(false)
	var size := 0.96 if female else 1.0
	var rings: Array = []
	for row: Array in ROWS:
		var y: float = row[0]
		var t := clampf((CENTER_Y - y) / LOWER, 0.0, 1.0)
		# Mâchoire : resserrement relatif à la tête d'homme de référence.
		var narrow := SoldierModel.jaw_width(t, jaw, female) / SoldierModel.jaw_width(t, reference, false)
		var ring: Array[Vector3] = []
		var half: Array[Vector3] = []
		for column in range(1, row.size()):
			var point: Array = row[column]
			var x: float = point[0] * narrow
			var z: float = point[1]
			if female:
				z = _soften(column - 1, y, z)
			half.append(Vector3(x, y, z))
		ring.append_array(half)
		for column in range(half.size() - 2, 0, -1):
			ring.append(half[column] * Vector3(-1.0, 1.0, 1.0))
		rings.append(ring)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF if flat else 0)
	var count: int = rings[0].size()
	var center := Vector3(0.0, CENTER_Y, 0.008)
	var scale_point := func(p: Vector3) -> Vector3: return center + (p - center) * size
	for j in count:
		_triangle(tool, scale_point.call(TOP), scale_point.call(rings[0][j]), scale_point.call(rings[0][(j + 1) % count]))
	for i in rings.size() - 1:
		for j in count:
			var a: Vector3 = scale_point.call(rings[i][j])
			var b: Vector3 = scale_point.call(rings[i][(j + 1) % count])
			var c: Vector3 = scale_point.call(rings[i + 1][j])
			var d: Vector3 = scale_point.call(rings[i + 1][(j + 1) % count])
			# Diagonale vers l'axe : facettes symétriques de part et d'autre.
			if j < count / 2:
				_triangle(tool, a, c, b)
				_triangle(tool, b, c, d)
			else:
				_triangle(tool, a, d, b)
				_triangle(tool, a, c, d)
	var last: Array = rings[rings.size() - 1]
	for j in count:
		_triangle(tool, scale_point.call(last[j]), scale_point.call(BOTTOM), scale_point.call(last[(j + 1) % count]))
	tool.generate_normals()
	_cache[key] = tool.commit()
	return _cache[key]


## Visage de femme : arcade et nez plus discrets, lèvres plus pleines.
static func _soften(column: int, y: float, z: float) -> float:
	if column <= 3 and y > 0.2 and y < 0.225:
		return z + 0.003
	if column <= 1 and y > 0.14 and y < 0.175:
		return z + (0.005 if column == 0 else 0.002)
	return z


## Triangle a, b, c vu de l'extérieur (sens des faces avant de Godot).
static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)

class_name LowPolyHead
extends RefCounted
## Tête low poly à facettes : grille de rangées posées sur les repères du
## visage (arcade, orbites, pommettes, bouche, menton) et de colonnes sur ses
## traits (axe, coins de l'œil, pommette, tempe, angle de la mâchoire,
## crâne), dans le repère de la tête de `SoldierModel` (avant vers -Z, avant
## `SKULL_SCALE`). Le nez reste une pièce à part (`SoldierModel._nose_mesh`,
## ses variantes), posée sur le visage.
##
## Ce qui épouse la tête la lit ici : `point` (surface dans une direction :
## crâne, cheveux, barbe) et `depth` (profondeur du visage : lèvres,
## sourcils, nez, marques, lunettes).

## Rangées, de haut en bas : y, puis (x, z) des colonnes de l'axe avant
## (C0) à l'axe arrière (C8), côté droit ; l'autre côté est reflété.
## C0 axe, C1 coin interne de l'œil / aile du nez, C2 centre de l'œil,
## C3 coin externe / pommette, C4 tempe, C5 devant de l'oreille / angle de
## la mâchoire, C6 à C8 arrière du crâne.
const ROWS: Array = [
	[0.29, [0.0, -0.045], [0.015, -0.044], [0.03, -0.04], [0.045, -0.033], [0.055, -0.022], [0.062, 0.005], [0.058, 0.035], [0.035, 0.055], [0.0, 0.062]],
	[0.262, [0.0, -0.08], [0.02, -0.079], [0.04, -0.074], [0.06, -0.062], [0.078, -0.042], [0.088, 0.005], [0.083, 0.06], [0.05, 0.095], [0.0, 0.102]],
	# Bas du front, puis arête de l'arcade (glabelle au niveau de ses côtés,
	# sans sillon au-dessus du nez).
	[0.226, [0.0, -0.096], [0.02, -0.095], [0.042, -0.09], [0.064, -0.077], [0.085, -0.05], [0.097, 0.005], [0.093, 0.07], [0.056, 0.11], [0.0, 0.117]],
	[0.21, [0.0, -0.1045], [0.02, -0.104], [0.04, -0.102], [0.063, -0.089], [0.087, -0.055], [0.099, 0.005], [0.095, 0.072], [0.057, 0.112], [0.0, 0.118]],
	# Yeux : orbites en retrait sous l'arcade ; arête du nez dans la tête
	# même, entre les yeux (le nez, pièce à part, ne commence que plus bas).
	[0.19, [0.0, -0.1065], [0.016, -0.0955], [0.036, -0.086], [0.059, -0.08], [0.084, -0.052], [0.099, 0.005], [0.095, 0.07], [0.057, 0.108], [0.0, 0.114]],
	# Pommettes en saillie (le nez, pièce à part, se pose sur l'axe).
	[0.168, [0.0, -0.1135], [0.012, -0.1055], [0.034, -0.098], [0.062, -0.09], [0.086, -0.052], [0.099, 0.004], [0.092, 0.065], [0.055, 0.1], [0.0, 0.106]],
	# Base des pommettes, ailes du nez.
	[0.147, [0.0, -0.105], [0.018, -0.103], [0.0325, -0.0975], [0.0572, -0.0816], [0.07982, -0.04891], [0.09251, 0.002765], [0.08212, 0.0511], [0.04728, 0.07838], [0.0, 0.08315]],
	# Sous le nez : joue creusée sous la pommette (deux plans droits, de la
	# pommette au creux puis du creux à la mâchoire), museau arrondi ; les côtés
	# du visage vont en ligne droite de la pommette à l'angle de la mâchoire.
	[0.133, [0.0, -0.107], [0.014, -0.106], [0.0314, -0.0973], [0.054, -0.076], [0.07571, -0.04685], [0.08819, 0.001941], [0.07553, 0.04184], [0.04213, 0.06397], [0.0, 0.06791]],
	# Lèvre supérieure, la plus avancée.
	[0.124, [0.0, -0.109], [0.013, -0.107], [0.0308, -0.097], [0.0524, -0.0749], [0.07306, -0.04553], [0.08541, 0.001412], [0.07129, 0.03588], [0.03882, 0.05471], [0.0, 0.05812]],
	# Lèvre inférieure.
	[0.113, [0.0, -0.106], [0.013, -0.104], [0.03, -0.0944], [0.0504, -0.0736], [0.06982, -0.04391], [0.08201, 0.0007647], [0.06612, 0.0286], [0.03478, 0.04338], [0.0, 0.04615]],
	# Creux sous la lèvre ; angle de la mâchoire sous l'oreille.
	[0.1, [0.0, -0.096], [0.014, -0.095], [0.029, -0.09], [0.048, -0.072], [0.066, -0.042], [0.078, 0.0], [0.06, 0.02], [0.03, 0.03], [0.0, 0.032]],
	# Menton en avant.
	[0.084, [0.0, -0.102], [0.015, -0.1], [0.028, -0.092], [0.042, -0.073], [0.058, -0.047], [0.069, -0.014], [0.052, 0.006], [0.026, 0.012], [0.0, 0.012]],
	# Bas du menton.
	[0.07, [0.0, -0.094], [0.014, -0.092], [0.026, -0.085], [0.038, -0.068], [0.05, -0.045], [0.058, -0.02], [0.04, -0.004], [0.02, 0.0], [0.0, 0.0]],
	# Dessous du menton, qui rentre vers le cou.
	[0.064, [0.0, -0.072], [0.013, -0.07], [0.024, -0.064], [0.033, -0.054], [0.042, -0.038], [0.046, -0.02], [0.03, -0.008], [0.015, -0.004], [0.0, -0.004]],
]
const TOP := Vector3(0.0, 0.308, 0.01)
const BOTTOM := Vector3(0.0, 0.068, -0.03)
## Centre et demi-hauteur basse de la tête (mâchoire).
const CENTER_Y := 0.195
const LOWER := 0.141
## Origine des directions de `point` (dans le volume de la tête).
const ORIGIN := Vector3(0.0, 0.19, 0.008)
## Grille des rayons (angle depuis le haut, angle autour, 0 devant).
const THETA_CELLS := 64
const PHI_CELLS := 96
## Grille de profondeur du visage (x, y ; pas en mètres).
const DEPTH_STEP := 0.002
const DEPTH_MIN := Vector2(-0.12, 0.04)
const DEPTH_SIZE := Vector2i(121, 141)

static var _cache: Dictionary = {}


## Maillage de la tête, à facettes ; `jaw` : resserrement de la mâchoire
## (`SoldierModel.jaw_squeeze`).
static func mesh(female: bool, jaw: float) -> ArrayMesh:
	var key := "mesh/%s/%s" % [female, jaw]
	if _cache.has(key):
		return _cache[key]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF)
	for vertex in triangles(female, jaw):
		tool.add_vertex(vertex)
	tool.generate_normals()
	_cache[key] = tool.commit()
	return _cache[key]


## Point de la surface dans la direction `direction` depuis `ORIGIN`.
static func point(direction: Vector3, female: bool, jaw: float) -> Vector3:
	var grid := _radii(female, jaw)
	var d := direction.normalized()
	var theta := acos(clampf(d.y, -1.0, 1.0)) / PI * THETA_CELLS - 0.5
	var phi := wrapf(atan2(d.x, -d.z), 0.0, TAU) / TAU * PHI_CELLS - 0.5
	var t0 := clampi(floori(theta), 0, THETA_CELLS - 1)
	var t1 := clampi(t0 + 1, 0, THETA_CELLS - 1)
	var ft := clampf(theta - t0, 0.0, 1.0)
	var p0 := posmod(floori(phi), PHI_CELLS)
	var p1 := (p0 + 1) % PHI_CELLS
	var fp := phi - floorf(phi)
	var top := lerpf(grid[t0 * PHI_CELLS + p0], grid[t0 * PHI_CELLS + p1], fp)
	var bottom := lerpf(grid[t1 * PHI_CELLS + p0], grid[t1 * PHI_CELLS + p1], fp)
	return ORIGIN + d * lerpf(top, bottom, ft)


## Profondeur (z) du visage au point (`x`, `y`), ou NAN hors du visage.
static func depth(x: float, y: float, female: bool, jaw: float) -> float:
	var grid := _depths(female, jaw)
	var gx := (x - DEPTH_MIN.x) / DEPTH_STEP
	var gy := (y - DEPTH_MIN.y) / DEPTH_STEP
	var x0 := floori(gx)
	var y0 := floori(gy)
	if x0 < 0 or y0 < 0 or x0 + 1 >= DEPTH_SIZE.x or y0 + 1 >= DEPTH_SIZE.y:
		return NAN
	var fx := gx - x0
	var fy := gy - y0
	var values := [grid[y0 * DEPTH_SIZE.x + x0], grid[y0 * DEPTH_SIZE.x + x0 + 1], grid[(y0 + 1) * DEPTH_SIZE.x + x0], grid[(y0 + 1) * DEPTH_SIZE.x + x0 + 1]]
	# Au bord du visage, les cases hors surface prennent la plus proche.
	var known := NAN
	for value: float in values:
		if not is_nan(value):
			known = value
			break
	if is_nan(known):
		return NAN
	for k in 4:
		if is_nan(values[k]):
			values[k] = known
	return lerpf(lerpf(values[0], values[1], fx), lerpf(values[2], values[3], fx), fy)


## Sommets des triangles de la tête (trois par face, faces avant dans le
## sens de Godot).
static func triangles(female: bool, jaw: float) -> PackedVector3Array:
	var key := "tris/%s/%s" % [female, jaw]
	if _cache.has(key):
		return _cache[key]
	var reference := SoldierModel.jaw_squeeze(false)
	var size := 0.96 if female else 1.0
	var center := Vector3(0.0, CENTER_Y, 0.008)
	var rings: Array = []
	for row: Array in ROWS:
		var y: float = row[0]
		var t := clampf((CENTER_Y - y) / LOWER, 0.0, 1.0)
		# Mâchoire : resserrement relatif à la tête d'homme de référence.
		var narrow := SoldierModel.jaw_width(t, jaw, female) / SoldierModel.jaw_width(t, reference, false)
		var half: Array[Vector3] = []
		for column in range(1, row.size()):
			var at: Array = row[column]
			var z: float = at[1]
			if female:
				z = _soften(column - 1, y, z)
			half.append(center + (Vector3(at[0] * narrow, y, z) - center) * size)
		var ring: Array[Vector3] = []
		ring.append_array(half)
		for column in range(half.size() - 2, 0, -1):
			ring.append(half[column] * Vector3(-1.0, 1.0, 1.0))
		rings.append(ring)
	var top := center + (TOP - center) * size
	var bottom := center + (BOTTOM - center) * size
	var out := PackedVector3Array()
	var count: int = rings[0].size()
	for j in count:
		out.append_array([top, rings[0][j], rings[0][(j + 1) % count]])
	for i in rings.size() - 1:
		for j in count:
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i][(j + 1) % count]
			var c: Vector3 = rings[i + 1][j]
			var d: Vector3 = rings[i + 1][(j + 1) % count]
			# Diagonale vers l'axe : facettes symétriques de part et d'autre.
			if j < count / 2:
				out.append_array([a, c, b, b, c, d])
			else:
				out.append_array([a, d, b, a, c, d])
	var last: Array = rings[rings.size() - 1]
	for j in count:
		out.append_array([last[j], bottom, last[(j + 1) % count]])
	_cache[key] = out
	return out


## Visage de femme : arcade plus discrète, joues plus pleines sous les
## pommettes, menton moins saillant.
static func _soften(column: int, y: float, z: float) -> float:
	if column <= 3 and y > 0.2 and y < 0.225:
		return z + 0.003
	if column == 3 and y > 0.1 and y < 0.168:
		# Joue pleine, en deux plans droits de part et d'autre du creux.
		return z - 0.004 * (clampf((y - 0.1) / 0.033, 0.0, 1.0) if y < 0.133 else (0.168 - y) / 0.035)
	if column <= 1 and y > 0.075 and y < 0.09:
		return z + 0.003
	return z


## Rayons de la surface depuis `ORIGIN`, par direction : chaque facette est
## tracée dans la grille (angle depuis le haut, angle autour).
static func _radii(female: bool, jaw: float) -> PackedFloat32Array:
	var key := "radii/%s/%s" % [female, jaw]
	if _cache.has(key):
		return _cache[key]
	var grid := PackedFloat32Array()
	grid.resize(THETA_CELLS * PHI_CELLS)
	grid.fill(-1.0)
	var tris := triangles(female, jaw)
	for k in range(0, tris.size(), 3):
		var corners: Array[Vector3] = [tris[k], tris[k + 1], tris[k + 2]]
		var angles: Array[Vector2] = []
		for corner in corners:
			var d := (corner - ORIGIN).normalized()
			angles.append(Vector2(acos(clampf(d.y, -1.0, 1.0)), atan2(d.x, -d.z)))
		# Sommet aux pôles : son angle autour est celui des deux autres.
		for c in 3:
			if angles[c].x < 0.02 or angles[c].x > PI - 0.02:
				var others := [angles[(c + 1) % 3].y, angles[(c + 2) % 3].y]
				angles[c].y = others[0] + angle_difference(others[0], others[1]) * 0.5
		for c in [1, 2]:
			angles[c].y = angles[0].y + angle_difference(angles[0].y, angles[c].y)
		var normal := (corners[1] - corners[0]).cross(corners[2] - corners[0])
		var t_lo := floori(minf(angles[0].x, minf(angles[1].x, angles[2].x)) / PI * THETA_CELLS)
		var t_hi := ceili(maxf(angles[0].x, maxf(angles[1].x, angles[2].x)) / PI * THETA_CELLS)
		var p_lo := floori(minf(angles[0].y, minf(angles[1].y, angles[2].y)) / TAU * PHI_CELLS)
		var p_hi := ceili(maxf(angles[0].y, maxf(angles[1].y, angles[2].y)) / TAU * PHI_CELLS)
		for ti in range(maxi(t_lo - 1, 0), mini(t_hi + 1, THETA_CELLS)):
			var theta := (ti + 0.5) / THETA_CELLS * PI
			for pi_ in range(p_lo - 1, p_hi + 1):
				var phi := (pi_ + 0.5) / PHI_CELLS * TAU
				if not _inside(Vector2(theta, phi), angles):
					continue
				var d := Vector3(sin(theta) * sin(phi), cos(theta), -sin(theta) * cos(phi))
				var along := normal.dot(d)
				if absf(along) < 0.000001:
					continue
				var r := normal.dot(corners[0] - ORIGIN) / along
				var slot := ti * PHI_CELLS + posmod(pi_, PHI_CELLS)
				if r > 0.0 and (grid[slot] < 0.0 or r < grid[slot]):
					grid[slot] = r
	_fill(grid, THETA_CELLS, PHI_CELLS, true)
	_cache[key] = grid
	return grid


## Profondeur du visage par case (x, y) : facettes tournées vers l'avant
## tracées dans la grille, la plus avancée gardée.
static func _depths(female: bool, jaw: float) -> PackedFloat32Array:
	var key := "depths/%s/%s" % [female, jaw]
	if _cache.has(key):
		return _cache[key]
	var grid := PackedFloat32Array()
	grid.resize(DEPTH_SIZE.x * DEPTH_SIZE.y)
	grid.fill(NAN)
	var tris := triangles(female, jaw)
	for k in range(0, tris.size(), 3):
		var a := tris[k]
		var b := tris[k + 1]
		var c := tris[k + 2]
		# Faces avant de Godot en sens horaire : ce produit pointe vers
		# l'intérieur ; positif en z, la facette regarde vers l'avant.
		var normal := (b - a).cross(c - a)
		if normal.z <= 0.0000001:
			continue
		var flat: Array[Vector2] = [Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(c.x, c.y)]
		var x_lo := floori((minf(a.x, minf(b.x, c.x)) - DEPTH_MIN.x) / DEPTH_STEP)
		var x_hi := ceili((maxf(a.x, maxf(b.x, c.x)) - DEPTH_MIN.x) / DEPTH_STEP)
		var y_lo := floori((minf(a.y, minf(b.y, c.y)) - DEPTH_MIN.y) / DEPTH_STEP)
		var y_hi := ceili((maxf(a.y, maxf(b.y, c.y)) - DEPTH_MIN.y) / DEPTH_STEP)
		for gy in range(maxi(y_lo, 0), mini(y_hi + 1, DEPTH_SIZE.y)):
			var y := DEPTH_MIN.y + gy * DEPTH_STEP
			for gx in range(maxi(x_lo, 0), mini(x_hi + 1, DEPTH_SIZE.x)):
				var x := DEPTH_MIN.x + gx * DEPTH_STEP
				if not _inside(Vector2(x, y), flat):
					continue
				var z := a.z - (normal.x * (x - a.x) + normal.y * (y - a.y)) / normal.z
				var slot := gy * DEPTH_SIZE.x + gx
				if is_nan(grid[slot]) or z < grid[slot]:
					grid[slot] = z
	_cache[key] = grid
	return grid


## Point `p` dans le triangle plan `corners` (bords compris).
static func _inside(p: Vector2, corners: Array[Vector2]) -> bool:
	var d1 := (p - corners[1]).cross(corners[0] - corners[1])
	var d2 := (p - corners[2]).cross(corners[1] - corners[2])
	var d3 := (p - corners[0]).cross(corners[2] - corners[0])
	var negative := d1 < -0.0000001 or d2 < -0.0000001 or d3 < -0.0000001
	var positive := d1 > 0.0000001 or d2 > 0.0000001 or d3 > 0.0000001
	return not (negative and positive)


## Cases restées vides (< 0) : moyenne de leurs voisines remplies.
static func _fill(grid: PackedFloat32Array, rows: int, columns: int, wrap: bool) -> void:
	for pass_ in 8:
		var missing := false
		for i in rows:
			for j in columns:
				if grid[i * columns + j] >= 0.0:
					continue
				var total := 0.0
				var count := 0
				for offset: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					var ni := i + offset.x
					var nj := posmod(j + offset.y, columns) if wrap else j + offset.y
					if ni < 0 or ni >= rows or nj < 0 or nj >= columns:
						continue
					var value := grid[ni * columns + nj]
					if value >= 0.0:
						total += value
						count += 1
				if count > 0:
					grid[i * columns + j] = total / count
				else:
					missing = true
		if not missing:
			return

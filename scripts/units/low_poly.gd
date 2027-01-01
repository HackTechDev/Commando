class_name LowPoly
extends RefCounted
## Formes de base à facettes (ombrage plat, peu de côtés) pour les
## vêtements, accessoires et armes des modèles procéduraux : elles
## remplacent les `SphereMesh`, `CylinderMesh`, `CapsuleMesh` et
## `TorusMesh` lisses et occupent le même volume qu'eux (mêmes paramètres,
## même origine). Maillages mis en cache par paramètres.

static var _cache: Dictionary = {}


## Sphère de rayon `radius`, centrée sur l'origine.
static func ball(radius: float, segments: int = 10, rings: int = 6) -> ArrayMesh:
	var key := "ball/%s/%s/%s" % [radius, segments, rings]
	if _cache.has(key):
		return _cache[key]
	var grid: Array = []
	for i in rings + 1:
		var row: Array[Vector3] = []
		var phi := PI * i / rings
		for j in segments + 1:
			var theta := TAU * j / segments
			row.append(Vector3(sin(phi) * sin(theta), cos(phi), sin(phi) * cos(theta)) * radius)
		grid.append(row)
	var tool := _begin()
	for i in rings:
		for j in segments:
			_quad(tool, grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1], Vector3.ZERO)
	_cache[key] = _commit(tool)
	return _cache[key]


## Tronc de cône (cylindre si `top` = `bottom`, cône si `top` = 0) de hauteur
## `height` centré sur l'origine, axe y, fermé en haut et en bas.
static func frustum(top: float, bottom: float, height: float, sides: int = 8) -> ArrayMesh:
	var key := "frustum/%s/%s/%s/%s" % [top, bottom, height, sides]
	if _cache.has(key):
		return _cache[key]
	var tool := _begin()
	var half := height * 0.5
	var up := Vector3(0.0, half, 0.0)
	var down := Vector3(0.0, -half, 0.0)
	for k in sides:
		var a := TAU * k / sides
		var b := TAU * (k + 1) / sides
		var ta := Vector3(sin(a) * top, half, cos(a) * top)
		var tb := Vector3(sin(b) * top, half, cos(b) * top)
		var ba := Vector3(sin(a) * bottom, -half, cos(a) * bottom)
		var bb := Vector3(sin(b) * bottom, -half, cos(b) * bottom)
		var side := Vector3(sin((a + b) * 0.5), 0.0, cos((a + b) * 0.5))
		_tri(tool, ta, ba, bb, side)
		_tri(tool, ta, bb, tb, side)
		_tri(tool, up, ta, tb, Vector3.UP)
		_tri(tool, down, ba, bb, Vector3.DOWN)
	_cache[key] = _commit(tool)
	return _cache[key]


## Demi-sphère de rayon `radius` et de hauteur `height` (y de 0 à `height`),
## ouverte en bas, comme un `SphereMesh` en `is_hemisphere`.
static func dome(radius: float, height: float, sides: int = 12, rings: int = 4) -> ArrayMesh:
	var key := "dome/%s/%s/%s/%s" % [radius, height, sides, rings]
	if _cache.has(key):
		return _cache[key]
	var grid: Array = []
	for i in rings + 1:
		var row: Array[Vector3] = []
		var phi := PI * 0.5 * i / rings
		for j in sides + 1:
			var theta := TAU * j / sides
			row.append(Vector3(sin(phi) * sin(theta) * radius, cos(phi) * height, sin(phi) * cos(theta) * radius))
		grid.append(row)
	var tool := _begin()
	for i in rings:
		for j in sides:
			_quad(tool, grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1], Vector3.ZERO)
	_cache[key] = _commit(tool)
	return _cache[key]


## Anneau couché dans le plan xz, comme un `TorusMesh` : rayons intérieur et
## extérieur, `rings` côtés autour de l'axe, `sides` côtés de la section.
static func torus(inner: float, outer: float, rings: int = 12, sides: int = 5) -> ArrayMesh:
	var key := "torus/%s/%s/%s/%s" % [inner, outer, rings, sides]
	if _cache.has(key):
		return _cache[key]
	var major := (inner + outer) * 0.5
	var minor := (outer - inner) * 0.5
	var grid: Array = []
	for i in rings + 1:
		var a := TAU * i / rings
		var radial := Vector3(sin(a), 0.0, cos(a))
		var row: Array[Vector3] = []
		for j in sides + 1:
			var b := TAU * j / sides
			row.append(radial * (major + cos(b) * minor) + Vector3(0.0, sin(b) * minor, 0.0))
		grid.append(row)
	var tool := _begin()
	for i in rings:
		var a := TAU * (i + 0.5) / rings
		var core := Vector3(sin(a), 0.0, cos(a)) * major
		for j in sides:
			_quad(tool, grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1], core)
	_cache[key] = _commit(tool)
	return _cache[key]


## Capsule de rayon `radius` et de hauteur totale `height`, axe y, centrée.
static func capsule(radius: float, height: float, sides: int = 8, cap_rings: int = 2) -> ArrayMesh:
	var key := "capsule/%s/%s/%s/%s" % [radius, height, sides, cap_rings]
	if _cache.has(key):
		return _cache[key]
	var straight := maxf(height * 0.5 - radius, 0.0)
	var profile: Array[Vector2] = []
	for i in cap_rings + 1:
		var phi := PI * 0.5 * i / cap_rings
		profile.append(Vector2(sin(phi) * radius, straight + cos(phi) * radius))
	for i in cap_rings + 1:
		var phi := PI * 0.5 + PI * 0.5 * i / cap_rings
		profile.append(Vector2(sin(phi) * radius, -straight + cos(phi) * radius))
	var grid: Array = []
	for p in profile:
		var row: Array[Vector3] = []
		for j in sides + 1:
			var theta := TAU * j / sides
			row.append(Vector3(sin(theta) * p.x, p.y, cos(theta) * p.x))
		grid.append(row)
	var tool := _begin()
	for i in profile.size() - 1:
		var center := Vector3(0.0, clampf((profile[i].y + profile[i + 1].y) * 0.5, -straight, straight), 0.0)
		for j in sides:
			_quad(tool, grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1], center)
	_cache[key] = _commit(tool)
	return _cache[key]


## Bloc aux arêtes chanfreinées (toile rembourrée, poches, sacs) de taille
## `size`, centré sur l'origine : six faces, un biseau de `bevel` sur chaque
## arête, un triangle à chaque coin. `taper` : part dont le haut se
## resserre en largeur et en profondeur (sacs, poches gonflées en bas).
static func block(size: Vector3, bevel: float, taper: float = 0.0) -> ArrayMesh:
	var key := "block/%s/%s/%s" % [size, bevel, taper]
	if _cache.has(key):
		return _cache[key]
	var half := size * 0.5
	var b := minf(bevel, minf(half.x, minf(half.y, half.z)) * 0.9)
	# Point du coin de signes `s`, sur la face perpendiculaire à l'axe `axis`.
	var corner := func(s: Vector3, axis: int) -> Vector3:
		var p := Vector3()
		for k in 3:
			p[k] = s[k] * (half[k] if k == axis else half[k] - b)
		if s.y > 0.0:
			p.x *= 1.0 - taper
			p.z *= 1.0 - taper
		return p
	var tool := _begin()
	var signs: Array[float] = [-1.0, 1.0]
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for sa in signs:
			# Face principale.
			var quad: Array[Vector3] = []
			for pair: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var s := Vector3()
				s[axis] = sa
				s[u] = pair.x
				s[v] = pair.y
				quad.append(corner.call(s, axis))
			_quad(tool, quad[0], quad[1], quad[2], quad[3], Vector3.ZERO)
		# Biseaux des quatre arêtes parallèles à l'axe.
		for su in signs:
			for sv in signs:
				var s0 := Vector3()
				s0[u] = su
				s0[v] = sv
				s0[axis] = -1.0
				var s1 := s0
				s1[axis] = 1.0
				_quad(tool, corner.call(s0, u), corner.call(s1, u), corner.call(s1, v), corner.call(s0, v), Vector3.ZERO)
	# Coins.
	for sx in signs:
		for sy in signs:
			for sz in signs:
				var s := Vector3(sx, sy, sz)
				var a: Vector3 = corner.call(s, 0)
				var c: Vector3 = corner.call(s, 1)
				var d: Vector3 = corner.call(s, 2)
				_tri(tool, a, c, d, (a + c + d) / 3.0)
	_cache[key] = _commit(tool)
	return _cache[key]


static func _begin() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF)
	return tool


static func _commit(tool: SurfaceTool) -> ArrayMesh:
	tool.generate_normals()
	return tool.commit()


## Quadrilatère en deux triangles, tournés à l'opposé de `center`.
static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, center: Vector3) -> void:
	var outward := (a + b + c + d) * 0.25 - center
	_tri(tool, a, b, c, outward)
	_tri(tool, a, c, d, outward)


## Triangle tourné vers `facing` (faces avant dans le sens horaire, vues du
## dehors) ; les triangles dégénérés (pôles) sont ignorés.
static func _tri(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, facing: Vector3) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 1e-16:
		return
	if normal.dot(facing) > 0.0:
		var swap := b
		b = c
		c = swap
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)

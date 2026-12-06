@tool
class_name CarModel
extends FacetModel
## Voiture civile construite en code, en plusieurs gabarits (`Kind`) :
## berline, citadine, SUV, fourgon utilitaire, pick-up, taxi.
##
## Carrosserie : la caisse (sections le long de la voiture, de l'avant à
## l'arrière, épaule marquée) et le pavillon (sections dont le haut monte du
## pare-brise au toit et redescend vers la lunette) ; vitres sombres et
## montants. Détails : passages de roue, pneus et jantes à cinq branches,
## optiques avant et arrière (allumées ou non), calandre, pare-chocs,
## plaques, rétroviseurs, poignées, lignes des portes, bas de caisse,
## pot d'échappement ; selon le gabarit, barres de toit, protections de
## SUV, benne de pick-up, lumineux de taxi.
##
## Le nez regarde vers -Z, les roues posent en y = 0. La peinture prend la
## couleur `paint` ; `mesh_for` donne un maillage partagé (peinture blanche
## teintée par instance de `MultiMesh`), pour une ville entière.

enum Kind { SEDAN, HATCHBACK, SUV, VAN, PICKUP, TAXI }

## Gabarits. Caisse : [z, demi-largeur, bas, haut]. Pavillon : [z,
## demi-largeur à la ceinture, demi-largeur au toit, ceinture, toit] ;
## entre deux sections, `cabin_parts` dit ce qu'on voit (`windshield` :
## pare-brise, `side` : vitres latérales, `rear` : lunette, `panel` : tôle,
## `hatch` : hayon vitré presque droit). `pillars` : montants noirs posés
## sur les vitres (z). `doors` : lignes des portes (z). Roues : rayon,
## empattement (z avant, z arrière), largeur du pneu.
const SPECS := {
	Kind.SEDAN: {
		"body": [[-2.33, 0.76, 0.34, 0.6], [-2.27, 0.85, 0.29, 0.7], [-2.12, 0.89, 0.26, 0.77], [-1.85, 0.9, 0.25, 0.82], [-0.95, 0.9, 0.25, 0.9], [1.2, 0.9, 0.25, 0.94], [1.75, 0.9, 0.25, 0.97], [2.12, 0.89, 0.27, 0.96], [2.25, 0.86, 0.3, 0.92], [2.33, 0.79, 0.35, 0.78]],
		"cabin": [[-0.95, 0.86, 0.7, 0.9, 0.9], [-0.2, 0.86, 0.68, 0.91, 1.43], [0.95, 0.86, 0.68, 0.93, 1.42], [1.72, 0.86, 0.7, 0.97, 0.97]],
		"cabin_parts": ["windshield", "side", "rear"],
		"pillars": [0.42],
		"doors": [-0.92, 0.42, 1.25],
		"wheel": [0.32, -1.38, 1.38, 0.21],
	},
	Kind.HATCHBACK: {
		"body": [[-1.98, 0.74, 0.34, 0.6], [-1.92, 0.83, 0.29, 0.7], [-1.78, 0.86, 0.27, 0.77], [-1.55, 0.86, 0.26, 0.82], [-0.85, 0.86, 0.26, 0.92], [1.6, 0.86, 0.26, 0.98], [1.86, 0.84, 0.3, 0.98], [1.95, 0.78, 0.36, 0.9]],
		"cabin": [[-0.85, 0.82, 0.68, 0.92, 0.92], [-0.1, 0.82, 0.66, 0.93, 1.5], [1.42, 0.82, 0.66, 0.97, 1.5], [1.86, 0.82, 0.68, 0.98, 1.1]],
		"cabin_parts": ["windshield", "side", "hatch"],
		"pillars": [0.6],
		"doors": [-0.82, 0.62, 1.62],
		"wheel": [0.3, -1.25, 1.3, 0.19],
	},
	Kind.SUV: {
		"body": [[-2.38, 0.86, 0.42, 0.86], [-2.3, 0.93, 0.36, 0.98], [-1.95, 0.96, 0.36, 1.06], [-0.9, 0.96, 0.36, 1.15], [1.9, 0.96, 0.36, 1.2], [2.3, 0.94, 0.38, 1.18], [2.38, 0.88, 0.44, 1.05]],
		"cabin": [[-0.9, 0.92, 0.82, 1.15, 1.15], [-0.25, 0.92, 0.8, 1.16, 1.82], [1.85, 0.92, 0.8, 1.2, 1.84], [2.28, 0.92, 0.82, 1.2, 1.5]],
		"cabin_parts": ["windshield", "side", "hatch"],
		"pillars": [0.45, 1.3],
		"doors": [-0.88, 0.47, 1.45],
		"wheel": [0.38, -1.45, 1.45, 0.25],
		"roof_rails": true,
		"cladding": true,
	},
	Kind.VAN: {
		"body": [[-2.5, 0.86, 0.36, 0.76], [-2.44, 0.94, 0.32, 0.9], [-2.3, 0.97, 0.32, 0.99], [-2.05, 0.98, 0.32, 1.06], [-1.6, 0.98, 0.32, 1.12], [2.5, 0.98, 0.32, 1.12]],
		"cabin": [[-1.6, 0.96, 0.9, 1.12, 1.12], [-0.95, 0.96, 0.9, 1.13, 2.12], [0.1, 0.96, 0.9, 1.12, 2.15], [2.48, 0.96, 0.9, 1.12, 2.15], [2.5, 0.96, 0.9, 1.12, 2.15]],
		"cabin_parts": ["windshield", "side", "panel", "panel"],
		"pillars": [],
		"doors": [-1.55, 0.12, 0.9, 2.42],
		"wheel": [0.34, -1.75, 1.75, 0.22],
		"cladding": true,
		"rear_seam": true,
		"rear_windows": true,
	},
	Kind.PICKUP: {
		"body": [[-2.6, 0.86, 0.46, 0.88], [-2.5, 0.93, 0.4, 1.0], [-2.15, 0.96, 0.42, 1.08], [-1.1, 0.96, 0.42, 1.16], [2.5, 0.96, 0.42, 1.18], [2.6, 0.92, 0.46, 1.12]],
		"cabin": [[-1.1, 0.92, 0.82, 1.16, 1.16], [-0.45, 0.92, 0.8, 1.17, 1.86], [0.65, 0.92, 0.8, 1.17, 1.86], [0.75, 0.92, 0.82, 1.17, 1.6]],
		"cabin_parts": ["windshield", "side", "rear"],
		"pillars": [0.05],
		"doors": [-1.08, 0.05, 0.75],
		"wheel": [0.4, -1.75, 1.6, 0.26],
		"bed": [0.85, 2.5],
		"cladding": true,
	},
}

## Couleurs de peinture courantes (gris, noir, blanc, bleu, rouge…).
const PAINTS: Array[Color] = [
	Color(0.72, 0.72, 0.71), Color(0.06, 0.06, 0.07), Color(0.88, 0.88, 0.86), Color(0.11, 0.18, 0.36),
	Color(0.5, 0.07, 0.07), Color(0.34, 0.35, 0.37), Color(0.2, 0.27, 0.22), Color(0.55, 0.47, 0.33),
]
const TAXI_PAINT := Color(0.08, 0.08, 0.09)

@export var kind: Kind = Kind.SEDAN:
	set(value):
		kind = value
		_rebuild()
@export var paint := Color(0.72, 0.72, 0.71):
	set(value):
		paint = value
		_rebuild()
## Phares et feux allumés (voiture qui roule).
@export var lights_on: bool = true:
	set(value):
		lights_on = value
		_rebuild()

var _spec: Dictionary = {}
var _built_mesh: MeshInstance3D
## Construction sans les roues (montées à part pour tourner, `wheel_mesh`).
var _wheels_apart: bool = false

static var _shared: Dictionary = {}


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _built_mesh:
		_built_mesh.queue_free()
	var mesh := build_mesh(kind, lights_on, false)
	_built_mesh = MeshInstance3D.new()
	_built_mesh.name = "Body"
	_built_mesh.mesh = mesh
	add_child(_built_mesh)
	var painted := (mesh.surface_get_material(_paint_surface(mesh)) as StandardMaterial3D).duplicate() as StandardMaterial3D
	painted.albedo_color = TAXI_PAINT if kind == Kind.TAXI and paint == Color(0.72, 0.72, 0.71) else paint
	_built_mesh.set_surface_override_material(_paint_surface(mesh), painted)


## Maillage partagé du gabarit `kind` (feux `lit`), peinture teintée par la
## couleur d'instance (`MultiMesh.use_colors`).
static func mesh_for(kind: Kind, lit: bool) -> ArrayMesh:
	var key := "%d_%s" % [kind, lit]
	if not _shared.has(key):
		_shared[key] = build_mesh(kind, lit, true)
	return _shared[key]


## Rang de la surface peinte dans `mesh`.
static func _paint_surface(mesh: ArrayMesh) -> int:
	for i in mesh.get_surface_count():
		if mesh.surface_get_name(i) == "paint":
			return i
	return 0


## Caisse seule (roues à part, `wheel_mesh` aux points `wheel_points`),
## pour une voiture qui roule et dont les roues tournent.
static func body_mesh(kind: Kind, lit: bool) -> ArrayMesh:
	var key := "body_%d_%s" % [kind, lit]
	if not _shared.has(key):
		_shared[key] = build_mesh(kind, lit, false, true)
	return _shared[key]


## Roue du gabarit `kind` côté `side` (1 : droite, -1 : gauche), centrée
## sur son moyeu.
static func wheel_mesh(kind: Kind, side: float) -> ArrayMesh:
	var key := "wheel_%d_%d" % [kind, int(side)]
	if not _shared.has(key):
		var builder := CarModel.new()
		builder._spec = spec(kind)
		builder._materials = builder._paint_kit(false, false)
		var wheel: Array = builder._spec["wheel"]
		builder._build_wheel(side, Vector3(side * float(wheel[3]) * 0.5, 0.0, 0.0), float(wheel[0]), float(wheel[3]))
		_shared[key] = builder._take_mesh()
	return _shared[key]


## Centres des quatre roues (repère de la voiture) : [avant droite, avant
## gauche, arrière droite, arrière gauche] ; `side` : signe du côté.
static func wheel_points(kind: Kind) -> Array[Vector3]:
	var builder := CarModel.new()
	builder._spec = spec(kind)
	var wheel: Array = builder._spec["wheel"]
	var out: Array[Vector3] = []
	for z: float in [wheel[1], wheel[2]]:
		for side: float in [1.0, -1.0]:
			out.append(Vector3(side * (builder._body_at(z).x + 0.02 - float(wheel[3]) * 0.5), float(wheel[0]), z))
	builder.free()
	return out


## Gabarit (sections, roues…) de `kind`.
static func spec(kind: Kind) -> Dictionary:
	return SPECS[Kind.SEDAN if kind == Kind.TAXI else kind]


## Encombrement de la caisse : demi-largeur (sans rétroviseurs), demi-
## longueur, haut de caisse, toit.
static func footprint(kind: Kind) -> Vector4:
	var data := spec(kind)
	var rows: Array = data["body"]
	var half_width := 0.0
	var top := 0.0
	for row: Array in rows:
		half_width = maxf(half_width, float(row[1]))
		top = maxf(top, float(row[3]))
	var roof := 0.0
	for row: Array in data["cabin"]:
		roof = maxf(roof, float(row[4]))
	return Vector4(half_width, (float(rows[rows.size() - 1][0]) - float(rows[0][0])) * 0.5, top, roof)


static func build_mesh(car: Kind, lit: bool, instanced: bool, wheels_apart: bool = false) -> ArrayMesh:
	var builder := CarModel.new()
	builder._wheels_apart = wheels_apart
	builder._assemble(car, lit, instanced)
	return builder._take_mesh()


## Réunit les facettes accumulées en un maillage (une surface nommée par
## matériau) et libère le constructeur.
func _take_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for key: StringName in _tools:
		(_tools[key] as SurfaceTool).commit(mesh)
		mesh.surface_set_name(mesh.get_surface_count() - 1, String(key))
	_tools.clear()
	call_deferred(&"free")
	return mesh


# --- Construction ---------------------------------------------------------------

func _assemble(car: Kind, lit: bool, instanced: bool) -> void:
	_spec = spec(car)
	_materials = _paint_kit(lit, instanced)
	_build_body()
	_build_cabin()
	_build_wheels()
	_build_front()
	_build_rear()
	_build_sides()
	if _spec.get("roof_rails", false):
		_build_roof_rails()
	if _spec.has("bed"):
		_build_bed()
	if car == Kind.TAXI:
		_build_taxi_sign()


func _paint_kit(lit: bool, instanced: bool) -> Dictionary:
	var body_paint := _plain(Color.WHITE, 0.28, 0.45)
	body_paint.vertex_color_use_as_albedo = instanced
	return {
		&"paint": body_paint,
		&"glass": _plain(Color(0.13, 0.16, 0.19), 0.04, 0.55),
		&"trim": _plain(Color(0.05, 0.05, 0.055), 0.6, 0.0),
		&"plastic": _plain(Color(0.09, 0.09, 0.095), 0.75, 0.0),
		&"tyre": _plain(Color(0.04, 0.04, 0.04), 0.95, 0.0),
		&"alloy": _plain(Color(0.68, 0.69, 0.7), 0.25, 0.85),
		&"chrome": _plain(Color(0.8, 0.8, 0.82), 0.12, 1.0),
		&"plate": _plain(Color(0.92, 0.92, 0.9), 0.5, 0.0),
		&"head": _lamp(Color(1.0, 0.96, 0.86), lit, 6.0),
		&"tail": _lamp(Color(0.9, 0.05, 0.04), lit, 3.5),
		&"amber": _lamp(Color(1.0, 0.55, 0.1), false, 2.0),
		&"sign": _lamp(Color(1.0, 0.95, 0.75), lit, 3.0),
	}


func _lamp(color: Color, lit: bool, energy: float) -> StandardMaterial3D:
	var material := _plain(color if lit else color.darkened(0.35), 0.15, 0.0)
	if lit:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = energy
	return material


## Section de caisse en `z` (interpolée) : [demi-largeur, bas, haut].
func _body_at(z: float) -> Vector3:
	var rows: Array = _spec["body"]
	if z <= rows[0][0]:
		return Vector3(rows[0][1], rows[0][2], rows[0][3])
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		if z <= b[0]:
			var w: float = (z - a[0]) / maxf(b[0] - a[0], 0.001)
			return Vector3(lerpf(a[1], b[1], w), lerpf(a[2], b[2], w), lerpf(a[3], b[3], w))
	var last: Array = rows[rows.size() - 1]
	return Vector3(last[1], last[2], last[3])


## Section du pavillon en `z` : [demi-largeur ceinture, au toit, ceinture,
## toit].
func _cabin_at(z: float) -> Array:
	var rows: Array = _spec["cabin"]
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		if z >= a[0] and z <= b[0]:
			var w: float = (z - a[0]) / maxf(b[0] - a[0], 0.001)
			return [lerpf(a[1], b[1], w), lerpf(a[2], b[2], w), lerpf(a[3], b[3], w), lerpf(a[4], b[4], w)]
	var near: Array = rows[0] if z < rows[0][0] else rows[rows.size() - 1]
	return [near[1], near[2], near[3], near[4]]


## Caisse : sections à épaule marquée, dessous noir.
func _build_body() -> void:
	var rings: Array[PackedVector3Array] = []
	for row: Array in _spec["body"]:
		var z: float = row[0]
		var w: float = row[1]
		var bottom: float = row[2]
		var top: float = row[3]
		var shoulder := minf(0.16, (top - bottom) * 0.35)
		var flat: Array[Vector2] = [
			Vector2(w * 0.8, top), Vector2(w * 0.96, top - 0.04), Vector2(w, top - shoulder), Vector2(w * 0.99, bottom + 0.14), Vector2(w * 0.93, bottom),
			Vector2(-w * 0.93, bottom), Vector2(-w * 0.99, bottom + 0.14), Vector2(-w, top - shoulder), Vector2(-w * 0.96, top - 0.04), Vector2(-w * 0.8, top),
		]
		var ring := PackedVector3Array()
		for p in flat:
			ring.append(Vector3(p.x, p.y, z))
		rings.append(ring)
	_loft(rings, func(_s: int, i: int) -> StringName: return &"trim" if i == 4 else &"paint")


## Pavillon : pare-brise, vitres, montants, toit, lunette ou hayon.
func _build_cabin() -> void:
	var rows: Array = _spec["cabin"]
	var parts: Array = _spec["cabin_parts"]
	var rings: Array[PackedVector3Array] = []
	for row: Array in rows:
		rings.append(_cabin_ring(row[0], row[1], row[2], row[3], row[4]))
	for s in rings.size() - 1:
		var a := rings[s]
		var b := rings[s + 1]
		var inside := (_centroid(a) + _centroid(b)) * 0.5 + Vector3.DOWN * 0.05
		for i in 5:
			var key := _cabin_key(parts[s], i)
			_quad(key, a[i], a[i + 1], b[i + 1], b[i], inside)
	# Bouts : le premier est plat (pare-brise posé sur le capot), le
	# dernier ferme le hayon ou l'arrière du fourgon.
	var last := rings[rings.size() - 1]
	var cap_key := &"glass" if parts[parts.size() - 1] == "hatch" else &"paint"
	var center := _centroid(last)
	for i in 6:
		_tri(cap_key, center, last[i], last[(i + 1) % 6], center + Vector3(0, 0, -0.2))
	# Joints noirs autour des vitres (bas des vitres latérales).
	for s in rings.size() - 1:
		if parts[s] == "side" or parts[s] == "windshield":
			for side: float in [-1.0, 1.0]:
				var za: float = rows[s][0]
				var zb: float = rows[s + 1][0]
				var belt_a: float = rows[s][3]
				var belt_b: float = rows[s + 1][3]
				var wa: float = rows[s][1] + 0.004
				var wb: float = rows[s + 1][1] + 0.004
				_quad(&"trim", Vector3(side * wa, belt_a, za), Vector3(side * wb, belt_b, zb), Vector3(side * wb, belt_b + 0.035, zb), Vector3(side * wa, belt_a + 0.035, za), Vector3(0, belt_a, (za + zb) * 0.5))
	# Montants noirs entre les vitres.
	for z: float in _spec["pillars"]:
		for side: float in [-1.0, 1.0]:
			_cabin_strip(z, 0.07, side, &"trim")


## Anneau du pavillon : 0 ceinture droite, 1 haut de vitre droit, 2 bord
## du toit droit, 3 et 4 à gauche, 5 ceinture gauche.
func _cabin_ring(z: float, belt_half: float, roof_half: float, belt: float, roof: float) -> PackedVector3Array:
	var rail := minf(0.07, (roof - belt) * 0.25)
	return PackedVector3Array([
		Vector3(belt_half, belt, z), Vector3(roof_half, roof - rail, z), Vector3(roof_half - 0.1, roof, z),
		Vector3(-roof_half + 0.1, roof, z), Vector3(-roof_half, roof - rail, z), Vector3(-belt_half, belt, z),
	])


func _cabin_key(part: String, segment: int) -> StringName:
	var side := segment == 0 or segment == 4
	var top := segment == 2
	match part:
		"windshield":
			return &"glass" if top or side else &"paint"
		"side":
			return &"glass" if side else &"paint"
		"rear", "hatch":
			return &"glass" if top else &"paint"
	return &"paint"


## Bande verticale sur le flanc du pavillon en `z` (largeur `width`).
func _cabin_strip(z: float, width: float, side: float, key: StringName) -> void:
	var a := _cabin_at(z - width * 0.5)
	var b := _cabin_at(z + width * 0.5)
	var out := 0.006
	var p0 := Vector3(side * (a[0] + out), a[2] + 0.03, z - width * 0.5)
	var p1 := Vector3(side * (b[0] + out), b[2] + 0.03, z + width * 0.5)
	var rail_a := minf(0.07, (float(a[3]) - float(a[2])) * 0.25)
	var rail_b := minf(0.07, (float(b[3]) - float(b[2])) * 0.25)
	var p2 := Vector3(side * (b[1] + out), b[3] - rail_b, z + width * 0.5)
	var p3 := Vector3(side * (a[1] + out), a[3] - rail_a, z - width * 0.5)
	_quad(key, p0, p1, p2, p3, Vector3(0, (float(a[2]) + float(a[3])) * 0.5, z))


## Roues : pneu, flanc, jante en alliage à cinq branches, moyeu ; passage
## de roue noir derrière.
func _build_wheels() -> void:
	var wheel: Array = _spec["wheel"]
	var radius: float = wheel[0]
	var width: float = wheel[3]
	for z: float in [wheel[1], wheel[2]]:
		var section := _body_at(z)
		for side: float in [-1.0, 1.0]:
			var outer := side * (section.x + 0.02)
			var center := Vector3(0, radius, z)
			# Passage de roue : demi-disque sombre sur le flanc.
			var arch := radius + 0.07
			var face := side * (section.x + 0.004)
			var steps := 14
			for k in steps:
				var a0 := lerpf(-0.12, PI + 0.12, float(k) / steps)
				var a1 := lerpf(-0.12, PI + 0.12, float(k + 1) / steps)
				_tri(&"trim", Vector3(face, center.y, z), Vector3(face, center.y + sin(a0) * arch, z + cos(a0) * arch), Vector3(face, center.y + sin(a1) * arch, z + cos(a1) * arch), Vector3(0, center.y, z))
			if not _wheels_apart:
				_build_wheel(side, Vector3(outer, radius, z), radius, width)
	# Dessous de caisse entre les roues.
	var first: Array = _spec["body"][0]
	var last: Array = _spec["body"][_spec["body"].size() - 1]
	var under := _body_at(0.0)
	_box(&"trim", Vector3(0, under.y + 0.04, (first[0] + last[0]) * 0.5), Vector3(under.x * 1.7, 0.08, (last[0] - first[0]) * 0.92))


## Roue : pneu, flanc, jante en alliage à cinq branches, moyeu ; `hub` :
## centre de la face extérieure du pneu, côté `side`.
func _build_wheel(side: float, hub: Vector3, radius: float, width: float) -> void:
	var outer := hub.x
	var inner := outer - side * width
	var y := hub.y
	var z := hub.z
	var center := Vector3(0, y, z)
	_cylinder(&"tyre", Vector3(inner, y, z), Vector3(outer, y, z), radius, 18)
	# Flanc arrondi : anneau un peu plus petit, légèrement en saillie.
	_cylinder(&"tyre", Vector3(outer, y, z), Vector3(outer + side * 0.012, y, z), radius * 0.9, 18)
	var rim := outer + side * 0.014
	_cylinder(&"plastic", Vector3(rim - side * 0.004, y, z), Vector3(rim, y, z), radius * 0.66, 18)
	_cylinder(&"alloy", Vector3(rim, y, z), Vector3(rim + side * 0.006, y, z), radius * 0.66, 18)
	_cylinder(&"trim", Vector3(rim + side * 0.006, y, z), Vector3(rim + side * 0.008, y, z), radius * 0.56, 18)
	for k in 5:
		var angle := TAU * k / 5.0
		var dir := Vector3(0, sin(angle), cos(angle))
		var across := Vector3(0, cos(angle), -sin(angle)) * radius * 0.07
		var near := center + dir * radius * 0.14
		var far := center + dir * radius * 0.6
		var x := rim + side * 0.012
		_quad(&"alloy", Vector3(x, near.y, near.z) - across * 1.3, Vector3(x, far.y, far.z) - across, Vector3(x, far.y, far.z) + across, Vector3(x, near.y, near.z) + across * 1.3, Vector3(rim, y, z))
	_cylinder(&"chrome", Vector3(rim, y, z), Vector3(rim + side * 0.02, y, z), radius * 0.16, 10)


## Avant : phares, clignotants, calandre et logo, bouclier, plaque.
func _build_front() -> void:
	var rows: Array = _spec["body"]
	var nose: Array = rows[1]
	var z: float = rows[0][0]
	var top: float = nose[3]
	var w: float = nose[1]
	var tall: float = nose[3] - nose[2]
	for side: float in [-1.0, 1.0]:
		# Phare : verre clair sur fond chromé, en biais dans l'angle.
		var at := Vector3(side * (w - 0.27), top - 0.1, z + 0.05)
		_box(&"chrome", at + Vector3(0, 0, 0.015), Vector3(0.44, 0.15, 0.05))
		_box(&"head", at + Vector3(-side * 0.05, 0, 0), Vector3(0.3, 0.11, 0.05))
		# Phare qui tourne sur l'aile.
		_box(&"head", Vector3(side * (w - 0.04), top - 0.1, z + 0.17), Vector3(0.05, 0.1, 0.22))
		_box(&"amber", at + Vector3(side * 0.15, 0, 0.004), Vector3(0.08, 0.08, 0.05))
		# Antibrouillard dans le bouclier.
		_box(&"head" if _spec.has("cladding") else &"trim", Vector3(side * (w - 0.22), nose[2] + tall * 0.22, z + 0.0), Vector3(0.12, 0.05, 0.03))
	# Calandre : cadre chromé, grille noire à lames, logo.
	var grille_y := top - 0.13 - tall * 0.08
	_box(&"chrome", Vector3(0, grille_y, z + 0.035), Vector3(w * 0.95, 0.16 + tall * 0.12, 0.03))
	_box(&"trim", Vector3(0, grille_y, z + 0.025), Vector3(w * 0.88, 0.12 + tall * 0.12, 0.03))
	for k in 3:
		_box(&"plastic", Vector3(0, grille_y - 0.04 + k * 0.04, z + 0.015), Vector3(w * 0.86, 0.012, 0.02))
	_cylinder(&"chrome", Vector3(0, grille_y, z + 0.02), Vector3(0, grille_y, z), 0.045, 10)
	# Bouclier : bas noir, prise d'air, plaque.
	_box(&"plastic", Vector3(0, nose[2] + 0.07, z + 0.06), Vector3(w * 1.9, 0.14, 0.14))
	_box(&"trim", Vector3(0, nose[2] + 0.17, z + 0.0), Vector3(w * 0.9, 0.07, 0.02))
	_box(&"plate", Vector3(0, nose[2] + 0.17, z - 0.012), Vector3(0.52, 0.11, 0.012))
	# Essuie-glaces au pied du pare-brise.
	var base: Array = _spec["cabin"][0]
	for side: float in [-1.0, 1.0]:
		_box(&"trim", Vector3(side * 0.28 - 0.1, float(base[3]) + 0.02, float(base[0]) + 0.08), Vector3(0.55, 0.02, 0.025))


## Arrière : feux (et troisième feu stop), plaque, bouclier, échappement.
func _build_rear() -> void:
	var rows: Array = _spec["body"]
	var tail: Array = rows[rows.size() - 2]
	var z: float = rows[rows.size() - 1][0]
	var w: float = tail[1]
	var top: float = tail[3]
	var tall: float = tail[3] - tail[2]
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * (w - 0.2), top - 0.1 - tall * 0.05, z - 0.05)
		_box(&"tail", at, Vector3(0.36, 0.12 + tall * 0.06, 0.05))
		_box(&"amber", at + Vector3(-side * 0.1, -0.07 - tall * 0.03, 0.01), Vector3(0.12, 0.035, 0.04))
		_box(&"plate", at + Vector3(-side * 0.02, -0.07 - tall * 0.03, 0.012), Vector3(0.08, 0.03, 0.03))
	if _spec.get("rear_windows", false):
		for side: float in [-1.0, 1.0]:
			_box(&"trim", Vector3(side * 0.45, 1.68, z + 0.004), Vector3(0.74, 0.5, 0.01))
			_box(&"glass", Vector3(side * 0.45, 1.68, z + 0.008), Vector3(0.68, 0.44, 0.01))
	if _spec.get("rear_seam", false):
		_box(&"trim", Vector3(0, (tail[2] + 2.1) * 0.5, z + 0.006), Vector3(0.012, 2.1 - tail[2] - 0.15, 0.01))
		_box(&"chrome", Vector3(0.12, top - 0.05, z + 0.01), Vector3(0.12, 0.03, 0.02))
	# Plaque et bouclier.
	_box(&"plate", Vector3(0, top - 0.26 - tall * 0.05, z + 0.01), Vector3(0.52, 0.11, 0.012))
	_box(&"plastic", Vector3(0, tail[2] + 0.07, z - 0.04), Vector3(w * 1.9, 0.14, 0.14))
	# Troisième feu stop en haut de la lunette ou du hayon.
	var cabin: Array = _spec["cabin"]
	var back: Array = cabin[cabin.size() - 1]
	if _spec["cabin_parts"][_spec["cabin_parts"].size() - 1] != "panel":
		_box(&"tail", Vector3(0, float(back[4]) - 0.03, float(back[0]) - 0.02), Vector3(0.3, 0.03, 0.03))
	_cylinder(&"chrome", Vector3(-w * 0.55, tail[2] + 0.04, z - 0.05), Vector3(-w * 0.55, tail[2] + 0.04, z + 0.06), 0.035, 8)


## Flancs : lignes des portes, poignées, bas de caisse, rétroviseurs,
## protections (SUV, fourgon, pick-up).
func _build_sides() -> void:
	var wheel: Array = _spec["wheel"]
	var cabin: Array = _spec["cabin"]
	for side: float in [-1.0, 1.0]:
		for z: float in _spec["doors"]:
			var section := _body_at(z)
			var x := side * (section.x + 0.003)
			var low := section.y + 0.12
			var high := section.z - 0.04
			# Pas de ligne à travers un passage de roue.
			if absf(z - float(wheel[1])) < float(wheel[0]) + 0.1 or absf(z - float(wheel[2])) < float(wheel[0]) + 0.1:
				low = float(wheel[0]) * 2.0 + 0.1
			_quad(&"trim", Vector3(x, low, z - 0.006), Vector3(x, low, z + 0.006), Vector3(x, high, z + 0.006), Vector3(x, high, z - 0.006), Vector3(0, (low + high) * 0.5, z))
		# Poignées : derrière chaque ligne de porte avant le dernier montant.
		var doors: Array = _spec["doors"]
		for k in doors.size() - 1:
			var hz: float = float(doors[k + 1]) - 0.22
			var section := _body_at(hz)
			_box(&"chrome", Vector3(side * (section.x + 0.012), section.z - 0.2, hz), Vector3(0.025, 0.035, 0.16))
		# Bas de caisse et ligne de ceinture chromée.
		var front: float = float(wheel[1]) + float(wheel[0]) + 0.12
		var rear: float = float(wheel[2]) - float(wheel[0]) - 0.12
		var mid := _body_at((front + rear) * 0.5)
		_box(&"plastic" if _spec.has("cladding") else &"trim", Vector3(side * (mid.x - 0.005), mid.y + 0.06, (front + rear) * 0.5), Vector3(0.04, 0.1, rear - front))
		if _spec.has("cladding"):
			for z: float in [wheel[1], wheel[2]]:
				var s := _body_at(z)
				var arch := float(wheel[0]) + 0.12
				var face := side * (s.x + 0.002)
				for k in 10:
					var a0 := lerpf(0.0, PI, float(k) / 10.0)
					var a1 := lerpf(0.0, PI, float(k + 1) / 10.0)
					var c := Vector3(face, float(wheel[0]), z)
					_quad(&"plastic", c + Vector3(0, sin(a0), cos(a0)) * (arch - 0.06), c + Vector3(0, sin(a0), cos(a0)) * arch, c + Vector3(0, sin(a1), cos(a1)) * arch, c + Vector3(0, sin(a1), cos(a1)) * (arch - 0.06), Vector3(0, c.y, z))
		# Rétroviseur : bras et coque peinte, miroir noir.
		var base: Array = cabin[0]
		var mz: float = float(base[0]) + 0.28
		var m := _cabin_at(mz)
		var mx := side * (float(m[0]) + 0.13)
		var my := float(m[2]) + 0.1
		_box(&"trim", Vector3(side * (float(m[0]) + 0.04), my - 0.04, mz), Vector3(0.1, 0.04, 0.06))
		_box(&"paint", Vector3(mx, my, mz), Vector3(0.12, 0.11, 0.08))
		_box(&"glass", Vector3(mx, my, mz + 0.042), Vector3(0.1, 0.09, 0.01))
		_box(&"amber", Vector3(mx + side * 0.05, my - 0.02, mz - 0.03), Vector3(0.03, 0.02, 0.03))


## Barres de toit (SUV).
func _build_roof_rails() -> void:
	var cabin: Array = _spec["cabin"]
	var z0: float = float(cabin[1][0]) + 0.1
	var z1: float = float(cabin[2][0]) - 0.05
	var roof: float = cabin[1][4]
	var half: float = float(cabin[1][2]) - 0.14
	for side: float in [-1.0, 1.0]:
		_box(&"plastic", Vector3(side * half, roof + 0.07, (z0 + z1) * 0.5), Vector3(0.05, 0.035, z1 - z0))
		for z: float in [z0 + 0.05, z1 - 0.05]:
			_box(&"plastic", Vector3(side * half, roof + 0.03, z), Vector3(0.06, 0.06, 0.1))


## Benne du pick-up : fond sombre entre les ridelles, hayon marqué.
func _build_bed() -> void:
	var bed: Array = _spec["bed"]
	var section := _body_at((float(bed[0]) + float(bed[1])) * 0.5)
	var length: float = float(bed[1]) - float(bed[0])
	_box(&"trim", Vector3(0, section.z + 0.004, (float(bed[0]) + float(bed[1])) * 0.5), Vector3((section.x - 0.07) * 2.0, 0.01, length))
	for side: float in [-1.0, 1.0]:
		_box(&"plastic", Vector3(side * (section.x - 0.035), section.z + 0.012, (float(bed[0]) + float(bed[1])) * 0.5), Vector3(0.07, 0.02, length))
	var z: float = _spec["body"][_spec["body"].size() - 1][0]
	_box(&"trim", Vector3(0, section.z - 0.08, z + 0.004), Vector3(section.x * 1.6, 0.012, 0.01))
	_box(&"chrome", Vector3(0, section.z - 0.14, z + 0.01), Vector3(0.18, 0.04, 0.02))


## Lumineux de taxi sur le toit.
func _build_taxi_sign() -> void:
	var cabin: Array = _spec["cabin"]
	var roof: float = cabin[1][4]
	var z: float = (float(cabin[1][0]) + float(cabin[2][0])) * 0.5
	_box(&"plastic", Vector3(0, roof + 0.03, z), Vector3(0.5, 0.05, 0.16))
	_box(&"sign", Vector3(0, roof + 0.1, z), Vector3(0.44, 0.1, 0.12))

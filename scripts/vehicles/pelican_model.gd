@tool
class_name PelicanModel
extends FacetModel
## P-07 « Pélican », cargo à décollage vertical (conception originale),
## extérieur construit en code (1 unité = 1 m, environ 60 m de long) :
##
## - coque trapue à flancs plats et arêtes coupées, bleu pétrole usé, bandes
##   orange et marquages au pochoir ;
## - poste de pilotage vitré décalé à tribord, au-dessus d'un nez bas en
##   forme de bec ;
## - quatre propulseurs carrés au bout de pylônes, orientables
##   (`thruster_tilt` : 0 vers le bas, 1 vers l'arrière) ;
## - épine dorsale technique, deux dérives courtes, quatre jambes d'atterrissage.
##
## L'arrière est ouvert : la porte-rampe est animée par `Pelican`. L'intérieur
## est dans `PelicanInterior`.
##
## Repère : l'avant vers -Z, posé au sol (y = 0).

const HULL := Color(0.13, 0.27, 0.31)
const HULL_WORN := Color(0.2, 0.34, 0.37)
const HULL_DARK := Color(0.08, 0.12, 0.14)
const ORANGE := Color(0.86, 0.4, 0.08)
const METAL := Color(0.38, 0.39, 0.4)

## Coque : avant, arrière (z), demi-largeur, bas et haut.
const FRONT := -28.0
const BACK := 26.0
const HALF := 8.6
const BOTTOM := 1.5
const TOP := 12.2
## Ouverture arrière : demi-largeur, seuil et haut.
const DOOR_HALF := 5.0
const DOOR_SILL := 2.4
const DOOR_TOP := 8.6
## Poste de pilotage : axe (x) et demi-largeur.
const POD_X := 4.9
const POD_HALF := 3.7
## Propulseurs : axe (|x|), hauteur, positions (z), côté et hauteur du caisson.
const THRUSTER_X := 13.4
const THRUSTER_Y := 8.6
const THRUSTER_Z: Array[float] = [-17.0, 17.0]
const THRUSTER_SIZE := Vector3(5.4, 4.6, 5.4)
## Jambes d'atterrissage (|x|, z).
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
		&"hull": _plain(HULL, 0.62, 0.35), &"worn": _plain(HULL_WORN, 0.75, 0.3), &"dark": _plain(HULL_DARK, 0.8, 0.3),
		&"orange": _plain(ORANGE, 0.65, 0.15), &"metal": _plain(METAL, 0.45, 0.7), &"glass": _glass(),
		&"lit": _glow(Color(1.0, 0.86, 0.6)), &"red": _glow(Color(1.0, 0.15, 0.1)), &"green": _glow(Color(0.2, 1.0, 0.4)),
		&"burner": _glow(Color(1.0, 0.5, 0.15)),
	}
	_build_hull()
	_build_nose()
	_build_details()
	_commit("Hull")
	for z in THRUSTER_Z:
		for side: float in [-1.0, 1.0]:
			_build_thruster(side, z)
	_build_markings()
	thruster_tilt = thruster_tilt
	burn = burn


func _glass() -> StandardMaterial3D:
	var material := _plain(Color(0.35, 0.55, 0.6, 0.35), 0.05, 0.4)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


## Peau entre des anneaux successifs, sans bouchon.
func _skin(rings: Array[PackedVector3Array], key_for: Callable) -> void:
	for s in rings.size() - 1:
		var inside := (_centroid(rings[s]) + _centroid(rings[s + 1])) * 0.5
		for i in 8:
			var j := (i + 1) % 8
			_quad(key_for.call(s, i), rings[s][i], rings[s][j], rings[s + 1][j], rings[s + 1][i], inside)


func _cap(key: StringName, points: PackedVector3Array, inside: Vector3) -> void:
	var center := _centroid(points)
	for i in points.size():
		_tri(key, center, points[i], points[(i + 1) % points.size()], inside)


static func _section(z: float, x: float, half: float, bottom: float, top: float, chamfer_top: float, chamfer_bottom: float) -> PackedVector3Array:
	return ring(Vector3(x, 0.0, z), Vector3.RIGHT, Vector3.UP, half, bottom, top, chamfer_top, chamfer_bottom)


func _build_hull() -> void:
	# Tronçons : deux bandes orange étroites, des panneaux plus ou moins usés.
	var cuts: Array[float] = [FRONT, -23.0, -22.0, -13.0, -4.0, 5.0, 14.0, 22.0, 23.0, BACK]
	var rings: Array[PackedVector3Array] = []
	for z in cuts:
		rings.append(_section(z, 0.0, HALF, BOTTOM, TOP, 1.2, 0.9))
	_skin(rings, func(s: int, i: int) -> StringName:
		if i >= 2 and i <= 4:
			return &"dark"
		if s == 1 or s == 7:
			return &"orange"
		return &"worn" if s % 3 == 2 else &"hull")
	# Arrière : cadre de la porte-rampe.
	var inside := Vector3(0.0, 6.0, 0.0)
	for side: float in [-1.0, 1.0]:
		_cap(&"hull", PackedVector3Array([Vector3(side * DOOR_HALF, BOTTOM, BACK), Vector3(side * HALF * 0.6, BOTTOM, BACK), Vector3(side * HALF, BOTTOM + 0.9, BACK),
				Vector3(side * HALF, TOP - 1.2, BACK), Vector3(side * DOOR_HALF, TOP - 0.08, BACK)]), inside)
		_box(&"orange", Vector3(side * (DOOR_HALF + 0.2), (DOOR_SILL + DOOR_TOP) * 0.5, BACK + 0.1), Vector3(0.4, DOOR_TOP - DOOR_SILL, 0.3))
		for y: float in [4.0, 6.0, 8.0]:
			_box(&"red", Vector3(side * 6.9, y, BACK + 0.08), Vector3(0.5, 0.18, 0.1))
	_quad(&"hull", Vector3(-DOOR_HALF, DOOR_TOP, BACK), Vector3(DOOR_HALF, DOOR_TOP, BACK), Vector3(DOOR_HALF, TOP, BACK), Vector3(-DOOR_HALF, TOP, BACK), inside)
	_quad(&"dark", Vector3(-DOOR_HALF, BOTTOM, BACK), Vector3(DOOR_HALF, BOTTOM, BACK), Vector3(DOOR_HALF, DOOR_SILL, BACK), Vector3(-DOOR_HALF, DOOR_SILL, BACK), inside)
	_box(&"orange", Vector3(0.0, DOOR_TOP + 0.2, BACK + 0.1), Vector3(DOOR_HALF * 2.0 + 0.8, 0.4, 0.3))


func _build_nose() -> void:
	var inside := Vector3(0.0, 6.0, 0.0)
	var pod_left := POD_X - POD_HALF
	# Cloison avant, à bâbord du poste de pilotage.
	_cap(&"hull", PackedVector3Array([Vector3(pod_left + 0.1, TOP, FRONT), Vector3(-HALF * 0.55, TOP, FRONT), Vector3(-HALF, TOP - 1.2, FRONT),
			Vector3(-HALF, 6.8, FRONT), Vector3(pod_left + 0.1, 6.8, FRONT)]), inside)
	# Bandeau vitré de la salle commune.
	_box(&"lit", Vector3(-3.6, 9.4, FRONT - 0.05), Vector3(7.0, 1.0, 0.1))
	for x: float in [-7.2, -5.4, -3.6, -1.8, 0.0]:
		_box(&"dark", Vector3(x, 9.4, FRONT - 0.08), Vector3(0.16, 1.3, 0.16))
	# Bec : le nez bas, sous le poste.
	var beak: Array[PackedVector3Array] = [
		_section(FRONT, 0.0, HALF, BOTTOM, 6.9, 0.5, 0.9), _section(-31.5, 0.0, 7.4, 2.0, 6.6, 1.0, 1.0), _section(-35.0, 0.6, 4.4, 3.1, 5.3, 0.8, 0.8),
	]
	_skin(beak, func(s: int, i: int) -> StringName: return &"dark" if i >= 2 and i <= 4 else (&"worn" if s == 1 else &"hull"))
	_cap(&"dark", beak[2], inside)
	for x: float in [-1.6, 2.8]:
		_box(&"lit", Vector3(x, 4.2, -35.05), Vector3(1.1, 0.5, 0.12))
	# Poste de pilotage : verrière sur l'avant.
	var pod: Array[PackedVector3Array] = [
		_section(FRONT, POD_X, POD_HALF, 6.8, TOP, 1.2, 0.3), _section(-30.0, POD_X, POD_HALF - 0.05, 6.8, TOP - 0.1, 1.2, 0.3),
		_section(-33.6, POD_X, 3.3, 6.8, 9.9, 0.7, 0.3), _section(-34.4, POD_X, 3.0, 6.9, 8.3, 0.4, 0.3),
	]
	_skin(pod, func(s: int, i: int) -> StringName:
		if i >= 2 and i <= 4:
			return &"dark"
		return &"hull" if s == 0 else (&"glass" if s == 1 or i == 7 or i == 0 or i == 6 else &"hull"))
	_cap(&"hull", pod[3], Vector3(POD_X, 8.0, -30.0))
	# Montants de la verrière.
	for i: int in [0, 1, 6, 7]:
		_cylinder(&"dark", pod[1][i], pod[2][i], 0.1, 6)
		_cylinder(&"dark", pod[1][i], pod[1][(i + 1) % 8], 0.1, 6)
		_cylinder(&"dark", pod[2][i], pod[3][i], 0.1, 6)
	_cylinder(&"dark", pod[2][0], pod[2][7], 0.1, 6)
	_box(&"orange", Vector3(POD_X, 6.95, -34.45), Vector3(5.0, 0.25, 0.2))


func _build_details() -> void:
	# Plaques rapportées sur les flancs et le dos (tirage fixe).
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	for side: float in [-1.0, 1.0]:
		for i in 46:
			var size := Vector3(0.08 + rng.randf() * 0.1, rng.randf_range(0.5, 1.8), rng.randf_range(0.8, 3.2))
			var at := Vector3(side * HALF, rng.randf_range(3.2, 10.0), rng.randf_range(FRONT + 2.0, BACK - 2.0))
			_box([&"worn", &"hull", &"dark", &"hull"][rng.randi() % 4], at, size)
		# Hublots : deux ponts à l'avant.
		for z: float in [-25.0, -22.5, -18.5, -15.0, -11.5, -8.0]:
			_box(&"dark", Vector3(side * (HALF + 0.08), 9.0, z), Vector3(0.12, 1.1, 1.3))
			_box(&"lit", Vector3(side * (HALF + 0.12), 9.0, z), Vector3(0.1, 0.8, 1.0))
		for z: float in [-23.0, -12.0]:
			_box(&"dark", Vector3(side * (HALF + 0.08), 4.6, z), Vector3(0.12, 1.0, 1.0))
			_box(&"lit", Vector3(side * (HALF + 0.12), 4.6, z), Vector3(0.1, 0.7, 0.7))
		# Conduites le long des flancs, colliers.
		for k in 3:
			var y := 2.95 + k * 0.32
			_cylinder(&"metal", Vector3(side * (HALF + 0.22), y, -6.0), Vector3(side * (HALF + 0.22), y, 24.0), 0.12, 8)
		for z: float in [-5.0, 1.0, 7.0, 13.0, 19.0, 24.0]:
			_box(&"dark", Vector3(side * (HALF + 0.2), 3.27, z), Vector3(0.5, 1.1, 0.3))
		# Radiateurs à ailettes.
		for n in 12:
			_box(&"metal", Vector3(side * (HALF + 0.2), 8.6, -4.0 + n * 0.5), Vector3(0.4, 2.6, 0.12))
		_box(&"dark", Vector3(side * (HALF + 0.05), 8.6, -1.2), Vector3(0.2, 3.0, 6.6))
		# Dérive courte, inclinée vers l'extérieur.
		var fin := PackedVector3Array([Vector3(side * 5.6, TOP - 0.2, 14.0), Vector3(side * 5.6, TOP - 0.2, 25.0), Vector3(side * 7.4, 17.0, 26.5), Vector3(side * 7.4, 17.0, 21.5)])
		for face: float in [-0.18, 0.18]:
			_quad(&"hull" if face * side > 0.0 else &"worn", fin[0] + Vector3(face, 0, 0), fin[1] + Vector3(face, 0, 0), fin[2] + Vector3(face, 0, 0), fin[3] + Vector3(face, 0, 0), _centroid(fin))
		for e in 4:
			_cylinder(&"orange" if e == 2 else &"dark", fin[e], fin[(e + 1) % 4], 0.2, 6)
		_box(&"red" if side < 0.0 else &"green", Vector3(side * 7.4, 17.3, 24.0), Vector3(0.3, 0.3, 0.8))
		# Jambes d'atterrissage.
		for leg in LEGS:
			var foot := Vector3(side * leg.x, 0.0, leg.y)
			_box(&"dark", foot + Vector3(0, 0.15, 0), Vector3(2.2, 0.3, 3.4))
			_box(&"metal", foot + Vector3(0, 0.45, 0), Vector3(1.0, 0.4, 1.6))
			_cylinder(&"metal", foot + Vector3(0, 0.5, 0), foot + Vector3(0, 2.6, 0), 0.32, 10)
			_cylinder(&"dark", foot + Vector3(0, 1.3, 0), foot + Vector3(0, 2.6, 0), 0.5, 10)
			_cylinder(&"metal", foot + Vector3(0, 0.6, 1.0), foot + Vector3(0, 2.4, 2.6), 0.14, 8)
	# Épine dorsale : caissons, évents, antennes.
	for n in 9:
		var z := -24.0 + n * 5.2
		_box(&"dark" if n % 2 else &"worn", Vector3(-0.6, TOP + 0.35, z), Vector3(3.4 - 0.5 * (n % 3), 0.8, 4.2))
		_box(&"metal", Vector3(-0.6, TOP + 0.85, z), Vector3(1.4, 0.3, 2.6))
	for x: float in [-3.4, 2.6]:
		_cylinder(&"metal", Vector3(x, TOP + 0.15, -24.0), Vector3(x, TOP + 0.15, 20.0), 0.16, 8)
	_cylinder(&"metal", Vector3(-3.0, TOP, -20.0), Vector3(-3.0, TOP + 5.0, -20.0), 0.09, 6)
	_cylinder(&"metal", Vector3(-3.9, TOP + 3.6, -20.0), Vector3(-2.1, TOP + 3.6, -20.0), 0.05, 6)
	_box(&"red", Vector3(-3.0, TOP + 5.1, -20.0), Vector3(0.25, 0.25, 0.25))
	_cylinder(&"worn", Vector3(2.4, TOP + 0.1, -14.0), Vector3(2.4, TOP + 1.2, -14.0), 1.3, 14)


## Propulseur : pylône fixe, caisson carré creux sur un pivot, grille d'aubes
## et couronne de tuyère.
func _build_thruster(side: float, z: float) -> void:
	var at := Vector3(side * THRUSTER_X, THRUSTER_Y, z)
	var reach := THRUSTER_X - THRUSTER_SIZE.x * 0.5 - HALF
	_box(&"hull", Vector3(side * (HALF + reach * 0.5), THRUSTER_Y, z), Vector3(reach + 0.6, 1.5, 3.2))
	_box(&"orange", Vector3(side * (HALF + reach * 0.5), THRUSTER_Y, z), Vector3(0.5, 1.6, 3.3))
	_cylinder(&"metal", Vector3(side * HALF, THRUSTER_Y - 2.6, z), Vector3(side * (HALF + reach), THRUSTER_Y - 0.4, z), 0.22, 8)
	_commit("Pylon")
	var pivot := Node3D.new()
	pivot.name = "Thruster"
	pivot.position = at
	add_child(pivot, true)
	_thrusters.append(pivot)
	var h := THRUSTER_SIZE * 0.5
	for d: float in [-1.0, 1.0]:
		_box(&"hull", Vector3(d * (h.x - 0.35), 0.0, 0.0), Vector3(0.7, THRUSTER_SIZE.y, THRUSTER_SIZE.z))
		_box(&"hull", Vector3(0.0, 0.0, d * (h.z - 0.35)), Vector3(THRUSTER_SIZE.x - 1.4, THRUSTER_SIZE.y, 0.7))
		_box(&"orange", Vector3(d * (h.x + 0.02), 1.2, 0.0), Vector3(0.1, 0.5, THRUSTER_SIZE.z))
		_box(&"dark", Vector3(d * (h.x + 0.05), -0.6, 0.0), Vector3(0.2, 1.8, 3.0))
		_box(&"metal", Vector3(d * (h.x - 0.5), -h.y - 0.3, 0.0), Vector3(0.4, 0.7, THRUSTER_SIZE.z - 0.6))
		_box(&"metal", Vector3(0.0, -h.y - 0.3, d * (h.z - 0.5)), Vector3(THRUSTER_SIZE.x - 1.4, 0.7, 0.4))
	# Aubes d'entrée, moyeu, anneau de combustion.
	for n in 5:
		_box(&"metal", Vector3(-1.6 + n * 0.8, h.y - 0.5, 0.0), Vector3(0.1, 0.7, THRUSTER_SIZE.z - 1.4))
	_box(&"dark", Vector3(0.0, 0.2, 0.0), Vector3(THRUSTER_SIZE.x - 1.4, 0.3, THRUSTER_SIZE.z - 1.4))
	_cylinder(&"metal", Vector3(0.0, -h.y, 0.0), Vector3(0.0, 0.1, 0.0), 0.8, 12)
	_cylinder(&"burner", Vector3(0.0, -0.3, 0.0), Vector3(0.0, 0.0, 0.0), 1.6, 16)
	_commit("Pod", pivot)


func _build_markings() -> void:
	markings = Node3D.new()
	markings.name = "Markings"
	add_child(markings)
	for side: float in [-1.0, 1.0]:
		for mark: Array in [["P-07", 10.0, 6.2, 420], ["PÉLICAN", -2.0, 5.6, 200]]:
			var label := Label3D.new()
			label.text = mark[0]
			label.font_size = mark[3]
			label.pixel_size = 0.006
			label.outline_size = 0
			label.modulate = Color(0.85, 0.85, 0.78)
			label.position = Vector3(side * (HALF + 0.24), mark[2], mark[1])
			label.rotation.y = side * PI * 0.5
			label.double_sided = false
			markings.add_child(label)

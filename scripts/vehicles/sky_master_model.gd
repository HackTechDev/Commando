@tool
class_name SkyMasterModel
extends FacetModel
## HCA-40 Sky Master, avion de transport stratégique super-lourd (images de
## référence dans `../CommandoAsset/vehicles/airliftcommand`), construit en
## code (1 unité = 1 m) :
##
## - fuselage porteur en pointe de flèche, gris acier : nez arrondi et bas,
##   bosse du poste de pilotage (vitres), dos plat avec deux prises d'air et
##   une arête dorsale, ventre en V et panneaux inclinés sous le menton ;
## - ailes en delta à dièdre négatif (elles descendent vers les bouts),
##   bord de fuite droit, chevrons blancs ;
## - grandes dérives verticales de bout d'aile, plus hautes que le dos,
##   descendant presque au sol, feux rouges au sommet ;
## - quatre nacelles ovales à double tuyère : deux hautes sur les épaules,
##   de part et d'autre du poste, deux basses sous les ailes ; entrées
##   sombres à deux soufflantes devant, deux sorties derrière ;
## - soute traversante : nez-soute qui se relève (`cargo_open`) et rampe
##   avant qui descend au sol, porte-rampe arrière (`rear_open`) ;
## - train : atterrisseur avant à roues jumelées, deux trains principaux à
##   trois essieux sous le ventre, qui remontent en vol dans le nez et dans
##   deux carénages latéraux (`gear_down`).
##
## Repère : l'avant vers -Z, posé au sol (y = 0), l'origine au milieu de la
## soute.

## Section du fuselage : nombre de points d'un anneau.
const RING := 24
## Sections du fuselage, du nez à la queue : z, demi-largeur, bas, haut,
## rondeur du haut et du bas (2 : ellipse ; plus : plus carré).
const NOSE: Array[Array] = [
	[-27.0, 0.5, 4.3, 4.9, 2.0, 2.0],
	[-26.2, 2.0, 3.7, 5.9, 2.2, 2.4],
	[-24.6, 3.6, 3.3, 7.0, 2.4, 2.8],
	[-22.4, 4.9, 3.1, 8.1, 2.6, 3.0],
	[-20.0, 5.9, 3.0, 8.9, 2.8, 3.2],
]
const BODY: Array[Array] = [
	[-20.0, 5.9, 3.0, 8.9, 2.8, 3.2],
	[-16.5, 6.9, 2.9, 9.6, 3.0, 3.4],
	[-11.0, 7.6, 2.9, 9.9, 3.2, 3.6],
	[0.0, 7.8, 2.9, 9.9, 3.4, 3.6],
	[10.0, 7.4, 3.0, 9.6, 3.4, 3.6],
	[17.0, 6.4, 3.3, 9.0, 3.2, 3.4],
	[21.5, 5.2, 3.7, 8.4, 3.0, 3.2],
]
## Charnière du nez-soute (en haut de sa jonction avec le fuselage).
const VISOR_HINGE := Vector3(0.0, 8.9, -20.0)
## Ouverture du nez-soute (degrés).
const VISOR_OPEN := 72.0
## Soute : demi-largeur, plancher, plafond, de l'avant à l'arrière.
const HOLD_HALF := 4.2
const HOLD_FLOOR := 3.25
const HOLD_TOP := 8.0
const HOLD_FRONT := -20.0
const HOLD_BACK := 21.5
## Rampes : longueur, largeur.
const NOSE_RAMP := Vector2(10.0, 7.6)
const REAR_RAMP := Vector2(8.0, 7.6)
## Ailes : emplanture (bord d'attaque, bord de fuite) et saumon (x, z avant,
## z arrière), hauteur du plan moyen et épaisseur à l'emplanture et au
## saumon.
const WING_ROOT := Vector3(6.4, -21.0, 19.5)
const WING_TIP := Vector3(22.0, 5.0, 13.5)
const WING_Y := Vector2(6.6, 4.4)
const WING_THICK := Vector2(3.0, 1.0)
## Dérives de bout d'aile : bas et haut (y), corde en bas et en haut (z
## avant, z arrière), épaisseur, inclinaison vers l'extérieur (degrés).
const FIN_Y := Vector2(1.6, 14.2)
const FIN_BOTTOM := Vector2(1.0, 14.0)
const FIN_TOP := Vector2(5.5, 14.8)
const FIN_THICK := 0.55
const FIN_CANT := 6.0
## Nacelles : centre (x, y), de l'avant à l'arrière (z), demi-largeur,
## demi-hauteur.
const PODS: Array[Array] = [
	[9.2, 9.5, -12.5, 2.5, 3.2, 1.65],
	[17.0, 4.0, -9.0, 5.5, 3.2, 1.65],
]
## Train : atterrisseur avant (z), trains principaux (x, z des essieux),
## rayon des roues.
const NOSE_GEAR_Z := -18.5
const MAIN_GEAR_X := 8.6
const MAIN_GEAR_Z: Array[float] = [-1.0, 1.7, 4.4]
const WHEEL := 0.78
## Course du train qui rentre (m, vers le haut).
const GEAR_TRAVEL := 3.1

const STEEL := Color(0.34, 0.36, 0.38)
const STEEL_DARK := Color(0.23, 0.245, 0.26)
const INTAKE := Color(0.06, 0.065, 0.07)
const GLASS := Color(0.05, 0.07, 0.09)
const HOLD_GREY := Color(0.3, 0.31, 0.3)
const STRIPE := Color(0.82, 0.83, 0.84)
const TIRE := Color(0.06, 0.06, 0.06)
const CHROME := Color(0.62, 0.63, 0.64)

## Ouverture du nez-soute et de la rampe avant (0 : fermé, 1 : ouvert,
## rampe au sol).
@export_range(0.0, 1.0) var cargo_open: float = 0.0:
	set(value):
		cargo_open = clampf(value, 0.0, 1.0)
		_pose_cargo()
## Ouverture de la porte-rampe arrière (0 : fermée, 1 : au sol).
@export_range(0.0, 1.0) var rear_open: float = 0.0:
	set(value):
		rear_open = clampf(value, 0.0, 1.0)
		_pose_rear()

## Train sorti (1) ou rentré (0).
@export_range(0.0, 1.0) var gear_down: float = 1.0:
	set(value):
		gear_down = clampf(value, 0.0, 1.0)
		_pose_gear()

var _gear: Node3D
var _visor: Node3D
var _nose_ramp: Node3D
var _rear_ramp: Node3D


func _ready() -> void:
	for child in get_children():
		child.free()
	_make_materials()
	_build()
	_pose_cargo()
	_pose_rear()


func _make_materials() -> void:
	_materials[&"hull"] = _plain(STEEL, 0.5, 0.55)
	_materials[&"dark"] = _plain(STEEL_DARK, 0.6, 0.5)
	_materials[&"intake"] = _plain(INTAKE, 0.9, 0.2)
	_materials[&"glass"] = _plain(GLASS, 0.08, 0.6)
	_materials[&"hold"] = _plain(HOLD_GREY, 0.85, 0.2)
	_materials[&"stripe"] = _plain(STRIPE, 0.6, 0.1)
	_materials[&"tire"] = _plain(TIRE, 0.95, 0.0)
	_materials[&"chrome"] = _plain(CHROME, 0.25, 0.9)
	_materials[&"red"] = _glow(Color(1.0, 0.12, 0.08))
	_materials[&"white"] = _glow(Color(1.0, 0.95, 0.85))
	_materials[&"strip"] = _glow(Color(0.95, 0.92, 0.8))


func _build() -> void:
	_build_body()
	_build_wings()
	_build_fins()
	_build_pods()
	_build_details()
	_build_hold()
	_build_gear_bays()
	_build_lights()
	_commit("Body")
	_gear = Node3D.new()
	_gear.name = "Gear"
	add_child(_gear)
	_build_gear()
	_commit("Wheels", _gear)
	_pose_gear()
	# Éclairage de la soute (visible de loin, portes ouvertes, la nuit).
	var lamp := OmniLight3D.new()
	lamp.name = "HoldLight"
	lamp.position = Vector3(0.0, HOLD_TOP - 0.8, 0.0)
	lamp.light_color = Color(1.0, 0.92, 0.78)
	lamp.light_energy = 1.6
	lamp.omni_range = 24.0
	lamp.shadow_enabled = false
	add_child(lamp)
	_build_visor()
	_build_ramps()


# --- Outils ----------------------------------------------------------------

## Anneau en super-ellipse (`RING` points, du haut vers la droite) à `z`, de
## demi-largeur `w`, de `bottom` à `top` ; décalé de `offset`.
static func section(z: float, w: float, bottom: float, top: float, round_top: float, round_bottom: float, offset: Vector3 = Vector3.ZERO) -> PackedVector3Array:
	var points := PackedVector3Array()
	var mid := (bottom + top) * 0.5
	var h := (top - bottom) * 0.5
	for i in RING:
		var phi := PI * 0.5 - TAU * i / RING
		var c := cos(phi)
		var s := sin(phi)
		var e := round_top if s >= 0.0 else round_bottom
		points.append(offset + Vector3(w * signf(c) * pow(absf(c), 2.0 / e), mid + h * signf(s) * pow(absf(s), 2.0 / e), z))
	return points


## Anneau en stade (nacelle ovale) autour de `center`, dans le plan XY.
static func stadium(center: Vector3, half_width: float, half_height: float, sides: int = 8) -> PackedVector3Array:
	var points := PackedVector3Array()
	var straight := maxf(half_width - half_height, 0.0)
	for k in sides + 1:
		var a := -PI * 0.5 + PI * k / sides
		points.append(center + Vector3(straight + half_height * cos(a), half_height * sin(a), 0.0))
	for k in sides + 1:
		var a := PI * 0.5 + PI * k / sides
		points.append(center + Vector3(-straight + half_height * cos(a), half_height * sin(a), 0.0))
	return points


func _rings(table: Array[Array], offset: Vector3 = Vector3.ZERO) -> Array[PackedVector3Array]:
	var rings: Array[PackedVector3Array] = []
	for row: Array in table:
		rings.append(section(row[0], row[1], row[2], row[3], row[4], row[5], offset))
	return rings


## Plaque à faces plates entre deux contours (dessus, dessous) de même
## nombre de points, convexes.
func _slab(key: StringName, top: PackedVector3Array, bottom: PackedVector3Array) -> void:
	var inside := (_centroid(top) + _centroid(bottom)) * 0.5
	for i in range(1, top.size() - 1):
		_tri(key, top[0], top[i], top[i + 1], inside)
		_tri(key, bottom[0], bottom[i], bottom[i + 1], inside)
	for i in top.size():
		var j := (i + 1) % top.size()
		_quad(key, top[i], top[j], bottom[j], bottom[i], inside)


# --- Coque -----------------------------------------------------------------

func _build_body() -> void:
	# Ouvert à l'avant (bouche de la soute, fermée par le nez-soute).
	var rings := _rings(BODY)
	var inside := Vector3(0.0, 6.0, 0.0)
	for s in rings.size() - 1:
		var a := rings[s]
		var b := rings[s + 1]
		for i in a.size():
			var j := (i + 1) % a.size()
			_quad(&"hull", a[i], a[j], b[j], b[i], inside)
	# Cadre de la bouche de soute, autour de l'ouverture.
	var front := rings[0]
	var mouth := _mouth(HOLD_FRONT + 0.05)
	var center := _centroid(front)
	for i in front.size():
		var j := (i + 1) % front.size()
		_quad(&"dark", front[i], front[j], mouth[j], mouth[i], center + Vector3(0, 0, 1))
	# Arrière : panneau autour de la porte-rampe.
	var back := rings[rings.size() - 1]
	var door := _mouth(HOLD_BACK - 0.05, 0.9)
	for i in back.size():
		var j := (i + 1) % back.size()
		_quad(&"hull", back[i], back[j], door[j], door[i], _centroid(back) - Vector3(0, 0, 1))


## Contour de la bouche de soute à `z` (rectangle aux coins arrondis, du
## même nombre de points qu'un anneau), réduit de `shrink`.
func _mouth(z: float, shrink: float = 1.0) -> PackedVector3Array:
	var ring := section(z, (HOLD_HALF + 0.4) * shrink, HOLD_FLOOR - 0.15, HOLD_TOP + 0.4 * shrink, 5.0, 8.0)
	return ring


func _build_wings() -> void:
	for side: float in [-1.0, 1.0]:
		var root_y := WING_Y.x
		var tip_y := WING_Y.y
		var top := PackedVector3Array([
			Vector3(side * WING_ROOT.x, root_y + WING_THICK.x * 0.5, WING_ROOT.y),
			Vector3(side * WING_TIP.x, tip_y + WING_THICK.y * 0.5, WING_TIP.y),
			Vector3(side * WING_TIP.x, tip_y + WING_THICK.y * 0.3, WING_TIP.z),
			Vector3(side * WING_ROOT.x, root_y + WING_THICK.x * 0.3, WING_ROOT.z),
		])
		var bottom := PackedVector3Array([
			Vector3(side * WING_ROOT.x, root_y - WING_THICK.x * 0.5, WING_ROOT.y + 1.0),
			Vector3(side * WING_TIP.x, tip_y - WING_THICK.y * 0.5, WING_TIP.y + 0.5),
			Vector3(side * WING_TIP.x, tip_y - WING_THICK.y * 0.3, WING_TIP.z),
			Vector3(side * WING_ROOT.x, root_y - WING_THICK.x * 0.3, WING_ROOT.z),
		])
		_slab(&"hull", top, bottom)
		# Raccord avec le fuselage (pan incliné du dos vers l'aile).
		var shoulder_top := Vector3(side * 5.6, 9.6, -9.0)
		_tri(&"hull", shoulder_top, top[0], Vector3(side * 6.0, 9.4, 14.0), Vector3(0, 6, 0))
		_tri(&"hull", top[0], top[3], Vector3(side * 6.0, 9.4, 14.0), Vector3(0, 6, 0))
		# Chevrons blancs près du bord d'attaque, sur le dessus.
		for k in 2:
			var t0 := 0.55 + k * 0.07
			var a := top[0].lerp(top[1], t0)
			var b := top[0].lerp(top[1], t0 + 0.035)
			var c := b + Vector3(-side * 1.2, -0.05, 3.0)
			var d := a + Vector3(-side * 1.2, -0.05, 3.0)
			_quad(&"stripe", a + Vector3.UP * 0.03, b + Vector3.UP * 0.03, c + Vector3.UP * 0.03, d + Vector3.UP * 0.03, Vector3(side * 14, 0, 0))


func _build_fins() -> void:
	for side: float in [-1.0, 1.0]:
		var cant := deg_to_rad(FIN_CANT) * side
		var foot := Vector3(side * (WING_TIP.x + 0.35), WING_Y.y, 0.0)
		var outline: Array[Vector3] = [
			Vector3(0, FIN_Y.x, FIN_BOTTOM.x), Vector3(0, FIN_Y.y, FIN_TOP.x),
			Vector3(0, FIN_Y.y, FIN_TOP.y), Vector3(0, FIN_Y.x, FIN_BOTTOM.y),
		]
		var outer := PackedVector3Array()
		var inner := PackedVector3Array()
		for p in outline:
			# Inclinaison autour du pied de la dérive (plan de l'aile).
			var height := p.y - foot.y
			var x := foot.x + side * height * sin(absf(cant))
			outer.append(Vector3(x + side * FIN_THICK * 0.5, foot.y + height * cos(cant), p.z))
			inner.append(Vector3(x - side * FIN_THICK * 0.5, foot.y + height * cos(cant), p.z))
		_slab(&"dark", outer, inner)
		# Chevrons blancs sur la face extérieure, en bas.
		for k in 2:
			var y0 := FIN_Y.x + 0.8 + k * 1.0
			var a := Vector3(outer[0].x + side * 0.02, y0, FIN_BOTTOM.x + 1.0 + y0 * 0.3)
			var b := Vector3(outer[0].x + side * 0.02, y0 + 0.4, FIN_BOTTOM.x + 1.0 + y0 * 0.3)
			var c := Vector3(outer[0].x + side * 0.02, y0 + 0.4 + 2.2, FIN_BOTTOM.y - 2.0)
			var d := Vector3(outer[0].x + side * 0.02, y0 + 2.2, FIN_BOTTOM.y - 2.0)
			_quad(&"stripe", a, b, c, d, Vector3(side * 10, y0, 6))


func _build_pods() -> void:
	for pod: Array in PODS:
		for side: float in [-1.0, 1.0]:
			var x: float = pod[0] * side
			var y: float = pod[1]
			var front: float = pod[2]
			var back: float = pod[3]
			var hw: float = pod[4]
			var hh: float = pod[5]
			var rings: Array[PackedVector3Array] = []
			for row: Array in [[front, 0.86], [front + 0.6, 1.0], [back - 1.2, 1.0], [back, 0.88]]:
				var ring := stadium(Vector3(x, y, row[0]), hw * row[1], hh * row[1])
				rings.append(ring)
			_loft(rings)
			# Entrée (devant) et sortie (derrière) : fond sombre et deux
			# soufflantes ou tuyères.
			for end: Array in [[front - 0.02, -1.0], [back + 0.02, 1.0]]:
				var z: float = end[0]
				var face := stadium(Vector3(x, y, z), hw * 0.74, hh * 0.7)
				var center := Vector3(x, y, z - end[1] * 0.5)
				for i in face.size():
					_tri(&"intake", Vector3(x, y, z), face[i], face[(i + 1) % face.size()], center)
				for k: float in [-1.0, 1.0]:
					var disc := Vector3(x + k * (hw - hh) * 0.95, y, z)
					_cylinder(&"dark", disc, disc - Vector3(0, 0, end[1] * 0.25), hh * 0.5, 12)
					_cylinder(&"intake", disc + Vector3(0, 0, end[1] * 0.02), disc - Vector3(0, 0, end[1] * 0.05), hh * 0.3, 12)
			# Mât vers le fuselage ou l'aile.
			var pylon_top := y - hh * 0.6 if y > 8.0 else y + hh * 0.6
			var pylon_to := 8.6 if y > 8.0 else WING_Y.y + 0.4 + (WING_Y.x - WING_Y.y) * (WING_TIP.x - absf(x)) / (WING_TIP.x - WING_ROOT.x)
			_box(&"hull", Vector3(x - side * (0.0 if y < 8.0 else 1.4), (pylon_top + pylon_to) * 0.5, (front + back) * 0.5), Vector3(1.6 if y < 8.0 else 3.0, absf(pylon_to - pylon_top) + 0.4, (back - front) * 0.7))


func _build_details() -> void:
	# Poste de pilotage : vitres frontales et latérales sur la bosse avant.
	var hump := section(-17.2, 2.4, 9.0, 10.3, 2.4, 2.0)
	var hump_back := section(-12.0, 2.6, 9.4, 10.6, 2.4, 2.0)
	_loft([section(-19.2, 1.6, 8.6, 9.6, 2.2, 2.0), hump, hump_back, section(-6.0, 1.4, 9.6, 10.2, 2.4, 2.0)])
	for k: float in [-1.0, 0.0, 1.0]:
		var x0: float = k * 1.05
		_quad(&"glass", Vector3(x0 - 0.45, 9.55, -18.75), Vector3(x0 + 0.45, 9.55, -18.75), Vector3(x0 + 0.42, 10.05, -17.75), Vector3(x0 - 0.42, 10.05, -17.75), Vector3(x0, 8.0, -16.0))
	for side: float in [-1.0, 1.0]:
		_quad(&"glass", Vector3(side * 2.25, 9.4, -17.4), Vector3(side * 2.3, 9.4, -15.6), Vector3(side * 2.25, 9.95, -15.8), Vector3(side * 2.2, 9.95, -17.2), Vector3(0, 9.5, -16.5))
	# Arête dorsale jusqu'à la queue, prises d'air du dos.
	_box(&"dark", Vector3(0.0, 10.05, 6.0), Vector3(2.2, 0.5, 24.0))
	_box(&"hull", Vector3(0.0, 10.35, 16.0), Vector3(2.6, 0.9, 5.0))
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 4.2, 9.95, -11.5)
		_quad(&"intake", at + Vector3(-1.1, 0.0, 0.0), at + Vector3(1.1, 0.0, 0.0), at + Vector3(0.9, 0.55, 2.4), at + Vector3(-0.9, 0.55, 2.4), at + Vector3(0, -1, 1))
		_box(&"hull", at + Vector3(0, 0.3, 2.5), Vector3(2.4, 0.6, 0.3))
		# Caissons sombres sous l'aile, entre fuselage et nacelle basse.
		_box(&"intake", Vector3(side * 12.0, 4.4, -2.5), Vector3(4.6, 1.6, 0.4))
		_box(&"dark", Vector3(side * 12.0, 4.4, 0.6), Vector3(4.8, 1.8, 6.0))
		# Panneaux inclinés sous le menton (V du ventre).
		var a := Vector3(side * 1.2, 3.0, -19.5)
		var b := Vector3(side * 6.4, 3.4, -15.0)
		_quad(&"dark", a, b, b + Vector3(0, -0.4, 8.0), a + Vector3(0, -0.4, 6.0), Vector3(0, 6, -14))
		# Chevrons blancs sur le ventre avant.
		_quad(&"stripe", Vector3(side * 4.0, 2.45, -13.0), Vector3(side * 4.4, 2.45, -13.0), Vector3(side * 5.4, 2.5, -10.6), Vector3(side * 5.0, 2.5, -10.6), Vector3(0, 6, -12))


## Soute : plancher, parois et plafond (visibles portes ouvertes),
## rampes de lumière.
func _build_hold() -> void:
	var inside := Vector3(0.0, 20.0, 0.0)
	var a := Vector3(-HOLD_HALF, HOLD_FLOOR, HOLD_FRONT)
	var b := Vector3(HOLD_HALF, HOLD_FLOOR, HOLD_FRONT)
	var c := Vector3(HOLD_HALF, HOLD_FLOOR, HOLD_BACK)
	var d := Vector3(-HOLD_HALF, HOLD_FLOOR, HOLD_BACK)
	_quad(&"hold", a, b, c, d, Vector3(0, -5, 0))
	var up := Vector3(0, HOLD_TOP - HOLD_FLOOR, 0)
	_quad(&"hold", a + up, b + up, c + up, d + up, inside)
	for side: float in [-1.0, 1.0]:
		var x := side * HOLD_HALF
		_quad(&"hold", Vector3(x, HOLD_FLOOR, HOLD_FRONT), Vector3(x, HOLD_FLOOR, HOLD_BACK), Vector3(x, HOLD_TOP, HOLD_BACK), Vector3(x, HOLD_TOP, HOLD_FRONT), Vector3(-side * 20, 5, 0))
		# Rampe de lumière le long du plafond.
		_box(&"strip", Vector3(side * (HOLD_HALF - 0.6), HOLD_TOP - 0.05, 0.0), Vector3(0.18, 0.08, HOLD_BACK - HOLD_FRONT - 2.0))
	for k in 8:
		var z := HOLD_FRONT + 2.5 + k * 5.0
		_box(&"dark", Vector3(0.0, HOLD_TOP - 0.2, z), Vector3(HOLD_HALF * 2.0, 0.35, 0.35))


func _build_gear() -> void:
	# Atterrisseur avant.
	_cylinder(&"chrome", Vector3(0, WHEEL, NOSE_GEAR_Z), Vector3(0, 3.1, NOSE_GEAR_Z - 0.4), 0.2)
	for k: float in [-1.0, 1.0]:
		_cylinder(&"tire", Vector3(k * 0.25, WHEEL, NOSE_GEAR_Z), Vector3(k * 0.75, WHEEL, NOSE_GEAR_Z), WHEEL * 0.85, 14)
	# Trains principaux : jambes, poutre de bogie, roues jumelées.
	for side: float in [-1.0, 1.0]:
		var x := side * MAIN_GEAR_X
		var mid := (MAIN_GEAR_Z[0] + MAIN_GEAR_Z[MAIN_GEAR_Z.size() - 1]) * 0.5
		_cylinder(&"chrome", Vector3(x, WHEEL + 0.3, mid), Vector3(x, 3.1, mid), 0.32)
		_cylinder(&"chrome", Vector3(x, WHEEL + 0.4, mid + 1.0), Vector3(x - side * 1.2, 3.0, mid - 1.4), 0.14)
		_box(&"dark", Vector3(x, WHEEL + 0.1, mid), Vector3(0.4, 0.3, MAIN_GEAR_Z[MAIN_GEAR_Z.size() - 1] - MAIN_GEAR_Z[0] + 0.6))
		for z in MAIN_GEAR_Z:
			for k: float in [-1.0, 1.0]:
				var hub := x + k * 0.62
				_cylinder(&"tire", Vector3(hub - 0.3, WHEEL, z), Vector3(hub + 0.3, WHEEL, z), WHEEL, 14)
				_cylinder(&"chrome", Vector3(hub - 0.31 * k, WHEEL, z), Vector3(hub + 0.32 * k, WHEEL, z), WHEEL * 0.45, 10)


## Carénages des trains principaux, sous l'emplanture des ailes : ils
## abritent le train rentré ; trappe sombre dessous.
func _build_gear_bays() -> void:
	var mid := (MAIN_GEAR_Z[0] + MAIN_GEAR_Z[MAIN_GEAR_Z.size() - 1]) * 0.5
	for side: float in [-1.0, 1.0]:
		var x := side * MAIN_GEAR_X
		_box(&"hull", Vector3(x, 4.05, mid), Vector3(2.9, 2.3, 7.6))
		_box(&"dark", Vector3(x, 2.88, mid), Vector3(2.5, 0.06, 7.0))


## Train : remonte de `GEAR_TRAVEL` en rentrant, caché une fois rentré.
func _pose_gear() -> void:
	if _gear == null:
		return
	_gear.position.y = (1.0 - _ease(gear_down)) * GEAR_TRAVEL
	_gear.visible = gear_down > 0.0


func _build_lights() -> void:
	for side: float in [-1.0, 1.0]:
		var tip := Vector3(side * (WING_TIP.x + 0.35 + (FIN_Y.y - WING_Y.y) * sin(deg_to_rad(FIN_CANT))), FIN_Y.y + 0.1, FIN_TOP.x + 0.4)
		_box(&"red", tip, Vector3(0.3, 0.25, 0.5))
		_box(&"red", Vector3(side * (WING_TIP.x + 0.4), FIN_Y.x - 0.1, FIN_BOTTOM.y - 0.6), Vector3(0.3, 0.25, 0.4))
	_box(&"white", Vector3(0.0, 2.75, -19.2), Vector3(0.5, 0.2, 0.3))


# --- Nez-soute et rampes ---------------------------------------------------

func _build_visor() -> void:
	_visor = Node3D.new()
	_visor.name = "Visor"
	_visor.position = VISOR_HINGE
	add_child(_visor)
	var rings := _rings(NOSE, -VISOR_HINGE)
	_loft(rings, func(_s: int, _i: int) -> StringName: return &"hull")
	# Encoche arrondie sous la pointe (vue de face) et chevrons du menton.
	for side: float in [-1.0, 1.0]:
		_quad(&"stripe", Vector3(side * 2.4, 3.55, -24.0) - VISOR_HINGE, Vector3(side * 2.8, 3.5, -24.0) - VISOR_HINGE, Vector3(side * 3.9, 3.3, -21.4) - VISOR_HINGE, Vector3(side * 3.5, 3.33, -21.4) - VISOR_HINGE, Vector3(0, 6, -22) - VISOR_HINGE)
	_box(&"intake", Vector3(0, 4.0, -26.4) - VISOR_HINGE, Vector3(1.1, 0.25, 0.6))
	_commit("Shell", _visor)


func _build_ramps() -> void:
	_nose_ramp = _ramp("NoseRamp", Vector3(0.0, HOLD_FLOOR, HOLD_FRONT), NOSE_RAMP, -1.0)
	_rear_ramp = _ramp("RearRamp", Vector3(0.0, HOLD_FLOOR, HOLD_BACK), REAR_RAMP, 1.0)


## Rampe articulée en `hinge`, qui se déploie vers `direction` (-1 : vers
## l'avant, 1 : vers l'arrière) : plaque, rainures antidérapantes, bords
## jaunes ; repliée, elle se dresse et ferme la soute.
func _ramp(node_name: String, hinge: Vector3, size: Vector2, direction: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = hinge
	add_child(pivot)
	var half := size.y * 0.5
	_box(&"hold", Vector3(0, -0.12, direction * size.x * 0.5), Vector3(size.y, 0.24, size.x))
	for k in int(size.x / 0.6):
		_box(&"dark", Vector3(0, 0.01, direction * (0.4 + k * 0.6)), Vector3(size.y - 0.6, 0.04, 0.12))
	for side: float in [-1.0, 1.0]:
		_box(&"stripe", Vector3(side * (half - 0.15), 0.02, direction * size.x * 0.5), Vector3(0.3, 0.06, size.x))
	# Face extérieure (dessous), de la couleur de la coque.
	_box(&"hull", Vector3(0, -0.3, direction * size.x * 0.5), Vector3(size.y + 0.2, 0.12, size.x))
	_commit("Plate", pivot)
	return pivot


func _pose_cargo() -> void:
	if _visor == null:
		return
	# Le nez se relève d'abord, puis la rampe descend.
	var visor_t := clampf(cargo_open / 0.6, 0.0, 1.0)
	var ramp_t := clampf((cargo_open - 0.45) / 0.55, 0.0, 1.0)
	_visor.rotation.x = deg_to_rad(VISOR_OPEN) * _ease(visor_t)
	_nose_ramp.rotation.x = lerpf(PI * 0.5, -asin(HOLD_FLOOR / NOSE_RAMP.x), _ease(ramp_t))
	_nose_ramp.visible = ramp_t > 0.0


func _pose_rear() -> void:
	if _rear_ramp == null:
		return
	_rear_ramp.rotation.x = lerpf(-PI * 0.5, asin(HOLD_FLOOR / REAR_RAMP.x), _ease(rear_open))


static func _ease(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


## Épave : tout noirci, feux et éclairage de soute éteints.
func set_wrecked() -> void:
	for key: StringName in _materials:
		var material := _materials[key] as StandardMaterial3D
		material.albedo_color = material.albedo_color.darkened(0.6).lerp(Color(0.08, 0.07, 0.06), 0.3)
		material.emission_enabled = false
	var lamp := get_node_or_null(^"HoldLight") as OmniLight3D
	if lamp:
		lamp.visible = false

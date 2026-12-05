@tool
class_name DapModel
extends TiltrotorModel
## Hélicoptère canonnière MH-60L DAP (« Direct Action Penetrator », forces
## spéciales), construit en code à l'échelle réelle (1 unité = 1 m) :
##
## - fuselage du Black Hawk : nez arrondi, pare-brise et portes vitrées du
##   poste, fenêtres des tireurs, portes coulissantes de la soute, poutre de
##   queue effilée, dérive inclinée portant le rotor de queue (à droite,
##   incliné de 20°), stabilisateur horizontal mobile ;
## - dos : carénage de la boîte de transmission, deux turbines avec
##   séparateurs de particules à l'entrée et sorties d'échappement à
##   suppression infrarouge (HIRSS) tournées vers l'extérieur ;
## - rotor principal quadripale de 16,36 m (pales à bout en flèche,
##   affaissées à l'arrêt, relevées en vol), moyeu à amortisseur bifilaire ;
## - ailettes d'emport (ESSS) : panier de 19 roquettes à l'intérieur, canon
##   M230 de 30 mm à l'extérieur, de chaque côté ; miniguns M134 aux
##   fenêtres des tireurs (celui de droite est le canon latéral du jeu) ;
## - perche de ravitaillement en vol, tourelle infrarouge, coupe-câbles ;
## - train classique : deux roues principales à amortisseurs, roulette de
##   queue ;
## - soute de 3,84 × 2,21 × 1,37 m : on y entre par la porte droite
##   (marchepied, `ramp_hinge`), on s'y tient accroupi.
##
## Repère : l'avant vers -Z, posé au sol, l'origine sous l'axe du rotor.
## En vol (`update_flight`) : piqué pour accélérer, cabré au freinage,
## inclinaison en virage et vers la gauche en stationnaire, léger cabré
## juste avant le contact (roulette de queue d'abord), stabilisateur braqué
## à basse vitesse, amortisseurs qui se détendent au décollage.

const RING := OspreyModel.RING
## Sections du fuselage : z, demi-largeur, bas, haut, rondeur du haut et du
## bas (voir `OspreyModel.section`).
const FUSELAGE: Array[Array] = [
	[-5.3, 0.08, 1.0, 1.15, 2.0, 2.0],
	[-5.1, 0.45, 0.72, 1.42, 2.2, 2.6],
	[-4.7, 0.78, 0.56, 1.62, 2.4, 3.0],
	[-4.2, 0.98, 0.5, 1.82, 2.4, 3.4],
	[-3.5, 1.08, 0.48, 2.12, 2.6, 3.8],
	[-2.6, 1.12, 0.46, 2.18, 2.8, 4.0],
	[-1.9, 1.16, 0.45, 2.2, 3.0, 4.4],
	[-1.25, 1.16, 0.45, 2.2, 3.0, 4.4],
	[0.5, 1.16, 0.45, 2.2, 3.0, 4.4],
	[1.94, 1.16, 0.45, 2.2, 3.0, 4.4],
	[2.8, 0.95, 0.75, 2.15, 2.8, 3.4],
	[4.6, 0.62, 1.15, 2.05, 2.5, 2.8],
	[6.6, 0.42, 1.38, 1.95, 2.3, 2.4],
	[8.2, 0.3, 1.5, 1.95, 2.2, 2.2],
]
## Facettes vitrées : section -> segments de l'anneau.
const DAP_GLASS := {
	3: [0, 1, 2, 3, 16, 17, 18, 19],
	4: [3, 4, 15, 16],
	5: [3, 4, 15, 16],
}
## Ouverture de la porte droite de la soute (section, segments).
const DOOR_SECTION := 7
const DOOR_OPENING: Array[int] = [4, 5, 6, 7, 12, 13, 14, 15]
const HULL_HALF := 1.16
## Soute (cotes réelles) et porte droite : plancher, de la cloison du poste
## au fond, demi-largeur, hauteur ; porte de `DOOR_Z.x` à `DOOR_Z.y`,
## marchepied de `STEP_REACH` m jusqu'au sol.
const DAP_FLOOR := 0.62
const DAP_CABIN_FRONT := -1.9
const DAP_CABIN_BACK := 1.94
const DAP_CABIN_HALF_WIDTH := 1.1
const DAP_CABIN_HEIGHT := 1.37
const DOOR_Z := Vector2(-1.25, 0.5)
const STEP_REACH := 1.3
## Potence de corde rapide : pivot sur le toit au-dessus de la porte droite,
## longueur du bras.
const FRIES_PIVOT := Vector3(1.0, 2.24, -0.375)
const FRIES_REACH := 1.05
## Toit pour les collisions, dans le dos (la navigation veut 2,35 m au-dessus
## du plancher pour ses agents) ; haut des collisions.
const ROOF_BOTTOM := 2.97
const ROOF_TOP := 3.1
## Rotor principal : moyeu, rayon, inclinaison du mât vers l'avant, pales
## (rayon, corde, calage en degrés), affaissement à l'arrêt et conicité en
## vol (rad).
const HUB := Vector3(0, 3.42, 0)
const MAIN_RADIUS := 8.18
const MAST_TILT := 0.0524
const MAIN_BLADE: Array[Array] = [
	[0.75, 0.3, 12.0],
	[1.2, 0.53, 10.0],
	[4.0, 0.53, 4.0],
	[7.6, 0.53, -4.0],
]
const SWEPT_TIP := 0.45
const DROOP := -0.032
const CONING := 0.05
## Rotor de queue : moyeu (à droite de la dérive), rayon, inclinaison vers
## le haut, rapport de vitesse au rotor principal.
const TAIL_HUB := Vector3(0.38, 3.5, 9.95)
const TAIL_RADIUS := 1.675
const TAIL_CANT := 0.349
const TAIL_RATIO := 4.6
## Stabilisateur : pivot, demi-envergure, corde, braquage (bord de fuite en
## bas) en stationnaire.
const STABILATOR := Vector3(0, 1.85, 9.3)
const STAB_HALF := 2.19
const STAB_CHORD := 1.25
const STAB_HOVER := 40.0
## Train : roues principales (centre), rayon ; roulette de queue ; course
## des amortisseurs.
const MAIN_WHEEL := Vector3(1.35, 0.33, -2.0)
const TAIL_WHEEL := Vector3(0, 0.2, 6.83)
const GEAR_STROKE := 0.25
## Ailettes d'emport : emplanture, bout, corde ; pylônes (x) du panier de
## roquettes et du canon de 30 mm.
const ESSS_ROOT := Vector3(1.12, 2.05, 1.0)
const ESSS_TIP := Vector3(3.35, 1.9, 1.05)
const ESSS_CHORD := 0.75
const ROCKET_X := 2.05
const CANNON_X := 2.95
## Allure : tangage maximal, cabré avant le contact (degrés), inclinaison
## en stationnaire (vers la gauche), lissage (1/s), centre de rotation.
const PITCH_LIMIT := 15.0
const FLARE_TOUCHDOWN := 3.0
const HOVER_ROLL := 2.0
const BANK_LIMIT := 30.0
const ATTITUDE_RATE := 2.2
const ATTITUDE_CENTER := Vector3(0, 1.6, 0)
## Disque du rotor : part de l'écart d'assiette dont il devance le fuselage,
## recul par m/s de vitesse (rad), inclinaison maximale (rad), lissage (1/s).
const DISC_LEAD := 0.6
const DISC_BLOWBACK := 0.0012
const DISC_LIMIT := 0.12
const DISC_RATE := 6.0

## Livrées : noir des « Night Stalkers » (gris), vert armée, hiver, ennemie
## (sable).
const DAP_COLORS := {
	Livery.OLIVE: Color(0.25, 0.28, 0.22),
	Livery.GREY: Color(0.12, 0.13, 0.13),
	Livery.WINTER: Color(0.75, 0.76, 0.78),
	Livery.ENEMY: Color(0.5, 0.43, 0.31),
}

var _main_blades: Array[Node3D] = []
var _stabilator: Node3D
var _struts: Array[Node3D] = []
var _doors: Array[Node3D] = []
var _fries: Node3D
var _doors_closed: float = 0.0
var _door_tween: Tween
var _pitch: float = 0.0
var _roll: float = 0.0
var _incidence: float = STAB_HOVER
## Inclinaison du disque du rotor par rapport au mât (tangage, roulis, rad).
var _disc := Vector2.ZERO
var _main_blur: MeshInstance3D


func _init() -> void:
	game_scale = 1.0
	livery = Livery.GREY
	tail_number = "26"
	blade_count = 4
	floor_height = DAP_FLOOR
	cabin_front = DAP_CABIN_FRONT
	cabin_back = DAP_CABIN_BACK
	cabin_half_width = DAP_CABIN_HALF_WIDTH
	cabin_ceiling = DAP_FLOOR + DAP_CABIN_HEIGHT
	ramp_half_width = (DOOR_Z.y - DOOR_Z.x) * 0.5
	ramp_open_angle = atan2(DAP_FLOOR, STEP_REACH)
	# Relevé, le marchepied se dresse dans l'embrasure : la porte fermée.
	ramp_closed_angle = -PI * 0.5
	ramp_closed_length = DAP_CABIN_HEIGHT / ramp_length()
	aim_point = Vector3(0, 1.4, -0.5)
	sling_hooks = [Vector3(0, 0.36, -0.4), Vector3(0, 0.36, 0.2)]
	fuel_tank = Vector3(1.0, 0.8, 2.6)
	# Roues principales et roulette de queue : se pose sur un dévers de 8°
	# au plus (le vrai admet bien plus, mais rotor et queue doivent passer).
	wheel_points = [MAIN_WHEEL * Vector3(-1, 0, 1), MAIN_WHEEL * Vector3(1, 0, 1), TAIL_WHEEL * Vector3(1, 0, 1)]
	slope_limit = 8.0
	footprint = [Vector3(0, 0, -4.6), Vector3(0, 0, 6.8), Vector3(-1.35, 0, -2.0), Vector3(1.35, 0, -2.0), Vector3(-3.0, 0, 1.2), Vector3(3.0, 0, 1.2)]
	door_gun_at = Vector3(1.24, 1.45, -1.58)
	gun_muzzle = Vector3(0, 0, -0.95)
	carries_vehicle = false
	crouch_aboard = true
	ramp_word = "la porte"
	realistic_flight = true
	# Canonnière : deux passes d'appui feu (roquettes et canons de 30 mm).
	fire_passes = 2
	# Abattu : rotor de queue touché, il part en vrille ; autorotation (le
	# rotor garde son régime), arrondi juste avant l'impact.
	crash_spin = 4.0
	crash_roll = 6.0
	crash_rotor = 0.85
	crash_time = 4.0
	# L'épave reste couchée sur le flanc, train brisé.
	crash_rest_roll = 24.0
	spin_up_time = 7.0
	spin_down_time = 10.0
	ramp_time = 1.0
	hover_time = 8.0
	liftoff_height = 3.0
	liftoff_time = 3.0
	liftoff_hold = 1.5
	departure_accel = 2.2
	departure_climb = 0.45
	departure_time = 16.0
	arrival_distance = 320.0
	arrival_height = 40.0
	arrival_speed = 40.0
	final_time = 6.0
	downwash_radius = 9.0
	rotor_sound = &"helicopter"
	slap_sound = &"helicopter_slap"


func _livery_color() -> Color:
	return DAP_COLORS[livery]


func ramp_length() -> float:
	return Vector2(DAP_FLOOR, STEP_REACH).length()


## Porte droite : le marchepied s'étend vers l'extérieur (+X).
func ramp_hinge() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(HULL_HALF, DAP_FLOOR, (DOOR_Z.x + DOOR_Z.y) * 0.5))


## Pilote et copilote, chefs de bord aux miniguns (à genoux).
func crew_points() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for side: float in [-1.0, 1.0]:
		out.append({"at": Transform3D(Basis.IDENTITY, Vector3(side * 0.55, DAP_FLOOR, -2.95)), "posture": SoldierModel.Posture.CROUCHED, "armed": false, "gun": -1})
	for index in 2:
		var side := 1.0 if index == 0 else -1.0
		out.append({"at": Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3(side * 0.6, DAP_FLOOR, door_gun_at.z + 0.15)), "posture": SoldierModel.Posture.CROUCHED, "armed": false, "gun": index})
	return out


## Huit places, à 0,65 m au moins l'une de l'autre (deux opérateurs ne se
## chevauchent pas) : la banquette du fond (trois, face à l'avant) et cinq au
## plancher, face à la porte droite (l'équipe d'assaut, jambes vers la
## sortie), le passage vers la porte restant libre ; les sièges des tireurs
## sont aux miniguns (`gun_mounts`).
func seat_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for x: float in [-0.7, 0.0, 0.7]:
		out.append(Transform3D(Basis.IDENTITY, Vector3(x, DAP_FLOOR, DAP_CABIN_BACK - 0.6)))
	for at: Vector2 in [Vector2(-0.7, 0.62), Vector2(0.0, 0.62), Vector2(-0.7, -0.08), Vector2(0.0, -0.08), Vector2(-0.7, -0.78)]:
		out.append(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(at.x, DAP_FLOOR, at.y)))
	return out


func collision_boxes() -> Dictionary:
	var hull: Array[AABB] = []
	var front := DAP_CABIN_FRONT
	var back := DAP_CABIN_BACK
	# Nez et poste.
	hull.append(AABB(Vector3(-HULL_HALF, 0.0, -5.3), Vector3(HULL_HALF * 2.0, 2.2, front + 5.3)))
	# Paroi gauche entière ; à droite, de part et d'autre de la porte.
	hull.append(AABB(Vector3(-HULL_HALF - 0.02, DAP_FLOOR, front), Vector3(HULL_HALF - DAP_CABIN_HALF_WIDTH + 0.02, ROOF_TOP - DAP_FLOOR, back - front)))
	for span: Vector2 in [Vector2(front, DOOR_Z.x), Vector2(DOOR_Z.y, back)]:
		hull.append(AABB(Vector3(DAP_CABIN_HALF_WIDTH, DAP_FLOOR, span.x), Vector3(HULL_HALF - DAP_CABIN_HALF_WIDTH + 0.02, ROOF_TOP - DAP_FLOOR, span.y - span.x)))
	hull.append(AABB(Vector3(-HULL_HALF, ROOF_BOTTOM, front), Vector3(HULL_HALF * 2.0, ROOF_TOP - ROOF_BOTTOM, back - front)))
	# Poutre de queue, dérive, stabilisateur.
	hull.append(AABB(Vector3(-0.95, 0.8, back), Vector3(1.9, 1.4, 8.2 - back)))
	hull.append(AABB(Vector3(-0.3, 1.3, 7.9), Vector3(0.75, 2.7, 2.6)))
	hull.append(AABB(Vector3(-STAB_HALF, 1.55, 8.8), Vector3(STAB_HALF * 2.0, 0.5, 1.6)))
	for side: float in [-1.0, 1.0]:
		# Ailette (au-dessus des têtes), panier et canon dessous.
		var inner := HULL_HALF if side > 0.0 else -3.4
		hull.append(AABB(Vector3(inner, 1.85, 0.9), Vector3(3.4 - HULL_HALF, 0.3, 0.9)))
		var pods := 1.75 if side > 0.0 else -3.2
		hull.append(AABB(Vector3(pods, 1.15, 0.55), Vector3(1.45, 0.7, 1.7)))
		# Roues principales.
		var wheel := 1.05 if side > 0.0 else -1.6
		hull.append(AABB(Vector3(wheel, 0.0, -2.4), Vector3(0.55, 0.75, 0.8)))
	var floor_boxes: Array[AABB] = [AABB(Vector3(-HULL_HALF, 0.0, front), Vector3(HULL_HALF * 2.0, DAP_FLOOR, back - front))]
	return {"hull": hull, "floor": floor_boxes}


func _make_materials() -> void:
	super._make_materials()
	_materials[&"metal"] = _plain(Color(0.36, 0.37, 0.38), 0.45, 0.7)
	_materials[&"blade"] = _plain(Color(0.1, 0.1, 0.1), 0.7, 0.2)
	_materials[&"soot"] = _plain(Color(0.07, 0.065, 0.06), 0.95, 0.1)
	_materials[&"seat"] = _plain(Color(0.3, 0.32, 0.26), 0.95, 0.0)
	_materials[&"walk"] = _plain(Color(0.16, 0.17, 0.17), 0.98, 0.0)
	_materials[&"olive"] = _plain(Color(0.32, 0.34, 0.26), 0.8, 0.2)


func _build() -> void:
	_build_fuselage()
	_build_upper_deck()
	_build_tail_boom()
	_build_esss()
	_build_details()
	_build_ceiling()
	_body = _commit("Body")
	_build_interior()
	_commit("Interior")
	_build_ramp()
	_build_cabin_door()
	_build_door_gun()
	_build_gear()
	_build_stabilator()
	_build_main_rotor()
	_build_tail_rotor()
	_build_lights()
	_build_numbers()


# --- Coque -------------------------------------------------------------------

func _build_fuselage() -> void:
	var rings: Array[PackedVector3Array] = []
	for s in FUSELAGE:
		rings.append(OspreyModel.section(s[0], s[1], s[2], s[3], s[4], s[5]))
	_loft(rings, func(sec: int, segment: int) -> StringName:
		if sec == DOOR_SECTION and DOOR_OPENING.has(segment):
			return &""
		if DAP_GLASS.has(sec) and (DAP_GLASS[sec] as Array).has(segment):
			return &"glass"
		return &"hull")
	# Montants des vitrages.
	for sec: int in DAP_GLASS:
		for segment: int in DAP_GLASS[sec]:
			var a := rings[sec]
			var b := rings[sec + 1]
			var j := (segment + 1) % RING
			for edge: Array in [[a[segment], b[segment]], [a[j], b[j]], [a[segment], a[j]], [b[segment], b[j]]]:
				var out := Vector3(1.012, 1.0, 1.0)
				var lift := Vector3(0, 0.01, 0)
				_cylinder(&"hull", (edge[0] as Vector3) * out + lift, (edge[1] as Vector3) * out + lift, 0.03, 5)
	for side: float in [-1.0, 1.0]:
		var face := side * (HULL_HALF + 0.004)
		# Portes du poste (contour), fenêtre du tireur.
		for z: float in [-3.55, -2.0]:
			_box(&"dark", Vector3(face, 1.35, z), Vector3(0.02, 1.5, 0.04))
		_box(&"dark", Vector3(face, 0.62, -2.78), Vector3(0.02, 0.04, 1.55))
		_box(&"glass", Vector3(face, 1.5, -1.58), Vector3(0.02, 0.5, 0.52))
		# Rails des portes coulissantes de la soute, au-dessus et au-dessous.
		_box(&"dark", Vector3(face + side * 0.02, 2.02, 0.3), Vector3(0.05, 0.05, 2.6))
		_box(&"dark", Vector3(face + side * 0.02, 0.5, 0.3), Vector3(0.05, 0.05, 2.6))


## Dos : carénage de la transmission, turbines et leurs entrées d'air,
## sorties d'échappement HIRSS, groupe auxiliaire.
func _build_upper_deck() -> void:
	var fairing: Array[PackedVector3Array] = []
	for s: Array in [[-2.1, 0.35, 2.15, 2.28], [-1.4, 0.62, 2.15, 2.88], [1.0, 0.64, 2.15, 2.92], [2.3, 0.5, 2.12, 2.6], [3.8, 0.28, 2.05, 2.2]]:
		fairing.append(OspreyModel.section(s[0], s[1], s[2], s[3], 2.6, 4.0))
	_loft(fairing)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.8
		var engine: Array[PackedVector3Array] = []
		for s: Vector2 in [Vector2(-1.25, 0.3), Vector2(-1.0, 0.37), Vector2(1.2, 0.37), Vector2(1.6, 0.3)]:
			engine.append(OspreyModel.section(s.x, s.y, 2.42 - s.y, 2.42 + s.y, 2.4, 2.4, x))
		_loft(engine)
		# Séparateur de particules à l'entrée : bulbe, face d'entrée sombre.
		var inlet: Array[PackedVector3Array] = []
		for s: Vector2 in [Vector2(-1.75, 0.3), Vector2(-1.6, 0.43), Vector2(-1.3, 0.42), Vector2(-1.2, 0.34)]:
			inlet.append(OspreyModel.section(s.x, s.y, 2.42 - s.y, 2.42 + s.y, 2.2, 2.2, x))
		_loft(inlet, func(_s: int, _i: int) -> StringName: return &"panel")
		_cylinder(&"dark", Vector3(x, 2.42, -1.77), Vector3(x, 2.42, -1.74), 0.26, 12)
		# HIRSS : conduit tourné vers l'extérieur et l'arrière, bouche noire.
		var from := Vector3(side * 0.85, 2.42, 1.5)
		var to := Vector3(side * 1.3, 2.38, 2.55)
		_cylinder(&"panel", from, to, 0.27, 10)
		_cylinder(&"soot", to, to + (to - from).normalized() * 0.04, 0.24, 10)
		# Capots, grilles.
		for k in 3:
			_box(&"dark", Vector3(side * 1.18, 2.42, -0.6 + k * 0.5), Vector3(0.02, 0.22, 0.32))
	_box(&"soot", Vector3(-0.3, 2.62, 2.7), Vector3(0.16, 0.12, 0.3))
	# Mât.
	_cylinder(&"metal", Vector3(0, 2.85, 0), HUB + Vector3(0, -0.25, 0), 0.18, 10)


func _build_tail_boom() -> void:
	# Dérive inclinée vers l'arrière (rotor de queue en haut à droite).
	var fin: Array[PackedVector3Array] = []
	for k in 2:
		var y := 1.9 if k == 0 else 3.95
		var le := 7.95 if k == 0 else 9.45
		var chord := 1.7 if k == 0 else 1.0
		fin.append(OspreyModel.foil(Vector3(0, y, le), Vector3.BACK, Vector3.RIGHT, chord, 0.2))
	_loft(fin, func(_s: int, segment: int) -> StringName: return &"panel" if OspreyModel._is_trailing(segment) else &"hull")
	# Boîte de transmission de queue, arbre le long du dos de la poutre.
	_cylinder(&"hull", Vector3(0.0, 3.5, 9.95), TAIL_HUB, 0.2, 10)
	_cylinder(&"panel", Vector3(0, 2.0, 2.4), Vector3(0, 1.98, 8.0), 0.09, 8)
	# Antennes.
	for z: float in [3.6, 5.6]:
		_box(&"dark", Vector3(0, 2.15, z), Vector3(0.04, 0.3, 0.35))
	_box(&"dark", Vector3(0, 0.36, 0.8), Vector3(0.04, 0.22, 0.3))


## Ailettes d'emport (ESSS) : aile, hauban, pylônes, panier de 19 roquettes
## à l'intérieur, canon M230 de 30 mm et son chargeur à l'extérieur.
func _build_esss() -> void:
	for side: float in [-1.0, 1.0]:
		var rings: Array[PackedVector3Array] = []
		for at: Vector3 in [ESSS_ROOT, ESSS_TIP]:
			rings.append(OspreyModel.foil(Vector3(side * at.x, at.y, at.z), Vector3.BACK, Vector3.UP, ESSS_CHORD, 0.16))
		_loft(rings)
		_cylinder(&"metal", Vector3(side * 2.3, 1.95, 1.35), Vector3(side * 1.12, 0.95, 1.6), 0.04, 6)
		for x: float in [ROCKET_X, CANNON_X]:
			_box(&"panel", Vector3(side * x, 1.86, 1.38), Vector3(0.12, 0.16, 0.6))
		# Panier M261.
		var pod: Array[PackedVector3Array] = []
		for s: Vector2 in [Vector2(0.55, 0.19), Vector2(0.62, 0.21), Vector2(2.15, 0.21), Vector2(2.23, 0.17)]:
			pod.append(OspreyModel.section(s.x, s.y, 1.6 - s.y, 1.6 + s.y, 2.0, 2.0, side * ROCKET_X))
		_loft(pod, func(_s: int, _i: int) -> StringName: return &"olive")
		_cylinder(&"dark", Vector3(side * ROCKET_X, 1.6, 0.54), Vector3(side * ROCKET_X, 1.6, 0.56), 0.17, 12)
		for k in 6:
			var a := TAU * k / 6.0
			var tube := Vector3(side * ROCKET_X + cos(a) * 0.12, 1.6 + sin(a) * 0.12, 0.53)
			_cylinder(&"soot", tube, tube + Vector3(0, 0, 0.02), 0.03, 6)
		# M230 : boîte de culasse, tube, cache-flamme, chargeur.
		var gun := Vector3(side * CANNON_X, 1.62, 1.0)
		_box(&"dark", gun + Vector3(0, 0, 0.45), Vector3(0.22, 0.26, 0.9))
		_cylinder(&"dark", gun + Vector3(0, 0.02, 0.0), gun + Vector3(0, 0.02, -1.05), 0.045, 8)
		_cylinder(&"dark", gun + Vector3(0, 0.02, -1.05), gun + Vector3(0, 0.02, -1.25), 0.065, 8)
		_box(&"olive", gun + Vector3(0, -0.3, 0.75), Vector3(0.3, 0.3, 0.9))


func _build_details() -> void:
	# Perche de ravitaillement en vol, à droite, au-delà des pales.
	_cylinder(&"panel", Vector3(1.02, 1.22, -2.4), Vector3(1.04, 1.25, -3.6), 0.12, 10)
	_cylinder(&"metal", Vector3(1.04, 1.25, -3.6), Vector3(1.08, 1.55, -8.7), 0.06, 8)
	_cylinder(&"dark", Vector3(1.08, 1.55, -8.7), Vector3(1.083, 1.56, -8.9), 0.1, 8)
	# Tourelle infrarouge sous le menton.
	_cylinder(&"dark", Vector3(0, 0.68, -4.55), Vector3(0, 0.55, -4.55), 0.17, 12)
	_cylinder(&"glass", Vector3(-0.19, 0.42, -4.55), Vector3(0.19, 0.42, -4.55), 0.2, 12)
	# Coupe-câbles : sur le toit du poste et sous le nez ; déflecteur.
	_box(&"metal", Vector3(0, 2.33, -3.3), Vector3(0.05, 0.3, 0.08))
	_cylinder(&"metal", Vector3(0, 2.15, -3.45), Vector3(0, 2.46, -3.1), 0.025, 5)
	_box(&"metal", Vector3(0, 0.3, -4.35), Vector3(0.05, 0.3, 0.08))
	# Essuie-glaces, tubes de Pitot.
	for side: float in [-1.0, 1.0]:
		_box(&"dark", Vector3(side * 0.42, 1.88, -4.1), Vector3(0.03, 0.03, 0.45))
		_cylinder(&"metal", Vector3(side * 0.55, 2.15, -3.4), Vector3(side * 0.6, 2.2, -4.1), 0.025, 6)
		# Marchepieds et poignées sous les portes du poste.
		_box(&"dark", Vector3(side * 1.2, 0.5, -2.8), Vector3(0.12, 0.04, 0.4))


## Plafond, parois (porte droite ouverte), fond et cloison du poste de la
## soute : avec la coque, ils s'estompent avec elle quand on est à bord.
func _build_ceiling() -> void:
	var front := DAP_CABIN_FRONT
	var back := DAP_CABIN_BACK
	var half := DAP_CABIN_HALF_WIDTH
	var top := DAP_FLOOR + DAP_CABIN_HEIGHT
	var middle := (front + back) * 0.5
	_box(&"panel", Vector3(0, top + 0.02, middle), Vector3(half * 2.0, 0.04, back - front))
	for span: Vector2 in [Vector2(front, DOOR_Z.x), Vector2(DOOR_Z.y, back)]:
		for side: float in [-1.0, 1.0]:
			_box(&"panel", Vector3(side * (half + 0.02), (DAP_FLOOR + top) * 0.5, (span.x + span.y) * 0.5), Vector3(0.04, top - DAP_FLOOR, span.y - span.x))
	_box(&"dark", Vector3(0, (DAP_FLOOR + top) * 0.5, back), Vector3(half * 2.0, top - DAP_FLOOR, 0.04))
	# Cloison du poste, passage au milieu.
	for side: float in [-1.0, 1.0]:
		_box(&"dark", Vector3(side * (half + 0.35) * 0.5, (DAP_FLOOR + top) * 0.5, front), Vector3(half - 0.35, top - DAP_FLOOR, 0.04))


## Soute : plancher, parois (porte droite ouverte), sièges des tireurs aux
## fenêtres et caisses de munitions des miniguns, banquette du fond ; poste :
## sièges blindés et planche de bord.
func _build_interior() -> void:
	var front := DAP_CABIN_FRONT
	var back := DAP_CABIN_BACK
	var half := DAP_CABIN_HALF_WIDTH
	var top := DAP_FLOOR + DAP_CABIN_HEIGHT
	_box(&"walk", Vector3(0, DAP_FLOOR - 0.03, (front + back) * 0.5), Vector3(half * 2.0, 0.06, back - front))
	for side: float in [-1.0, 1.0]:
		# Tireur : siège face à la fenêtre, caisse de munitions.
		_box(&"seat", Vector3(side * 0.62, DAP_FLOOR + 0.42, front + 0.55), Vector3(0.45, 0.08, 0.45))
		_box(&"seat", Vector3(side * 0.4, DAP_FLOOR + 0.75, front + 0.55), Vector3(0.06, 0.6, 0.45))
		_box(&"olive", Vector3(side * 0.75, DAP_FLOOR + 0.2, front + 1.25), Vector3(0.45, 0.4, 0.6))
		# Poste : siège blindé, palonniers.
		_box(&"seat", Vector3(side * 0.55, DAP_FLOOR + 0.45, -2.75), Vector3(0.5, 0.12, 0.5))
		_box(&"dark", Vector3(side * 0.55, DAP_FLOOR + 0.85, -2.45), Vector3(0.52, 0.8, 0.12))
	# Banquette du fond, face à l'avant.
	_box(&"seat", Vector3(0, DAP_FLOOR + 0.42, back - 0.3), Vector3(half * 1.8, 0.08, 0.45))
	_box(&"seat", Vector3(0, DAP_FLOOR + 0.8, back - 0.06), Vector3(half * 1.8, 0.6, 0.05))
	# Planche de bord et casquette.
	_box(&"dark", Vector3(0, 1.3, -3.75), Vector3(1.7, 0.55, 0.12))
	_box(&"dark", Vector3(0, 1.6, -3.68), Vector3(1.7, 0.06, 0.3))
	_box(&"dark", Vector3(0, 0.95, -3.2), Vector3(0.35, 0.5, 0.8))


## Marchepied de la porte droite (pivot `ramp_pivot`) : sans maillage, il ne
## sert qu'au bout de la corde de rappel ; la porte coulisse à part.
func _build_ramp() -> void:
	ramp_pivot = Node3D.new()
	ramp_pivot.name = "RampPivot"
	ramp_pivot.transform = ramp_hinge()
	ramp_pivot.rotation.x = ramp_open_angle
	add_child(ramp_pivot)


## Portes coulissantes de la soute, des deux côtés : panneau à deux
## hublots, qui glisse vers l'arrière le long de ses rails pour ouvrir ; la
## potence de la corde (`_fries`) pivote alors au-dessus de la porte droite.
func _build_cabin_door() -> void:
	var length := DOOR_Z.y - DOOR_Z.x
	var middle := (DOOR_Z.x + DOOR_Z.y) * 0.5
	for side: float in [1.0, -1.0]:
		var door := Node3D.new()
		door.name = "CabinDoor" if side > 0.0 else "CabinDoorLeft"
		add_child(door)
		_box(&"hull", Vector3(side * (HULL_HALF + 0.03), 1.29, middle), Vector3(0.05, 1.32, length))
		for z: float in [-0.85, 0.05]:
			_box(&"glass", Vector3(side * (HULL_HALF + 0.06), 1.55, z), Vector3(0.02, 0.42, 0.5))
		_box(&"dark", Vector3(side * (HULL_HALF + 0.07), 1.1, DOOR_Z.x + 0.12), Vector3(0.04, 0.2, 0.05))
		_faded.append(_commit("Panel", door))
		_doors.append(door)
	_build_fries()
	_pose_doors(0.0)


## Potence de corde rapide (FRIES) sur le toit, au-dessus de la porte
## droite : bras rangé le long du fuselage vers l'avant, qui pivote vers
## l'extérieur à l'ouverture ; la corde de rappel pend à son bout.
func _build_fries() -> void:
	_fries = Node3D.new()
	_fries.name = "FriesArm"
	_fries.position = FRIES_PIVOT
	add_child(_fries)
	_cylinder(&"metal", Vector3(0, -0.12, 0), Vector3(0, 0.05, 0), 0.06, 8)
	_box(&"dark", Vector3(0, 0, -FRIES_REACH * 0.5), Vector3(0.09, 0.09, FRIES_REACH))
	_box(&"yellow", Vector3(0, -0.06, -FRIES_REACH + 0.06), Vector3(0.12, 0.05, 0.12))
	_faded.append(_commit("Arm", _fries))


## Portes et potence : 0 ouvertes (potence sortie), 1 fermées.
func _pose_doors(closed: float) -> void:
	for door in _doors:
		var side := 1.0 if door.name == "CabinDoor" else -1.0
		door.position = Vector3(side * 0.06, 0, DOOR_Z.y - DOOR_Z.x) * (1.0 - closed)
	if _fries:
		# Rangée : vers l'avant (-Z) ; sortie : vers l'extérieur (+X).
		_fries.rotation.y = lerpf(-PI * 0.5, 0.0, closed)
	_doors_closed = closed


func set_ramp_closed(closed: bool, duration: float = 0.0) -> void:
	super.set_ramp_closed(closed, duration)
	if _doors.is_empty():
		return
	if _door_tween:
		_door_tween.kill()
	if duration <= 0.0:
		_pose_doors(1.0 if closed else 0.0)
		return
	_door_tween = create_tween()
	_door_tween.tween_method(_pose_doors, _doors_closed, 1.0 if closed else 0.0, duration).set_trans(Tween.TRANS_SINE)


func fire_points() -> Dictionary:
	var rockets: Array[Vector3] = []
	var cannons: Array[Vector3] = []
	for side: float in [1.0, -1.0]:
		rockets.append(Vector3(side * ROCKET_X, 1.6, 0.45))
		cannons.append(Vector3(side * CANNON_X, 1.64, -0.3))
	return {"rockets": rockets, "cannons": cannons}


## Bout de la potence, où pend la corde de rappel (repère du modèle).
func rope_anchor() -> Vector3:
	if _fries == null:
		return Vector3.INF
	return _fries.transform * Vector3(0, -0.08, -FRIES_REACH + 0.06)


## Minigun M134 de la fenêtre droite (canon latéral) : six tubes, moteur,
## poignées, goulotte ; le même, fixe, à la fenêtre gauche.
func _build_door_gun() -> void:
	door_gun = Node3D.new()
	door_gun.name = "DoorGunPivot"
	door_gun.position = door_gun_at
	add_child(door_gun)
	_minigun(Vector3.ZERO)
	_faded.append(_commit("DoorGun", door_gun))
	var left := Node3D.new()
	left.name = "LeftGunPivot"
	left.position = door_gun_at * Vector3(-1, 1, 1)
	add_child(left)
	_minigun(Vector3.ZERO)
	_faded.append(_commit("Gun", left))
	for side: float in [1.0, -1.0]:
		gun_mounts.append({"pivot": door_gun if side > 0.0 else left, "muzzle": gun_muzzle, "side": Vector3(side, 0, 0),
			"station": Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3(side * 0.6, DAP_FLOOR, door_gun_at.z + 0.15)),
			"ramp": false, "name": "Minigun droit" if side > 0.0 else "Minigun gauche",
			"detail": "feu à volonté, côté %s (bruyant)" % ("droit" if side > 0.0 else "gauche")})
	# Supports dans les fenêtres.
	for side: float in [-1.0, 1.0]:
		_cylinder(&"metal", door_gun_at * Vector3(side, 1, 1) + Vector3(0, -0.12, 0), door_gun_at * Vector3(side, 1, 1) + Vector3(-side * 0.25, -0.5, 0.1), 0.035, 6)
	_faded.append(_commit("GunMounts"))


func _minigun(at: Vector3) -> void:
	_box(&"dark", at + Vector3(0, 0, 0.12), Vector3(0.16, 0.18, 0.36))
	for k in 6:
		var a := TAU * k / 6.0
		var offset := Vector3(cos(a) * 0.045, sin(a) * 0.045, 0)
		_cylinder(&"dark", at + offset + Vector3(0, 0, -0.08), at + offset + Vector3(0, 0, -0.92), 0.012, 5)
	_cylinder(&"dark", at + Vector3(0, 0, -0.5), at + Vector3(0, 0, -0.54), 0.075, 8)
	_cylinder(&"dark", at + Vector3(0, 0, -0.86), at + Vector3(0, 0, -0.9), 0.07, 8)
	_box(&"dark", at + Vector3(0, 0.0, 0.36), Vector3(0.26, 0.04, 0.04))
	_box(&"olive", at + Vector3(-0.14, -0.08, 0.2), Vector3(0.1, 0.1, 0.25))


## Train : roues principales (bras tiré, amortisseur vers le flanc) et
## roulette de queue, amortisseurs qui se détendent en vol (`_struts`).
func _build_gear() -> void:
	for side: float in [-1.0, 1.0]:
		var wheel := MAIN_WHEEL * Vector3(side, 1, 1)
		_cylinder(&"metal", Vector3(side * 0.55, 0.5, -2.35), wheel + Vector3(-side * 0.1, 0.05, 0), 0.06, 6)
		_cylinder(&"metal", Vector3(side * 1.14, 1.3, -1.8), wheel + Vector3(0, 0.45, 0.05), 0.07, 8)
		var strut := Node3D.new()
		strut.name = "Strut%s" % ("Right" if side > 0.0 else "Left")
		add_child(strut)
		_cylinder(&"metal", wheel + Vector3(0, 0.45, 0.05), wheel + Vector3(0, 0.05, 0.02), 0.05, 8)
		_cylinder(&"tyre", wheel - Vector3(0.13, 0, 0), wheel + Vector3(0.13, 0, 0), MAIN_WHEEL.y, 16)
		_cylinder(&"metal", wheel - Vector3(0.14, 0, 0), wheel + Vector3(0.14, 0, 0), 0.14, 10)
		_faded.append(_commit("Wheel", strut))
		_struts.append(strut)
	_cylinder(&"metal", Vector3(0, 1.4, 6.6), TAIL_WHEEL + Vector3(0, 0.45, -0.1), 0.07, 8)
	var tail := Node3D.new()
	tail.name = "StrutTail"
	add_child(tail)
	_cylinder(&"metal", TAIL_WHEEL + Vector3(0, 0.45, -0.1), TAIL_WHEEL + Vector3(0, 0.0, 0.05), 0.05, 8)
	for x: float in [-0.11, 0.11]:
		_cylinder(&"tyre", TAIL_WHEEL + Vector3(x - 0.05, 0, 0.05), TAIL_WHEEL + Vector3(x + 0.05, 0, 0.05), TAIL_WHEEL.y, 12)
	_faded.append(_commit("Wheel", tail))
	_struts.append(tail)


## Stabilisateur horizontal mobile, sur son pivot (braqué à basse vitesse).
func _build_stabilator() -> void:
	_stabilator = Node3D.new()
	_stabilator.name = "Stabilator"
	_stabilator.position = STABILATOR
	add_child(_stabilator)
	var rings: Array[PackedVector3Array] = []
	for x: float in [-STAB_HALF, 0.0, STAB_HALF]:
		rings.append(OspreyModel.foil(Vector3(x, 0, -0.3), Vector3.BACK, Vector3.UP, STAB_CHORD - absf(x) * 0.08, 0.13))
	_loft(rings, func(_s: int, segment: int) -> StringName: return &"panel" if OspreyModel._is_trailing(segment) else &"hull")
	_cylinder(&"metal", Vector3(-0.3, 0, 0), Vector3(0.3, 0, 0), 0.06, 8)
	_faded.append(_commit("Surface", _stabilator))
	_stabilator.rotation.x = deg_to_rad(_incidence)


## Rotor principal : plateau cyclique, moyeu, amortisseur bifilaire, quatre
## pales à bout en flèche (affaissées à l'arrêt).
func _build_main_rotor() -> void:
	var mast := Node3D.new()
	mast.name = "Mast"
	mast.position = HUB
	mast.rotation.x = -MAST_TILT
	add_child(mast)
	var rotor := Node3D.new()
	rotor.name = "MainRotor"
	mast.add_child(rotor)
	rotors.append(rotor)
	rotor_turn.append(1.0)
	_cylinder(&"metal", Vector3(0, -0.4, 0), Vector3(0, -0.3, 0), 0.42, 14)
	_cylinder(&"metal", Vector3(0, -0.1, 0), Vector3(0, 0.12, 0), 0.4, 14)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		var arm := Vector3(cos(a), 0, sin(a))
		_cylinder(&"metal", Vector3(0, 0.3, 0), arm * 0.45 + Vector3(0, 0.3, 0), 0.04, 6)
		_cylinder(&"dark", arm * 0.45 + Vector3(0, 0.22, 0), arm * 0.45 + Vector3(0, 0.38, 0), 0.08, 8)
		_cylinder(&"metal", Vector3(cos(TAU * k / 4.0) * 0.32, -0.32, sin(TAU * k / 4.0) * 0.32), Vector3(cos(TAU * k / 4.0) * 0.38, 0.0, sin(TAU * k / 4.0) * 0.38), 0.025, 5)
	_cylinder(&"metal", Vector3(0, 0.12, 0), Vector3(0, 0.3, 0), 0.12, 8)
	var hub := _commit("Hub", rotor)
	_faded.append(hub)
	for b in 4:
		var blade := Node3D.new()
		blade.name = "Blade%d" % b
		blade.rotation.y = TAU * b / 4.0
		rotor.add_child(blade)
		_main_blades.append(blade)
		var rings: Array[PackedVector3Array] = []
		for s in MAIN_BLADE:
			rings.append(_blade_section(s[0], s[1], s[2], 0.0))
		# Bout en flèche vers l'arrière, effilé.
		rings.append(_blade_section(MAIN_RADIUS - 0.05, 0.42, -5.0, 0.22))
		_loft(rings, func(_s: int, _i: int) -> StringName: return &"blade")
		_box(&"metal", Vector3(0.5, 0, 0), Vector3(0.5, 0.1, 0.22))
		_faded.append(_commit("Mesh", blade))
	_blur(rotor, MAIN_RADIUS, 0.16)
	_main_blur = _blur_discs[-1]


## Section de pale au rayon `r` : corde, calage (degrés), recul du bord
## d'attaque (flèche du bout) ; bord d'attaque vers -Z (rotation directe).
func _blade_section(r: float, chord: float, pitch_deg: float, sweep: float) -> PackedVector3Array:
	var pitch := deg_to_rad(pitch_deg)
	var chord_dir := Vector3(0, -sin(pitch), cos(pitch))
	var thick_dir := Vector3(0, cos(pitch), sin(pitch))
	return OspreyModel.foil(Vector3(r, 0, -chord * 0.25 + sweep), chord_dir, thick_dir, chord, 0.1)


## Rotor de queue quadripale, à droite de la dérive, incliné de 20° vers le
## haut ; il tourne `TAIL_RATIO` fois plus vite que le rotor principal.
func _build_tail_rotor() -> void:
	var axis := Vector3(cos(TAIL_CANT), sin(TAIL_CANT), 0)
	var rotor := Node3D.new()
	rotor.name = "TailRotor"
	rotor.transform = Transform3D(Basis(Vector3(sin(TAIL_CANT), -cos(TAIL_CANT), 0), axis, Vector3.BACK), TAIL_HUB)
	add_child(rotor)
	rotors.append(rotor)
	rotor_turn.append(TAIL_RATIO)
	_cylinder(&"metal", Vector3(0, -0.12, 0), Vector3(0, 0.12, 0), 0.14, 10)
	for b in 4:
		var a := TAU * b / 4.0
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var root := dir * 0.15
		var tip := dir * TAIL_RADIUS
		var ring_root := PackedVector3Array([root - side * 0.12 + Vector3(0, 0.02, 0), root + side * 0.12 + Vector3(0, -0.02, 0), root + side * 0.12 - Vector3(0, 0.03, 0), root - side * 0.12 - Vector3(0, 0.01, 0)])
		var ring_tip := PackedVector3Array([tip - side * 0.12 + Vector3(0, 0.01, 0), tip + side * 0.12 + Vector3(0, -0.01, 0), tip + side * 0.12 - Vector3(0, 0.02, 0), tip - side * 0.12])
		var blade: Array[PackedVector3Array] = [ring_root, ring_tip]
		_loft(blade, func(_s: int, _i: int) -> StringName: return &"blade")
		_box(&"yellow", tip - dir * 0.08, Vector3(0.14, 0.04, 0.14))
	_faded.append(_commit("Blades", rotor))
	_blur(rotor, TAIL_RADIUS, 0.14)


func _blur(rotor: Node3D, radius: float, alpha: float) -> void:
	var disc := MeshInstance3D.new()
	disc.name = "Blur"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = 0.02
	cylinder.radial_segments = 40
	disc.mesh = cylinder
	var blur := StandardMaterial3D.new()
	blur.albedo_color = Color(0.08, 0.08, 0.08, alpha)
	blur.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blur.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blur.cull_mode = BaseMaterial3D.CULL_DISABLED
	disc.material_override = blur
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.visible = false
	rotor.add_child(disc)
	_blur_discs.append(disc)


## Feux de position (rouge à gauche, vert à droite sur le dos de la soute,
## blanc sur la dérive), anticollision rouges sur la dérive et sous le
## ventre, bandes de formation, stroboscope infrarouge.
func _build_lights() -> void:
	for side: float in [-1.0, 1.0]:
		var key := &"green" if side > 0.0 else &"red"
		_box(key, Vector3(side * 1.0, 2.23, -1.0), Vector3(0.1, 0.06, 0.14))
		_box(&"green", Vector3(side * 1.165, 2.42, 0.2), Vector3(0.01, 0.05, 0.55))
		_box(&"green", Vector3(side * 0.31, 2.2, 6.0), Vector3(0.01, 0.05, 0.6))
	_box(&"white", Vector3(0, 2.6, 9.95), Vector3(0.08, 0.1, 0.06))
	_box(&"red", Vector3(0, 4.02, 9.95), Vector3(0.12, 0.08, 0.12))
	_box(&"red", Vector3(0, 0.42, 0.2), Vector3(0.14, 0.06, 0.14))
	_lights = _commit("Lights")
	ir_strobe = MeshInstance3D.new()
	ir_strobe.name = "IrStrobe"
	var bulb := BoxMesh.new()
	bulb.size = Vector3(0.24, 0.14, 0.24)
	ir_strobe.mesh = bulb
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color.WHITE
	ir_strobe.material_override = glow
	ir_strobe.position = Vector3(0, 2.3, 3.0)
	ir_strobe.visible = false
	add_child(ir_strobe)


## Numéro sur les flancs de la poutre de queue.
func _build_numbers() -> void:
	for side: float in [-1.0, 1.0]:
		var label := Label3D.new()
		label.name = "Number%s" % ("Right" if side > 0.0 else "Left")
		label.text = tail_number
		label.font_size = 96
		label.outline_size = 0
		label.pixel_size = 0.0035
		label.modulate = Color(0.32, 0.32, 0.3)
		label.double_sided = false
		label.shaded = true
		label.position = Vector3(side * 0.56, 1.62, 4.9)
		label.rotation.y = side * PI * 0.5
		add_child(label)


# --- Vol -----------------------------------------------------------------------

func attitude() -> Transform3D:
	return transform


func update_flight(velocity: Vector3, acceleration: Vector3, yaw_rate: float, height: float, delta: float) -> void:
	var forward := -velocity.z
	var push := -acceleration.z
	# Tangage : piqué pour accélérer, cabré au freinage (le disque du rotor
	# s'incline dans le sens de la poussée), léger piqué en croisière, cabré
	# juste avant le contact (roulette de queue d'abord).
	var pitch := -rad_to_deg(atan(push / 9.81)) - clampf(forward * 0.06, 0.0, 4.0)
	if velocity.y < -0.2 and height < 3.0:
		pitch += FLARE_TOUCHDOWN * (1.0 - height / 3.0)
	pitch = clampf(pitch + upset.x, -PITCH_LIMIT, PITCH_LIMIT)
	# Roulis : en virage, en glissade, et un peu à gauche en stationnaire
	# (poussée du rotor de queue).
	# (La vrille d'un appareil abattu ne penche pas : on ne compte pas son
	# lacet quand `upset` est imposé.)
	var turning := 0.0 if upset != Vector2.ZERO else velocity.length() * yaw_rate
	var roll := rad_to_deg(atan(turning / 9.81)) - rad_to_deg(atan(acceleration.x / 9.81)) + HOVER_ROLL + upset.y
	roll = clampf(roll, -BANK_LIMIT, BANK_LIMIT)
	var free := clampf((height - 0.15) / 1.5, 0.0, 1.0)
	var blend := 1.0 - exp(-ATTITUDE_RATE * delta)
	_pitch = lerpf(_pitch, deg_to_rad(pitch) * free, blend)
	_roll = lerpf(_roll, deg_to_rad(roll) * free, blend)
	var turn := Basis.from_euler(Vector3(_pitch, 0.0, _roll))
	transform = ground_frame(height, delta) * rest_frame() * Transform3D(turn, ATTITUDE_CENTER - turn * ATTITUDE_CENTER)
	# Disque du rotor : il devance le fuselage (le cyclique l'incline d'abord,
	# le fuselage suit), et recule un peu avec la vitesse (battement de
	# retour : la pale qui avance porte plus).
	var lead := Vector2(deg_to_rad(pitch) * free - _pitch, deg_to_rad(roll) * free - _roll) * DISC_LEAD
	lead.x += clampf(forward, 0.0, 60.0) * DISC_BLOWBACK * free
	lead = lead.clamp(-Vector2.ONE * DISC_LIMIT, Vector2.ONE * DISC_LIMIT)
	_disc = _disc.lerp(lead, 1.0 - exp(-DISC_RATE * delta))
	# Stabilisateur braqué de 40° à basse vitesse, à plat en croisière.
	_incidence = move_toward(_incidence, lerpf(STAB_HOVER, 0.0, clampf(forward / 40.0, 0.0, 1.0)), 12.0 * delta)
	if _stabilator:
		_stabilator.rotation.x = deg_to_rad(_incidence)
	_pose_struts(clampf(height, 0.0, GEAR_STROKE))


func prepare_arrival(_speed: float) -> void:
	_pitch = 0.0
	_roll = 0.0
	_disc = Vector2.ZERO
	ground_tilt = Vector2.ZERO
	transform = Transform3D.IDENTITY
	_incidence = 0.0


func _pose_struts(extension: float) -> void:
	for strut in _struts:
		strut.position.y = -extension


func _process(delta: float) -> void:
	super._process(delta)
	if Engine.is_editor_hint():
		return
	# Pales affaissées à l'arrêt, relevées par la portance rotor lancé ; en
	# vol, chacune bat selon son azimut pour suivre le plan incliné du
	# disque (`_disc`), et le flou s'incline avec lui.
	var lift := clampf(rotor_speed / 5.0, 0.0, 1.0)
	var rotor := rotors[0] if not rotors.is_empty() else null
	var tilt := _disc * lift
	for blade in _main_blades:
		var along := (rotor.basis * blade.basis).x if rotor else Vector3.RIGHT
		var flap := along.x * sin(tilt.y) - along.z * sin(tilt.x)
		blade.rotation.z = lerpf(DROOP, CONING, lift * lift) + flap
	if rotor and _main_blur:
		_main_blur.basis = rotor.basis.inverse() * Basis.from_euler(Vector3(tilt.x, 0.0, tilt.y))

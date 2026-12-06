@tool
class_name OspreyModel
extends TiltrotorModel
## Bell-Boeing CV-22B Osprey (version des forces spéciales), construit en
## code à l'échelle réelle (1 unité = 1 m) :
##
## - fuselage à section carrée arrondie, nez allongé du radar de suivi de
##   terrain, pare-brise et fenêtres latérales du poste, porte de l'équipage
##   à l'avant droit (canon de porte), hublots de soute ;
## - flancs bas élargis (sponsons : train principal, réservoirs), sondes du
##   système d'autoprotection, lance-leurres ;
## - aile haute à léger angle de flèche vers l'avant (6°) et dièdre (3,5°),
##   carénage d'aile sur le dos, volets-ailerons ;
## - nacelles orientables en bout d'aile (0° : avion, 90° : hélicoptère,
##   jusqu'à 97,5° vers l'arrière), rotors tripales de 11,6 m très vrillés,
##   cônes, sorties d'échappement à suppression infrarouge ;
## - empennage en H (plan horizontal de 5,6 m, deux dérives) ;
## - perche de ravitaillement en vol à droite du nez, tourelle infrarouge
##   sous le menton ;
## - train tricycle escamotable (roues jumelées), amortisseurs qui se
##   détendent au décollage ;
## - rampe arrière sous la queue relevée, soute de 7,37 × 1,80 × 1,83 m.
##
## Repère : l'avant vers -Z, posé au sol (y = 0), l'origine sous l'axe des
## nacelles. L'assiette en vol (tangage, roulis), l'angle des nacelles et le
## train suivent le vol (`update_flight`) : nacelles qui basculent avec la
## vitesse et se cabrent au freinage, arrondi avant de se poser, inclinaison
## en virage, train rentré en vol d'avion.

## Section du fuselage : nombre de points d'un anneau.
const RING := 20
## Sections du fuselage, de la pointe du radôme à la queue : z, demi-largeur,
## bas, haut, rondeur du haut et du bas (2 : ellipse ; plus : plus carré).
const FUSELAGE: Array[Array] = [
	[-8.35, 0.06, 1.72, 1.86, 2.0, 2.0],
	[-8.1, 0.32, 1.36, 2.2, 2.2, 2.2],
	[-7.7, 0.6, 1.06, 2.48, 2.4, 2.6],
	[-7.25, 0.86, 0.84, 2.72, 2.6, 3.0],
	[-6.7, 1.0, 0.72, 3.05, 2.6, 3.4],
	[-6.0, 1.1, 0.64, 3.3, 2.8, 3.8],
	[-5.2, 1.17, 0.6, 3.4, 3.0, 4.0],
	[-4.2, 1.2, 0.58, 3.42, 3.2, 4.4],
	[2.0, 1.2, 0.58, 3.42, 3.2, 4.4],
	[3.2, 1.18, 0.88, 3.42, 3.2, 4.2],
	[5.6, 1.02, 2.08, 3.4, 3.0, 3.6],
	[7.2, 0.74, 2.72, 3.36, 2.8, 3.0],
	[8.6, 0.42, 3.02, 3.32, 2.5, 2.5],
	[9.2, 0.14, 3.14, 3.26, 2.0, 2.0],
]
## Facettes vitrées du poste : section -> segments de l'anneau.
const COCKPIT_GLASS := {
	3: [0, 1, 2, 3, 16, 17, 18, 19],
	4: [2, 3, 4, 15, 16, 17],
	5: [3, 4, 15, 16],
}
## Dessous de la queue ouvert sur la soute (la rampe le ferme).
const RAMP_SECTION := 9
const RAMP_OPENING: Array[int] = [7, 8, 9, 10, 11, 12]
## Soute : plancher, cloison du poste, charnière de la rampe, demi-largeur
## et hauteur intérieures (cotes réelles).
const OSPREY_FLOOR := 1.0
const OSPREY_CABIN_FRONT := -4.17
const OSPREY_CABIN_BACK := 3.2
const OSPREY_CABIN_HALF_WIDTH := 0.9
const OSPREY_CABIN_HEIGHT := 1.83
const OSPREY_RAMP_END := 5.6
## Accroche de la corde lisse : sous la carlingue, en dessous de la queue,
## juste au-dessus et en arrière du bout de la rampe (la corde pend sans la
## toucher).
const FAST_ROPE_HOOK := Vector3(0.0, 2.2, 6.0)
## Porte d'équipage : de l'avant à l'arrière, du seuil au linteau ; course
## du haut qui remonte, angle du bas rabattu en marchepied (rad) ; course
## de la porte supérieure de la rampe dans la queue.
const CREW_DOOR_Z := Vector2(OSPREY_CABIN_FRONT + 0.05, OSPREY_CABIN_FRONT + 0.92)
const CREW_DOOR_Y := Vector2(0.95, 2.75)
const CREW_DOOR_LIFT := 0.85
const CREW_STEP_ANGLE := 2.3
const UPPER_DOOR_LIFT := 0.5
## Écart entre deux places assises le long des banquettes.
const SEAT_PITCH := 0.65
## Banquettes : profondeur de l'assise depuis la paroi, et recul de la place
## assise (pieds) depuis la paroi : le sac à dos reste devant la paroi.
const SEAT_DEPTH := 0.56
const SEAT_INSET := 0.5
## Opérateur assis sur la banquette (pose assise : bassin derrière les
## pieds), pieds avancés d'autant vers l'allée depuis la place : le bassin
## est sur l'assise, le sac à dos contre le dossier.
const SEATED_REACH := 0.25
## Hauteur du pivot du canon de rampe au-dessus du plancher.
const RAMP_GUN_HEIGHT := 0.95
const OSPREY_RAMP_HALF_WIDTH := 0.85
## Épaisseur de la rampe (plancher et peau du dessous).
const RAMP_THICKNESS := 0.12
## Bas du toit pour les collisions : sous la peau du dos, au-dessus du
## plafond visible (la navigation, quantifiée, veut 2,3 m au-dessus du
## plancher pour des agents de 1,75 m).
const ROOF_BOTTOM := 3.3
const HULL_TOP := 3.42
const HULL_HALF := 1.2
## Flancs bas : demi-largeur hors tout, bas, haut ; du nez à la queue.
const SPONSON_HALF := 2.35
const SPONSONS: Array[Array] = [
	[-3.5, 0.0, 0.64, 1.3],
	[-2.7, 0.85, 0.6, 1.82],
	[-1.7, 1.12, 0.57, 1.95],
	[1.6, 1.12, 0.57, 1.95],
	[2.6, 0.8, 0.64, 1.78],
	[3.4, 0.0, 0.8, 1.25],
]
## Aile : demi-envergure jusqu'au pivot des nacelles, corde, épaisseur
## relative, hauteur et position (bord d'attaque, z) à l'emplanture, flèche
## et dièdre.
const NACELLE_X := 7.05
## Centre du plateau tournant de l'aile (z), repli des pales rangées (rad).
const WING_PIVOT_Z := 0.67
const BLADE_FOLD := 1.45
## Dépliage (`unfold`) : parts de la durée pour l'aile, les nacelles, les
## pales (dans cet ordre, l'inverse du repliage du V-22).
const UNFOLD_SHARES := Vector3(0.5, 0.3, 0.2)
const WING_TIP_X := 6.32
const WING_CHORD := 2.54
const WING_THICKNESS := 0.23
const WING_ROOT_Y := 3.72
const WING_ROOT_LE := -0.6
const WING_SWEEP := 0.1047
const WING_DIHEDRAL := 0.0611
## Pivot des nacelles (au bout de l'aile).
const PIVOT_Y := 4.1
## Nacelle (repère du pivot, axe +Y vers le rotor, +Z vers le dessus en
## vol d'avion) : position sur l'axe, rayon.
const NACELLE_RINGS: Array[Vector2] = [
	Vector2(-2.35, 0.4), Vector2(-2.15, 0.6), Vector2(-1.5, 0.78), Vector2(0.3, 0.84),
	Vector2(1.15, 0.78), Vector2(1.6, 0.66), Vector2(1.75, 0.58),
]
## Ovale de la nacelle (plus haute que large en vol d'avion).
const NACELLE_OVAL := Vector2(0.9, 1.1)
const HUB_AT := 1.85
## Rotors : rayon, sections des pales (rayon, corde, calage en degrés,
## épaisseur relative).
const OSPREY_ROTOR_RADIUS := 5.8
const BLADE: Array[Array] = [
	[0.55, 0.42, 42.0, 0.3],
	[0.95, 0.88, 38.0, 0.22],
	[2.0, 0.84, 28.0, 0.16],
	[3.4, 0.74, 15.0, 0.12],
	[4.7, 0.64, 6.0, 0.1],
	[5.8, 0.5, -2.0, 0.09],
]
## Pales relevées (conicité) rotors lancés.
const CONING := 0.045
## Disque des proprotors (moyeu articulé, comme le DAP) : avance sur le
## fuselage (part de l'écart d'assiette), recul avec la vitesse en mode
## hélicoptère (rad par m/s), inclinaison maximale (rad), vitesse de
## rattrapage.
const DISC_LEAD := 0.6
const DISC_BLOWBACK := 0.003
const DISC_LIMIT := 0.1
const DISC_RATE := 6.0
## Empennage : plan horizontal (demi-envergure, bord d'attaque, corde,
## hauteur), dérives (bas, haut, bord d'attaque en bas et en haut, cordes).
const STAB_HALF := 2.8
const STAB_LE := 7.15
const STAB_CHORD := 1.75
const STAB_Y := 3.55
const FIN_BOTTOM := 2.85
const FIN_TOP := 5.38
const FIN_LE := Vector2(6.85, 7.85)
const FIN_CHORD := Vector2(2.2, 1.35)
## Train : jambes (pivot en haut), demi-écart des roues jumelées, rayon,
## course de l'amortisseur.
const NOSE_GEAR := Vector3(0, 1.05, -5.55)
const MAIN_GEAR := Vector3(1.95, 1.25, 0.35)
const NOSE_WHEEL := 0.3
const MAIN_WHEEL := 0.4
const GEAR_STROKE := 0.22
## Temps (s) pour sortir ou rentrer le train ; vitesse (m/s) et hauteur
## (m) au-delà desquelles il rentre, en deçà desquelles il sort.
const GEAR_TIME := 6.0
const GEAR_UP_SPEED := 32.0
const GEAR_UP_HEIGHT := 15.0
const GEAR_DOWN_SPEED := 26.0
const GEAR_DOWN_HEIGHT := 12.0
## Couloir de conversion : vitesse vers l'avant (m/s) -> angle des nacelles
## (degrés) ; vitesse de rotation des nacelles (°/s), part de l'accélération
## qui les penche (°/(m/s²)) et butées.
const CONVERSION: Array[Vector2] = [
	Vector2(0.0, 90.0), Vector2(12.0, 84.0), Vector2(25.0, 76.0), Vector2(40.0, 62.0),
	Vector2(55.0, 35.0), Vector2(70.0, 8.0), Vector2(78.0, 0.0),
]
const NACELLE_RATE := 8.0
## Trajet rapide : part de la croisière où les nacelles sont couchées,
## facteur de vitesse des nacelles.
const CRUISE_CONVERTED := 0.75
const CRUISE_NACELLE_RATE := 2.0
const NACELLE_ACCEL := 2.2
const NACELLE_MAX := 97.5
## Assiette : tangage par m/s² de freinage (arrondi), butées, roulis
## maximal, centre de rotation (repère du modèle), lissage (1/s).
const FLARE_PITCH := 1.6
const PITCH_LIMITS := Vector2(-4.0, 9.0)
const BANK_LIMIT := 28.0
const ATTITUDE_CENTER := Vector3(0, 2.2, 0)
const ATTITUDE_RATE := 1.8

## Livrées : gris « gunship » des forces spéciales, gris-vert, hiver,
## ennemie (sable).
const OSPREY_COLORS := {
	Livery.OLIVE: Color(0.4, 0.42, 0.37),
	Livery.GREY: Color(0.31, 0.33, 0.34),
	Livery.WINTER: Color(0.75, 0.76, 0.78),
	Livery.ENEMY: Color(0.55, 0.48, 0.35),
}

## Angle des nacelles (degrés : 90 hélicoptère, 0 avion).
var nacelle_angle: float = 90.0:
	set(value):
		nacelle_angle = clampf(value, 0.0, NACELLE_MAX)
		for pivot in nacelle_pivots:
			pivot.rotation.x = deg_to_rad(nacelle_angle - 90.0)
## Train sorti (1) ou rentré (0), et détente des amortisseurs (m).
var gear_out: float = 1.0
var gear_goal: float = 1.0
var nacelle_pivots: Array[Node3D] = []
var _gear_pivots: Array[Node3D] = []
var _struts: Array[Node3D] = []
var _blades: Array[Node3D] = []
var _pitch: float = 0.0
var _roll: float = 0.0
## Inclinaison des disques (tangage, roulis dans le repère de la nacelle).
var _disc := Vector2.ZERO
var _extension: float = 0.0
var _upper_door: Node3D
## Rangé (décor) : aile tournée, pales repliées ; posé avant la construction.
var stowed: bool = false
var _wing: Node3D
var _tip_lights: MeshInstance3D
## Dépliage en cours (`unfold`).
var _unfolding: Tween
var _crew_upper: Node3D
var _crew_lower: Node3D
var _crew_gap: Node3D
var _door_tween: Tween
var _doors_closed: float = 0.0


func _init() -> void:
	game_scale = 1.0
	livery = Livery.GREY
	tail_number = "0050"
	blade_count = 3
	floor_height = OSPREY_FLOOR
	cabin_front = OSPREY_CABIN_FRONT
	cabin_back = OSPREY_CABIN_BACK
	cabin_half_width = OSPREY_CABIN_HALF_WIDTH
	cabin_ceiling = OSPREY_FLOOR + OSPREY_CABIN_HEIGHT
	ramp_end = OSPREY_RAMP_END
	ramp_half_width = OSPREY_RAMP_HALF_WIDTH
	ramp_open_angle = atan2(OSPREY_FLOOR, OSPREY_RAMP_END - OSPREY_CABIN_BACK)
	# Relevée, elle ferme le dessous de la queue jusqu'à la section suivante.
	var closed_end := Vector2(FUSELAGE[RAMP_SECTION + 1][2] + RAMP_THICKNESS, FUSELAGE[RAMP_SECTION + 1][0])
	var hinge := Vector2(OSPREY_FLOOR, OSPREY_CABIN_BACK)
	var reach := closed_end - hinge
	ramp_closed_angle = -atan2(reach.x, reach.y)
	ramp_closed_length = reach.length() / Vector2(OSPREY_FLOOR, OSPREY_RAMP_END - OSPREY_CABIN_BACK).length()
	aim_point = Vector3(0, 2.1, -0.5)
	sling_hooks = [Vector3(0, 0.42, -1.6), Vector3(0, 0.42, 1.4)]
	fuel_tank = Vector3(SPONSON_HALF + 0.3, 1.1, 0.0)
	footprint = [Vector3(0, 0, -7.6), Vector3(0, 0, 6.5), Vector3(-2.4, 0, 0.35), Vector3(2.4, 0, 0.35), Vector3(-6.5, 0, 0), Vector3(6.5, 0, 0)]
	door_gun_at = Vector3(1.32, 2.05, -3.75)
	carries_vehicle = false
	realistic_flight = true
	# Mode avion commandé : croisière (bridée à l'échelle des cartes).
	cruise_speed = 55.0
	# Abattu : moteur touché, il roule vers ce côté et dérive en lacet ; pas
	# d'autorotation possible (proprotors trop chargés), arrondi brutal.
	crash_spin = 0.25
	crash_roll = 16.0
	crash_rotor = 0.5
	crash_time = 5.0
	# Épave appuyée sur une nacelle.
	crash_rest_roll = 16.0
	# Train tricycle : se pose sur un dévers de 6° au plus (rampe et
	# nacelles basses).
	wheel_points = [MAIN_GEAR * Vector3(-1, 0, 1), MAIN_GEAR * Vector3(1, 0, 1), NOSE_GEAR * Vector3(1, 0, 1)]
	slope_limit = 6.0
	ramp_time = 3.5
	downwash_radius = 11.0
	rotor_sound = &"proprotor"


func _livery_color() -> Color:
	return OSPREY_COLORS[livery]


func collision_boxes() -> Dictionary:
	var hull: Array[AABB] = []
	# Nez et poste jusqu'à la cloison de la soute.
	hull.append(AABB(Vector3(-HULL_HALF, 0.0, -8.35), Vector3(HULL_HALF * 2.0, HULL_TOP, OSPREY_CABIN_FRONT + 8.35)))
	for side: float in [-1.0, 1.0]:
		# Parois de la soute, flancs bas (sponsons).
		var inner := OSPREY_CABIN_HALF_WIDTH if side > 0.0 else -HULL_HALF
		hull.append(AABB(Vector3(inner, OSPREY_FLOOR, OSPREY_CABIN_FRONT), Vector3(HULL_HALF - OSPREY_CABIN_HALF_WIDTH, HULL_TOP - OSPREY_FLOOR, OSPREY_RAMP_END - OSPREY_CABIN_FRONT)))
		var outer := HULL_HALF if side > 0.0 else -SPONSON_HALF
		hull.append(AABB(Vector3(outer, 0.0, -2.9), Vector3(SPONSON_HALF - HULL_HALF, 1.95, 5.7)))
		# Aile (au-dessus des têtes) et nacelle dressée ; rangées : nacelle
		# couchée (pales repliées le long), le tout tourné avec l'aile.
		var root := HULL_HALF if side > 0.0 else -WING_TIP_X
		var wing := AABB(Vector3(root, WING_ROOT_Y - 0.35, -1.3), Vector3(WING_TIP_X - HULL_HALF, 0.8, WING_CHORD + 0.6))
		var nacelle := AABB(Vector3(side * NACELLE_X - 0.8, PIVOT_Y - 2.35, -0.95), Vector3(1.6, 4.4, 1.9))
		if stowed:
			nacelle = AABB(Vector3(side * NACELLE_X - 0.9, PIVOT_Y - 0.9, -2.7), Vector3(1.8, 1.8, 6.6))
			var turn := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 0, WING_PIVOT_Z)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -WING_PIVOT_Z))
			wing = turn * wing
			nacelle = turn * nacelle
		hull.append(wing)
		hull.append(nacelle)
	# Toit de la soute, dessus et bas de la queue, empennage.
	hull.append(AABB(Vector3(-HULL_HALF, ROOF_BOTTOM, OSPREY_CABIN_FRONT), Vector3(HULL_HALF * 2.0, HULL_TOP - ROOF_BOTTOM, 9.2 - OSPREY_CABIN_FRONT)))
	hull.append(AABB(Vector3(-1.0, 2.15, OSPREY_RAMP_END + 0.2), Vector3(2.0, ROOF_BOTTOM - 2.15, 9.2 - OSPREY_RAMP_END - 0.2)))
	hull.append(AABB(Vector3(-STAB_HALF - 0.2, FIN_BOTTOM, STAB_LE - 0.3), Vector3(STAB_HALF * 2.0 + 0.4, FIN_TOP - FIN_BOTTOM, 9.3 - STAB_LE + 0.3)))
	var floor_boxes: Array[AABB] = [AABB(Vector3(-OSPREY_CABIN_HALF_WIDTH, 0.0, OSPREY_CABIN_FRONT), Vector3(OSPREY_CABIN_HALF_WIDTH * 2.0, OSPREY_FLOOR, OSPREY_CABIN_BACK - OSPREY_CABIN_FRONT))]
	return {"hull": hull, "floor": floor_boxes}


func _make_materials() -> void:
	super._make_materials()
	_materials[&"metal"] = _plain(Color(0.42, 0.43, 0.44), 0.45, 0.7)
	_materials[&"blade"] = _plain(_livery_color().darkened(0.15), 0.6, 0.3)
	_materials[&"soot"] = _plain(Color(0.08, 0.075, 0.07), 0.95, 0.1)
	_materials[&"seat"] = _plain(Color(0.45, 0.16, 0.12), 0.95, 0.0)
	_materials[&"walk"] = _plain(Color(0.17, 0.18, 0.18), 0.98, 0.0)


func _build() -> void:
	_build_fuselage()
	_build_sponsons()
	_build_tail()
	_build_details()
	_build_ceiling()
	_body = _commit("Body")
	_build_wing_assembly()
	_build_interior()
	_commit("Interior")
	_build_ramp()
	_build_upper_door()
	_build_crew_door()
	_pose_doors(0.0)
	_build_door_gun()
	_build_gear()
	_build_lights()
	if stowed:
		_stow()
	_build_numbers()
	nacelle_angle = nacelle_angle


# --- Outils ----------------------------------------------------------------

## Anneau en super-ellipse (`RING` points, du haut vers la droite) de
## demi-largeur `w`, de `bottom` à `top`, centré en `x0` ; `round_top` et
## `round_bottom` : 2 pour une ellipse, plus pour une section plus carrée.
static func section(z: float, w: float, bottom: float, top: float, round_top: float, round_bottom: float, x0: float = 0.0) -> PackedVector3Array:
	var points := PackedVector3Array()
	var mid := (bottom + top) * 0.5
	var h := (top - bottom) * 0.5
	for i in RING:
		var phi := PI * 0.5 - TAU * i / RING
		var c := cos(phi)
		var s := sin(phi)
		var e := round_top if s >= 0.0 else round_bottom
		points.append(Vector3(x0 + w * signf(c) * pow(absf(c), 2.0 / e), mid + h * signf(s) * pow(absf(s), 2.0 / e), z))
	return points


## Profil symétrique (NACA 00xx) : bord d'attaque en `origin`, corde le long
## de `chord_dir`, épaisseur le long de `thick_dir`.
static func foil(origin: Vector3, chord_dir: Vector3, thick_dir: Vector3, chord: float, thickness: float) -> PackedVector3Array:
	var stations: Array[float] = [0.0, 0.04, 0.12, 0.25, 0.45, 0.65, 0.8, 1.0]
	var points := PackedVector3Array()
	for x in stations:
		points.append(origin + chord_dir * x * chord + thick_dir * _half_thickness(x, thickness) * chord)
	for k in range(stations.size() - 2, 0, -1):
		var x := stations[k]
		points.append(origin + chord_dir * x * chord - thick_dir * _half_thickness(x, thickness) * chord)
	return points


static func _half_thickness(x: float, t: float) -> float:
	return 5.0 * t * (0.2969 * sqrt(x) - 0.126 * x - 0.3516 * x * x + 0.2843 * x * x * x - 0.1036 * x * x * x * x) + 0.004


## Segments d'un profil `foil` sur le dernier cinquième de la corde
## (gouvernes).
static func _is_trailing(segment: int) -> bool:
	return segment == 6 or segment == 7


# --- Coque -----------------------------------------------------------------

func _build_fuselage() -> void:
	var rings: Array[PackedVector3Array] = []
	for s in FUSELAGE:
		rings.append(section(s[0], s[1], s[2], s[3], s[4], s[5]))
	_loft(rings, func(sec: int, segment: int) -> StringName:
		# Dessous de la queue ouvert : la rampe et la porte supérieure.
		if (sec == RAMP_SECTION or sec == RAMP_SECTION + 1) and RAMP_OPENING.has(segment):
			return &""
		if COCKPIT_GLASS.has(sec) and (COCKPIT_GLASS[sec] as Array).has(segment):
			return &"glass"
		# Radôme du radar de suivi de terrain, un ton plus sombre.
		if sec <= 2:
			return &"panel"
		return &"hull")
	# Montants de la verrière : arêtes des facettes vitrées.
	for sec: int in COCKPIT_GLASS:
		for segment: int in COCKPIT_GLASS[sec]:
			var a := rings[sec]
			var b := rings[sec + 1]
			var j := (segment + 1) % RING
			for edge: Array in [[a[segment], b[segment]], [a[j], b[j]], [a[segment], a[j]], [b[segment], b[j]]]:
				var out := Vector3(1.012, 1.0, 1.0)
				var lift := Vector3(0, 0.012, 0)
				_cylinder(&"hull", (edge[0] as Vector3) * out + lift, (edge[1] as Vector3) * out + lift, 0.035, 5)
	# Carénage d'aile sur le dos (le plateau tournant de l'aile).
	var fairing: Array[PackedVector3Array] = []
	for s: Array in [[-2.6, 0.5, 3.3, 3.5], [-1.6, 0.95, 3.3, 4.02], [2.2, 1.0, 3.3, 4.06], [3.6, 0.8, 3.3, 3.86], [5.2, 0.3, 3.3, 3.48]]:
		fairing.append(section(s[0], s[1], s[2], s[3], 3.0, 4.0))
	_loft(fairing)
	# Échappement du groupe auxiliaire, prises d'air sur le carénage.
	_box(&"soot", Vector3(0.62, 3.78, 3.0), Vector3(0.2, 0.18, 0.4))
	for side: float in [-1.0, 1.0]:
		_box(&"dark", Vector3(side * 0.92, 3.72, -1.4), Vector3(0.06, 0.18, 0.7))


func _build_sponsons() -> void:
	for side: float in [-1.0, 1.0]:
		var rings: Array[PackedVector3Array] = []
		for s in SPONSONS:
			var bulge: float = s[1]
			var half := (HULL_HALF + bulge - 0.95) * 0.5 + 0.02
			var x0 := side * (0.95 + half)
			rings.append(section(s[0], maxf(half, 0.1), s[2], s[3], 3.0, 3.6, x0))
		_loft(rings)
		# Lance-leurres et capteurs d'alerte missile.
		_box(&"dark", Vector3(side * 2.2, 0.9, 1.9), Vector3(0.12, 0.28, 0.55))
		_cylinder(&"glass", Vector3(side * 2.28, 1.45, -2.2), Vector3(side * 2.45, 1.45, -2.25), 0.1, 8)
		_cylinder(&"glass", Vector3(side * 1.05, 2.6, -6.6), Vector3(side * 1.18, 2.62, -6.75), 0.08, 8)
		# Trappes du train et du réservoir.
		_box(&"panel", Vector3(side * (SPONSON_HALF - 0.05), 1.2, 0.2), Vector3(0.03, 0.55, 2.6))


func _build_wing() -> void:
	for side: float in [-1.0, 1.0]:
		var rings: Array[PackedVector3Array] = []
		for x: float in [0.0, HULL_HALF, WING_TIP_X]:
			var le := WING_ROOT_LE - x * tan(WING_SWEEP)
			var y := WING_ROOT_Y + x * tan(WING_DIHEDRAL)
			rings.append(foil(Vector3(side * x, y, le), Vector3.BACK, Vector3.UP, WING_CHORD, WING_THICKNESS))
		_loft(rings, func(_s: int, segment: int) -> StringName: return &"panel" if _is_trailing(segment) else &"hull")
		# Arbre d'interconnexion (carénage au bord d'attaque) et bout d'aile.
		var tip := Vector3(side * WING_TIP_X, PIVOT_Y, -0.1)
		_box(&"panel", tip + Vector3(side * 0.18, 0.0, 0.0), Vector3(0.36, 0.55, 1.6))


## Aile et nacelles sur le plateau tournant du dos (`_wing`, centre à
## `WING_PIVOT_Z`) : elles pivotent ensemble pour le rangement (`_stow`).
func _build_wing_assembly() -> void:
	_wing = Node3D.new()
	_wing.name = "Wing"
	_wing.position = Vector3(0, 0, WING_PIVOT_Z)
	add_child(_wing)
	_build_wing()
	var mesh := _commit("Mesh", _wing)
	mesh.position = Vector3(0, 0, -WING_PIVOT_Z)
	_faded.append(mesh)
	for side: float in [-1.0, 1.0]:
		_build_tilt_nacelle(side)


## Rangé (à bord d'un navire, au parking) : nacelles en mode avion, pales
## repliées vers l'arrière le long des nacelles, aile tournée d'un quart de
## tour (sens horaire vu du dessus) au-dessus du fuselage.
func _stow() -> void:
	nacelle_angle = 0.0
	for blade in _blades:
		blade.rotation.z = -BLADE_FOLD
	_wing.rotation.y = -PI * 0.5


## Déplie l'appareil rangé en `duration` secondes (aussitôt si 0) : l'aile
## revient en travers, les nacelles se relèvent en mode hélicoptère, les
## pales s'ouvrent ; puis `done` est appelé. Sans effet s'il n'est pas rangé.
func unfold(duration: float, done: Callable = Callable()) -> void:
	if not stowed or _unfolding:
		return
	if duration <= 0.0:
		_wing.rotation.y = 0.0
		nacelle_angle = 90.0
		for blade in _blades:
			blade.rotation.z = 0.0
		stowed = false
		if done.is_valid():
			done.call()
		return
	_unfolding = create_tween()
	_unfolding.tween_property(_wing, "rotation:y", 0.0, duration * UNFOLD_SHARES.x).set_trans(Tween.TRANS_SINE)
	_unfolding.tween_property(self, "nacelle_angle", 90.0, duration * UNFOLD_SHARES.y).set_trans(Tween.TRANS_SINE)
	_unfolding.tween_method(func(f: float) -> void:
		for blade in _blades:
			blade.rotation.z = -BLADE_FOLD * (1.0 - f), 0.0, 1.0, duration * UNFOLD_SHARES.z).set_trans(Tween.TRANS_SINE)
	_unfolding.tween_callback(func() -> void:
		_unfolding = null
		stowed = false
		if done.is_valid():
			done.call())


## Vrai pendant le dépliage (`unfold`).
func is_unfolding() -> bool:
	return _unfolding != null


func set_lights(on: bool) -> void:
	super.set_lights(on)
	if _tip_lights:
		_tip_lights.visible = on


func _build_tail() -> void:
	# Plan horizontal, d'une dérive à l'autre.
	var stab: Array[PackedVector3Array] = []
	for x: float in [-STAB_HALF, 0.0, STAB_HALF]:
		stab.append(foil(Vector3(x, STAB_Y, STAB_LE + absf(x) * 0.08), Vector3.BACK, Vector3.UP, STAB_CHORD - absf(x) * 0.05, 0.12))
	_loft(stab, func(_s: int, segment: int) -> StringName: return &"panel" if _is_trailing(segment) else &"hull")
	for side: float in [-1.0, 1.0]:
		var fin: Array[PackedVector3Array] = []
		for k in 2:
			var y := FIN_BOTTOM if k == 0 else FIN_TOP
			fin.append(foil(Vector3(side * STAB_HALF, y, FIN_LE[k]), Vector3.BACK, Vector3.RIGHT, FIN_CHORD[k], 0.11))
		_loft(fin, func(_s: int, segment: int) -> StringName: return &"panel" if _is_trailing(segment) else &"hull")


func _build_details() -> void:
	# Perche de ravitaillement en vol, à droite du nez : carénage qui suit le
	# flanc du nez (à moitié noyé dans la coque, hors du poste) ; le tube
	# en sort là où le nez se resserre et dépasse loin devant.
	var fairing: Array[Vector3] = [Vector3(1.25, 2.1, -5.0), Vector3(1.17, 2.1, -6.0), Vector3(1.07, 2.09, -6.7), Vector3(0.95, 2.08, -7.25)]
	for k in fairing.size() - 1:
		_cylinder(&"panel", fairing[k], fairing[k + 1], 0.1, 10)
	# Coudes du carénage, puis embout d'où sort le tube.
	for k in range(1, fairing.size()):
		_cylinder(&"panel", fairing[k] + Vector3(0, -0.1, 0), fairing[k] + Vector3(0, 0.1, 0), 0.1, 10)
	_cylinder(&"dark", Vector3(0.95, 2.08, -7.25), Vector3(0.945, 2.077, -7.35), 0.075, 8)
	_cylinder(&"metal", Vector3(0.945, 2.077, -7.35), Vector3(0.86, 2.0, -10.1), 0.055, 8)
	_cylinder(&"dark", Vector3(0.86, 2.0, -10.1), Vector3(0.855, 1.995, -10.3), 0.1, 8)
	# Tourelle infrarouge sous le menton.
	_cylinder(&"dark", Vector3(0, 0.95, -7.2), Vector3(0, 0.75, -7.2), 0.2, 12)
	_cylinder(&"glass", Vector3(-0.22, 0.6, -7.2), Vector3(0.22, 0.6, -7.2), 0.24, 12)
	# Essuie-glaces, antennes, tubes de Pitot.
	for side: float in [-1.0, 1.0]:
		_box(&"dark", Vector3(side * 0.45, 2.62, -7.1), Vector3(0.03, 0.03, 0.5))
		# Tube de Pitot sur le flanc du nez (sous le champ du pilote) : mât
		# planté dans la coque, tube vers l'avant.
		_cylinder(&"metal", Vector3(side * 0.62, 1.72, -7.5), Vector3(side * 0.8, 1.7, -7.65), 0.02, 6)
		_cylinder(&"metal", Vector3(side * 0.8, 1.7, -7.65), Vector3(side * 0.82, 1.7, -8.05), 0.018, 6)
	for at: Vector3 in [Vector3(0, 3.42, -3.0), Vector3(0, 3.4, 5.8), Vector3(0, 0.58, -2.0), Vector3(0, 0.58, 2.6)]:
		var up := 1.0 if at.y > 1.0 else -1.0
		_box(&"dark", at + Vector3(0, up * 0.14, 0), Vector3(0.04, 0.28, 0.32))
	# Porte de l'équipage (avant droit) : contour, hublot ; hublots de soute.
	var door_z := CREW_DOOR_Z
	var face := HULL_HALF + 0.005
	for y: float in [0.95, 2.75]:
		_box(&"dark", Vector3(face, y, (door_z.x + door_z.y) * 0.5), Vector3(0.02, 0.04, door_z.y - door_z.x))
	for z: float in [door_z.x, door_z.y]:
		_box(&"dark", Vector3(face, 1.85, z), Vector3(0.02, 1.8, 0.04))
	for z: float in [-2.1, -0.4, 1.3]:
		_box(&"glass", Vector3(face, 2.3, z), Vector3(0.02, 0.32, 0.32))
	for z: float in [-3.4, -1.7, 0.0, 1.7]:
		_box(&"glass", Vector3(-face, 2.3, z), Vector3(0.02, 0.32, 0.32))


## Plafond de la soute et ses tubes : avec la coque, pour s'estomper avec
## elle quand un opérateur est à bord (on le voit et on le désigne d'en
## haut).
func _build_ceiling() -> void:
	var top := OSPREY_FLOOR + OSPREY_CABIN_HEIGHT
	var middle := (OSPREY_CABIN_FRONT + OSPREY_CABIN_BACK) * 0.5
	var length := OSPREY_CABIN_BACK - OSPREY_CABIN_FRONT
	_box(&"panel", Vector3(0, top + 0.02, middle + 1.2), Vector3(OSPREY_CABIN_HALF_WIDTH * 2.0, 0.04, length + 2.4))
	for side: float in [-1.0, 1.0]:
		_cylinder(&"metal", Vector3(side * 0.55, top - 0.08, OSPREY_CABIN_FRONT + 0.3), Vector3(side * 0.55, top - 0.08, OSPREY_CABIN_BACK), 0.03, 6)


## Soute : plancher à rails, sièges de toile rabattables le long des flancs,
## cloison du poste avec son passage, plafond et rangées de tubes.
func _build_interior() -> void:
	_build_cockpit()
	var front := OSPREY_CABIN_FRONT
	var back := OSPREY_CABIN_BACK
	var length := back - front
	var middle := (front + back) * 0.5
	var top := OSPREY_FLOOR + OSPREY_CABIN_HEIGHT
	var half := OSPREY_CABIN_HALF_WIDTH
	_box(&"walk", Vector3(0, OSPREY_FLOOR - 0.03, middle), Vector3(half * 2.0, 0.06, length))
	for x: float in [-0.5, 0.5]:
		_box(&"metal", Vector3(x, OSPREY_FLOOR + 0.005, middle), Vector3(0.08, 0.01, length))
	# Cloison du poste, passage au milieu.
	for side: float in [-1.0, 1.0]:
		_box(&"dark", Vector3(side * (half + 0.3) * 0.5, (OSPREY_FLOOR + top) * 0.5, front), Vector3(half - 0.3, top - OSPREY_FLOOR, 0.06))
	_box(&"dark", Vector3(0, top - 0.2, front), Vector3(0.6, 0.4, 0.06))
	for side: float in [-1.0, 1.0]:
		_box(&"panel", Vector3(side * (half + 0.03), (OSPREY_FLOOR + top) * 0.5, middle), Vector3(0.06, top - OSPREY_FLOOR, length))
		# Sièges : assise et dossier de toile, montants.
		var seats_from := front + (1.1 if side > 0.0 else 0.4)
		var seats := back - 0.4 - seats_from
		_box(&"seat", Vector3(side * (half - SEAT_DEPTH * 0.5 - 0.01), OSPREY_FLOOR + 0.43, seats_from + seats * 0.5), Vector3(SEAT_DEPTH, 0.05, seats))
		_box(&"seat", Vector3(side * (half - 0.03), OSPREY_FLOOR + 0.82, seats_from + seats * 0.5), Vector3(0.04, 0.62, seats))
		var count := int(seats / 0.5)
		for k in count + 1:
			var z := seats_from + seats * k / maxf(count, 1)
			_box(&"metal", Vector3(side * (half - SEAT_DEPTH + 0.04), OSPREY_FLOOR + 0.21, z), Vector3(0.03, 0.42, 0.03))


## Rampe : plateau à nervures et bandes jaunes, sur sa charnière au bout du
## plancher ; la porte supérieure reste dans la queue.
func _build_ramp() -> void:
	ramp_pivot = Node3D.new()
	ramp_pivot.name = "RampPivot"
	ramp_pivot.position = Vector3(0, OSPREY_FLOOR, OSPREY_CABIN_BACK)
	ramp_pivot.rotation.x = ramp_open_angle
	add_child(ramp_pivot)
	var length := ramp_length()
	var half := OSPREY_RAMP_HALF_WIDTH
	_box(&"walk", Vector3(0, -0.03, length * 0.5), Vector3(half * 2.0, 0.06, length))
	_box(&"hull", Vector3(0, -RAMP_THICKNESS * 0.5 - 0.02, length * 0.5), Vector3(half * 2.0 + 0.2, RAMP_THICKNESS - 0.04, length))
	for k in 6:
		_box(&"metal", Vector3(0, 0.005, 0.3 + k * (length - 0.5) / 5.0), Vector3(half * 2.0 - 0.3, 0.012, 0.05))
	for side: float in [-1.0, 1.0]:
		_box(&"yellow", Vector3(side * (half - 0.08), 0.006, length * 0.5), Vector3(0.12, 0.012, length))
		_cylinder(&"metal", Vector3(side * (half + 0.05), -0.05, 0.0), Vector3(side * (half + 0.05), -0.05, 0.3), 0.05, 6)
	# Patins au bout de la rampe.
	_box(&"dark", Vector3(0, -0.06, length - 0.06), Vector3(half * 2.0, 0.08, 0.12))
	_commit("Ramp", ramp_pivot)


## Porte supérieure de la rampe : le dessous de la queue derrière la rampe
## (deux sections du fuselage), qui remonte dans la queue à l'ouverture.
func _build_upper_door() -> void:
	_upper_door = Node3D.new()
	_upper_door.name = "UpperDoor"
	add_child(_upper_door)
	var rings: Array[PackedVector3Array] = []
	for s: Array in [FUSELAGE[RAMP_SECTION + 1], FUSELAGE[RAMP_SECTION + 2]]:
		rings.append(section(s[0], s[1], s[2], s[3], s[4], s[5]))
	_loft(rings, func(_sec: int, segment: int) -> StringName:
		return &"hull" if RAMP_OPENING.has(segment) else &"")
	_faded.append(_commit("Panel", _upper_door))


## Porte d'équipage (avant droit), en deux parties comme la vraie : le haut
## (hublot) remonte dans la coque, le bas se rabat vers l'extérieur en
## marchepied ; l'embrasure ouverte est sombre.
func _build_crew_door() -> void:
	var z0 := CREW_DOOR_Z.x
	var z1 := CREW_DOOR_Z.y
	var middle := (z0 + z1) * 0.5
	var length := z1 - z0 - 0.06
	var face := HULL_HALF + 0.01
	_crew_gap = Node3D.new()
	_crew_gap.name = "CrewDoorway"
	add_child(_crew_gap)
	_box(&"dark", Vector3(face, (CREW_DOOR_Y.x + CREW_DOOR_Y.y) * 0.5, middle), Vector3(0.02, CREW_DOOR_Y.y - CREW_DOOR_Y.x - 0.06, length))
	_faded.append(_commit("Gap", _crew_gap))
	var split := (CREW_DOOR_Y.x + CREW_DOOR_Y.y) * 0.5
	_crew_upper = Node3D.new()
	_crew_upper.name = "CrewDoorUpper"
	add_child(_crew_upper)
	_box(&"hull", Vector3(face + 0.02, (split + CREW_DOOR_Y.y) * 0.5, middle), Vector3(0.04, CREW_DOOR_Y.y - split - 0.04, length))
	_box(&"glass", Vector3(face + 0.045, (split + CREW_DOOR_Y.y) * 0.5 + 0.05, middle), Vector3(0.02, 0.4, 0.42))
	_faded.append(_commit("Panel", _crew_upper))
	# Bas : charnière au seuil, marches sur la face intérieure (le dessus
	# une fois rabattu).
	_crew_lower = Node3D.new()
	_crew_lower.name = "CrewDoorLower"
	_crew_lower.position = Vector3(face + 0.02, CREW_DOOR_Y.x + 0.03, middle)
	add_child(_crew_lower)
	var tall := split - CREW_DOOR_Y.x - 0.04
	_box(&"hull", Vector3(0, tall * 0.5, 0), Vector3(0.04, tall, length))
	for k in 3:
		_box(&"walk", Vector3(-0.05, tall * (0.2 + 0.3 * k), 0), Vector3(0.06, 0.05, length - 0.12))
	for side: float in [-1.0, 1.0]:
		_cylinder(&"metal", Vector3(-0.03, 0.05, side * (length * 0.5 - 0.03)), Vector3(-0.03, tall, side * (length * 0.5 - 0.03)), 0.015, 5)
	_faded.append(_commit("Panel", _crew_lower))


## Portes : 0 ouvertes, 1 fermées (porte supérieure remontée dans la
## queue, porte d'équipage ouverte, marchepied rabattu).
func _pose_doors(closed: float) -> void:
	_doors_closed = closed
	var open := 1.0 - closed
	if _upper_door:
		_upper_door.position = Vector3(0, UPPER_DOOR_LIFT, -0.25) * open
	if _crew_upper:
		# D'abord rentré dans la coque, puis remonté derrière la paroi.
		_crew_upper.position = Vector3(-0.12 * clampf(open * 3.0, 0.0, 1.0), CREW_DOOR_LIFT * clampf(open * 1.5 - 0.5, 0.0, 1.0), 0)
		_crew_upper.visible = open < 0.4
	if _crew_lower:
		_crew_lower.rotation.z = -CREW_STEP_ANGLE * open
	if _crew_gap:
		_crew_gap.visible = open > 0.05


func set_ramp_closed(closed: bool, duration: float = 0.0) -> void:
	super.set_ramp_closed(closed, duration)
	if _door_tween:
		_door_tween.kill()
	if duration <= 0.0:
		_pose_doors(1.0 if closed else 0.0)
		return
	_door_tween = create_tween()
	_door_tween.tween_method(_pose_doors, _doors_closed, 1.0 if closed else 0.0, duration).set_trans(Tween.TRANS_SINE)


func crew_door_entry() -> Array[Vector3]:
	var middle := (CREW_DOOR_Z.x + CREW_DOOR_Z.y) * 0.5
	return [Vector3(HULL_HALF + 1.0, 0.0, middle), Vector3(0.25, OSPREY_FLOOR, middle + 0.25)]


## Train tricycle : jambes (pivot en haut), tiges d'amortisseur et roues
## jumelées (`_struts`, qui descendent de la course quand l'appareil quitte
## le sol), rentré vers l'avant dans le nez et les sponsons.
func _build_gear() -> void:
	var legs: Array[Vector3] = [NOSE_GEAR, MAIN_GEAR * Vector3(-1, 1, 1), MAIN_GEAR]
	for i in legs.size():
		var radius := NOSE_WHEEL if i == 0 else MAIN_WHEEL
		var pivot := Node3D.new()
		pivot.name = "Gear%d" % i
		pivot.position = legs[i]
		add_child(pivot)
		var axle := radius - legs[i].y
		_cylinder(&"metal", Vector3.ZERO, Vector3(0, axle * 0.45, 0), 0.1, 8)
		_box(&"dark", Vector3(0, -0.1, 0.15), Vector3(0.08, 0.2, 0.3))
		_commit("Leg", pivot)
		var strut := Node3D.new()
		strut.name = "Strut"
		pivot.add_child(strut)
		_cylinder(&"metal", Vector3(0, axle * 0.45, 0), Vector3(0, axle, 0), 0.07, 8)
		var spread := 0.18 if i == 0 else 0.22
		_cylinder(&"dark", Vector3(-spread + 0.04, axle, 0), Vector3(spread - 0.04, axle, 0), 0.05, 6)
		for side: float in [-1.0, 1.0]:
			var hub := Vector3(side * spread, axle, 0)
			_cylinder(&"tyre", hub - Vector3(0.09, 0, 0), hub + Vector3(0.09, 0, 0), radius, 14)
			_cylinder(&"metal", hub - Vector3(0.1, 0, 0), hub + Vector3(0.1, 0, 0), radius * 0.45, 10)
		_commit("Wheels", strut)
		_gear_pivots.append(pivot)
		_struts.append(strut)


## Nacelle de `side` sur son pivot (`nacelle_pivots`), avec son rotor.
func _build_tilt_nacelle(side: float) -> void:
	var pivot := Node3D.new()
	pivot.name = "Nacelle%s" % ("Right" if side > 0.0 else "Left")
	pivot.position = Vector3(side * NACELLE_X, PIVOT_Y, -WING_PIVOT_Z)
	_wing.add_child(pivot)
	nacelle_pivots.append(pivot)
	var rings: Array[PackedVector3Array] = []
	for r in NACELLE_RINGS:
		var ring_points := PackedVector3Array()
		for k in 16:
			var a := TAU * k / 16.0
			ring_points.append(Vector3(cos(a) * NACELLE_OVAL.x * r.y, r.x, sin(a) * NACELLE_OVAL.y * r.y + 0.08))
		rings.append(ring_points)
	_loft(rings, func(s: int, _i: int) -> StringName: return &"soot" if s == 0 else &"hull")
	# Entrée d'air et grilles (dessus en vol d'avion), échappement.
	_box(&"dark", Vector3(0, 0.85, NACELLE_OVAL.y * 0.84 + 0.06), Vector3(0.75, 0.7, 0.12))
	_box(&"panel", Vector3(0, 1.25, NACELLE_OVAL.y * 0.8 + 0.1), Vector3(0.8, 0.12, 0.14))
	for k in 4:
		_box(&"dark", Vector3(side * (NACELLE_OVAL.x * 0.82 + 0.02), -1.2 + k * 0.32, 0.1), Vector3(0.03, 0.18, 0.7))
	_cylinder(&"soot", Vector3(0, -2.35, 0.08), Vector3(0, -2.55, 0.08), 0.34, 12)
	# Charnière sur le bout d'aile.
	_cylinder(&"metal", Vector3(-side * 0.8, 0, 0), Vector3(-side * 0.6, 0, 0), 0.32, 12)
	_commit("Shell", pivot)
	_build_proprotor(pivot, side)


func _build_proprotor(pivot: Node3D, side: float) -> void:
	var rotor := Node3D.new()
	rotor.name = "Rotor"
	rotor.position = Vector3(0, HUB_AT, 0.08)
	pivot.add_child(rotor)
	rotors.append(rotor)
	rotor_turn.append(-side)
	# Moyeu, cône (spinner) et biellettes de pas.
	_cylinder(&"metal", Vector3(0, -0.2, 0), Vector3(0, 0.08, 0), 0.5, 14)
	var cone: Array[PackedVector3Array] = []
	for s: Vector2 in [Vector2(0.0, 0.6), Vector2(0.3, 0.54), Vector2(0.55, 0.38), Vector2(0.7, 0.17), Vector2(0.76, 0.03)]:
		var ring_points := PackedVector3Array()
		for k in 14:
			var a := TAU * k / 14.0
			ring_points.append(Vector3(cos(a) * s.y, s.x, sin(a) * s.y))
		cone.append(ring_points)
	_loft(cone, func(_s: int, _i: int) -> StringName: return &"panel")
	_commit("Hub", rotor)
	for b in blade_count:
		var blade := Node3D.new()
		blade.name = "Blade%d" % b
		blade.rotation.y = TAU * b / blade_count + (0.0 if side > 0.0 else PI / 3.0)
		blade.position.y = 0.0
		rotor.add_child(blade)
		_blades.append(blade)
		var rings: Array[PackedVector3Array] = []
		for s in BLADE:
			var pitch := deg_to_rad(s[2])
			# Bord d'attaque vers le sens de rotation (-Z de la pale si le
			# rotor tourne dans le sens direct vu du dessus).
			var turn := -side
			var chord_dir := Vector3(0, -sin(pitch), turn * cos(pitch))
			var thick_dir := Vector3(0, cos(pitch), turn * sin(pitch))
			var chord: float = s[1]
			rings.append(foil(Vector3(s[0], 0, 0) - chord_dir * chord * 0.3, chord_dir, thick_dir, chord, s[3]))
		_loft(rings, func(_s: int, _i: int) -> StringName: return &"blade")
		# Bout de pale jaune (repère de sécurité au sol).
		_box(&"yellow", Vector3(OSPREY_ROTOR_RADIUS - 0.12, 0, 0), Vector3(0.22, 0.04, 0.42))
		_commit("Mesh", blade)
	var disc := MeshInstance3D.new()
	disc.name = "Blur"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = OSPREY_ROTOR_RADIUS
	cylinder.bottom_radius = OSPREY_ROTOR_RADIUS
	cylinder.height = 0.02
	cylinder.radial_segments = 40
	disc.mesh = cylinder
	var blur := StandardMaterial3D.new()
	blur.albedo_color = Color(0.12, 0.12, 0.12, 0.18)
	blur.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blur.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blur.cull_mode = BaseMaterial3D.CULL_DISABLED
	disc.material_override = blur
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.visible = false
	rotor.add_child(disc)
	_blur_discs.append(disc)


## Canon de la porte d'équipage (à droite, vers l'avant et le travers) et
## canon de rampe (au fond de la soute, vers l'arrière, rampe abaissée).
func _build_door_gun() -> void:
	super._build_door_gun()
	gun_mounts[0]["station"] = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.45, OSPREY_FLOOR, door_gun_at.z + 0.2))
	# Bras du support, dans l'encadrement de la porte.
	_box(&"dark", door_gun_at + Vector3(-0.12, -0.3, 0.1), Vector3(0.22, 0.06, 0.06))
	_cylinder(&"metal", door_gun_at + Vector3(0, -0.12, 0), door_gun_at + Vector3(0, -0.32, 0), 0.04, 6)
	# Affût de rampe : colonne vissée au plancher, au bout de la soute.
	var at := Vector3(0, OSPREY_FLOOR + RAMP_GUN_HEIGHT, OSPREY_CABIN_BACK - 0.35)
	_cylinder(&"metal", Vector3(at.x, OSPREY_FLOOR, at.z), at - Vector3(0, 0.12, 0), 0.05, 8)
	_box(&"dark", Vector3(at.x, OSPREY_FLOOR + 0.02, at.z), Vector3(0.4, 0.04, 0.4))
	_commit("DoorGunMount")
	var ramp_gun := Node3D.new()
	ramp_gun.name = "RampGunPivot"
	ramp_gun.position = at
	ramp_gun.rotation.y = PI
	add_child(ramp_gun)
	_gun_mesh()
	_commit("RampGun", ramp_gun)
	gun_mounts.append({"pivot": ramp_gun, "muzzle": gun_muzzle, "side": Vector3.BACK,
		"station": Transform3D(Basis(Vector3.UP, PI), Vector3(0, OSPREY_FLOOR, at.z - 0.9)),
		"ramp": true, "name": "Canon de rampe", "detail": "feu à volonté vers l'arrière, rampe abaissée"})


## Feux de navigation (rouge à gauche, vert à droite, blanc en queue),
## anticollision rouges sur le dos et sous le ventre, stroboscope infrarouge.
func _build_lights() -> void:
	for side: float in [-1.0, 1.0]:
		# Bandes de formation, sur les flancs et les dérives.
		_box(&"green", Vector3(side * (HULL_HALF + 0.01), 3.05, -5.2), Vector3(0.01, 0.06, 0.6))
		_box(&"green", Vector3(side * (STAB_HALF + 0.08), 4.4, 8.3), Vector3(0.01, 0.6, 0.06))
	_box(&"white", Vector3(0, 3.22, 9.22), Vector3(0.12, 0.1, 0.06))
	_box(&"red", Vector3(0, 4.12, 1.2), Vector3(0.16, 0.1, 0.16))
	_box(&"red", Vector3(0, 0.54, 0.8), Vector3(0.16, 0.08, 0.16))
	_lights = _commit("Lights")
	# Feux de bout d'aile : sur l'aile, ils tournent avec elle.
	for side: float in [-1.0, 1.0]:
		_box(&"green" if side > 0.0 else &"red", Vector3(side * (WING_TIP_X + 0.37), PIVOT_Y + 0.12, -0.75), Vector3(0.08, 0.1, 0.14))
	_tip_lights = _commit("TipLights", _wing)
	_tip_lights.position = Vector3(0, 0, -WING_PIVOT_Z)
	ir_strobe = MeshInstance3D.new()
	ir_strobe.name = "IrStrobe"
	var bulb := BoxMesh.new()
	bulb.size = Vector3(0.3, 0.16, 0.3)
	ir_strobe.mesh = bulb
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color.WHITE
	ir_strobe.material_override = glow
	ir_strobe.position = Vector3(0, 4.15, 3.2)
	ir_strobe.visible = false
	add_child(ir_strobe)


## Numéro sur les dérives (faces extérieures) et à l'avant des flancs.
func _build_numbers() -> void:
	var spots: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		spots.append([Vector3(side * (STAB_HALF + 0.12), 4.55, 8.35), side * PI * 0.5, 0.004])
		spots.append([Vector3(side * (HULL_HALF + 0.02), 2.95, -4.7), side * PI * 0.5, 0.0028])
	for i in spots.size():
		var label := Label3D.new()
		label.name = "Number%d" % i
		label.text = tail_number
		label.font_size = 96
		label.outline_size = 0
		label.pixel_size = spots[i][2]
		label.modulate = Color(0.1, 0.1, 0.11)
		label.double_sided = false
		label.shaded = true
		label.position = spots[i][0]
		label.rotation.y = spots[i][1]
		add_child(label)


# --- Vol ---------------------------------------------------------------------

## Train sorti ou rentré d'un coup (appareil qui apparaît en vol).
func set_gear(down: bool) -> void:
	gear_goal = 1.0 if down else 0.0
	gear_out = gear_goal
	_pose_gear()


func attitude() -> Transform3D:
	return transform


func update_flight(velocity: Vector3, acceleration: Vector3, yaw_rate: float, height: float, delta: float) -> void:
	var forward := -velocity.z
	var push := -acceleration.z
	# Nacelles : couloir de conversion selon la vitesse, penchées par
	# l'accélération, cabrées au freinage ; à la vitesse réelle des vérins.
	# Trajet rapide commandé (`cruising`) : couloir ramené à l'échelle de
	# la carte, nacelles couchées à la vitesse de croisière.
	var corridor := _conversion(forward)
	if cruising:
		corridor = 90.0 * (1.0 - clampf(forward / (cruise_speed * CRUISE_CONVERTED), 0.0, 1.0))
	var goal := corridor - clampf(push * NACELLE_ACCEL, -7.5, 12.0)
	if height < 0.3:
		goal = 90.0
	nacelle_angle = move_toward(nacelle_angle, clampf(goal, 0.0, NACELLE_MAX), NACELLE_RATE * (CRUISE_NACELLE_RATE if cruising else 1.0) * delta)
	# Assiette : arrondi au freinage en mode hélicoptère, montée ou
	# descente en mode avion, roulis en virage. À plat au sol.
	var airplane := 1.0 - clampf(nacelle_angle / 90.0, 0.0, 1.0)
	var path := atan2(velocity.y, maxf(forward, 1.0)) if forward > 5.0 else 0.0
	var pitch := clampf(-push * FLARE_PITCH * (1.0 - airplane), PITCH_LIMITS.x, PITCH_LIMITS.y) + rad_to_deg(path) * airplane * 0.8 + 2.0 * airplane
	pitch += upset.x
	var roll := clampf(rad_to_deg(atan(velocity.length() * yaw_rate / 9.81)) + upset.y, -BANK_LIMIT, BANK_LIMIT)
	var free := clampf((height - 0.3) / 2.5, 0.0, 1.0)
	var blend := 1.0 - exp(-ATTITUDE_RATE * delta)
	_pitch = lerpf(_pitch, deg_to_rad(pitch) * free, blend)
	_roll = lerpf(_roll, deg_to_rad(roll) * free, blend)
	var turn := Basis.from_euler(Vector3(_pitch, 0.0, _roll))
	transform = ground_frame(height, delta) * rest_frame() * Transform3D(turn, ATTITUDE_CENTER - turn * ATTITUDE_CENTER)
	# Disques : en mode hélicoptère, ils devancent le fuselage (le cyclique
	# les incline d'abord) et reculent avec la vitesse (la pale qui avance
	# porte plus) ; en mode avion, l'écoulement est axial et ils restent
	# droits.
	var helicopter := clampf(nacelle_angle / 90.0, 0.0, 1.0)
	var lead := Vector2(deg_to_rad(pitch) * free - _pitch, deg_to_rad(roll) * free - _roll) * DISC_LEAD
	lead.x += clampf(forward, 0.0, 60.0) * DISC_BLOWBACK * free
	lead = (lead * helicopter).clamp(-Vector2.ONE * DISC_LIMIT, Vector2.ONE * DISC_LIMIT)
	_disc = _disc.lerp(lead, 1.0 - exp(-DISC_RATE * delta))
	# Train : rentré en vol d'avion, sorti à l'approche ; amortisseurs qui se
	# détendent dès que l'appareil quitte le sol.
	if gear_locked_up or (forward > GEAR_UP_SPEED and height > GEAR_UP_HEIGHT):
		gear_goal = 0.0
	elif forward < GEAR_DOWN_SPEED or height < GEAR_DOWN_HEIGHT:
		gear_goal = 1.0
	gear_out = move_toward(gear_out, gear_goal, delta / GEAR_TIME)
	_extension = clampf(height, 0.0, GEAR_STROKE)
	_pose_gear()


## Poste de pilotage (vu par la coque estompée) : plancher, deux sièges
## blindés côte à côte, planche de bord sous la casquette, console centrale.
func _build_cockpit() -> void:
	var front := -6.75
	var back := OSPREY_CABIN_FRONT
	_box(&"walk", Vector3(0, OSPREY_FLOOR - 0.03, (front + back) * 0.5), Vector3(1.7, 0.06, back - front))
	for side: float in [-1.0, 1.0]:
		_box(&"seat", Vector3(side * 0.5, OSPREY_FLOOR + 0.45, -5.45), Vector3(0.5, 0.12, 0.5))
		_box(&"dark", Vector3(side * 0.5, OSPREY_FLOOR + 0.9, -5.15), Vector3(0.52, 0.9, 0.12))
	_box(&"dark", Vector3(0, OSPREY_FLOOR + 0.75, -6.55), Vector3(1.6, 0.6, 0.15))
	_box(&"dark", Vector3(0, OSPREY_FLOOR + 1.08, -6.45), Vector3(1.6, 0.06, 0.35))
	_box(&"dark", Vector3(0, OSPREY_FLOOR + 0.35, -5.9), Vector3(0.3, 0.7, 0.9))
	_build_instruments()


## Planche de bord : quatre écrans multifonctions sous la casquette, deux
## écrans de navigation sur la console, compas de secours ; manches
## cycliques, leviers de poussée, palonniers ; panneau de plafond.
func _build_instruments() -> void:
	_materials[&"bezel"] = _plain(Color(0.2, 0.21, 0.22), 0.6, 0.3)
	var screen := _glow(Color(0.25, 0.75, 0.45))
	screen.emission_energy_multiplier = 1.1
	_materials[&"screen"] = screen
	var amber := _glow(Color(0.9, 0.6, 0.2))
	amber.emission_energy_multiplier = 0.9
	_materials[&"screen_amber"] = amber
	var sky := _glow(Color(0.2, 0.45, 0.85))
	sky.emission_energy_multiplier = 0.9
	_materials[&"screen_sky"] = sky
	var earth := _glow(Color(0.5, 0.3, 0.12))
	earth.emission_energy_multiplier = 0.8
	_materials[&"screen_earth"] = earth
	var white := _glow(Color(0.95, 0.95, 0.9))
	white.emission_energy_multiplier = 1.2
	_materials[&"screen_white"] = white
	var face := -6.47
	for x: float in [-0.62, -0.22, 0.22, 0.62]:
		var y := OSPREY_FLOOR + 0.78
		_box(&"bezel", Vector3(x, y, face), Vector3(0.27, 0.25, 0.012))
		if absf(x) > 0.5:
			# Écran de vol devant chaque pilote : horizon artificiel (ciel,
			# sol, ligne d'horizon, maquette), bandes de vitesse et d'altitude.
			_box(&"screen_sky", Vector3(x, y + 0.045, face + 0.008), Vector3(0.2, 0.09, 0.01))
			_box(&"screen_earth", Vector3(x, y - 0.045, face + 0.008), Vector3(0.2, 0.09, 0.01))
			_box(&"screen_white", Vector3(x, y, face + 0.012), Vector3(0.2, 0.006, 0.01))
			_box(&"screen_amber", Vector3(x, y - 0.005, face + 0.014), Vector3(0.06, 0.01, 0.01))
			for edge: float in [-1.0, 1.0]:
				_box(&"bezel", Vector3(x + edge * 0.08, y, face + 0.013), Vector3(0.035, 0.17, 0.01))
		else:
			# Carte mobile et pages de vol : fond sombre, tracés verts.
			_box(&"bezel", Vector3(x, y, face + 0.008), Vector3(0.2, 0.18, 0.01))
			for k in 4:
				_box(&"screen", Vector3(x - 0.04 + k * 0.025, y - 0.03 + k * 0.02, face + 0.012), Vector3(0.09, 0.006, 0.01))
			_box(&"screen_white", Vector3(x, y - 0.06, face + 0.012), Vector3(0.012, 0.025, 0.01))
			_box(&"screen", Vector3(x, y + 0.075, face + 0.012), Vector3(0.18, 0.012, 0.01))
		# Touches du pourtour.
		for k in 4:
			for edge: float in [-1.0, 1.0]:
				_box(&"panel", Vector3(x + edge * 0.122, OSPREY_FLOOR + 0.72 + k * 0.04, face + 0.01), Vector3(0.015, 0.02, 0.01))
	# Bandeau d'alarmes et compas de secours sur la casquette.
	for k in 6:
		_box(&"screen_amber" if k == 2 else &"bezel", Vector3(-0.15 + k * 0.06, OSPREY_FLOOR + 1.0, face + 0.005), Vector3(0.045, 0.03, 0.01))
	_box(&"bezel", Vector3(0, OSPREY_FLOOR + 1.14, -6.42), Vector3(0.06, 0.05, 0.05))
	# Console : deux écrans de navigation inclinés, claviers.
	for z: float in [-6.15, -5.8]:
		_box(&"bezel", Vector3(0, OSPREY_FLOOR + 0.705, z), Vector3(0.24, 0.01, 0.22))
		_box(&"dark", Vector3(0, OSPREY_FLOOR + 0.711, z - 0.03), Vector3(0.18, 0.01, 0.1))
		for k in 3:
			_box(&"screen_amber", Vector3(-0.02 + k * 0.015, OSPREY_FLOOR + 0.716, z - 0.06 + k * 0.025), Vector3(0.11 - k * 0.02, 0.004, 0.006))
		for k in 3:
			_box(&"panel", Vector3(-0.06 + k * 0.06, OSPREY_FLOOR + 0.712, z + 0.07), Vector3(0.04, 0.012, 0.03))
	for side: float in [-1.0, 1.0]:
		var seat_x := side * 0.5
		# Manche cyclique entre les genoux.
		_cylinder(&"dark", Vector3(seat_x, OSPREY_FLOOR + 0.05, -5.85), Vector3(seat_x, OSPREY_FLOOR + 0.6, -5.8), 0.022, 6)
		_cylinder(&"bezel", Vector3(seat_x, OSPREY_FLOOR + 0.6, -5.8), Vector3(seat_x, OSPREY_FLOOR + 0.74, -5.79), 0.035, 6)
		# Levier de poussée (TCL) à gauche de chaque pilote.
		var lever_x := seat_x - 0.33
		_box(&"dark", Vector3(lever_x, OSPREY_FLOOR + 0.5, -5.5), Vector3(0.08, 0.1, 0.4))
		_cylinder(&"bezel", Vector3(lever_x, OSPREY_FLOOR + 0.55, -5.55), Vector3(lever_x, OSPREY_FLOOR + 0.8, -5.62), 0.03, 6)
		# Palonniers.
		for pedal: float in [-0.12, 0.12]:
			_box(&"bezel", Vector3(seat_x + pedal, OSPREY_FLOOR + 0.12, -6.3), Vector3(0.08, 0.16, 0.03))
	# Panneau de plafond.
	_box(&"dark", Vector3(0, OSPREY_FLOOR + 2.05, -5.7), Vector3(0.55, 0.05, 0.7))
	for k in 6:
		_box(&"screen_amber" if k % 3 == 0 else &"bezel", Vector3(-0.2 + (k % 3) * 0.2, OSPREY_FLOOR + 2.02, -5.9 + (k / 3) * 0.3), Vector3(0.12, 0.01, 0.08))


## Pilote et copilote, mécanicien navigant au canon de rampe.
func crew_points() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for side: float in [-1.0, 1.0]:
		out.append({"at": Transform3D(Basis.IDENTITY, Vector3(side * 0.5, OSPREY_FLOOR, -5.75)), "posture": SoldierModel.Posture.CROUCHED, "armed": false, "gun": -1})
	out.append({"at": Transform3D(Basis(Vector3.UP, PI), Vector3(0, OSPREY_FLOOR, OSPREY_CABIN_BACK - 1.1)), "posture": SoldierModel.Posture.STANDING, "armed": false, "gun": 1})
	return out


## Places sur les banquettes de toile des deux flancs, face au milieu, de
## l'avant vers la rampe : 0,65 m d'écart (deux opérateurs ne se chevauchent
## pas), dix à gauche, neuf à droite (la porte d'équipage).
func seat_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var half := OSPREY_CABIN_HALF_WIDTH
	for k in 10:
		for side: float in [-1.0, 1.0]:
			var z := OSPREY_CABIN_FRONT + (1.1 if side > 0.0 else 0.4) + 0.33 + k * SEAT_PITCH
			if z <= OSPREY_CABIN_BACK - 0.7:
				out.append(Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(side * (half - SEAT_INSET), OSPREY_FLOOR, z)))
	return out


func prepare_arrival(speed: float) -> void:
	reset_flight(_conversion(speed))
	set_gear(false)


## Remet l'assiette à plat, nacelles dressées (appareil posé ou replacé).
func reset_flight(angle: float = 90.0) -> void:
	_pitch = 0.0
	_roll = 0.0
	_disc = Vector2.ZERO
	ground_tilt = Vector2.ZERO
	transform = Transform3D.IDENTITY
	nacelle_angle = angle
	_extension = 0.0
	_pose_gear()


func _conversion(speed: float) -> float:
	if speed <= CONVERSION[0].x:
		return CONVERSION[0].y
	for i in range(1, CONVERSION.size()):
		if speed <= CONVERSION[i].x:
			var a := CONVERSION[i - 1]
			var b := CONVERSION[i]
			return lerpf(a.y, b.y, (speed - a.x) / (b.x - a.x))
	return CONVERSION[CONVERSION.size() - 1].y


func _pose_gear() -> void:
	for i in _gear_pivots.size():
		_gear_pivots[i].rotation.x = (1.0 - gear_out) * PI * 0.5
		_struts[i].position.y = -_extension * gear_out


func _process(delta: float) -> void:
	super._process(delta)
	if Engine.is_editor_hint():
		return
	# Pales relevées par la portance, rotors lancés.
	if stowed:
		return
	# En vol, chaque pale bat selon son azimut pour suivre le plan incliné
	# du disque (`_disc`), et le flou s'incline avec lui.
	var lift := clampf(rotor_speed / 5.0, 0.0, 1.0)
	var tilt := _disc * lift
	for blade in _blades:
		var rotor := blade.get_parent() as Node3D
		var along := (rotor.basis * blade.basis).x
		var flap := along.x * sin(tilt.y) - along.z * sin(tilt.x)
		blade.rotation.z = lift * CONING + flap
	for disc in _blur_discs:
		var rotor := disc.get_parent() as Node3D
		disc.basis = rotor.basis.inverse() * Basis.from_euler(Vector3(tilt.x, 0.0, tilt.y))


func fast_rope_hook() -> Vector3:
	return FAST_ROPE_HOOK

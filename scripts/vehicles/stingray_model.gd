@tool
class_name StingrayModel
extends TiltrotorModel
## KA-50 Stingray : drone d'attaque à deux soufflantes carénées, d'après les
## images de `CommandoAsset/vehicles/stingray`, construit en code et agrandi
## en transport de six opérateurs (environ 15 m de long, 12 m de large, 1 unité =
## 1 m) :
##
## - fuselage à six pans, nez en plaque hexagonale, sans vitrage ni pilote :
##   l'appareil vole seul. Il est élargi et rehaussé pour loger la soute, avec
##   une rampe arrière sous la queue ;
## - deux nacelles en goutte, penchées vers l'avant et l'extérieur, percées
##   d'une soufflante chacune ;
## - empennage en V, deux tuyères plates de part et d'autre de la queue ;
## - quatre paniers hexagonaux de sept roquettes sur leurs pylônes, un panier
##   rond sous le flanc droit ;
## - sous le nez, boule optronique et double Gatling orientable, tirée depuis
##   un pupitre au fond de la soute (`gun_mounts`) ;
## - deux patins sur jambes.
##
## Repère : l'avant vers -Z, posé au sol. En vol (`update_flight`), il penche
## tout entier pour avancer, comme le quadrirotor ; ses nacelles piquent avec la
## vitesse, sur leur attache. Effets (`_update_effects`) : flammes et lueur des
## tuyères selon la poussée, feux rouges clignotants, éclats blancs au bout des
## ailes, projecteurs d'atterrissage près du sol.

## Fuselage : [z, demi-largeur et hauteur du toit, de l'épaule, du ventre].
const HULL_RINGS: Array[Array] = [
	[Vector3(1.0, 3.05, -5.0), Vector3(1.5, 2.55, -5.3), Vector3(0.72, 1.35, -5.15)],
	[Vector3(1.05, 3.85, -3.5), Vector3(1.95, 2.85, -3.7), Vector3(1.5, 1.0, -3.9)],
	[Vector3(1.05, 3.9, 0.0), Vector3(2.0, 2.9, 0.0), Vector3(1.58, 1.0, 0.0)],
	[Vector3(1.0, 3.9, 2.4), Vector3(2.0, 2.9, 2.4), Vector3(1.58, 1.0, 2.4)],
	[Vector3(0.7, 3.95, 5.4), Vector3(1.45, 3.35, 5.4), Vector3(1.32, 3.0, 5.4)],
	[Vector3(0.38, 4.0, 7.6), Vector3(0.65, 3.75, 7.6), Vector3(0.42, 3.4, 7.6)],
]
## Section dont le ventre est ouvert (la rampe).
const RAMP_SECTION := 3
const HULL_HALF := 2.0
## Soute : plancher, de la cloison avant à la rampe, demi-largeur, plafond ;
## bout de la rampe abaissée.
const BAY_FLOOR := 1.2
const BAY_FRONT := -2.7
const BAY_BACK := 2.4
const BAY_HALF_WIDTH := 1.48
const BAY_CEILING := 3.6
const BAY_RAMP_END := 5.3
const BAY_RAMP_HALF := 1.28
const SEAT_X := 1.12
## Rangs serrés : on ne se faufile pas entre deux assis (on s'y coincerait).
const SEAT_ROWS: Array[float] = [-0.85, 0.05, 0.95]
## Nacelle droite (la gauche est symétrique) : centre de la soufflante, axe
## vers la pointe, roulis vers l'extérieur, longueurs avant et arrière,
## demi-largeur, rayon du conduit ; pointe qui plonge, talon ramené vers le
## fuselage (m).
const POD_CENTER := Vector3(4.25, 2.45, -3.6)
const POD_AXIS := Vector3(0.3, -0.32, -0.9)
const POD_ROLL := 0.24
const POD_FRONT := 3.3
const POD_REAR := 3.5
const POD_HALF := 1.75
const FAN_RADIUS := 1.2
const POD_DROOP := 0.75
const POD_TUCK := 1.0
## Profil de la coque de nacelle, du bord du conduit (0) au bord extérieur (1).
const POD_PROFILE: Array[Vector2] = [
	Vector2(0.0, 0.3), Vector2(0.07, 0.42), Vector2(0.3, 0.55), Vector2(0.55, 0.53), Vector2(0.78, 0.41), Vector2(0.93, 0.22), Vector2(1.0, 0.0),
	Vector2(0.93, -0.24), Vector2(0.78, -0.44), Vector2(0.55, -0.56), Vector2(0.3, -0.56), Vector2(0.07, -0.46), Vector2(0.0, -0.34),
]
## Bascule des nacelles vers l'avant : articulation (côté droit), part de la
## conversion du quadrirotor (`quad_tilt`).
const POD_HINGE := Vector3(2.2, 3.1, -1.0)
const POD_TILT_SHARE := 0.32
const POD_SEGMENTS := 40
const FAN_BLADES := 11
## Paniers de roquettes : x des deux paniers d'un côté, hauteur, avant,
## arrière, rayon.
const LAUNCHER_X: Array[float] = [3.05, 4.35]
const LAUNCHER_Y := 4.15
const LAUNCHER_Z := Vector2(-1.2, 0.7)
const LAUNCHER_RADIUS := 0.55
## Tourelle ventrale : pivot, écart des deux canons, bouche.
const TURRET := Vector3(0, 0.85, -4.75)
const BARREL_X := 0.2
const BARREL_END := -1.5
## Patins : x, de z à z ; tuyères.
const SKID_X := 3.2
const SKID_Z := Vector2(-3.4, 1.7)
const JET := Vector3(2.15, 2.6, 4.0)

## Flamme d'une tuyère : longueur au ralenti et à pleine poussée (m).
const FLAME := Vector2(0.4, 3.4)
## Feux rouges (période et éclat, s), éclats blancs doubles, projecteurs :
## place, énergie, hauteur où ils s'éteignent (m).
const BEACONS: Array[Vector3] = [Vector3(0, 4.12, 7.3), Vector3(0, 0.92, 0.6)]
const BEACON_PERIOD := 1.2
const BEACON_FLASH := 0.16
const STROBES: Array[Vector3] = [Vector3(-5.4, 6.27, 7.8), Vector3(5.4, 6.27, 7.8)]
const STROBE_PERIOD := 1.5
const STROBE_FLASH := 0.07
const LANDING_LIGHTS: Array[Vector3] = [Vector3(-0.75, 1.1, -4.7), Vector3(0.75, 1.1, -4.7)]
const LANDING_ENERGY := 6.0
const LANDING_HEIGHT := 28.0

const STINGRAY_COLORS := {
	Livery.OLIVE: Color(0.29, 0.33, 0.19),
	Livery.GREY: Color(0.27, 0.29, 0.3),
	Livery.WINTER: Color(0.75, 0.76, 0.78),
	Livery.ENEMY: Color(0.5, 0.43, 0.31),
}

var _pod_x: Vector3
var _pod_y: Vector3
var _pod_z: Vector3
var _jet_material: StandardMaterial3D
var _jet: float = 0.0
var _pods: Array[Node3D] = []
var _flames: Array[Node3D] = []
var _heats: Array[OmniLight3D] = []
var _beacons: Array[Node3D] = []
var _strobes: Array[Node3D] = []
var _spots: Array[SpotLight3D] = []
var _lights_on: bool = true
var _height: float = 0.0
var _clock: float = 0.0


func _init() -> void:
	game_scale = 1.0
	tail_number = "50"
	floor_height = BAY_FLOOR
	cabin_front = BAY_FRONT
	cabin_back = BAY_BACK
	cabin_half_width = BAY_HALF_WIDTH
	cabin_ceiling = BAY_CEILING
	ramp_end = BAY_RAMP_END
	ramp_half_width = BAY_RAMP_HALF
	ramp_rail = 0.4
	ramp_open_angle = atan2(BAY_FLOOR, BAY_RAMP_END - BAY_BACK)
	# Relevée, elle ferme le ventre de la queue, de la soute au bout.
	var belly: Vector3 = HULL_RINGS[RAMP_SECTION + 1][2]
	ramp_closed_angle = -atan2(belly.y - BAY_FLOOR, belly.z - BAY_BACK)
	ramp_closed_length = Vector2(belly.y - BAY_FLOOR, belly.z - BAY_BACK).length() / ramp_length()
	aim_point = Vector3(0, 2.4, -0.5)
	sling_hooks = [Vector3(0, 0.9, -1.8), Vector3(0, 0.9, 1.6)]
	fuel_tank = Vector3(2.05, 2.0, 1.2)
	# Trois appuis (`Tiltrotor`) : talons des patins, milieu de leurs pointes.
	wheel_points = [Vector3(-SKID_X, 0, SKID_Z.y), Vector3(SKID_X, 0, SKID_Z.y), Vector3(0, 0, SKID_Z.x)]
	slope_limit = 5.0
	footprint = [Vector3(0, 0, -6.4), Vector3(0, 0, 6.5), Vector3(-5.3, 0, -4.0), Vector3(5.3, 0, -4.0), Vector3(-SKID_X, 0, SKID_Z.y), Vector3(SKID_X, 0, SKID_Z.y)]
	carries_vehicle = false
	realistic_flight = true
	fire_passes = 2
	cruise_speed = 36.0
	tour_speed = 32.0
	fits_hold = true
	spin_up_time = 3.5
	spin_down_time = 4.5
	hover_time = 5.0
	liftoff_height = 4.0
	liftoff_time = 2.8
	liftoff_hold = 0.8
	departure_accel = 4.0
	departure_climb = 0.8
	departure_time = 10.0
	arrival_distance = 200.0
	arrival_height = 30.0
	arrival_speed = 28.0
	final_time = 5.0
	downwash_radius = 10.0
	crash_spin = 2.0
	crash_roll = 20.0
	crash_rotor = 0.3
	crash_time = 3.0
	crash_rest_roll = 8.0
	_pod_z = POD_AXIS.normalized()
	_pod_x = _pod_z.cross(Vector3.UP).normalized().rotated(_pod_z, POD_ROLL)
	_pod_y = _pod_x.cross(_pod_z)


func _livery_color() -> Color:
	return STINGRAY_COLORS[livery]


## Six places, trois de chaque côté, dos à la paroi.
func seat_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for z in SEAT_ROWS:
		for side: float in [-1.0, 1.0]:
			out.append(Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(side * SEAT_X, BAY_FLOOR, z)))
	return out


## Drone : personne aux commandes.
func crew_points() -> Array[Dictionary]:
	return []


func collision_boxes() -> Dictionary:
	var length := BAY_BACK - BAY_FRONT
	var hull: Array[AABB] = [
		# Nez, toit, queue.
		AABB(Vector3(-1.85, 0.0, -5.3), Vector3(3.7, 3.7, BAY_FRONT + 5.3)),
		AABB(Vector3(-HULL_HALF, BAY_CEILING + 0.05, BAY_FRONT), Vector3(HULL_HALF * 2.0, 0.25, length)),
		AABB(Vector3(-1.4, 3.3, BAY_BACK), Vector3(2.8, 0.65, 7.8 - BAY_BACK)),
	]
	for side: float in [-1.0, 1.0]:
		# Pavé donné pour le côté droit, reporté à gauche.
		var add := func(from: Vector3, to: Vector3) -> void:
			hull.append(AABB(Vector3(from.x if side > 0.0 else -to.x, from.y, from.z), to - from))
		add.call(Vector3(BAY_HALF_WIDTH, BAY_FLOOR, BAY_FRONT), Vector3(HULL_HALF, BAY_CEILING + 0.3, BAY_BACK))
		# Tuyère, nacelle (du talon à la pointe), patin et ses jambes.
		add.call(Vector3(1.7, 2.2, 1.6), Vector3(2.6, 3.0, JET.z))
		# Jupes de la queue, de part et d'autre du haut de la rampe.
		add.call(Vector3(BAY_RAMP_HALF + 0.05, 0.9, BAY_BACK), Vector3(1.75, 2.6, BAY_BACK + 0.7))
		add.call(Vector3(BAY_RAMP_HALF + 0.05, 1.4, BAY_BACK + 0.7), Vector3(1.65, 2.9, BAY_BACK + 1.5))
		add.call(Vector3(2.0, 2.2, -2.2), Vector3(3.9, 3.7, -0.4))
		add.call(Vector3(2.4, 1.1, -5.0), Vector3(5.8, 3.3, -2.2))
		add.call(Vector3(3.5, 0.5, -6.8), Vector3(5.8, 2.4, -5.0))
		add.call(Vector3(SKID_X - 0.2, 0.0, SKID_Z.x), Vector3(SKID_X + 0.2, 1.0, SKID_Z.y))
		# Paniers de roquettes, aile de l'empennage.
		add.call(Vector3(2.45, 3.55, LAUNCHER_Z.x), Vector3(4.95, 4.9, LAUNCHER_Z.y))
		add.call(Vector3(0.5, 4.0, 5.2), Vector3(2.8, 5.2, 7.6))
		add.call(Vector3(2.8, 5.0, 6.4), Vector3(5.2, 6.4, 8.4))
	var floor_boxes: Array[AABB] = [AABB(Vector3(-HULL_HALF, 0.0, BAY_FRONT), Vector3(HULL_HALF * 2.0, BAY_FLOOR, length))]
	return {"hull": hull, "floor": floor_boxes}


## Roquettes : les quatre paniers ; canons : la double Gatling.
func fire_points() -> Dictionary:
	var rockets: Array[Vector3] = []
	var cannons: Array[Vector3] = []
	for x in LAUNCHER_X:
		for side: float in [1.0, -1.0]:
			rockets.append(Vector3(side * x, LAUNCHER_Y, LAUNCHER_Z.x - 0.3))
	for side: float in [1.0, -1.0]:
		cannons.append(TURRET + Vector3(side * BARREL_X, -0.12, BARREL_END))
	return {"rockets": rockets, "cannons": cannons}


func _make_materials() -> void:
	super._make_materials()
	_materials[&"metal"] = _plain(Color(0.33, 0.33, 0.32), 0.45, 0.7)
	_materials[&"gun"] = _plain(Color(0.09, 0.09, 0.1), 0.45, 0.6)
	_materials[&"brass"] = _plain(Color(0.78, 0.58, 0.24), 0.35, 0.7)
	_materials[&"orange"] = _plain(Color(0.75, 0.33, 0.08), 0.7, 0.1)
	_materials[&"duct"] = _plain(Color(0.06, 0.06, 0.065), 0.7, 0.3)
	_jet_material = _glow(Color(1.0, 0.42, 0.12))
	_jet_material.emission_energy_multiplier = 0.0
	_jet_material.albedo_color = Color(0.08, 0.06, 0.05)
	_materials[&"jet"] = _jet_material


func _build() -> void:
	_build_shell()
	_build_shoulders()
	_build_tail_unit()
	_build_ceiling()
	_body = _commit("Body")
	_build_bay()
	_commit("Interior")
	_build_ramp()
	for side: float in [1.0, -1.0]:
		_build_pod(side)
	_build_launchers()
	_build_belly()
	_build_skids()
	_build_door_gun()
	_build_lights()
	_build_markings()


# --- Fuselage ------------------------------------------------------------------

func _hull_ring(index: int) -> PackedVector3Array:
	var ring := HULL_RINGS[index]
	var points := PackedVector3Array()
	for p: Vector3 in ring:
		points.append(p)
	for k in [2, 1, 0]:
		points.append((ring[k] as Vector3) * Vector3(-1, 1, 1))
	return points


## Coque à six pans : 0 et 3 côtés du toit et du bas, 2 le ventre, 5 le toit.
func _build_shell() -> void:
	var rings: Array[PackedVector3Array] = []
	for index in HULL_RINGS.size():
		rings.append(_hull_ring(index))
	_loft(rings, func(sec: int, segment: int) -> StringName:
		return &"" if sec == RAMP_SECTION and segment == 2 else &"hull")
	# Joints de tôle et boulons : nez, dos, flancs.
	for sec: int in [1, 2, 3]:
		var ring := rings[sec]
		for segment: int in [0, 1, 3, 4, 5]:
			_cylinder(&"panel", ring[segment], ring[(segment + 1) % 6], 0.025, 4)
	var nose := rings[0]
	for i in 6:
		_cylinder(&"panel", nose[i], nose[(i + 1) % 6], 0.035, 5)
	_cylinder(&"panel", nose[1], nose[4], 0.02, 4)
	for x: float in [-1.0, 1.0]:
		for at: Vector3 in [Vector3(0.88, 2.88, -5.12), Vector3(1.27, 2.62, -5.3), Vector3(1.2, 2.4, -5.3), Vector3(0.7, 1.55, -5.2)]:
			_cylinder(&"metal", at * Vector3(x, 1, 1), at * Vector3(x, 1, 1) + Vector3(0, 0, -0.03), 0.04, 6)
		for z: float in [-2.6, -1.3, 1.2, 3.6]:
			_box(&"panel", Vector3(x * 0.45, 3.91, z), Vector3(0.4, 0.03, 0.55))
	# Trappe et prise d'air du dos, champignon de liaison, antenne.
	_box(&"dark", Vector3(0, 3.92, 0.5), Vector3(0.5, 0.05, 0.4))
	_cylinder(&"metal", Vector3(0.35, 3.8, -2.9), Vector3(0.35, 4.2, -2.9), 0.09, 10)
	_cylinder(&"metal", Vector3(0.35, 4.2, -2.9), Vector3(0.35, 4.32, -2.9), 0.3, 16)
	_cylinder(&"dark", Vector3(-0.3, 3.8, -2.3), Vector3(-0.3, 4.05, -2.3), 0.09, 8)
	_cylinder(&"dark", Vector3(-0.3, 4.05, -2.3), Vector3(-0.3, 5.4, -2.3), 0.022, 6)


## Sous les épaules, la mécanique apparente : blocs, vérins, durites orange,
## et l'attache des nacelles.
func _build_shoulders() -> void:
	for side: float in [-1.0, 1.0]:
		var m := Vector3(side, 1, 1)
		_box(&"dark", Vector3(1.92, 2.1, -2.6) * m, Vector3(0.5, 0.9, 1.6))
		_box(&"metal", Vector3(2.10, 1.85, -1.5) * m, Vector3(0.35, 0.5, 0.7))
		_box(&"hull", Vector3(2.05, 2.75, -1.2) * m, Vector3(0.55, 0.55, 1.9))
		for k in 3:
			var z := -3.3 + k * 0.55
			_cylinder(&"metal", Vector3(1.75, 1.75, z) * m, Vector3(2.65, 2.45, z + 0.15) * m, 0.06, 6)
			_cylinder(&"orange", Vector3(1.80, 2.35, z + 0.2) * m, Vector3(2.60, 2.75, z + 0.35) * m, 0.03, 5)
		_cylinder(&"gun", Vector3(2.15, 1.6, -3.4) * m, Vector3(2.15, 1.6, -2.2) * m, 0.16, 8)
		_box(&"dark", Vector3(1.85, 1.9, 0.5) * m, Vector3(0.3, 0.45, 1.9))
		for k in 4:
			_box(&"metal", Vector3(2.02, 1.9, -0.2 + k * 0.45) * m, Vector3(0.06, 0.35, 0.1))
		# Triangles d'avertissement des flancs.
		_triangle(Vector3(1.57, 3.42, -2.7) * m, Vector3(0.0, 0.0, 1.0), Vector3(-0.69 * side, 0.72, 0.0), 0.42)


## Queue : empennage en V, tuyères plates grillagées, moyeu arrière.
func _build_tail_unit() -> void:
	for side: float in [-1.0, 1.0]:
		var m := Vector3(side, 1, 1)
		var span := Vector3(5.0, 2.35, 2.2)
		var thick := Vector3(-2.35, 5.0, 0.0).normalized() * m
		var rings: Array[PackedVector3Array] = []
		for k: Array in [[0.0, 1.75], [0.5, 1.45], [0.94, 1.15], [1.0, 0.85]]:
			rings.append(OspreyModel.foil((Vector3(0.4, 3.9, 4.9) + span * float(k[0])) * m, Vector3.BACK, thick, k[1], 0.11))
		_loft(rings, func(_s: int, segment: int) -> StringName: return &"panel" if OspreyModel._is_trailing(segment) else &"hull")
		_cylinder(&"dark", Vector3(0.45, 3.85, 5.2) * m, Vector3(0.75, 4.1, 5.4) * m, 0.2, 10)
		# Tuyère : caisson, lèvre, volets, fond incandescent.
		_box(&"hull", Vector3(JET.x, JET.y, 2.7) * m, Vector3(0.8, 0.72, 2.2))
		_box(&"metal", JET * m + Vector3(0, 0, -0.12), Vector3(0.92, 0.84, 0.16))
		_box(&"jet", JET * m, Vector3(0.7, 0.6, 0.1))
		for k in 5:
			_box(&"dark", JET * m + Vector3(0, -0.24 + k * 0.12, 0.05), Vector3(0.72, 0.035, 0.12))
		_box(&"duct", Vector3(JET.x, JET.y + 0.02, 1.58) * m, Vector3(0.66, 0.56, 0.06))
	_cylinder(&"dark", Vector3(0, 3.72, 7.55), Vector3(0, 3.72, 7.8), 0.32, 14)
	_cylinder(&"metal", Vector3(0, 3.72, 7.8), Vector3(0, 3.72, 7.86), 0.2, 14)


## Plafond et parois de la soute : ils s'estompent avec la coque.
func _build_ceiling() -> void:
	var middle := (BAY_FRONT + BAY_BACK) * 0.5
	var length := BAY_BACK - BAY_FRONT
	_box(&"panel", Vector3(0, BAY_CEILING + 0.03, middle), Vector3(2.0, 0.05, length))
	for side: float in [-1.0, 1.0]:
		_box(&"panel", Vector3(side * (BAY_HALF_WIDTH + 0.03), 2.0, middle), Vector3(0.05, 1.6, length))
		_box(&"white", Vector3(side * 0.6, BAY_CEILING - 0.02, middle), Vector3(0.08, 0.04, length * 0.8))
	_box(&"dark", Vector3(0, 2.35, BAY_FRONT), Vector3(BAY_HALF_WIDTH * 2.0, 2.3, 0.06))


## Soute : plancher, six sièges à harnais, pupitre de tir à l'avant.
func _build_bay() -> void:
	var middle := (BAY_FRONT + BAY_BACK) * 0.5
	_box(&"floor", Vector3(0, BAY_FLOOR - 0.03, middle), Vector3(BAY_HALF_WIDTH * 2.0, 0.06, BAY_BACK - BAY_FRONT))
	for z in SEAT_ROWS:
		for side: float in [-1.0, 1.0]:
			_box(&"seat", Vector3(side * 1.25, BAY_FLOOR + 0.42, z), Vector3(0.42, 0.08, 0.6))
			_box(&"seat", Vector3(side * 1.42, BAY_FLOOR + 0.85, z), Vector3(0.08, 0.8, 0.6))
			_box(&"dark", Vector3(side * 1.28, BAY_FLOOR + 0.2, z), Vector3(0.08, 0.4, 0.5))
			for dz: float in [-0.14, 0.14]:
				_box(&"yellow", Vector3(side * 1.37, BAY_FLOOR + 0.85, z + dz), Vector3(0.02, 0.7, 0.05))
	_box(&"dark", Vector3(0, BAY_FLOOR + 0.5, BAY_FRONT + 0.22), Vector3(1.1, 1.0, 0.35))
	_box(&"green", Vector3(0, BAY_FLOOR + 1.25, BAY_FRONT + 0.1), Vector3(0.7, 0.4, 0.04))
	_box(&"gun", Vector3(0, BAY_FLOOR + 1.05, BAY_FRONT + 0.4), Vector3(0.3, 0.05, 0.12))


func _build_ramp() -> void:
	ramp_pivot = Node3D.new()
	ramp_pivot.name = "RampPivot"
	ramp_pivot.position = Vector3(0, BAY_FLOOR, BAY_BACK)
	ramp_pivot.rotation.x = ramp_open_angle
	add_child(ramp_pivot)
	var length := ramp_length()
	_box(&"floor", Vector3(0, -0.04, length * 0.5), Vector3(BAY_RAMP_HALF * 2.0, 0.06, length))
	_box(&"hull", Vector3(0, -0.1, length * 0.5), Vector3(BAY_RAMP_HALF * 2.0, 0.06, length))
	for side: float in [-1.0, 1.0]:
		_box(&"yellow", Vector3(side * (BAY_RAMP_HALF - 0.1), -0.005, length * 0.5), Vector3(0.12, 0.01, length))
		_box(&"hull", Vector3(side * (BAY_RAMP_HALF + 0.05), 0.15, length * 0.5 - 0.12), Vector3(0.08, 0.4, length - 0.25))
	for k in 6:
		_box(&"dark", Vector3(0, 0.0, 0.35 + k * 0.45), Vector3(2.1, 0.02, 0.06))
	_commit("Ramp", ramp_pivot)


# --- Nacelles --------------------------------------------------------------------

## Point de la nacelle droite : `p` vers la pointe, `q` vers l'extérieur, `h`
## au-dessus de son plan.
func _pod(p: float, q: float, h: float) -> Vector3:
	var bend := -POD_DROOP * pow(maxf(p, 0.0) / POD_FRONT, 2.0)
	var tuck := -POD_TUCK * pow(maxf(-p, 0.0) / POD_REAR, 2.0)
	return POD_CENTER + _pod_z * p + _pod_x * (q + tuck) + _pod_y * (h + bend)


## Point de la coque : angle autour de la soufflante, étape du profil.
func _pod_shell(angle: float, step: Vector2) -> Vector3:
	var c := cos(angle)
	var s := sin(angle)
	var reach := POD_FRONT if c > 0.0 else POD_REAR
	# Bord en goutte : pincé aux deux bouts.
	var edge := Vector2(reach * c, POD_HALF * s * (1.0 - 0.22 * c * c))
	var at := (Vector2(c, s) * FAN_RADIUS).lerp(edge, step.x)
	var slim := 1.0 - 0.3 * absf(c) * step.x
	return _pod(at.x, at.y, step.y * slim)


func _build_pod(side: float) -> void:
	var m := Vector3(side, 1, 1)
	var holder := Node3D.new()
	holder.name = "Pod%s" % ("Right" if side > 0.0 else "Left")
	add_child(holder)
	_pods.append(holder)
	# Coque lisse (normales adoucies), à la différence du fuselage.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_materials[&"hull"])
	for i in POD_SEGMENTS:
		var a := TAU * i / POD_SEGMENTS
		var b := TAU * (i + 1) / POD_SEGMENTS
		for k in POD_PROFILE.size() - 1:
			var quad: Array[Vector3] = [_pod_shell(a, POD_PROFILE[k]), _pod_shell(b, POD_PROFILE[k]), _pod_shell(b, POD_PROFILE[k + 1]), _pod_shell(a, POD_PROFILE[k + 1])]
			var order: Array[int] = [0, 1, 2, 0, 2, 3]
			if side < 0.0:
				order.reverse()
			for index in order:
				tool.add_vertex(quad[index] * m)
	tool.index()
	tool.generate_normals()
	var shell := MeshInstance3D.new()
	shell.name = "Shell"
	shell.mesh = tool.commit()
	holder.add_child(shell)
	_faded.append(shell)
	# Conduit, croisillon et moteur ; carter strié dessous.
	var hub := POD_CENTER * m
	var up := _pod_y * m
	for i in POD_SEGMENTS:
		var a := TAU * i / POD_SEGMENTS
		var b := TAU * (i + 1) / POD_SEGMENTS
		var top := POD_PROFILE[0]
		var low := POD_PROFILE[POD_PROFILE.size() - 1]
		# Vu de l'intérieur : la face regarde l'axe.
		var outside := hub + (_pod_shell(a, top) * m - hub) * 3.0
		_quad(&"duct", _pod_shell(a, top) * m, _pod_shell(b, top) * m, _pod_shell(b, low) * m, _pod_shell(a, low) * m, outside)
	for k in 4:
		var r := FAN_RADIUS * (0.98 - k * 0.1)
		_cylinder(&"dark" if k % 2 == 0 else &"gun", hub - up * (0.36 + k * 0.13), hub - up * (0.5 + k * 0.13), r, 24)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		_cylinder(&"metal", hub - up * 0.2, _pod(cos(a) * FAN_RADIUS, sin(a) * FAN_RADIUS, -0.2) * m, 0.05, 6)
	# Triangles d'avertissement autour de la soufflante.
	for at: Vector2 in [Vector2(1.75, 0.45), Vector2(-1.6, 0.35)]:
		_triangle(_pod(at.x, at.y, 0.6) * m, _pod_z * m, _pod_x * m, 0.26)
	_faded.append(_commit("Duct", holder))
	# Soufflante, dans le repère de la nacelle : son axe est celui du conduit.
	var mount := Node3D.new()
	mount.name = "Fan"
	mount.transform = Transform3D(Basis(up.cross(_pod_z * m).normalized(), up, _pod_z * m), hub + up * 0.08)
	holder.add_child(mount)
	var rotor := Node3D.new()
	rotor.name = "Rotor"
	mount.add_child(rotor)
	rotors.append(rotor)
	rotor_turn.append(side * 2.0)
	_cylinder(&"metal", Vector3(0, -0.12, 0), Vector3(0, 0.16, 0), 0.26, 16)
	_cylinder(&"dark", Vector3(0, 0.16, 0), Vector3(0, 0.26, 0), 0.17, 14)
	_cylinder(&"metal", Vector3(0, 0.26, 0), Vector3(0, 0.32, 0), 0.1, 12)
	_faded.append(_commit("Hub", rotor))
	for k in FAN_BLADES:
		var blade := Node3D.new()
		blade.name = "Blade%d" % k
		blade.rotation.y = TAU * k / FAN_BLADES
		rotor.add_child(blade)
		var rings: Array[PackedVector3Array] = []
		for s: Array in [[0.22, 0.24, 0.75], [0.7, 0.32, 0.5], [FAN_RADIUS - 0.05, 0.36, 0.32]]:
			var pitch: float = float(s[2]) * side
			var along := Vector3(0, -sin(pitch), cos(pitch))
			rings.append(OspreyModel.foil(Vector3(s[0], 0, 0) - along * float(s[1]) * 0.5, along, Vector3(0, cos(pitch), sin(pitch)), s[1], 0.1))
		_loft(rings, func(_s: int, _i: int) -> StringName: return &"gun")
		_faded.append(_commit("Mesh", blade))
	var disc := MeshInstance3D.new()
	disc.name = "Blur"
	var plate := CylinderMesh.new()
	plate.top_radius = FAN_RADIUS - 0.03
	plate.bottom_radius = FAN_RADIUS - 0.03
	plate.height = 0.02
	disc.mesh = plate
	var blur := StandardMaterial3D.new()
	blur.albedo_color = Color(0.1, 0.1, 0.11, 0.45)
	blur.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blur.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material_override = blur
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.visible = false
	rotor.add_child(disc)
	_blur_discs.append(disc)


## Triangle jaune d'avertissement, dans le plan (`u`, `v`).
func _triangle(at: Vector3, u: Vector3, v: Vector3, size: float) -> void:
	var a := at + v * size * 0.6
	var b := at - v * size * 0.4 + u * size * 0.55
	var c := at - v * size * 0.4 - u * size * 0.55
	for inside: Vector3 in [at + u.cross(v), at - u.cross(v)]:
		_tri(&"yellow", a, b, c, inside)


# --- Armement ------------------------------------------------------------------

## Paniers hexagonaux de sept roquettes, sous un capot tenu à l'épaule.
func _build_launchers() -> void:
	for side: float in [-1.0, 1.0]:
		var m := Vector3(side, 1, 1)
		var mid := (LAUNCHER_Z.x + LAUNCHER_Z.y) * 0.5
		var cover := LAUNCHER_Y + LAUNCHER_RADIUS + 0.17
		_box(&"hull", Vector3(3.65, cover, mid) * m, Vector3(2.7, 0.12, 1.5))
		_box(&"hull", Vector3(5.05, cover - 0.1, mid) * m, Vector3(0.12, 0.3, 1.5))
		_box(&"hull", Vector3(2.25, LAUNCHER_Y + 0.2, mid) * m, Vector3(0.16, 1.1, 1.3))
		_box(&"dark", Vector3(1.85, 3.7, mid) * m, Vector3(0.9, 0.35, 0.9))
		_cylinder(&"metal", Vector3(1.70, 3.35, mid - 0.5) * m, Vector3(2.25, 4.4, mid - 0.5) * m, 0.07, 8)
		for x in LAUNCHER_X:
			_box(&"dark", Vector3(x, cover - 0.12, mid) * m, Vector3(0.35, 0.16, 1.0))
			_rocket_pod(Vector3(x, LAUNCHER_Y, LAUNCHER_Z.x) * m, LAUNCHER_Z.y - LAUNCHER_Z.x, LAUNCHER_RADIUS, 6)
	# Panier rond sous le flanc droit, frette jaune.
	_rocket_pod(Vector3(2.4, 1.2, -3.1), 1.7, 0.34, 14)
	_cylinder(&"yellow", Vector3(2.4, 1.2, -3.0), Vector3(2.4, 1.2, -2.85), 0.35, 14)
	_box(&"dark", Vector3(2.25, 1.6, -2.3), Vector3(0.2, 0.35, 0.6))
	_faded.append(_commit("Launchers"))


## Panier de roquettes à `sides` pans : `at` est le centre de sa face avant.
func _rocket_pod(at: Vector3, length: float, radius: float, sides: int) -> void:
	_cylinder(&"hull", at, at + Vector3(0, 0, length), radius, sides)
	_cylinder(&"panel", at + Vector3(0, 0, length * 0.62), at + Vector3(0, 0, length * 0.7), radius * 1.05, sides)
	_cylinder(&"dark", at + Vector3(0, 0, length), at + Vector3(0, 0, length + 0.12), radius * 0.7, 12)
	_cylinder(&"gun", at + Vector3(0, 0, -0.015), at, radius * 0.9, sides)
	for k in 7:
		var a := TAU * k / 6.0
		var offset := Vector3.ZERO if k == 6 else Vector3(cos(a), sin(a), 0) * radius * 0.58
		var tip := at + offset
		_cylinder(&"brass", tip + Vector3(0, 0, -0.1 * radius / 0.55), tip, radius * 0.19, 10)
		var cone: Array[PackedVector3Array] = []
		for s: Vector2 in [Vector2(-0.1, 0.18), Vector2(-0.24, 0.11), Vector2(-0.32, 0.02)]:
			var ring := PackedVector3Array()
			for j in 10:
				var b := TAU * j / 10.0
				ring.append(tip + Vector3(cos(b) * s.y * radius, sin(b) * s.y * radius, s.x * radius / 0.55))
			cone.append(ring)
		_loft(cone, func(_s: int, _i: int) -> StringName: return &"brass")


## Sous le nez : boule optronique et durites d'alimentation du canon.
func _build_belly() -> void:
	_box(&"dark", Vector3(0, 1.0, -4.1), Vector3(1.1, 0.5, 1.5))
	_box(&"metal", Vector3(0, 1.22, -4.75), Vector3(0.8, 0.3, 0.7))
	_box(&"hull", Vector3(0, 1.12, -5.08), Vector3(0.56, 0.52, 0.42))
	for lens: Array in [[Vector3(-0.13, 1.2, -5.3), 0.12], [Vector3(0.13, 1.23, -5.3), 0.08], [Vector3(0.1, 1.02, -5.3), 0.08]]:
		_cylinder(&"gun", lens[0], (lens[0] as Vector3) + Vector3(0, 0, -0.05), (lens[1] as float) + 0.025, 14)
		_cylinder(&"glass", lens[0], (lens[0] as Vector3) + Vector3(0, 0, -0.06), lens[1], 14)
	# Goulotte annelée, du flanc gauche au canon.
	var from := Vector3(-0.3, 0.72, -4.5)
	var out := Vector3(-1.35, 0.45, -4.7)
	var to := Vector3(-1.1, 1.5, -3.7)
	var last := from
	for k in range(1, 15):
		var t := k / 14.0
		var at := from.lerp(out, t).lerp(out.lerp(to, t), t)
		_cylinder(&"gun", last, last.lerp(at, 0.7), 0.13, 10)
		_cylinder(&"dark", last.lerp(at, 0.6), at, 0.1, 10)
		last = at
	_faded.append(_commit("Belly"))


## Double Gatling sous le nez (`door_gun`), tirée depuis le pupitre de soute.
func _build_door_gun() -> void:
	door_gun_at = TURRET
	gun_muzzle = Vector3(0, -0.12, BARREL_END)
	door_gun = Node3D.new()
	door_gun.name = "TurretPivot"
	door_gun.position = TURRET
	add_child(door_gun)
	_cylinder(&"metal", Vector3(0, -0.05, 0), Vector3(0, 0.25, 0), 0.2, 12)
	_box(&"hull", Vector3(0, -0.08, 0.05), Vector3(0.75, 0.3, 0.5))
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * BARREL_X, -0.12, 0)
		_cylinder(&"gun", at + Vector3(0, 0, 0.35), at + Vector3(0, 0, -0.45), 0.15, 12)
		for k in 6:
			var a := TAU * k / 6.0
			var offset := Vector3(cos(a), sin(a), 0) * 0.075
			_cylinder(&"gun", at + offset + Vector3(0, 0, -0.4), at + offset + Vector3(0, 0, BARREL_END), 0.028, 6)
		for z: float in [-0.75, -1.4]:
			_cylinder(&"metal", at + Vector3(0, 0, z), at + Vector3(0, 0, z - 0.07), 0.125, 12)
	_faded.append(_commit("Turret", door_gun))
	gun_mounts.append({"pivot": door_gun, "muzzle": gun_muzzle, "side": Vector3(0, 0, -1),
		"station": Transform3D(Basis.IDENTITY, Vector3(0, BAY_FLOOR, BAY_FRONT + 0.8)),
		"ramp": false, "name": "Tourelle ventrale",
		"detail": "double Gatling, feu à volonté vers l'avant, depuis le pupitre de soute (bruyant)"})


func _build_skids() -> void:
	for side: float in [-1.0, 1.0]:
		var m := Vector3(side, 1, 1)
		_box(&"metal", Vector3(SKID_X, 0.05, (SKID_Z.x + SKID_Z.y) * 0.5) * m, Vector3(0.42, 0.1, SKID_Z.y - SKID_Z.x))
		_box(&"gun", Vector3(SKID_X, 0.12, (SKID_Z.x + SKID_Z.y) * 0.5) * m, Vector3(0.2, 0.06, 3.4))
		for z: float in [SKID_Z.x, SKID_Z.y]:
			var outward := signf(z)
			var tip := Vector3(SKID_X, 0.32, z + outward * 0.5) * m
			var heel := Vector3(SKID_X, 0.05, z) * m
			var rings: Array[PackedVector3Array] = []
			for at: Vector3 in [heel, tip]:
				rings.append(PackedVector3Array([at + Vector3(-0.21, 0.05, 0), at + Vector3(0.21, 0.05, 0), at + Vector3(0.21, -0.05, 0), at + Vector3(-0.21, -0.05, 0)]))
			_loft(rings, func(_s: int, _i: int) -> StringName: return &"metal")
		# Jambe avant sous la nacelle, jambe arrière sous l'épaule.
		for leg: Array in [[Vector3(SKID_X, 0.12, -2.5), Vector3(3.45, 2.0, -2.9)], [Vector3(SKID_X, 0.12, 0.7), Vector3(1.85, 1.8, 0.4)]]:
			var foot: Vector3 = leg[0]
			var head: Vector3 = leg[1]
			_cylinder(&"metal", foot * m, head * m, 0.07, 8)
			_cylinder(&"gun", foot.lerp(head, 0.4) * m, head * m, 0.12, 10)
			_cylinder(&"metal", (foot + Vector3(0, 0, 0.7)) * m, foot.lerp(head, 0.45) * m, 0.05, 6)
			_box(&"dark", (foot + Vector3(0, 0.08, 0)) * m, Vector3(0.3, 0.2, 0.35))
	_faded.append(_commit("Skids"))


# --- Feux, marquages, vol --------------------------------------------------------

func _build_lights() -> void:
	for side: float in [-1.0, 1.0]:
		var m := Vector3(side, 1, 1)
		# Feu de position, sur la nacelle (il bascule avec elle).
		_box(&"green" if side > 0.0 else &"red", _pod(0.2, POD_HALF, 0.0) * m, Vector3(0.1, 0.1, 0.22))
		_pivot_lights.append(_commit("Lights", _pods[0 if side > 0.0 else 1]))
	# Bouts de l'empennage : après la boucle, sinon la pièce d'une nacelle
	# (`_commit`) les emporterait quand elle bascule.
	for side: float in [-1.0, 1.0]:
		_box(&"white", Vector3(side * 5.35, 6.25, 7.8), Vector3(0.12, 0.08, 0.3))
	_lights = _commit("Lights")
	_build_effects()
	ir_strobe = MeshInstance3D.new()
	ir_strobe.name = "IrStrobe"
	var bulb := BoxMesh.new()
	bulb.size = Vector3(0.3, 0.16, 0.3)
	ir_strobe.mesh = bulb
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color.WHITE
	ir_strobe.material_override = glow
	ir_strobe.position = Vector3(0, 4.05, 2.0)
	ir_strobe.visible = false
	add_child(ir_strobe)


## « KA-50 STINGRAY » sur la plaque du nez et les flancs, numéro sur la queue.
func _build_markings() -> void:
	var lower: Vector3 = HULL_RINGS[0][2]
	var upper: Vector3 = HULL_RINGS[0][1]
	var lean := atan2(lower.z - upper.z, upper.y - lower.y)
	for line: Array in [["KA-50", 2.2, 0.0050], ["STINGRAY", 1.88, 0.0024]]:
		var z := remap(line[1], lower.y, upper.y, lower.z, upper.z) - 0.02
		_label(line[0], Vector3(0, line[1], z), Vector3(-lean, PI, 0), line[2])
	for side: float in [-1.0, 1.0]:
		# Flanc sous l'épaule, incliné vers le bas.
		var flank := Vector3(side * 1.94, 2.52, 0.9)
		_label("KA-50", flank, Vector3(0.23, side * PI * 0.5, 0), 0.0044)
		_label("STINGRAY", flank + Vector3(-side * 0.075, -0.32, 0), Vector3(0.23, side * PI * 0.5, 0), 0.0022)
	# Numéro sur le dos de la queue.
	_label(tail_number, Vector3(0, 3.98, 4.4), Vector3(-PI * 0.5, 0, 0), 0.005)


func _label(text: String, at: Vector3, turn: Vector3, pixel: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.outline_size = 0
	label.pixel_size = pixel
	label.modulate = Color(0.9, 0.9, 0.86)
	label.double_sided = false
	label.shaded = true
	label.position = at
	label.rotation = turn
	add_child(label)


# --- Effets --------------------------------------------------------------------

func _build_effects() -> void:
	for side: float in [1.0, -1.0]:
		var at := JET * Vector3(side, 1, 1) + Vector3(0, 0, 0.1)
		_flames.append(_flame(at))
		var heat := OmniLight3D.new()
		heat.light_color = Color(1.0, 0.55, 0.2)
		heat.omni_range = 7.0
		heat.position = at + Vector3(0, 0, 1.0)
		heat.visible = false
		add_child(heat)
		_heats.append(heat)
	for at in BEACONS:
		_beacons.append(_lamp(at, Color(1.0, 0.08, 0.05), 12.0))
	for at in STROBES:
		_strobes.append(_lamp(at, Color(0.9, 0.95, 1.0), 16.0))
	for at in LANDING_LIGHTS:
		var spot := SpotLight3D.new()
		spot.light_color = Color(1.0, 0.96, 0.86)
		spot.spot_range = 45.0
		spot.spot_angle = 30.0
		spot.light_energy = 0.0
		spot.visible = false
		spot.position = at
		spot.rotation.x = deg_to_rad(-62.0)
		add_child(spot)
		_spots.append(spot)


## Flamme plate d'une tuyère, pointe vers +Z : cœur clair, gaine orange ; sa
## longueur est l'échelle en Z.
func _flame(at: Vector3) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Flame"
	holder.position = at
	holder.visible = false
	add_child(holder)
	for layer: Array in [[0.34, 1.0, Color(1.0, 0.42, 0.1, 0.5)], [0.2, 0.6, Color(1.0, 0.85, 0.55, 0.7)]]:
		var cone := CylinderMesh.new()
		cone.top_radius = layer[0]
		cone.bottom_radius = 0.03
		cone.height = layer[1]
		cone.radial_segments = 16
		cone.cap_top = false
		cone.cap_bottom = false
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.albedo_color = layer[2]
		var mesh := MeshInstance3D.new()
		mesh.mesh = cone
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, float(layer[1]) * 0.5))
		holder.add_child(mesh)
	return holder


## Feu clignotant : petite sphère vive et sa lueur.
func _lamp(at: Vector3, color: Color, reach: float) -> Node3D:
	var lamp := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.11
	ball.height = 0.22
	ball.radial_segments = 10
	ball.rings = 5
	var material := _glow(color)
	material.emission_energy_multiplier = 6.0
	ball.material = material
	lamp.mesh = ball
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.position = at
	lamp.visible = false
	add_child(lamp)
	var light := OmniLight3D.new()
	light.light_color = color
	light.omni_range = reach
	light.light_energy = 2.0
	lamp.add_child(light)
	return lamp


## Vol de nuit tous feux éteints : ni feux ni projecteurs.
func set_lights(on: bool) -> void:
	super.set_lights(on)
	_lights_on = on


func update_flight(velocity: Vector3, acceleration: Vector3, yaw_rate: float, height: float, delta: float) -> void:
	super.update_flight(velocity, acceleration, yaw_rate, height, delta)
	_height = height
	var push := clampf(-acceleration.z / departure_accel, 0.0, 1.0) * 0.6 + clampf(-velocity.z / tour_speed, 0.0, 1.0) * 0.5
	_jet = lerpf(_jet, minf(push, 1.0), 1.0 - exp(-3.0 * delta))


func _process(delta: float) -> void:
	super._process(delta)
	if not Engine.is_editor_hint() and _jet_material:
		_update_effects(delta)


func _update_effects(delta: float) -> void:
	_clock += delta
	for index in _pods.size():
		var hinge := POD_HINGE * Vector3(1.0 if index == 0 else -1.0, 1, 1)
		var turn := Basis(Vector3.RIGHT, -deg_to_rad(quad_tilt * POD_TILT_SHARE))
		_pods[index].transform = Transform3D(turn, hinge - turn * hinge)
	var spin := clampf(absf(rotor_speed) / 4.0, 0.0, 1.0)
	_jet_material.emission_energy_multiplier = spin * (0.8 + _jet * 5.0)
	for k in _flames.size():
		var flicker := 1.0 + 0.1 * sin(_clock * 31.0 + k * 1.7) + 0.07 * sin(_clock * 57.0 + k)
		var burning := spin > 0.5 and _jet > 0.04
		_flames[k].visible = burning
		_flames[k].scale = Vector3(1.0, 0.85, lerpf(FLAME.x, FLAME.y, _jet) * flicker)
		_heats[k].visible = burning
		_heats[k].light_energy = 2.5 * _jet * flicker
	var lit := spin > 0.05 and _lights_on
	for k in _beacons.size():
		_beacons[k].visible = lit and fmod(_clock + k * BEACON_PERIOD * 0.5, BEACON_PERIOD) < BEACON_FLASH
	var phase := fmod(_clock, STROBE_PERIOD)
	for strobe in _strobes:
		strobe.visible = lit and (phase < STROBE_FLASH or (phase > 0.2 and phase < 0.2 + STROBE_FLASH))
	var beam := LANDING_ENERGY if lit and _height < LANDING_HEIGHT else 0.0
	for spot in _spots:
		spot.light_energy = move_toward(spot.light_energy, beam, LANDING_ENERGY * delta)
		spot.visible = spot.light_energy > 0.01

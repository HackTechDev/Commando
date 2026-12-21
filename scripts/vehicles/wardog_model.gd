@tool
class_name WardogModel
extends HexapodModel
## Robot quadrupède de reconnaissance et d'attaque (`Wardog`), construit en
## code d'après les vues de face, de côté, de dessus et de trois quarts
## fournies : torse blindé vert olive à plaques chanfreinées, tête de
## capteurs au bout d'un cou articulé (caméras, bandeau lumineux), deux
## missiles à bandes jaunes le long des flancs, cadre porte-charge sur le
## dos avec une tourelle en caisson (`gun_pivot`), deux antennes fouets,
## flexibles noirs en boucle sur l'arrière ; quatre pattes de chien
## (épaule et hanche à gros vérins ronds, coude vers l'arrière, genou vers
## l'avant, jarret, pieds à quatre griffes).
##
## Hérite de `HexapodModel` sa marche (pieds plantés au sol, caisse qui suit
## le relief, foulée anticipée) avec ses propres réglages : trot, les pattes
## en diagonale (avant gauche et arrière droite, puis l'inverse) se lèvent
## ensemble. Les pattes sont résolues en cinématique inverse dans leur plan
## (l'épaule s'incline vers le pied) ; le dernier segment (paturon, canon du
## jarret) garde son inclinaison et le pied reste à plat.
##
## Avec un équipage, la tête balaie de gauche à droite (radar du `Hexapod`).
## Un missile tiré disparaît de son rail (`show_missiles`).
##
## Taille : le torse a celle du fuselage du Convertible (environ 20 m de
## long, 4,2 m de large, 3,5 m de haut) et contient les quatre places. Le
## robot est construit à petite échelle puis agrandi (`SIZE`, toutes les
## mesures ci-dessous sont avant agrandissement) ; le torse, ses missiles et
## son cadre sont en plus allongés (`STRETCH`, nœud `Hull`).
##
## Repère : l'avant vers -Z, posé au sol (y = 0) ; environ 24 m du nez de la
## tête à la croupe, 6,7 m de large aux missiles, 11 m au sommet de la
## tourelle.

## Agrandissement du modèle, allongement du torse.
const SIZE := 3.4
const STRETCH := 1.47
## Hauteur de l'axe du torse au repos.
const BODY_Y := 2.0
## Épaules et hanches (repère du torse) ; pieds au repos (repère du modèle).
const DOG_HIPS: Array[Vector3] = [
	Vector3(-0.6, -0.2, -1.4 * STRETCH), Vector3(0.6, -0.2, -1.4 * STRETCH),
	Vector3(-0.6, -0.1, 1.45 * STRETCH), Vector3(0.6, -0.1, 1.45 * STRETCH),
]
const DOG_FEET: Array[Vector3] = [
	Vector3(-0.68, 0.0, -1.4 * STRETCH - 0.5), Vector3(0.68, 0.0, -1.4 * STRETCH - 0.5),
	Vector3(-0.68, 0.0, 1.45 * STRETCH + 0.55), Vector3(0.68, 0.0, 1.45 * STRETCH + 0.55),
]
## Trot : diagonales.
const DIAGONALS: Array[Array] = [[0, 3], [1, 2]]
## Segments : bras et avant-bras, cuisse et jambe (m) ; dernier segment
## (paturon devant, canon du jarret derrière), sa longueur et son
## inclinaison vers l'arrière (rad) ; hauteur de la cheville au-dessus du sol.
const ARM := 0.82
const FOREARM := 0.76
const THIGH := 0.78
const SHIN := 0.8
const PASTERN := 0.3
const PASTERN_TILT := 0.17
const HOCK := 0.6
const HOCK_TILT := 0.35
const PAW_HEIGHT := 0.14
## Places de l'équipage, dans le torse : pilote, tireur, deux passagers.
const DOG_SEATS: Array[Vector3] = [
	Vector3(-0.25, 1.95, -0.6 * STRETCH), Vector3(0.25, 1.95, -0.6 * STRETCH),
	Vector3(-0.25, 1.95, 0.7 * STRETCH), Vector3(0.25, 1.95, 0.7 * STRETCH),
	Vector3(0.25, 1.95, 0.7 * STRETCH),
]
## Bouche de l'arme de la tourelle (repère de `gun_pivot`).
const LAUNCHER_MUZZLE := Vector3(0.0, 0.67, -0.85)
## Missiles : flanc (x), hauteur et nez (repère du torse), rayon, longueur.
const MISSILE_X := 0.8
const MISSILE_Y := 0.3
const MISSILE_NOSE := -2.35
const MISSILE_RADIUS := 0.17
const MISSILE_LENGTH := 3.1
## Balayage de la tête : amplitude (rad) et vitesse (rad/s).
const SCAN_ANGLE := 0.45
const SCAN_SPEED := 0.9

## Torse allongé (il porte le cadre, les rails et les missiles), tête (elle
## balaie), missiles (gauche, droite).
var hull: Node3D
var head: Node3D
var missile_nodes: Array[Node3D] = []

## Derniers segments et pieds de chaque patte.
var _lasts: Array[Node3D] = []
var _paws: Array[Node3D] = []
var _scan: float = 0.0


func _ready() -> void:
	scale = Vector3.ONE * SIZE
	rest_feet = DOG_FEET
	gait_groups = DIAGONALS
	rest_height = BODY_Y
	# Foulée (m, monde) à l'échelle du robot.
	step_trigger = 0.34 * SIZE
	lead = 0.45
	swing_slow = 0.75
	swing_fast = 0.45
	lift = 0.26 * SIZE
	bob_height = 0.05
	sway_width = 0.0
	pitch_span = DOG_FEET[2].z - DOG_FEET[0].z
	roll_span = 1.36
	wreck_height = 0.85
	# Le radar (la tête qui balaie) attend un équipage.
	radar_on = false
	_make_dog_materials()
	_build_dog()
	_rest_pose()


## Places dans le repère du véhicule (agrandies).
func seat_spots() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for seat in DOG_SEATS:
		spots.append(seat * SIZE)
	return spots


func gun_muzzle() -> Vector3:
	return LAUNCHER_MUZZLE


## Missiles encore sur leurs rails : le gauche part le premier.
func show_missiles(count: int) -> void:
	if missile_nodes.size() == 2:
		missile_nodes[0].visible = count >= 2
		missile_nodes[1].visible = count >= 1


## Tête : balaie avec un équipage (radar), revient dans l'axe sinon.
func _animate(delta: float) -> void:
	if head == null:
		return
	if radar_on:
		_scan += delta * SCAN_SPEED
		head.rotation.y = lerpf(head.rotation.y, sin(_scan) * SCAN_ANGLE, minf(1.0, delta * 4.0))
	else:
		head.rotation.y = lerpf(head.rotation.y, 0.0, minf(1.0, delta * 3.0))


# --- Construction ------------------------------------------------------------------

func _make_dog_materials() -> void:
	_materials[&"armor"] = _plain(Color(0.33, 0.37, 0.2), 0.78, 0.15)
	_materials[&"panel"] = _plain(Color(0.28, 0.32, 0.17), 0.82, 0.12)
	_materials[&"seam"] = _plain(Color(0.17, 0.19, 0.11), 0.85, 0.1)
	_materials[&"dark"] = _plain(Color(0.07, 0.07, 0.07), 0.6, 0.4)
	_materials[&"metal"] = _plain(Color(0.32, 0.33, 0.33), 0.35, 0.8)
	_materials[&"rubber"] = _plain(Color(0.05, 0.05, 0.05), 0.95, 0.0)
	_materials[&"missile"] = _plain(Color(0.36, 0.4, 0.22), 0.6, 0.2)
	_materials[&"stripe"] = _plain(Color(0.93, 0.76, 0.08), 0.55, 0.1)
	_materials[&"red"] = _glow(Color(0.95, 0.1, 0.05))
	_materials[&"lamp"] = _glow(Color(1.0, 0.93, 0.78))
	var glass := _plain(Color(0.3, 0.32, 0.3, 0.6), 0.05, 0.6)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materials[&"glass"] = glass
	var lens := _plain(Color(0.05, 0.07, 0.1), 0.05, 0.9)
	_materials[&"lens"] = lens


func _build_dog() -> void:
	body = Node3D.new()
	body.name = "Body"
	body.position = Vector3(0.0, BODY_Y, 0.0)
	add_child(body)
	hull = Node3D.new()
	hull.name = "Hull"
	hull.scale = Vector3(1.0, 1.0, STRETCH)
	body.add_child(hull)
	_build_torso()
	_build_back()
	_build_neck()
	_commit("Torso", hull)
	_build_head()
	_build_launcher()
	for side: float in [-1.0, 1.0]:
		_build_missile(side)
	for i in DOG_HIPS.size():
		_build_dog_leg(i)


## Torse : sections octogonales chanfreinées (poitrail profond, taille
## plus fine, croupe), ventre sombre ; plaques de flanc, grilles, feux.
func _build_torso() -> void:
	var sections: Array[Array] = [
		[-2.02, 0.42, -0.34, 0.2, 0.12, 0.14],
		[-1.75, 0.6, -0.6, 0.38, 0.16, 0.2],
		[-0.9, 0.62, -0.5, 0.42, 0.16, 0.18],
		[0.3, 0.55, -0.28, 0.4, 0.14, 0.12],
		[1.2, 0.6, -0.3, 0.42, 0.16, 0.14],
		[1.95, 0.55, -0.2, 0.36, 0.15, 0.1],
		[2.12, 0.42, -0.1, 0.26, 0.1, 0.08],
	]
	var rings: Array[PackedVector3Array] = []
	for s in sections:
		rings.append(ring(Vector3(0.0, 0.0, s[0]), Vector3.RIGHT, Vector3.UP, s[1], s[2], s[3], s[4], s[5]))
	_loft(rings, func(_section: int, facet: int) -> StringName: return &"dark" if facet == 3 else (&"panel" if facet == 7 else &"armor"))
	for side: float in [-1.0, 1.0]:
		# Grande plaque du flanc, plaque de la croupe, plaque du poitrail.
		_side_plate(&"panel", side, 0.63, [Vector2(-1.2, 0.26), Vector2(0.15, 0.3), Vector2(0.42, 0.06), Vector2(0.28, -0.22), Vector2(-0.85, -0.38), Vector2(-1.3, -0.1)])
		_side_plate(&"panel", side, 0.62, [Vector2(0.75, 0.32), Vector2(1.72, 0.32), Vector2(1.92, 0.08), Vector2(1.6, -0.22), Vector2(0.92, -0.24), Vector2(0.62, 0.02)])
		_side_plate(&"armor", side, 0.6, [Vector2(-1.95, 0.12), Vector2(-1.55, 0.3), Vector2(-1.38, -0.05), Vector2(-1.6, -0.5), Vector2(-1.9, -0.3)])
		# Joints de plaques.
		_box(&"seam", Vector3(side * 0.645, 0.0, -0.45), Vector3(0.01, 0.5, 0.02))
		_box(&"seam", Vector3(side * 0.625, 0.33, 0.5), Vector3(0.01, 0.02, 0.5))
		# Grille d'aération, sous la plaque du flanc.
		for k in 4:
			_box(&"dark", Vector3(side * 0.6, -0.18, 0.35 + k * 0.07), Vector3(0.02, 0.12, 0.035))
		# Feux arrière.
		_box(&"red", Vector3(side * 0.2, 0.06, 2.13), Vector3(0.1, 0.05, 0.02))
	_box(&"dark", Vector3(0.0, 0.08, 2.125), Vector3(0.26, 0.16, 0.02))


## Dos : plaque centrale sombre boulonnée, cadre porte-charge (longerons,
## montants, traverses, poignées), antennes fouets, flexibles en boucle.
func _build_back() -> void:
	_box(&"dark", Vector3(0.0, 0.43, -0.2), Vector3(0.5, 0.03, 1.5))
	for k in 3:
		_cylinder(&"metal", Vector3(0.0, 0.44, -0.75 + k * 0.55), Vector3(0.0, 0.47, -0.75 + k * 0.55), 0.04, 8)
	for side: float in [-1.0, 1.0]:
		_box(&"metal", Vector3(side * 0.45, 0.6, 0.1), Vector3(0.06, 0.06, 2.4))
		for z: float in [-1.0, 0.1, 1.2]:
			_box(&"dark", Vector3(side * 0.45, 0.5, z), Vector3(0.07, 0.16, 0.07))
		# Poignées aux bouts des longerons.
		for z: float in [-1.15, 1.35]:
			_box(&"metal", Vector3(side * 0.45, 0.7, z), Vector3(0.03, 0.14, 0.03))
			_box(&"metal", Vector3(side * 0.45, 0.76, z + (0.06 if z > 0.0 else -0.06)), Vector3(0.03, 0.03, 0.15))
	for z: float in [-1.0, 1.2]:
		_box(&"metal", Vector3(0.0, 0.6, z), Vector3(0.9, 0.05, 0.06))
	# Antennes : socle, ressort, fouet.
	for spot: Vector3 in [Vector3(0.3, 0.63, 0.55), Vector3(0.36, 0.63, 0.95)]:
		_box(&"dark", spot, Vector3(0.12, 0.06, 0.12))
		_cylinder(&"dark", spot, spot + Vector3(0.0, 0.2, 0.0), 0.045, 8)
		_cylinder(&"metal", spot + Vector3(0.0, 0.2, 0.0), spot + Vector3(0.0, 1.45, 0.0), 0.012, 5)
		_cylinder(&"dark", spot + Vector3(0.0, 1.43, 0.0), spot + Vector3(0.0, 1.47, 0.0), 0.025, 6)
	# Flexibles noirs en boucle sur la croupe (vue de dessus).
	var loop: Array[Vector3] = []
	for k in 9:
		var a := PI * k / 8.0
		loop.append(Vector3(-cos(a) * 0.28, 0.45, 1.55 + sin(a) * 0.3))
	loop.push_front(Vector3(-0.28, 0.45, 0.8))
	loop.append(Vector3(0.28, 0.45, 0.8))
	for k in loop.size() - 1:
		_cylinder(&"rubber", loop[k], loop[k + 1], 0.04, 6)


## Cou : bloc blindé incliné du poitrail à la tête, articulations rondes,
## flexibles, boîtier capteur noir devant l'épaule gauche.
func _build_neck() -> void:
	var low := Vector3(0.0, 0.2, -1.72)
	var high := Vector3(0.0, 0.86, -2.0)
	var a := ring(low, Vector3.RIGHT, Vector3.BACK, 0.25, -0.26, 0.2, 0.08, 0.08)
	var b := ring(high, Vector3.RIGHT, Vector3.BACK, 0.22, -0.2, 0.18, 0.07, 0.07)
	_loft([a, b] as Array[PackedVector3Array], func(_s: int, _f: int) -> StringName: return &"armor")
	for side: float in [-1.0, 1.0]:
		_cylinder(&"dark", low + Vector3(side * 0.2, 0.02, 0.05), low + Vector3(side * 0.34, 0.02, 0.05), 0.17, 12)
		_cylinder(&"metal", low + Vector3(side * 0.34, 0.02, 0.05), low + Vector3(side * 0.36, 0.02, 0.05), 0.08, 10)
		# Flexibles du cou.
		var hose: Array[Vector3] = [low + Vector3(side * 0.27, 0.1, 0.25), low + Vector3(side * 0.3, 0.4, 0.05), high + Vector3(side * 0.26, -0.15, 0.15), high + Vector3(side * 0.22, 0.05, 0.3)]
		for k in hose.size() - 1:
			_cylinder(&"rubber", hose[k], hose[k + 1], 0.035, 6)
	_box(&"dark", Vector3(-0.36, 0.12, -1.98), Vector3(0.22, 0.18, 0.2))
	_box(&"metal", Vector3(-0.36, 0.12, -2.085), Vector3(0.12, 0.08, 0.01))


## Tête de capteurs : long caisson en coin, capot arrière rabattu sur le
## cou, face sombre à trois objectifs sous un bandeau lumineux.
func _build_head() -> void:
	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, 0.92, -2.05 * STRETCH)
	body.add_child(head)
	var sections: Array[Array] = [
		[0.38, 0.2, -0.16, 0.22, 0.08, 0.06],
		[0.1, 0.28, -0.3, 0.34, 0.1, 0.1],
		[-0.55, 0.28, -0.26, 0.3, 0.1, 0.08],
		[-0.95, 0.27, -0.2, 0.2, 0.08, 0.06],
		[-1.0, 0.25, -0.17, 0.17, 0.06, 0.05],
	]
	var rings: Array[PackedVector3Array] = []
	for s in sections:
		rings.append(ring(Vector3(0.0, 0.0, s[0]), Vector3.RIGHT, Vector3.UP, s[1], s[2], s[3], s[4], s[5]))
	_loft(rings, func(_section: int, facet: int) -> StringName: return &"panel" if facet == 7 else &"armor")
	# Capot arrière, rabattu vers le cou.
	var cowl: Array[PackedVector3Array] = [
		ring(Vector3(0.0, 0.02, 0.3), Vector3.RIGHT, Vector3.UP, 0.24, -0.14, 0.2, 0.07, 0.05),
		ring(Vector3(0.0, -0.42, 0.66), Vector3.RIGHT, Vector3.UP, 0.22, -0.1, 0.12, 0.05, 0.04),
	]
	_loft(cowl, func(_s: int, _f: int) -> StringName: return &"armor")
	for side: float in [-1.0, 1.0]:
		_side_plate(&"panel", side, 0.285, [Vector2(-0.85, 0.2), Vector2(-0.1, 0.28), Vector2(0.05, 0.05), Vector2(-0.2, -0.18), Vector2(-0.8, -0.14)])
		_box(&"seam", Vector3(side * 0.29, 0.06, -0.4), Vector3(0.01, 0.3, 0.015))
	_box(&"seam", Vector3(0.0, 0.335, -0.2), Vector3(0.4, 0.01, 0.015))
	# Face : panneau sombre, objectifs, bandeau lumineux.
	_box(&"dark", Vector3(0.0, -0.02, -1.0), Vector3(0.42, 0.28, 0.04))
	for lens: Vector3 in [Vector3(-0.09, -0.07, 0.0), Vector3(0.09, -0.07, 0.0), Vector3(0.0, -0.13, 0.0)]:
		var radius := 0.065 if lens.y > -0.1 else 0.04
		_cylinder(&"metal", Vector3(lens.x, lens.y, -1.02), Vector3(lens.x, lens.y, -1.045), radius + 0.015, 12)
		_cylinder(&"lens", Vector3(lens.x, lens.y, -1.045), Vector3(lens.x, lens.y, -1.055), radius, 12)
	_box(&"lamp", Vector3(0.0, 0.07, -1.03), Vector3(0.24, 0.05, 0.02))
	_commit("Sensors", head)


## Tourelle en caisson sur un pied tournant, au milieu du dos : bras
## latéraux, couronne dentée, caisson chanfreiné à poignées et loquets,
## embrasure et canon courts à l'avant.
func _build_launcher() -> void:
	var ring_z := -0.25 * STRETCH
	_cylinder(&"dark", Vector3(0.0, 0.45, ring_z), Vector3(0.0, 0.64, ring_z), 0.22, 14)
	_cylinder(&"metal", Vector3(0.0, 0.62, ring_z), Vector3(0.0, 0.66, ring_z), 0.26, 14)
	_commit("LauncherRing", body)
	gun_pivot = Node3D.new()
	gun_pivot.name = "GunPivot"
	gun_pivot.position = Vector3(0.0, 0.64, ring_z)
	body.add_child(gun_pivot)
	_box(&"dark", Vector3(0.0, 0.2, 0.12), Vector3(0.18, 0.4, 0.18))
	for side: float in [-1.0, 1.0]:
		_box(&"panel", Vector3(side * 0.42, 0.38, 0.0), Vector3(0.06, 0.5, 0.22))
		_cylinder(&"dark", Vector3(side * 0.39, 0.62, 0.0), Vector3(side * 0.48, 0.62, 0.0), 0.15, 14)
		_cylinder(&"metal", Vector3(side * 0.48, 0.62, 0.0), Vector3(side * 0.5, 0.62, 0.0), 0.08, 10)
	_box(&"dark", Vector3(0.0, 0.08, 0.0), Vector3(0.9, 0.05, 0.2))
	var box: Array[PackedVector3Array] = [
		ring(Vector3(0.0, 0.72, 0.52), Vector3.RIGHT, Vector3.UP, 0.36, -0.36, 0.36, 0.07, 0.05),
		ring(Vector3(0.0, 0.72, -0.52), Vector3.RIGHT, Vector3.UP, 0.36, -0.36, 0.36, 0.07, 0.05),
	]
	_loft(box, func(_s: int, facet: int) -> StringName: return &"panel" if facet == 7 else &"armor")
	# Nervures, poignées et loquets.
	for side: float in [-1.0, 1.0]:
		_box(&"seam", Vector3(side * 0.362, 0.72, 0.0), Vector3(0.01, 0.46, 0.85))
		_box(&"armor", Vector3(side * 0.37, 0.72, 0.0), Vector3(0.02, 0.38, 0.7))
		for z: float in [-0.3, 0.3]:
			_box(&"metal", Vector3(side * 0.39, 0.95, z), Vector3(0.03, 0.05, 0.08))
	for z: float in [-0.25, 0.25]:
		_box(&"metal", Vector3(-0.15, 1.11, z), Vector3(0.03, 0.06, 0.03))
		_box(&"metal", Vector3(0.15, 1.11, z), Vector3(0.03, 0.06, 0.03))
		_box(&"metal", Vector3(0.0, 1.14, z), Vector3(0.33, 0.025, 0.03))
	_box(&"dark", Vector3(0.0, 0.67, -0.525), Vector3(0.3, 0.2, 0.02))
	_cylinder(&"metal", Vector3(0.0, 0.67, -0.52), Vector3(0.0, 0.67, -0.85), 0.035, 8)
	_cylinder(&"dark", Vector3(0.0, 0.67, -0.77), Vector3(0.0, 0.67, -0.85), 0.05, 8)
	_commit("Launcher", gun_pivot)


## Missile le long du flanc `side` : corps à trois bandes jaunes, autodirecteur
## vitré, ailettes longues et empennage en croix, rail de lancement.
func _build_missile(side: float) -> void:
	_box(&"metal", Vector3(side * 0.68, MISSILE_Y, -0.75), Vector3(0.12, 0.08, 2.0))
	_box(&"dark", Vector3(side * 0.66, MISSILE_Y - 0.06, -0.75), Vector3(0.1, 0.05, 1.6))
	_commit("Rail%s" % ("L" if side < 0.0 else "R"), hull)
	var missile := Node3D.new()
	missile.name = "Missile%s" % ("L" if side < 0.0 else "R")
	missile.position = Vector3(side * MISSILE_X, MISSILE_Y, MISSILE_NOSE)
	hull.add_child(missile)
	var r := MISSILE_RADIUS
	var tail := MISSILE_LENGTH
	_cylinder(&"missile", Vector3(0.0, 0.0, 0.2), Vector3(0.0, 0.0, tail), r, 14)
	_cylinder(&"missile", Vector3(0.0, 0.0, 0.08), Vector3(0.0, 0.0, 0.2), r * 0.86, 14)
	_cylinder(&"metal", Vector3(0.0, 0.0, 0.04), Vector3(0.0, 0.0, 0.08), r * 0.7, 14)
	_cylinder(&"glass", Vector3(0.0, 0.0, -0.02), Vector3(0.0, 0.0, 0.04), r * 0.62, 14)
	_cylinder(&"lens", Vector3(0.0, 0.0, 0.02), Vector3(0.0, 0.0, 0.05), r * 0.3, 10)
	for z: float in [0.38, 1.55, 2.25]:
		_cylinder(&"stripe", Vector3(0.0, 0.0, z), Vector3(0.0, 0.0, z + 0.1), r + 0.004, 14)
	# Ailettes longues (à plat) et empennage en croix.
	_box(&"missile", Vector3(0.0, 0.0, 1.95), Vector3(r * 2.0 + 0.3, 0.015, 1.5))
	_box(&"missile", Vector3(0.0, 0.0, tail - 0.12), Vector3(r * 2.0 + 0.28, 0.015, 0.2))
	_box(&"missile", Vector3(0.0, 0.0, tail - 0.12), Vector3(0.015, r * 2.0 + 0.28, 0.2))
	_box(&"seam", Vector3(side * r * 0.98, 0.05, 1.0), Vector3(0.01, 0.08, 0.3))
	_commit("Body", missile)
	missile_nodes.append(missile)


## Patte `index` (0, 1 : avant ; 2, 3 : arrière) : épaule qui s'incline
## (axe Z), segments articulés (axe X), chacun le long de son -Y.
func _build_dog_leg(index: int) -> void:
	var front := index < 2
	var side := -1.0 if DOG_HIPS[index].x < 0.0 else 1.0
	var lengths := [ARM, FOREARM, PASTERN] if front else [THIGH, SHIN, HOCK]
	var hip := Node3D.new()
	hip.name = "Hip%d" % index
	hip.position = DOG_HIPS[index]
	body.add_child(hip)
	var upper := Node3D.new()
	upper.name = "Upper"
	hip.add_child(upper)
	# Gros vérin rond de l'épaule ou de la hanche, et plaque blindée.
	var radius := 0.24 if front else 0.3
	_cylinder(&"dark", Vector3(-0.24, 0.0, 0.0), Vector3(0.24, 0.0, 0.0), radius, 16)
	_cylinder(&"metal", Vector3(side * 0.24, 0.0, 0.0), Vector3(side * 0.27, 0.0, 0.0), radius * 0.45, 12)
	_cylinder(&"dark", Vector3(side * 0.27, 0.0, 0.0), Vector3(side * 0.285, 0.0, 0.0), radius * 0.2, 8)
	if front:
		_side_plate(&"armor", side, 0.1, [Vector2(-0.36, 0.22), Vector2(0.3, 0.28), Vector2(0.4, -0.12), Vector2(0.17, -0.58), Vector2(-0.2, -0.55), Vector2(-0.4, -0.12)], 0.16)
	else:
		_side_plate(&"armor", side, 0.1, [Vector2(-0.45, 0.32), Vector2(0.42, 0.3), Vector2(0.52, -0.02), Vector2(0.3, -0.55), Vector2(-0.18, -0.6), Vector2(-0.48, -0.22)], 0.16)
	_limb(&"armor", 0.05, lengths[0] - 0.08, 0.2, 0.17, 0.22 if front else 0.25, 0.17)
	_box(&"panel", Vector3(0.0, -lengths[0] * 0.55, -0.19 if front else 0.2), Vector3(0.3, lengths[0] * 0.55, 0.03))
	_commit("Upper", upper)
	var lower := Node3D.new()
	lower.name = "Lower"
	lower.position = Vector3(0.0, -lengths[0], 0.0)
	upper.add_child(lower)
	_joint(side, 0.17)
	_limb(&"armor", 0.06, lengths[1] - 0.06, 0.16, 0.13, 0.16, 0.13)
	# Vérin noir sur l'arrière (devant) ou l'avant (derrière) du segment.
	var back := 0.18 if front else -0.18
	_cylinder(&"dark", Vector3(0.0, -0.12, back), Vector3(0.0, -lengths[1] + 0.15, back * 0.7), 0.045, 8)
	_cylinder(&"metal", Vector3(0.0, -lengths[1] * 0.55, back * 0.85), Vector3(0.0, -lengths[1] + 0.12, back * 0.7), 0.025, 8)
	_box(&"panel", Vector3(0.0, -lengths[1] * 0.45, -back * 0.9), Vector3(0.24, lengths[1] * 0.5, 0.03))
	_commit("Lower", lower)
	var last := Node3D.new()
	last.name = "Last"
	last.position = Vector3(0.0, -lengths[1], 0.0)
	lower.add_child(last)
	_joint(side, 0.15)
	_limb(&"armor", 0.05, lengths[2], 0.13, 0.12, 0.13, 0.12)
	_commit("Last", last)
	var paw := Node3D.new()
	paw.name = "Paw"
	paw.position = Vector3(0.0, -lengths[2], 0.0)
	last.add_child(paw)
	_build_paw()
	_commit("Paw", paw)
	_coxae.append(hip)
	_femurs.append(upper)
	_tibias.append(lower)
	_lasts.append(last)
	_paws.append(paw)


## Articulation : disque noir (axe X) à chapeau métallique de chaque côté.
func _joint(side: float, radius: float) -> void:
	_cylinder(&"dark", Vector3(-0.2, 0.0, 0.0), Vector3(0.2, 0.0, 0.0), radius, 14)
	_cylinder(&"metal", Vector3(side * 0.2, 0.0, 0.0), Vector3(side * 0.22, 0.0, 0.0), radius * 0.5, 10)
	_cylinder(&"rubber", Vector3(-side * 0.2, 0.0, 0.0), Vector3(-side * 0.21, 0.0, 0.0), radius * 0.6, 10)


## Pied : semelle, talon et quatre doigts griffus vers l'avant.
func _build_paw() -> void:
	_box(&"armor", Vector3(0.0, -0.05, -0.05), Vector3(0.34, 0.09, 0.3))
	_box(&"rubber", Vector3(0.0, -0.11, 0.13), Vector3(0.18, 0.06, 0.12))
	for k in 4:
		var x := -0.135 + k * 0.09
		var reach := 0.0 if k == 0 or k == 3 else 0.04
		_box(&"armor", Vector3(x, -0.08, -0.25 - reach), Vector3(0.078, 0.09, 0.16))
		_box(&"panel", Vector3(x, -0.06, -0.34 - reach), Vector3(0.07, 0.07, 0.06))
		_box(&"dark", Vector3(x, -0.11, -0.38 - reach), Vector3(0.055, 0.055, 0.08))


## Segment de patte octogonal chanfreiné le long de -Y, de `start` à `end`
## (m sous l'articulation) ; demi-largeur (x) et demi-épaisseur (z) en haut
## et en bas.
func _limb(key: StringName, start: float, end: float, width_top: float, width_bottom: float, depth_top: float, depth_bottom: float) -> void:
	var rings: Array[PackedVector3Array] = [
		ring(Vector3(0.0, -start, 0.0), Vector3.RIGHT, Vector3.BACK, width_top, -depth_top, depth_top, depth_top * 0.35, depth_top * 0.35),
		ring(Vector3(0.0, -end, 0.0), Vector3.RIGHT, Vector3.BACK, width_bottom, -depth_bottom, depth_bottom, depth_bottom * 0.35, depth_bottom * 0.35),
	]
	_loft(rings, func(_s: int, _f: int) -> StringName: return key)


## Plaque de blindage pleine (polygone convexe `outline`, points (z, y))
## posée sur le flanc `side`, à `x` de l'axe, épaisse de `thickness`.
func _side_plate(key: StringName, side: float, x: float, outline: Array[Vector2], thickness: float = 0.03) -> void:
	var outer := PackedVector3Array()
	var inner := PackedVector3Array()
	for p in outline:
		outer.append(Vector3(side * (x + thickness), p.y, p.x))
		inner.append(Vector3(side * x, p.y, p.x))
	var center := (_centroid(outer) + _centroid(inner)) * 0.5
	var mid_outer := _centroid(outer)
	var mid_inner := _centroid(inner)
	for i in outline.size():
		var j := (i + 1) % outline.size()
		_tri(key, mid_outer, outer[i], outer[j], center)
		# Face intérieure aussi : vue de l'autre côté, la plaque reste pleine.
		_tri(key, mid_inner, inner[i], inner[j], center)
		_quad(key, outer[i], outer[j], inner[j], inner[i], center)


# --- Pattes --------------------------------------------------------------------------

## Cinématique inverse : l'épaule s'incline vers le pied ; le dernier segment
## part de la cheville (au-dessus du pied) avec son inclinaison ; bras et
## avant-bras (coude vers l'arrière) ou cuisse et jambe (genou vers l'avant)
## rejoignent son haut ; le pied reste à plat.
func _solve_legs() -> void:
	var basis := global_basis if is_inside_tree() else Basis()
	for i in _coxae.size():
		var front := i < 2
		var upper_length := ARM if front else THIGH
		var lower_length := FOREARM if front else SHIN
		var last_length := PASTERN if front else HOCK
		var tilt := PASTERN_TILT if front else HOCK_TILT
		var ankle_world := _feet[i] + basis * Vector3(0.0, PAW_HEIGHT, 0.0)
		var joint_world := ankle_world + basis * (Vector3(0.0, cos(tilt), sin(tilt)) * last_length)
		var to_local := func(point: Vector3) -> Vector3: return (body.to_local(point) if is_inside_tree() else point - body.position) - DOG_HIPS[i]
		var joint: Vector3 = to_local.call(joint_world)
		var ankle: Vector3 = to_local.call(ankle_world)
		var roll := atan2(joint.x, -joint.y)
		_coxae[i].rotation = Vector3(0.0, 0.0, roll)
		var unroll := Basis(Vector3.BACK, roll).inverse()
		joint = unroll * joint
		ankle = unroll * ankle
		var target := Vector2(joint.z, joint.y)
		var reach := clampf(target.length(), 0.25, upper_length + lower_length - 0.01)
		var aim := atan2(-target.x, -target.y)
		var bend := acos(clampf((upper_length * upper_length + reach * reach - lower_length * lower_length) / (2.0 * upper_length * reach), -1.0, 1.0))
		var upper_angle := aim - bend if front else aim + bend
		var knee := Vector2(-sin(upper_angle), -cos(upper_angle)) * upper_length
		var lower_angle := atan2(-(target.x - knee.x), -(target.y - knee.y))
		var end := knee + Vector2(-sin(lower_angle), -cos(lower_angle)) * lower_length
		var last_angle := atan2(-(ankle.z - end.x), -(ankle.y - end.y))
		_femurs[i].rotation = Vector3(upper_angle, 0.0, 0.0)
		_tibias[i].rotation = Vector3(lower_angle - upper_angle, 0.0, 0.0)
		_lasts[i].rotation = Vector3(last_angle - lower_angle, 0.0, 0.0)
		_paws[i].rotation = Vector3(-last_angle, 0.0, -roll)

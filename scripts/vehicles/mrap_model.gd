@tool
class_name MrapModel
extends SabreModel
## Véhicule blindé à l'épreuve des mines (MRAP), d'après le Cougar 6×6,
## construit en code : caisse blindée à flancs droits et haut de flancs
## chanfreiné, coque basse en V entre les roues, poste de conduite vitré à
## l'avant, capot à calandre à lames, ailes avant anguleuses, filtre à air et
## tuyauterie le long du montant et du toit, coffres latéraux, réservoir,
## porte arrière vitrée qui s'ouvre (`set_door_open`) et marchepied qui se
## déplie avec elle, six roues (deux essieux arrière
## rapprochés). Sur le toit, une tourelle à boucliers (`shield`) qui suit
## la mitrailleuse de 12,7 (`gun_pivot`).
##
## Cotes relevées sur la maquette (`CommandoAsset/vehicles/mrap/mrap.obj`,
## en pouces) : 7,5 m de long, 2,64 m de large, toit à 2,7 m, roues de
## 1,27 m de diamètre.
##
## Hérite de `SabreModel` pour servir de modèle à `Mrap` (un `Sabre`) : les
## roues tournent (`roll`), celles de devant braquent (`steer`) ; ni arceau
## repliable, ni 7,62.
##
## Repère : l'avant vers -Z, posé au sol (y = 0).

## Roues : centre (x, z) ; les deux essieux arrière sont rapprochés.
const WHEELS_6: Array[Vector2] = [
	Vector2(-1.08, -2.63), Vector2(1.08, -2.63),
	Vector2(-1.08, 1.04), Vector2(1.08, 1.04),
	Vector2(-1.08, 2.59), Vector2(1.08, 2.59),
]
const TYRE_RADIUS := 0.63
const TYRE_WIDTH := 0.46
## Caisse : demi-largeur, avant du poste de conduite, arrière, toit, bas des
## flancs droits (au-dessus des passages de roue).
const HALF := 1.3
const CAB_FRONT := -1.8
const HULL_BACK := 3.2
const ROOF := 2.7
const BELT := 1.45
## Capot : avant, dessus au pare-brise et à la calandre.
const HOOD_FRONT := -3.55
const HOOD_TOP := 2.0
## Plancher de la caisse (repère des places).
const CREW_FLOOR := 1.0
## Tourelle : centre de l'anneau, sur le toit.
const TURRET := Vector3(0.0, ROOF, 0.9)
## Places (dix, comme le Cougar 6×6) : conducteur, tireur (debout dans la
## tourelle), chef de bord, puis sept passagers sur les banquettes le long
## des flancs, face à face (quatre à gauche, trois à droite).
const CREW_SEATS: Array[Vector3] = [
	Vector3(-0.55, CREW_FLOOR, -1.2), Vector3(0.0, 1.3, 0.9), Vector3(0.55, CREW_FLOOR, -1.2),
	Vector3(-0.75, CREW_FLOOR, 0.1), Vector3(0.75, CREW_FLOOR, 0.5),
	Vector3(-0.75, CREW_FLOOR, 0.9), Vector3(0.75, CREW_FLOOR, 1.5),
	Vector3(-0.75, CREW_FLOOR, 1.7), Vector3(0.75, CREW_FLOOR, 2.5),
	Vector3(-0.75, CREW_FLOOR, 2.5),
]
## Porte arrière : demi-largeur, ouverture (rad, vers l'extérieur),
## vitesse (fraction par seconde). Marchepied : pivot (haut des limons) et
## repli (rad, sous la caisse).
const DOOR_HALF := 0.6
const DOOR_SWING := 1.75
const DOOR_SPEED := 1.4
const STEP_PIVOT := Vector3(0.0, 1.05, HULL_BACK + 0.06)
const STEP_STOW := 1.65
## Suspension : débattement d'une roue (m, de part et d'autre du repos),
## vitesse à laquelle la caisse suit le terrain (par seconde).
const WHEEL_TRAVEL := 0.22
const SETTLE_RATE := 6.0
## Bouche de la 12,7 dans le repère de son pivot.
const MRAP_MUZZLE := Vector3(0.0, 0.05, -1.6)
## Phares (centre des optiques rondes, au bout des ailes).
const HEADLIGHTS: Array[Vector3] = [Vector3(-1.0, 1.28, -3.47), Vector3(1.0, 1.28, -3.47)]

## Boucliers de la tourelle (tournent avec la mitrailleuse, en cap seul).
var shield: Node3D
## Porte arrière et marchepied (pivots), ouverture courante (0 à 1).
var door: Node3D
var step: Node3D
var door_amount: float = 0.0
var _door_target: float = 0.0
## Pivots des roues (repère du modèle), dans l'ordre de `WHEELS_6`.
var wheel_pivots: Array[Node3D] = []
## Épave : roue arrachée, caisse affaissée, plus de suspension.
var wrecked: bool = false


func _ready() -> void:
	_make_mrap_materials()
	_build_mrap()


## Fait tourner les roues pour une distance parcourue (m).
func roll(distance: float) -> void:
	for wheel in wheels:
		wheel.rotate_x(-distance / TYRE_RADIUS)


## Pas d'arceau à replier : la tourelle reste en place.
func fold(_folded: bool) -> void:
	is_folded = false


## Suspension : `heights` est la hauteur du sol sous chaque roue (repère du
## véhicule, dans l'ordre de `WHEELS_6`). La caisse prend le plan moyen
## (tangage sur les trois essieux, roulis d'un flanc à l'autre), chaque
## roue débat de l'écart restant (`WHEEL_TRAVEL` au plus). Lissé.
func settle(heights: PackedFloat32Array, delta: float) -> void:
	if wrecked or heights.size() != WHEELS_6.size():
		return
	var mean_z := 0.0
	var mean_h := 0.0
	for i in WHEELS_6.size():
		mean_z += WHEELS_6[i].y
		mean_h += heights[i]
	mean_z /= WHEELS_6.size()
	mean_h /= WHEELS_6.size()
	var num := 0.0
	var den := 0.0
	var left := 0.0
	var right := 0.0
	for i in WHEELS_6.size():
		var dz := WHEELS_6[i].y - mean_z
		num += dz * (heights[i] - mean_h)
		den += dz * dz
		if WHEELS_6[i].x < 0.0:
			left += heights[i]
		else:
			right += heights[i]
	var slope_z := num / maxf(den, 0.001)
	var half := WHEELS_6.size() / 2
	var slope_x := (right / half - left / half) / (2.0 * absf(WHEELS_6[0].x))
	var base := mean_h - slope_z * mean_z
	var blend := minf(1.0, delta * SETTLE_RATE)
	rotation.x = lerpf(rotation.x, -atan(slope_z), blend)
	rotation.z = lerpf(rotation.z, atan(slope_x), blend)
	position.y = lerpf(position.y, base, blend)
	for i in WHEELS_6.size():
		var plane := base + slope_z * WHEELS_6[i].y + slope_x * WHEELS_6[i].x
		var offset := clampf(heights[i] - plane, -WHEEL_TRAVEL, WHEEL_TRAVEL)
		var pivot := wheel_pivots[i]
		pivot.position.y = lerpf(pivot.position.y, TYRE_RADIUS + offset, blend)


## Épave : la roue avant droite arrachée gît à côté, la roue arrière gauche
## est faussée, la caisse s'affaisse vers l'avant droit, la tourelle
## bascule et l'arme pique du nez, la porte reste entrouverte, une antenne
## est tordue.
func wreck() -> void:
	wrecked = true
	var torn := wheel_pivots[1]
	torn.position = Vector3(2.3, TYRE_WIDTH * 0.5, -3.6)
	torn.rotation = Vector3(0.0, 0.5, PI * 0.5)
	var bent := wheel_pivots[4]
	bent.position.y = TYRE_RADIUS - 0.12
	bent.rotation = Vector3(0.0, 0.25, 0.35)
	rotation = Vector3(0.05, 0.0, -0.07)
	position.y = -0.18
	if shield:
		shield.rotation = Vector3(0.22, shield.rotation.y, 0.3)
		shield.position.y -= 0.12
	if gun_pivot:
		gun_pivot.rotation = Vector3(-0.5, gun_pivot.rotation.y, 0.2)
	door_amount = 0.3
	_door_target = 0.3
	_pose_door()
	if antennas:
		antennas.rotation = Vector3(0.9, 0.0, 0.3)


func _process(delta: float) -> void:
	if not is_equal_approx(door_amount, _door_target):
		door_amount = move_toward(door_amount, _door_target, DOOR_SPEED * delta)
		_pose_door()
	if shield and gun_pivot and not wrecked:
		var forward := -gun_pivot.basis.z
		shield.rotation.y = atan2(-forward.x, -forward.z)


# --- Construction ------------------------------------------------------------------

func _make_mrap_materials() -> void:
	var sand := Color(0.66, 0.56, 0.4) if livery == Livery.SAND else Color(0.35, 0.37, 0.27)
	_materials[&"body"] = _plain(sand, 0.85, 0.1)
	_materials[&"panel"] = _plain(sand.darkened(0.14), 0.85, 0.1)
	_materials[&"edge"] = _plain(sand.lightened(0.08), 0.8, 0.1)
	_materials[&"dark"] = _plain(Color(0.09, 0.09, 0.09), 0.7, 0.3)
	_materials[&"metal"] = _plain(Color(0.25, 0.25, 0.24), 0.5, 0.6)
	_materials[&"pipe"] = _plain(sand.darkened(0.05), 0.6, 0.35)
	_materials[&"tyre"] = _plain(Color(0.06, 0.06, 0.06), 0.95, 0.0)
	_materials[&"hub"] = _plain(sand.darkened(0.1), 0.7, 0.2)
	_materials[&"rubber"] = _plain(Color(0.04, 0.04, 0.04), 0.95, 0.0)
	_materials[&"white"] = _glow(Color(1.0, 0.95, 0.85))
	_materials[&"red"] = _glow(Color(0.85, 0.06, 0.04))
	_materials[&"amber"] = _glow(Color(1.0, 0.5, 0.08))
	var glass := _plain(Color(0.15, 0.25, 0.38, 0.7), 0.05, 0.5)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materials[&"glass"] = glass


func _build_mrap() -> void:
	_build_hull()
	_build_cab()
	_build_hood()
	_build_sides()
	_build_rear()
	_build_roof()
	_commit("Body")
	_build_door()
	_build_step()
	_pose_door()
	cage = Node3D.new()
	cage.name = "Turret"
	add_child(cage)
	_build_turret()
	_build_mirrors_and_antennas()
	for i in WHEELS_6.size():
		_build_road_wheel(i)


## Profil de caisse (x, y) tiré le long de z.
func _section(profile: Array[Vector2], z: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for p in profile:
		points.append(Vector3(p.x, p.y, z))
	return points


## Caisse blindée : flancs droits, haut de flancs chanfreiné vers le toit ;
## dessous en V entre les roues ; châssis.
func _build_hull() -> void:
	var upper: Array[Vector2] = [
		Vector2(-1.08, ROOF), Vector2(1.08, ROOF), Vector2(HALF, ROOF - 0.32),
		Vector2(HALF, BELT), Vector2(-HALF, BELT), Vector2(-HALF, ROOF - 0.32),
	]
	_loft([_section(upper, CAB_FRONT), _section(upper, HULL_BACK)], func(_s: int, _i: int) -> StringName: return &"body")
	var vee: Array[Vector2] = [
		Vector2(-0.8, BELT), Vector2(0.8, BELT), Vector2(0.8, 0.95),
		Vector2(0.25, 0.5), Vector2(-0.25, 0.5), Vector2(-0.8, 0.95),
	]
	_loft([_section(vee, CAB_FRONT - 0.1), _section(vee, HULL_BACK)], func(_s: int, _i: int) -> StringName: return &"panel")
	# Longerons sous le capot jusqu'au pare-chocs.
	_box(&"dark", Vector3(0.0, 0.78, -2.75), Vector3(1.1, 0.32, 1.9))
	# Essieux.
	for z: float in [WHEELS_6[0].y, WHEELS_6[2].y, WHEELS_6[4].y]:
		_cylinder(&"dark", Vector3(-1.0, TYRE_RADIUS, z), Vector3(1.0, TYRE_RADIUS, z), 0.12, 8)
		_box(&"dark", Vector3(0.0, TYRE_RADIUS + 0.05, z), Vector3(0.4, 0.3, 0.35))


## Poste de conduite : pare-brise en deux glaces dans des cadres épais,
## portières avec leur glace, poignées.
func _build_cab() -> void:
	# Face avant du poste, au-dessus du capot.
	_box(&"panel", Vector3(0.0, (HOOD_TOP + ROOF) * 0.5, CAB_FRONT + 0.02), Vector3(HALF * 2.0 - 0.1, ROOF - HOOD_TOP, 0.06))
	for side: float in [-1.0, 1.0]:
		var middle := Vector3(side * 0.5, 2.33, CAB_FRONT - 0.04)
		_box(&"edge", middle + Vector3(0.0, 0.0, -0.04), Vector3(0.95, 0.62, 0.08))
		_box(&"glass", middle + Vector3(0.0, 0.0, -0.09), Vector3(0.8, 0.48, 0.02))
		# Essuie-glace.
		_cylinder(&"dark", middle + Vector3(-0.3, -0.2, -0.11), middle + Vector3(0.1, 0.05, -0.11), 0.012, 4)
		# Portière du poste : contour, glace en caisson, poignée, charnières.
		var door_z := -1.1
		_box(&"dark", Vector3(side * (HALF + 0.005), 1.85, door_z - 0.55), Vector3(0.02, 1.25, 0.03))
		_box(&"dark", Vector3(side * (HALF + 0.005), 1.85, door_z + 0.5), Vector3(0.02, 1.25, 0.03))
		_box(&"dark", Vector3(side * (HALF + 0.005), 1.23, door_z), Vector3(0.02, 0.03, 1.05))
		_box(&"edge", Vector3(side * (HALF + 0.04), 2.27, door_z), Vector3(0.08, 0.42, 0.62))
		_box(&"glass", Vector3(side * (HALF + 0.085), 2.27, door_z), Vector3(0.02, 0.3, 0.5))
		_box(&"dark", Vector3(side * (HALF + 0.03), 1.85, door_z - 0.4), Vector3(0.05, 0.05, 0.18))
		for y: float in [1.45, 2.0]:
			_box(&"dark", Vector3(side * (HALF + 0.03), y, door_z + 0.52), Vector3(0.05, 0.1, 0.06))


## Capot : bloc à facettes plus bas que la caisse, calandre à lames, ailes
## avant anguleuses avec phares ronds, pare-chocs, filtre à air et
## tuyauterie qui monte le long du montant puis court sur le toit.
func _build_hood() -> void:
	var hood: Array[PackedVector3Array] = [
		ring(Vector3(0.0, 0.0, CAB_FRONT), Vector3.RIGHT, Vector3.UP, 1.02, 1.0, HOOD_TOP, 0.22, 0.05),
		ring(Vector3(0.0, 0.0, HOOD_FRONT), Vector3.RIGHT, Vector3.UP, 1.0, 1.0, HOOD_TOP - 0.12, 0.2, 0.05),
	]
	_loft(hood, func(_s: int, _i: int) -> StringName: return &"body")
	# Calandre : cadre et lames horizontales.
	_box(&"panel", Vector3(0.0, 1.5, HOOD_FRONT - 0.03), Vector3(1.5, 0.72, 0.06))
	for i in 9:
		_box(&"dark", Vector3(0.0, 1.2 + i * 0.07, HOOD_FRONT - 0.07), Vector3(1.32, 0.035, 0.04))
	# Ailes : blocs au-dessus des roues avant, biseautés devant et derrière.
	for side: float in [-1.0, 1.0]:
		var x0 := side * 0.78
		var x1 := side * (HALF + 0.02)
		var top := 1.55
		var low := 1.12
		var front := HOOD_FRONT + 0.1
		var back := CAB_FRONT - 0.05
		var center := Vector3(side * 1.05, 1.35, -2.6)
		var corners: Array[Vector3] = [
			Vector3(x0, low, front + 0.25), Vector3(x1, low, front + 0.25), Vector3(x1, top, front + 0.55), Vector3(x0, top, front + 0.55),
			Vector3(x0, low, back - 0.15), Vector3(x1, low, back - 0.15), Vector3(x1, top, back - 0.4), Vector3(x0, top, back - 0.4),
		]
		_quad(&"body", corners[3], corners[2], corners[6], corners[7], center)
		_quad(&"body", corners[1], corners[2], corners[6], corners[5], center)
		_quad(&"panel", corners[0], corners[1], corners[2], corners[3], center)
		_quad(&"panel", corners[4], corners[5], corners[6], corners[7], center)
		_quad(&"body", corners[0], corners[3], corners[7], corners[4], center)
		# Bavolet avant de l'aile jusqu'au pare-chocs, et sa face basse.
		_quad(&"body", Vector3(x0, low, front + 0.25), Vector3(x1, low, front + 0.25), Vector3(x1, 0.98, front), Vector3(x0, 0.98, front), center)
		_box(&"panel", Vector3(side * 1.05, 1.24, HOOD_FRONT + 0.02), Vector3(0.52, 0.32, 0.06))
		# Phare rond, feu orange.
		var lamp := HEADLIGHTS[0 if side < 0.0 else 1]
		_cylinder(&"dark", lamp + Vector3(0.0, 0.0, 0.05), lamp + Vector3(0.0, 0.0, -0.02), 0.13, 12)
		_cylinder(&"white", lamp + Vector3(0.0, 0.0, -0.02), lamp + Vector3(0.0, 0.0, -0.035), 0.1, 12)
		_cylinder(&"amber", Vector3(side * 0.66, 1.08, HOOD_FRONT - 0.04), Vector3(side * 0.66, 1.08, HOOD_FRONT - 0.07), 0.07, 10)
	# Pare-chocs avec crochets de remorquage.
	_box(&"panel", Vector3(0.0, 0.88, HOOD_FRONT - 0.15), Vector3(2.6, 0.26, 0.22))
	_box(&"body", Vector3(0.0, 1.02, HOOD_FRONT - 0.05), Vector3(2.0, 0.06, 0.12))
	for side: float in [-1.0, 1.0]:
		_box(&"dark", Vector3(side * 0.35, 0.88, HOOD_FRONT - 0.28), Vector3(0.12, 0.1, 0.06))
	# Filtre à air sur l'aile droite, bouchon d'aspiration au-dessus.
	_cylinder(&"pipe", Vector3(1.08, 1.82, -3.0), Vector3(1.08, 1.82, -2.2), 0.26, 12)
	_cylinder(&"dark", Vector3(1.08, 1.82, -3.02), Vector3(1.08, 1.82, -2.98), 0.27, 12)
	_cylinder(&"pipe", Vector3(1.08, 2.0, -2.7), Vector3(1.08, 2.32, -2.7), 0.14, 10)
	_cylinder(&"dark", Vector3(1.08, 2.32, -2.7), Vector3(1.08, 2.36, -2.7), 0.16, 10)
	# Tuyau : du filtre au montant, le long du montant, puis sur le toit
	# jusqu'à l'arrière.
	var pipe: Array[Vector3] = [
		Vector3(1.08, 1.82, -2.2), Vector3(1.28, 2.05, -1.95), Vector3(1.3, 2.65, -1.65),
		Vector3(1.2, 2.8, -1.35), Vector3(1.2, 2.8, HULL_BACK + 0.2),
	]
	for i in pipe.size() - 1:
		_cylinder(&"pipe", pipe[i], pipe[i + 1], 0.085, 8)
	# Silencieux d'échappement au bout du toit, sortie vers l'arrière.
	_cylinder(&"pipe", Vector3(0.95, 2.92, 1.8), Vector3(0.95, 2.92, 3.4), 0.16, 10)
	_cylinder(&"dark", Vector3(0.95, 2.92, 3.4), Vector3(0.95, 2.92, 3.55), 0.09, 8)


## Flancs : glaces blindées en caissons, coffres, réservoir, jupe entre les
## roues, passages de roue.
func _build_sides() -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * HALF
		# Glaces de la caisse, en caissons saillants.
		for z: float in [0.15, 1.3, 2.45]:
			_box(&"edge", Vector3(x + side * 0.05, 2.27, z), Vector3(0.1, 0.4, 0.88))
			_box(&"glass", Vector3(x + side * 0.105, 2.27, z), Vector3(0.02, 0.27, 0.72))
		# Coffres de rangement sous les glaces, à l'arrière.
		_box(&"panel", Vector3(x + side * 0.07, 1.71, 2.0), Vector3(0.14, 0.44, 2.4))
		for z: float in [1.4, 2.6]:
			_box(&"dark", Vector3(x + side * 0.145, 1.8, z), Vector3(0.02, 0.07, 0.05))
		_box(&"dark", Vector3(x + side * 0.145, 1.71, 2.0), Vector3(0.02, 0.44, 0.02))
		# Jupe entre la roue avant et la roue du milieu : passages de roue en
		# trapèze.
		var skirt_center := Vector3(x, 1.2, -0.8)
		_quad(&"panel", Vector3(x, BELT, -1.75), Vector3(x, BELT, 0.15), Vector3(x, 0.95, -0.15), Vector3(x, 0.95, -1.5), skirt_center + Vector3(-side, 0.0, 0.0))
		# Passages de roue : fond sombre au-dessus de chaque roue.
		for wheel in WHEELS_6:
			if signf(wheel.x) != side:
				continue
			_box(&"dark", Vector3(x - side * 0.25, BELT - 0.04, wheel.y), Vector3(0.5, 0.05, 1.3))
		# Réservoir sous la portière, entre les roues.
		_box(&"panel", Vector3(side * 1.12, 0.78, -0.85), Vector3(0.34, 0.6, 1.05))
		_box(&"dark", Vector3(side * 1.29, 1.0, -0.85), Vector3(0.02, 0.06, 0.12))
		# Main courante et marchepied du poste.
		_box(&"metal", Vector3(side * 1.36, 0.5, -1.35), Vector3(0.12, 0.04, 0.4))
		_cylinder(&"metal", Vector3(side * 1.36, 1.6, -1.72), Vector3(side * 1.36, 2.3, -1.72), 0.02, 6)


## Arrière : encadrement de la porte, feux, bavettes, pare-chocs (la porte
## et le marchepied, mobiles, sont à part).
func _build_rear() -> void:
	var back := HULL_BACK
	_box(&"dark", Vector3(0.0, 1.9, back + 0.005), Vector3(1.26, 1.66, 0.02))
	for side: float in [-1.0, 1.0]:
		# Feux ronds rouges, bavettes derrière les roues arrière.
		_cylinder(&"red", Vector3(side * 1.05, 1.15, back + 0.02), Vector3(side * 1.05, 1.15, back + 0.05), 0.1, 10)
		_box(&"rubber", Vector3(side * 1.08, 0.55, back + 0.08), Vector3(0.5, 0.72, 0.04))
		# Charnières sur le montant gauche, gâche à droite.
	for y: float in [1.4, 2.4]:
		_box(&"dark", Vector3(-DOOR_HALF - 0.03, y, back + 0.05), Vector3(0.06, 0.12, 0.06))
	_box(&"dark", Vector3(0.0, 0.95, back + 0.06), Vector3(2.2, 0.12, 0.12))
	# Supports du marchepied.
	for side: float in [-1.0, 1.0]:
		_box(&"dark", Vector3(side * 0.45, STEP_PIVOT.y, back + 0.04), Vector3(0.06, 0.1, 0.08))


## Porte arrière blindée sur ses charnières (montant gauche) : panneau, deux
## glaces en caissons, poignées en U. Elle s'ouvre vers l'extérieur.
func _build_door() -> void:
	door = Node3D.new()
	door.name = "RearDoor"
	door.position = Vector3(-DOOR_HALF, 1.9, HULL_BACK + 0.03)
	add_child(door)
	var w := DOOR_HALF * 2.0
	_box(&"panel", Vector3(DOOR_HALF, 0.0, 0.0), Vector3(w, 1.6, 0.06))
	_box(&"dark", Vector3(DOOR_HALF, 0.0, 0.035), Vector3(0.02, 1.5, 0.01))
	for side: float in [-1.0, 1.0]:
		_box(&"edge", Vector3(DOOR_HALF + side * 0.3, 0.45, 0.12), Vector3(0.38, 0.42, 0.22))
		_box(&"glass", Vector3(DOOR_HALF + side * 0.3, 0.45, 0.235), Vector3(0.26, 0.3, 0.02))
		for y: float in [-0.5, -0.15]:
			_box(&"metal", Vector3(DOOR_HALF + side * 0.45, y, 0.05), Vector3(0.18, 0.03, 0.05))
	_box(&"dark", Vector3(w - 0.12, -0.1, 0.05), Vector3(0.05, 0.22, 0.04))
	_commit("Door", door)


## Marchepied sous la porte : limons et trois marches, sur un pivot en haut
## (déplié porte ouverte, replié sous la caisse sinon).
func _build_step() -> void:
	step = Node3D.new()
	step.name = "RearStep"
	step.position = STEP_PIVOT
	add_child(step)
	var foot := Vector3(0.0, -0.75, 0.49)
	for side: float in [-1.0, 1.0]:
		_cylinder(&"metal", Vector3(side * 0.42, 0.0, 0.0), foot + Vector3(side * 0.42, 0.0, 0.0), 0.025, 6)
	for i in 3:
		var t := (i + 1) / 3.0
		_box(&"metal", foot * t, Vector3(0.84, 0.03, 0.2))
	_commit("Step", step)


## Porte arrière : ouverture visée (0 fermée, 1 ouverte) ; la porte et le
## marchepied y vont à `DOOR_SPEED` (fraction par seconde).
func set_door_open(open: bool) -> void:
	_door_target = 1.0 if open else 0.0


func is_door_open() -> bool:
	return door_amount > 0.95


func _pose_door() -> void:
	if door:
		door.rotation.y = -DOOR_SWING * door_amount
	if step:
		step.rotation.x = STEP_STOW * clampf(1.0 - door_amount * 1.6, 0.0, 1.0)


## Toit : rambarde et galerie à l'arrière, anneaux de levage, projecteur.
func _build_roof() -> void:
	for side: float in [-1.0, 1.0]:
		_box(&"body", Vector3(side * 1.0, ROOF + 0.22, HULL_BACK - 0.08), Vector3(0.16, 0.44, 0.16))
		_box(&"edge", Vector3(side * 1.12, ROOF + 0.04, -1.6), Vector3(0.12, 0.08, 0.12))
		_box(&"edge", Vector3(side * 1.12, ROOF + 0.04, 2.95), Vector3(0.12, 0.08, 0.12))
	_box(&"body", Vector3(0.0, ROOF + 0.44, HULL_BACK - 0.08), Vector3(2.16, 0.1, 0.16))
	_box(&"body", Vector3(0.0, ROOF + 0.2, HULL_BACK - 0.08), Vector3(2.0, 0.05, 0.06))
	# Projecteur orientable au-dessus du pare-brise.
	_box(&"dark", Vector3(0.75, ROOF + 0.12, -1.6), Vector3(0.18, 0.14, 0.12))
	_box(&"white", Vector3(0.75, ROOF + 0.12, -1.665), Vector3(0.14, 0.1, 0.01))
	# Trappe arrière.
	_box(&"panel", Vector3(0.0, ROOF + 0.02, 2.4), Vector3(0.8, 0.04, 0.8))


## Tourelle : anneau sur le toit, boucliers (avant et flancs, meurtrières
## vitrées, arrière ouvert) qui tournent avec l'arme, mitrailleuse de 12,7
## sur son pivot.
func _build_turret() -> void:
	_cylinder(&"panel", TURRET, TURRET + Vector3.UP * 0.12, 0.62, 16)
	_commit("Ring", cage)
	shield = Node3D.new()
	shield.name = "Shield"
	shield.position = TURRET + Vector3.UP * 0.12
	cage.add_child(shield)
	var h := 0.62
	# Bouclier avant, légèrement incliné, avec deux meurtrières vitrées.
	_quad(&"body", Vector3(-0.66, 0.0, -0.68), Vector3(0.66, 0.0, -0.68), Vector3(0.66, h, -0.6), Vector3(-0.66, h, -0.6), Vector3(0.0, 0.3, 0.0))
	_quad(&"body", Vector3(-0.66, 0.0, -0.74), Vector3(0.66, 0.0, -0.74), Vector3(0.66, h, -0.66), Vector3(-0.66, h, -0.66), Vector3(0.0, 0.3, -2.0))
	_box(&"edge", Vector3(0.0, h + 0.01, -0.67), Vector3(1.34, 0.03, 0.1))
	for x: float in [-0.38, 0.38]:
		_box(&"glass", Vector3(x, 0.42, -0.715), Vector3(0.26, 0.16, 0.02))
	# Flancs : panneaux avec une meurtrière, plus bas vers l'arrière.
	for side: float in [-1.0, 1.0]:
		_box(&"body", Vector3(side * 0.66, h * 0.5, -0.12), Vector3(0.05, h, 1.1))
		_box(&"edge", Vector3(side * 0.66, h + 0.01, -0.12), Vector3(0.09, 0.03, 1.1))
		_box(&"glass", Vector3(side * 0.69, 0.42, -0.25), Vector3(0.02, 0.16, 0.3))
		_box(&"body", Vector3(side * 0.66, 0.15, 0.5), Vector3(0.05, 0.3, 0.2))
	# Bouclier rabattable au-dessus de l'arme.
	_box(&"panel", Vector3(0.0, h + 0.18, -0.58), Vector3(0.5, 0.35, 0.04))
	_commit("Shield", shield)
	gun_pivot = Node3D.new()
	gun_pivot.name = "GunPivot"
	gun_pivot.position = TURRET + Vector3.UP * 0.55
	cage.add_child(gun_pivot)
	_cylinder(&"metal", Vector3(0.0, -0.43, 0.0), Vector3(0.0, -0.05, 0.0), 0.05, 8)
	_box(&"dark", Vector3(0.0, 0.05, -0.1), Vector3(0.2, 0.18, 0.7))
	_cylinder(&"dark", Vector3(0.0, 0.05, -0.45), Vector3(0.0, 0.05, -1.5), 0.045, 8)
	_cylinder(&"dark", Vector3(0.0, 0.05, -1.45), Vector3(0.0, 0.05, -1.6), 0.07, 8)
	_box(&"dark", Vector3(0.0, 0.05, 0.3), Vector3(0.28, 0.05, 0.05))
	_box(&"pipe", Vector3(0.18, 0.0, -0.1), Vector3(0.14, 0.2, 0.3))
	_commit("Gun", gun_pivot)


## Rétroviseurs sur bras aux coins du poste, antennes fouets à l'arrière.
func _build_mirrors_and_antennas() -> void:
	for side: float in [-1.0, 1.0]:
		_cylinder(&"dark", Vector3(side * HALF, 2.4, CAB_FRONT + 0.1), Vector3(side * 1.62, 2.45, CAB_FRONT - 0.05), 0.02, 4)
		_box(&"dark", Vector3(side * 1.64, 2.35, CAB_FRONT - 0.05), Vector3(0.05, 0.38, 0.22))
		_box(&"glass", Vector3(side * 1.64, 2.35, CAB_FRONT + 0.065), Vector3(0.03, 0.32, 0.01))
	_commit("Mirrors")
	antennas = Node3D.new()
	antennas.name = "Antennas"
	antennas.position = Vector3(0.0, ROOF, 2.9)
	add_child(antennas)
	for side: float in [-1.0, 1.0]:
		_cylinder(&"dark", Vector3(side * 0.85, 0.0, 0.0), Vector3(side * 0.85, 0.12, 0.0), 0.04, 6)
		_cylinder(&"dark", Vector3(side * 0.85, 0.12, 0.0), Vector3(side * 0.88, 2.4, 0.05), 0.012, 4)
	_commit("Whips", antennas)


## Roue `index` : pivot de braquage (roues avant), pneu à crampons, jante à
## voile plein, moyeu boulonné.
func _build_road_wheel(index: int) -> void:
	var at := WHEELS_6[index]
	var side := signf(at.x)
	var steer := Node3D.new()
	steer.name = "Steer%d" % index
	steer.position = Vector3(at.x, TYRE_RADIUS, at.y)
	add_child(steer)
	wheel_pivots.append(steer)
	if at.y < 0.0:
		steer_pivots.append(steer)
	var wheel := Node3D.new()
	wheel.name = "Wheel%d" % index
	steer.add_child(wheel)
	wheels.append(wheel)
	var half := TYRE_WIDTH * 0.5
	_cylinder(&"tyre", Vector3(-half, 0.0, 0.0), Vector3(half, 0.0, 0.0), TYRE_RADIUS, 18)
	# Crampons en chevrons sur la bande de roulement.
	for i in 16:
		var a := TAU * i / 16.0
		var around := Vector3(0.0, sin(a), cos(a)) * (TYRE_RADIUS + 0.012)
		var offset := Vector3(0.0, cos(a), -sin(a)) * 0.04
		_box(&"tyre", around + Vector3(-half * 0.5, 0.0, 0.0) + offset, Vector3(half * 0.9, 0.05, 0.07))
		_box(&"tyre", around + Vector3(half * 0.5, 0.0, 0.0) - offset, Vector3(half * 0.9, 0.05, 0.07))
	_cylinder(&"hub", Vector3(side * half, 0.0, 0.0), Vector3(side * (half + 0.02), 0.0, 0.0), TYRE_RADIUS * 0.6, 14)
	_cylinder(&"hub", Vector3(side * (half + 0.02), 0.0, 0.0), Vector3(side * (half + 0.08), 0.0, 0.0), 0.2, 10)
	for i in 10:
		var a := TAU * i / 10.0
		var bolt := Vector3(side * (half + 0.03), sin(a) * 0.28, cos(a) * 0.28)
		_box(&"dark", bolt, Vector3(0.03, 0.04, 0.04))
	_commit("Tyre", wheel)

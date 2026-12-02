@tool
class_name ViperModel
extends SabreModel
## Viper : blindé lourd d'interdiction à coupole, construit en code d'après
## la planche et la photo de `../CommandoAsset/vehicles/viper` (cotes prises
## à l'échelle du soldat dessiné à côté : environ 28 m de long, 15 m de large
## aux roues arrière, 14 m de haut à la coupole).
##
## Repère : avant vers −Z, origine au sol sous le milieu de l'engin. Pièces :
## - la caisse : glacis avant, poste surélevé (coupole vitrée), épaulements
##   portant les bras avant, flancs (trappe ronde, grilles, rotule, durites),
##   plateau arrière à rambarde, garde-boue, châssis ;
## - le cou incliné vers l'arrière, mitrailleuses jumelées en rotule
##   (`side_gun_pivots` : droite, gauche) ;
## - la coupole (`turret`, en cap) : soucoupe à nez effilé, couture rayonnante,
##   arête au-dessus du nez (fenêtre rouge, capteur), radôme, paniers de
##   roquettes et vérins dessous ; le berceau (`cradle`, en site) porte
##   les trois canons longs. La visée passe par `gun_pivot` (nœud invisible
##   au pivot de la coupole, orienté par l'arme de bord) : la coupole en
##   prend le cap, le berceau le site ;
## - deux bras avant à deux roues chacun (`steer`), deux essieux arrière à
##   roues jumelées ; `roll` fait tourner les roues.
## Livrée (`SabreModel.Livery`) : SAND, camouflage numérique désert
## (photo) ; OLIVE, comme la planche.
## Cap de la coupole et site des canons (degrés), pour poser l'engin dans
## l'éditeur.
@export_range(-180.0, 180.0) var turret_yaw_degrees: float = 0.0:
	set(value):
		turret_yaw_degrees = value
		_pose_guns()
@export_range(-20.0, 30.0) var gun_pitch_degrees: float = 0.0:
	set(value):
		gun_pitch_degrees = value
		_pose_guns()
## Numéro peint sur les flancs et le plateau, sigle peint sur le cou (vides :
## rien ; le Viper ennemi n'en porte pas).
@export var number: String = NUMBER
@export var marking: String = MARKING

## Roues avant : centres (x, z) des moyeux, rayon, largeur, pince (rad,
## vers l'extérieur comme les bras).
const FRONT_WHEELS := [Vector2(4.95, -11.8), Vector2(4.55, -8.3)]
const FRONT_RADIUS := 1.36
const FRONT_WIDTH := 1.0
const FRONT_TOE := 0.12
## Essieux arrière (z), voie (x du milieu de la paire), rayon, largeur d'un
## pneu, jour entre les deux pneus jumelés.
const REAR_AXLES := [5.1, 9.7]
const REAR_TRACK := 6.7
const REAR_RADIUS := 1.86
const REAR_WIDTH := 0.9
const TWIN_GAP := 0.12
## Bras avant : bout (roue de tête) et pied (dans l'épaulement), côté droit.
const ARM_TIP := Vector3(4.2, 2.1, -14.2)
const ARM_ROOT := Vector3(3.1, 5.4, -5.6)
## Pivot de la coupole (haut du cou) ; centre de la soucoupe en arrière du
## pivot (repère de la coupole) ; pivot du berceau des canons.
const TURRET_PIVOT := Vector3(0.0, 9.6, 4.3)
const DOME_HUB := 2.4
const GUN_PIVOT := Vector3(0.0, 0.0, -9.5)
## Canons : décalage dans le berceau (x, y), échelle du rayon.
const BARRELS := [Vector3(0.0, 0.05, 1.0), Vector3(-1.6, -0.1, 0.8), Vector3(1.6, -0.1, 0.8)]
const BARREL_LENGTH := 10.8
const GUN_PITCH_MIN := -20.0
## Suspension : pivotement des bras avant (m au bout), débattement des
## autres roues (m), vitesse à laquelle la caisse suit le terrain (/s).
const ARM_TRAVEL := 0.7
const WHEEL_TRAVEL := 0.3
const SETTLE_RATE := 5.0
## Bras dont la roue est arrachée : il pend (rad).
const LOST_ARM_DROOP := 0.12
const GUN_PITCH_MAX := 30.0

## Soucoupe, sections le long de z (repère de la coupole) :
## [z, demi-largeur, sommet, rebord, dessous] (hauteurs au-dessus du pivot).
const DOME := [
	[-9.6, 0.9, 1.9, 1.5, 1.0],
	[-9.1, 1.4, 2.3, 1.55, 0.95],
	[-7.6, 1.9, 2.65, 1.6, 0.95],
	[-6.0, 2.5, 2.95, 1.6, 0.95],
	[-4.7, 3.3, 3.2, 1.55, 0.95],
	[-3.4, 4.3, 3.45, 1.5, 0.95],
	[-2.2, 5.1, 3.65, 1.5, 0.95],
	[-0.6, 5.75, 3.85, 1.5, 0.95],
	[1.0, 6.1, 4.0, 1.5, 0.95],
	[2.4, 6.2, 4.05, 1.5, 0.95],
	[4.0, 6.05, 4.0, 1.5, 0.95],
	[5.6, 5.5, 3.85, 1.5, 0.97],
	[7.0, 4.6, 3.55, 1.5, 1.0],
	[8.2, 3.4, 3.1, 1.5, 1.05],
	[9.0, 2.1, 2.55, 1.5, 1.15],
	[9.4, 0.8, 1.95, 1.5, 1.3],
]
const DOME_STEPS := 12
const LIP := 0.18
## Caisse avant, sections le long de z : [z, demi-largeur, bas, haut,
## chanfrein du haut, chanfrein du bas].
const HULL := [
	[-8.7, 2.3, 2.7, 3.9, 0.3, 0.3],
	[-8.2, 2.6, 2.3, 4.6, 0.4, 0.4],
	[-6.2, 2.8, 2.0, 6.2, 0.5, 0.4],
	[-4.6, 2.8, 2.0, 7.2, 0.5, 0.4],
	[-1.6, 2.8, 2.0, 7.2, 0.5, 0.4],
	[1.6, 2.8, 2.3, 6.0, 0.5, 0.4],
	[2.4, 2.6, 2.6, 5.4, 0.4, 0.4],
]
## Plateau arrière : mêmes colonnes.
const DECK := [
	[1.4, 3.0, 3.2, 5.1, 0.25, 0.4],
	[13.4, 3.0, 3.2, 5.1, 0.25, 0.4],
	[14.3, 2.7, 3.5, 4.5, 0.2, 0.3],
]
const DECK_TOP := 5.1
## Cou, sections horizontales : [hauteur, centre z, demi-largeur,
## demi-profondeur].
const NECK := [
	[6.2, -0.2, 2.6, 3.4],
	[7.4, 1.0, 2.5, 3.1],
	[8.6, 2.6, 2.3, 2.6],
	[9.6, 4.0, 2.05, 2.1],
]
## Phares (avant de la caisse) et feux arrière.
const HEADLIGHTS := [Vector3(-1.4, 3.35, -8.75), Vector3(1.4, 3.35, -8.75)]
const NUMBER := "444"
const MARKING := "UNGDF"

## Rotules des mitrailleuses jumelées du cou (centre de la boule) et bouche
## dans leur repère.
const BALL_MOUNTS := [Vector3(3.2, 8.5, 2.0), Vector3(-3.2, 8.5, 2.0)]
const BALL_MUZZLE := Vector3(0.0, 0.0, -2.05)
## Places des postes de tir pivotants : coupole, rotule droite, rotule
## gauche (index de `CREW_SEATS` -> index de `side_gun_pivots`, -1 pour la
## coupole) ; débattement d'un poste de rotule autour de son flanc (rad).
const STATION_SEATS := {1: -1, 2: 0, 3: 1}
const STATION_SWING := 0.9
## Bouche des canons dans le repère de `gun_pivot` (au pivot de la coupole).
const CANNON_MUZZLE := Vector3(0.0, 0.0, -(9.5 + BARREL_LENGTH))

var turret: Node3D
## Postes de tir pivotants (siège et console), par place (`STATION_SEATS`) :
## le tireur de la coupole sur une tourelle qui suit le cap de la coupole,
## les tireurs des rotules face à leur flanc, qui suivent leur mitrailleuse.
var stations: Dictionary = {}
## Corps de la coupole (dans `turret`) : porte la soucoupe et le berceau ;
## sans couche ni véhicule tant que le `Viper` ne l'arme pas.
var dome_body: VehiclePart
## Berceau des canons (site), dans la coupole.
var cradle: Node3D
## Rayon de chaque roue (dans l'ordre de `wheels`) ; leur pivot (braquage
## et débattement) ; bras avant (gauche, droite), pivotant à leur pied.
var wheel_radii: Array[float] = []
var wheel_pivots: Array[Node3D] = []
## Aménagement intérieur (sièges, poste de pilotage, ordinateurs) et ses
## plafonniers, allumés quand la caisse est découpée (`light_cabin`).
var cabin: MeshInstance3D
var cabin_lights: Array[OmniLight3D] = []
var arm_pivots: Array[Node3D] = []
## Épave : roue arrachée, bras effondré, coupole basculée ; plus de
## suspension ni de visée.
var wrecked: bool = false
## Roue de tête droite arrachée (`lose_head_wheel`) : son bras pend.
var head_wheel_lost: bool = false


func _ready() -> void:
	_rebuild()


## Coupole en cap (rad, 0 : canons vers l'avant) et canons en site (rad,
## positif vers le haut, borné).
func aim(yaw: float, pitch: float) -> void:
	if gun_pivot:
		gun_pivot.rotation = Vector3(pitch, yaw, 0.0)
	_follow_aim()


## La coupole prend le cap de `gun_pivot`, le berceau son site (borné).
func _follow_aim() -> void:
	if gun_pivot == null or turret == null or wrecked:
		return
	var euler := gun_pivot.basis.get_euler()
	turret.rotation.y = euler.y
	cradle.rotation.x = clampf(euler.x, deg_to_rad(GUN_PITCH_MIN), deg_to_rad(GUN_PITCH_MAX))
	_follow_stations()


## Chaque poste de tir prend le cap de son arme : la coupole, ou la
## mitrailleuse de sa rotule (bornée autour de son flanc).
func _follow_stations() -> void:
	for index: int in stations:
		var station := stations[index] as Node3D
		var gun: int = STATION_SEATS[index]
		if gun < 0:
			station.rotation.y = turret.rotation.y
		elif gun < side_gun_pivots.size():
			var flank := -signf(BALL_MOUNTS[gun].x) * PI * 0.5
			var yaw := side_gun_pivots[gun].basis.get_euler().y
			station.rotation.y = flank + clampf(wrapf(yaw - flank, -PI, PI), -STATION_SWING, STATION_SWING)


## Place `index` dans le repère du modèle : origine aux pieds de l'occupant,
## -Z devant lui (un poste de tir tourne avec son arme).
func seat_transform(index: int) -> Transform3D:
	if stations.has(index):
		return (stations[index] as Node3D).transform
	return Transform3D(Basis.IDENTITY, CREW_SEATS[index])


func _process(_delta: float) -> void:
	_follow_aim()


## Points de contact des roues (x, z), dans l'ordre de `wheels` : roues de
## tête, secondes roues avant, paires arrière.
static func contacts() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for i in 2:
		for s: float in [-1.0, 1.0]:
			points.append(Vector2(s * FRONT_WHEELS[i].x, FRONT_WHEELS[i].y))
	for z: float in REAR_AXLES:
		for s: float in [-1.0, 1.0]:
			points.append(Vector2(s * REAR_TRACK, z))
	return points


## Suspension : `heights` est la hauteur du sol sous chaque roue (repère du
## véhicule, ordre de `contacts`). La caisse prend le plan moyen des six
## roues fixes (secondes avant, arrière : tangage et roulis) ; chaque bras
## avant pivote à son pied pour poser sa roue de tête (`ARM_TRAVEL` au plus),
## les autres roues débattent de l'écart restant (`WHEEL_TRAVEL`). Lissé.
func settle(heights: PackedFloat32Array, delta: float) -> void:
	var points := contacts()
	if wrecked or heights.size() != points.size():
		return
	var mean := Vector3.ZERO
	for i in range(2, points.size()):
		mean += Vector3(points[i].x, heights[i], points[i].y)
	mean /= points.size() - 2
	var xx := 0.0
	var zz := 0.0
	var xz := 0.0
	var xh := 0.0
	var zh := 0.0
	for i in range(2, points.size()):
		var dx := points[i].x - mean.x
		var dz := points[i].y - mean.z
		var dh := heights[i] - mean.y
		xx += dx * dx
		zz += dz * dz
		xz += dx * dz
		xh += dx * dh
		zh += dz * dh
	var det := xx * zz - xz * xz
	var slope_x := (xh * zz - zh * xz) / det if absf(det) > 0.001 else 0.0
	var slope_z := (zh * xx - xh * xz) / det if absf(det) > 0.001 else 0.0
	var base := mean.y - slope_x * mean.x - slope_z * mean.z
	var blend := minf(1.0, delta * SETTLE_RATE)
	rotation.x = lerpf(rotation.x, atan(-slope_z), blend)
	rotation.z = lerpf(rotation.z, atan(slope_x), blend)
	position.y = lerpf(position.y, base, blend)
	for i in points.size():
		var plane := base + slope_x * points[i].x + slope_z * points[i].y
		var offset := heights[i] - plane
		if i < 2:
			var arm := arm_pivots[i]
			var reach := absf(FRONT_WHEELS[0].y - ARM_ROOT.z)
			var target := clampf(offset, -ARM_TRAVEL, ARM_TRAVEL) / reach
			if i == 1 and head_wheel_lost:
				target = -LOST_ARM_DROOP
			arm.rotation.x = lerpf(arm.rotation.x, target, blend)
		else:
			var pivot := wheel_pivots[i]
			var rest: Vector3 = pivot.get_meta(&"rest")
			pivot.position.y = lerpf(pivot.position.y, rest.y + clampf(offset, -WHEEL_TRAVEL, WHEEL_TRAVEL), blend)


## Roue de tête droite arrachée (palier « en feu » du Viper) : cachée, son
## bras pend ; la première fois, un double de la roue tombe au sol sous
## `drop_into` (le décor du niveau). `lost` faux : remise en place.
func lose_head_wheel(lost: bool, drop_into: Node = null) -> void:
	if wrecked or wheel_pivots.size() < 2:
		return
	var pivot := wheel_pivots[1]
	if lost == head_wheel_lost:
		return
	head_wheel_lost = lost
	pivot.visible = not lost
	if lost and drop_into and pivot.is_inside_tree():
		var dropped := Node3D.new()
		dropped.name = "LostWheel"
		for child in pivot.get_children():
			dropped.add_child(child.duplicate())
		drop_into.add_child(dropped)
		var at := pivot.global_position
		var aside := global_basis.x * 2.5
		dropped.global_transform = Transform3D(Basis.from_euler(Vector3(0.0, global_rotation.y + 0.6, PI * 0.5)), Vector3(at.x + aside.x, FRONT_WIDTH * 0.5 + 0.05, at.z + aside.z))


## Épave : la roue de tête droite arrachée gît devant, son bras effondré au
## sol ; une paire arrière gauche faussée ; la caisse s'affaisse vers
## l'avant droit ; la coupole bascule sur le cou, canons piquant du nez.
func wreck() -> void:
	wrecked = true
	var torn := wheel_pivots[1]
	torn.visible = not head_wheel_lost
	torn.get_parent().remove_child(torn)
	add_child(torn)
	arm_pivots[1].rotation.x = -0.28
	var bent := wheel_pivots[6]
	bent.position.y = REAR_RADIUS - 0.35
	bent.rotation = Vector3(0.0, 0.2, -0.3)
	rotation = Vector3(-0.035, 0.0, -0.045)
	position.y = -0.3
	# Posée à plat au sol (le sol, pas la caisse affaissée).
	torn.transform = transform.affine_inverse() * Transform3D(Basis.from_euler(Vector3(0.0, 0.7, PI * 0.5)), Vector3(8.2, FRONT_WIDTH * 0.5 + 0.05, -13.0) + Vector3(position.x, 0.0, position.z))
	if turret:
		turret.rotation = Vector3(0.1, turret.rotation.y, -0.14)
		turret.position.y = TURRET_PIVOT.y - 0.55
	if cradle:
		cradle.rotation.x = -0.32


## Rien à replier (l'arme de bord du `Sabre` replie son arceau).
func fold(folded: bool) -> void:
	is_folded = folded


## Fait tourner les roues pour une distance parcourue (m, négative en
## marche arrière).
func roll(distance: float) -> void:
	for i in wheels.size():
		wheels[i].rotate_x(-distance / wheel_radii[i])


## Braque les roues avant (rad, positif à gauche) ; la seconde paire braque
## moins que celle de tête.
func steer(angle: float) -> void:
	for i in steer_pivots.size():
		var pivot := steer_pivots[i]
		var toe: float = pivot.get_meta(&"toe", 0.0)
		pivot.rotation.y = toe + angle * (1.0 if i < 2 else 0.55)


## Bouches des trois canons (repère du modèle, pose courante).
func muzzles() -> Array[Vector3]:
	var points: Array[Vector3] = []
	if cradle == null:
		return points
	for barrel: Vector3 in BARRELS:
		points.append(turret.transform * dome_body.transform * cradle.transform * Vector3(barrel.x, barrel.y, -BARREL_LENGTH))
	return points


func _pose_guns() -> void:
	aim(deg_to_rad(turret_yaw_degrees), deg_to_rad(gun_pitch_degrees))


# --- Construction ------------------------------------------------------------------

## Reconstruit tout (pièces sans propriétaire : jamais enregistrées).
func _rebuild() -> void:
	for child in get_children():
		if child.owner == null:
			remove_child(child)
			child.free()
	_materials.clear()
	_tools.clear()
	steer_pivots.clear()
	wheels.clear()
	wheel_radii.clear()
	side_gun_pivots.clear()
	wheel_pivots.clear()
	arm_pivots.clear()
	cabin_lights.clear()
	stations.clear()
	head_wheel_lost = false
	wrecked = false
	_make_materials()
	_build_hull()
	_build_front()
	_build_flanks()
	_build_deck()
	_build_neck()
	_build_interior_lining()
	_build_smoke_launchers()
	_commit("Body")
	_build_interior()
	cabin = _commit("Cabin")
	# Aménagement : jamais découpé par la caisse transparente.
	cabin.set_meta(VehicleCutaway.KEEP_META, true)
	_build_stations()
	_build_cabin_lights()
	_build_second_knuckles()
	_commit("Arms")
	for side: float in [-1.0, 1.0]:
		var root := Vector3(side * ARM_ROOT.x, ARM_ROOT.y, ARM_ROOT.z)
		var arm := _pivot(self, "Arm", root)
		_build_arm(side, root)
		_commit("Arm", arm)
		arm_pivots.append(arm)
	_build_rear_running_gear()
	_commit("RunningGear")
	_build_livery()
	_commit("Livery")
	turret = _pivot(self, "Turret", TURRET_PIVOT)
	_build_dome()
	_build_dome_details()
	_build_under_dome()
	dome_body = VehiclePart.new()
	dome_body.name = "DomeBody"
	dome_body.collision_layer = 0
	dome_body.collision_mask = 0
	turret.add_child(dome_body)
	_commit("Dome", dome_body)
	cradle = _pivot(dome_body, "Guns", GUN_PIVOT)
	_build_guns()
	_commit("Barrels", cradle)
	gun_pivot = _pivot(self, "GunAim", TURRET_PIVOT)
	for mount: Vector3 in BALL_MOUNTS:
		var pivot := _pivot(self, "BallMount", mount)
		pivot.rotation.y = -signf(mount.x) * PI * 0.5
		_build_ball_mount(signf(mount.x))
		_commit("Gun", pivot)
		side_gun_pivots.append(pivot)
	for i in 2:
		for s: float in [-1.0, 1.0]:
			var hub: Vector2 = FRONT_WHEELS[i]
			var at := Vector3(s * hub.x, FRONT_RADIUS, hub.y)
			# Roue de tête : portée par le bras (elle le suit).
			var parent: Node3D = arm_pivots[0 if s < 0.0 else 1] if i == 0 else self
			_build_viper_wheel(at - (parent.position if parent != self else Vector3.ZERO), s, FRONT_RADIUS, FRONT_WIDTH, false, s * FRONT_TOE, true, parent)
	for z: float in REAR_AXLES:
		for s: float in [-1.0, 1.0]:
			_build_viper_wheel(Vector3(s * REAR_TRACK, REAR_RADIUS, z), s, REAR_RADIUS, REAR_WIDTH, true, 0.0, false)
	_pose_guns()


func _make_materials() -> void:
	var desert := livery == Livery.SAND
	if desert:
		_materials[&"camo"] = _camo(1.0)
		_materials[&"panel"] = _camo(0.86)
		_materials[&"edge"] = _camo(1.1)
	else:
		var olive := Color(0.33, 0.36, 0.22)
		_materials[&"camo"] = _plain(olive, 0.85, 0.1)
		_materials[&"panel"] = _plain(olive.darkened(0.15), 0.85, 0.1)
		_materials[&"edge"] = _plain(olive.lightened(0.1), 0.8, 0.1)
	var base := Color(0.55, 0.49, 0.37) if desert else Color(0.3, 0.33, 0.2)
	_materials[&"under"] = _plain(base.darkened(0.3), 0.9, 0.1)
	_materials[&"hub"] = _plain(base.darkened(0.12), 0.7, 0.2)
	_materials[&"seam"] = _plain(base.darkened(0.55), 0.9, 0.0)
	_materials[&"dark"] = _plain(Color(0.08, 0.08, 0.08), 0.7, 0.3)
	_materials[&"metal"] = _plain(Color(0.24, 0.24, 0.23), 0.45, 0.65)
	_materials[&"barrel"] = _plain(Color(0.3, 0.28, 0.24) if desert else Color(0.22, 0.23, 0.21), 0.5, 0.55)
	_materials[&"tyre"] = _plain(Color(0.06, 0.06, 0.055), 0.95, 0.0)
	_materials[&"rubber"] = _plain(Color(0.04, 0.04, 0.04), 0.9, 0.0)
	_materials[&"white"] = _glow(Color(1.0, 0.95, 0.85))
	_materials[&"red"] = _glow(Color(0.85, 0.06, 0.04))
	_materials[&"amber"] = _glow(Color(1.0, 0.5, 0.08))
	var visor := _plain(Color(0.45, 0.06, 0.06), 0.3, 0.2)
	visor.emission_enabled = true
	visor.emission = Color(0.5, 0.04, 0.03)
	visor.emission_energy_multiplier = 0.6
	_materials[&"visor"] = visor
	var glass := _plain(Color(0.08, 0.1, 0.12), 0.08, 0.6)
	_materials[&"glass"] = glass
	_materials[&"dust"] = _stain(Color(0.5, 0.42, 0.3, 0.45))
	# Intérieur : plancher, habillage, consoles, sièges, écrans.
	_materials[&"floor"] = _plain(Color(0.5, 0.52, 0.48), 0.85, 0.05)
	_materials[&"tread"] = _plain(Color(0.3, 0.31, 0.29), 0.9, 0.05)
	_materials[&"lining"] = _plain(Color(0.6, 0.62, 0.57), 0.8, 0.05)
	_materials[&"console"] = _plain(Color(0.2, 0.22, 0.21), 0.6, 0.35)
	_materials[&"seat"] = _plain(Color(0.13, 0.12, 0.1), 0.95, 0.0)
	_materials[&"strap"] = _plain(Color(0.3, 0.28, 0.17), 0.95, 0.0)
	_materials[&"screen"] = _screen(Color(0.2, 0.85, 0.45))
	_materials[&"screen_blue"] = _screen(Color(0.25, 0.55, 1.0))
	_materials[&"soot"] = _stain(Color(0.05, 0.05, 0.04, 0.35))


const CAMO_CODE := """
shader_type spatial;
uniform vec3 tone_a : source_color = vec3(0.80, 0.72, 0.57);
uniform vec3 tone_b : source_color = vec3(0.64, 0.56, 0.41);
uniform vec3 tone_c : source_color = vec3(0.50, 0.50, 0.37);
uniform vec3 tone_d : source_color = vec3(0.37, 0.31, 0.23);
uniform float cell = 0.28;
uniform float shade = 1.0;
uniform float fade = 0.0;
varying vec3 local_pos;
void vertex() {
	local_pos = VERTEX;
}
float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
void fragment() {
	vec3 q = floor(local_pos / cell) + 0.5;
	float n = noise(q * 0.17) * 0.55 + noise(q * 0.45 + 7.0) * 0.45;
	vec3 c = tone_a;
	if (n > 0.40) { c = tone_b; }
	if (n > 0.53) { c = tone_c; }
	if (n > 0.64) { c = tone_d; }
	ALBEDO = c * shade;
	ROUGHNESS = 0.85;
	METALLIC = 0.08;
	%ALPHA%
}
"""

static var _camo_shader: Shader
static var _camo_fade_shader: Shader
static var _camo_cut_shader: Shader

## Camouflage numérique : pavés de `cell` m (repère du maillage), quatre
## tons tirés d'un bruit à deux échelles ; `shade` éclaircit ou assombrit.
## Variante transparente (uniforme `fade`) pour l'occlusion (`MeshFade`).
func _camo(shade: float) -> ShaderMaterial:
	if _camo_shader == null:
		_camo_shader = Shader.new()
		_camo_shader.code = CAMO_CODE.replace("%ALPHA%", "")
		_camo_fade_shader = Shader.new()
		_camo_fade_shader.code = CAMO_CODE.replace("%ALPHA%", "ALPHA = 1.0 - fade;")
		_camo_cut_shader = Shader.new()
		_camo_cut_shader.code = VehicleCutaway.inject(CAMO_CODE.replace("%ALPHA%", VehicleCutaway.FRAGMENT))
	var material := ShaderMaterial.new()
	material.shader = _camo_shader
	material.set_shader_parameter(&"shade", shade)
	material.set_meta(MeshFade.FADE_SHADER_META, _camo_fade_shader)
	material.set_meta(VehicleCutaway.CUT_META, _camo_cut_shader)
	return material


## Salissure : couleur translucide, sans ombre portée.
## Écran allumé : sombre, à lueur modérée.
func _screen(color: Color) -> StandardMaterial3D:
	var material := _plain(color.darkened(0.6), 0.2, 0.0)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.4
	return material


static func _stain(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


# --- Outils de forme ----------------------------------------------------------------

func _pivot(parent: Node3D, node_name: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = at
	parent.add_child(node)
	return node


## Couronne d'axe vertical (rayons intérieur et extérieur) entre `y0` et `y1`.
func _annulus(key: StringName, center: Vector3, y0: float, y1: float, inner: float, outer: float, sides: int) -> void:
	for k in sides:
		var a := TAU * (k + 0.5) / sides
		var b := TAU * (k + 1.5) / sides
		var da := Vector3(cos(a), 0.0, sin(a))
		var db := Vector3(cos(b), 0.0, sin(b))
		var lo := center + Vector3.UP * y0
		var hi := center + Vector3.UP * y1
		var mid := center + Vector3.UP * ((y0 + y1) * 0.5) + (da + db).normalized() * (inner + outer) * 0.5
		_quad(key, lo + da * outer, lo + db * outer, hi + db * outer, hi + da * outer, mid)
		_quad(key, lo + da * inner, lo + db * inner, hi + db * inner, hi + da * inner, mid)
		_quad(key, hi + da * inner, hi + db * inner, hi + db * outer, hi + da * outer, mid)


## Pavé orienté (`basis`, colonnes unitaires) de centre `center`.
func _obox(key: StringName, center: Vector3, basis: Basis, size: Vector3) -> void:
	var h := size * 0.5
	var c: Array[Vector3] = []
	for i in 8:
		c.append(center + basis * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	for face: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		_quad(key, c[face[0]], c[face[1]], c[face[2]], c[face[3]], center)


## Poutre de section `width` × `height` de `a` à `b` (`up` : son haut).
func _beam(key: StringName, a: Vector3, b: Vector3, width: float, height: float, up: Vector3 = Vector3.UP) -> void:
	var along := (b - a).normalized()
	var side := up.cross(along).normalized()
	if side.length_squared() < 0.01:
		side = Vector3.RIGHT
	var top := along.cross(side).normalized()
	_obox(key, (a + b) * 0.5, Basis(side, top, along), Vector3(width, height, a.distance_to(b)))


## Tuyau en segments droits passant par `points`.
func _tube(key: StringName, points: Array, radius: float, sides: int = 8) -> void:
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var extend := (b - a).normalized() * radius * 0.5
		_cylinder(key, a - (extend if i > 0 else Vector3.ZERO), b, radius, sides)


## Disque d'axe `normal` (épaisseur `thickness`) centré sur `center`.
func _disc(key: StringName, center: Vector3, normal: Vector3, radius: float, thickness: float, sides: int = 16) -> void:
	_cylinder(key, center - normal * thickness * 0.5, center + normal * thickness * 0.5, radius, sides)


## Sphère à facettes (ou demi-sphère au-dessus de son équateur si `half`).
func _sphere(key: StringName, center: Vector3, radius: float, half: bool = false, sides: int = 12, rings: int = 6) -> void:
	var lat0 := 0.0 if half else -PI * 0.5
	for r in rings:
		var a0 := lerpf(lat0, PI * 0.5, float(r) / rings)
		var a1 := lerpf(lat0, PI * 0.5, float(r + 1) / rings)
		for k in sides:
			var b0 := TAU * k / sides
			var b1 := TAU * (k + 1) / sides
			var p := func(a: float, b: float) -> Vector3:
				return center + Vector3(cos(a) * cos(b), sin(a), cos(a) * sin(b)) * radius
			var q0: Vector3 = p.call(a0, b0)
			var q1: Vector3 = p.call(a0, b1)
			var q2: Vector3 = p.call(a1, b1)
			var q3: Vector3 = p.call(a1, b0)
			if r == rings - 1:
				_tri(key, q0, q1, q2, center)
			else:
				_quad(key, q0, q1, q2, q3, center)
	if half:
		for k in sides:
			var b0 := TAU * k / sides
			var b1 := TAU * (k + 1) / sides
			_tri(key, center, center + Vector3(cos(b0), 0.0, sin(b0)) * radius, center + Vector3(cos(b1), 0.0, sin(b1)) * radius, center + Vector3.UP * radius)


## Grille à lames sur une face : `normal` sortant, `up` le long des lames
## empilées, `count` lames.
func _grille(center: Vector3, normal: Vector3, up: Vector3, width: float, height: float, count: int) -> void:
	var right := up.cross(normal).normalized()
	var basis := Basis(right, up, normal)
	_obox(&"dark", center, basis, Vector3(width, height, 0.04))
	for k in count:
		var y := -height * 0.5 + height * (k + 0.5) / count
		_obox(&"panel", center + up * y + normal * 0.04, Basis(right, up.rotated(right, -0.5), normal.rotated(right, -0.5)), Vector3(width * 0.94, 0.05, height / count * 0.9))


## Anneaux de sections [z, demi-largeur, bas, haut, chanfreins] le long de z,
## décalés de `x`.
static func _rings(rows: Array, x: float = 0.0) -> Array[PackedVector3Array]:
	var rings: Array[PackedVector3Array] = []
	for row: Array in rows:
		rings.append(FacetModel.ring(Vector3(x, 0.0, row[0]), Vector3.RIGHT, Vector3.UP, row[1], row[2], row[3], row[4], row[5]))
	return rings


## Interpolation d'une table de sections à l'abscisse `at` (colonne 0).
static func _lerp_row(rows: Array, at: float) -> Array:
	if at <= rows[0][0]:
		return rows[0]
	for k in rows.size() - 1:
		var a: Array = rows[k]
		var b: Array = rows[k + 1]
		if at <= b[0]:
			var t := inverse_lerp(a[0], b[0], at)
			var row := []
			for i in a.size():
				row.append(lerpf(a[i], b[i], t))
			return row
	return rows[rows.size() - 1]


## Hauteur du dessus de la caisse avant à l'abscisse `z`.
static func hull_top(z: float) -> float:
	return _lerp_row(HULL, z)[3]


# --- Caisse ---------------------------------------------------------------------------

func _build_hull() -> void:
	_loft(_rings(HULL), func(_s: int, i: int) -> StringName: return &"under" if i == 3 or i == 4 else &"camo")
	# Poste surélevé (le bloc marqué) sur le toit, derrière le glacis.
	_obox(&"camo", Vector3(0.0, 7.55, -2.95), Basis.IDENTITY, Vector3(4.8, 0.7, 3.0))
	_obox(&"edge", Vector3(0.0, 7.93, -2.95), Basis.IDENTITY, Vector3(4.4, 0.08, 2.6))
	# Châssis : deux longerons sous tout l'engin, traverses.
	for s: float in [-1.0, 1.0]:
		_obox(&"under", Vector3(s * 1.25, 2.75, 2.6), Basis.IDENTITY, Vector3(0.6, 0.8, 22.0))
	for z: float in [-6.0, -1.0, 3.6, 7.4, 11.8]:
		_obox(&"under", Vector3(0.0, 2.6, z), Basis.IDENTITY, Vector3(2.6, 0.4, 0.5))
	# Épaulements : portent les bras avant, feux en façade.
	for s: float in [-1.0, 1.0]:
		var rows := [[-8.5, 1.25, 3.6, 6.0, 0.4, 0.3], [-4.0, 1.25, 3.6, 6.0, 0.4, 0.3]]
		_loft(_rings(rows, s * 3.85), func(_s: int, _i: int) -> StringName: return &"camo")
		_obox(&"panel", Vector3(s * 3.85, 4.75, -8.53), Basis.IDENTITY, Vector3(2.0, 1.1, 0.06))
		_obox(&"dark", Vector3(s * 3.85, 4.75, -8.56), Basis.IDENTITY, Vector3(1.4, 0.32, 0.04))
		_obox(&"red", Vector3(s * 3.85, 4.75, -8.6), Basis.IDENTITY, Vector3(1.2, 0.16, 0.04))
		_obox(&"amber", Vector3(s * 4.95, 5.5, -8.55), Basis.IDENTITY, Vector3(0.22, 0.22, 0.06))
		# Capot boulonné sur le dessus de l'épaulement.
		_obox(&"panel", Vector3(s * 3.85, 6.03, -6.2), Basis.IDENTITY, Vector3(1.8, 0.08, 3.2))
		for k in 5:
			_obox(&"dark", Vector3(s * (3.0 + k * 0.42), 6.09, -7.7), Basis.IDENTITY, Vector3(0.08, 0.05, 0.08))
			_obox(&"dark", Vector3(s * (3.0 + k * 0.42), 6.09, -4.7), Basis.IDENTITY, Vector3(0.08, 0.05, 0.08))


## Façade : phares, plaque, feux carrés, coupole vitrée du chef, mitrailleuses
## sur pivot, jambes de force vers les bras.
func _build_front() -> void:
	var face := -8.73
	_obox(&"panel", Vector3(0.0, 3.3, face), Basis.IDENTITY, Vector3(2.0, 1.0, 0.06))
	for s: float in [-1.0, 1.0]:
		_obox(&"dark", Vector3(s * 1.4, 3.3, face - 0.01), Basis.IDENTITY, Vector3(0.5, 1.1, 0.06))
		for k in 3:
			_disc(&"white" if k == 1 else &"amber", Vector3(s * 1.4, 2.95 + k * 0.35, face - 0.05), Vector3.BACK, 0.13, 0.06, 10)
		_obox(&"dark", Vector3(s * 2.05, 3.4, face + 0.12), Basis.IDENTITY, Vector3(0.36, 0.36, 0.06))
		_obox(&"white", Vector3(s * 2.05, 3.4, face + 0.08), Basis.IDENTITY, Vector3(0.18, 0.18, 0.04))
		# Anneaux de remorquage.
		_disc(&"metal", Vector3(s * 0.7, 2.85, face - 0.1), Vector3.RIGHT, 0.16, 0.1, 8)
	# Rebord du glacis et poignées.
	_beam(&"edge", Vector3(-2.3, 3.95, -8.68), Vector3(2.3, 3.95, -8.68), 0.12, 0.12)
	for x in [-1.5, -0.5, 0.5, 1.5]:
		_beam(&"metal", Vector3(x, 4.7, -8.15), Vector3(x + 0.5, 4.7, -8.15), 0.05, 0.05)
	# Plaques rapportées sur le glacis.
	var slope := atan2(6.2 - 4.6, 2.0)
	var glacis := Basis(Vector3.RIGHT, slope)
	_obox(&"panel", Vector3(0.0, 5.45, -7.15), glacis, Vector3(3.6, 0.07, 1.6))
	for s: float in [-1.0, 1.0]:
		_obox(&"edge", Vector3(s * 1.95, 5.5, -7.1), glacis, Vector3(0.6, 0.1, 1.2))
	# Coupole du chef : embase, verrière sombre, cerclage, épiscopes.
	var cupola := Vector3(0.0, hull_top(-5.6), -5.6)
	_cylinder(&"camo", cupola, cupola + Vector3.UP * 0.35, 0.9, 16)
	_cylinder(&"metal", cupola + Vector3.UP * 0.33, cupola + Vector3.UP * 0.42, 0.82, 16)
	_sphere(&"glass", cupola + Vector3.UP * 0.42, 0.74, true, 14, 5)
	for k in 4:
		var a := -PI * 0.5 + (k - 1.5) * 0.45
		var dir := Vector3(cos(a), 0.0, sin(a))
		_beam(&"metal", cupola + Vector3.UP * 0.42 + dir * 0.74, cupola + Vector3.UP * 1.1 + dir * 0.1, 0.06, 0.06, dir.cross(Vector3.UP))
	_disc(&"metal", cupola + Vector3.UP * 1.14, Vector3.UP, 0.18, 0.06, 10)
	# Mitrailleuses sur pivot, de part et d'autre du glacis.
	for s: float in [-1.0, 1.0]:
		var foot := Vector3(s * 1.8, hull_top(-7.3), -7.3)
		_cylinder(&"metal", foot, foot + Vector3(0.0, 1.5, -0.25), 0.07, 8)
		_machine_gun(foot + Vector3(0.0, 1.6, -0.3), Vector3(s * 0.1, 0.45, -1.0).normalized(), false)
	# Antenne fouet sur le poste.
	_cylinder(&"dark", Vector3(-1.9, 7.9, -1.8), Vector3(-1.9, 10.6, -2.3), 0.035, 6)
	_disc(&"metal", Vector3(-1.9, 7.95, -1.8), Vector3.UP, 0.14, 0.1, 8)


## Mitrailleuse (boîtier, canon, cache-flamme, caisse de bandes) pointée
## selon `dir` ; jumelée si `twin`.
func _machine_gun(at: Vector3, dir: Vector3, twin: bool) -> void:
	var side := dir.cross(Vector3.UP).normalized()
	if side.length_squared() < 0.01:
		side = Vector3.RIGHT
	var up := side.cross(dir).normalized()
	var basis := Basis(side, up, -dir)
	_obox(&"metal", at, basis, Vector3(0.24, 0.26, 0.9))
	_obox(&"dark", at + up * 0.02 - side * 0.2, basis, Vector3(0.18, 0.2, 0.34))
	for k in (2 if twin else 1):
		var offset := side * ((k - 0.5) * 0.22 if twin else 0.0)
		var start := at + dir * 0.45 + offset
		_cylinder(&"dark", start, start + dir * 1.25, 0.045, 6)
		_cylinder(&"dark", start + dir * 1.1, start + dir * 1.35, 0.07, 6)


## Flancs de la caisse : trappe ronde, grilles, rotule et sa tige, durites,
## tambours d'admission, poulie, marchepieds.
func _build_flanks() -> void:
	for s: float in [-1.0, 1.0]:
		var wall := s * 2.82
		var out := Vector3(s, 0.0, 0.0)
		# Trappe ronde boulonnée, croisillon.
		var hatch := Vector3(wall, 5.1, -3.6)
		_disc(&"panel", hatch, out, 1.12, 0.1, 20)
		_disc(&"camo", hatch + out * 0.07, out, 0.95, 0.06, 20)
		_beam(&"seam", hatch + out * 0.11 + Vector3(0, 0.9, 0), hatch + out * 0.11 - Vector3(0, 0.9, 0), 0.04, 0.03, out)
		_beam(&"seam", hatch + out * 0.11 + Vector3(0, 0, 0.9), hatch + out * 0.11 - Vector3(0, 0, 0.9), 0.04, 0.03, out)
		for k in 12:
			var a := TAU * k / 12.0
			_obox(&"dark", hatch + out * 0.08 + Vector3(0.0, sin(a), cos(a)) * 1.02, Basis.IDENTITY, Vector3(0.08, 0.08, 0.08))
		_obox(&"metal", hatch + out * 0.14 + Vector3(0, 0, 0.55), Basis.IDENTITY, Vector3(0.08, 0.14, 0.3))
		# Grilles verticales à lames.
		for z: float in [-2.0, -0.9]:
			_obox(&"panel", Vector3(wall + s * 0.03, 5.3, z), Basis.IDENTITY, Vector3(0.06, 1.5, 0.6))
			_grille(Vector3(wall + s * 0.07, 5.3, z), out, Vector3.UP, 0.42, 1.2, 6)
		# Rotule et tige le long du plateau.
		var ball := Vector3(s * 3.05, 5.45, 0.5)
		_disc(&"panel", ball - out * 0.2, out, 0.75, 0.2, 14)
		_sphere(&"metal", ball, 0.58, false, 12, 6)
		_cylinder(&"metal", ball, Vector3(s * 3.12, 5.45, 5.2), 0.12, 8)
		_cylinder(&"camo", Vector3(s * 3.12, 5.45, 3.0), Vector3(s * 3.12, 5.45, 4.6), 0.2, 8)
		# Durites noires qui plongent vers le châssis.
		_tube(&"rubber", [Vector3(s * 2.95, 4.6, -0.2), Vector3(s * 3.05, 4.1, 0.6), Vector3(s * 3.1, 3.5, 1.6), Vector3(s * 3.1, 3.4, 3.4), Vector3(s * 3.05, 3.7, 4.4)], 0.13, 8)
		_tube(&"rubber", [Vector3(s * 2.92, 4.9, -1.2), Vector3(s * 3.0, 4.2, -0.6), Vector3(s * 3.02, 3.0, 0.4), Vector3(s * 3.0, 2.9, 2.6)], 0.09, 8)
		_tube(&"rubber", [Vector3(s * 2.95, 3.6, -1.6), Vector3(s * 3.0, 3.0, -0.8), Vector3(s * 3.05, 2.7, 0.8)], 0.11, 8)
		# Tambours d'admission (grilles rondes) sous l'épaulement.
		for z: float in [-6.75, -5.0]:
			var drum := Vector3(s * 2.9, 2.85, z)
			_disc(&"panel", drum, out, 0.9, 0.5, 18)
			_disc(&"dark", drum + out * 0.26, out, 0.72, 0.04, 18)
			for k in 7:
				var y := -0.55 + k * 0.18
				var half := sqrt(maxf(0.72 * 0.72 - y * y, 0.0))
				_obox(&"edge", drum + out * 0.3 + Vector3(0.0, y, 0.0), Basis(Vector3.RIGHT, 0.4), Vector3(0.05, 0.06, half * 1.9))
			_disc(&"metal", drum + out * 0.32, out, 0.14, 0.06, 8)
		# Poulie et sa bielle.
		var pulley := Vector3(s * 2.95, 2.45, -2.5)
		_disc(&"panel", pulley, out, 0.55, 0.3, 14)
		_disc(&"metal", pulley + out * 0.17, out, 0.22, 0.08, 10)
		_beam(&"metal", pulley + out * 0.1, Vector3(s * 3.0, 3.6, -1.1), 0.14, 0.14)
		# Marchepieds et poignées jusqu'au poste.
		for k in 4:
			_obox(&"metal", Vector3(s * 2.95, 2.4 + k * 0.55, -0.1), Basis.IDENTITY, Vector3(0.3, 0.05, 0.55))
		_cylinder(&"metal", Vector3(s * 2.95, 3.0, 0.25), Vector3(s * 2.95, 5.0, 0.25), 0.035, 6)
		# Échelle du sol aux marchepieds (on monte à bord par là).
		for dz: float in [-0.32, 0.32]:
			_cylinder(&"metal", Vector3(s * 3.12, 0.25, -0.1 + dz), Vector3(s * 2.95, 2.45, -0.1 + dz), 0.04, 6)
		for k in 6:
			var y := 0.45 + k * 0.38
			var x := s * lerpf(3.1, 2.96, y / 2.45)
			_cylinder(&"metal", Vector3(x, y, -0.42), Vector3(x, y, 0.22), 0.03, 6)
		# Boîtes et coffres du bas de caisse.
		_obox(&"panel", Vector3(s * 2.92, 2.6, -3.6), Basis.IDENTITY, Vector3(0.3, 0.9, 1.6))
		_obox(&"camo", Vector3(s * 2.9, 6.6, -1.4), Basis.IDENTITY, Vector3(0.3, 0.7, 1.8))


## Plateau arrière : caisse, plaques et trappes, rambarde, garde-boue,
## arrière (grille, feux, crochets), coffres.
func _build_deck() -> void:
	_loft(_rings(DECK), func(_s: int, i: int) -> StringName: return &"under" if i == 3 or i == 4 else &"camo")
	# Plaques du plateau.
	for k in 5:
		var z := 6.4 + k * 1.5
		_obox(&"panel", Vector3(0.0, DECK_TOP + 0.03, z), Basis.IDENTITY, Vector3(4.6, 0.06, 1.35))
	_obox(&"edge", Vector3(-1.2, DECK_TOP + 0.08, 12.3), Basis.IDENTITY, Vector3(1.4, 0.1, 1.0))
	_obox(&"edge", Vector3(1.2, DECK_TOP + 0.08, 12.3), Basis.IDENTITY, Vector3(1.4, 0.1, 1.0))
	# Rambarde : montants et main courante de chaque côté, retour à l'arrière.
	for s: float in [-1.0, 1.0]:
		var x := s * 2.75
		var rail := DECK_TOP + 0.75
		for k in 6:
			var z := 5.4 + k * 1.2
			_cylinder(&"metal", Vector3(x, DECK_TOP, z), Vector3(x, rail, z), 0.06, 6)
		_tube(&"metal", [Vector3(x, DECK_TOP, 4.8), Vector3(x, rail, 5.4), Vector3(x, rail, 11.4), Vector3(x, DECK_TOP, 12.0)], 0.07, 6)
		_cylinder(&"metal", Vector3(x, DECK_TOP + 0.38, 5.4), Vector3(x, DECK_TOP + 0.38, 11.4), 0.04, 6)
		# Bandeau du flanc du plateau, boulons.
		_obox(&"panel", Vector3(s * 3.02, 4.15, 8.0), Basis.IDENTITY, Vector3(0.05, 1.1, 9.0))
		for k in 10:
			_obox(&"dark", Vector3(s * 3.06, 4.62, 3.8 + k * 0.95), Basis.IDENTITY, Vector3(0.05, 0.07, 0.07))
		# Garde-boue devant et derrière les roues jumelées.
		for z: float in [2.1, 12.95]:
			_obox(&"camo", Vector3(s * 4.6, 4.35, z), Basis.IDENTITY, Vector3(3.2, 1.3, 1.7))
			_obox(&"edge", Vector3(s * 4.6, 5.03, z), Basis.IDENTITY, Vector3(3.0, 0.08, 1.5))
			_obox(&"dark", Vector3(s * 4.6, 3.55, z), Basis.IDENTITY, Vector3(3.0, 0.3, 1.5))
		_obox(&"red", Vector3(s * 5.6, 4.5, 13.82), Basis.IDENTITY, Vector3(0.6, 0.22, 0.06))
		_obox(&"amber", Vector3(s * 4.0, 4.5, 13.82), Basis.IDENTITY, Vector3(0.3, 0.22, 0.06))
		_obox(&"amber", Vector3(s * 6.22, 4.5, 2.1), Basis.IDENTITY, Vector3(0.06, 0.2, 0.4))
		# Coffres latéraux entre les essieux.
		_obox(&"panel", Vector3(s * 3.35, 3.95, 7.4), Basis.IDENTITY, Vector3(0.6, 1.0, 2.4))
		_obox(&"metal", Vector3(s * 3.67, 4.1, 7.4), Basis.IDENTITY, Vector3(0.06, 0.12, 1.6))
	# Arrière : grille, feux ronds, crochets, plaque.
	var back := 14.32
	_grille(Vector3(0.0, 4.0, back), Vector3.BACK, Vector3.UP, 1.8, 0.7, 5)
	for s: float in [-1.0, 1.0]:
		_disc(&"red", Vector3(s * 1.6, 4.0, back + 0.02), Vector3.BACK, 0.16, 0.06, 10)
		_disc(&"amber", Vector3(s * 2.1, 4.0, back - 0.05), Vector3.BACK, 0.13, 0.06, 10)
		_obox(&"metal", Vector3(s * 0.9, 3.45, back + 0.15), Basis.IDENTITY, Vector3(0.18, 0.3, 0.3))
	_obox(&"panel", Vector3(0.0, 3.62, back), Basis.IDENTITY, Vector3(0.9, 0.3, 0.05))


## Cou incliné vers l'arrière : tronc, plaques, marques, rotules jumelées,
## grilles et trappe arrière, couronne de la coupole.
func _build_neck() -> void:
	var rings: Array[PackedVector3Array] = []
	for row: Array in NECK:
		rings.append(FacetModel.ring(Vector3(0.0, row[0], row[1]), Vector3.RIGHT, Vector3.BACK, row[2], -float(row[3]), row[3], 0.7, 0.7))
	_loft(rings, func(_s: int, _i: int) -> StringName: return &"camo")
	# Plaque frontale du cou, en gradins.
	var lean := atan2(NECK[3][1] - NECK[0][1], NECK[3][0] - NECK[0][0])
	var front_basis := Basis(Vector3.RIGHT, -lean)
	for k in 3:
		var y := 6.9 + k * 0.9
		var z := float(_lerp_row(NECK, y)[1]) - float(_lerp_row(NECK, y)[3]) - 0.04
		_obox(&"panel", Vector3(0.0, y, z), front_basis, Vector3(2.4 - k * 0.3, 0.7, 0.1))
	for s: float in [-1.0, 1.0]:
		var normal := Vector3(s, 0.18, 0.0).normalized()
		# Plaques rapportées sur les flancs.
		for p: Vector3 in [Vector3(7.2, 1.1, 2.6), Vector3(8.4, 2.6, 2.2)]:
			var y := p.x
			var w := float(_lerp_row(NECK, y)[2])
			_obox(&"panel", Vector3(s * (w + 0.04), y, p.y), Basis(normal, Vector3(-s * 0.18, 1.0, 0.0).normalized(), Vector3.BACK), Vector3(0.08, 0.9, p.z))
		# Bras de la rotule à mitrailleuses jumelées (la rotule : un pivot).
		_beam(&"panel", Vector3(s * 2.2, 8.5, 2.0), Vector3(s * 2.75, 8.5, 2.0), 0.5, 0.5)
		_disc(&"panel", Vector3(s * 2.72, 8.5, 2.0), Vector3(s, 0, 0), 0.62, 0.12, 14)
		# Mitrailleuse sur l'épaulement, pointée vers le haut et l'extérieur.
		var post := Vector3(s * 4.3, 6.0, -5.2)
		_cylinder(&"metal", post, post + Vector3.UP * 0.6, 0.12, 8)
		_machine_gun(post + Vector3(0.0, 0.75, 0.0), Vector3(s * 0.8, 0.55, -0.25).normalized(), true)
		# Grilles sur le dos du cou.
		var y_vent := 7.4
		var back_z := float(_lerp_row(NECK, y_vent)[1]) + float(_lerp_row(NECK, y_vent)[3])
		_obox(&"panel", Vector3(s * 1.55, y_vent, back_z - 0.05), front_basis, Vector3(0.9, 1.5, 0.2))
		_grille(Vector3(s * 1.55, y_vent, back_z + 0.08), Vector3.BACK, Vector3.UP, 0.6, 1.1, 6)
	# Trappe arrière vitrée entre les grilles, cadre.
	var y_hatch := 7.0
	var back := float(_lerp_row(NECK, y_hatch)[1]) + float(_lerp_row(NECK, y_hatch)[3])
	_obox(&"edge", Vector3(0.0, y_hatch, back), Basis.IDENTITY, Vector3(1.6, 1.6, 0.14))
	_obox(&"glass", Vector3(0.0, y_hatch + 0.25, back + 0.06), Basis.IDENTITY, Vector3(1.1, 0.6, 0.06))
	_tube(&"metal", [Vector3(-0.5, y_hatch - 0.6, back + 0.1), Vector3(-0.5, y_hatch + 0.9, back + 0.5), Vector3(0.5, y_hatch + 0.9, back + 0.5), Vector3(0.5, y_hatch - 0.6, back + 0.1)], 0.05, 6)
	# Couronne sous la coupole.
	var top := Vector3(0.0, NECK[3][0], NECK[3][1])
	_cylinder(&"panel", top - Vector3.UP * 0.2, top + Vector3.UP * 0.25, 2.35, 24)
	_cylinder(&"metal", top + Vector3.UP * 0.25, top + Vector3.UP * 0.35, 2.15, 24)


## Rotule (repère du pivot, bouche vers −Z) : boule, collier, mitrailleuses
## jumelées.
func _build_ball_mount(_side: float) -> void:
	_sphere(&"camo", Vector3.ZERO, 0.55, false, 12, 6)
	_disc(&"metal", Vector3(0.0, 0.0, -0.45), Vector3.FORWARD, 0.32, 0.1, 10)
	_machine_gun(Vector3(0.0, 0.0, -0.65), Vector3.FORWARD, true)


# --- Intérieur -------------------------------------------------------------------

## Plancher de la cabine basse (dessus), plateforme des tireurs sous la
## coupole (dessus) ; voir `Viper.CREW_SEATS`.
const CABIN_FLOOR := 5.6
const TURRET_FLOOR := 8.3
## Cabine basse : demi-largeur, avant et arrière (z) ; plateforme : demi-
## largeur, avant et arrière.
const CABIN_HALF := 2.5
const CABIN_FRONT := -5.3
const CABIN_BACK := 1.6
const PLATFORM_HALF := 2.0
## Habillage des parois : demi-largeur, haut des flancs, haut de la paroi
## avant (sous la coque, qui s'abaisse vers l'avant).
const LINING_HALF := 2.4
const LINING_TOP := 6.55
const LINING_FRONT_TOP := 6.35
const PLATFORM_FRONT := 0.6
const PLATFORM_BACK := 4.4
## Places, comme `Viper.CREW_SEATS` (conducteur, tireur, rotules droite et
## gauche, passagers).
const CREW_SEATS: Array[Vector3] = [
	Vector3(-0.8, 5.6, -3.4), Vector3(0.0, 8.3, 2.6), Vector3(1.6, 8.3, 2.0), Vector3(-1.6, 8.3, 2.0),
	Vector3(0.9, 5.6, -3.4), Vector3(-0.9, 5.6, -1.8), Vector3(0.9, 5.6, -1.8), Vector3(0.0, 5.6, -0.4),
]


## Habillage clair des parois (la coque, vue de l'intérieur, n'a pas de
## face) : il se découpe avec elle.
func _build_interior_lining() -> void:
	# Sous les chanfreins de la coque : il ne doit jamais en dépasser.
	var low := CABIN_FLOOR
	var high := LINING_TOP
	var depth := CABIN_BACK - CABIN_FRONT
	var mid := (CABIN_BACK + CABIN_FRONT) * 0.5
	for s: float in [-1.0, 1.0]:
		_box(&"lining", Vector3(s * LINING_HALF, (low + high) * 0.5, mid), Vector3(0.08, high - low, depth))
		_box(&"lining", Vector3(s * (PLATFORM_HALF - 0.05), TURRET_FLOOR + 0.45, (PLATFORM_FRONT + 1.4 + PLATFORM_BACK) * 0.5), Vector3(0.08, 0.9, PLATFORM_BACK - PLATFORM_FRONT - 1.4))
	_box(&"lining", Vector3(0.0, (low + LINING_FRONT_TOP) * 0.5, CABIN_FRONT - 0.05), Vector3(LINING_HALF * 2.0, LINING_FRONT_TOP - low, 0.08))
	_box(&"lining", Vector3(0.0, (low + TURRET_FLOOR) * 0.5, CABIN_BACK + 0.05), Vector3(LINING_HALF * 2.0, TURRET_FLOOR - low, 0.08))
	_box(&"lining", Vector3(0.0, TURRET_FLOOR + 0.45, PLATFORM_BACK - 0.05), Vector3((PLATFORM_HALF - 0.1) * 2.0, 0.9, 0.08))


## Aménagement : planchers, échelle entre les deux niveaux, sièges, poste de
## pilotage, baies d'ordinateurs, consoles des tireurs.
func _build_interior() -> void:
	# Planchers à larmes (bandes sombres) et garde-corps de la plateforme.
	var depth := CABIN_BACK - CABIN_FRONT
	_box(&"floor", Vector3(0.0, CABIN_FLOOR - 0.1, (CABIN_BACK + CABIN_FRONT) * 0.5), Vector3(CABIN_HALF * 2.0, 0.2, depth))
	var z := CABIN_FRONT + 0.4
	while z < CABIN_BACK - 0.2:
		_box(&"tread", Vector3(0.0, CABIN_FLOOR + 0.005, z), Vector3(CABIN_HALF * 2.0 - 0.3, 0.01, 0.08))
		z += 0.6
	_box(&"floor", Vector3(0.0, TURRET_FLOOR - 0.1, (PLATFORM_FRONT + PLATFORM_BACK) * 0.5), Vector3(PLATFORM_HALF * 2.0, 0.2, PLATFORM_BACK - PLATFORM_FRONT))
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * PLATFORM_HALF * 0.85, TURRET_FLOOR + 0.9, PLATFORM_FRONT + 0.05)
		var b := Vector3(s * 0.55, TURRET_FLOOR + 0.9, PLATFORM_FRONT + 0.05)
		_cylinder(&"metal", a, b, 0.035, 6)
		_cylinder(&"metal", Vector3(a.x, TURRET_FLOOR, a.z), a, 0.035, 6)
		_cylinder(&"metal", Vector3(b.x, TURRET_FLOOR, b.z), b, 0.035, 6)
	# Échelle de la cabine à la plateforme.
	var foot := Vector3(0.0, CABIN_FLOOR, CABIN_BACK - 0.35)
	var top := Vector3(0.0, TURRET_FLOOR, PLATFORM_FRONT + 0.1)
	for s: float in [-1.0, 1.0]:
		_cylinder(&"metal", foot + Vector3(s * 0.32, 0, 0), top + Vector3(s * 0.32, 0.5, 0), 0.04, 6)
	for k in 7:
		var at := foot.lerp(top, (k + 0.5) / 7.0)
		_cylinder(&"metal", at + Vector3(-0.32, 0, 0), at + Vector3(0.32, 0, 0), 0.03, 6)
	for index in CREW_SEATS.size():
		if not STATION_SEATS.has(index):
			_seat(CREW_SEATS[index])
	_build_cockpit()
	_build_computers()


## Siège baquet derrière la place `at` (pieds de l'opérateur, face à -z) :
## pied, assise, dossier, appui-tête, harnais.
func _seat(at: Vector3) -> void:
	_cylinder(&"metal", at + Vector3(0, 0, 0.32), at + Vector3(0, 0.36, 0.32), 0.06, 8)
	_box(&"metal", at + Vector3(0, 0.02, 0.32), Vector3(0.4, 0.04, 0.4))
	_box(&"seat", at + Vector3(0, 0.42, 0.32), Vector3(0.58, 0.12, 0.52))
	_box(&"seat", at + Vector3(0, 0.88, 0.62), Vector3(0.58, 0.82, 0.12))
	_box(&"seat", at + Vector3(0, 1.38, 0.64), Vector3(0.34, 0.2, 0.1))
	for s: float in [-1.0, 1.0]:
		_box(&"seat", at + Vector3(s * 0.31, 0.6, 0.45), Vector3(0.06, 0.28, 0.4))
		_box(&"strap", at + Vector3(s * 0.12, 0.9, 0.555), Vector3(0.05, 0.6, 0.01))


## Poste de pilotage devant le conducteur (gauche) et le chef de bord
## (droite) : tableau de bord incliné, écrans, volant, pédales, épiscopes,
## panneau d'interrupteurs au plafond.
func _build_cockpit() -> void:
	var front := CABIN_FRONT
	_box(&"console", Vector3(0.0, CABIN_FLOOR + 0.35, front + 0.45), Vector3(CABIN_HALF * 2.0 - 0.1, 0.7, 0.8))
	var tilt := Basis(Vector3.RIGHT, -0.5)
	_obox(&"console", Vector3(0.0, CABIN_FLOOR + 0.95, front + 0.35), tilt, Vector3(CABIN_HALF * 2.0 - 0.1, 0.6, 0.5))
	for x: float in [-0.8, 0.9]:
		# Deux écrans par poste sur le pupitre incliné, voyants.
		_obox(&"screen" if x < 0.0 else &"screen_blue", Vector3(x - 0.28, CABIN_FLOOR + 1.0, front + 0.585), tilt, Vector3(0.42, 0.32, 0.02))
		_obox(&"screen", Vector3(x + 0.28, CABIN_FLOOR + 1.0, front + 0.585), tilt, Vector3(0.42, 0.32, 0.02))
		for k in 4:
			_obox(&"red" if k == 0 else &"amber", Vector3(x - 0.3 + k * 0.2, CABIN_FLOOR + 0.74, front + 0.86), tilt, Vector3(0.06, 0.04, 0.02))
		# Épiscopes dans la paroi avant.
		_box(&"glass", Vector3(x, CABIN_FLOOR + 1.35, front + 0.02), Vector3(0.6, 0.16, 0.06))
		_box(&"console", Vector3(x, CABIN_FLOOR + 1.35, front + 0.08), Vector3(0.7, 0.24, 0.08))
	# Volant et colonne du conducteur, pédales.
	var driver := CREW_SEATS[0]
	var hub := driver + Vector3(0.0, 0.95, -0.55)
	_cylinder(&"metal", Vector3(driver.x, CABIN_FLOOR + 0.7, front + 0.85), hub, 0.05, 8)
	var normal := Vector3(0.0, 0.5, 1.0).normalized()
	var u := Vector3.RIGHT
	var v := normal.cross(u)
	for k in 12:
		var a := TAU * k / 12.0
		var b := TAU * (k + 1) / 12.0
		_cylinder(&"rubber", hub + (u * cos(a) + v * sin(a)) * 0.2, hub + (u * cos(b) + v * sin(b)) * 0.2, 0.025, 5)
	_cylinder(&"metal", hub - u * 0.2, hub + u * 0.2, 0.02, 5)
	for k in 2:
		_obox(&"metal", Vector3(driver.x - 0.15 + k * 0.3, CABIN_FLOOR + 0.12, front + 1.05), Basis(Vector3.RIGHT, -0.6), Vector3(0.12, 0.03, 0.22))
	# Levier et panneau d'interrupteurs au plafond.
	_cylinder(&"metal", Vector3(0.05, CABIN_FLOOR, -3.4), Vector3(0.05, CABIN_FLOOR + 0.55, -3.5), 0.03, 6)
	_sphere(&"rubber", Vector3(0.05, CABIN_FLOOR + 0.58, -3.5), 0.06)
	_box(&"console", Vector3(0.0, 6.95, front + 0.9), Vector3(2.4, 0.12, 0.7))
	for k in 8:
		_box(&"amber" if k % 3 else &"red", Vector3(-0.9 + k * 0.26, 6.88, front + 0.9), Vector3(0.05, 0.02, 0.05))


## Baies d'ordinateurs contre les parois de la cabine : armoire, écrans,
## clavier sur tablette, radios.
func _build_computers() -> void:
	for s: float in [-1.0, 1.0]:
		var wall := s * (CABIN_HALF - 0.25)
		var face := wall - s * 0.26
		for zc: float in [-2.6, -0.5]:
			_box(&"console", Vector3(wall, CABIN_FLOOR + 0.7, zc), Vector3(0.5, 1.4, 1.3))
			# Écrans en façade, vers l'allée.
			for k in 2:
				_box(&"screen_blue" if (k + int(zc > -1.0)) % 2 == 0 else &"screen", Vector3(face, CABIN_FLOOR + 1.05, zc - 0.3 + k * 0.6), Vector3(0.02, 0.36, 0.5))
			# Tablette et clavier.
			_box(&"console", Vector3(face - s * 0.15, CABIN_FLOOR + 0.72, zc), Vector3(0.3, 0.04, 1.0))
			_box(&"dark", Vector3(face - s * 0.17, CABIN_FLOOR + 0.75, zc), Vector3(0.18, 0.02, 0.6))
			# Rangées de voyants et radios sous la tablette.
			for k in 5:
				_box(&"amber" if k % 2 else &"white", Vector3(face, CABIN_FLOOR + 0.45, zc - 0.4 + k * 0.2), Vector3(0.02, 0.04, 0.04))
			_box(&"dark", Vector3(face, CABIN_FLOOR + 0.25, zc), Vector3(0.03, 0.2, 0.9))


## Consoles des tireurs sur la plateforme : écran de visée et poignées pour
## la coupole, une console par rotule.
## Postes de tir pivotants (`stations`) : siège, console de visée et, pour
## la coupole, plateau tournant. Chacun dans son repère (pieds de
## l'occupant), jamais découpé.
func _build_stations() -> void:
	for index: int in STATION_SEATS:
		var pivot := _pivot(self, "Station", CREW_SEATS[index])
		var gun: int = STATION_SEATS[index]
		if gun >= 0:
			pivot.rotation.y = -signf(BALL_MOUNTS[gun].x) * PI * 0.5
		if gun < 0:
			_cylinder(&"tread", Vector3.ZERO, Vector3(0.0, 0.03, 0.0), 1.05, 16)
		_seat(Vector3.ZERO)
		_gunner_console(index)
		var mesh := _commit("Station", pivot)
		mesh.set_meta(VehicleCutaway.KEEP_META, true)
		stations[index] = pivot


## Console de visée devant la place `index` (repère du poste).
func _gunner_console(index: int) -> void:
	var width := 0.9 if index == 1 else 0.6
	var stand := Vector3(0.0, 0.0, -0.75)
	_box(&"console", stand + Vector3(0, 0.45, 0), Vector3(width, 0.9, 0.35))
	_obox(&"screen" if index == 1 else &"screen_blue", stand + Vector3(0, 1.08, 0.05), Basis(Vector3.RIGHT, -0.35), Vector3(width - 0.15, 0.4, 0.04))
	_obox(&"console", stand + Vector3(0, 1.08, -0.02), Basis(Vector3.RIGHT, -0.35), Vector3(width, 0.5, 0.08))
	for s: float in [-1.0, 1.0]:
		_cylinder(&"rubber", stand + Vector3(s * (width * 0.5 - 0.08), 0.85, 0.2), stand + Vector3(s * (width * 0.5 - 0.08), 1.0, 0.28), 0.04, 6)


## Plafonniers de la cabine et de la plateforme, éteints (sans ombre) :
## `light_cabin` les allume quand la caisse est découpée.
func _build_cabin_lights() -> void:
	for at: Vector3 in [Vector3(0.0, 6.9, -3.0), Vector3(0.0, 6.9, -0.2), Vector3(0.0, 9.5, 2.5)]:
		var light := OmniLight3D.new()
		light.name = "CabinLight"
		light.position = at
		light.omni_range = 4.0
		light.light_energy = 2.2
		light.light_color = Color(1.0, 0.93, 0.8)
		light.visible = false
		add_child(light)
		cabin_lights.append(light)


## Allume ou éteint les plafonniers.
func light_cabin(on: bool) -> void:
	for light in cabin_lights:
		if is_instance_valid(light):
			light.visible = on


## Lance-fumigènes : de chaque côté de la caisse, à l'avant du cou, un
## socle et quatre tubes pointés vers l'extérieur et vers le haut.
const SMOKE_LAUNCHER := Vector3(1.85, 7.75, -3.9)


func _build_smoke_launchers() -> void:
	for s: float in [-1.0, 1.0]:
		var base := Vector3(s * SMOKE_LAUNCHER.x, SMOKE_LAUNCHER.y, SMOKE_LAUNCHER.z)
		_box(&"panel", base + Vector3(0.0, 0.1, 0.0), Vector3(0.7, 0.2, 1.4))
		_box(&"edge", base + Vector3(s * 0.1, 0.3, 0.0), Vector3(0.4, 0.2, 1.25))
		for k in 4:
			var foot := base + Vector3(s * 0.15, 0.35, -0.48 + k * 0.32)
			var aim := Vector3(s * 0.75, 0.6, -0.25 + k * 0.15).normalized()
			_cylinder(&"metal", foot, foot + aim * 0.55, 0.1, 8)
			_disc(&"dark", foot + aim * 0.55, aim, 0.075, 0.02, 8)


## Bouches des tubes de fumigènes (repère global).
func smoke_tubes() -> Array[Vector3]:
	var tubes: Array[Vector3] = []
	for s: float in [-1.0, 1.0]:
		tubes.append(to_global(Vector3(s * SMOKE_LAUNCHER.x, SMOKE_LAUNCHER.y + 0.5, SMOKE_LAUNCHER.z)))
	return tubes


## Fusées des secondes roues avant, pendues sous les épaulements (fixes).
func _build_second_knuckles() -> void:
	for s: float in [-1.0, 1.0]:
		var hub2: Vector2 = FRONT_WHEELS[1]
		var hub := Vector3(s * hub2.x, FRONT_RADIUS, hub2.y)
		var inner := hub - Vector3(s * (FRONT_WIDTH * 0.5 + 0.12), 0.0, 0.0)
		var foot := Vector3(s * 3.5, FRONT_RADIUS, hub.z)
		_beam(&"panel", Vector3(s * 3.5, 3.65, hub.z), foot, 0.55, 0.7, Vector3.BACK)
		_cylinder(&"metal", foot, inner, 0.22, 10)
		_cylinder(&"metal", foot + Vector3.UP * 0.3, Vector3(s * 2.4, 2.9, hub.z + 0.9), 0.12, 8)
		_cylinder(&"dark", foot + Vector3.UP * 0.3, (foot + Vector3.UP * 0.3).lerp(Vector3(s * 2.4, 2.9, hub.z + 0.9), 0.45), 0.17, 8)


## Bras avant du flanc `side` (repère de son pivot, au pied `o`) : poutre en
## caisson, articulations, vérin, flexibles, fusée de la roue de tête.
func _build_arm(side: float, o: Vector3) -> void:
	var s := side
	var tip := Vector3(s * ARM_TIP.x, ARM_TIP.y, ARM_TIP.z) - o
	var root := Vector3(s * ARM_ROOT.x, ARM_ROOT.y, ARM_ROOT.z) - o
	_beam(&"camo", tip, root, 1.0, 1.4)
	_beam(&"panel", tip.lerp(root, 0.08) + Vector3.UP * 0.72, tip.lerp(root, 0.85) + Vector3.UP * 0.72, 0.75, 0.12)
	for k in 4:
		var at := tip.lerp(root, 0.15 + k * 0.2)
		_obox(&"panel", at + Vector3(s * 0.52, 0.0, 0.0), Basis(Vector3.RIGHT, atan2(root.y - tip.y, root.z - tip.z) * -1.0), Vector3(0.06, 1.0, 1.1))
	# Embout du bras et articulation à mi-longueur.
	_disc(&"panel", tip, Vector3.RIGHT, 0.75, 1.1, 14)
	_disc(&"metal", tip + Vector3(s * 0.56, 0, 0), Vector3.RIGHT, 0.3, 0.1, 10)
	var knee := tip.lerp(root, 0.5)
	_disc(&"camo", knee, Vector3.RIGHT, 0.75, 1.25, 14)
	_disc(&"metal", knee + Vector3(s * 0.66, 0, 0), Vector3.RIGHT, 0.35, 0.08, 10)
	# Vérin sur le dessus, de l'épaulement au bout.
	var cyl_a := Vector3(s * 3.7, 6.05, -8.2) - o
	var cyl_b := tip.lerp(root, 0.2) + Vector3.UP * 0.75
	_cylinder(&"camo", cyl_a, cyl_a.lerp(cyl_b, 0.55), 0.26, 10)
	_cylinder(&"metal", cyl_a.lerp(cyl_b, 0.5), cyl_b, 0.15, 8)
	_disc(&"panel", cyl_b, Vector3.RIGHT, 0.3, 0.5, 10)
	# Fusée de la roue de tête, sous le bras.
	var hub2: Vector2 = FRONT_WHEELS[0]
	var on_arm := tip.lerp(root, inverse_lerp(ARM_TIP.z, ARM_ROOT.z, hub2.y))
	var hub := Vector3(s * hub2.x, FRONT_RADIUS, hub2.y) - o
	var inner := hub - Vector3(s * (FRONT_WIDTH * 0.5 + 0.12), 0.0, 0.0)
	var foot := Vector3(on_arm.x, hub.y, hub.z)
	_beam(&"panel", on_arm, foot, 0.55, 0.7, Vector3.BACK)
	_cylinder(&"metal", foot, inner, 0.22, 10)
	_cylinder(&"metal", foot + Vector3.UP * 0.3, Vector3(s * 2.4, 2.9, hub.z + o.z + 0.9) - o, 0.12, 8)
	# Flexibles le long du bras.
	_tube(&"rubber", [root + Vector3(s * 0.5, -0.3, -0.4), knee + Vector3(s * 0.55, -0.2, 0), tip.lerp(root, 0.15) + Vector3(s * 0.52, -0.1, 0)], 0.07, 6)


## Train arrière : bras oscillants vers les moyeux, vérins, fusées.
func _build_rear_running_gear() -> void:
	for z: float in REAR_AXLES:
		for s: float in [-1.0, 1.0]:
			var hub := Vector3(s * REAR_TRACK, REAR_RADIUS, z)
			var inner := hub - Vector3(s * (REAR_WIDTH + TWIN_GAP * 0.5 + 0.1), 0.0, 0.0)
			_beam(&"camo", Vector3(s * 1.6, 4.4, z), inner + Vector3(-s * 0.3, 0.2, 0.0), 0.8, 0.7, Vector3.BACK)
			_disc(&"panel", Vector3(s * 1.7, 4.4, z), Vector3.RIGHT, 0.5, 0.9, 12)
			_disc(&"panel", inner, Vector3.RIGHT, 0.55, 0.5, 12)
			_cylinder(&"metal", inner, hub, 0.25, 10)
			for dz: float in [-0.75, 0.75]:
				var top := Vector3(s * 2.9, 5.0, z + dz)
				var low := Vector3(s * 4.9, 2.5, z + dz * 0.6)
				_cylinder(&"camo", top, top.lerp(low, 0.5), 0.2, 8)
				_cylinder(&"metal", top.lerp(low, 0.45), low, 0.12, 8)


# --- Coupole ----------------------------------------------------------------------------

## Section de la soucoupe : [z, demi-largeur, sommet, rebord, dessous].
static func dome_row(z: float) -> Array:
	return _lerp_row(DOME, z)


## Point du dessus de la soucoupe à l'abscisse `z`, à la part `u` (−1…1) de
## la demi-largeur.
static func dome_point(z: float, u: float) -> Vector3:
	var row := dome_row(z)
	var rim: float = row[3] + 0.12
	return Vector3(u * row[1], rim + (row[2] - rim) * pow(maxf(1.0 - u * u, 0.0), 0.55), z)


func _dome_ring(row: Array) -> PackedVector3Array:
	var z: float = row[0]
	var w: float = row[1]
	var rim: float = row[3]
	var bottom: float = row[4]
	var points := PackedVector3Array()
	for k in DOME_STEPS + 1:
		points.append(dome_point(z, 1.0 - 2.0 * k / DOME_STEPS))
	points.append(Vector3(-(w + LIP), rim + 0.02, z))
	points.append(Vector3(-(w + LIP), rim - 0.3, z))
	points.append(Vector3(-0.82 * w, bottom + 0.2, z))
	points.append(Vector3(-0.35 * w, bottom, z))
	points.append(Vector3(0.35 * w, bottom, z))
	points.append(Vector3(0.82 * w, bottom + 0.2, z))
	points.append(Vector3(w + LIP, rim - 0.3, z))
	points.append(Vector3(w + LIP, rim + 0.02, z))
	return points


func _build_dome() -> void:
	var rings: Array[PackedVector3Array] = []
	for row: Array in DOME:
		rings.append(_dome_ring(row))
	_loft(rings, func(_s: int, i: int) -> StringName:
		if i < DOME_STEPS:
			return &"camo"
		if i in [DOME_STEPS, DOME_STEPS + 1, DOME_STEPS + 7, DOME_STEPS + 8]:
			return &"edge"
		return &"under")


## Coutures rayonnantes depuis le moyeu (rivets), couture du pourtour, moyeu,
## arête du nez (fenêtre rouge, capteur), radôme, feux du rebord.
func _build_dome_details() -> void:
	var z_min: float = DOME[0][0]
	var z_max: float = DOME[DOME.size() - 1][0]
	for k in 18:
		var a := TAU * (k + 0.5) / 18.0
		var dir := Vector2(sin(a), cos(a))
		var line: Array[Vector3] = []
		var r := 1.45
		while true:
			var x := dir.x * r
			var z := DOME_HUB + dir.y * r
			if z < z_min + 0.3 or z > z_max - 0.2:
				break
			var w: float = dome_row(z)[1]
			if absf(x) > w * 0.94:
				break
			line.append(dome_point(z, x / w) + Vector3.UP * 0.03)
			r += 0.35
		_seam(line, true)
	# Couture du pourtour, à 88 % de la demi-largeur, de chaque côté.
	for s: float in [-1.0, 1.0]:
		var line: Array[Vector3] = []
		var z := z_min + 0.6
		while z < z_max - 0.3:
			line.append(dome_point(z, s * 0.88) + Vector3.UP * 0.03)
			z += 0.45
		_seam(line, false)
	# Moyeu au sommet.
	var hub := dome_point(DOME_HUB, 0.0)
	_annulus(&"panel", hub - Vector3.UP * 0.05, 0.0, 0.16, 1.15, 1.45, 24)
	_cylinder(&"camo", hub - Vector3.UP * 0.05, hub + Vector3.UP * 0.1, 1.1, 24)
	_cylinder(&"seam", hub + Vector3.UP * 0.1, hub + Vector3.UP * 0.13, 0.5, 16)
	# Arête au-dessus du nez : capot bombé, fenêtre rouge, capteur.
	var spine: Array[PackedVector3Array] = []
	for row: Array in [[-9.5, 0.6, 0.35], [-8.6, 1.0, 0.5], [-7.0, 1.4, 0.6], [-5.0, 1.55, 0.62], [-3.2, 1.35, 0.5], [-2.0, 0.8, 0.25]]:
		var z: float = row[0]
		var ws: float = row[1]
		var hs: float = row[2]
		var w: float = dome_row(z)[1]
		var base := dome_point(z, 0.0).y - 0.1
		var edge := dome_point(z, minf(ws / w, 0.95)).y - 0.05
		var ring := PackedVector3Array([
			Vector3(ws, edge, z), Vector3(0.8 * ws, base + 0.7 * hs, z), Vector3(0.4 * ws, base + hs, z),
			Vector3(-0.4 * ws, base + hs, z), Vector3(-0.8 * ws, base + 0.7 * hs, z), Vector3(-ws, edge, z),
			Vector3(0.0, base - 0.4, z),
		])
		spine.append(ring)
	_loft(spine, func(_s: int, i: int) -> StringName: return &"edge" if i in [0, 4] else &"camo")
	var window_y := dome_point(-4.4, 0.0).y - 0.1 + 0.62
	_obox(&"visor", Vector3(0.0, window_y + 0.03, -4.4), Basis(Vector3.RIGHT, -0.06), Vector3(1.0, 0.05, 1.7))
	_obox(&"dark", Vector3(0.0, window_y + 0.01, -4.4), Basis(Vector3.RIGHT, -0.06), Vector3(1.2, 0.05, 1.9))
	var knob := Vector3(0.0, dome_point(-6.3, 0.0).y - 0.1 + 0.62, -6.3)
	_cylinder(&"panel", knob, knob + Vector3.UP * 0.18, 0.4, 12)
	_sphere(&"metal", knob + Vector3.UP * 0.18, 0.26, true, 10, 4)
	# Fentes du capteur de façade (sous la pointe de l'arête).
	for k in 3:
		_obox(&"dark", Vector3((k - 1) * 0.3, dome_point(-9.5, 0.0).y + 0.1, -9.85), Basis.IDENTITY, Vector3(0.12, 0.35, 0.05))
	# Radôme sur mât.
	var mast := dome_point(-2.6, 0.0)
	_cylinder(&"metal", mast, mast + Vector3.UP * 0.55, 0.08, 8)
	_sphere(&"edge", mast + Vector3.UP * 0.75, 0.32, false, 12, 6)
	_disc(&"metal", mast + Vector3.UP * 0.55, Vector3.UP, 0.22, 0.05, 10)
	# Trappes ovales et prises d'air du dessus.
	for s: float in [-1.0, 1.0]:
		var at := dome_point(-1.2, s * 0.45)
		_obox(&"panel", at + Vector3.UP * 0.04, Basis(Vector3.BACK, s * 0.32), Vector3(1.4, 0.06, 0.8))
		_obox(&"dark", at + Vector3.UP * 0.07, Basis(Vector3.BACK, s * 0.32), Vector3(0.9, 0.04, 0.3))
		# Feux rouges du rebord, à l'arrière des flancs.
		for z: float in [3.4, 4.6]:
			var row := dome_row(z)
			_obox(&"red", Vector3(s * (float(row[1]) + LIP + 0.02), float(row[3]) - 0.14, z), Basis.IDENTITY, Vector3(0.05, 0.12, 0.9))
		# Feu de position avant du rebord.
		var front := dome_row(-3.0)
		_obox(&"amber", Vector3(s * (float(front[1]) + LIP * 0.5), float(front[3]) - 0.12, -3.0), Basis(Vector3.UP, s * 0.6), Vector3(0.06, 0.12, 0.5))
	# Boulons du rebord.
	for k in 40:
		var z := lerpf(z_min + 0.5, z_max - 0.4, k / 39.0)
		var row := dome_row(z)
		for s: float in [-1.0, 1.0]:
			_obox(&"seam", Vector3(s * (float(row[1]) + LIP + 0.015), float(row[3]) - 0.14, z), Basis.IDENTITY, Vector3(0.03, 0.06, 0.06))


## Couture : bande sombre posée sur la soucoupe le long de `line` ; rivets.
func _seam(line: Array[Vector3], rivets: bool) -> void:
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var side := (b - a).cross(Vector3.UP).normalized() * 0.035
		_quad(&"seam", a - side, a + side, b + side, b - side, (a + b) * 0.5 - Vector3.UP)
		if rivets and i % 2 == 1:
			_obox(&"seam", a + Vector3.UP * 0.02, Basis.IDENTITY, Vector3(0.08, 0.05, 0.08))


## Dessous de la coupole : couronne, berceau des canons sous le nez,
## vérins, rotules, paniers de roquettes.
func _build_under_dome() -> void:
	# Couronne tournante.
	_cylinder(&"metal", Vector3(0.0, 0.35, 0.0), Vector3(0.0, 0.6, 0.0), 2.25, 24)
	_cylinder(&"panel", Vector3(0.0, 0.6, 0.0), Vector3(0.0, 1.0, 0.0), 2.6, 24)
	for k in 8:
		var a := TAU * k / 8.0
		_obox(&"dark", Vector3(cos(a) * 2.27, 0.48, sin(a) * 2.27), Basis(Vector3.UP, -a), Vector3(0.1, 0.12, 0.3))
	# Carter du berceau sous le nez.
	var housing := [[-9.2, 2.3, -0.9, 1.1, 0.35, 0.4], [-6.5, 2.7, -1.05, 1.1, 0.35, 0.45], [-3.2, 2.5, -0.7, 1.0, 0.3, 0.4]]
	_loft(_rings(housing), func(_s: int, _i: int) -> StringName: return &"camo")
	for s: float in [-1.0, 1.0]:
		_obox(&"panel", Vector3(s * 2.72, 0.1, -6.4), Basis.IDENTITY, Vector3(0.06, 1.0, 2.8))
		_grille(Vector3(s * 2.76, 0.1, -4.6), Vector3(s, 0, 0), Vector3.UP, 0.7, 0.8, 4)
	# Vérins et rotules entre la couronne et la soucoupe.
	for p: Vector3 in [Vector3(1.9, 0, -2.0), Vector3(-1.9, 0, -2.0), Vector3(2.0, 0, 2.6), Vector3(-2.0, 0, 2.6)]:
		var low := Vector3(p.x * 0.8, 0.5, p.z * 0.7)
		var high := Vector3(p.x * 1.35, 1.0, p.z * 1.3)
		_cylinder(&"metal", low, high, 0.13, 8)
		_cylinder(&"camo", low, low.lerp(high, 0.5), 0.2, 8)
	for s: float in [-1.0, 1.0]:
		_sphere(&"camo", Vector3(s * 1.3, 0.55, 3.6), 0.5, false, 12, 6)
		_obox(&"panel", Vector3(s * 1.3, 0.9, 3.6), Basis.IDENTITY, Vector3(1.0, 0.3, 1.0))
		_tube(&"rubber", [Vector3(s * 0.8, 0.4, 2.2), Vector3(s * 1.0, 0.2, 3.0), Vector3(s * 1.3, 0.3, 3.4)], 0.07, 6)
		# Panier de roquettes : potence, caisson, six tubes vers l'arrière.
		var pod := Vector3(s * 4.6, 0.5, 4.0)
		_obox(&"panel", pod + Vector3(-s * 0.2, 0.7, 0.0), Basis.IDENTITY, Vector3(0.7, 0.5, 1.4))
		_obox(&"camo", pod, Basis.IDENTITY, Vector3(1.6, 1.1, 2.2))
		_obox(&"edge", pod + Vector3(0, 0.57, 0), Basis.IDENTITY, Vector3(1.5, 0.05, 2.1))
		for row in 2:
			for col in 3:
				var mouth := pod + Vector3((col - 1) * 0.46, (row - 0.5) * 0.46, 1.1)
				_disc(&"panel", mouth, Vector3.BACK, 0.19, 0.08, 10)
				_disc(&"dark", mouth + Vector3.BACK * 0.03, Vector3.BACK, 0.13, 0.06, 10)
				_disc(&"panel", mouth - Vector3.BACK * 2.24, Vector3.BACK, 0.16, 0.06, 8)
	# Mitrailleuse coaxiale sous le nez, à gauche.
	_machine_gun(Vector3(-1.9, -0.75, -8.6), Vector3.FORWARD, false)


## Les trois canons (berceau) : manchons, frettes, évacuateur, frein de
## bouche fendu ; masque arrondi et colliers à la sortie du carter.
func _build_guns() -> void:
	_obox(&"panel", Vector3(0.0, -0.05, 0.6), Basis.IDENTITY, Vector3(4.4, 1.3, 1.2))
	for barrel: Vector3 in BARRELS:
		var at := Vector3(barrel.x, barrel.y, 0.0)
		var k := barrel.z
		var axis := Vector3.FORWARD
		_disc(&"camo", at + axis * 0.05, axis, 1.0 * k, 0.9, 18)
		_disc(&"panel", at + axis * 0.55, axis, 0.78 * k, 0.3, 16)
		_disc(&"dark", at + axis * 0.71, axis, 0.5 * k, 0.04, 14)
		var segments := [[0.4, 1.6, 0.42], [1.6, 4.4, 0.3], [4.4, 5.6, 0.37], [5.6, 9.6, 0.26], [9.6, 10.6, 0.38], [10.6, BARREL_LENGTH, 0.3]]
		for seg: Array in segments:
			_cylinder(&"barrel", at + axis * float(seg[0]), at + axis * float(seg[1]), float(seg[2]) * k, 12)
		for band: float in [2.6, 3.5, 7.0, 8.4]:
			_cylinder(&"metal", at + axis * band, at + axis * (band + 0.18), 0.35 * k if band < 4.4 else 0.31 * k, 12)
		# Fentes du frein de bouche.
		for slot in 3:
			for s: float in [-1.0, 1.0]:
				_obox(&"dark", at + axis * (9.8 + slot * 0.28) + Vector3(s * 0.36 * k, 0.0, 0.0), Basis.IDENTITY, Vector3(0.06, 0.22 * k, 0.14))
		_disc(&"dark", at + axis * (BARREL_LENGTH + 0.01), axis, 0.17 * k, 0.03, 10)


# --- Roues ------------------------------------------------------------------------------

## Roue (simple à l'avant, jumelée à l'arrière) : pivot de braquage au
## moyeu, roue qui tourne, pneus à crampons en chevrons, jante à gradins.
func _build_viper_wheel(hub: Vector3, side: float, radius: float, width: float, twin: bool, toe: float, steering: bool, parent: Node3D = null) -> void:
	var steer_node := Node3D.new()
	steer_node.name = "Wheel%d" % wheels.size()
	steer_node.position = hub
	steer_node.rotation.y = toe
	steer_node.set_meta(&"toe", toe)
	steer_node.set_meta(&"rest", hub)
	(parent if parent else self).add_child(steer_node)
	wheel_pivots.append(steer_node)
	if steering:
		steer_pivots.append(steer_node)
	var wheel := Node3D.new()
	wheel.name = "Wheel"
	steer_node.add_child(wheel)
	wheels.append(wheel)
	wheel_radii.append(radius)
	var offsets: Array[float] = [0.0]
	if twin:
		offsets = [-(width + TWIN_GAP) * 0.5, (width + TWIN_GAP) * 0.5]
	for x: float in offsets:
		_tyre(x, radius, width)
	var outer := side * (offsets[offsets.size() - 1] if side > 0.0 else -offsets[0]) + side * width * 0.5
	_hub_face(Vector3(outer, 0.0, 0.0), side, radius)
	_commit("Tyre", wheel)


func _tyre(x: float, radius: float, width: float) -> void:
	var half := width * 0.5
	_cylinder(&"tyre", Vector3(x - half, 0.0, 0.0), Vector3(x + half, 0.0, 0.0), radius - 0.06, 24)
	# Flancs bombés.
	for s: float in [-1.0, 1.0]:
		_cylinder(&"tyre", Vector3(x + s * half * 0.6, 0.0, 0.0), Vector3(x + s * (half + 0.04), 0.0, 0.0), radius * 0.88, 24)
	# Crampons en chevrons, rangées décalées.
	var count := int(radius * 15.0)
	for i in count:
		var a := TAU * i / count
		var radial := Vector3(0.0, sin(a), cos(a))
		var tangent := Vector3(0.0, cos(a), -sin(a))
		for s: float in [-1.0, 1.0]:
			var along := (Vector3.RIGHT * cos(0.45) + tangent * s * sin(0.45)).normalized()
			var normal := radial
			var depth := along.cross(normal).normalized()
			var center := Vector3(x + s * half * 0.48, 0.0, 0.0) + radial * (radius - 0.03) + tangent * 0.05 * s
			_obox(&"tyre", center, Basis(along, normal, depth), Vector3(half * 1.0, 0.1, 0.2 * radius / 1.36))


## Jante extérieure : voile, gradins concentriques, couronne de boulons,
## chapeau.
func _hub_face(at: Vector3, side: float, radius: float) -> void:
	var out := Vector3(side, 0.0, 0.0)
	_disc(&"hub", at - out * 0.05, out, radius * 0.6, 0.12, 20)
	_disc(&"panel", at + out * 0.02, out, radius * 0.47, 0.06, 20)
	_disc(&"hub", at + out * 0.06, out, radius * 0.38, 0.06, 18)
	_disc(&"panel", at + out * 0.12, out, radius * 0.2, 0.12, 14)
	_disc(&"metal", at + out * 0.2, out, radius * 0.08, 0.08, 8)
	for k in 10:
		var a := TAU * k / 10.0
		_obox(&"dark", at + out * 0.1 + Vector3(0.0, sin(a), cos(a)) * radius * 0.29, Basis.IDENTITY, Vector3(0.06, 0.08, 0.08))


# --- Livrée -----------------------------------------------------------------------------

## Numéro et sigle peints sur le cou et le plateau, poussière au bas des
## flancs et sur les bras, suie sous les grilles.
func _build_livery() -> void:
	for s: float in [-1.0, 1.0]:
		var normal := Vector3(s, 0.18, 0.0).normalized()
		var up := Vector3(-s * 0.18, 1.0, 0.0).normalized()
		var w := float(_lerp_row(NECK, 8.3)[2])
		_paint(number, Vector3(s * (w + 0.1), 8.3, 3.45), normal, up, 0.9)
		var w2 := float(_lerp_row(NECK, 7.7)[2])
		_paint(marking, Vector3(s * (w2 + 0.1), 7.65, 0.3), normal, up, 0.4)
		_paint(number, Vector3(s * 3.08, 4.15, 3.6), Vector3(s, 0, 0), Vector3.UP, 0.7)
		# Poussière au bas des flancs et du plateau.
		var out := Vector3(s, 0.0, 0.0)
		_quad(&"dust", Vector3(s * 2.84, 2.05, -8.0), Vector3(s * 2.84, 2.05, 1.5), Vector3(s * 2.84, 3.1, 1.5), Vector3(s * 2.84, 3.4, -8.0), -out)
		_quad(&"dust", Vector3(s * 3.04, 3.25, 1.6), Vector3(s * 3.04, 3.25, 13.3), Vector3(s * 3.04, 3.8, 13.3), Vector3(s * 3.04, 3.7, 1.6), -out)
		_quad(&"soot", Vector3(s * 2.9, 4.4, -2.3), Vector3(s * 2.9, 4.4, -0.6), Vector3(s * 2.9, 3.6, -0.5), Vector3(s * 2.9, 3.6, -2.4), -out)


func _paint(text: String, at: Vector3, normal: Vector3, up: Vector3, height: float) -> void:
	if text == "":
		return
	# Lettres en maillage (et non `Label3D`) : la caisse découpée (O) les
	# découpe avec elle, au lieu de les laisser flotter dans le vide.
	var letters := TextMesh.new()
	letters.text = text
	letters.font_size = 128
	letters.pixel_size = height / 128.0
	letters.depth = 0.0
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.12, 0.11, 0.09) if livery == Livery.SAND else Color(0.9, 0.9, 0.86)
	paint.roughness = 0.9
	letters.material = paint
	var label := MeshInstance3D.new()
	label.name = "Paint"
	label.mesh = letters
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.position = at + normal * 0.02
	label.basis = Basis.looking_at(-normal, up)
	add_child(label)

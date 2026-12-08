@tool
class_name HovercraftModel
extends SabreModel
## Modèle procédural d'un grand aéroglisseur de débarquement, d'après la
## planche « Hovercraft concept » (`CommandoAsset/vehicles/hovercraft`) :
## - une jupe noire à lobes sous une coque plate au plan en stade (étrave
##   arrondie, arrière carré aux coins ronds), 74 × 33 m ;
## - à l'avant, un pavois arrondi ouvert en son milieu sur la rampe de
##   débarquement, deux tourelles, deux canots ;
## - de chaque bord, un rouf : passerelle à pare-brise incliné à l'avant,
##   puis un long bloc qui porte l'hélipont, avec une galerie en encorbellement
##   et ses réservoirs ; entre les deux, le pont à véhicules, qui passe sous
##   l'hélipont jusqu'à la plage arrière ;
## - l'hélipont, à nez en pointe et ailes arrière, auquel montent deux
##   escaliers ; derrière, le mât incliné (radôme, vergue à deux petits
##   dômes, radar) ;
## - à l'arrière, les machines, deux nacelles et deux hélices carénées à
##   grilles, chacune suivie de trois gouvernails.
##
## Repère du modèle : celui des véhicules (l'avant vers -Z, tribord vers +X),
## l'origine au sol au milieu de l'engin. Les pièces sont tracées en plan
## (`at` : s vers l'avant, t vers tribord, hauteur), d'après la vue de dessus
## de la planche à 0,05 m par pixel agrandi.
##
## Les pièces sont réunies par groupe (`parts`) pour que `Hovercraft` les
## rattache à ses corps : « Hull », « HouseR », « HouseL », « Pad », « Fans »,
## « Ramp » (qui pivote, `ramp_angle`), « RoofR » et « RoofL » (toits des
## passerelles, effacés quand on y est, `open_roof`).

## Demi-longueur et demi-largeur hors jupe, début de l'arrondi de l'étrave,
## exposant de sa courbe (2 : ellipse ; plus : plus carrée), rayon des coins
## arrière (m).
const HALF_LENGTH := 37.1
const HALF_BEAM := 16.75
const BOW_START := 19.9
const BOW_POWER := 2.6
const STERN_CORNER := 9.0
## Hauteur du pont et de l'hélipont (m).
const DECK := 7.6
const PAD := 14.6
const PAD_THICKNESS := 0.5
## Jupe : lobes sur le tour, points par lobe, retrait de sa ligne de base,
## profil (hauteur, écart, part du gonflement).
const LOBES := 62
const LOBE_SAMPLES := 6
const SKIRT_INSET := 1.6
const SKIRT_PROFILE: Array[Vector3] = [
	Vector3(6.5, -0.3, 0.0), Vector3(6.0, 0.35, 0.35), Vector3(4.6, 0.75, 0.75), Vector3(2.6, 0.85, 0.9),
	Vector3(1.0, 0.55, 0.7), Vector3(0.15, -0.1, 0.3), Vector3(0.0, -0.8, 0.0),
]
## Retrait de la coque et du revêtement du pont.
const HULL_INSET := 1.3
## Rampe : demi-largeur, charnière (s), bout (s, hauteur), épaisseur.
const RAMP_HALF := 3.5
const RAMP_HINGE := 36.0
const RAMP_TIP := 48.3
const RAMP_TIP_HEIGHT := 0.15
## Roufs : bords intérieur et extérieur (t), avant et arrière de la
## passerelle (s), sa hauteur, celle du bloc arrière.
const HOUSE_IN := 7.75
const HOUSE_OUT := 12.25
const BRIDGE_FRONT := 19.1
const BRIDGE_BACK := 5.85
const BRIDGE_HEIGHT := 5.2
const BRIDGE_SILL := 2.7
const BRIDGE_SLOPE := 1.9
## Hauteur où la passerelle est coupée quand son toit s'efface ; porte (s),
## sur le flanc intérieur.
const BRIDGE_CUT := 1.25
const DOOR_AT := 12.4
## Demi-largeur de la porte de la passerelle (côté pont).
const DOOR_HALF := 0.8
const MID_HEIGHT := 3.6
## Hélipont : avant et arrière du rectangle (s), demi-largeur, centre du
## cercle, son rayon.
const PAD_FRONT := -0.9
const PAD_BACK := -21.65
const PAD_HALF := 10.4
const PAD_CENTER := -8.9
const PAD_RING := 6.75
## Arrière des filets de sécurité de l'hélipont.
const NET_BACK := -16.4
## Escaliers : bords (t), pied (s, sur le pont) et tête (s, sur l'hélipont).
const STAIR_IN := 5.75
const STAIR_OUT := 7.75
const STAIR_FOOT := 10.6
const STAIR_HEAD := -0.9
const STEPS := 20
## Hélices carénées : écart à l'axe, position (s), hauteur du moyeu, rayon.
const FAN_SIDE := 6.0
const FAN_AT := -39.2
const FAN_HEIGHT := 10.3
const FAN_RADIUS := 5.35
## Tourelles avant (s, t), et bouche du canon dans le repère de son pivot.
const TURRET := Vector2(25.85, 8.75)
## Mitrailleuse de plat-bord servie (m vers l'avant).
const RAIL_GUN_AT := 11.1
const MUZZLE := Vector3(0.0, 0.25, -2.4)
## Tours par seconde des hélices en marche, du radar.
const FAN_RATE := 14.0
## Part du régime au ralenti, vitesse de changement de régime (par s).
const FAN_IDLE := 0.3
const FAN_SPOOL := 0.35
const RUDDER_MAX := 0.5
## Haut de la jupe, gonflement latéral (part de la largeur).
const SKIRT_TOP := 6.5
const SKIRT_SWELL := 0.012
const RADAR_RATE := 1.6

## Hélices en marche.
var running: bool = false
## Livrée (à régler avant l'ajout à la scène) : gris marine, camouflage à
## taches, sable.
enum Paint { GREY, CAMO, SAND }
var paint: int = Paint.GREY
## Numéro de coque, peint sur les deux flancs à l'avant (vide : aucun).
var hull_number: String = "782"
## Feux de navigation (rouge à bâbord, vert à tribord, blancs en tête de
## mât et à la poupe) allumés ou non.
var lights_on: bool = false:
	set(value):
		lights_on = value
		if _nav_lights:
			_nav_lights.visible = value
## Balisage de l'hélipont (plots verts du cercle, feux de bord, éclairage)
## allumé ou non.
var pad_lit: bool = false:
	set(value):
		pad_lit = value
		if _pad_lights:
			_pad_lights.visible = value
var _nav_lights: Node3D
var _pad_lights: Node3D
## Régime demandé aux hélices en marche (0 ralenti, 1 plein régime) ; régime
## atteint (elles montent et retombent lentement).
var throttle: float = 0.0
var fan_speed: float = 0.0
## Jupe gonflée (0 à l'arrêt, 1 en marche) : `Hovercraft` soulève l'engin de
## `lift_height`, la jupe s'étire d'autant pour rester au sol.
var lift_height: float = 0.6
var lift: float = 0.0:
	set(value):
		lift = clampf(value, 0.0, 1.0)
		if _skirt:
			var stretch := (SKIRT_TOP + lift * lift_height) / SKIRT_TOP
			_skirt.scale = Vector3(1.0 + lift * SKIRT_SWELL, stretch, 1.0 + lift * SKIRT_SWELL * 0.45)
			_skirt.position.y = SKIRT_TOP * (1.0 - stretch)
## Jupe crevée : affaissée, elle ne s'étire plus.
var skirt_torn: bool = false:
	set(value):
		skirt_torn = value
		if _skirt and _m_skirt:
			_m_skirt.albedo_color = Color(0.12, 0.12, 0.12) if value else Color(0.23, 0.23, 0.24)
## Hélices détruites (tribord, bâbord) : arrêtées, calcinées.
var _dead_fans: Array[bool] = [false, false]
## Braquage des gouvernails (rad, positif : virage à gauche).
var rudder: float = 0.0:
	set(value):
		rudder = clampf(value, -RUDDER_MAX, RUDDER_MAX)
		for vane in _rudders:
			vane.rotation.y = rudder
## Groupes de pièces, par nom.
var parts: Dictionary = {}
## Angle de la rampe (rad) : 0 abaissée, `RAMP_UP` relevée.
const RAMP_UP := 1.75
var ramp_angle: float = 0.0:
	set(value):
		ramp_angle = value
		if parts.has(&"Ramp"):
			(parts[&"Ramp"] as Node3D).rotation.x = value - _ramp_rest

var _ramp_rest: float = 0.0
var _rotors: Array[Node3D] = []
var _rudders: Array[Node3D] = []
## Pivots des autres armes servies : tourelle bâbord, mitrailleuses de
## plat-bord tribord et bâbord.
var port_gun_pivot: Node3D
var rail_gun_pivots: Array[Node3D] = [null, null]
## Bouche d'une mitrailleuse de plat-bord (repère de son pivot).
const RAIL_MUZZLE := Vector3(0.0, 0.05, -1.3)
## Lance-missiles des toits (repère du modèle), tribord puis bâbord.
var launchers: Array[Vector3] = []
var _skirt: Node3D
var _radar: Node3D
var _into: Node3D
var _surfs: Dictionary = {}
var _m_hull: StandardMaterial3D
var _m_deck: StandardMaterial3D
var _m_white: StandardMaterial3D
var _m_dark: StandardMaterial3D
var _m_glass: StandardMaterial3D
var _m_skirt: StandardMaterial3D
var _m_mark: StandardMaterial3D
var _m_steel: StandardMaterial3D
var _m_lamp: StandardMaterial3D


func _ready() -> void:
	_m_hull = _mat(Color(0.62, 0.64, 0.66), 0.75)
	_m_deck = _mat(Color(0.44, 0.46, 0.48), 0.95)
	_m_white = _mat(Color(0.8, 0.81, 0.82), 0.7)
	_m_dark = _mat(Color(0.2, 0.21, 0.23), 0.7)
	_m_glass = _mat(Color(0.07, 0.09, 0.12), 0.15, 0.4)
	_m_skirt = _mat(Color(0.23, 0.23, 0.24), 0.9)
	_m_mark = _mat(Color(0.93, 0.93, 0.9), 0.8)
	_m_steel = _mat(Color(0.48, 0.5, 0.53), 0.45, 0.6)
	_m_lamp = _mat(Color(1.0, 0.97, 0.85), 0.3)
	_m_lamp.emission_enabled = true
	_m_lamp.emission = Color(1.0, 0.95, 0.8)
	_m_lamp.emission_energy_multiplier = 1.5
	_apply_livery()
	_use(&"Hull")
	# Jupe à part (sous la coque) : elle se gonfle.
	_skirt = Node3D.new()
	_skirt.name = "Skirt"
	_into.add_child(_skirt)
	_into = _skirt
	_build_skirt()
	_use(&"Hull")
	_build_shell()
	_build_bow()
	_build_stairs()
	_build_stern()
	_use(&"Ramp")
	_build_ramp()
	for side: float in [1.0, -1.0]:
		_use(&"HouseR" if side > 0.0 else &"HouseL")
		_build_house(side)
		_use(&"RoofR" if side > 0.0 else &"RoofL")
		_build_bridge_roof(side)
	_use(&"Pad")
	_build_pad()
	_build_mast()
	_use(&"Fans")
	_build_fans()
	_use(&"Hull")
	_build_aft_gear()
	_build_markings()
	_use(&"Pad")
	_build_pad_nets()
	_build_lights()
	_flush()
	lights_on = lights_on
	pad_lit = pad_lit
	# Charnière de la rampe.
	var ramp := parts[&"Ramp"] as Node3D
	var hinge := at(RAMP_HINGE, 0.0, DECK)
	for child in ramp.get_children():
		(child as Node3D).position -= hinge
	ramp.position = hinge
	ramp_angle = ramp_angle
	# Gouvernails : chacun sur son axe (bord d'attaque).
	for vane in _rudders:
		var axis: Vector3 = vane.get_meta(&"axis")
		for child in vane.get_children():
			(child as Node3D).position -= axis
		vane.position = axis


func _process(delta: float) -> void:
	if _radar:
		_radar.rotate_y(delta * RADAR_RATE)
	var goal := lerpf(FAN_IDLE, 1.0, clampf(throttle, 0.0, 1.0)) if running else 0.0
	fan_speed = move_toward(fan_speed, goal, delta * FAN_SPOOL)
	if fan_speed > 0.0:
		for index in _rotors.size():
			if not _dead_fans[index]:
				_rotors[index].rotate_z(delta * FAN_RATE * fan_speed * (1.0 if index == 0 else -1.0))


## Hélice `index` (0 tribord, 1 bâbord) détruite : arrêtée, pales noircies
## et faussées.
func kill_fan(index: int) -> void:
	_dead_fans[index] = true
	var burnt := StandardMaterial3D.new()
	burnt.albedo_color = Color(0.08, 0.08, 0.08)
	burnt.roughness = 1.0
	var rotor := _rotors[index]
	rotor.rotation.x = 0.18
	for mesh in rotor.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_override = burnt


## Ni roues ni arceau.
func roll(_distance: float) -> void:
	pass


func steer(_angle: float) -> void:
	pass


func fold(_folded: bool) -> void:
	pass


## Toit de la passerelle `side` (1 tribord, -1 bâbord) effacé ou non.
func open_roof(side: float, open: bool) -> void:
	var roof := parts.get(&"RoofR" if side > 0.0 else &"RoofL") as Node3D
	if roof:
		roof.visible = not open


# --- Tracé ----------------------------------------------------------------------

## Point du modèle à `s` m vers l'avant, `t` m vers tribord, `y` m de haut.
static func at(s: float, t: float, y: float) -> Vector3:
	return Vector3(t, y, -s)


## Contour de l'engin en plan (s, t), rentré de `inset` m, en `count` points
## régulièrement espacés : du milieu de l'arrière vers tribord, l'étrave,
## puis bâbord.
static func outline(inset: float = 0.0, count: int = 160) -> PackedVector2Array:
	var half := HALF_BEAM - inset
	var bow := HALF_LENGTH - inset
	var stern := -HALF_LENGTH + inset
	var corner := maxf(STERN_CORNER - inset, 0.5)
	var raw := PackedVector2Array([Vector2(stern, 0.0)])
	for i in 9:
		var a := PI * 0.5 * i / 8.0
		raw.append(Vector2(stern + corner - corner * cos(a), half - corner + corner * sin(a)))
	var length := bow - BOW_START
	for i in 41:
		var phi := PI * i / 40.0
		var across := cos(phi)
		raw.append(Vector2(BOW_START + length * pow(sin(phi), 2.0 / BOW_POWER), half * signf(across) * pow(absf(across), 2.0 / BOW_POWER)))
	for i in 9:
		var a := PI * 0.5 * i / 8.0
		raw.append(Vector2(stern + corner - corner * sin(a), -half + corner - corner * cos(a)))
	return _resample(raw, count)


static func _resample(loop: PackedVector2Array, count: int) -> PackedVector2Array:
	var lengths: Array[float] = [0.0]
	var total := 0.0
	for i in loop.size():
		total += loop[i].distance_to(loop[(i + 1) % loop.size()])
		lengths.append(total)
	var result := PackedVector2Array()
	var segment := 0
	for k in count:
		var wanted := total * k / count
		while lengths[segment + 1] < wanted:
			segment += 1
		var span := lengths[segment + 1] - lengths[segment]
		var share := (wanted - lengths[segment]) / span if span > 0.0001 else 0.0
		result.append(loop[segment].lerp(loop[(segment + 1) % loop.size()], share))
	return result


## Normales sortantes (s, t) d'un contour fermé.
static func normals(loop: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in loop.size():
		var along := (loop[(i + 1) % loop.size()] - loop[(i - 1 + loop.size()) % loop.size()]).normalized()
		result.append(Vector2(-along.y, along.x))
	return result


## Vrai si le point (s, t) est sur l'engin, à `inset` m du bord.
static func inside(s: float, t: float, inset: float = 0.0) -> bool:
	return Geometry2D.is_point_in_polygon(Vector2(s, t), outline(inset, 80))


## Pièces convexes de l'hélipont, en plan (s, t).
static func pad_pieces() -> Array[PackedVector2Array]:
	var pieces: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(PAD_FRONT, -PAD_HALF), Vector2(PAD_FRONT, PAD_HALF), Vector2(PAD_BACK - 3.0, PAD_HALF), Vector2(PAD_BACK - 3.0, -PAD_HALF)]),
		PackedVector2Array([Vector2(PAD_FRONT, -5.6), Vector2(1.35, -5.6), Vector2(3.6, -4.0), Vector2(3.6, 4.0), Vector2(1.35, 5.6), Vector2(PAD_FRONT, 5.6)]),
	]
	for side: float in [1.0, -1.0]:
		pieces.append(PackedVector2Array([
			Vector2(-16.6, PAD_HALF * side), Vector2(-19.5, 14.0 * side), Vector2(-23.6, 14.0 * side),
			Vector2(PAD_BACK - 3.0, 12.5 * side), Vector2(PAD_BACK - 3.0, PAD_HALF * side)]))
	return pieces


# --- Coque ----------------------------------------------------------------------

## Jupe : boudin noir à lobes, plissé entre deux lobes.
func _build_skirt() -> void:
	var count := LOBES * LOBE_SAMPLES
	var base := outline(SKIRT_INSET, count)
	var out := normals(base)
	var rings: Array[PackedVector3Array] = []
	var centers := PackedVector3Array()
	for i in count:
		var bulge := sqrt(sin(PI * float(i % LOBE_SAMPLES) / LOBE_SAMPLES))
		var ring := PackedVector3Array()
		for row in SKIRT_PROFILE:
			var point := base[i] + out[i] * (row.y + bulge * row.z)
			ring.append(at(point.x, point.y, row.x))
		rings.append(ring)
		var core := base[i] - out[i] * 1.5
		centers.append(at(core.x, core.y, 3.2))
	_skin(rings, centers, _m_skirt, true, false, true)


## Coque : dalle au plan en stade, revêtement du pont, feux de flanc.
func _build_shell() -> void:
	_slab(outline(HULL_INSET, 120), 5.9, DECK, _m_hull)
	_slab(outline(HULL_INSET + 2.3, 120), DECK, DECK + 0.03, _m_deck)
	# Liston sous le plat-bord.
	_slab(outline(HULL_INSET - 0.12, 120), DECK - 0.5, DECK - 0.25, _m_white)
	for side: float in [1.0, -1.0]:
		for s: float in [-22.0, -6.0, 12.0]:
			var edge := (HALF_BEAM - HULL_INSET + 0.03) * side
			_block(s - 1.6, s + 1.6, edge - 0.04, edge + 0.04, DECK - 1.05, DECK - 0.85, _m_lamp)
		# Postes de mitrailleuse sur le plat-bord.
		for s: float in [11.1, -14.9]:
			# Mitrailleuses de plat-bord : avec la coque (elles restent quand
			# le toit s'efface) ; celle de l'avant est servie, sur son pivot.
			var roof_group := _into
			_into = parts[&"Hull"]
			var post := at(s, 14.6 * side, DECK)
			_rod(post, post + Vector3.UP * 1.1, 0.09, _m_steel, 8)
			_block(s - 0.45, s + 0.45, 14.75 * side - 0.03, 14.75 * side + 0.03, DECK + 0.8, DECK + 1.5, _m_hull)
			_rail(PackedVector3Array([at(s - 1.2, 13.4 * side, DECK), at(s - 1.2, 15.3 * side, DECK), at(s + 1.2, 15.3 * side, DECK), at(s + 1.2, 13.4 * side, DECK)]), _m_steel)
			if is_equal_approx(s, RAIL_GUN_AT):
				var pivot := Node3D.new()
				pivot.name = "RailGunR" if side > 0.0 else "RailGunL"
				(parts[&"Hull"] as Node3D).add_child(pivot)
				pivot.position = post + Vector3.UP * 1.2
				pivot.rotation.y = -side * PI * 0.5
				rail_gun_pivots[0 if side > 0.0 else 1] = pivot
				_into = pivot
				_beam(Vector3(0, 0.0, 0.3), Vector3(0, 0.05, -1.3), 0.09, 0.09, _m_dark)
				_cube(Vector3(0.22, 0.2, 0.35), Vector3(0, -0.02, 0.05), _m_steel)
			else:
				_beam(post + Vector3(-0.3 * side, 1.15, 0), post + Vector3(1.3 * side, 1.25, 0), 0.09, 0.09, _m_dark)
			_into = roof_group


## Avant : pavois arrondi ouvert sur la rampe, tourelles, canots.
func _build_bow() -> void:
	var count := 240
	var base := outline(0.5, count)
	var out := normals(base)
	var run: Array[PackedVector3Array] = []
	var centers := PackedVector3Array()
	for i in count + 1:
		var k := i % count
		var point := base[k]
		var keep := point.x > 10.5 and absf(point.y) > RAMP_HALF + 0.6
		if keep:
			var inner := point - out[k] * 2.8
			var crown := point - out[k] * 1.4
			var lean := point - out[k] * 0.35
			run.append(PackedVector3Array([
				at(point.x, point.y, DECK - 0.05), at(lean.x, lean.y, DECK + 0.85), at(crown.x, crown.y, DECK + 1.15),
				at((inner + out[k] * 0.35).x, (inner + out[k] * 0.35).y, DECK + 0.85), at(inner.x, inner.y, DECK - 0.05)]))
			centers.append(at(crown.x, crown.y, DECK + 0.3))
		if (not keep or i == count) and run.size() > 1:
			_skin(run, centers, _m_white, true, false, false)
			# Bouts fermés.
			_face(run[0], centers[1] - centers[0], _m_white, true)
			_face(run[run.size() - 1], centers[centers.size() - 1] - centers[centers.size() - 2], _m_white)
		if not keep:
			run = []
			centers = PackedVector3Array()
	for side: float in [1.0, -1.0]:
		var foot := at(TURRET.x, TURRET.y * side, DECK)
		if side < 0.0:
			# Tourelle bâbord, sur son pivot elle aussi.
			_rod(foot, foot + Vector3.UP * 1.0, 1.15, _m_hull, 16)
			port_gun_pivot = Node3D.new()
			port_gun_pivot.name = "PortGunPivot"
			(parts[&"Hull"] as Node3D).add_child(port_gun_pivot)
			port_gun_pivot.position = foot + Vector3.UP * 1.0
			var keep := _into
			_into = port_gun_pivot
			_build_turret_head(Vector3.ZERO)
			_into = keep
		# Canot sur ses chantiers, en travers.
		var boat := at(20.8, 10.6 * side, DECK + 0.95)
		_ball(boat, Vector3(2.85, 0.85, 1.25), _m_white, true)
		_cube(Vector3(4.4, 0.06, 1.8), boat, _m_dark)
		for x: float in [-1.5, 0.0, 1.5]:
			_cube(Vector3(0.25, 0.08, 2.1), boat + Vector3(x, 0.12, 0), _m_hull)
			_cube(Vector3(0.3, 0.5, 2.0), boat + Vector3(x, -0.7, 0), _m_steel)
		# Coffres au pied du pavois.
		_block(29.0, 30.6, 4.6 * side - 0.6, 4.6 * side + 0.6, DECK, DECK + 0.8, _m_hull)
	# Tourelle tribord : sur son pivot.
	gun_pivot = Node3D.new()
	gun_pivot.name = "GunPivot"
	(parts[&"Hull"] as Node3D).add_child(gun_pivot)
	gun_pivot.position = at(TURRET.x, TURRET.y, DECK + 1.0)
	_rod(at(TURRET.x, TURRET.y, DECK), at(TURRET.x, TURRET.y, DECK + 1.0), 1.15, _m_hull, 16)
	var hull := _into
	_into = gun_pivot
	_build_turret_head(Vector3.ZERO)
	_into = hull


## Tourelle : fût, tête à dôme, canon.
func _build_gun_mount(foot: Vector3) -> void:
	_rod(foot, foot + Vector3.UP * 1.0, 1.15, _m_hull, 16)
	_build_turret_head(foot + Vector3.UP * 1.0)


func _build_turret_head(base: Vector3) -> void:
	_rod(base, base + Vector3.UP * 0.5, 0.95, _m_white, 16, 0.85)
	_ball(base + Vector3.UP * 0.5, Vector3(0.85, 0.55, 0.85), _m_white)
	_rod(base + Vector3(0, 0.25, -0.6), base + Vector3(0, 0.25, -2.4), 0.09, _m_dark, 8)
	_cube(Vector3(0.5, 0.4, 0.7), base + Vector3(0, 0.25, -0.8), _m_steel)


## Rampe de débarquement, abaissée devant l'étrave ; ses pièces sont
## replacées autour de la charnière par `_ready`.
func _build_ramp() -> void:
	var top := at(RAMP_HINGE, 0.0, DECK)
	var tip := at(RAMP_TIP, 0.0, RAMP_TIP_HEIGHT)
	var along := (tip - top).normalized()
	_ramp_rest = 0.0
	var up := along.cross(Vector3.RIGHT)
	if up.y < 0.0:
		up = -up
	var frame := Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up))
	var length := top.distance_to(tip)
	var middle := (top + tip) * 0.5
	_cube(Vector3(RAMP_HALF * 2.0, 0.35, length), middle - up * 0.175, _m_hull, frame)
	for side: float in [1.0, -1.0]:
		_cube(Vector3(0.3, 0.35, length), middle + Vector3(RAMP_HALF * side, 0, 0) + up * 0.1, _m_white, frame)
		# Bandes de roulement à caissons.
		for row in 6:
			var center := top.lerp(tip, (row + 0.5) / 6.0) + Vector3(1.6 * side, 0, 0) + up * 0.02
			_cube(Vector3(2.6, 0.04, length / 6.0 - 0.35), center, _m_deck, frame)
			_cube(Vector3(2.6, 0.06, 0.12), center + up * 0.02, _m_dark, frame)


## Escaliers du pont à l'hélipont, le long des roufs.
func _build_stairs() -> void:
	var run := (STAIR_FOOT - STAIR_HEAD) / STEPS
	var rise := (PAD - DECK) / STEPS
	for side: float in [1.0, -1.0]:
		var t0 := minf(STAIR_IN * side, STAIR_OUT * side)
		var t1 := maxf(STAIR_IN * side, STAIR_OUT * side)
		for i in STEPS:
			var top := DECK + (i + 1) * rise
			_block(STAIR_FOOT - (i + 1) * run, STAIR_FOOT - i * run, t0, t1, top - rise - 0.3, top, _m_hull)
		var foot := at(STAIR_FOOT, STAIR_IN * side, DECK + 0.2)
		var head := at(STAIR_HEAD, STAIR_IN * side, PAD + 0.2)
		_rail(PackedVector3Array([foot, head]), _m_steel)
		for share: float in [0.35, 0.65, 0.95]:
			var under := at(lerpf(STAIR_FOOT, STAIR_HEAD, share), (STAIR_IN + 0.3) * side, DECK)
			_rod(under, under + Vector3.UP * ((PAD - DECK) * share - 0.4), 0.12, _m_steel, 8)


## Plage arrière : entrées d'air des ventilateurs de sustentation, conduits,
## caissons, réservoirs.
func _build_stern() -> void:
	for side: float in [1.0, -1.0]:
		var lift := at(-28.6, 7.25 * side, DECK)
		_rod(lift, lift + Vector3.UP * 1.3, 2.25, _m_hull, 20)
		_rod(lift + Vector3.UP * 1.3, lift + Vector3.UP * 1.36, 1.9, _m_dark, 20)
		_rod(at(-30.4, 7.25 * side, DECK + 0.75), at(-34.0, 7.25 * side, DECK + 0.75), 0.7, _m_white, 12)
		_rod(at(-34.0, 7.25 * side, DECK + 0.75), at(-35.2, 6.4 * side, DECK + 1.6), 0.7, _m_white, 12)
		# Réservoirs couchés le long du bord tribord (à bâbord : le canot
		# pneumatique, `_build_aft_gear`).
		for s: float in ([-27.5, -31.0] if side > 0.0 else []):
			_rod(at(s, 13.0 * side, DECK + 0.85), at(s - 2.8, 13.0 * side, DECK + 0.85), 0.8, _m_white, 12)
			for ring: float in [0.5, 1.4, 2.3]:
				_rod(at(s - ring, 13.0 * side, DECK + 0.85), at(s - ring - 0.12, 13.0 * side, DECK + 0.85), 0.86, _m_steel, 12)
		for row in 4:
			_block(-29.6 - row * 0.95, -30.4 - row * 0.95, 1.2 * side - 0.9, 1.2 * side + 0.9, DECK, DECK + 0.9, _m_steel)
	_block(-29.4, -33.6, -3.4, 3.4, DECK, DECK + 0.25, _m_dark)


# --- Finitions -------------------------------------------------------------------

func _apply_livery() -> void:
	match paint:
		Paint.SAND:
			_m_hull.albedo_color = Color(0.62, 0.55, 0.4)
			_m_white.albedo_color = Color(0.72, 0.66, 0.52)
		Paint.CAMO:
			var camo := _camo_texture()
			for material: StandardMaterial3D in [_m_hull, _m_white]:
				material.albedo_color = Color.WHITE
				material.albedo_texture = camo
				material.uv1_triplanar = true
				material.uv1_scale = Vector3.ONE * 0.045
				material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST


## Camouflage à grandes taches : trois gris bleutés.
static func _camo_texture() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 782
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.035
	var image := Image.create(96, 96, false, Image.FORMAT_RGB8)
	var tones: Array[Color] = [Color(0.36, 0.4, 0.44), Color(0.55, 0.58, 0.6), Color(0.72, 0.74, 0.75)]
	for y in 96:
		for x in 96:
			# Bouclé sur lui-même : pas de couture au raccord.
			var a := TAU * x / 96.0
			var b := TAU * y / 96.0
			var value := noise.get_noise_3d(cos(a) * 15.0 + sin(b) * 15.0, sin(a) * 15.0, cos(b) * 15.0)
			image.set_pixel(x, y, tones[0 if value < -0.12 else (1 if value < 0.18 else 2)])
	return ImageTexture.create_from_image(image)


## Numéro de coque, sur les deux flancs à l'avant.
func _build_markings() -> void:
	if hull_number == "":
		return
	for side: float in [1.0, -1.0]:
		var label := Label3D.new()
		label.name = "HullNumberR" if side > 0.0 else "HullNumberL"
		label.text = hull_number
		label.font_size = 96
		label.outline_size = 0
		label.pixel_size = 0.009
		label.modulate = Color(0.1, 0.11, 0.13)
		label.double_sided = false
		label.shaded = true
		label.position = at(8.0, (HALF_BEAM - HULL_INSET + 0.06) * side, 7.02)
		label.rotation.y = side * PI * 0.5
		(parts[&"Hull"] as Node3D).add_child(label)


## Plage arrière : canot pneumatique sur ses chantiers à bâbord, fûts et
## caisse à tribord, bittes et touret d'amarrage à la poupe.
func _build_aft_gear() -> void:
	# Canot pneumatique : boudins noirs, fond gris, moteur hors-bord.
	var boat := at(-29.6, -13.3, DECK + 0.75)
	for tube: float in [-0.8, 0.8]:
		_rod(boat + Vector3(tube, 0, -2.2), boat + Vector3(tube, 0, 2.4), 0.36, _m_skirt, 10)
		_rod(boat + Vector3(tube, 0, -2.2), boat + Vector3(tube * 0.25, 0.12, -3.3), 0.36, _m_skirt, 10, 0.3)
	_rod(boat + Vector3(-0.8, 0, 2.4), boat + Vector3(0.8, 0, 2.4), 0.36, _m_skirt, 10)
	_cube(Vector3(1.3, 0.1, 4.4), boat + Vector3(0, -0.25, 0.1), _m_steel)
	_cube(Vector3(0.9, 0.5, 0.5), boat + Vector3(0, 0.05, 0.6), _m_dark)
	_cube(Vector3(0.4, 0.9, 0.5), boat + Vector3(0, 0.15, 2.85), _m_dark)
	for z: float in [-1.5, 1.5]:
		_cube(Vector3(2.4, 0.4, 0.25), boat + Vector3(0, -0.55, z), _m_steel)
	# Fûts et caisse arrimés à tribord, entre l'entrée d'air et les
	# réservoirs.
	for k in 4:
		var drum := at(-27.4 - (k % 2) * 0.9, 10.4 + float(k / 2) * 0.9, DECK)
		_rod(drum, drum + Vector3.UP * 1.0, 0.36, _m_dark if k % 2 == 0 else _m_steel, 10)
	_block(-31.4, -30.0, 10.1, 11.6, DECK, DECK + 0.9, _m_hull)
	_block(-31.2, -30.2, 10.3, 11.4, DECK + 0.9, DECK + 1.4, _m_steel)
	# Bittes et touret à la poupe.
	for t: float in [-3.0, 3.0]:
		for pair: float in [-0.35, 0.35]:
			var post := at(-35.2, t + pair, DECK)
			_rod(post, post + Vector3.UP * 0.5, 0.14, _m_dark, 8)
		_cube(Vector3(1.2, 0.08, 0.5), at(-35.2, t, DECK + 0.04), _m_dark)
	var reel := at(-34.6, 0.0, DECK + 0.55)
	_rod(reel + Vector3(-0.7, 0, 0), reel + Vector3(0.7, 0, 0), 0.45, _m_dark, 12)
	for x: float in [-0.75, 0.75]:
		_rod(reel + Vector3(x - 0.04, 0, 0), reel + Vector3(x + 0.04, 0, 0), 0.6, _m_steel, 12)
		_cube(Vector3(0.1, 0.55, 0.5), reel + Vector3(x, -0.28, 0), _m_steel)


## Filets de sécurité de l'hélipont : cadres en porte-à-faux sur ses deux
## bords, relevés vers l'extérieur.
func _build_pad_nets() -> void:
	var reach := 1.4
	var rise := 0.45
	for side: float in [1.0, -1.0]:
		var inner := PAD_HALF * side
		var outer := (PAD_HALF + reach) * side
		_beam(at(NET_BACK, outer, PAD + rise), at(PAD_FRONT, outer, PAD + rise), 0.07, 0.07, _m_steel)
		var s := NET_BACK
		while s <= PAD_FRONT + 0.01:
			_beam(at(s, inner, PAD - 0.05), at(s, outer, PAD + rise), 0.06, 0.06, _m_steel)
			s += (PAD_FRONT - NET_BACK) / 6.0
		for share: float in [0.33, 0.66]:
			var t := lerpf(inner, outer, share)
			_beam(at(NET_BACK, t, PAD - 0.05 + rise * share), at(PAD_FRONT, t, PAD - 0.05 + rise * share), 0.025, 0.025, _m_dark)
		var cross := NET_BACK + 0.6
		while cross < PAD_FRONT:
			_beam(at(cross, inner, PAD - 0.05), at(cross, outer, PAD + rise), 0.025, 0.025, _m_dark)
			cross += 0.6


## Feux de navigation et balisage de l'hélipont, chacun dans son groupe
## (`lights_on`, `pad_lit`).
func _build_lights() -> void:
	var red := _lamp_glow(Color(1.0, 0.12, 0.1))
	var green := _lamp_glow(Color(0.15, 1.0, 0.3))
	var white := _lamp_glow(Color(1.0, 0.97, 0.88))
	_nav_lights = Node3D.new()
	_nav_lights.name = "NavLights"
	(parts[&"Pad"] as Node3D).add_child(_nav_lights)
	_into = _nav_lights
	var roof := DECK + BRIDGE_HEIGHT + 0.35
	_cube(Vector3(0.3, 0.25, 0.5), at(16.0, HOUSE_OUT + 0.2, roof), green)
	_cube(Vector3(0.3, 0.25, 0.5), at(16.0, -HOUSE_OUT - 0.2, roof), red)
	_cube(Vector3(0.3, 0.3, 0.3), at(-24.6, 0.0, PAD + 12.9), white)
	_cube(Vector3(0.5, 0.25, 0.25), at(-36.3, 0.0, DECK + 1.3), white)
	_pad_lights = Node3D.new()
	_pad_lights.name = "PadLights"
	(parts[&"Pad"] as Node3D).add_child(_pad_lights)
	_into = _pad_lights
	var center := at(PAD_CENTER, 0.0, PAD + 0.06)
	for i in 16:
		var a := TAU * i / 16.0
		_cube(Vector3(0.22, 0.08, 0.22), center + Vector3(cos(a), 0, sin(a)) * (PAD_RING + 0.5), green)
	for side: float in [1.0, -1.0]:
		var s := NET_BACK
		while s <= PAD_FRONT + 0.01:
			_cube(Vector3(0.2, 0.1, 0.2), at(s, (PAD_HALF - 0.3) * side, PAD + 0.07), white)
			s += (PAD_FRONT - NET_BACK) / 5.0
	var lamp := OmniLight3D.new()
	lamp.name = "PadLamp"
	lamp.light_color = Color(0.85, 1.0, 0.88)
	lamp.light_energy = 1.4
	lamp.omni_range = 18.0
	lamp.position = at(PAD_CENTER, 0.0, PAD + 4.0)
	_pad_lights.add_child(lamp)
	_into = parts[&"Pad"]


func _lamp_glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material


# --- Roufs ----------------------------------------------------------------------

## Rouf du bord `side` : passerelle (coque creuse, toit à part), bloc
## médian à tourelle, bloc arrière sous l'hélipont, galerie en encorbellement.
func _build_house(side: float) -> void:
	var t0 := HOUSE_IN * side
	var t1 := HOUSE_OUT * side
	var wall := 0.18
	# Passerelle : le bas des cloisons seulement (le haut est avec le toit,
	# `_build_bridge_roof`), pour qu'on voie dedans une fois le toit effacé.
	for edge: float in [t0, t1]:
		var inward := -signf(edge - (t0 + t1) * 0.5)
		if edge == t0:
			# Cloison côté pont : ouverte à la porte.
			_block(BRIDGE_BACK, DOOR_AT - DOOR_HALF, edge, edge + inward * wall, DECK, DECK + BRIDGE_CUT, _m_white)
			_block(DOOR_AT + DOOR_HALF, BRIDGE_FRONT, edge, edge + inward * wall, DECK, DECK + BRIDGE_CUT, _m_white)
			for jamb: float in [DOOR_AT - DOOR_HALF, DOOR_AT + DOOR_HALF]:
				_block(jamb - 0.06, jamb + 0.06, edge - inward * 0.04, edge + inward * (wall + 0.04), DECK, DECK + BRIDGE_CUT, _m_dark)
		else:
			_block(BRIDGE_BACK, BRIDGE_FRONT, edge, edge + inward * wall, DECK, DECK + BRIDGE_CUT, _m_white)
	_block(BRIDGE_FRONT - wall, BRIDGE_FRONT, t0, t1, DECK, DECK + BRIDGE_CUT, _m_white)
	_block(BRIDGE_BACK, BRIDGE_BACK + wall, t0, t1, DECK, DECK + BRIDGE_CUT, _m_white)
	# Poste de pilotage : pupitre, fauteuils, armoire.
	var mid := (t0 + t1) * 0.5
	_block(17.3, 17.9, mid - 1.7, mid + 1.7, DECK, DECK + 1.05, _m_dark)
	_cube(Vector3(3.2, 0.06, 0.7), at(17.45, mid, DECK + 1.2), _m_steel, Basis(Vector3.RIGHT, 0.5))
	for seat: float in [-0.9, 0.9]:
		_block(15.6, 16.2, mid + seat - 0.3, mid + seat + 0.3, DECK, DECK + 0.5, _m_dark)
		_block(15.5, 15.62, mid + seat - 0.3, mid + seat + 0.3, DECK + 0.5, DECK + 1.25, _m_dark)
	_block(6.3, 7.0, mid + 0.4 * side, mid + 1.9 * side, DECK, DECK + 1.9, _m_steel)
	_block(9.5, 11.3, mid - 0.6, mid + 0.6, DECK, DECK + 0.85, _m_steel)
	# Bloc médian, tourelle légère et rambarde sur son toit.
	_block(PAD_FRONT, BRIDGE_BACK, t0, t1, DECK, DECK + MID_HEIGHT, _m_white)
	var mount := at(3.85, mid, DECK + MID_HEIGHT)
	_rod(mount, mount + Vector3.UP * 0.55, 0.75, _m_hull, 14)
	_ball(mount + Vector3.UP * 0.55, Vector3(0.7, 0.45, 0.7), _m_white)
	_rod(mount + Vector3(0, 0.75, -0.4), mount + Vector3(0, 0.95, -1.9), 0.07, _m_dark, 8)
	_rail(PackedVector3Array([at(BRIDGE_BACK - 0.1, t1, DECK + MID_HEIGHT), at(PAD_FRONT, t1, DECK + MID_HEIGHT)]), _m_steel)
	_rail(PackedVector3Array([at(BRIDGE_BACK - 0.1, t0, DECK + MID_HEIGHT), at(1.6, t0, DECK + MID_HEIGHT)]), _m_steel)
	# Bloc arrière : il porte l'hélipont ; coursive haute côté mer.
	var under := PAD - PAD_THICKNESS
	_block(PAD_BACK, PAD_FRONT, t0, t1, DECK, DECK + BRIDGE_HEIGHT, _m_white)
	_block(PAD_BACK, PAD_FRONT, t0, PAD_HALF * side, DECK + BRIDGE_HEIGHT, under, _m_white)
	_rail(PackedVector3Array([at(PAD_FRONT, t1, DECK + BRIDGE_HEIGHT), at(PAD_BACK, t1, DECK + BRIDGE_HEIGHT)]), _m_steel)
	for pane in 6:
		var s := -2.6 - pane * 3.1
		for edge: float in [t0, t1]:
			var outward := Vector3(signf(edge - mid) * 0.05, 0, 0)
			_ext(PackedVector3Array([at(s, edge, DECK + 3.3), at(s, edge, DECK + 4.5), at(s - 2.5, edge, DECK + 4.5), at(s - 2.5, edge, DECK + 3.3)]), outward, _m_glass)
	for s: float in [-4.0, -12.0, -19.0]:
		_ext(PackedVector3Array([at(s, t1, DECK + 0.1), at(s, t1, DECK + 2.0), at(s - 1.0, t1, DECK + 2.0), at(s - 1.0, t1, DECK + 0.1)]), Vector3(side * 0.05, 0, 0), _m_hull)
	# Galerie en encorbellement : plancher, console, rambarde, réservoirs.
	var rim := 15.0 * side
	var gallery := DECK + 2.4
	_block(-13.0, 2.0, t1, rim, gallery, gallery + 0.22, _m_hull)
	_ext(PackedVector3Array([at(2.0, t1, DECK + 0.4), at(2.0, t1, gallery), at(2.0, rim, gallery)]), Vector3(0, 0, 15.0), _m_white)
	_rail(PackedVector3Array([at(2.0, t1, gallery + 0.22), at(2.0, rim, gallery + 0.22), at(-13.0, rim, gallery + 0.22), at(-13.0, t1, gallery + 0.22)]), _m_steel)
	for s: float in [-0.2, -4.6, -9.0]:
		var tank := 14.0 * side
		_rod(at(s, tank, gallery + 0.85), at(s - 3.0, tank, gallery + 0.85), 0.6, _m_white, 12)
		_ball(at(s, tank, gallery + 0.85), Vector3(0.6, 0.6, 0.35), _m_white)
		_ball(at(s - 3.0, tank, gallery + 0.85), Vector3(0.6, 0.6, 0.35), _m_white)
		for strap: float in [0.7, 2.3]:
			_rod(at(s - strap, tank, gallery + 0.85), at(s - strap - 0.1, tank, gallery + 0.85), 0.65, _m_steel, 12)


## Toit de la passerelle `side` et ce qu'il porte : lance-missiles, coffre,
## antenne.
func _build_bridge_roof(side: float) -> void:
	var t0 := minf(HOUSE_IN * side, HOUSE_OUT * side)
	var t1 := maxf(HOUSE_IN * side, HOUSE_OUT * side)
	var mid := (t0 + t1) * 0.5
	var roof := DECK + BRIDGE_HEIGHT
	_block(BRIDGE_BACK - 0.15, BRIDGE_FRONT - BRIDGE_SLOPE + 0.45, t0 - 0.15, t1 + 0.15, roof, roof + 0.16, _m_hull)
	# Haut des cloisons, à fenêtres.
	var wall := 0.18
	var profile := PackedVector2Array([
		Vector2(BRIDGE_FRONT, BRIDGE_CUT), Vector2(BRIDGE_FRONT, BRIDGE_SILL), Vector2(BRIDGE_FRONT - BRIDGE_SLOPE, BRIDGE_HEIGHT),
		Vector2(BRIDGE_BACK, BRIDGE_HEIGHT), Vector2(BRIDGE_BACK, BRIDGE_CUT)])
	for edge: float in [t0, t1]:
		var inward := -signf(edge - mid)
		var flank := PackedVector3Array()
		for point in profile:
			flank.append(at(point.x, edge, DECK + point.y))
		_ext(flank, Vector3(inward * wall, 0, 0), _m_white)
		var outward := Vector3(-inward * 0.05, 0, 0)
		_ext(PackedVector3Array([at(18.25, edge, DECK + 3.35), at(17.35, edge, DECK + 4.65), at(15.0, edge, DECK + 4.65), at(15.0, edge, DECK + 3.35)]), outward, _m_glass)
		for s: float in [10.9, 9.2, 7.5]:
			_ext(PackedVector3Array([at(s, edge, DECK + 2.3), at(s, edge, DECK + 2.62), at(s - 1.3, edge, DECK + 2.62), at(s - 1.3, edge, DECK + 2.3)]), outward, _m_glass)
	var door := HOUSE_IN * side
	_ext(PackedVector3Array([at(DOOR_AT + DOOR_HALF, door, DECK + BRIDGE_CUT), at(DOOR_AT + DOOR_HALF, door, DECK + 2.1), at(DOOR_AT - DOOR_HALF, door, DECK + 2.1), at(DOOR_AT - DOOR_HALF, door, DECK + BRIDGE_CUT)]), Vector3(-side * 0.05, 0, 0), _m_dark)
	# Avant : allège, pare-brise incliné en trois vitres ; arrière.
	_block(BRIDGE_FRONT - wall, BRIDGE_FRONT, t0, t1, DECK + BRIDGE_CUT, DECK + BRIDGE_SILL, _m_white)
	_block(BRIDGE_BACK, BRIDGE_BACK + wall, t0, t1, DECK + BRIDGE_CUT, DECK + BRIDGE_HEIGHT, _m_white)
	var low := at(BRIDGE_FRONT, 0.0, DECK + BRIDGE_SILL)
	var high := at(BRIDGE_FRONT - BRIDGE_SLOPE, 0.0, DECK + BRIDGE_HEIGHT)
	var slope := (high - low).normalized()
	var face := Vector3.RIGHT.cross(slope)
	if face.z > 0.0:
		face = -face
	var screen := Basis(Vector3.RIGHT, slope, Vector3.RIGHT.cross(slope))
	var middle := (low + high) * 0.5 + Vector3(mid, 0, 0)
	_cube(Vector3(t1 - t0, low.distance_to(high), 0.12), middle, _m_white, screen)
	for pane in 3:
		var across := lerpf(t0, t1, (pane + 0.5) / 3.0)
		_cube(Vector3((t1 - t0) / 3.0 - 0.22, low.distance_to(high) * 0.62, 0.06), (low + high) * 0.5 + Vector3(across, 0, 0) + face * 0.07 + slope * 0.15, _m_glass, screen)
	var mount := at(12.3, mid, roof + 0.16)
	launchers.append(mount + Vector3(0, 1.6, -1.4))
	_rod(mount, mount + Vector3.UP * 0.7, 0.5, _m_hull, 12)
	_cube(Vector3(1.9, 0.5, 0.6), mount + Vector3.UP * 0.95, _m_steel)
	for x: float in [-0.62, 0.62]:
		for y: float in [0.85, 1.35]:
			_rod(mount + Vector3(x, y, 0.9), mount + Vector3(x, y + 0.75, -1.3), 0.21, _m_dark, 8)
	_block(7.0, 8.6, mid - 0.7, mid + 0.7, roof + 0.16, roof + 1.05, _m_white)
	var whip := at(6.4, mid + 1.6 * side, roof + 0.16)
	_rod(whip, whip + Vector3.UP * 3.6, 0.035, _m_dark, 6)
	_rail(PackedVector3Array([at(BRIDGE_BACK, HOUSE_OUT * side, roof + 0.16), at(15.0, HOUSE_OUT * side, roof + 0.16)]), _m_steel)


# --- Hélipont et mât --------------------------------------------------------------

func _build_pad() -> void:
	for piece in pad_pieces():
		_slab(piece, PAD - PAD_THICKNESS, PAD, _m_hull)
	_block(PAD_FRONT, 2.6, -1.2, 1.2, PAD - 1.4, PAD - PAD_THICKNESS, _m_hull)
	# Cercle d'appontage, « H », joints des panneaux.
	var center := at(PAD_CENTER, 0.0, PAD + 0.02)
	for i in 48:
		var a := TAU * i / 48.0
		var b := TAU * (i + 1) / 48.0
		var d0 := Vector3(cos(a), 0, sin(a))
		var d1 := Vector3(cos(b), 0, sin(b))
		_face(PackedVector3Array([center + d0 * (PAD_RING - 0.3), center + d0 * PAD_RING, center + d1 * PAD_RING, center + d1 * (PAD_RING - 0.3)]), Vector3.UP, _m_mark)
	for t: float in [-1.4, 1.4]:
		_block(PAD_CENTER - 2.2, PAD_CENTER + 2.2, t - 0.25, t + 0.25, PAD, PAD + 0.02, _m_mark)
	_block(PAD_CENTER - 0.25, PAD_CENTER + 0.25, -1.4, 1.4, PAD, PAD + 0.02, _m_mark)
	for t: float in [-5.2, 5.2]:
		_block(PAD_BACK, PAD_FRONT, t - 0.04, t + 0.04, PAD, PAD + 0.015, _m_dark)
	for s: float in [-16.2, -1.6]:
		_block(s - 0.04, s + 0.04, -PAD_HALF, PAD_HALF, PAD, PAD + 0.015, _m_dark)
	# Rebord, rambardes de l'arrière, coffres au pied du mât.
	for side: float in [1.0, -1.0]:
		_block(PAD_BACK, PAD_FRONT, PAD_HALF * side - 0.08, PAD_HALF * side + 0.08, PAD, PAD + 0.14, _m_white)
		_rail(PackedVector3Array([
			at(-16.6, PAD_HALF * side, PAD), at(-19.5, 14.0 * side, PAD), at(-23.6, 14.0 * side, PAD),
			at(PAD_BACK - 3.0, 12.5 * side, PAD), at(PAD_BACK - 3.0, 4.2 * side, PAD)]), _m_steel)
		for row in 4:
			var t := (4.6 + row * 1.5) * side
			_block(-22.9, -21.9, t - 0.6, t + 0.6, PAD, PAD + 0.85, _m_white)
		_ball(at(-19.6, 11.6 * side, PAD + 0.35), Vector3(0.75, 0.5, 0.75), _m_white)


## Mât incliné vers l'arrière : deux flasques, radôme, vergue à deux dômes
## et fouets, radar tournant en tête.
func _build_mast() -> void:
	var top := PAD + 12.4
	for side: float in [1.0, -1.0]:
		var foot := at(-20.4, 3.3 * side, PAD)
		var head := at(-24.6, 1.0 * side, top)
		_beam(foot, head, 0.35, 1.5, _m_white)
		_beam(at(-24.4, 3.3 * side, PAD), at(-24.9, 1.3 * side, PAD + 7.2), 0.3, 0.8, _m_white)
		for share: float in [0.3, 0.55, 0.8]:
			_beam(foot.lerp(head, share), at(-24.4, 3.3 * side, PAD).lerp(at(-24.9, 1.3 * side, PAD + 7.2), minf(share * 1.25, 1.0)), 0.16, 0.16, _m_steel)
	for height: float in [3.0, 6.9, 10.2]:
		var share := height / (top - PAD)
		var half := lerpf(3.3, 1.0, share)
		var s := lerpf(-20.4, -24.6, share)
		_block(s - 0.9, s + 0.9, -half, half, PAD + height, PAD + height + 0.18, _m_hull)
	# Radôme sur sa tablette.
	_block(-23.8, -20.6, -1.7, 1.7, PAD + 5.0, PAD + 5.2, _m_hull)
	_ball(at(-22.1, 0.0, PAD + 6.7), Vector3(1.55, 1.55, 1.55), _m_white)
	# Vergue : plateforme, deux petits dômes, fouets.
	var yard := PAD + 8.6
	_block(-24.4, -22.8, -6.6, 6.6, yard, yard + 0.14, _m_hull)
	for side: float in [1.0, -1.0]:
		_rod(at(-23.6, 5.2 * side, yard + 0.14), at(-23.6, 5.2 * side, yard + 0.45), 0.6, _m_white, 12)
		_ball(at(-23.6, 5.2 * side, yard + 0.45), Vector3(0.6, 0.4, 0.6), _m_white)
		_rod(at(-23.6, 6.4 * side, yard + 0.14), at(-23.6, 6.4 * side, yard + 3.8), 0.035, _m_dark, 6)
		_rod(at(-24.3, 13.6 * side, PAD), at(-24.3, 13.6 * side, PAD + 4.2), 0.04, _m_dark, 6)
	# Tête : embase et antenne tournante.
	_block(-25.3, -23.9, -1.1, 1.1, top, top + 0.2, _m_hull)
	_rod(at(-24.6, 0.0, top + 0.2), at(-24.6, 0.0, top + 0.75), 0.3, _m_white, 10)
	_radar = Node3D.new()
	_radar.name = "Radar"
	(parts[&"Pad"] as Node3D).add_child(_radar)
	_radar.position = at(-24.6, 0.0, top + 0.95)
	var pad := _into
	_into = _radar
	_cube(Vector3(5.0, 0.4, 0.6), Vector3.ZERO, _m_white)
	_cube(Vector3(4.6, 0.18, 0.2), Vector3(0, 0.28, 0), _m_steel)
	_into = pad


# --- Propulsion -------------------------------------------------------------------

## Hélices carénées : tuyère, grilles, pales, moyeu, nacelle et son pylône,
## trois gouvernails derrière chacune.
func _build_fans() -> void:
	var fans := _into
	for side: float in [1.0, -1.0]:
		var hub := at(FAN_AT, FAN_SIDE * side, FAN_HEIGHT)
		# Tuyère : profil tourné autour de l'axe.
		var rings: Array[PackedVector3Array] = []
		var centers := PackedVector3Array()
		var section: Array[Vector2] = [Vector2(-1.5, 5.0), Vector2(-1.3, FAN_RADIUS + 0.05), Vector2(1.5, FAN_RADIUS - 0.1), Vector2(1.5, 4.85), Vector2(-1.2, 4.7)]
		for i in 40:
			var a := TAU * i / 40.0
			var radial := Vector3(cos(a), sin(a), 0)
			var ring := PackedVector3Array()
			for point in section:
				ring.append(hub + radial * point.y + Vector3(0, 0, point.x))
			rings.append(ring)
			centers.append(hub + radial * 5.05)
		_skin(rings, centers, _m_hull, true, true, true)
		# Grilles, avant et arrière.
		for z: float in [-1.35, 1.45]:
			for k in range(-5, 6):
				var offset := k * 0.86
				var half := sqrt(4.75 * 4.75 - offset * offset)
				_beam(hub + Vector3(offset, -half, z), hub + Vector3(offset, half, z), 0.05, 0.05, _m_steel)
				_beam(hub + Vector3(-half, offset, z), hub + Vector3(half, offset, z), 0.05, 0.05, _m_steel)
		# Moyeu, nacelle, pylônes.
		_rod(hub + Vector3(0, 0, -1.4), hub + Vector3(0, 0, 1.6), 0.85, _m_white, 14)
		_rod(hub + Vector3(0, 0, 1.6), hub + Vector3(0, 0, 2.5), 0.85, _m_white, 14, 0.25)
		_rod(at(-27.4, FAN_SIDE * side, FAN_HEIGHT), hub + Vector3(0, 0, -1.4), 1.05, _m_white, 14)
		_rod(at(-26.2, FAN_SIDE * side, FAN_HEIGHT), at(-27.4, FAN_SIDE * side, FAN_HEIGHT), 0.7, _m_dark, 14, 1.05)
		for ring_at: float in [-29.5, -32.5, -35.5]:
			_rod(at(ring_at, FAN_SIDE * side, FAN_HEIGHT), at(ring_at - 0.2, FAN_SIDE * side, FAN_HEIGHT), 1.12, _m_steel, 14)
		for s: float in [-29.0, -34.0]:
			_block(s - 0.9, s, FAN_SIDE * side - 0.5, FAN_SIDE * side + 0.5, DECK, FAN_HEIGHT - 0.8, _m_hull)
		_block(FAN_AT - 1.6, -34.5, FAN_SIDE * side - 1.0, FAN_SIDE * side + 1.0, DECK - 0.9, DECK + 0.1, _m_hull)
		_block(FAN_AT - 0.5, FAN_AT + 0.5, FAN_SIDE * side - 0.35, FAN_SIDE * side + 0.35, FAN_HEIGHT - FAN_RADIUS, FAN_HEIGHT - 0.8, _m_hull)
		_beam(hub + Vector3(-4.8, 0, 0), hub + Vector3(4.8, 0, 0), 0.3, 0.5, _m_hull)
		# Gouvernails.
		for vane: float in [-3.2, 0.0, 3.2]:
			var pivot := Node3D.new()
			pivot.name = "Rudder"
			pivot.set_meta(&"axis", at(FAN_AT - 1.9, FAN_SIDE * side + vane, FAN_HEIGHT))
			fans.add_child(pivot)
			_rudders.append(pivot)
			_into = pivot
			_block(FAN_AT - 4.4, FAN_AT - 1.9, FAN_SIDE * side + vane - 0.08, FAN_SIDE * side + vane + 0.08, FAN_HEIGHT - 4.9, FAN_HEIGHT + 4.9, _m_hull)
			_into = fans
		for y: float in [-4.95, 4.85]:
			_block(FAN_AT - 4.3, FAN_AT - 1.6, FAN_SIDE * side - 3.4, FAN_SIDE * side + 3.4, FAN_HEIGHT + y, FAN_HEIGHT + y + 0.12, _m_steel)
		# Pales, sur un nœud qui tourne.
		var rotor := Node3D.new()
		rotor.name = "RotorR" if side > 0.0 else "RotorL"
		fans.add_child(rotor)
		rotor.position = hub
		_rotors.append(rotor)
		_into = rotor
		for blade in 4:
			var a := TAU * blade / 4.0 + PI * 0.25
			var radial := Vector3(cos(a), sin(a), 0)
			_beam(radial * 0.7, radial * 4.6, 1.25, 0.12, _m_dark, 0.5 * side)
		_into = fans


# --- Outils ---------------------------------------------------------------------

func _mat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


## Les pièces suivantes vont dans le groupe `group_name` (créé au besoin).
func _use(group_name: StringName) -> void:
	if not parts.has(group_name):
		var node := Node3D.new()
		node.name = group_name
		add_child(node)
		parts[group_name] = node
	_into = parts[group_name]


## Surface en construction du groupe courant pour `material`, lissée ou non.
func _surf(material: Material, smooth: bool) -> SurfaceTool:
	var key := "%d:%d:%d" % [_into.get_instance_id(), material.get_instance_id(), int(smooth)]
	if not _surfs.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(0 if smooth else -1)
		_surfs[key] = {"tool": tool, "into": _into, "material": material}
	return _surfs[key]["tool"]


## Réunit les surfaces en maillages, un par groupe, matériau et lissage.
func _flush() -> void:
	for entry: Dictionary in _surfs.values():
		var tool: SurfaceTool = entry["tool"]
		tool.generate_normals()
		var instance := MeshInstance3D.new()
		instance.mesh = tool.commit()
		instance.material_override = entry["material"]
		(entry["into"] as Node3D).add_child(instance)
	_surfs.clear()


## Triangle dont la face avant regarde vers `out`.
func _tr(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var swap := b
		b = c
		c = swap
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)


## Face plane convexe tournée vers `out`.
func _face(points: PackedVector3Array, out: Vector3, material: Material, flip: bool = false) -> void:
	var tool := _surf(material, false)
	for i in range(1, points.size() - 1):
		_tr(tool, points[0], points[i], points[i + 1], -out if flip else out)


## Prisme : polygone plan convexe `base` extrudé de `along`.
func _ext(base: PackedVector3Array, along: Vector3, material: Material) -> void:
	var axis := along.normalized()
	var top := PackedVector3Array()
	var middle := Vector3.ZERO
	for point in base:
		top.append(point + along)
		middle += point / base.size()
	_face(base, -axis, material)
	_face(top, axis, material)
	for i in base.size():
		var a := base[i]
		var b := base[(i + 1) % base.size()]
		var out := (a + b) * 0.5 - middle
		out -= axis * out.dot(axis)
		_face(PackedVector3Array([a, b, b + along, a + along]), out, material)


## Dalle : contour en plan (s, t) entre les hauteurs `low` et `high`.
func _slab(plan: PackedVector2Array, low: float, high: float, material: Material) -> void:
	var base := PackedVector3Array()
	for point in plan:
		base.append(at(point.x, point.y, low))
	_ext(base, Vector3.UP * (high - low), material)


## Boîte d'axes `basis`.
func _cube(size: Vector3, center: Vector3, material: Material, frame: Basis = Basis.IDENTITY) -> void:
	var half := size * 0.5
	var axes: Array[Vector3] = [frame.x * half.x, frame.y * half.y, frame.z * half.z]
	for i in 3:
		var u := axes[(i + 1) % 3]
		var v := axes[(i + 2) % 3]
		for way: float in [-1.0, 1.0]:
			var middle := center + axes[i] * way
			_face(PackedVector3Array([middle - u - v, middle + u - v, middle + u + v, middle - u + v]), axes[i] * way, material)


## Boîte en plan : de `s0` à `s1`, de `t0` à `t1`, de `low` à `high`.
func _block(s0: float, s1: float, t0: float, t1: float, low: float, high: float, material: Material) -> void:
	_cube(Vector3(absf(t1 - t0), high - low, absf(s1 - s0)), at((s0 + s1) * 0.5, (t0 + t1) * 0.5, (low + high) * 0.5), material)


## Poutre de section `width` × `depth` de `a` à `b`, vrillée de `twist` rad.
func _beam(a: Vector3, b: Vector3, width: float, depth: float, material: Material, twist: float = 0.0) -> void:
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var frame := Basis(side, along, side.cross(along))
	if twist != 0.0:
		frame = Basis(along, twist) * frame
	_cube(Vector3(width, a.distance_to(b), depth), (a + b) * 0.5, material, frame)


## Cylindre (ou tronc de cône, `end_radius`) de `a` à `b`.
func _rod(a: Vector3, b: Vector3, radius: float, material: Material, sides: int = 10, end_radius: float = -1.0) -> void:
	var far := radius if end_radius < 0.0 else end_radius
	var axis := (b - a).normalized()
	var u := axis.cross(Vector3.UP)
	if u.length() < 0.01:
		u = Vector3.RIGHT
	u = u.normalized()
	var v := axis.cross(u)
	var barrel := _surf(material, true)
	var caps := _surf(material, false)
	for i in sides:
		var d0 := u * cos(TAU * i / sides) + v * sin(TAU * i / sides)
		var d1 := u * cos(TAU * (i + 1) / sides) + v * sin(TAU * (i + 1) / sides)
		_tr(barrel, a + d0 * radius, b + d0 * far, b + d1 * far, d0 + d1)
		_tr(barrel, a + d0 * radius, b + d1 * far, a + d1 * radius, d0 + d1)
		_tr(caps, a, a + d0 * radius, a + d1 * radius, -axis)
		_tr(caps, b, b + d0 * far, b + d1 * far, axis)


## Ellipsoïde de demi-axes `radii` (sa moitié basse seule : `lower`).
func _ball(center: Vector3, radii: Vector3, material: Material, lower: bool = false) -> void:
	var tool := _surf(material, true)
	var rows := 4 if lower else 8
	var cols := 14
	var top := 0.0 if lower else PI * 0.5
	for i in rows:
		var lat0 := lerpf(-PI * 0.5, top, float(i) / rows)
		var lat1 := lerpf(-PI * 0.5, top, float(i + 1) / rows)
		for j in cols:
			var lon0 := TAU * j / cols
			var lon1 := TAU * (j + 1) / cols
			var a := _on_ball(radii, lat0, lon0)
			var b := _on_ball(radii, lat0, lon1)
			var c := _on_ball(radii, lat1, lon1)
			var d := _on_ball(radii, lat1, lon0)
			var out := a + b + c + d
			if i > 0:
				_tr(tool, center + a, center + b, center + c, out)
			_tr(tool, center + a, center + c, center + d, out)


func _on_ball(radii: Vector3, lat: float, lon: float) -> Vector3:
	return Vector3(cos(lat) * cos(lon) * radii.x, sin(lat) * radii.y, cos(lat) * sin(lon) * radii.z)


## Peau tendue sur des couples `rings`, de l'un au suivant ; `centers` : un
## point à l'intérieur de chaque couple (pour orienter les faces).
func _skin(rings: Array[PackedVector3Array], centers: PackedVector3Array, material: Material, smooth: bool, close_ring: bool, close_path: bool) -> void:
	var tool := _surf(material, smooth)
	var count := rings.size()
	var width := rings[0].size()
	for i in (count if close_path else count - 1):
		var a := rings[i]
		var b := rings[(i + 1) % count]
		var middle := (centers[i] + centers[(i + 1) % count]) * 0.5
		for j in (width if close_ring else width - 1):
			var k := (j + 1) % width
			var out := (a[j] + a[k] + b[j] + b[k]) * 0.25 - middle
			_tr(tool, a[j], b[j], b[k], out)
			_tr(tool, a[j], b[k], a[k], out)


## Rambarde le long de `points` : chandeliers, lisse et sous-lisse.
func _rail(points: PackedVector3Array, material: Material, height: float = 1.0) -> void:
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var posts := maxi(1, roundi(a.distance_to(b) / 1.7))
		for k in posts + 1:
			if k == 0 and i > 0:
				continue
			var foot := a.lerp(b, float(k) / posts)
			_cube(Vector3(0.06, height, 0.06), foot + Vector3.UP * height * 0.5, material)
		_beam(a + Vector3.UP * height, b + Vector3.UP * height, 0.05, 0.05, material)
		_beam(a + Vector3.UP * height * 0.5, b + Vector3.UP * height * 0.5, 0.04, 0.04, material)

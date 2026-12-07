@tool
class_name PatrolBoatModel
extends SabreModel
## Modèle procédural d'une vedette de patrouille de 14 m (`PatrolBoat`).
##
## Repère du modèle : celui des véhicules (l'avant vers -Z, tribord vers
## +X), l'origine à la flottaison au milieu du bateau. La coque est tracée
## dans son propre repère (`_hull` : l'avant vers +X, tribord vers +Z),
## tourné d'un quart de tour. Le quai est à bâbord, son arête à `QUAY` m de
## l'axe : la passerelle, les défenses et les amarres sont de ce côté ;
## amarres et passerelle disparaissent quand elle largue (`moored`).
##
## La timonerie est une coque ouverte : son toit et le mât (`_top`)
## s'effacent quand quelqu'un est dedans (`open`), pour le voir à la barre.
##
## Coque galbée (carène en V, bouchain vif, étrave élancée, tableau
## arrière), pavois et pont en retrait, roufle et timonerie à pare-brise
## incliné, mât tripode (radar, feux, antennes), canon de 20 mm sous masque
## à l'avant, mitrailleuse à l'arrière, rambardes, radeaux de survie.
## `wrecked` la noircit (`SabotageTarget`) ; à flot, elle roule doucement.

## Longueur, demi-largeur maximale (m).
const LENGTH := 14.0
const HALF_BEAM := 1.8
## Distance de l'axe à l'arête du quai (m).
const QUAY := 2.5
## Hauteur du pavois au-dessus du pont, épaisseur (m).
const BULWARK := 0.3
const BULWARK_WIDTH := 0.07
## Limite de la peinture de carène au-dessus de la flottaison (m).
const BOOT_LINE := 0.16
## Élancement de l'étrave : recul des points bas, par mètre sous le plat-bord.
const RAKE := 0.45
## Couples de tracé : abscisse, demi-largeur au plat-bord et au bouchain,
## hauteur du plat-bord, du bouchain et de la quille.
const STATIONS: Array[float] = [-7.0, -4.0, 0.0, 3.0, 5.0, 6.3, 7.0]
const DECK_BEAM: Array[float] = [1.55, 1.75, 1.8, 1.6, 1.1, 0.5, 0.04]
const CHINE_BEAM: Array[float] = [1.4, 1.58, 1.6, 1.25, 0.7, 0.22, 0.02]
const SHEER: Array[float] = [1.15, 1.15, 1.2, 1.32, 1.48, 1.62, 1.72]
const CHINE: Array[float] = [-0.15, -0.2, -0.2, -0.15, -0.1, -0.05, 0.0]
const KEEL: Array[float] = [-0.45, -0.6, -0.7, -0.7, -0.6, -0.45, -0.3]
## Couples du maillage.
const SECTIONS := 40
## Roulis à flot : amplitude (rad), pulsation (rad/s), pilonnement (m).
const ROLL := 0.018
const ROLL_RATE := 0.9
const HEAVE := 0.025

## Plancher de la timonerie, place du canonnier, bouche du canon (repère du
## pivot du canon).
const HOUSE_FLOOR := 1.92
const GUN_AT := 3.5
const MUZZLE := Vector3(0.0, 0.02, -2.2)

## Numéro de coque peint à l'avant.
@export var hull_number: String = "P 21"
## Coulée : noircie, feux éteints, plus de roulis.
var wrecked: bool = false:
	set(value):
		wrecked = value
		_apply_wreck()

## Amarrée : passerelle et amarres en place.
var moored: bool = true:
	set(value):
		moored = value
		if _moorings:
			_moorings.visible = value
## Timonerie ouverte : toit et mât effacés.
var open: bool = false:
	set(value):
		open = value
		if _top:
			_top.visible = not value

## Tout le bateau (roulis), la coque et ses apparaux (repère de tracé), le
## toit et le mât, l'amarrage ; nœud qui reçoit les pièces en construction.
var _rig: Node3D
var _hull: Node3D
var _top: Node3D
var _moorings: Node3D
var _into: Node3D
var _boat_materials: Array[StandardMaterial3D] = []
var _colors: Array[Color] = []
var _time: float = 0.0

var _m_hull: StandardMaterial3D
var _m_bottom: StandardMaterial3D
var _m_deck: StandardMaterial3D
var _m_house: StandardMaterial3D
var _m_glass: StandardMaterial3D
var _m_dark: StandardMaterial3D
var _m_steel: StandardMaterial3D
var _m_white: StandardMaterial3D
var _m_rope: StandardMaterial3D
var _m_wood: StandardMaterial3D
var _m_rubber: StandardMaterial3D


func _ready() -> void:
	_m_hull = _mat(Color(0.34, 0.38, 0.41), 0.6)
	_m_bottom = _mat(Color(0.42, 0.11, 0.09), 0.8)
	_m_deck = _mat(Color(0.25, 0.3, 0.29), 0.95)
	_m_house = _mat(Color(0.5, 0.54, 0.56), 0.6)
	_m_glass = _mat(Color(0.05, 0.08, 0.1), 0.1, 0.5)
	_m_dark = _mat(Color(0.08, 0.085, 0.09), 0.5, 0.4)
	_m_steel = _mat(Color(0.3, 0.31, 0.32), 0.4, 0.8)
	_m_white = _mat(Color(0.86, 0.86, 0.82), 0.6)
	_m_rope = _mat(Color(0.55, 0.47, 0.32), 1.0)
	_m_wood = _mat(Color(0.42, 0.31, 0.18), 0.9)
	_m_rubber = _mat(Color(0.05, 0.05, 0.05), 0.9)
	_rig = Node3D.new()
	_rig.name = "Rig"
	add_child(_rig)
	_hull = _group(_rig, "Hull")
	# Repère de tracé (avant +X) vers celui des véhicules (avant -Z).
	_hull.rotation.y = PI / 2.0
	_top = _group(_hull, "Top")
	_moorings = _group(_hull, "Moorings")
	gun_pivot = _group(_rig, "GunPivot")
	gun_pivot.position = Vector3(0.0, deck_height(GUN_AT) + 0.86, -GUN_AT)
	_into = _hull
	_build_shell()
	_build_house()
	_into = _top
	_build_roof()
	_build_mast()
	_into = _hull
	_build_foredeck()
	_build_afterdeck()
	_build_rails()
	_into = _moorings
	_build_mooring()
	_into = _hull
	_build_fenders()
	_build_markings()
	_into = gun_pivot
	_build_gun()
	_into = _hull
	_moorings.visible = moored
	_top.visible = not open
	_apply_wreck()


func _group(parent: Node3D, group_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = group_name
	parent.add_child(node)
	return node


## Pas de roues ni d'arceau.
func roll(_distance: float) -> void:
	pass


func steer(_angle: float) -> void:
	pass


func fold(_folded: bool) -> void:
	pass


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or wrecked:
		return
	_time += delta
	_rig.rotation.z = ROLL * sin(_time * ROLL_RATE)
	_rig.position.y = HEAVE * sin(_time * ROLL_RATE * 0.7 + 1.0)


# --- Tracé -----------------------------------------------------------------

## Valeur de `table` (une par couple de `STATIONS`) à l'abscisse `x`.
static func _value(table: Array[float], x: float) -> float:
	var last := STATIONS.size() - 1
	var index := 0
	while index < last - 1 and x > STATIONS[index + 1]:
		index += 1
	var weight := clampf((x - STATIONS[index]) / (STATIONS[index + 1] - STATIONS[index]), 0.0, 1.0)
	var pre := table[maxi(index - 1, 0)]
	var post := table[mini(index + 2, last)]
	return cubic_interpolate(table[index], table[index + 1], pre, post, weight)


## Demi-largeur et hauteur du plat-bord à l'abscisse `x`.
static func gunwale(x: float) -> Vector2:
	return Vector2(maxf(_value(DECK_BEAM, x), 0.03), _value(SHEER, x))


## Hauteur du pont à l'abscisse `x`.
static func deck_height(x: float) -> float:
	return _value(SHEER, x) - BULWARK


## Point de la coque : abscisse du couple, demi-largeur signée, hauteur ;
## l'étrave recule vers le bas.
static func _hull_point(x: float, half: float, y: float) -> Vector3:
	var back := RAKE * (_value(SHEER, x) - y) * smoothstep(4.0, 7.0, x)
	return Vector3(x - back, y, half)


func _build_shell() -> void:
	var bottom: Array[PackedVector3Array] = []
	var boot: Array[PackedVector3Array] = []
	var side: Array[PackedVector3Array] = []
	var cap: Array[PackedVector3Array] = []
	var inner: Array[PackedVector3Array] = []
	var deck: Array[PackedVector3Array] = []
	for section in SECTIONS + 1:
		var x := lerpf(-LENGTH * 0.5, LENGTH * 0.5, float(section) / SECTIONS)
		var top := gunwale(x)
		var chine_half := minf(maxf(_value(CHINE_BEAM, x), 0.02), top.x)
		var chine_y := _value(CHINE, x)
		var keel := _hull_point(x, 0.0, _value(KEEL, x))
		var chine := _hull_point(x, chine_half, chine_y)
		var share := clampf((BOOT_LINE - chine_y) / (top.y - chine_y), 0.0, 1.0)
		var line := _hull_point(x, lerpf(chine_half, top.x, share), BOOT_LINE)
		var edge := _hull_point(x, top.x, top.y)
		var inside := maxf(top.x - BULWARK_WIDTH, 0.01)
		var lip := Vector3(edge.x, top.y, inside)
		var floor_edge := Vector3(edge.x, top.y - BULWARK, inside)
		bottom.append(PackedVector3Array([keel, chine]))
		boot.append(PackedVector3Array([chine, line]))
		side.append(PackedVector3Array([line, edge]))
		cap.append(PackedVector3Array([edge, lip]))
		inner.append(PackedVector3Array([lip, floor_edge]))
		deck.append(PackedVector3Array([floor_edge * Vector3(1, 1, -1), floor_edge]))
	for mirror: float in [1.0, -1.0]:
		_skin(bottom, _m_bottom, mirror).name = "Bottom"
		_skin(boot, _m_bottom, mirror).name = "BootTop"
		_skin(side, _m_hull, mirror).name = "Topside"
		_skin(cap, _m_hull, mirror).name = "Gunwale"
		_skin(inner, _m_hull, mirror).name = "Bulwark"
	_skin(deck, _m_deck, 1.0).name = "Deck"
	# Tableau arrière : carène, bordé, pavois.
	var stern := -LENGTH * 0.5
	var top := gunwale(stern)
	var chine_half := _value(CHINE_BEAM, stern)
	var chine_y := _value(CHINE, stern)
	var share := (BOOT_LINE - chine_y) / (top.y - chine_y)
	var line_half := lerpf(chine_half, top.x, share)
	_prism(PackedVector2Array([Vector2(0, _value(KEEL, stern)), Vector2(chine_half, chine_y), Vector2(line_half, BOOT_LINE),
			Vector2(-line_half, BOOT_LINE), Vector2(-chine_half, chine_y)]), stern - 0.01, stern + 0.03, _m_bottom, true).name = "TransomBottom"
	_prism(PackedVector2Array([Vector2(line_half, BOOT_LINE), Vector2(top.x, top.y), Vector2(-top.x, top.y), Vector2(-line_half, BOOT_LINE)]),
			stern - 0.01, stern + BULWARK_WIDTH, _m_hull, true).name = "Transom"
	# Liston : bourrelet sombre sous le plat-bord, sur toute la longueur.
	for mirror: float in [1.0, -1.0]:
		var before := Vector3.ZERO
		for section in SECTIONS + 1:
			var x := lerpf(-LENGTH * 0.5, LENGTH * 0.5, float(section) / SECTIONS)
			var rim := gunwale(x)
			var at := _hull_point(x, rim.x * 0.985 + 0.02, rim.y - 0.22) * Vector3(1, 1, mirror)
			if section > 0:
				_rod(before, at, 0.035, _m_rubber)
			before = at
	# Hublots de la coque, à l'avant.
	for x: float in [1.6, 2.5, 3.4]:
		var rim := gunwale(x)
		for mirror: float in [1.0, -1.0]:
			_disc(Vector3(x, rim.y - 0.5, (rim.x - 0.07) * mirror), 0.09, Vector3(0, 0, mirror), _m_glass)


# --- Superstructure --------------------------------------------------------

func _build_house() -> void:
	var base := deck_height(-1.0) - 0.03
	var top := base + 1.05
	var roof := top + 1.1
	# Roufle, puis timonerie à pare-brise incliné.
	_prism(PackedVector2Array([Vector2(-3.4, base), Vector2(-3.4, top), Vector2(1.0, top), Vector2(1.3, base)]), -1.15, 1.15, _m_house).name = "Deckhouse"
	# Timonerie : une coque ouverte en haut (le toit est à part).
	_prism(PackedVector2Array([Vector2(-2.3, top), Vector2(-2.45, roof), Vector2(0.1, roof), Vector2(0.75, top)]), -1.0, 1.0, _m_house, false, [1, 3]).name = "Wheelhouse"
	# Poste de barre : pupitre, roue, fauteuil, table à cartes.
	_cube(Vector3(0.35, 0.75, 1.5), Vector3(0.25, top + 0.375, 0), _m_dark).name = "Console"
	_beam(Vector3(0.1, top + 0.75, 0), Vector3(0.42, top + 0.95, 0), 0.03, 1.4, _m_steel)
	_disc(Vector3(0.04, top + 0.85, 0.3), 0.19, Vector3(1, 0.3, 0).normalized(), _m_wood).name = "Wheel"
	_cube(Vector3(0.45, 0.45, 0.45), Vector3(-0.75, top + 0.225, 0.3), _m_dark).name = "Chair"
	_cube(Vector3(0.08, 0.5, 0.45), Vector3(-1.0, top + 0.7, 0.3), _m_dark)
	_cube(Vector3(0.7, 0.7, 0.5), Vector3(-1.9, top + 0.35, -0.7), _m_wood).name = "ChartTable"
	# Pare-brise en trois vitres, montants entre elles.
	var low := Vector3(0.75, top, 0).lerp(Vector3(0.1, roof, 0), 0.22) + Vector3(0.02, 0, 0)
	var high := Vector3(0.75, top, 0).lerp(Vector3(0.1, roof, 0), 0.86) + Vector3(0.02, 0, 0)
	for z: float in [-0.62, 0.0, 0.62]:
		_beam(low + Vector3(0, 0, z), high + Vector3(0, 0, z), 0.03, 0.56, _m_glass).name = "Windscreen"
	# Vitres latérales et arrière, portes, hublots du roufle.
	for mirror: float in [1.0, -1.0]:
		for x: float in [-1.75, -0.95, -0.2]:
			_cube(Vector3(0.66, 0.52, 0.03), Vector3(x, top + 0.68, 1.0 * mirror), _m_glass)
		_cube(Vector3(0.62, 0.92, 0.03), Vector3(-2.85, base + 0.52, 1.15 * mirror), _m_hull).name = "Door"
		_cube(Vector3(0.05, 0.05, 0.05), Vector3(-2.62, base + 0.55, 1.18 * mirror), _m_steel)
		_disc(Vector3(-2.85, base + 0.75, 1.17 * mirror), 0.1, Vector3(0, 0, mirror), _m_glass)
		for x: float in [-1.9, -1.0, -0.1]:
			_disc(Vector3(x, base + 0.62, 1.155 * mirror), 0.11, Vector3(0, 0, mirror), _m_glass)
		# Main courante le long du roufle.
		_rod(Vector3(-2.3, base + 0.98, 1.2 * mirror), Vector3(0.8, base + 0.98, 1.2 * mirror), 0.018, _m_steel)
		# Feux de route : rouge à bâbord, vert à tribord.
		var lamp := _light(Color(0.1, 0.9, 0.25) if mirror > 0.0 else Color(0.95, 0.1, 0.08))
		_cube(Vector3(0.14, 0.1, 0.06), Vector3(-0.6, roof - 0.3, 1.04 * mirror), lamp).name = "SideLight"
	_cube(Vector3(0.03, 0.5, 1.2), Vector3(-2.47, top + 0.68, 0), _m_glass)
	for z: float in [-0.62, 0.62]:
		_rod(Vector3(-3.3, top + 0.24, z), Vector3(-2.55, top + 0.24, z), 0.2, _m_white).name = "LifeRaft"
		for x: float in [-3.15, -2.7]:
			_cube(Vector3(0.05, 0.1, 0.46), Vector3(x, top + 0.05, z), _m_steel)


## Toit de la timonerie et ce qu'il porte (effacés quand elle est ouverte).
func _build_roof() -> void:
	var top := deck_height(-1.0) - 0.03 + 1.05
	var roof := top + 1.1
	# Toit débordant, visière au-dessus du pare-brise.
	_cube(Vector3(3.0, 0.07, 2.3), Vector3(-1.1, roof + 0.035, 0), _m_hull).name = "Roof"
	_beam(Vector3(0.38, roof + 0.05, 0), Vector3(0.75, roof - 0.06, 0), 0.03, 2.2, _m_hull)
	# Projecteur orientable.
	_rod(Vector3(-0.1, roof + 0.05, 0.75), Vector3(-0.1, roof + 0.3, 0.75), 0.03, _m_steel)
	_rod(Vector3(-0.22, roof + 0.36, 0.75), Vector3(0.06, roof + 0.36, 0.75), 0.13, _m_dark).name = "Searchlight"
	_disc(Vector3(0.065, roof + 0.36, 0.75), 0.115, Vector3(1, 0, 0), _light(Color(1.0, 0.95, 0.8)))
	# Corne de brume.
	_rod(Vector3(-0.3, roof + 0.12, -0.7), Vector3(0.1, roof + 0.12, -0.7), 0.05, _m_steel)


func _build_mast() -> void:
	var roof := deck_height(-1.0) - 0.03 + 2.15 + 0.07
	var head := Vector3(-1.9, roof + 1.9, 0)
	# Tripode.
	for foot: Vector3 in [Vector3(-2.3, roof, -0.55), Vector3(-2.3, roof, 0.55), Vector3(-1.2, roof, 0.0)]:
		_rod(foot, head, 0.035, _m_steel)
	# Plateforme et radar.
	_cube(Vector3(0.6, 0.04, 0.6), Vector3(-1.75, roof + 1.05, 0), _m_steel)
	_rod(Vector3(-1.75, roof + 1.07, 0), Vector3(-1.75, roof + 1.25, 0), 0.07, _m_white)
	var scanner := _cube(Vector3(0.1, 0.09, 1.35), Vector3(-1.75, roof + 1.3, 0), _m_white)
	scanner.name = "Radar"
	scanner.rotation.y = 0.5
	# Vergue, antennes fouets, feu de mât.
	_rod(Vector3(-1.9, roof + 1.6, -0.95), Vector3(-1.9, roof + 1.6, 0.95), 0.022, _m_steel)
	for z: float in [-0.95, 0.95]:
		_rod(Vector3(-1.9, roof + 1.6, z), Vector3(-2.05, roof + 2.9, z), 0.012, _m_dark)
	_rod(head, head + Vector3(0, 0.35, 0), 0.02, _m_steel)
	_sphere(head + Vector3(0, 0.4, 0), 0.06, _light(Color(1.0, 0.97, 0.9))).name = "MastLight"
	# Pavillon à la corne.
	_rod(head + Vector3(0, -0.3, 0), head + Vector3(-0.75, 0.05, 0), 0.012, _m_steel)
	_cube(Vector3(0.5, 0.3, 0.012), head + Vector3(-0.62, -0.28, 0), _mat(Color(0.5, 0.1, 0.1), 0.9)).name = "Ensign"


# --- Ponts -------------------------------------------------------------------

func _build_foredeck() -> void:
	# Canon de 20 mm : embase et fût (l'arme elle-même tourne, `_build_gun`).
	var at := GUN_AT
	var deck := deck_height(at)
	_rod(Vector3(at, deck - 0.02, 0), Vector3(at, deck + 0.1, 0), 0.5, _m_steel).name = "GunRing"
	_rod(Vector3(at, deck + 0.1, 0), Vector3(at, deck + 0.75, 0), 0.16, _m_hull)
	# Brise-lames en V.
	var wave := deck_height(2.0)
	for mirror: float in [1.0, -1.0]:
		_beam(Vector3(1.75, wave + 0.13, 1.45 * mirror), Vector3(2.35, wave + 0.13, 0.0), 0.26, 0.04, _m_hull)
	# Guindeau, chaîne, ancre à poste, bittes d'amarrage.
	var bow := deck_height(5.5)
	_cube(Vector3(0.4, 0.22, 0.5), Vector3(5.2, bow + 0.11, 0), _m_steel).name = "Windlass"
	_rod(Vector3(5.2, bow + 0.2, -0.32), Vector3(5.2, bow + 0.2, 0.32), 0.1, _m_dark)
	_rod(Vector3(5.4, bow + 0.08, 0.1), Vector3(6.35, deck_height(6.3) + 0.06, 0.05), 0.025, _m_dark)
	var stem := gunwale(6.4)
	_cube(Vector3(0.1, 0.5, 0.06), _hull_point(6.4, stem.x + 0.03, stem.y - 0.35), _m_dark).name = "Anchor"
	_cube(Vector3(0.34, 0.07, 0.07), _hull_point(6.4, stem.x + 0.04, stem.y - 0.58), _m_dark)
	_bitts(Vector3(5.85, bow, -0.32))
	_bitts(Vector3(5.85, bow, 0.32))
	# Panneau d'écoutille avant.
	var hatch := deck_height(4.5)
	_cube(Vector3(0.7, 0.1, 0.7), Vector3(4.55, hatch + 0.05, 0), _m_hull)
	_rod(Vector3(4.55, hatch + 0.1, 0), Vector3(4.55, hatch + 0.14, 0), 0.08, _m_steel)


func _build_afterdeck() -> void:
	var deck := deck_height(-5.0)
	# Panneau de la salle des machines, manches à air, échappements.
	_cube(Vector3(1.5, 0.14, 1.5), Vector3(-4.75, deck + 0.07, 0), _m_hull).name = "EngineHatch"
	for z: float in [-0.5, 0.5]:
		_cube(Vector3(0.9, 0.02, 0.1), Vector3(-4.75, deck + 0.15, z), _m_steel)
	for mirror: float in [1.0, -1.0]:
		_rod(Vector3(-3.75, deck, 0.85 * mirror), Vector3(-3.75, deck + 0.55, 0.85 * mirror), 0.07, _m_house)
		_rod(Vector3(-3.75, deck + 0.55, 0.85 * mirror), Vector3(-3.95, deck + 0.62, 0.85 * mirror), 0.09, _m_house).name = "Cowl"
		_rod(Vector3(-6.75, deck + 0.02, 1.15 * mirror), Vector3(-6.75, deck + 0.5, 1.15 * mirror), 0.075, _m_dark).name = "Exhaust"
		_bitts(Vector3(-6.3, deck, 1.25 * mirror))
	# Mitrailleuse de 12,7 sur pivot.
	var gun := Vector3(-5.95, deck, 0)
	_rod(gun, gun + Vector3(0, 0.95, 0), 0.04, _m_steel)
	_cube(Vector3(0.5, 0.11, 0.1), gun + Vector3(-0.05, 1.0, 0), _m_dark).name = "MachineGun"
	_rod(gun + Vector3(-0.3, 1.0, 0), gun + Vector3(-1.05, 1.03, 0), 0.02, _m_dark)
	_cube(Vector3(0.22, 0.16, 0.12), gun + Vector3(0.05, 0.93, 0.12), _m_steel)
	# Fûts arrimés à tribord, caisse à bâbord.
	for i in 2:
		_rod(Vector3(-5.3 + i * 0.62, deck, 1.25), Vector3(-5.3 + i * 0.62, deck + 0.85, 1.25), 0.27,
				_mat(Color(0.45, 0.14, 0.1) if i == 0 else Color(0.17, 0.26, 0.4), 0.7)).name = "Drum"
	_cube(Vector3(0.9, 0.5, 0.6), Vector3(-5.9, deck + 0.25, -1.15), _m_wood).name = "Crate"
	# Hampe de pavillon à la poupe.
	var stern := gunwale(-6.95)
	_rod(Vector3(-6.95, stern.y, 0), Vector3(-7.25, stern.y + 1.2, 0), 0.015, _m_steel)


## Canon de 20 mm, dans le repère de son pivot (bouche vers -Z) : berceau,
## tube, frein de bouche, tambour, masque en deux volets, épaulières.
func _build_gun() -> void:
	_cube(Vector3(0.3, 0.24, 0.75), Vector3(0, 0, -0.05), _m_dark).name = "Cradle"
	var breech := Vector3(0, 0.02, -0.4)
	var muzzle := Vector3(0, 0.02, -2.15)
	_rod(breech, muzzle, 0.03, _m_dark).name = "Barrel"
	_rod(muzzle.lerp(breech, 0.06), muzzle, 0.05, _m_dark)
	_rod(breech, breech.lerp(muzzle, 0.3), 0.055, _m_dark)
	_rod(Vector3(0.16, 0.04, -0.05), Vector3(0.4, 0.04, -0.05), 0.17, _m_steel).name = "Drum"
	for x: float in [-0.36, 0.36]:
		_beam(Vector3(x, -0.36, -0.62), Vector3(x, 0.42, -0.38), 0.03, 0.5, _m_hull).name = "Shield"
	for x: float in [-0.2, 0.2]:
		_rod(Vector3(x, 0.04, 0.3), Vector3(x, 0.19, 0.75), 0.02, _m_steel)


## Rambardes : chandeliers sur le plat-bord, deux filières.
func _build_rails() -> void:
	# Arrière (ouvert à bâbord pour la passerelle), puis avant.
	for run: Array in [[-6.8, -3.6, 1.0], [-6.8, -4.9, -1.0], [1.5, 6.5, 1.0], [1.5, 6.5, -1.0]]:
		var mirror: float = run[2]
		var count := int(round((float(run[1]) - float(run[0])) / 0.8))
		var before := Vector3.ZERO
		for i in count + 1:
			var x := lerpf(run[0], run[1], float(i) / count)
			var rim := gunwale(x)
			var foot := Vector3(x, rim.y, (rim.x - 0.035) * mirror)
			var top := foot + Vector3(0, 0.6, 0)
			_rod(foot, top, 0.014, _m_steel)
			if i > 0:
				_rod(before, top, 0.012, _m_steel)
				_rod(before - Vector3(0, 0.3, 0), top - Vector3(0, 0.3, 0), 0.008, _m_steel)
			before = top
	# Balcon d'étrave.
	var tip := gunwale(6.5)
	_rod(Vector3(6.5, tip.y + 0.6, (tip.x - 0.035)), Vector3(6.5, tip.y + 0.6, -(tip.x - 0.035)), 0.012, _m_steel)


## Passerelle, défenses et amarres, du côté du quai (bâbord).
func _build_mooring() -> void:
	var x := -4.25
	var rim := gunwale(x)
	var top := Vector3(x, rim.y + 0.02, -rim.x + 0.2)
	var foot := Vector3(x, 0.06, -QUAY - 0.9)
	_beam(top, foot, 0.05, 0.7, _m_wood).name = "Gangway"
	for step in 5:
		_beam(top.lerp(foot, (step + 0.6) / 5.5) + Vector3(-0.33, 0.035, 0), top.lerp(foot, (step + 0.6) / 5.5) + Vector3(0.33, 0.035, 0), 0.02, 0.04, _m_dark)
	for side: float in [-0.35, 0.35]:
		var rail_top := top + Vector3(side, 0.85, 0)
		var rail_foot := foot + Vector3(side, 0.85, 0)
		_rod(rail_top, rail_foot, 0.015, _m_rope)
		for share: float in [0.0, 0.5, 1.0]:
			_rod(top.lerp(foot, share) + Vector3(side, 0, 0), rail_top.lerp(rail_foot, share), 0.015, _m_steel)
	# Amarres de pointe et de poupe, bollards du quai.
	var bow := Vector3(5.85, deck_height(5.5) + 0.18, -0.32)
	var stern := Vector3(-6.3, deck_height(-5.0) + 0.18, -1.25)
	for line: Array in [[bow, Vector3(6.9, 0.25, -QUAY - 0.7)], [stern, Vector3(-7.4, 0.25, -QUAY - 0.7)]]:
		var from: Vector3 = line[0]
		var to: Vector3 = line[1]
		var rim_at := gunwale(from.x)
		var over := Vector3(lerpf(from.x, to.x, 0.25), rim_at.y + 0.03, -rim_at.x)
		_rod(from, over, 0.02, _m_rope)
		_rod(over, to, 0.02, _m_rope).name = "MooringLine"
		_rod(Vector3(to.x, 0.0, to.z), Vector3(to.x, 0.36, to.z), 0.11, _m_dark).name = "Bollard"
		_rod(Vector3(to.x, 0.36, to.z), Vector3(to.x, 0.42, to.z), 0.15, _m_dark)


## Défenses pendues le long du bord, à bâbord.
func _build_fenders() -> void:
	for at: float in [-5.8, -1.6, 2.6]:
		var edge := gunwale(at)
		var hang := Vector3(at, edge.y, -edge.x - 0.14)
		_rod(hang + Vector3(0, -0.95, 0), hang + Vector3(0, -0.35, 0), 0.15, _m_rubber).name = "Fender"
		_rod(hang + Vector3(0, -0.35, 0), Vector3(at, edge.y, -edge.x + 0.03), 0.012, _m_rope)


## Numéro de coque à l'avant, des deux bords.
func _build_markings() -> void:
	if hull_number.is_empty():
		return
	var x := 4.3
	var rim := gunwale(x)
	var turn := atan2(gunwale(x + 0.5).x - gunwale(x - 0.5).x, 1.0)
	for mirror: float in [1.0, -1.0]:
		var label := Label3D.new()
		label.name = "HullNumber"
		label.text = hull_number
		label.font_size = 96
		label.pixel_size = 0.0045
		label.outline_size = 0
		label.modulate = Color(0.88, 0.88, 0.85)
		label.shaded = true
		label.position = _hull_point(x, rim.x + 0.012, rim.y - 0.55) * Vector3(1, 1, mirror)
		label.rotation.y = -turn if mirror > 0.0 else PI + turn
		_hull.add_child(label)


## Bitte double.
func _bitts(at: Vector3) -> void:
	for dx: float in [-0.1, 0.1]:
		_rod(at + Vector3(dx, 0, 0), at + Vector3(dx, 0.2, 0), 0.04, _m_dark)
	_rod(at + Vector3(-0.17, 0.14, 0), at + Vector3(0.17, 0.14, 0), 0.02, _m_dark)


# --- État ----------------------------------------------------------------------

func _apply_wreck() -> void:
	for i in _boat_materials.size():
		var material := _boat_materials[i]
		material.albedo_color = _colors[i].darkened(0.75) if wrecked else _colors[i]
		if material.has_meta(&"light"):
			material.emission_enabled = not wrecked
	if wrecked and _rig:
		_rig.rotation.z = 0.0
		_rig.position.y = 0.0


# --- Briques ----------------------------------------------------------------

func _mat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	# Maillages tracés à la main : visibles des deux faces.
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_boat_materials.append(material)
	_colors.append(color)
	return material


## Verre lumineux d'un feu.
func _light(color: Color) -> StandardMaterial3D:
	var material := _mat(color, 0.3)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 2.5
	material.set_meta(&"light", true)
	return material


func _add(mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	_into.add_child(instance)
	return instance


func _cube(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := _add(mesh, material)
	instance.position = at
	return instance


func _sphere(at: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var instance := _add(mesh, material)
	instance.position = at
	return instance


## Cylindre de `from` à `to`.
func _rod(from: Vector3, to: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = from.distance_to(to)
	mesh.radial_segments = 10 if radius < 0.1 else 20
	mesh.rings = 1
	var instance := _add(mesh, material)
	instance.transform = Transform3D(_basis_along(to - from, Vector3.UP), (from + to) * 0.5)
	return instance


## Disque mince (hublot, verre) à `at`, tourné vers `normal`.
func _disc(at: Vector3, radius: float, normal: Vector3, material: Material) -> MeshInstance3D:
	return _rod(at - normal * 0.012, at + normal * 0.012, radius, material)


## Planche de `from` à `to` : `thickness` d'épaisseur, `width` de large.
func _beam(from: Vector3, to: Vector3, thickness: float, width: float, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(from.distance_to(to), thickness, width)
	var instance := _add(mesh, material)
	instance.transform = Transform3D(_basis_along(to - from, Vector3.RIGHT), (from + to) * 0.5)
	return instance


## Base dont l'axe `axis` (UP ou RIGHT) suit `direction`, sans dévers.
static func _basis_along(direction: Vector3, axis: Vector3) -> Basis:
	var along := direction.normalized()
	var side := along.cross(Vector3.UP)
	if side.length() < 0.001:
		side = Vector3.FORWARD if axis == Vector3.UP else Vector3.BACK
		side = side - along * side.dot(along)
	side = side.normalized()
	if axis == Vector3.UP:
		# Y le long de l'axe.
		return Basis(side.cross(along), along, side)
	# X le long de l'axe, Y au plus près de la verticale.
	return Basis(along, side.cross(along), side)


## Surface tendue entre des profils (un par couple, même nombre de points),
## lissée ; `mirror` -1 : l'autre bord.
func _skin(rows: Array[PackedVector3Array], material: Material, mirror: float) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width := rows[0].size()
	for row in rows:
		for point in row:
			tool.add_vertex(point * Vector3(1, 1, mirror))
	for r in rows.size() - 1:
		for p in width - 1:
			var a := r * width + p
			var b := a + 1
			var c := a + width
			var d := c + 1
			for index: int in [a, c, b, b, c, d] if mirror > 0.0 else [a, b, c, b, d, c]:
				tool.add_index(index)
	tool.generate_normals()
	return _add(tool.commit(), material)


## Prisme : le polygone `profile` extrudé de `from` à `to`. Par défaut le
## profil est dans le plan XY (extrusion le long de Z) ; `across` : profil
## dans le plan ZY (x = Z), extrusion le long de X.
## `open_edges` : côtés du profil laissés ouverts (coque creuse).
func _prism(profile: PackedVector2Array, from: float, to: float, material: Material, across: bool = false, open_edges: Array[int] = []) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var place := func(point: Vector2, depth: float) -> Vector3:
		return Vector3(depth, point.y, point.x) if across else Vector3(point.x, point.y, depth)
	var triangles := Geometry2D.triangulate_polygon(profile)
	for depth: float in [from, to]:
		for index in triangles:
			tool.add_vertex(place.call(profile[index], depth))
	for i in profile.size():
		if open_edges.has(i):
			continue
		var a := profile[i]
		var b := profile[(i + 1) % profile.size()]
		for corner: Array in [[a, from], [b, from], [b, to], [a, from], [b, to], [a, to]]:
			tool.add_vertex(place.call(corner[0], corner[1]))
	tool.generate_normals()
	return _add(tool.commit(), material)

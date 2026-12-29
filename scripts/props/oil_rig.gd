@tool
class_name OilRig
extends Node3D
## Grande plateforme pétrolière en mer, toute d'acier : quatre jambes en
## treillis plantées dans l'eau, un ponton d'accostage au ras des flots et
## quatre niveaux superposés reliés par des escaliers extérieurs à volées
## alternées, cages comprises.
##
## - Ponton (`PONTOON_Y`) : on y accoste avec l'aéroglisseur, rampe posée
##   sur la zone hachurée ; un escalier monte au pont inférieur.
## - Pont inférieur (`CELLAR_Y`) : têtes de puits sous le derrick, réservoirs,
##   pompes, groupe électrogène, rack de tuyauterie.
## - Pont principal (`MAIN_Y`) : sous le pont supérieur, une halle de
##   procédé (séparateurs, compresseur) ; à l'est, le derrick sur son
##   plancher de forage, les conteneurs, la grue du ponton ; la torchère au
##   bout de sa flèche, les canots de sauvetage suspendus au nord.
## - Pont supérieur (`UPPER_Y`, moitié ouest) : salle de contrôle et local
##   radio (des `Building`), cheminées des turbines, mât d'antennes, grue.
## - Hélipont (`HELI_Y`), en porte-à-faux à l'ouest.
##
## Coupe : quand un opérateur est sur un pont couvert, les ponts au-dessus
## (pont principal, pont supérieur) s'effacent en fondu, avec leurs gardes
## et ce qu'ils portent ; les touches d'étage choisissent aussi le pont
## affiché (`Roof.view_level` 0 : pont inférieur, 1 : principal,
## 2 : supérieur). Les parties effacées laissent passer les clics
## (`is_revealed_body`) mais restent solides (vue, balles, marche).
##
## Objectifs : `landing_objective` quand un opérateur pose le pied sur le
## ponton, `control_objective` quand un opérateur est dans la salle de
## contrôle et qu'aucun ennemi n'y tient debout.
##
## Annexe (`annex`) : seconde plateforme à l'est, reliée au pont principal
## par une passerelle en treillis (`BRIDGE`). Pont inférieur et pont
## principal, quartiers d'habitation et cantine, et côté est, à l'écart des
## projecteurs, un appontement (`ANNEX_LANDING`) où accoste une vedette ; un
## escalier en monte au pont inférieur de l'annexe, deux autres au pont
## principal. Mêmes niveaux, même coupe.
##
## Repère : centre de la plateforme, au niveau de la mer ; le ponton au sud
## (+Z), la torchère au nord-est, l'hélipont à l'ouest (-X), l'annexe à
## l'est.
##
## Habitation (`habitation`, avec l'annexe) : sur le pont principal de
## l'annexe, un bloc d'habitation à trois niveaux (`QuartersBlock` : douches,
## cantine, cuisine ; chambres et dortoir ; salle de commandement, salle de
## repos, transmissions) à la place des quartiers et de la cantine de plain-
## pied ; au pont inférieur, une machinerie fermée (turbogénérateurs,
## dessalement, tableaux électriques) ; au nord, un hélipont pour le
## convertible (`ANNEX_HELI`), relié au pont principal de l'annexe par un
## escalier, et son hangar au nord (`ANNEX_HANGAR`), baie ouverte sur la
## zone de pose.

const GROUP := &"oil_rigs"
const LAYER_FLOOR := 0b11
const LAYER_SOLID := 0b10
const LEVEL_META := &"oil_rig_level"
const RIG_META := &"oil_rig"

## Dessus de chaque niveau (m) : ponton, pont inférieur, principal,
## supérieur, hélipont.
const PONTOON_Y := 0.25
const CELLAR_Y := 10.0
const MAIN_Y := 18.0
const UPPER_Y := 26.0
const HELI_Y := 31.0
const LEVEL_Y: Array[float] = [PONTOON_Y, CELLAR_Y, MAIN_Y, UPPER_Y, HELI_Y]
const LEVEL_NAMES: Array[String] = ["ponton", "pont inférieur", "pont principal", "pont supérieur", "hélipont"]
## Niveaux qui en couvrent un autre, donc effacés en coupe.
const CUT_LEVELS: Array[int] = [2, 3]
## Emprises (x, z) : ponts inférieur et principal, pont supérieur,
## hélipont, ponton ; zone de la plateforme (escaliers et flèches compris).
const DECK := Rect2(-32, -24, 64, 48)
const UPPER := Rect2(-32, -24, 36, 48)
const HELI := Rect2(-54, -11, 22, 22)
const PONTOON := Rect2(0, 24, 48, 20)
const ZONE := Rect2(-58, -28, 122, 74)
## Échelles des nageurs, de l'eau au bord du pont inférieur : (x, z) du
## pied du bord, direction vers l'intérieur du pont.
const LADDERS: Array = [[Vector2(-32, -14), Vector2(1, 0)], [Vector2(8, -24), Vector2(0, 1)]]
## Zone hachurée du ponton où poser la rampe de l'aéroglisseur.
const BERTH := Rect2(28, 31, 14, 13)
const LEGS: Array[Vector2] = [Vector2(-22, -16), Vector2(22, -16), Vector2(-22, 16), Vector2(22, 16)]
const LEG_RADIUS := 2.0
const SLAB := 0.4
const GIRDER := 1.1
const RAIL_HEIGHT := 1.1
## Escaliers : largeur d'une volée, profondeur des paliers (m), pente (°).
const LANE := 1.7
const LANDING := 1.8
const STAIR_SLOPE := 32.0
## Escaliers : [bas, haut, départ au bord du pont (x, z), sens de la montée
## de la première volée, côté où il déborde, niveau]. Première volée dans
## le couloir extérieur, palier, seconde volée qui revient contre le pont.
const STAIRS: Array = [
	[PONTOON_Y, CELLAR_Y, Vector2(2, 24), Vector2(1, 0), Vector2(0, 1), 0],
	[CELLAR_Y, MAIN_Y, Vector2(32, -4), Vector2(0, -1), Vector2(1, 0), 1],
	[CELLAR_Y, MAIN_Y, Vector2(-32, 4), Vector2(0, 1), Vector2(-1, 0), 1],
	[MAIN_Y, UPPER_Y, Vector2(4, -20), Vector2(0, 1), Vector2(1, 0), 2],
	[UPPER_Y, HELI_Y, Vector2(-32, -9), Vector2(0, 1), Vector2(1, 0), 3],
]
## Délai (s) entre le premier garde en alerte et la sirène ; durée de la
## sirène (s) ; intervalle entre deux hululements (s).
const ALARM_DELAY := 4.0
const SIREN_TIME := 24.0
const SIREN_PERIOD := 2.2
## Haut-parleurs de la sirène (repère de la plateforme).
const SPEAKERS: Array[Vector3] = [Vector3(-14, 31.5, -16), Vector3(26, 22, -12), Vector3(0, 14, 0), Vector3(24, 4, 34)]
## Sites à saboter : centre (repère de la plateforme), demi-encombrement
## (x, z) et nom dans les messages.
const SABOTAGE_SITES: Array = [
	[Vector3(18.0, 10.0, -9.0), Vector2(4.5, 4.5), "les têtes de puits"],
	[Vector3(-18.0, 18.0, -10.0), Vector2(3.0, 8.5), "les séparateurs"],
]
## Évacuation après le sabotage (s) ; souffle des explosions finales.
const EVACUATION_TIME := 180.0
const FINAL_BLASTS: Array[Vector3] = [Vector3(18, 11, -9), Vector3(-18, 19, -10), Vector3(0, 27, 0), Vector3(20, 19, 10), Vector3(-10, 11, 10), Vector3(24, 1, 34)]
## Pupitre d'arrêt d'urgence : place de l'opérateur (repère de la
## plateforme) ; temps à y passer (s) ; tolérance (m).
const VALVE := Vector3(-19.8, 26.0, -12.6)
const VALVE_TIME := 2.5
const VALVE_REACH := 0.9
## Quartiers d'équipage (pont principal) et atelier (pont inférieur) :
## emprise (x, z) dans le repère de la plateforme.
const QUARTERS := Rect2(-12.2, -7.6, 10.8, 6.8)
const WORKSHOP := Rect2(-20.0, -9.0, 11.0, 5.5)
## Grues : amplitude du pivotement (rad) et période (s) ; balancement de
## la charge (rad) et période (s).
const CRANE_SLEW := 0.45
const CRANE_PERIOD := 70.0
const LOAD_SWING := 0.06
const LOAD_PERIOD := 5.5
## Monte-charge du ponton au pont inférieur : emprise (x, z) du puits,
## trajet (s), attente à chaque bout (s).
const LIFT := Rect2(28.0, 24.4, 3.0, 2.6)
const LIFT_TRAVEL := 9.0
const LIFT_WAIT := 14.0
## Plate-forme d'accrochage du derrick (pieds du tireur posté).
const MONKEY_BOARD := Vector3(14.0, 41.0, -9.0)
## Annexe : ponts, jambes, appontement, zone, passerelle (au niveau du pont
## principal), escaliers, échelle de nage, quartiers d'habitation, cantine.
const ANNEX := Rect2(66, -18, 36, 36)
const ANNEX_LEGS: Array[Vector2] = [Vector2(72, -12), Vector2(96, -12), Vector2(72, 12), Vector2(96, 12)]
const ANNEX_LANDING := Rect2(101, -8, 9, 18)
const ANNEX_ZONE := Rect2(30, -24, 84, 48)
const BRIDGE := Rect2(32, -2, 34, 4)
## Passerelle vers une plateforme voisine à l'est (`east_link`), au pont
## principal de l'annexe.
const EAST_LINK := Rect2(102, 11.5, 10, 3)
const ANNEX_STAIRS: Array = [
	[PONTOON_Y, CELLAR_Y, Vector2(102, -2), Vector2(0, 1), Vector2(1, 0), 0],
	[CELLAR_Y, MAIN_Y, Vector2(92, -18), Vector2(-1, 0), Vector2(0, -1), 1],
	[CELLAR_Y, MAIN_Y, Vector2(76, 18), Vector2(1, 0), Vector2(0, 1), 1],
]
const ANNEX_LADDER: Array = [Vector2(78, -18), Vector2(0, 1)]
const ACCOMMODATION := Rect2(72, -14, 18, 8)
const GALLEY := Rect2(84, 5, 12, 7)
## Habitation : bloc à étages (centre), machinerie, hélipont du
## convertible et escalier qui y mène.
const QUARTERS_BLOCK := Vector3(81.0, MAIN_Y, -2.0)
## Coupure de courant : durée (s) depuis le tableau de la machinerie, après
## une explosion sur les turbogénérateurs (le groupe de secours redémarre
## ensuite) ; rayon (m) du poste du tableau.
const POWER_CUT_TIME := 75.0
const GENERATOR_CUT_TIME := 180.0
const SWITCHBOARD_REACH := 0.7
## Salle de commandement prise : durée (s) du repérage des gardes.
const COMMAND_REVEAL_TIME := 60.0
## Groupe des installations qu'un brouilleur peut couper (`jam_radio`).
const JAM_GROUP := &"radio_jammable"
## Bouche de la torchère (repère local) ; portée de sa lumière au sol (m) ;
## chaleur : rayon (m) et dégâts par seconde aux appareils.
const FLARE_MOUTH := Vector3(58.0, MAIN_Y + 22.5, -32.0)
const FLARE_LIGHT_REACH := 34.0
const FLARE_HEAT_RADIUS := 14.0
const FLARE_HEAT_DAMAGE := 30.0
## Durée (s) pendant laquelle un brouilleur posé aux transmissions coupe la
## radio de la plateforme.
const RADIO_JAM_TIME := 240.0
const MACHINERY := Rect2(73, 3, 20, 12)
## Salle des pompes et local de plongée (pont inférieur de l'annexe, bord
## ouest) ; puits de l'échelle vers la mer, devant sa porte ouest.
const PUMP_ROOM := Rect2(67, -9, 12.4, 7)
const PUMP_SHAFT := Vector2(66, -5.5)
## Grue de l'annexe (pied du fût) ; places du conteneur : à l'écart, à
## l'est du bloc, ou en travers du débouché de la passerelle.
const ANNEX_CRANE := Vector3(86.0, MAIN_Y, -15.5)
const CRANE_SPOT_OPEN := Vector3(97.5, MAIN_Y, -5.0)
const CRANE_SPOT_BLOCK := Vector3(67.5, MAIN_Y, 0.0)
const ANNEX_HELI := Rect2(68, -45.7, 26, 26)
const ANNEX_HELI_STAIR: Array = [MAIN_Y, UPPER_Y, Vector2(72, -18), Vector2(1, 0), Vector2(0, -1), 2]
## Hangar du convertible, au nord de l'hélipont de l'annexe, au même
## niveau : emprise, hauteur sous plafond, largeur de la baie (face sud).
const ANNEX_HANGAR := Rect2(68, -71.7, 26, 26)
const HANGAR_HEIGHT := 10.5
const HANGAR_BAY := 23.0
## Arrivée de l'escalier sur l'hélipont (bord sud, sans filet).
const ANNEX_HELI_ARRIVAL := Rect2(70.2, -20.2, 1.8, 1.0)
## Noms des niveaux de vue (`Roof.view_level`, bandeau d'étage) : le pont
## affiché en coupe, ceux du dessus effacés.
const VIEW_NAMES: Array[String] = ["pont inférieur", "pont principal", "pont supérieur"]
const FADE_TIME := 0.3
const CHECK_INTERVAL := 0.1
## Contenu masqué sur un pont effacé ; les opérateurs restent affichés.
const CONTENT_GROUPS: Array[StringName] = [&"climbables", &"hiding_spots", &"all_enemies", &"cut_content"]

## Objectifs remplis en accostant (un opérateur sur le ponton) et en
## prenant la salle de contrôle ; vides : aucun.
@export var landing_objective: StringName = &""
@export var control_objective: StringName = &""
## Rempli quand la salle de commandement du bloc est prise (vide : aucun).
@export var command_objective: StringName = &""
## Lampes allumées (éclairage de nuit) : plafonniers du pont inférieur,
## projecteurs des ponts, lampadaires du ponton.
@export var lamps: bool = false
## Ambiance (`RigAmbience`) : écume au pied des jambes, mouettes, sons des
## machines et du vent.
@export var ambience: bool = false
## Alarme générale : quand un garde de la plateforme passe en alerte, la
## sirène retentit au bout de `ALARM_DELAY` s (si la salle de contrôle n'est
## pas prise d'ici là) ; toute la garnison accourt vers lui et ces renforts
## se mettent en route (`Reinforcements.trigger`).
@export var alarm: bool = false
@export var reinforcements: Array[Reinforcements] = []
## Sabotage (variante « détruire la plateforme ») : une charge qui explose
## près de chaque site (`SABOTAGE_SITES` : têtes de puits, séparateurs)
## l'embrase ; tous en feu, l'objectif `sabotage_objective` est rempli et
## un compte à rebours de `EVACUATION_TIME` s s'affiche ; à zéro, la
## plateforme saute : qui s'y trouve encore (hors appareil en vol) meurt.
## Vide : pas de sabotage.
@export var sabotage_objective: StringName = &""
## Vanne d'arrêt d'urgence de la salle de contrôle : un opérateur qui se
## tient `VALVE_TIME` s au pupitre (`VALVE`, repère jaune au sol) coupe le
## gaz ; la torchère s'éteint et cet objectif est rempli (vide : aucun).
@export var valve_objective: StringName = &""
## Renforts appelés par la radio du local radio à l'alarme générale, si
## aucun opérateur ne le tient ; un opérateur qui prend le local (sans
## ennemi debout dedans) avant leur arrivée coupe l'appel.
@export var radio_call: Reinforcements
## Annexe à l'est, reliée par une passerelle, avec son appontement.
@export var annex: bool = false
## Ouverture dans le garde-corps est de l'annexe pour une passerelle
## (`EAST_LINK`, bâtie par la plateforme voisine : `ProductionPlatform`).
@export var east_link: bool = false
## Points (monde) du bord du pont principal où arrivent des passerelles
## d'autres ouvrages (`ProductionPlatform.bridge_to`) : ouvertures dans le
## garde-corps.
@export var link_edges: PackedVector3Array = PackedVector3Array()
## Avec l'annexe : bloc d'habitation à étages, machinerie, hélipont du
## convertible.
@export var habitation: bool = false
## Avec l'habitation : clé de l'armurerie (`Door.key_id`), porte verrouillée ;
## vide : armurerie ouverte.
@export var armory_key: StringName = &""

## Niveau affiché en coupe (au-dessus, les ponts couvrants s'effacent), ou -1.
var cut_level: int = -1
var control_room: Building
var radio_room: Building
var quarters: Building
var accommodation: Building
var galley: Building
var quarters_block: QuartersBlock
var machinery: Building
## Haut des murs et toit du hangar de l'annexe : effacés quand un opérateur
## est dedans.
var hangar_shell: Node3D
## Remorquage du convertible entre l'hélipont et le hangar de l'annexe.
var hangar_tow: HangarTow
## Grue de l'annexe et son conteneur.
var crane: RigCrane
## Salle des pompes et local de plongée (habitation).
var pump_room: Building
var dive_locker: DiveLocker
## Courant coupé encore pendant ce temps (s) ; 0 : courant.
var power_left: float = 0.0
var _lamp_lights: Array[Light3D] = []
var _switchboard_latched: bool = false
## Salle de commandement du bloc d'habitation prise (renforts coupés).
var command_taken: bool = false
## Caméras de surveillance coupées depuis le poste de garde (salle de
## commandement ou transmissions du bloc).
var cameras_cut: bool = false
## Temps (s) restant au brouilleur posé aux transmissions : aucun appel de
## renforts ne passe.
var radio_jam_left: float = 0.0
var _jam_box: Node3D

var _materials: Dictionary = {}
## Lots de géométrie : {node, level, tools: {matière: SurfaceTool}, shadow}.
var _sinks: Array[Dictionary] = []
## Par niveau : maillages et bâtiments qui s'effacent.
var _level_meshes: Array = [[], [], [], [], []]
var _level_nodes: Array = [[], [], [], [], []]
var _fades: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
## Par niveau : ouvertures du garde-corps (arrivées d'escalier).
var _gaps: Dictionary = {}
var _decor: Array[int] = []
var _check_left: float = 0.0
var _settled: bool = true
var _hidden_content: Array[Node3D] = []
## Alarme : vrai une fois la sirène lancée ; compte à rebours avant elle
## (négatif : pas commencé) ; sirène restante (s) ; prochain hululement (s).
var alarm_raised: bool = false
## Salle de contrôle prise (un opérateur dedans, sans ennemi debout).
var _control_taken: bool = false
## Sites sabotés (rang dans `SABOTAGE_SITES`) ; évacuation restante (s,
## négatif : pas commencée) ; vrai une fois la plateforme sautée.
var sabotaged: Array[int] = []
var evacuation_left: float = -1.0
## Torchère allumée (gaz ouvert) ; temps déjà passé au pupitre (s).
var flare_lit: bool = true
## Grues : [{"slew", "swing", "phase"}] ; temps écoulé (s) pour leurs
## mouvements et le monte-charge.
var _cranes: Array[Dictionary] = []
var _motion_time: float = 0.0
var _lift_cage: Node3D
var _valve_hold: float = 0.0
var is_blown: bool = false
var _evac_layer: CanvasLayer
var _evac_label: Label
## Local radio pris (de même).
var _radio_taken: bool = false
var _alarm_left: float = -1.0
var _siren_left: float = 0.0
var _siren_next: float = 0.0


## Plateforme dont la zone contient `point`, ou null.
static func at(tree: SceneTree, point: Vector3) -> OilRig:
	for node in tree.get_nodes_in_group(GROUP):
		var rig := node as OilRig
		if rig and rig.level_of(point) >= 0:
			return rig
	return null


## Vrai si `collider` est une partie d'un pont effacé (les clics passent).
static func is_revealed_body(collider: Object) -> bool:
	var body := collider as Node
	if body == null or not body.has_meta(LEVEL_META):
		return false
	var rig := body.get_meta(RIG_META) as OilRig
	return rig != null and rig.is_hidden_level(int(body.get_meta(LEVEL_META)))


## Nombre de niveaux de vue (touches d'étage) : pont inférieur, principal,
## supérieur.
static func view_count() -> int:
	return VIEW_NAMES.size()


## Niveau (0 ponton … 4 hélipont) où se trouve `point`, ou -1 hors de la
## plateforme.
func level_of(point: Vector3) -> int:
	var local := to_local(point)
	if not _in_zone(local):
		return -1
	if local.y >= HELI_Y - 0.6 and HELI.grow(1.0).has_point(Vector2(local.x, local.z)):
		return 4
	# Au-dessus du pont principal mais hors du pont supérieur (derrick,
	# plate-forme d'accrochage) : il s'efface avec le pont principal.
	if local.y >= UPPER_Y - 0.6 and UPPER.grow(1.0).has_point(Vector2(local.x, local.z)):
		return 3
	if local.y >= MAIN_Y - 0.6:
		return 2
	if local.y >= CELLAR_Y - 0.6:
		return 1
	return 0


## Vrai si `local` (repère de la plateforme) est dans sa zone, annexe
## comprise.
func _in_zone(local: Vector3) -> bool:
	var flat := Vector2(local.x, local.z)
	if ZONE.has_point(flat) or annex and ANNEX_ZONE.has_point(flat):
		return true
	return annex and habitation and ANNEX_HELI.merge(ANNEX_HANGAR).grow(1.0).has_point(flat)


## Jambes de la plateforme, annexe comprise.
func all_legs() -> Array[Vector2]:
	var legs := LEGS.duplicate()
	if annex:
		legs.append_array(ANNEX_LEGS)
	return legs


## Vrai si le niveau `level` est effacé par la coupe en cours.
func is_hidden_level(level: int) -> bool:
	return cut_level >= 0 and level > cut_level and CUT_LEVELS.has(level)


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group(GROUP)
		add_to_group(QuickSave.GROUP)
		add_to_group(Explosion.VEHICLES_GROUP)


func _ready() -> void:
	_make_materials()
	if not Engine.is_editor_hint():
		add_to_group(JAM_GROUP)
		add_to_group(StreetLamp.AREA_GROUP)
	for level in 5:
		var node := Node3D.new()
		node.name = "Decor%d" % level
		add_child(node)
		_decor.append(_new_sink(node, level))
	for spec: Array in STAIRS:
		_build_stair(spec)
	if annex:
		for spec: Array in ANNEX_STAIRS:
			_build_stair(spec)
		if habitation:
			_build_stair(ANNEX_HELI_STAIR)
		# Bouts de la passerelle : ouvertures dans les garde-corps.
		for x: float in [BRIDGE.position.x, BRIDGE.end.x]:
			_add_gap(2, Rect2(x - 1.0, BRIDGE.position.y - 0.1, 2.0, BRIDGE.size.y + 0.2))
		if east_link:
			_add_gap(2, Rect2(EAST_LINK.position.x - 1.0, EAST_LINK.position.y - 0.1, 2.0, EAST_LINK.size.y + 0.2))
	if is_inside_tree():
		for point in link_edges:
			var local := to_local(point)
			# Bord est ou ouest du pont : ouverture en travers, sinon en long.
			var across := absf(absf(local.x) - DECK.end.x) < 1.0 or absf(local.x - DECK.position.x) < 1.0
			_add_gap(2, Rect2(local.x - 1.0, local.z - 1.7, 2.0, 3.4) if across else Rect2(local.x - 1.7, local.z - 1.0, 3.4, 2.0))
	_build_ladders()
	if annex and habitation:
		_build_pump_shaft()
	_build_legs(LEGS, "")
	_build_pontoon()
	_build_deck(1, DECK, CELLAR_Y, "CellarDeck")
	# Son bord s'atteint au grappin depuis le ponton (9,75 m plus bas).
	(get_node(^"CellarDeck") as Node).set_meta(GrapnelRope.HEIGHT_META, CELLAR_Y - PONTOON_Y + 0.5)
	_build_deck(2, DECK, MAIN_Y, "MainDeck")
	_build_deck(3, UPPER, UPPER_Y, "UpperDeck")
	_build_helideck()
	_build_columns()
	_build_cellar()
	_build_main()
	_build_derrick()
	_build_flare()
	_build_cranes()
	_build_lift()
	_build_lifeboats()
	_build_upper()
	_build_pipework()
	_build_quarters()
	_build_workshop()
	if annex:
		_build_annex()
	if lamps:
		_build_lamps()
	if ambience:
		var extra := RigAmbience.new()
		extra.name = "Ambience"
		add_child(extra)
	_finalize()


# --- Matières --------------------------------------------------------------------

func _make_materials() -> void:
	_materials["steel"] = _plain(Color(0.46, 0.47, 0.47), 0.55, 0.5)
	_materials["dark"] = _plain(Color(0.2, 0.21, 0.22), 0.7, 0.4)
	_materials["yellow"] = _plain(Color(0.88, 0.66, 0.08), 0.6, 0.2)
	_materials["red"] = _plain(Color(0.66, 0.14, 0.08), 0.6, 0.2)
	_materials["derrick"] = _plain(Color(0.78, 0.3, 0.1), 0.6, 0.3)
	_materials["orange"] = _plain(Color(0.96, 0.46, 0.06), 0.5, 0.0)
	_materials["white"] = _plain(Color(0.84, 0.85, 0.83), 0.7, 0.0)
	_materials["green"] = _plain(Color(0.24, 0.4, 0.3), 0.7, 0.2)
	_materials["blue"] = _plain(Color(0.18, 0.32, 0.55), 0.7, 0.2)
	_materials["rust"] = _plain(Color(0.42, 0.25, 0.15), 0.9, 0.3)
	_materials["black"] = _plain(Color(0.06, 0.06, 0.06), 0.8, 0.0)
	_materials["pipe"] = _plain(Color(0.6, 0.55, 0.42), 0.5, 0.4)
	_materials["leg"] = _plain(Color(0.5, 0.5, 0.46), 0.7, 0.4)
	_materials["heli"] = _plain(Color(0.2, 0.27, 0.22), 0.9, 0.0)
	var screen := _plain(Color(0.1, 0.3, 0.35), 0.3, 0.0)
	screen.emission_enabled = true
	screen.emission = Color(0.2, 0.75, 0.8)
	screen.emission_energy_multiplier = 0.8
	_materials["screen"] = screen
	var lamp := _plain(Color(1.0, 0.95, 0.8), 0.3, 0.0)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.9, 0.7)
	lamp.emission_energy_multiplier = 1.5
	_materials["lamp"] = lamp
	var beacon := _plain(Color(0.2, 0.9, 0.4), 0.3, 0.0)
	beacon.emission_enabled = true
	beacon.emission = Color(0.2, 1.0, 0.4)
	beacon.emission_energy_multiplier = 2.0
	_materials["beacon"] = beacon
	var flame := StandardMaterial3D.new()
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.albedo_color = Color(1.0, 0.42, 0.05, 0.75)
	flame.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials["flame"] = flame
	# Caillebotis : barreaux croisés, plaqués sur le monde.
	var grating := _plain(Color(0.5, 0.51, 0.5), 0.8, 0.5)
	grating.albedo_texture = _grating_texture()
	grating.uv1_triplanar = true
	grating.uv1_world_triplanar = true
	grating.uv1_scale = Vector3(0.7, 0.7, 0.7)
	_materials["grating"] = grating


func _plain(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _grating_texture() -> ImageTexture:
	var image := Image.create(32, 32, false, Image.FORMAT_RGB8)
	image.fill(Color(0.32, 0.33, 0.33))
	for i in 32:
		for j in 32:
			if i % 4 == 0 or j % 8 == 0:
				image.set_pixel(i, j, Color(0.7, 0.71, 0.7))
	return ImageTexture.create_from_image(image)


# --- Géométrie --------------------------------------------------------------------

func _new_sink(node: Node3D, level: int, shadow: bool = true) -> int:
	_sinks.append({"node": node, "level": level, "tools": {}, "shadow": shadow})
	return _sinks.size() - 1


func _tool(sink: int, material: String) -> SurfaceTool:
	var tools: Dictionary = _sinks[sink]["tools"]
	if not tools.has(material):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[material] = st
	return tools[material]


## Quadrilatère tourné vers `normal` (sens horaire, faces avant de Godot).
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	if (b - a).cross(c - a).dot(normal) > 0.0:
		var swap := b
		b = d
		d = swap
	for vertex: Vector3 in [a, b, c, a, c, d]:
		st.set_normal(normal)
		st.add_vertex(vertex)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	if (b - a).cross(c - a).dot(normal) > 0.0:
		var swap := b
		b = c
		c = swap
	for vertex: Vector3 in [a, b, c]:
		st.set_normal(normal)
		st.add_vertex(vertex)


## Boîte de taille `size` centrée en `center`, orientée par `basis`.
func _box(sink: int, material: String, center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	var st := _tool(sink, material)
	var h := size * 0.5
	var x := basis.x * h.x
	var y := basis.y * h.y
	var z := basis.z * h.z
	for face: Array in [[x, y, z], [-x, y, z], [y, z, x], [-y, z, x], [z, x, y], [-z, x, y]]:
		var n: Vector3 = face[0]
		var u: Vector3 = face[1]
		var v: Vector3 = face[2]
		var c := center + n
		_quad(st, c - u - v, c + u - v, c + u + v, c - u + v, n.normalized())


## Repère dont l'axe y suit `axis`.
func _axis_basis(axis: Vector3) -> Basis:
	var y := axis.normalized()
	var reference := Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK
	var x := y.cross(reference).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


## Poutre de section carrée `width` de `a` à `b`.
func _beam(sink: int, material: String, a: Vector3, b: Vector3, width: float) -> void:
	if a.distance_to(b) < 0.01:
		return
	_box(sink, material, (a + b) * 0.5, Vector3(width, a.distance_to(b), width), _axis_basis(b - a))


## Cylindre de rayon `radius` de `a` à `b`.
func _cyl(sink: int, material: String, a: Vector3, b: Vector3, radius: float, sides: int = 12, caps: bool = true) -> void:
	if a.distance_to(b) < 0.01:
		return
	var st := _tool(sink, material)
	var basis := _axis_basis(b - a)
	for i in sides:
		var t0 := TAU * i / sides
		var t1 := TAU * (i + 1) / sides
		var d0 := basis.x * cos(t0) + basis.z * sin(t0)
		var d1 := basis.x * cos(t1) + basis.z * sin(t1)
		_quad(st, a + d0 * radius, a + d1 * radius, b + d1 * radius, b + d0 * radius, (d0 + d1).normalized())
		if caps:
			_tri(st, a, a + d0 * radius, a + d1 * radius, -basis.y)
			_tri(st, b, b + d1 * radius, b + d0 * radius, basis.y)


## Cône de base `radius` en `base`, pointe en `tip`.
func _cone(sink: int, material: String, base: Vector3, tip: Vector3, radius: float, sides: int = 10) -> void:
	var st := _tool(sink, material)
	var basis := _axis_basis(tip - base)
	for i in sides:
		var t0 := TAU * i / sides
		var t1 := TAU * (i + 1) / sides
		var d0 := basis.x * cos(t0) + basis.z * sin(t0)
		var d1 := basis.x * cos(t1) + basis.z * sin(t1)
		_tri(st, base + d0 * radius, base + d1 * radius, tip, (d0 + d1).normalized())


func _body(body_name: String, level: int, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	body.set_meta(LEVEL_META, level)
	body.set_meta(RIG_META, self)
	add_child(body)
	return body


func _shape(body: StaticBody3D, center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = Transform3D(basis, center)
	body.add_child(shape)


func _cyl_shape(body: StaticBody3D, center: Vector3, radius: float, height: float) -> void:
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = height
	shape.shape = cylinder
	shape.position = center
	body.add_child(shape)


## Équipement solide : son corps porte son maillage (l'occlusion l'estompe
## quand il cache un opérateur).
func _item(item_name: String, level: int) -> int:
	return _new_sink(_body(item_name, level, LAYER_SOLID), level)


func _item_body(sink: int) -> StaticBody3D:
	return _sinks[sink]["node"] as StaticBody3D


## Boîte solide et dessinée d'un équipement.
func _solid_box(sink: int, material: String, center: Vector3, size: Vector3) -> void:
	_box(sink, material, center, size)
	_shape(_item_body(sink), center, size)


func _finalize() -> void:
	for sink in _sinks:
		var tools: Dictionary = sink["tools"]
		if tools.is_empty():
			continue
		var mesh := ArrayMesh.new()
		for key: String in tools:
			(tools[key] as SurfaceTool).commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, _materials[key])
		var instance := MeshInstance3D.new()
		instance.name = "Mesh"
		instance.mesh = mesh
		if not sink["shadow"]:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(sink["node"] as Node3D).add_child(instance)
		(_level_meshes[int(sink["level"])] as Array).append(instance)
	_sinks.clear()


# --- Garde-corps -----------------------------------------------------------------

## Tronçon de garde-corps de `a` à `b` (au sol) : poteaux, lisses, plinthe.
func _rail(sink: int, a: Vector3, b: Vector3) -> void:
	var up := Vector3.UP
	_beam(sink, "yellow", a, a + up * RAIL_HEIGHT, 0.06)
	_beam(sink, "yellow", b, b + up * RAIL_HEIGHT, 0.06)
	_beam(sink, "yellow", a + up * RAIL_HEIGHT, b + up * RAIL_HEIGHT, 0.06)
	_beam(sink, "yellow", a + up * RAIL_HEIGHT * 0.5, b + up * RAIL_HEIGHT * 0.5, 0.04)
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if flat.length() > 0.05:
		_box(sink, "yellow", (a + b) * 0.5 + up * 0.08, Vector3(0.03, 0.16, flat.length()), Basis.looking_at(flat.normalized(), Vector3.UP))


func _in_gap(level: int, point: Vector2) -> bool:
	for gap: Rect2 in _gaps.get(level, []):
		if gap.has_point(point):
			return true
	return false


## Garde-corps sur le pourtour de `rect` à la hauteur `y`, sauf aux
## arrivées d'escalier.
func _edge_rails(sink: int, rect: Rect2, y: float, level: int) -> void:
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in 4:
		var p0 := corners[i]
		var p1 := corners[(i + 1) % 4]
		var count := ceili(p0.distance_to(p1) / 2.0)
		for k in count:
			var a := p0.lerp(p1, float(k) / count)
			var b := p0.lerp(p1, float(k + 1) / count)
			if _in_gap(level, (a + b) * 0.5):
				continue
			_rail(sink, Vector3(a.x, y, a.y), Vector3(b.x, y, b.y))


# --- Escaliers ------------------------------------------------------------------

func _sp(start: Vector2, along: Vector2, out: Vector2, a: float, o: float, y: float) -> Vector3:
	return Vector3(start.x + along.x * a + out.x * o, y, start.y + along.y * a + out.y * o)


## Rectangle (x, z) du repère d'escalier [a0, a1] × [o0, o1].
func _stair_rect(start: Vector2, along: Vector2, out: Vector2, a0: float, a1: float, o0: float, o1: float) -> Rect2:
	var p := _sp(start, along, out, a0, o0, 0.0)
	var q := _sp(start, along, out, a1, o1, 0.0)
	return Rect2(minf(p.x, q.x), minf(p.z, q.z), absf(q.x - p.x), absf(q.z - p.z))


## Palier : dalle solide et caillebotis.
func _landing(body: StaticBody3D, sink: int, start: Vector2, along: Vector2, out: Vector2, a0: float, a1: float, o0: float, o1: float, y: float) -> void:
	var rect := _stair_rect(start, along, out, a0, a1, o0, o1)
	var center := Vector3(rect.get_center().x, y - 0.15, rect.get_center().y)
	var size := Vector3(rect.size.x, 0.3, rect.size.y)
	_shape(body, center, size)
	_box(sink, "grating", center, size)


## Volée de `a0` (hauteur `y0`) à `a1` (`y1`) dans le couloir [o0, o1] :
## rampe solide, marches, limons et mains courantes.
func _flight(body: StaticBody3D, sink: int, start: Vector2, along: Vector2, out: Vector2, a0: float, y0: float, a1: float, y1: float, o0: float, o1: float) -> void:
	var oc := (o0 + o1) * 0.5
	var low := _sp(start, along, out, a0, oc, y0)
	var high := _sp(start, along, out, a1, oc, y1)
	var direction := (high - low).normalized()
	var side := Vector3(out.x, 0.0, out.y)
	var up := direction.cross(side).normalized()
	if up.y < 0.0:
		up = -up
	var basis := Basis(direction, up, direction.cross(up).normalized())
	_shape(body, (low + high) * 0.5 - up * 0.1, Vector3(low.distance_to(high) + 0.3, 0.2, o1 - o0), basis)
	var steps := maxi(4, ceili(absf(a1 - a0) / 0.27))
	var rise := (y1 - y0) / steps
	var tread := (a1 - a0) / steps
	for i in steps:
		var at := _sp(start, along, out, a0 + tread * (i + 0.5), oc, y0 + rise * (i + 1) - 0.03)
		var size := Vector3(absf(along.x) * (absf(tread) + 0.02) + absf(out.x) * (o1 - o0 - 0.1), 0.06, absf(along.y) * (absf(tread) + 0.02) + absf(out.y) * (o1 - o0 - 0.1))
		_box(sink, "grating", at, size)
	for o: float in [o0 + 0.06, o1 - 0.06]:
		_beam(sink, "steel", _sp(start, along, out, a0, o, y0 - 0.15), _sp(start, along, out, a1, o, y1 - 0.15), 0.16)
		_beam(sink, "yellow", _sp(start, along, out, a0, o, y0 + 1.0), _sp(start, along, out, a1, o, y1 + 1.0), 0.05)
		for k in 4:
			var t := k / 3.0
			var foot := _sp(start, along, out, lerpf(a0, a1, t), o, lerpf(y0, y1, t))
			_beam(sink, "yellow", foot, foot + Vector3.UP * 1.0, 0.05)


func _build_stair(spec: Array) -> void:
	var lower: float = spec[0]
	var upper: float = spec[1]
	var start: Vector2 = spec[2]
	var along: Vector2 = spec[3]
	var out: Vector2 = spec[4]
	var level: int = spec[5]
	var half := (upper - lower) * 0.5
	var run := half / tan(deg_to_rad(STAIR_SLOPE))
	var w := LANE
	var sink := _decor[level]
	var body := _body("Stair%d_%d" % [level, _gaps.size()], level, LAYER_FLOOR)
	_landing(body, sink, start, along, out, -LANDING, 0.0, 0.0, 2.0 * w, lower)
	_flight(body, sink, start, along, out, 0.0, lower, run, lower + half, w, 2.0 * w)
	_landing(body, sink, start, along, out, run, run + LANDING, 0.0, 2.0 * w, lower + half)
	_flight(body, sink, start, along, out, run, lower + half, 0.0, upper, 0.0, w)
	_landing(body, sink, start, along, out, -LANDING, 0.0, 0.0, w, upper)
	# Garde-corps des paliers, côté vide.
	var mid := lower + half
	_rail(sink, _sp(start, along, out, run + LANDING, 0.0, mid), _sp(start, along, out, run + LANDING, 2.0 * w, mid))
	_rail(sink, _sp(start, along, out, run, 2.0 * w, mid), _sp(start, along, out, run + LANDING, 2.0 * w, mid))
	_rail(sink, _sp(start, along, out, -LANDING, 0.0, upper), _sp(start, along, out, -LANDING, w, upper))
	_rail(sink, _sp(start, along, out, -LANDING, w, upper), _sp(start, along, out, 0.0, w, upper))
	_rail(sink, _sp(start, along, out, -LANDING, w, lower), _sp(start, along, out, -LANDING, 2.0 * w, lower))
	_rail(sink, _sp(start, along, out, -LANDING, 2.0 * w, lower), _sp(start, along, out, 0.0, 2.0 * w, lower))
	# Cage : poteaux d'angle et ceintures.
	for a: float in [-LANDING, run + LANDING]:
		for o: float in [0.0, 2.0 * w]:
			_beam(sink, "steel", _sp(start, along, out, a, o, lower - GIRDER), _sp(start, along, out, a, o, upper + RAIL_HEIGHT + 0.6), 0.22)
	for y: float in [mid - 0.3, upper + RAIL_HEIGHT + 0.6]:
		var c0 := _sp(start, along, out, -LANDING, 2.0 * w, y)
		var c1 := _sp(start, along, out, run + LANDING, 2.0 * w, y)
		var c2 := _sp(start, along, out, run + LANDING, 0.0, y)
		_beam(sink, "steel", c0, c1, 0.16)
		_beam(sink, "steel", c1, c2, 0.16)
	# Arrivées : ouvertures dans les garde-corps des ponts.
	var top_gap := _stair_rect(start, along, out, -LANDING - 0.1, 0.1, -0.8, w)
	var bottom_gap := _stair_rect(start, along, out, -LANDING - 0.1, 0.1, -0.8, 2.0 * w)
	var upper_level := LEVEL_Y.find(upper)
	if not _gaps.has(upper_level):
		_gaps[upper_level] = []
	(_gaps[upper_level] as Array).append(top_gap)
	if not _gaps.has(level):
		_gaps[level] = []
	(_gaps[level] as Array).append(bottom_gap)


## Échelles de l'eau au pont inférieur, contre la poutre de rive : les
## nageurs y montent depuis la mer (leur pied est dans la zone de nage).
func _build_ladders() -> void:
	var specs := LADDERS.duplicate()
	if annex:
		specs.append(ANNEX_LADDER)
	for i in specs.size():
		var spec: Array = specs[i]
		var edge: Vector2 = spec[0]
		var inward: Vector2 = spec[1]
		var foot := edge - inward * (GIRDER * 0.5 + 0.1)
		var ladder := Ladder.new()
		ladder.name = "SwimLadder%d" % i
		ladder.height = CELLAR_Y
		ladder.top_inset = GIRDER * 0.5 + 0.8
		ladder.foot_distance = 0.8
		ladder.transform = Transform3D(Basis.looking_at(Vector3(inward.x, 0, inward.y), Vector3.UP), Vector3(foot.x, 0.0, foot.y))
		add_child(ladder)
		var gap_center := edge + inward * 0.3
		_add_gap(1, Rect2(gap_center - Vector2(0.9, 0.9), Vector2(1.8, 1.8)))


## Ouverture dans les garde-corps du niveau `level`.
func _add_gap(level: int, rect: Rect2) -> void:
	if not _gaps.has(level):
		_gaps[level] = []
	(_gaps[level] as Array).append(rect)


# --- Structure ------------------------------------------------------------------

## Quatre jambes `legs` en treillis ; `suffix` distingue les corps (annexe).
func _build_legs(legs: Array[Vector2], suffix: String) -> void:
	var low := _decor[0]
	var cellar := _decor[1]
	var below := _body("LegsBelow" + suffix, 0, LAYER_SOLID)
	var between := _body("LegsCellar" + suffix, 1, LAYER_SOLID)
	var top := MAIN_Y - SLAB - GIRDER
	for leg in legs:
		_cyl(low, "leg", Vector3(leg.x, -3.0, leg.y), Vector3(leg.x, CELLAR_Y - SLAB, leg.y), LEG_RADIUS, 16)
		# Zone de marnage peinte en jaune, anodes.
		_cyl(low, "yellow", Vector3(leg.x, -0.6, leg.y), Vector3(leg.x, 3.2, leg.y), LEG_RADIUS + 0.05, 16, false)
		for k in 4:
			var angle := TAU * k / 4.0 + 0.4
			var at := Vector3(leg.x + cos(angle) * (LEG_RADIUS + 0.2), -0.4, leg.y + sin(angle) * (LEG_RADIUS + 0.2))
			_box(low, "dark", at, Vector3(0.3, 0.8, 0.3))
		_cyl(cellar, "leg", Vector3(leg.x, CELLAR_Y, leg.y), Vector3(leg.x, top, leg.y), LEG_RADIUS * 0.85, 16)
		_cyl(cellar, "steel", Vector3(leg.x, CELLAR_Y, leg.y), Vector3(leg.x, CELLAR_Y + 0.5, leg.y), LEG_RADIUS + 0.25, 16)
		_cyl_shape(below, Vector3(leg.x, (CELLAR_Y - SLAB) * 0.5, leg.y), LEG_RADIUS, CELLAR_Y - SLAB)
		_cyl_shape(between, Vector3(leg.x, (CELLAR_Y + top) * 0.5, leg.y), LEG_RADIUS * 0.85, top - CELLAR_Y)
	# Treillis entre les jambes : ceintures et croix de Saint-André.
	var faces: Array[Vector2i] = [Vector2i(0, 1), Vector2i(2, 3), Vector2i(0, 2), Vector2i(1, 3), Vector2i(0, 3), Vector2i(1, 2)]
	for face in faces:
		var a := legs[face.x]
		var b := legs[face.y]
		var diagonal := face.x == 0 and face.y == 3 or face.x == 1 and face.y == 2
		for y: float in [1.5, 8.6]:
			if diagonal and y < 2.0:
				continue
			_cyl(low, "leg", Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), 0.45, 10, false)
		if diagonal:
			continue
		_cyl(low, "leg", Vector3(a.x, 1.5, a.y), Vector3(b.x, 8.6, b.y), 0.38, 10, false)
		_cyl(low, "leg", Vector3(b.x, 1.5, b.y), Vector3(a.x, 8.6, a.y), 0.38, 10, false)
	if suffix != "":
		return
	# Conduites montantes (risers) le long d'une jambe.
	for k in 3:
		var x := 22.0 + 2.6 + k * 0.6
		_cyl(low, "pipe", Vector3(x, -2.0, -16.0), Vector3(x, CELLAR_Y - SLAB, -16.0), 0.22, 8, false)
		for y: float in [2.0, 5.0, 8.0]:
			_box(low, "steel", Vector3(x - 0.3, y, -16.0), Vector3(1.4, 0.2, 0.3))


func _build_pontoon() -> void:
	var sink := _decor[0]
	var body := _body("Pontoon", 0, LAYER_FLOOR)
	var center := Vector3(PONTOON.get_center().x, (PONTOON_Y - 0.9) * 0.5, PONTOON.get_center().y)
	var size := Vector3(PONTOON.size.x, PONTOON_Y + 0.9, PONTOON.size.y)
	_shape(body, center, size)
	_box(sink, "dark", center, size)
	_box(sink, "grating", Vector3(center.x, PONTOON_Y - 0.02, center.z), Vector3(size.x - 0.6, 0.06, size.z - 0.6))
	# Bandes jaunes au bord, défenses noires.
	var p := PONTOON
	for edge: Array in [[Vector2(p.position.x, p.end.y), Vector2(p.end.x, p.end.y)], [Vector2(p.position.x, p.position.y), Vector2(p.position.x, p.end.y)], [Vector2(p.end.x, p.position.y), Vector2(p.end.x, p.end.y)]]:
		var a: Vector2 = edge[0]
		var b: Vector2 = edge[1]
		var inward := (p.get_center() - (a + b) * 0.5).normalized()
		var stripe_a := a + inward * 0.35
		var stripe_b := b + inward * 0.35
		_beam(sink, "yellow", Vector3(stripe_a.x, PONTOON_Y, stripe_a.y), Vector3(stripe_b.x, PONTOON_Y, stripe_b.y), 0.3)
		var count := int(a.distance_to(b) / 4.0)
		for k in count + 1:
			var at := a.lerp(b, float(k) / count) - inward * 0.35
			_cyl(sink, "black", Vector3(at.x, -0.7, at.y), Vector3(at.x, 0.6, at.y), 0.4, 10)
	# Bittes d'amarrage.
	var bollards := _item("Bollards", 0)
	for at: Vector2 in [Vector2(3, 42.5), Vector2(25, 42.5), Vector2(46.5, 42.5), Vector2(46.5, 27)]:
		_cyl(bollards, "black", Vector3(at.x, PONTOON_Y, at.y), Vector3(at.x, PONTOON_Y + 0.6, at.y), 0.25, 10)
		_cyl(bollards, "black", Vector3(at.x, PONTOON_Y + 0.6, at.y), Vector3(at.x, PONTOON_Y + 0.7, at.y), 0.38, 10)
		_shape(_item_body(bollards), Vector3(at.x, PONTOON_Y + 0.35, at.y), Vector3(0.6, 0.7, 0.6))
	# Zone hachurée où poser la rampe.
	var b0 := BERTH
	for edge: Array in [[b0.position, Vector2(b0.end.x, b0.position.y)], [Vector2(b0.position.x, b0.position.y), Vector2(b0.position.x, b0.end.y)], [Vector2(b0.end.x, b0.position.y), b0.end]]:
		var a: Vector2 = edge[0]
		var b: Vector2 = edge[1]
		_beam(sink, "yellow", Vector3(a.x, PONTOON_Y + 0.01, a.y), Vector3(b.x, PONTOON_Y + 0.01, b.y), 0.3)
	for k in 6:
		var x := b0.position.x + 1.5 + k * 2.2
		_box(sink, "yellow", Vector3(x, PONTOON_Y + 0.01, b0.position.y + 1.2), Vector3(1.6, 0.03, 0.3), Basis(Vector3.UP, 0.6))
	# Fret : caisses et fûts.
	var cargo := _item("PontoonCargo", 0)
	_solid_box(cargo, "rust", Vector3(42, PONTOON_Y + 0.6, 26.6), Vector3(2.4, 1.2, 1.6))
	_solid_box(cargo, "blue", Vector3(44.6, PONTOON_Y + 0.6, 26.6), Vector3(2.4, 1.2, 1.6))
	_solid_box(cargo, "rust", Vector3(43.3, PONTOON_Y + 1.8, 26.6), Vector3(2.4, 1.2, 1.6))
	for k in 5:
		var at := Vector3(16.0 + (k % 3) * 0.75, PONTOON_Y, 26.2 + (k / 3) * 0.75)
		_cyl(cargo, "red" if k % 2 == 0 else "blue", at, at + Vector3.UP * 1.0, 0.32, 10)
	_shape(_item_body(cargo), Vector3(16.75, PONTOON_Y + 0.5, 26.6), Vector3(2.3, 1.0, 1.6))
	# Suspentes vers le pont inférieur.
	for x: float in [16.0, 30.0]:
		_beam(sink, "steel", Vector3(x, PONTOON_Y, 24.3), Vector3(x, CELLAR_Y - SLAB, 24.3), 0.35)
		_beam(sink, "steel", Vector3(x, PONTOON_Y + 0.5, 24.3), Vector3(x + 6.0, CELLAR_Y - SLAB - 0.5, 23.6), 0.22)
	# Lampadaires.
	for at: Vector2 in [Vector2(1, 43), Vector2(47, 43)]:
		_beam(sink, "steel", Vector3(at.x, PONTOON_Y, at.y), Vector3(at.x, PONTOON_Y + 5.0, at.y), 0.14)
		_box(sink, "lamp", Vector3(at.x, PONTOON_Y + 5.0, at.y), Vector3(0.5, 0.25, 0.5))


## Pont : dalle solide en caillebotis, poutres maîtresses dessous,
## garde-corps sur le pourtour.
func _build_deck(level: int, rect: Rect2, top: float, deck_name: String) -> void:
	var sink := _decor[level]
	var body := _body(deck_name, level, LAYER_FLOOR)
	var center := Vector3(rect.get_center().x, top - SLAB * 0.5, rect.get_center().y)
	_shape(body, center, Vector3(rect.size.x, SLAB, rect.size.y))
	_box(sink, "grating", center, Vector3(rect.size.x, SLAB, rect.size.y))
	var under := top - SLAB - GIRDER * 0.5
	for edge: Array in [[rect.position, Vector2(rect.end.x, rect.position.y)], [Vector2(rect.position.x, rect.end.y), rect.end], [rect.position, Vector2(rect.position.x, rect.end.y)], [Vector2(rect.end.x, rect.position.y), rect.end]]:
		var a: Vector2 = edge[0]
		var b: Vector2 = edge[1]
		_beam(sink, "steel", Vector3(a.x, under, a.y), Vector3(b.x, under, b.y), GIRDER)
	var x := rect.position.x + 8.0
	while x < rect.end.x - 1.0:
		_box(sink, "steel", Vector3(x, under, rect.get_center().y), Vector3(0.5, GIRDER, rect.size.y))
		x += 8.0
	var z := rect.position.y + 8.0
	while z < rect.end.y - 1.0:
		_box(sink, "steel", Vector3(rect.get_center().x, under + 0.2, z), Vector3(rect.size.x, GIRDER * 0.6, 0.4))
		z += 8.0
	# Allées peintes.
	_box(sink, "yellow", Vector3(rect.get_center().x, top + 0.01, rect.position.y + 1.2), Vector3(rect.size.x - 2.0, 0.02, 0.15))
	_box(sink, "yellow", Vector3(rect.get_center().x, top + 0.01, rect.end.y - 1.2), Vector3(rect.size.x - 2.0, 0.02, 0.15))
	_edge_rails(sink, rect, top, level)


func _build_columns() -> void:
	var cellar := _body("ColumnsCellar", 1, LAYER_SOLID)
	var main := _body("ColumnsMain", 2, LAYER_SOLID)
	var bottom := CELLAR_Y
	var top := MAIN_Y - SLAB - GIRDER
	for at: Vector2 in [Vector2(-31.4, -23.4), Vector2(31.4, -23.4), Vector2(-31.4, 23.4), Vector2(31.4, 23.4),
			Vector2(-11, -23.4), Vector2(11, -23.4), Vector2(-11, 23.4), Vector2(11, 23.4),
			Vector2(-31.4, -8), Vector2(31.4, -8), Vector2(-31.4, 8), Vector2(31.4, 8)]:
		_column(_decor[1], cellar, at, bottom, top)
	for x: float in [-31.4, -14.0, 3.4]:
		for z: float in [-23.4, -8.0, 8.0, 23.4]:
			_column(_decor[2], main, Vector2(x, z), MAIN_Y, UPPER_Y - SLAB - GIRDER)
	# Contreventements du pont principal, sous le pont supérieur.
	for z: float in [-23.4, 23.4]:
		_beam(_decor[2], "steel", Vector3(-31.4, MAIN_Y + 0.5, z), Vector3(-14, UPPER_Y - SLAB - GIRDER, z), 0.2)
		_beam(_decor[2], "steel", Vector3(-14, MAIN_Y + 0.5, z), Vector3(3.4, UPPER_Y - SLAB - GIRDER, z), 0.2)


## Poteau en H du sol `bottom` à `top`.
func _column(sink: int, body: StaticBody3D, at: Vector2, bottom: float, top: float) -> void:
	var height := top - bottom
	var center := Vector3(at.x, bottom + height * 0.5, at.y)
	_box(sink, "steel", center, Vector3(0.12, height, 0.5))
	_box(sink, "steel", center + Vector3(0.22, 0, 0), Vector3(0.08, height, 0.6))
	_box(sink, "steel", center - Vector3(0.22, 0, 0), Vector3(0.08, height, 0.6))
	_box(sink, "steel", Vector3(at.x, bottom + 0.05, at.y), Vector3(0.9, 0.1, 0.9))
	_shape(body, center, Vector3(0.6, height, 0.6))


# --- Pont inférieur ---------------------------------------------------------------

func _build_cellar() -> void:
	var y := CELLAR_Y
	# Têtes de puits (arbres de Noël) sous le derrick, et tubes guides
	# jusqu'à la mer.
	var wells := _item("Wellheads", 1)
	for x: float in [15.0, 18.0, 21.0]:
		for z: float in [-12.0, -9.0, -6.0]:
			_cyl(_decor[0], "pipe", Vector3(x, -2.0, z), Vector3(x, y - SLAB, z), 0.45, 10, false)
			_cyl(wells, "steel", Vector3(x, y, z), Vector3(x, y + 0.5, z), 0.55, 12)
			_cyl(wells, "red", Vector3(x, y + 0.5, z), Vector3(x, y + 2.3, z), 0.28, 10)
			_box(wells, "red", Vector3(x, y + 1.3, z), Vector3(1.4, 0.3, 0.3))
			_cyl(wells, "yellow", Vector3(x + 0.75, y + 1.3, z - 0.2), Vector3(x + 0.75, y + 1.3, z + 0.2), 0.3, 10)
			_cyl(wells, "yellow", Vector3(x, y + 2.0, z - 0.4), Vector3(x, y + 2.0, z - 0.2), 0.3, 10)
			_shape(_item_body(wells), Vector3(x, y + 1.15, z), Vector3(1.0, 2.3, 1.0))
	# Réservoirs horizontaux sur berceaux.
	for z: float in [-13.0, 13.0]:
		var tank := _item("Tank%d" % int(z), 1)
		_cyl(tank, "white" if z < 0 else "green", Vector3(-22.5, y + 1.9, z), Vector3(-13.5, y + 1.9, z), 1.4, 16)
		for x: float in [-21.0, -15.0]:
			_box(tank, "dark", Vector3(x, y + 0.5, z), Vector3(0.5, 1.0, 2.6))
		_cyl(tank, "steel", Vector3(-18.0, y + 3.2, z), Vector3(-18.0, y + 3.8, z), 0.35, 8)
		_beam(tank, "yellow", Vector3(-13.3, y, z + 1.0), Vector3(-13.3, y + 3.4, z + 1.0), 0.08)
		_shape(_item_body(tank), Vector3(-18.0, y + 1.6, z), Vector3(9.4, 3.3, 2.9))
	# Pompes : socle, moteur, corps de pompe.
	for at: Vector2 in [Vector2(-2, -12), Vector2(6, 12), Vector2(-8, 12)]:
		var pump := _item("Pump", 1)
		_solid_box(pump, "dark", Vector3(at.x, y + 0.2, at.y), Vector3(4.0, 0.4, 2.0))
		_cyl(pump, "blue", Vector3(at.x - 1.6, y + 1.0, at.y), Vector3(at.x + 0.2, y + 1.0, at.y), 0.55, 12)
		_cyl(pump, "red", Vector3(at.x + 0.4, y + 1.0, at.y), Vector3(at.x + 1.6, y + 1.0, at.y), 0.45, 12)
		_cyl(pump, "pipe", Vector3(at.x + 1.0, y + 1.0, at.y), Vector3(at.x + 1.0, y + 2.6, at.y), 0.2, 8)
		_shape(_item_body(pump), Vector3(at.x, y + 0.9, at.y), Vector3(4.0, 1.4, 1.4))
	# Groupe électrogène.
	var generator := _item("Generator", 1)
	_solid_box(generator, "green", Vector3(25.0, y + 1.3, 10.0), Vector3(6.0, 2.6, 3.0))
	for k in 6:
		_box(generator, "dark", Vector3(22.6 + k * 0.9, y + 1.6, 11.52), Vector3(0.4, 1.6, 0.05))
	_cyl(generator, "dark", Vector3(27.0, y + 2.6, 9.4), Vector3(27.0, y + 5.0, 9.4), 0.3, 8)
	# Rack de tuyauterie est-ouest (on passe dessous).
	_pipe_rack(1, y, 0.0, -28.0, 28.0)
	# Fûts et caisses.
	var drums := _item("CellarDrums", 1)
	for k in 6:
		var at := Vector3(26.5 + (k % 3) * 0.75, y, 19.5 + (k / 3) * 0.75)
		_cyl(drums, "blue" if k % 2 else "red", at, at + Vector3.UP * 1.0, 0.32, 10)
	_shape(_item_body(drums), Vector3(27.25, y + 0.5, 19.9), Vector3(2.3, 1.0, 1.6))
	# Lampes sous le pont principal.
	for x: float in [-24.0, -8.0, 8.0, 24.0]:
		for z: float in [-12.0, 12.0]:
			_box(_decor[1], "lamp", Vector3(x, MAIN_Y - SLAB - GIRDER - 0.1, z), Vector3(1.2, 0.12, 0.3))


## Rack de tuyauterie le long de x, centré en `z` : portiques solides,
## tuyaux et chemin de câbles en hauteur.
func _pipe_rack(level: int, y: float, z: float, x0: float, x1: float) -> void:
	var rack := _item("PipeRack%d" % level, level)
	var body := _item_body(rack)
	var x := x0
	while x <= x1 + 0.01:
		for side: float in [-1.0, 1.0]:
			_box(rack, "steel", Vector3(x, y + 1.4, z + side), Vector3(0.3, 2.8, 0.3))
			_shape(body, Vector3(x, y + 1.4, z + side), Vector3(0.3, 2.8, 0.3))
		_box(rack, "steel", Vector3(x, y + 2.7, z), Vector3(0.3, 0.3, 2.6))
		x += 7.0
	var colors: Array[String] = ["pipe", "green", "blue", "red", "pipe"]
	for k in colors.size():
		var radius := 0.14 + (k % 3) * 0.06
		_cyl(rack, colors[k], Vector3(x0, y + 2.85 + radius, z - 0.9 + k * 0.45), Vector3(x1, y + 2.85 + radius, z - 0.9 + k * 0.45), radius, 8, false)
	_box(rack, "dark", Vector3((x0 + x1) * 0.5, y + 3.6, z), Vector3(x1 - x0, 0.08, 0.6))


# --- Pont principal ---------------------------------------------------------------

func _build_main() -> void:
	var y := MAIN_Y
	# Séparateurs horizontaux, sous la halle.
	for z: float in [-16.0, -4.0]:
		var vessel := _item("Separator%d" % int(z), 2)
		_cyl(vessel, "white", Vector3(-23.0, y + 2.0, z), Vector3(-13.0, y + 2.0, z), 1.5, 16)
		_cyl(vessel, "steel", Vector3(-23.6, y + 2.0, z), Vector3(-23.0, y + 2.0, z), 1.2, 16)
		_cyl(vessel, "steel", Vector3(-13.0, y + 2.0, z), Vector3(-12.4, y + 2.0, z), 1.2, 16)
		for x: float in [-21.0, -15.0]:
			_box(vessel, "dark", Vector3(x, y + 0.5, z), Vector3(0.6, 1.0, 2.8))
		for x: float in [-20.0, -17.0, -14.0]:
			_cyl(vessel, "pipe", Vector3(x, y + 3.3, z), Vector3(x, y + 5.0, z), 0.2, 8)
		_beam(vessel, "yellow", Vector3(-24.0, y, z - 1.6), Vector3(-24.0, y + 3.6, z - 1.6), 0.08)
		_shape(_item_body(vessel), Vector3(-18.0, y + 1.75, z), Vector3(11.2, 3.5, 3.1))
	# Compresseur sous capot à persiennes.
	var compressor := _item("Compressor", 2)
	_solid_box(compressor, "steel", Vector3(-6.0, y + 2.0, 13.5), Vector3(8.0, 4.0, 7.0))
	for k in 9:
		_box(compressor, "dark", Vector3(-9.4 + k * 0.85, y + 2.3, 17.02), Vector3(0.45, 2.6, 0.05))
	_box(compressor, "red", Vector3(-6.0, y + 4.05, 13.5), Vector3(8.2, 0.1, 7.2))
	_cyl(compressor, "dark", Vector3(-3.0, y + 4.0, 11.0), Vector3(-3.0, UPPER_Y - SLAB - GIRDER, 11.0), 0.5, 10)
	# Rack de tuyauterie de la halle.
	_pipe_rack(2, y, 4.0, -27.0, 1.0)
	# Pupitre local.
	var panel := _item("ProcessPanel", 2)
	_solid_box(panel, "dark", Vector3(-30.5, y + 0.8, -13.0), Vector3(0.6, 1.6, 2.0))
	_box(panel, "screen", Vector3(-30.18, y + 1.1, -13.0), Vector3(0.04, 0.6, 1.4))
	# Plancher de forage (sous le derrick) et cabine du foreur.
	var floor_box := _item("DrillFloor", 2)
	_solid_box(floor_box, "dark", Vector3(18.0, y + 1.5, -9.0), Vector3(10.0, 3.0, 10.0))
	_box(floor_box, "grating", Vector3(18.0, y + 3.05, -9.0), Vector3(10.4, 0.1, 10.4))
	for k in 5:
		_beam(floor_box, "steel", Vector3(13.0 + k * 2.5, y, -14.0), Vector3(13.0 + k * 2.5, y + 3.0, -14.0), 0.25)
	_solid_box(floor_box, "white", Vector3(26.0, y + 1.6, -12.0), Vector3(4.0, 3.2, 4.0))
	_box(floor_box, "screen", Vector3(24.0, y + 2.0, -12.0), Vector3(0.05, 1.0, 2.6))
	# Râtelier de tiges de forage.
	var pipes := _item("PipeDeck", 2)
	for k in 12:
		var z := 2.0 + (k % 6) * 0.42
		var layer := float(k / 6)
		_cyl(pipes, "rust", Vector3(10.5, y + 0.3 + layer * 0.4, z), Vector3(22.5, y + 0.3 + layer * 0.4, z), 0.2, 8)
	for x: float in [11.5, 16.5, 21.5]:
		_box(pipes, "dark", Vector3(x, y + 0.05, 3.1), Vector3(0.4, 0.1, 3.0))
	_shape(_item_body(pipes), Vector3(16.5, y + 0.5, 3.05), Vector3(12.0, 1.0, 2.9))
	# Bacs à boue.
	var mud := _item("MudTanks", 2)
	_solid_box(mud, "rust", Vector3(27.0, y + 1.5, -18.5), Vector3(6.0, 3.0, 3.0))
	_beam(mud, "yellow", Vector3(24.0, y + 3.0, -17.0), Vector3(30.0, y + 3.0, -17.0), 0.06)
	# Conteneurs.
	_container("ContainerA", Vector3(26.5, y, 4.0), "blue", 0)
	_container("ContainerB", Vector3(26.5, y + 2.6, 4.0), "red", 0)
	_container("ContainerC", Vector3(15.0, y, 14.0), "green", 1)
	# Projecteurs.
	for at: Vector2 in [Vector2(31.5, 23.5), Vector2(31.5, -23.5), Vector2(4.5, 23.5)]:
		_beam(_decor[2], "steel", Vector3(at.x, y, at.y), Vector3(at.x, y + 6.0, at.y), 0.16)
		_box(_decor[2], "lamp", Vector3(at.x, y + 6.0, at.y), Vector3(0.7, 0.4, 0.4))


func _container(container_name: String, base: Vector3, color: String, axis: int) -> void:
	var sink := _item(container_name, 2)
	var size := Vector3(6.0, 2.6, 2.4) if axis == 0 else Vector3(2.4, 2.6, 6.0)
	var center := base + Vector3.UP * 1.3
	_solid_box(sink, color, center, size)
	var long := 6.0
	for k in 11:
		var offset := -long * 0.5 + 0.3 + k * 0.54
		var rib := Vector3(offset, 0, size.z * 0.5 + 0.02) if axis == 0 else Vector3(size.x * 0.5 + 0.02, 0, offset)
		var rib_size := Vector3(0.12, 2.4, 0.04) if axis == 0 else Vector3(0.04, 2.4, 0.12)
		_box(sink, color, center + rib, rib_size)
		_box(sink, color, center - rib, rib_size)


func _build_derrick() -> void:
	var sink := _decor[2]
	var base := MAIN_Y + 3.0
	var top := MAIN_Y + 34.0
	var center := Vector2(18.0, -9.0)
	var half_low := 4.6
	var half_high := 1.3
	var bays := 8
	var corners: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var point := func(corner: Vector2, t: float) -> Vector3:
		var half := lerpf(half_low, half_high, t)
		return Vector3(center.x + corner.x * half, lerpf(base, top, t), center.y + corner.y * half)
	for corner in corners:
		_beam(sink, "derrick", point.call(corner, 0.0), point.call(corner, 1.0), 0.35)
	for bay in bays:
		var t0 := float(bay) / bays
		var t1 := float(bay + 1) / bays
		for i in 4:
			var c0 := corners[i]
			var c1 := corners[(i + 1) % 4]
			_beam(sink, "derrick", point.call(c0, t1), point.call(c1, t1), 0.2)
			# Une face reste ouverte en bas (porte en V).
			if i == 2 and bay < 2:
				continue
			_beam(sink, "derrick", point.call(c0, t0), point.call(c1, t1), 0.14)
			_beam(sink, "derrick", point.call(c1, t0), point.call(c0, t1), 0.14)
	# Moufle fixe, moufle mobile, plate-forme d'accrochage.
	_box(sink, "yellow", Vector3(center.x, top + 0.8, center.y), Vector3(3.4, 1.6, 3.4))
	_cyl(sink, "yellow", Vector3(center.x, base + 12.0, center.y), Vector3(center.x, base + 14.5, center.y), 0.7, 12)
	_beam(sink, "dark", Vector3(center.x - 0.3, base + 14.5, center.y), Vector3(center.x - 0.3, top, center.y), 0.05)
	_beam(sink, "dark", Vector3(center.x + 0.3, base + 14.5, center.y), Vector3(center.x + 0.3, top, center.y), 0.05)
	_cyl(sink, "steel", Vector3(center.x, base, center.y), Vector3(center.x, base + 12.0, center.y), 0.18, 8)
	# Plate-forme d'accrochage (côté ouest, vers le pont principal) : un
	# tireur y est posté (`MONKEY_BOARD`) ; sol solide et garde-corps.
	var board := MONKEY_BOARD.y
	var half := lerpf(half_low, half_high, (board - base) / (top - base))
	var board_center := Vector3(center.x - half - 0.9, board - 0.05, center.y)
	var floor_body := _body("MonkeyBoard", 2, LAYER_FLOOR)
	_shape(floor_body, board_center, Vector3(1.8, 0.1, half * 2.0 + 0.6))
	_box(sink, "grating", board_center, Vector3(1.8, 0.1, half * 2.0 + 0.6))
	var edge := center.x - half - 1.8
	for z: float in [center.y - half - 0.3, center.y + half + 0.3]:
		_rail(sink, Vector3(edge, board, z), Vector3(center.x - half, board, z))
	_rail(sink, Vector3(edge, board, center.y - half - 0.3), Vector3(edge, board, center.y + half + 0.3))
	# Feu d'obstacle au sommet.
	_box(sink, "red", Vector3(center.x, top + 1.8, center.y), Vector3(0.4, 0.4, 0.4))


## Vrai si la torchère allumée éclaire `point` (gardes : vue de jour, de
## nuit, comme sous un lampadaire).
func lights_point(point: Vector3) -> bool:
	if not flare_lit:
		return false
	var mouth := to_global(FLARE_MOUTH)
	return Vector2(point.x - mouth.x, point.z - mouth.z).length() <= FLARE_LIGHT_REACH and point.y < mouth.y


## Chaleur de la torchère : les appareils en vol à moins de
## `FLARE_HEAT_RADIUS` m de la flamme perdent de la structure.
func _flare_heat(delta: float) -> void:
	if not flare_lit:
		return
	var mouth := to_global(FLARE_MOUTH + Vector3.UP * 4.0)
	var crafts := get_tree().get_nodes_in_group(Explosion.VEHICLES_GROUP) + get_tree().get_nodes_in_group(Tiltrotor.GROUP)
	for node in crafts:
		var craft := node as Node3D
		if craft == null or not craft.has_method(&"take_heat"):
			continue
		if craft.global_position.distance_to(mouth) <= FLARE_HEAT_RADIUS:
			craft.call(&"take_heat", FLARE_HEAT_DAMAGE * delta)


func _build_flare() -> void:
	var sink := _decor[2]
	var root := Vector3(32.0, MAIN_Y + 1.0, -18.0)
	var tip := FLARE_MOUTH - Vector3.UP * 2.5
	var axis := (tip - root).normalized()
	var side := axis.cross(Vector3.UP).normalized()
	var up := side.cross(axis).normalized()
	var chords: Array[Vector3] = [side * 0.9, -side * 0.9, up * 1.3]
	for chord in chords:
		_beam(sink, "steel", root + chord, tip + chord * 0.5, 0.18)
	var count := 12
	for k in count:
		var t0 := float(k) / count
		var t1 := float(k + 1) / count
		for i in 3:
			var a := root.lerp(tip, t0) + chords[i] * lerpf(1.0, 0.5, t0)
			var b := root.lerp(tip, t1) + chords[(i + 1) % 3] * lerpf(1.0, 0.5, t1)
			_beam(sink, "steel", a, b, 0.09)
	_cyl(sink, "pipe", root + up * 0.4, tip + up * 0.2, 0.25, 8, false)
	_cyl(sink, "dark", tip, tip + Vector3.UP * 2.5, 0.5, 10)
	_box(sink, "grating", tip + Vector3.UP * 0.2, Vector3(3.0, 0.1, 3.0))
	# Flamme : cônes, sans ombre, et lumière (éteintes par la vanne).
	var flame_node := Node3D.new()
	flame_node.name = "FlareFlame"
	_decor_node(2).add_child(flame_node)
	var flame := _new_sink(flame_node, 2, false)
	var mouth := tip + Vector3.UP * 2.5
	_cone(flame, "flame", mouth, mouth + Vector3(1.5, 7.0, -0.8), 1.4)
	_cone(flame, "flame", mouth, mouth + Vector3(2.4, 5.0, 0.6), 1.0)
	_cone(flame, "flame", mouth, mouth + Vector3(0.6, 9.0, 0.2), 0.8)
	var light := OmniLight3D.new()
	light.name = "FlareLight"
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 3.0
	light.omni_range = 40.0
	light.position = mouth + Vector3.UP * 4.0
	add_child(light)


## Pupitre d'arrêt d'urgence contre la paroi ouest de la salle de
## contrôle : armoire, volant rouge, bandeau jaune et noir ; repère au sol.
func _build_valve_panel() -> void:
	var sink := _item("ValvePanel", 3)
	var wall := VALVE.x - 0.95
	_solid_box(sink, "dark", Vector3(wall, VALVE.y + 0.8, VALVE.z), Vector3(0.35, 1.6, 1.3))
	_box(sink, "yellow", Vector3(wall + 0.18, VALVE.y + 1.5, VALVE.z), Vector3(0.02, 0.14, 1.2))
	var hub := Vector3(wall + 0.3, VALVE.y + 1.0, VALVE.z)
	_cyl(sink, "steel", hub - Vector3(0.12, 0, 0), hub, 0.06, 8)
	for k in 12:
		var a0 := TAU * k / 12.0
		var a1 := TAU * (k + 1) / 12.0
		_beam(sink, "red", hub + Vector3(0, sin(a0), cos(a0)) * 0.32, hub + Vector3(0, sin(a1), cos(a1)) * 0.32, 0.05)
	for k in 3:
		var a := TAU * k / 3.0
		_beam(sink, "red", hub, hub + Vector3(0, sin(a), cos(a)) * 0.32, 0.03)
	if Engine.is_editor_hint():
		return
	var ring := TorusMesh.new()
	ring.inner_radius = 0.42
	ring.outer_radius = 0.5
	var marker := MeshInstance3D.new()
	marker.name = "ValveMarker"
	marker.mesh = ring
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.85, 0.1, 0.8)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker.material_override = material
	marker.scale = Vector3(1.0, 0.2, 1.0)
	marker.position = VALVE + Vector3.UP * 0.05
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	(_level_nodes[3] as Array).append(marker)


## Opérateur au pupitre d'arrêt d'urgence (salle de contrôle sans ennemi
## debout) : au bout de `VALVE_TIME` s, la vanne se ferme.
func _check_valve() -> void:
	if not flare_lit:
		return
	var at_panel := false
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		var local := to_local(unit.global_position)
		if Vector2(local.x - VALVE.x, local.z - VALVE.z).length() <= VALVE_REACH and absf(local.y - VALVE.y) < 1.0:
			at_panel = true
			break
	if not at_panel or (control_room and _enemy_in(control_room)):
		_valve_hold = 0.0
		return
	_valve_hold += CHECK_INTERVAL
	if _valve_hold >= VALVE_TIME:
		close_valve()


## Ferme la vanne d'arrêt d'urgence : la torchère s'éteint.
func close_valve(announce: bool = true) -> void:
	if not flare_lit:
		return
	flare_lit = false
	var flame := get_node_or_null(^"Decor2/FlareFlame") as Node3D
	if flame:
		flame.visible = false
	var light := get_node_or_null(^"FlareLight") as Light3D
	if light:
		light.visible = false
	var marker := get_node_or_null(^"ValveMarker") as Node3D
	if marker:
		(_level_nodes[3] as Array).erase(marker)
		marker.queue_free()
	if not announce:
		return
	Sfx.play_at(&"clink", to_global(VALVE) + Vector3.UP, 0.0)
	EventBus.radio_message.emit("Arrêt d'urgence : vanne fermée, la torchère s'éteint. Le côté nord-est est plongé dans le noir.")
	if valve_objective != &"":
		EventBus.objective_completed.emit(valve_objective)
		valve_objective = &""


## Quartiers d'équipage sous le pont supérieur (pont principal) : bâtiment
## fermé, couchettes superposées, table de cantine et bancs, casiers.
func _build_quarters() -> void:
	var y := MAIN_Y
	var center := QUARTERS.get_center()
	var doors: Array[Vector3] = [Vector3(2, 0, 0)]
	var windows: Array[Vector2] = [Vector2(0, -3.0), Vector2(0, 3.0), Vector2(1, 0.0)]
	quarters = _building("Quarters", Vector3(center.x, y, center.y), QUARTERS.size, doors, windows, 2)
	var sink := _item("QuartersFurniture", 2)
	# Couchettes superposées contre le mur est.
	var east := QUARTERS.end.x - 0.65
	for z: float in [QUARTERS.position.y + 1.3, QUARTERS.end.y - 1.3]:
		for level_y: float in [0.45, 1.5]:
			_box(sink, "dark", Vector3(east, y + level_y - 0.06, z), Vector3(0.95, 0.08, 2.0))
			_box(sink, "blue", Vector3(east, y + level_y + 0.04, z), Vector3(0.85, 0.12, 1.9))
			_box(sink, "white", Vector3(east, y + level_y + 0.13, z - 0.75), Vector3(0.55, 0.08, 0.3))
		for dz: float in [-0.95, 0.95]:
			for dx: float in [-0.45, 0.45]:
				_beam(sink, "dark", Vector3(east + dx, y, z + dz), Vector3(east + dx, y + 2.0, z + dz), 0.05)
		_shape(_item_body(sink), Vector3(east, y + 1.0, z), Vector3(0.95, 2.0, 2.0))
	# Table de cantine et bancs, au milieu.
	var table := Vector3(center.x - 1.0, y, center.y)
	_solid_box(sink, "white", table + Vector3(0, 0.74, 0), Vector3(3.2, 0.06, 1.0))
	for dx: float in [-1.4, 1.4]:
		_box(sink, "dark", table + Vector3(dx, 0.37, 0), Vector3(0.08, 0.74, 0.8))
	for dz: float in [-0.85, 0.85]:
		_box(sink, "dark", table + Vector3(0, 0.44, dz), Vector3(3.0, 0.05, 0.3))
		_box(sink, "dark", table + Vector3(0, 0.21, dz), Vector3(0.06, 0.42, 0.25))
	_shape(_item_body(sink), table + Vector3(0, 0.37, 0), Vector3(3.2, 0.74, 2.0))
	# Casiers contre le mur ouest, cafetière et réfrigérateur au nord.
	_lockers(sink, Vector3(QUARTERS.position.x + 0.3, y, center.y), Vector3(1, 0, 0), 6)
	_solid_box(sink, "white", Vector3(QUARTERS.position.x + 1.2, y + 0.9, QUARTERS.position.y + 0.45), Vector3(0.8, 1.8, 0.7))
	_solid_box(sink, "steel", Vector3(QUARTERS.position.x + 2.6, y + 0.45, QUARTERS.position.y + 0.45), Vector3(1.6, 0.9, 0.6))
	_box(sink, "black", Vector3(QUARTERS.position.x + 2.3, y + 1.05, QUARTERS.position.y + 0.4), Vector3(0.25, 0.3, 0.25))


## Atelier ouvert au pont inférieur : établi et étau, tour, panneau
## d'outils, casiers ; la place devant les casiers cache un corps.
func _build_workshop() -> void:
	var y := CELLAR_Y
	var sink := _item("Workshop", 1)
	var back := WORKSHOP.position.y + 0.4
	# Établi et étau.
	var bench := Vector3(WORKSHOP.get_center().x - 1.5, y, back)
	_solid_box(sink, "rust", bench + Vector3(0, 0.88, 0), Vector3(3.0, 0.08, 0.8))
	_shape(_item_body(sink), bench + Vector3(0, 0.45, 0), Vector3(3.0, 0.9, 0.8))
	for dx: float in [-1.35, 1.35]:
		_box(sink, "dark", bench + Vector3(dx, 0.44, 0), Vector3(0.08, 0.88, 0.7))
	_box(sink, "dark", bench + Vector3(0, 0.2, 0), Vector3(2.8, 0.05, 0.7))
	_box(sink, "blue", bench + Vector3(1.0, 1.02, 0.1), Vector3(0.3, 0.2, 0.18))
	# Panneau d'outils derrière l'établi.
	_box(sink, "white", bench + Vector3(0, 1.6, -0.38), Vector3(2.8, 1.1, 0.04))
	for k in 7:
		_box(sink, "dark", bench + Vector3(-1.2 + k * 0.4, 1.6 + (k % 2) * 0.15, -0.35), Vector3(0.05, 0.4, 0.03))
	# Tour d'usinage.
	var lathe := Vector3(WORKSHOP.end.x - 1.6, y, back + 0.1)
	_solid_box(sink, "green", lathe + Vector3(0, 0.45, 0), Vector3(2.2, 0.9, 0.7))
	_box(sink, "green", lathe + Vector3(-0.8, 1.15, 0), Vector3(0.6, 0.5, 0.6))
	_cyl(sink, "steel", lathe + Vector3(-0.5, 1.1, 0), lathe + Vector3(0.8, 1.1, 0), 0.07, 8)
	# Casiers, face à l'atelier ; devant eux, une cachette pour un corps.
	var lockers_at := Vector3(WORKSHOP.position.x + 0.3, y, WORKSHOP.get_center().y)
	_lockers(sink, lockers_at, Vector3(1, 0, 0), 5)
	if not Engine.is_editor_hint():
		var spot := HidingSpot.new()
		spot.name = "LockerNook"
		spot.kind = HidingSpot.Kind.SHELTER
		spot.size = Vector2(1.2, 2.6)
		spot.position = lockers_at + Vector3(1.0, 0.0, 0.0)
		add_child(spot)
	# Lampe baladeuse et caisses à outils.
	_box(sink, "red", Vector3(WORKSHOP.get_center().x + 1.0, y + 0.2, WORKSHOP.end.y - 0.6), Vector3(0.6, 0.4, 0.35))
	_box(sink, "red", Vector3(WORKSHOP.get_center().x + 1.7, y + 0.2, WORKSHOP.end.y - 0.6), Vector3(0.6, 0.4, 0.35))


## Rangée de `count` casiers métalliques (0,5 m de large) le long d'un mur,
## centrée sur `at`, portes tournées vers `facing`.
func _lockers(sink: int, at: Vector3, facing: Vector3, count: int) -> void:
	var along := Vector3(-facing.z, 0, facing.x)
	var length := count * 0.5
	var center := at + facing * 0.25
	var size := Vector3(0.5, 1.9, length) if absf(facing.x) > 0.5 else Vector3(length, 1.9, 0.5)
	_solid_box(sink, "blue", center + Vector3.UP * 0.95, size)
	for k in count:
		var offset := -length * 0.5 + 0.25 + k * 0.5
		var door := center + along * offset + facing * 0.26 + Vector3.UP * 0.95
		_box(sink, "steel", door + Vector3.UP * 0.7, Vector3(0.02, 0.06, 0.3) if absf(facing.x) > 0.5 else Vector3(0.3, 0.06, 0.02))
		_box(sink, "dark", door + along * 0.18, Vector3(0.03, 0.18, 0.03))


func _decor_node(level: int) -> Node3D:
	return get_node(NodePath("Decor%d" % level)) as Node3D


func _build_cranes() -> void:
	_crane("CraneSouth", 2, Vector2(26.0, 18.0), Vector3(40.0, MAIN_Y + 18.0, 40.0), true)
	_crane("CraneUpper", 3, Vector2(-2.0, 16.0), Vector3(-26.0, UPPER_Y + 16.0, 40.0), false)


## Grue : fût solide, et partie tournante (`Slew`, qui pivote lentement
## sur le fût, `CRANE_SLEW`) : cabine, contrepoids, chevalet, flèche en
## treillis vers `boom_tip`, câble et crochet ; avec `load`, une charge
## (palette de fûts) pend au crochet et se balance.
func _crane(crane_name: String, level: int, at: Vector2, boom_tip: Vector3, load: bool) -> void:
	var y := LEVEL_Y[level]
	var sink := _item(crane_name, level)
	var top := y + 7.0
	_cyl(sink, "yellow", Vector3(at.x, y, at.y), Vector3(at.x, top, at.y), 1.4, 16)
	_cyl(sink, "dark", Vector3(at.x, top, at.y), Vector3(at.x, top + 0.6, at.y), 1.8, 16)
	_cyl_shape(_item_body(sink), Vector3(at.x, y + 3.5, at.y), 1.4, 7.0)
	# Partie tournante, en coordonnées locales autour de l'axe du fût.
	var slew := Node3D.new()
	slew.name = "Slew"
	slew.position = Vector3(at.x, 0.0, at.y)
	_item_body(sink).add_child(slew)
	var turning := _new_sink(slew, level)
	var tip := boom_tip - Vector3(at.x, 0.0, at.y)
	var heading := Vector2(tip.x, tip.z).normalized()
	var side := Vector2(-heading.y, heading.x)
	var yaw := Basis(Vector3.UP, atan2(heading.x, heading.y))
	var cab := Vector3(side.x * 1.6, top + 1.9, side.y * 1.6)
	_box(turning, "yellow", cab, Vector3(2.4, 2.6, 2.4), yaw)
	_box(turning, "screen", cab + Vector3(heading.x, 0.3, heading.y) * 1.22, Vector3(1.8, 1.0, 0.05), yaw)
	_box(turning, "yellow", Vector3(-heading.x * 2.0, top + 1.2, -heading.y * 2.0), Vector3(2.6, 1.8, 2.6), yaw)
	var foot := Vector3(heading.x * 1.0, top + 1.0, heading.y * 1.0)
	# Chevalet (A) et haubans.
	var apex := Vector3(-heading.x * 0.5, top + 6.0, -heading.y * 0.5)
	for s: float in [-1.0, 1.0]:
		_beam(turning, "yellow", Vector3(side.x * s * 1.2, top + 0.6, side.y * s * 1.2), apex, 0.25)
	_beam(turning, "dark", apex, tip, 0.06)
	# Flèche : quatre membrures et treillis.
	var axis := (tip - foot).normalized()
	var across := Vector3(side.x, 0, side.y)
	var lift := across.cross(axis).normalized()
	if lift.y < 0.0:
		lift = -lift
	var chords: Array[Vector3] = [across * 0.7 + lift * 0.7, -across * 0.7 + lift * 0.7, -across * 0.7 - lift * 0.7, across * 0.7 - lift * 0.7]
	for chord in chords:
		_beam(turning, "yellow", foot + chord, tip + chord * 0.4, 0.14)
	var count := int(foot.distance_to(tip) / 2.5)
	for k in count:
		var t0 := float(k) / count
		var t1 := float(k + 1) / count
		for i in 4:
			var a := foot.lerp(tip, t0) + chords[i] * lerpf(1.0, 0.4, t0)
			var b := foot.lerp(tip, t1) + chords[(i + 1) % 4] * lerpf(1.0, 0.4, t1)
			_beam(turning, "yellow", a, b, 0.07)
	# Câble, crochet et charge : pendule accroché au bout de la flèche.
	var swing := Node3D.new()
	swing.name = "Swing"
	swing.position = tip
	slew.add_child(swing)
	var hanging := _new_sink(swing, level)
	var drop := tip.y - maxf(y - 6.0, PONTOON_Y + 4.0)
	_beam(hanging, "dark", Vector3.ZERO, Vector3(0, -drop, 0), 0.05)
	_box(hanging, "red", Vector3(0, -drop, 0), Vector3(0.6, 0.8, 0.4))
	if load:
		for corner: Vector3 in [Vector3(-0.9, 0, -0.7), Vector3(0.9, 0, -0.7), Vector3(0.9, 0, 0.7), Vector3(-0.9, 0, 0.7)]:
			_beam(hanging, "dark", Vector3(0, -drop - 0.4, 0), Vector3(0, -drop - 2.2, 0) + corner, 0.03)
		_box(hanging, "rust", Vector3(0, -drop - 2.3, 0), Vector3(2.0, 0.15, 1.6))
		for i in 6:
			var drum := Vector3(-0.6 + (i % 3) * 0.6, -drop - 2.2, -0.35 + (i / 3) * 0.7)
			_cyl(hanging, "blue", drum, drum + Vector3(0, 0.9, 0), 0.28, 10)
	_cranes.append({"slew": slew, "swing": swing, "phase": float(_cranes.size()) * 2.1})


## Monte-charge contre le bord du pont inférieur, sur le ponton : puits en
## treillis (solide : on n'y entre pas), cabine ouverte chargée de caisses
## qui monte et descend (`_animate_motion`).
func _build_lift() -> void:
	var sink := _item("GoodsLift", 0)
	var x0 := LIFT.position.x
	var x1 := LIFT.end.x
	var z0 := LIFT.position.y
	var z1 := LIFT.end.y
	var top := CELLAR_Y + 3.0
	for corner: Vector2 in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]:
		_beam(sink, "yellow", Vector3(corner.x, PONTOON_Y, corner.y), Vector3(corner.x, top, corner.y), 0.16)
	var h := PONTOON_Y + 2.0
	while h < top:
		for pair: Array in [[Vector2(x0, z0), Vector2(x1, z0)], [Vector2(x1, z0), Vector2(x1, z1)], [Vector2(x0, z1), Vector2(x1, z1)], [Vector2(x0, z0), Vector2(x0, z1)]]:
			var a: Vector2 = pair[0]
			var b: Vector2 = pair[1]
			_beam(sink, "yellow", Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), 0.08)
		h += 2.0
	_box(sink, "dark", Vector3(LIFT.get_center().x, top + 0.4, LIFT.get_center().y), Vector3(LIFT.size.x + 0.3, 0.8, LIFT.size.y + 0.3))
	_shape(_item_body(sink), Vector3(LIFT.get_center().x, (PONTOON_Y + top) * 0.5, LIFT.get_center().y), Vector3(LIFT.size.x, top - PONTOON_Y, LIFT.size.y))
	# Cabine mobile.
	_lift_cage = Node3D.new()
	_lift_cage.name = "LiftCage"
	_lift_cage.position = Vector3(LIFT.get_center().x, PONTOON_Y + 0.05, LIFT.get_center().y)
	_item_body(sink).add_child(_lift_cage)
	var cage := _new_sink(_lift_cage, 0)
	var w := LIFT.size.x - 0.4
	var d := LIFT.size.y - 0.4
	_box(cage, "grating", Vector3(0, 0.05, 0), Vector3(w, 0.1, d))
	for corner: Vector3 in [Vector3(-w, 0, -d), Vector3(w, 0, -d), Vector3(w, 0, d), Vector3(-w, 0, d)]:
		_beam(cage, "steel", corner * 0.5, corner * 0.5 + Vector3.UP * 2.4, 0.06)
	_box(cage, "steel", Vector3(0, 2.45, 0), Vector3(w, 0.08, d))
	_box(cage, "rust", Vector3(-0.5, 0.45, -0.3), Vector3(0.9, 0.7, 0.9))
	_box(cage, "rust", Vector3(0.6, 0.35, 0.4), Vector3(0.8, 0.5, 0.7))
	_box(cage, "green", Vector3(0.5, 0.9, 0.4), Vector3(0.6, 0.4, 0.6))


## Mouvements du décor : grues qui pivotent lentement, charge qui se
## balance, monte-charge qui va et vient.
func _animate_motion(delta: float) -> void:
	_motion_time += delta
	for crane in _cranes:
		var phase: float = crane["phase"]
		(crane["slew"] as Node3D).rotation.y = CRANE_SLEW * sin(TAU * _motion_time / CRANE_PERIOD + phase)
		var swing := crane["swing"] as Node3D
		swing.rotation.x = LOAD_SWING * sin(TAU * _motion_time / LOAD_PERIOD + phase)
		swing.rotation.z = LOAD_SWING * 0.6 * sin(TAU * _motion_time / (LOAD_PERIOD * 1.3) + phase)
	if _lift_cage:
		var cycle := 2.0 * (LIFT_TRAVEL + LIFT_WAIT)
		var t := fmod(_motion_time, cycle)
		var rise: float
		if t < LIFT_WAIT:
			rise = 0.0
		elif t < LIFT_WAIT + LIFT_TRAVEL:
			rise = smoothstep(0.0, 1.0, (t - LIFT_WAIT) / LIFT_TRAVEL)
		elif t < 2.0 * LIFT_WAIT + LIFT_TRAVEL:
			rise = 1.0
		else:
			rise = 1.0 - smoothstep(0.0, 1.0, (t - 2.0 * LIFT_WAIT - LIFT_TRAVEL) / LIFT_TRAVEL)
		_lift_cage.position.y = lerpf(PONTOON_Y + 0.05, CELLAR_Y + 0.05, rise)


## Hauteur (repère) du plancher de la cabine du monte-charge.
func lift_height() -> float:
	return _lift_cage.position.y if _lift_cage else PONTOON_Y


func _build_lifeboats() -> void:
	for x: float in [-26.0, -16.0, -6.0]:
		_lifeboat(x, DECK.position.y, -1.0)


## Canot de sauvetage pendu à ses bossoirs, au bord `edge_z` d'un pont
## principal, côté `out` (+1 sud, -1 nord).
func _lifeboat(x: float, edge_z: float, out: float) -> void:
	var sink := _decor[2]
	var z := edge_z + out * 2.0
	var y := MAIN_Y - 2.0
	_cyl(sink, "orange", Vector3(x - 3.2, y, z), Vector3(x + 3.2, y, z), 1.25, 14)
	_box(sink, "orange", Vector3(x, y - 0.6, z), Vector3(6.8, 1.2, 2.3))
	_box(sink, "white", Vector3(x - 1.5, y + 1.25, z), Vector3(1.6, 0.6, 1.4))
	_box(sink, "dark", Vector3(x, y - 0.1, z - out * 1.26), Vector3(4.0, 0.4, 0.04))
	for s: float in [-2.6, 2.6]:
		_beam(sink, "steel", Vector3(x + s, MAIN_Y, edge_z - out * 0.2), Vector3(x + s, MAIN_Y + 2.2, edge_z + out * 1.0), 0.3)
		_beam(sink, "steel", Vector3(x + s, MAIN_Y + 2.2, edge_z + out * 1.0), Vector3(x + s, MAIN_Y + 2.2, edge_z + out * 2.4), 0.3)
		_beam(sink, "dark", Vector3(x + s, MAIN_Y + 2.2, z), Vector3(x + s, y + 1.2, z), 0.04)


# --- Éclairage ------------------------------------------------------------------

## Lumière de `level` en `at` (sans ombre, pour rester léger).
func _lamp(level: int, at: Vector3, energy: float, reach: float, color: Color = Color(1.0, 0.86, 0.62)) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = at
	_decor_node(level).add_child(light)
	_lamp_lights.append(light)


func _build_lamps() -> void:
	var ceiling := MAIN_Y - SLAB - GIRDER - 0.4
	for x: float in [-24.0, 0.0, 24.0]:
		for z: float in [-12.0, 12.0]:
			_lamp(1, Vector3(x, ceiling, z), 1.6, 15.0)
	for at: Vector2 in [Vector2(1, 43), Vector2(47, 43)]:
		_lamp(0, Vector3(at.x, PONTOON_Y + 4.6, at.y), 2.0, 16.0)
	_lamp(0, Vector3(6.0, 6.0, 26.0), 1.2, 10.0)
	for at: Vector2 in [Vector2(31.5, 23.5), Vector2(31.5, -23.5), Vector2(4.5, 23.5)]:
		_lamp(2, Vector3(at.x - signf(at.x) * 1.5, MAIN_Y + 5.6, at.y - signf(at.y) * 1.5), 2.4, 22.0)
	var hall := UPPER_Y - SLAB - GIRDER - 0.4
	for z: float in [-12.0, 10.0]:
		_lamp(2, Vector3(-16.0, hall, z), 1.4, 14.0)
	var y := UPPER_Y
	for at: Vector2 in [Vector2(-30.5, -22.5), Vector2(2.5, 22.5), Vector2(2.5, -6.0)]:
		_beam(_decor[3], "steel", Vector3(at.x, y, at.y), Vector3(at.x, y + 4.5, at.y), 0.14)
		_box(_decor[3], "lamp", Vector3(at.x, y + 4.5, at.y), Vector3(0.5, 0.25, 0.5))
		_lamp(3, Vector3(at.x, y + 4.2, at.y), 1.8, 16.0)
	if annex:
		for x: float in [74.0, 94.0]:
			for z: float in [-8.0, 8.0]:
				_lamp(1, Vector3(x, ceiling, z), 1.4, 14.0)
		for at: Vector2 in [Vector2(109.3, -7.3), Vector2(109.3, 9.3)]:
			_lamp(0, Vector3(at.x, PONTOON_Y + 4.6, at.y), 1.6, 14.0)
		for at: Vector2 in [Vector2(67.0, -17.0), Vector2(101.0, -17.0), Vector2(101.0, 17.0), Vector2(67.0, 17.0)]:
			_beam(_decor[2], "steel", Vector3(at.x, MAIN_Y, at.y), Vector3(at.x, MAIN_Y + 4.5, at.y), 0.14)
			_box(_decor[2], "lamp", Vector3(at.x, MAIN_Y + 4.5, at.y), Vector3(0.5, 0.25, 0.5))
			_lamp(2, Vector3(at.x, MAIN_Y + 4.2, at.y), 1.8, 16.0)
		for x: float in [42.0, 56.0]:
			_lamp(2, Vector3(x, MAIN_Y + 2.6, 0.0), 1.0, 9.0)
	# Balisage de l'hélipont.
	_lamp(4, Vector3(HELI.get_center().x, HELI_Y + 1.5, HELI.get_center().y), 1.0, 14.0, Color(0.6, 1.0, 0.7))


# --- Tuyauterie et modules ------------------------------------------------------

func _build_pipework() -> void:
	# Nappes de tuyaux sous les plafonds (au-dessus des têtes).
	var colors: Array[String] = ["pipe", "green", "blue", "pipe", "red", "steel"]
	for level in [1, 2]:
		var ceiling: float = (MAIN_Y if level == 1 else UPPER_Y) - SLAB - GIRDER - 0.45
		var x0 := -31.0
		var x1 := 31.0 if level == 1 else 3.0
		for k in colors.size():
			var z := -20.0 + k * 0.7
			_cyl(_decor[level], colors[k], Vector3(x0, ceiling, z), Vector3(x1, ceiling, z), 0.16 + (k % 2) * 0.08, 8, false)
			_cyl(_decor[level], colors[(k + 2) % colors.size()], Vector3(x0, ceiling - 0.15, 16.0 + k * 0.7), Vector3(x1, ceiling - 0.15, 16.0 + k * 0.7), 0.14 + (k % 3) * 0.05, 8, false)
		var x := x0 + 3.0
		while x < x1:
			for z: float in [-17.0, 19.5]:
				_beam(_decor[level], "steel", Vector3(x, ceiling + 0.45, z), Vector3(x, ceiling - 0.4, z), 0.1)
				_box(_decor[level], "steel", Vector3(x, ceiling - 0.4, z), Vector3(0.12, 0.08, 4.6))
			x += 6.0
	# Colonnes montantes le long des poteaux, du pont inférieur au supérieur.
	for at: Vector2 in [Vector2(-11.0, -22.6), Vector2(11.0, -22.6), Vector2(-11.0, 22.6), Vector2(-30.6, -8.0)]:
		for k in 3:
			var p := Vector3(at.x + 0.6 + k * 0.45, 0.0, at.y)
			_cyl(_decor[1], colors[k + 1], Vector3(p.x, CELLAR_Y, p.z), Vector3(p.x, MAIN_Y - SLAB, p.z), 0.15, 8, false)
			if at.x < 4.0:
				_cyl(_decor[2], colors[k + 1], Vector3(p.x, MAIN_Y, p.z), Vector3(p.x, UPPER_Y - SLAB, p.z), 0.15, 8, false)
	# Pont inférieur : séparateurs verticaux, skid d'injection, manifold.
	var y := CELLAR_Y
	var scrubbers := _item("Scrubbers", 1)
	for at: Vector2 in [Vector2(-10.0, -16.0), Vector2(-6.5, -16.0)]:
		_cyl(scrubbers, "white", Vector3(at.x, y + 0.6, at.y), Vector3(at.x, y + 5.6, at.y), 1.2, 16)
		_cyl(scrubbers, "steel", Vector3(at.x, y + 5.6, at.y), Vector3(at.x, y + 6.0, at.y), 0.9, 16)
		for leg: Vector2 in [Vector2(0.8, 0.8), Vector2(-0.8, 0.8), Vector2(0.8, -0.8), Vector2(-0.8, -0.8)]:
			_beam(scrubbers, "steel", Vector3(at.x + leg.x, y, at.y + leg.y), Vector3(at.x + leg.x, y + 0.8, at.y + leg.y), 0.18)
		_beam(scrubbers, "yellow", Vector3(at.x + 1.3, y, at.y), Vector3(at.x + 1.3, y + 5.8, at.y), 0.06)
		_shape(_item_body(scrubbers), Vector3(at.x, y + 3.0, at.y), Vector3(2.5, 6.0, 2.5))
	_cyl(scrubbers, "pipe", Vector3(-10.0, y + 4.8, -16.0), Vector3(-6.5, y + 4.8, -16.0), 0.2, 8, false)
	var skid := _item("InjectionSkid", 1)
	_solid_box(skid, "dark", Vector3(-12.0, y + 0.15, 7.0), Vector3(5.0, 0.3, 2.6))
	for k in 4:
		var x := -13.8 + k * 1.2
		_cyl(skid, "blue" if k % 2 == 0 else "white", Vector3(x, y + 0.3, 7.0), Vector3(x, y + 2.1, 7.0), 0.45, 12)
	_cyl(skid, "pipe", Vector3(-14.4, y + 2.4, 6.2), Vector3(-9.6, y + 2.4, 6.2), 0.08, 6, false)
	_shape(_item_body(skid), Vector3(-12.0, y + 1.1, 7.0), Vector3(5.0, 2.2, 2.6))
	var manifold := _item("Manifold", 1)
	_solid_box(manifold, "dark", Vector3(14.0, y + 0.15, 8.0), Vector3(4.4, 0.3, 2.4))
	for k in 3:
		var z := 7.2 + k * 0.8
		_cyl(manifold, "red", Vector3(12.0, y + 0.9, z), Vector3(16.0, y + 0.9, z), 0.22, 10)
		for x: float in [12.8, 14.0, 15.2]:
			_cyl(manifold, "yellow", Vector3(x, y + 1.1, z), Vector3(x, y + 1.55, z), 0.07, 6)
			_cyl(manifold, "yellow", Vector3(x - 0.22, y + 1.55, z), Vector3(x + 0.22, y + 1.55, z), 0.18, 10)
	_shape(_item_body(manifold), Vector3(14.0, y + 0.8, 8.0), Vector3(4.4, 1.6, 2.4))
	# Pont principal : module de déshydratation au glycol, colonne de
	# régénération, traiteur vertical, bardage pare-vent à l'ouest.
	y = MAIN_Y
	var glycol := _item("GlycolModule", 2)
	_solid_box(glycol, "white", Vector3(-22.0, y + 2.0, 16.0), Vector3(8.0, 4.0, 5.0))
	for k in 7:
		_box(glycol, "steel", Vector3(-25.4 + k * 1.15, y + 2.0, 13.48), Vector3(0.12, 4.0, 0.05))
	_box(glycol, "blue", Vector3(-22.0, y + 4.05, 16.0), Vector3(8.2, 0.1, 5.2))
	_cyl(glycol, "steel", Vector3(-19.0, y + 4.0, 17.5), Vector3(-19.0, UPPER_Y - SLAB - GIRDER, 17.5), 0.6, 12)
	_beam(glycol, "yellow", Vector3(-26.1, y, 14.0), Vector3(-26.1, y + 4.0, 14.0), 0.08)
	var treater := _item("Treater", 2)
	_cyl(treater, "green", Vector3(19.0, y + 0.5, 9.0), Vector3(19.0, y + 7.5, 9.0), 1.3, 16)
	_cyl(treater, "steel", Vector3(19.0, y, 9.0), Vector3(19.0, y + 0.5, 9.0), 1.5, 16)
	_cyl(treater, "steel", Vector3(19.0, y + 7.5, 9.0), Vector3(19.0, y + 8.0, 9.0), 0.8, 12)
	for h: float in [2.5, 5.0, 7.0]:
		_box(treater, "grating", Vector3(19.0, y + h, 10.6), Vector3(2.4, 0.08, 0.8))
	_beam(treater, "yellow", Vector3(20.3, y, 9.0), Vector3(20.3, y + 7.6, 9.0), 0.07)
	_cyl(treater, "pipe", Vector3(19.0, y + 6.5, 7.7), Vector3(19.0, y + 6.5, 4.0), 0.2, 8, false)
	_shape(_item_body(treater), Vector3(19.0, y + 4.0, 9.0), Vector3(3.0, 8.0, 3.0))
	var cladding := _item("WindWall", 2)
	var wall_top := UPPER_Y - SLAB - GIRDER
	_solid_box(cladding, "steel", Vector3(-31.85, (y + wall_top) * 0.5, -15.0), Vector3(0.2, wall_top - y, 17.0))
	for k in 18:
		_box(cladding, "dark", Vector3(-31.72, (y + wall_top) * 0.5, -23.0 + k * 0.95), Vector3(0.06, wall_top - y, 0.12))
	# Pont supérieur : chemins de câbles et tuyaux vers les locaux.
	y = UPPER_Y
	for k in 3:
		_cyl(_decor[3], colors[k + 2], Vector3(-6.5, y + 2.4 + k * 0.3, -9.5), Vector3(-6.5, y + 2.4 + k * 0.3, 8.0), 0.12, 8, false)
	for z: float in [-8.0, -2.0, 4.0]:
		_beam(_decor[3], "steel", Vector3(-6.5, y, z), Vector3(-6.5, y + 3.2, z), 0.12)


# --- Pont supérieur et hélipont ---------------------------------------------------

func _build_upper() -> void:
	var y := UPPER_Y
	var windows_ctrl: Array[Vector2] = [Vector2(2, -4.0), Vector2(2, 0.0), Vector2(2, 4.0), Vector2(0, -4.5), Vector2(0, 4.5), Vector2(1, -2.5), Vector2(1, 2.5), Vector2(3, 0.0)]
	var doors_ctrl: Array[Vector3] = [Vector3(0, 0, 0)]
	control_room = _building("ControlRoom", Vector3(-14.0, y, -16.0), Vector2(14.0, 10.0), doors_ctrl, windows_ctrl)
	var windows_radio: Array[Vector2] = [Vector2(0, 0.0), Vector2(2, -2.0), Vector2(2, 2.0)]
	var doors_radio: Array[Vector3] = [Vector3(1, 0, 0)]
	radio_room = _building("RadioRoom", Vector3(-20.0, y, 12.0), Vector2(10.0, 8.0), doors_radio, windows_radio)
	# Pupitres de la salle de contrôle, face aux baies nord.
	var desks := _item("ControlDesks", 3)
	_solid_box(desks, "dark", Vector3(-14.0, y + 0.45, -19.6), Vector3(10.0, 0.9, 1.0))
	for k in 6:
		_box(desks, "screen", Vector3(-18.2 + k * 1.7, y + 1.25, -19.85), Vector3(1.3, 0.7, 0.05), Basis(Vector3.RIGHT, -0.25))
	_solid_box(desks, "dark", Vector3(-14.0, y + 0.4, -15.0), Vector3(3.0, 0.8, 1.4))
	_box(desks, "screen", Vector3(-14.0, y + 0.82, -15.0), Vector3(2.4, 0.03, 1.0))
	_build_valve_panel()
	# Local radio : baies et poste.
	var radio := _item("RadioRacks", 3)
	_solid_box(radio, "dark", Vector3(-23.5, y + 1.0, 12.0), Vector3(0.8, 2.0, 4.0))
	for k in 3:
		_box(radio, "screen", Vector3(-23.08, y + 1.2 + k * 0.4, 12.0), Vector3(0.04, 0.2, 3.0))
	# Cheminées des turbines.
	var stacks := _item("TurbineStacks", 3)
	for z: float in [-5.0, 1.0]:
		_cyl(stacks, "steel", Vector3(-4.0, y, z), Vector3(-4.0, y + 9.0, z), 1.1, 14)
		_cyl(stacks, "black", Vector3(-4.0, y + 9.0, z), Vector3(-4.0, y + 10.0, z), 1.15, 14)
		_box(stacks, "dark", Vector3(-4.0, y + 0.6, z), Vector3(3.0, 1.2, 3.0))
		_shape(_item_body(stacks), Vector3(-4.0, y + 1.5, z), Vector3(3.0, 3.0, 3.0))
	# Groupes de ventilation.
	var hvac := _item("Hvac", 3)
	for z: float in [-2.0, 3.0]:
		_solid_box(hvac, "white", Vector3(-24.0, y + 1.0, z), Vector3(3.0, 2.0, 2.4))
		_cyl(hvac, "dark", Vector3(-24.0, y + 2.0, z), Vector3(-24.0, y + 2.1, z), 0.9, 12)
	# Mât d'antennes en treillis, paraboles.
	var mast := _item("Mast", 3)
	var mast_at := Vector2(0.0, -14.0)
	for corner: Vector2 in [Vector2(-0.6, -0.6), Vector2(0.6, -0.6), Vector2(0.6, 0.6), Vector2(-0.6, 0.6)]:
		_beam(mast, "white", Vector3(mast_at.x + corner.x, y, mast_at.y + corner.y), Vector3(mast_at.x + corner.x * 0.3, y + 14.0, mast_at.y + corner.y * 0.3), 0.1)
	for k in 7:
		var h := y + 1.0 + k * 2.0
		var s := lerpf(0.6, 0.3, (h - y) / 14.0)
		_box(mast, "white", Vector3(mast_at.x, h, mast_at.y), Vector3(s * 2.0, 0.06, s * 2.0))
	_beam(mast, "white", Vector3(mast_at.x, y + 14.0, mast_at.y), Vector3(mast_at.x, y + 18.0, mast_at.y), 0.06)
	_box(mast, "red", Vector3(mast_at.x, y + 18.1, mast_at.y), Vector3(0.3, 0.3, 0.3))
	_shape(_item_body(mast), Vector3(mast_at.x, y + 1.0, mast_at.y), Vector3(1.4, 2.0, 1.4))
	for at: Vector3 in [Vector3(-22.0, y + 3.6, 14.5), Vector3(-17.0, y + 3.6, 14.5)]:
		_cyl(_decor[3], "white", at, at + Vector3(0.0, 0.5, 0.7), 1.0, 14)
		_beam(_decor[3], "steel", at - Vector3(0, 0.5, 0), at, 0.1)
	# Chemins de câbles vers la salle de contrôle.
	_box(_decor[3], "dark", Vector3(-4.0, y + 2.8, -11.5), Vector3(0.6, 0.08, 6.0))


func _building(building_name: String, at: Vector3, size: Vector2, doors: Array[Vector3], windows: Array[Vector2], level: int = 3) -> Building:
	var building := Building.new()
	building.name = building_name
	building.size = size
	building.wall_height = 3.2
	building.doors = doors
	building.windows = windows
	building.wall_color = Color(0.8, 0.81, 0.79)
	building.wall_texture = ""
	building.roof_color = Color(0.34, 0.36, 0.37)
	building.floor_color = Color(0.36, 0.38, 0.38)
	building.position = at
	add_child(building)
	(_level_nodes[level] as Array).append(building)
	for child in building.find_children("*", "CollisionObject3D", true, false):
		child.set_meta(LEVEL_META, level)
		child.set_meta(RIG_META, self)
	return building


func _build_helideck() -> void:
	var sink := _decor[4]
	var body := _body("Helideck", 4, LAYER_FLOOR)
	var center := Vector3(HELI.get_center().x, HELI_Y - SLAB * 0.5, HELI.get_center().y)
	_shape(body, center, Vector3(HELI.size.x, SLAB, HELI.size.y))
	_box(sink, "heli", center, Vector3(HELI.size.x, SLAB, HELI.size.y))
	var mid := Vector3(center.x, HELI_Y + 0.01, center.z)
	# Cercle jaune, H blanc, bordure.
	var segments := 28
	for k in segments:
		var a0 := TAU * k / segments
		var a1 := TAU * (k + 1) / segments
		_beam(sink, "yellow", mid + Vector3(cos(a0), 0, sin(a0)) * 7.0, mid + Vector3(cos(a1), 0, sin(a1)) * 7.0, 0.5)
	_box(sink, "white", mid + Vector3(-1.6, 0, 0), Vector3(0.6, 0.02, 4.6))
	_box(sink, "white", mid + Vector3(1.6, 0, 0), Vector3(0.6, 0.02, 4.6))
	_box(sink, "white", mid, Vector3(3.2, 0.02, 0.6))
	for edge: Array in [[HELI.position, Vector2(HELI.end.x, HELI.position.y)], [Vector2(HELI.position.x, HELI.end.y), HELI.end], [HELI.position, Vector2(HELI.position.x, HELI.end.y)], [Vector2(HELI.end.x, HELI.position.y), HELI.end]]:
		var a: Vector2 = edge[0]
		var b: Vector2 = edge[1]
		var inward := (HELI.get_center() - (a + b) * 0.5).normalized()
		var sa := a + inward * 0.4
		var sb := b + inward * 0.4
		_beam(sink, "white", Vector3(sa.x, HELI_Y + 0.01, sa.y), Vector3(sb.x, HELI_Y + 0.01, sb.y), 0.3)
		# Filet de sécurité incliné, sauf à l'arrivée de l'escalier.
		var outward := -inward
		var count := ceili(a.distance_to(b) / 2.0)
		for k in count:
			var p0 := a.lerp(b, float(k) / count)
			var p1 := a.lerp(b, float(k + 1) / count)
			if _in_gap(4, (p0 + p1) * 0.5):
				continue
			var m := (p0 + p1) * 0.5 + outward * 0.75
			_box(sink, "dark", Vector3(m.x, HELI_Y - 0.1, m.y), Vector3(1.5, 0.03, p0.distance_to(p1)), Basis(Vector3.UP, atan2(p1.x - p0.x, p1.y - p0.y)))
			_box(sink, "beacon", Vector3(p0.x + outward.x * 0.2, HELI_Y + 0.08, p0.y + outward.y * 0.2), Vector3(0.18, 0.12, 0.18))
	# Jambes de force jusqu'au pont principal.
	for z: float in [HELI.position.y + 0.5, HELI.end.y - 0.5, 0.0]:
		_beam(sink, "steel", Vector3(HELI.position.x + 0.5, HELI_Y - SLAB - 0.2, z), Vector3(DECK.position.x, MAIN_Y - 0.5, z), 0.5)
		_beam(sink, "steel", Vector3(HELI.position.x + 11.0, HELI_Y - SLAB - 0.2, z), Vector3(DECK.position.x, UPPER_Y - SLAB - GIRDER, z), 0.4)
		_beam(sink, "steel", Vector3(HELI.position.x + 0.5, HELI_Y - SLAB - 0.3, z), Vector3(HELI.end.x, HELI_Y - SLAB - 0.3, z), 0.6)
	# Manche à air.
	var pole := Vector3(HELI.position.x + 1.0, HELI_Y, HELI.end.y - 1.0)
	_beam(sink, "white", pole, pole + Vector3.UP * 4.0, 0.08)
	_cone(sink, "orange", pole + Vector3(0.2, 4.0, 0), pole + Vector3(2.6, 3.7, 0.4), 0.4)


# --- Coupe et objectifs ----------------------------------------------------------

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		var level := _wanted_cut()
		if level != cut_level:
			cut_level = level
			_settled = false
		_update_content()
		_update_hangar()
		_watch_switchboard()
		_check_command_room()
		_check_camera_desk()
		_check_objectives()
		_check_valve()
	_animate_motion(delta)
	_flare_heat(delta)
	if radio_jam_left > 0.0:
		radio_jam_left = maxf(radio_jam_left - delta, 0.0)
		if radio_jam_left <= 0.0:
			_end_jam()
	if power_left > 0.0:
		power_left = maxf(power_left - delta, 0.0)
		if power_left <= 0.0:
			_apply_power(true)
			EventBus.radio_message.emit("Radio ennemie : « Groupe de secours en route, le courant revient. »")
	if alarm:
		_update_alarm(delta)
	if evacuation_left >= 0.0 and not is_blown:
		evacuation_left = maxf(evacuation_left - delta, 0.0)
		_update_evacuation_label()
		if evacuation_left <= 0.0:
			blow_up()
	if not _settled:
		_update_fades(delta)


## Garde de la plateforme en alerte, ou null.
func _alerted_guard() -> Enemy:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy and not enemy.is_dead and enemy.state == Enemy.State.ALERT:
			var local := to_local(enemy.global_position)
			if ZONE.has_point(Vector2(local.x, local.z)):
				return enemy
	return null


func _update_alarm(delta: float) -> void:
	if _siren_left > 0.0:
		_siren_left -= delta
		_siren_next -= delta
		if _siren_next <= 0.0:
			_siren_next = SIREN_PERIOD
			for speaker in SPEAKERS:
				Sfx.play_at(&"siren", to_global(speaker), 4.0, 0.0)
	if alarm_raised:
		return
	if _alarm_left < 0.0:
		if _alerted_guard():
			_alarm_left = ALARM_DELAY
		return
	_alarm_left -= delta
	if _alarm_left > 0.0:
		return
	var guard := _alerted_guard()
	# Salle de contrôle prise, ou plus personne en alerte : pas de sirène.
	if guard == null or control_objective_done():
		_alarm_left = -1.0
		return
	raise_general_alarm(guard.global_position)


## Vrai une fois la salle de contrôle prise (un opérateur dedans, sans
## ennemi debout).
func control_objective_done() -> bool:
	return _control_taken


## Sirène, toute la garnison accourt vers `at`, renforts en route.
func raise_general_alarm(at: Vector3) -> void:
	if alarm_raised:
		return
	alarm_raised = true
	_siren_left = SIREN_TIME
	_siren_next = 0.0
	Searchlight.raise_alarm(get_tree(), at, ZONE.size.length())
	var marker := Node3D.new()
	add_child(marker)
	marker.global_position = at
	for group in reinforcements:
		if is_instance_valid(group):
			group.trigger(marker)
	EventBus.radio_message.emit("Radio ennemie : « Alerte générale sur la plateforme ! Tout le monde à son poste ! »")
	if radio_jam_left > 0.0 and radio_call and not _radio_taken and not command_taken:
		EventBus.radio_message.emit("Radio ennemie : « Plateforme attaquée, demandons ren… » (brouillé)")
	elif radio_call and not _radio_taken and not command_taken:
		radio_call.trigger(marker)
		EventBus.radio_message.emit("Radio ennemie : « Plateforme attaquée, demandons renforts par hélicoptère ! »")
	marker.queue_free()


## Souffle d'une explosion (`Explosion`) : embrase les sites de sabotage
## tout près.
func blast(at: Vector3, radius: float) -> void:
	_blast_generators(at, radius)
	if sabotage_objective == &"" or is_blown:
		return
	var local := to_local(at)
	for i in SABOTAGE_SITES.size():
		if sabotaged.has(i):
			continue
		var site: Array = SABOTAGE_SITES[i]
		var center: Vector3 = site[0]
		var half: Vector2 = site[1]
		var dx := maxf(absf(local.x - center.x) - half.x, 0.0)
		var dz := maxf(absf(local.z - center.z) - half.y, 0.0)
		if Vector2(dx, dz).length() <= radius * 0.6 and absf(local.y - center.y) < 4.0:
			sabotage_site(i)


## Embrase le site `index` ; tous en feu : objectif et évacuation.
func sabotage_site(index: int) -> void:
	if sabotaged.has(index):
		return
	sabotaged.append(index)
	var site: Array = SABOTAGE_SITES[index]
	_build_fire(site[0], site[1])
	EventBus.radio_message.emit("Charge : %s sont en feu." % site[2])
	if sabotaged.size() == SABOTAGE_SITES.size():
		EventBus.objective_completed.emit(sabotage_objective)
		_start_evacuation(EVACUATION_TIME)
		EventBus.radio_message.emit("PC : « La plateforme va sauter. Évacuez, vous avez trois minutes ! »")


func _start_evacuation(seconds: float) -> void:
	evacuation_left = seconds
	if _evac_layer == null:
		_evac_layer = CanvasLayer.new()
		_evac_layer.layer = 5
		add_child(_evac_layer)
		_evac_label = Label.new()
		_evac_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_evac_label.offset_top = 92.0
		_evac_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_evac_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_evac_label.add_theme_font_size_override(&"font_size", 26)
		_evac_label.add_theme_constant_override(&"outline_size", 8)
		_evac_label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
		_evac_label.add_theme_color_override(&"font_color", Color(1.0, 0.45, 0.2))
		_evac_layer.add_child(_evac_label)
	_update_evacuation_label()


func _update_evacuation_label() -> void:
	if _evac_label == null:
		return
	_evac_label.visible = not is_blown
	var seconds := ceili(evacuation_left)
	_evac_label.text = "Explosion de la plateforme dans %d:%02d" % [seconds / 60, seconds % 60]


## La plateforme saute : explosions en chaîne ; opérateurs, gardes et
## otages encore dessus (hors appareil en vol) tués.
func blow_up() -> void:
	if is_blown:
		return
	is_blown = true
	_update_evacuation_label()
	var parent := get_parent()
	for point in FINAL_BLASTS:
		Explosion.detonate(parent, to_global(point), 9.0, 300.0, 120.0)
	for group: StringName in [&"commandos", &"enemies", &"vips"]:
		for node in get_tree().get_nodes_in_group(group):
			var unit := node as Node3D
			if unit == null or not on_rig(unit.global_position):
				continue
			var operator := unit as Commando
			if operator and (operator.is_dead or operator.is_evacuated or operator.airborne_in):
				continue
			var health := unit.get(&"health") as HealthComponent
			if health and health.health > 0.0:
				health.take_damage(health.health + 1.0)
	for i in SABOTAGE_SITES.size():
		if not sabotaged.has(i):
			sabotage_site(i)


## Vrai si `point` est sur la plateforme (emprise, du ponton au derrick).
func on_rig(point: Vector3) -> bool:
	var local := to_local(point)
	return _in_zone(local) and local.y > PONTOON_Y - 1.0 and local.y < 60.0


## Incendie d'un site : flammes et lumière vacillante.
func _build_fire(center: Vector3, half: Vector2) -> void:
	var fire := Node3D.new()
	fire.name = "Fire%d" % get_children().filter(func(child: Node) -> bool: return child.name.begins_with("Fire")).size()
	add_child(fire)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(center.x * 31.0 + center.z * 7.0)
	for k in 7:
		var base := center + Vector3(rng.randf_range(-half.x, half.x) * 0.7, 0.1, rng.randf_range(-half.y, half.y) * 0.7)
		var tip := base + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(3.0, 6.5), rng.randf_range(-0.8, 0.8))
		var radius := rng.randf_range(0.8, 1.6)
		var basis := _axis_basis(tip - base)
		for i in 10:
			var d0 := basis.x * cos(TAU * i / 10.0) + basis.z * sin(TAU * i / 10.0)
			var d1 := basis.x * cos(TAU * (i + 1) / 10.0) + basis.z * sin(TAU * (i + 1) / 10.0)
			_tri(st, base + d0 * radius, base + d1 * radius, tip, (d0 + d1).normalized())
	var mesh := MeshInstance3D.new()
	mesh.name = "Flames"
	mesh.mesh = st.commit()
	mesh.material_override = _materials["flame"]
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire.add_child(mesh)
	var light := OmniLight3D.new()
	light.name = "FireLight"
	light.light_color = Color(1.0, 0.5, 0.15)
	light.light_energy = 4.0
	light.omni_range = 18.0
	light.position = center + Vector3.UP * 3.0
	fire.add_child(light)
	var tween := light.create_tween().set_loops()
	tween.tween_property(light, "light_energy", 2.6, 0.17)
	tween.tween_property(light, "light_energy", 4.4, 0.23)


func save_state() -> Dictionary:
	return {"flare": flare_lit, "valve_objective": valve_objective, "sabotaged": sabotaged.duplicate(), "evacuation": evacuation_left, "blown": is_blown,
		"landing": landing_objective, "control": control_objective, "taken": _control_taken, "radio": _radio_taken, "alarm": alarm_raised, "alarm_left": _alarm_left, "siren": _siren_left,
		"power_left": power_left, "command": command_taken, "cameras_cut": cameras_cut,
		"radio_jam": radio_jam_left, "jam_at": _jam_box.global_position if _jam_box else Vector3.ZERO}


func load_state(data: Dictionary) -> void:
	landing_objective = StringName(data.get("landing", landing_objective))
	control_objective = StringName(data.get("control", control_objective))
	_control_taken = data.get("taken", _control_taken)
	_radio_taken = data.get("radio", _radio_taken)
	valve_objective = StringName(data.get("valve_objective", valve_objective))
	if not data.get("flare", true):
		close_valve(false)
	for index: int in data.get("sabotaged", []):
		if not sabotaged.has(index):
			sabotaged.append(index)
			var site: Array = SABOTAGE_SITES[index]
			_build_fire(site[0], site[1])
	is_blown = data.get("blown", is_blown)
	var evacuation: float = data.get("evacuation", -1.0)
	if evacuation >= 0.0:
		_start_evacuation(evacuation)
	alarm_raised = data.get("alarm", alarm_raised)
	_alarm_left = data.get("alarm_left", _alarm_left)
	_siren_left = data.get("siren", _siren_left)
	power_left = data.get("power_left", 0.0)
	command_taken = data.get("command", command_taken)
	cameras_cut = data.get("cameras_cut", cameras_cut)
	radio_jam_left = data.get("radio_jam", 0.0)
	if _jam_box:
		_jam_box.queue_free()
		_jam_box = null
	if radio_jam_left > 0.0:
		_place_jam_box(data.get("jam_at", Vector3.ZERO))
	_apply_power(power_left <= 0.0)


## Niveau à afficher en coupe : le plus bas pont couvert où se trouve un
## opérateur, borné par le niveau de vue choisi ; -1 : aucun.
func _wanted_cut() -> int:
	# Vue subjective : le complexe reste entier.
	if OcclusionFader.first_person:
		return -1
	var level := -1
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		var at := level_of(unit.global_position + Vector3.UP * 0.3)
		if at >= 1 and at <= 2 and (level < 0 or at < level):
			level = at
	if Roof.view_level >= 0:
		var view := mini(Roof.view_level + 1, 3)
		level = view if level < 0 else mini(level, view)
	return level


func _update_content() -> void:
	var still: Array[Node3D] = []
	if cut_level >= 0:
		for group in CONTENT_GROUPS:
			for node in get_tree().get_nodes_in_group(group):
				var item := node as Node3D
				if item and is_hidden_level(level_of(item.global_position + Vector3.UP * 0.3)):
					item.visible = false
					still.append(item)
	for item in _hidden_content:
		if is_instance_valid(item) and not still.has(item):
			item.visible = true
	_hidden_content = still


func _update_fades(delta: float) -> void:
	var settled := true
	for level in CUT_LEVELS:
		var goal := 1.0 if is_hidden_level(level) else 0.0
		var fade := _fades[level]
		if is_equal_approx(fade, goal):
			continue
		fade = move_toward(fade, goal, delta / FADE_TIME)
		_fades[level] = fade
		for mesh: MeshInstance3D in _level_meshes[level]:
			MeshFade.apply(mesh, fade)
			mesh.visible = fade < 0.999
		for node: Node3D in _level_nodes[level]:
			node.visible = fade < 0.5
		if not is_equal_approx(fade, goal):
			settled = false
	_settled = settled


func _check_objectives() -> void:
	if landing_objective == &"" and _control_taken and _radio_taken:
		return
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		var local := to_local(unit.global_position)
		var flat := Vector2(local.x, local.z)
		var landed := PONTOON.has_point(flat) or annex and ANNEX_LANDING.has_point(flat)
		if landing_objective != &"" and landed and local.y < PONTOON_Y + 1.5:
			EventBus.objective_completed.emit(landing_objective)
			EventBus.radio_message.emit("%s : « Sur le ponton. On monte. »" % unit.display_name)
			landing_objective = &""
		if not _control_taken and control_room and control_room.contains(unit.global_position + Vector3.UP * 0.3) and not _enemy_in(control_room):
			_control_taken = true
			if control_objective != &"":
				EventBus.objective_completed.emit(control_objective)
				EventBus.radio_message.emit("%s : « Salle de contrôle prise. La plateforme est à nous. »" % unit.display_name)
				control_objective = &""
		if not _radio_taken and radio_room and radio_room.contains(unit.global_position + Vector3.UP * 0.3) and not _enemy_in(radio_room):
			_radio_taken = true
			if radio_call and radio_call.is_counting():
				radio_call.cancel()
				EventBus.radio_message.emit("%s : « Local radio pris, l'appel est coupé. Pas de renforts. »" % unit.display_name)


func _enemy_in(building: Building) -> bool:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy and not enemy.is_dead and building.contains(enemy.global_position + Vector3.UP * 0.3):
			return true
	return false


# --- Annexe ---------------------------------------------------------------------

## Annexe à l'est : jambes, appontement, ponts, poteaux, passerelle,
## équipements, quartiers d'habitation et cantine.
func _build_annex() -> void:
	_build_legs(ANNEX_LEGS, "Annex")
	_build_annex_landing()
	_build_deck(1, ANNEX, CELLAR_Y, "AnnexCellarDeck")
	(get_node(^"AnnexCellarDeck") as Node).set_meta(GrapnelRope.HEIGHT_META, CELLAR_Y - PONTOON_Y + 0.5)
	_build_deck(2, ANNEX, MAIN_Y, "AnnexMainDeck")
	var columns := _body("AnnexColumns", 1, LAYER_SOLID)
	for x: float in [ANNEX.position.x + 0.6, ANNEX.get_center().x, ANNEX.end.x - 0.6]:
		for z: float in [ANNEX.position.y + 0.6, ANNEX.end.y - 0.6]:
			_column(_decor[1], columns, Vector2(x, z), CELLAR_Y, MAIN_Y - SLAB - GIRDER)
	for x: float in [ANNEX.position.x + 0.6, ANNEX.end.x - 0.6]:
		for z: float in [-8.0, 8.0]:
			_column(_decor[1], columns, Vector2(x, z), CELLAR_Y, MAIN_Y - SLAB - GIRDER)
	_build_bridge()
	_build_annex_cellar()
	_build_annex_main()
	if habitation:
		_build_quarters_block()
		_build_annex_crane()
		_build_machinery()
		_build_pump_room()
		_build_annex_heli()
		_build_annex_hangar()
	else:
		_build_accommodation()
		_build_galley()
	for x: float in [90.0, 97.5]:
		_lifeboat(x, ANNEX.end.y, 1.0)


## Appontement au ras de l'eau, côté est : la vedette s'y amarre bâbord à
## quai ; défenses, bittes, lampadaires, suspentes vers le pont inférieur.
func _build_annex_landing() -> void:
	var sink := _decor[0]
	var p := ANNEX_LANDING
	var body := _body("AnnexLanding", 0, LAYER_FLOOR)
	var center := Vector3(p.get_center().x, (PONTOON_Y - 0.9) * 0.5, p.get_center().y)
	var size := Vector3(p.size.x, PONTOON_Y + 0.9, p.size.y)
	_shape(body, center, size)
	_box(sink, "dark", center, size)
	_box(sink, "grating", Vector3(center.x, PONTOON_Y - 0.02, center.z), Vector3(size.x - 0.6, 0.06, size.z - 0.6))
	_beam(sink, "yellow", Vector3(p.end.x - 0.35, PONTOON_Y, p.position.y + 0.4), Vector3(p.end.x - 0.35, PONTOON_Y, p.end.y - 0.4), 0.3)
	for k in 5:
		var z := lerpf(p.position.y + 1.0, p.end.y - 1.0, k / 4.0)
		_cyl(sink, "black", Vector3(p.end.x + 0.35, -0.7, z), Vector3(p.end.x + 0.35, 0.6, z), 0.4, 10)
	var bollards := _item("AnnexBollards", 0)
	for z: float in [p.position.y + 1.5, p.end.y - 1.5]:
		var at := Vector3(p.end.x - 0.8, PONTOON_Y, z)
		_cyl(bollards, "black", at, at + Vector3.UP * 0.6, 0.25, 10)
		_cyl(bollards, "black", at + Vector3.UP * 0.6, at + Vector3.UP * 0.7, 0.38, 10)
		_shape(_item_body(bollards), at + Vector3.UP * 0.35, Vector3(0.6, 0.7, 0.6))
	for z: float in [p.position.y + 0.5, p.end.y - 0.5]:
		_beam(sink, "steel", Vector3(p.position.x + 0.5, PONTOON_Y, z), Vector3(ANNEX.end.x - 0.5, CELLAR_Y - SLAB, z), 0.3)
	for z: float in [p.position.y + 0.7, p.end.y - 0.7]:
		var at := Vector2(p.end.x - 0.7, z)
		_beam(sink, "steel", Vector3(at.x, PONTOON_Y, at.y), Vector3(at.x, PONTOON_Y + 5.0, at.y), 0.14)
		_box(sink, "lamp", Vector3(at.x, PONTOON_Y + 5.0, at.y), Vector3(0.5, 0.25, 0.5))
	# Caisses le long du bord nord.
	var cargo := _item("AnnexCargo", 0)
	_solid_box(cargo, "blue", Vector3(p.position.x + 2.2, PONTOON_Y + 0.6, p.end.y - 1.2), Vector3(2.4, 1.2, 1.6))


## Passerelle en treillis entre le pont principal et celui de l'annexe :
## tablier en caillebotis, poutres latérales (membrures, montants,
## diagonales), garde-corps, conduite et chemin de câbles.
func _build_bridge() -> void:
	var sink := _new_sink(_decor_node(2), 2)
	var body := _body("Bridge", 2, LAYER_FLOOR)
	var r := BRIDGE
	var center := Vector3(r.get_center().x, MAIN_Y - SLAB * 0.5, r.get_center().y)
	_shape(body, center, Vector3(r.size.x, SLAB, r.size.y))
	_box(sink, "grating", center, Vector3(r.size.x, SLAB, r.size.y))
	var bottom := MAIN_Y - 3.0
	var top := MAIN_Y + RAIL_HEIGHT + 0.2
	var panels := 10
	for z: float in [r.position.y, r.end.y]:
		_beam(sink, "steel", Vector3(r.position.x, bottom, z), Vector3(r.end.x, bottom, z), 0.35)
		_beam(sink, "steel", Vector3(r.position.x, MAIN_Y - SLAB, z), Vector3(r.end.x, MAIN_Y - SLAB, z), 0.3)
		_beam(sink, "steel", Vector3(r.position.x, top, z), Vector3(r.end.x, top, z), 0.25)
		for k in panels + 1:
			var x := lerpf(r.position.x, r.end.x, float(k) / panels)
			_beam(sink, "steel", Vector3(x, bottom, z), Vector3(x, top, z), 0.22)
			if k < panels:
				var x1 := lerpf(r.position.x, r.end.x, float(k + 1) / panels)
				var up := k % 2 == 0
				_beam(sink, "steel", Vector3(x, bottom if up else MAIN_Y - SLAB, z), Vector3(x1, MAIN_Y - SLAB if up else bottom, z), 0.18)
		for k in panels:
			var x := lerpf(r.position.x, r.end.x, (k + 0.5) / panels)
			_beam(sink, "yellow", Vector3(x - 1.7, MAIN_Y + 0.55, z), Vector3(x + 1.7, MAIN_Y + 0.55, z), 0.04)
	for k in panels + 1:
		var x := lerpf(r.position.x, r.end.x, float(k) / panels)
		_beam(sink, "steel", Vector3(x, bottom, r.position.y), Vector3(x, bottom, r.end.y), 0.25)
		_beam(sink, "steel", Vector3(x, top, r.position.y), Vector3(x, top, r.end.y), 0.18)
	_cyl(sink, "pipe", Vector3(r.position.x, MAIN_Y - 1.2, r.position.y - 0.45), Vector3(r.end.x, MAIN_Y - 1.2, r.position.y - 0.45), 0.3, 10, false)
	_box(sink, "dark", Vector3(r.get_center().x, MAIN_Y - 1.0, r.end.y + 0.4), Vector3(r.size.x, 0.12, 0.5))
	_box(sink, "yellow", Vector3(r.get_center().x, MAIN_Y + 0.01, r.get_center().y), Vector3(r.size.x - 1.0, 0.02, 0.12))


## Pont inférieur de l'annexe : unité de dessalement, groupe électrogène,
## réservoirs verticaux d'eau douce, rack de tuyauterie.
func _build_annex_cellar() -> void:
	var y := CELLAR_Y
	_build_annex_tanks()
	if habitation:
		return
	var water := _item("Desalination", 1)
	_solid_box(water, "blue", Vector3(78.0, y + 1.4, 9.0), Vector3(7.0, 2.8, 3.2))
	for k in 4:
		_cyl(water, "pipe", Vector3(75.5 + k * 1.6, y + 2.8, 10.0), Vector3(75.5 + k * 1.6, y + 4.2, 10.0), 0.18, 8)
	_box(water, "dark", Vector3(78.0, y + 1.6, 7.38), Vector3(5.0, 1.4, 0.05))
	var generator := _item("AnnexGenerator", 1)
	_solid_box(generator, "green", Vector3(89.0, y + 1.3, 10.0), Vector3(6.0, 2.6, 3.0))
	for k in 6:
		_box(generator, "dark", Vector3(86.6 + k * 0.9, y + 1.6, 8.48), Vector3(0.4, 1.6, 0.05))
	_cyl(generator, "dark", Vector3(91.0, y + 2.6, 10.6), Vector3(91.0, y + 5.0, 10.6), 0.3, 8)


## Réservoirs d'eau douce, rack de tuyauterie et fûts du pont inférieur de
## l'annexe.
func _build_annex_tanks() -> void:
	var y := CELLAR_Y
	for at: Vector2 in [Vector2(85.0, -12.0), Vector2(90.0, -12.0), Vector2(95.0, -12.0)]:
		var tank := _item("FreshWater", 1)
		_cyl(tank, "white", Vector3(at.x, y, at.y), Vector3(at.x, y + 5.0, at.y), 1.6, 16)
		_cyl(tank, "steel", Vector3(at.x, y + 5.0, at.y), Vector3(at.x, y + 5.3, at.y), 1.2, 16)
		_beam(tank, "yellow", Vector3(at.x + 1.65, y, at.y), Vector3(at.x + 1.65, y + 5.0, at.y), 0.06)
		_cyl_shape(_item_body(tank), Vector3(at.x, y + 2.5, at.y), 1.6, 5.0)
	var rack := _item("AnnexPipeRack", 1)
	var x := ANNEX.position.x + 2.0
	while x <= ANNEX.end.x - 2.0:
		for side: float in [-1.0, 1.0]:
			_solid_box(rack, "steel", Vector3(x, y + 1.4, side), Vector3(0.3, 2.8, 0.3))
		_box(rack, "steel", Vector3(x, y + 2.7, 0.0), Vector3(0.3, 0.3, 2.6))
		x += 8.0
	for k in 3:
		var z := -0.6 + k * 0.6
		_cyl(rack, "pipe" if k != 1 else "green", Vector3(ANNEX.position.x, y + 3.05, z), Vector3(ANNEX.end.x - 2.0, y + 3.05, z), 0.2, 8, false)
	var drums := _item("AnnexDrums", 1)
	for k in 6:
		var at := Vector3(70.0 + (k % 3) * 0.75, y, -15.5 + (k / 3) * 0.75)
		_cyl(drums, "blue" if k % 2 else "red", at, at + Vector3.UP * 1.0, 0.32, 10)
	_shape(_item_body(drums), Vector3(70.75, y + 0.5, -15.1), Vector3(2.3, 1.0, 1.6))


## Pont principal de l'annexe : conteneurs, mât de télécommunications,
## treuil, caisses.
func _build_annex_main() -> void:
	var y := MAIN_Y
	_container("AnnexContainerA", Vector3(97.0, y, -12.0), "green", 1)
	_container("AnnexContainerB", Vector3(97.0, y + 2.6, -12.0), "blue", 1)
	var mast := _item("TelecomMast", 2)
	var foot := Vector3(98.5, y, 14.5)
	_solid_box(mast, "dark", foot + Vector3(0, 0.3, 0), Vector3(2.4, 0.6, 2.4))
	for corner: Vector2 in [Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(-0.8, 0.8), Vector2(0.8, 0.8)]:
		_beam(mast, "red", foot + Vector3(corner.x, 0.6, corner.y), foot + Vector3(corner.x * 0.25, 16.0, corner.y * 0.25), 0.12)
	for k in 7:
		var h := 2.0 + k * 2.0
		var w := lerpf(0.8, 0.2, h / 16.0)
		_box(mast, "white" if k % 2 else "red", foot + Vector3(0, h, 0), Vector3(w * 2.0, 0.1, w * 2.0))
	for k in 2:
		_cyl(mast, "white", foot + Vector3(0.3, 12.0 + k * 2.5, 0), foot + Vector3(1.0, 12.0 + k * 2.5, 0), 0.45, 12)
	_box(mast, "lamp", foot + Vector3(0, 16.2, 0), Vector3(0.3, 0.3, 0.3))
	var winch := _item("AnnexWinch", 2)
	_solid_box(winch, "yellow", Vector3(70.0, y + 0.6, 14.5), Vector3(2.2, 1.2, 1.6))
	_cyl(winch, "dark", Vector3(69.0, y + 1.3, 14.5), Vector3(71.0, y + 1.3, 14.5), 0.5, 12)
	var crates := _item("AnnexCrates", 2)
	# Avec l'habitation, l'escalier de l'hélipont part de l'angle nord-ouest :
	# les caisses vont à l'est.
	var crates_at := Vector2(99.5, 6.0) if habitation else Vector2(70.5, -16.4)
	var crates_step := Vector2(0.0, 2.0) if habitation else Vector2(2.6, 0.0)
	_solid_box(crates, "rust", Vector3(crates_at.x, y + 0.6, crates_at.y), Vector3(2.4, 1.2, 1.6))
	_solid_box(crates, "blue", Vector3(crates_at.x + crates_step.x, y + 0.6, crates_at.y + crates_step.y), Vector3(2.4, 1.2, 1.6))


## Quartiers d'habitation : couchettes superposées le long du mur nord,
## casiers, table, réfrigérateur.
func _build_accommodation() -> void:
	var y := MAIN_Y
	var r := ACCOMMODATION
	var center := r.get_center()
	var doors: Array[Vector3] = [Vector3(0, -5, 0), Vector3(0, 4, 0)]
	var windows: Array[Vector2] = [Vector2(2, -6.0), Vector2(2, 0.0), Vector2(2, 6.0), Vector2(0, -1.0), Vector2(1, 0.0), Vector2(3, 0.0)]
	accommodation = _building("Accommodation", Vector3(center.x, y, center.y), r.size, doors, windows, 2)
	var sink := _item("AccommodationFurniture", 2)
	var north := r.position.y + 0.65
	for x: float in [r.position.x + 2.0, r.position.x + 4.6, r.position.x + 7.2, r.position.x + 9.8, r.position.x + 12.4, r.position.x + 15.0]:
		for level_y: float in [0.45, 1.5]:
			_box(sink, "dark", Vector3(x, y + level_y - 0.06, north), Vector3(2.0, 0.08, 0.95))
			_box(sink, "blue", Vector3(x, y + level_y + 0.04, north), Vector3(1.9, 0.12, 0.85))
			_box(sink, "white", Vector3(x - 0.75, y + level_y + 0.13, north), Vector3(0.3, 0.08, 0.55))
		for dx: float in [-0.95, 0.95]:
			for dz: float in [-0.45, 0.45]:
				_beam(sink, "dark", Vector3(x + dx, y, north + dz), Vector3(x + dx, y + 2.0, north + dz), 0.05)
		_shape(_item_body(sink), Vector3(x, y + 1.0, north), Vector3(2.0, 2.0, 0.95))
	_lockers(sink, Vector3(r.position.x + 0.3, y, center.y + 0.8), Vector3(1, 0, 0), 5)
	var table := Vector3(center.x + 1.0, y, center.y + 1.6)
	_solid_box(sink, "white", table + Vector3(0, 0.74, 0), Vector3(3.2, 0.06, 1.0))
	for dx: float in [-1.4, 1.4]:
		_box(sink, "dark", table + Vector3(dx, 0.37, 0), Vector3(0.08, 0.74, 0.8))
	_solid_box(sink, "white", Vector3(r.end.x - 0.6, y + 0.9, r.end.y - 0.6), Vector3(0.8, 1.8, 0.7))


## Cantine : longue table et bancs, plan de travail et fourneau contre le
## mur est, réfrigérateurs.
func _build_galley() -> void:
	var y := MAIN_Y
	var r := GALLEY
	var center := r.get_center()
	var doors: Array[Vector3] = [Vector3(2, -3, 0), Vector3(3, 0, 0)]
	var windows: Array[Vector2] = [Vector2(0, -2.0), Vector2(0, 3.0), Vector2(1, 0.0)]
	galley = _building("Galley", Vector3(center.x, y, center.y), r.size, doors, windows, 2)
	var sink := _item("GalleyFurniture", 2)
	var table := Vector3(center.x - 1.5, y, center.y + 0.5)
	_solid_box(sink, "white", table + Vector3(0, 0.74, 0), Vector3(5.0, 0.06, 1.0))
	for dx: float in [-2.2, 2.2]:
		_box(sink, "dark", table + Vector3(dx, 0.37, 0), Vector3(0.08, 0.74, 0.8))
	for dz: float in [-0.85, 0.85]:
		_box(sink, "dark", table + Vector3(0, 0.44, dz), Vector3(4.8, 0.05, 0.3))
	_shape(_item_body(sink), table + Vector3(0, 0.37, 0), Vector3(5.0, 0.74, 2.0))
	var east := r.end.x - 0.45
	_solid_box(sink, "steel", Vector3(east, y + 0.45, center.y), Vector3(0.7, 0.9, 4.5))
	_box(sink, "black", Vector3(east, y + 0.92, center.y - 1.2), Vector3(0.6, 0.04, 1.2))
	_box(sink, "steel", Vector3(east, y + 1.8, center.y - 1.2), Vector3(0.6, 0.3, 1.2))
	for k in 2:
		_solid_box(sink, "white", Vector3(east, y + 0.95, r.position.y + 0.5 + k * 0.85), Vector3(0.7, 1.9, 0.8))


# --- Habitation -----------------------------------------------------------------

## Bloc d'habitation à étages sur le pont principal de l'annexe : effacé avec
## le pont principal, ses parties laissent passer les clics comme un pont.
func _build_quarters_block() -> void:
	quarters_block = QuartersBlock.new()
	quarters_block.name = "QuartersBlock"
	quarters_block.armory_key = armory_key
	quarters_block.position = QUARTERS_BLOCK
	add_child(quarters_block)
	(_level_nodes[2] as Array).append(quarters_block)
	for child in quarters_block.find_children("*", "CollisionObject3D", true, false):
		child.set_meta(LEVEL_META, 2)
		child.set_meta(RIG_META, self)


## Grue sur colonne au nord du bloc d'habitation : son conteneur ferme ou
## rouvre le débouché de la passerelle ; sa plate-forme est un point haut.
## Effacée avec le pont principal.
func _build_annex_crane() -> void:
	crane = RigCrane.new()
	crane.name = "AnnexCrane"
	crane.position = ANNEX_CRANE
	crane.rotation.y = -PI * 0.5
	crane.spot_a = to_global(CRANE_SPOT_OPEN)
	crane.spot_b = to_global(CRANE_SPOT_BLOCK)
	add_child(crane)
	(_level_nodes[2] as Array).append(crane)
	for child in crane.find_children("*", "CollisionObject3D", true, false):
		child.set_meta(LEVEL_META, 2)
		child.set_meta(RIG_META, self)


## Puits sous la salle des pompes : une échelle descend du bord du pont
## inférieur à la mer, dans un caisson ouvert par en dessous ; un nageur en
## sort ou y entre sans être vu du pont (sa porte ouest y donne).
func _build_pump_shaft() -> void:
	var edge := PUMP_SHAFT
	var inward := Vector2(1, 0)
	var foot := edge - inward * (GIRDER * 0.5 + 0.1)
	var ladder := Ladder.new()
	ladder.name = "PumpShaftLadder"
	ladder.height = CELLAR_Y
	# Arrivée dans l'embrasure de la porte ouest, à un mètre du bord.
	ladder.top_inset = GIRDER * 0.5 + 1.8
	ladder.foot_distance = 0.8
	ladder.transform = Transform3D(Basis.looking_at(Vector3(inward.x, 0, inward.y), Vector3.UP), Vector3(foot.x, 0.0, foot.y))
	add_child(ladder)
	_add_gap(1, Rect2(edge + inward * 0.3 - Vector2(0.9, 0.9), Vector2(1.8, 1.8)))
	# Caisson : trois parois sous le pont, ouvert en bas (au-dessus des
	# nageurs) et contre la poutre de rive.
	var body := _body("PumpShaft", 0, LAYER_SOLID)
	var bottom := 2.2
	var top := CELLAR_Y - SLAB
	var mid := (bottom + top) * 0.5
	var height := top - bottom
	var outer := edge.x - 2.2
	for z: float in [edge.y - 1.3, edge.y + 1.3]:
		_box(_decor[0], "steel", Vector3((outer + edge.x) * 0.5, mid, z), Vector3(edge.x - outer, height, 0.12))
		_shape(body, Vector3((outer + edge.x) * 0.5, mid, z), Vector3(edge.x - outer, height, 0.12))
	_box(_decor[0], "steel", Vector3(outer, mid, edge.y), Vector3(0.12, height, 2.6))
	_shape(body, Vector3(outer, mid, edge.y), Vector3(0.12, height, 2.6))
	for k in 4:
		var y := bottom + 0.3 + k * (height - 0.6) / 3.0
		_box(_decor[0], "yellow", Vector3(outer - 0.07, y, edge.y), Vector3(0.04, 0.12, 2.64))


## Salle des pompes au bord ouest du pont inférieur de l'annexe : deux
## pompes d'eau de mer et leurs caissons qui plongent le long de la jambe,
## et le local de plongée (`DiveLocker` : tenues de nageur). Porte est vers
## le pont, porte ouest sur le puits de l'échelle (`_build_pump_shaft`).
func _build_pump_room() -> void:
	var y := CELLAR_Y
	var r := PUMP_ROOM
	var center := r.get_center()
	var doors: Array[Vector3] = [Vector3(3, 0.0, 0), Vector3(1, 0.0, 0)]
	var windows: Array[Vector2] = [Vector2(2, -3.0), Vector2(0, 3.0)]
	pump_room = _building("PumpRoom", Vector3(center.x, y, center.y), r.size, doors, windows, 1)
	pump_room.wall_color = Color(0.7, 0.72, 0.68)
	var sink := _item("PumpRoomPlant", 1)
	# Deux pompes : moteur, volute, conduite qui traverse le plancher.
	for z: float in [r.position.y + 1.6, r.end.y - 1.6]:
		var x := r.end.x - 3.2
		_solid_box(sink, "dark", Vector3(x, y + 0.15, z), Vector3(2.6, 0.3, 1.2))
		_cyl(sink, "blue", Vector3(x - 1.0, y + 0.8, z), Vector3(x + 0.3, y + 0.8, z), 0.45, 12)
		_cyl(sink, "red", Vector3(x + 0.4, y + 0.8, z), Vector3(x + 1.0, y + 0.8, z), 0.6, 14)
		_shape(_item_body(sink), Vector3(x, y + 0.8, z), Vector3(2.4, 1.3, 1.2))
		_cyl(sink, "pipe", Vector3(x + 0.7, y + 1.3, z), Vector3(x + 0.7, y + 2.6, z), 0.2, 8)
		_cyl(sink, "pipe", Vector3(x + 0.7, y + 2.6, z), Vector3(r.end.x - 0.2, y + 2.6, z), 0.2, 8)
		# Caisson de pompage sous le pont, jusqu'à la mer.
		_cyl(_decor[0], "yellow", Vector3(x + 0.7, -4.0, z), Vector3(x + 0.7, y - SLAB - GIRDER, z), 0.45, 12)
	# Tableau des pompes.
	_solid_box(sink, "white", Vector3(r.end.x - 0.45, y + 1.0, center.y), Vector3(0.6, 2.0, 1.0))
	_box(sink, "lamp", Vector3(r.end.x - 0.76, y + 1.6, center.y), Vector3(0.02, 0.08, 0.5))
	# Local de plongée contre le mur nord, côté ouest.
	dive_locker = DiveLocker.new()
	dive_locker.name = "DiveLocker"
	dive_locker.position = Vector3(r.position.x + 3.4, y, r.position.y + 0.75)
	add_child(dive_locker)
	(_level_nodes[1] as Array).append(dive_locker)
	for child in dive_locker.find_children("*", "CollisionObject3D", true, false):
		child.set_meta(LEVEL_META, 1)
		child.set_meta(RIG_META, self)


## Machinerie fermée au pont inférieur de l'annexe : deux turbogénérateurs,
## une unité de dessalement, des tableaux électriques, une pompe.
func _build_machinery() -> void:
	var y := CELLAR_Y
	var r := MACHINERY
	var center := r.get_center()
	var doors: Array[Vector3] = [Vector3(2, -6, 0), Vector3(2, 6, 0), Vector3(3, 0, 0)]
	var windows: Array[Vector2] = [Vector2(2, 0.0), Vector2(0, -5.0), Vector2(0, 5.0)]
	machinery = _building("Machinery", Vector3(center.x, y, center.y), r.size, doors, windows, 1)
	machinery.wall_color = Color(0.62, 0.64, 0.6)
	var sink := _item("MachineryPlant", 1)
	# Turbogénérateurs : capot, alternateur, échappement.
	for z: float in [r.position.y + 2.6, r.end.y - 2.6]:
		_solid_box(sink, "green", Vector3(r.position.x + 5.5, y + 1.2, z), Vector3(7.0, 2.4, 2.2))
		_cyl(sink, "steel", Vector3(r.position.x + 9.0, y + 1.1, z), Vector3(r.position.x + 11.0, y + 1.1, z), 0.9, 14)
		_shape(_item_body(sink), Vector3(r.position.x + 10.0, y + 1.1, z), Vector3(2.0, 2.0, 1.8))
		_cyl(sink, "dark", Vector3(r.position.x + 3.0, y + 2.4, z), Vector3(r.position.x + 3.0, y + 3.15, z), 0.35, 8)
		for k in 5:
			_box(sink, "dark", Vector3(r.position.x + 3.0 + k * 1.2, y + 1.4, z - 1.12), Vector3(0.5, 1.4, 0.04))
	# Dessalement contre le mur est.
	_solid_box(sink, "blue", Vector3(r.end.x - 1.2, y + 1.3, center.y), Vector3(1.6, 2.6, 4.5))
	for k in 3:
		_cyl(sink, "pipe", Vector3(r.end.x - 2.0, y + 2.2, center.y - 1.5 + k * 1.5), Vector3(r.end.x - 2.0 - 1.5, y + 2.2, center.y - 1.5 + k * 1.5), 0.15, 8)
	# Tableaux électriques le long du mur sud, voyants.
	for k in 5:
		var at := Vector3(r.position.x + 13.0 + k * 1.0, y + 1.0, r.end.y - 0.45)
		_solid_box(sink, "white", at, Vector3(0.9, 2.0, 0.6))
		_box(sink, "lamp", at + Vector3(0.0, 0.6, -0.31), Vector3(0.5, 0.08, 0.02))
	# Poste du tableau : s'y tenir coupe le courant (`_watch_switchboard`).
	var post := switchboard_point()
	_cyl(_decor[1], "yellow", post + Vector3.UP * 0.01, post + Vector3.UP * 0.03, 0.4, 16)
	# Pompe sur socle.
	_solid_box(sink, "dark", Vector3(r.position.x + 14.5, y + 0.2, center.y), Vector3(3.0, 0.4, 1.4))
	_cyl(sink, "red", Vector3(r.position.x + 13.4, y + 0.9, center.y), Vector3(r.position.x + 15.6, y + 0.9, center.y), 0.45, 12)


## Hélipont du convertible, au nord de l'annexe, au niveau du pont
## supérieur : dalle, marquage, filets, balises ; deux poteaux dans la mer et
## des jambes de force vers l'annexe ; l'escalier y arrive par le bord sud.
func _build_annex_heli() -> void:
	var sink := _decor[2]
	var r := ANNEX_HELI
	var y := UPPER_Y
	var body := _body("AnnexHelideck", 2, LAYER_FLOOR)
	var center := Vector3(r.get_center().x, y - SLAB * 0.5, r.get_center().y)
	_shape(body, center, Vector3(r.size.x, SLAB, r.size.y))
	_box(sink, "heli", center, Vector3(r.size.x, SLAB, r.size.y))
	_pad_markings(sink, r, y, [ANNEX_HELI_ARRIVAL, Rect2(r.position.x, r.position.y - 1.0, r.size.x, 2.0)])
	# Poutres sous la dalle, poteaux dans la mer, jambes de force.
	var under := y - SLAB - GIRDER * 0.5
	for x: float in [r.position.x + 0.5, r.get_center().x, r.end.x - 0.5]:
		_beam(sink, "steel", Vector3(x, under, r.position.y), Vector3(x, under, r.end.y), GIRDER)
	for z: float in [r.position.y + 0.5, r.end.y - 0.5]:
		_beam(sink, "steel", Vector3(r.position.x, under, z), Vector3(r.end.x, under, z), GIRDER)
	var posts := _body("AnnexHeliPosts", 0, LAYER_SOLID)
	for x: float in [r.position.x + 1.5, r.end.x - 1.5]:
		var foot := Vector3(x, -3.0, r.position.y + 0.5)
		_cyl(_decor[0], "leg", foot, Vector3(x, y - SLAB - GIRDER, foot.z), 1.0, 12)
		_cyl(_decor[0], "yellow", Vector3(x, -0.6, foot.z), Vector3(x, 3.0, foot.z), 1.05, 12, false)
		_cyl_shape(posts, Vector3(x, (y - SLAB - GIRDER) * 0.5, foot.z), 1.0, y - SLAB - GIRDER + 3.0)
		_beam(_decor[0], "leg", Vector3(x, 2.0, foot.z), Vector3(x, CELLAR_Y - SLAB, ANNEX.position.y), 0.5)
		_beam(sink, "steel", Vector3(x, MAIN_Y - 1.5, ANNEX.position.y), Vector3(x, under, r.end.y - 8.0), 0.5)


## Marquage d'un hélipont `rect` à la hauteur `y` : cercle jaune, H blanc,
## bordure, filets inclinés et balises, sauf le long des zones `skips`
## (arrivée d'un escalier, hangar).
func _pad_markings(sink: int, rect: Rect2, y: float, skips: Array[Rect2]) -> void:
	var mid := Vector3(rect.get_center().x, y + 0.01, rect.get_center().y)
	var segments := 28
	for k in segments:
		var a0 := TAU * k / segments
		var a1 := TAU * (k + 1) / segments
		_beam(sink, "yellow", mid + Vector3(cos(a0), 0, sin(a0)) * 9.0, mid + Vector3(cos(a1), 0, sin(a1)) * 9.0, 0.5)
	_box(sink, "white", mid + Vector3(-2.0, 0, 0), Vector3(0.7, 0.02, 5.6))
	_box(sink, "white", mid + Vector3(2.0, 0, 0), Vector3(0.7, 0.02, 5.6))
	_box(sink, "white", mid, Vector3(4.0, 0.02, 0.7))
	for edge: Array in [[rect.position, Vector2(rect.end.x, rect.position.y)], [Vector2(rect.position.x, rect.end.y), rect.end], [rect.position, Vector2(rect.position.x, rect.end.y)], [Vector2(rect.end.x, rect.position.y), rect.end]]:
		var a: Vector2 = edge[0]
		var b: Vector2 = edge[1]
		var inward := (rect.get_center() - (a + b) * 0.5).normalized()
		var outward := -inward
		_beam(sink, "white", Vector3(a.x + inward.x * 0.4, y + 0.01, a.y + inward.y * 0.4), Vector3(b.x + inward.x * 0.4, y + 0.01, b.y + inward.y * 0.4), 0.3)
		var count := ceili(a.distance_to(b) / 2.0)
		for k in count:
			var p0 := a.lerp(b, float(k) / count)
			var p1 := a.lerp(b, float(k + 1) / count)
			var m := (p0 + p1) * 0.5
			var skipped := false
			for skip in skips:
				if skip.grow(0.6).has_point(m + outward * 0.3) or skip.grow(0.6).has_point(m - outward * 0.3):
					skipped = true
			if skipped:
				continue
			var net := m + outward * 0.75
			_box(sink, "dark", Vector3(net.x, y - 0.1, net.y), Vector3(1.5, 0.03, p0.distance_to(p1)), Basis(Vector3.UP, atan2(p1.x - p0.x, p1.y - p0.y)))
			_box(sink, "beacon", Vector3(p0.x + outward.x * 0.2, y + 0.08, p0.y + outward.y * 0.2), Vector3(0.18, 0.12, 0.18))
	var pole := Vector3(rect.end.x - 1.0, y, rect.position.y + 1.0)
	_beam(sink, "white", pole, pole + Vector3.UP * 4.0, 0.08)
	_cone(sink, "orange", pole + Vector3(0.2, 4.0, 0), pole + Vector3(2.6, 3.7, 0.4), 0.4)


## Efface le haut du hangar de l'annexe quand un opérateur est dedans.
func _update_hangar() -> void:
	if hangar_shell == null:
		return
	var inside := false
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		var local := to_local(unit.global_position)
		if ANNEX_HANGAR.has_point(Vector2(local.x, local.z)) and local.y > UPPER_Y - 0.6 and local.y < UPPER_Y + HANGAR_HEIGHT:
			inside = true
			break
	hangar_shell.visible = not inside or OcclusionFader.first_person


## Hangar du convertible au nord de l'hélipont de l'annexe : dalle dans le
## prolongement, trois murs en bardage sur ossature, toit à deux pans, baie
## ouverte au sud sous un rideau relevé ; dedans, établi, armoires à
## outils, pales de rechange, fûts, tracteur de piste, projecteurs.
## Le haut des murs et le toit (`hangar_shell`) s'effacent quand un
## opérateur est dedans : on le voit à l'intérieur.
func _build_annex_hangar() -> void:
	var r := ANNEX_HANGAR
	var y := UPPER_Y
	var h := HANGAR_HEIGHT
	var low := _decor[2]
	hangar_shell = Node3D.new()
	hangar_shell.name = "AnnexHangarShell"
	add_child(hangar_shell)
	var high := _new_sink(hangar_shell, 2)
	var floor_body := _body("AnnexHangarDeck", 2, LAYER_FLOOR)
	var center := Vector3(r.get_center().x, y - SLAB * 0.5, r.get_center().y)
	_shape(floor_body, center, Vector3(r.size.x, SLAB, r.size.y))
	_box(low, "heli", center, Vector3(r.size.x, SLAB, r.size.y))
	# Ligne de seuil et couloir de remorquage peints.
	_box(low, "yellow", Vector3(center.x, y + 0.01, r.end.y - 0.6), Vector3(HANGAR_BAY, 0.02, 0.3))
	for x: float in [center.x - 1.2, center.x + 1.2]:
		_box(low, "yellow", Vector3(x, y + 0.01, center.z + 1.0), Vector3(0.15, 0.02, r.size.y - 4.0))
	# Poutres sous la dalle, poteaux dans la mer au nord.
	var under := y - SLAB - GIRDER * 0.5
	for x: float in [r.position.x + 0.5, r.get_center().x, r.end.x - 0.5]:
		_beam(low, "steel", Vector3(x, under, r.position.y), Vector3(x, under, r.end.y), GIRDER)
	_beam(low, "steel", Vector3(r.position.x, under, r.position.y + 0.5), Vector3(r.end.x, under, r.position.y + 0.5), GIRDER)
	var posts := _body("AnnexHangarPosts", 0, LAYER_SOLID)
	for x: float in [r.position.x + 1.5, r.end.x - 1.5]:
		var foot := Vector3(x, -3.0, r.position.y + 1.5)
		_cyl(_decor[0], "leg", foot, Vector3(x, y - SLAB - GIRDER, foot.z), 1.0, 12)
		_cyl(_decor[0], "yellow", Vector3(x, -0.6, foot.z), Vector3(x, 3.0, foot.z), 1.05, 12, false)
		_cyl_shape(posts, Vector3(x, (y - SLAB - GIRDER) * 0.5, foot.z), 1.0, y - SLAB - GIRDER + 3.0)
		# Entretoise vers le poteau de l'hélipont, au sud, même x.
		_beam(_decor[0], "leg", Vector3(x, 2.0, foot.z), Vector3(x, 2.0, ANNEX_HELI.position.y + 0.5), 0.5)
	# Murs : ossature (poteaux tous les 4 m) et bardage ; obstacles.
	var walls := _body("AnnexHangarWalls", 2, LAYER_SOLID)
	var t := 0.3
	var split := 1.2
	var sides: Array = [
		[Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.position.y)],
		[Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y)],
		[Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y)],
	]
	for side: Array in sides:
		var a: Vector2 = side[0]
		var b: Vector2 = side[1]
		var mid := (a + b) * 0.5
		var along := (b - a).normalized()
		var inward := (r.get_center() - mid).normalized()
		inward = Vector2(signf(inward.x), 0) if absf(inward.x) > absf(inward.y) else Vector2(0, signf(inward.y))
		var length := a.distance_to(b)
		var c := mid + inward * t * 0.5
		var basis := Basis(Vector3.UP, atan2(along.x, along.y))
		_shape(walls, Vector3(c.x, y + h * 0.5, c.y), Vector3(t, h, length), basis)
		_box(low, "white", Vector3(c.x, y + split * 0.5, c.y), Vector3(t, split, length), basis)
		_box(high, "white", Vector3(c.x, y + split + (h - split) * 0.5, c.y), Vector3(t, h - split, length), basis)
		# Bande de ceinture et poteaux d'ossature à l'extérieur.
		var o := mid - inward * 0.05
		_box(high, "blue", Vector3(o.x, y + h - 0.6, o.y), Vector3(t + 0.1, 1.2, length + 0.2), basis)
		var count := int(length / 4.0)
		for k in count + 1:
			var p := a.lerp(b, float(k) / count) - inward * 0.15
			_box(low, "steel", Vector3(p.x, y + split * 0.5, p.y), Vector3(0.35, split, 0.35))
			_box(high, "steel", Vector3(p.x, y + split + (h - split) * 0.5, p.y), Vector3(0.35, h - split, 0.35))
	# Façade sud : jambages, linteau, rideau relevé en caisson.
	var jamb := (r.size.x - HANGAR_BAY) * 0.5
	for x: float in [r.position.x + jamb * 0.5, r.end.x - jamb * 0.5]:
		_shape(walls, Vector3(x, y + h * 0.5, r.end.y - t * 0.5), Vector3(jamb, h, t))
		_box(low, "white", Vector3(x, y + split * 0.5, r.end.y - t * 0.5), Vector3(jamb, split, t))
		_box(high, "white", Vector3(x, y + split + (h - split) * 0.5, r.end.y - t * 0.5), Vector3(jamb, h - split, t))
	var lintel := 8.6
	_box(high, "white", Vector3(center.x, y + (lintel + h) * 0.5, r.end.y - t * 0.5), Vector3(HANGAR_BAY, h - lintel, t))
	_box(high, "dark", Vector3(center.x, y + lintel - 0.3, r.end.y - 0.6), Vector3(HANGAR_BAY, 0.6, 0.8))
	for k in 6:
		var x := r.position.x + jamb + (k + 0.5) * HANGAR_BAY / 6.0
		_box(high, "yellow" if k % 2 == 0 else "black", Vector3(x, y + lintel - 0.75, r.end.y - 0.15), Vector3(HANGAR_BAY / 6.0, 0.3, 0.05))
	# Toit à deux pans, faîtage nord-sud, débord ; lanterneaux.
	var rise := 1.4
	var half := r.size.x * 0.5 + 0.4
	var slope := atan2(rise, half)
	var pan := Vector2(half, rise).length()
	for s: float in [-1.0, 1.0]:
		var at := Vector3(center.x + s * half * 0.5, y + h + rise * 0.5, center.z)
		_box(high, "steel", at, Vector3(pan, 0.2, r.size.y + 0.8), Basis(Vector3.BACK, -s * slope))
		_box(high, "white", at + Vector3(0, 0.12, 0), Vector3(2.5, 0.06, r.size.y * 0.7), Basis(Vector3.BACK, -s * slope))
	_beam(high, "dark", Vector3(center.x, y + h + rise + 0.1, r.position.y - 0.4), Vector3(center.x, y + h + rise + 0.1, r.end.y + 0.4), 0.3)
	# Projecteurs sous la ferme, enseigne au-dessus de la baie.
	for k in 3:
		var z := r.position.y + 5.0 + k * 7.0
		for x: float in [center.x - 6.0, center.x + 6.0]:
			_box(high, "lamp", Vector3(x, y + h - 0.4, z), Vector3(1.2, 0.2, 0.5))
	_box(high, "red", Vector3(center.x, y + h - 0.15, r.end.y + 0.05), Vector3(6.0, 0.9, 0.1))
	# Dedans : établi et armoires au mur ouest, pales de rechange au mur
	# est, fûts, tracteur de piste.
	var kit := _item("AnnexHangarKit", 2)
	var wx := r.position.x + t
	_solid_box(kit, "steel", Vector3(wx + 0.5, y + 0.45, r.position.y + 6.0), Vector3(1.0, 0.9, 4.0))
	_box(kit, "dark", Vector3(wx + 0.05, y + 1.6, r.position.y + 6.0), Vector3(0.06, 1.2, 4.0))
	for k in 3:
		_solid_box(kit, "red", Vector3(wx + 0.4, y + 1.0, r.position.y + 10.0 + k * 1.1), Vector3(0.8, 2.0, 1.0))
	var ex := r.end.x - t
	for k in 4:
		var z := r.position.y + 4.0 + k * 0.8
		_box(kit, "dark", Vector3(ex - 0.5, y + 1.8, z), Vector3(0.2, 0.08, 0.6))
		_box(kit, "white", Vector3(ex - 0.3, y + 0.25 + k * 0.5, r.position.y + 12.0), Vector3(0.25, 0.08, 5.0))
	_solid_box(kit, "steel", Vector3(ex - 0.6, y + 1.0, r.position.y + 5.2), Vector3(1.0, 2.0, 3.4))
	for k in 4:
		var at := Vector3(ex - 0.6 - (k % 2) * 0.75, y, r.position.y + 17.0 + (k / 2) * 0.75)
		_cyl(kit, "blue", at, at + Vector3.UP * 1.0, 0.32, 10)
	_shape(_item_body(kit), Vector3(ex - 0.95, y + 0.5, r.position.y + 17.4), Vector3(1.6, 1.0, 1.6))
	# Tracteur de piste et poste de commande du remorquage.
	hangar_tow = HangarTow.new()
	hangar_tow.name = "HangarTow"
	hangar_tow.pad_point = to_global(Vector3(ANNEX_HELI.get_center().x, y, ANNEX_HELI.get_center().y))
	hangar_tow.inside_point = to_global(Vector3(center.x, y, r.position.y + 13.2))
	hangar_tow.post = to_global(Vector3(r.end.x - 1.4, y, r.end.y - 2.3))
	hangar_tow.park = to_global(Vector3(center.x + 8.5, y, r.position.y + 4.2))
	add_child(hangar_tow)


# --- Courant ----------------------------------------------------------------------

## Vrai si la plateforme a du courant.
func is_powered() -> bool:
	return power_left <= 0.0


## Poste du tableau électrique de la machinerie (repère de la plateforme).
func switchboard_point() -> Vector3:
	return Vector3(MACHINERY.position.x + 15.0, CELLAR_Y, MACHINERY.end.y - 1.6)


## Coupe le courant `seconds` s : lampes, projecteurs et tourelles de la
## plateforme s'éteignent ; un garde au calme vient voir le tableau.
func cut_power(seconds: float) -> void:
	var was_on := is_powered()
	power_left = maxf(power_left, seconds)
	if not was_on:
		return
	_apply_power(false)
	EventBus.radio_message.emit("Radio ennemie : « Coupure de courant sur la plateforme ! »")
	var spot := to_global(switchboard_point())
	var guard := StreetLamp.nearest_guard(get_tree(), spot, 60.0)
	if guard:
		guard.send_on_errand(spot + Vector3(0.0, 0.0, -0.8), spot + Vector3(0.0, 1.0, 1.0), 10.0)


func _apply_power(on: bool) -> void:
	for light in _lamp_lights:
		if is_instance_valid(light):
			light.visible = on
	var lamp := _materials.get("lamp") as StandardMaterial3D
	if lamp:
		lamp.emission_enabled = on
	for node in get_tree().get_nodes_in_group(Searchlight.GROUP):
		var searchlight := node as Searchlight
		if searchlight and level_of(searchlight.global_position) >= 0:
			searchlight.powered = on
	for node in get_tree().get_nodes_in_group(DefenseTurret.GROUP):
		var turret := node as DefenseTurret
		if turret and level_of(turret.global_position + Vector3.UP * 0.3) >= 0:
			turret.powered = on
	for node in get_tree().get_nodes_in_group(SecurityCamera.GROUP):
		var camera := node as SecurityCamera
		if camera and level_of(camera.global_position + Vector3.UP * 0.3) >= 0:
			camera.powered = on


## Opérateur sur le poste du tableau électrique : courant coupé (il doit en
## descendre pour recommencer).
func _watch_switchboard() -> void:
	if not (annex and habitation):
		return
	var post := to_global(switchboard_point())
	var on_post: Commando = null
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead:
			var offset := unit.global_position - post
			if absf(offset.y) < 1.0 and Vector2(offset.x, offset.z).length() < SWITCHBOARD_REACH:
				on_post = unit
				break
	if on_post == null:
		_switchboard_latched = false
		return
	if _switchboard_latched:
		return
	_switchboard_latched = true
	if is_powered():
		EventBus.radio_message.emit("%s : « Je coupe le courant. »" % on_post.display_name)
		cut_power(POWER_CUT_TIME)


## Explosion sur les turbogénérateurs de la machinerie : longue coupure.
func _blast_generators(at: Vector3, radius: float) -> void:
	if not (annex and habitation):
		return
	var local := to_local(at)
	for z: float in [MACHINERY.position.y + 2.6, MACHINERY.end.y - 2.6]:
		var generator := Vector3(MACHINERY.position.x + 6.5, CELLAR_Y + 1.2, z)
		if local.distance_to(generator) <= radius + 3.0:
			cut_power(GENERATOR_CUT_TIME)
			return


# --- Salle de commandement --------------------------------------------------------

## Un opérateur dans la salle de commandement du bloc d'habitation, sans
## garde dedans : elle est prise. Les écrans donnent la position des gardes
## (`GuardReveal`, `COMMAND_REVEAL_TIME` s) et l'appel de renforts par radio
## est coupé (en cours ou à venir).
## Opérateur dans la salle de commandement ou les transmissions du bloc,
## sans garde debout dedans : il coupe les caméras de surveillance.
func _check_camera_desk() -> void:
	if cameras_cut or quarters_block == null:
		return
	var rooms := ["salle de commandement", "transmissions"]
	var taker: Commando = null
	var room := ""
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead:
			var at := quarters_block.room_at(unit.global_position + Vector3.UP * 0.3)
			if at in rooms:
				taker = unit
				room = at
				break
	if taker == null:
		return
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy and not enemy.is_dead and enemy.state != Enemy.State.STUNNED and quarters_block.room_at(enemy.global_position + Vector3.UP * 0.3) == room:
			return
	cut_cameras()
	EventBus.radio_message.emit("%s : « Caméras de surveillance coupées. »" % taker.display_name)


## Brouilleur utilisé par `unit` (`Commando.use_jammer`) : dans la salle des
## transmissions du bloc ou le local radio, il pose un boîtier qui coupe la
## radio `RADIO_JAM_TIME` s (l'appel de renforts en cours tombe). Vrai si
## la charge a servi ici.
func jam_radio(unit: Commando) -> bool:
	var at := unit.global_position + Vector3.UP * 0.3
	var inside := quarters_block != null and quarters_block.room_at(at) == "transmissions" \
			or radio_room != null and radio_room.contains(at)
	if not inside:
		return false
	radio_jam_left = RADIO_JAM_TIME
	var cut := ""
	if radio_call and radio_call.is_counting():
		radio_call.cancel()
		cut = " L'appel de renforts est tombé."
	_place_jam_box(unit.global_position)
	EventBus.radio_message.emit("%s : « Brouilleur posé aux transmissions, leur radio est sourde pour quatre minutes.%s »" % [unit.display_name, cut])
	return true


func _place_jam_box(at: Vector3) -> void:
	if _jam_box:
		_jam_box.queue_free()
	_jam_box = Node3D.new()
	_jam_box.name = "RadioJammer"
	add_child(_jam_box)
	_jam_box.global_position = at
	var case := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.4, 0.22, 0.3)
	case.mesh = box
	case.material_override = _materials.get("steel")
	case.position = Vector3(0, 0.11, 0)
	_jam_box.add_child(case)
	var light := MeshInstance3D.new()
	var dot := SphereMesh.new()
	dot.radius = 0.035
	dot.height = 0.07
	light.mesh = dot
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.2, 1.0, 0.3)
	glow.emission_enabled = true
	glow.emission = Color(0.2, 1.0, 0.3)
	glow.emission_energy_multiplier = 3.0
	light.material_override = glow
	light.position = Vector3(0.12, 0.24, 0)
	_jam_box.add_child(light)
	var antenna := MeshInstance3D.new()
	var rod := CylinderMesh.new()
	rod.top_radius = 0.008
	rod.bottom_radius = 0.008
	rod.height = 0.5
	antenna.mesh = rod
	antenna.material_override = _materials.get("steel")
	antenna.position = Vector3(-0.14, 0.47, 0.08)
	_jam_box.add_child(antenna)


func _end_jam() -> void:
	if _jam_box:
		_jam_box.queue_free()
		_jam_box = null
	EventBus.radio_message.emit("Le brouilleur des transmissions est à plat : leur radio refonctionne.")


## Coupe toutes les caméras de surveillance de la carte.
func cut_cameras() -> void:
	cameras_cut = true
	for node in get_tree().get_nodes_in_group(SecurityCamera.GROUP):
		(node as SecurityCamera).cut = true


func _check_command_room() -> void:
	if command_taken or quarters_block == null:
		return
	var taker: Commando = null
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and quarters_block.room_at(unit.global_position + Vector3.UP * 0.3) == "salle de commandement":
			taker = unit
			break
	if taker == null:
		return
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy and not enemy.is_dead and enemy.state != Enemy.State.STUNNED and quarters_block.room_at(enemy.global_position + Vector3.UP * 0.3) == "salle de commandement":
			return
	command_taken = true
	GuardReveal.start(get_parent(), COMMAND_REVEAL_TIME)
	var cut := ""
	if radio_call and radio_call.is_counting():
		radio_call.cancel()
		cut = " L'appel de renforts est coupé."
	elif radio_call:
		cut = " Ils ne pourront plus appeler de renforts."
	EventBus.radio_message.emit("%s : « Salle de commandement prise. J'ai les gardes sur les écrans.%s »" % [taker.display_name, cut])
	if command_objective != &"":
		EventBus.objective_completed.emit(command_objective)

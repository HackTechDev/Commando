@tool
class_name Mantis
extends Node3D
## Le Mantis : transporteur lourd à décollage vertical, d'après la maquette
## de « The Betty » (`CommandoAsset/vehicles/mantis`, convertie par
## `tools/mantis_mesh.py` en `assets/models/mantis`) :
## - en tête, la tête-tambour à entrée d'air et le poste de pilotage dessous ;
## - de part et d'autre, deux grands panneaux-moteurs au bout de bras
##   (bas à plus de 2 m : on passe dessous) et des ailes sur des nacelles ;
## - derrière, le caisson de la soute de 28 × 11 m (5,2 m sous plafond) où
##   tiennent plusieurs gros véhicules (Sabre, hexapode, pick-up), perché à
##   4,8 m au-dessus des deux turbines ventrales et des petits ailerons
##   arrière ; on y monte par l'ascenseur arrière, une plateforme de 7,6 × 9 m
##   qui descend jusqu'au sol (`lift_lowered`), ou à pied par la porte
##   latérale tribord et sa passerelle.
## La soute (plancher, flancs, toit, ascenseur, aménagement) est construite
## en code dans la coque évidée.
##
## Quand un opérateur est dans la soute, elle s'affiche en coupe : le toit,
## l'échine et le haut des flancs s'effacent en fondu (les clics les
## traversent, `is_revealed_body`) ; ils restent solides (vue, balles). Un
## corps déposé dans la soute est à l'abri des regards
## (`Enemy.is_hidden_body`).
##
## Ascenseur en jeu : un opérateur sur la plateforme (en haut ou en bas, à
## pied ou à bord d'un véhicule garé dessus) ou au tableau de commande, entre
## la porte et le puits (`PANEL_REACH`), la fait descendre ou monter
## (`set_lift_down`, menu de bord). Tout ce qui est dessus (opérateurs,
## véhicules, ennemis, corps) voyage avec elle. Rien ne doit se trouver
## dessous quand elle descend, ni un véhicule à cheval sur son bord
## (`lift_blocker`).
##
## Extraction (`extraction`) : un opérateur dans la soute fait décoller
## l'appareil (`take_off`) quand tous les opérateurs vivants sont à bord
## (dans la soute, à pied ou dans un véhicule garé), que les véhicules
## demandés (`required_cargo`) y sont garés et que les autres objectifs
## sont remplis. Ascenseur remonté, moteurs lancés (bruit qui alerte), il monte
## à la verticale puis s'éloigne, emportant tout ce qui est dans la soute :
## l'objectif `objective_id` est rempli, la mission réussie.
##
## Arrivée avec des renforts (`arrives`) : absent au début, il arrive au bout
## de `arrival_time` s (ou `ALARM_DELAY` s après une alerte générale, si
## `arrive_on_alarm`) ; la radio ennemie, interceptée, l'annonce
## `ARRIVAL_WARNING` s avant. Il approche nez en avant, se pose (pas sur un
## opérateur), et `reinforcements` soldats descendent par l'ascenseur
## pour prendre position autour de `reinforcement_target` (ou foncer vers
## l'alerte en cours). Posé, c'est un Mantis comme un autre.
##
## Repère : centré sur le milieu de la soute, au sol ; nez vers -X,
## ascenseur vers +X. Plancher, plateforme et passerelle sont des sols
## (couche 1 : la navigation les suit) ; le reste arrête le passage, la vue et les balles
## (couche 2). Chaque pièce est un corps à part, pour que l'occlusion
## (`OcclusionFader`) n'estompe que celle qui cache un opérateur.

const GROUP := &"mantis"
## Sols (marche, clics, navigation) et obstacles (vue, balles). Plancher,
## plateforme et passerelle sont sur la seule couche du sol : les véhicules
## (`VehicleClearance`, couche des obstacles) y roulent.
const LAYER_FLOOR := 0b01
const LAYER_OBSTACLE := 0b10
## Dessus du plancher de la soute, au-dessus des turbines ; épaisseur du
## plancher et de la plateforme.
const FLOOR_TOP := 4.8
const FLOOR_THICKNESS := 0.5
## Soute : x de -10 à 18, z de -5,5 à 5,5 (intérieur).
const HOLD := Rect2(-10.0, -5.5, 28.0, 11.0)
## Plafond de la soute et dessus du toit.
const CEILING := FLOOR_TOP + 5.2
const ROOF_TOP := CEILING + 0.5
const WALL := 0.5
## Hauteur (au-dessus du sol) jusqu'à laquelle les flancs restent affichés
## en coupe.
const CUT_HEIGHT := FLOOR_TOP + 2.6
## Ascenseur : puits au fond de la soute (x de 10,4 à 18, z de -4,5 à 4,5),
## dessus de la plateforme en bas, durée d'une course. Comme
## `tools/mantis_mesh.py`.
const LIFT := Rect2(10.4, -4.5, 7.6, 9.0)
## Cabine de pilotage, dans la tête (plancher au niveau de la soute, jusqu'à
## la cloison avant) ; sa porte dans la cloison avant (centre en z, largeur,
## hauteur) ; le journal de bord, sur le poste de pilotage, et la distance
## (m) d'où un opérateur le prend.
const COCKPIT := Rect2(-23.5, -4.2, 13.0, 8.4)
const COCKPIT_DOOR := Vector3(2.4, 2.0, 2.4)
const LOGBOOK := Vector3(-22.55, FLOOR_TOP + 1.12, -0.7)
const LOGBOOK_REACH := 1.8
## Places de parking de la soute (x, z du centre ; demi-largeur en z,
## demi-longueur en x), nez vers l'avant : la large, à l'avant, pour un
## hexapode ; trois sur les côtés pour un Sabre, l'allée du milieu restant
## libre jusqu'à l'avant, et la porte latérale (+z, à l'arrière) dégagée.
const PARKING: Array[Vector4] = [
	Vector4(-5.6, 0.0, 2.8, 2.4),
	Vector4(-0.5, -4.0, 1.35, 2.85),
	Vector4(-0.5, 4.0, 1.35, 2.85),
	Vector4(5.0, -4.0, 1.35, 2.85),
]
const LIFT_BOTTOM := 0.05
const LIFT_TIME := 5.0
## Bout arrière de la coque (sous la queue, le terrain est libre).
const HULL_END := 19.6
## Passerelle de la porte latérale : longueur au sol (pente d'environ 31°)
## et largeur (plus large que la porte : la navigation la rétrécit du rayon
## des unités).
const GANGWAY_RUN := 8.0
const GANGWAY_WIDTH := 2.6
## Escalier escamotable de la porte latérale : palier devant la porte
## (profondeur), marches (nombre), volée du haut (marches), décalage de
## l'articulation entre les volées sous la volée du haut (pliée, celle du
## bas s'y range dessous), durée d'une manœuvre. Rentré, il est logé à plat
## sous le plancher de la soute : ligne des marches à `STAIR_BAY_LINE` sous
## le dessus du plancher, poussé de `STAIR_BAY_DEPTH` vers l'intérieur.
const STAIR_LANDING := 0.6
const STAIR_STEPS := 16
const STAIR_UPPER_STEPS := 8
const STAIR_FOLD_DROP := 0.35
const STAIR_TIME := 5.0
const STAIR_BAY_LINE := 0.9
const STAIR_BAY_DEPTH := 5.2
## Porte latérale (flanc +Z) : x de début et largeur, hauteur de passage.
const DOOR_X := 7.0
const DOOR_WIDTH := 1.6
const DOOR_HEIGHT := 2.4
## Coque d'après la maquette (`tools/mantis_mesh.py`) : tout le dehors, et
## le dessus de la soute (effacé en coupe).
const HULL_MESH := preload("res://assets/models/mantis/hull.res")
const UPPER_MESH := preload("res://assets/models/mantis/upper.res")
## Panneaux-moteurs, maillages autour de leur articulation au bout des bras
## (côté +Z ; `PANEL_HINGE`, comme dans `tools/mantis_mesh.py`). Ils
## pivotent autour de Z de `PANEL_TILT` degrés au décollage et à
## l'atterrissage : leur face, tournée vers l'avant pour le vol, souffle
## alors vers le bas.
const PANEL_MESHES := [preload("res://assets/models/mantis/panel_left.res"), preload("res://assets/models/mantis/panel_right.res")]
const PANEL_HINGE := Vector3(-11.3, 13.8, 20.4)
const PANEL_TILT := 80.0
const PANEL_TIME := 2.5
## Son des moteurs (`Sfx`, boucle « engine ») : portée, volume en régime,
## volume et hauteur au ralenti (mise en route et arrêt).
const ENGINE_RANGE := 160.0
const ENGINE_VOLUME := 6.0
const ENGINE_IDLE_VOLUME := -30.0
const ENGINE_IDLE_PITCH := 0.55
## Poussière soulevée au sol par les turbines et les panneaux-moteurs
## (`Downwash`) : rayon, hauteur au-delà de laquelle elle cesse (m), mise
## en route et arrêt du souffle (s).
const DUST_RADIUS := 26.0
const DUST_HEIGHT := 32.0
const DUST_SPOOL := 2.5
## Emprise au sol où il ne se pose pas sur quelqu'un : du nez au bout de la
## coque, demi-largeur jusqu'au-delà des nacelles.
const NOSE_TIP := -30.5
const FOOTPRINT_HALF := 12.5
const FADE_TIME := 0.3
const CHECK_INTERVAL := 0.1
## Tableau de commande de l'ascenseur (entre la porte latérale et le puits)
## et portée.
const PANEL := Vector3(9.6, FLOOR_TOP, 5.3)
const PANEL_REACH := 2.2
## Décollage : mise en route, montée verticale, puis départ nez en avant.
const SPIN_UP := 3.0
const HOVER_HEIGHT := 12.0
const HOVER_TIME := 4.0
const CLIMB_HEIGHT := 50.0
const CLIMB_DISTANCE := 90.0
const CLIMB_TIME := 7.0
const ENGINE_NOISE := 45.0
const NOISE_INTERVAL := 1.5
## Arrivée : approche (distance, hauteur, durée), descente, annonce radio,
## délai après une alerte générale.
const APPROACH_DISTANCE := 110.0
const APPROACH_HEIGHT := 40.0
const APPROACH_TIME := 14.0
const DESCENT_TIME := 5.0
## Assiette en vol, déduite du mouvement (comme l'Osprey et le DAP) : nez en
## avant à l'accélération et un peu en croisière (rad par m/s), cabré au
## freinage (arrondi de l'arrivée), incliné en glissade ; bornes (rad),
## rattrapage (1/s) et lissage de l'accélération mesurée (1/s).
const ATTITUDE_GAIN := 1.0
const CRUISE_PITCH := 0.003
const PITCH_LIMIT := 0.16
const ROLL_LIMIT := 0.1
const ATTITUDE_RATE := 2.0
const ACCEL_SMOOTHING := 4.0
const ARRIVAL_WARNING := 30.0
const ALARM_DELAY := 20.0
## Renforts : écart entre deux départs (s), rayon autour du point visé (m).
const UNLOAD_STAGGER := 0.8
## Mantis de renforts (`arrives`) sous le feu : structure, part des balles,
## part de la structure qu'emporte une explosion au contact (moins avec la
## distance), demi-longueur prise pour la distance (m), fumée sous cette
## part de structure, chute d'un appareil abattu (s).
const STRUCTURE := 1500.0
const BULLET_SHARE := 0.15
const BLAST_SHARE := 0.45
const BLAST_REACH := 14.0
const SMOKE_SHARE := 0.5
const FALL_TIME := 3.0
## Départ à vide : délai après le débarquement (s), nouvel essai si un
## opérateur est à bord ou dessous (s).
const DEPART_DELAY := 25.0
const DEPART_RETRY := 2.0
const POST_SPREAD := 4.0
const ENEMY_SCENE := "res://scenes/enemies/enemy.tscn"

const SAND := Color(0.7, 0.62, 0.3)
const SAND_DARK := Color(0.54, 0.47, 0.23)
const STEEL := Color(0.4, 0.41, 0.42)
const DARK := Color(0.1, 0.1, 0.1)
const INTERIOR := Color(0.36, 0.37, 0.35)
const YELLOW := Color(0.92, 0.72, 0.12)
const LAMP := Color(1.0, 0.86, 0.62)
## Camouflage de la coque : taille d'un carreau du motif (m), nombre de
## bandes par carreau, teinte des bandes (multiplie le sable).
const CAMO_TILE := 24.0
const CAMO_STRIPES := 3
const CAMO_TINT := Color(0.8, 0.68, 0.98)

## Plateforme de l'ascenseur descendue au sol (vrai) ou en haut, au niveau
## du plancher de la soute (faux).
@export var lift_lowered: bool = true:
	set(value):
		lift_lowered = value
		_queue_rebuild()
## Immatriculation peinte sur le nez.
@export var hull_number: String = "M-3":
	set(value):
		hull_number = value
		_queue_rebuild()
## Éclairage de la soute (plafonniers).
@export var hold_lights: bool = true:
	set(value):
		hold_lights = value
		_queue_rebuild()

## On peut le voler : décollage avec l'équipe (`take_off`), qui termine la
## mission.
@export var extraction: bool = false
## Objectif rempli au décollage avec l'équipe.
@export var objective_id: StringName = &"mantis_stolen"
## Objectif rempli quand un opérateur prend le journal de bord, dans la
## cabine de pilotage (vide : pas de journal).
@export var logbook_objective: StringName = &"":
	set(value):
		logbook_objective = value
		_queue_rebuild()
## Véhicules (Sabre, hexapode) qui doivent être garés dans la soute pour
## décoller.
@export var required_cargo: Array[NodePath] = []
@export_group("Arrivée avec renforts")
## Absent au début : il arrive en cours de mission avec des renforts.
@export var arrives: bool = false
## Arrivée (s de jeu depuis le début).
@export_range(0.0, 3600.0, 5.0) var arrival_time: float = 300.0
## Une alerte générale avance l'arrivée (`ALARM_DELAY` s après).
@export var arrive_on_alarm: bool = true
## Soldats qui descendent par l'ascenseur.
@export_range(0, 8) var reinforcements: int = 4
## Repart à vide une fois ses renforts débarqués (`DEPART_DELAY`).
@export var departs_after_unload: bool = true
## Point autour duquel ils prennent position (vide : derrière l'appareil).
@export var reinforcement_target: NodePath

## Vrai quand la soute est affichée en coupe (un opérateur dedans).
var is_cut: bool = false
## Plateforme en bas (état en jeu ; `lift_lowered` est l'état de départ).
var lift_down: bool = true
## Plateforme en mouvement.
var lift_moving: bool = false
var lift_body: StaticBody3D
## Position de la plateforme : 0 en bas, 1 en haut.
var _lift_up: float = 1.0
## Vérins de l'ascenseur (maillages étirés avec la course).
var _jacks: Array[MeshInstance3D] = []
## Transportés par la plateforme : nœud -> [place sur la plateforme au
## départ, mode de traitement d'origine, place à l'arrivée].
var _lift_riders: Dictionary = {}
## Position de la plateforme au départ de la course en cours.
var _lift_from: float = 1.0
## Pas encore arrivé (`arrives`), en approche, en train de décoller.
var is_away: bool = false
var is_inbound: bool = false
var is_flying: bool = false
## Arrivé avec ses renforts.
var arrived: bool = false
## Temps (s) avant l'arrivée.
var arrival_left: float = 0.0
var _warned: bool = false
var _solid: bool = true
## Escalier escamotable : sorti (1) ou rentré (0) ; articulations des
## volées, mains courantes repliables, sol de marche et dessous.
var stair_out: float = 1.0
var _stair_landing: Node3D
var _stair_door: Node3D
var _stair_flap: Node3D
var _stair_upper: Node3D
var _stair_lower: Node3D
var _stair_rails: Array[Node3D] = []
var _stair_floor: StaticBody3D
var _stair_base: StaticBody3D
var _stair_tween: Tween
var _landing := Transform3D.IDENTITY
var _exhausts: Array[MeshInstance3D] = []
## Poussière au sol et régime du souffle (0 à 1).
var _dust: Downwash
var _blow: float = 0.0
## Pivot des panneaux-moteurs : 0 pour le vol et au sol, 1 pour monter ou
## descendre à la verticale.
var panel_tilt: float = 0.0:
	set(value):
		panel_tilt = value
		for pivot in _panel_pivots:
			if is_instance_valid(pivot):
				pivot.rotation.z = deg_to_rad(PANEL_TILT) * value
var _panel_pivots: Array[Node3D] = []
## Lecteur du son des moteurs, porté par l'appareil.
var _engine: AudioStreamPlayer3D
var _engine_tween: Tween
## Emportés en vol : nœud -> place dans le repère de l'appareil.
var _carried: Dictionary = {}
var _spawned: Array[Enemy] = []
## Mantis de renforts : structure, abattu, reparti (absent pour de bon),
## départ en cours ; trajet de vol en cours ; feux de l'épave et fumée.
var structure: float = STRUCTURE
var destroyed: bool = false
var departed: bool = false
var _leaving: bool = false
var _flight: Tween
var _smoke: Node3D
## Vol : cap de référence (posé), dernière position, vitesse et
## accélération mesurées, assiette (tangage autour de Z, nez en -X ; roulis
## autour de X).
var _flight_basis := Basis.IDENTITY
var _last_pos := Vector3.INF
var _vel := Vector3.ZERO
## Images de vol où l'on relève la vitesse sans en tirer d'accélération
## (le trajet démarre déjà lancé, ou une image plus tard).
var _settle_frames: int = 0
var _acc := Vector3.ZERO
var _pitch: float = 0.0
var _roll: float = 0.0
var _noise_left: float = 0.0

var _rebuild_queued: bool = false
var _materials: Dictionary = {}
## Motif de camouflage de la coque, partagé par tous les Mantis.
static var _camo: Texture2D
## Corps et maillages effacés en coupe (toit, échine, haut des flancs).
var _cut_bodies: Array[StaticBody3D] = []
## Supports des lampes de l'appareil (plafonniers, feu de porte).
var _lamps: Array[Node3D] = []
## Journal de bord : maillage, pris.
var _logbook: Node3D
var logbook_taken: bool = false
var _cut_meshes: Array[MeshInstance3D] = []
var _fade: float = 0.0
var _check_left: float = 0.0


## Mantis dont la soute contient `point`, ou null.
static func at(tree: SceneTree, point: Vector3) -> Mantis:
	for node in tree.get_nodes_in_group(GROUP):
		var ship := node as Mantis
		if ship and ship.contains(point):
			return ship
	return null


## Mantis dont la plateforme d'ascenseur porte `point` (en haut ou en bas),
## ou null.
static func lift_at(tree: SceneTree, point: Vector3) -> Mantis:
	for node in tree.get_nodes_in_group(GROUP):
		var ship := node as Mantis
		if ship and ship.on_lift(point):
			return ship
	return null


## Vrai si `collider` est une partie effacée d'un Mantis vu en coupe.
static func is_revealed_body(collider: Object) -> bool:
	var body := collider as Node
	if body == null or not body.has_meta(&"mantis"):
		return false
	var ship := body.get_meta(&"mantis") as Mantis
	return ship != null and ship.is_cut and ship._cut_bodies.has(body)


## Vrai si `collider` est une pièce effacée en coupe (toit, échine, haut des
## flancs), coupe affichée ou non : la visée de l'éditeur de mission les
## traverse pour poser dans la soute.
static func is_cut_body(collider: Object) -> bool:
	var body := collider as Node
	if body == null or not body.has_meta(&"mantis"):
		return false
	var ship := body.get_meta(&"mantis") as Mantis
	return ship != null and ship._cut_bodies.has(body)


## Vrai si `point` est à bord, dans la soute ou la cabine de pilotage
## (entre les flancs, sous le plafond), appareil posé.
func contains(point: Vector3) -> bool:
	if is_away or is_inbound or is_flying:
		return false
	var local := to_local(point)
	var flat := Vector2(local.x, local.z)
	return (HOLD.has_point(flat) or COCKPIT.has_point(flat)) and local.y > FLOOR_TOP - 0.5 and local.y < CEILING


## Point à atteindre pour l'objectif (vérification des chemins de
## l'éditeur) : le milieu du plancher de la soute, pas l'origine au sol, entre
## les turbines.
func objective_point() -> Vector3:
	return to_global(Vector3(0, FLOOR_TOP, 0))


## Hauteur du plancher de la soute sous (x, z) du monde, ou -INF.
func floor_at(point: Vector3) -> float:
	var local := to_local(point)
	return global_position.y + FLOOR_TOP if HOLD.has_point(Vector2(local.x, local.z)) else -INF


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP)
	add_to_group(QuickSave.GROUP)
	if arrives:
		add_to_group(Explosion.VEHICLES_GROUP)


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		if Building.editor_cut >= 0:
			editor_cutaway(Building.editor_cut)
		return
	_landing = global_transform
	_dust = Downwash.make(DUST_RADIUS, DUST_HEIGHT)
	add_child(_dust)
	if arrives:
		is_away = true
		arrival_left = arrival_time
		visible = false
		_set_solid(false)
		lift_down = false
		_pose_lift(1.0)
		_pose_stair(0.0)
		GameState.alert_level_changed.connect(_on_alert_changed)


## Réglage changé dans l'éditeur : reconstruit.
func _queue_rebuild() -> void:
	if not is_node_ready() or _rebuild_queued:
		return
	_rebuild_queued = true
	_rebuild.call_deferred()


func _rebuild() -> void:
	_rebuild_queued = false
	for child in get_children():
		if child.owner == null:
			remove_child(child)
			child.queue_free()
	_cut_bodies.clear()
	_cut_meshes.clear()
	_stair_rails.clear()
	_build()
	if Engine.is_editor_hint() and Building.editor_cut >= 0:
		editor_cutaway(Building.editor_cut)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_update_dust(delta)
	if departed:
		return
	if is_away:
		_count_down(delta)
		return
	if is_flying or is_inbound:
		_carry()
		_noise_left -= delta
		if _noise_left <= 0.0 and is_flying and not _leaving:
			_noise_left = NOISE_INTERVAL
			EventBus.noise_emitted.emit(global_position, ENGINE_NOISE, &"help")
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		var occupied := false
		for node in get_tree().get_nodes_in_group(&"commandos"):
			var unit := node as Commando
			if unit and not unit.is_dead and contains(unit.global_position + Vector3.UP * 0.3):
				occupied = true
				_check_logbook(unit)
		# Vue subjective : la coque reste entière.
		is_cut = occupied and not OcclusionFader.first_person
	var goal := 1.0 if is_cut else 0.0
	if not is_equal_approx(_fade, goal):
		_fade = move_toward(_fade, goal, delta / FADE_TIME)
		_apply_cut_fade()


## Dessus de la soute et de la tête effacés selon `_fade`.
func _apply_cut_fade() -> void:
	for mesh in _cut_meshes:
		MeshFade.apply(mesh, _fade)
		# Ampoule brisée ou éteinte de jour : elle reste cachée.
		var lamp := mesh.get_parent().get_node_or_null(^"StreetLamp") as StreetLamp if mesh.name == &"Bulb" else null
		mesh.visible = _fade < 0.999 and not (lamp and (lamp.broken or lamp.daylight))


## Coupe dans l'éditeur de mission (`Building.editor_cut`), aussitôt :
## `storey` ≥ 0 efface le toit de la soute et de la cabine, -1 rend
## l'appareil entier. Rien d'enregistré.
func editor_cutaway(storey: int) -> void:
	_fade = 1.0 if storey >= 0 else 0.0
	_apply_cut_fade()


## Assiette en vol : mesurée au rythme des trajets (tweens, images
## d'affichage), sans quoi la vitesse relevée aux images de physique
## alterne entre zéro et le double.
func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if is_flying or is_inbound:
		_update_attitude(delta)
		_carry()


## Souffle des turbines et des panneaux-moteurs : il monte avec les
## moteurs (décollage, approche), retombe une fois posé ; la poussière
## dépend de la hauteur au-dessus du sol.
func _update_dust(delta: float) -> void:
	if _dust == null:
		return
	var goal := 1.0 if (is_flying or is_inbound) and visible else 0.0
	_blow = move_toward(_blow, goal, delta / DUST_SPOOL)
	if _blow <= 0.0 or not visible:
		if _dust.emitting:
			_dust.stop()
		return
	_dust.update_blow(global_position + Vector3.UP * 0.2, _blow, delta)


# --- Ascenseur ------------------------------------------------------------------

## Point du tableau de commande de l'ascenseur (monde).
func panel_point() -> Vector3:
	return to_global(PANEL)


## Vrai si `point` est sur la plateforme de l'ascenseur, où qu'elle soit,
## appareil posé.
func on_lift(point: Vector3) -> bool:
	if is_away or is_inbound or is_flying or lift_body == null:
		return false
	var local := to_local(point)
	var top := lift_body.position.y
	return LIFT.has_point(Vector2(local.x, local.z)) and local.y > top - 0.5 and local.y < top + 3.0


## Vrai si `unit` peut manœuvrer l'ascenseur : sur la plateforme, ou dans la
## soute assez près du tableau.
func at_lift_controls(unit: Node3D) -> bool:
	var feet := unit.global_position + Vector3.UP * 0.3
	if on_lift(feet):
		return true
	return unit.global_position.distance_to(panel_point()) <= PANEL_REACH and contains(feet)


## Raison pour laquelle `unit` ne peut pas manœuvrer l'ascenseur (vide :
## c'est possible).
func lift_problem(unit: Node3D = null) -> String:
	if is_away or is_inbound or is_flying:
		return "en vol"
	if lift_moving:
		return "ascenseur en mouvement"
	if unit and not at_lift_controls(unit):
		return "sur la plateforme ou au tableau"
	return lift_blocker()


## Fait descendre (`down`) ou monter la plateforme, depuis la plateforme ou
## le tableau (`unit`, null : sans condition de place). Renvoie faux si rien
## ne change.
func set_lift_down(down: bool, unit: Node3D = null) -> bool:
	if down == lift_down or lift_problem(unit) != "":
		return false
	_set_lift(down, true)
	return true


func _set_lift(down: bool, animate: bool) -> void:
	lift_down = down
	var goal := 0.0 if down else 1.0
	Sfx.play_at(&"clink", to_global(Vector3(LIFT.get_center().x, FLOOR_TOP, 0)), -2.0)
	if not animate:
		_pose_lift(goal)
		_lift_changed()
		return
	# Pendant la course, la plateforme n'est plus un sol : la navigation
	# évite le puits et ce qui est dessus voyage avec elle.
	lift_moving = true
	_lift_from = _lift_up
	_board_lift()
	_pose_lift(_lift_up)
	_lift_changed()
	var tween := create_tween()
	tween.tween_method(_move_lift, _lift_up, goal, LIFT_TIME * absf(goal - _lift_up)).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		lift_moving = false
		_pose_lift(goal)
		_leave_lift()
		Sfx.play_at(&"clink", to_global(Vector3(LIFT.get_center().x, lift_body.position.y, 0)), -4.0)
		_lift_changed())


func _lift_changed() -> void:
	EventBus.navigation_obstacle_moved.emit()
	EventBus.sight_blockers_changed.emit()


## Plateforme à la hauteur `up` (0 en bas, 1 en haut) ; vérins étirés
## jusqu'au plancher.
func _pose_lift(up: float) -> void:
	_lift_up = up
	var top := lerpf(LIFT_BOTTOM, FLOOR_TOP, up)
	lift_body.position = Vector3(0, top, 0)
	lift_body.collision_layer = 0 if not _solid else (LAYER_OBSTACLE if lift_moving else LAYER_FLOOR)
	var length := FLOOR_TOP - FLOOR_THICKNESS - top
	for jack in _jacks:
		if not is_instance_valid(jack):
			continue
		jack.visible = length > 0.05
		jack.scale = Vector3(1, maxf(length, 0.01), 1)
		jack.position.y = top + length * 0.5


## Plateforme à `up` ; ce qu'elle porte suit, les véhicules glissant à leur
## place (recentrés, redressés) pendant le premier tiers de la course.
func _move_lift(up: float) -> void:
	_pose_lift(up)
	var travel := absf(up - _lift_from) / maxf(absf((0.0 if lift_down else 1.0) - _lift_from), 0.001)
	var blend := smoothstep(0.0, 0.3, travel)
	for thing: Node3D in _lift_riders:
		if is_instance_valid(thing):
			var entry: Array = _lift_riders[thing]
			var place := (entry[0] as Transform3D).interpolate_with(entry[2] as Transform3D, blend)
			thing.global_transform = lift_body.global_transform * place


## Ce qui est sur la plateforme au départ : figé, emporté avec elle. Un
## véhicule y est recentré et redressé dans l'axe de l'appareil, son
## équipage avec lui.
func _board_lift() -> void:
	_lift_riders.clear()
	var to_lift := lift_body.global_transform.affine_inverse()
	var goals := {}
	for thing in _lift_things():
		if not thing is Sabre or not on_lift(thing.global_position + Vector3.UP * 0.3):
			continue
		goals[thing] = _squared_on_lift(thing)
	for thing in _lift_things():
		var start := to_lift * thing.global_transform
		var goal := start
		if goals.has(thing):
			goal = goals[thing]
		elif thing is Commando and goals.has((thing as Commando).riding):
			var vehicle := (thing as Commando).riding
			goal = (goals[vehicle] as Transform3D) * (vehicle.global_transform.affine_inverse() * thing.global_transform)
		elif not on_lift(thing.global_position + Vector3.UP * 0.3):
			continue
		if thing is Commando:
			(thing as Commando).stop()
		_lift_riders[thing] = [start, thing.process_mode, goal]
		thing.process_mode = Node.PROCESS_MODE_DISABLED


## Place de `vehicle` sur la plateforme (repère de la plateforme), cap
## arrondi au quart de tour le plus proche et caisse entièrement dessus.
func _squared_on_lift(vehicle: Node3D) -> Transform3D:
	var local := global_transform.affine_inverse() * vehicle.global_transform
	var forward := local.basis.z
	var yaw := snappedf(atan2(forward.x, forward.z), PI * 0.5)
	var half := _half_size(vehicle)
	var along_x := is_zero_approx(fposmod(yaw, PI))
	var extent := Vector2(half.x, half.y) if along_x else Vector2(half.y, half.x)
	var center := Vector2(
		clampf(local.origin.x, LIFT.position.x + extent.x + 0.1, LIFT.end.x - extent.x - 0.1),
		clampf(local.origin.z, LIFT.position.y + extent.y + 0.1, LIFT.end.y - extent.y - 0.1))
	var top := lift_body.position.y
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(center.x, local.origin.y - top, center.y))


func _leave_lift() -> void:
	for thing: Node3D in _lift_riders:
		if is_instance_valid(thing):
			thing.process_mode = _lift_riders[thing][1]
	_lift_riders.clear()


## Place où ranger `vehicle` envoyé en `target` dans la soute d'un Mantis
## posé (transformation au plancher, nez vers l'avant), ou null : la place
## libre à sa taille la plus proche de `target`, les places étroites
## d'abord (la large reste à un hexapode).
static func parking_for(vehicle: Sabre, target: Vector3) -> Variant:
	for node in vehicle.get_tree().get_nodes_in_group(GROUP):
		var ship := node as Mantis
		if ship == null or not ship.contains(target + Vector3.UP * 0.3):
			continue
		var half := vehicle.half_extent()
		var best := -1
		var best_score := INF
		var local := ship.to_local(target)
		for i in PARKING.size():
			var slot := PARKING[i]
			if half.x > slot.z + 0.05 or half.y > slot.w + 0.05 or not ship._slot_free(i, vehicle):
				continue
			var score := Vector2(local.x - slot.x, local.z - slot.y).length() + (100.0 if slot.z > 2.0 else 0.0)
			if score < best_score:
				best_score = score
				best = i
		if best < 0:
			return null
		var chosen := PARKING[best]
		return ship.global_transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(chosen.x, FLOOR_TOP, chosen.y))
	return null


## Vrai si aucun autre véhicule n'occupe la place `index` ni ne s'y rend.
func _slot_free(index: int, vehicle: Sabre) -> bool:
	var slot := PARKING[index]
	var area := Rect2(slot.x - slot.w, slot.y - slot.z, slot.w * 2.0, slot.z * 2.0).grow(0.3)
	for node in get_tree().get_nodes_in_group(Sabre.GROUP):
		var other := node as Sabre
		if other == null or other == vehicle:
			continue
		var spots: Array[Vector3] = [other.global_position]
		if other.has_meta(&"parking"):
			spots.append((other.get_meta(&"parking") as Transform3D).origin)
		for spot in spots:
			var local := to_local(spot)
			if area.has_point(Vector2(local.x, local.z)) and absf(local.y - FLOOR_TOP) < 1.5:
				return false
	return true


## Unités, corps et véhicules qui peuvent se trouver sur la plateforme ou
## dessous.
func _lift_things() -> Array[Node3D]:
	var things: Array[Node3D] = []
	for group: StringName in [&"commandos", &"vips", Enemy.ALL_GROUP, Sabre.GROUP]:
		for node in get_tree().get_nodes_in_group(group):
			var thing := node as Node3D
			if thing and not things.has(thing):
				things.append(thing)
	return things


## Ce qui empêche la plateforme de bouger (vide : rien) : quelqu'un dessous
## quand elle est en haut, ou un véhicule à cheval sur son bord.
func lift_blocker() -> String:
	var top := lift_body.position.y if lift_body else FLOOR_TOP
	var area := LIFT.grow(0.3)
	for thing in _lift_things():
		if thing is Commando and (thing as Commando).riding != null:
			continue
		var local := to_local(thing.global_position)
		var corners := _footprint(thing)
		var overlaps := false
		var inside := true
		for corner in corners:
			overlaps = overlaps or area.has_point(corner)
			inside = inside and LIFT.has_point(corner)
		overlaps = overlaps or area.has_point(Vector2(local.x, local.z))
		if not overlaps:
			continue
		if not lift_down and local.y < top - 1.0:
			return "quelqu'un sous l'ascenseur"
		# Centre sur la plateforme : elle recentre le véhicule au départ.
		if thing is Sabre and absf(local.y - top) < 1.0 and not inside and not LIFT.has_point(Vector2(local.x, local.z)):
			return "%s à cheval sur le bord" % thing.name
	return ""


## Demi-emprise au sol (largeur, longueur) : caisse d'un véhicule, ou un
## carré de 0,7 m pour une unité.
func _half_size(thing: Node3D) -> Vector2:
	if thing is Sabre:
		return (thing as Sabre).half_extent()
	return Vector2(0.35, 0.35)


## Coins de l'emprise au sol de `thing` (x, z dans le repère de l'appareil).
func _footprint(thing: Node3D) -> Array[Vector2]:
	var half := _half_size(thing)
	var corners: Array[Vector2] = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var world := thing.global_transform * Vector3(sx * half.x, 0, sz * half.y)
			var local := to_local(world)
			corners.append(Vector2(local.x, local.z))
	return corners


## Vrai si quelque chose (unité, corps, véhicule) est sur la plateforme.
func lift_occupied() -> bool:
	for thing in _lift_things():
		if on_lift(thing.global_position + Vector3.UP * 0.3):
			return true
	return false


# --- Décollage ----------------------------------------------------------------------

## Opérateurs vivants dans la soute (à pied ou dans un véhicule garé).
func passengers() -> Array[Commando]:
	var aboard: Array[Commando] = []
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and contains(unit.global_position + Vector3.UP * 0.3):
			aboard.append(unit)
	return aboard


## Raison pour laquelle on ne peut pas décoller (vide : c'est possible).
func take_off_problem() -> String:
	if not extraction:
		return "appareil verrouillé"
	if is_away or is_inbound:
		return "pas encore posé"
	if is_flying:
		return "déjà en vol"
	if lift_moving:
		return "ascenseur en mouvement"
	var aboard := passengers()
	if aboard.is_empty():
		return "personne à bord"
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and not aboard.has(unit):
			return "tous les opérateurs à bord"
	for path in required_cargo:
		var vehicle := get_node_or_null(path) as Node3D
		if vehicle == null or not contains(vehicle.global_position + Vector3.UP * 0.3):
			return "%s dans la soute" % (String(path.get_name(path.get_name_count() - 1)) if vehicle == null else vehicle.name)
	if lift_down and lift_occupied():
		return "quelqu'un sur l'ascenseur"
	if lift_down and lift_blocker() != "":
		return lift_blocker()
	var objectives := get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	if objectives and not objectives.done_except(String(objective_id)):
		return "objectifs en cours"
	return ""


## Décolle avec tout ce qui est dans la soute (`pilot` aux commandes) :
## ascenseur remonté, moteurs lancés, montée verticale, départ. Renvoie faux si
## c'est impossible (`take_off_problem`).
func take_off(pilot: Commando = null) -> bool:
	if take_off_problem() != "":
		return false
	if pilot:
		pilot.stop()
	# Avant `is_flying` : la soute ne contient plus rien en vol.
	_grab_cargo()
	_start_attitude(global_basis)
	is_flying = true
	if lift_down:
		_set_lift(false, true)
	set_stair_out(false)
	_set_jets(true)
	_engine_spool(true, SPIN_UP)
	_noise_left = 0.0
	var flight := create_tween()
	# Panneaux-moteurs basculés pour souffler vers le bas, montée à la
	# verticale, puis retour à l'horizontale pendant le départ nez en avant.
	flight.tween_property(self, "panel_tilt", 1.0, PANEL_TIME).set_trans(Tween.TRANS_SINE)
	flight.tween_interval(maxf(SPIN_UP, (LIFT_TIME + 0.2) if lift_moving else 0.0) - PANEL_TIME)
	flight.tween_callback(func() -> void: _set_solid(false))
	flight.tween_property(self, "global_position", global_position + Vector3.UP * HOVER_HEIGHT, HOVER_TIME).set_trans(Tween.TRANS_SINE)
	var goal := global_position + Vector3.UP * (HOVER_HEIGHT + CLIMB_HEIGHT) - global_basis.x * CLIMB_DISTANCE
	flight.tween_property(self, "global_position", goal, CLIMB_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	flight.parallel().tween_property(self, "panel_tilt", 0.0, CLIMB_TIME * 0.6).set_trans(Tween.TRANS_SINE)
	flight.tween_callback(_flown_away)
	return true


## Début d'un vol : assiette à plat sur le cap `basis`.
func _start_attitude(basis: Basis) -> void:
	_flight_basis = basis.orthonormalized()
	_last_pos = Vector3.INF
	_vel = Vector3.ZERO
	_settle_frames = 4
	_acc = Vector3.ZERO
	_pitch = 0.0
	_roll = 0.0


## Assiette d'après le mouvement mesuré : nez en avant au départ, cabré à
## l'arrondi de l'arrivée, à plat en montée ou descente verticale.
func _update_attitude(delta: float) -> void:
	if delta <= 0.0:
		return
	var here := global_position
	if _last_pos == Vector3.INF:
		_last_pos = here
	var measured := (here - _last_pos) / delta
	_last_pos = here
	# Premières images (approche déjà lancée) : pas d'accélération.
	if _settle_frames > 0:
		_settle_frames -= 1
	else:
		_acc = _acc.lerp((measured - _vel) / delta, 1.0 - exp(-ACCEL_SMOOTHING * delta))
	_vel = measured
	var forward := -_flight_basis.x.normalized()
	var side := _flight_basis.z.normalized()
	var pitch := atan(_acc.dot(forward) / 9.81) * ATTITUDE_GAIN + _vel.dot(forward) * CRUISE_PITCH
	var roll := -atan(_acc.dot(side) / 9.81) * ATTITUDE_GAIN
	var blend := 1.0 - exp(-ATTITUDE_RATE * delta)
	_pitch = lerpf(_pitch, clampf(pitch, -PITCH_LIMIT, PITCH_LIMIT), blend)
	_roll = lerpf(_roll, clampf(roll, -ROLL_LIMIT, ROLL_LIMIT), blend)
	global_basis = _flight_basis * Basis(Vector3.BACK, _pitch) * Basis(Vector3.RIGHT, _roll)


## Un opérateur au poste de pilotage prend le journal de bord.
func _check_logbook(unit: Commando) -> void:
	if logbook_taken or logbook_objective == &"" or unit.riding != null:
		return
	var at := to_global(LOGBOOK)
	if Vector2(unit.global_position.x - at.x, unit.global_position.z - at.z).length() > LOGBOOK_REACH:
		return
	_take_logbook(true)
	unit.flash_message("Journal de bord récupéré")
	Sfx.play_at(&"clink", at, -6.0)
	EventBus.objective_completed.emit(logbook_objective)


func _take_logbook(taken: bool) -> void:
	logbook_taken = taken
	if is_instance_valid(_logbook):
		_logbook.visible = not taken


## Tout ce qui est dans la soute part avec l'appareil : opérateurs, VIP,
## ennemis (corps compris) et véhicules garés, figés.
func _grab_cargo() -> void:
	_carried.clear()
	for group: StringName in [&"commandos", &"vips", Enemy.ALL_GROUP, Sabre.GROUP]:
		for node in get_tree().get_nodes_in_group(group):
			var thing := node as Node3D
			if thing == null or _carried.has(thing) or not contains(thing.global_position + Vector3.UP * 0.3):
				continue
			if thing is Commando:
				(thing as Commando).stop()
			thing.process_mode = Node.PROCESS_MODE_DISABLED
			_carried[thing] = global_transform.affine_inverse() * thing.global_transform


func _carry() -> void:
	for thing: Node3D in _carried:
		if is_instance_valid(thing):
			thing.global_transform = global_transform * (_carried[thing] as Transform3D)


func _flown_away() -> void:
	_carry()
	if objective_id != &"":
		EventBus.objective_completed.emit(objective_id)
	EventBus.mission_ended.emit(true, "RÉUSSITE — Mantis volé, équipe extraite")


func _set_jets(on: bool) -> void:
	for jet in _exhausts:
		if is_instance_valid(jet):
			jet.visible = on


## Corps solides (posé) ou fantômes (absent, en vol) : la navigation est
## recalculée.
func _set_solid(solid: bool) -> void:
	_solid = solid
	for child in get_children():
		var body := child as StaticBody3D
		if body == null:
			continue
		if not body.has_meta(&"layer"):
			body.set_meta(&"layer", body.collision_layer)
		body.collision_layer = int(body.get_meta(&"layer")) if solid else 0
	# Ampoules : on ne brise pas celles d'un appareil absent ou en vol.
	for holder in _lamps:
		var lamp := _lamp_of(holder)
		if lamp:
			lamp.collision_layer = StreetLamp.LAYER if solid else 0
	if lift_body:
		_pose_lift(_lift_up)
	_pose_stair(stair_out)
	EventBus.navigation_obstacle_moved.emit()
	EventBus.sight_blockers_changed.emit()


# --- Arrivée avec renforts --------------------------------------------------------

func _count_down(delta: float) -> void:
	arrival_left -= delta
	if not _warned and arrival_left <= ARRIVAL_WARNING:
		_warned = true
		EventBus.radio_message.emit("(ennemie) le Mantis %s arrive avec des renforts dans %d secondes." % [hull_number, ceili(maxf(arrival_left, 0.0))])
	if arrival_left <= 0.0:
		_fly_in()


func _on_alert_changed(level: GameState.AlertLevel) -> void:
	if level == GameState.AlertLevel.ALARM and is_away and arrive_on_alarm and arrival_left > ALARM_DELAY:
		arrival_left = ALARM_DELAY
		_warned = true
		EventBus.radio_message.emit("(ennemie) alerte : le Mantis %s décolle avec des renforts, arrivée dans %d secondes." % [hull_number, int(ALARM_DELAY)])


## Approche nez en avant jusqu'au-dessus de sa place.
func _fly_in() -> void:
	is_away = false
	is_inbound = true
	visible = true
	_start_attitude(_landing.basis)
	_set_jets(true)
	_engine_spool(true, 1.0)
	var forward := -_landing.basis.x.normalized()
	var hover := _landing.origin + Vector3.UP * HOVER_HEIGHT
	global_position = hover - forward * APPROACH_DISTANCE + Vector3.UP * (APPROACH_HEIGHT - HOVER_HEIGHT)
	var flight := create_tween()
	_flight = flight
	flight.tween_property(self, "global_position", hover, APPROACH_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	flight.tween_callback(_over_landing)


## Au-dessus de sa place : il attend qu'aucun opérateur ne soit dessous,
## puis descend.
func _over_landing() -> void:
	if destroyed:
		return
	if _commando_below():
		get_tree().create_timer(0.5, false).timeout.connect(_over_landing)
		return
	var flight := create_tween()
	_flight = flight
	flight.tween_property(self, "global_position", _landing.origin, DESCENT_TIME).set_trans(Tween.TRANS_SINE)
	flight.parallel().tween_property(self, "panel_tilt", 1.0, PANEL_TIME).set_trans(Tween.TRANS_SINE)
	flight.tween_callback(_touched_down)


func _footprint_has(point: Vector3) -> bool:
	var local := _landing.affine_inverse() * point
	return local.x > NOSE_TIP - 1.0 and local.x < HULL_END + 1.0 \
			and absf(local.z) < FOOTPRINT_HALF


func _commando_below() -> bool:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and _footprint_has(unit.global_position):
			return true
	return false


## Posé : solide, renforts sur la plateforme, qui descend, puis ils
## s'en vont.
func _touched_down() -> void:
	is_inbound = false
	arrived = true
	global_transform = _landing
	_set_jets(false)
	_engine_spool(false, SPIN_UP)
	# Ennemis restés dessous : écartés sur le côté.
	for node in get_tree().get_nodes_in_group(Enemy.ALL_GROUP):
		var enemy := node as Node3D
		if enemy and _footprint_has(enemy.global_position):
			var local := to_local(enemy.global_position)
			local.z = (HOLD.size.y * 0.5 + WALL + 2.5) * (1.0 if local.z >= 0.0 else -1.0)
			enemy.global_position = to_global(local)
	_set_solid(true)
	set_stair_out(true)
	create_tween().tween_property(self, "panel_tilt", 0.0, PANEL_TIME).set_trans(Tween.TRANS_SINE)
	EventBus.radio_message.emit("(ennemie) le Mantis %s s'est posé : %d hommes débarquent." % [hull_number, reinforcements])
	_spawn_reinforcements()
	_set_lift(true, true)
	get_tree().create_timer(LIFT_TIME + 0.6, false).timeout.connect(_unload)


## Point autour duquel les renforts prennent position.
func reinforcement_goal() -> Vector3:
	var target := get_node_or_null(reinforcement_target) as Node3D if not reinforcement_target.is_empty() else null
	if target:
		return target.global_position
	return to_global(Vector3(HULL_END + 8.0, 0, 0))


## Postes des renforts : en cercle autour du point visé, tournés vers
## l'extérieur. (monde, cap)
func reinforcement_posts() -> Array:
	var posts: Array = []
	var goal := reinforcement_goal()
	for i in reinforcements:
		var angle := TAU * float(i) / maxf(1.0, float(reinforcements))
		var out := Vector3(cos(angle), 0, sin(angle))
		posts.append([goal + out * POST_SPREAD, atan2(-out.x, -out.z)])
	return posts


## Soldats en rangs sur la plateforme de l'ascenseur, en haut.
func _spawn_reinforcements() -> void:
	var scene := load(ENEMY_SCENE) as PackedScene
	var parent := get_tree().current_scene.get_node_or_null(^"Enemies") if get_tree().current_scene else null
	if parent == null:
		parent = get_parent()
	for i in reinforcements:
		var enemy := scene.instantiate() as Enemy
		enemy.stationary = true
		enemy.name = "%sTrooper%d" % [name, i + 1]
		parent.add_child(enemy)
		enemy.global_position = to_global(Vector3(LIFT.end.x - 1.5 - float(i / 2) * 1.6, FLOOR_TOP, -1.2 if i % 2 == 0 else 1.2))
		enemy.global_rotation.y = global_rotation.y - PI * 0.5
		_spawned.append(enemy)


## Les renforts quittent la plateforme, l'un après l'autre : vers leur
## poste, ou vers l'alerte en cours.
func _unload() -> void:
	if departs_after_unload:
		get_tree().create_timer(DEPART_DELAY, false).timeout.connect(_depart)
	var posts := reinforcement_posts()
	for i in _spawned.size():
		var enemy := _spawned[i]
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue
		var post: Array = posts[i]
		get_tree().create_timer(UNLOAD_STAGGER * i, false).timeout.connect(_send_trooper.bind(enemy, post[0], post[1]))


## Départ à vide : plateforme remontée, montée à la verticale, puis départ
## nez en avant jusqu'à disparaître ; pas tant qu'un opérateur est à bord,
## sur la plateforme ou dessous.
func _depart() -> void:
	if destroyed or departed or _leaving or not arrived:
		return
	if _commando_aboard() or _commando_below():
		get_tree().create_timer(DEPART_RETRY, false).timeout.connect(_depart)
		return
	_leaving = true
	if lift_down:
		_set_lift(false, true)
	set_stair_out(false)
	_set_jets(true)
	_engine_spool(true, SPIN_UP)
	EventBus.radio_message.emit("(ennemie) le Mantis %s repart." % hull_number)
	var flight := create_tween()
	_flight = flight
	flight.tween_property(self, "panel_tilt", 1.0, PANEL_TIME).set_trans(Tween.TRANS_SINE)
	flight.tween_interval(maxf(SPIN_UP, LIFT_TIME + 0.2) - PANEL_TIME)
	flight.tween_callback(func() -> void:
		_start_attitude(global_basis)
		is_flying = true
		_set_solid(false))
	flight.tween_property(self, "global_position", _landing.origin + Vector3.UP * HOVER_HEIGHT, HOVER_TIME).set_trans(Tween.TRANS_SINE)
	var goal := _landing.origin + Vector3.UP * (HOVER_HEIGHT + CLIMB_HEIGHT) - _landing.basis.x.normalized() * CLIMB_DISTANCE * 2.0
	flight.tween_property(self, "global_position", goal, CLIMB_TIME * 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	flight.parallel().tween_property(self, "panel_tilt", 0.0, CLIMB_TIME * 0.6).set_trans(Tween.TRANS_SINE)
	flight.tween_callback(_gone)


## Reparti : absent pour de bon (invisible, sans collision, silencieux).
func _gone() -> void:
	_leaving = false
	is_flying = false
	departed = true
	visible = false
	_set_jets(false)
	if _engine:
		_engine.stop()
	_set_solid(false)


func _commando_aboard() -> bool:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and (contains(unit.global_position + Vector3.UP * 0.3) or on_lift(unit.global_position + Vector3.UP * 0.3)):
			return true
	return false


# --- Dégâts (Mantis de renforts) ------------------------------------------------

## Balle reçue sur la coque : seul le Mantis de renforts (`arrives`)
## l'encaisse ; celui qu'on vient voler reste intact (objectif).
func take_shot(damage: float, _at: Vector3, _from: Vector3) -> void:
	_damage(damage * BULLET_SHARE)


## Souffle d'une explosion (`Explosion`) : d'autant plus fort qu'il est
## proche de la coque.
func blast(at: Vector3, radius: float) -> void:
	var distance := maxf(Vector2(at.x - global_position.x, at.z - global_position.z).length() - BLAST_REACH, 0.0)
	if distance > radius:
		return
	_damage(STRUCTURE * BLAST_SHARE * (1.0 - distance / maxf(radius, 0.1)))


func _damage(amount: float) -> void:
	if not arrives or destroyed or departed or is_away or amount <= 0.0:
		return
	var before := structure
	structure = maxf(structure - amount, 0.0)
	if before >= STRUCTURE and structure < STRUCTURE:
		EventBus.radio_message.emit("(ennemie) le Mantis %s est touché !" % hull_number)
	if structure <= STRUCTURE * SMOKE_SHARE and _smoke == null:
		_smoke = _make_fire(false)
		add_child(_smoke)
	if structure <= 0.0:
		destroy()


## Abattu : en vol, il tombe là où il est (ceux encore à bord sont perdus) ;
## au sol, il explose et brûle. L'épave reste, solide.
func destroy() -> void:
	if destroyed:
		return
	destroyed = true
	structure = 0.0
	if _flight:
		_flight.kill()
		_flight = null
	_leaving = false
	_set_jets(false)
	_engine_spool(false, 1.5)
	EventBus.radio_message.emit("(ennemie) le Mantis %s est abattu !" % hull_number)
	if global_position.y - _landing.origin.y > 0.5:
		var fall := create_tween()
		fall.tween_property(self, "global_position", Vector3(global_position.x, _landing.origin.y, global_position.z), FALL_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_callback(_crash)
	else:
		_crash()


## Au sol : explosions, coque calcinée, feux ; solide (la navigation le
## contourne).
func _crash() -> void:
	is_inbound = false
	is_flying = false
	global_basis = _flight_basis if _flight_basis != Basis.IDENTITY else _landing.basis
	for x: float in [-14.0, 2.0, 20.0]:
		Explosion.detonate(get_parent(), to_global(Vector3(x, 3.0, 0.0)), 9.0, 120.0, 60.0)
	_set_wreck_look()
	_set_solid(true)


func _set_wreck_look() -> void:
	# Plus de courant : lampes éteintes.
	for holder in _lamps:
		var light := holder.get_node_or_null(^"Light") as Light3D
		if light:
			light.visible = false
		var bulb := holder.get_node_or_null(^"Bulb") as Node3D
		if bulb:
			bulb.visible = false
	var hull := _hull_material()
	hull.albedo_texture = null
	hull.albedo_color = Color(0.13, 0.12, 0.11)
	hull.metallic = 0.0
	hull.roughness = 1.0
	for x: float in [-14.0, 2.0, 20.0]:
		var fire := _make_fire(true)
		fire.position = Vector3(x, 6.0, 0.0)
		add_child(fire)
	if _smoke:
		_smoke.queue_free()
		_smoke = null


## Feu (flammes et fumée) ou fumée seule.
func _make_fire(flames: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "Fire" if flames else "Smoke"
	root.position = Vector3(0.0, 8.0, 0.0)
	if flames:
		var fire := Viper.make_fire()
		fire.scale = Vector3.ONE * 2.5
		root.add_child(fire)
		fire.emitting = true
	var smoke := CPUParticles3D.new()
	smoke.amount = 24
	smoke.lifetime = 4.0
	smoke.direction = Vector3.UP
	smoke.spread = 12.0
	smoke.gravity = Vector3(0.6, 2.0, 0.0)
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 2.0
	smoke.scale_amount_min = 2.0
	smoke.scale_amount_max = 4.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.15, 0.14, 0.13, 0.7))
	ramp.set_color(1, Color(0.3, 0.3, 0.3, 0.0))
	smoke.color_ramp = ramp
	var puff := SphereMesh.new()
	puff.radius = 0.5
	puff.height = 1.0
	puff.radial_segments = 6
	puff.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = material
	smoke.mesh = puff
	root.add_child(smoke)
	return root


static func _send_trooper(enemy: Enemy, at: Vector3, yaw: float) -> void:
	if not is_instance_valid(enemy) or enemy.is_dead:
		return
	enemy.set_post(at, yaw)
	if GameState.alert_level == GameState.AlertLevel.ALARM:
		enemy.hear_alarm(at)
	elif enemy.state == Enemy.State.PATROL:
		enemy.walking_home = true
		enemy._begin_return()


# --- Sauvegarde rapide ------------------------------------------------------------

## Les renforts débarqués, créés en cours de partie, sont gardés ici (leur
## propre état, `Enemy.save_state`) : au chargement, ils sont recréés puis
## le reprennent (morts, blessés, ligotés, où ils étaient).
func save_state() -> Dictionary:
	var troopers: Array = []
	for enemy in _spawned:
		troopers.append(enemy.save_state() if is_instance_valid(enemy) else null)
	return {"lift": lift_down, "away": is_away, "left": arrival_left, "warned": _warned,
		"arrived": arrived or is_inbound, "troopers": troopers, "structure": structure,
		"destroyed": destroyed, "departed": departed or _leaving, "logbook": logbook_taken,
		"wreck": [global_position.x, global_position.y, global_position.z] if destroyed else []}


## Un Mantis en approche est rechargé posé ; ses renforts reviennent à leur
## poste, puis reprennent l'état sauvegardé (ceux en approche n'en ont pas
## encore : ils restent à leur poste).
func load_state(data: Dictionary) -> void:
	arrival_left = data.get("left", arrival_left)
	_warned = data.get("warned", false)
	if data.get("arrived", false) and arrives and not arrived:
		is_away = false
		is_inbound = false
		arrived = true
		visible = true
		global_transform = _landing
		_set_jets(false)
		panel_tilt = 0.0
		_set_solid(true)
		set_stair_out(true, false)
		_spawn_reinforcements()
		var posts := reinforcement_posts()
		for i in _spawned.size():
			_spawned[i].global_position = posts[i][0]
			_spawned[i].global_rotation.y = posts[i][1]
			_spawned[i].set_post(posts[i][0], posts[i][1])
		var troopers: Array = data.get("troopers", [])
		for i in mini(troopers.size(), _spawned.size()):
			if troopers[i] is Dictionary:
				_spawned[i].load_state(troopers[i])
			elif troopers[i] == null and i < troopers.size():
				# Disparu de la partie (corps retiré) : il ne revient pas.
				_spawned[i].queue_free()
	var down: bool = data.get("lift", lift_down)
	if down != lift_down and not is_away:
		_set_lift(down, false)
	_take_logbook(data.get("logbook", false))
	structure = data.get("structure", STRUCTURE)
	if structure <= STRUCTURE * SMOKE_SHARE and structure > 0.0 and _smoke == null:
		_smoke = _make_fire(false)
		add_child(_smoke)
	if data.get("destroyed", false) and not destroyed:
		# Épave à sa place, sans les explosions.
		destroyed = true
		is_away = false
		is_inbound = false
		visible = true
		global_transform = _landing
		var at: Array = data.get("wreck", [])
		if at.size() == 3:
			global_position = Vector3(at[0], at[1], at[2])
		_set_jets(false)
		_set_wreck_look()
		_set_solid(true)
	elif data.get("departed", false) and not departed:
		# Reparti (ou en train de repartir) : absent pour de bon.
		is_away = false
		_gone()


func _build() -> void:
	_exhausts.clear()
	_lamps.clear()
	_panel_pivots.clear()
	_jacks.clear()
	_build_floor()
	_build_lift()
	_build_walls()
	_build_roof()
	_build_interior()
	_build_cockpit()
	_build_model()
	_build_gear()


# --- Soute -----------------------------------------------------------------------

## Plancher de la soute, percé du puits de l'ascenseur au fond, et passerelle
## de la porte latérale.
func _build_floor() -> void:
	var body := _body("HoldFloor", LAYER_FLOOR)
	var x0 := HOLD.position.x
	var half := HOLD.size.y * 0.5 + WALL
	_floor_slab(body, Rect2(x0, -half, LIFT.position.x - x0, half * 2.0))
	for side: float in [-1.0, 1.0]:
		var z0 := LIFT.end.y if side > 0.0 else -half
		_floor_slab(body, Rect2(LIFT.position.x, z0, LIFT.size.x, half - LIFT.end.y))
	# Rails d'arrimage, bandes jaunes au bord du puits.
	for z: float in [-3.6, -1.2, 1.2, 3.6]:
		_mesh(body, Vector3(LIFT.position.x - x0 - 0.9, 0.03, 0.12), Vector3((x0 + LIFT.position.x) * 0.5, FLOOR_TOP + 0.02, z), _mat(DARK))
	# Places de parking, peintes au sol.
	for slot: Vector4 in PARKING:
		var y := FLOOR_TOP + 0.022
		for side: float in [-1.0, 1.0]:
			_mesh(body, Vector3(slot.w * 2.0, 0.02, 0.1), Vector3(slot.x, y, slot.y + side * slot.z), _mat(YELLOW))
			_mesh(body, Vector3(0.1, 0.02, slot.z * 2.0), Vector3(slot.x + side * slot.w, y, slot.y), _mat(YELLOW))
	for i in 7:
		var z := LIFT.position.y + 0.64 + i * 1.29
		_mesh(body, Vector3(0.5, 0.03, 0.6), Vector3(LIFT.position.x - 0.3, FLOOR_TOP + 0.025, z), _mat(YELLOW if i % 2 == 0 else DARK))
	_build_airstair(half)


## Escalier escamotable de la porte latérale (flanc +Z, à l'arrière
## gauche) : palier fixe devant la porte, puis deux volées articulées de
## marches horizontales en caillebotis à nez jaunes, entre deux limons, et
## mains courantes à montants. Pour le vol (`set_stair_out`), les mains
## courantes se couchent sur les marches, la volée du bas se replie sous
## celle du haut, l'ensemble se met à plat sous le seuil et coulisse dans
## sa soute, sous le plancher ; la trappe de la soute et la porte
## coulissante se ferment ensuite. On y marche sur une pente (sol de
## marche invisible, `_stair_floor`) ; le dessous est fermé à la navigation.
func _build_airstair(half: float) -> void:
	var door_mid := DOOR_X + DOOR_WIDTH * 0.5
	var steel := _mat(STEEL, 0.5)
	var grate := _mat(DARK.lightened(0.15), 0.7)
	var yellow := _mat(YELLOW)
	var run := (GANGWAY_RUN - STAIR_LANDING) / STAIR_STEPS
	var rise := FLOOR_TOP / STAIR_STEPS
	var hinge := Vector3(door_mid, FLOOR_TOP, half + STAIR_LANDING)
	var slope := atan2(FLOOR_TOP, GANGWAY_RUN - STAIR_LANDING)
	var length := Vector2(GANGWAY_RUN - STAIR_LANDING, FLOOR_TOP).length()
	var step_length := length / STAIR_STEPS
	var w := GANGWAY_WIDTH
	# Palier articulé au seuil de la porte (tôle, garde-corps repliables,
	# charnières) ; les volées s'articulent à son bord.
	_stair_landing = Node3D.new()
	_stair_landing.name = "StairLanding"
	_stair_landing.position = Vector3(door_mid, FLOOR_TOP, half)
	add_child(_stair_landing)
	_mesh(_stair_landing, Vector3(w, 0.2, STAIR_LANDING), Vector3(0, -0.1, STAIR_LANDING * 0.5), steel)
	_mesh(_stair_landing, Vector3(w - 0.16, 0.02, STAIR_LANDING - 0.1), Vector3(0, 0.005, STAIR_LANDING * 0.5), grate)
	_cylinder(_stair_landing, 0.07, w - 0.1, Vector3(0, -0.12, 0), _mat(DARK), Basis(Vector3.BACK, PI * 0.5))
	_cylinder(_stair_landing, 0.06, w - 0.1, Vector3(0, -0.12, STAIR_LANDING), _mat(DARK), Basis(Vector3.BACK, PI * 0.5))
	for side: float in [-1.0, 1.0]:
		var guard := Node3D.new()
		guard.name = "Rail"
		guard.position = Vector3(side * (w * 0.5 - 0.04), 0.0, 0.0)
		_stair_landing.add_child(guard)
		guard.set_meta(&"side", side)
		_stair_rails.append(guard)
		_strut(guard, Vector3(0, 0, STAIR_LANDING - 0.05), Vector3(0, 1.0, STAIR_LANDING - 0.05), 0.035, yellow)
		_strut(guard, Vector3(0, 1.0, 0.05), Vector3(0, 1.0, STAIR_LANDING - 0.05), 0.035, yellow)
	# Volées : repère de la volée (x en travers, z vers le bas de la pente, y
	# perpendiculaire), articulée au bord du palier.
	_stair_upper = Node3D.new()
	_stair_upper.name = "StairUpper"
	_stair_upper.position = Vector3(0, 0, STAIR_LANDING)
	_stair_landing.add_child(_stair_upper)
	var split := STAIR_UPPER_STEPS * step_length
	_stair_lower = Node3D.new()
	_stair_lower.name = "StairLower"
	_stair_lower.position = Vector3(0, -STAIR_FOLD_DROP, split)
	_stair_upper.add_child(_stair_lower)
	var deployed := Transform3D(Basis(Vector3.RIGHT, slope), hinge)
	for section in 2:
		var parent := _stair_upper if section == 0 else _stair_lower
		var offset := Vector3.ZERO if section == 0 else Vector3(0, -STAIR_FOLD_DROP, split)
		var z0 := 0.0 if section == 0 else split
		var z1 := split if section == 0 else length
		# Repère de la volée → repère du Mantis (posée), pour les marches,
		# horizontales une fois l'escalier sorti.
		var to_section := (deployed * Transform3D(Basis.IDENTITY, offset)).affine_inverse()
		# Limons : de part et d'autre, sous et au-dessus de la ligne des nez.
		for side: float in [-1.0, 1.0]:
			_mesh(parent, Vector3(0.08, 0.55, z1 - z0), Vector3(side * (w * 0.5 - 0.04), 0.0, (z0 + z1) * 0.5) - offset, steel)
		for k in STAIR_STEPS - 1:
			var inside := k < STAIR_UPPER_STEPS if section == 0 else k >= STAIR_UPPER_STEPS
			if not inside:
				continue
			var top := FLOOR_TOP - rise * (k + 1)
			var z_from := hinge.z + run * k
			var tread := to_section * Transform3D(Basis.IDENTITY, Vector3(door_mid, top - 0.03, z_from + run * 0.5))
			_mesh(parent, Vector3(w - 0.16, 0.06, run + 0.04), tread.origin, grate, tread.basis)
			var nose := to_section * Transform3D(Basis.IDENTITY, Vector3(door_mid, top - 0.02, z_from + run - 0.03))
			_mesh(parent, Vector3(w - 0.16, 0.065, 0.06), nose.origin, yellow, nose.basis)
		# Mains courantes repliables : montants et lisse sur un axe le long du
		# limon (couchées vers l'intérieur pour le vol).
		for side: float in [-1.0, 1.0]:
			var rail := Node3D.new()
			rail.name = "Rail"
			rail.position = Vector3(side * (w * 0.5 - 0.04), 0.28, 0.0) - Vector3(0, offset.y, 0)
			parent.add_child(rail)
			rail.set_meta(&"side", side)
			_stair_rails.append(rail)
			var posts := 3
			for p in posts:
				var z := lerpf(z0 + 0.15, z1 - 0.15, float(p) / (posts - 1)) - offset.z
				_strut(rail, Vector3(0, 0, z), Vector3(0, 0.95, z), 0.03, yellow)
			_strut(rail, Vector3(0, 0.95, z0 + 0.1 - offset.z), Vector3(0, 0.95, z1 - 0.1 - offset.z), 0.035, yellow)
		if section == 1:
			# Patins au pied de l'escalier.
			for side: float in [-1.0, 1.0]:
				_mesh(parent, Vector3(0.22, 0.08, 0.3), Vector3(side * (w * 0.5 - 0.04), -0.3, length - 0.1) - offset, _mat(DARK))
		else:
			# Ferrures de l'articulation entre les volées.
			for side: float in [-1.0, 1.0]:
				_mesh(parent, Vector3(0.1, STAIR_FOLD_DROP + 0.1, 0.16), Vector3(side * (w * 0.5 - 0.04), -STAIR_FOLD_DROP * 0.5, split), _mat(DARK))
	# Sol de marche : palier puis pente, à mi-hauteur des marches.
	_stair_floor = _body("Gangway", LAYER_FLOOR)
	_collide(_stair_floor, Vector3(w, 0.25, STAIR_LANDING), Vector3(door_mid, FLOOR_TOP - 0.125, half + STAIR_LANDING * 0.5))
	var high := hinge + Vector3(0, -rise * 0.5, 0)
	var low := Vector3(door_mid, 0.0, half + GANGWAY_RUN)
	var forward := (low - high).normalized()
	var side := Vector3.UP.cross(Vector3(forward.x, 0, forward.z).normalized()).normalized()
	var up := forward.cross(side)
	_collide(_stair_floor, Vector3(w, 0.2, high.distance_to(low)), (high + low) * 0.5 - up * 0.1, Basis(side, up, forward))
	# Dessous fermé en gradins : on ne passe pas sous l'escalier (le chemin
	# du dessous croiserait celui du dessus). Sans maillage : l'escalier est
	# ajouré.
	_stair_base = _body("GangwayBase", LAYER_OBSTACLE)
	var blocks := 5
	for b in blocks:
		var zb0 := hinge.z + (GANGWAY_RUN - STAIR_LANDING) * float(b) / blocks
		var zb1 := hinge.z + (GANGWAY_RUN - STAIR_LANDING) * float(b + 1) / blocks
		var height := FLOOR_TOP * (1.0 - float(b + 1) / blocks) - 0.25
		if height > 0.1:
			_collide(_stair_base, Vector3(w - 0.1, height, zb1 - zb0), Vector3(door_mid, height * 0.5, (zb0 + zb1) * 0.5))
	# Soute de l'escalier sous le seuil (fond sombre) et sa trappe, qui
	# bascule vers le bas ; porte coulissante sur le flanc, qui glisse vers
	# l'arrière le long de ses rails.
	var bay_top := FLOOR_TOP - FLOOR_THICKNESS
	var bay_bottom := FLOOR_TOP - STAIR_BAY_LINE - 1.15
	var bay_mid := (bay_top + bay_bottom) * 0.5
	var bay_back := half - STAIR_BAY_DEPTH - 0.5
	var bay_len := half - bay_back
	var recess := _mat(DARK)
	# Caisson fermé (fond, côtés, cloison du bout) : l'escalier rentré ne se
	# voit pas sous la coque.
	_mesh(self, Vector3(w + 0.3, 0.06, bay_len), Vector3(door_mid, bay_bottom - 0.03, (half + bay_back) * 0.5), _mat(SAND_DARK))
	for jamb: float in [-1.0, 1.0]:
		_mesh(self, Vector3(0.06, bay_top - bay_bottom, bay_len), Vector3(door_mid + jamb * (w * 0.5 + 0.12), bay_mid, (half + bay_back) * 0.5), _mat(SAND_DARK))
	_mesh(self, Vector3(w + 0.1, bay_top - bay_bottom, 0.06), Vector3(door_mid, bay_mid, bay_back), recess)
	for jamb: float in [-1.0, 1.0]:
		_mesh(self, Vector3(0.1, bay_top - bay_bottom + 0.1, 0.12), Vector3(door_mid + jamb * (w * 0.5 + 0.1), bay_mid, half + 0.02), yellow)
	_stair_flap = Node3D.new()
	_stair_flap.name = "StairFlap"
	_stair_flap.position = Vector3(door_mid, bay_bottom, half + 0.06)
	add_child(_stair_flap)
	_mesh(_stair_flap, Vector3(w + 0.1, bay_top - bay_bottom, 0.06), Vector3(0, (bay_top - bay_bottom) * 0.5, 0), _mat(SAND))
	_mesh(_stair_flap, Vector3(w - 0.3, 0.06, 0.03), Vector3(0, (bay_top - bay_bottom) * 0.5, 0.04), yellow)
	var leaf_z := half + 0.14
	_mesh(self, Vector3(DOOR_WIDTH * 2.0 + 0.5, 0.08, 0.1), Vector3(DOOR_X + DOOR_WIDTH, FLOOR_TOP + DOOR_HEIGHT + 0.12, leaf_z), steel)
	_mesh(self, Vector3(DOOR_WIDTH * 2.0 + 0.5, 0.06, 0.08), Vector3(DOOR_X + DOOR_WIDTH, FLOOR_TOP - 0.06, leaf_z - 0.02), steel)
	_stair_door = Node3D.new()
	_stair_door.name = "SideDoor"
	add_child(_stair_door)
	_mesh(_stair_door, Vector3(DOOR_WIDTH + 0.16, DOOR_HEIGHT + 0.1, 0.08), Vector3(door_mid, FLOOR_TOP + DOOR_HEIGHT * 0.5, leaf_z), _mat(SAND))
	_mesh(_stair_door, Vector3(0.35, 0.45, 0.03), Vector3(door_mid, FLOOR_TOP + DOOR_HEIGHT * 0.72, leaf_z + 0.05), _mat(DARK))
	_mesh(_stair_door, Vector3(0.06, 0.4, 0.06), Vector3(door_mid - DOOR_WIDTH * 0.5 + 0.15, FLOOR_TOP + DOOR_HEIGHT * 0.45, leaf_z + 0.07), _mat(DARK))
	for y: float in [0.25, DOOR_HEIGHT - 0.25]:
		_mesh(_stair_door, Vector3(DOOR_WIDTH, 0.05, 0.03), Vector3(door_mid, FLOOR_TOP + y, leaf_z + 0.05), yellow)
	_stair_upper.set_meta(&"slope", slope)
	_pose_stair(stair_out)


## Escalier à `out` (1 : sorti, 0 : rentré). Pour rentrer : mains courantes
## couchées (de 1 à 0,75), volée du bas repliée sous celle du haut (jusqu'à
## 0,4), puis le palier se relève au seuil et la volée se met dans son
## prolongement : l'ensemble se plaque debout contre le flanc, devant la
## porte (jusqu'à 0). On n'y marche que sorti.
func _pose_stair(out: float) -> void:
	stair_out = out
	if _stair_upper == null:
		return
	var rails := clampf((out - 0.85) / 0.15, 0.0, 1.0)
	var fold := clampf((out - 0.65) / 0.2, 0.0, 1.0)
	var swing := smoothstep(0.0, 1.0, clampf((out - 0.42) / 0.23, 0.0, 1.0))
	var slide := smoothstep(0.0, 1.0, clampf((out - 0.15) / 0.27, 0.0, 1.0))
	var shut := 1.0 - smoothstep(0.0, 1.0, clampf(out / 0.15, 0.0, 1.0))
	var slope: float = _stair_upper.get_meta(&"slope", 0.55)
	var half := HOLD.size.y * 0.5 + WALL
	var sill := Vector3(DOOR_X + DOOR_WIDTH * 0.5, FLOOR_TOP, half)
	# À plat sous le seuil (en même temps que la volée se couche), puis
	# poussé dans sa soute.
	var low := sill + Vector3(0, -STAIR_BAY_LINE, 0)
	_stair_landing.position = low.lerp(sill, swing) + Vector3(0, 0, -STAIR_BAY_DEPTH * (1.0 - slide))
	_stair_landing.basis = Basis.IDENTITY
	_stair_upper.basis = Basis(Vector3.RIGHT, lerpf(0.0, slope, swing))
	_stair_door.position = Vector3(DOOR_WIDTH + 0.2, 0, 0) * (1.0 - shut)
	_stair_flap.basis = Basis(Vector3.RIGHT, PI * 0.5 * (1.0 - shut))
	_stair_landing.visible = slide > 0.0
	_stair_lower.basis = Basis(Vector3.RIGHT, lerpf(PI, 0.0, smoothstep(0.0, 1.0, fold)))
	for rail in _stair_rails:
		if is_instance_valid(rail):
			rail.basis = Basis(Vector3.BACK, float(rail.get_meta(&"side", 1.0)) * PI * 0.5 * (1.0 - smoothstep(0.0, 1.0, rails)))
	var walkable := _solid and out >= 0.999
	if is_instance_valid(_stair_floor):
		_stair_floor.collision_layer = LAYER_FLOOR if walkable else 0
		_stair_base.collision_layer = LAYER_OBSTACLE if walkable else 0


## Sort (`out`) ou rentre l'escalier, en `STAIR_TIME` s (`animate`) ou
## aussitôt. La navigation suit : il n'est un chemin qu'une fois sorti.
func set_stair_out(out: bool, animate: bool = true) -> void:
	if _stair_tween and _stair_tween.is_valid():
		_stair_tween.kill()
	var goal := 1.0 if out else 0.0
	if not animate or is_equal_approx(stair_out, goal):
		_pose_stair(goal)
		EventBus.navigation_obstacle_moved.emit()
		return
	_pose_stair(minf(stair_out, 0.99))
	EventBus.navigation_obstacle_moved.emit()
	Sfx.play_at(&"clink", to_global(Vector3(DOOR_X, FLOOR_TOP, HOLD.size.y * 0.5 + WALL)), -4.0)
	_stair_tween = create_tween()
	_stair_tween.tween_method(_pose_stair, stair_out, goal, STAIR_TIME * absf(goal - stair_out)).set_trans(Tween.TRANS_LINEAR)
	_stair_tween.tween_callback(func() -> void:
		_pose_stair(goal)
		EventBus.navigation_obstacle_moved.emit())


## Dalle du plancher sur `area` (x, z), dessus à `FLOOR_TOP`, tôle striée.
func _floor_slab(body: StaticBody3D, area: Rect2) -> void:
	var center := area.get_center()
	_box(body, Vector3(area.size.x, FLOOR_THICKNESS, area.size.y), Vector3(center.x, FLOOR_TOP - FLOOR_THICKNESS * 0.5, center.y), _mat(SAND_DARK))
	_mesh(body, Vector3(area.size.x, 0.02, minf(area.size.y, HOLD.size.y)), Vector3(center.x, FLOOR_TOP + 0.01, clampf(center.y, -HOLD.size.y * 0.5, HOLD.size.y * 0.5)), _mat(INTERIOR))


## Ascenseur : plateforme (le dessous du carénage entre les petits
## ailerons), qui descend du plancher au sol, et ses quatre vérins.
## Repère du corps : dessus de la plateforme à y = 0.
func _build_lift() -> void:
	lift_body = _body("Lift", LAYER_FLOOR)
	var center := LIFT.get_center()
	var size := Vector3(LIFT.size.x, FLOOR_THICKNESS, LIFT.size.y)
	_collide(lift_body, size, Vector3(center.x, -FLOOR_THICKNESS * 0.5, center.y))
	var slab := _mesh(lift_body, size, Vector3(center.x, -FLOOR_THICKNESS * 0.5, center.y), _hull_material())
	slab.name = "Platform"
	_mesh(lift_body, Vector3(LIFT.size.x - 0.3, 0.02, LIFT.size.y - 0.3), Vector3(center.x, 0.01, center.y), _mat(INTERIOR))
	# Chevrons antidérapants, bandes jaunes et noires sur le pourtour.
	for i in 6:
		_mesh(lift_body, Vector3(0.12, 0.03, LIFT.size.y - 1.6), Vector3(LIFT.position.x + 1.3 + i * 1.0, 0.025, center.y), _mat(DARK))
	for i in 7:
		var z := LIFT.position.y + 0.64 + i * 1.29
		for x: float in [LIFT.position.x + 0.25, LIFT.end.x - 0.25]:
			_mesh(lift_body, Vector3(0.4, 0.03, 0.6), Vector3(x, 0.025, z), _mat(YELLOW if i % 2 == 0 else DARK))
	var jacks := Node3D.new()
	jacks.name = "LiftJacks"
	add_child(jacks)
	for x: float in [LIFT.position.x + 0.6, LIFT.end.x - 0.6]:
		for z: float in [LIFT.position.y + 0.6, LIFT.end.y - 0.6]:
			var jack := MeshInstance3D.new()
			var tube := CylinderMesh.new()
			tube.top_radius = 0.16
			tube.bottom_radius = 0.16
			tube.height = 1.0
			tube.radial_segments = 12
			tube.rings = 1
			jack.mesh = tube
			jack.material_override = _mat(Color(0.75, 0.76, 0.78), 0.3)
			jack.position = Vector3(x, 0, z)
			jacks.add_child(jack)
			_jacks.append(jack)
	lift_down = lift_lowered
	_pose_lift(0.0 if lift_down else 1.0)


## Flancs et cloisons avant et arrière de la soute, en deux étages, du
## dessous du plancher au toit : le bas reste affiché en coupe, le haut
## s'efface.
func _build_walls() -> void:
	var low := _body("WallsLow", LAYER_OBSTACLE)
	var high := _body("WallsHigh", LAYER_OBSTACLE)
	_mark_cut(high)
	var x0 := HOLD.position.x
	var x1 := HOLD.end.x
	var zw := HOLD.size.y * 0.5 + WALL * 0.5
	var bottom := FLOOR_TOP - FLOOR_THICKNESS
	var low_h := CUT_HEIGHT - bottom
	var low_y := (bottom + CUT_HEIGHT) * 0.5
	var high_h := ROOF_TOP - CUT_HEIGHT
	# Flanc bâbord (-Z), plein.
	_box(low, Vector3(x1 - x0, low_h, WALL), Vector3((x0 + x1) * 0.5, low_y, -zw), _mat(SAND))
	# Flanc tribord (+Z), percé de la porte.
	var door_end := DOOR_X + DOOR_WIDTH
	_box(low, Vector3(DOOR_X - x0, low_h, WALL), Vector3((x0 + DOOR_X) * 0.5, low_y, zw), _mat(SAND))
	_box(low, Vector3(x1 - door_end, low_h, WALL), Vector3((door_end + x1) * 0.5, low_y, zw), _mat(SAND))
	var lintel := FLOOR_TOP + DOOR_HEIGHT
	_box(low, Vector3(DOOR_WIDTH, CUT_HEIGHT - lintel, WALL), Vector3(DOOR_X + DOOR_WIDTH * 0.5, (lintel + CUT_HEIGHT) * 0.5, zw), _mat(SAND))
	# Encadrement jaune de la porte et feu au-dessus.
	for x: float in [DOOR_X - 0.06, door_end + 0.06]:
		_mesh(low, Vector3(0.12, DOOR_HEIGHT, 0.1), Vector3(x, FLOOR_TOP + DOOR_HEIGHT * 0.5, zw + WALL * 0.5), _mat(YELLOW))
	var door_lamp := Vector3(DOOR_X + DOOR_WIDTH * 0.5, lintel + 0.25, zw + WALL * 0.5)
	if hold_lights:
		# Au pied de la porte, sur la passerelle (où un garde vient la changer).
		var holder := _lamp(low, "DoorLamp", Vector3(door_lamp.x, FLOOR_TOP, zw + WALL * 0.5 + 0.9))
		_bulb(holder, Vector3(0.3, 0.15, 0.12), door_lamp - holder.position, _glow(LAMP, 2.0))
		_lamp_light(holder, door_lamp - holder.position + Vector3(0, -0.2, 0.5), 7.0, 1.0)
	else:
		_mesh(low, Vector3(0.3, 0.15, 0.12), door_lamp, _glow(LAMP, 2.0))
	# Cloisons avant et arrière ; l'avant est percée de la porte de la cabine
	# de pilotage.
	var span := HOLD.size.y + WALL * 2.0
	var xf := x0 - WALL * 0.5
	var d0 := COCKPIT_DOOR.x - COCKPIT_DOOR.y * 0.5
	var d1 := COCKPIT_DOOR.x + COCKPIT_DOOR.y * 0.5
	_box(low, Vector3(WALL, low_h, d0 + span * 0.5), Vector3(xf, low_y, (d0 - span * 0.5) * 0.5), _mat(SAND))
	_box(low, Vector3(WALL, low_h, span * 0.5 - d1), Vector3(xf, low_y, (d1 + span * 0.5) * 0.5), _mat(SAND))
	var top := FLOOR_TOP + COCKPIT_DOOR.z
	_box(low, Vector3(WALL, CUT_HEIGHT - top, COCKPIT_DOOR.y), Vector3(xf, (top + CUT_HEIGHT) * 0.5, COCKPIT_DOOR.x), _mat(SAND))
	for z: float in [d0 - 0.06, d1 + 0.06]:
		_mesh(low, Vector3(0.6, COCKPIT_DOOR.z, 0.12), Vector3(xf, FLOOR_TOP + COCKPIT_DOOR.z * 0.5, z), _mat(YELLOW))
	_box(low, Vector3(WALL, low_h, span), Vector3(x1 + WALL * 0.5, low_y, 0), _mat(SAND))
	for x: float in [xf, x1 + WALL * 0.5]:
		_box(high, Vector3(WALL, high_h, span), Vector3(x, CUT_HEIGHT + high_h * 0.5, 0), _mat(SAND))
	# Haut des flancs.
	for z: float in [-zw, zw]:
		_box(high, Vector3(x1 - x0, high_h, WALL), Vector3((x0 + x1) * 0.5, CUT_HEIGHT + high_h * 0.5, z), _mat(SAND))
	# Couples (membrures) intérieurs.
	var x := x0 + 3.5
	while x < x1 - 1.0:
		for z: float in [-1.0, 1.0]:
			_mesh(low, Vector3(0.25, CUT_HEIGHT - FLOOR_TOP, 0.2), Vector3(x, (CUT_HEIGHT + FLOOR_TOP) * 0.5, z * (HOLD.size.y * 0.5 - 0.1)), _mat(STEEL, 0.5))
			_mesh(high, Vector3(0.25, CEILING - CUT_HEIGHT, 0.2), Vector3(x, (CEILING + CUT_HEIGHT) * 0.5, z * (HOLD.size.y * 0.5 - 0.1)), _mat(STEEL, 0.5))
		x += 3.5


## Plafond de la soute (effacé en coupe).
func _build_roof() -> void:
	var roof := _body("Roof", LAYER_OBSTACLE)
	_mark_cut(roof)
	var x0 := HOLD.position.x
	var x1 := HOLD.end.x + WALL
	var half := HOLD.size.y * 0.5 + WALL
	_box(roof, Vector3(x1 - x0, ROOF_TOP - CEILING, half * 2.0), Vector3((x0 + x1) * 0.5, (CEILING + ROOF_TOP) * 0.5, 0), _mat(SAND))


## Aménagement de la soute : pont roulant, caisses arrimées, plafonniers,
## tableau près de la porte.
func _build_interior() -> void:
	var body := _body("HoldFittings", LAYER_OBSTACLE)
	var x0 := HOLD.position.x
	# Rack de caisses contre la cloison avant (bâbord), sanglé.
	_box(body, Vector3(1.6, 1.4, 3.2), Vector3(x0 + 0.85, FLOOR_TOP + 0.7, -3.7), _mat(Color(0.3, 0.34, 0.24)))
	_box(body, Vector3(1.6, 1.0, 1.4), Vector3(x0 + 0.85, FLOOR_TOP + 1.9, -4.5), _mat(Color(0.3, 0.34, 0.24)))
	for z: float in [-4.6, -2.9]:
		_mesh(body, Vector3(1.7, 1.5, 0.08), Vector3(x0 + 0.85, FLOOR_TOP + 0.75, z), _mat(YELLOW))
	# Tableau de commande de l'ascenseur, entre la porte et le puits.
	_mesh(body, Vector3(0.8, 0.6, 0.12), Vector3(PANEL.x, FLOOR_TOP + 1.4, HOLD.size.y * 0.5 - 0.08), _mat(DARK))
	_mesh(body, Vector3(0.6, 0.12, 0.04), Vector3(PANEL.x, FLOOR_TOP + 1.5, HOLD.size.y * 0.5 - 0.15), _glow(Color(0.3, 0.9, 0.4), 1.5))
	# Pont roulant : deux rails sous le plafond (effacés en coupe) et un
	# chariot.
	var crane := _body("Crane", 0)
	_mark_cut(crane)
	for z: float in [-4.6, 4.6]:
		_mesh(crane, Vector3(HOLD.size.x - 0.6, 0.35, 0.3), Vector3(HOLD.get_center().x, CEILING - 0.2, z), _mat(STEEL, 0.5))
	_mesh(crane, Vector3(0.5, 0.4, 9.2), Vector3(-2.0, CEILING - 0.6, 0), _mat(YELLOW))
	_strut(crane, Vector3(-2.0, CEILING - 0.8, 0.5), Vector3(-2.0, FLOOR_TOP + 3.0, 0.5), 0.03, _mat(DARK))
	_mesh(crane, Vector3(0.3, 0.3, 0.3), Vector3(-2.0, FLOOR_TOP + 2.9, 0.5), _mat(DARK))
	# Plafonniers.
	# Lampes (`StreetLamp`) : le support est au plancher, là où un garde
	# vient changer l'ampoule ; l'ampoule s'efface avec le plafond en coupe.
	for i in 4:
		var x := x0 + 3.5 + i * 7.0
		if not hold_lights:
			_mesh(crane, Vector3(1.6, 0.1, 0.3), Vector3(x, CEILING - 0.06, 0), _glow(LAMP, 2.0))
			continue
		var holder := _lamp(crane, "HoldLamp%d" % (i + 1), Vector3(x, FLOOR_TOP, 0))
		_cut_meshes.append(_bulb(holder, Vector3(1.6, 0.1, 0.3), Vector3(0, CEILING - 0.06 - FLOOR_TOP, 0), _glow(LAMP, 2.0)))
		_lamp_light(holder, Vector3(0, CEILING - 0.6 - FLOOR_TOP, 0), 8.0, 1.4)


# --- Cabine de pilotage ------------------------------------------------------------

## Cabine de pilotage, dans la tête : plancher au niveau de la soute (jusque
## sous la cloison avant, où est sa porte), poste de pilotage et deux sièges
## face au nez, banquettes d'équipage le long des flancs, plafonnier,
## journal de bord sur le poste (`logbook_objective`). Le dessus de la tête
## et de ses flancs s'efface en coupe, comme celui de la soute.
func _build_cockpit() -> void:
	var floor_body := _body("CockpitFloor", LAYER_FLOOR)
	_floor_slab(floor_body, Rect2(COCKPIT.position, Vector2(HOLD.position.x - COCKPIT.position.x, COCKPIT.size.y)))
	var x0 := COCKPIT.position.x
	var x1 := COCKPIT.end.x
	var half := COCKPIT.end.y
	var cx := COCKPIT.get_center().x
	# Haut des flancs, dessus de la tête et du nez : effacés en coupe.
	var top := _body("CockpitTop", LAYER_OBSTACLE)
	_mark_cut(top)
	for side: float in [-1.0, 1.0]:
		_collide(top, Vector3(COCKPIT.size.x, 18.0 - CUT_HEIGHT, 7.5 - half), Vector3(cx, (CUT_HEIGHT + 18.0) * 0.5, side * (7.5 + half) * 0.5))
	_collide(top, Vector3(COCKPIT.size.x, 8.5, half * 2.0), Vector3(cx, 10.0 + 4.25, 0))
	_collide(top, Vector3(3.5, 7.0, 9.0), Vector3(x0 - 1.75, 8.0 + 3.5, 0))
	# Cloisons basses le long des flancs et du nez (intérieur de la tête).
	var body := _body("Cockpit", LAYER_OBSTACLE)
	var wall_h := CUT_HEIGHT - FLOOR_TOP
	for side: float in [-1.0, 1.0]:
		_mesh(body, Vector3(COCKPIT.size.x, wall_h, 0.1), Vector3(cx, FLOOR_TOP + wall_h * 0.5, side * (half + 0.05)), _mat(INTERIOR))
	_mesh(body, Vector3(0.1, wall_h, half * 2.0), Vector3(x0 - 0.05, FLOOR_TOP + wall_h * 0.5, 0), _mat(INTERIOR))
	# Poste de pilotage contre le nez : pupitre et écrans.
	var console_x := x0 + 0.7
	_box(body, Vector3(1.4, 1.05, 6.4), Vector3(console_x, FLOOR_TOP + 0.525, 0), _mat(DARK))
	_mesh(body, Vector3(0.5, 0.9, 6.2), Vector3(x0 + 0.25, FLOOR_TOP + 1.5, 0), _mat(DARK))
	for z: float in [-2.2, -0.7, 0.8, 2.3]:
		_mesh(body, Vector3(0.06, 0.5, 1.1), Vector3(x0 + 0.52, FLOOR_TOP + 1.55, z), _glow(Color(0.3, 0.75, 0.9), 1.3))
	_mesh(body, Vector3(0.9, 0.04, 5.8), Vector3(console_x + 0.1, FLOOR_TOP + 1.07, 0), _glow(Color(0.9, 0.6, 0.2), 0.6))
	# Sièges des pilotes, face au nez.
	for z: float in [-1.4, 1.4]:
		var sx := x0 + 2.4
		_box(body, Vector3(0.7, 0.5, 0.7), Vector3(sx, FLOOR_TOP + 0.25, z), _mat(STEEL, 0.5))
		_mesh(body, Vector3(0.65, 0.12, 0.65), Vector3(sx, FLOOR_TOP + 0.56, z), _mat(Color(0.2, 0.22, 0.2)))
		_mesh(body, Vector3(0.14, 0.9, 0.62), Vector3(sx + 0.32, FLOOR_TOP + 1.05, z), _mat(Color(0.2, 0.22, 0.2)))
	# Banquettes d'équipage le long des flancs.
	for side: float in [-1.0, 1.0]:
		var bz := side * (half - 0.35)
		_box(body, Vector3(6.0, 0.45, 0.6), Vector3(x1 - 5.0, FLOOR_TOP + 0.225, bz), _mat(STEEL, 0.5))
		_mesh(body, Vector3(6.0, 0.08, 0.55), Vector3(x1 - 5.0, FLOOR_TOP + 0.49, bz), _mat(Color(0.25, 0.27, 0.22)))
		_mesh(body, Vector3(6.0, 0.7, 0.08), Vector3(x1 - 5.0, FLOOR_TOP + 0.95, side * (half - 0.04)), _mat(Color(0.25, 0.27, 0.22)))
	# Journal de bord, sur le pupitre.
	_logbook = null
	if logbook_objective != &"":
		_logbook = _mesh(body, Vector3(0.32, 0.05, 0.42), LOGBOOK, _mat(Color(0.45, 0.12, 0.1)))
		_logbook.name = "Logbook"
		_mesh(_logbook, Vector3(0.34, 0.01, 0.08), Vector3(0, 0.03, 0.12), _mat(YELLOW))
		_logbook.visible = not logbook_taken
	# Plafonnier (`StreetLamp`), effacé en coupe.
	if hold_lights:
		var crane := get_node_or_null(^"Crane") as StaticBody3D
		if crane:
			var holder := _lamp(crane, "CockpitLamp", Vector3(cx, FLOOR_TOP, 0))
			_cut_meshes.append(_bulb(holder, Vector3(1.2, 0.1, 0.3), Vector3(0, CEILING - 0.06 - FLOOR_TOP, 0), _glow(LAMP, 2.0)))
			_lamp_light(holder, Vector3(0, CEILING - 0.6 - FLOOR_TOP, 0), 8.0, 1.2)


# --- Coque d'après la maquette ------------------------------------------------------

## Coque d'après la maquette STL (`tools/mantis_mesh.py`) : tout le dehors
## de l'appareil, la soute évidée ; le dessus de la soute est un maillage à
## part, effacé en coupe. Collisions en boîtes : poste de pilotage et tête,
## nacelles, bras et panneaux-moteurs (bas à plus de 2 m : on passe
## dessous), turbines ventrales et carénage derrière elles, dessus de la
## soute, queue. Sous le reste du ventre et sous les petits ailerons (à
## près de 3 m), on passe.
func _build_model() -> void:
	var hull := _body("Hull", LAYER_OBSTACLE)
	_shell(hull, HULL_MESH)
	# Tête : nez plein, dessous de la cabine de pilotage et ses flancs (bas ;
	# le haut est dans `_build_cockpit`, effacé en coupe).
	var cockpit_x := COCKPIT.get_center().x
	var under := FLOOR_TOP - FLOOR_THICKNESS
	_collide(hull, Vector3(COCKPIT.position.x + 29.0, 8.0, 10.0), Vector3((COCKPIT.position.x - 29.0) * 0.5, 4.0, 0))
	_collide(hull, Vector3(COCKPIT.size.x, under, 15.0), Vector3(cockpit_x, under * 0.5, 0))
	for side: float in [-1.0, 1.0]:
		_collide(hull, Vector3(COCKPIT.size.x, CUT_HEIGHT - under, 7.5 - COCKPIT.end.y), Vector3(cockpit_x, (under + CUT_HEIGHT) * 0.5, side * (7.5 + COCKPIT.end.y) * 0.5))
	_collide(hull, Vector3(17.0, 17.0, 7.0), Vector3(30.0, 15.5, 0))
	# Turbines ventrales, puis le carénage jusqu'au puits de l'ascenseur.
	var belly := FLOOR_TOP - FLOOR_THICKNESS
	_collide(hull, Vector3(11.0, belly, 10.0), Vector3(1.0, belly * 0.5, 0))
	# Dessous des épaules, entre la tête, les nacelles et les turbines : une
	# poche trop basse et fermée, bouchée.
	_collide(hull, Vector3(6.2, belly - 1.2, 13.8), Vector3(-7.5, (belly + 1.2) * 0.5, 0))
	_collide(hull, Vector3(LIFT.position.x - 6.6, belly - 1.3, LIFT.size.y), Vector3((6.5 + LIFT.position.x - 0.1) * 0.5, (belly + 1.3) * 0.5, 0))
	for side: float in [-1.0, 1.0]:
		_collide(hull, Vector3(25.0, 4.4, 5.0), Vector3(-7.0, 2.2, side * 9.4))
		_collide(hull, Vector3(10.0, 6.0, 14.0), Vector3(-10.5, 17.0, side * 14.0))
		_collide(hull, Vector3(8.0, 12.0, 20.0), Vector3(-11.0, 8.6, side * 31.0))
		_label(hull, hull_number, Vector3(13.0, FLOOR_TOP + 1.6, side * 6.02), side, 0.03)
		# Panneau-moteur sur son articulation, son jet sur la face avant.
		var pivot := Node3D.new()
		pivot.name = "PanelPivot%s" % ("Left" if side < 0.0 else "Right")
		pivot.position = PANEL_HINGE * Vector3(1, 1, side)
		pivot.rotation.z = deg_to_rad(PANEL_TILT) * panel_tilt
		hull.add_child(pivot)
		_panel_pivots.append(pivot)
		_shell(pivot, PANEL_MESHES[0 if side < 0.0 else 1])
		_jet(pivot, Vector3(-5.6, 1.5, side * 9.6), Basis(Vector3.BACK, -PI * 0.5), 2.4)
		# Jet sous la nacelle.
		_jet(hull, Vector3(-7.0, -2.3, side * 9.4), Basis.IDENTITY, 1.6)
	_build_engine_sound()
	var upper := _body("UpperHull", LAYER_OBSTACLE)
	_mark_cut(upper)
	_shell(upper, UPPER_MESH)
	_collide(upper, Vector3(29.0, 22.6 - ROOF_TOP, 13.0), Vector3(4.0, (ROOF_TOP + 22.6) * 0.5, 0))
	_mesh(upper, Vector3(0.3, 0.25, 0.3), Vector3(4.0, 22.6, 0), _glow(Color(1.0, 0.2, 0.15), 2.5))


## Lecteur du son des moteurs (pas dans l'éditeur : `Sfx` n'y tourne pas).
func _build_engine_sound() -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if Engine.is_editor_hint() or sfx == null:
		_engine = null
		return
	_engine = AudioStreamPlayer3D.new()
	_engine.name = "EngineSound"
	_engine.stream = sfx.stream(&"engine")
	_engine.bus = &"SFX"
	_engine.position = Vector3(-8.0, 10.0, 0)
	_engine.unit_size = 25.0
	_engine.max_distance = ENGINE_RANGE
	_engine.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_engine.volume_db = ENGINE_IDLE_VOLUME
	_engine.pitch_scale = ENGINE_IDLE_PITCH
	add_child(_engine)
	if is_flying or is_inbound:
		_engine_spool(true, 0.01)


## Moteurs mis en route (montée en régime en `time` s) ou arrêtés.
func _engine_spool(up: bool, time: float) -> void:
	if _engine == null or not is_instance_valid(_engine):
		return
	if _engine_tween:
		_engine_tween.kill()
	if up and not _engine.playing:
		_engine.volume_db = ENGINE_IDLE_VOLUME
		_engine.pitch_scale = ENGINE_IDLE_PITCH
		_engine.play()
	_engine_tween = create_tween().set_parallel()
	_engine_tween.tween_property(_engine, "volume_db", ENGINE_VOLUME if up else ENGINE_IDLE_VOLUME, time).set_trans(Tween.TRANS_SINE)
	_engine_tween.tween_property(_engine, "pitch_scale", 1.0 if up else ENGINE_IDLE_PITCH, time).set_trans(Tween.TRANS_SINE)
	if not up:
		_engine_tween.chain().tween_callback(_engine.stop)


## Vrai si les moteurs tournent (son en cours).
func engines_running() -> bool:
	return _engine != null and is_instance_valid(_engine) and _engine.playing


## Flamme de réacteur (cône, large bout vers le +Y de `basis`), visible en vol.
func _jet(parent: Node3D, at: Vector3, basis: Basis, radius: float) -> void:
	var jet := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = radius
	cone.bottom_radius = radius * 0.2
	cone.height = 4.2
	jet.mesh = cone
	jet.material_override = _glow(Color(1.0, 0.6, 0.3), 3.0)
	jet.transform = Transform3D(basis, at)
	jet.visible = is_flying or is_inbound
	parent.add_child(jet)
	_exhausts.append(jet)


func _shell(body: Node3D, mesh: Mesh) -> void:
	var shell := MeshInstance3D.new()
	shell.mesh = mesh
	shell.material_override = _hull_material()
	body.add_child(shell)


## Peinture de la coque : sable à bandes de camouflage mauves en biais,
## comme la maquette, projetées sur les trois plans (la maquette n'a pas de
## coordonnées de texture) ; visible des deux côtés (soute évidée).
func _hull_material() -> StandardMaterial3D:
	if _materials.has(&"hull"):
		return _materials[&"hull"]
	var material := _mat(SAND).duplicate() as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_texture = _camo_texture()
	material.uv1_triplanar = true
	material.uv1_triplanar_sharpness = 4.0
	material.uv1_scale = Vector3.ONE / CAMO_TILE
	_materials[&"hull"] = material
	return material


## Motif de camouflage, raccordable : `CAMO_STRIPES` bandes en biais par
## carreau, ondulées par un bruit, sur un léger marbrage. Blanc là où la
## coque garde sa couleur, teinte `CAMO_TINT` sur les bandes.
static func _camo_texture() -> Texture2D:
	if _camo != null:
		return _camo
	var size := 256
	var warp := FastNoiseLite.new()
	warp.seed = 11
	warp.frequency = 0.006
	warp.fractal_octaves = 3
	var mottle := FastNoiseLite.new()
	mottle.seed = 5
	mottle.frequency = 0.05
	var bend := warp.get_seamless_image(size, size)
	var stain := mottle.get_seamless_image(size, size)
	var image := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var phase := TAU * (float(x + y) / float(size) * CAMO_STRIPES + bend.get_pixel(x, y).r * 0.6)
			var band := smoothstep(0.3, 0.6, sin(phase))
			var shade := 0.93 + 0.08 * stain.get_pixel(x, y).r
			var color := Color.WHITE.lerp(CAMO_TINT, band) * shade
			image.set_pixel(x, y, Color(minf(color.r, 1.0), minf(color.g, 1.0), minf(color.b, 1.0)))
	image.generate_mipmaps()
	_camo = ImageTexture.create_from_image(image)
	return _camo


## Train avant sous le poste de pilotage (le reste repose sur les nacelles).
func _build_gear() -> void:
	var gear := Node3D.new()
	gear.name = "Gear"
	add_child(gear)
	for leg: Vector4 in [Vector4(-24.0, 1.6, 2.6, 3.2), Vector4(-15.0, 1.6, 3.4, 4.2)]:
		for side: float in [-1.0, 1.0]:
			var hip := Vector3(leg.x, leg.y, side * leg.z)
			var foot := Vector3(leg.x + 0.4, 0.25, side * leg.w)
			_strut(gear, hip, foot, 0.25, _mat(STEEL, 0.5))
			_strut(gear, hip + Vector3(0.9, -0.2, 0), foot, 0.12, _mat(STEEL, 0.4))
			_mesh(gear, Vector3(1.8, 0.15, 0.9), foot - Vector3(0, 0.15, 0), _mat(DARK))


# --- Outils ----------------------------------------------------------------------

## Base dont l'axe Y suit `axis`.
## Poutre de section `section` (largeur, épaisseur) de `from` à `to`.
## Tronc de cône : rayon `top` en haut (+Y local), `bottom` en bas.
## Section (z, y) à pans coupés : flancs droits de `bottom` à `shoulder`, pans
## jusqu'au dos plat (demi-largeur `top_half`) à `top`.
## Section (z, y) placée en `x`.
## Coque à facettes : les anneaux `rings` (polygones convexes de même nombre
## de points, dans l'ordre le long de la coque) reliés deux à deux, bouchés
## aux deux bouts.
## Polygone plan convexe `points`, tourné à l'opposé de `inside`.
## Hublots sur le pan plan a-b-c-d (colonnes de a vers b, rangées de a vers
## d), tourné du côté de `out`, sur un cadre sombre.
## Corps de l'appareil : transmet les balles reçues au Mantis.
class HullBody extends StaticBody3D:
	var ship: Mantis

	func take_shot(damage: float, at: Vector3, from: Vector3) -> void:
		if is_instance_valid(ship):
			ship.take_shot(damage, at, from)


func _body(name_hint: String, layer: int) -> StaticBody3D:
	# Ses coups vont au Mantis (`take_shot`). Pas un `VehiclePart` : un clic
	# sur le plancher de la soute doit rester un clic sur le plancher.
	var body := HullBody.new()
	body.ship = self
	body.name = name_hint
	body.collision_layer = layer
	body.collision_mask = 0
	add_child(body)
	return body


## Corps effacé avec la coupe : ses maillages, présents et à venir.
func _mark_cut(body: StaticBody3D) -> void:
	body.set_meta(&"mantis", self)
	_cut_bodies.append(body)
	body.child_entered_tree.connect(func(child: Node) -> void:
		if child is MeshInstance3D:
			_cut_meshes.append(child))


func _collide(body: StaticBody3D, size_: Vector3, at: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size_
	shape.shape = box
	shape.transform = Transform3D(basis, at)
	body.add_child(shape)


## Boîte solide : collision et maillage.
func _box(body: StaticBody3D, size_: Vector3, at: Vector3, material: Material) -> void:
	_collide(body, size_, at)
	_mesh(body, size_, at, material)


## Dalle inclinée dont le dessus va de `high` à `low` (milieux des bords),
## large de `width` et épaisse de `thickness` (passerelle).
func _slab(body: StaticBody3D, high: Vector3, low: Vector3, width: float, thickness: float, material: Material, solid: bool = true) -> void:
	var forward := (low - high).normalized()
	var flat := Vector3(forward.x, 0.0, forward.z).normalized()
	var side := Vector3.UP.cross(flat).normalized()
	var up := forward.cross(side)
	var basis := Basis(side, up, forward)
	var size_ := Vector3(width, thickness, high.distance_to(low))
	var at := (high + low) * 0.5 - up * thickness * 0.5
	if solid:
		_collide(body, size_, at, basis)
	_mesh(body, size_, at, material, basis)


## Support d'une lampe (`StreetLamp`, posé en jeu) : il porte l'ampoule
## « Bulb » et la lumière « Light ».
func _lamp(parent: Node3D, lamp_name: String, at: Vector3) -> Node3D:
	var holder := Node3D.new()
	holder.name = lamp_name
	holder.position = at
	parent.add_child(holder)
	_lamps.append(holder)
	return holder


func _bulb(holder: Node3D, size_: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var bulb := _mesh(holder, size_, at, material)
	bulb.name = "Bulb"
	return bulb


func _lamp_light(holder: Node3D, at: Vector3, reach: float, energy: float) -> void:
	var light := OmniLight3D.new()
	light.name = "Light"
	light.light_color = LAMP
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.2
	light.position = at
	holder.add_child(light)
	if not Engine.is_editor_hint():
		var controller := StreetLamp.new()
		controller.name = "StreetLamp"
		holder.add_child(controller)


## Lampe d'un support : null dans l'éditeur.
static func _lamp_of(holder: Node3D) -> StreetLamp:
	return holder.get_node_or_null(^"StreetLamp") as StreetLamp


func _mesh(parent: Node3D, size_: Vector3, at: Vector3, material: Material, basis: Basis = Basis.IDENTITY) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size_
	mesh.mesh = cube
	mesh.material_override = material
	mesh.transform = Transform3D(basis, at)
	parent.add_child(mesh)
	return mesh


func _cylinder(parent: Node3D, radius: float, height: float, at: Vector3, material: Material, basis: Basis = Basis.IDENTITY) -> void:
	var mesh := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = height
	tube.radial_segments = 16
	tube.rings = 1
	mesh.mesh = tube
	mesh.material_override = material
	mesh.transform = Transform3D(basis, at)
	parent.add_child(mesh)


## Barre ronde de `from` à `to`.
func _strut(parent: Node3D, from: Vector3, to: Vector3, radius: float, material: Material) -> void:
	var axis := to - from
	var length := axis.length()
	if length < 0.01:
		return
	var up := axis / length
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var basis := Basis(side, up, side.cross(up))
	_cylinder(parent, radius, length, (from + to) * 0.5, material, basis)


## Prisme : le polygone convexe `shape` (plan u, v) extrudé le long de w, de
## `w0` à `w1` ; `axes` = [u, v, w] dans le repère du parent.
## Triangle tourné vers `normal` (sens horaire vu de face, convention Godot).
## Inscription peinte sur un flanc tourné vers ±Z (`side`).
func _label(parent: Node3D, text: String, at: Vector3, side: float, pixel: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.pixel_size = pixel
	label.font_size = 96
	label.outline_size = 0
	label.modulate = Color(0.15, 0.13, 0.1)
	label.double_sided = false
	label.shaded = true
	label.transform = Transform3D(Basis.IDENTITY if side > 0.0 else Basis(Vector3.UP, PI), at)
	parent.add_child(label)


func _mat(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
	var key := "%s/%s" % [color, roughness]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = 0.15 if roughness < 0.7 else 0.0
	_materials[key] = material
	return material


func _glow(color: Color, energy: float = 1.6) -> StandardMaterial3D:
	var key := "glow/%s/%s" % [color, energy]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission_energy_multiplier = energy
	material.emission = color
	_materials[key] = material
	return material

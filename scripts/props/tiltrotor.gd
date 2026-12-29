@tool
class_name Tiltrotor
extends StaticBody3D
## Convertible posé au sol (`TiltrotorModel`) : obstacle (marche, vue, balles)
## et cible de sabotage. Une explosion proche de la coque (charge, grenade)
## le détruit : le réservoir saute à son tour (souffle autour de l'appareil),
## l'épave brûle, l'objectif `objective_id` est rempli et, si `ends_mission`,
## la mission est réussie peu après.
##
## On entre dans la soute par la rampe arrière : la coque est creuse (parois,
## toit, plancher), la navigation monte la rampe. Un opérateur à bord rend
## la coque translucide ; les clics la traversent alors (`is_revealed_body`)
## pour atteindre le plancher. Un corps déposé dans la soute est caché.
##
## À bord, un opérateur peut relever la rampe (`set_ramp_closed` : elle arrête
## alors la marche, la vue et les balles ; la navigation est recalculée) ou
## prendre les commandes (`take_off`) quand tous les opérateurs vivants sont
## dans la soute : rampe relevée, rotors lancés (bruit qui alerte), l'appareil
## décolle avec eux, l'objectif est rempli et la mission réussie.
##
## Vol stationnaire (`rise` / `land`) : l'appareil monte à `HOVER_HEIGHT`
## avec les opérateurs à bord (`Commando.airborne_in` : en vol, ils ne
## font que tirer, et seulement porte ouverte). La porte (rampe) s'ouvre
## et se ferme en l'air ; porte ouverte, un opérateur descend en rappel
## (`rappel`) le long d'une corde jusqu'au premier sol sous la rampe
## (terrain, toit, caisse). En vol stationnaire, l'appareil se déplace
## (`fly_to`) : il pivote, vole jusqu'au point visé et s'arrête le bout de la
## rampe au-dessus ; il ne se pose que sur un terrain plat. Il change de
## palier (`change_altitude`, `HOVER_LEVELS`) : plus il vole haut, moins le
## bruit des rotors porte au sol (`rotor_noise_radius`), mais plus la corde
## est longue. En vol, les rotors s'entendent en continu.
##
## Hélitreuillage (`request_winch`) : porte ouverte en vol stationnaire, un
## opérateur au sol (ou sur un toit) rejoint le pied de la corde et y est
## treuillé jusqu'à la soute ; un VIP qui se tient au pied de la corde l'est
## aussi.
##
## Extraction (`extraction`) : l'appareil n'est pas là au début de la
## mission. Un opérateur l'appelle (`call_in`) : il arrive en vol, bruyant
## (les ennemis accourent), attend au-dessus de son point de pose que la place
## soit libre, se pose et abaisse la rampe. Il repart seul quand tous les
## opérateurs vivants (et les VIP) sont à bord et que les autres objectifs
## sont remplis : l'objectif `objective_id` est rempli, la mission réussie.
##
## Insertion (`insertion`) : la mission commence en vol stationnaire au
## plus haut palier au-dessus de la place de l'appareil, toute l'équipe en
## soute, porte ouverte. On le déplace, on descend en rappel ; un point trop
## proche des sentinelles les alerte (bruit des rotors). Soute vide, on le
## renvoie par radio (`dismiss`) : il s'en va, et revient à l'appel s'il est
## aussi l'appareil d'extraction.
##
## Tir depuis la soute en vol : un fusil de précision porte plus loin
## grâce à la hauteur (`Commando.fire_range`), mais les vibrations réduisent
## la précision, surtout juste après un mouvement (`steadiness`).
##
## Diversion (`divert`) : l'appareil parti (extraction pas encore appelée,
## insertion renvoyée), on le fait passer une fois en rase-mottes au-dessus
## d'un point de la carte : le bruit attire les sentinelles alentour, qui
## vont voir (bruit `distraction`), pendant que l'équipe passe ailleurs.
##
## Ravitaillement (`resupply`) : la soute emporte `supplies` lots ; un
## opérateur à bord y reprend sa dotation de départ (munitions, grenades,
## fumigènes, trousses de soins, charges).
##
## Documents (`documents_objective`) : rapporter à bord ceux d'un officier
## (`Enemy.documents`), sur un opérateur ou avec le corps.
##
## Évacuation (`evacuate`) : un opérateur blessé à bord quitte la mission,
## sauvé ; il ne compte pas comme perdu.
##
## Course contre la montre (`pickup_window`) : appelée, l'extraction ne se
## pose pas ; elle reste en vol stationnaire, porte ouverte, le temps donné,
## pour treuiller l'équipe, et repart dès que tout le monde est à bord, ou à
## la fin du temps (échec s'il manque quelqu'un).
##
## Élingage (`sling`, `drop_load`) : en vol stationnaire, l'appareil
## accroche sous ses crochets une caisse déplaçable ou un Sabre vide, le
## transporte, et le dépose ailleurs (bloquer une porte, créer un abri).
##
## Riposte : en l'air (`is_in_air`), l'appareil est une cible pour les
## ennemis armés qui le voient (`Enemy`). Chaque balle lui ôte une part de
## ses dégâts (`BULLET_SHARE`) sur `STRUCTURE` points, une roquette
## (`Enemy.launcher`) `ROCKET_DAMAGE` ; sous la moitié, il
## fume ; à zéro, il est hors d'usage (`is_disabled`) : il se pose en urgence
## à la verticale (ou sur sa zone, en approche) et ne revole plus.
##
## Affûts (`TiltrotorModel.gun_mounts` : canon latéral ; l'Osprey a aussi un
## canon de rampe, le DAP deux miniguns) : un opérateur à bord en sert un
## (`man_gun`), à son poste. L'arme tire alors seule, par rafales, sur le
## premier ennemi debout qu'elle voit de son côté à moins de `GUN_RANGE` ;
## les balles arrêtées par une caisse ou un mur fragile les abîment (un abri
## ne protège pas longtemps). Très bruyant.
##
## Vol de nuit (`LevelRoot.night`) : tous feux éteints (`blacked_out`). Les
## ennemis ne le voient qu'à `BLACKOUT_SIGHT` (le bruit des rotors porte
## toujours), sauf quelques secondes après une rafale du canon. Un
## stroboscope infrarouge, visible seulement en vision nocturne, le signale à
## l'équipe.
##
## Soute à véhicule : un Sabre peut s'y garer (`cargo`, voir `Sabre.load_into`)
## ; l'appareil l'emporte avec son équipage, comme ses passagers.
##
## Cellule (`airframe`) : quadrirotor fictif (`TiltrotorModel`), Bell-Boeing
## CV-22B Osprey (`OspreyModel`) ou hélicoptère canonnière MH-60L DAP
## (`DapModel`), ces deux-là à l'échelle réelle ; les cotes (soute, rampe ou
## marchepied de porte, crochets, réservoirs) sont celles du modèle. Les
## cellules réelles (`TiltrotorModel.realistic_flight`) ont leur propre vol,
## réglé par le modèle : mise en route plus longue, décollage vertical puis
## accélération en montée (`_scripted_departure`), arrivée rapide qui freine
## sur une pente constante (`_scripted_arrival`) ; nacelles, assiette et
## train suivent le mouvement mesuré (`_update_flight_model`), poussière au
## sol et son des rotors. Le Sabre n'entre pas dans leur soute ; celle du
## DAP est si basse qu'on s'y accroupit (`crouch_aboard`).
##
## Repère : celui du modèle (avant vers -Z, posé au sol), agrandi de
## `frame_scale` (`SCALE` pour le quadrirotor, 1 pour les cellules réelles).

const GROUP := &"vehicles"
## Mise à l'échelle du modèle (et de ses formes).
const SCALE := 1.25
const CHECK_INTERVAL := 0.1
## Distance (m) en deçà de laquelle un servant est posé à son poste ; au-delà
## (hors de la soute), il le rejoint à pied.
const SEAT_SNAP := 1.6
## Tenue de l'équipage : combinaison de vol, équipement, casque.
const CREW_SUIT := Color(0.33, 0.34, 0.28)
const CREW_GEAR := Color(0.2, 0.21, 0.18)
const CREW_HELMET := Color(0.17, 0.18, 0.17)
## Équipage sous le feu : une balle qui frappe la coque à moins de
## `CREW_HIT_REACH` m d'un membre l'atteint une fois sur `CREW_HIT_CHANCE` ;
## au `CREW_HITS`e coup, il est tué. Pilotes tous tués en vol : l'appareil
## est abattu.
const CREW_HIT_REACH := 1.3
const CREW_HIT_CHANCE := 0.35
const CREW_HITS := 2
## Évacuation de l'épave : distance de fuite (m) depuis la sortie, durée (s).
const CREW_FLEE := 9.0
const CREW_FLEE_TIME := 2.6
const LAYER_OCCLUDERS := 0b10
## Une explosion détruit l'appareil si la coque est à moins de cette part de
## son rayon d'effet.
const BLAST_SHARE := 0.6
## Explosion du réservoir : rayon, dégâts au centre, bruit.
const FUEL_RADIUS := 7.0
const FUEL_DAMAGE := 140.0
const FUEL_NOISE := 45.0
## Délai (s) entre la destruction et la fin de mission.
const END_DELAY := 3.0
## Durée (s) du mouvement de la rampe.
const RAMP_TIME := 1.2
## Décollage : mise en route des rotors (s), vitesse finale (tours/s),
## bruit des rotors (rayon), montée (s, m) et fin de mission après.
const SPIN_UP := 3.0
const FLIGHT_ROTOR_SPEED := 5.0
const ROTOR_NOISE := 40.0
const CLIMB_TIME := 6.0
const CLIMB_HEIGHT := 45.0
const CLIMB_DISTANCE := 60.0
## Vol stationnaire : hauteur (m), durée de la montée ou de la descente (s),
## vitesse de descente en rappel (m/s).
const HOVER_HEIGHT := 10.0
const HOVER_TIME := 4.0
## Paliers de vol stationnaire (m au-dessus du sol), part du bruit des rotors
## qui porte encore au plus haut, intervalle du bruit en vol stationnaire (s).
const HOVER_LEVELS: Array[float] = [10.0, 20.0, 30.0]
const HIGH_NOISE_SHARE := 0.4
const HOVER_NOISE_INTERVAL := 2.0
## Déplacement en vol stationnaire : vitesse (m/s), temps pour pivoter
## d'un radian (s), écart toléré entre le centre et les extrémités de
## l'appareil pour se poser (m).
const FLY_SPEED := 9.0
## Mode avion (`fly_fast_to`) : distance minimale (m), accélération et
## freinage (m/s²), montée en croisière (m), rayon du bruit (m).
const CRUISE_MIN_DISTANCE := 120.0
const CRUISE_ACCEL := 5.0
const CRUISE_RISE := 30.0
const CRUISE_NOISE := 90.0
## Vol rapide : écart de cap (rad) au-delà duquel il vire en courbe au lieu
## de pivoter sur place ; points de la trajectoire (et sondes du relief) ;
## marge au-dessus du plus haut obstacle (m).
const CRUISE_STRAIGHT := 0.35
const CRUISE_SAMPLES := 48
const CRUISE_CLEARANCE := 25.0
## Avance du point visé pour le cap en virage (m).
const CRUISE_LOOK := 10.0
const TURN_TIME := 0.9
const LANDING_TOLERANCE := 0.4
## Tir depuis la soute en vol : précision gardée appareil stabilisé, juste
## après un mouvement, et temps de stabilisation (s).
const HOVER_STEADINESS := 0.85
const MOVING_STEADINESS := 0.45
const SETTLE_TIME := 4.0
## Hélitreuillage : vitesse de montée (m/s) à la corde, main après main, aidé
## par le treuil (opérateurs et VIP).
const CLIMB_SPEED := 1.2
## Câble du treuil : hauteur du crochet au-dessus des pieds (ceinture), vitesse
## (m/s) à laquelle le câble vide redescend au sol pour le suivant.
const HOOK_HEIGHT := 1.0
const CABLE_DROP_SPEED := 3.0
## Distance au pied de la corde (à plat, en hauteur) à laquelle on est
## accroché.
const WINCH_REACH := 1.3
const WINCH_HEIGHT := 1.2
const RAPPEL_SPEED := 2.5
## Extraction : arrivée depuis l'arrière (distance, hauteur au départ, s),
## intervalle du bruit des rotors pendant l'approche, attente (s) avant de
## repartir une fois tout le monde à bord.
const APPROACH_DISTANCE := 70.0
const APPROACH_HEIGHT := 30.0
const APPROACH_TIME := 14.0
const APPROACH_NOISE_INTERVAL := 1.5
const DEPART_DELAY := 1.5
## Élingage : portée horizontale autour des crochets ou du pied de la corde
## (m), longueur des élingues (m), durée de levée ou de dépose (s), point
## médian des crochets (repère de l'appareil), hauteur d'un Sabre (m).
const SLING_REACH := 4.0
const SLING_LENGTH := 3.0
const SLING_TIME := 2.5
const SLING_SABRE_HEIGHT := 2.6
## Diversion : hauteur du passage, demi-longueur du trajet (m), vitesse
## (m/s), rayon et intervalle du bruit.
const DIVERSION_HEIGHT := 15.0
const DIVERSION_REACH := 70.0
const DIVERSION_SPEED := 16.0
const DIVERSION_NOISE := 34.0
const DIVERSION_NOISE_INTERVAL := 0.8
## Cellules réelles (`TiltrotorModel.realistic_flight`) : leurs durées et
## leurs trajectoires de départ et d'arrivée sont celles du modèle.
## Poussière soulevée par les rotors : hauteur au-delà de laquelle il n'y
## en a plus.
const DOWNWASH_HEIGHT := 25.0
## Bouffées de poussière au plus (sable, neige).
const DOWNWASH_AMOUNT := 220
## Ce que soufflent les rotors selon le sol : couleur, opacité de base,
## taille des bouffées, nombre (part du maximum), et vrai si le nuage, dense,
## coupe la vue (« brownout » du sable, voile blanc de la neige). Le sol
## vient du camouflage de la mission (`MissionInfo.camo`) ; une mare sous
## l'appareil donne des embruns.
const GROUND_DUST := {
	&"sand": {"color": Color(0.76, 0.65, 0.47), "alpha": 0.45, "size": 1.5, "amount": 1.0, "blinds": true},
	&"snow": {"color": Color(0.95, 0.96, 0.98), "alpha": 0.45, "size": 1.35, "amount": 1.0, "blinds": true},
	&"grass": {"color": Color(0.42, 0.47, 0.3), "alpha": 0.15, "size": 0.55, "amount": 0.45, "blinds": false},
	&"dust": {"color": Color(0.62, 0.6, 0.56), "alpha": 0.22, "size": 0.9, "amount": 0.7, "blinds": false},
	&"water": {"color": Color(0.85, 0.9, 0.95), "alpha": 0.3, "size": 0.7, "amount": 0.8, "blinds": false},
}
const CAMO_GROUND := {"desert": &"sand", "snow": &"snow", "woodland": &"grass", "urban": &"dust", "night": &"dust"}
## Nuage qui coupe la vue : épaisseur à partir de laquelle il cache, rayon
## (part du rayon du souffle), hauteur de son centre et aplatissement.
const BROWNOUT_FROM := 0.55
const BROWNOUT_RADIUS := 1.1
const BROWNOUT_HEIGHT := 1.6
const BROWNOUT_FLATTEN := 0.5
## Son des rotors : volume à plein régime (dB), portée (m).
const ROTOR_VOLUME := 4.0
const ROTOR_SOUND_RANGE := 260.0
## Claquement des pales : volume en plus du son des rotors à pleine charge
## (dB) ; charge pleine pour un freinage ou un virage (m/s², accélération
## centripète) et pour une descente (m/s).
const SLAP_VOLUME := 3.0
const SLAP_LOAD := 4.0
const SLAP_SINK := 6.0
## Riposte : points de structure, part des dégâts d'une balle encaissée, part
## de la structure sous laquelle il fume, durée de la descente d'urgence (s).
const STRUCTURE := 400.0
const BULLET_SHARE := 0.25
## Dégâts d'une roquette qui touche (`take_rocket`) : deux suffisent.
const ROCKET_DAMAGE := 230.0
const SMOKE_SHARE := 0.5
const EMERGENCY_TIME := 2.5
## Passe d'appui feu (`fire_pass`) : recul avant le piqué (m), hauteurs
## de départ et de fin de piqué (m), vitesse du piqué (m/s), distance de
## la cible où l'on cesse le feu (m) ; roquettes par passe, cadence et
## dispersion ; obus de 30 mm (cadence, dispersion, rayon et dégâts) ;
## bruit de la passe (m).
const PASS_RUN_IN := 110.0
const PASS_START_HEIGHT := 35.0
const PASS_END_HEIGHT := 20.0
const PASS_SPEED := 24.0
const PASS_CEASE := 30.0
const PASS_ROCKETS := 8
const PASS_ROCKET_SPREAD := 4.0
const PASS_ROUND_INTERVAL := 0.1
const PASS_ROUND_SPREAD := 2.5
const PASS_ROUND_RADIUS := 1.8
const PASS_ROUND_DAMAGE := 55.0
const PASS_NOISE := 120.0
## Sondes du relief le long d'un trajet de passe ; marge au-dessus des
## obstacles (m) ; réarmement au sol (s).
const PASS_PROBES := 24
## Obus de 30 mm : vitesse (m/s, ralentie pour qu'on voie la gerbe partir),
## couleur des traceurs le jour et la nuit (au-delà de 1 : éclat).
const PASS_ROUND_SPEED := 300.0
const PASS_TRACER_DAY := Color(1.0, 0.8, 0.45, 0.7)
const PASS_TRACER_NIGHT := Color(3.0, 1.6, 0.6)
## Gardes : demi-largeur de la zone battue (m), durée à couvert (s).
const PASS_DANGER_WIDTH := 10.0
const PASS_COVER_TIME := 9.0
const PASS_CLEARANCE := 10.0
const REARM_TIME := 45.0
## Piqué et ressource de la passe (degrés de tangage imposés).
const PASS_DIVE := 9.0
const PASS_PULL_UP := 12.0
## Distance (m) au pied de la porte d'équipage d'où l'on y monte.
const DOOR_REACH := 1.2
## Cabré de l'arrondi d'une cellule réelle abattue, juste avant l'impact
## (degrés).
const CRASH_FLARE := 14.0
## Amortissement de l'élan horizontal pendant la chute (1/s) ; blessures
## des passagers au choc (points de vie, de-à).
const CRASH_DRAG := 0.7
const CRASH_INJURY := Vector2(15.0, 40.0)
## Canon latéral : portée, dégâts, rafale (coups, intervalle, pause en s),
## écart (m par m de distance), bruit, vitesse de visée (rad/s), recherche
## de cible (s), tolérance de visée (rad) : réglages de `MountedGun`.
const GUN_RANGE := 40.0
const GUN_DAMAGE := 45.0
const GUN_BURST := 6
const GUN_ROUND_INTERVAL := 0.09
const GUN_BURST_PAUSE := 0.9
const GUN_SPREAD := 0.035
const GUN_NOISE := 50.0
const GUN_TURN_SPEED := 3.0
const GUN_SEARCH_INTERVAL := 0.3
const GUN_AIM_TOLERANCE := 0.12
## Vol tous feux éteints : distance à laquelle un ennemi le voit, durée
## (s) pendant laquelle une rafale du canon le trahit, cadence du
## stroboscope infrarouge (période, éclair, s).
const BLACKOUT_SIGHT := 14.0
const MUZZLE_REVEAL := 3.0
const STROBE_PERIOD := 1.2
const STROBE_FLASH := 0.12

## Cellule : quadrirotor fictif, Bell-Boeing CV-22B Osprey (birotor des
## forces spéciales, `OspreyModel`) ou hélicoptère canonnière MH-60L DAP
## (`DapModel`), à l'échelle réelle ; ou drone de transport armé KA-50
## Stingray (`StingrayModel`), six places, sans pilote.
enum Airframe { QUAD, OSPREY, DAP, STINGRAY }

@export var airframe: Airframe = Airframe.QUAD:
	set(value):
		airframe = value
		if Engine.is_editor_hint() and is_node_ready():
			if model:
				model.free()
			_make_model()
@export var livery: TiltrotorModel.Livery = TiltrotorModel.Livery.OLIVE
## Osprey rangé (décor : navire, parking) : aile tournée sur le fuselage,
## nacelles couchées, pales repliées ; il ne décolle pas.
@export var stowed: bool = false:
	set(value):
		stowed = value
		if Engine.is_editor_hint() and is_node_ready():
			if model:
				model.free()
			_make_model()
@export var tail_number: String = "07"
@export_range(2, 6) var blade_count: int = 3
## Tours par seconde des rotors (0 : arrêtés).
@export var rotor_speed: float = 0.0
@export var objective_id: StringName = &"aircraft_destroyed"
@export var ends_mission: bool = true
## Ne décolle pas (`take_off`) sans les VIP vivants à bord : un otage à
## ramener.
@export var wait_for_vips: bool = false
## Objectifs remplis en atteignant le vol stationnaire, et à la première
## descente en rappel (vides : aucun).
@export var hover_objective: StringName = &""
## Objectif rempli après un tour de piste avec au moins un opérateur à bord.
@export var tour_objective: StringName = &""
## Objectif rempli une fois garé dans la soute d'un vaisseau (`dock`).
@export var dock_objective: StringName = &""
@export var rappel_objective: StringName = &""
## Appareil d'extraction : absent jusqu'à l'appel (`call_in`).
@export var extraction: bool = false
## La mission commence à bord, en vol stationnaire (voir plus haut).
@export var insertion: bool = false
## Objectif rempli quand des documents d'officier arrivent à bord : un
## opérateur qui les porte, ou le corps de l'officier (vide : aucun).
@export var documents_objective: StringName = &""
## Extraction en vol stationnaire pendant ce temps (s), sans se poser
## (0 : elle se pose normalement).
@export var pickup_window: float = 0.0
## Lots de ravitaillement dans la soute (un par opérateur ravitaillé).
@export var supplies: int = 3

var is_destroyed: bool = false
var model: TiltrotorModel
## Mise à l'échelle du modèle : `SCALE` pour le quadrirotor, 1 pour
## l'Osprey (modélisé en mètres).
var frame_scale: float = SCALE
## Boîtes de la coque (repère local) : fuselage, ailes, nacelles.
var hull_boxes: Array[AABB] = []
## Plancher de la soute et rampe : corps à part, que les clics atteignent à
## travers la coque translucide.
var floor_body: StaticBody3D
var _fire: Node3D
var _check_left: float = 0.0
var is_ramp_closed: bool = false
## Opérateurs en route vers la porte d'équipage (`request_door_board`).
var _door_boarders: Dictionary = {}
## Osprey rangé : durée du dépliage (s), bruit des vérins (m).
const UNFOLD_TIME := 14.0
const UNFOLD_NOISE := 15.0
## Côté vers lequel l'appareil abattu roule (+1 droite, -1 gauche).
var _crash_side: float = 1.0
## Pourquoi l'appareil ne peut pas être déplié ("" s'il le peut).
func unfold_problem() -> String:
	var osprey := model as OspreyModel
	if osprey == null or not osprey.stowed:
		return "pas rangé"
	if osprey.is_unfolding():
		return "dépliage en cours"
	if is_destroyed:
		return "appareil détruit"
	if is_disabled:
		return "appareil endommagé"
	return ""


## Osprey rangé : l'équipage le déplie (aile, nacelles, pales) en
## `UNFOLD_TIME` secondes, au bruit des vérins ; il peut ensuite décoller.
func unfold() -> bool:
	if unfold_problem() != "":
		return false
	Sfx.play_at(&"clink", global_position + Vector3.UP * 4.0, -2.0)
	EventBus.noise_emitted.emit(global_position, UNFOLD_NOISE, &"clink")
	(model as OspreyModel).unfold(UNFOLD_TIME, _unfolded)
	return true


## Dépliage fini : l'appareil n'est plus rangé, ses collisions suivent.
func _unfolded() -> void:
	stowed = false
	Sfx.play_at(&"clink", global_position + Vector3.UP * 4.0, -2.0)
	var boxes: Array = model.collision_boxes()["hull"]
	for index in mini(boxes.size(), _hull_shapes.size()):
		var box: AABB = boxes[index]
		var scaled := AABB(box.position * frame_scale, box.size * frame_scale)
		hull_boxes[index] = scaled
		var shape := _hull_shapes[index]
		(shape.shape as BoxShape3D).size = scaled.size
		_shape_base[shape] = Transform3D(Basis.IDENTITY, scaled.get_center())
		shape.transform = model.attitude() * (_shape_base[shape] as Transform3D)


## Boîtes de collision et leur place à plat : elles suivent l'assiette du
## modèle (dévers, épave, vol) ; dernière assiette appliquée.
var _shape_base: Dictionary = {}
var _shape_attitude := Transform3D.IDENTITY
## Boîtes de la coque (dans l'ordre de `collision_boxes()["hull"]`, en tête
## de `hull_boxes`) : recalées quand l'Osprey se déplie.
var _hull_shapes: Array[CollisionShape3D] = []
## Passes d'appui feu restantes (`fire_pass`).
var passes_left: int = 0
var _rearm_left: float = REARM_TIME
## En trajet rapide, mode avion (`fly_fast_to`).
var is_cruising: bool = false
## Tour de piste (`fly_tour`) : étape en cours, trajet, distance parcourue,
## stationnaire de départ (monde), et s'il se pose à la fin (parti du sol).
enum Tour { NONE, RISING, LAP, HOLDING, LANDING }
var tour: Tour = Tour.NONE
var _tour_path: Curve3D
var _tour_travel: float = 0.0
var _tour_home := Transform3D.IDENTITY
var _tour_lands: bool = true
## Vaisseau où l'appareil est garé ; vaisseau où il entre ou d'où il sort
## (`dock`, `undock`) ; côté par où il passe (±1), essais d'attente, position et
## cap au bout des trajets déjà programmés.
var docked_in: FlyingShip
## Remorquage vers un hangar (`HangarTow`), ou null : rangé dedans, un
## décollage le sort d'abord.
var hangar: HangarTow
var docking: FlyingShip
var _dock_side: float = 1.0
var _dock_tries: int = 0
var _planned := Vector3.ZERO
var _planned_yaw: float = 0.0
var is_flying: bool = false
## En vol stationnaire (monté, pas encore reposé).
var is_airborne: bool = false
## Montée ou descente du vol stationnaire en cours.
var is_moving: bool = false
## Hauteur du sol sous l'appareil (au décollage).
var ground_y: float = 0.0
## Hauteur du vol stationnaire au-dessus de `ground_y` (un des `HOVER_LEVELS`).
var hover_height: float = HOVER_HEIGHT
## Temps (s) avant que l'appareil, arrivé d'un mouvement, soit stabilisé.
var _settle_left: float = 0.0
var _rope: MeshInstance3D
## Bout du câble (crochet), enfant de la corde ; hauteurs du haut de la corde
## et du sol sous elle.
var _rope_hook: Node3D
var _rope_top_y: float = 0.0
var _rope_ground_y: float = 0.0
## Unités accrochées au câble du treuil, du pied de la corde jusqu'en haut.
var _hoisted: Array[Node3D] = []
## Vrai quand la corde sert de câble de treuil (crochet au bout), faux pour
## une corde de rappel.
var _rope_is_cable: bool = false
var _rappelling: int = 0
## Unités en cours de treuillage, et opérateurs en route vers la corde
## (unité -> vrai).
var _winching: int = 0
var _winch_requests: Dictionary = {}
var _ramp_shape: CollisionShape3D
var _ramp_rails: Array[CollisionShape3D] = []
## Passagers pendant le vol : unité (opérateur ou VIP) -> position dans le
## repère de l'appareil.
var _passengers: Dictionary = {}
## Extraction : pas encore appelé (caché, sans collision), en approche.
var is_away: bool = false
var is_inbound: bool = false
## Point de pose (position de l'appareil dans la scène).
var _landing: Vector3
var _landing_yaw: float = 0.0
## Passage de diversion en cours ; diversion déjà faite (une par mission).
var _documents_aboard: bool = false
## Charge élinguée (caisse ou Sabre), ou null ; place sous les crochets
## (repère de l'appareil), place au sol (départ ou dépose), avancement
## (0 au sol, 1 suspendue), sens (+1 levée, -1 dépose, 0 immobile).
var slung_load: Node3D
## Course contre la montre : temps restant (s), dernier décompte annoncé.
var pickup_left: float = 0.0
var _pickup_told: int = -1
var _sling_hang := Transform3D.IDENTITY
var _sling_ground := Transform3D.IDENTITY
var _sling_progress: float = 0.0
var _sling_dir: int = 0
var _sling_saved: Dictionary = {}
var _sling_cables: Array[MeshInstance3D] = []
var is_diverting: bool = false
var diversion_used: bool = false
var _flight: Tween
var _noise_left: float = 0.0
var _depart_left: float = DEPART_DELAY
## Tout le monde est à bord mais des objectifs restent : déjà signalé.
var _told_pending: bool = false
var structure: float = STRUCTURE
var _heat_warned: bool = false
## Abattu : hors d'usage, il ne revole plus.
var is_disabled: bool = false
var _smoke: Node3D
var _gauge: Label3D
## Vol de nuit : feux de position éteints.
var blacked_out: bool = false
var _revealed_left: float = 0.0
var _strobe_time: float = 0.0
## Servants des affûts (`TiltrotorModel.gun_mounts`), null : personne.
var gunners: Array[Commando] = []
## Véhicule garé dans la soute (null : aucun).
var cargo: Sabre
var _guns: Array[MountedGun] = []
## Cellules réelles : mouvement mesuré (vitesse, accélération lissées),
## poussière, son des rotors.
var _last_position := Vector3.INF
var _last_yaw: float = 0.0
var _yaw_rate: float = 0.0
var _velocity := Vector3.ZERO
var _acceleration := Vector3.ZERO
var _downwash: CPUParticles3D
var _downwash_color: StandardMaterial3D
## Sol soufflé par les rotors (`GROUND_DUST`) : celui de la carte, ou l'eau
## d'une mare sous l'appareil ; épaisseur du nuage (0 à 1).
var _ground_kind: StringName = &"dust"
var _map_ground: StringName = &"dust"
var _dust_strength: float = 0.0
var _ground_probe: float = 0.0
var _probed_ground: float = 0.0
var _rotor_sound: AudioStreamPlayer3D
var _slap_sound: AudioStreamPlayer3D
## Charge du rotor (0 à 1), lissée : règle le claquement des pales.
var _blade_load: float = 0.0
## Coque laissée opaque malgré des opérateurs à bord (`toggle_hull`) ; on
## ne peut alors plus les désigner d'en haut.
var hull_opaque: bool = false
## Équipage (figurants de `TiltrotorModel.crew_points`), et l'affût que
## chacun tient (-1 : aucun).
var _crew: Array[SoldierModel] = []
var _crew_guns: Array[int] = []
## Coups encaissés par chaque membre d'équipage (`CREW_HITS` : tué), regard
## (point visé, temps avant d'en changer), et ceux sortis de l'épave.
var _crew_hits: Array[int] = []
var _crew_gaze: Array[Vector3] = []
var _crew_gaze_left: Array[float] = []
var _crew_evacuated: bool = false
var _crew_rng := RandomNumberGenerator.new()
## Places assises réservées : unité (opérateur ou VIP) -> indice de
## `TiltrotorModel.seat_points`.
var _seat_of: Dictionary = {}
## Opérateurs accroupis en entrant dans une soute basse (`crouch_aboard`).
var _crouched: Dictionary = {}


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP)
	add_to_group(QuickSave.GROUP)


## Vol de nuit tous feux éteints, de jour feux allumés ; suit l'aube et le
## crépuscule (`EventBus.night_changed`).
func _set_blacked_out(night: bool) -> void:
	blacked_out = night
	model.set_lights(not night)


func _ready() -> void:
	if Engine.is_editor_hint():
		_make_model()
		return
	collision_layer = LAYER_OCCLUDERS
	collision_mask = 0
	_make_model()
	model.rotor_speed = rotor_speed
	var boxes := model.collision_boxes()
	# Coque creuse : nez (cockpit), parois, toit, queue, ailes et nacelles.
	for box: AABB in boxes["hull"]:
		_hull_shapes.append(_add_box(self, box))
	# Plancher (jusqu'au sol : on ne passe pas sous l'appareil) et rampe.
	floor_body = StaticBody3D.new()
	floor_body.name = "Floor"
	floor_body.collision_layer = LAYER_OCCLUDERS
	floor_body.collision_mask = 0
	add_child(floor_body)
	for box: AABB in boxes["floor"]:
		_add_box(floor_body, box)
	_ramp_shape = CollisionShape3D.new()
	_ramp_shape.name = "Ramp"
	var slab := BoxShape3D.new()
	slab.size = Vector3(model.ramp_half_width * 2.0, 0.1, model.ramp_length()) * frame_scale
	_ramp_shape.shape = slab
	floor_body.add_child(_ramp_shape)
	_ramp_shape.transform = _ramp_transform(false)
	# Rebords de la rampe, qui la suivent (`_place_rails`) : la navigation
	# contourne son bout au lieu d'en couper le flanc.
	if model.ramp_rail > 0.0:
		for side: float in [-1.0, 1.0]:
			var rail := CollisionShape3D.new()
			rail.name = "RampRail%s" % ("Right" if side > 0.0 else "Left")
			var bar := BoxShape3D.new()
			bar.size = Vector3(0.1, model.ramp_rail, model.ramp_length() - 0.25) * frame_scale
			rail.shape = bar
			floor_body.add_child(rail)
			_ramp_rails.append(rail)
		_place_rails()
	if model.realistic_flight:
		_build_downwash()
	# Son des rotors pour toutes les cellules, vol réaliste ou non.
	_build_rotor_sound()
	_build_crew()
	passes_left = model.fire_passes
	_landing = global_position
	# Treuillage chronométré d'une cellule à potence : stationnaire décalé
	# pour que la corde tombe où pendait celle du bout de la rampe (les
	# cartes sont réglées sur ce point : toit, terrasse).
	if pickup_window > 0.0:
		var shift := (model.ramp_tip_local() - model.hover_reference()) * frame_scale
		_landing += global_basis.orthonormalized() * Vector3(shift.x, 0.0, shift.z)
	for index in model.gun_mounts.size():
		var mount := model.gun_mounts[index]
		var gun := MountedGun.new(self, mount["pivot"], mount["muzzle"])
		gun.reach = GUN_RANGE
		gun.damage = GUN_DAMAGE
		gun.burst = GUN_BURST
		gun.round_interval = GUN_ROUND_INTERVAL
		gun.burst_pause = GUN_BURST_PAUSE
		gun.spread = GUN_SPREAD
		gun.noise = GUN_NOISE
		gun.turn_speed = GUN_TURN_SPEED
		gun.aim_tolerance = GUN_AIM_TOLERANCE
		gun.search_interval = GUN_SEARCH_INTERVAL
		gun.covers = gun_covers.bind(index)
		gun.excluded = body_rids
		# Les éclairs du canon trahissent l'appareil, même tous feux éteints.
		gun.on_burst = func() -> void: _revealed_left = MUZZLE_REVEAL
		_guns.append(gun)
		gunners.append(null)
	_set_blacked_out(LevelRoot.is_night(self))
	EventBus.night_changed.connect(_set_blacked_out)
	_landing_yaw = global_rotation.y
	if insertion:
		_start_insertion.call_deferred()
	elif extraction:
		_go_away()


## Modèle de la cellule choisie (`airframe`), mis à l'échelle.
func _make_model() -> void:
	match airframe:
		Airframe.OSPREY:
			model = OspreyModel.new()
		Airframe.DAP:
			model = DapModel.new()
		Airframe.STINGRAY:
			model = StingrayModel.new()
		_:
			model = TiltrotorModel.new()
	model.name = "Model"
	model.livery = livery
	model.tail_number = tail_number
	if airframe == Airframe.QUAD:
		model.blade_count = blade_count
		model.use_quad_flight()
	if model is OspreyModel:
		(model as OspreyModel).stowed = stowed
	frame_scale = model.game_scale
	add_child(model)
	model.scale = Vector3.ONE * frame_scale


## Rebords de part et d'autre de la rampe, posés sur sa forme.
func _place_rails() -> void:
	for index in _ramp_rails.size():
		var side := -1.0 if index == 0 else 1.0
		_ramp_rails[index].transform = _ramp_shape.transform * Transform3D(Basis.IDENTITY, Vector3(side * (model.ramp_half_width + 0.05), model.ramp_rail * 0.5, -0.12) * frame_scale)


## Forme de la rampe (repère local), relevée ou abaissée, autour de sa
## charnière (`TiltrotorModel.ramp_hinge` : rampe arrière, ou marchepied
## d'une porte latérale), rotation sur X comme dans le modèle.
func _ramp_transform(closed: bool) -> Transform3D:
	var angle := model.ramp_closed_angle if closed else model.ramp_open_angle
	var length := model.ramp_length() * (model.ramp_closed_length if closed else 1.0)
	var hinge := model.ramp_hinge()
	return Transform3D(hinge.basis * Basis(Vector3.RIGHT, angle), hinge.origin * frame_scale) * Transform3D(Basis.IDENTITY, Vector3(0, -0.05, length * frame_scale * 0.5))


## Ajoute à `body` une forme pour la boîte `box` (repère du modèle, avant
## mise à l'échelle) ; la garde pour `distance_to_hull`.
func _add_box(body: StaticBody3D, box: AABB) -> CollisionShape3D:
	var scaled := AABB(box.position * frame_scale, box.size * frame_scale)
	hull_boxes.append(scaled)
	var shape := CollisionShape3D.new()
	var cube := BoxShape3D.new()
	cube.size = scaled.size
	shape.shape = cube
	shape.position = scaled.get_center()
	body.add_child(shape)
	_shape_base[shape] = shape.transform
	return shape


## Soute (repère local) : du plancher au plafond, de la cloison au haut de
## la rampe.
func cabin_box() -> AABB:
	return AABB(Vector3(-model.cabin_half_width, model.floor_height - 0.3, model.cabin_front) * frame_scale,
		Vector3(model.cabin_half_width * 2.0, model.cabin_ceiling - model.floor_height + 0.3, model.cabin_back - model.cabin_front) * frame_scale)


## Vrai si `point` (monde) est dans la soute.
func cabin_contains(point: Vector3) -> bool:
	return not is_away and cabin_box().has_point(model.attitude().affine_inverse() * to_local(point))


## Places utilisables (indices de `TiltrotorModel.seat_points`) : celles
## qu'un véhicule garé à l'avant n'occupe pas.
func usable_seats() -> Array[int]:
	var out: Array[int] = []
	var points := model.seat_points()
	var front := (Sabre.STOW_Z + 3.6) / SCALE if cargo else -INF
	for index in points.size():
		if points[index].origin.z >= front:
			out.append(index)
	return out


## Nombre de places assises de la soute.
func capacity() -> int:
	return usable_seats().size()


## Place réservée à `unit` (opérateur ou VIP), ou la première libre qu'on
## lui réserve ; -1 si la soute est pleine.
func seat_for(unit: Node3D) -> int:
	if _seat_of.has(unit):
		return _seat_of[unit]
	var taken := _seat_of.values()
	for index in usable_seats():
		if not taken.has(index):
			_seat_of[unit] = index
			return index
	return -1


## Libère la place de `unit`.
func free_seat(unit: Node3D) -> void:
	_seat_of.erase(unit)


## Place `index` (monde) : au plancher, devant le siège.
func seat_point(index: int) -> Vector3:
	return to_global(model.attitude() * (model.seat_points()[index].origin * frame_scale))


## Orientation (lacet, monde) de l'occupant de la place `index`.
func seat_yaw(index: int) -> float:
	return global_rotation.y + model.seat_points()[index].basis.get_euler().y


## Place de la `index`-ième unité qui embarque : la `index`-ième place
## assise utilisable (repli : dans l'axe de la soute, de l'avant vers la
## rampe).
func cabin_point(index: int = 0) -> Vector3:
	var usable := usable_seats()
	if not usable.is_empty():
		return seat_point(usable[index % usable.size()])
	# Un véhicule garé à l'avant : les places commencent derrière lui.
	var front := model.cabin_front + 1.0
	if cargo:
		front = (Sabre.STOW_Z + 3.6) / SCALE
	var z := lerpf(front, model.cabin_back - 0.8, fposmod(index * 0.3, 1.0))
	return to_global(Vector3(0, model.floor_height, z) * frame_scale)


## Appareil dont la soute contient `point`, ou null.
static func cabin_at(tree: SceneTree, point: Vector3) -> Tiltrotor:
	for node in tree.get_nodes_in_group(GROUP):
		var aircraft := node as Tiltrotor
		if aircraft and aircraft.cabin_contains(point):
			return aircraft
	return null


## Vrai si `collider` est la coque d'un appareil translucide (opérateur à
## bord) : les clics la traversent jusqu'au plancher.
static func is_revealed_body(collider: Object) -> bool:
	var aircraft := collider as Tiltrotor
	return aircraft != null and aircraft.model.is_cut()


## Relève (`closed`) ou abaisse la rampe. Renvoie faux si rien n'a changé
## (déjà dans cet état, appareil détruit ou en vol, quelqu'un sur la rampe).
func set_ramp_closed(closed: bool, animate: bool = true) -> bool:
	if closed == is_ramp_closed or is_destroyed or is_flying or is_moving or is_away or is_inbound:
		return false
	if is_ramp_blocked() or (docked_in and docked_in.is_flying()):
		return false
	_apply_ramp(closed, animate)
	Sfx.play_at(&"clink", to_global(model.ramp_hinge().origin * frame_scale), -4.0)
	return true


func _apply_ramp(closed: bool, animate: bool) -> void:
	is_ramp_closed = closed
	if closed and _rope:
		_rope.queue_free()
		_rope = null
	model.set_ramp_closed(closed, _ramp_time() if animate else 0.0)
	_ramp_shape.transform = model.attitude() * _ramp_transform(closed)
	_place_rails()
	EventBus.navigation_obstacle_moved.emit()
	EventBus.sight_blockers_changed.emit()


## Vrai si une unité se tient sur la rampe (ou sous elle, à son pied).
func is_ramp_blocked() -> bool:
	var hinge := model.ramp_hinge().affine_inverse()
	var reach := model.ramp_length() * cos(model.ramp_open_angle)
	for group: StringName in [&"commandos", Enemy.ALL_GROUP, &"vips"]:
		for node in get_tree().get_nodes_in_group(group):
			var unit := node as Node3D
			if unit == null:
				continue
			var local := to_local(unit.global_position) / frame_scale
			var on_ramp := hinge * local
			if absf(on_ramp.x) < model.ramp_half_width + 0.4 \
					and on_ramp.z > -0.3 and on_ramp.z < reach + 0.4 \
					and local.y < model.floor_height + 0.5:
				return true
	return false


## Opérateurs vivants dans la soute.
func passengers() -> Array[Commando]:
	var aboard: Array[Commando] = []
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and cabin_contains(unit.global_position + Vector3.UP * 0.3):
			aboard.append(unit)
	return aboard


## Raison pour laquelle on ne peut pas décoller (vide : c'est possible).
func take_off_problem() -> String:
	if is_destroyed:
		return "appareil détruit"
	if is_flying:
		return "déjà en vol"
	if docked_in:
		return "garé dans la soute : sortir d'abord"
	if is_away or is_inbound:
		return "pas encore arrivé"
	if is_disabled:
		return "appareil endommagé"
	if is_airborne or is_moving:
		return "atterrir d'abord"
	if hangar and hangar.is_towing():
		return "remorquage en cours"
	if hangar and hangar.holds(self) and hangar.pad_blocked():
		return "zone de pose occupée"
	var weather := SeaWeather.flight_problem(get_tree())
	if weather != "":
		return weather
	var aboard := passengers()
	if aboard.is_empty():
		return "personne à bord"
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and not aboard.has(unit):
			return "tous les opérateurs à bord"
	if wait_for_vips:
		var vips := vips_aboard()
		for node in get_tree().get_nodes_in_group(&"vips"):
			var vip := node as Vip
			if vip and not vip.is_dead and not vip.is_evacuated and not vips.has(vip):
				return "%s n'est pas à bord" % vip.display_name
	if not is_ramp_closed and is_ramp_blocked():
		return "quelqu'un sur la rampe"
	return ""


## `pilot` prend les commandes : rampe relevée, rotors lancés, puis
## décollage avec les passagers ; objectif rempli, mission réussie.
## Renvoie faux si c'est impossible (`take_off_problem`).
func take_off(pilot: Commando) -> bool:
	if take_off_problem() != "":
		return false
	if hangar and hangar.holds(self):
		return hangar.tow_out_then(take_off.bind(pilot))
	if not is_ramp_closed:
		_apply_ramp(true, true)
	is_flying = true
	for unit in passengers():
		unit.stop()
		_passengers[unit] = _local_transform(unit)
	for vip in vips_aboard():
		_passengers[vip] = _local_transform(vip)
	if pilot:
		pilot.stop()
	if cargo:
		_passengers[cargo] = _local_transform(cargo)
	EventBus.noise_emitted.emit(global_position, ROTOR_NOISE, &"help")
	var flight := create_tween()
	if model.realistic_flight:
		ground_y = global_position.y
		# Rampe relevée pendant la mise en route ; les passagers montent
		# avec l'appareil dès qu'il quitte le sol.
		flight.tween_property(model, "rotor_speed", FLIGHT_ROTOR_SPEED, maxf(model.spin_up_time, model.ramp_time)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		flight.tween_callback(_lift_passengers)
		_scripted_departure(flight, true)
		flight.tween_callback(_flown_away)
		return true
	flight.tween_property(model, "rotor_speed", FLIGHT_ROTOR_SPEED, SPIN_UP).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	flight.tween_callback(_lift_passengers)
	var goal := global_position + Vector3.UP * CLIMB_HEIGHT - global_basis.z * CLIMB_DISTANCE
	flight.tween_property(self, "global_position", goal, CLIMB_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	flight.tween_callback(_flown_away)
	return true


## Corps de l'appareil (coque, plancher et rampe), que les tirs depuis la
## soute ignorent porte ouverte.
func body_rids() -> Array[RID]:
	return [get_rid(), floor_body.get_rid()]


## Raison pour laquelle on ne peut pas monter en vol stationnaire (vide :
## c'est possible).
func rise_problem() -> String:
	if docked_in:
		return "garé dans la soute : sortir d'abord"
	if hangar and hangar.is_towing():
		return "remorquage en cours"
	if hangar and hangar.holds(self) and hangar.pad_blocked():
		return "zone de pose occupée"
	return _start_problem()


func _start_problem() -> String:
	if is_destroyed:
		return "appareil détruit"
	if is_away or is_inbound:
		return "pas encore arrivé"
	if is_disabled:
		return "appareil endommagé"
	if model is OspreyModel and (model as OspreyModel).is_unfolding():
		return "dépliage en cours"
	if model is OspreyModel and (model as OspreyModel).stowed:
		return "appareil rangé : le déplier d'abord"
	if is_flying or is_airborne or is_moving:
		return "déjà en vol"
	if passengers().is_empty():
		return "personne à bord"
	if not is_ramp_closed and is_ramp_blocked():
		return "quelqu'un sur la rampe"
	return ""


## Monte en vol stationnaire à `HOVER_HEIGHT` avec les opérateurs à bord.
func rise() -> bool:
	if rise_problem() != "":
		return false
	if hangar and hangar.holds(self):
		return hangar.tow_out_then(rise)
	ground_y = global_position.y
	hover_height = HOVER_LEVELS[0]
	_move_to_height(ground_y + hover_height, true)
	return true


## Raison pour laquelle on ne peut pas atterrir (vide : c'est possible).
func land_problem() -> String:
	if not is_airborne or is_moving:
		return "pas en vol"
	if _rappelling > 0:
		return "rappel en cours"
	if _winching > 0:
		return "treuillage en cours"
	if slung_load:
		return "charge élinguée"
	if pickup_left > 0.0:
		return "ne se pose pas"
	if _someone_below():
		return "quelqu'un sous l'appareil"
	var pad := Hovercraft.with_pad_under(get_tree(), global_position)
	if pad and pad.is_driving:
		return "aéroglisseur en marche"
	if not _flat_below():
		return "terrain impropre"
	return ""


## Se repose au sol avec les opérateurs restés à bord.
func land() -> bool:
	if land_problem() != "":
		return false
	if _rope:
		_rope.queue_free()
		_rope = null
	_move_to_height(ground_y, false)
	return true


## Monte (`up`) ou descend jusqu'à `height`, rotors lancés ; les passagers
## suivent, physique suspendue.
func _move_to_height(height: float, up: bool) -> void:
	is_moving = true
	is_airborne = false
	_carry(passengers())
	EventBus.noise_emitted.emit(Vector3(global_position.x, ground_y, global_position.z), rotor_noise_radius(), &"help")
	_flight = create_tween()
	var real := model.realistic_flight
	if up and model.rotor_speed < FLIGHT_ROTOR_SPEED - 0.01:
		var spin := model.spin_up_time if real else SPIN_UP * 0.6
		_flight.tween_property(model, "rotor_speed", FLIGHT_ROTOR_SPEED, spin).set_trans(Tween.TRANS_SINE if real else Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT if real else Tween.EASE_IN)
	# Cellule réelle : elle quitte le sol en douceur et se pose sans à-coup.
	_flight.tween_property(self, "global_position:y", height, model.hover_time if real else HOVER_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not up:
		_flight.tween_property(model, "rotor_speed", 0.0, model.spin_down_time if real else SPIN_UP * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flight.tween_callback(_arrived.bind(up))


func _arrived(up: bool) -> void:
	is_moving = false
	_settle_left = SETTLE_TIME
	is_airborne = up
	for unit: Node3D in _passengers:
		if is_instance_valid(unit) and unit is CharacterBody3D:
			unit.process_mode = Node.PROCESS_MODE_INHERIT
			(unit as CharacterBody3D).velocity = Vector3.ZERO
	_passengers.clear()
	for unit in passengers():
		unit.airborne_in = self if up else null
	# Le sol sous l'appareil se libère (ou se referme) pour la navigation.
	EventBus.navigation_obstacle_moved.emit()
	EventBus.sight_blockers_changed.emit()
	if up and hover_objective != &"" and tour == Tour.NONE:
		EventBus.objective_completed.emit(hover_objective)
	if tour == Tour.RISING:
		_start_lap()
	elif tour == Tour.LANDING:
		_finish_tour()


# --- Tour de piste --------------------------------------------------------------

## Raison pour laquelle l'appareil ne peut pas faire un tour de piste (vide :
## c'est possible). Un drone part aussi à vide.
func tour_problem() -> String:
	if model.tour_speed <= 0.0:
		return "pas de tour de piste"
	if tour != Tour.NONE:
		return "déjà en tour de piste"
	if is_airborne:
		return "charge élinguée" if slung_load else fly_problem()
	var problem := rise_problem()
	if problem == "personne à bord":
		problem = "quelqu'un sur la rampe" if not is_ramp_closed and is_ramp_blocked() else ""
	return problem


## Tour de piste : la rampe se relève, l'appareil décolle à la verticale,
## accélère en montant, vire deux fois à gauche, revient à sa place et s'y
## pose, rampe abaissée. Parti d'un stationnaire, il y revient. La caméra et
## les vues subjectives suivent les passagers (`FlyingShip.CARRIER_META`).
func fly_tour() -> bool:
	if tour_problem() != "":
		return false
	_tour_lands = not is_airborne
	if not is_ramp_closed:
		_apply_ramp(true, true)
	_mark_passengers()
	EventBus.radio_message.emit("Drone : « Rampe fermée. Tour de piste. »")
	tour = Tour.RISING
	# On regarde voler l'appareil : coque opaque (`toggle_hull` la rouvre).
	hull_opaque = true
	if is_airborne:
		_start_lap()
	else:
		ground_y = global_position.y
		hover_height = HOVER_LEVELS[0]
		_move_to_height(ground_y + hover_height, true)
	return true


## Pupitre d'une carte d'essai (`TriggerZone`) : lance le tour de piste.
func trigger(_zone: TriggerZone) -> void:
	var problem := tour_problem()
	if problem == "":
		fly_tour()
	elif tour == Tour.NONE:
		EventBus.radio_message.emit("Drone : « Impossible : %s. »" % problem)


func _start_lap() -> void:
	if _rope:
		_rope.queue_free()
		_rope = null
	_carry(passengers())
	is_moving = true
	is_airborne = false
	is_cruising = true
	model.cruising = true
	_tour_home = Transform3D(Basis(Vector3.UP, global_rotation.y), global_position)
	_tour_path = FlyingShip.circuit_curve(model.tour_radius, model.tour_leg, 0.0, model.tour_height - hover_height)
	_tour_travel = 0.0
	tour = Tour.LAP


## À chaque image physique : avance sur le circuit, puis attend au-dessus de
## sa place qu'elle soit libre pour se poser.
func _update_tour(delta: float) -> void:
	if tour == Tour.LAP:
		var total := _tour_path.get_baked_length()
		_tour_travel += FlyingShip.speed_at(_tour_travel, total, model.tour_speed, model.tour_accel, model.tour_brake) * delta
		if _tour_travel < total:
			var ahead := _tour_path.sample_baked(minf(_tour_travel + 5.0, total)) - _tour_path.sample_baked(maxf(_tour_travel - 5.0, 0.0))
			global_position = _tour_home * _tour_path.sample_baked(_tour_travel)
			global_rotation.y = _tour_home.basis.get_euler().y + atan2(-ahead.x, -ahead.z)
			return
		global_position = _tour_home.origin
		global_rotation.y = _tour_home.basis.get_euler().y
		is_cruising = false
		model.cruising = false
		if not _tour_lands:
			_finish_tour()
			_arrived(true)
			return
		tour = Tour.HOLDING
		if _someone_below():
			EventBus.radio_message.emit("Drone : « Aire occupée. J'attends qu'elle se libère. »")
	if tour == Tour.HOLDING and not _someone_below() and _flat_below():
		tour = Tour.LANDING
		_move_to_height(ground_y, false)


## Tour fini, posé ou de retour en stationnaire.
func _finish_tour() -> void:
	var travelled := not passengers().is_empty()
	_end_tour()
	if _tour_lands:
		_apply_ramp(false, true)
		EventBus.radio_message.emit("Drone : « Posé. Rampe abaissée. »")
	if travelled and tour_objective != &"":
		EventBus.objective_completed.emit(tour_objective)


## Le tour s'arrête là (fini, abattu, partie rechargée).
func _end_tour() -> void:
	tour = Tour.NONE
	hull_opaque = false
	is_cruising = false
	model.cruising = false
	_unmark_passengers()


## Passagers suivis par la caméra et les vues subjectives.
func _mark_passengers() -> void:
	for unit in passengers():
		unit.set_meta(FlyingShip.CARRIER_META, model)


func _unmark_passengers() -> void:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		if node.has_meta(FlyingShip.CARRIER_META) and node.get_meta(FlyingShip.CARRIER_META) == model:
			node.remove_meta(FlyingShip.CARRIER_META)


# --- Soute d'un vaisseau --------------------------------------------------------

## Hauteur des patins au-dessus du plancher pendant l'entrée (m) ; vitesses en
## approche, sous le vaisseau et dans la porte (m/s) ; durée de la pose (s) ;
## attente d'un passage libre avant de renoncer (s).
const DOCK_CLEARANCE := 0.6
const DOCK_APPROACH := 11.0
const DOCK_UNDER := 7.0
const DOCK_CREEP := 3.0
const DOCK_TOUCH := 3.0
const DOCK_PATIENCE := 20

## Vaisseau de la carte dont la soute accueille l'appareil, ou null.
func dock_ship() -> FlyingShip:
	if not model.fits_hold:
		return null
	for node in get_tree().get_nodes_in_group(FlyingShip.GROUP):
		var ship := node as FlyingShip
		if ship and ship.dock_spot != Vector3.INF:
			return ship
	return null


## Raison pour laquelle l'appareil ne peut pas se garer dans la soute du
## vaisseau (vide : c'est possible).
func dock_problem() -> String:
	var ship := dock_ship()
	if ship == null:
		return "pas de vaisseau"
	if docked_in:
		return "déjà garé"
	if slung_load:
		return "charge élinguée"
	var problem := fly_problem() if is_airborne else rise_problem()
	return problem if problem != "" else ship.dock_problem(self)


## Se gare dans la soute : décolle s'il est posé, rejoint le côté du vaisseau,
## passe sous le cou, s'aligne devant la porte, entre à reculons et se pose. La
## rampe du vaisseau s'ouvre s'il le faut.
func dock() -> bool:
	if dock_problem() != "":
		return false
	var ship := dock_ship()
	var gate := _begin_docking(ship)
	EventBus.radio_message.emit("Drone : « Je me gare dans %s. »" % ship.dock_name)
	_flight = create_tween()
	if not is_airborne:
		ground_y = global_position.y
		_spin_up()
		hover_height = HOVER_LEVELS[0]
		_leg(global_position + Vector3.UP * hover_height, 0.0, model.hover_time)
	is_airborne = false
	_dock_side = 1.0 if ship.to_local(global_position).x >= 0.0 else -1.0
	var aside := _dock_aside(ship)
	# Au-dessus de ce qui se trouve entre lui et le point d'attente.
	var samples := PackedVector3Array()
	var count := ceili(_planned.distance_to(aside) / 4.0)
	for k in count + 1:
		samples.append(_planned.lerp(aside, float(k) / maxi(count, 1)))
	var height := maxf(_planned.y, _highest_along(samples) + 8.0)
	_leg(Vector3(_planned.x, height, _planned.z), DOCK_UNDER)
	_veer_to(aside)
	_leg(Vector3(aside.x, height, aside.z), DOCK_APPROACH)
	_veer_to(gate)
	_leg(aside, DOCK_UNDER)
	_leg(gate, DOCK_UNDER)
	_veer(ship.global_rotation.y)
	_flight.tween_callback(_wait_lane.bind(_enter_hold, _give_up))
	return true


## Raison pour laquelle l'appareil garé ne peut pas sortir (vide : il peut).
func undock_problem() -> String:
	if docked_in == null:
		return "pas garé"
	var problem := _start_problem()
	return problem if problem != "" else docked_in.dock_problem(self)


## Sort de la soute, nez devant, et reste en stationnaire à côté du vaisseau.
func undock() -> bool:
	if undock_problem() != "":
		return false
	_begin_docking(docked_in)
	EventBus.radio_message.emit("Drone : « Rampe fermée. Je sors. »")
	_flight = create_tween()
	_spin_up()
	_flight.tween_callback(_wait_lane.bind(_leave_hold, _stay_docked))
	return true


## Début d'une manœuvre dans la soute : rampes, passagers, coque opaque.
## Renvoie le point d'alignement devant la porte (monde).
func _begin_docking(ship: FlyingShip) -> Vector3:
	docking = ship
	ship.hosted = self
	if not ship.ramp_down():
		ship.open_cargo()
	ship.bay_busy = true
	if not is_ramp_closed:
		_apply_ramp(true, true)
	if _rope:
		_rope.queue_free()
		_rope = null
	_mark_passengers()
	_carry(passengers())
	hull_opaque = true
	is_moving = true
	_noise_left = 0.0
	_dock_tries = 0
	_planned = global_position
	_planned_yaw = global_rotation.y
	return _dock_gate(ship)


func _dock_gate(ship: FlyingShip) -> Vector3:
	return ship.to_global(Vector3(ship.dock_spot.x, ship.dock_spot.y + DOCK_CLEARANCE, ship.dock_gate))


## Point d'attente, sur le côté du vaisseau, à hauteur de la porte.
func _dock_aside(ship: FlyingShip) -> Vector3:
	return ship.to_global(Vector3(_dock_side * ship.dock_side, ship.dock_spot.y + DOCK_CLEARANCE, ship.dock_gate))


func _spin_up() -> void:
	_flight.tween_property(model, "rotor_speed", FLIGHT_ROTOR_SPEED, model.spin_up_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Ajoute à `_flight` un trajet jusqu'à `goal`, à `speed` de moyenne (ou en
## `time` secondes).
func _leg(goal: Vector3, speed: float, time: float = 0.0) -> void:
	var distance := _planned.distance_to(goal)
	if distance > 0.05:
		_flight.tween_property(self, "global_position", goal, time if time > 0.0 else maxf(distance / speed, 1.5)) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_planned = goal


func _veer(yaw: float) -> void:
	var turn := wrapf(yaw - _planned_yaw, -PI, PI)
	if absf(turn) > 0.01:
		_flight.tween_property(self, "global_rotation:y", _planned_yaw + turn, maxf(absf(turn) * TURN_TIME, 0.8)) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_planned_yaw += turn


func _veer_to(point: Vector3) -> void:
	var flat := point - _planned
	if Vector2(flat.x, flat.z).length() > 1.0:
		_veer(atan2(-flat.x, -flat.z))


## Attend, une seconde à la fois, que la rampe du vaisseau soit au sol et le
## passage libre, puis appelle `next` ; après `DOCK_PATIENCE`, `give_up`.
func _wait_lane(next: Callable, give_up: Callable) -> void:
	if docking.ramp_down() and docking.lane_clear(self):
		next.call()
		return
	if docking.ramp_down():
		_dock_tries += 1
		if _dock_tries == 1:
			EventBus.radio_message.emit("Drone : « Quelqu'un sur le passage. J'attends qu'il se libère. »")
	if _dock_tries > DOCK_PATIENCE:
		EventBus.radio_message.emit("Drone : « Passage toujours occupé. Je renonce. »")
		give_up.call()
		return
	_flight = create_tween()
	_flight.tween_interval(1.0)
	_flight.tween_callback(_wait_lane.bind(next, give_up))


## Entre à reculons, se pose, coupe les rotors.
func _enter_hold() -> void:
	var place := docking.dock_place().origin
	ground_y = place.y
	_flight = create_tween()
	_leg(place + Vector3.UP * DOCK_CLEARANCE, DOCK_CREEP)
	_leg(place, 0.0, DOCK_TOUCH)
	_flight.tween_callback(func() -> void:
		if dock_objective != &"":
			EventBus.objective_completed.emit(dock_objective))
	_stay_docked()


## Posé dans la soute : rotors coupés, rampe abaissée.
func _stay_docked() -> void:
	# Entrée : suite du trajet en cours ; sortie abandonnée : il n'a pas bougé.
	if docked_in:
		_flight = create_tween()
	_flight.tween_property(model, "rotor_speed", 0.0, model.spin_down_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flight.tween_callback(func() -> void:
		docked_in = docking
		_end_docking()
		_arrived(false)
		_apply_ramp(false, true)
		EventBus.radio_message.emit("Drone : « Garé dans la soute. Rampe abaissée. »"))


func _leave_hold() -> void:
	_flight = create_tween()
	_leg(_planned + Vector3.UP * DOCK_CLEARANCE, 0.0, DOCK_TOUCH)
	_leg(_dock_gate(docking), DOCK_CREEP)
	_give_up_legs()


## Passage bouché : retour en stationnaire à côté du vaisseau.
func _give_up() -> void:
	_flight = create_tween()
	_give_up_legs()


## Du point d'alignement au stationnaire, à côté du vaisseau.
func _give_up_legs() -> void:
	var ship := docking
	var aside := _dock_aside(ship)
	_veer_to(aside)
	_flight.tween_callback(func() -> void: ground_y = _surface_below(global_position, Vector3(aside.x, ship.global_position.y, aside.z)).y)
	_leg(aside, DOCK_UNDER)
	var below := _surface_below(aside, Vector3(aside.x, ship.global_position.y, aside.z)).y
	hover_height = HOVER_LEVELS[0]
	_leg(Vector3(aside.x, below + hover_height, aside.z), DOCK_CREEP)
	_flight.tween_callback(func() -> void:
		ground_y = below
		docked_in = null
		ship.hosted = null
		_end_docking()
		_arrived(true))


## Manœuvre finie ou interrompue : le vaisseau reprend la main sur sa rampe.
func _end_docking() -> void:
	docking.bay_busy = false
	if docked_in == null:
		docking.hosted = null
	docking = null
	hull_opaque = false
	_unmark_passengers()


## Passagers emportés : ils suivent l'appareil, physique suspendue.
func _carry(units: Array[Commando]) -> void:
	for unit in units:
		unit.stop()
		unit.airborne_in = null
		unit.process_mode = Node.PROCESS_MODE_DISABLED
		_passengers[unit] = _local_transform(unit)
	# Le véhicule garé dans la soute suit aussi.
	if cargo:
		_passengers[cargo] = _local_transform(cargo)


## Place de `node` dans le repère de l'appareil.
func _local_transform(node: Node3D) -> Transform3D:
	return global_transform.affine_inverse() * node.global_transform


## Vrai si une unité se tient au sol sous l'emprise de l'appareil (sans les
## ennemis si `friends_only`).
func _someone_below(friends_only: bool = false) -> bool:
	var groups: Array[StringName] = [&"commandos", &"vips"]
	if not friends_only:
		groups.append(Enemy.ALL_GROUP)
	for group: StringName in groups:
		for node in get_tree().get_nodes_in_group(group):
			var unit := node as Node3D
			if unit == null or (unit is Commando and (unit as Commando).airborne_in == self):
				continue
			var local := to_local(unit.global_position)
			for box in hull_boxes:
				if local.x > box.position.x - 0.5 and local.x < box.end.x + 0.5 \
						and local.z > box.position.z - 0.5 and local.z < box.end.z + 0.5 \
						and local.y < -1.0:
					return true
	return false


## Point d'accroche de la corde de rappel (monde) : bout de la rampe
## abaissée, ou potence de la cellule (`TiltrotorModel.rope_anchor`).
func ramp_tip() -> Vector3:
	var anchor := model.rope_anchor()
	if anchor != Vector3.INF:
		return model.to_global(anchor)
	return model.ramp_pivot.to_global(Vector3(0, 0, model.ramp_length()))


## Pied de la corde : premier sol (terrain, toit, caisse) sous le bout de la
## rampe.
func rope_foot() -> Vector3:
	var tip := ramp_tip()
	return _surface_below(tip, Vector3(tip.x, ground_y, tip.z))


## Premier sol sous `from` (l'appareil ignoré), ou `fallback`.
func _surface_below(from: Vector3, fallback: Vector3) -> Vector3:
	var start := Vector3(from.x, maxf(from.y, global_position.y + 6.0), from.z)
	var query := PhysicsRayQueryParameters3D.create(start, start + Vector3.DOWN * 300.0, 0b11, body_rids())
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit["position"] if not hit.is_empty() else fallback


## Vrai si le sol sous l'appareil est plat : nez, queue et nacelles au
## niveau du centre.
func _flat_below() -> bool:
	var center := _surface_below(global_position, Vector3.INF)
	if center == Vector3.INF:
		return false
	model.ground_tilt = Vector2.ZERO
	# Appareil à roues : toujours posé selon le plan de ses roues, même
	# presque à plat (sinon une roue s'enfoncerait).
	if model.slope_limit > 0.0:
		return _slope_below(center)
	for local: Vector3 in model.footprint:
		var point := _surface_below(to_global(local * frame_scale), Vector3.INF)
		if point == Vector3.INF or absf(point.y - center.y) > LANDING_TOLERANCE:
			return false
	ground_y = center.y
	return true


## Dévers sous les roues (`TiltrotorModel.wheel_points`, trois roues) :
## vrai si la pente reste sous `slope_limit` et que le reste de l'emprise
## suit le plan des roues ; l'appareil se posera sur la roue amont (hauteur
## `ground_y`), puis basculera sur les autres (`ground_tilt`).
func _slope_below(center: Vector3) -> bool:
	if model.slope_limit <= 0.0 or model.wheel_points.size() != 3:
		return false
	var lows: Array[float] = []
	for local: Vector3 in model.wheel_points:
		var point := _surface_below(to_global(local * frame_scale), Vector3.INF)
		if point == Vector3.INF:
			return false
		lows.append(point.y)
	# Repère : roues principales gauche (0), droite (1), roulette (2).
	var left := model.wheel_points[0]
	var right := model.wheel_points[1]
	var tail := model.wheel_points[2]
	var roll := atan((lows[1] - lows[0]) / ((right.x - left.x) * frame_scale))
	var pitch := -atan((lows[2] - (lows[0] + lows[1]) * 0.5) / ((tail.z - left.z) * frame_scale))
	var limit := deg_to_rad(model.slope_limit)
	if absf(roll) > limit or absf(pitch) > limit:
		return false
	var top := 0
	for i in 3:
		if lows[i] > lows[top]:
			top = i
	# Le plan des roues, prolongé, doit porter le reste de l'emprise (rien
	# qui dépasse : rocher, muret, creux profond).
	var pivot := model.wheel_points[top]
	var turn := Basis.from_euler(Vector3(pitch, 0.0, roll))
	var rest := Transform3D(turn, pivot - turn * pivot)
	var base := lows[top] - pivot.y * frame_scale
	for local: Vector3 in model.footprint:
		var point := _surface_below(to_global(local * frame_scale), Vector3.INF)
		var plane := base + (rest * local).y * frame_scale
		if point == Vector3.INF or absf(point.y - plane) > LANDING_TOLERANCE:
			return false
	if absf(center.y - (base + (rest * Vector3.ZERO).y * frame_scale)) > LANDING_TOLERANCE:
		return false
	ground_y = base
	model.ground_pivot = pivot
	model.ground_tilt = Vector2(pitch, roll)
	return true


## Rayon (m) du bruit des rotors au sol : plein jusqu'au premier palier, il
## décroît avec la hauteur jusqu'à `HIGH_NOISE_SHARE` au dernier.
func rotor_noise_radius() -> float:
	# Mode avion : le bruit des proprotors porte loin.
	if is_cruising:
		return CRUISE_NOISE
	var floor_y := _landing.y if is_inbound else ground_y
	var height := global_position.y - floor_y
	var low := HOVER_LEVELS[0]
	var high := HOVER_LEVELS[HOVER_LEVELS.size() - 1]
	return ROTOR_NOISE * lerpf(1.0, HIGH_NOISE_SHARE, clampf((height - low) / (high - low), 0.0, 1.0))


## Précision gardée par un tireur à bord (voir `Commando.steadiness`) :
## réduite en vol, davantage tant que l'appareil se stabilise.
func steadiness() -> float:
	if not is_airborne:
		return 1.0
	return lerpf(HOVER_STEADINESS, MOVING_STEADINESS, _settle_left / SETTLE_TIME)


## Palier voisin (plus haut si `up`), ou -1 s'il n'y en a pas.
func next_altitude(up: bool) -> float:
	var index := HOVER_LEVELS.find(hover_height)
	if index < 0:
		index = 0
	index += 1 if up else -1
	return HOVER_LEVELS[index] if index >= 0 and index < HOVER_LEVELS.size() else -1.0


## Monte (`up`) ou descend d'un palier en vol stationnaire. Renvoie faux si
## c'est impossible.
func change_altitude(up: bool) -> bool:
	var height := next_altitude(up)
	if height < 0.0 or fly_problem() != "":
		return false
	if _rope:
		_rope.queue_free()
		_rope = null
	hover_height = height
	_move_to_height(ground_y + hover_height, true)
	return true


## Raison pour laquelle l'appareil ne peut pas se déplacer (vide : c'est
## possible).
func fly_problem() -> String:
	if is_disabled:
		return "appareil endommagé"
	if not is_airborne or is_moving:
		return "pas en vol stationnaire"
	if _rappelling > 0:
		return "rappel en cours"
	if _winching > 0:
		return "treuillage en cours"
	if _sling_dir != 0:
		return "élingage en cours"
	if pickup_left > 0.0:
		return "attend l'équipe sur place"
	return ""


## Raison pour laquelle on ne peut pas traverser la carte en mode avion
## (vide : c'est possible).
func fast_fly_problem() -> String:
	if model.cruise_speed <= 0.0:
		return "pas de mode avion"
	return fly_problem()


## Trajet rapide en mode avion jusqu'au-dessus de `point` (cellules à
## `cruise_speed`) : il part dans l'axe et vire en courbe vers le point
## (inclinaison déduite du lacet) si celui-ci n'est pas devant, accélère en
## montant (les nacelles basculent avec la vitesse), croise assez haut pour
## passer le relief et les bâtiments du trajet, puis freine en descendant
## jusqu'au stationnaire d'arrivée. Bruyant tout du long (`CRUISE_NOISE`).
## Trop près : un déplacement ordinaire.
func fly_fast_to(point: Vector3) -> bool:
	if fast_fly_problem() != "":
		return false
	var flat := point - global_position
	flat.y = 0.0
	if flat.length() < CRUISE_MIN_DISTANCE:
		return fly_to(point)
	var height := hover_height
	var from := global_position
	var ahead := -global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	var turn := wrapf(atan2(-flat.x, -flat.z) - global_rotation.y, -PI, PI)
	# Point de contrôle de la courbe : dans l'axe actuel si le point est sur
	# le côté ou derrière ; sinon (presque devant), il pivote d'abord.
	var curved := absf(turn) > CRUISE_STRAIGHT
	var bend := from + ahead * clampf(flat.length() * 0.4, 40.0, 140.0)
	var last_leg := (point - (bend if curved else from))
	var yaw := atan2(-last_leg.x, -last_leg.z)
	var goal := _hover_goal(point, yaw, height)
	var path := PackedVector3Array()
	for k in CRUISE_SAMPLES + 1:
		var u := float(k) / CRUISE_SAMPLES
		var a := from.lerp(bend, u) if curved else from
		var b := bend.lerp(goal, u) if curved else goal
		path.append(a.lerp(b, u))
	var lengths := PackedFloat32Array([0.0])
	for k in range(1, path.size()):
		lengths.append(lengths[k - 1] + Vector2(path[k].x - path[k - 1].x, path[k].z - path[k - 1].z).length())
	var travel := lengths[lengths.size() - 1]
	# Altitude de croisière : au-dessus du plus haut point du trajet.
	var cruise_y := maxf(maxf(from.y, goal.y) + CRUISE_RISE, _highest_along(path) + CRUISE_CLEARANCE)
	is_moving = true
	is_airborne = false
	if _rope:
		_rope.queue_free()
		_rope = null
	_carry(passengers())
	_noise_left = 0.0
	_flight = create_tween()
	if not curved and absf(turn) > 0.01:
		_flight.tween_property(self, "global_rotation:y", global_rotation.y + turn, absf(turn) * TURN_TIME).set_trans(Tween.TRANS_SINE)
	# Profil trapézoïdal : accélération, croisière, freinage (même taux).
	var speed := minf(model.cruise_speed, sqrt(travel * CRUISE_ACCEL))
	var ramp := speed / CRUISE_ACCEL
	var cruise := (travel - speed * ramp) / speed
	var total := 2.0 * ramp + cruise
	_flight.tween_callback(func() -> void:
		is_cruising = true
		model.cruising = true)
	_flight.tween_method(func(t: float) -> void:
		var done: float
		if t < ramp:
			done = 0.5 * CRUISE_ACCEL * t * t
		elif t < ramp + cruise:
			done = 0.5 * speed * ramp + speed * (t - ramp)
		else:
			var left := total - t
			done = travel - 0.5 * CRUISE_ACCEL * left * left
		var here := _along(path, lengths, done)
		var u := done / travel
		var base := lerpf(from.y, goal.y, u)
		here.y = base + (cruise_y - base) * smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.7, 1.0, u))
		global_position = here
		# Cap le long de la courbe : vers un point un peu plus loin (il
		# tourne sans à-coups d'un segment à l'autre).
		if curved and done < travel - 1.0:
			var tangent := _along(path, lengths, done + CRUISE_LOOK) - here
			if Vector2(tangent.x, tangent.z).length() > 0.01:
				global_rotation.y = atan2(-tangent.x, -tangent.z), 0.0, total, total)
	_flight.tween_callback(func() -> void:
		is_cruising = false
		model.cruising = false
		ground_y = goal.y - height
		_arrived(true))
	return true


## Point à la distance `done` (m, à plat) le long de la ligne `path`
## (`lengths` : distances cumulées de ses sommets).
static func _along(path: PackedVector3Array, lengths: PackedFloat32Array, done: float) -> Vector3:
	var travel := lengths[lengths.size() - 1]
	var k := clampi(lengths.bsearch(clampf(done, 0.0, travel)), 1, path.size() - 1)
	var span := maxf(lengths[k] - lengths[k - 1], 0.001)
	return path[k - 1].lerp(path[k], clampf((done - lengths[k - 1]) / span, 0.0, 1.0))


## Plus haut point du sol, des toits et du relief sous `points` (monde).
func _highest_along(points: PackedVector3Array) -> float:
	var top := -INF
	for point in points:
		var hit := _surface_below(Vector3(point.x, global_position.y + 200.0, point.z), Vector3(point.x, ground_y, point.z))
		top = maxf(top, hit.y)
	return top


## Stationnaire d'arrivée au-dessus de `point`, cap `yaw` : bout de la
## rampe au-dessus du point, à `height` au-dessus du sol (ou du toit).
func _hover_goal(point: Vector3, yaw: float, height: float) -> Vector3:
	var tip := model.hover_reference() * frame_scale
	# Hélipont d'un aéroglisseur : l'appareil se centre dessus pour apponter.
	var pad := Hovercraft.with_pad_under(get_tree(), point)
	if pad:
		point = pad.pad_spot()
		tip = Vector3.ZERO
	var goal := point - Basis(Vector3.UP, yaw) * Vector3(tip.x, 0.0, tip.z)
	var below := _surface_below(Vector3(goal.x, global_position.y, goal.z), Vector3(goal.x, ground_y, goal.z))
	goal.y = maxf(point.y, below.y) + height
	return goal


## Vole en vol stationnaire jusqu'au-dessus de `point` : pivote vers lui,
## avance, et s'arrête le bout de la rampe au-dessus du point (pour y
## descendre en rappel). Renvoie faux si c'est impossible.
func fly_to(point: Vector3) -> bool:
	if fly_problem() != "":
		return false
	var flat := point - global_position
	flat.y = 0.0
	if flat.length() < 1.0:
		return false
	var yaw := atan2(-flat.x, -flat.z)
	var turn := wrapf(yaw - global_rotation.y, -PI, PI)
	var height := hover_height
	var goal := _hover_goal(point, yaw, height)
	is_moving = true
	is_airborne = false
	if _rope:
		_rope.queue_free()
		_rope = null
	_carry(passengers())
	_noise_left = 0.0
	_flight = create_tween()
	if absf(turn) > 0.01:
		_flight.tween_property(self, "global_rotation:y", global_rotation.y + turn, absf(turn) * TURN_TIME).set_trans(Tween.TRANS_SINE)
	var travel := Vector2(goal.x - global_position.x, goal.z - global_position.z).length()
	_flight.tween_property(self, "global_position", goal, maxf(travel / FLY_SPEED, 1.5)).set_trans(Tween.TRANS_SINE)
	_flight.tween_callback(func() -> void:
		ground_y = goal.y - height
		_arrived(true))
	return true


## Raison pour laquelle `unit` ne peut pas descendre en rappel (vide :
## c'est possible).
func rappel_problem(unit: Commando) -> String:
	if not is_airborne or is_moving:
		return "au sol"
	if is_ramp_closed:
		return "ouvrir la porte d'abord"
	if unit == null or unit.airborne_in != self:
		return "pas à bord"
	return ""


## `unit` rejoint le bout de la rampe et descend le long de la corde
## jusqu'au sol, physique suspendue.
func rappel(unit: Commando) -> bool:
	if rappel_problem(unit) != "":
		return false
	var tip := ramp_tip()
	var foot := rope_foot()
	_show_rope(tip, foot)
	unit.stop()
	unit.airborne_in = null
	unit.process_mode = Node.PROCESS_MODE_DISABLED
	_rappelling += 1
	if unit.posture != SoldierModel.Posture.STANDING:
		unit.toggle_posture(SoldierModel.Posture.STANDING)
	var start := unit.global_position
	var out := _rope_out()
	# Sous la corde : les mains au point d'attache, puis glissade jusqu'au sol.
	var hang := tip + out * SoldierModel.ROPE_GAP + Vector3.DOWN * SoldierModel.ROPE_HAND_HEIGHT
	var landing := foot + out * SoldierModel.ROPE_GAP
	var descent := create_tween()
	descent.tween_property(unit, "global_position", tip + Vector3.UP * 0.1, clampf(start.distance_to(tip) / 3.5, 0.4, 2.0))
	descent.tween_callback(func() -> void: _grab_rope(unit, SoldierModel.RopeMove.FAST_ROPE, out))
	descent.tween_property(unit, "global_position", hang, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	descent.tween_property(unit, "global_position", landing, maxf(hang.y - landing.y, 0.1) / RAPPEL_SPEED).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	descent.tween_callback(func() -> void:
		_rappelling -= 1
		_grab_rope(unit, SoldierModel.RopeMove.NONE, out)
		unit.process_mode = Node.PROCESS_MODE_INHERIT
		unit.velocity = Vector3.ZERO
		if rappel_objective != &"":
			EventBus.objective_completed.emit(rappel_objective))
	return true


# --- Hélitreuillage -------------------------------------------------------------

## Raison pour laquelle on ne peut pas treuiller (vide : c'est possible).
func winch_problem() -> String:
	if is_disabled:
		return "appareil endommagé"
	if not is_airborne or is_moving:
		return "pas en vol stationnaire"
	if is_ramp_closed:
		return "porte fermée"
	if _seat_of.size() + _winching >= capacity():
		return "plus de place à bord"
	return ""


## Envoie `unit` (au sol) au pied de la corde pour y être treuillé. Renvoie
## faux si c'est impossible.
func request_winch(unit: Commando, run: bool) -> bool:
	if winch_problem() != "" or unit == null or unit.is_dead or unit.airborne_in or unit.riding:
		return false
	var foot := rope_foot()
	_show_rope(ramp_tip(), foot)
	_rope_is_cable = true
	_winch_requests[unit] = true
	var map := get_world_3d().navigation_map
	unit.move_to(NavigationServer3D.map_get_closest_point(map, foot), run)
	return true


## Accroche les opérateurs arrivés au pied de la corde, et les VIP qui s'y
## tiennent.
func _update_winch() -> void:
	if not _rope or winch_problem() != "":
		_winch_requests.clear()
		return
	var foot := rope_foot()
	for unit: Commando in _winch_requests.keys():
		if not is_instance_valid(unit) or unit.is_dead or unit.airborne_in:
			_winch_requests.erase(unit)
			continue
		if _at_rope_foot(unit, foot):
			_winch_requests.erase(unit)
			_hoist(unit)
		elif not unit.is_walking() and unit._agent.target_position.distance_to(foot) > 2.0:
			# Un autre ordre l'emmène ailleurs.
			_winch_requests.erase(unit)
	for node in get_tree().get_nodes_in_group(&"vips"):
		var vip := node as Vip
		if vip and not vip.is_dead and not vip.is_evacuated and vip.process_mode != Node.PROCESS_MODE_DISABLED and _at_rope_foot(vip, foot):
			_hoist(vip)


func _at_rope_foot(unit: Node3D, foot: Vector3) -> bool:
	var flat := Vector2(unit.global_position.x - foot.x, unit.global_position.z - foot.z).length()
	return flat <= WINCH_REACH and absf(unit.global_position.y - foot.y) <= WINCH_HEIGHT


## Treuille `unit` le long de la corde jusqu'au bout de la rampe, puis dans
## la soute, physique suspendue.
func _hoist(unit: CharacterBody3D) -> void:
	if unit is Commando:
		(unit as Commando).stop()
	unit.process_mode = Node.PROCESS_MODE_DISABLED
	unit.velocity = Vector3.ZERO
	_winching += 1
	var tip := ramp_tip()
	var foot := rope_foot()
	var index := seat_for(unit)
	var seat := seat_point(index) if index >= 0 else cabin_point(passengers().size() + _winching)
	Sfx.play_at(&"clink", foot + Vector3.UP, -4.0)
	var out := _rope_out()
	# Opérateur ou VIP grimpe main après main, accroché au câble et aidé par le
	# treuil ; puis hissé sur la rampe.
	_grab_rope(unit, SoldierModel.RopeMove.CLIMB, out)
	_hoisted.append(unit)
	var hooked := Vector3(foot.x, unit.global_position.y, foot.z) + out * SoldierModel.ROPE_GAP
	var top := tip + out * SoldierModel.ROPE_GAP + Vector3.DOWN * (SoldierModel.ROPE_HAND_HEIGHT - 0.1)
	var lift := create_tween()
	lift.tween_property(unit, "global_position", hooked, 0.3)
	lift.tween_property(unit, "global_position", top, maxf(top.y - hooked.y, 0.5) / CLIMB_SPEED)
	lift.tween_callback(func() -> void:
		_hoisted.erase(unit)
		_grab_rope(unit, SoldierModel.RopeMove.NONE, out))
	lift.tween_property(unit, "global_position", tip + Vector3.UP * 0.05, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	lift.tween_property(unit, "global_position", seat, clampf(tip.distance_to(seat) / 3.0, 0.4, 2.5))
	lift.tween_callback(func() -> void:
		_winching -= 1
		unit.process_mode = Node.PROCESS_MODE_INHERIT
		unit.velocity = Vector3.ZERO
		if unit is Commando and is_airborne:
			(unit as Commando).airborne_in = self)


## Direction horizontale du bout de la rampe vu du centre de l'appareil :
## l'unité sur la corde se tient de ce côté, face à l'appareil.
func _rope_out() -> Vector3:
	var out := ramp_tip() - global_position
	out.y = 0.0
	return out.normalized() if out.length() > 0.1 else global_basis.z


## Met `unit` (opérateur ou VIP) dans la pose de la corde `move` (ou l'en
## sort avec `NONE`), face à la corde. Son traitement est suspendu pendant
## le trajet : son modèle continue de s'animer (sauf en pause).
func _grab_rope(unit: Node3D, move: SoldierModel.RopeMove, out: Vector3) -> void:
	if not is_instance_valid(unit):
		return
	var model := unit.get(&"_model") as SoldierModel
	if move != SoldierModel.RopeMove.NONE:
		unit.global_rotation.y = atan2(out.x, out.z)
	if model == null:
		return
	model.rope_move = move
	model.process_mode = Node.PROCESS_MODE_PAUSABLE if move != SoldierModel.RopeMove.NONE else Node.PROCESS_MODE_INHERIT


## Corde de rappel, du bout de la rampe au sol.
func _show_rope(tip: Vector3, foot: Vector3) -> void:
	if _rope:
		return
	_rope = MeshInstance3D.new()
	_rope.name = "Rope"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.025
	cylinder.bottom_radius = 0.025
	cylinder.height = tip.y - foot.y
	cylinder.radial_segments = 6
	_rope.mesh = cylinder
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.55, 0.5, 0.38)
	material.roughness = 0.9
	_rope.material_override = material
	add_child(_rope)
	_rope.global_position = (tip + foot) * 0.5
	_rope_top_y = tip.y
	_rope_ground_y = foot.y
	_rope_is_cable = false
	_rope_hook = _make_hook()
	_rope.add_child(_rope_hook)
	_rope_hook.position.y = -cylinder.height * 0.5
	_rope_hook.visible = false


## Crochet du câble : lest cylindrique et anneau d'acier.
func _make_hook() -> Node3D:
	var hook := Node3D.new()
	hook.name = "Hook"
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.18, 0.19, 0.2)
	steel.metallic = 0.8
	steel.roughness = 0.35
	var weight := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.045
	cylinder.bottom_radius = 0.055
	cylinder.height = 0.14
	cylinder.radial_segments = 10
	weight.mesh = cylinder
	weight.material_override = steel
	weight.position.y = 0.07
	hook.add_child(weight)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.035
	torus.outer_radius = 0.06
	torus.rings = 12
	torus.ring_segments = 6
	ring.mesh = torus
	ring.material_override = steel
	ring.rotation.x = PI * 0.5
	ring.position.y = -0.05
	hook.add_child(ring)
	return hook


## Treuil : le câble s'arrête au crochet de l'unité accrochée la plus basse
## (à sa ceinture) ; personne au câble, il redescend au sol. Le crochet ne
## se montre que sur un câble de treuil (pas sur une corde de rappel).
func _update_rope(delta: float) -> void:
	var lowest := INF
	for unit in _hoisted:
		if is_instance_valid(unit):
			lowest = minf(lowest, unit.global_position.y + HOOK_HEIGHT)
	var mesh := _rope.mesh as CylinderMesh
	var bottom := _rope_top_y - mesh.height
	if lowest < INF:
		bottom = clampf(lowest, _rope_ground_y, _rope_top_y - 0.05)
	else:
		bottom = move_toward(bottom, _rope_ground_y, CABLE_DROP_SPEED * delta)
	var length := maxf(_rope_top_y - bottom, 0.05)
	if not is_equal_approx(length, mesh.height):
		mesh.height = length
		_rope.global_position.y = _rope_top_y - length * 0.5
		_rope_hook.position.y = -length * 0.5
	_rope_hook.visible = _rope_is_cable or lowest < INF


## Les passagers suivent l'appareil (leur physique est suspendue) ; en vol,
## la coque redevient opaque.
func _lift_passengers() -> void:
	model.set_cutaway(false)
	for unit: Node3D in _passengers:
		if is_instance_valid(unit) and unit is CharacterBody3D:
			unit.process_mode = Node.PROCESS_MODE_DISABLED


func _flown_away() -> void:
	if objective_id != &"":
		EventBus.objective_completed.emit(objective_id)
	if ends_mission:
		var verdict := "RÉUSSITE — appareil volé"
		if extraction:
			verdict = "RÉUSSITE — équipe extraite"
		elif wait_for_vips:
			verdict = "RÉUSSITE — otage ramené"
		EventBus.mission_ended.emit(true, verdict)


## VIP vivants, pas encore évacués, dans la soute.
func vips_aboard() -> Array[Vip]:
	var aboard: Array[Vip] = []
	for node in get_tree().get_nodes_in_group(&"vips"):
		var vip := node as Vip
		if vip and not vip.is_dead and not vip.is_evacuated and cabin_contains(vip.global_position + Vector3.UP * 0.3):
			aboard.append(vip)
	return aboard


# --- Canon latéral ------------------------------------------------------------

## Affût servi par `unit`, ou -1.
func gun_of(unit: Commando) -> int:
	return gunners.find(unit) if unit != null else -1


## Raison pour laquelle `unit` ne peut pas servir l'affût `index` (vide :
## c'est possible).
func gun_problem(unit: Commando, index: int = 0) -> String:
	if is_destroyed:
		return "appareil détruit"
	if is_flying:
		return "en partance"
	if index < 0 or index >= _guns.size():
		return "pas d'arme"
	if unit == null or unit.is_dead or not _is_aboard(unit):
		return "pas à bord"
	var other := gunners[index]
	if other and other != unit and _gunner_ok(index):
		return "%s le sert déjà" % other.display_name
	return ""


## `unit` prend l'affût `index` (-1 : le premier libre) : il gagne son poste
## et tire seul sur les ennemis en vue. Il lâche celui qu'il servait.
func man_gun(unit: Commando, index: int = -1) -> bool:
	if index < 0:
		for k in _guns.size():
			if gun_problem(unit, k) == "":
				index = k
				break
	if index < 0 or gun_problem(unit, index) != "":
		return false
	leave_gun(unit)
	gunners[index] = unit
	_guns[index].reset()
	free_seat(unit)
	unit.stop()
	_to_station(unit, index)
	unit.flash_message("%s : feu à volonté" % model.gun_mounts[index]["name"])
	return true


## `unit` lâche son affût ; sans `unit`, tous les servants lâchent le leur.
func leave_gun(unit: Commando = null) -> void:
	for index in gunners.size():
		if unit == null or gunners[index] == unit:
			gunners[index] = null
			_guns[index].reset()


## Poste du servant de l'affût `index` (monde) et son orientation.
func gun_station(index: int) -> Transform3D:
	var station: Transform3D = model.gun_mounts[index]["station"]
	return Transform3D(global_basis * station.basis, to_global(model.attitude() * (station.origin * frame_scale)))


## Mène `unit` à son poste : il y est posé s'il est à bord (la soute est
## trop encombrée de passagers pour s'y faufiler) ou tout près, sinon il s'y
## rend à pied (`_settle_passengers` le pose à l'arrivée).
func _to_station(unit: Commando, index: int) -> void:
	var station := gun_station(index)
	var flat := Vector2(station.origin.x - unit.global_position.x, station.origin.z - unit.global_position.z).length()
	if cabin_contains(unit.global_position + Vector3.UP * 0.3):
		flat = minf(flat, SEAT_SNAP)
	if flat > SEAT_SNAP:
		unit.move_to(station.origin, false)
	elif flat > 0.02:
		unit.global_position = station.origin
		unit.velocity = Vector3.ZERO
		unit.global_rotation = Vector3(0.0, station.basis.get_euler().y, 0.0)
	# Debout à son arme, sauf dans une soute basse (DAP : à genoux).
	if flat <= SEAT_SNAP and not model.crouch_aboard and unit.posture != SoldierModel.Posture.STANDING:
		_crouched.erase(unit)
		unit.toggle_posture(SoldierModel.Posture.STANDING)


func _is_aboard(unit: Commando) -> bool:
	return unit.airborne_in == self or cabin_contains(unit.global_position + Vector3.UP * 0.3)


func _gunner_ok(index: int) -> bool:
	var unit := gunners[index]
	return is_instance_valid(unit) and not unit.is_dead and _is_aboard(unit)


## Bouche de l'affût `index` (monde).
func gun_muzzle(index: int = 0) -> Vector3:
	return _guns[index].muzzle()


## Vrai si `point` est dans le champ de l'affût `index`, à portée : de son
## côté (`side`), vers l'avant ou le travers pour un canon de flanc, dans un
## cône vers l'arrière pour le canon de rampe (rampe abaissée).
func gun_covers(point: Vector3, index: int = 0) -> bool:
	var mount := model.gun_mounts[index]
	var pivot := (mount["pivot"] as Node3D).global_position
	if pivot.distance_to(point) > GUN_RANGE:
		return false
	if mount["ramp"] and is_ramp_closed:
		return false
	var local := (global_basis.inverse() * (point - pivot)).normalized()
	var side: Vector3 = mount["side"]
	if absf(side.x) > 0.5:
		return local.x * side.x > 0.2 and local.z < 0.35
	return local.dot(side) > 0.3


## Stroboscope infrarouge : éclairs réguliers, vol de nuit, appareil visible,
## pas détruit, et seulement à travers les jumelles de vision nocturne.
func _update_strobe(delta: float) -> void:
	var lit := blacked_out and visible and not is_destroyed and NightVision.viewing
	if lit:
		_strobe_time = fmod(_strobe_time + delta, STROBE_PERIOD)
	model.ir_strobe.visible = lit and _strobe_time < STROBE_FLASH


func _update_gun(delta: float) -> void:
	var live := not is_destroyed and not is_flying and not is_away and not is_inbound
	for index in _guns.size():
		if gunners[index] and not _gunner_ok(index):
			gunners[index] = null
			_guns[index].reset()
		_guns[index].update(delta, gunners[index] != null and live)


# --- Riposte ------------------------------------------------------------------

## Vrai si l'appareil est en l'air, à portée des tirs ennemis (approche,
## montée, vol stationnaire, descente ; pas en partance).
func is_in_air() -> bool:
	return not is_destroyed and not is_flying and not is_away and (is_inbound or is_moving or is_airborne)


## Distance à laquelle un tireur ennemi voit l'appareil, au plus `reach` :
## courte tous feux éteints, sauf juste après une rafale du canon.
func sight_range(reach: float) -> float:
	if blacked_out and _revealed_left <= 0.0:
		return minf(reach, BLACKOUT_SIGHT)
	return reach


## Point visé par les tireurs (monde).
func aim_point() -> Vector3:
	return to_global(model.aim_point * frame_scale)


## Vrai si un tireur en `eye` voit l'appareil à moins de `reach` (la coque
## est le premier obstacle sur la ligne).
func exposed_to(eye: Vector3, reach: float) -> bool:
	var target := aim_point()
	if eye.distance_to(target) > sight_range(reach):
		return false
	var query := PhysicsRayQueryParameters3D.create(eye, target, LAYER_OCCLUDERS)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit["collider"] == self or hit["collider"] == floor_body


## Une balle tirée de `from` frappe l'appareil en `at` : étincelles, structure
## entamée ; à zéro, il est abattu.
func take_hit(damage: float, at: Vector3, from: Vector3) -> void:
	if not is_in_air() or is_disabled:
		return
	ShotImpact.spark(get_parent() as Node3D, at, from)
	Sfx.play_at(&"ricochet", at, -4.0)
	structure = maxf(structure - damage * BULLET_SHARE, 0.0)
	_show_damage()
	if structure <= 0.0:
		_shot_down()
		return
	_hit_crew(at, from)


## Chaleur d'une torchère (`OilRig`) : la structure fond en vol.
func take_heat(damage: float) -> void:
	if not is_in_air() or is_disabled:
		return
	if not _heat_warned:
		_heat_warned = true
		EventBus.radio_message.emit("Pilote : « Trop près de la torchère, ça chauffe ! »")
	structure = maxf(structure - damage, 0.0)
	_show_damage()
	if structure <= 0.0:
		_shot_down()


## Une roquette explose contre la coque (`Rocket`) : lourds dégâts.
func take_rocket(at: Vector3) -> void:
	if not is_in_air() or is_disabled:
		return
	structure = maxf(structure - ROCKET_DAMAGE, 0.0)
	_show_damage()
	if structure <= 0.0:
		_shot_down()


## Fumée sous la moitié de la structure, jauge dès la première balle.
func _show_damage() -> void:
	if structure < STRUCTURE and _gauge == null:
		_gauge = Label3D.new()
		_gauge.name = "Structure"
		_gauge.fixed_size = true
		_gauge.font_size = 26
		_gauge.outline_size = 8
		_gauge.pixel_size = 0.0012
		_gauge.outline_modulate = Color(0.0, 0.0, 0.0, 0.8)
		_gauge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_gauge.no_depth_test = true
		_gauge.shaded = false
		_gauge.position = Vector3(0.0, 5.5, 0.0)
		add_child(_gauge)
	if _gauge:
		var share := structure / STRUCTURE
		_gauge.text = "Abattu" if is_disabled else "Structure %d %%" % ceili(share * 100.0)
		_gauge.modulate = Color(1.0, 0.35, 0.25) if share <= SMOKE_SHARE else Color(1.0, 0.85, 0.4)
	if structure <= STRUCTURE * SMOKE_SHARE and _smoke == null:
		_smoke = _make_fire()
		_smoke.name = "Smoke"
		# Fumée seule : ni flammes, ni lueur.
		for child in _smoke.get_children():
			if child.name != "Smoke":
				child.queue_free()
		add_child(_smoke)


## Abattu : descente d'urgence à la verticale avec ceux à bord (ou, en
## approche, droit sur la zone de pose), rotors au ralenti ; hors d'usage.
func _shot_down() -> void:
	is_disabled = true
	if tour != Tour.NONE:
		_end_tour()
	if docking:
		docked_in = null
		ground_y = _surface_below(global_position, Vector3(global_position.x, ground_y, global_position.z)).y
		_end_docking()
	_drop_load_now()
	if pickup_left > 0.0:
		pickup_left = 0.0
		_fail_extraction()
	_show_damage()
	if _flight:
		_flight.kill()
	if _rope:
		_rope.queue_free()
		_rope = null
	for unit in passengers():
		unit.flash_message("Appareil touché : atterrissage d'urgence")
	_flight = create_tween()
	if model.realistic_flight:
		_crash_descent()
		return
	if is_inbound:
		_flight.tween_property(self, "global_position", _landing, EMERGENCY_TIME * 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_flight.parallel().tween_property(model, "rotor_speed", 0.6, EMERGENCY_TIME * 1.6)
		_flight.tween_callback(_touched_down)
		return
	if is_diverting:
		# Abattu pendant une diversion : il tombe là où il est.
		is_diverting = false
		ground_y = _surface_below(global_position, Vector3(global_position.x, ground_y, global_position.z)).y
	is_moving = true
	is_airborne = false
	_carry(passengers())
	_flight.tween_property(self, "global_position:y", ground_y, EMERGENCY_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_flight.parallel().tween_property(model, "rotor_speed", 0.6, EMERGENCY_TIME)
	_flight.tween_callback(_crash_landed)


## Posé en urgence : les passagers reprennent pied, rotors arrêtés.
func _crash_landed() -> void:
	Sfx.play_at(&"fall", global_position + Vector3.UP, 0.0)
	EventBus.noise_emitted.emit(global_position, FUEL_NOISE, &"gunshot")
	# Choc : les passagers sont blessés ; l'épave se couche sur le flanc.
	for unit in passengers():
		if unit.health:
			unit.health.take_damage(randf_range(CRASH_INJURY.x, CRASH_INJURY.y))
	if model.realistic_flight:
		var lean := Vector2(deg_to_rad(randf_range(-3.0, 5.0)), deg_to_rad(model.crash_rest_roll) * _crash_side)
		create_tween().tween_property(model, "wreck_tilt", lean, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_arrived(false)
	model.rotor_speed = 0.0
	_evacuate_crew()
	_fail_extraction()


## Appareil d'extraction hors d'usage : plus moyen de repartir.
func _fail_extraction() -> void:
	if extraction:
		get_tree().create_timer(END_DELAY, false).timeout.connect(func() -> void:
			EventBus.mission_ended.emit(false, "ÉCHEC — appareil d'extraction abattu"))


# --- Extraction ---------------------------------------------------------------

## Pas encore appelé : caché, sans collision (la navigation passe sur son
## point de pose).
func _go_away() -> void:
	is_away = true
	visible = false
	_set_solid(false)


func _set_solid(solid: bool) -> void:
	collision_layer = LAYER_OCCLUDERS if solid else 0
	floor_body.collision_layer = LAYER_OCCLUDERS if solid else 0
	EventBus.navigation_obstacle_moved.emit()
	EventBus.sight_blockers_changed.emit()


# --- Insertion -------------------------------------------------------------------

## Début de mission : en vol stationnaire au plus haut palier, porte ouverte,
## toute l'équipe en soute.
func _start_insertion() -> void:
	ground_y = global_position.y
	hover_height = HOVER_LEVELS[HOVER_LEVELS.size() - 1]
	global_position.y = ground_y + hover_height
	model.rotor_speed = FLIGHT_ROTOR_SPEED
	model.set_cutaway(true)
	is_airborne = true
	var index := 0
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead:
			var seat := seat_for(unit)
			unit.global_position = seat_point(seat) if seat >= 0 else cabin_point(index)
			if seat >= 0:
				unit.global_rotation = Vector3(0.0, seat_yaw(seat), 0.0)
			unit.velocity = Vector3.ZERO
			unit.airborne_in = self
			index += 1
	_noise_left = HOVER_NOISE_INTERVAL
	EventBus.navigation_obstacle_moved.emit()
	EventBus.sight_blockers_changed.emit()


## Raison pour laquelle on ne peut pas renvoyer l'appareil (vide : c'est
## possible).
func dismiss_problem() -> String:
	if is_destroyed or is_away or is_inbound or is_flying:
		return "pas disponible"
	if is_disabled:
		return "appareil endommagé"
	if not is_airborne or is_moving:
		return "pas en vol stationnaire"
	if _rappelling > 0 or _winching > 0:
		return "corde occupée"
	if slung_load:
		return "charge élinguée"
	if not passengers().is_empty() or not vips_aboard().is_empty():
		return "encore du monde à bord"
	return ""


## Appareil d'insertion qu'on peut renvoyer, ou null.
static func dismissable(tree: SceneTree) -> Tiltrotor:
	for node in tree.get_nodes_in_group(GROUP):
		var aircraft := node as Tiltrotor
		if aircraft and aircraft.insertion and not aircraft.is_away and not aircraft.is_inbound and not aircraft.is_destroyed:
			return aircraft
	return null


## Renvoie l'appareil, soute vide : il prend de la hauteur et s'éloigne. S'il
## est aussi l'appareil d'extraction, on peut le rappeler ensuite.
func dismiss() -> bool:
	if dismiss_problem() != "":
		return false
	is_moving = true
	is_airborne = false
	if _rope:
		_rope.queue_free()
		_rope = null
	_apply_ramp(true, true)
	leave_gun()
	_flight = create_tween()
	if model.realistic_flight:
		_scripted_departure(_flight, false)
	else:
		var goal := global_position + Vector3.UP * CLIMB_HEIGHT - global_basis.z * CLIMB_DISTANCE
		_flight.tween_property(self, "global_position", goal, CLIMB_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_flight.tween_callback(func() -> void:
		is_moving = false
		insertion = false
		model.rotor_speed = 0.0
		global_position = _landing
		global_rotation.y = _landing_yaw
		_go_away())
	return true


# --- Ravitaillement ---------------------------------------------------------------

## Raison pour laquelle `unit` ne peut pas se ravitailler (vide : c'est
## possible).
func resupply_problem(unit: Commando) -> String:
	if unit == null or not _is_aboard(unit):
		return "pas à bord"
	if supplies <= 0:
		return "soute vide"
	if unit.missing_supplies().is_empty():
		return "rien ne manque"
	return ""


## `unit`, à bord, reprend sa dotation de départ dans un lot de la soute.
func resupply(unit: Commando) -> bool:
	if resupply_problem(unit) != "":
		return false
	var taken := unit.resupply()
	supplies -= 1
	var parts: Array[String] = []
	for key: String in taken:
		parts.append("%s +%d" % [key, taken[key]])
	unit.flash_message("Ravitaillé : " + ", ".join(parts))
	return true


# --- Course contre la montre -----------------------------------------------------

## Au-dessus du point de pose : vol stationnaire, porte ouverte, décompte.
func _start_pickup() -> void:
	is_inbound = false
	ground_y = _landing.y
	hover_height = HOVER_HEIGHT
	is_airborne = true
	_settle_left = SETTLE_TIME
	_set_solid(true)
	_apply_ramp(false, true)
	pickup_left = pickup_window
	_pickup_told = -1


## Décompte : annonce toutes les 10 s, puis chaque seconde à la fin ; départ
## dès que toute l'équipe est à bord, ou à la fin du temps.
func _update_pickup(delta: float) -> void:
	if is_disabled:
		return
	pickup_left = maxf(pickup_left - delta, 0.0)
	var seconds := ceili(pickup_left)
	if seconds != _pickup_told and (seconds % 10 == 0 or seconds <= 5) and seconds > 0:
		_pickup_told = seconds
		for node in get_tree().get_nodes_in_group(&"commandos"):
			(node as Commando).flash_message("Extraction : départ dans %d s" % seconds)
	var everyone := _team_aboard()
	if (everyone and _winching == 0 and _ready_objectives()) or pickup_left <= 0.0:
		_leave_pickup(everyone and _winching == 0)


## Tous les opérateurs vivants (et les VIP) à bord.
func _team_aboard() -> bool:
	var aboard := passengers()
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and not aboard.has(unit):
			return false
	for node in get_tree().get_nodes_in_group(&"vips"):
		var vip := node as Vip
		if vip and not vip.is_dead and not vip.is_evacuated and not vips_aboard().has(vip):
			return false
	return not aboard.is_empty()


func _ready_objectives() -> bool:
	var objectives := get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	return objectives == null or objectives.done_except(String(objective_id))


## Fin de l'attente : l'appareil repart avec ceux qui sont à bord. Réussite
## si toute l'équipe y est et les objectifs remplis, sinon échec.
func _leave_pickup(everyone: bool) -> void:
	pickup_left = 0.0
	_winch_requests.clear()
	if _rope:
		_rope.queue_free()
		_rope = null
	var success := everyone and _ready_objectives()
	is_airborne = false
	is_flying = true
	for unit in passengers():
		unit.stop()
		unit.airborne_in = null
		_passengers[unit] = _local_transform(unit)
		unit.process_mode = Node.PROCESS_MODE_DISABLED
	for vip in vips_aboard():
		_passengers[vip] = _local_transform(vip)
		vip.process_mode = Node.PROCESS_MODE_DISABLED
	_apply_ramp(true, true)
	model.set_cutaway(false)
	var flight := create_tween()
	if model.realistic_flight:
		_scripted_departure(flight, false)
	else:
		var goal := global_position + Vector3.UP * CLIMB_HEIGHT - global_basis.z * CLIMB_DISTANCE
		flight.tween_property(self, "global_position", goal, CLIMB_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if success:
		flight.tween_callback(_flown_away)
	else:
		var message := "ÉCHEC — l'appareil est reparti sans toute l'équipe" if not everyone else "ÉCHEC — appareil reparti, objectifs inachevés"
		flight.tween_callback(func() -> void: EventBus.mission_ended.emit(false, message))


# --- Élingage --------------------------------------------------------------------

## Charge qu'on peut élinguer sous l'appareil (caisse déplaçable libre,
## Sabre vide), la plus proche des crochets ou du pied de la corde, ou null.
func sling_candidate() -> Node3D:
	var hooks := to_global((model.sling_hooks[0] + model.sling_hooks[1]) * 0.5)
	var spots: Array[Vector3] = [hooks, rope_foot()]
	var best: Node3D
	var best_distance := SLING_REACH
	var candidates: Array[Node] = get_tree().get_nodes_in_group(Sabre.GROUP)
	for node in get_tree().get_nodes_in_group(QuickSave.GROUP):
		if node is Climbable:
			candidates.append(node)
	for node in candidates:
		var load := node as Node3D
		if not _can_sling(load):
			continue
		for spot in spots:
			var flat := Vector2(load.global_position.x - spot.x, load.global_position.z - spot.z).length()
			if flat < best_distance:
				best_distance = flat
				best = load
	return best


func _can_sling(load: Node3D) -> bool:
	var crate := load as Climbable
	if crate:
		return crate.movable and not crate.is_broken and crate.occupant == null and crate.handler == null and crate.visible
	var sabre := load as Sabre
	if sabre:
		return sabre.stowed_in == null and sabre.slung_by == null and not sabre.is_driving \
			and not sabre.is_maneuvering() and sabre.seats.count(null) == sabre.seats.size()
	return false


## Raison pour laquelle on ne peut pas élinguer (vide : c'est possible).
func sling_problem() -> String:
	if is_disabled:
		return "appareil endommagé"
	if not is_airborne or is_moving:
		return "pas en vol stationnaire"
	if slung_load:
		return "déjà une charge"
	if sling_candidate() == null:
		return "rien à élinguer sous l'appareil"
	return ""


## Accroche la charge la plus proche et la hisse sous les crochets.
func sling() -> bool:
	if sling_problem() != "":
		return false
	var load := sling_candidate()
	slung_load = load
	_sling_ground = load.global_transform
	var height := SLING_SABRE_HEIGHT if load is Sabre else (load as Climbable).top_height
	var hang := Vector3((model.sling_hooks[0].x + model.sling_hooks[1].x) * 0.5, model.sling_hooks[0].y - SLING_LENGTH - height,
		(model.sling_hooks[0].z + model.sling_hooks[1].z) * 0.5)
	var yaw := load.global_rotation.y - global_rotation.y
	_sling_hang = Transform3D(Basis(Vector3.UP, yaw), hang)
	_attach_load(load)
	_sling_progress = 0.0
	_sling_dir = 1
	Sfx.play_at(&"clink", load.global_position + Vector3.UP, 0.0)
	return true


## Charge hors du monde physique pendant le transport : sans collision, ni
## poussée, ni montée dessus.
func _attach_load(load: Node3D) -> void:
	var body := load as CollisionObject3D
	_sling_saved = {"layer": body.collision_layer}
	var crate := load as Climbable
	if crate:
		_sling_saved["movable"] = crate.movable
		_sling_saved["stand"] = crate.can_stand_on
		crate.movable = false
		crate.can_stand_on = false
	var sabre := load as Sabre
	if sabre:
		sabre.slung_by = self
	body.collision_layer = 0
	EventBus.navigation_obstacle_moved.emit()
	EventBus.sight_blockers_changed.emit()
	for hook in model.sling_hooks:
		var cable := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = 0.035
		tube.bottom_radius = 0.035
		tube.height = 1.0
		tube.radial_segments = 6
		cable.mesh = tube
		var dark := StandardMaterial3D.new()
		dark.albedo_color = Color(0.12, 0.12, 0.1)
		cable.material_override = dark
		add_child(cable)
		_sling_cables.append(cable)


## Raison pour laquelle on ne peut pas larguer (vide : c'est possible).
func drop_problem() -> String:
	if slung_load == null:
		return "pas de charge"
	if _sling_dir != 0:
		return "élingage en cours"
	if not is_airborne or is_moving:
		return "pas en vol stationnaire"
	return ""


## Dépose la charge au sol (ou sur un toit) sous l'appareil.
func drop_load() -> bool:
	if drop_problem() != "":
		return false
	var at := slung_load.global_position
	var ground := _surface_below(at, Vector3(at.x, ground_y, at.z))
	_sling_ground = Transform3D(slung_load.global_basis, ground)
	_sling_dir = -1
	return true


## Levée, transport, dépose : la charge suit l'appareil, élingues tendues.
func _update_sling(delta: float) -> void:
	if slung_load == null:
		return
	if not is_instance_valid(slung_load):
		_release_load()
		return
	_sling_progress = clampf(_sling_progress + _sling_dir * delta / SLING_TIME, 0.0, 1.0)
	var hanging := global_transform * _sling_hang
	var eased := ease(_sling_progress, -1.8)
	slung_load.global_transform = _sling_ground.interpolate_with(hanging, eased)
	if _sling_dir > 0 and _sling_progress >= 1.0:
		_sling_dir = 0
	elif _sling_dir < 0 and _sling_progress <= 0.0:
		slung_load.global_transform = _sling_ground
		Sfx.play_at(&"fall", slung_load.global_position + Vector3.UP * 0.5, -4.0)
		_release_load()
		return
	var height := SLING_SABRE_HEIGHT if slung_load is Sabre else (slung_load as Climbable).top_height
	var top := to_local(slung_load.global_position + Vector3.UP * height)
	for index in _sling_cables.size():
		_stretch(_sling_cables[index], model.sling_hooks[index], top)


## Élingue entre `from` et `to` (repère de l'appareil).
func _stretch(cable: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var span := to - from
	var length := maxf(span.length(), 0.01)
	var along := span / length
	var side := along.cross(Vector3.BACK)
	if side.length() < 0.1:
		side = Vector3.RIGHT
	side = side.normalized()
	cable.transform = Transform3D(Basis(side, along * length, side.cross(along)), from + span * 0.5)


## La charge reprend sa place dans le monde (collision, poussée).
func _release_load() -> void:
	for cable in _sling_cables:
		cable.queue_free()
	_sling_cables.clear()
	_sling_dir = 0
	_sling_progress = 0.0
	var load := slung_load
	slung_load = null
	if not is_instance_valid(load):
		return
	(load as CollisionObject3D).collision_layer = _sling_saved.get("layer", LAYER_OCCLUDERS)
	var crate := load as Climbable
	if crate:
		crate.movable = _sling_saved.get("movable", true)
		crate.can_stand_on = _sling_saved.get("stand", true)
	var sabre := load as Sabre
	if sabre:
		sabre.slung_by = null
	EventBus.navigation_obstacle_moved.emit()
	EventBus.sight_blockers_changed.emit()


## Sauvegarde rapide : la charge reprend place sous les crochets (après le
## chargement de son propre état).
func _resling(path: NodePath, hang: Transform3D) -> void:
	var load := get_node_or_null(path) as Node3D
	if load == null or slung_load:
		return
	slung_load = load
	_sling_hang = hang
	_attach_load(load)
	_sling_ground = global_transform * hang
	_sling_progress = 1.0
	_sling_dir = 0


## Abattu ou rechargé avec une charge : elle tombe sous l'appareil.
func _drop_load_now() -> void:
	if slung_load == null:
		return
	if is_instance_valid(slung_load):
		var at := slung_load.global_position
		slung_load.global_transform = Transform3D(slung_load.global_basis, _surface_below(at, Vector3(at.x, ground_y, at.z)))
	_release_load()


# --- Documents -------------------------------------------------------------------

## Documents arrivés à bord (opérateur qui les porte, corps de l'officier) :
## objectif `documents_objective` rempli.
func _check_documents() -> void:
	if documents_objective == &"" or _documents_aboard:
		return
	var found := false
	for unit in passengers():
		if unit.has_documents:
			found = true
	for node in get_tree().get_nodes_in_group(Enemy.DOCUMENTS_GROUP):
		var officer := node as Enemy
		if officer and officer.documents and officer.is_body() and cabin_contains(officer.body_center()):
			found = true
	if found:
		_documents_aboard = true
		for unit in passengers():
			unit.flash_message("Documents à bord")
		EventBus.objective_completed.emit(documents_objective)


# --- Évacuation des blessés -----------------------------------------------------

## Raison pour laquelle `unit` ne peut pas être évacué (vide : c'est
## possible).
func evacuation_problem(unit: Commando) -> String:
	if unit == null or not _is_aboard(unit):
		return "pas à bord"
	if not unit.is_wounded():
		return "pas assez blessé"
	if is_destroyed or is_disabled:
		return "appareil endommagé"
	var others := get_tree().get_nodes_in_group(&"commandos").filter(func(node: Node) -> bool:
		return node != unit and not (node as Commando).is_dead)
	if others.is_empty():
		return "dernier opérateur"
	return ""


## Évacue `unit`, blessé et à bord : il quitte la mission, sauvé.
func evacuate(unit: Commando) -> bool:
	if evacuation_problem(unit) != "":
		return false
	leave_gun(unit)
	unit.evacuate()
	return true


# --- Diversion -------------------------------------------------------------------

## Raison pour laquelle on ne peut pas faire diversion (vide : c'est
## possible).
func diversion_problem() -> String:
	if is_destroyed:
		return "appareil détruit"
	if is_disabled:
		return "appareil endommagé"
	if diversion_used:
		return "diversion déjà faite"
	if not is_away:
		return "appareil sur zone"
	return ""


## Appareil parti qui peut faire diversion (ou qui l'a déjà faite), ou null.
static func diverter(tree: SceneTree) -> Tiltrotor:
	for node in tree.get_nodes_in_group(GROUP):
		var aircraft := node as Tiltrotor
		if aircraft and aircraft.is_away and not aircraft.is_destroyed:
			return aircraft
	return null


## Passage en rase-mottes au-dessus de `point`, venu du côté de la zone de
## pose et filant au-delà ; il repart ensuite. Renvoie faux si c'est
## impossible.
func divert(point: Vector3) -> bool:
	if diversion_problem() != "":
		return false
	var across := Vector3(point.x - _landing.x, 0.0, point.z - _landing.z)
	if across.length() < 1.0:
		across = -global_basis.z
	across = across.normalized()
	var height := Vector3.UP * (point.y + DIVERSION_HEIGHT)
	var start := Vector3(point.x, 0.0, point.z) - across * DIVERSION_REACH + height
	var finish := Vector3(point.x, 0.0, point.z) + across * DIVERSION_REACH + height
	diversion_used = true
	is_away = false
	is_diverting = true
	is_moving = true
	visible = true
	_set_solid(true)
	_apply_ramp(true, false)
	model.rotor_speed = FLIGHT_ROTOR_SPEED
	global_position = start
	global_rotation.y = atan2(-across.x, -across.z)
	ground_y = point.y
	_noise_left = 0.0
	_flight = create_tween()
	_flight.tween_property(self, "global_position", finish, DIVERSION_REACH * 2.0 / DIVERSION_SPEED)
	_flight.tween_callback(_end_diversion)
	return true


## Fin du passage : l'appareil repart, de nouveau à appeler.
func _end_diversion() -> void:
	is_diverting = false
	is_moving = false
	model.rotor_speed = 0.0
	global_position = _landing
	global_rotation.y = _landing_yaw
	_go_away()


## Raison pour laquelle on ne peut pas appeler l'appareil (vide : c'est
## possible).
func call_problem() -> String:
	if not extraction:
		return "pas d'extraction prévue"
	if is_destroyed:
		return "appareil détruit"
	if is_inbound:
		return "déjà en route"
	if not is_away:
		return "déjà sur place"
	return ""


## Appareil d'extraction encore à appeler sur cette carte, ou null.
static func awaiting_call(tree: SceneTree) -> Tiltrotor:
	for node in tree.get_nodes_in_group(GROUP):
		var aircraft := node as Tiltrotor
		if aircraft and aircraft.extraction and (aircraft.is_away or aircraft.is_inbound):
			return aircraft
	return null


## Appelle l'appareil : il arrive de l'arrière, rotors lancés, jusqu'au-dessus
## de son point de pose. Renvoie faux si c'est impossible (`call_problem`).
func call_in() -> bool:
	if call_problem() != "":
		return false
	is_away = false
	is_inbound = true
	visible = true
	global_rotation.y = _landing_yaw
	_apply_ramp(true, false)
	model.rotor_speed = FLIGHT_ROTOR_SPEED
	var hover := _landing + Vector3.UP * HOVER_HEIGHT
	_noise_left = 0.0
	_flight = create_tween()
	if model.realistic_flight:
		_scripted_arrival(hover)
		_flight.tween_callback(_over_landing)
		return true
	global_position = hover + global_basis.z * APPROACH_DISTANCE + Vector3.UP * (APPROACH_HEIGHT - HOVER_HEIGHT)
	_flight.tween_property(self, "global_position", hover, APPROACH_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_flight.tween_callback(_over_landing)
	return true


## Au-dessus du point de pose : il attend que la place soit libre, puis
## descend.
func _over_landing() -> void:
	if not is_inbound:
		return
	if pickup_window > 0.0:
		_start_pickup()
		return
	# Il ne se pose pas sur les siens ; les ennemis attirés dessous s'écartent.
	if _someone_below(true):
		get_tree().create_timer(0.5, false).timeout.connect(_over_landing)
		return
	ground_y = _landing.y
	_flight = create_tween()
	var real := model.realistic_flight
	_flight.tween_property(self, "global_position:y", ground_y, model.final_time if real else HOVER_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Posé dès le contact (plus une cible) ; les rotors ralentissent ensuite.
	_flight.tween_callback(_touched_down)
	_flight.tween_property(model, "rotor_speed", 0.0, model.spin_down_time if real else SPIN_UP * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Posé : solide, rampe abaissée pour l'embarquement.
func _touched_down() -> void:
	is_inbound = false
	global_position = _landing
	_push_enemies_out()
	_set_solid(true)
	if is_disabled:
		Sfx.play_at(&"fall", global_position + Vector3.UP, 0.0)
		model.rotor_speed = 0.0
		_fail_extraction()
		return
	_apply_ramp(false, true)


## Ennemis sous l'emprise de l'appareil : écartés sur le côté le plus proche.
func _push_enemies_out() -> void:
	var reach := 0.0
	for box in hull_boxes:
		reach = maxf(reach, maxf(absf(box.position.x), absf(box.end.x)))
	for node in get_tree().get_nodes_in_group(Enemy.ALL_GROUP):
		var enemy := node as Enemy
		if enemy == null:
			continue
		var local := to_local(enemy.global_position)
		if distance_to_hull(enemy.global_position * Vector3(1, 0, 1) + Vector3.UP * (global_position.y + 0.5)) > 0.6:
			continue
		local.x = (reach + 0.8) * (1.0 if local.x >= 0.0 else -1.0)
		enemy.global_position = to_global(local)


## Vrai si tout le monde peut partir : opérateurs vivants et VIP à bord,
## autres objectifs remplis.
func _ready_to_leave() -> bool:
	if take_off_problem() != "":
		_told_pending = false
		return false
	for node in get_tree().get_nodes_in_group(&"vips"):
		var vip := node as Vip
		if vip and not vip.is_dead and not vip.is_evacuated and not vips_aboard().has(vip):
			return false
	var objectives := get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	if objectives and not objectives.done_except(String(objective_id)):
		if not _told_pending:
			_told_pending = true
			for unit in passengers():
				unit.flash_message("Extraction : objectifs en cours")
		return false
	return true


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if tour != Tour.NONE:
		_update_tour(delta)
	if model.realistic_flight:
		_update_flight_model(delta)
		_tilt_shapes()
	else:
		_update_rotor_sound()
	var carried := global_transform * model.attitude()
	for unit: Node3D in _passengers:
		if is_instance_valid(unit):
			unit.global_transform = carried * (_passengers[unit] as Transform3D)
	_update_gun(delta)
	_update_crew()
	_update_rearm(delta)
	_update_sling(delta)
	if is_airborne:
		_update_winch()
	if _rope:
		_update_rope(delta)
	_revealed_left = maxf(_revealed_left - delta, 0.0)
	_settle_left = maxf(_settle_left - delta, 0.0)
	_update_strobe(delta)
	if is_diverting and not is_disabled:
		# Passage bruyant : les sentinelles vont voir.
		_noise_left -= delta
		if _noise_left <= 0.0:
			_noise_left = DIVERSION_NOISE_INTERVAL
			EventBus.noise_emitted.emit(Vector3(global_position.x, ground_y, global_position.z), DIVERSION_NOISE, &"distraction")
	elif (is_inbound or is_moving or is_airborne) and not is_destroyed:
		# Bruit des rotors au sol sous l'appareil : les ennemis accourent.
		_noise_left -= delta
		if _noise_left <= 0.0:
			_noise_left = HOVER_NOISE_INTERVAL if is_airborne else APPROACH_NOISE_INTERVAL
			var floor_y := _landing.y if is_inbound else ground_y
			EventBus.noise_emitted.emit(Vector3(global_position.x, floor_y, global_position.z), rotor_noise_radius(), &"help")
	if is_flying or is_away or is_inbound:
		return
	if pickup_left > 0.0:
		# Documents treuillés à bord : l'objectif compte aussi en vol.
		_check_documents()
		_update_pickup(delta)
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	if extraction and not is_destroyed and not is_airborne and not is_moving:
		if _ready_to_leave():
			_depart_left -= CHECK_INTERVAL
			if _depart_left <= 0.0:
				take_off(null)
				return
		else:
			_depart_left = DEPART_DELAY
	_check_documents()
	var aboard := false
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and cabin_contains(unit.global_position + Vector3.UP * 0.3):
			aboard = true
			break
	# Plus personne à bord : la prochaine fois, la coque s'estompe d'office.
	if not aboard:
		hull_opaque = false
	# Vue subjective : la coque reste opaque.
	var cut := aboard and not hull_opaque and not OcclusionFader.first_person
	if cut != model.is_cut():
		model.set_cutaway(cut)
	_settle_passengers()
	if model.crouch_aboard:
		_crouch_in_cabin()


## Distance de `point` (monde) à la coque.
func distance_to_hull(point: Vector3) -> float:
	var local := to_local(point)
	var best := INF
	for box in hull_boxes:
		var nearest := local.clamp(box.position, box.end)
		best = minf(best, local.distance_to(nearest))
	return best


## Explosion de rayon `radius` en `at` (`Explosion`) : détruit l'appareil si
## elle est assez près de la coque.
func blast(at: Vector3, radius: float) -> void:
	if is_away or is_inbound:
		return
	if not is_destroyed and distance_to_hull(at) <= radius * BLAST_SHARE:
		destroy()


## Détruit l'appareil : réservoir qui saute, épave en feu, objectif rempli.
func destroy() -> void:
	if is_destroyed or is_flying or is_airborne or is_moving or is_away or is_inbound:
		return
	_set_wrecked()
	_evacuate_crew()
	# Réservoirs dans les flancs : une explosion de chaque côté, hors de la
	# coque (creuse, elle arrêterait le souffle parti du centre).
	for side: float in [-1.0, 1.0]:
		var tank := to_global(Vector3(side * model.fuel_tank.x, model.fuel_tank.y, model.fuel_tank.z) * frame_scale)
		Explosion.detonate(get_parent(), tank, FUEL_RADIUS, FUEL_DAMAGE, FUEL_NOISE)
	if extraction:
		# Plus d'appareil pour repartir : la mission est perdue.
		get_tree().create_timer(END_DELAY, false).timeout.connect(func() -> void:
			EventBus.mission_ended.emit(false, "ÉCHEC — appareil d'extraction détruit"))
		return
	EventBus.objective_completed.emit(objective_id)
	if ends_mission:
		get_tree().create_timer(END_DELAY, false).timeout.connect(func() -> void:
			EventBus.mission_ended.emit(true, "RÉUSSITE — appareil détruit"))


## Vrai pendant qu'un opérateur descend ou remonte à la corde.
func has_rope_traffic() -> bool:
	return _rappelling > 0 or _winching > 0


## Sauvegarde rapide (`QuickSave`).
func save_state() -> Dictionary:
	return {"destroyed": is_destroyed, "ramp_closed": is_ramp_closed, "airborne": is_airborne, "ground_y": ground_y,
		"position": (docked_in.dock_place().origin if docked_in else global_position) if not is_moving else Vector3.INF, "yaw": docked_in.global_rotation.y if docked_in else global_rotation.y,
		"docked": docked_in != null, "hover_height": hover_height,
		"away": is_away or is_inbound or is_diverting, "diversion_used": diversion_used, "supplies": supplies, "pickup_left": pickup_left, "documents_aboard": _documents_aboard,
		"sling": String(slung_load.get_path()) if slung_load and _sling_dir >= 0 else "",
		"sling_hang": _sling_hang, "structure": structure, "disabled": is_disabled, "insertion": insertion,
		"passes_left": passes_left, "wreck": [model.wreck_tilt.x, model.wreck_tilt.y],
		"stowed": model is OspreyModel and (model as OspreyModel).stowed}


func load_state(data: Dictionary) -> void:
	# En pleine manœuvre dans une soute : elle est abandonnée.
	if docking:
		if _flight:
			_flight.kill()
		docked_in = null
		_end_docking()
		_arrived(false)
	if docked_in:
		docked_in.hosted = null
	docked_in = dock_ship() if data.get("docked", false) else null
	if docked_in:
		docked_in.hosted = self
	# En plein tour de piste : rendu posé à sa place, passagers libérés.
	if tour != Tour.NONE:
		if _flight:
			_flight.kill()
		if tour != Tour.RISING:
			global_position = _tour_home.origin
			global_rotation.y = _tour_home.basis.get_euler().y
		global_position.y = ground_y
		_end_tour()
		_arrived(false)
	# Extraction : en approche, l'appareil est rendu « pas encore appelé ».
	var away: bool = data.get("away", false)
	if away != (is_away or is_inbound or is_diverting):
		if _flight:
			_flight.kill()
		is_inbound = false
		if is_diverting:
			is_diverting = false
			is_moving = false
			global_position = _landing
			global_rotation.y = _landing_yaw
		if away:
			_go_away()
		else:
			is_away = false
			visible = true
			global_position = _landing
			model.rotor_speed = 0.0
			_set_solid(true)
	var saved_position: Vector3 = data.get("position", Vector3.INF)
	if saved_position != Vector3.INF and not (is_away or is_inbound):
		if _flight and not is_inbound:
			_flight.kill()
			is_moving = false
		global_position = saved_position
		global_rotation.y = data.get("yaw", global_rotation.y)
	hover_height = data.get("hover_height", HOVER_HEIGHT)
	insertion = data.get("insertion", insertion)
	diversion_used = data.get("diversion_used", diversion_used)
	supplies = data.get("supplies", supplies)
	pickup_left = data.get("pickup_left", 0.0) if data.get("airborne", false) else 0.0
	_documents_aboard = data.get("documents_aboard", _documents_aboard)
	_release_load()
	var sling_path := String(data.get("sling", ""))
	if sling_path != "":
		_resling.call_deferred(NodePath(sling_path), data.get("sling_hang", _sling_hang))
	if data.get("destroyed", false) and not is_destroyed:
		_set_wrecked()
	structure = data.get("structure", STRUCTURE)
	passes_left = data.get("passes_left", model.fire_passes)
	if model is OspreyModel and (model as OspreyModel).stowed and not data.get("stowed", true):
		(model as OspreyModel).unfold(0.0, _unfolded)
	var wreck: Array = data.get("wreck", [0.0, 0.0])
	model.wreck_tilt = Vector2(wreck[0], wreck[1])
	is_disabled = data.get("disabled", false)
	if structure < STRUCTURE:
		_show_damage()
	var closed: bool = data.get("ramp_closed", false)
	if closed != is_ramp_closed:
		_apply_ramp(closed, false)
	var airborne: bool = data.get("airborne", false)
	if airborne != is_airborne and not is_moving:
		ground_y = data.get("ground_y", ground_y if is_airborne else global_position.y)
		if saved_position == Vector3.INF:
			global_position.y = ground_y + (hover_height if airborne else 0.0)
		is_airborne = airborne
		model.rotor_speed = FLIGHT_ROTOR_SPEED if airborne else rotor_speed
		if _rope and not airborne:
			_rope.queue_free()
			_rope = null
		EventBus.navigation_obstacle_moved.emit()
	# Équipage : les opérateurs restaurés dans la soute (après eux).
	_assign_crew.call_deferred()


func _assign_crew() -> void:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit:
			var aboard := is_airborne and not unit.is_dead and cabin_contains(unit.global_position + Vector3.UP * 0.3)
			if aboard:
				unit.airborne_in = self
			elif unit.airborne_in == self:
				unit.airborne_in = null


func _set_wrecked() -> void:
	is_destroyed = true
	model.set_wrecked()
	_fire = _make_fire()
	add_child(_fire)


## Flammes et colonne de fumée sur l'épave.
func _make_fire() -> Node3D:
	var fire := Node3D.new()
	fire.name = "Fire"
	fire.position = Vector3(0.0, 3.0, 0.5)
	var flames := CPUParticles3D.new()
	flames.name = "Flames"
	flames.amount = 48
	flames.lifetime = 0.9
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flames.emission_box_extents = Vector3(1.2, 0.3, 3.5)
	flames.direction = Vector3.UP
	flames.spread = 15.0
	flames.gravity = Vector3(0, 2.5, 0)
	flames.initial_velocity_min = 1.0
	flames.initial_velocity_max = 2.5
	flames.scale_amount_min = 0.6
	flames.scale_amount_max = 1.2
	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.35
	flame_mesh.height = 0.7
	flame_mesh.radial_segments = 8
	flame_mesh.rings = 4
	var flame_material := StandardMaterial3D.new()
	flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_material.vertex_color_use_as_albedo = true
	flame_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_mesh.material = flame_material
	flames.mesh = flame_mesh
	var flame_colors := Gradient.new()
	flame_colors.set_color(0, Color(1.0, 0.55, 0.12, 0.95))
	flame_colors.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
	flames.color_ramp = flame_colors
	fire.add_child(flames)
	var smoke := CPUParticles3D.new()
	smoke.name = "Smoke"
	smoke.amount = 40
	smoke.lifetime = 5.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 1.2
	smoke.direction = Vector3.UP
	smoke.spread = 12.0
	smoke.gravity = Vector3(0.4, 1.2, 0)
	smoke.initial_velocity_min = 0.8
	smoke.initial_velocity_max = 1.6
	smoke.scale_amount_min = 1.0
	smoke.scale_amount_max = 2.2
	smoke.position.y = 1.0
	var smoke_mesh := SphereMesh.new()
	smoke_mesh.radius = 0.6
	smoke_mesh.height = 1.2
	smoke_mesh.radial_segments = 8
	smoke_mesh.rings = 4
	var smoke_material := flame_material.duplicate() as StandardMaterial3D
	smoke_mesh.material = smoke_material
	smoke.mesh = smoke_mesh
	var smoke_colors := Gradient.new()
	smoke_colors.set_color(0, Color(0.12, 0.11, 0.1, 0.7))
	smoke_colors.set_color(1, Color(0.3, 0.3, 0.3, 0.0))
	smoke.color_ramp = smoke_colors
	fire.add_child(smoke)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 3.0
	light.omni_range = 9.0
	fire.add_child(light)
	return fire


# --- Cellules réelles (Osprey, DAP) : vol, poussière, son ------------------

## Durée de la manœuvre de la rampe (s).
func _ramp_time() -> float:
	return model.ramp_time if model.realistic_flight else RAMP_TIME


## Départ d'une cellule réelle ajouté à `flight` : décollage vertical depuis
## le sol (`from_ground`) et stationnaire de contrôle, puis accélération en
## montée vers l'avant ; l'allure (nacelles, assiette, train) suit d'elle-même
## (`TiltrotorModel.update_flight`).
func _scripted_departure(flight: Tween, from_ground: bool) -> void:
	var accel := model.departure_accel
	var climb := model.departure_climb
	if from_ground:
		flight.tween_method(func(height: float) -> void: global_position.y = ground_y + height,
			0.0, model.liftoff_height, model.liftoff_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		flight.tween_interval(model.liftoff_hold)
	var path := {}
	flight.tween_callback(func() -> void:
		path["from"] = global_position
		path["ahead"] = -global_basis.z)
	flight.tween_method(func(t: float) -> void:
		if path.is_empty():
			return
		global_position = (path["from"] as Vector3) + (path["ahead"] as Vector3) * (0.5 * accel * t * t) \
			+ Vector3.UP * (0.5 * climb * t * t), 0.0, model.departure_time, model.departure_time)


## Arrivée d'une cellule réelle dans `_flight`, jusqu'au stationnaire
## `hover` : partie de loin derrière le point de pose, à pleine vitesse,
## elle freine régulièrement sur une pente constante (`prepare_arrival` met
## le modèle dans l'allure de départ : nacelles, train).
func _scripted_arrival(hover: Vector3) -> void:
	var back := global_basis.z
	var distance := model.arrival_distance
	var rise := model.arrival_height
	var time := 2.0 * distance / model.arrival_speed
	var brake := model.arrival_speed / time
	var at := func(t: float) -> Vector3:
		var left := 0.5 * brake * (time - t) * (time - t)
		return hover + back * left + Vector3.UP * (rise * left / distance)
	global_position = at.call(0.0)
	model.prepare_arrival(model.arrival_speed)
	_last_position = Vector3.INF
	_flight.tween_method(func(t: float) -> void: global_position = at.call(t), 0.0, time, time)


## Mouvement mesuré image par image : il commande l'assiette, les nacelles
## et le train du modèle, la poussière et le son des rotors.
func _update_flight_model(delta: float) -> void:
	if delta <= 0.0:
		return
	var here := global_position
	var yaw := global_rotation.y
	# Premier pas, ou appareil replacé d'un coup (appel, sauvegarde) : pas de
	# vitesse à en tirer.
	if _last_position == Vector3.INF or here.distance_to(_last_position) > 40.0:
		_last_position = here
		_last_yaw = yaw
		_velocity = Vector3.ZERO
		_acceleration = Vector3.ZERO
	var measured := (here - _last_position) / delta
	var smoothed := _velocity.lerp(measured, 1.0 - exp(-10.0 * delta))
	_acceleration = _acceleration.lerp((smoothed - _velocity) / delta, 1.0 - exp(-4.0 * delta))
	_velocity = smoothed
	# Lacet lissé (le cap peut changer par à-coups d'une image à l'autre).
	_yaw_rate = lerpf(_yaw_rate, wrapf(yaw - _last_yaw, -PI, PI) / delta, 1.0 - exp(-6.0 * delta))
	var yaw_rate := _yaw_rate
	_last_position = here
	_last_yaw = yaw
	var height := _height_above_ground()
	var to_local := global_basis.inverse()
	model.update_flight(to_local * _velocity, to_local * _acceleration, yaw_rate, height, delta)
	# Charge du rotor : freinage (accélération contre la vitesse), virage
	# serré (accélération centripète), descente dans son propre souffle.
	var flat := Vector3(_velocity.x, 0.0, _velocity.z)
	var brake := maxf(0.0, -_acceleration.dot(flat.normalized())) if flat.length() > 1.0 else 0.0
	var turn := flat.length() * absf(yaw_rate)
	var sink := maxf(0.0, -_velocity.y)
	var load := clampf((brake + turn) / SLAP_LOAD + sink / SLAP_SINK, 0.0, 1.0)
	_blade_load = lerpf(_blade_load, load, 1.0 - exp(-3.0 * delta))
	_update_downwash(delta)
	_update_rotor_sound()


## Hauteur des roues au-dessus du sol (0 posé).
func _height_above_ground() -> float:
	if not (is_flying or is_airborne or is_moving or is_inbound or is_diverting):
		return 0.0
	return maxf(global_position.y - (_landing.y if is_inbound else ground_y), 0.0)


## Nuage de poussière soulevé par le souffle des rotors au sol, sous
## l'appareil (hors de son repère : il reste au sol).
func _build_downwash() -> void:
	_downwash = CPUParticles3D.new()
	_downwash.name = "Downwash"
	_downwash.top_level = true
	_downwash.emitting = false
	_downwash.amount = DOWNWASH_AMOUNT
	_downwash.lifetime = 2.4
	_downwash.local_coords = false
	_downwash.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_downwash.emission_ring_axis = Vector3.UP
	_downwash.emission_ring_height = 0.2
	_downwash.emission_ring_radius = model.downwash_radius * 0.6
	_downwash.emission_ring_inner_radius = 2.0
	_downwash.direction = Vector3.UP
	_downwash.spread = 25.0
	_downwash.initial_velocity_min = 0.6
	_downwash.initial_velocity_max = 2.0
	_downwash.radial_accel_min = 5.0
	_downwash.radial_accel_max = 9.0
	_downwash.gravity = Vector3(0, -0.4, 0)
	_downwash.damping_min = 1.5
	_downwash.damping_max = 3.0
	_downwash.scale_amount_min = 2.4
	_downwash.scale_amount_max = 4.5
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(1.0, 1.0))
	_downwash.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.15, Color(1, 1, 1, 0.9))
	_downwash.color_ramp = fade
	var puff := QuadMesh.new()
	puff.size = Vector2(2.5, 2.5)
	_downwash_color = StandardMaterial3D.new()
	_downwash_color.albedo_color = Color(0.72, 0.66, 0.55, 0.6)
	_downwash_color.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_downwash_color.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_downwash_color.vertex_color_use_as_albedo = true
	_downwash_color.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Bouffée ronde, au bord estompé.
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 1))
	soft.set_color(1, Color(1, 1, 1, 0))
	var round_puff := GradientTexture2D.new()
	round_puff.gradient = soft
	round_puff.fill = GradientTexture2D.FILL_RADIAL
	round_puff.fill_from = Vector2(0.5, 0.5)
	round_puff.fill_to = Vector2(1.0, 0.5)
	round_puff.width = 64
	round_puff.height = 64
	_downwash_color.albedo_texture = round_puff
	puff.material = _downwash_color
	_downwash.mesh = puff
	_downwash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_downwash)
	_map_ground = _ground_of_map()
	_set_ground_kind(_map_ground)
	add_to_group(SmokeCloud.DUST_GROUP)


## Sol de la carte d'après le camouflage de sa mission (poussière grise par
## défaut).
func _ground_of_map() -> StringName:
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene == null or scene.scene_file_path == "":
		return &"dust"
	var path := MissionInfo.path_for(scene.scene_file_path)
	if not ResourceLoader.exists(path):
		return &"dust"
	var info := load(path) as MissionInfo
	return CAMO_GROUND.get(info.camo, &"dust") if info else &"dust"


## Règle le nuage pour le sol `kind` (`GROUND_DUST`).
func _set_ground_kind(kind: StringName) -> void:
	_ground_kind = kind
	var look: Dictionary = GROUND_DUST[kind]
	var tint: Color = look["color"]
	_downwash_color.albedo_color = Color(tint.r, tint.g, tint.b, _downwash_color.albedo_color.a)
	_downwash.scale_amount_min = 2.4 * look["size"]
	_downwash.scale_amount_max = 4.5 * look["size"]
	# Le nombre de bouffées relance l'émission : on ne le change qu'au
	# changement de sol.
	var amount := int(DOWNWASH_AMOUNT * float(look["amount"]))
	if _downwash.amount != amount:
		_downwash.amount = amount


## Vrai si le sable ou la neige soulevés, assez épais, coupent le segment
## `from`–`to` (ellipsoïde aplati autour du souffle) : `SmokeCloud.blocks_sight`.
func dust_blocks(from: Vector3, to: Vector3) -> bool:
	if _downwash == null or _dust_strength < BROWNOUT_FROM or not GROUND_DUST[_ground_kind]["blinds"]:
		return false
	var center := _downwash.global_position + Vector3.UP * BROWNOUT_HEIGHT
	var squash := Vector3(1.0, 1.0 / BROWNOUT_FLATTEN, 1.0)
	var a := (from - center) * squash
	var b := (to - center) * squash
	var segment := b - a
	var t := 0.0
	if segment.length_squared() > 0.0001:
		t = clampf(-a.dot(segment) / segment.length_squared(), 0.0, 1.0)
	return (a + segment * t).length() <= model.downwash_radius * BROWNOUT_RADIUS


func _update_downwash(delta: float) -> void:
	if _downwash == null:
		return
	# Sol sous l'appareil, cherché de temps en temps (toits, relief).
	_ground_probe -= delta
	if _ground_probe <= 0.0:
		_ground_probe = 0.25
		_probed_ground = _surface_below(global_position, Vector3(global_position.x, ground_y, global_position.z)).y
		var below := Vector3(global_position.x, _probed_ground, global_position.z)
		var spot := HidingSpot.at(get_tree(), below)
		var kind := &"water" if spot and spot.kind == HidingSpot.Kind.WATER else _map_ground
		if kind != _ground_kind:
			_set_ground_kind(kind)
	var height := global_position.y - _probed_ground
	var spin := clampf(model.rotor_speed / FLIGHT_ROTOR_SPEED, 0.0, 1.0)
	var strength := spin * spin * clampf(1.0 - height / DOWNWASH_HEIGHT, 0.0, 1.0)
	var blow := visible and not is_destroyed and strength > 0.08
	if blow != _downwash.emitting:
		_downwash.emitting = blow
	_dust_strength = strength if blow else 0.0
	_downwash.global_position = Vector3(global_position.x, _probed_ground + 0.3, global_position.z)
	var look: Dictionary = GROUND_DUST[_ground_kind]
	_downwash_color.albedo_color.a = look["alpha"] + (1.0 - look["alpha"]) * 0.75 * strength


## Son continu des proprotors, qui suit leur régime (pas dans l'éditeur :
## `Sfx` n'y tourne pas).
func _build_rotor_sound() -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx == null:
		return
	_rotor_sound = AudioStreamPlayer3D.new()
	_rotor_sound.name = "RotorSound"
	_rotor_sound.stream = sfx.stream(model.rotor_sound)
	_rotor_sound.bus = &"SFX"
	_rotor_sound.position = Vector3(0, 4.5, 0)
	_rotor_sound.unit_size = 22.0
	_rotor_sound.max_distance = ROTOR_SOUND_RANGE
	_rotor_sound.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(_rotor_sound)
	_slap_sound = _rotor_sound.duplicate() as AudioStreamPlayer3D
	_slap_sound.name = "BladeSlap"
	_slap_sound.stream = sfx.stream(model.slap_sound)
	add_child(_slap_sound)


func _update_rotor_sound() -> void:
	if _rotor_sound == null:
		return
	var spin := clampf(model.rotor_speed / FLIGHT_ROTOR_SPEED, 0.0, 1.2)
	var audible := spin > 0.03 and visible and not is_destroyed
	if audible != _rotor_sound.playing:
		if audible:
			_rotor_sound.play()
		else:
			_rotor_sound.stop()
	if audible:
		_rotor_sound.volume_db = ROTOR_VOLUME + linear_to_db(minf(spin, 1.0))
		_rotor_sound.pitch_scale = 0.45 + 0.55 * spin
	# Claquement des pales : seulement rotor lancé et sous charge.
	var slap := _blade_load * clampf((spin - 0.7) / 0.3, 0.0, 1.0) if audible else 0.0
	if (slap > 0.02) != _slap_sound.playing:
		if slap > 0.02:
			_slap_sound.play()
		else:
			_slap_sound.stop()
	if slap > 0.02:
		_slap_sound.volume_db = ROTOR_VOLUME + SLAP_VOLUME + linear_to_db(slap)
		_slap_sound.pitch_scale = _rotor_sound.pitch_scale


## Passagers au repos dans la soute : chacun est posé à sa place (réservée,
## ou la première libre), s'y assoit (accroupi, comme dans le Sabre) face au
## milieu ou à l'avant ; il se relève en quittant la soute. Ceux qui en sont
## sortis libèrent leur place.
func _settle_passengers() -> void:
	_check_door_boarders()
	for unit: Node3D in _seat_of.keys():
		if not is_instance_valid(unit) or (unit is Commando and (unit as Commando).is_dead):
			_seat_of.erase(unit)
			continue
		# Encore en route vers sa place, ou treuillé : elle reste réservée.
		var coming := (unit is Commando and (unit as Commando).is_walking()) or unit.process_mode == Node.PROCESS_MODE_DISABLED
		if not coming and not cabin_contains(unit.global_position + Vector3.UP * 0.3):
			_seat_of.erase(unit)
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or not unit.is_idle() or unit.riding \
				or not cabin_contains(unit.global_position + Vector3.UP * 0.3):
			continue
		var post := gun_of(unit)
		if post >= 0:
			_to_station(unit, post)
			continue
		var index := seat_for(unit)
		if index < 0:
			continue
		# À bord et au repos : posé à sa place (les autres passagers lui
		# barrent souvent le passage dans l'allée).
		var seat := seat_point(index)
		var flat := Vector2(seat.x - unit.global_position.x, seat.z - unit.global_position.z).length()
		if flat > 0.02:
			unit.global_position = seat
			unit.velocity = Vector3.ZERO
			unit.global_rotation = Vector3(0.0, seat_yaw(index), 0.0)
		if unit.posture == SoldierModel.Posture.STANDING:
			unit.toggle_posture(SoldierModel.Posture.CROUCHED)
			_crouched[unit] = true
	# Assis puis sortis : ils se relèvent (la soute basse s'en charge déjà).
	if not model.crouch_aboard:
		for unit: Commando in _crouched.keys():
			if not is_instance_valid(unit):
				_crouched.erase(unit)
			elif not cabin_contains(unit.global_position + Vector3.UP * 0.3):
				_crouched.erase(unit)
				if not unit.is_dead and unit.posture == SoldierModel.Posture.CROUCHED:
					unit.toggle_posture(SoldierModel.Posture.STANDING)


## Soute trop basse pour s'y tenir debout (DAP) : les opérateurs qui y
## entrent s'accroupissent, et se relèvent en la quittant (s'ils sont
## encore accroupis).
func _crouch_in_cabin() -> void:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		var inside := cabin_contains(unit.global_position + Vector3.UP * 0.3)
		if inside and unit.posture == SoldierModel.Posture.STANDING:
			unit.toggle_posture(SoldierModel.Posture.CROUCHED)
			_crouched[unit] = true
		elif not inside and _crouched.has(unit):
			_crouched.erase(unit)
			if unit.posture == SoldierModel.Posture.CROUCHED:
				unit.toggle_posture(SoldierModel.Posture.STANDING)


## Rend opaque la coque estompée (opérateurs à bord), ou l'estompe à
## nouveau (`toggle_aircraft_hull`). Vrai si un opérateur est à bord.
func toggle_hull() -> bool:
	if is_away:
		return false
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and cabin_contains(unit.global_position + Vector3.UP * 0.3):
			hull_opaque = not hull_opaque
			# Tout de suite, même en vol (la soute n'est revue qu'au sol).
			model.set_cutaway(not hull_opaque)
			return true
	return false


## Bascule la coque de tous les appareils avec des opérateurs à bord. Vrai si
## au moins un a changé.
static func toggle_hulls(tree: SceneTree) -> bool:
	var done := false
	for node in tree.get_nodes_in_group(GROUP):
		var aircraft := node as Tiltrotor
		if aircraft and aircraft.toggle_hull():
			done = true
	return done


## Équipage en tenue de vol, casque, sans arme (sauf indication), sur ses
## points du modèle : il suit l'assiette avec lui.
func _build_crew() -> void:
	if Engine.is_editor_hint():
		return
	for point in model.crew_points():
		var figure := SoldierModel.new()
		figure.name = "Crew%d" % _crew.size()
		figure.silent = true
		figure.uniform_color = CREW_SUIT
		figure.gear_color = CREW_GEAR
		figure.helmet_color = CREW_HELMET
		figure.team_color = CREW_GEAR
		# Taille réelle dans un modèle mis à l'échelle (quadrirotor).
		var at: Transform3D = point["at"]
		figure.transform = Transform3D(at.basis.scaled(Vector3.ONE / frame_scale), at.origin)
		model.add_child(figure)
		figure.posture = point["posture"]
		figure.set_armed(point["armed"])
		_crew.append(figure)
		_crew_guns.append(point["gun"])
		_crew_hits.append(0)
		_crew_gaze.append(Vector3.INF)
		_crew_gaze_left.append(0.0)
	_crew_rng.seed = hash(str(get_path())) if is_inside_tree() else 0


## Équipage visible tant que l'appareil tient ; celui d'un affût s'efface
## quand un opérateur le sert.
func _update_crew() -> void:
	if _crew_evacuated:
		return
	var delta := get_physics_process_delta_time()
	for index in _crew.size():
		var gun := _crew_guns[index]
		var figure := _crew[index]
		figure.visible = not is_destroyed and (gun < 0 or gun >= gunners.size() or gunners[gun] == null)
		if figure.visible and not figure.is_dead:
			_update_crew_gaze(index, delta)


## Regard d'un membre d'équipage : de temps en temps, un autre point devant
## lui (pilotes : surtout droit devant et vers le bas, en approche ; à
## l'affût : sur tout son secteur).
func _update_crew_gaze(index: int, delta: float) -> void:
	_crew_gaze_left[index] -= delta
	var figure := _crew[index]
	if _crew_gaze_left[index] <= 0.0:
		var gunner := _crew_guns[index] >= 0
		_crew_gaze_left[index] = _crew_rng.randf_range(1.2, 3.5) if gunner else _crew_rng.randf_range(2.0, 5.0)
		var spread := 1.1 if gunner else 0.7
		var yaw := _crew_rng.randf_range(-spread, spread) if _crew_rng.randf() < 0.7 else 0.0
		var ahead := -figure.global_basis.z
		ahead.y = 0.0
		ahead = ahead.normalized().rotated(Vector3.UP, yaw) if ahead.length() > 0.01 else Vector3.FORWARD
		var drop := -4.0 if is_in_air() else 0.0
		_crew_gaze[index] = figure.global_position + ahead * 12.0 + Vector3(0.0, 1.5 + drop * _crew_rng.randf(), 0.0)
	figure.look_target = _crew_gaze[index]


## Une balle frappe la coque en `at` (monde) : le membre d'équipage le plus
## proche peut être atteint (grimace, puis tué au `CREW_HITS`e coup).
func _hit_crew(at: Vector3, from: Vector3) -> void:
	var best := -1
	var best_distance := CREW_HIT_REACH
	for index in _crew.size():
		var figure := _crew[index]
		if figure.is_dead or not figure.visible:
			continue
		var distance := at.distance_to(figure.global_position + figure.global_basis.y.normalized() * 1.0)
		if distance < best_distance:
			best = index
			best_distance = distance
	if best < 0 or not GameRng.chance(self, CREW_HIT_CHANCE):
		return
	var figure := _crew[best]
	_crew_hits[best] += 1
	if _crew_hits[best] >= CREW_HITS:
		figure.is_dead = true
		figure.look_target = Vector3.INF
		_check_pilots()
		return
	# Blessé : il encaisse le coup (sursaut, grimace de douleur).
	figure.play_hit(from)


## Tous les pilotes (sans affût) tués en vol : l'appareil est abattu.
func _check_pilots() -> void:
	var pilots := 0
	for index in _crew.size():
		if _crew_guns[index] < 0:
			pilots += 1
			if not _crew[index].is_dead:
				return
	if pilots > 0 and is_in_air() and not is_disabled:
		structure = 0.0
		_shot_down()


## Épave au sol : l'équipage encore en vie sort par la rampe (ou la porte)
## et court s'abriter à l'écart, accroupi face à l'appareil.
func _evacuate_crew() -> void:
	if _crew_evacuated or _crew.is_empty():
		return
	_crew_evacuated = true
	var tip := model.ramp_tip_local()
	var exit := model.to_global(Vector3(tip.x, 0.0, tip.z))
	exit.y = global_position.y
	var away := exit - global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else global_basis.z.normalized()
	var alive := 0
	for index in _crew.size():
		var figure := _crew[index]
		if figure.is_dead:
			figure.visible = false
			continue
		figure.reparent(get_parent(), true)
		figure.visible = true
		figure.posture = SoldierModel.Posture.STANDING
		figure.seated = false
		figure.look_target = Vector3.INF
		var side := away.cross(Vector3.UP).normalized() * (float(alive) - 1.0) * 1.6
		var goal := exit + away * CREW_FLEE + side
		figure.global_transform = Transform3D(Basis.looking_at(away, Vector3.UP), exit + side * 0.3)
		figure.move_ratio = 2.0
		var run := figure.create_tween()
		run.tween_property(figure, "global_position", goal, CREW_FLEE_TIME + alive * 0.4).set_delay(alive * 0.5)
		run.tween_callback(func() -> void:
			figure.move_ratio = 0.0
			figure.global_transform = Transform3D(Basis.looking_at(-away, Vector3.UP), figure.global_position)
			figure.posture = SoldierModel.Posture.CROUCHED
			figure.look_target = global_position + Vector3.UP * 2.0)
		alive += 1


## Chute d'une cellule réelle abattue, là où elle est : descente rapide
## puis arrondie juste avant le sol (autorotation : le rotor garde son
## régime, `crash_rotor`), vrille (`crash_spin`, perte du rotor de queue)
## qui s'accélère, roulis vers le côté touché (`crash_roll`) qui vacille,
## cabré de l'arrondi à la fin. Les passagers suivent.
func _crash_descent() -> void:
	var was_inbound := is_inbound
	is_diverting = false
	is_inbound = false
	ground_y = _surface_below(global_position, Vector3(global_position.x, ground_y, global_position.z)).y
	is_moving = true
	is_airborne = false
	_carry(passengers())
	var start := global_position
	# Dérive : l'élan horizontal s'amortit pendant la chute ; l'épave tombe
	# là où il la porte.
	var momentum := Vector3(_velocity.x, 0.0, _velocity.z)
	var guess := model.crash_time
	var reach := momentum * (1.0 - exp(-CRASH_DRAG * guess)) / CRASH_DRAG
	var end := start + reach
	ground_y = _surface_below(end, Vector3(end.x, ground_y, end.z)).y
	var drop := maxf(start.y - ground_y, 0.5)
	var time := model.crash_time * clampf(sqrt(drop / 12.0), 0.5, 1.4)
	reach = momentum * (1.0 - exp(-CRASH_DRAG * time)) / CRASH_DRAG
	var side := 1.0 if randf() < 0.5 else -1.0
	_crash_side = side
	var spin := model.crash_spin * side
	var last := {"t": 0.0}
	_flight.tween_property(model, "rotor_speed", FLIGHT_ROTOR_SPEED * model.crash_rotor, time * 0.6)
	_flight.parallel().tween_method(func(s: float) -> void:
		var t := s * time
		# Hauteur : chute rapide, puis l'arrondi la ralentit au ras du sol.
		var drift := momentum * (1.0 - exp(-CRASH_DRAG * t)) / CRASH_DRAG
		global_position = Vector3(start.x + drift.x, ground_y + drop * pow(1.0 - s, 1.7), start.z + drift.z)
		# Vrille qui prend de la vitesse (lacet intégré pas à pas).
		global_rotation.y += spin * clampf(s / 0.35, 0.0, 1.0) * (t - (last["t"] as float))
		last["t"] = t
		var flare := clampf((s - 0.7) / 0.3, 0.0, 1.0)
		model.upset = Vector2(CRASH_FLARE * flare, side * model.crash_roll * (0.75 + 0.25 * sin(t * 4.0)) * (1.0 - 0.6 * flare)),
		0.0, 1.0, time)
	_flight.tween_callback(func() -> void:
		model.upset = Vector2.ZERO
		if was_inbound:
			_push_enemies_out()
			_set_solid(true)
		_crash_landed())


## Porte d'équipage praticable (`TiltrotorModel.crew_door_entry`) : appareil
## posé, intact, portes ouvertes.
func crew_door_open() -> bool:
	return not model.crew_door_entry().is_empty() and not is_in_air() and not is_moving \
			and not is_disabled and not is_ramp_closed


## Devant la porte d'équipage, au sol (monde) ; `Vector3.INF` sans porte.
func crew_door_point() -> Vector3:
	var entry := model.crew_door_entry()
	if entry.is_empty():
		return Vector3.INF
	return to_global(entry[0] * frame_scale)


## Vrai si `unit` embarque plus vite par la porte d'équipage que par la
## rampe (plus près de la porte que du bas de la rampe).
func door_is_closer(unit: Commando) -> bool:
	if not crew_door_open():
		return false
	var ramp_foot := to_global(Vector3(0, 0, model.ramp_end + 1.0) * frame_scale)
	return unit.global_position.distance_to(crew_door_point()) < unit.global_position.distance_to(ramp_foot)


## Envoie `unit` devant la porte d'équipage ; arrivée, elle monte par le
## marchepied (`_check_door_boarders`) puis gagne sa place.
func request_door_board(unit: Commando, run: bool) -> bool:
	if not crew_door_open() or unit.is_dead:
		return false
	_door_boarders[unit] = true
	unit.move_to(crew_door_point(), run)
	return true


## Appareil dont `unit` occupe la soute (null s'il n'est dans aucun).
static func carrying(tree: SceneTree, unit: Node3D) -> Tiltrotor:
	for node in tree.get_nodes_in_group(GROUP):
		var aircraft := node as Tiltrotor
		if aircraft and aircraft.cabin_contains(unit.global_position + Vector3.UP * 0.3):
			return aircraft
	return null


## `unit`, à bord, sort par la porte d'équipage pour rejoindre `target` si
## elle en est plus près que du bas de la rampe : posé au seuil, il descend
## le marchepied, puis va au point. Renvoie faux sinon (sortie par la rampe).
func request_door_exit(unit: Commando, target: Vector3, run: bool) -> bool:
	if not crew_door_open() or unit.is_dead:
		return false
	var ramp_foot := to_global(Vector3(0, 0, model.ramp_end + 1.0) * frame_scale)
	if target.distance_to(crew_door_point()) >= target.distance_to(ramp_foot):
		return false
	if gun_of(unit) >= 0:
		leave_gun(unit)
	_door_boarders.erase(unit)
	free_seat(unit)
	# La soute n'est pas dans le maillage de navigation (et l'allée est
	# encombrée) : posé au seuil, comme à une place ou à un poste.
	unit.stop()
	var inside := _door_inside()
	unit.global_position = inside
	var out := crew_door_point()
	unit.rotation.y = atan2(-(out.x - inside.x), -(out.z - inside.z))
	return unit.step_up(out, func() -> void: unit.move_to(target, run))


## Seuil de la porte d'équipage, dans la soute (monde).
func _door_inside() -> Vector3:
	return to_global(model.attitude() * (model.crew_door_entry()[1] * frame_scale))


## Opérateurs en route vers la porte d'équipage : arrivés au marchepied, ils
## montent dans la soute ; ceux qui ont reçu un autre ordre sont oubliés.
func _check_door_boarders() -> void:
	for unit: Commando in _door_boarders.keys():
		if not is_instance_valid(unit) or unit.is_dead or not crew_door_open():
			_door_boarders.erase(unit)
			continue
		if not unit.is_idle():
			continue
		_door_boarders.erase(unit)
		var point := crew_door_point()
		if Vector2(unit.global_position.x - point.x, unit.global_position.z - point.z).length() > DOOR_REACH:
			continue
		unit.step_up(to_global(model.crew_door_entry()[1] * frame_scale))


## Raison pour laquelle on ne peut pas commander une passe de tir (vide :
## c'est possible).
func fire_pass_problem() -> String:
	if model.fire_passes <= 0:
		return "pas d'armement d'appui"
	if passes_left <= 0:
		return "munitions épuisées : se poser %d s pour réarmer" % int(REARM_TIME)
	return fly_problem()


## Passe d'appui feu sur `target` (canonnière) : recule face à la cible,
## pique vers elle en tirant roquettes et canons de 30 mm (obus qui
## remontent l'axe jusqu'à la cible), cesse le feu à `PASS_CEASE`, dégage
## en montant et revient en stationnaire à son point de départ. Les
## explosions blessent aussi les opérateurs trop près.
func fire_pass(target: Vector3) -> bool:
	if fire_pass_problem() != "":
		return false
	var flat := target - global_position
	flat.y = 0.0
	if flat.length() < 1.0:
		flat = -global_basis.z
	var dir := flat.normalized()
	var yaw := atan2(-dir.x, -dir.z)
	var home := global_position
	var floor_y := _surface_below(target, Vector3(target.x, ground_y, target.z)).y
	var start := Vector3(target.x, floor_y + PASS_START_HEIGHT, target.z) - dir * PASS_RUN_IN
	var stop := Vector3(target.x, floor_y + PASS_END_HEIGHT, target.z) - dir * PASS_CEASE
	# Axe du piqué relevé pour passer les obstacles (toits, relief) avec une
	# marge ; mise en place et retour à une hauteur de transit qui les passe.
	var lift := 0.0
	for k in PASS_PROBES + 1:
		var on := start.lerp(stop + dir * 20.0, float(k) / PASS_PROBES)
		var ground := _surface_below(Vector3(on.x, global_position.y + 200.0, on.z), Vector3(on.x, floor_y, on.z)).y
		lift = maxf(lift, ground + PASS_CLEARANCE - on.y)
	start.y += lift
	stop.y += lift
	passes_left -= 1
	is_moving = true
	is_airborne = false
	if _rope:
		_rope.queue_free()
		_rope = null
	leave_gun()
	_carry(passengers())
	_noise_left = 0.0
	_flight = create_tween()
	var turn := wrapf(yaw - global_rotation.y, -PI, PI)
	_flight.tween_property(self, "global_rotation:y", global_rotation.y + turn, maxf(absf(turn) * TURN_TIME, 0.3)).set_trans(Tween.TRANS_SINE)
	# Mise en place, face à la cible (au-dessus des obstacles s'il le faut).
	_transit(home, start)
	# Piqué en tirant.
	var run := start.distance_to(stop) / PASS_SPEED
	var fire := {"rockets": 0, "round": 0.0, "side": 0}
	_flight.tween_callback(func() -> void:
		model.upset = Vector2(-PASS_DIVE, 0.0)
		EventBus.noise_emitted.emit(target, PASS_NOISE, &"gunshot")
		_scatter_guards(target, dir, start))
	_flight.tween_method(func(s: float) -> void:
		global_position = start.lerp(stop, s)
		_fire_on(target, dir, s * run, run, fire), 0.0, 1.0, run)
	# Dégagement : ressource en montant, demi-tour, retour au stationnaire.
	_flight.tween_callback(func() -> void: model.upset = Vector2(PASS_PULL_UP, 0.0))
	var away := stop + dir * 20.0 + Vector3.UP * 15.0
	_flight.tween_property(self, "global_position", away, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_flight.tween_callback(func() -> void: model.upset = Vector2.ZERO)
	_flight.tween_property(self, "global_rotation:y", yaw + PI, PI * TURN_TIME * 0.5).set_trans(Tween.TRANS_SINE)
	_transit(away, home)
	_flight.tween_callback(func() -> void:
		ground_y = _surface_below(home, Vector3(home.x, ground_y, home.z)).y
		hover_height = home.y - ground_y
		_arrived(true))
	return true


## Trajet de `from` à `to` dans `_flight` : droit s'il passe les obstacles
## avec `PASS_CLEARANCE` de marge, sinon par une hauteur qui les passe
## (montée, traversée, descente).
func _transit(from: Vector3, to: Vector3) -> void:
	var speed := FLY_SPEED * 1.6
	var line := _line(from, to)
	var over := maxf(from.y, to.y)
	var clear := true
	for k in line.size():
		var ground := _surface_below(Vector3(line[k].x, global_position.y + 200.0, line[k].z), Vector3(line[k].x, ground_y, line[k].z)).y
		# Près des bouts, l'appareil décolle ou se pose : pas d'exigence.
		var u := float(k) / (line.size() - 1)
		if u > 0.1 and u < 0.9 and ground + PASS_CLEARANCE > line[k].y:
			clear = false
		over = maxf(over, ground + PASS_CLEARANCE)
	if clear:
		_flight.tween_property(self, "global_position", to, maxf(from.distance_to(to) / speed, 2.0)).set_trans(Tween.TRANS_SINE)
		return
	var up := Vector3(from.x, over, from.z)
	var across := Vector3(to.x, over, to.z)
	_flight.tween_property(self, "global_position", up, maxf((over - from.y) / CLIMB_SPEED / 4.0, 1.5)).set_trans(Tween.TRANS_SINE)
	_flight.tween_property(self, "global_position", across, maxf(up.distance_to(across) / speed, 2.0)).set_trans(Tween.TRANS_SINE)
	_flight.tween_property(self, "global_position", to, maxf((over - to.y) / CLIMB_SPEED / 4.0, 1.5)).set_trans(Tween.TRANS_SINE)


## Points régulièrement espacés de `from` à `to` (sondes du relief).
static func _line(from: Vector3, to: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	for k in PASS_PROBES + 1:
		points.append(from.lerp(to, float(k) / PASS_PROBES))
	return points


## Canonnière posée, rotors arrêtés ou non : réarmée au bout de
## `REARM_TIME` s au sol (les passes d'appui feu reviennent).
func _update_rearm(delta: float) -> void:
	if model.fire_passes <= 0 or passes_left >= model.fire_passes:
		return
	if is_in_air() or is_moving or is_disabled or is_destroyed or is_away:
		_rearm_left = REARM_TIME
		return
	_rearm_left -= delta
	if _rearm_left <= 0.0:
		_rearm_left = REARM_TIME
		passes_left = model.fire_passes
		Sfx.play_at(&"reload", global_position + Vector3.UP, 0.0)
		for unit in passengers():
			unit.flash_message("Canonnière réarmée : %d passes d'appui feu" % passes_left)


## Tir pendant le piqué, à l'instant `t` de `run` secondes : roquettes en
## salve régulière sur la première moitié, obus de 30 mm à cadence fixe
## tout du long, impacts qui remontent l'axe jusqu'à la cible.
func _fire_on(target: Vector3, dir: Vector3, t: float, run: float, fire: Dictionary) -> void:
	var parent := get_parent()
	var points := model.fire_points()
	var rockets: Array = points["rockets"]
	var cannons: Array = points["cannons"]
	var due := mini(PASS_ROCKETS, int(t / (run * 0.5) * PASS_ROCKETS) + 1)
	while (fire["rockets"] as int) < due:
		var index: int = fire["rockets"]
		fire["rockets"] = index + 1
		var from := model.to_global(rockets[index % rockets.size()])
		var aim := target + Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * PASS_ROCKET_SPREAD
		Rocket.launch(parent, from, aim, body_rids(), 4.0, 120.0, false)
	while (fire["round"] as float) <= t:
		fire["round"] = (fire["round"] as float) + PASS_ROUND_INTERVAL
		var side: int = fire["side"]
		fire["side"] = 1 - side
		var muzzle := model.to_global(cannons[side % cannons.size()])
		# Obus : la gerbe part en deçà de la cible et remonte jusqu'à elle.
		var walk := (1.0 - clampf(t / run, 0.0, 1.0)) * 18.0
		var aim := target - dir * walk + Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * PASS_ROUND_SPREAD
		var hit := _surface_below(aim + Vector3.UP * 20.0, aim)
		ShotImpact.burst(parent, muzzle, -global_basis.z, Color(1.0, 0.75, 0.3), 6, 4.0)
		Sfx.play_at(&"shot", muzzle, 0.0)
		# Obus en vol : un sur deux est traçant (trait fin le jour, épais et
		# éclatant la nuit) ; il éclate à l'arrivée.
		var burst := func() -> void:
			if is_instance_valid(parent):
				Explosion.detonate(parent, hit, PASS_ROUND_RADIUS, PASS_ROUND_DAMAGE, 0.0)
		var night := LevelRoot.is_night(self)
		if side == 0:
			Tracer.fly(parent, muzzle, hit, PASS_ROUND_SPEED, PASS_TRACER_NIGHT if night else PASS_TRACER_DAY,
				8.0 if night else 4.0, 0.2 if night else 0.08, burst)
		else:
			get_tree().create_timer(muzzle.distance_to(hit) / PASS_ROUND_SPEED, false).timeout.connect(burst)


## Début du piqué : les gardes dans l'axe de la gerbe (de la marche des
## obus jusqu'au-delà de la cible) l'entendent venir et courent se mettre à
## couvert sur le côté, chacun après un temps de réaction.
func _scatter_guards(target: Vector3, dir: Vector3, from: Vector3) -> void:
	var map := get_world_3d().navigation_map
	var near := target - dir * 22.0
	var far := target + dir * 8.0
	for node in get_tree().get_nodes_in_group(Enemy.ALL_GROUP):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead:
			continue
		var at := enemy.global_position
		var flat := Vector3(at.x, near.y, at.z)
		var along := clampf((flat - near).dot(dir), 0.0, near.distance_to(far))
		var across := flat - (near + dir * along)
		if across.length() > PASS_DANGER_WIDTH:
			continue
		var side := across.normalized() if across.length() > 0.5 else dir.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
		var refuge := at + side * (PASS_DANGER_WIDTH + 4.0 - across.length())
		refuge = NavigationServer3D.map_get_closest_point(map, refuge)
		get_tree().create_timer(randf_range(1.0, 4.0), false).timeout.connect(func() -> void:
			if is_instance_valid(enemy):
				enemy.take_cover(refuge, from, PASS_COVER_TIME))


## Collisions (coque, plancher, rampe) dans l'assiette du modèle : posé en
## dévers ou en épave couchée, on marche sur le plancher incliné.
func _tilt_shapes() -> void:
	var attitude := model.attitude()
	if attitude.is_equal_approx(_shape_attitude):
		return
	_shape_attitude = attitude
	for shape: CollisionShape3D in _shape_base:
		if is_instance_valid(shape):
			shape.transform = attitude * (_shape_base[shape] as Transform3D)
	if _ramp_shape:
		_ramp_shape.transform = attitude * _ramp_transform(is_ramp_closed)
		_place_rails()

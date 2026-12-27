class_name Commando
extends Unit
## Unité contrôlable par le joueur : déplacement par navigation et postures.
## Ce qu'elle fait est décrit par deux actions (`CommandoAction`) : l'ordre
## en cours (`_order` : se déplacer, attaquer, s'approcher pour grimper,
## frapper ou lancer, tenir une caisse) et le geste en cours (`_gesture` :
## frappe, lancer, pose de charge, soins, ramassage, parade, recul), qui passe
## avant l'ordre. Voir `scripts/units/actions/`.

signal selected_changed(is_selected: bool)
signal sling_changed(slung: bool)
## Arme en main changée (secondaire ou principale).
signal weapon_changed(secondary: bool)
## Bouclier levé ou baissé (choix du joueur).
signal shield_changed(raised: bool)
## Évacué par le convertible (blessé) : il quitte la mission, sauvé.
signal evacuated

## Corps à corps : couteau (tue), assommer, balayage (assomme moins
## longtemps), projection (au sol par-dessus la hanche, puis assommé).
enum MeleeKind { KNIFE, KNOCKOUT, SWEEP, THROW, DISARM, HOSTAGE, HATCHET, TIE, DISGUISE }

const MASK_OCCLUDERS := 0b10
## Précision gardée en tirant à travers un nuage de fumigène.
const SMOKE_AIM_FACTOR := 0.3
## Blessé (évacuable) sous cette part de sa santé.
const WOUNDED_SHARE := 0.6
## Distance (m) au corps d'un officier pour lui prendre ses documents.
const DOCUMENTS_REACH := 1.4
## Tir depuis un convertible en vol : portée minimale d'un fusil de précision,
## hauteur qui double la portée (m), bonus maximal.
const MARKSMAN_RANGE := 20.0
const AIR_RANGE_HEIGHT := 30.0
const AIR_RANGE_MAX := 1.6
## Indicatif affiché au-dessus de la tête : couleur, couleur une fois
## sélectionné, et hauteur selon la posture (debout, accroupi, rampé).
const CALLSIGN_COLOR := Color(0.85, 0.92, 1.0, 0.85)
const CALLSIGN_SELECTED := Color(1.0, 0.85, 0.4, 1.0)
const CALLSIGN_HEIGHTS: Array[float] = [2.05, 1.55, 0.85]
## Raison pour laquelle l'opérateur ne tire pas ou ne lance pas, affichée
## sous son indicatif (`report_hint` pendant un ordre, `flash_hint` pour un
## ordre refusé).
enum Hint { NONE, OUT_OF_RANGE, OBSTACLE, NO_AMMO, NO_KNIFE, NO_GRENADE, NO_SMOKE, NO_GRAPNEL, MESSAGE, NO_STUN, TOO_CLOSE }
const HINT_TEXTS: Dictionary = {
	Hint.OUT_OF_RANGE: "Hors de portée",
	Hint.OBSTACLE: "Obstacle : pas de ligne de tir",
	Hint.NO_AMMO: "À sec",
	Hint.NO_KNIFE: "Plus de couteau",
	Hint.NO_GRENADE: "Plus de grenade",
	Hint.NO_SMOKE: "Plus de fumigène",
	Hint.NO_STUN: "Plus de grenade assourdissante",
	Hint.TOO_CLOSE: "Trop près : l'obus ne s'armerait pas",
	Hint.NO_GRAPNEL: "Pas de grappin (à équiper : écran Opérateurs)",
	# Texte libre (`flash_message`).
	Hint.MESSAGE: "",
}
const HINT_COLOR := Color(1.0, 0.62, 0.3)
## Lance-grenades M320 : portée (m), distance d'armement de l'obus (m),
## temps pour épauler (s), rayon du bruit du départ (m).
const LAUNCHER_RANGE := 35.0
const LAUNCHER_MIN_RANGE := 6.0
const LAUNCHER_AIM_TIME := 0.8
const LAUNCHER_NOISE := 18.0
## Lampe de l'arme de poing, la nuit : vue de loin (m) ; éblouit un garde
## proche (m) dans l'axe (rad) pendant (s), pas plus d'une fois par (s).
const LAMP_SIGHT := 30.0
const LAMP_DAZZLE_RANGE := 8.0
const LAMP_DAZZLE_ANGLE := 0.3
const LAMP_DAZZLE_TIME := 1.5
const LAMP_DAZZLE_COOLDOWN := 8.0
## Taser : portée (m), temps de visée (s), chance de toucher au-delà de
## `TASER_SURE_RANGE` (m), durée de l'inconscience (s), bruit (m).
const TASER_RANGE := 5.0
const TASER_AIM_TIME := 0.5
const TASER_SURE_RANGE := 2.5
const TASER_FAR_CHANCE := 0.75
const TASER_KNOCKOUT := 25.0
const TASER_NOISE := 5.0
## Types d'obus de 40 mm (nom du compteur) et message quand il n'en reste plus.
const SHELL_EXPLOSIVE := &"launcher_grenades"
const SHELL_SMOKE := &"launcher_smoke"
const SHELL_GAS := &"launcher_gas"
const SHELLS: Dictionary = {
	SHELL_EXPLOSIVE: "Plus d'obus explosif de 40 mm",
	SHELL_SMOKE: "Plus d'obus fumigène de 40 mm",
	SHELL_GAS: "Plus d'obus lacrymogène de 40 mm",
}
## Durée d'affichage d'un refus.
const FLASH_TIME := 1.6
## Distance (entre centres) à partir de laquelle une attaque au corps à corps est possible.
const MELEE_RANGE := 1.3
## Instant de l'attaque (0 à 1) où le coup porte.
const STRIKE_HIT_TIME := 0.45
## Marge tolérée si la cible s'éloigne pendant l'élan.
const STRIKE_REACH_MARGIN := 0.4
## Évitement : en dessous de cette part de la vitesse voulue, l'unité est
## considérée comme bloquée et fait un pas de côté.
const BLOCKED_RATIO := 0.4
const SIDESTEP_RATIO := 0.7
## Part de la vitesse au sol utilisée pour marcher d'une caisse à l'autre.
const CRATE_WALK_RATIO := 0.6
# Avancée et élévation du corps pendant l'escalade, par paires (instant,
# fraction du trajet), calées sur les images clés de `SoldierModel`.
const CLIMB_UP_FORWARD: Array[float] = [0, 0, 0.12, 0.069, 0.26, 0.194, 0.45, 0.312, 0.54, 0.3, 0.62, 0.344, 0.72, 0.5, 0.84, 0.75, 1, 1]
const CLIMB_UP_HEIGHT: Array[float] = [0, 0, 0.12, 0, 0.26, 0.06, 0.45, 0.438, 0.54, 0.709, 0.62, 0.674, 0.72, 0.938, 0.84, 1, 1, 1]
const CLIMB_DOWN_FORWARD: Array[float] = [0, 0, 0.25, 0.3, 0.35, 0.529, 0.45, 0.688, 0.6, 0.85, 0.74, 1, 1, 1]
const CLIMB_DOWN_HEIGHT: Array[float] = [0, 0, 0.25, 0, 0.35, 0.006, 0.45, 0.338, 0.6, 0.668, 0.74, 1, 1, 1]
## Au-delà de ce dénivelé (m), on descend en sautant (`SoldierModel.JUMP_*`).
const JUMP_MIN_DROP := 1.5
## Saut : pas jusqu'au bord, impulsion (part du trajet horizontal, hauteur
## négative = au-dessus du départ), puis vol de JUMP_TAKEOFF à JUMP_LANDING,
## parabole en hauteur (chute accélérée), droite à l'horizontale.
const JUMP_PREP_FORWARD: Array[float] = [0, 0, 0.18, 0.26, 0.26, 0.35]
const JUMP_PREP_HEIGHT: Array[float] = [0, 0, 0.18, 0, 0.26, -0.04]
const JUMP_TAKEOFF := 0.26
const JUMP_LANDING := 0.62
## Vitesse verticale d'impulsion (en part du dénivelé, vers le haut).
const JUMP_LIFT := 0.1
## Bouclier levé : part de la vitesse de marche (on ne court pas avec).
const SHIELD_SPEED := 0.7
## Parade au choix du joueur (touche de parade) : un coup qui porte dans les
## `PARRY_WINDOW` secondes qui suivent l'appui est paré ; on ne peut
## rappuyer qu'après `PARRY_COOLDOWN` secondes (pas de parade permanente).
## Bouclier humain : part de la vitesse de marche, et message quand une
## action demande les deux mains.
const HOSTAGE_SPEED := 0.45
const HOSTAGE_BUSY := "Bouclier humain : relâchez d'abord l'otage"
## Porteur d'un corps : vitesse (part de la marche), message des actions
## refusées, hauteur (m) des épaules où repose le corps.
const CARRY_SPEED := 0.6
const CARRY_BUSY := "Mains prises : déposer d'abord le corps"
const SWIM_BUSY := "À la nage : arme inutilisable"
const SHORE_BUSY := "Sur la berge : il sort son arme du sac étanche"
const DIVE_APNEA := "Apnée : des bulles en surface"
const BUBBLES_SEEN := "Bulles repérées"
## Bulles d'un plongeur sans recycleur : distance (m) à laquelle un garde
## qui regarde par là les remarque, temps qu'il lui faut (s), délai avant
## qu'il s'y laisse reprendre (s).
const BUBBLE_SIGHT := 10.0
const BUBBLE_TIME := 1.5
const BUBBLE_COOLDOWN := 8.0
const DIVE_NO_AIR := "Pas assez d'air pour plonger"
const DIVE_OUT_OF_AIR := "Plus d'air : il remonte"
## Réserve d'air en dessous de laquelle on ne replonge pas.
const AIR_TO_DIVE := 0.15
const CARRY_SHOULDER := 1.42
## Portée (m) d'un caillou lancé pour faire diversion.
const PEBBLE_RANGE := 14.0
## Corps à corps à plusieurs : un coéquipier inoccupé à moins de cette
## distance (m) d'un opérateur attaqué vient assommer l'assaillant.
const BACKUP_RANGE := 8.0
const PARRY_WINDOW := 0.45
const PARRY_COOLDOWN := 0.9

## Parade automatique (option) : tirage au sort selon `parry_chance` et
## `dodge_chance`, sans la touche. Posé par `Settings`.
static var auto_parry: bool = false

@export var stats: UnitStats
## Numéro de l'unité dans l'escouade (touches 1 à 7).
@export_range(1, 7) var unit_index: int = 1
@export var display_name: String = "Opérateur"
## Applique en mission la personnalisation de l'opérateur `unit_index` de
## l'équipe (`OperatorRoster`) : indicatif, arme, équipement, apparence.
## L'opérateur entre dans l'eau profonde ou en sort.
signal swimming_changed(swimming: bool)

@export var use_roster: bool = true
## Nageur : il entre en eau profonde (`Water`) et y nage librement. Mis par
## la tenue de nageur (`OperatorProfile.can_swim`) ; une carte peut aussi le
## cocher pour un opérateur sans la tenue (il nage alors sans palmes).
@export var can_swim: bool = false:
	set(value):
		can_swim = value
		if is_node_ready():
			_agent.navigation_layers = 1 | (Water.NAV_LAYER if can_swim else 0)

## Personnalisation appliquée (null : réglages de la scène).
var profile: OperatorProfile
## Endurance (0 à 1), et essoufflé (plus de course).
var stamina: float = 1.0
var winded: bool = false
## En uniforme ennemi (`wear_disguise`), jusqu'à la fin de la mission.
var disguised: bool = false
## Uniforme porté : couleurs et couvre-chef (`Enemy.strip_uniform`).
var _disguise: Dictionary = {}

var is_selected: bool = false
## Couverture de sa cible au dernier tir (mise au point, tests).
var last_cover: Cover
## Cartouches dans le chargeur engagé.
var ammo_in_magazine: int = 0
## Cartouches en réserve.
var ammo_reserve: int = 0
## Couteaux de lancer en main (à ramasser après chaque lancer).
var throwing_knives: int = 0
## Charges explosives fournies par la mission (réglage du niveau), qui
## s'ajoutent à l'équipement choisi.
@export var mission_explosives: int = 0
## Arme principale imposée par la mission (vide : celle de l'opérateur),
## par exemple l'Hécate du tireur d'élite du didacticiel.
@export var mission_primary: StringName = &""
## La mission impose des jumelles de vision nocturne (et le casque qui les
## porte) : cartes de nuit.
@export var mission_nvg: bool = false
## Tenue imposée par la mission (`GearCatalog.CLOTHING`, vide : celle du
## profil), par exemple le costume pour s'infiltrer dans une réception.
@export var mission_clothing: StringName = &""
## Grenades, charges explosives et trousses de soins restantes.
var grenades: int = 0
var smoke_grenades: int = 0
var stun_grenades: int = 0
var hatchets: int = 0
## Lampe de l'arme de poing (HK45) allumée, et gardes déjà éblouis (id
## d'instance : temps avant de pouvoir l'être de nouveau).
var lamp_on: bool = false
var _dazzled: Dictionary = {}
## Obus de 40 mm du lance-grenades M320 : explosifs, fumigènes,
## lacrymogènes (le nom du champ sert de type d'obus, voir `SHELLS`).
var launcher_grenades: int = 0
var launcher_smoke: int = 0
var launcher_gas: int = 0
## Cartouches de Taser restantes.
var tasers: int = 0
## Charges de brouilleur restantes (`use_jammer`).
var jammers: int = 0
## Corps porté sur les épaules (`carry_body`), ou null.
var carried_body: Enemy
var explosives: int = 0
var medkits: int = 0
## Bouclier balistique emporté (0 ou 1).
var shields: int = 0:
	set(value):
		shields = value
		if _model:
			_model.carries_shield = value > 0
		if value > 0:
			add_to_group(&"shield_bearers")
		else:
			remove_from_group(&"shield_bearers")
			set_shield(false)
## Grappin emporté (0 ou 1) ; consommé au lancer (la corde reste en place).
var grapnels: int = 0:
	set(value):
		grapnels = value
		if _model:
			_model.carries_grapnel = value > 0
## Choix du joueur : bouclier levé (arme de poing en main). Il n'est
## effectivement tenu devant soi que pendant les déplacements et le tir
## (`is_shield_up`) ; les autres gestes le passent dans le dos un instant.
var shield_raised: bool = false
## Arme secondaire en main (`stats` est alors celui de l'arme secondaire).
var using_secondary: bool = false
## Obstacle sur lequel l'unité se tient, le cas échéant.
var perched_on: Climbable
## Appareil en vol stationnaire dont l'unité occupe la soute (`Tiltrotor`) :
## elle n'y reçoit que des ordres de tir, et ne tire que porte ouverte.
var airborne_in: Tiltrotor
## Aéroglisseur en route qui l'emporte à pied sur son pont (null sinon) :
## c'est lui qui le déplace ; l'opérateur tire depuis sa place.
var deck_of: Hovercraft
## Véhicule (Sabre) dont l'opérateur occupe une place : il ne marche plus,
## il tire depuis sa place. Descendu, il n'est plus assis.
var riding: Sabre:
	set(value):
		riding = value
		if value == null:
			seated = false
## Évacué (voir `evacuate`) : hors de la mission, ni mort ni perdu.
var is_evacuated: bool = false
## Porte les documents d'un officier (`Enemy.documents`).
var has_documents: bool = false
var _documents_check_left: float = 0.0
## Ennemi tenu en bouclier humain, devant l'opérateur.
var hostage: Enemy

var _running: bool = false
## Se fondre dans la foule (`blend_factor`) : facteur appliqué à la vitesse à
## laquelle un ennemi le repère, en tenue de rigueur ou en une autre tenue
## civile.
const BLEND_MATCH := 0.25
const BLEND_MISMATCH := 0.6
## Repérage en uniforme ennemi (`disguised`), tant qu'il en a l'air
## (`passes_as_guard`) : les soldats le repèrent bien plus lentement.
const BLEND_DISGUISE := 0.3
## Portée du brouilleur de drones (m, en distance réelle, altitude comprise).
const JAMMER_RANGE := 25.0
## Blessé (`is_limping`) : il boite (marche, course, accroupi) et rampe
## moins vite, jusqu'aux soins.
const WOUNDED_SPEED := 0.8
const WOUNDED_CRAWL := 0.6
const LIMP_SHARE := 0.85
## Points de vie au départ d'une mission, au moins (part du maximum), même
## avec une blessure gardée (`OperatorProfile.wound`).
const MIN_START_HEALTH := 0.35
## Endurance (0 à 1) : vidée en `STAMINA_RUN_TIME` s de course, en
## `STAMINA_CARRY_TIME` s à porter un corps ; rendue en
## `STAMINA_RECOVER_TIME` s au pas ou à l'arrêt. À zéro, il ne court plus
## avant d'avoir repris `STAMINA_RESUME`.
const STAMINA_RUN_TIME := 30.0
const STAMINA_CARRY_TIME := 45.0
const STAMINA_RECOVER_TIME := 20.0
const STAMINA_RESUME := 0.35
var _fire_cooldown: float = 0.0
## Image physique à partir de laquelle un nouveau tir direct est permis
## (cadence de l'arme, `SnapShotOrder`).
var snap_ready_frame: int = 0
var _reload_left: float = 0.0
## Ordre en cours et geste en cours (null : aucun).
var _order: CommandoAction
var _gesture: CommandoAction
var _run_noise_left: float = 0.0
## Gué (`Water`) : enfoncement du modèle (m, lissé) et délai du prochain
## bruit de pas dans l'eau.
var _wade: float = 0.0
var _swimming: bool = false
## Dans un gué (le nageur qui sort de l'eau profonde n'y patauge pas).
var _in_ford: bool = false
## Temps (s) pendant lequel il ruisselle encore, sorti de l'eau.
var _drip_left: float = 0.0
## Tenue de nageur (palmes) ; temps qui reste sur la berge, en sortant de
## l'eau, avant d'avoir ressorti son arme (s).
var _diver: bool = false
var _shore_left: float = 0.0
## Plongée : sous la surface ; réserve d'air (1 pleine, 0 vide) ; ombre
## qui montre au joueur où il est.
var _diving: bool = false
var air: float = 1.0
## Bulles d'apnée (`leaves_bubbles`), et temps depuis lequel chaque garde
## les regarde (négatif : il est déjà venu voir).
var _bubbles: CPUParticles3D
var _bubble_watch: Dictionary = {}
var _dive_shadow: MeshInstance3D
var _wade_noise_left: float = 0.0
var _gear_noise_left: float = 0.0
## Réglages des deux armes, et munitions (chargeur, réserve) de celle rangée.
var _primary_stats: UnitStats
var _secondary_stats: UnitStats
var _holstered_ammo := Vector2i.ZERO
## Choix du joueur : arme à la bretelle (mains libres) plutôt qu'en main.
## Un ordre d'attaque ou de rechargement la fait reprendre en main.
var weapon_slung: bool = false:
	set(value):
		if value != weapon_slung:
			weapon_slung = value
			sling_changed.emit(value)
var _hopping: bool = false
## Vrai pendant une escalade (attente de la bretelle comprise).
var _climbing: bool = false
var _vertical_velocity: float = 0.0
var _last_health: float = INF
var _wants_to_move: bool = false
var _desired_velocity: Vector3
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
## Suivi de chemin sur terrain inégal (points bloqués, marches basses).
var _walker := PathWalker.new()
## Franchissement d'échelle ou de muret en cours.
var _traversal: LinkTraversal
## Raison affichée : signalée à chaque image par l'ordre en cours, ou
## brièvement après un refus.
var _hint: Hint = Hint.NONE
var _hint_frame: int = -100
var _flash: Hint = Hint.NONE
var _flash_text: String = ""
var _flash_left: float = 0.0
## Parade demandée : temps restant de la fenêtre, et avant de pouvoir rappuyer.
var _parry_left: float = 0.0
var _parry_cooldown: float = 0.0
var _hint_label: Label3D

@onready var _agent: NavigationAgent3D = $NavigationAgent3D
@onready var _ring: MeshInstance3D = $SelectionRing


func _ready() -> void:
	if use_roster:
		_apply_profile(_mission_profile(OperatorRoster.current().profile(unit_index)))
	health.reset(stats.max_health)
	# Blessure gardée de la mission précédente.
	if use_roster and profile and profile.wound > 0.0:
		health.health = maxf(stats.max_health - profile.wound, stats.max_health * MIN_START_HEALTH)
		health.health_changed.emit(health.health, health.max_health)
	EventBus.mission_ended.connect(_record_wound)
	_last_health = health.health
	ammo_in_magazine = stats.magazine_size
	ammo_reserve = stats.reserve_ammo
	throwing_knives = stats.throwing_knives
	grenades = stats.grenades
	smoke_grenades = stats.smoke_grenades
	stun_grenades = stats.stun_grenades
	launcher_grenades = stats.launcher_grenades
	launcher_smoke = stats.launcher_smoke
	launcher_gas = stats.launcher_gas
	tasers = stats.tasers
	jammers = stats.jammers
	hatchets = stats.hatchets
	# Charges fournies par la mission, en plus de l'équipement choisi.
	explosives = stats.explosives + mission_explosives
	medkits = stats.medkits
	shields = stats.shields
	grapnels = stats.grapnels
	_primary_stats = stats
	if _secondary_stats:
		_holstered_ammo = Vector2i(_secondary_stats.magazine_size, _secondary_stats.reserve_ammo)
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	_agent.velocity_computed.connect(_apply_velocity)
	can_swim = can_swim
	_traversal = LinkTraversal.new(self, _model)
	_agent.link_reached.connect(_on_link_reached)
	_build_callsign()


## Petit texte de l'indicatif au-dessus de l'opérateur, toujours visible
## (même derrière un mur) et tourné vers la caméra.
func _build_callsign() -> void:
	var label := Label3D.new()
	label.name = "Callsign"
	label.text = display_name
	# Taille fixe à l'écran : lisible quel que soit le zoom.
	label.fixed_size = true
	label.font_size = 28
	label.outline_size = 8
	label.pixel_size = 0.0012
	label.outline_modulate = Color(0.0, 0.0, 0.0, 0.8)
	label.modulate = CALLSIGN_COLOR
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.shaded = false
	label.render_priority = 1
	label.position.y = CALLSIGN_HEIGHTS[posture]
	add_child(label)
	_hint_label = label.duplicate() as Label3D
	_hint_label.name = "Hint"
	_hint_label.text = ""
	_hint_label.modulate = HINT_COLOR
	_hint_label.font_size = 24
	# Sous l'indicatif, à l'écran (taille fixe) : décalé vers le bas de la vue.
	_hint_label.offset = Vector2(0, -34)
	_hint_label.visible = false
	add_child(_hint_label)
	posture_changed.connect(func(new_posture: SoldierModel.Posture) -> void:
		var tween := label.create_tween().set_parallel(true)
		tween.tween_property(label, "position:y", CALLSIGN_HEIGHTS[new_posture], 0.25)
		tween.tween_property(_hint_label, "position:y", CALLSIGN_HEIGHTS[new_posture], 0.25))
	selected_changed.connect(func(value: bool) -> void:
		label.modulate = CALLSIGN_SELECTED if value else CALLSIGN_COLOR)


## Entrée d'un lien de navigation : échelle ou muret à franchir.
func _on_link_reached(details: Dictionary) -> void:
	var link := details.get("owner") as TraversalLink
	if link and not is_dead:
		_traversal.begin(link, details["link_entry_position"], details["link_exit_position"])


## Jumelles de vision nocturne abaissées devant les yeux (`NightVision`)
## ou relevées sur le casque.
func set_nvg_lowered(lowered: bool) -> void:
	_model.nvg_lowered = lowered


## Vrai si l'unité marche ou court vers une destination (ordre de
## déplacement en cours).
func is_walking() -> bool:
	return not is_dead and _order is MoveOrder


## Vrai si l'unité est en pleine course, quel qu'en soit le but (point au
## sol, caisse, ennemi, véhicule…).
func is_running() -> bool:
	return not is_dead and _order != null and _running and _wants_to_move and posture == SoldierModel.Posture.STANDING


## Vrai si l'unité vivante n'a aucun ordre en cours (ni déplacement, ni
## action).
func is_idle() -> bool:
	return not is_dead and _order == null and not _hopping


## Vrai pendant le franchissement d'une échelle ou d'un muret.
func is_traversing() -> bool:
	return _traversal != null and _traversal.active


## Indicatif, réglages des armes, équipement, charge portée, spécialité et
## apparence de `operator` (l'unité garde ses réglages si null).
func _apply_profile(operator: OperatorProfile) -> void:
	if operator == null:
		return
	profile = operator
	display_name = operator.callsign
	var base := stats
	stats = _equip(GearCatalog.apply_weapon(base, operator.primary), operator)
	var sidearm := GearCatalog.secondary_stats(base, operator.secondary)
	_secondary_stats = _equip(sidearm, operator) if sidearm else null
	_model.outfit = operator
	# Tenue de nageur (sans gilet ni sac) : eau profonde, palmes.
	_diver = operator.can_swim()
	if _diver:
		can_swim = true
	# Visage : grimace en courant, selon le palier de charge.
	var tier := GearCatalog.load_tier(GearCatalog.load_of(operator))
	_model.burden = float(GearCatalog.LOAD_TIERS.find(tier)) / float(GearCatalog.LOAD_TIERS.size() - 1)


## Facteur (1 : aucun effet) appliqué à la vitesse à laquelle un ennemi le
## repère : en tenue civile, sur une mission qui a une tenue de rigueur
## (`LevelRoot.dress_code`), il se fond dans la foule tant qu'il en a l'air
## (`looks_civilian`) ; mieux encore dans la tenue de l'occasion.
func blend_factor() -> float:
	if disguised:
		return BLEND_DISGUISE if passes_as_guard() else 1.0
	var code := LevelRoot.dress_code_of(self)
	if code.is_empty() or not looks_civilian():
		return 1.0
	return BLEND_MATCH if code == _model.outfit.clothing else BLEND_MISMATCH


## Vrai s'il passe pour un garde, en uniforme ennemi : debout, au pas, sans
## viser, sans corps ni otage, à pied, bouclier baissé.
func passes_as_guard() -> bool:
	if not disguised or is_dead or posture != SoldierModel.Posture.STANDING or _running:
		return false
	if carried_body or hostage or riding or airborne_in or shield_raised:
		return false
	return not _model.aiming


## Revêt l'uniforme `look` d'un garde (`Enemy.strip_uniform`) : le modèle
## en prend les couleurs et le couvre-chef, sans cagoule, peinture, sac ni
## jumelles en vue. Le profil de l'opérateur ne change pas.
func wear_disguise(look: Dictionary) -> void:
	if look.is_empty():
		return
	disguised = true
	_disguise = look
	var dress := (profile.duplicate() if profile else OperatorProfile.new()) as OperatorProfile
	dress.clothing = &"uniform"
	dress.camo = &""
	dress.pants_camo = &"="
	dress.vest_camo = &""
	dress.headwear_camo = &""
	dress.top_color = look["uniform"]
	dress.pants_color = look["uniform"]
	dress.vest_color = look["gear"]
	dress.headwear = look["headwear"]
	dress.headwear_color = look["headwear_color"]
	dress.face_paint = &"none"
	for accessory: StringName in [&"balaclava", &"nvg", &"headset", &"backpack", &"knee_pads", &"sunglasses"]:
		dress.set(accessory, false)
	_model.outfit = dress


## Vrai s'il passe pour un civil : tenue civile sans rien de militaire en vue,
## mains libres (arme principale cachée sous la veste, pistolet à l'étui),
## debout, au pas, sans corps ni otage, à pied.
func looks_civilian() -> bool:
	var look := _model.outfit
	if look == null or not look.is_civilian() or is_dead:
		return false
	if look.headwear == &"helmet" or look.camo != &"" or look.face_paint != &"none":
		return false
	for key: StringName in GearCatalog.MILITARY_GEAR:
		if look.get(key):
			return false
	if posture != SoldierModel.Posture.STANDING or _running:
		return false
	if carried_body or hostage or riding or airborne_in or using_secondary:
		return false
	return _model.conceals_primary() and _model.is_weapon_slung()


## Copie de `operator` armée de `mission_primary` et équipée de JVN
## (`mission_nvg`), si la mission l'impose (le profil de l'équipe n'est pas
## modifié).
func _mission_profile(operator: OperatorProfile) -> OperatorProfile:
	if operator == null:
		return operator
	var weapon := mission_primary != &"" and GearCatalog.PRIMARY.has(mission_primary)
	var dress := GearCatalog.CLOTHING.has(mission_clothing) and mission_clothing != operator.clothing
	if not weapon and not dress and not (mission_nvg and not operator.wears_nvg()):
		return operator
	var armed := operator.duplicate() as OperatorProfile
	if dress:
		armed.set_clothing(mission_clothing)
	if weapon:
		armed.primary = mission_primary
	if mission_nvg:
		armed.nvg = true
		armed.headwear = &"helmet"
	return armed


## Complète les réglages d'une arme avec l'équipement, la charge et la
## spécialité de `operator`.
func _equip(weapon: UnitStats, operator: OperatorProfile) -> UnitStats:
	weapon.throwing_knives = operator.throwing_knives
	weapon.grenades = operator.grenades
	weapon.smoke_grenades = operator.smoke_grenades
	weapon.stun_grenades = operator.stun_grenades
	weapon.launcher_grenades = operator.launcher_grenades
	weapon.launcher_smoke = operator.launcher_smoke
	weapon.launcher_gas = operator.launcher_gas
	weapon.tasers = operator.taser
	weapon.jammers = operator.jammer
	weapon.hatchets = operator.hatchet
	weapon.explosives = operator.explosives
	weapon.medkits = operator.medkit
	weapon.shields = operator.shield
	weapon.grapnels = operator.grapnel
	GearCatalog.apply_load_and_specialty(weapon, GearCatalog.load_of(operator), operator.specialty)
	# Tenue de nageur : le sac étanche ne prend que la moitié de la réserve.
	if operator.is_diver():
		weapon.reserve_ammo = ceili(weapon.reserve_ammo * GearCatalog.SWIM_RESERVE)
	return weapon


func _exit_tree() -> void:
	# Une unité retirée de la scène (changement de niveau…) quitte la sélection.
	SelectionManager.remove(self)


func _physics_process(delta: float) -> void:
	# Mains libres pour grimper, jouer du couteau, lancer, poser une charge,
	# soigner ou tenir une caisse : arme à la bretelle. Pour assommer, l'arme
	# reste comme le joueur l'a choisie (crosse ou mains nues).
	var hands_free := (_order != null and _order.hands_free()) or (_gesture != null and _gesture.hands_free())
	_model.weapon_slung = not is_dead and (weapon_slung or _climbing or hands_free or is_traversing() or _swimming or _shore_left > 0.0)
	_model.swimming = _swimming and not is_dead
	if not _swimming and not _in_ford:
		_drip_left = maxf(_drip_left - delta, 0.0)
	_model.hand_work = SoldierModel.HandWork.PLANT if _gesture is PlantGesture \
			else SoldierModel.HandWork.HEAL if _gesture is HealGesture else SoldierModel.HandWork.NONE
	_model.self_care = _gesture is HealGesture and (_gesture as HealGesture).patient == self
	_update_reload(delta)
	_update_documents(delta)
	_model.aiming = not is_dead and ((_order is AttackOrder and (_order as AttackOrder).is_aiming()) or (_order is FireAtOrder and (_order as FireAtOrder).is_aiming()) \
			or (_order is LauncherOrder and (_order as LauncherOrder).is_aiming()) or (_order is TaserOrder and (_order as TaserOrder).is_aiming()))
	_update_lamp(delta)
	_model.look_target = _look_point()
	_model.shield_raised = is_shield_up()
	_model.hostage_hold = hostage != null
	_model.carrying = carried_body != null
	if carried_body:
		_model.weapon_slung = true
		if posture != SoldierModel.Posture.STANDING:
			posture = SoldierModel.Posture.STANDING
		_place_carried_body()
	if is_instance_valid(deck_of):
		_deck_tick(delta)
		return
	if not is_dead and _traversal.update(delta):
		return
	if _hopping:
		return
	if is_handling_crate() and not is_dead:
		_run(_order, delta)
		return
	var horizontal := Vector3.ZERO
	if is_dead:
		pass
	elif _gesture:
		horizontal = _run(_gesture, delta)
	elif _order:
		horizontal = _run(_order, delta)

	# Se coucher ou se relever immobilise l'unité un instant.
	if _model.is_changing_posture():
		horizontal = Vector3.ZERO
	_vertical_velocity = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	_wants_to_move = horizontal != Vector3.ZERO
	_desired_velocity = horizontal
	_update_gear_noise(delta)
	_hold_hostage()
	# Une unité à l'arrêt est prioritaire : ce sont les autres qui la contournent.
	_agent.avoidance_priority = 0.5 if _wants_to_move else 1.0
	if _agent.avoidance_enabled:
		# L'évitement renvoie une vitesse corrigée via `velocity_computed`.
		_agent.velocity = horizontal
	else:
		_apply_velocity(horizontal)


## Sur le pont d'un aéroglisseur en route : ni physique ni navigation
## (l'engin le déplace), seulement ses ordres de tir et ses gestes.
func _deck_tick(delta: float) -> void:
	velocity = Vector3.ZERO
	_wants_to_move = false
	if not is_dead:
		if _gesture:
			_run(_gesture, delta)
		elif _order:
			_run(_order, delta)
	_model.posture = posture
	_model.move_ratio = deck_of.deck_speed(self) / stats.walk_speed
	_model.limp = 1.0 if is_limping() else 0.0


## Vrai s'il tire par-dessus le pavois de l'aéroglisseur qui l'emporte :
## debout, au bord. La coque ne l'abrite plus et ne gêne plus son tir.
func fires_over_rail() -> bool:
	return is_instance_valid(deck_of) and posture == SoldierModel.Posture.STANDING and deck_of.at_rail(self)


func sight_exclusions() -> Array[RID]:
	return deck_of.body_rids() if fires_over_rail() else super()


## Avance `action` d'une image ; une fois terminée, elle laisse la place à
## sa suite éventuelle. Renvoie la vitesse horizontale voulue.
func _run(action: CommandoAction, delta: float) -> Vector3:
	var horizontal := action.update(delta)
	if action.done:
		if action == _gesture:
			_gesture = null
		elif action == _order:
			_order = null
		if action.next:
			_start(action.next)
	return horizontal


## Fait de `action` l'ordre ou le geste en cours.
func _start(action: CommandoAction) -> void:
	if action.gesture:
		if _gesture:
			_gesture.cancel()
		_gesture = action
	else:
		_set_order(action)
		return
	action.start()


## Remplace l'ordre en cours par `order` (null : aucun). Un geste
## interruptible (pose de charge, soins) est annulé ; les autres vont à leur
## terme, puis l'ordre commence.
func _set_order(order: CommandoAction) -> void:
	# En vol : pas de déplacement (ni corps à corps, porte, caisse…), seulement
	# le tir depuis la soute.
	if airborne_in and order != null and not (order is AttackOrder or order is FireAtOrder or order is LauncherOrder):
		flash_message("En vol : tir seulement")
		return
	if riding and order != null and not (order is AttackOrder or order is FireAtOrder or order is LauncherOrder):
		flash_message("À bord : tir seulement")
		return
	if is_instance_valid(deck_of) and order != null and not (order is AttackOrder or order is FireAtOrder or order is LauncherOrder):
		flash_message("En route : déplacement et tir seulement")
		return
	if _order and _order != order:
		_order.cancel()
	_order = order
	if _gesture and _gesture.interruptible:
		_gesture.cancel()
		_gesture = null
	if order:
		order.start()


## Abandonne toutes les actions (mort de l'unité).
func _cancel_actions() -> void:
	if _gesture:
		_gesture.cancel()
		_gesture = null
	if _order:
		_order.cancel()
		_order = null


## Ce que l'opérateur regarde : la cible du geste en cours, sinon celle de
## l'ordre (ennemi visé ou attaqué, point d'un lancer de grenade), sinon rien
## (`Vector3.INF`).
func _look_point() -> Vector3:
	if _gesture and _gesture.look_point() != Vector3.INF:
		return _gesture.look_point()
	return _order.look_point() if _order else Vector3.INF


## Applique la vitesse horizontale (éventuellement corrigée par l'évitement).
func _apply_velocity(horizontal: Vector3) -> void:
	# Pendant une escalade, une traversée de caisses ou le déplacement d'une
	# caisse, le déplacement et l'animation sont scriptés : la physique (et
	# l'évitement, qui rappelle cette fonction) ne doit pas s'en mêler.
	if _hopping or is_handling_crate() or is_traversing():
		return
	# Une unité à l'arrêt ne se laisse pas pousser par l'évitement.
	if not _wants_to_move:
		horizontal = Vector3.ZERO
	elif horizontal.length() < BLOCKED_RATIO * _desired_velocity.length():
		# Freiné presque à l'arrêt par une unité pile en face : pas de côté.
		horizontal += _desired_velocity.cross(Vector3.UP) * SIDESTEP_RATIO
	# Dans un gué : au ralenti, enfoncé jusqu'au fond. En eau profonde : à
	# la nage, la tête seule hors de l'eau.
	var sink_before := _wade
	# À bord d'un bateau (`PatrolBoat`) : au sec.
	var water := Water.at(get_tree(), global_position) if riding == null else null
	var swims := water != null and water.is_deep()
	_in_ford = water != null and not swims
	# Mouillé : il ruisselle encore un moment une fois sorti.
	if water != null:
		_drip_left = Water.DRIP_TIME
	if swims != _swimming:
		_swimming = swims
		# En sortant de l'eau : le temps d'ôter ses palmes et de sortir
		# l'arme du sac étanche.
		_shore_left = 0.0 if swims else Water.SHORE_TIME
		if not swims:
			_set_diving(false)
		swimming_changed.emit(swims)
	_update_air(get_physics_process_delta_time())
	_shore_left = maxf(_shore_left - get_physics_process_delta_time(), 0.0)
	var sink := (Water.DIVE_SINK if _diving else Water.SWIM_SINK) if _swimming else (water.depth if water else 0.0)
	_wade = move_toward(_wade, sink, get_physics_process_delta_time() * 1.5)
	if _swimming:
		horizontal = horizontal.limit_length((Water.DIVE_SPEED if _diver else Water.APNEA_SPEED) if _diving else (Water.FIN_SPEED if _diver else Water.SWIM_SPEED))
		if posture != SoldierModel.Posture.STANDING:
			posture = SoldierModel.Posture.STANDING
	elif is_wading():
		horizontal *= Water.WADE_SPEED
	elif _shore_left > 0.0 and not (_order is MeleeOrder):
		# (Corps à corps : il jaillit de l'eau, couteau en main.)
		horizontal *= Water.SHORE_SPEED
	velocity = Vector3(horizontal.x, _vertical_velocity, horizontal.z)
	var before := global_position
	move_and_slide()
	_hold_hostage()
	# Bloqué net (moins de la moitié du pas voulu) : peut-être une marche basse.
	var wanted := horizontal * get_physics_process_delta_time()
	var moved := global_position - before
	var climbed := 0.0
	if Vector2(moved.x, moved.z).length() < 0.5 * Vector2(wanted.x, wanted.z).length():
		climbed = PathWalker.step_up(self, wanted)
	PathWalker.smooth_model(_model, climbed, get_physics_process_delta_time(), sink_before, _wade)
	_model.posture = posture
	_model.move_ratio = Vector2(velocity.x, velocity.z).length() / stats.walk_speed
	_model.limp = 1.0 if is_limping() else 0.0
	_update_stamina(get_physics_process_delta_time())


## Boite : blessé sous `LIMP_SHARE` de ses points de vie, en vie, jusqu'aux
## soins.
func is_limping() -> bool:
	return not is_dead and health.health < health.max_health * LIMP_SHARE


## Course et port d'un corps vident l'endurance ; le pas et l'arrêt la
## rendent. À bout de souffle, il marche.
func _update_stamina(delta: float) -> void:
	var moving := Vector2(velocity.x, velocity.z).length() > 0.3
	var drain := 0.0
	if moving and _running and not winded and posture == SoldierModel.Posture.STANDING and not carried_body:
		drain += 1.0 / STAMINA_RUN_TIME
	if moving and carried_body:
		drain += 1.0 / STAMINA_CARRY_TIME
	if drain > 0.0:
		stamina = maxf(stamina - drain * delta, 0.0)
		if stamina <= 0.0 and not winded:
			winded = true
			flash_message("À bout de souffle : il marche")
	else:
		stamina = minf(stamina + delta / STAMINA_RECOVER_TIME, 1.0)
		if winded and stamina >= STAMINA_RESUME:
			winded = false


## Mission réussie : blessure gardée dans le profil (rien pour un mort :
## remplacé).
## Fin de mission déjà notée dans le profil.
var _mission_recorded: bool = false


## Fin de mission : bilan de campagne de l'opérateur (mission jouée,
## réussie, appréciation) et, réussie, blessure gardée pour la suivante.
func _record_wound(success: bool, _message: String) -> void:
	# Une seule fin par mission (plusieurs sources peuvent l'annoncer).
	if not use_roster or _mission_recorded:
		return
	_mission_recorded = true
	var roster := OperatorRoster.current()
	var operator := roster.profile(unit_index)
	if operator == null:
		return
	var report := MissionReport.of(get_tree())
	var grade := report.grade(success) if report else (MissionReport.Grade.EFFECTIVE if success else MissionReport.Grade.REVIEW)
	operator.record_mission(success, grade)
	if success:
		operator.wound = 0.0 if is_dead else maxf(health.max_health - health.health, 0.0)
	roster.save()


## Ordonne un déplacement vers `target`. `run` n'a d'effet que debout.
func move_to(target: Vector3, run: bool) -> void:
	if is_dead or _hopping:
		return
	# Sur le pont d'un aéroglisseur en marche : c'est lui qui le fait
	# marcher, dans son repère.
	var deck := Hovercraft.carrying_walker(self)
	if deck:
		_set_order(null)
		deck.walk_on_deck(self, target, run)
		return
	if is_handling_crate():
		# Mains sur une caisse : l'ordre de déplacement la pousse ou la tire.
		(_order as CrateHoldOrder).set_goal(target)
		return
	if perched_on:
		_set_order(null)
		_descend(target, move_to.bind(target, run))
		return
	_set_order(MoveOrder.new(self, target, run))


## Ordonne d'attaquer `enemy` : l'unité s'approche jusqu'à avoir une ligne de
## tir, puis tire jusqu'à ce que la cible soit neutralisée.
func attack(enemy: Enemy, run: bool) -> void:
	if is_dead or _hopping or enemy == null or enemy.is_dead:
		return
	if carried_body:
		flash_message(CARRY_BUSY)
		return
	if not _ready_to_fire():
		flash_hint(Hint.NO_AMMO)
		return
	weapon_slung = false
	_set_order(AttackOrder.new(self, enemy, run))


## Tir direct d'un coup sur `enemy`, sans temps de visée (vue subjective).
## Renvoie faux si l'opérateur ne peut pas tirer.
func shoot_now(enemy: Enemy) -> bool:
	if is_dead or _hopping or enemy == null or enemy.is_dead:
		return false
	# Le coup précédent n'est pas encore parti.
	if _order is SnapShotOrder:
		return true
	if carried_body:
		flash_message(CARRY_BUSY)
		return false
	if not _ready_to_fire():
		flash_hint(Hint.NO_AMMO)
		return false
	weapon_slung = false
	_set_order(SnapShotOrder.new(self, enemy))
	return true


## Vrai tant qu'un tir direct n'est pas parti.
func is_snap_shooting() -> bool:
	return _order is SnapShotOrder


## Ordonne de grimper sur `target`. Renvoie faux si c'est impossible
## (déjà occupé, inaccessible, unité morte). Une corniche, trop haute depuis
## le sol, se gagne par un objet voisin (caisse) : l'unité monte d'abord
## dessus, puis grimpe jusqu'à la corniche.
func climb(target: Climbable, run: bool) -> bool:
	if _hostage_busy():
		return false
	if is_dead or _hopping or target == null or not target.can_stand_on:
		return false
	if perched_on == target:
		return true
	if target.occupant != null and target.occupant != self:
		return false
	if target.handler != null:
		return false
	_set_order(null)
	if perched_on:
		var route := _route_across(perched_on, target)
		if not route.is_empty():
			_walk_across(route)
			return true
		if not _descend(target.global_position, climb.bind(target, run)):
			return false
		return true
	var then := Callable()
	if not target.climbable_from_ground:
		var entry := _nearest_entry(target)
		if entry == null:
			return false
		then = _continue_across.bind(target)
		target = entry
	var access := target.get_nearest_access(global_position)
	if not access["found"]:
		return false
	_set_order(ClimbOrder.new(self, target, access["point"], then, run))
	return true


## Vrai s'il reste au moins une cartouche (chargeur ou réserve).
func has_ammo() -> bool:
	return ammo_in_magazine > 0 or ammo_reserve > 0


## Vrai pendant un rechargement.
func is_reloading() -> bool:
	return _reload_left > 0.0


## Lance un rechargement si le chargeur n'est pas plein et qu'il reste de la réserve.
func reload() -> void:
	if is_dead or is_reloading() or ammo_reserve <= 0 or ammo_in_magazine >= stats.magazine_size:
		return
	release_crate()
	weapon_slung = false
	_reload_left = stats.reload_time
	EventBus.unit_ammo_changed.emit(self)
	Sfx.play_at(&"reload", global_position + Vector3.UP, -8.0)


## Ordonne d'éliminer `enemy` au corps à corps : l'unité s'en approche (à la
## vitesse de sa posture), puis frappe. Au couteau, l'ennemi est tué ; sinon il
## est assommé. Renvoie faux si l'ordre est impossible.
func melee(enemy: Enemy, kind: MeleeKind, run: bool = false) -> bool:
	if is_dead or _hopping or enemy == null or enemy.is_dead:
		return false
	if hostage:
		# L'otage lui-même : on l'assomme sur place ; les autres attendront.
		if enemy == hostage and kind == MeleeKind.KNOCKOUT:
			release_hostage(true)
			return true
		_hostage_busy()
		return false
	if kind == MeleeKind.HOSTAGE and _secondary_stats == null:
		flash_message("Bouclier humain : il faut une arme de poing")
		return false
	if kind == MeleeKind.HATCHET and hatchets <= 0:
		flash_message("Pas de hachette (à équiper : écran Opérateurs)")
		return false
	if kind == MeleeKind.TIE:
		if not Enemy.can_be_tied(enemy):
			flash_message("Ligoter : seulement un ennemi assommé, pas déjà ligoté")
			return false
	elif kind == MeleeKind.DISGUISE:
		if not Enemy.can_be_stripped(enemy):
			flash_message("Uniforme : seulement un soldat assommé, pas déjà dévêtu")
			return false
	elif not finishes(kind) and enemy.is_stunned():
		return false
	if kind == MeleeKind.DISARM and not enemy.can_be_disarmed():
		return false
	if perched_on:
		return _descend(enemy.global_position, melee.bind(enemy, kind, run))
	_set_order(MeleeOrder.new(self, enemy, kind, run))
	return true


## Vrai si le coup `kind` achève un ennemi au sol (lames).
static func finishes(kind: MeleeKind) -> bool:
	return kind == MeleeKind.KNIFE or kind == MeleeKind.HATCHET


## Vrai si l'action `kind` vise un ennemi déjà au sol (lames, ligotage,
## uniforme).
static func reaches_downed(kind: MeleeKind) -> bool:
	return finishes(kind) or kind == MeleeKind.TIE or kind == MeleeKind.DISGUISE


## Ordonne de lancer un couteau sur `enemy` : l'unité s'approche à portée,
## avec une ligne de vue dégagée, puis lance. Renvoie faux si c'est
## impossible (plus de couteau, cible morte…).
func throw_knife(enemy: Enemy, run: bool = false) -> bool:
	if _hostage_busy():
		return false
	if not is_dead and throwing_knives <= 0:
		flash_hint(Hint.NO_KNIFE)
	if is_dead or _hopping or enemy == null or enemy.is_dead or throwing_knives <= 0:
		return false
	if perched_on and not _can_throw_at(enemy):
		return _descend(enemy.global_position, throw_knife.bind(enemy, run))
	_set_order(KnifeThrowOrder.new(self, enemy, run))
	return true


## Ramasse un couteau de lancer au sol. Renvoie faux s'il en a déjà son compte.
func pick_up_knife() -> bool:
	if _hostage_busy():
		return false
	if is_dead or throwing_knives >= stats.throwing_knives:
		return false
	throwing_knives += 1
	EventBus.unit_ammo_changed.emit(self)
	Sfx.play_at(&"clink", global_position, -12.0)
	# Il se baisse s'il n'est pas déjà occupé ; son ordre reprend ensuite.
	if _gesture == null and not _hopping:
		_start(PickupGesture.new(self))
	return true


## Grenades, fumigènes et trousses ramassés : on en porte au moins autant
## (au-delà de la dotation de départ, qui peut être nulle).
const PICKUP_CARRY := {SupplyPickup.Kind.GRENADES: 2, SupplyPickup.Kind.SMOKE: 2, SupplyPickup.Kind.MEDKIT: 1}


## Ramassage d'un lot (`SupplyPickup`) de `amount` éléments : il prend ce
## qui lui manque, sans dépasser sa dotation de départ (au moins
## `PICKUP_CARRY` pour les grenades, fumigènes et trousses). Chargeurs :
## pour l'arme principale d'abord, puis la secondaire. Renvoie le nombre
## pris (0 : rien ne lui manque).
func take_supplies(kind: SupplyPickup.Kind, amount: int) -> int:
	if is_dead or amount <= 0:
		return 0
	var gear := _primary_stats if _primary_stats else stats
	var taken := 0
	match kind:
		SupplyPickup.Kind.AMMO:
			# Réserve de chaque arme : en main, ou à l'étui.
			var weapons: Array = [[gear, not using_secondary]]
			if _secondary_stats:
				weapons.append([_secondary_stats, using_secondary])
			for weapon: Array in weapons:
				var weapon_stats: UnitStats = weapon[0]
				var in_hand: bool = weapon[1]
				var reserve := ammo_reserve if in_hand else _holstered_ammo.y
				var magazine := maxi(weapon_stats.magazine_size, 1)
				while taken < amount and reserve < weapon_stats.reserve_ammo:
					reserve = mini(reserve + magazine, weapon_stats.reserve_ammo)
					taken += 1
				if in_hand:
					ammo_reserve = reserve
				else:
					_holstered_ammo.y = reserve
		SupplyPickup.Kind.GRENADES:
			taken = clampi(maxi(gear.grenades, PICKUP_CARRY[kind]) - grenades, 0, amount)
			grenades += taken
		SupplyPickup.Kind.SMOKE:
			taken = clampi(maxi(gear.smoke_grenades, PICKUP_CARRY[kind]) - smoke_grenades, 0, amount)
			smoke_grenades += taken
		SupplyPickup.Kind.MEDKIT:
			taken = clampi(maxi(gear.medkits, PICKUP_CARRY[kind]) - medkits, 0, amount)
			medkits += taken
		SupplyPickup.Kind.GRAPNEL:
			# Un grappin au plus.
			taken = clampi(1 - grapnels, 0, amount)
			grapnels += taken
	if taken <= 0:
		return 0
	EventBus.unit_ammo_changed.emit(self)
	Sfx.play_at(&"clink", global_position + Vector3.UP * 0.5, -8.0)
	# Il se baisse s'il n'est pas déjà occupé ; son ordre reprend ensuite.
	if _gesture == null and not _hopping:
		_start(PickupGesture.new(self))
	return taken


## Munitions (chargeur, réserve) de l'arme rangée : la secondaire quand la
## principale est en main, et inversement ; (-1, -1) sans arme secondaire.
func holstered_ammo() -> Vector2i:
	return _holstered_ammo if _secondary_stats else Vector2i(-1, -1)


## Vrai si l'unité a une arme secondaire.
func has_secondary() -> bool:
	return _secondary_stats != null


## Vrai s'il a une lunette thermique (sur son arme principale).
func has_thermal_scope() -> bool:
	return profile != null and profile.thermal_scope


## Vrai s'il vise à la lunette thermique : arme principale en main.
func thermal_sight() -> bool:
	return has_thermal_scope() and not using_secondary


## Vrai si son arme secondaire porte une lampe (HK45).
func has_lamp() -> bool:
	return has_secondary() and profile != null and profile.secondary in GearCatalog.LAMP_SIDEARMS


## Allume ou éteint la lampe de l'arme de poing. Elle n'éclaire que l'arme
## en main. Renvoie faux sans lampe.
func toggle_lamp() -> bool:
	if is_dead or not has_lamp():
		return false
	lamp_on = not lamp_on
	_model.lamp_on = lamp_on
	Sfx.play_at(&"reload", global_position + Vector3.UP, -18.0)
	weapon_changed.emit(using_secondary)
	EventBus.unit_ammo_changed.emit(self)
	return true


## Vrai si la lampe éclaire : allumée, arme de poing en main.
func lamp_lit() -> bool:
	return lamp_on and using_secondary and not is_dead and has_lamp()


## Zone où un garde (`vision`) voit l'opérateur à lampe allumée, la nuit :
## la lumière se voit de loin (`LAMP_SIGHT`), dans son champ de vision et
## sans mur entre eux.
func lamp_sight_zone(vision: VisionComponent) -> VisionComponent.Zone:
	if not lamp_lit() or not LevelRoot.is_night(self):
		return VisionComponent.Zone.NONE
	var center := global_position + Vector3.UP * _weapon_height()
	var local := vision.to_local(center)
	var flat := Vector2(local.x, local.z)
	if flat.length() > LAMP_SIGHT or absf(atan2(flat.x, -flat.y)) > deg_to_rad(vision.config.fov_degrees) * 0.5:
		return VisionComponent.Zone.NONE
	var eye := vision.global_position + Vector3.UP * vision.config.eye_height
	var query := PhysicsRayQueryParameters3D.create(eye, center, MASK_OCCLUDERS)
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		return VisionComponent.Zone.NONE
	return VisionComponent.Zone.NEAR if flat.length() <= vision.config.near_range else VisionComponent.Zone.FAR


## Lampe allumée, la nuit : un garde tout proche pris dans le faisceau est
## ébloui un instant (`Enemy.daze`), puis pas avant `LAMP_DAZZLE_COOLDOWN`.
func _update_lamp(delta: float) -> void:
	for key: int in _dazzled.keys():
		_dazzled[key] = float(_dazzled[key]) - delta
		if float(_dazzled[key]) <= 0.0:
			_dazzled.erase(key)
	if not lamp_lit() or not LevelRoot.is_night(self):
		return
	var eye := global_position + Vector3.UP * _weapon_height()
	var forward := -global_basis.z
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead or _dazzled.has(enemy.get_instance_id()):
			continue
		var face := enemy.global_position + Vector3.UP * 1.6
		var offset := face - eye
		if offset.length() > LAMP_DAZZLE_RANGE or forward.angle_to(Vector3(offset.x, 0.0, offset.z)) > LAMP_DAZZLE_ANGLE:
			continue
		# Il faut qu'il regarde vers la lampe.
		if (-enemy.global_basis.z).angle_to(Vector3(-offset.x, 0.0, -offset.z)) > deg_to_rad(70.0):
			continue
		var query := PhysicsRayQueryParameters3D.create(eye, face, MASK_OCCLUDERS)
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		_dazzled[enemy.get_instance_id()] = LAMP_DAZZLE_COOLDOWN
		enemy.daze(LAMP_DAZZLE_TIME, global_position)


## Change d'arme (principale ↔ secondaire). Un rechargement en cours est
## interrompu. Renvoie faux sans arme secondaire.
func switch_weapon() -> bool:
	if is_dead or _secondary_stats == null or carried_body:
		return false
	_reload_left = 0.0
	_model.reload_progress = -1.0
	var in_hand := Vector2i(ammo_in_magazine, ammo_reserve)
	ammo_in_magazine = _holstered_ammo.x
	ammo_reserve = _holstered_ammo.y
	_holstered_ammo = in_hand
	using_secondary = not using_secondary
	stats = _secondary_stats if using_secondary else _primary_stats
	# L'arme principale se tient à deux mains : le bouclier passe dans le dos.
	if not using_secondary:
		set_shield(false)
	_model.sidearm_drawn = using_secondary
	_fire_cooldown = stats.aim_time
	weapon_slung = false
	Sfx.play_at(&"reload", global_position + Vector3.UP, -12.0)
	EventBus.unit_ammo_changed.emit(self)
	weapon_changed.emit(using_secondary)
	return true


## Vrai si l'unité peut tirer : munitions dans l'arme en main, sinon elle
## dégaine l'autre arme s'il lui en reste.
func _ready_to_fire() -> bool:
	if _swimming or _shore_left > 0.0:
		return false
	if has_ammo():
		return true
	if _secondary_stats and _holstered_ammo.x + _holstered_ammo.y > 0:
		return switch_weapon()
	return false


## Ordonne de neutraliser `enemy` au Taser : l'unité s'approche à
## `TASER_RANGE` m, vise, puis tire. Renvoie faux sans cartouche.
func tase(enemy: Enemy, run: bool = false) -> bool:
	if _hostage_busy() or is_dead:
		return false
	if tasers <= 0:
		flash_message("Plus de cartouche de Taser")
		return false
	if _hopping or carried_body or enemy == null or enemy.is_dead or enemy.state == Enemy.State.STUNNED:
		return false
	if perched_on and not _can_tase(enemy):
		return _descend(enemy.global_position, tase.bind(enemy, run))
	_set_order(TaserOrder.new(self, enemy, run))
	return true


## Vrai si `enemy` est à portée de Taser, sans obstacle entre eux.
func _can_tase(enemy: Enemy) -> bool:
	var offset := enemy.global_position - global_position
	offset.y = 0.0
	return offset.length() <= TASER_RANGE and _has_line_of_fire(enemy)


## Tir du Taser sur `enemy` : deux dards reliés par des fils ; touché, il
## s'effondre, inconscient `TASER_KNOCKOUT` s.
func _fire_taser(enemy: Enemy) -> void:
	tasers -= 1
	EventBus.unit_ammo_changed.emit(self)
	var offset := enemy.global_position - global_position
	offset.y = 0.0
	var chance := 1.0 if offset.length() <= TASER_SURE_RANGE else TASER_FAR_CHANCE
	var hit := GameRng.chance(self, chance)
	var muzzle := global_position + Vector3.UP * _weapon_height() - global_basis.z * 0.5
	var target := enemy.global_position + Vector3.UP * 1.1
	if not hit:
		target = enemy.global_position + global_basis.x * 0.6 + Vector3.UP * 0.05
	var scene := get_tree().current_scene
	for spread: float in [-0.08, 0.08]:
		Tracer.spawn(scene, muzzle, target + Vector3.UP * spread, Color(0.75, 0.85, 1.0))
	Sfx.play_at(&"zap", muzzle, -4.0)
	EventBus.noise_emitted.emit(global_position, TASER_NOISE, &"melee")
	if hit:
		enemy.knock_out(false, TASER_KNOCKOUT)
	else:
		flash_message("Taser : manqué")


## Ordonne de lancer une grenade vers `target` (au sol) : l'unité s'approche
## à portée, puis lance. Renvoie faux sans grenade.
func throw_grenade(target: Vector3, run: bool = false) -> bool:
	if _hostage_busy():
		return false
	if not is_dead and grenades <= 0:
		flash_hint(Hint.NO_GRENADE)
	if is_dead or _hopping or grenades <= 0:
		return false
	if perched_on and not _in_grenade_range(target):
		return _descend(target, throw_grenade.bind(target, run))
	_set_order(GrenadeOrder.new(self, target, run))
	return true


## Ordonne de lancer un caillou vers `target` pour faire diversion : les
## ennemis qui l'entendent tomber vont voir. Sans limite de cailloux.
func throw_pebble(target: Vector3, run: bool = false) -> bool:
	if _hostage_busy():
		return false
	if is_dead or _hopping:
		return false
	if perched_on and not _in_grenade_range(target, PEBBLE_RANGE):
		return _descend(target, throw_pebble.bind(target, run))
	_set_order(GrenadeOrder.new(self, target, run, SoldierModel.ThrowObject.PEBBLE))
	return true


## Ordonne de lancer une grenade fumigène vers `target` : un nuage qui coupe
## la vue des ennemis (`SmokeCloud`). Renvoie faux sans fumigène.
func throw_smoke(target: Vector3, run: bool = false) -> bool:
	if _hostage_busy():
		return false
	if not is_dead and smoke_grenades <= 0:
		flash_hint(Hint.NO_SMOKE)
	if is_dead or _hopping or smoke_grenades <= 0:
		return false
	if perched_on and not _in_grenade_range(target):
		return _descend(target, throw_smoke.bind(target, run))
	_set_order(GrenadeOrder.new(self, target, run, SoldierModel.ThrowObject.SMOKE))
	return true


## Ordonne de lancer une grenade assourdissante vers `target` : éclair et
## détonation qui sonnent les ennemis proches (`StunBurst`). Renvoie faux
## sans grenade assourdissante.
func throw_stun(target: Vector3, run: bool = false) -> bool:
	if _hostage_busy():
		return false
	if not is_dead and stun_grenades <= 0:
		flash_hint(Hint.NO_STUN)
	if is_dead or _hopping or stun_grenades <= 0:
		return false
	if perched_on and not _in_grenade_range(target):
		return _descend(target, throw_stun.bind(target, run))
	_set_order(GrenadeOrder.new(self, target, run, SoldierModel.ThrowObject.STUN))
	return true


## Ordonne de tirer un obus de 40 mm `shell` (`SHELLS`, explosif par
## défaut) vers `target` au lance-grenades M320, jusqu'à `LAUNCHER_RANGE` m.
## Renvoie faux sans obus de ce type, ou si un obus explosif viserait trop
## près.
func fire_launcher(target: Vector3, run: bool = false, shell: StringName = SHELL_EXPLOSIVE) -> bool:
	if _hostage_busy() or is_dead:
		return false
	if launcher_rounds(shell) <= 0:
		flash_message(SHELLS[shell])
		return false
	if _hopping or carried_body:
		return false
	var offset := target - global_position
	offset.y = 0.0
	if shell == SHELL_EXPLOSIVE and offset.length() < LAUNCHER_MIN_RANGE:
		flash_hint(Hint.TOO_CLOSE)
		return false
	_set_order(LauncherOrder.new(self, target, run, shell))
	return true


## Vrai si l'arme en main tire des obus de 40 mm (`GearCatalog.SHELL_WEAPONS` :
## lance-grenades MGL).
func fires_shells() -> bool:
	return not using_secondary and profile != null and profile.primary in GearCatalog.SHELL_WEAPONS


## Vrai si l'arme en main tire des obus et que `point` est trop près pour
## qu'ils s'arment (`LAUNCHER_MIN_RANGE`) : il ne tire pas.
func shell_too_close(point: Vector3) -> bool:
	return fires_shells() and Vector2(point.x - global_position.x, point.z - global_position.z).length() < LAUNCHER_MIN_RANGE


## Vrai si un obus du lance-grenades peut partir d'ici vers `point` : ni
## trop près pour s'armer (`LAUNCHER_MIN_RANGE`), ni hors de portée.
func shell_reaches(point: Vector3) -> bool:
	var distance := Vector2(point.x - global_position.x, point.z - global_position.z).length()
	return distance >= LAUNCHER_MIN_RANGE and distance <= fire_range()


## Un coup de lance-grenades MGL vers `target` (à `distance` m) : obus
## explosif du barillet (`ammo_in_magazine`), qui tombe d'autant plus loin
## du point visé que le tir est long et imprécis.
func _fire_shell(target: Vector3, distance: float) -> void:
	_fire_cooldown = stats.fire_interval
	ammo_in_magazine -= 1
	EventBus.unit_ammo_changed.emit(self)
	var forward := -global_basis.z
	var muzzle := global_position + Vector3.UP * (_weapon_height() - 0.08) + forward * 0.7
	var accuracy := lerpf(stats.hit_chance_near, stats.hit_chance_far, clampf(distance / fire_range(), 0.0, 1.0)) * steadiness()
	var spread := FREE_FIRE_SPREAD * (1.0 - accuracy) * 2.0 * distance / 10.0
	var rng := GameRng.of(self)
	var aim := target + Vector3(rng.randf_range(-spread, spread), 0.05, rng.randf_range(-spread, spread))
	var excluded: Array[RID] = [get_rid()]
	if riding:
		excluded.append_array(riding.body_rids())
	if airborne_in:
		excluded.append_array(airborne_in.body_rids())
	Grenade.launch(get_tree().current_scene, muzzle, aim, stats, excluded, SHELL_EXPLOSIVE)
	_model.play_shot()
	Sfx.play_at(&"thump", muzzle, -2.0)
	EventBus.noise_emitted.emit(muzzle, stats.gunshot_noise_radius, &"gunshot")


## Obus de 40 mm de type `shell` qui lui restent.
func launcher_rounds(shell: StringName) -> int:
	return int(get(shell)) if SHELLS.has(shell) else 0


## Départ d'un obus de 40 mm `shell` (instant du tir de `LauncherOrder`).
func _fire_launcher(target: Vector3, shell: StringName = SHELL_EXPLOSIVE) -> void:
	set(shell, launcher_rounds(shell) - 1)
	_fire_cooldown = LAUNCHER_AIM_TIME
	EventBus.unit_ammo_changed.emit(self)
	var forward := -global_basis.z
	var muzzle := global_position + Vector3.UP * (_weapon_height() - 0.08) + forward * 0.6
	var excluded: Array[RID] = []
	if riding:
		excluded = riding.body_rids()
	Grenade.launch(get_tree().current_scene, muzzle, target + Vector3.UP * 0.05, stats, excluded, shell)
	_model.play_shot()
	Sfx.play_at(&"thump", muzzle, -2.0)
	# Le « pop » du départ s'entend moins loin que l'explosion.
	EventBus.noise_emitted.emit(muzzle, LAUNCHER_NOISE, &"gunshot")


## Nombre d'objets `object` qu'il peut encore lancer (cailloux sans limite).
func throwables(object: SoldierModel.ThrowObject) -> int:
	match object:
		SoldierModel.ThrowObject.GRENADE:
			return grenades
		SoldierModel.ThrowObject.SMOKE:
			return smoke_grenades
		SoldierModel.ThrowObject.STUN:
			return stun_grenades
	return 1


## Lâche `object` vers `target` (instant du lancer de `ThrowGesture`).
func _release_throwable(object: SoldierModel.ThrowObject, target: Vector3) -> void:
	match object:
		SoldierModel.ThrowObject.GRENADE:
			_release_grenade(target)
		SoldierModel.ThrowObject.SMOKE:
			_release_grenade(target, true)
		SoldierModel.ThrowObject.STUN:
			_release_grenade(target, false, true)
		SoldierModel.ThrowObject.PEBBLE:
			_release_pebble(target)


## Vrai si `target` est à portée de lancer (`reach`, ou celle d'une grenade).
func _in_grenade_range(target: Vector3, reach: float = -1.0) -> bool:
	var offset := target - global_position
	offset.y = 0.0
	return offset.length() <= (stats.grenade_range if reach < 0.0 else reach)


## Ordonne de lancer le grappin vers `target` (un point en hauteur) puis d'y
## monter à la corde. Renvoie faux si c'est impossible (pas de grappin,
## point hors de portée, pas de paroi à gravir : voir `grapple_route`).
func grapple(target: Vector3, run: bool = false) -> bool:
	if _hostage_busy():
		return false
	if not is_dead and grapnels <= 0:
		flash_hint(Hint.NO_GRAPNEL)
	if is_dead or _hopping or grapnels <= 0 or perched_on:
		return false
	var route := grapple_route(target)
	if not route["ok"]:
		flash_message("Grappin : %s" % route["reason"])
		return false
	_set_order(GrappleOrder.new(self, route, run))
	return true


## Trajet de la corde d'un grappin lancé vers `target` (`GrapnelRope.plan`).
func grapple_route(target: Vector3) -> Dictionary:
	return GrapnelRope.plan(get_world_3d(), global_position, target)


## Lâche le grappin (instant du lancer de `ThrowGesture`) ; accroché, il
## monte à la corde jusqu'au point visé, sauf si un autre ordre a été donné.
func _release_grapnel(route: Dictionary) -> void:
	if grapnels <= 0:
		return
	grapnels -= 1
	EventBus.unit_ammo_changed.emit(self)
	var hand := global_position + Vector3.UP * (_weapon_height() + 0.3) + global_basis.x * 0.15
	var rope := GrapnelRope.launch(get_tree().current_scene, hand, route)
	Sfx.play_at(&"whoosh", hand, -6.0)
	await rope.anchored
	# La corde rejoint la navigation à la synchronisation suivante.
	for i in 3:
		await get_tree().physics_frame
	if is_dead or _order != null or _gesture != null:
		return
	move_to(route["anchor"], false)


## Lâche une grenade vers `target` (instant du lancer de `ThrowGesture`).
func _release_grenade(target: Vector3, smoke: bool = false, stun: bool = false) -> void:
	if (stun_grenades if stun else smoke_grenades if smoke else grenades) <= 0:
		return
	if stun:
		stun_grenades -= 1
	elif smoke:
		smoke_grenades -= 1
	else:
		grenades -= 1
	EventBus.unit_ammo_changed.emit(self)
	var hand := global_position + Vector3.UP * (_weapon_height() + 0.3) + global_basis.x * 0.15
	Grenade.spawn(get_tree().current_scene, hand, target + Vector3.UP * 0.05, stats, smoke, stun)
	Sfx.play_at(&"whoosh", hand, -8.0)


func _release_pebble(target: Vector3) -> void:
	var hand := global_position + Vector3.UP * (_weapon_height() + 0.3) + global_basis.x * 0.15
	Pebble.spawn(get_tree().current_scene, hand, target + Vector3.UP * 0.03)
	Sfx.play_at(&"whoosh", hand, -12.0)


## Pose une charge explosive aux pieds de l'unité (elle s'accroupit le temps
## de l'armer) ; à retardement si `timed` (`ExplosiveCharge.TIMED_FUSE`).
## Renvoie faux s'il ne lui en reste pas ou qu'elle est occupée.
func plant_explosive(timed: bool = false) -> bool:
	if _hostage_busy():
		return false
	if is_dead or _hopping or explosives <= 0 or _gesture != null or is_handling_crate():
		return false
	stop()
	_start(PlantGesture.new(self, ExplosiveCharge.TIMED_FUSE if timed else -1.0))
	return true


## Vrai pendant la pose d'une charge.
func is_planting() -> bool:
	return _gesture is PlantGesture


## Fait sauter les charges posées par l'unité. Renvoie leur nombre.
func detonate_explosives() -> int:
	if is_dead:
		return 0
	var charges := ExplosiveCharge.planted_by(get_tree(), self)
	for charge in charges:
		charge.detonate()
	if not charges.is_empty():
		EventBus.unit_ammo_changed.emit(self)
	return charges.size()


## Soigne l'opérateur le plus blessé à portée (l'unité elle-même comprise)
## avec une trousse. Renvoie faux sans trousse ou sans blessé à portée.
func use_medkit() -> bool:
	if _hostage_busy():
		return false
	if is_dead or _hopping or medkits <= 0 or _gesture != null:
		return false
	var patient := _most_wounded_nearby()
	if patient == null:
		return false
	stop()
	_start(HealGesture.new(self, patient))
	return true


## Brouilleur : posé aux transmissions d'une plateforme pétrolière, il coupe
## sa radio (`OilRig.jam_radio`) ; sinon il aveugle et fige
## `SurveillanceDrone.JAM_TIME` s les drones à moins de `JAMMER_RANGE` m. Une charge, même sans drone à portée (refusé
## sans charge). Renvoie vrai si la charge est partie.
func use_jammer() -> bool:
	if is_dead or jammers <= 0:
		if not is_dead:
			flash_message("Pas de brouilleur (à équiper : écran Opérateurs)")
		return false
	for node in get_tree().get_nodes_in_group(OilRig.JAM_GROUP):
		if node.call(&"jam_radio", self):
			jammers -= 1
			flash_message("Brouilleur posé : radio ennemie coupée")
			Sfx.play_at(&"zap", global_position + Vector3.UP, -8.0)
			EventBus.unit_ammo_changed.emit(self)
			return true
	jammers -= 1
	var hit := 0
	for node in get_tree().get_nodes_in_group(SurveillanceDrone.GROUP):
		var drone := node as SurveillanceDrone
		if drone and not drone.destroyed and drone.global_position.distance_to(global_position) <= JAMMER_RANGE:
			drone.jam()
			hit += 1
	flash_message("Brouilleur : %s" % ("%d drone(s) aveuglé(s)" % hit if hit > 0 else "aucun drone à portée"))
	Sfx.play_at(&"zap", global_position + Vector3.UP, -8.0)
	EventBus.unit_ammo_changed.emit(self)
	return true


## Vrai pendant des soins.
func is_healing() -> bool:
	return _gesture is HealGesture


func _most_wounded_nearby() -> Commando:
	var best: Commando = null
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead or unit.health.health >= unit.health.max_health:
			continue
		if unit.global_position.distance_to(global_position) > stats.heal_range:
			continue
		if best == null or unit.health.health < best.health.health:
			best = unit
	return best


## Vrai quand l'opérateur a de l'eau aux jambes (gué, `Water`).
func is_wading() -> bool:
	return _in_ford and _wade > 0.05


## Vrai quand l'opérateur nage (eau profonde, `Water`) : seule sa tête
## dépasse, il ne peut pas se servir de ses armes.
func is_swimming() -> bool:
	return _swimming


## Vrai sous la surface (plongée) : les gardes ne le voient pas.
func is_underwater() -> bool:
	return _diving


## Plonge ou remonte (à la nage seulement). Il faut de l'air ; sans la
## tenue de nageur (recycleur), c'est une apnée courte, lente, et qui
## laisse des bulles (`leaves_bubbles`). Renvoie vrai si l'état a changé.
func toggle_underwater() -> bool:
	if not _swimming or is_dead:
		return false
	if _diving:
		_set_diving(false)
		return true
	if air <= AIR_TO_DIVE:
		flash_message(DIVE_NO_AIR)
		return false
	_set_diving(true)
	if not _diver:
		flash_message(DIVE_APNEA)
	return true


## Vrai s'il porte la tenue de nageur (recycleur, palmes).
func is_diver() -> bool:
	return _diver


## Enfile une tenue de nageur trouvée sur place (`DiveLocker`) : il laisse
## gilet et sac, nage avec des palmes et plonge au recycleur. Renvoie faux
## s'il la porte déjà (ou s'il ne peut pas se changer).
func suit_up_diver() -> bool:
	if _diver or is_dead or _swimming:
		return false
	_diver = true
	can_swim = true
	_dress_as_diver()
	return true


func _dress_as_diver() -> void:
	var dressed := profile.copy() if profile else OperatorProfile.new()
	dressed.set_clothing(&"diver")
	_model.outfit = dressed


## Vrai s'il plonge sans recycleur : ses bulles crèvent la surface, les
## gardes proches, le projecteur et le canot les remarquent.
func leaves_bubbles() -> bool:
	return _diving and not _diver


func _set_diving(on: bool) -> void:
	if on == _diving:
		return
	_diving = on
	if on and _dive_shadow == null:
		# Reflet clair à la surface : le joueur suit son plongeur.
		_dive_shadow = MeshInstance3D.new()
		_dive_shadow.name = "DiveShadow"
		var disc := CylinderMesh.new()
		disc.top_radius = 0.55
		disc.bottom_radius = 0.55
		disc.height = 0.01
		_dive_shadow.mesh = disc
		var shade := StandardMaterial3D.new()
		shade.albedo_color = Color(0.55, 0.8, 0.85, 0.3)
		shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_dive_shadow.material_override = shade
		_dive_shadow.position = Vector3(0, Water.SURFACE + 0.02, 0)
		_dive_shadow.scale = Vector3(1.0, 1.0, 1.6)
		_dive_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_dive_shadow)
	if _dive_shadow:
		_dive_shadow.visible = on
	if on and not _diver and _bubbles == null:
		_bubbles = _make_bubbles()
		add_child(_bubbles)
	if _bubbles:
		_bubbles.emitting = on and not _diver
	_bubble_watch.clear()
	swimming_changed.emit(_swimming)


## Chapelet de bulles à la surface, au-dessus du plongeur.
func _make_bubbles() -> CPUParticles3D:
	var bubbles := CPUParticles3D.new()
	bubbles.name = "Bubbles"
	bubbles.position = Vector3(0, Water.SURFACE + 0.04, 0)
	bubbles.amount = 14
	bubbles.lifetime = 0.9
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bubbles.emission_sphere_radius = 0.3
	bubbles.direction = Vector3.UP
	bubbles.spread = 25.0
	bubbles.gravity = Vector3.ZERO
	bubbles.initial_velocity_min = 0.05
	bubbles.initial_velocity_max = 0.2
	bubbles.scale_amount_min = 0.5
	bubbles.scale_amount_max = 1.3
	var ball := SphereMesh.new()
	ball.radius = 0.06
	ball.height = 0.12
	ball.radial_segments = 8
	ball.rings = 4
	var foam := StandardMaterial3D.new()
	foam.albedo_color = Color(0.9, 0.96, 1.0, 0.8)
	foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foam.render_priority = 1
	ball.material = foam
	bubbles.mesh = ball
	bubbles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return bubbles


## Bulles : un garde au calme ou méfiant, à moins de `BUBBLE_SIGHT` m, qui
## les a dans son cône de vue pendant `BUBBLE_TIME` s vient voir.
func _watch_bubbles(delta: float) -> void:
	var at := Vector3(global_position.x, Water.SURFACE, global_position.z)
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead or enemy.is_stunned() or enemy.state == Enemy.State.ALERT:
			continue
		var held: float = _bubble_watch.get(enemy, 0.0)
		if held < 0.0:
			# Déjà venu voir : il ne s'y laisse pas reprendre tout de suite.
			_bubble_watch[enemy] = minf(held + delta, 0.0)
			continue
		if enemy.global_position.distance_to(at) <= BUBBLE_SIGHT and enemy._vision.sees_point(at):
			held += delta
			if held >= BUBBLE_TIME:
				held = -BUBBLE_COOLDOWN
				enemy.investigate(at)
				flash_message(BUBBLES_SEEN)
		else:
			held = maxf(held - delta, 0.0)
		_bubble_watch[enemy] = held


## Réserve d'air : elle se vide en plongée, se refait en surface et à
## terre ; vide, il remonte.
func _update_air(delta: float) -> void:
	if _diving:
		air = maxf(air - delta / (Water.DIVE_AIR_TIME if _diver else Water.APNEA_AIR_TIME), 0.0)
		if not _diver:
			_watch_bubbles(delta)
		if air <= 0.0:
			_set_diving(false)
			flash_message(DIVE_OUT_OF_AIR)
	else:
		air = minf(air + delta / Water.AIR_RECOVERY_TIME, 1.0)


## Vrai quand il ruisselle, sorti de l'eau depuis peu : il laisse des traces
## mouillées (`WetTracks`).
func is_dripping() -> bool:
	return _drip_left > 0.0 and not _swimming and not _in_ford


## Vrai juste après la nage, sur la berge : il ôte ses palmes et sort son
## arme du sac étanche (`Water.SHORE_TIME`), au ralenti et sans tirer.
func is_landing() -> bool:
	return _shore_left > 0.0 and not _swimming


## Gué : chaque pas dans l'eau s'entend, plus loin en courant.
func _update_wade_noise(delta: float) -> void:
	if not is_wading() or not _wants_to_move:
		_wade_noise_left = 0.0
		return
	_wade_noise_left -= delta
	if _wade_noise_left <= 0.0:
		_wade_noise_left = Water.WADE_NOISE_INTERVAL
		EventBus.noise_emitted.emit(global_position, Water.WADE_RUN_NOISE if _running else Water.WADE_NOISE, &"run")
		Sfx.play_at(&"step", global_position, 2.0)


## Course : bruit des pas (`run`), et, avec une charge lourde, de
## l'équipement qui s'entrechoque (`gear`).
func _update_gear_noise(delta: float) -> void:
	_update_wade_noise(delta)
	if not _wants_to_move or not _running or posture != SoldierModel.Posture.STANDING:
		_run_noise_left = 0.0
		return
	if stats.run_noise_radius > 0.0:
		_run_noise_left -= delta
		if _run_noise_left <= 0.0:
			_run_noise_left = stats.run_noise_interval
			EventBus.noise_emitted.emit(global_position, stats.run_noise_radius, &"run")
	if stats.gear_noise_radius <= 0.0:
		return
	_gear_noise_left -= delta
	if _gear_noise_left <= 0.0:
		_gear_noise_left = stats.gear_noise_interval
		EventBus.noise_emitted.emit(global_position, stats.gear_noise_radius, &"gear")


## Vrai pendant une attaque au corps à corps (élan et coup).
func is_striking() -> bool:
	return _gesture is StrikeGesture


## Vrai pendant une prise par derrière (étranglement, égorgement).
func is_grappling() -> bool:
	return _gesture is StrikeGesture and (_gesture as StrikeGesture).grapple


## Vrai pendant une parade ou une esquive.
func is_defending() -> bool:
	return _gesture is DefendGesture


## Vrai pendant un lancer (couteau ou grenade).
func is_throwing() -> bool:
	return _gesture is ThrowGesture


## Ennemi que l'unité a ordre de neutraliser au corps à corps (null : aucun).
func melee_target() -> Enemy:
	return (_order as MeleeOrder).enemy if _order is MeleeOrder else null


## Prend `enemy` en bouclier humain (fin de la saisie par derrière) : il
## reste debout devant l'opérateur, qui dégaine son arme de poing.
func take_hostage(enemy: Enemy) -> void:
	if is_dead or enemy == null or enemy.is_dead:
		return
	enemy.grab()
	hostage = enemy
	enemy.captor = self
	add_collision_exception_with(enemy)
	posture = SoldierModel.Posture.STANDING
	set_shield(false)
	release_crate()
	_running = false
	if not using_secondary:
		switch_weapon()
	weapon_slung = false
	_hold_hostage()


## Lâche l'otage : il se dégage et donne l'alerte, sauf s'il est assommé
## (`knock_out`, d'un coup de crosse sur la tempe).
func release_hostage(knock_out: bool = false) -> void:
	var enemy := hostage
	if enemy == null:
		return
	_drop_hostage()
	if not is_instance_valid(enemy) or enemy.is_dead:
		return
	if knock_out:
		enemy.knock_out(true)
		Sfx.play_at(&"punch", enemy.global_position + Vector3.UP * 1.5)
		EventBus.noise_emitted.emit(global_position, stats.melee_noise_radius, &"melee")
	else:
		enemy.release()


## Oublie l'otage, sans rien lui faire.
func _drop_hostage() -> void:
	var enemy := hostage
	hostage = null
	_model.hostage_hold = false
	if is_instance_valid(enemy):
		enemy.captor = null
		remove_collision_exception_with(enemy)


## Maintient l'otage devant soi, tourné comme l'opérateur.
func _hold_hostage() -> void:
	if hostage == null:
		return
	if not is_instance_valid(hostage) or hostage.is_dead or hostage.state != Enemy.State.GRABBED:
		_drop_hostage()
		return
	var spot := global_position - global_basis.z * SoldierModel.GRAB_DISTANCE
	hostage.global_position = Vector3(spot.x, hostage.global_position.y, spot.z)
	hostage.rotation.y = rotation.y
	hostage.velocity = Vector3.ZERO


## Vrai (et l'opérateur le signale) si l'otage lui occupe les mains.
func _hostage_busy() -> bool:
	if carried_body != null:
		flash_message(CARRY_BUSY)
		return true
	if hostage == null:
		return false
	flash_message(HOSTAGE_BUSY)
	return true


## Ordonne d'aller prendre le corps `body` (mort ou assommé) sur l'épaule.
## Renvoie faux si c'est impossible.
func carry_body(body: Enemy, run: bool = false) -> bool:
	if _hostage_busy():
		return false
	if is_dead or _hopping or body == null or not body.is_body() or body.carrier != null:
		return false
	if perched_on:
		return _descend(body.body_center(), carry_body.bind(body, run))
	_set_order(CarryOrder.new(self, body, run))
	return true


## Va à la porte `door` et l'ouvre ou la ferme ; verrouillée, la crochète.
## Renvoie faux si l'unité ne peut pas y aller.
func use_door(door: Door, run: bool = false) -> bool:
	if _hostage_busy():
		return false
	if is_dead or _hopping or door == null or door.is_broken or carried_body != null and door.is_locked and not door.is_open:
		return false
	if perched_on:
		return _descend(door.near_side(global_position), use_door.bind(door, run))
	_set_order(DoorOrder.new(self, door, run))
	return true


## Vrai pendant un crochetage de porte.
func is_picking_lock() -> bool:
	return _order is DoorOrder and (_order as DoorOrder).picking


## Prend `body` sur les épaules (instant du geste de `CarryOrder`).
func _lift_body(body: Enemy) -> void:
	if not is_instance_valid(body) or not body.is_body() or body.carrier != null or carried_body != null:
		return
	carried_body = body
	body.carry(self)
	weapon_slung = true
	_place_carried_body()


## Reprend sur les épaules le corps d'une sauvegarde, dans sa pose relevée.
func _relift_body(path: NodePath) -> void:
	var body := get_node_or_null(path) as Enemy
	if body == null or is_dead or not body.is_body():
		return
	carried_body = body
	body.carry(self, false)
	weapon_slung = true
	_place_carried_body()


## Dépose le corps porté au sol, le long de son flanc droit. Renvoie faux
## s'il ne porte rien.
func drop_body() -> bool:
	if carried_body == null:
		return false
	var body := carried_body
	carried_body = null
	# Couché le long du flanc droit, la tête vers l'avant du porteur.
	var hips := global_position + global_basis.x * 0.9
	body.put_down(hips, -global_basis.z, body.carried_hips, body.carried_axis)
	if not is_dead:
		_model.play_pickup()
	Sfx.play_at(&"fall", hips, -8.0)
	return true


## Corps porté en travers des épaules : la tête vers la gauche du
## porteur, ventre contre l'épaule, le bassin dessus.
func _place_carried_body() -> void:
	if not is_instance_valid(carried_body):
		carried_body = null
		return
	var body := carried_body
	var axis := body.carried_axis
	# Le dos (face contre terre) ou le ventre reste en haut ou passe en bas
	# pour que le ventre repose sur l'épaule.
	var up := Vector3.UP if body._model.is_face_down() else Vector3.DOWN
	var head := -global_basis.x
	var lying := Basis(Vector3.UP.cross(axis), Vector3.UP, axis)
	var carried := Basis(up.cross(head), up, head)
	var basis := carried * lying.inverse()
	var shoulder := global_position + Vector3.UP * CARRY_SHOULDER + global_basis.z * 0.05
	body.global_transform = Transform3D(basis, shoulder - basis * body.carried_hips)
	body._model.position.y = 0.0


## Arrête l'ordre en cours (déplacement, attaque, caisse…) et une pose de
## charge ou des soins ; un coup ou un lancer déjà commencé va à son terme.
func stop() -> void:
	_set_order(null)


## Vitesse (rad/s) de l'opérateur qui se tourne sur place à la touche
## (`unit_turn_left`, `unit_turn_right`).
const TURN_IN_PLACE_SPEED := 2.4


## Se tourne sur place de `angle` radians (positif : vers la gauche), sans
## bouger : un ordre en cours (marche, tir…) est annulé. Renvoie faux s'il
## ne le peut pas (mort, à bord, en train de grimper, de franchir, de tenir
## une caisse ou un otage, ou occupé par un geste).
func turn_in_place(angle: float) -> bool:
	if is_dead or riding or is_instance_valid(airborne_in) or is_instance_valid(deck_of):
		return false
	if _hopping or _climbing or is_traversing() or is_handling_crate() or hostage != null or _gesture != null:
		return false
	if _order != null:
		stop()
	rotation.y = wrapf(rotation.y + angle, -PI, PI)
	return true


## Ordonne de pousser ou tirer `crate` : l'unité rejoint le côté le plus
## proche de `near`, passe son arme à la bretelle et pose les mains dessus.
## Ensuite, un ordre de déplacement fait glisser la caisse dans l'axe de ce
## côté. Renvoie faux si c'est impossible (caisse occupée, aucun côté libre).
func handle_crate(crate: Climbable, near: Vector3) -> bool:
	if _hostage_busy():
		return false
	if is_dead or _hopping or crate == null or not crate.movable or crate.occupant != null:
		return false
	if not crate.can_take(self):
		return false
	if perched_on:
		return _descend(near, handle_crate.bind(crate, near))
	# Caisse lourde déjà tenue : il prend un autre côté.
	var side := crate.get_free_side_toward(near, self)
	if side == Vector3.ZERO:
		return false
	_set_order(CrateApproachOrder.new(self, crate, side))
	return true


## Lâche la caisse tenue (ou abandonne l'approche).
func release_crate() -> void:
	if _order is CrateHoldOrder or _order is CrateApproachOrder:
		_set_order(null)


## Vrai pendant qu'il tient une caisse.
func is_handling_crate() -> bool:
	return _order is CrateHoldOrder


## Passe l'arme à la bretelle, ou la reprend en main.
func toggle_sling() -> void:
	if is_dead:
		return
	weapon_slung = not weapon_slung
	# Reprendre son arme oblige à lâcher la caisse.
	if not weapon_slung:
		release_crate()


## Roulade vers `toward` : l'opérateur plonge et finit couché. Refusée
## couché, perché, en plein geste ou un otage dans les bras. Renvoie vrai si
## elle commence.
func dive(toward: Vector3) -> bool:
	# Pas de roulade dans l'eau.
	if _swimming:
		return false
	if _hostage_busy():
		return false
	if is_dead or _hopping or _climbing or perched_on or is_traversing() or _gesture != null:
		return false
	if posture == SoldierModel.Posture.PRONE or _model.is_changing_posture():
		return false
	release_crate()
	set_shield(false)
	_set_order(null)
	_start(DiveGesture.new(self, toward))
	return true


## Vrai pendant une roulade.
func is_diving() -> bool:
	return _gesture is DiveGesture


## Bascule entre `new_posture` et debout.
func toggle_posture(new_posture: SoldierModel.Posture) -> void:
	if is_dead:
		return
	# À la nage, les touches de posture font plonger et remonter.
	if _swimming:
		toggle_underwater()
		return
	if hostage or carried_body:
		# Debout, l'otage devant soi ou le corps sur les épaules.
		_hostage_busy()
		return
	posture = SoldierModel.Posture.STANDING if posture == new_posture else new_posture
	# On ne rampe pas derrière un bouclier.
	if posture == SoldierModel.Posture.PRONE:
		set_shield(false)
	# On ne déplace une caisse que debout.
	if posture != SoldierModel.Posture.STANDING:
		release_crate()


## Étapes d'un enchaînement (`SelectionManager`) : prendre la posture
## `target`, changer d'arme (sans arrêter l'enchaînement s'il n'en a pas
## d'autre), sortir de `aircraft` vers `point`. Des méthodes, et pas des
## fonctions anonymes, pour que la sauvegarde rapide les garde.
func take_posture(target: SoldierModel.Posture) -> void:
	if posture != target:
		toggle_posture(posture if target == SoldierModel.Posture.STANDING else target)


func swap_weapon() -> void:
	switch_weapon()


func leave_aircraft(aircraft: Tiltrotor, point: Vector3, run: bool) -> void:
	if not is_instance_valid(aircraft) or not aircraft.request_door_exit(self, point, run):
		move_to(point, run)


## Lève (`raised`) ou baisse le bouclier. Le lever fait dégainer l'arme de
## poing (le bouclier occupe la main gauche) et relever un opérateur couché ;
## il est refusé sans bouclier ni arme secondaire. Renvoie vrai si le
## bouclier est dans l'état demandé.
func set_shield(raised: bool) -> bool:
	if raised == shield_raised:
		return true
	if raised and _hostage_busy():
		return false
	if raised:
		if is_dead or shields <= 0 or _secondary_stats == null:
			return false
		if not using_secondary:
			switch_weapon()
		if posture == SoldierModel.Posture.PRONE:
			posture = SoldierModel.Posture.CROUCHED
		weapon_slung = false
		release_crate()
	shield_raised = raised
	Sfx.play_at(&"reload", global_position + Vector3.UP, -10.0)
	shield_changed.emit(raised)
	return true


## Vrai si le bouclier est tenu devant l'opérateur : levé, et pas occupé à un
## geste, une escalade, une caisse ou une poussée.
func is_shield_up() -> bool:
	return shield_raised and not is_dead and _gesture == null and not _climbing and not _hopping \
			and not is_handling_crate() and posture != SoldierModel.Posture.PRONE and perched_on == null


## Point où le segment de tir `from` → `to` est arrêté par un bouclier levé
## (le plus proche du tireur), ou `Vector3.INF` si aucun ne le coupe. Protège
## le porteur et ceux qui s'abritent derrière lui.
static func shield_in_the_way(tree: SceneTree, from: Vector3, to: Vector3) -> Vector3:
	var best := Vector3.INF
	for node in tree.get_nodes_in_group(&"shield_bearers"):
		var unit := node as Commando
		if unit == null or not unit.is_shield_up():
			continue
		var stop := unit._model.shield_blocks(from, to)
		if stop != Vector3.INF and from.distance_to(stop) < from.distance_to(best):
			best = stop
	return best


## Met à jour l'état de sélection et l'anneau au sol.
func set_selected(value: bool) -> void:
	if is_selected == value or (value and is_dead):
		return
	is_selected = value
	_ring.visible = value
	selected_changed.emit(value)


## Redescend de l'obstacle du côté le plus proche de `toward`, puis appelle
## `then`. Renvoie faux s'il n'y a aucun côté praticable. D'une corniche, on
## repasse par un objet accessible depuis le sol s'il y en a un ; sinon, on
## saute.
func _descend(toward: Vector3, then: Callable) -> bool:
	if not perched_on.climbable_from_ground:
		var route := _route_to_ground(toward)
		if not route.is_empty():
			_walk_across(route, _descend.bind(toward, then))
			return true
	var access := perched_on.get_nearest_access(toward)
	if not access["found"]:
		return false
	var obstacle := perched_on
	perched_on = null
	_hop(access["point"], func() -> void:
		obstacle.occupant = null
		then.call())
	return true


## Obstacles qu'on peut atteindre depuis `from` sans toucher le sol, en
## passant par des obstacles libres : {obstacle: obstacle précédent}.
func _perch_graph(from: Climbable) -> Dictionary:
	var previous: Dictionary = {from: null}
	var queue: Array[Climbable] = [from]
	var all := get_tree().get_nodes_in_group(&"climbables")
	while not queue.is_empty():
		var current: Climbable = queue.pop_front()
		for node in all:
			var next := node as Climbable
			if next == null or previous.has(next) or not current.can_reach(next):
				continue
			if (next.occupant != null and next.occupant != self) or next.handler != null:
				continue
			previous[next] = current
			queue.append(next)
	return previous


## Chemin de `from` (exclu) à `to` (inclus) dans un graphe de `_perch_graph`.
static func _path_in(previous: Dictionary, from: Climbable, to: Climbable) -> Array[Climbable]:
	var route: Array[Climbable] = []
	var current := to
	while current != from:
		route.push_front(current)
		current = previous[current]
	return route


## Suite d'obstacles libres menant de `from` à `to` sans toucher le sol
## (`from` exclu, `to` inclus) ; vide s'il n'y en a pas.
func _route_across(from: Climbable, to: Climbable) -> Array[Climbable]:
	var previous := _perch_graph(from)
	if not previous.has(to) or to == from:
		return []
	return _path_in(previous, from, to)


## Depuis l'obstacle occupé, chemin vers l'obstacle accessible depuis le sol
## dont la descente est la plus proche de `toward` ; vide s'il n'y en a pas.
func _route_to_ground(toward: Vector3) -> Array[Climbable]:
	var previous := _perch_graph(perched_on)
	var best: Climbable = null
	var best_distance := INF
	for node: Climbable in previous:
		if node == perched_on or not node.climbable_from_ground:
			continue
		var access := node.get_nearest_access(toward)
		if not access["found"]:
			continue
		var distance := (access["point"] as Vector3).distance_squared_to(toward)
		if distance < best_distance:
			best_distance = distance
			best = node
	return [] as Array[Climbable] if best == null else _path_in(previous, perched_on, best)


## Obstacle accessible depuis le sol, le plus proche de l'unité, d'où l'on
## peut rejoindre `target` sans toucher le sol ; null s'il n'y en a pas.
func _nearest_entry(target: Climbable) -> Climbable:
	var best: Climbable = null
	var best_distance := INF
	for node: Climbable in _perch_graph(target):
		if node == target or not node.climbable_from_ground or node.occupant != null or node.handler != null:
			continue
		var access := node.get_nearest_access(global_position)
		if not access["found"]:
			continue
		var distance := (access["point"] as Vector3).distance_squared_to(global_position)
		if distance < best_distance:
			best_distance = distance
			best = node
	return best


## Suite d'une escalade en deux temps : de l'obstacle atteint jusqu'à `target`.
func _continue_across(target: Climbable) -> void:
	if perched_on == null or is_dead:
		return
	var route := _route_across(perched_on, target)
	if not route.is_empty():
		_walk_across(route)


## Passe de l'obstacle occupé aux obstacles de `route`, l'un après l'autre,
## sans toucher le sol : à pied entre voisins de même hauteur, en grimpant ou
## en redescendant sinon. Appelle `then` au bout du chemin.
func _walk_across(route: Array[Climbable], then: Callable = Callable()) -> void:
	var target: Climbable = route[0]
	_set_order(null)
	var origin := perched_on
	perched_on = null
	target.occupant = self
	var arrived := func() -> void:
		origin.occupant = null
		if is_dead:
			return
		perched_on = target
		# Étape suivante, si elle est toujours libre.
		var rest := route.slice(1)
		if rest.is_empty():
			if then.is_valid():
				then.call()
		elif rest[0].occupant == null or rest[0].occupant == self:
			_walk_across(rest, then)
	if not origin.is_adjacent_to(target):
		_hop(target.get_top_position(), arrived)
		return
	_hopping = true
	velocity = Vector3.ZERO
	var from := global_position
	var to := target.get_top_position()
	var flat := to - from
	flat.y = 0.0
	if flat.length_squared() > 0.0001:
		rotation.y = atan2(-flat.x, -flat.z)
	_running = false
	# Pas prudents sur les caisses : plus lent qu'au sol, à cadence de marche.
	var speed := _current_speed() * CRATE_WALK_RATIO
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		global_position = from.lerp(to, t)
		_model.posture = posture
		_model.move_ratio = 1.0
	, 0.0, 1.0, from.distance_to(to) / speed)
	tween.tween_callback(func() -> void:
		_hopping = false
		_model.move_ratio = 0.0
		arrived.call())


## Monte ou descend d'un geste jusqu'à `to` (marchepied d'une porte
## d'appareil), puis appelle `done`. Renvoie faux si l'unité ne peut pas.
func step_up(to: Vector3, done: Callable = Callable()) -> bool:
	if is_dead or _hopping or perched_on:
		return false
	_hop(to, func() -> void:
		if done.is_valid():
			done.call())
	return true


## Escalade scriptée (montée ou descente) : pendant sa durée, l'unité ne
## reçoit aucun ordre et n'est pas déplacée par la physique. Le corps suit des
## courbes calées sur l'animation du modèle (`SoldierModel.climb_progress`).
func _hop(to: Vector3, done: Callable) -> void:
	_hopping = true
	_climbing = true
	if _order is MoveOrder:
		_set_order(null)
	velocity = Vector3.ZERO
	posture = SoldierModel.Posture.STANDING
	var from := global_position
	var flat := to - from
	flat.y = 0.0
	if flat.length_squared() > 0.0001:
		rotation.y = atan2(-flat.x, -flat.z)
	# Se relever et passer l'arme à la bretelle avant de grimper.
	_model.weapon_slung = true
	_model.move_ratio = 0.0
	while not is_dead and (_model.is_changing_posture() or not _model.is_weapon_slung()):
		await get_tree().physics_frame
	if is_dead:
		_hopping = false
		_climbing = false
		return
	var going_up := to.y > from.y
	var jumping := not going_up and from.y - to.y > JUMP_MIN_DROP
	var forward_keys := CLIMB_UP_FORWARD if going_up else CLIMB_DOWN_FORWARD
	var height_keys := CLIMB_UP_HEIGHT if going_up else CLIMB_DOWN_HEIGHT
	_model.climb_descending = not going_up
	_model.climb_jump = jumping
	_model.climb_progress = 0.0
	var landed := [false]
	var duration := stats.climb_time if going_up else (stats.jump_time if jumping else stats.descend_time)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		var progress := _jump_progress(t) if jumping else Vector2(SoldierModel.sample_keys(forward_keys, t), SoldierModel.sample_keys(height_keys, t))
		global_position = Vector3(lerpf(from.x, to.x, progress.x), lerpf(from.y, to.y, progress.y), lerpf(from.z, to.z, progress.x))
		_model.climb_progress = t
		if jumping and t >= JUMP_LANDING and not landed[0]:
			landed[0] = true
			_on_jump_landed()
	, 0.0, 1.0, duration)
	tween.tween_callback(func() -> void:
		_hopping = false
		_climbing = false
		_model.climb_progress = -1.0
		if not is_dead:
			done.call())


## Avancement d'un saut à l'instant `t` : (part du trajet horizontal, part
## du dénivelé descendue).
static func _jump_progress(t: float) -> Vector2:
	if t < JUMP_TAKEOFF:
		return Vector2(SoldierModel.sample_keys(JUMP_PREP_FORWARD, t), SoldierModel.sample_keys(JUMP_PREP_HEIGHT, t))
	if t >= JUMP_LANDING:
		return Vector2.ONE
	var u := (t - JUMP_TAKEOFF) / (JUMP_LANDING - JUMP_TAKEOFF)
	var start_forward: float = JUMP_PREP_FORWARD[JUMP_PREP_FORWARD.size() - 1]
	var start_height: float = JUMP_PREP_HEIGHT[JUMP_PREP_HEIGHT.size() - 1]
	# Chute libre : hauteur du second degré, de la vitesse d'impulsion (vers
	# le haut) jusqu'au sol.
	var height := start_height - JUMP_LIFT * u + (1.0 - start_height + JUMP_LIFT) * u * u
	return Vector2(lerpf(start_forward, 1.0, u), height)


## Réception d'un saut : bruit sourd (son et bruit signalé aux alentours).
func _on_jump_landed() -> void:
	Sfx.play_at(&"fall", global_position, -8.0)
	EventBus.noise_emitted.emit(global_position, stats.jump_noise_radius, &"jump")


## Vrai si `enemy` est à portée de lancer, avec une ligne de vue dégagée.
func _can_throw_at(enemy: Enemy) -> bool:
	var offset := enemy.global_position - global_position
	offset.y = 0.0
	return offset.length() <= stats.throw_range and _has_line_of_fire(enemy)


func _release_knife(enemy: Enemy) -> void:
	throwing_knives -= 1
	EventBus.unit_ammo_changed.emit(self)
	var offset := enemy.global_position - global_position
	offset.y = 0.0
	var distance := offset.length()
	var chance := 1.0
	if distance > stats.throw_sure_range:
		chance = lerpf(1.0, stats.throw_hit_chance_far, inverse_lerp(stats.throw_sure_range, stats.throw_range, minf(distance, stats.throw_range)))
	var hand := global_position + Vector3.UP * (_weapon_height() + 0.25) + global_basis.x * 0.15 - global_basis.z * 0.3
	ThrownKnife.spawn(get_tree().current_scene, hand, enemy, GameRng.chance(self, chance), global_position)
	Sfx.play_at(&"whoosh", hand, -6.0)


## Coup porté par `enemy` au corps à corps : l'opérateur pare si le joueur
## a pressé la touche de parade juste avant (`ready_parry`) ; avec la parade
## automatique (option), il pare ou esquive si le tirage le permet ; sinon il
## encaisse. Occupé (geste, escalade, caisse, couché), il encaisse toujours.
## Renvoie vrai si le coup est évité. Une pose de charge ou des soins sont
## abandonnés pour se défendre.
func defend_against(enemy: Enemy) -> bool:
	if is_dead:
		return false
	_call_backup(enemy)
	var busy := (_gesture != null and not _gesture.interruptible) or _hopping or perched_on != null \
			or is_handling_crate() or posture == SoldierModel.Posture.PRONE or _model.is_changing_posture()
	if busy:
		return super(enemy)
	if _parry_left > 0.0:
		# Touche pressée au bon moment : paré à coup sûr.
		_parry_left = 0.0
		_start(DefendGesture.new(self, enemy, false))
		return true
	if not auto_parry:
		return super(enemy)
	var roll := GameRng.of(self).randf()
	if roll >= stats.parry_chance + stats.dodge_chance:
		return super(enemy)
	_start(DefendGesture.new(self, enemy, roll >= stats.parry_chance))
	return true


## Coéquipiers inoccupés (sans ordre ni geste) à moins de `BACKUP_RANGE` :
## ils accourent pour assommer `enemy`, qui frappe cet opérateur.
func _call_backup(enemy: Enemy) -> void:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var mate := node as Commando
		if mate == null or mate == self or mate.is_dead or mate._order != null or mate._gesture != null:
			continue
		if mate.hostage or mate.perched_on or mate.is_handling_crate():
			continue
		if mate.global_position.distance_to(global_position) > BACKUP_RANGE:
			continue
		mate.melee(enemy, MeleeKind.KNOCKOUT, true)


## Touche de parade : le prochain coup reçu dans `PARRY_WINDOW` secondes est
## paré. Renvoie faux si c'est trop tôt depuis le dernier appui.
func ready_parry() -> bool:
	if is_dead or _parry_cooldown > 0.0:
		return false
	_parry_left = PARRY_WINDOW
	_parry_cooldown = PARRY_COOLDOWN
	return true


## Vrai pendant la fenêtre de parade ouverte par la touche.
func is_ready_to_parry() -> bool:
	return _parry_left > 0.0


func _update_reload(delta: float) -> void:
	if not is_reloading() or is_dead:
		return
	# On ne recharge qu'arme en main.
	if not _model.is_weapon_ready():
		return
	_reload_left -= delta
	_model.reload_progress = 1.0 - _reload_left / stats.reload_time
	if _reload_left <= 0.0:
		_reload_left = 0.0
		_model.reload_progress = -1.0
		var loaded := mini(stats.magazine_size - ammo_in_magazine, ammo_reserve)
		ammo_in_magazine += loaded
		ammo_reserve -= loaded
		EventBus.unit_ammo_changed.emit(self)


func _follow_path(delta: float) -> Vector3:
	var to_next := _walker.next_point(_agent, self, get_physics_process_delta_time()) - global_position
	to_next.y = 0.0
	if to_next.length_squared() < 0.0001:
		return Vector3.ZERO
	_face(to_next, delta)
	return to_next.normalized() * _current_speed()


func _face(direction: Vector3, delta: float) -> void:
	var target_yaw := atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-stats.turn_speed * delta))


func _weapon_height() -> float:
	match posture:
		SoldierModel.Posture.CROUCHED:
			return 0.9
		SoldierModel.Posture.PRONE:
			return 0.3
	return 1.4


## Près du corps d'un officier (mort ou assommé, pas porté), l'opérateur
## prend ses documents.
func _update_documents(delta: float) -> void:
	_documents_check_left -= delta
	if _documents_check_left > 0.0 or is_dead:
		return
	_documents_check_left = 0.25
	for node in get_tree().get_nodes_in_group(Enemy.DOCUMENTS_GROUP):
		var officer := node as Enemy
		if officer == null or officer.carrier != null or not (officer.is_dead or officer.state == Enemy.State.STUNNED):
			continue
		if officer.body_center().distance_to(global_position) <= DOCUMENTS_REACH:
			officer.set_documents(false)
			has_documents = true
			flash_message("Documents récupérés")
			Sfx.play_at(&"clink", global_position + Vector3.UP, -6.0)
			EventBus.unit_ammo_changed.emit(self)


## Blessé : santé sous `WOUNDED_SHARE`, encore en vie.
func is_wounded() -> bool:
	return not is_dead and health.health < health.max_health * WOUNDED_SHARE


## Évacuation par le convertible : l'opérateur quitte la mission, sauvé (il
## ne compte pas comme perdu) ; caché, sans physique, hors du groupe des
## opérateurs (les ennemis ne le visent plus, l'appareil ne l'attend plus).
func evacuate() -> void:
	if is_dead or is_evacuated:
		return
	stop()
	release_hostage()
	drop_body()
	_set_evacuated(true)
	evacuated.emit()


func _set_evacuated(value: bool) -> void:
	is_evacuated = value
	airborne_in = null
	visible = not value
	process_mode = Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT
	collision_layer = 0 if value else 4
	if value:
		remove_from_group(&"commandos")
		SelectionManager.remove(self)
	elif not is_in_group(&"commandos"):
		add_to_group(&"commandos")


## Ce qui manque à l'opérateur par rapport à sa dotation de départ :
## munitions de réserve (des deux armes), grenades, fumigènes, trousses de
## soins, charges. Clés : nom du lot, valeur : quantité manquante.
func missing_supplies() -> Dictionary:
	var gear := _primary_stats if _primary_stats else stats
	var missing := {}
	var reserve := stats.reserve_ammo - ammo_reserve
	if _secondary_stats:
		var holstered := _secondary_stats if not using_secondary else _primary_stats
		reserve += maxi(holstered.reserve_ammo - _holstered_ammo.y, 0)
	if reserve > 0:
		missing["munitions"] = reserve
	for entry: Array in [["grenades", gear.grenades - grenades], ["fumigènes", gear.smoke_grenades - smoke_grenades], ["assourdissantes", gear.stun_grenades - stun_grenades],
			["obus de 40 mm", gear.launcher_grenades - launcher_grenades], ["obus fumigènes", gear.launcher_smoke - launcher_smoke],
			["obus lacrymogènes", gear.launcher_gas - launcher_gas], ["cartouches de Taser", gear.tasers - tasers], ["charges de brouilleur", gear.jammers - jammers],
			["trousses", gear.medkits - medkits], ["charges", gear.explosives + mission_explosives - explosives]]:
		if int(entry[1]) > 0:
			missing[entry[0]] = int(entry[1])
	return missing


## Ravitaillement (soute du convertible) : dotation de départ rendue.
## Renvoie ce qui a été repris (voir `missing_supplies`).
func resupply() -> Dictionary:
	var missing := missing_supplies()
	if missing.is_empty():
		return missing
	var gear := _primary_stats if _primary_stats else stats
	ammo_reserve = maxi(ammo_reserve, stats.reserve_ammo)
	if _secondary_stats:
		var holstered := _secondary_stats if not using_secondary else _primary_stats
		_holstered_ammo.y = maxi(_holstered_ammo.y, holstered.reserve_ammo)
	grenades = maxi(grenades, gear.grenades)
	smoke_grenades = maxi(smoke_grenades, gear.smoke_grenades)
	stun_grenades = maxi(stun_grenades, gear.stun_grenades)
	launcher_grenades = maxi(launcher_grenades, gear.launcher_grenades)
	launcher_smoke = maxi(launcher_smoke, gear.launcher_smoke)
	launcher_gas = maxi(launcher_gas, gear.launcher_gas)
	tasers = maxi(tasers, gear.tasers)
	jammers = maxi(jammers, gear.jammers)
	medkits = maxi(medkits, gear.medkits)
	explosives = maxi(explosives, gear.explosives + mission_explosives)
	EventBus.unit_ammo_changed.emit(self)
	Sfx.play_at(&"clink", global_position + Vector3.UP, -4.0)
	return missing


## Portée de tir effective (m). Depuis un convertible en vol stationnaire, un
## fusil de précision (portée d'au moins `MARKSMAN_RANGE`) porte plus loin
## grâce à la hauteur : +1/`AIR_RANGE_HEIGHT` par mètre, jusqu'à
## `AIR_RANGE_MAX` fois.
func fire_range() -> float:
	if airborne_in and stats.fire_range >= MARKSMAN_RANGE:
		var height := global_position.y - airborne_in.ground_y
		return stats.fire_range * minf(1.0 + height / AIR_RANGE_HEIGHT, AIR_RANGE_MAX)
	return stats.fire_range


## Part de la précision qui reste au tireur : depuis un convertible en vol,
## les vibrations la réduisent, d'autant plus que l'appareil vient de bouger ;
## une tempête aussi (`WeatherParticles.aim_factor_of`).
func steadiness() -> float:
	var weather := WeatherParticles.aim_factor_of(get_tree())
	if airborne_in:
		return airborne_in.steadiness() * weather
	if is_instance_valid(deck_of):
		return deck_of.steadiness() * weather
	return weather


func _has_line_of_fire(enemy: Enemy) -> bool:
	var from := global_position + Vector3.UP * _weapon_height()
	var to := enemy.global_position + Vector3.UP * 1.2
	var query := PhysicsRayQueryParameters3D.create(from, to, MASK_OCCLUDERS)
	if airborne_in:
		# Depuis la soute en vol : porte fermée, aucun tir ; porte ouverte, on
		# tire par l'ouverture (la coque ne compte plus).
		if airborne_in.is_ramp_closed:
			return false
		query.exclude = airborne_in.body_rids()
	elif riding:
		query.exclude = riding.body_rids()
	elif fires_over_rail():
		query.exclude = deck_of.body_rids()
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _fire(enemy: Enemy, distance: float) -> void:
	if _swimming or _shore_left > 0.0:
		return
	if fires_shells():
		_fire_shell(enemy.global_position, distance)
		return
	_fire_cooldown = stats.fire_interval
	ammo_in_magazine -= 1
	EventBus.unit_ammo_changed.emit(self)
	var forward := -global_basis.z
	var muzzle := global_position + Vector3.UP * _weapon_height() + forward * 0.7
	var aim := enemy.global_position + Vector3.UP * 1.2
	var chance := lerpf(stats.hit_chance_near, stats.hit_chance_far, clampf(distance / fire_range(), 0.0, 1.0)) * steadiness()
	var ignored: Array[RID] = [get_rid(), enemy.get_rid()]
	if airborne_in:
		ignored.append_array(airborne_in.body_rids())
	if riding:
		ignored.append_array(riding.body_rids())
	ignored.append_array(sight_exclusions())
	if hostage:
		ignored.append(hostage.get_rid())
	# Ennemi en partie à couvert : plus dur à toucher, et la balle manquée
	# finit souvent dans l'abri.
	last_cover = Cover.measure(get_world_3d(), muzzle, enemy.global_position, SoldierModel.Posture.STANDING, ignored)
	chance *= last_cover.hit_factor()
	# Fumée sur la ligne de tir : il tire au jugé (pas avec une lunette
	# thermique, qui voit au travers).
	if SmokeCloud.blocks_sight(get_tree(), muzzle, aim) and not thermal_sight():
		chance *= SMOKE_AIM_FACTOR
	var hit := GameRng.chance(self, chance)
	EventBus.shot_fired.emit(self, true, hit)
	var scene := get_tree().current_scene as Node3D
	if not hit and last_cover.miss_hits_cover(GameRng.of(self)):
		aim = ShotImpact.stray(scene, muzzle, last_cover.hidden_point, ignored, stats.damage_at(distance), global_position)
	elif not hit:
		var side := global_basis.x * (0.5 + GameRng.of(self).randf() * 0.5) * GameRng.side(self)
		# La balle manquée file jusqu'au premier obstacle, ou à la première
		# unité, derrière la cible.
		aim = ShotImpact.stray(scene, muzzle, aim + side, ignored, stats.damage_at(distance), global_position)
	else:
		ShotImpact.hit(scene, enemy, aim, muzzle, stats.damage_at(distance), false)
	Tracer.spawn(scene, muzzle, aim, Color(0.6, 0.9, 1.0))
	_model.play_shot()
	if _model.has_pump():
		# Bruit de la pompe, manœuvrée juste après le coup.
		get_tree().create_timer(SoldierModel.PUMP_DELAY, false).timeout.connect(func() -> void:
			if is_instance_valid(self) and not is_dead:
				Sfx.play_at(&"reload", global_position + Vector3.UP, -6.0))
	if stats.suppressed:
		Sfx.play_at(&"shot_suppressed", muzzle, -4.0)
	else:
		Sfx.play_at(&"shot", muzzle)
	EventBus.noise_emitted.emit(global_position, stats.gunshot_noise_radius, &"gunshot")
	if hit:
		enemy.take_hit(stats.damage_at(distance), global_position)


## Ordonne une rafale de tir libre sur `target` (mur, objet, sol) : l'unité
## s'approche à portée, puis tire `FireAtOrder.BURST` coups. Renvoie faux si
## elle ne peut pas tirer.
func fire_at(target: Vector3, run: bool = false) -> bool:
	if is_dead or _hopping:
		return false
	if carried_body:
		flash_message(CARRY_BUSY)
		return false
	if not _ready_to_fire():
		flash_hint(Hint.NO_AMMO)
		return false
	# Lance-grenades : il tire d'où il est, sur un point à portée d'obus.
	if fires_shells() and not shell_reaches(target):
		flash_hint(Hint.TOO_CLOSE if shell_too_close(target) else Hint.OUT_OF_RANGE)
		return false
	weapon_slung = false
	_set_order(FireAtOrder.new(self, target, run))
	return true


## Obstacles et cibles qu'une balle tirée librement peut frapper : sol, murs
## et caisses, ennemis debout ou au sol.
const MASK_FREE_FIRE := 0b11011
## Écart (m, à 10 m) d'une balle tirée librement, selon la précision.
const FREE_FIRE_SPREAD := 0.35


## Un coup de tir libre vers `point` : la balle file jusqu'au premier
## obstacle ; un ennemi est blessé, un objet destructible (`take_shot`)
## encaisse les dégâts.
func _fire_at_point(point: Vector3) -> void:
	if _swimming or _shore_left > 0.0:
		return
	if fires_shells():
		_fire_shell(point, Vector2(point.x - global_position.x, point.z - global_position.z).length())
		return
	_fire_cooldown = stats.fire_interval
	ammo_in_magazine -= 1
	EventBus.unit_ammo_changed.emit(self)
	var forward := -global_basis.z
	var muzzle := global_position + Vector3.UP * _weapon_height() + forward * 0.7
	var aim := point
	EventBus.shot_fired.emit(self, false, false)
	if aim.distance_to(muzzle) < 1.0:
		aim = muzzle + forward * 2.0
	var distance := Vector2(aim.x - muzzle.x, aim.z - muzzle.z).length()
	# Écart aléatoire, plus grand de loin et avec une arme peu précise.
	var sloppiness := 1.0 - lerpf(stats.hit_chance_near, stats.hit_chance_far, clampf(distance / fire_range(), 0.0, 1.0)) * steadiness()
	var spread := FREE_FIRE_SPREAD * (0.3 + sloppiness) * distance / 10.0
	var rng := GameRng.of(self)
	aim += Vector3(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread) * 0.6, rng.randf_range(-spread, spread))
	var direction := (aim - muzzle).normalized()
	var excluded: Array[RID] = [get_rid()]
	if hostage:
		excluded.append(hostage.get_rid())
	excluded.append_array(sight_exclusions())
	var query := PhysicsRayQueryParameters3D.create(muzzle, aim + direction * ShotImpact.MISS_RANGE, MASK_FREE_FIRE, excluded)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var scene := get_tree().current_scene as Node3D
	var end := aim + direction * 4.0
	if not hit.is_empty():
		end = hit["position"]
		var damage := stats.damage_at(distance)
		var target := hit["collider"] as Node
		if target is Enemy and not (target as Enemy).is_dead:
			ShotImpact.hit(scene, target as Node3D, end, muzzle, damage, false)
			(target as Enemy).take_hit(damage, global_position)
		else:
			# Impact visible (éclats, trace) et audible, même au silencieux.
			ShotImpact.impact(scene, end, hit["normal"], target)
			EventBus.noise_emitted.emit(end, ShotImpact.IMPACT_NOISE_RADIUS, &"impact")
			if target and target.has_method(&"take_shot"):
				target.call(&"take_shot", damage, end, muzzle)
	Tracer.spawn(scene, muzzle, end, Color(0.6, 0.9, 1.0))
	_model.play_shot()
	if stats.suppressed:
		Sfx.play_at(&"shot_suppressed", muzzle, -4.0)
	else:
		Sfx.play_at(&"shot", muzzle)
	EventBus.noise_emitted.emit(global_position, stats.gunshot_noise_radius, &"gunshot")


func _current_speed() -> float:
	var hurt := WOUNDED_SPEED if is_limping() else 1.0
	if carried_body:
		return stats.walk_speed * CARRY_SPEED * hurt
	if hostage:
		return stats.walk_speed * HOSTAGE_SPEED * hurt
	var shield := SHIELD_SPEED if shield_raised else 1.0
	match posture:
		SoldierModel.Posture.CROUCHED:
			return stats.crouch_speed * shield * hurt
		SoldierModel.Posture.PRONE:
			return stats.crawl_speed * (WOUNDED_CRAWL if is_limping() else 1.0)
	if shield_raised:
		return stats.walk_speed * shield * hurt
	return (stats.run_speed if _running and not winded else stats.walk_speed) * hurt


func _on_health_changed(current: float, _maximum: float) -> void:
	if current < _last_health and current > 0.0:
		_model.play_hit()
		Sfx.play_at(&"hit", global_position + Vector3.UP, -4.0)
	_last_health = current
	EventBus.unit_damaged.emit(self, health.max_health - health.health)


func _on_died() -> void:
	is_dead = true
	_traversal.cancel()
	Sfx.play_at(&"fall", global_position, -2.0)
	_cancel_actions()
	release_hostage()
	drop_body()
	_reload_left = 0.0
	_model.reload_progress = -1.0
	remove_from_group(&"commandos")
	collision_layer = 0
	_agent.avoidance_enabled = false
	_model.is_dead = true
	var callsign := get_node_or_null(^"Callsign") as Label3D
	if callsign:
		callsign.visible = false
	_flash_left = 0.0
	SelectionManager.remove(self)
	EventBus.unit_died.emit(self)


## Sauvegarde rapide (`QuickSave`) : en plus de l'état d'`Unit`, armes,
## munitions, équipement et bouclier.
func save_state() -> Dictionary:
	var data := super()
	data.merge({
		"rng": GameRng.save(self),
		"using_secondary": using_secondary, "ammo": Vector2i(ammo_in_magazine, ammo_reserve),
		"holstered_ammo": _holstered_ammo, "weapon_slung": weapon_slung, "shield_raised": shield_raised,
		"evacuated": is_evacuated, "documents": has_documents,
		"throwing_knives": throwing_knives, "grenades": grenades, "smoke_grenades": smoke_grenades, "stun_grenades": stun_grenades, "launcher_grenades": launcher_grenades,
		"launcher_smoke": launcher_smoke, "launcher_gas": launcher_gas, "tasers": tasers, "jammers": jammers, "hatchets": hatchets, "explosives": explosives,
		"medkits": medkits, "shields": shields, "grapnels": grapnels,
		"carried_body": String(carried_body.get_path()) if carried_body else "",
		"disguise": _disguise, "stamina": stamina, "winded": winded, "lamp_on": lamp_on,
		"reload_left": _reload_left, "swimming": _swimming, "diving": _diving, "air": air, "wade": _wade,
		"drip_left": _drip_left, "shore_left": _shore_left, "diver": _diver,
		"perched_on": String(perched_on.get_path()) if is_instance_valid(perched_on) else "",
		"hostage": String(hostage.get_path()) if is_instance_valid(hostage) else "",
	})
	return data


func load_state(data: Dictionary) -> void:
	stop()
	GameRng.load(self, data.get("rng"))
	release_crate()
	# L'otage reprend l'état sauvegardé (le sien) : on le lâche sans plus.
	_drop_hostage()
	# Le corps porté aussi ; on reprend celui de la sauvegarde une fois tous
	# les états rendus.
	carried_body = null
	var carried_path: String = data.get("carried_body", "")
	if not carried_path.is_empty():
		_relift_body.call_deferred(NodePath(carried_path))
	super(data)
	if is_dead:
		return
	has_documents = data.get("documents", false)
	# Tenue de nageur enfilée en mission (`suit_up_diver`).
	if data.get("diver", _diver) and not _diver:
		_diver = true
		can_swim = true
		_dress_as_diver()
	stamina = data.get("stamina", 1.0)
	winded = data.get("winded", false)
	var look: Dictionary = data.get("disguise", {})
	if look != _disguise:
		if look.is_empty():
			disguised = false
			_disguise = {}
			_model.outfit = profile
		else:
			wear_disguise(look)
	var gone: bool = data.get("evacuated", false)
	if gone != is_evacuated:
		_set_evacuated(gone)
		evacuated.emit()
	if data.get("using_secondary", using_secondary) != using_secondary:
		switch_weapon()
	var ammo: Vector2i = data.get("ammo", Vector2i(ammo_in_magazine, ammo_reserve))
	ammo_in_magazine = ammo.x
	ammo_reserve = ammo.y
	_holstered_ammo = data.get("holstered_ammo", _holstered_ammo)
	throwing_knives = data.get("throwing_knives", throwing_knives)
	grenades = data.get("grenades", grenades)
	smoke_grenades = data.get("smoke_grenades", smoke_grenades)
	stun_grenades = data.get("stun_grenades", stun_grenades)
	launcher_grenades = data.get("launcher_grenades", launcher_grenades)
	launcher_smoke = data.get("launcher_smoke", launcher_smoke)
	launcher_gas = data.get("launcher_gas", launcher_gas)
	tasers = data.get("tasers", tasers)
	jammers = data.get("jammers", jammers)
	hatchets = data.get("hatchets", hatchets)
	explosives = data.get("explosives", explosives)
	medkits = data.get("medkits", medkits)
	shields = data.get("shields", shields)
	grapnels = data.get("grapnels", grapnels)
	weapon_slung = data.get("weapon_slung", weapon_slung)
	set_shield(data.get("shield_raised", false))
	# Lampe du HK45 : rendue telle qu'elle était (signale le changement).
	var lamp: bool = data.get("lamp_on", false) and has_lamp()
	if lamp != lamp_on:
		lamp_on = lamp
		_model.lamp_on = lamp
		weapon_changed.emit(using_secondary)
	_reload_left = data.get("reload_left", 0.0)
	# À la nage, et sous la surface s'il plongeait.
	_swimming = data.get("swimming", false)
	_wade = data.get("wade", 0.0)
	_drip_left = data.get("drip_left", 0.0)
	_shore_left = data.get("shore_left", 0.0)
	_set_diving(_swimming and data.get("diving", false))
	air = data.get("air", 1.0)
	EventBus.unit_ammo_changed.emit(self)


## Liens avec d'autres nœuds, une fois tous les états rendus (`QuickSave`) :
## l'objet où il est perché, son otage.
func relink_state(data: Dictionary) -> void:
	if is_instance_valid(perched_on) and perched_on.occupant == self:
		perched_on.occupant = null
	perched_on = null
	if is_dead:
		return
	var perch: String = data.get("perched_on", "")
	if not perch.is_empty():
		perched_on = get_node_or_null(NodePath(perch)) as Climbable
		if perched_on:
			perched_on.occupant = self
	var held: String = data.get("hostage", "")
	if not held.is_empty():
		take_hostage(get_node_or_null(NodePath(held)) as Enemy)


## Ce qui empêche de sauvegarder en ce moment (geste ou trajet scripté, qui
## ne se reprendrait pas à mi-chemin), ou vide.
func save_blocker() -> String:
	if is_dead or is_evacuated:
		return ""
	if _hopping or _climbing or is_traversing():
		return "%s grimpe" % display_name
	if _gesture != null and not _gesture.as_call().is_valid():
		return "%s finit son geste" % display_name
	if is_instance_valid(airborne_in) and airborne_in.is_moving:
		return "%s est en vol" % display_name
	return ""


## Ordre ou geste en cours, sous la forme de l'appel qui le redonnerait
## (invalide : aucun).
func current_call() -> Callable:
	if is_dead:
		return Callable()
	if _gesture != null and _gesture.as_call().is_valid():
		return _gesture.as_call()
	return _order.as_call() if _order != null else Callable()


## Signale, pendant un ordre, pourquoi l'opérateur ne tire pas ou ne lance
## pas encore (à rappeler à chaque image tant que cela dure).
func report_hint(hint: Hint) -> void:
	_hint = hint
	_hint_frame = Engine.get_physics_frames()


## Affiche un instant pourquoi un ordre est refusé.
func flash_hint(hint: Hint) -> void:
	# À la nage, ce n'est pas la munition qui manque.
	if hint == Hint.NO_AMMO and (_swimming or _shore_left > 0.0):
		flash_message(SWIM_BUSY if _swimming else SHORE_BUSY)
		return
	_flash = hint
	_flash_left = FLASH_TIME


## Affiche un instant un message libre (raison d'un refus détaillée).
func flash_message(text: String) -> void:
	flash_hint(Hint.MESSAGE)
	_flash_text = text


## Texte affiché en ce moment sous l'indicatif (vide si aucun).
func hint_text() -> String:
	var hint := current_hint()
	if hint == Hint.MESSAGE:
		return _flash_text
	return HINT_TEXTS[hint] if hint != Hint.NONE else ""


## Raison affichée en ce moment (`Hint.NONE` si aucune).
func current_hint() -> Hint:
	if _hint != Hint.NONE and Engine.get_physics_frames() - _hint_frame <= 2:
		return _hint
	return _flash if _flash_left > 0.0 else Hint.NONE


func _process(delta: float) -> void:
	_flash_left = maxf(_flash_left - delta, 0.0)
	_parry_left = maxf(_parry_left - delta, 0.0)
	_parry_cooldown = maxf(_parry_cooldown - delta, 0.0)
	if _hint_label == null:
		return
	var hint := Hint.NONE if is_dead else current_hint()
	_hint_label.visible = hint != Hint.NONE
	if hint != Hint.NONE:
		_hint_label.text = hint_text()

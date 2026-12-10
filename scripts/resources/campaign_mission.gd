@tool
class_name CampaignMission
extends Resource
## Une mission d'une campagne (`CampaignInfo`) : un nœud du graphe, qui
## renvoie à une carte du catalogue (`LevelCatalog`).
##
## La progression d'une campagne est une liste de faits (`StringName`) :
## « <id>:played » au lancement d'une mission, « <id>:success » ou
## « <id>:failure » à sa fin, plus les faits ajoutés par ses effets
## (« bonus:… », « alert:… »…). Conditions et effets s'écrivent avec ces
## faits ; `fact` les construit.

## Identifiant unique dans la campagne (« tower », « silentpass »…).
@export var id: StringName = &""
## Scène de la carte (`scenes/levels/<nom>/<nom>.tscn`).
@export_file("*.tscn") var scene: String = ""
## Chapitre (1, 2…), pour la carte d'opérations.
@export var chapter: int = 1
## Tous ces faits doivent être acquis pour la débloquer (vide : dès le début).
@export var requires_all: Array[StringName] = []
## Au moins un de ces faits doit être acquis (vide : pas de condition).
@export var requires_any: Array[StringName] = []
## Un seul de ces faits suffit à la fermer : choix exclusif (« col:played »
## ferme la ligne de front), ou branche rendue sans objet.
@export var excludes: Array[StringName] = []
## Facultative : la campagne peut se finir sans elle.
@export var optional: bool = false
## Mission finale : sa réussite gagne la campagne.
@export var final: bool = false
## Faits qui durcissent la mission (ennemi alerté par un échec passé) ou
## la facilitent (avantage gagné ailleurs) : vigilance des sentinelles
## (`CampaignInfo.vigilance_for`).
@export var hardened_by: Array[StringName] = []
@export var eased_by: Array[StringName] = []
## Faits ajoutés à la réussite, à l'échec.
@export var on_success: Array[StringName] = []
@export var on_failure: Array[StringName] = []
## Textes : avant la mission, après une réussite, après un échec.
@export_multiline var briefing: String = ""
@export_multiline var success_text: String = ""
@export_multiline var failure_text: String = ""


## Fait « <id>:<what> » (« played », « success », « failure »).
static func fact(mission_id: StringName, what: String) -> StringName:
	return StringName("%s:%s" % [mission_id, what])


func played_fact() -> StringName:
	return fact(id, "played")


func success_fact() -> StringName:
	return fact(id, "success")


func failure_fact() -> StringName:
	return fact(id, "failure")


## Titre de la carte (catalogue), ou l'identifiant à défaut.
func title() -> String:
	var path := MissionInfo.path_for(scene)
	if ResourceLoader.exists(path):
		var info := load(path) as MissionInfo
		if info and not info.title.is_empty():
			return info.title
	return String(id)

@tool
class_name CampaignInfo
extends Resource
## Une campagne : un graphe de missions (`CampaignMission`) reliées par des
## conditions. Rangée dans `campaigns/<nom>.tres`, listée par `all` (onglet
## « Campagnes » du choix de carte).
##
## L'état de chaque mission se calcule à partir des faits de la progression
## (voir `CampaignMission`) : rien d'autre n'est sauvegardé.

## Dossier des campagnes.
const DIR := "res://campaigns"

enum Status {
	## Conditions pas encore remplies.
	LOCKED,
	## Jouable maintenant.
	AVAILABLE,
	## Fermée par un choix exclusif ou une branche sans objet.
	CLOSED,
	## Jouée : réussie, ratée.
	SUCCEEDED,
	FAILED,
}

@export var title: String = ""
@export_multiline var description: String = ""
## Place dans l'onglet « Campagnes » (croissant).
@export var order: int = 0
## Recrues en réserve au début de la campagne (`CampaignRoster`).
@export var recruits: int = 3
@export var missions: Array[CampaignMission] = []


## Campagnes du dossier `dir`, dans l'ordre de l'onglet.
static func all(dir: String = DIR) -> Array[CampaignInfo]:
	var result: Array[CampaignInfo] = []
	if not DirAccess.dir_exists_absolute(dir):
		return result
	for file in DirAccess.get_files_at(dir):
		# Exporté, un `.tres` devient `.tres.remap`.
		var path := dir.path_join(file.trim_suffix(".remap"))
		if path.get_extension() != "tres":
			continue
		var campaign := load(path) as CampaignInfo
		if campaign:
			result.append(campaign)
	result.sort_custom(func(a: CampaignInfo, b: CampaignInfo) -> bool:
		return a.order < b.order if a.order != b.order else a.title < b.title)
	return result


## Mission d'identifiant `id`, ou null.
func mission(id: StringName) -> CampaignMission:
	for entry in missions:
		if entry and entry.id == id:
			return entry
	return null


## État de `entry` d'après les faits `facts`.
func status_of(entry: CampaignMission, facts: Array[StringName]) -> Status:
	if facts.has(entry.success_fact()):
		return Status.SUCCEEDED
	# Lancée sans résultat : comptée comme un échec (abandon, plantage).
	if facts.has(entry.failure_fact()) or facts.has(entry.played_fact()):
		return Status.FAILED
	for blocker in entry.excludes:
		if facts.has(blocker):
			return Status.CLOSED
	for needed in entry.requires_all:
		if not facts.has(needed):
			return Status.LOCKED
	if not entry.requires_any.is_empty():
		var any := false
		for needed in entry.requires_any:
			if facts.has(needed):
				any = true
				break
		if not any:
			return Status.LOCKED
	return Status.AVAILABLE


## Missions jouables maintenant, dans l'ordre de la campagne.
func available(facts: Array[StringName]) -> Array[CampaignMission]:
	var result: Array[CampaignMission] = []
	for entry in missions:
		if entry and status_of(entry, facts) == Status.AVAILABLE:
			result.append(entry)
	return result


## Vrai si une mission finale a été réussie.
func is_won(facts: Array[StringName]) -> bool:
	for entry in missions:
		if entry and entry.final and facts.has(entry.success_fact()):
			return true
	return false


## Vrai si la campagne ne peut plus avancer : ni gagnée, ni mission jouable.
func is_stuck(facts: Array[StringName]) -> bool:
	return not is_won(facts) and available(facts).is_empty()


## Faits à ajouter à la fin de `entry` : résultat et effets.
static func result_facts(entry: CampaignMission, success: bool) -> Array[StringName]:
	var result: Array[StringName] = [entry.success_fact() if success else entry.failure_fact()]
	result.append_array(entry.on_success if success else entry.on_failure)
	return result


## Vigilance par fait qui durcit, qui facilite une mission.
const HARDENED_STEP := 0.25
const EASED_STEP := 0.2


## Vigilance des sentinelles de `entry` (`Enemy.vigilance`) d'après les
## faits acquis : 1 de base, plus pour chaque fait qui la durcit, moins pour
## chaque fait qui la facilite.
static func vigilance_for(entry: CampaignMission, facts: Array[StringName]) -> float:
	var value := 1.0
	for fact in entry.hardened_by:
		if facts.has(fact):
			value += HARDENED_STEP
	for fact in entry.eased_by:
		if facts.has(fact):
			value -= EASED_STEP
	return clampf(value, 0.5, 1.75)


## Message radio du début de mission selon la vigilance, ou vide.
static func vigilance_note(value: float) -> String:
	if value > 1.001:
		return "(état-major) L'ennemi est sur ses gardes depuis notre dernier échec : sentinelles plus vigilantes."
	if value < 0.999:
		return "(état-major) Nos opérations précédentes ont désorganisé l'ennemi : sentinelles moins vigilantes."
	return ""


## Problèmes du graphe (identifiants vides ou en double, scène introuvable,
## fait inconnu dans une condition, aucune mission finale) ; vide si tout va.
func problems() -> Array[String]:
	var result: Array[String] = []
	var ids: Array[StringName] = []
	var known: Array[StringName] = []
	var has_final := false
	for entry in missions:
		if entry == null:
			result.append("mission vide")
			continue
		if entry.id == &"" or ids.has(entry.id):
			result.append("identifiant vide ou en double : « %s »" % entry.id)
		ids.append(entry.id)
		if not ResourceLoader.exists(entry.scene):
			result.append("%s : scène introuvable (%s)" % [entry.id, entry.scene])
		known.append_array([entry.played_fact(), entry.success_fact(), entry.failure_fact()])
		known.append_array(entry.on_success)
		known.append_array(entry.on_failure)
		has_final = has_final or entry.final
	for entry in missions:
		if entry == null:
			continue
		for needed in entry.requires_all + entry.requires_any + entry.excludes + entry.hardened_by + entry.eased_by:
			if not known.has(needed):
				result.append("%s : fait inconnu « %s »" % [entry.id, needed])
	if not has_final:
		result.append("aucune mission finale")
	return result

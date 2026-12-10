class_name CampaignSave
extends RefCounted
## Un emplacement de sauvegarde de campagne : la campagne jouée, les faits
## de sa progression (voir `CampaignMission`), l'effectif, les dates et le
## temps de jeu. Un fichier JSON par emplacement dans `dir` (JSON plutôt
## qu'une ressource : un `.tres` modifié à la main peut exécuter un script).
##
## Une mission est enregistrée dès son lancement (`launch`) : sans résultat,
## elle compte comme ratée (`CampaignInfo.status_of`), et ni un abandon ni
## une fermeture brutale ne contournent la mort définitive.

## Nombre d'emplacements.
const SLOTS := 3
const DEFAULT_DIR := "user://campaign"
## Version du format, écrite dans le fichier.
const FORMAT := 1

## Dossier des emplacements (les tests en utilisent un autre).
static var dir: String = DEFAULT_DIR

## Emplacement (1 à `SLOTS`).
var slot: int = 1
## Ressource de la campagne (`campaigns/<nom>.tres`).
var campaign_path: String = ""
var facts: Array[StringName] = []
## Mission lancée et pas encore terminée, ou vide.
var current: StringName = &""
## Effectif (`CampaignRoster.to_dict`), vide tant qu'il n'est pas créé.
var roster: Dictionary = {}
## Dates (« AAAA-MM-JJ HH:MM:SS ») de création et de dernière écriture.
var created: String = ""
var updated: String = ""
## Temps passé en mission (s).
var play_time: float = 0.0

var _campaign: CampaignInfo


static func path_of(which: int) -> String:
	return dir.path_join("slot_%d.json" % which)


static func exists(which: int) -> bool:
	return FileAccess.file_exists(path_of(which))


## Nouvelle campagne `campaign` dans l'emplacement `which` (remplace
## l'ancienne une fois enregistrée).
static func create(which: int, campaign: CampaignInfo) -> CampaignSave:
	var data := CampaignSave.new()
	data.slot = which
	data.campaign_path = campaign.resource_path
	data._campaign = campaign
	data.created = Time.get_datetime_string_from_system(false, true)
	return data


## Emplacement `which` lu sur le disque, ou null (vide ou illisible).
static func read(which: int) -> CampaignSave:
	if not exists(which):
		return null
	var file := FileAccess.open(path_of(which), FileAccess.READ)
	if file == null:
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return null
	var raw := parsed as Dictionary
	var data := CampaignSave.new()
	data.slot = which
	data.campaign_path = str(raw.get("campaign", ""))
	for fact: Variant in raw.get("facts", []):
		data.facts.append(StringName(str(fact)))
	data.current = StringName(str(raw.get("current", "")))
	var team: Variant = raw.get("roster", {})
	data.roster = team if team is Dictionary else {}
	data.created = str(raw.get("created", ""))
	data.updated = str(raw.get("updated", ""))
	data.play_time = float(raw.get("play_time", 0.0))
	return data


## Efface l'emplacement `which`.
static func erase(which: int) -> void:
	if exists(which):
		DirAccess.remove_absolute(path_of(which))


## Les `SLOTS` emplacements, null pour un vide.
static func all() -> Array[CampaignSave]:
	var result: Array[CampaignSave] = []
	for which in range(1, SLOTS + 1):
		result.append(read(which))
	return result


## Campagne jouée, ou null si sa ressource a disparu.
func campaign() -> CampaignInfo:
	if _campaign == null and ResourceLoader.exists(campaign_path):
		_campaign = load(campaign_path) as CampaignInfo
	return _campaign


func to_dict() -> Dictionary:
	var list: Array[String] = []
	for fact in facts:
		list.append(String(fact))
	return {
		"format": FORMAT,
		"campaign": campaign_path,
		"facts": list,
		"current": String(current),
		"roster": roster,
		"created": created,
		"updated": updated,
		"play_time": play_time,
	}


## Écrit l'emplacement : d'abord dans un fichier temporaire, puis renommé,
## pour ne jamais laisser un emplacement à moitié écrit.
func save() -> Error:
	var error := DirAccess.make_dir_recursive_absolute(dir)
	if error != OK:
		return error
	updated = Time.get_datetime_string_from_system(false, true)
	var path := path_of(slot)
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(temp, path)


## Lance la mission `mission_id` : enregistrée tout de suite comme jouée
## (ratée tant qu'elle n'est pas terminée).
func launch(mission_id: StringName) -> Error:
	var played := CampaignMission.fact(mission_id, "played")
	if not facts.has(played):
		facts.append(played)
	current = mission_id
	return save()


## Fin de la mission en cours : résultat, effets et temps passé.
func finish(success: bool, seconds: float = 0.0) -> Error:
	if current == &"":
		return ERR_DOES_NOT_EXIST
	var entry := campaign().mission(current) if campaign() else null
	if entry:
		for fact in CampaignInfo.result_facts(entry, success):
			if not facts.has(fact):
				facts.append(fact)
	else:
		facts.append(CampaignMission.fact(current, "success" if success else "failure"))
	play_time += seconds
	current = &""
	return save()


## Chapitre en cours : le plus avancé des missions jouables (ou jouées).
func chapter() -> int:
	var info := campaign()
	if info == null:
		return 0
	var best := 1
	for entry in info.missions:
		if entry == null:
			continue
		var status := info.status_of(entry, facts)
		if status != CampaignInfo.Status.LOCKED and status != CampaignInfo.Status.CLOSED:
			best = maxi(best, entry.chapter)
	return best

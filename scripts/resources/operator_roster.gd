class_name OperatorRoster
extends RefCounted
## Les opérateurs de l'équipe (`OperatorProfile`) : trois au départ
## (`SIZE`), jusqu'à sept (`MAX_SIZE`) en en ajoutant ; sauvegardés en JSON
## dans le dossier utilisateur. JSON plutôt qu'une ressource Godot : un
## fichier `.tres` modifié à la main peut charger et exécuter un script.
## `current()` est l'équipe en usage, lue une fois puis partagée par l'écran
## « Opérateurs » et les niveaux.

## Opérateurs d'une équipe neuve (et de l'équipe de campagne).
const SIZE := 3
## Opérateurs au plus : on en ajoute jusque-là (écran « Opérateurs »).
const MAX_SIZE := 7
const DEFAULT_PATH := "user://operators.json"

## Fichier de sauvegarde (les tests en utilisent un autre).
static var save_path: String = DEFAULT_PATH
static var _current: OperatorRoster

var operators: Array[OperatorProfile] = []
## Faux pour une équipe qui ne s'enregistre pas dans le fichier des
## opérateurs (équipe de campagne, `CampaignRoster.mission_roster`) :
## `save` n'écrit rien.
var persistent: bool = true


func _init() -> void:
	for i in SIZE:
		operators.append(OperatorProfile.defaults(i))


## Équipe en usage : lue du fichier au premier appel (défauts s'il n'existe
## pas ou s'il est illisible).
static func current() -> OperatorRoster:
	if _current == null:
		_current = load_file(save_path)
	return _current


## Remplace l'équipe en usage (tests).
static func use(roster: OperatorRoster) -> void:
	_current = roster


## Profil de l'opérateur numéro `unit_index` (1 à `MAX_SIZE`), ou null
## au-delà de l'équipe.
func profile(unit_index: int) -> OperatorProfile:
	if unit_index < 1 or unit_index > operators.size():
		return null
	return operators[unit_index - 1]


## Vrai s'il reste une place dans l'équipe (`MAX_SIZE`).
func can_add() -> bool:
	return operators.size() < MAX_SIZE


## Ajoute un opérateur à son profil par défaut (indicatif suivant) ; renvoie
## son numéro (0 pour le premier), ou -1 si l'équipe est complète.
func add_operator() -> int:
	if not can_add():
		return -1
	operators.append(OperatorProfile.defaults(operators.size()))
	return operators.size() - 1


## Vrai si l'opérateur `index` a été ajouté (au-delà des `SIZE` de départ) :
## lui seul peut quitter l'équipe.
func can_remove(index: int) -> bool:
	return index >= SIZE and index < operators.size()


## Retire l'opérateur ajouté `index` ; ceux qui le suivent prennent son
## numéro. Renvoie faux s'il ne peut pas partir (`can_remove`).
func remove_operator(index: int) -> bool:
	if not can_remove(index):
		return false
	operators.remove_at(index)
	return true


## Remet l'opérateur `index` (à partir de 0) à son profil par défaut ; son bilan
## de campagne reste.
func reset(index: int) -> void:
	var old := operators[index]
	operators[index] = OperatorProfile.defaults(index)
	for key: String in ["missions", "successes", "best_grade"]:
		operators[index].set(key, old.get(key))


static func load_file(path: String) -> OperatorRoster:
	var roster := OperatorRoster.new()
	if not FileAccess.file_exists(path):
		return roster
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not (data as Dictionary).get("operators") is Array:
		push_warning("Fichier des opérateurs illisible : %s" % path)
		return roster
	var entries: Array = data["operators"]
	for i in mini(entries.size(), MAX_SIZE):
		var entry: Dictionary = entries[i] if entries[i] is Dictionary else {}
		if i < roster.operators.size():
			if not entry.is_empty():
				roster.operators[i] = OperatorProfile.from_dict(entry, i)
		else:
			roster.operators.append(OperatorProfile.from_dict(entry, i) if not entry.is_empty() else OperatorProfile.defaults(i))
	return roster


func save(path: String = save_path) -> Error:
	if not persistent:
		return OK
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"version": 1, "operators": operators.map(func(p: OperatorProfile) -> Dictionary: return p.to_dict())}, "\t"))
	return OK

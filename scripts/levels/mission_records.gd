class_name MissionRecords
extends RefCounted
## Records de chaque mission réussie (`user://records.cfg`) : meilleure
## appréciation (`MissionReport.Grade`), meilleur temps, nombre de
## réussites. Montrés dans le compte rendu (« NOUVEAU RECORD ») et sur la
## fiche de la mission dans le menu.

const PATH := "user://records.cfg"

## Fichier utilisé (les tests en prennent un autre).
static var path: String = PATH


static func _load() -> ConfigFile:
	var config := ConfigFile.new()
	config.load(path)
	return config


## Records de la mission `key` : {"grade": int, "time": float, "wins": int},
## vide si elle n'a jamais été réussie.
static func best(key: String) -> Dictionary:
	var config := _load()
	if key.is_empty() or not config.has_section(key):
		return {}
	return {
		"grade": int(config.get_value(key, "grade", 0)),
		"time": float(config.get_value(key, "time", 0.0)),
		"wins": int(config.get_value(key, "wins", 0)),
	}


## Enregistre une réussite de `key` (appréciation `grade`, durée `time` en
## secondes) ; renvoie {"grade": vrai si meilleure, "time": vrai si plus
## rapide} (tout est nouveau à la première réussite).
static func record(key: String, grade: int, time: float) -> Dictionary:
	if key.is_empty():
		return {"grade": false, "time": false}
	var config := _load()
	var first := not config.has_section(key)
	var better_grade := first or grade > int(config.get_value(key, "grade", 0))
	var faster := first or time < float(config.get_value(key, "time", INF))
	if better_grade:
		config.set_value(key, "grade", grade)
	if faster:
		config.set_value(key, "time", time)
	config.set_value(key, "wins", int(config.get_value(key, "wins", 0)) + 1)
	config.save(path)
	return {"grade": better_grade, "time": faster}


## Efface tous les records (tests).
static func clear() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

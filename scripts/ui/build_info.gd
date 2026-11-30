class_name BuildInfo
extends RefCounted
## Version affichée en bas du menu : version du projet
## (`application/config/version`), numéro de build (nombre de commits),
## commit et sa date, et si l'arbre de travail a des modifications.
##
## En développement, lu dans git au lancement. Un export n'a pas git (le
## web ne peut rien lancer) : le greffon `addons/build_info` y ajoute
## `FILE`, écrit au moment de l'export.

const FILE := "res://build_info.json"

static var _cached: Dictionary = {}


## Informations de build : "version", "build" (int), "commit", "date"
## (ISO 8601), "modified" (bool), "exported" (date de l'export, si export).
## Vide (hors "version") si rien n'est connu.
static func info() -> Dictionary:
	if not _cached.is_empty():
		return _cached
	var data: Dictionary = {}
	if FileAccess.file_exists(FILE):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if parsed is Dictionary:
			data = parsed
	if data.is_empty():
		data = from_git(ProjectSettings.globalize_path("res://"))
	data["version"] = str(ProjectSettings.get_setting("application/config/version", ""))
	_cached = data
	return data


## Lit le dernier commit du dépôt `dir` (vide sans git ou hors dépôt).
static func from_git(dir: String) -> Dictionary:
	if OS.has_feature("web"):
		return {}
	var out: Array = []
	if OS.execute("git", ["-C", dir, "log", "-1", "--format=%h|%cI"], out) != 0 or out.is_empty():
		return {}
	var fields := String(out[0]).strip_edges().split("|")
	if fields.size() < 2:
		return {}
	var count: Array = []
	OS.execute("git", ["-C", dir, "rev-list", "--count", "HEAD"], count)
	var status: Array = []
	OS.execute("git", ["-C", dir, "status", "--porcelain", "--untracked-files=no"], status)
	return {
		"commit": fields[0],
		"date": fields[1],
		"build": int(String(count[0]).strip_edges()) if not count.is_empty() else 0,
		"modified": not status.is_empty() and not String(status[0]).strip_edges().is_empty(),
	}


## Ligne affichée : « Version 0.1 · build 312 (e7598cb) du 30/11/2026 à 14:03 ».
static func text() -> String:
	var data := info()
	var parts: Array[String] = []
	if not String(data.get("version", "")).is_empty():
		parts.append("Version %s" % data["version"])
	if data.has("commit"):
		var build := "build %d (%s)" % [int(data.get("build", 0)), data["commit"]]
		var date := format_date(String(data.get("date", "")))
		if not date.is_empty():
			build += " du %s" % date
		if data.get("modified", false):
			build += ", avec modifications locales"
		parts.append(build)
	return " · ".join(parts) if not parts.is_empty() else "Version inconnue"


## « 2026-11-30T14:03:11+01:00 » → « 30/11/2026 à 14:03 » (vide si illisible).
static func format_date(iso: String) -> String:
	if iso.length() < 16:
		return ""
	return "%s/%s/%s à %s" % [iso.substr(8, 2), iso.substr(5, 2), iso.substr(0, 4), iso.substr(11, 5)]

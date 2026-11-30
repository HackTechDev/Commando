@tool
extends EditorExportPlugin
## Joint à l'export `BuildInfo.FILE` : commit, date, numéro de build et
## date de l'export, lus dans git (le jeu exporté ne peut pas les lire).


func _get_name() -> String:
	return "BuildInfo"


func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	var data := BuildInfo.from_git(ProjectSettings.globalize_path("res://"))
	data["exported"] = Time.get_datetime_string_from_system()
	add_file(BuildInfo.FILE, JSON.stringify(data).to_utf8_buffer(), false)

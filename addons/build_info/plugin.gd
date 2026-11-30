@tool
extends EditorPlugin
## Enregistre l'export qui joint `BuildInfo.FILE` (version de build lue
## dans git au moment de l'export).

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = preload("res://addons/build_info/export.gd").new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null

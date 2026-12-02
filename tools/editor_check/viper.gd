@tool
extends RefCounted
## Scénario du Viper dans la palette : le pose, vérifie qu'il est construit
## (aperçu) mais que seul le nœud est enregistré, et annule.

const Palette := preload("res://addons/mission_editor/palette.gd")


static func run(tree: SceneTree, _out: String) -> void:
	var plugin = Engine.get_meta(&"mission_editor")
	var root := EditorInterface.get_edited_scene_root()
	var entry := Palette.find("viper")
	print("TEST entrée viper : « %s », %s, sous %s" % [entry.get("label"), entry.get("category"), entry.get("parent")])
	var viper: Node3D = plugin.place("viper", Vector3(10, 0, 10), 45.0)[0]
	for k in 5:
		await tree.process_frame
	var model := viper.get_node_or_null("Model") as Node3D
	print("TEST %s : parent %s, script %s, modèle %s, roues %d, propriétaire du modèle %s" % [viper.name, viper.get_parent().name, viper.get_script().resource_path.get_file(), model != null, model.get("wheels").size() if model else -1, model.owner if model else null])
	var packed := PackedScene.new()
	packed.pack(root)
	var state := packed.get_state()
	var saved := 0
	for i in state.get_node_count():
		if String(state.get_node_path(i)).get_file().begins_with(viper.name) or String(state.get_node_path(i)).contains(String(viper.name) + "/"):
			saved += 1
	print("TEST nœuds enregistrés pour le Viper : %d (attendu 1)" % saved)
	var undo := plugin.get_undo_redo() as EditorUndoRedoManager
	undo.get_history_undo_redo(undo.get_object_history_id(root)).undo()
	print("TEST après annulation : Viper présent %s" % viper.is_inside_tree())

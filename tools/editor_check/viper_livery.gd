@tool
extends RefCounted
## Livrées du Viper dans la palette : pose chaque entrée (Viper sable et
## olive, Viper ennemi sable et olive), lit la livrée du nœud et de son
## modèle, puis annule chaque pose.

const Palette := preload("res://addons/mission_editor/palette.gd")


static func run(tree: SceneTree, _out: String) -> void:
	var plugin = Engine.get_meta(&"mission_editor")
	var root := EditorInterface.get_edited_scene_root()
	var undo := plugin.get_undo_redo() as EditorUndoRedoManager
	var route := PackedVector3Array([Vector3(10, 0, 10), Vector3(10, 0, -20)])
	for id: String in ["viper", "viper_olive", "enemy_viper", "enemy_viper_olive"]:
		var entry := Palette.find(id)
		var placed: Array[Node3D] = plugin.place(id, route[0], 0.0, Vector3.INF, route if entry.get("tool") == "route" else PackedVector3Array())
		for k in 5:
			await tree.process_frame
		var vehicle: Node3D = null
		for node in placed:
			if not node is Path3D:
				vehicle = node
		var model := vehicle.get_node_or_null("Model") if vehicle else null
		print("TEST %s « %s » : livrée %s, modèle %s" % [id, entry.get("label"), SabreModel.Livery.keys()[vehicle.get("livery")] if vehicle else "?", SabreModel.Livery.keys()[model.get("livery")] if model else "?"])
		undo.get_history_undo_redo(undo.get_object_history_id(root)).undo()

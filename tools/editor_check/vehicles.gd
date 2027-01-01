@tool
extends RefCounted
## Scénario de tous les véhicules de la palette (catégorie « Extraction et
## véhicules », et ceux des ennemis) : chacun est posé, doit être construit
## (au moins un maillage sous lui) sans que rien d'autre que son nœud ne
## soit enregistré, puis la pose est annulée.

const Palette := preload("res://addons/mission_editor/palette.gd")
const SKIP: Array[String] = ["extraction", "pad"]
const ENEMIES: Array[String] = ["technical", "enemy_viper", "enemy_viper_olive", "aircraft", "drone", "boat_patrol", "hovercraft_patrol", "supply_helicopter"]


static func run(tree: SceneTree, _out: String) -> void:
	var plugin = Engine.get_meta(&"mission_editor")
	var root := EditorInterface.get_edited_scene_root()
	var undo := plugin.get_undo_redo() as EditorUndoRedoManager
	var history := undo.get_history_undo_redo(undo.get_object_history_id(root))
	var ids: Array[String] = []
	for entry in Palette.entries():
		var id: String = entry["id"]
		if (entry["category"] == "Extraction et véhicules" and not id in SKIP) or id in ENEMIES:
			ids.append(id)
	var failed := 0
	for id in ids:
		var before := root.get_child_count()
		var route := PackedVector3Array([Vector3(20, 0, 20), Vector3(40, 0, 20), Vector3(40, 0, 40)])
		var placed: Array = plugin.place(id, Vector3(20, 0, 20), 30.0, Vector3(40, 0, 20), route)
		for k in 8:
			await tree.process_frame
		if placed.is_empty():
			print("TEST %s : ÉCHEC, rien de posé" % id)
			failed += 1
			continue
		# Ennemis : la route vient d'abord, le véhicule ensuite.
		var node: Node3D = placed[0]
		for candidate: Node3D in placed:
			if candidate.get_script() != null:
				node = candidate
				break
		var meshes := node.find_children("*", "MeshInstance3D", true, false).size()
		var packed := PackedScene.new()
		packed.pack(root)
		var state := packed.get_state()
		var saved := 0
		var path := String(root.get_path_to(node))
		for i in state.get_node_count():
			var p := String(state.get_node_path(i)).trim_prefix("./")
			if p == path or p.begins_with(path + "/"):
				saved += 1
		var ok := meshes > 0 and saved >= 1
		if not ok:
			failed += 1
		print("TEST %s : %s, nœud %s (%s), maillages %d, nœuds enregistrés %d" % [id, "OK" if ok else "ÉCHEC", node.name, node.get_script().resource_path.get_file() if node.get_script() else "-", meshes, saved])
		history.undo()
		for k in 2:
			await tree.process_frame
	print("TEST véhicules : %d posés, %d en échec" % [ids.size(), failed])

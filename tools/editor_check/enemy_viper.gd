@tool
extends RefCounted
## Scénario du Viper ennemi dans la palette : le pose avec sa route, vérifie
## le tracé, la route reliée et que seul le nœud est enregistré (pas le
## modèle construit), puis annule.

const Palette := preload("res://addons/mission_editor/palette.gd")


static func run(tree: SceneTree, _out: String) -> void:
	var plugin = Engine.get_meta(&"mission_editor")
	var root := EditorInterface.get_edited_scene_root()
	var entry := Palette.find("enemy_viper")
	print("TEST entrée enemy_viper : « %s », %s, sous %s, outil %s" % [entry.get("label"), entry.get("category"), entry.get("parent"), entry.get("tool")])
	var route := PackedVector3Array([Vector3(10, 0, 10), Vector3(10, 0, -20), Vector3(-20, 0, -20)])
	var placed: Array[Node3D] = plugin.place("enemy_viper", route[0], 0.0, Vector3.INF, route)
	for k in 5:
		await tree.process_frame
	var tank: Node3D = null
	var path: Path3D = null
	for node in placed:
		if node is Path3D:
			path = node
		else:
			tank = node
	print("TEST nœuds posés %d ; Viper %s sous %s, script %s ; tracé %s, %d points" % [placed.size(), tank.name, tank.get_parent().name, tank.get_script().resource_path.get_file(), path.name if path else "aucun", path.curve.point_count if path else 0])
	print("TEST route %s -> %s ; objectif %s ; modèle %s" % [tank.get("route"), tank.get_node_or_null(tank.get("route")) == path, tank.get("objective_id"), tank.get_node_or_null("Model") != null])
	var packed := PackedScene.new()
	packed.pack(root)
	var state := packed.get_state()
	var saved := 0
	for i in state.get_node_count():
		var node_path := String(state.get_node_path(i))
		if node_path.get_file() == String(tank.name) or node_path.contains(String(tank.name) + "/"):
			saved += 1
	print("TEST nœuds enregistrés pour le Viper ennemi : %d (attendu 1)" % saved)
	var undo := plugin.get_undo_redo() as EditorUndoRedoManager
	undo.get_history_undo_redo(undo.get_object_history_id(root)).undo()
	print("TEST après annulation : Viper présent %s, tracé présent %s" % [tank.is_inside_tree(), path.is_inside_tree() if path else false])

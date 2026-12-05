@tool
extends RefCounted
## Scénario de la coupe dans l'éditeur (case « Coupe » du dock) : coche la
## case, compte les pièces effacées des bâtiments, immeubles et Mantis,
## change l'étage, décoche, et photographie la carte coupée
## (`editor_cut.png`).


static func _hidden_count(root: Node) -> String:
	var line := ""
	for node in root.find_children("*", "Node3D", true, false):
		if node is Building or node is Tower or node is Mantis:
			var hidden := 0
			for mesh in node.find_children("*", "MeshInstance3D", true, false):
				if mesh.owner == null and not (mesh as MeshInstance3D).visible:
					hidden += 1
			line += " %s=%d" % [node.name, hidden]
	return line


static func run(tree: SceneTree, out: String) -> void:
	var plugin = Engine.get_meta(&"mission_editor")
	var root := EditorInterface.get_edited_scene_root()
	var dock = plugin.get("_dock")
	var box := dock.find_child("Cut", true, false) as CheckBox
	dock.get("_plan_storey").value = 0
	print("TEST sans coupe :%s" % _hidden_count(root))
	box.button_pressed = true
	await tree.process_frame
	print("TEST coupe étage 0 (editor_cut=%d) :%s" % [Building.editor_cut, _hidden_count(root)])
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1200, 900)
	viewport.world_3d = (root as Node3D).get_world_3d()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	EditorInterface.get_base_control().add_child(viewport)
	var light := DirectionalLight3D.new()
	viewport.add_child(light)
	light.rotation = Vector3(-0.9, 0.5, 0.0)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 90.0
	camera.far = 2000.0
	viewport.add_child(camera)
	var focus := Vector3.ZERO
	for node in root.find_children("*", "Mantis", true, false):
		focus = (node as Node3D).global_position
		camera.size = 60.0
		break
	camera.look_at_from_position(focus + Vector3(1.0, 1.4, 1.0).normalized() * 400.0, focus)
	camera.current = true
	for k in 8:
		await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("%s/editor_cut_%s.png" % [out, root.name])
	viewport.queue_free()
	dock.get("_plan_storey").value = 2
	await tree.process_frame
	print("TEST coupe étage 2 (editor_cut=%d) :%s" % [Building.editor_cut, _hidden_count(root)])
	box.button_pressed = false
	await tree.process_frame
	print("TEST coupe retirée (editor_cut=%d) :%s" % [Building.editor_cut, _hidden_count(root)])
	var packed := PackedScene.new()
	packed.pack(root)
	print("TEST nœuds enregistrés : %d" % packed.get_state().get_node_count())

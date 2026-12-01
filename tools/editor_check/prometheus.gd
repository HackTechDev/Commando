@tool
extends RefCounted
## Scénario du Prometheus dans la palette : pose les versions posée et en
## vol, vérifie qu'elles sont construites (aperçu) mais que seul le nœud est
## enregistré, photographie la carte (`editor_prometheus.png`) et annule.

const Palette := preload("res://addons/mission_editor/palette.gd")


static func run(tree: SceneTree, out: String) -> void:
	var plugin = Engine.get_meta(&"mission_editor")
	var root := EditorInterface.get_edited_scene_root()
	for id: String in ["prometheus", "prometheus_flight"]:
		var entry := Palette.find(id)
		print("TEST entrée %s : « %s », %s, sous %s" % [id, entry.get("label"), entry.get("category"), entry.get("parent")])
	var landed: Node3D = plugin.place("prometheus", Vector3(-30, 0, -40), 0.0)[0]
	var flying: Node3D = plugin.place("prometheus_flight", Vector3(40, 0, 50), -90.0)[0]
	for k in 10:
		await tree.process_frame
	for ship: Node3D in [landed, flying]:
		var model := ship.get_node_or_null("Model") as Node3D
		print("TEST %s : parent %s, en vol %s, cap %.0f°, modèle %s, bascule %.1f, hauteur %.1f m, propriétaire du modèle %s" % [ship.name, ship.get_parent().name, ship.get("in_flight"), rad_to_deg(ship.rotation.y), model != null, model.get("flight") if model else -1.0, model.position.y if model else -1.0, model.owner if model else null])
	var packed := PackedScene.new()
	packed.pack(root)
	var state := packed.get_state()
	var saved := 0
	for i in state.get_node_count():
		if String(state.get_node_path(i)).contains("Prometheus"):
			saved += 1
	print("TEST nœuds enregistrés pour les Prometheus : %d (attendu 2)" % saved)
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
	camera.size = 260.0
	camera.far = 3000.0
	viewport.add_child(camera)
	camera.look_at_from_position(Vector3(1.0, 1.2, 1.0).normalized() * 600.0, Vector3(5, 10, 5))
	camera.current = true
	for k in 8:
		await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("%s/editor_prometheus.png" % out)
	# Visée à travers la coque : pose sur le plancher de la soute.
	for ship: Node3D in [landed, flying]:
		var model := ship.get_node("Model") as Node3D
		var floor_point := model.to_global(Vector3(28.0, 15.0, 0.0))
		camera.look_at_from_position(floor_point + Vector3(1.0, 1.2, 1.0).normalized() * 600.0, floor_point)
		await RenderingServer.frame_post_draw
		var hit := Palette.surface_point(camera, camera.unproject_position(floor_point), 0.0, viewport.world_3d)
		print("TEST visée dans la soute de %s : %s (plancher attendu à %.1f m)" % [ship.name, hit.snapped(Vector3.ONE * 0.1), floor_point.y])
	viewport.queue_free()
	var undo := plugin.get_undo_redo() as EditorUndoRedoManager
	for k in 2:
		undo.get_history_undo_redo(undo.get_object_history_id(root)).undo()
	print("TEST après annulation : Prometheus présents %s %s" % [landed.is_inside_tree(), flying.is_inside_tree()])

@tool
extends RefCounted
## Scénario de la cinématique d'ouverture dans l'éditeur : appareil et
## silhouettes de l'aperçu (sans propriétaire), trajet tracé, image de la
## caméra de la cinématique à plusieurs instants (`editor_cine_<t>.png`),
## lecture puis arrêt de l'aperçu.


static func run(tree: SceneTree, out: String) -> void:
	var root := EditorInterface.get_edited_scene_root()
	var cine := root.get_node_or_null(^"IntroCinematic") as IntroCinematic
	if cine == null:
		print("TEST pas de cinématique")
		return
	for k in 4:
		await tree.process_frame
	var aircraft := cine.get_node_or_null(^"Aircraft")
	var figures := 0
	for child in cine.get_children():
		if child is SoldierModel and child.owner == null:
			figures += 1
	print("TEST aperçu : appareil=%s (propriétaire %s) silhouettes=%d trajet=%s" % [aircraft != null, aircraft.owner if aircraft else null, figures, cine.get_node_or_null(^"PreviewPath") != null])
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.world_3d = (root as Node3D).get_world_3d()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	EditorInterface.get_base_control().add_child(viewport)
	var light := DirectionalLight3D.new()
	viewport.add_child(light)
	light.rotation = Vector3(-0.9, 0.5, 0.0)
	var camera := Camera3D.new()
	viewport.add_child(camera)
	camera.current = true
	var shot := cine.get_node(^"Camera") as Camera3D
	for t: float in [2.0, 6.0, 10.0, 14.0, 20.0]:
		cine.preview_time = t
		await tree.process_frame
		camera.global_transform = shot.global_transform
		camera.fov = shot.fov
		for k in 4:
			await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png("%s/editor_cine_%02d.png" % [out, int(t)])
		var alpha := cine.get_children().filter(func(n: Node) -> bool: return n is SoldierModel)[0] as Node3D
		print("TEST t=%.0f appareil=%s Alpha=%s caméra=%s" % [t, (aircraft as Node3D).global_position.snappedf(0.1), alpha.global_position.snappedf(0.1), shot.global_position.snappedf(0.1)])
	# Vue d'ensemble : trajet et appareil posé.
	cine.preview_time = 12.0
	camera.look_at_from_position(cine.global_position + Vector3(30, 60, 60), cine.global_position + Vector3(0, 5, -10))
	camera.fov = 60.0
	for k in 4:
		await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("%s/editor_cine_overview.png" % out)
	cine.play_button.call()
	for k in 30:
		await tree.process_frame
	print("TEST lecture : t=%.2f" % cine.preview_time)
	cine.stop_button.call()
	viewport.queue_free()

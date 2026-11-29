@tool
extends RefCounted
## Scénario du DAP dans la palette : pose l'appareil, vérifie que son
## modèle est construit (rotors principal et de queue) mais que seul le nœud
## est enregistré, passe la cellule en quadrirotor et revient, lance la
## vérification de la carte.

const Palette := preload("res://addons/mission_editor/palette.gd")


static func run(tree: SceneTree, _out: String) -> void:
	var plugin = Engine.get_meta(&"mission_editor")
	var root := EditorInterface.get_edited_scene_root()
	var entry := Palette.find("dap")
	print("TEST entrée dap : « %s », %s, sous %s" % [entry.get("label"), entry.get("category"), entry.get("parent")])
	var ship: Node3D = plugin.place("dap", Vector3(-20, 0, 25), 0.0)[0]
	for k in 10:
		await tree.process_frame
	var model := ship.get_node_or_null("Model")
	print("TEST %s : parent %s, cellule %d, DAP %s, rotors %d" % [ship.name, ship.get_parent().name, ship.get("airframe"), model is DapModel, model.get("rotors").size() if model else 0])
	ship.set("airframe", Tiltrotor.Airframe.QUAD)
	await tree.process_frame
	print("TEST cellule quadrirotor : %s" % [ship.get_node_or_null("Model") is DapModel])
	ship.set("airframe", Tiltrotor.Airframe.DAP)
	await tree.process_frame
	print("TEST retour au DAP : %s" % [ship.get_node_or_null("Model") is DapModel])
	var packed := PackedScene.new()
	packed.pack(root)
	var state := packed.get_state()
	var saved := 0
	for i in state.get_node_count():
		if String(state.get_node_path(i)).contains("Dap"):
			saved += 1
	print("TEST nœuds enregistrés pour le DAP : %d (attendu 1)" % saved)
	var report: Array = await plugin.check()
	print("TEST vérification : %d remarques" % report.size())
	for line in report:
		if String(line["text"]).contains("Dap") or String(line["text"]).contains("onvertible"):
			print("TEST   %s" % [line["text"]])

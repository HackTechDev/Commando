@tool
extends RefCounted
## Scénario de l'Osprey dans la palette : pose l'appareil, vérifie que son
## modèle est construit (nacelles, rotors) mais que seul le nœud est
## enregistré, passe la cellule en quadrirotor et revient, lance la
## vérification de la carte.

const Palette := preload("res://addons/mission_editor/palette.gd")


static func run(tree: SceneTree, _out: String) -> void:
	var plugin = Engine.get_meta(&"mission_editor")
	var root := EditorInterface.get_edited_scene_root()
	var entry := Palette.find("osprey")
	print("TEST entrée osprey : « %s », %s, sous %s" % [entry.get("label"), entry.get("category"), entry.get("parent")])
	var ship: Node3D = plugin.place("osprey", Vector3(-20, 0, 25), 0.0)[0]
	for k in 10:
		await tree.process_frame
	var model := ship.get_node_or_null("Model")
	print("TEST %s : parent %s, cellule %d, modèle %s, nacelles %d, rotors %d" % [ship.name, ship.get_parent().name, ship.get("airframe"), model.get_class() if model else "aucun", model.get("nacelle_pivots").size() if model is OspreyModel else 0, model.get("rotors").size() if model else 0])
	ship.set("airframe", Tiltrotor.Airframe.QUAD)
	await tree.process_frame
	print("TEST cellule quadrirotor : %s" % [ship.get_node_or_null("Model") is OspreyModel])
	ship.set("airframe", Tiltrotor.Airframe.OSPREY)
	await tree.process_frame
	print("TEST retour à l'Osprey : %s" % [ship.get_node_or_null("Model") is OspreyModel])
	var packed := PackedScene.new()
	packed.pack(root)
	var state := packed.get_state()
	var saved := 0
	for i in state.get_node_count():
		if String(state.get_node_path(i)).contains("Osprey"):
			saved += 1
	print("TEST nœuds enregistrés pour l'Osprey : %d (attendu 1)" % saved)
	var report: Array = await plugin.check()
	print("TEST vérification : %d remarques" % report.size())
	for line in report:
		if String(line["text"]).contains("Osprey") or String(line["text"]).contains("onvertible"):
			print("TEST   %s" % [line["text"]])

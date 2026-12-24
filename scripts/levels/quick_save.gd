class_name QuickSave
extends RefCounted
## Sauvegarde rapide (F5, F9 ; touches et messages : `QuickSaver`).
##
## Chaque nœud qui garde un état de partie rejoint le groupe `saveable` et
## fournit `save_state() -> Dictionary` et `load_state(data: Dictionary)`.
## Les objets créés en jeu (charges, couteaux, grenades, nuages, cordes)
## rejoignent `quick_save_spawned` : `save_spawned(root) -> Dictionary` les
## décrit (`type`, voir `_load_spawned`) et `load_spawned(root, data)` les
## recrée. `capture` réunit le tout, avec les ordres (`SelectionManager`) et
## la vue ; `restore`, puis `restore_orders`, les rendent à un niveau
## fraîchement chargé (la même scène).
##
## `load_level` recharge la scène puis lui rend une sauvegarde : elle attend
## dans `pending` que la navigation soit prête (`resume`, appelé par
## `LevelRoot`).

const GROUP := &"saveable"
## Objets créés en jeu. Ceux qui ont une méthode `is_in_flight` font
## attendre la sauvegarde tant qu'elle est vraie (`blocker`).
const SPAWNED := &"quick_save_spawned"
const VERSION := 2
const DEFAULT_DIR := "user://quicksaves"
## Images de physique entre l'état rendu et les ordres : le temps que les
## cordes rejoignent la navigation.
const ORDER_FRAMES := 3

## Dossier des sauvegardes (redirigé par les tests).
static var dir: String = DEFAULT_DIR
## Sauvegarde à rendre au niveau en cours de chargement (vide : aucune).
static var pending: Dictionary = {}


## État de partie de tous les nœuds sauvegardables sous `root`.
static func capture(root: Node) -> Dictionary:
	var tree := root.get_tree()
	var nodes := {}
	for node in tree.get_nodes_in_group(GROUP):
		if (root == node or root.is_ancestor_of(node)) and not node.is_queued_for_deletion():
			nodes[_path_to(root, node)] = node.call(&"save_state")
	var spawned: Array[Dictionary] = []
	for node in tree.get_nodes_in_group(SPAWNED):
		if root.is_ancestor_of(node) and node.has_method(&"save_spawned") and not node.is_queued_for_deletion():
			spawned.append(node.call(&"save_spawned", root))
	return {"version": VERSION, "scene": root.scene_file_path, "alert_level": GameState.alert_level,
		"seed": GameRng.mission_seed, "nodes": nodes, "spawned": spawned,
		"orders": SelectionManager.save_orders(root)}


## Rend l'état `data` (résultat de `capture`) aux nœuds de `root`, sans les
## ordres (`restore_orders`). Renvoie le nombre de nœuds restaurés.
static func restore(root: Node, data: Dictionary) -> int:
	if data.get("version", 0) != VERSION:
		return 0
	GameRng.mission_seed = data.get("seed", GameRng.mission_seed)
	var nodes: Dictionary = data.get("nodes", {})
	_remove_taken(root, nodes)
	var restored := {}
	var last: Array[String] = []
	# Deux passes : la première recrée les renforts, à qui la seconde rend
	# leur état.
	for turn in 2:
		for path: String in nodes:
			if restored.has(path):
				continue
			var node := _node_at(root, path)
			if node == null or not node.has_method(&"load_state"):
				continue
			restored[path] = node
			if node is Objectives or node is MissionReport:
				last.append(path)
			else:
				node.call(&"load_state", nodes[path])
	for path: String in restored:
		if (restored[path] as Node).has_method(&"relink_state"):
			(restored[path] as Node).call(&"relink_state", nodes[path])
	_load_spawned(root, data.get("spawned", []))
	GameState.refresh_alert()
	# En dernier : morts et alertes rendues ci-dessus ne comptent pas deux
	# fois.
	for path in last:
		(restored[path] as Node).call(&"load_state", nodes[path])
	return restored.size()


## Chemin de `node` dans `root`, le même d'un chargement à l'autre. Un nœud
## créé par le code sans nom en reçoit un du moteur (`@Classe@numéro`), qui
## change à chaque fois : son rang parmi ses semblables remplace le numéro
## (`@Classe#rang`).
static func _path_to(root: Node, node: Node) -> String:
	if root == node:
		return "."
	var path := String(root.get_path_to(node))
	if not path.contains("@"):
		return path
	var parts: PackedStringArray = []
	var current := node
	while current != root:
		var part := String(current.name)
		if part.begins_with("@"):
			var family := part.substr(0, part.rfind("@") + 1)
			part = "%s#%d" % [family.trim_suffix("@"), _family(current.get_parent(), family).find(current)]
		parts.insert(0, part)
		current = current.get_parent()
	return "/".join(parts)


## Nœud de chemin `path` (`_path_to`), ou null.
static func _node_at(root: Node, path: String) -> Node:
	if not path.contains("#"):
		return root.get_node_or_null(NodePath(path))
	var current := root
	for part in path.split("/"):
		if part.contains("#"):
			var family := _family(current, part.get_slice("#", 0) + "@")
			var rank := int(part.get_slice("#", 1))
			current = family[rank] if rank >= 0 and rank < family.size() else null
		else:
			current = current.get_node_or_null(NodePath(part))
		if current == null:
			return null
	return current


## Enfants de `parent` dont le nom, donné par le moteur, commence par
## `prefix` et qui se sauvegardent ou contiennent d'autres nœuds.
static func _family(parent: Node, prefix: String) -> Array[Node]:
	var family: Array[Node] = []
	for child in parent.get_children():
		if String(child.name).begins_with(prefix) and (child.is_in_group(GROUP) or child.get_child_count() > 0):
			family.append(child)
	return family


## Rend les ordres de `data` : en cours, préparés, enchaînés, et la
## sélection. À appeler une fois la navigation à jour.
static func restore_orders(root: Node, data: Dictionary) -> void:
	SelectionManager.load_orders(root, data.get("orders", {}))


## Retire de la carte les lots entièrement ramassés : ils n'étaient plus là
## à la sauvegarde.
static func _remove_taken(root: Node, nodes: Dictionary) -> void:
	for node in root.get_tree().get_nodes_in_group(SupplyPickup.GROUP):
		var pickup := node as SupplyPickup
		if pickup and not pickup.dropped and root.is_ancestor_of(pickup) and not nodes.has(_path_to(root, pickup)):
			pickup.load_state({"amount": 0})


static func _load_spawned(root: Node, spawned: Array) -> void:
	for data: Dictionary in spawned:
		match data["type"]:
			&"charge":
				ExplosiveCharge.load_spawned(root, data)
			&"knife":
				ThrownKnife.load_spawned(root, data)
			&"grenade":
				Grenade.load_spawned(root, data)
			&"smoke", &"gas":
				SmokeCloud.load_spawned(root, data)
			&"rope":
				GrapnelRope.load_spawned(root, data)


## Ce qui empêche de sauvegarder en ce moment (escalade, coup, lancer,
## projectile, appareil en vol avec l'équipe : rien de cela ne se reprend à
## mi-chemin), ou vide.
static func blocker(root: Node) -> String:
	var tree := root.get_tree()
	for node in tree.get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.save_blocker().is_empty():
			return unit.save_blocker()
	for node in tree.get_nodes_in_group(&"vips"):
		var vip := node as Vip
		if vip and not vip.is_dead and vip.is_traversing():
			return "%s franchit un obstacle" % vip.display_name
	for node in tree.get_nodes_in_group(SPAWNED):
		if node.has_method(&"is_in_flight") and node.call(&"is_in_flight"):
			return "projectile en vol"
	for node in tree.get_nodes_in_group(Tiltrotor.GROUP):
		var aircraft := node as Tiltrotor
		if aircraft and aircraft.has_rope_traffic():
			return "descente à la corde"
	for ship: FlyingShip in root.find_children("*", "FlyingShip", true, false):
		if ship.flight > FlyingShip.Flight.WARMING:
			return "vaisseau en vol"
	for ship: Prometheus in root.find_children("*", "Prometheus", true, false):
		if ship.is_moving() and _team_inside(tree, ship.contains):
			return "vaisseau en vol"
	for ship: Mantis in root.find_children("*", "Mantis", true, false):
		if ship.is_flying and _team_inside(tree, ship.contains):
			return "vaisseau en vol"
	return ""


## Vrai si un opérateur est dans le volume que teste `contains(point)`.
static func _team_inside(tree: SceneTree, contains: Callable) -> bool:
	for node in tree.get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and contains.call(unit.global_position + Vector3.UP * 0.3):
			return true
	return false


# --- Fichiers ------------------------------------------------------------------

## Fichier de la sauvegarde du niveau de clé `key` (`LevelRoot.level_key`) :
## un par mission.
static func path_for(key: String) -> String:
	return dir.path_join(key.trim_prefix("res://scenes/levels/").get_basename().replace("/", "_").validate_filename() + ".sav")


## Écrit `data` dans le fichier `path` (`user://…`). Renvoie faux en cas
## d'échec : l'ancien fichier reste alors intact (écriture à côté, puis
## renommage).
static func write(path: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var draft := path + ".tmp"
	var file := FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		return false
	var stored := file.store_var(data)
	file.close()
	return stored and DirAccess.rename_absolute(draft, path) == OK


## Relit un fichier écrit par `write` (vide s'il manque).
static func read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var data: Variant = file.get_var()
	return data if data is Dictionary else {}


# --- Chargement ----------------------------------------------------------------

## Recharge la scène en cours et lui rendra `data`. Renvoie faux si la
## sauvegarde vient d'une autre version ou d'une autre scène.
static func load_level(tree: SceneTree, data: Dictionary) -> bool:
	if data.get("version", 0) != VERSION or tree.current_scene == null or data.get("scene", "") != tree.current_scene.scene_file_path:
		return false
	pending = data
	tree.paused = false
	return tree.reload_current_scene() == OK


## Vrai pendant qu'un niveau se charge pour reprendre une sauvegarde (pas de
## cinématique d'ouverture).
static func is_resuming() -> bool:
	return not pending.is_empty()


## Oublie la sauvegarde en attente si le niveau qui se charge n'est pas
## `scene`.
static func keep_for(scene: String) -> void:
	if is_resuming() and pending.get("scene", "") != scene:
		pending = {}


## Rend à `level`, prêt à jouer, la sauvegarde en attente (sans effet s'il
## n'y en a pas).
static func resume(level: Node) -> void:
	if not is_resuming():
		return
	var data := pending
	pending = {}
	restore(level, data)
	var tree := level.get_tree()
	for i in ORDER_FRAMES:
		await tree.physics_frame
	if not is_instance_valid(level) or not level.is_inside_tree():
		return
	restore_orders(level, data)
	var hud := level.get_node_or_null(^"HUD") as Hud
	if hud and hud.quick_saver:
		hud.quick_saver.resumed(data)

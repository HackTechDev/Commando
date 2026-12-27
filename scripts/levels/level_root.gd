class_name LevelRoot
extends Node3D
## Racine d'un niveau : charge les textures externes de ses matériaux
## (`TextureLibrary`), génère la navigation à partir de la géométrie, et la
## recalcule quand un obstacle est déplacé.
##
## La première génération se fait en arrière-plan derrière un écran de
## chargement, jeu en pause : personne ne bouge avant que les chemins existent.
## `level_ready` est émis à la fin.

signal level_ready

## Images de physique attendues au plus pour que la carte de navigation
## intègre le maillage généré.
const MAP_SYNC_MAX_FRAMES := 300
## Intervalle (images) avant de renvoyer le maillage à une carte qui ne l'a pas pris.
const MAP_SYNC_RETRY_FRAMES := 20

## Carte de nuit : les ennemis voient moins loin (`NIGHT_SIGHT`), et les
## opérateurs qui portent des JVN voient en vision nocturne (`NightVision`).
@export var night: bool = false
## Tenue de rigueur (`GearCatalog.CLOTHING`, vide : aucune) : l'occasion de la
## mission (réception, rue animée…). Un opérateur en tenue civile s'y fond
## dans la foule (`Commando.blend_factor`).
@export var dress_code: StringName = &""
## Heure qui avance (`DayCycle`) : minutes de mission par seconde de jeu
## (0 : l'heure ne bouge pas). Lumière, nuit (`darkness`) et vue des
## gardes suivent l'heure de la mission (`MissionInfo.time`).
@export_range(0.0, 10.0, 0.05, "or_greater") var time_flow: float = 0.0
## Cycle du jour (`time_flow` > 0, ou heure d'essai choisie), sinon null.
var day_cycle: DayCycle
## Heure de départ (« HH:MM ») choisie à la préparation d'une carte d'essai
## (`LevelCatalog.is_test`) ; vide : celle de la mission. Elle remplace
## l'heure de la mission et la lumière, la nuit et la vue des gardes la
## suivent (`DayCycle`), même si l'heure n'avance pas.
static var trial_hour: String = ""
## Vent (m/s, à plat) : les nuages de fumigène dérivent avec lui.
@export var wind := Vector3(0.45, 0.0, 0.2)
## Sol meuble (sable, terre) : le Viper et le MRAP y soulèvent de la poussière et y
## laissent des ornières que les gardes remarquent (`VehicleTracks`). Une
## carte enneigée l'est toujours.
@export var soft_ground: bool = false
## Part de la portée de vue lointaine des ennemis qui reste la nuit.
const NIGHT_SIGHT := 0.55

## Vrai une fois la navigation générée et le jeu lancé.
var is_level_ready: bool = false

@onready var _navigation: NavigationRegion3D = $NavigationRegion3D

## Une nouvelle demande est arrivée pendant un calcul en cours.
var _bake_pending: bool = false
var _loading_screen: LoadingScreen
var _was_paused: bool = false


## Avant les unités : graine des tirages de la mission (`GameRng`).
func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		QuickSave.keep_for(scene_file_path)
		print("Graine de la mission : %d" % GameRng.begin_mission())
		_enlist_added_operators()


## Écart (m) entre deux opérateurs ajoutés, en rangs derrière l'équipe.
const ADDED_SPACING := 1.6
## Opérateurs ajoutés à l'équipe (`OperatorRoster`, au-delà de ceux que la
## carte place) : posés en rangs derrière l'équipe, avant que les nœuds
## soient prêts (portraits du HUD, sélection). Seulement sur une carte qui
## place l'équipe entière (`OperatorRoster.SIZE` opérateurs du profil).
var _added_operators: Array[Commando] = []


func _enlist_added_operators() -> void:
	var units := get_node_or_null("Units")
	if units == null:
		return
	var team: Array[Commando] = []
	for child in units.get_children():
		if child is Commando and (child as Commando).use_roster:
			team.append(child as Commando)
	var roster := OperatorRoster.current()
	if team.size() < OperatorRoster.SIZE or team.size() >= roster.operators.size() or team[0].scene_file_path.is_empty():
		return
	team.sort_custom(func(a: Commando, b: Commando) -> bool: return a.unit_index < b.unit_index)
	var center := Vector3.ZERO
	var last := 0
	for unit in team:
		center += unit.position
		last = maxi(last, unit.unit_index)
	center /= team.size()
	# Côté de l'équipe le plus loin des ennemis placés sur la carte (derrière
	# elle, à l'opposé du regard du premier, à égalité).
	var basis := team[0].transform.basis.orthonormalized()
	var behind := Vector3(basis.z.x, 0.0, basis.z.z).normalized()
	if behind == Vector3.ZERO:
		behind = Vector3.BACK
	var foes: Array[Vector3] = []
	var enemies := get_node_or_null("Enemies") as Node3D
	if enemies:
		for child in enemies.get_children():
			if child is Node3D:
				foes.append(units.transform.affine_inverse() * (enemies.transform * (child as Node3D).transform.origin))
	var count := roster.operators.size() - last
	var best: Array[Vector3] = []
	var best_score := -INF
	for turn in 4:
		var side := behind.rotated(Vector3.UP, turn * PI / 2.0)
		var spots := _ranks(team, center, side, count)
		var score := INF
		for spot in spots:
			for foe in foes:
				score = minf(score, spot.distance_to(foe))
		if turn == 0:
			score += 0.01
		if score > best_score:
			best_score = score
			best = spots
	var scene := load(team[0].scene_file_path) as PackedScene
	for k in count:
		var profile := roster.profile(last + k + 1)
		var unit := scene.instantiate() as Commando
		unit.unit_index = last + k + 1
		unit.display_name = profile.callsign
		unit.name = profile.callsign.validate_node_name() if not profile.callsign.is_empty() else "Operator%d" % unit.unit_index
		unit.transform = team[0].transform
		unit.position = best[k]
		units.add_child(unit, true)
		_added_operators.append(unit)


## Places de `count` opérateurs en rangs de quatre du côté `side` de
## l'équipe (repère de `Units`), au-delà de son membre le plus avancé de ce
## côté.
func _ranks(team: Array[Commando], center: Vector3, side: Vector3, count: int) -> Array[Vector3]:
	var across := side.cross(Vector3.UP)
	var depth := 0.0
	for unit in team:
		depth = maxf(depth, (unit.position - center).dot(side))
	var spots: Array[Vector3] = []
	for k in count:
		var row := floori(k / 4.0)
		var in_row := mini(4, count - row * 4)
		spots.append(center + side * (depth + ADDED_SPACING * (row + 1)) + across * ((k % 4) - (in_row - 1) / 2.0) * ADDED_SPACING)
	return spots


## Opérateurs ajoutés ramenés sur la navigation (un rang derrière l'équipe
## peut tomber dans un mur ou un décor).
func _settle_added_operators() -> void:
	var map := get_world_3d().navigation_map
	for unit in _added_operators:
		if is_instance_valid(unit):
			unit.global_position = NavigationServer3D.map_get_closest_point(map, unit.global_position)


func _ready() -> void:
	# Nouvelle partie : l'alerte du niveau précédent ne compte plus.
	GameState.alert_level = GameState.AlertLevel.CALM
	Roof.view_level = -1
	Roof.hovered = null
	# La carte de navigation doit avoir la même résolution que le maillage
	# (plus fine sur les cartes aux couloirs étroits).
	var map := get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(map, _navigation.navigation_mesh.cell_size)
	NavigationServer3D.map_set_cell_height(map, _navigation.navigation_mesh.cell_height)
	# Jumelles : vue verte dès qu'elles sont abaissées (d'office la nuit).
	add_child(NightVision.new(night))
	# Murs et bâtiments qui cachent un opérateur : estompés.
	add_child(OcclusionFader.new())
	# Date, heure et durée de l'opération.
	var clock := OperationClock.new()
	var entry := LevelCatalog.find(level_key())
	clock.setup(entry)
	var trial := MissionInfo.is_time(trial_hour) and LevelCatalog.is_test(entry)
	if trial:
		clock.mission_time = trial_hour
	clock.time_flow = time_flow
	add_child(clock)
	if time_flow > 0.0 or trial:
		day_cycle = DayCycle.new(self)
		add_child(day_cycle)
	var mood := &"night" if night else LevelCatalog.suggested_camo(LevelCatalog.find(level_key()))
	_loading_screen = LoadingScreen.new(LevelCatalog.title_of(scene_file_path), mood)
	add_child(_loading_screen)
	_was_paused = get_tree().paused
	get_tree().paused = true
	_navigation.bake_finished.connect(_on_bake_finished)
	EventBus.navigation_obstacle_moved.connect(_rebake)
	# Cartes UFO:AI : construites sur plusieurs images, avant la navigation.
	for builder: UfoMapLevel in find_children("*", "UfoMapLevel", true, false):
		while not builder.is_built:
			_loading_screen.set_status(builder.build_stage)
			await get_tree().process_frame
			if not is_inside_tree():
				return
	TextureLibrary.apply_to_tree(self)
	# Lampes qu'on éteint (balle, groupe électrogène).
	StreetLamp.adopt_all(self)
	# Les caisses ont déjà choisi leur variante (`_ready` des enfants).
	_loading_screen.set_status("Préparation des chemins")
	_navigation.bake_navigation_mesh(true)


## Tenue de rigueur de la carte de `node` (vide hors d'une carte).
static func dress_code_of(node: Node) -> StringName:
	var parent := node.get_parent()
	while parent:
		if parent is LevelRoot:
			return (parent as LevelRoot).dress_code
		parent = parent.get_parent()
	return &""


## Vrai si `node` est dans une carte de nuit (obscurité à moitié au
## moins : `darkness_of`).
static func is_night(node: Node) -> bool:
	return darkness_of(node) >= 0.5


## Obscurité de la carte de `node` : 0 de jour, 1 en pleine nuit.
static func darkness_of(node: Node) -> float:
	var parent := node.get_parent()
	while parent:
		if parent is LevelRoot:
			return (parent as LevelRoot).darkness()
		parent = parent.get_parent()
	return 0.0


## Obscurité de cette carte : 0 de jour, 1 en pleine nuit.
func darkness() -> float:
	if day_cycle:
		return day_cycle.darkness
	return 1.0 if night else 0.0


## Clé de ce niveau (aperçu, dernière carte jouée : `LevelCatalog.key_of`).
func level_key() -> String:
	var map := find_child("Map", true, false) as UfoMapLevel
	return LevelCatalog.key_for(scene_file_path, map.map_file if map else "")


func _exit_tree() -> void:
	TextureLibrary.clear()
	# Niveau quitté pendant le chargement : ne pas laisser le jeu en pause.
	if not is_level_ready:
		get_tree().paused = _was_paused


## Recalcule la navigation en arrière-plan (un seul calcul à la fois).
func _rebake() -> void:
	if not is_level_ready or _navigation.is_baking():
		_bake_pending = true
		return
	_navigation.bake_navigation_mesh(true)


func _on_bake_finished() -> void:
	if not is_level_ready:
		# La carte de navigation ne prend le nouveau maillage qu'après une ou
		# plusieurs synchronisations (images de physique, plus sur une grande
		# carte) : les chemins demandés avant seraient vides.
		await _wait_for_navigation_map()
		if not is_inside_tree():
			return
		_settle_added_operators()
		is_level_ready = true
		get_tree().paused = _was_paused
		_loading_screen.queue_free()
		_loading_screen = null
		level_ready.emit()
		# Chargement d'une sauvegarde rapide demandé (`QuickSave.load_level`).
		QuickSave.resume(self)
		LevelPreview.capture_if_missing(self, level_key())
	if _bake_pending:
		_bake_pending = false
		_rebake()


## Attend que la carte de navigation contienne le maillage généré : un de ses
## sommets s'y retrouve (au plus `MAP_SYNC_MAX_FRAMES` images).
func _wait_for_navigation_map() -> void:
	var vertices := _navigation.navigation_mesh.get_vertices()
	if vertices.is_empty():
		return
	var probe := _navigation.global_transform * vertices[0]
	var map := get_world_3d().navigation_map
	for i in MAP_SYNC_MAX_FRAMES:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if NavigationServer3D.map_get_iteration_id(map) > 0 and NavigationServer3D.map_get_closest_point(map, probe).distance_to(probe) < 0.5:
			return
		# Parfois (environ une fois sur six, quand la génération se termine
		# très vite), la carte ne prend jamais le maillage livré : on le lui
		# renvoie.
		if i % MAP_SYNC_RETRY_FRAMES == MAP_SYNC_RETRY_FRAMES - 1:
			NavigationServer3D.region_set_navigation_mesh(_navigation.get_rid(), _navigation.navigation_mesh)

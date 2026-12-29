extends Node
## Réglages du joueur, conservés entre les parties (`user://settings.cfg`) :
## dernière carte jouée, son activé, volumes, plein écran, défilement par le bord de
## l'écran, dézoom maximal de la carte, parade automatique, touches du
## clavier (`KeyBindings`).

const PATH := "user://settings.cfg"
## Bus audio réglables : nom du bus → libellé.
const BUSES: Dictionary = {&"Master": "Volume général", &"Musique": "Musique", &"SFX": "Effets"}

signal changed

var _config := ConfigFile.new()
## Fichier utilisé (les tests en prennent un autre, pour ne pas toucher aux
## réglages du joueur).
var path: String = PATH


func _ready() -> void:
	_config.load(path)
	apply()
	GameCursor.install()


func _exit_tree() -> void:
	GameCursor.uninstall()


## Bascule sur le fichier `file` (relu ; vide s'il n'existe pas).
func use_file(file: String) -> void:
	path = file
	_config = ConfigFile.new()
	_config.load(path)
	apply()


## Valeur `key` de la section `section` (ou `default`).
func value(section: String, key: String, default: Variant) -> Variant:
	return _config.get_value(section, key, default)


## Change un réglage, l'enregistre et l'applique.
func set_value(section: String, key: String, data: Variant) -> void:
	_config.set_value(section, key, data)
	_config.save(path)
	apply()
	changed.emit()


## Efface toute la section `section` (retour aux valeurs par défaut),
## l'enregistre et l'applique.
func clear_section(section: String) -> void:
	if _config.has_section(section):
		_config.erase_section(section)
	_config.save(path)
	apply()
	changed.emit()


## Scène du dernier niveau lancé (vide au premier lancement).
func last_level() -> String:
	return value("game", "last_level", "")


func set_last_level(scene_or_map: String) -> void:
	set_value("game", "last_level", scene_or_map)


## Son activé (page « Configuration ») : coupé, plus aucun bus n'est
## entendu, quels que soient les volumes.
func sound_enabled() -> bool:
	return value("audio", "enabled", true)


## Volume (0 à 1) du bus `bus`.
func volume(bus: StringName) -> float:
	return value("audio", String(bus), 1.0)


func edge_scroll() -> bool:
	return value("display", "edge_scroll", true)


## La caméra suit le Sabre qui roule avec un passager sélectionné.
func follow_vehicle() -> bool:
	return value("display", "follow_vehicle", true)


## Dézoom maximal de la molette (hauteur de vue, m), page « Configuration » :
## une carte qui permet de dézoomer plus loin garde sa limite
## (`CameraRig.max_size`).
const MAP_ZOOM_MIN := 40.0
const MAP_ZOOM_MAX := 200.0


func map_zoom() -> float:
	return clampf(float(value("display", "map_zoom", MAP_ZOOM_MIN)), MAP_ZOOM_MIN, MAP_ZOOM_MAX)


## Vue la plus rasante de la caméra de la carte (degrés au-dessus du sol,
## touche `camera_tilt_down`), et bornes du réglage : au plus l'inclinaison
## d'origine.
const LOW_ANGLE_MIN := 10.0
const LOW_ANGLE_MAX := 35.0
const LOW_ANGLE := 20.0


func low_angle() -> float:
	return clampf(float(value("display", "low_angle", LOW_ANGLE)), LOW_ANGLE_MIN, LOW_ANGLE_MAX)


func fullscreen() -> bool:
	return value("display", "fullscreen", false)


## Parade automatique (tirage au sort) au lieu de la touche de parade.
func auto_parry() -> bool:
	return value("gameplay", "auto_parry", false)


## Vues subjectives : la souris tourne la vue sans maintenir la molette.
func free_look() -> bool:
	return value("gameplay", "free_look", false)


## Générique au lancement du jeu (`OpeningCredits`).
func opening_credits() -> bool:
	return value("gameplay", "opening_credits", true)


## Cinématique de sortie quand on quitte le jeu (bouton « Quitter »).
func closing_credits() -> bool:
	return value("gameplay", "closing_credits", true)


## Transmission d'état-major pendant le chargement d'une mission
## (`StaffTransmission`).
func staff_transmission() -> bool:
	return value("gameplay", "staff_transmission", true)


## Hangar animé derrière le menu principal (`MenuHangar`).
func menu_hangar() -> bool:
	return value("gameplay", "menu_hangar", true)


## Cinématique d'ouverture des missions qui en ont une (`IntroCinematic`).
func intro_cinematic() -> bool:
	return value("gameplay", "intro_cinematic", true)


## Astuce `id` masquée par le joueur (`TutorialPanel`) : elle ne s'ouvre plus
## d'elle-même au début de la carte.
func tip_hidden(id: StringName) -> bool:
	return value("tips", String(id), false)


func set_tip_hidden(id: StringName, hidden: bool) -> void:
	if tip_hidden(id) != hidden:
		set_value("tips", String(id), hidden)


## Applique volumes, mode d'affichage, parade automatique et touches.
func apply() -> void:
	Commando.auto_parry = auto_parry()
	KeyBindings.apply(self)
	for bus: StringName in BUSES:
		var index := AudioServer.get_bus_index(bus)
		if index >= 0:
			var linear := volume(bus)
			AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))
			AudioServer.set_bus_mute(index, linear <= 0.001 or (bus == &"Master" and not sound_enabled()))
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen() else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode and not (mode == DisplayServer.WINDOW_MODE_WINDOWED and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED):
			DisplayServer.window_set_mode(mode)



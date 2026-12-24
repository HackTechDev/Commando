@tool
class_name IntroCinematic
extends Node3D
## Cinématique d'ouverture : insertion de l'équipe par un Osprey.
##
## Posé dans la scène d'un niveau, le nœud marque la place où l'appareil se
## pose (son -Z : le nez ; la rampe s'ouvre vers +Z, du côté de l'équipe).
## Au démarrage de la partie (navigation prête), le jeu est mis en pause et
## la cinématique joue sa scène, sans toucher aux règles : l'appareil arrive,
## l'équipe attend dans la soute puis se lève, la rampe s'ouvre, il se pose,
## les opérateurs dévalent la rampe et courent un par un jusqu'à leur place
## de départ (un genou à terre), il repart ; fondu, la partie commence.
##
## Tout se règle dans l'éditeur, sous le nœud :
## - `Approach` et `Departure` : points de passage (`CinematicKey` :
##   position, cap, instant) de l'arrivée (le dernier : posé) et du départ
##   (le premier : décollage) ; le trajet est tracé en jaune ;
## - `Shots` : plans de caméra (`CinematicShot`), avec leur début, leur
##   cible, leur travelling (enfant `End`) ;
## - `Escorts` (facultatif) : appareils d'escorte (`CinematicEscort`), qui
##   suivent le trajet décalés et en retard ;
## - `Camera` : la caméra de la cinématique ; dans l'éditeur, elle montre
##   l'image à `preview_time` (case « Aperçu » de la vue 3D) ;
## - dans l'inspecteur : moments clés, sous-titres (`CinematicLine`), titre,
##   et l'aperçu (curseur de temps, Lire, Arrêter), qui place l'appareil,
##   la rampe et des silhouettes des opérateurs.
##
## Deux fins (`ending`) : `LANDING`, ci-dessus ; `HOVER`, pour une mission
## qui commence en vol stationnaire (insertion, « Nuit sans lune ») : pas
## de pose, les opérateurs se lèvent et attendent face à la rampe ouverte ;
## la cinématique se cale sur le vrai appareil (`Tiltrotor` en insertion :
## place, hauteur, cellule, livrée), masqué pendant la scène, et rend la
## main au moment du rappel.
##
## Troisième fin, `FAST_ROPE` (générique) : stationnaire au-dessus d'un toit,
## la corde tombe du bout de la rampe (`rope_drop`), les opérateurs
## descendent l'un après l'autre (`run_start`, `run_stagger`), courent à
## leur place et s'y mettent un genou à terre, en joue. Sans équipe en jeu,
## les places sont les marqueurs enfants du nœud `Team`, et les opérateurs
## des figurants équipés selon les profils de l'équipe (`OperatorRoster`).
##
## Fin `BOARDING` (exfiltration, cinématique de sortie) : l'inverse. Les
## opérateurs attendent à leur place, en joue, l'appareil posé rampe
## ouverte ; l'un après l'autre (`run_start`, `run_stagger`), ils courent à
## la rampe, la remontent et s'assoient ; l'appareil repart (`Departure`).
##
## L'appareil est un décor (modèle de la cellule `airframe`, sans collision ni règles) ; en
## jeu, les opérateurs sont les vrais, figés (arbre en pause), leur modèle
## animé par la cinématique. Échap (`skip_cinematic`) la passe ; l'option
## « Cinématique d'ouverture » (`Settings.intro_cinematic`) la désactive.

signal finished

enum Ending { LANDING, HOVER, FAST_ROPE, BOARDING }

## Faux : jamais de cinématique (tests, pilotes de rendu).
static var enabled: bool = true

@export_group("Appareil")
## Cellule montrée (en fin `HOVER`, celle du vrai appareil).
@export var airframe: Tiltrotor.Airframe = Tiltrotor.Airframe.OSPREY:
	set(value):
		airframe = value
		_rebuild_preview()
@export var livery: TiltrotorModel.Livery = TiltrotorModel.Livery.OLIVE:
	set(value):
		livery = value
		_rebuild_preview()
@export var tail_number: String = "21":
	set(value):
		tail_number = value
		_rebuild_preview()
## Feux de navigation allumés, feux anticollision rouges et stroboscope
## blanc clignotants, sur la tête et les escortes (vol de jour ou de
## soirée ; éteints : vol tactique de nuit).
@export var aircraft_lights: bool = false:
	set(value):
		aircraft_lights = value
		_rebuild_preview()
## Train rentré pendant tout le vol, stationnaire compris (fin sans pose).
@export var gear_up: bool = false:
	set(value):
		gear_up = value
		_rebuild_preview()
## Instant (s) où le train rentre, après un décollage (fin `BOARDING`) ;
## négatif : il suit seulement la vitesse, comme en jeu.
@export var gear_up_after: float = -1.0

@export_group("Déroulement")
## Faux : sans équipe (générique du jeu, `OpeningCredits`) ; l'option
## « Cinématique d'ouverture » des missions ne s'applique pas.
@export var with_team: bool = true
## Fin de la scène : pose et course jusqu'aux places, ou stationnaire,
## l'équipe prête au rappel (voir plus haut).
@export var ending: Ending = Ending.LANDING
## Durée totale ; le fondu de fin commence à `fade_out`.
@export_range(1.0, 120.0, 0.05, "or_greater", "suffix:s") var duration: float = 27.0
@export_range(0.0, 120.0, 0.05, "or_greater", "suffix:s") var fade_out: float = 26.0
## Dans la soute : les opérateurs se lèvent (l'un après l'autre, 0,15 s
## d'écart) et gagnent l'allée.
@export_range(0.0, 120.0, 0.05, "or_greater", "suffix:s") var stand_up: float = 6.9
## Rampe : ouverture (3 s) et fermeture (2,2 s) ; en fin `FAST_ROPE`, la
## corde est larguée quand la rampe se referme.
@export_range(0.0, 120.0, 0.05, "or_greater", "suffix:s") var ramp_open: float = 7.6
@export_range(0.0, 120.0, 0.05, "or_greater", "suffix:s") var ramp_close: float = 18.2
## Départ en courant du premier opérateur, puis écart entre deux.
@export_range(0.0, 120.0, 0.05, "or_greater", "suffix:s") var run_start: float = 12.3
@export_range(0.0, 5.0, 0.05, "suffix:s") var run_stagger: float = 0.55
## Vitesses de course (m/s) : sur la rampe, au sol.
@export_range(0.5, 10.0, 0.1, "suffix:m/s") var ramp_speed: float = 3.6
@export_range(0.5, 10.0, 0.1, "suffix:m/s") var run_speed: float = 5.4
## Fin `FAST_ROPE` : corde jetée du bout de la rampe à `rope_drop` (s),
## jusqu'au toit à `rope_floor` m au-dessus du nœud ; vitesse de glissade
## le long de la corde (m/s).
@export_range(0.0, 120.0, 0.05, "or_greater", "suffix:s") var rope_drop: float = 16.0
@export_range(0.0, 200.0, 0.1, "or_greater", "suffix:m") var rope_floor: float = 0.0
@export_range(0.5, 10.0, 0.1, "suffix:m/s") var rope_speed: float = 4.0
## Décollage (`Departure`) : nacelles tenues à la verticale, rotors à
## plat, pendant ces premières secondes après le premier point ; puis, si
## `conversion_time` est positif, elles basculent vers l'avant en autant
## de secondes, hélices face à la route (mode avion).
@export_range(0.0, 30.0, 0.05, "or_greater", "suffix:s") var vertical_climb: float = 0.0
@export_range(0.0, 30.0, 0.05, "or_greater", "suffix:s") var conversion_time: float = 0.0

@export_group("Textes")
## Titre affiché au début (vide : titre de la mission et heure).
@export_multiline var title_text: String = ""
## Titre visible de `title_time.x` à `title_time.y` (s).
@export var title_time := Vector2(0.6, 4.3)
## Taille du titre ; centré à l'écran (sinon en bas à gauche).
@export_range(12, 160, 1) var title_size: int = 34
@export var title_centered: bool = false
## Titre écrit lettre à lettre en `title_reveal` s (0 : fondu simple),
## puis balayé par un reflet lumineux.
@export_range(0.0, 5.0, 0.05, "suffix:s") var title_reveal: float = 0.0
@export var subtitles: Array[CinematicLine] = []
## Indication « Échap : passer » en haut à droite (faux : trailer).
@export var skip_hint: bool = true

@export_group("Aperçu dans l'éditeur")
## Instant montré dans l'éditeur : appareil, rampe, silhouettes, caméra.
@export_range(0.0, 120.0, 0.05, "or_greater", "suffix:s") var preview_time: float = 0.0:
	set(value):
		preview_time = maxf(value, 0.0)
		_preview()
@export_tool_button("Lire", "Play") var play_button: Callable = _play_preview
@export_tool_button("Arrêter", "Stop") var stop_button: Callable = _stop_preview

## Places des opérateurs dans la soute (indices de `OspreyModel.seat_points` :
## gauche puis droite, de l'avant vers la rampe), en quinconce : assis
## pieds avancés, deux opérateurs face à face se toucheraient.
const SEATS: Array[int] = [2, 5, 8]
const LETTERBOX := 0.11
## Écart (s) pour estimer vitesse et accélération sur le trajet.
const PROBE := 0.05
## Glissade : mains sur la corde (s) ; la corde tombe en `ROPE_FALL` s.
const ROPE_GRAB := 0.45
const ROPE_FALL := 0.6
## Durées d'ouverture et de fermeture de la rampe.
const RAMP_OPENING := 3.0
const RAMP_CLOSING := 2.2

var _time: float = 0.0
var _running: bool = false
var _playing_preview: bool = false
var _holder: Node3D
var _model: TiltrotorModel
## Escortes : [{"node": CinematicEscort, "holder": Node3D, "model":
## TiltrotorModel}].
var _escorts: Array[Dictionary] = []
## Feux anticollision : [{"meshes": Array[Node3D], "strobe": Node3D,
## "phase": float}].
var _beacons: Array[Dictionary] = []
## Fin `HOVER` : le vrai appareil d'insertion (masqué pendant la scène) et
## sa hauteur de vol stationnaire.
var _real_aircraft: Tiltrotor
var _hover_height: float = -1.0
var _camera: Camera3D
var _previous_camera: Camera3D
var _dust: Downwash
var _rotor: AudioStreamPlayer3D
var _cabin_light: OmniLight3D
var _overlay: CanvasLayer
var _fade: ColorRect
var _title: Label
var _subtitle: Label
var _hint: Label
var _path_line: MeshInstance3D
## Message radio affiché (grésillement joué une fois).
var _radio_line: CinematicLine = null
## Vitrage rendu transparent (plan pris de l'intérieur).
var _glass_clear: bool = false
## Corde de la fin `FAST_ROPE`.
var _rope: MeshInstance3D
## Calques d'interface masqués pendant la cinématique (pas la vue des
## jumelles).
var _hidden_layers: Array[CanvasLayer] = []
var _was_paused: bool = false
var _mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
## Opérateurs : unité (en jeu) ou silhouette (aperçu), modèle, place de
## départ (monde), éléments masqués.
var _crew: Array[Dictionary] = []


func _ready() -> void:
	if Engine.is_editor_hint():
		_rebuild_preview.call_deferred()
		return
	if not enabled or (with_team and (QuickSave.is_resuming() or not Settings.intro_cinematic())):
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_wait_for_level.call_deferred()


func _wait_for_level() -> void:
	var level := _level_root()
	if level and not level.is_level_ready:
		await level.level_ready
	if not is_inside_tree():
		return
	start()


func _level_root() -> LevelRoot:
	var node := get_parent()
	while node and not node is LevelRoot:
		node = node.get_parent()
	return node as LevelRoot


## Lance la cinématique : jeu en pause, interface masquée, décor construit.
func start() -> void:
	if _running:
		return
	_crew.clear()
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead:
			_crew.append({"body": unit, "figure": unit.get_node(^"SoldierModel"), "home": unit.global_transform, "hidden": []})
	if _crew.is_empty() and with_team:
		queue_free()
		return
	_crew.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["body"] as Commando).unit_index < (b["body"] as Commando).unit_index)
	if _crew.is_empty():
		_add_figures(_team_markers())
	if ending == Ending.HOVER:
		_align_on_real_aircraft()
	_running = true
	OcclusionFader.suspended += 1
	_was_paused = get_tree().paused
	get_tree().paused = true
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_hide_interface()
	_previous_camera = get_viewport().get_camera_3d()
	_build_aircraft()
	_build_rope()
	_build_sound_and_dust()
	_camera = _camera_node()
	# Sans les cônes de vision des gardes (calque des surimpressions).
	_camera.cull_mask &= ~LevelPreview.OVERLAY_LAYER
	_camera.make_current()
	_build_overlay()
	_prepare_crew()
	# Pas d'assiette établie d'un coup (aperçu) : l'appareil garde son
	# régime d'entrée.
	_update(0.0, 0.001)


## Fin `HOVER` : le nœud se place sous le vrai appareil d'insertion (au
## sol, même cap), en prend la cellule et la livrée, et le masque.
func _align_on_real_aircraft() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	for node in scene.find_children("*", "Node3D", true, false):
		var aircraft := node as Tiltrotor
		if aircraft and aircraft.insertion and aircraft.is_airborne:
			_real_aircraft = aircraft
			break
	if _real_aircraft == null:
		return
	airframe = _real_aircraft.airframe
	livery = _real_aircraft.livery
	tail_number = _real_aircraft.tail_number
	_hover_height = _real_aircraft.global_position.y - _real_aircraft.ground_y
	var ground := _real_aircraft.global_position
	ground.y = _real_aircraft.ground_y
	global_transform = Transform3D(Basis(Vector3.UP, _real_aircraft.global_rotation.y), ground)
	_real_aircraft.visible = false


func is_running() -> bool:
	return _running


## Passe directement à la fin.
func skip() -> void:
	if _running:
		_finish()


func _input(event: InputEvent) -> void:
	if _running and event.is_action_pressed(&"skip_cinematic"):
		get_viewport().set_input_as_handled()
		skip()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		if _playing_preview:
			preview_time += delta
			if preview_time >= duration:
				_stop_preview()
		_draw_path()
		return
	if not _running:
		return
	_time += delta
	if _time >= duration:
		_finish()
		return
	_update(_time, delta)


# --- Données de la scène -----------------------------------------------------------

## Points de passage d'un trajet (`Approach`, `Departure`), dans l'ordre
## des temps : [temps, position, cap (rad)] dans le repère du nœud.
func _keys(group: StringName) -> Array:
	var keys: Array = []
	var parent := get_node_or_null(NodePath(String(group)))
	if parent == null:
		return keys
	for child in parent.get_children():
		var key := child as CinematicKey
		if key:
			var local := global_transform.affine_inverse() * key.global_transform
			keys.append([key.time, local.origin, local.basis.get_euler().y])
	keys.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	# Fin `HOVER` en jeu : le dernier point est la place du vrai appareil.
	if group == &"Approach" and _hover_height >= 0.0 and not keys.is_empty():
		keys[keys.size() - 1] = [keys[keys.size() - 1][0], Vector3(0, _hover_height, 0), 0.0]
	return keys


func _shots() -> Array[CinematicShot]:
	var shots: Array[CinematicShot] = []
	var parent := get_node_or_null(^"Shots")
	if parent:
		for child in parent.get_children():
			if child is CinematicShot:
				shots.append(child)
	shots.sort_custom(func(a: CinematicShot, b: CinematicShot) -> bool: return a.start < b.start)
	return shots


## Caméra de la cinématique (enfant `Camera`, créé s'il manque).
func _camera_node() -> Camera3D:
	var camera := get_node_or_null(^"Camera") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera"
		camera.far = 600.0
		add_child(camera)
	camera.top_level = true
	camera.near = 0.05
	return camera


# --- Construction ------------------------------------------------------------------

func _build_aircraft() -> void:
	if is_instance_valid(_holder):
		_holder.queue_free()
	_holder = Node3D.new()
	_holder.name = "Aircraft"
	add_child(_holder)
	_model = _make_model(airframe)
	_model.name = "Model"
	_model.livery = livery
	_model.tail_number = tail_number
	_holder.add_child(_model)
	_model.rotor_speed = 0.0 if Engine.is_editor_hint() else Tiltrotor.FLIGHT_ROTOR_SPEED
	_beacons.clear()
	_light_up(_model, 0.0)
	_model.prepare_arrival(_entry_speed())
	_lock_gear(_model)
	# Lumière rouge de la soute (vol tactique).
	_cabin_light = OmniLight3D.new()
	_cabin_light.light_color = Color(1.0, 0.18, 0.12)
	_cabin_light.light_energy = 0.35
	_cabin_light.omni_range = 3.2 * _model.game_scale
	_cabin_light.position = Vector3(0, _model.floor_height + 1.6, _model.cabin_back - 3.8)
	_model.add_child(_cabin_light)
	_build_escorts()


## Train de `model` rentré d'emblée si `gear_up`.
func _lock_gear(model: TiltrotorModel) -> void:
	model.gear_locked_up = gear_up
	if gear_up and model is OspreyModel:
		(model as OspreyModel).gear_out = 0.0
		(model as OspreyModel).gear_goal = 0.0


## Feux de `model` selon `aircraft_lights` : position fixes, anticollision
## (dessus et dessous) et stroboscope, qui clignotent décalés de `phase` s.
func _light_up(model: TiltrotorModel, phase: float) -> void:
	model.set_lights(aircraft_lights)
	if not aircraft_lights:
		return
	var top := model.ir_strobe.position if model.ir_strobe else Vector3(0, 4.0, 0)
	var meshes: Array[Node3D] = []
	for at: Vector3 in [top + Vector3(0, 0.12, -0.6), Vector3(top.x, 0.42, top.z - 0.6)]:
		var bulb := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.2
		sphere.height = 0.4
		bulb.mesh = sphere
		# Émission au-dessus du seuil de lueur : le feu se voit de loin.
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(0.2, 0.0, 0.0)
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.12, 0.06)
		glow.emission_energy_multiplier = 14.0
		bulb.material_override = glow
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bulb.position = at
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.15, 0.1)
		light.light_energy = 2.0
		light.omni_range = 6.0
		bulb.add_child(light)
		model.add_child(bulb)
		meshes.append(bulb)
	if model.ir_strobe:
		var flash := StandardMaterial3D.new()
		flash.albedo_color = Color.WHITE
		flash.emission_enabled = true
		flash.emission = Color.WHITE
		flash.emission_energy_multiplier = 20.0
		model.ir_strobe.material_override = flash
	_beacons.append({"meshes": meshes, "strobe": model.ir_strobe, "phase": phase})


## Clignotement des feux à `t` : anticollision une fois par seconde,
## stroboscope en double éclat toutes les 1,6 s.
func _blink(t: float) -> void:
	for beacon in _beacons:
		var phase: float = beacon["phase"]
		var on := fmod(t + phase, 1.0) < 0.14
		for bulb: Node3D in beacon["meshes"]:
			if is_instance_valid(bulb):
				bulb.visible = on
		var strobe := beacon["strobe"] as Node3D
		if is_instance_valid(strobe):
			var cycle := fmod(t + phase * 1.7, 1.6)
			strobe.visible = cycle < 0.05 or (cycle > 0.16 and cycle < 0.21)


static func _make_model(cell: Tiltrotor.Airframe) -> TiltrotorModel:
	match cell:
		Tiltrotor.Airframe.OSPREY:
			return OspreyModel.new()
		Tiltrotor.Airframe.DAP:
			return DapModel.new()
	return TiltrotorModel.new()


## Appareils d'escorte (enfants `CinematicEscort` du nœud `Escorts`).
func _build_escorts() -> void:
	for entry in _escorts:
		if is_instance_valid(entry["holder"]):
			(entry["holder"] as Node).queue_free()
	_escorts.clear()
	var group := get_node_or_null(^"Escorts")
	if group == null:
		return
	for child in group.get_children():
		var escort := child as CinematicEscort
		if escort == null:
			continue
		var holder := Node3D.new()
		holder.name = "Escort%s" % escort.name
		add_child(holder)
		var model := _make_model(escort.airframe)
		model.name = "Model"
		model.livery = escort.livery
		model.tail_number = escort.tail_number
		holder.add_child(model)
		model.rotor_speed = 0.0 if Engine.is_editor_hint() else Tiltrotor.FLIGHT_ROTOR_SPEED
		_light_up(model, 0.37 * (_escorts.size() + 1))
		model.prepare_arrival(_entry_speed())
		_lock_gear(model)
		_escorts.append({"node": escort, "holder": holder, "model": model})


## Vitesse (m/s) entre les deux premiers points de l'arrivée : nacelles et
## train réglés d'emblée pour elle.
func _entry_speed() -> float:
	var keys := _keys(&"Approach")
	if keys.size() < 2:
		return 0.0
	var span: float = maxf(keys[1][0] - keys[0][0], 0.001)
	return (keys[1][1] as Vector3).distance_to(keys[0][1]) / span


func _build_sound_and_dust() -> void:
	_dust = Downwash.make(_model.downwash_radius, 18.0, 0.45)
	add_child(_dust)
	if Sfx.has_sound(_model.rotor_sound):
		_rotor = AudioStreamPlayer3D.new()
		_rotor.stream = Sfx.stream(_model.rotor_sound)
		_rotor.bus = &"SFX"
		_rotor.unit_size = 22.0
		_rotor.max_distance = Tiltrotor.ROTOR_SOUND_RANGE
		_rotor.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		_rotor.volume_db = Tiltrotor.ROTOR_VOLUME
		_rotor.position = Vector3(0, 4.5, 0)
		_holder.add_child(_rotor)
		_rotor.play()
	# Escortes : bruit de rotor plus fort que la tête (elles sont plus loin
	# de la caméra) et claquement des pales, qui les distingue.
	for entry in _escorts:
		var model := entry["model"] as TiltrotorModel
		var escort := entry["node"] as CinematicEscort
		var sounds: Array = [[model.rotor_sound, escort.rotor_boost_db]]
		if escort.blade_slap_db > -79.0:
			sounds.append([model.slap_sound, escort.rotor_boost_db + escort.blade_slap_db])
		for sound: Array in sounds:
			if not Sfx.has_sound(sound[0]):
				continue
			var rotor := AudioStreamPlayer3D.new()
			rotor.name = "RotorSound" if sound == sounds[0] else "BladeSlap"
			rotor.stream = Sfx.stream(sound[0])
			rotor.bus = &"SFX"
			rotor.unit_size = 30.0
			rotor.max_distance = Tiltrotor.ROTOR_SOUND_RANGE
			rotor.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			rotor.volume_db = Tiltrotor.ROTOR_VOLUME + float(sound[1])
			rotor.position = Vector3(0, 4.5, 0)
			(entry["holder"] as Node3D).add_child(rotor)
			rotor.play(randf())


func _hide_interface() -> void:
	_hidden_layers.clear()
	var scene := get_tree().current_scene
	if scene == null:
		return
	for node in scene.find_children("*", "CanvasLayer", true, false):
		var layer := node as CanvasLayer
		if layer is NightVision or not layer.visible:
			continue
		layer.visible = false
		_hidden_layers.append(layer)


func _build_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.name = "CinematicOverlay"
	_overlay.layer = 90
	add_child(_overlay)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0 - LETTERBOX
		bar.anchor_bottom = LETTERBOX if top else 1.0
		_overlay.add_child(bar)
	_title = _label(title_size, Color(0.92, 0.95, 0.9))
	_title.anchor_left = 0.06
	_title.anchor_right = 0.94
	_title.anchor_top = 0.38 if title_centered else 0.62
	_title.anchor_bottom = 0.6 if title_centered else 0.8
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if title_centered else HORIZONTAL_ALIGNMENT_LEFT
	_title.text = _title_text()
	if title_reveal > 0.0:
		# Lettres placées d'avance : le titre ne se recentre pas en s'écrivant.
		_title.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		var sweep := ShaderMaterial.new()
		sweep.shader = _sweep_shader()
		_title.material = sweep
	_subtitle = _label(22, Color(0.95, 0.93, 0.82))
	_subtitle.anchor_left = 0.1
	_subtitle.anchor_right = 0.9
	_subtitle.anchor_top = 1.0 - LETTERBOX - 0.09
	_subtitle.anchor_bottom = 1.0 - LETTERBOX - 0.01
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint = _label(14, Color(0.7, 0.7, 0.7))
	_hint.anchor_left = 0.6
	_hint.anchor_right = 0.98
	_hint.anchor_top = 0.015
	_hint.anchor_bottom = LETTERBOX - 0.015
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.text = "%s : passer" % KeyNames.label(&"skip_cinematic")
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.anchor_right = 1.0
	_fade.anchor_bottom = 1.0
	_overlay.add_child(_fade)


## Reflet lumineux qui traverse le titre (bande oblique, en fraction de
## l'écran).
static func _sweep_shader() -> Shader:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float sweep = -1.0;
void fragment() {
	vec4 color = texture(TEXTURE, UV) * COLOR;
	float x = SCREEN_UV.x + (SCREEN_UV.y - 0.5) * 0.25;
	float band = exp(-pow((x - sweep) / 0.05, 2.0));
	// Lettres dorées et contour embrasé au passage du reflet.
	vec3 gold = color.r + color.g > 0.5 ? vec3(1.0, 0.78, 0.38) : vec3(0.75, 0.38, 0.1);
	color.rgb = mix(color.rgb, gold, band * 0.9);
	COLOR = color;
}
"""
	return shader


func _label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 6)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay.add_child(label)
	return label


func _title_text() -> String:
	if not title_text.is_empty():
		return title_text
	var info := _mission_info()
	if info == null:
		return ""
	var heading := info.title.to_upper()
	if not info.time.is_empty():
		heading += "\n%s — %s" % [info.time, insertion_label(info.time)]
	return heading


## Libellé du sous-titre selon l'heure « HH:MM » de la mission.
static func insertion_label(time: String) -> String:
	var hour := time.get_slice(":", 0).to_int()
	if hour >= 21 or hour < 6:
		return "insertion de nuit"
	if hour >= 17:
		return "insertion au crépuscule"
	if hour < 9:
		return "insertion à l'aube"
	return "insertion de jour"


func _mission_info() -> MissionInfo:
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path.is_empty():
		return null
	var path := scene.scene_file_path.get_base_dir().path_join(MissionInfo.FILE_NAME)
	return load(path) as MissionInfo if ResourceLoader.exists(path) else null


## Places de l'équipe sans opérateurs en jeu : marqueurs enfants de `Team`.
func _team_markers() -> Array[Node3D]:
	var markers: Array[Node3D] = []
	var team := get_node_or_null(^"Team")
	if team:
		for child in team.get_children():
			if child is Node3D:
				markers.append(child)
	return markers


## Figurants (pas de vrais opérateurs) aux places `homes` : les opérateurs
## de l'équipe, en tenue d'assaut complète (`OperatorProfile.assault_kit`).
func _add_figures(homes: Array[Node3D]) -> void:
	for i in homes.size():
		var figure := SoldierModel.new()
		figure.name = "Figure%d" % i
		figure.outfit = OperatorRoster.current().profile(i % OperatorRoster.SIZE + 1).assault_kit()
		figure.silent = true
		add_child(figure)
		figure.top_level = true
		figure.global_transform = homes[i].global_transform
		_crew.append({"body": figure, "figure": figure, "home": homes[i].global_transform, "hidden": []})


## Opérateurs figés (arbre en pause), modèles animés par la cinématique ;
## anneau de sélection et étiquettes masqués.
func _prepare_crew() -> void:
	for entry in _crew:
		var unit := entry["body"] as Commando
		if unit:
			unit.velocity = Vector3.ZERO
			var hidden: Array = []
			for child in unit.get_children():
				var shown := child as Node3D
				if shown and shown.name != &"SoldierModel" and shown.visible:
					shown.visible = false
					hidden.append(shown)
			entry["hidden"] = hidden
		var figure := entry["figure"] as SoldierModel
		figure.process_mode = Node.PROCESS_MODE_ALWAYS
		_seat(figure)


func _seat(figure: SoldierModel) -> void:
	figure.posture = SoldierModel.Posture.CROUCHED
	figure.seated = true
	figure.move_ratio = 0.0
	figure.aiming = false


# --- Déroulement -------------------------------------------------------------------

func _update(t: float, delta: float) -> void:
	_fly(t, delta)
	_blink(t)
	_animate_crew(t)
	_shoot(t)
	if _overlay:
		_dress(t)


## Pose de l'appareil sur son trajet ; assiette, nacelles et train d'après
## la vitesse et l'accélération sur le trajet (`delta` nul : aperçu, assiette
## établie d'un coup) ; souffle au sol ; rampe.
func _fly(t: float, delta: float) -> void:
	var approach := _keys(&"Approach")
	var departure := _keys(&"Departure")
	var lift_off: float = departure[0][0] if not departure.is_empty() else INF
	var keys := approach if t < lift_off or departure.is_empty() else departure
	if keys.is_empty():
		return
	_fly_model(_holder, _model, keys, t, delta, null)
	_hold_nacelles(_model, t - lift_off)
	for entry in _escorts:
		var escort := entry["node"] as CinematicEscort
		if not is_instance_valid(escort):
			continue
		var late := t - escort.delay
		var escort_keys := approach if late < lift_off or departure.is_empty() else departure
		_fly_model(entry["holder"], entry["model"], escort_keys, late, delta, escort)
		_hold_nacelles(entry["model"], late - lift_off)
	if _dust:
		_dust.update_blow(_holder.global_position, 1.0, maxf(delta, 0.001))
	_pose_ramp(_ramp_open_at(t))
	_cabin_light.visible = t < ramp_close
	_hang_rope(t)


## Place `holder` sur le trajet `keys` à `t`, décalé comme l'escorte
## `escort` (null : la tête) ; assiette de `model` d'après sa vitesse et son
## accélération (`delta` nul : aperçu, assiette établie d'un coup).
func _fly_model(holder: Node3D, model: TiltrotorModel, keys: Array, t: float, delta: float, escort: CinematicEscort) -> void:
	var here := _point_at(keys, t, escort)
	holder.transform = Transform3D(Basis(Vector3.UP, here[1]), here[0])
	var before := _point_at(keys, t - PROBE, escort)
	var after := _point_at(keys, t + PROBE, escort)
	var to_world := global_basis
	var vel := to_world * ((after[0] as Vector3) - (before[0] as Vector3)) / (2.0 * PROBE)
	var acc := to_world * ((after[0] as Vector3) - 2.0 * (here[0] as Vector3) + (before[0] as Vector3)) / (PROBE * PROBE)
	var yaw_rate := angle_difference(before[1], after[1]) / (2.0 * PROBE)
	var to_local := holder.global_basis.inverse()
	var height: float = (here[0] as Vector3).y
	if escort == null:
		model.gear_locked_up = gear_up or (gear_up_after >= 0.0 and t >= gear_up_after)
	if delta > 0.0:
		model.update_flight(to_local * vel, (to_local * acc).limit_length(30.0), yaw_rate, height, delta)
	else:
		# Aperçu : on laisse l'assiette, les nacelles et le train s'établir.
		for k in 80:
			model.update_flight(to_local * vel, (to_local * acc).limit_length(30.0), yaw_rate, height, 0.05)


## Montée verticale (`vertical_climb`) puis conversion (`conversion_time`)
## des nacelles de `model` (convertible seulement), à `since` s du
## décollage ; sans conversion imposée, elles suivent la vitesse.
func _hold_nacelles(model: TiltrotorModel, since: float) -> void:
	var osprey := model as OspreyModel
	if osprey == null or since < 0.0:
		return
	if since < vertical_climb:
		osprey.nacelle_angle = 90.0
	elif conversion_time > 0.0:
		var tilt := smoothstep(0.0, 1.0, (since - vertical_climb) / conversion_time)
		osprey.nacelle_angle = minf(osprey.nacelle_angle, 90.0 * (1.0 - tilt))


## Point du trajet `keys` à `t` (retard de l'escorte déjà déduit), décalé
## comme l'escorte `escort` dans le repère de la tête : [position, cap].
func _point_at(keys: Array, t: float, escort: CinematicEscort) -> Array:
	var point: Array = _sample(keys, t)
	if escort:
		var now := t + escort.delay
		point[0] = (point[0] as Vector3) + Basis(Vector3.UP, point[1]) * escort.offset_at(now)
		point[1] = (point[1] as float) + escort.turn_at(now)
	return point


## Ouverture de la rampe à `t` (0 fermée, 1 ouverte).
func _ramp_open_at(t: float) -> float:
	var opening := smoothstep(ramp_open, ramp_open + RAMP_OPENING, t)
	var closing := smoothstep(ramp_close, ramp_close + RAMP_CLOSING, t)
	return opening * (1.0 - closing)


func _pose_ramp(open: float) -> void:
	if _model.ramp_pivot == null:
		return
	_model.ramp_pivot.rotation.x = lerpf(_model.ramp_closed_angle, _model.ramp_open_angle, open)
	_model.ramp_pivot.scale.z = lerpf(_model.ramp_closed_length, 1.0, open)
	if _model.has_method(&"_pose_doors"):
		_model.call(&"_pose_doors", 1.0 - open)


## Position et cap sur les points `keys`, à `t` (interpolation cubique).
func _sample(keys: Array, t: float) -> Array:
	if t <= keys[0][0] or keys.size() == 1:
		return [keys[0][1], keys[0][2]]
	var last: int = keys.size() - 1
	if t >= keys[last][0]:
		return [keys[last][1], keys[last][2]]
	var i := 0
	while i < last - 1 and t > keys[i + 1][0]:
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	# Deux points à la même place : stationnaire entre les deux.
	if _same_place(a, b):
		return [a[1], a[2]]
	var pre: Array = keys[maxi(i - 1, 0)]
	var post: Array = keys[mini(i + 2, last)]
	var span: float = maxf(b[0] - a[0], 0.001)
	var weight: float = (t - a[0]) / span
	var pre_t: float = pre[0] - a[0] if i > 0 else -span
	var post_t: float = post[0] - a[0] if i + 2 <= last else span * 2.0
	# Avant le premier point, la vitesse se prolonge : l'appareil entre dans
	# le champ lancé, pas à l'arrêt.
	var pre_pos: Vector3 = pre[1] if i > 0 else (a[1] as Vector3) * 2.0 - (b[1] as Vector3)
	var pos := (a[1] as Vector3).cubic_interpolate_in_time(b[1], pre_pos, post[1], weight, span, pre_t, post_t)
	if i + 2 <= last and _same_place(b, post):
		# Arrivée en stationnaire : vitesse nulle au point `b` (Hermite,
		# vitesse au départ comme la courbe voisine).
		var start_speed: Vector3 = ((b[1] as Vector3) - pre_pos) / maxf(span - pre_t, 0.001)
		var w2 := weight * weight
		var w3 := w2 * weight
		pos = (a[1] as Vector3) * (2.0 * w3 - 3.0 * w2 + 1.0) + start_speed * span * (w3 - 2.0 * w2 + weight) + (b[1] as Vector3) * (3.0 * w2 - 2.0 * w3)
	# Caps dépliés autour de celui du point `a` (pas de tour complet).
	var yaw_a: float = a[2]
	var yaw_b: float = yaw_a + angle_difference(yaw_a, b[2])
	var yaw_pre: float = yaw_a + angle_difference(yaw_a, pre[2])
	var yaw_post: float = yaw_b + angle_difference(yaw_b, post[2])
	var yaw := cubic_interpolate_in_time(yaw_a, yaw_b, yaw_pre, yaw_post, weight, span, pre_t, post_t)
	return [pos, yaw]


## Corde de la fin `FAST_ROPE` (aucune sinon), masquée jusqu'à `rope_drop`.
func _build_rope() -> void:
	if _rope:
		_rope.queue_free()
		_rope = null
	if ending != Ending.FAST_ROPE:
		return
	_rope = MeshInstance3D.new()
	_rope.name = "Rope"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.03
	cylinder.bottom_radius = 0.03
	cylinder.height = 1.0
	cylinder.radial_segments = 6
	_rope.mesh = cylinder
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.32, 0.3, 0.24)
	material.roughness = 0.9
	_rope.material_override = material
	_rope.top_level = true
	_rope.visible = false
	add_child(_rope)


## Point d'accroche de la corde (monde) : sous la carlingue (Osprey :
## sous la queue, au-dessus du bout de la rampe), ou bout de la rampe.
func rope_top() -> Vector3:
	var anchor := _model.fast_rope_hook()
	if anchor != Vector3.INF:
		return _model.to_global(anchor)
	return ramp_end()


## Bout de la rampe abaissée (monde).
func ramp_end() -> Vector3:
	if _model.ramp_pivot:
		return _model.ramp_pivot.to_global(Vector3(0, 0, _model.ramp_length()))
	return (_holder.global_transform * _model.transform) * _model.ramp_tip_local()


## Pied de la corde (monde) : sur le toit, à l'aplomb de l'accroche.
func rope_foot() -> Vector3:
	var top := rope_top()
	return Vector3(top.x, global_position.y + rope_floor, top.z)


## Côté de la corde où se tient l'opérateur (horizontal, vers l'extérieur).
func _rope_out() -> Vector3:
	var out := ramp_end() - _holder.global_position
	out.y = 0.0
	return out.normalized() if out.length() > 0.1 else _holder.global_basis.z


## Corde tombée à `t` : elle se déroule en `ROPE_FALL` s, disparaît à
## `ramp_close`.
func _hang_rope(t: float) -> void:
	if _rope == null:
		return
	var unrolled := clampf((t - rope_drop) / ROPE_FALL, 0.0, 1.0)
	# Larguée à la fermeture de la rampe, avant que l'appareil reparte.
	_rope.visible = unrolled > 0.0 and t < ramp_close
	if not _rope.visible:
		return
	var top := rope_top()
	var bottom := top.lerp(rope_foot(), unrolled)
	_rope.global_transform = Transform3D(Basis.from_scale(Vector3(1.0, maxf(top.y - bottom.y, 0.01), 1.0)), (top + bottom) * 0.5)


## Opérateur `i` de la fin `FAST_ROPE`, `run` s après avoir quitté
## l'allée (`aisle`, monde) : jusqu'au bout de la rampe, mains sur la
## corde (accrochée au-dessus), glissade jusqu'au toit, course à sa place
## et genou à terre, en joue.
func _rope_down(body: Node3D, figure: SoldierModel, home: Transform3D, aisle: Vector3, run: float) -> void:
	var frame := _holder.global_transform * _model.transform
	var top := rope_top()
	var out := _rope_out()
	var steps: Array[Vector3] = [aisle, frame * Vector3(0, _model.floor_height, _model.cabin_back), ramp_end() + Vector3.UP * 0.05]
	var paces: Array[float] = [ramp_speed * 0.7, ramp_speed * 0.7]
	var walk := _along([steps, paces], run)
	figure.aiming = false
	if not walk[2]:
		body.global_transform = Transform3D(Basis.looking_at(walk[1], Vector3.UP), walk[0])
		figure.posture = SoldierModel.Posture.STANDING
		figure.move_ratio = 0.6
		figure.rope_move = SoldierModel.RopeMove.NONE
		return
	var on_rope: float = walk[3]
	var hang := top + out * SoldierModel.ROPE_GAP + Vector3.DOWN * SoldierModel.ROPE_HAND_HEIGHT
	var landing := rope_foot() + out * SoldierModel.ROPE_GAP
	var slide := maxf(hang.y - landing.y, 0.1) / rope_speed
	if on_rope < ROPE_GRAB + slide:
		# Face à l'appareil, la corde devant la poitrine.
		var facing := Basis(Vector3.UP, atan2(out.x, out.z))
		var at: Vector3
		if on_rope < ROPE_GRAB:
			# Du bout de la rampe, il saisit la corde sous l'accroche.
			at = (ramp_end() + Vector3.UP * 0.05).lerp(hang, ease(on_rope / ROPE_GRAB, 0.5))
		else:
			at = hang.lerp(landing, ease((on_rope - ROPE_GRAB) / slide, 1.6))
		body.global_transform = Transform3D(facing, at)
		figure.posture = SoldierModel.Posture.STANDING
		figure.move_ratio = 0.0
		figure.rope_move = SoldierModel.RopeMove.FAST_ROPE
		return
	figure.rope_move = SoldierModel.RopeMove.NONE
	var dash: Array[Vector3] = [landing, home.origin]
	var dash_speed: Array[float] = [run_speed]
	var placed := _along([dash, dash_speed], on_rope - ROPE_GRAB - slide)
	_settle(body, figure, home, placed)


## Opérateur sur son trajet ou à sa place (`placed` : voir `_along`) :
## arrivé, il se tourne comme sa place, un genou à terre, en joue.
func _settle(body: Node3D, figure: SoldierModel, home: Transform3D, placed: Array) -> void:
	var heading: Vector3 = placed[1]
	if placed[2]:
		var settle := clampf((placed[3] as float) / 0.5, 0.0, 1.0)
		var facing := Basis.looking_at(heading, Vector3.UP).slerp(home.basis.orthonormalized(), smoothstep(0.0, 1.0, settle))
		body.global_transform = Transform3D(facing, home.origin)
		figure.move_ratio = 0.0
		figure.posture = SoldierModel.Posture.CROUCHED
		figure.aiming = settle >= 1.0
	else:
		body.global_transform = Transform3D(Basis.looking_at(heading, Vector3.UP), placed[0])
		figure.posture = SoldierModel.Posture.STANDING
		figure.move_ratio = 1.9
		figure.aiming = false


## Vrai si les points de passage `a` et `b` sont à la même place, même cap.
static func _same_place(a: Array, b: Array) -> bool:
	return (a[1] as Vector3).is_equal_approx(b[1]) and is_equal_approx(a[2], b[2])


## Opérateurs : assis, levés dans l'allée, puis course jusqu'à leur place
## (fin `HOVER` : ils restent dans l'allée, face à la rampe ; fin
## `FAST_ROPE` : ils descendent par la corde).
func _animate_crew(t: float) -> void:
	var seats := _model.seat_points()
	var frame := _holder.global_transform * _model.transform
	var floor_y := _model.floor_height
	for i in _crew.size():
		var entry := _crew[i]
		var body := entry["body"] as Node3D
		var figure := entry["figure"] as SoldierModel
		var home := entry["home"] as Transform3D
		var seat: Transform3D = seats[SEATS[i] if i < SEATS.size() and SEATS[i] < seats.size() else i]
		seat = seat.translated_local(Vector3(0, 0, -_seated_reach(seat)))
		var aisle := Transform3D(Basis(Vector3.UP, PI), Vector3(0, floor_y, _model.cabin_back - 2.3 - 1.0 * i))
		if ending == Ending.BOARDING:
			_board(entry, i, frame, aisle, seat, t - run_start - run_stagger * i)
			continue
		var rise := stand_up + 0.15 * i
		var leave := run_start + run_stagger * i if ending != Ending.HOVER else INF
		if t < rise:
			body.global_transform = _place(frame, seat)
			_seat(figure)
			continue
		figure.seated = false
		if t < leave:
			var blend := smoothstep(0.0, 1.0, clampf((t - rise) / 0.7, 0.0, 1.0))
			body.global_transform = _place(frame, seat.interpolate_with(aisle, blend))
			# Stationnaire : debout face à la rampe, prêts au rappel.
			figure.posture = SoldierModel.Posture.STANDING if ending != Ending.LANDING and blend >= 1.0 else SoldierModel.Posture.CROUCHED
			figure.move_ratio = 0.6 if blend < 1.0 else 0.0
			figure.aiming = false
			continue
		if ending == Ending.FAST_ROPE:
			_rope_down(body, figure, home, frame * aisle.origin, t - leave)
			continue
		_settle(body, figure, home, _along(_run_path(i, frame * aisle.origin, home), t - leave))


## Opérateur `i` (`entry` de `_crew`) de la fin `BOARDING`, `run` s après
## son départ (négatif : encore à sa place, en joue) : course jusqu'à la
## rampe, montée, allée, puis il s'assoit à sa place (`seat`). Le trajet
## est fixé à son départ (appareil posé) : l'appareil qui s'élève ensuite
## ne l'allonge pas, l'opérateur assis reste à bord.
func _board(entry: Dictionary, i: int, frame: Transform3D, aisle: Transform3D, seat: Transform3D, run: float) -> void:
	var body := entry["body"] as Node3D
	var figure := entry["figure"] as SoldierModel
	var home := entry["home"] as Transform3D
	if run < 0.0:
		entry.erase("board_path")
		body.global_transform = home
		figure.seated = false
		figure.posture = SoldierModel.Posture.CROUCHED
		figure.move_ratio = 0.0
		figure.aiming = true
		return
	if not entry.has("board_path"):
		# Appareil tel qu'il était posé au départ de l'opérateur (même si
		# l'aperçu saute directement après le décollage).
		var landed := frame
		var approach := _keys(&"Approach")
		if not approach.is_empty():
			var pose: Array = _sample(approach, run_start + run_stagger * i)
			landed = global_transform * Transform3D(Basis(Vector3.UP, pose[1]), pose[0]) * _model.transform
		var path := _run_path(i, landed * aisle.origin, home, landed)
		var points: Array[Vector3] = path[0]
		var speeds: Array[float] = path[1]
		points.reverse()
		speeds.reverse()
		entry["board_path"] = [points, speeds]
	# Départ : il se relève et se tourne (0,3 s) avant de courir.
	var placed := _along(entry["board_path"], maxf(run - 0.3, 0.0))
	figure.aiming = false
	if not placed[2]:
		var heading: Vector3 = placed[1]
		var facing := Basis.looking_at(heading, Vector3.UP)
		if run < 0.3:
			facing = home.basis.orthonormalized().slerp(facing, run / 0.3)
		body.global_transform = Transform3D(facing, placed[0])
		figure.seated = false
		figure.posture = SoldierModel.Posture.STANDING
		# Au pas sur la rampe et dans la soute, au pas de course dehors.
		var inside := (placed[0] as Vector3).distance_to(frame * aisle.origin) < (frame * aisle.origin).distance_to(frame * Vector3(0, _model.floor_height, _model.cabin_back)) + 0.5
		figure.move_ratio = 0.6 if inside else 1.9
		return
	# Dans l'allée : il gagne sa place et s'assoit.
	var blend := smoothstep(0.0, 1.0, clampf((placed[3] as float) / 0.8, 0.0, 1.0))
	body.global_transform = _place(frame, aisle.interpolate_with(seat, blend))
	if blend >= 1.0:
		_seat(figure)
	else:
		figure.seated = false
		figure.posture = SoldierModel.Posture.CROUCHED
		figure.move_ratio = 0.6


## Opérateur placé (monde) au point `local` du modèle : la position suit
## l'échelle de la cellule, pas sa silhouette.
func _place(frame: Transform3D, local: Transform3D) -> Transform3D:
	return Transform3D(frame.basis.orthonormalized() * local.basis, frame * local.origin)


## Recul des pieds vers l'allée, assis : le bassin (0,45 m derrière les
## pieds) sur l'assise, le sac devant la paroi.
func _seated_reach(seat: Transform3D) -> float:
	if _model is OspreyModel:
		return OspreyModel.SEATED_REACH
	return maxf(0.0, 0.7 - (_model.cabin_half_width - absf(seat.origin.x)))


## Chemin de course (monde) de l'opérateur `i` : allée (`aisle`, monde),
## haut puis bas de la rampe, éventail derrière l'appareil, place de
## départ. [points, vitesses].
func _run_path(i: int, aisle: Vector3, home: Transform3D, at: Transform3D = Transform3D()) -> Array:
	var frame := _holder.global_transform * _model.transform if at == Transform3D() else at
	var tip := _model.ramp_tip_local()
	var behind := (frame * tip) + global_basis * Vector3((float(i) - 1.0) * 1.4, 0, 3.6)
	behind.y = home.origin.y
	var points: Array[Vector3] = [
		aisle,
		frame * Vector3(0, _model.floor_height, _model.cabin_back),
		frame * (tip + Vector3(0, 0.02, 0.4)),
		behind,
	]
	points.append(home.origin)
	var speeds: Array[float] = [run_speed * 0.7, ramp_speed, run_speed, run_speed]
	return [points, speeds]


## Point atteint après `run` s sur `path` : [position, cap, arrivé, temps
## depuis l'arrivée].
func _along(path: Array, run: float) -> Array:
	var points: Array[Vector3] = path[0]
	var speeds: Array[float] = path[1]
	var left := run
	for k in points.size() - 1:
		var a := points[k]
		var b := points[k + 1]
		var leg_time := a.distance_to(b) / speeds[k]
		var flat := Vector3(b.x - a.x, 0, b.z - a.z)
		var heading := flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
		if left <= leg_time:
			return [a.lerp(b, left / maxf(leg_time, 0.001)), heading, false, 0.0]
		left -= leg_time
	var end := points[points.size() - 1]
	var before := points[points.size() - 2]
	var last_heading := Vector3(end.x - before.x, 0, end.z - before.z)
	return [end, last_heading.normalized() if last_heading.length() > 0.01 else Vector3.FORWARD, true, left]


## Caméra au plan en cours à `t`.
func _shoot(t: float) -> void:
	var shots := _shots()
	if shots.is_empty() or _camera == null:
		return
	var index := 0
	for k in shots.size():
		if shots[k].start <= t:
			index = k
	var shot := shots[index]
	var stop := shots[index + 1].start if index + 1 < shots.size() else duration
	var progress := clampf((t - shot.start) / maxf(stop - shot.start, 0.001), 0.0, 1.0)
	var move := smoothstep(0.0, 1.0, progress) if shot.smooth_move else progress
	var to_shot := global_transform.affine_inverse()
	var from := to_shot * shot.global_transform
	var end := shot.end_marker()
	var place := from
	if end:
		place = from.interpolate_with(to_shot * end.global_transform, move)
	var base := global_transform
	if shot.frame == CinematicShot.Frame.AIRCRAFT:
		base = _holder.global_transform * _model.transform
	var view := base * place
	if shot.shake > 0.0:
		view.origin += view.basis * Vector3(sin(t * 23.0), cos(t * 19.0), 0) * shot.shake
	if shot.aim != CinematicShot.Target.NONE:
		var first := _target(shot.aim, shot.aim_offset)
		var last := first
		if shot.aim_end != CinematicShot.Target.NONE:
			last = _target(shot.aim_end, shot.aim_end_offset)
		var blend := smoothstep(shot.aim_blend.x, maxf(shot.aim_blend.y, shot.aim_blend.x + 0.001), progress)
		var look := first.lerp(last, blend)
		if view.origin.distance_to(look) > 0.01:
			view = view.looking_at(look, Vector3.UP)
	_camera.global_transform = view.orthonormalized()
	if shot.inside != _glass_clear:
		_glass_clear = shot.inside
		_model.clear_glass(shot.inside)
	_camera.fov = lerpf(shot.fov, shot.end_fov if shot.end_fov > 0.0 else shot.fov, move)


## Point visé (monde) : cible `kind`, décalée de `offset` (repère du nœud).
func _target(kind: CinematicShot.Target, offset: Vector3) -> Vector3:
	match kind:
		CinematicShot.Target.AIRCRAFT:
			return _holder.global_position + global_basis * offset
		CinematicShot.Target.TEAM:
			return _team_center() + global_basis * offset
		_:
			return global_transform * offset


func _team_center() -> Vector3:
	if _crew.is_empty():
		return global_position
	var sum := Vector3.ZERO
	for entry in _crew:
		sum += (entry["home"] as Transform3D).origin
	return sum / float(_crew.size())


## Bandes, titre, sous-titres, fondus.
func _dress(t: float) -> void:
	var fade := 1.0 - smoothstep(0.0, 1.2, t)
	fade = maxf(fade, smoothstep(fade_out, duration - 0.15, t))
	# Coupes entre les plans : un battement au noir.
	for shot in _shots():
		if shot.cut_to_black and shot.start > 0.0:
			fade = maxf(fade, 1.0 - clampf(absf(t - shot.start) / 0.12, 0.0, 1.0))
	_fade.color.a = fade
	var appear := 0.8
	if title_reveal > 0.0:
		appear = 0.1
		var written := clampf((t - title_time.x) / title_reveal, 0.0, 1.0)
		_title.visible_ratio = written
		var sweep := clampf((t - title_time.x - title_reveal) / 1.1, 0.0, 1.0)
		(_title.material as ShaderMaterial).set_shader_parameter(&"sweep", lerpf(-0.3, 1.3, sweep))
	_title.modulate.a = smoothstep(title_time.x, title_time.x + appear, t) * (1.0 - smoothstep(title_time.y - 0.7, title_time.y, t))
	_hint.modulate.a = 0.8 * (1.0 - smoothstep(5.0, 6.0, t)) if skip_hint else 0.0
	var line := ""
	var radio: CinematicLine = null
	for entry in subtitles:
		if entry and t >= entry.start and t < entry.end:
			line = entry.text
			radio = entry if entry.radio else null
	_subtitle.text = line
	# Grésillement à l'ouverture de chaque message radio.
	if radio != _radio_line:
		_radio_line = radio
		if radio and Sfx.has_sound(&"radio"):
			Sfx.play_ui(&"radio", -10.0)


# --- Fin ---------------------------------------------------------------------------

## Fin (ou cinématique passée) : chacun à sa place, accroupi ; caméra,
## interface et jeu rendus.
## Cinématique retirée en cours (carte quittée) : l'occlusion reprend.
func _exit_tree() -> void:
	if _running:
		OcclusionFader.suspended = maxi(OcclusionFader.suspended - 1, 0)


func _finish() -> void:
	if not _running:
		return
	_running = false
	OcclusionFader.suspended = maxi(OcclusionFader.suspended - 1, 0)
	for entry in _crew:
		var unit := entry["body"] as Commando
		if not is_instance_valid(unit):
			continue
		unit.global_transform = entry["home"] as Transform3D
		unit.velocity = Vector3.ZERO
		var figure := entry["figure"] as SoldierModel
		figure.process_mode = Node.PROCESS_MODE_INHERIT
		figure.seated = false
		figure.aiming = false
		figure.move_ratio = 0.0
		for shown in entry["hidden"] as Array:
			if is_instance_valid(shown):
				(shown as Node3D).visible = true
	for layer in _hidden_layers:
		if is_instance_valid(layer):
			layer.visible = true
	Input.mouse_mode = _mouse_mode
	if is_instance_valid(_previous_camera):
		_previous_camera.make_current()
	get_tree().paused = _was_paused
	for entry in _crew:
		var unit := entry["body"] as Commando
		if is_instance_valid(unit) and unit.posture == SoldierModel.Posture.STANDING:
			unit.toggle_posture(SoldierModel.Posture.CROUCHED)
	if _dust:
		_dust.stop()
	if is_instance_valid(_real_aircraft):
		_real_aircraft.visible = true
	finished.emit()
	queue_free()


# --- Aperçu dans l'éditeur ---------------------------------------------------------

## Appareil et silhouettes de l'aperçu (ni enregistrés ni sélectionnables :
## sans propriétaire), puis pose à `preview_time`.
func _rebuild_preview() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	for entry in _crew:
		if is_instance_valid(entry["body"]):
			(entry["body"] as Node).queue_free()
	_crew.clear()
	_build_aircraft()
	var homes: Array[Node3D] = []
	var scene := owner if owner else get_tree().edited_scene_root
	if scene:
		for node in scene.find_children("*", "", true, false):
			if node.is_in_group(&"commandos") and node is Node3D:
				homes.append(node)
	homes.sort_custom(func(a: Node3D, b: Node3D) -> bool: return _unit_index(a) < _unit_index(b))
	if homes.is_empty():
		homes = _team_markers()
	_build_rope()
	for home in homes:
		var figure := SoldierModel.new()
		figure.name = "Preview%s" % home.name
		add_child(figure)
		figure.top_level = true
		_crew.append({"body": figure, "figure": figure, "home": home.global_transform, "hidden": []})
	if _path_line == null:
		_path_line = MeshInstance3D.new()
		_path_line.name = "PreviewPath"
		_path_line.mesh = ImmediateMesh.new()
		var line_material := StandardMaterial3D.new()
		line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		line_material.albedo_color = Color(1.0, 0.85, 0.1)
		line_material.no_depth_test = true
		_path_line.material_override = line_material
		add_child(_path_line)
	_camera = _camera_node()
	_preview()


static func _unit_index(node: Node) -> int:
	var index: Variant = node.get(&"unit_index")
	return int(index) if index != null else 0


func _preview() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree() or _model == null:
		return
	_update(preview_time, 0.0)
	# Dans l'éditeur, le modèle ne se pose qu'une fois : on le repose ici
	# (assis, debout, en course), en laissant ses fondus s'établir.
	for entry in _crew:
		var figure := entry["figure"] as SoldierModel
		for k in 8:
			figure.set(&"_editor_posed", false)
			figure._process(0.2)


func _play_preview() -> void:
	if preview_time >= duration - 0.1:
		preview_time = 0.0
	if _model:
		_model.rotor_speed = Tiltrotor.FLIGHT_ROTOR_SPEED
	_playing_preview = true


func _stop_preview() -> void:
	_playing_preview = false
	if _model:
		_model.rotor_speed = 0.0


## Trajet de l'appareil tracé dans la vue 3D (arrivée puis départ).
func _draw_path() -> void:
	if _path_line == null:
		return
	var mesh := _path_line.mesh as ImmediateMesh
	mesh.clear_surfaces()
	for group: StringName in [&"Approach", &"Departure"]:
		var keys := _keys(group)
		if keys.size() < 2:
			continue
		mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		var t0: float = keys[0][0]
		var t1: float = keys[keys.size() - 1][0]
		var steps := 120
		for k in steps + 1:
			var at: Array = _sample(keys, lerpf(t0, t1, float(k) / steps))
			mesh.surface_add_vertex(at[0])
		mesh.surface_end()

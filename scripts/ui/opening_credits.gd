@tool
class_name OpeningCredits
extends Node3D
## Générique du jeu, joué au lancement (scène principale), une fois : en
## début de soirée, sous un ciel nuageux, un Osprey file entre les
## immeubles d'une grande ville, au-dessus d'un boulevard, ralentit en
## basculant ses nacelles et s'immobilise au bout de l'avenue, face au
## soleil bas sur le fleuve ; le titre
## s'inscrit, puis fondu vers le menu.
##
## Le vol, les plans et les textes sont ceux d'une `IntroCinematic` sans
## équipe (enfant `Cinematic`), réglables dans l'éditeur de la même façon.
## La ville, le ciel et la lumière sont construits ici (aussi dans
## l'éditeur). Échap (`skip_cinematic`), Entrée (`ui_accept`) ou un clic
## (`select`) le passent ; l'option « Générique au lancement du jeu »
## (`Settings.opening_credits`) le désactive.

## Générique fini (ou sauté, ou désactivé).
signal done

## Vrai une fois le générique joué (ou sauté) : pas deux fois par lancement.
static var played: bool = false
## Scène de sortie du jeu (`closing_credits.tscn`) : jouée à la demande
## (`play_closing`), le jeu se ferme à la fin.
@export var closing: bool = false
## Pigeons partis au début, qui reviennent se poser sur le parapet à
## partir de cet instant (s ; négatif : posés au début, envol au passage
## des appareils).
@export var birds_return: float = -1.0
## Bilan de campagne (`RollCall`) à partir de cet instant (s ; négatif :
## aucun).
@export var roll_call: float = -1.0
var _roll_call: RollCall
## Scène de la cinématique de sortie.
const CLOSING_SCENE := "res://scenes/ui/closing_credits.tscn"
## Musiques du générique et de la cinématique de sortie (facultatives : sans
## le fichier, la nappe synthétique de `CreditsSound`), et instant (s) de
## leur temps fort — l'entrée du final, après la respiration — que l'on
## cale sur l'apparition du titre.
const INTRO_MUSIC := "res://assets/musics/intro.ogg"
const OUTRO_MUSIC := "res://assets/musics/outro.ogg"
const INTRO_MUSIC_HIT := 120.3
const OUTRO_MUSIC_HIT := 119.5
## Vrai juste après le générique : le menu s'ouvre sur un fondu du noir.
static var fade_menu_in: bool = false

## Boulevard le long de l'axe X : demi-largeur de la chaussée, façades
## (|z|), terre-plein central (m). L'appareil vole dans l'axe, entre les
## façades ; les caméras sont posées sur la chaussée.
const AVENUE_HALF := 40.0
const FACADE := 52.0
const MEDIAN_HALF := 4.0
## Ville de `CITY_START` à `CITY_END` (x), sur `CITY_DEPTH` m de chaque
## côté ; quai et fleuve au-delà de `RIVER_START` ; rive d'en face à
## `FAR_BANK`.
const CITY_START := -1000.0
const CITY_END := 150.0
const CITY_DEPTH := 700.0
const RIVER_START := 175.0
const FAR_BANK := 900.0
## Îlots : côté (m) et largeur des rues entre eux.
const BLOCK := 64.0
const STREET := 14.0
## Hauteur du rez-de-chaussée (vitrines) et d'un étage (m).
const GROUND_FLOOR := 4.5
const FLOOR := 3.3
## Styles de façade (`_facade_material`).
const STYLE_HOUSING := 0
const STYLE_OFFICE := 1
const STYLE_BRICK := 2
const STYLE_CURTAIN := 3
## Graine de la ville (la même à chaque lancement).
const SEED := 1972
## Immeuble du rappel (fin du générique), au bord du fleuve, côté +Z : centre
## au sol, emprise (m), étages au-dessus du rez-de-chaussée. Toit plat,
## dégagé au milieu ; la cinématique s'y cale (`roof_height`).
const ROOF_CENTER := Vector3(121.0, 0.0, 80.0)
const ROOF_SIZE := Vector2(54.0, 50.0)
const ROOF_FLOORS := 7
## Le dessus de la corniche dépasse le haut du volume de 0,6 m.
const CORNICE_RISE := 0.6

var _built: Node3D
## Arbres du terre-plein : copies des troncs et houppiers, et leurs
## transformations au repos (le souffle des rotors les fait ployer).
var _trunks: MultiMeshInstance3D
var _crowns: MultiMeshInstance3D
var _trunk_rest: Array[Transform3D] = []
var _crown_rest: Array[Transform3D] = []
## Envols de feuilles et de papiers, un par appareil.
var _litter: Dictionary = {}
var _clock: float = 0.0
## Circulation : voitures [{"x", "z", "dir", "speed", "cruise"}] et leurs
## copies (caisse, habitacle, phares, feux arrière).
var _cars: Array[Dictionary] = []
## Une copie par gabarit de voiture (`CarModel.Kind`).
var _car_parts: Array[MultiMeshInstance3D] = []
## Bateau qui remonte le fleuve.
var _boat: Node3D
## Pigeons de l'acrotère : copies, et pour chacun [repos, vitesse, phase,
## envolé].
var _birds: MultiMeshInstance3D
var _bird_state: Array[Dictionary] = []
## Rumeur de la ville et nappe musicale.
var _sound: CreditsSound
## Feux d'obstacle des tours (clignotent ensemble).
var _obstacle_lights: MultiMeshInstance3D


func _ready() -> void:
	_build_world()
	if Engine.is_editor_hint():
		return
	var cinematic := get_node_or_null(^"Cinematic") as IntroCinematic
	if closing:
		if cinematic == null:
			get_tree().quit.call_deferred()
			return
		get_tree().paused = false
		_add_sound(cinematic)
		# Rumeur de la ville jusqu'au bout, nappe vers le titre de fin.
		_sound.city_fade = Vector2(cinematic.fade_out, cinematic.duration)
		_sound.horns = [2.6, 7.4, 15.8]
		_sound.siren_time = 11.0
		get_viewport().use_debanding = true
		if roll_call >= 0.0:
			_roll_call = RollCall.new(roll_call)
			add_child(_roll_call)
		cinematic.finished.connect(get_tree().quit)
		return
	if played or not Settings.opening_credits() or cinematic == null:
		# Pas de générique : la cinématique ne démarre pas.
		if cinematic:
			cinematic.free()
		_to_menu.call_deferred(false)
		return
	played = true
	_add_sound(cinematic)
	# Ciel du soir : dégradés sans bandes.
	get_viewport().use_debanding = true
	cinematic.finished.connect(_to_menu.bind(true))


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var cinematic := get_node_or_null(^"Cinematic") as IntroCinematic
	if cinematic == null or not cinematic.is_running():
		return
	_clock += delta
	if _sound:
		_sound.update(cinematic._time)
	if _roll_call:
		_roll_call.update(cinematic._time)
	var aircraft: Array[Node3D] = []
	for child in cinematic.get_children():
		# Appareils : la tête et les escortes (nœuds porteurs d'un modèle).
		if child is Node3D and child.get_node_or_null(^"Model") is TiltrotorModel:
			aircraft.append(child)
	_blow_trees(aircraft)
	_blow_litter(aircraft)
	_drive_traffic(delta, aircraft)
	if _obstacle_lights:
		_obstacle_lights.visible = obstacle_lit(_clock)
	if _boat:
		_boat.position = boat_at(_clock)
	_fly_birds(delta, aircraft)


## Feux d'obstacle allumés à `time` (s) : 0,8 s sur 1,5 s, tous ensemble.
static func obstacle_lit(time: float) -> bool:
	return fmod(time, 1.5) < 0.8


## Souffle des rotors (m) : portée au sol autour de l'appareil, hauteur
## au-delà de laquelle il ne se sent plus, inclinaison maximale des arbres
## (rad).
const WASH_REACH := 34.0
const WASH_HEIGHT := 50.0
const WASH_BEND := 0.55


## Force du souffle de `aircraft` en `at` (0 à 1) et sens horizontal.
static func wash_at(aircraft: Array[Node3D], at: Vector3) -> Vector4:
	var push := Vector3.ZERO
	var strength := 0.0
	for craft in aircraft:
		var flat := Vector3(at.x - craft.global_position.x, 0.0, at.z - craft.global_position.z)
		var reach := 1.0 - flat.length() / WASH_REACH
		var low := 1.0 - (craft.global_position.y - at.y) / WASH_HEIGHT
		if reach <= 0.0 or low <= 0.0:
			continue
		var share := reach * low
		strength += share
		push += flat.normalized() * share if flat.length() > 0.1 else Vector3.ZERO
	return Vector4(push.x, 0.0, push.z, minf(strength, 1.0))


## Arbres qui ploient sous les appareils (pied fixe), avec un frémissement.
func _blow_trees(aircraft: Array[Node3D]) -> void:
	if _trunks == null:
		return
	for i in _trunk_rest.size():
		var rest := _trunk_rest[i]
		var foot := rest.origin - Vector3.UP * rest.basis.get_scale().y * 0.5
		var wash := wash_at(aircraft, foot)
		if wash.w <= 0.0 and i < _crown_rest.size():
			_trunks.multimesh.set_instance_transform(i, rest)
			_crowns.multimesh.set_instance_transform(i, _crown_rest[i])
			continue
		var away := Vector3(wash.x, 0.0, wash.z)
		var axis := Vector3.UP.cross(away.normalized()) if away.length() > 0.01 else Vector3.RIGHT
		var angle := WASH_BEND * wash.w * (0.8 + 0.2 * sin(_clock * 9.0 + i * 1.7))
		var bend := Transform3D(Basis(axis.normalized(), angle), Vector3.ZERO)
		var around_foot := Transform3D(Basis.IDENTITY, foot) * bend * Transform3D(Basis.IDENTITY, -foot)
		_trunks.multimesh.set_instance_transform(i, around_foot * rest)
		if i < _crown_rest.size():
			_crowns.multimesh.set_instance_transform(i, around_foot * _crown_rest[i])


## Feuilles et papiers soulevés de la chaussée sous les appareils qui
## volent assez bas au-dessus de la ville.
func _blow_litter(aircraft: Array[Node3D]) -> void:
	for craft in aircraft:
		var particles := _litter.get(craft) as CPUParticles3D
		if particles == null:
			particles = _make_litter()
			_litter[craft] = particles
		var at := craft.global_position
		particles.global_position = Vector3(at.x, 0.3, at.z)
		particles.emitting = at.y < WASH_HEIGHT * 0.8 and at.x < CITY_END and absf(at.z) < AVENUE_HALF


func _make_litter() -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.name = "Litter"
	particles.top_level = true
	particles.amount = 140
	particles.lifetime = 2.6
	particles.emitting = false
	particles.local_coords = false
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 12.0
	particles.direction = Vector3.UP
	particles.spread = 70.0
	particles.initial_velocity_min = 3.0
	particles.initial_velocity_max = 9.0
	particles.radial_accel_min = 2.0
	particles.radial_accel_max = 5.0
	particles.gravity = Vector3(0, -2.5, 0)
	particles.damping_min = 0.5
	particles.damping_max = 1.5
	particles.angular_velocity_min = -360.0
	particles.angular_velocity_max = 360.0
	particles.angle_max = 360.0
	particles.particle_flag_align_y = false
	particles.scale_amount_min = 0.6
	particles.scale_amount_max = 1.4
	var colors := Gradient.new()
	colors.set_color(0, Color(0.32, 0.38, 0.18))
	colors.set_color(1, Color(0.85, 0.83, 0.78))
	colors.add_point(0.5, Color(0.5, 0.36, 0.2))
	particles.color_initial_ramp = colors
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.4, 0.3)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.roughness = 1.0
	# Effacées près de la caméra (posée au sol) : pas de grand carré qui
	# passe devant l'objectif.
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	material.distance_fade_min_distance = 4.0
	material.distance_fade_max_distance = 9.0
	leaf.material = material
	particles.mesh = leaf
	_built.add_child(particles)
	return particles


func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"select"):
		var cinematic := get_node_or_null(^"Cinematic") as IntroCinematic
		if cinematic and cinematic.is_running():
			get_viewport().set_input_as_handled()
			cinematic.skip()


## Fin du générique : le menu (si le générique est la scène en cours ; pas
## dans les tests).
func _add_sound(cinematic: IntroCinematic) -> void:
	_sound = CreditsSound.new()
	_sound.name = "Sound"
	_sound.title_time = cinematic.title_time.x
	_sound.fade_out = cinematic.fade_out
	_sound.end = cinematic.duration
	var track := OUTRO_MUSIC if closing else INTRO_MUSIC
	if ResourceLoader.exists(track):
		_sound.music = load(track) as AudioStream
		_sound.music_from = maxf((OUTRO_MUSIC_HIT if closing else INTRO_MUSIC_HIT) - cinematic.title_time.x, 0.0)
	add_child(_sound)


## Quitte le jeu : par la cinématique de sortie si l'option est cochée,
## sinon tout de suite.
static func quit_game(tree: SceneTree) -> void:
	if Settings.closing_credits() and ResourceLoader.exists(CLOSING_SCENE):
		tree.paused = false
		tree.change_scene_to_file(CLOSING_SCENE)
	else:
		tree.quit()


func _to_menu(fade: bool) -> void:
	played = true
	fade_menu_in = fade
	done.emit()
	if is_inside_tree() and get_tree().current_scene == self:
		get_tree().change_scene_to_file(LevelCatalog.MENU_SCENE)


func _build_world() -> void:
	if is_instance_valid(_built):
		_built.queue_free()
	_built = Node3D.new()
	_built.name = "World"
	add_child(_built)
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	_build_sky()
	_build_ground()
	_build_street(random)
	_build_traffic(random)
	_build_buildings(random)
	_build_bridge()
	_build_boat()
	_build_birds()


func _build_sky() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = _sky_shader()
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.35
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.9
	environment.glow_enabled = true
	# Reflets des appareils dans les vitres des façades (travelling).
	environment.ssr_enabled = true
	environment.ssr_max_steps = 48
	environment.glow_intensity = 0.6
	# Lueur réservée aux fenêtres et aux réverbères : le soleil et le ciel
	# restent sous le seuil (pas de halo).
	environment.glow_hdr_threshold = 1.3
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.34, 0.29, 0.34)
	environment.fog_density = 0.0024
	environment.fog_aerial_perspective = 0.7
	environment.fog_sky_affect = 0.15
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_built.add_child(world_environment)
	# Soleil couchant, bas à l'ouest du ciel du générique (+X), dans l'axe du
	# boulevard, voilé : lumière rasante mais douce entre les façades.
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.62, 0.40)
	sun.light_energy = 0.65
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.directional_shadow_max_distance = 700.0
	_built.add_child(sun)
	sun.basis = Basis.looking_at(Vector3(-1.0, -0.14, 0.08).normalized(), Vector3.UP)


## Ciel de début de soirée : bleu profond en haut, horizon orangé autour du
## soleil, nuages en couches (bruit fractal projeté sur un plafond) dorés
## du côté du soleil, gris-bleu ailleurs, éclairés par en dessous.
func _sky_shader() -> Shader:
	var shader := Shader.new()
	shader.code = """shader_type sky;
uniform vec3 top_color = vec3(0.05, 0.08, 0.18);
uniform vec3 horizon_color = vec3(0.36, 0.32, 0.40);
uniform vec3 sunset_color = vec3(0.95, 0.50, 0.26);
uniform vec3 glow_color = vec3(1.0, 0.50, 0.22);
uniform vec3 ground_color = vec3(0.06, 0.06, 0.07);
uniform vec3 cloud_lit = vec3(0.95, 0.52, 0.32);
uniform vec3 cloud_shade = vec3(0.17, 0.17, 0.24);
uniform float cover = 0.52;
// Dérive des nuages (unités de texture par seconde) : le vent pousse les
// grandes masses, les détails glissent un peu plus vite.
uniform vec2 drift = vec2(0.006, 0.0025);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 6; i++) {
		value += amplitude * noise(p);
		p = p * 2.03 + vec2(17.0, 9.0);
		amplitude *= 0.5;
	}
	return value;
}

void sky() {
	vec3 dir = EYEDIR;
	vec3 sun_dir = LIGHT0_DIRECTION;
	float toward_sun = max(dot(dir, sun_dir), 0.0);
	float h = dir.y;
	// Horizon orangé du côté du soleil, mauve ailleurs.
	vec3 flat_dir = normalize(vec3(dir.x, 0.0, dir.z) + vec3(0.0001));
	vec3 flat_sun = normalize(vec3(sun_dir.x, 0.0, sun_dir.z) + vec3(0.0001));
	float side = pow(max(dot(flat_dir, flat_sun), 0.0), 2.5);
	vec3 horizon = mix(horizon_color, sunset_color, side);
	vec3 color = mix(horizon, top_color, pow(clamp(h, 0.0, 1.0), 0.4));
	// Lueur du couchant autour du soleil, le long de l'horizon.
	color += glow_color * pow(toward_sun, 6.0) * 0.3 * (1.0 - clamp(h * 2.0, 0.0, 1.0));
	if (h < 0.0) {
		color = mix(horizon * 0.7, ground_color, clamp(-h * 5.0, 0.0, 1.0));
	}
	// Disque du soleil, voilé.
	color += vec3(1.0, 0.62, 0.35) * smoothstep(0.99978, 0.9999, toward_sun) * 0.7;
	if (h > 0.0) {
		vec2 uv = dir.xz / (h + 0.06) * 1.4;
		float n = fbm(uv * 0.9 + vec2(3.0, 1.0) + drift * TIME);
		float detail = fbm(uv * 3.1 - vec2(7.0, 2.0) + drift * TIME * 1.6);
		float density = smoothstep(1.0 - cover, 1.0 - cover + 0.28, n * 0.8 + detail * 0.2);
		// Épaisseur : bord plus clair, cœur plus sombre.
		float thick = smoothstep(1.0 - cover + 0.1, 1.0, n);
		float lit = pow(toward_sun, 3.0);
		vec3 cloud = mix(cloud_shade, cloud_lit, clamp(lit * 1.4 + side * 0.25, 0.0, 1.0));
		cloud = mix(cloud, cloud_shade * 0.7, thick * (1.0 - lit) * 0.7);
		// Liseré lumineux face au soleil.
		cloud += glow_color * pow(toward_sun, 24.0) * (1.0 - thick) * 0.6;
		density *= smoothstep(0.0, 0.18, h);
		color = mix(color, cloud, density * 0.92);
	}
	COLOR = color;
}
"""
	return shader


## Sol : dalles de béton de la ville, chaussée du boulevard et trottoirs,
## terre-plein central gazonné, quai, fleuve et rive d'en face.
func _build_ground() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var concrete := Color(0.42, 0.41, 0.40)
	var asphalt := Color(0.16, 0.16, 0.17)
	var sidewalk := Color(0.52, 0.50, 0.48)
	var grass := Color(0.22, 0.28, 0.16)
	var x0 := CITY_START - 200.0
	var x1 := RIVER_START
	# Ville (rues entre les îlots : même gris que la chaussée, sous les
	# immeubles).
	for side: float in [-1.0, 1.0]:
		_quad(tool, Rect2(x0, FACADE if side > 0.0 else -CITY_DEPTH - 200.0, x1 - x0, CITY_DEPTH + 200.0 - FACADE), 0.0, asphalt.lerp(concrete, 0.4))
		_quad(tool, Rect2(x0, AVENUE_HALF if side > 0.0 else -FACADE, x1 - x0, FACADE - AVENUE_HALF), 0.02, sidewalk)
	_quad(tool, Rect2(x0, -AVENUE_HALF, x1 - x0, AVENUE_HALF * 2.0), 0.0, asphalt)
	_quad(tool, Rect2(x0, -MEDIAN_HALF, CITY_END - 20.0 - x0, MEDIAN_HALF * 2.0), 0.06, grass)
	# Esplanade du quai jusqu'au fleuve.
	_quad(tool, Rect2(CITY_END, -CITY_DEPTH - 200.0, RIVER_START - CITY_END, (CITY_DEPTH + 200.0) * 2.0), 0.01, sidewalk.darkened(0.1))
	# Rive d'en face.
	_quad(tool, Rect2(FAR_BANK, -2000.0, 1400.0, 4000.0), 0.0, concrete.darkened(0.2))
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.95
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = tool.commit()
	ground.material_override = material
	_built.add_child(ground)
	# Fleuve : eau sombre et lisse, qui renvoie le ciel du soir.
	var water := MeshInstance3D.new()
	water.name = "River"
	var plane := PlaneMesh.new()
	plane.size = Vector2(FAR_BANK - RIVER_START + 40.0, 4000.0)
	water.mesh = plane
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.10, 0.13, 0.16)
	water_material.metallic = 0.6
	water_material.roughness = 0.08
	water.material_override = water_material
	water.position = Vector3((RIVER_START + FAR_BANK) * 0.5, -1.5, 0.0)
	_built.add_child(water)
	# Mur du quai.
	var wall := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 1.6, (CITY_DEPTH + 200.0) * 2.0)
	wall.mesh = box
	wall.position = Vector3(RIVER_START - 0.5, -0.8, 0.0)
	wall.material_override = material
	_built.add_child(wall)


func _quad(tool: SurfaceTool, area: Rect2, y: float, color: Color) -> void:
	var a := Vector3(area.position.x, y, area.position.y)
	var b := Vector3(area.end.x, y, area.position.y)
	var c := Vector3(area.end.x, y, area.end.y)
	var d := Vector3(area.position.x, y, area.end.y)
	tool.set_color(color)
	for corner in [a, b, c, a, c, d]:
		tool.add_vertex(corner)


## Mobilier du boulevard : marquage, arbres du terre-plein, réverbères,
## voitures garées. Ils défilent sous l'appareil et donnent la vitesse.
func _build_street(random: RandomNumberGenerator) -> void:
	# Marquage : tirets blancs de quatre voies par sens.
	var dashes: Array[Transform3D] = []
	for lane: float in [-30.0, -20.0, -11.0, 11.0, 20.0, 30.0]:
		var x := CITY_START
		while x < CITY_END - 20.0:
			dashes.append(Transform3D(Basis.from_scale(Vector3(4.0, 0.02, 0.18)), Vector3(x, 0.03, lane)))
			x += 12.0
	_instances("Marking", _box(Color(0.85, 0.85, 0.80), 0.8), dashes)
	# Arbres du terre-plein : tronc et houppier.
	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var x := CITY_START + 6.0
	while x < CITY_END - 30.0:
		var size := random.randf_range(3.2, 4.6)
		trunks.append(Transform3D(Basis.from_scale(Vector3(0.35, 3.0, 0.35)), Vector3(x, 1.5, 0.0)))
		crowns.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3(size, size * 0.85, size)), Vector3(x, 3.0 + size * 0.6, 0.0)))
		x += random.randf_range(11.0, 15.0)
	_trunks = _instances("Trunks", _box(Color(0.25, 0.2, 0.16), 1.0), trunks)
	_trunk_rest = trunks
	var crown := SphereMesh.new()
	crown.radius = 0.5
	crown.height = 1.0
	crown.radial_segments = 8
	crown.rings = 5
	crown.material = _material(Color(0.20, 0.30, 0.15), 1.0)
	_crowns = _instances("Crowns", crown, crowns)
	_crown_rest = crowns
	# Réverbères des deux trottoirs, encore allumés.
	var poles: Array[Transform3D] = []
	var arms: Array[Transform3D] = []
	var lamps: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		x = CITY_START + 10.0
		while x < CITY_END:
			var z := side * (AVENUE_HALF + 1.5)
			poles.append(Transform3D(Basis.from_scale(Vector3(0.25, 9.0, 0.25)), Vector3(x, 4.5, z)))
			arms.append(Transform3D(Basis.from_scale(Vector3(0.15, 0.15, 3.0)), Vector3(x, 8.9, z - side * 1.4)))
			lamps.append(Transform3D(Basis.from_scale(Vector3(0.6, 0.2, 1.0)), Vector3(x, 8.75, z - side * 2.6)))
			x += 32.0
	_instances("Poles", _box(Color(0.22, 0.23, 0.24), 0.6), poles)
	_instances("Arms", _box(Color(0.22, 0.23, 0.24), 0.6), arms)
	var lamp := _box(Color(1.0, 0.85, 0.6), 0.5)
	(lamp.material as StandardMaterial3D).emission_enabled = true
	(lamp.material as StandardMaterial3D).emission = Color(1.0, 0.75, 0.45)
	(lamp.material as StandardMaterial3D).emission_energy_multiplier = 3.0
	_instances("Lamps", lamp, lamps)
	# Voitures garées le long des trottoirs, dans le sens de la circulation,
	# feux éteints : gabarits et couleurs variés (`CarModel`).
	var looks := RandomNumberGenerator.new()
	looks.seed = SEED + 7
	var parked: Array[Array] = []
	for k in CarModel.Kind.size():
		parked.append([])
	for side: float in [-1.0, 1.0]:
		x = CITY_START + random.randf_range(0.0, 20.0)
		while x < CITY_END - 10.0:
			if random.randf() < 0.75:
				var z := side * (AVENUE_HALF - 1.6)
				random.randi()
				var kind := _pick_car(looks)
				var heading := Basis(Vector3.UP, -PI * 0.5 if side > 0.0 else PI * 0.5)
				parked[kind].append([Transform3D(heading, Vector3(x, 0.0, z)), _car_paint(kind, looks)])
			x += random.randf_range(5.5, 9.0)
	for kind in parked.size():
		var transforms: Array[Transform3D] = []
		for entry: Array in parked[kind]:
			transforms.append(entry[0])
		var cars := _instances("Parked%s" % CarModel.Kind.keys()[kind].capitalize(), CarModel.mesh_for(kind, false), transforms)
		for i in transforms.size():
			cars.multimesh.set_instance_color(i, parked[kind][i][1])


## Voies de circulation (|z|, m) : à droite dans chaque sens (+X côté +Z).
const LANES: Array[float] = [15.5, 25.0]
## Voitures : vitesse de croisière (m/s), écart minimal (m), freinage et
## accélération (m/s²) ; un appareil plus bas que `STOP_HEIGHT` m à moins
## de `STOP_REACH` m devant les arrête.
const CAR_SPEED := Vector2(9.0, 14.0)
const CAR_GAP := 9.0
const CAR_BRAKE := 7.0
const CAR_ACCEL := 2.5
const STOP_HEIGHT := 45.0
const STOP_REACH := 45.0


## Voitures du boulevard, phares allumés, réparties sur les voies.
func _build_traffic(random: RandomNumberGenerator) -> void:
	_cars.clear()
	var looks := RandomNumberGenerator.new()
	looks.seed = SEED + 11
	var counts: Array[int] = []
	counts.resize(CarModel.Kind.size())
	counts.fill(0)
	for dir: float in [1.0, -1.0]:
		for lane in LANES:
			var x := CITY_START + random.randf_range(0.0, 40.0)
			while x < CITY_END - 20.0:
				var cruise := random.randf_range(CAR_SPEED.x, CAR_SPEED.y)
				random.randi()
				var kind := _pick_car(looks)
				_cars.append({"x": x, "z": lane * dir, "dir": dir, "speed": cruise, "cruise": cruise, "kind": kind, "slot": counts[kind], "color": _car_paint(kind, looks)})
				counts[kind] += 1
				x += random.randf_range(45.0, 110.0)
	# Une copie par gabarit, phares et feux allumés.
	_car_parts.clear()
	for kind in counts.size():
		var empty: Array[Transform3D] = []
		empty.resize(counts[kind])
		empty.fill(Transform3D())
		_car_parts.append(_instances("Traffic%s" % CarModel.Kind.keys()[kind].capitalize(), CarModel.mesh_for(kind, true), empty))
	for car in _cars:
		(_car_parts[car["kind"]] as MultiMeshInstance3D).multimesh.set_instance_color(car["slot"], car["color"])
	_place_cars()


## Gabarit tiré au hasard : surtout des berlines et des citadines.
static func _pick_car(random: RandomNumberGenerator) -> CarModel.Kind:
	var roll := random.randf()
	if roll < 0.3:
		return CarModel.Kind.SEDAN
	if roll < 0.55:
		return CarModel.Kind.HATCHBACK
	if roll < 0.74:
		return CarModel.Kind.SUV
	if roll < 0.84:
		return CarModel.Kind.VAN
	if roll < 0.9:
		return CarModel.Kind.PICKUP
	return CarModel.Kind.TAXI


## Peinture d'une voiture : taxis noirs, utilitaires surtout blancs.
static func _car_paint(kind: CarModel.Kind, random: RandomNumberGenerator) -> Color:
	if kind == CarModel.Kind.TAXI:
		return CarModel.TAXI_PAINT
	if kind == CarModel.Kind.VAN and random.randf() < 0.7:
		return CarModel.PAINTS[2]
	return CarModel.PAINTS[random.randi() % CarModel.PAINTS.size()]


## Boîte lumineuse (phares, feux) : émission au-dessus du seuil de lueur.
func _lamp_box(color: Color, energy: float) -> BoxMesh:
	var box := BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	box.material = material
	return box


func _place_cars() -> void:
	for car in _cars:
		var dir: float = car["dir"]
		# Nez du modèle vers -Z : tourné vers +X ou -X selon le sens.
		var frame := Transform3D(Basis(Vector3.UP, -PI * 0.5 if dir > 0.0 else PI * 0.5), Vector3(car["x"], 0.0, car["z"]))
		(_car_parts[car["kind"]] as MultiMeshInstance3D).multimesh.set_instance_transform(car["slot"], frame)


## Vrai si un appareil vole bas juste devant (ou au-dessus d') une voiture
## en `x`, `z` roulant dans le sens `dir` : le conducteur s'arrête.
static func must_stop(aircraft: Array[Node3D], x: float, z: float, dir: float) -> bool:
	for craft in aircraft:
		var ahead := (craft.global_position.x - x) * dir
		if craft.global_position.y < STOP_HEIGHT and ahead > -12.0 and ahead < STOP_REACH and absf(craft.global_position.z - z) < 22.0:
			return true
	return false


## Voitures qui avancent, gardent leurs distances et s'arrêtent sous les
## appareils qui passent bas devant elles ; sorties de la ville, elles
## reprennent à l'autre bout.
func _drive_traffic(delta: float, aircraft: Array[Node3D]) -> void:
	if _car_parts.is_empty():
		return
	for i in _cars.size():
		var car := _cars[i]
		var dir: float = car["dir"]
		var x: float = car["x"]
		var target: float = car["cruise"] if not must_stop(aircraft, x, car["z"], dir) else 0.0
		for other in _cars:
			if other == car or other["z"] != car["z"]:
				continue
			var gap := (float(other["x"]) - x) * dir
			if gap > 0.0 and gap < CAR_GAP * 3.0:
				target = minf(target, maxf(gap - CAR_GAP, 0.0) * 0.8)
		var speed: float = car["speed"]
		speed = move_toward(speed, target, (CAR_ACCEL if target > speed else CAR_BRAKE) * delta)
		car["speed"] = speed
		x += speed * dir * delta
		if x > CITY_END - 10.0:
			x = CITY_START
		elif x < CITY_START:
			x = CITY_END - 10.0
		car["x"] = x
	_place_cars()


## Pont sur le fleuve, dans l'axe d'une rue (z = `BRIDGE_Z`) : tablier
## sur piles, parapets, lampadaires allumés.
const BRIDGE_Z := 279.0
const BRIDGE_HALF := 9.0
const BRIDGE_DECK := 9.0


func _build_bridge() -> void:
	var start := CITY_END
	var end := FAR_BANK + 20.0
	var stone := _box(Color(0.5, 0.47, 0.43), 0.9)
	var deck: Array[Transform3D] = [Transform3D(Basis.from_scale(Vector3(end - start, 1.4, BRIDGE_HALF * 2.0)), Vector3((start + end) * 0.5, BRIDGE_DECK, BRIDGE_Z))]
	for side: float in [-1.0, 1.0]:
		deck.append(Transform3D(Basis.from_scale(Vector3(end - start, 1.0, 0.4)), Vector3((start + end) * 0.5, BRIDGE_DECK + 1.2, BRIDGE_Z + side * (BRIDGE_HALF - 0.2))))
	var x := RIVER_START + 60.0
	while x < FAR_BANK - 20.0:
		deck.append(Transform3D(Basis.from_scale(Vector3(5.0, BRIDGE_DECK + 2.0, BRIDGE_HALF * 2.0 - 4.0)), Vector3(x, (BRIDGE_DECK - 2.0) * 0.5, BRIDGE_Z)))
		x += 90.0
	_instances("Bridge", stone, deck)
	var poles: Array[Transform3D] = []
	var lamps: Array[Transform3D] = []
	x = start + 10.0
	while x < end:
		for side: float in [-1.0, 1.0]:
			var foot := Vector3(x, BRIDGE_DECK + 0.7, BRIDGE_Z + side * (BRIDGE_HALF - 0.6))
			poles.append(Transform3D(Basis.from_scale(Vector3(0.18, 6.0, 0.18)), foot + Vector3.UP * 3.0))
			lamps.append(Transform3D(Basis.from_scale(Vector3(0.5, 0.3, 0.5)), foot + Vector3.UP * 6.1))
		x += 28.0
	_instances("BridgePoles", _box(Color(0.15, 0.15, 0.16), 0.6), poles)
	_instances("BridgeLamps", _lamp_box(Color(1.0, 0.8, 0.5), 9.0), lamps)


## Bateau de croisière fluviale : coque, rouf vitré éclairé, feu de mât.
func _build_boat() -> void:
	_boat = Node3D.new()
	_boat.name = "Boat"
	_built.add_child(_boat)
	var parts: Array[Array] = [
		[Vector3(9.0, 1.6, 34.0), Vector3(0, -0.6, 0), _box(Color(0.12, 0.13, 0.16), 0.6)],
		[Vector3(7.0, 2.4, 22.0), Vector3(0, 1.4, 1.0), _lamp_box(Color(1.0, 0.82, 0.55), 2.2)],
		[Vector3(7.4, 0.3, 22.6), Vector3(0, 2.75, 1.0), _box(Color(0.85, 0.85, 0.82), 0.5)],
		[Vector3(0.15, 3.0, 0.15), Vector3(0, 4.3, -8.0), _box(Color(0.2, 0.2, 0.2), 0.5)],
		[Vector3(0.4, 0.4, 0.4), Vector3(0, 5.9, -8.0), _lamp_box(Color(1.0, 1.0, 0.95), 12.0)],
	]
	for part in parts:
		var mesh := MeshInstance3D.new()
		mesh.mesh = part[2]
		mesh.scale = part[0]
		mesh.position = part[1]
		_boat.add_child(mesh)
	_boat.position = boat_at(0.0)


## Place du bateau à `time` : il remonte le fleuve (vers +Z) à 4 m/s,
## dans le champ des plans du toit à la fin du générique.
static func boat_at(time: float) -> Vector3:
	return Vector3(RIVER_START + 230.0, -1.0, -20.0 + time * 4.0)


## Pigeons posés sur l'acrotère de l'immeuble du rappel, côté boulevard ;
## ils s'envolent quand un appareil approche.
const BIRDS := 18
const BIRD_SCARE := 70.0


func _build_birds() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Deux ailes en V (bout des ailes en y = 1 : l'échelle en y les bat).
	for side: float in [-1.0, 1.0]:
		tool.add_vertex(Vector3(0, 0, -0.12))
		tool.add_vertex(Vector3(side * 0.32, 1.0, 0.02))
		tool.add_vertex(Vector3(0, 0, 0.14))
	tool.generate_normals()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 0.2, 0.22)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	var mesh := tool.commit()
	mesh.surface_set_material(0, material)
	var random := RandomNumberGenerator.new()
	random.seed = SEED + 5
	_bird_state.clear()
	var transforms: Array[Transform3D] = []
	var edge := ROOF_CENTER.z - ROOF_SIZE.y * 0.5 + 0.2
	for i in BIRDS:
		var rest := Vector3(ROOF_CENTER.x + random.randf_range(-24.0, 20.0), roof_height() + 0.95, edge + random.randf_range(-0.05, 0.05))
		var away := Vector3(random.randf_range(-1.0, 0.3), random.randf_range(0.5, 0.9), random.randf_range(-1.0, -0.4)).normalized() * random.randf_range(7.0, 10.0)
		_bird_state.append({"rest": rest, "at": rest, "velocity": away, "phase": random.randf() * TAU, "flying": false, "delay": random.randf_range(0.0, 0.8)})
		transforms.append(_bird_pose(rest, Vector3.FORWARD, 0.15))
	_birds = _instances("Birds", mesh, transforms)


## Pose d'un pigeon en `at`, cap `heading`, ailes à `flap` (-1 à 1).
static func _bird_pose(at: Vector3, heading: Vector3, flap: float) -> Transform3D:
	var flat := Vector3(heading.x, 0.0, heading.z)
	var facing := Basis.looking_at(flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD, Vector3.UP)
	return Transform3D(facing * Basis.from_scale(Vector3(1.0, 0.3 * flap + 0.001, 1.0)), at)


## Pigeons : posés (ailes repliées) jusqu'à ce qu'un appareil passe à moins
## de `BIRD_SCARE` m, puis envol en battant des ailes, en s'écartant.
func _fly_birds(delta: float, aircraft: Array[Node3D]) -> void:
	if _birds == null:
		return
	if birds_return >= 0.0:
		_land_birds(_clock)
		return
	for i in _bird_state.size():
		var bird := _bird_state[i]
		if not bird["flying"]:
			for craft in aircraft:
				if craft.global_position.distance_to(bird["rest"]) < BIRD_SCARE:
					bird["flying"] = true
			if not bird["flying"]:
				continue
		bird["delay"] = float(bird["delay"]) - delta
		if bird["delay"] > 0.0:
			continue
		var velocity: Vector3 = bird["velocity"]
		velocity.y = maxf(velocity.y - delta * 0.6, 0.6)
		bird["velocity"] = velocity
		bird["at"] = (bird["at"] as Vector3) + velocity * delta
		bird["phase"] = float(bird["phase"]) + delta * 22.0
		_birds.multimesh.set_instance_transform(i, _bird_pose(bird["at"], velocity, sin(bird["phase"])))


## Retour des pigeons (`birds_return`) à `time` : chacun arrive de loin en
## planant, battant des ailes, et se pose (ailes repliées) ; avant, hors
## de vue.
func _land_birds(time: float) -> void:
	for i in _bird_state.size():
		var bird := _bird_state[i]
		var rest: Vector3 = bird["rest"]
		var from := rest + (bird["velocity"] as Vector3).normalized() * 30.0
		var flight := 3.2 + float(bird["delay"])
		var u := clampf((time - birds_return - float(bird["delay"]) * 2.5) / flight, 0.0, 1.0)
		if u <= 0.0:
			_birds.multimesh.set_instance_transform(i, _bird_pose(from + Vector3.UP * 200.0, Vector3.FORWARD, 0.15))
			continue
		if u >= 1.0:
			# Posé, face au vide (vers l'extérieur du toit).
			_birds.multimesh.set_instance_transform(i, _bird_pose(rest, Vector3.BACK if float(bird["phase"]) > PI else Vector3.FORWARD, 0.15))
			continue
		# Descente qui ralentit à l'arrivée, ailes battantes puis freinage.
		var at := from.lerp(rest, 1.0 - pow(1.0 - u, 2.0))
		var flap := sin(time * (22.0 if u < 0.7 else 30.0) + float(bird["phase"]))
		_birds.multimesh.set_instance_transform(i, _bird_pose(at, rest - from, flap))


## Immeubles : îlots de part et d'autre du boulevard, de plus en plus
## hauts vers le centre (tours), sur des étages entiers ; tours en socle,
## fût et couronnement ; corniches, équipements des toits ; rive d'en face
## en silhouettes. Façades dessinées par le shader (`_facade_material`).
func _build_buildings(random: RandomNumberGenerator) -> void:
	var city := _City.new()
	var x := CITY_START
	while x < CITY_END - 10.0:
		var width := minf(BLOCK, CITY_END - x)
		for side: float in [-1.0, 1.0]:
			var row := 0
			var z := FACADE
			while z < CITY_DEPTH:
				var area := Rect2(x, z if side > 0.0 else -z - BLOCK, width, BLOCK)
				if area.has_point(Vector2(ROOF_CENTER.x, ROOF_CENTER.z)):
					# Îlot tiré pour rien (même suite de hasard pour le reste
					# de la ville), remplacé par l'immeuble du rappel.
					_fill_block(random, area, row, x, _City.new())
					_add_landmark(city)
				else:
					_fill_block(random, area, row, x, city)
				z += BLOCK + STREET
				row += 1
		x += BLOCK + STREET
	# Rive d'en face : silhouettes basses dans la brume.
	var far := -1800.0
	while far < 1800.0:
		var size := Vector3(random.randf_range(25.0, 60.0), _floors_height(random.randi_range(4, 20)), random.randf_range(25.0, 60.0))
		city.add_volume(Vector3(FAR_BANK + 40.0 + random.randf_range(0.0, 300.0), 0.0, far), size, Color(random.randf(), random.randf(), _style_code(STYLE_OFFICE), 0.2))
		far += size.z + random.randf_range(5.0, 30.0)
	var mesh := BoxMesh.new()
	mesh.material = _facade_material()
	var buildings := _instances("Buildings", mesh, city.volumes, true)
	for i in city.looks.size():
		buildings.multimesh.set_instance_custom_data(i, city.looks[i])
	var cornices := _instances("Cornices", _box(Color.WHITE, 0.85, true), city.cornices)
	for i in city.cornice_colors.size():
		cornices.multimesh.set_instance_color(i, city.cornice_colors[i])
	_instances("RoofRooms", _box(Color(0.33, 0.32, 0.31), 0.9), city.rooms)
	_instances("RoofDecks", _box(Color(0.17, 0.17, 0.18), 1.0), city.decks)
	_instances("AirUnits", _box(Color(0.62, 0.63, 0.62), 0.5), city.units)
	_instances("Antennas", _box(Color(0.25, 0.25, 0.27), 0.5), city.antennas)
	var lamps: Array[Transform3D] = []
	for at in city.beacons:
		lamps.append(Transform3D(Basis.from_scale(Vector3.ONE * 1.1), at))
	var bulb := SphereMesh.new()
	bulb.radius = 0.5
	bulb.height = 1.0
	bulb.radial_segments = 8
	bulb.rings = 4
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.3, 0.0, 0.0)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.08, 0.04)
	red.emission_energy_multiplier = 16.0
	bulb.material = red
	_obstacle_lights = _instances("ObstacleLights", bulb, lamps)
	var tank := CylinderMesh.new()
	tank.top_radius = 0.5
	tank.bottom_radius = 0.5
	tank.height = 1.0
	tank.radial_segments = 12
	tank.material = _material(Color(0.36, 0.27, 0.2), 0.9)
	_instances("WaterTanks", tank, city.tanks)
	_instances("TankLegs", _box(Color(0.2, 0.18, 0.16), 0.8), city.legs)
	_build_roof_details()


## Hauteur du toit de l'immeuble du rappel, où se posent les opérateurs (m).
static func roof_height() -> float:
	return _floors_height(ROOF_FLOORS) + CORNICE_RISE


## Immeuble du rappel : brique, toit plat (étanchéité sombre, acrotère),
## cage d'escalier et climatiseurs côté fleuve, le milieu dégagé.
func _add_landmark(city: _City) -> void:
	var height := _floors_height(ROOF_FLOORS)
	var foot := Vector3(ROOF_SIZE.x, height, ROOF_SIZE.y)
	city.add_volume(ROOF_CENTER, foot, Color(0.35, 0.6, _style_code(STYLE_BRICK), 0.3))
	var stone := RandomNumberGenerator.new()
	stone.seed = SEED
	city.add_cornice(ROOF_CENTER, foot, STYLE_BRICK, stone)
	var roof := ROOF_CENTER + Vector3.UP * roof_height()
	city.decks.append(Transform3D(Basis.from_scale(Vector3(ROOF_SIZE.x - 0.6, 0.04, ROOF_SIZE.y - 0.6)), roof + Vector3.UP * 0.01))
	# Acrotère : muret de 0,9 m sur le pourtour.
	for side: float in [-1.0, 1.0]:
		city.rooms.append(Transform3D(Basis.from_scale(Vector3(ROOF_SIZE.x, 0.9, 0.35)), roof + Vector3(0, 0.45, side * (ROOF_SIZE.y * 0.5 - 0.17))))
		city.rooms.append(Transform3D(Basis.from_scale(Vector3(0.35, 0.9, ROOF_SIZE.y)), roof + Vector3(side * (ROOF_SIZE.x * 0.5 - 0.17), 0.45, 0)))
	var stairs := Vector3(6.0, 3.4, 5.0)
	city.rooms.append(Transform3D(Basis.from_scale(stairs), roof + Vector3(ROOF_SIZE.x * 0.5 - 5.0, stairs.y * 0.5, -ROOF_SIZE.y * 0.5 + 4.5)))
	for k in 3:
		var unit := Vector3(2.2, 1.3, 1.6)
		city.units.append(Transform3D(Basis.from_scale(unit), roof + Vector3(ROOF_SIZE.x * 0.5 - 3.5, unit.y * 0.5, ROOF_SIZE.y * 0.5 - 4.0 - k * 3.0)))


## Détails du toit du rappel, hors de la zone où l'équipe descend et court
## (moitié ouest, au milieu) : joints et flaques de l'étanchéité, couvertine
## de l'acrotère, chemin de dalles, lanterneaux éclairés, gaine de
## ventilation, chapeaux d'aération, réservoir sur pieds, porte et lampe de
## l'édicule, antenne et parabole, armoires électriques.
func _build_roof_details() -> void:
	var holder := Node3D.new()
	holder.name = "RoofDetails"
	holder.position = ROOF_CENTER + Vector3.UP * (roof_height() + 0.03)
	_built.add_child(holder)
	var half := ROOF_SIZE * 0.5
	var random := RandomNumberGenerator.new()
	random.seed = SEED + 7
	# Étanchéité : lés de 3 m, joints un peu plus clairs, reprises.
	var seam := _material(Color(0.24, 0.24, 0.25), 0.95)
	var x := -half.x + 3.0
	while x < half.x - 1.0:
		_roof_box(holder, Vector3(0.07, 0.012, ROOF_SIZE.y - 1.2), Vector3(x, 0.0, 0.0), seam)
		x += 3.0
	var patch := _material(Color(0.12, 0.12, 0.13), 1.0)
	for k in 9:
		var size := Vector3(random.randf_range(1.2, 3.0), 0.01, random.randf_range(1.0, 2.4))
		_roof_box(holder, size, Vector3(random.randf_range(-0.42, 0.42) * ROOF_SIZE.x, 0.0, random.randf_range(-0.42, 0.42) * ROOF_SIZE.y), patch)
	# Flaques : le ciel du soir s'y reflète.
	var water := _material(Color(0.07, 0.075, 0.09), 0.12)
	water.metallic = 0.2
	for spot: Vector3 in [Vector3(3.0, 1.5, 15.0), Vector3(15.5, 1.2, 3.0), Vector3(-6.0, 0.9, -19.0), Vector3(-11.0, 1.1, 17.0)]:
		var puddle := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = spot.y
		disc.bottom_radius = spot.y
		disc.height = 0.008
		disc.radial_segments = 20
		puddle.mesh = disc
		puddle.material_override = water
		puddle.position = Vector3(spot.x, 0.02, spot.z)
		puddle.scale = Vector3(1.0, 1.0, random.randf_range(0.5, 0.8))
		puddle.rotation.y = random.randf() * TAU
		holder.add_child(puddle)
	# Couvertine de pierre sur l'acrotère.
	var coping := _material(Color(0.55, 0.52, 0.47), 0.85)
	for side: float in [-1.0, 1.0]:
		_roof_box(holder, Vector3(ROOF_SIZE.x + 0.1, 0.05, 0.5), Vector3(0, 0.87, side * (half.y - 0.17)), coping)
		_roof_box(holder, Vector3(0.5, 0.05, ROOF_SIZE.y + 0.1), Vector3(side * (half.x - 0.17), 0.87, 0), coping)
	# Chemin de dalles, de la porte de l'édicule aux climatiseurs.
	var paver := _material(Color(0.47, 0.46, 0.44), 0.9)
	var z := -half.y + 7.6
	while z < half.y - 3.0:
		_roof_box(holder, Vector3(0.62, 0.04, 0.62), Vector3(18.0 + random.randf_range(-0.03, 0.03), 0.0, z), paver).rotation.y = random.randf_range(-0.04, 0.04)
		z += 0.72
	for k in 5:
		_roof_box(holder, Vector3(0.62, 0.04, 0.62), Vector3(18.0 + (k + 1) * 0.72, 0.0, half.y - 4.0), paver)
	# Lanterneaux : costière, vitrage éclairé par les bureaux du dessous.
	var curb := _material(Color(0.4, 0.4, 0.41), 0.7)
	var glass := _material(Color(0.5, 0.45, 0.35), 0.2)
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.8, 0.5)
	glass.emission_energy_multiplier = 0.7
	for row: float in [-9.0, 0.0, 9.0]:
		for column: float in [8.5, 12.5]:
			_roof_box(holder, Vector3(2.6, 0.45, 4.6), Vector3(column, 0.0, row), curb)
			_roof_box(holder, Vector3(2.3, 0.14, 4.3), Vector3(column, 0.45, row), glass)
			_roof_box(holder, Vector3(0.08, 0.17, 4.5), Vector3(column, 0.45, row), curb)
	# Gaine de ventilation le long de l'acrotère est, sur ses supports,
	# qui plonge dans le toit ; piquages vers les climatiseurs.
	var zinc := _material(Color(0.6, 0.62, 0.63), 0.45)
	zinc.metallic = 0.5
	var steel := _material(Color(0.22, 0.22, 0.24), 0.6)
	_roof_box(holder, Vector3(0.9, 0.7, 26.0), Vector3(23.6, 0.5, -1.0), zinc)
	_roof_box(holder, Vector3(0.9, 1.2, 0.9), Vector3(23.6, 0.0, -14.0), zinc)
	z = -12.0
	while z <= 12.0:
		_roof_box(holder, Vector3(1.2, 0.5, 0.12), Vector3(23.6, 0.0, z), steel)
		_roof_box(holder, Vector3(0.94, 0.74, 0.06), Vector3(23.6, 0.48, z + 1.5), steel)
		z += 4.0
	# Chapeaux d'aération et colonnes de chute.
	for spot: Vector2 in [Vector2(13.0, -17.0), Vector2(15.0, 15.5), Vector2(-14.0, 21.0), Vector2(-6.0, 21.5), Vector2(4.0, 21.0), Vector2(21.0, 5.0)]:
		_roof_tube(holder, 0.16, random.randf_range(0.7, 1.1), Vector3(spot.x, 0.0, spot.y), zinc)
		var cap := _roof_tube(holder, 0.34, 0.12, Vector3(spot.x, 0.0, spot.y), zinc)
		cap.position.y += random.randf_range(0.85, 1.2)
	# Réservoir d'eau en bois sur pieds, dans un angle.
	var wood := _material(Color(0.36, 0.27, 0.2), 0.9)
	var tank_at := Vector3(-23.0, 0.0, 21.0)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_roof_box(holder, Vector3(0.22, 2.4, 0.22), tank_at + Vector3(corner.x * 1.2, 0.0, corner.y * 1.2), steel)
	_roof_box(holder, Vector3(3.2, 0.18, 3.2), tank_at + Vector3.UP * 2.4, steel)
	_roof_tube(holder, 1.9, 3.2, tank_at + Vector3.UP * 2.58, wood)
	for hoop: float in [0.5, 1.6, 2.7]:
		_roof_tube(holder, 1.94, 0.08, tank_at + Vector3.UP * (2.58 + hoop), steel)
	var cone := _roof_tube(holder, 2.1, 0.9, tank_at + Vector3.UP * 5.78, steel)
	(cone.mesh as CylinderMesh).top_radius = 0.1
	_roof_box(holder, Vector3(0.06, 2.6, 0.5), tank_at + Vector3(1.95, 0.0, 0.0), steel)
	# Édicule : porte, lampe au-dessus, antenne et parabole, armoires.
	var stairs := Vector3(half.x - 5.0, 0.0, -half.y + 4.5)
	var door := _material(Color(0.2, 0.26, 0.24), 0.6)
	_roof_box(holder, Vector3(0.08, 2.1, 1.0), stairs + Vector3(-3.03, 0.0, 0.6), door)
	_roof_box(holder, Vector3(0.5, 0.06, 1.5), stairs + Vector3(-3.2, 2.25, 0.6), steel)
	var bulb := _material(Color(1.0, 0.9, 0.7), 0.3)
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.82, 0.55)
	bulb.emission_energy_multiplier = 6.0
	_roof_box(holder, Vector3(0.14, 0.12, 0.3), stairs + Vector3(-3.1, 2.1, 0.6), bulb)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.light_energy = 2.5
	lamp.omni_range = 9.0
	lamp.position = stairs + Vector3(-3.6, 2.0, 0.6)
	holder.add_child(lamp)
	_roof_box(holder, Vector3(6.3, 0.12, 5.3), stairs + Vector3.UP * 3.37, coping)
	_roof_tube(holder, 0.05, 5.5, stairs + Vector3(1.8, 3.4, -1.4), steel)
	for bar: float in [3.6, 4.4, 5.1]:
		_roof_box(holder, Vector3(1.3 - bar * 0.12, 0.04, 0.04), stairs + Vector3(1.8, 3.4 + bar, -1.4), steel)
	var dish := _roof_tube(holder, 0.6, 0.1, stairs + Vector3(-1.6, 4.2, 1.5), _material(Color(0.8, 0.8, 0.78), 0.5))
	dish.rotation = Vector3(1.1, 0.0, 0.5)
	_roof_tube(holder, 0.04, 0.9, stairs + Vector3(-1.6, 3.4, 1.5), steel)
	for k in 3:
		_roof_box(holder, Vector3(0.9, 1.5, 0.45), stairs + Vector3(-1.9 + k * 1.0, 0.0, 2.8), _material(Color(0.42, 0.45, 0.44), 0.6))
	# Conduits le long de l'acrotère nord, palettes oubliées.
	_roof_box(holder, Vector3(ROOF_SIZE.x - 6.0, 0.08, 0.08), Vector3(0.0, 0.3, half.y - 0.5), zinc)
	_roof_box(holder, Vector3(ROOF_SIZE.x - 6.0, 0.06, 0.06), Vector3(0.0, 0.45, half.y - 0.48), steel)
	for k in 3:
		_roof_box(holder, Vector3(1.2, 0.14, 1.0), Vector3(9.0, k * 0.14, 20.0), wood).rotation.y = k * 0.12


func _roof_box(parent: Node3D, size: Vector3, foot: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	instance.mesh = box
	instance.material_override = material
	instance.position = foot + Vector3.UP * size.y * 0.5
	parent.add_child(instance)
	return instance


func _roof_tube(parent: Node3D, radius: float, height: float, foot: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = height
	tube.radial_segments = 16
	instance.mesh = tube
	instance.material_override = material
	instance.position = foot + Vector3.UP * height * 0.5
	parent.add_child(instance)
	return instance


## Hauteur de `floors` étages au-dessus du rez-de-chaussée (m).
static func _floors_height(floors: int) -> float:
	return GROUND_FLOOR + FLOOR * floors


## Style de façade codé dans la donnée d'instance (canal bleu).
static func _style_code(style: int) -> float:
	return (float(style) + 0.5) / 4.0


## Un îlot `area` (rang `row` depuis le boulevard) : un à quatre immeubles.
func _fill_block(random: RandomNumberGenerator, area: Rect2, row: int, x: float, city: _City) -> void:
	var xs: Array[Vector2] = [Vector2(area.position.x, area.size.x)]
	if random.randf() < 0.6 and area.size.x > 30.0:
		var cut := area.size.x * random.randf_range(0.35, 0.65)
		xs = [Vector2(area.position.x, cut - 1.0), Vector2(area.position.x + cut + 1.0, area.size.x - cut - 1.0)]
	var zs: Array[Vector2] = [Vector2(area.position.y, area.size.y)]
	if random.randf() < 0.5:
		var cut := area.size.y * random.randf_range(0.4, 0.6)
		zs = [Vector2(area.position.y, cut - 1.0), Vector2(area.position.y + cut + 1.0, area.size.y - cut - 1.0)]
	# Tours vers le centre (x vers -450), rangs 1 à 4 ; immeubles plus bas au
	# loin.
	var center := 1.0 - clampf(absf(x + 450.0) / 600.0, 0.0, 1.0)
	for along in xs:
		for across in zs:
			var floors := random.randi_range(5, 12) + int(center * random.randf_range(0.0, 10.0))
			var tower := row >= 1 and row <= 4 and random.randf() < 0.18 + center * 0.3
			if tower:
				floors = int(random.randf_range(20.0, 44.0) * (0.6 + center * 0.4))
			if row > 5:
				floors = maxi(3, int(floors * 0.7))
			var foot := Vector3(along.y, 0.0, across.y)
			var at := Vector3(along.x + along.y * 0.5, 0.0, across.x + across.y * 0.5)
			if tower:
				_add_tower(random, city, at, foot, floors)
			else:
				_add_building(random, city, at, foot, floors)


## Immeuble de ville : habitation, bureaux ou brique ; parfois les deux
## derniers étages en retrait.
func _add_building(random: RandomNumberGenerator, city: _City, at: Vector3, foot: Vector3, floors: int) -> void:
	var roll := random.randf()
	var style := STYLE_HOUSING if roll < 0.45 else (STYLE_OFFICE if roll < 0.7 else STYLE_BRICK)
	var look := Color(random.randf(), random.randf(), _style_code(style), random.randf_range(0.08, 0.35))
	var height := _floors_height(floors)
	var top := height
	if floors >= 7 and random.randf() < 0.35:
		top = _floors_height(floors - 2)
		city.add_volume(at, Vector3(foot.x, top, foot.z), look)
		city.add_cornice(at, Vector3(foot.x, top, foot.z), style, random)
		var inset := Vector3(foot.x - 6.0, 0.0, foot.z - 6.0)
		city.add_volume(at + Vector3.UP * top, Vector3(inset.x, height - top, inset.z), look)
		city.add_cornice(at, Vector3(inset.x, height, inset.z), style, random)
		city.add_roof(at, Vector3(inset.x, height, inset.z), style, random)
		return
	city.add_volume(at, Vector3(foot.x, height, foot.z), look)
	city.add_cornice(at, Vector3(foot.x, height, foot.z), style, random)
	city.add_roof(at, Vector3(foot.x, height, foot.z), style, random)


## Tour : socle de quelques étages sur tout l'îlot, fût en retrait en mur-
## rideau ou en bureaux, couronnement plus étroit, antenne.
func _add_tower(random: RandomNumberGenerator, city: _City, at: Vector3, foot: Vector3, floors: int) -> void:
	var base_floors := random.randi_range(2, 4)
	var base := _floors_height(base_floors)
	city.add_volume(at, Vector3(foot.x, base, foot.z), Color(random.randf(), random.randf(), _style_code(STYLE_OFFICE), random.randf_range(0.1, 0.4)))
	city.add_cornice(at, Vector3(foot.x, base, foot.z), STYLE_OFFICE, random)
	var style := STYLE_CURTAIN if random.randf() < 0.7 else STYLE_OFFICE
	var look := Color(random.randf(), random.randf(), _style_code(style), random.randf_range(0.15, 0.45))
	var shaft := Vector3(foot.x * 0.78, 0.0, foot.z * 0.78)
	var crown_floors := random.randi_range(3, 6)
	var shaft_top := _floors_height(floors - crown_floors)
	city.add_volume(at + Vector3.UP * base, Vector3(shaft.x, shaft_top - base, shaft.z), look)
	var crown := Vector3(shaft.x * 0.72, 0.0, shaft.z * 0.72)
	var height := _floors_height(floors)
	city.add_cornice(at, Vector3(shaft.x, shaft_top, shaft.z), style, random)
	city.add_volume(at + Vector3.UP * shaft_top, Vector3(crown.x, height - shaft_top, crown.z), look)
	city.add_cornice(at, Vector3(crown.x, height, crown.z), style, random)
	city.add_roof(at, Vector3(crown.x, height, crown.z), style, random)
	var mast := random.randf_range(8.0, 22.0)
	var mast_foot := at + Vector3(crown.x * 0.2, height + 6.0 - mast * 0.5, 0.0)
	city.antennas.append(Transform3D(Basis.from_scale(Vector3(0.4, mast, 0.4)), mast_foot + Vector3.UP * mast * 0.5))
	# Balisage d'obstacle : en haut du mât et aux angles du couronnement.
	city.beacons.append(mast_foot + Vector3.UP * (mast + 0.3))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, 1)]:
		city.beacons.append(at + Vector3(corner.x * crown.x * 0.5, height + 0.9, corner.y * crown.z * 0.5))


## Volumes de la ville, réunis pour les `MultiMesh`.
class _City:
	var volumes: Array[Transform3D] = []
	var looks: Array[Color] = []
	var cornices: Array[Transform3D] = []
	var cornice_colors: Array[Color] = []
	var rooms: Array[Transform3D] = []
	var units: Array[Transform3D] = []
	var tanks: Array[Transform3D] = []
	var legs: Array[Transform3D] = []
	var antennas: Array[Transform3D] = []
	## Feux d'obstacle (sommet des tours, mâts).
	var beacons: Array[Vector3] = []
	## Étanchéité des toits plats (immeuble du rappel).
	var decks: Array[Transform3D] = []

	## Boîte de `size` posée en `at` (pied au centre).
	func add_volume(at: Vector3, size: Vector3, look: Color) -> void:
		volumes.append(Transform3D(Basis.from_scale(size), at + Vector3.UP * size.y * 0.5))
		looks.append(look)

	## Corniche (pierre) ou acrotère (mur-rideau : mince, métal) en haut
	## d'un volume de `size` (hauteur : haut du volume).
	func add_cornice(at: Vector3, size: Vector3, style: int, random: RandomNumberGenerator) -> void:
		var curtain := style == OpeningCredits.STYLE_CURTAIN
		var lip := 0.15 if curtain else 0.45
		var thick := 0.5 if curtain else 0.9
		cornices.append(Transform3D(Basis.from_scale(Vector3(size.x + lip * 2.0, thick, size.z + lip * 2.0)), at + Vector3.UP * (size.y + thick * 0.5 - 0.3)))
		var stone := Color(0.72, 0.68, 0.6).darkened(random.randf_range(0.0, 0.25))
		cornice_colors.append(Color(0.3, 0.32, 0.34) if curtain else stone)

	## Toit d'un volume de `size` : local des machines, climatiseurs,
	## réservoir d'eau sur pieds (habitation et brique).
	func add_roof(at: Vector3, size: Vector3, style: int, random: RandomNumberGenerator) -> void:
		var top := at + Vector3.UP * size.y
		if random.randf() < 0.7:
			var room := Vector3(minf(size.x * 0.3, 9.0), random.randf_range(2.8, 4.0), minf(size.z * 0.3, 7.0))
			rooms.append(Transform3D(Basis.from_scale(room), top + Vector3(random.randf_range(-0.2, 0.2) * size.x, room.y * 0.5, random.randf_range(-0.2, 0.2) * size.z)))
		for i in random.randi_range(1, 5):
			var unit := Vector3(random.randf_range(1.2, 2.4), random.randf_range(0.9, 1.5), random.randf_range(1.0, 1.8))
			units.append(Transform3D(Basis.from_scale(unit), top + Vector3(random.randf_range(-0.38, 0.38) * size.x, unit.y * 0.5, random.randf_range(-0.38, 0.38) * size.z)))
		if (style == OpeningCredits.STYLE_HOUSING or style == OpeningCredits.STYLE_BRICK) and random.randf() < 0.45:
			var spot := top + Vector3(random.randf_range(-0.3, 0.3) * size.x, 0.0, random.randf_range(-0.3, 0.3) * size.z)
			var radius := random.randf_range(1.3, 2.0)
			tanks.append(Transform3D(Basis.from_scale(Vector3(radius * 2.0, 3.2, radius * 2.0)), spot + Vector3.UP * (2.2 + 1.6)))
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				legs.append(Transform3D(Basis.from_scale(Vector3(0.2, 2.2, 0.2)), spot + Vector3(corner.x * radius * 0.6, 1.1, corner.y * radius * 0.6)))


## Façades, selon le style (canal bleu de la donnée d'instance) : fenêtres
## percées encadrées et appuis (habitation), bandeaux vitrés à meneaux
## (bureaux), fenêtres étroites sous linteau de pierre (brique), verre du
## sol au plafond (mur-rideau). Rez-de-chaussée de 4,5 m en vitrines sous un
## bandeau d'enseigne, étages de 3,3 m, travées calées sur les angles de
## chaque volume ; rideaux à certaines fenêtres, ombre du linteau, pied des
## façades plus sale ; en début de soirée, une part des fenêtres (canal
## alpha) déjà allumées.
func _facade_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
const float GROUND = %.2f;
const float STOREY = %.2f;
uniform vec3 glass = vec3(0.09, 0.12, 0.15);
uniform vec3 lit = vec3(1.0, 0.78, 0.5);
uniform vec3 frame_light = vec3(0.82, 0.8, 0.76);
uniform vec3 frame_dark = vec3(0.16, 0.17, 0.18);
varying vec3 world_pos;
varying vec3 local;
varying vec3 size;
varying vec3 normal_obj;
varying vec4 look;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	local = (VERTEX + 0.5) * size;
	normal_obj = NORMAL;
	look = INSTANCE_CUSTOM;
}

vec3 wall_color(int style) {
	float v = look.g;
	if (style == 0) {
		// Enduits : crème, gris clair, ocre, rose pâle.
		vec3 a = mix(vec3(0.80, 0.76, 0.66), vec3(0.70, 0.70, 0.68), step(0.5, look.r));
		vec3 b = mix(vec3(0.78, 0.62, 0.44), vec3(0.80, 0.66, 0.62), step(0.5, look.r));
		return mix(a, b, step(0.6, v)) * mix(0.85, 1.05, fract(v * 7.0));
	}
	if (style == 1) {
		return mix(vec3(0.55, 0.54, 0.52), vec3(0.72, 0.68, 0.60), look.r) * mix(0.9, 1.05, v);
	}
	if (style == 2) {
		return mix(vec3(0.45, 0.22, 0.16), vec3(0.55, 0.36, 0.26), look.r) * mix(0.85, 1.05, v);
	}
	return mix(vec3(0.20, 0.22, 0.25), vec3(0.30, 0.31, 0.33), look.r);
}

void fragment() {
	int style = int(look.b * 4.0);
	vec3 wall = wall_color(style);
	// Pied des façades plus sale, haut un peu plus clair.
	float grime = mix(0.72, 1.0, smoothstep(0.0, 14.0, world_pos.y));
	if (abs(normal_obj.y) > 0.5) {
		ALBEDO = wall * 0.5;
		ROUGHNESS = 0.95;
	} else {
		bool side_x = abs(normal_obj.x) > 0.5;
		float width = side_x ? size.z : size.x;
		float u = side_x ? local.z : local.x;
		float y = world_pos.y;
		float seed = look.r * 517.0 + look.g * 131.0;
		vec3 color = wall * grime;
		float roughness = 0.9;
		float metal = 0.0;
		vec3 glow = vec3(0.0);
		bool glazed = false;
		float wx = 0.0;
		float wy = 0.0;
		vec2 id = vec2(0.0);
		if (y < GROUND) {
			// Rez-de-chaussée : vitrines entre piliers, bandeau d'enseigne.
			float margin = 0.8;
			float n = max(floor((width - 2.0 * margin) / 5.0), 1.0);
			float s = (u - margin) / ((width - 2.0 * margin) / n);
			float f = fract(s);
			id = vec2(floor(s), -1.0) + seed;
			bool inside = u > margin && u < width - margin;
			if (y > 3.5) {
				float sign_tint = hash(id + 3.0);
				color = mix(vec3(0.12, 0.13, 0.14), vec3(0.35, 0.12, 0.10), step(0.6, sign_tint));
				color = mix(color, vec3(0.10, 0.20, 0.30), step(0.85, sign_tint));
				roughness = 0.5;
				// Enseignes lumineuses : lettres au néon sur une boutique sur
				// deux, couleur tirée par boutique.
				float sx = (f - 0.18) / 0.64;
				float sy = (y - 3.68) / 0.55;
				if (inside && hash(id + 11.0) < 0.5 && sx > 0.0 && sx < 1.0 && sy > 0.0 && sy < 1.0) {
					float letters = max(floor(sx * 9.0 * 0.999), 0.0);
					float stroke = step(0.25, fract(sx * 9.0)) * step(0.3, hash(id + letters + 13.0));
					stroke *= step(0.15, sy) * step(sy, 0.85);
					float pick = hash(id + 17.0);
					vec3 neon = pick < 0.3 ? vec3(1.0, 0.18, 0.22) : (pick < 0.5 ? vec3(0.25, 0.6, 1.0) : (pick < 0.7 ? vec3(1.0, 0.7, 0.25) : (pick < 0.85 ? vec3(0.3, 1.0, 0.5) : vec3(1.0, 0.95, 0.9))));
					color = mix(color, neon * 0.6, stroke);
					glow = neon * stroke * 1.5;
				}
			} else if (inside && f > 0.07 && f < 0.93 && y > 0.35 && y < 3.3) {
				glazed = true;
				wx = (f - 0.07) / 0.86;
				wy = (y - 0.35) / 2.95;
				if (wy < 0.04 || wy > 0.96 || wx < 0.02 || wx > 0.98) {
					color = frame_dark;
					glazed = false;
				}
				if (glazed && hash(id + 9.0) < 0.7) {
					glow = lit * 0.7;
				}
			} else {
				color = wall * grime * 0.8;
			}
		} else {
			float storey = (y - GROUND) / STOREY;
			float fy = fract(storey);
			float bay = style == 3 ? 1.6 : (style == 1 ? 1.5 : (style == 2 ? 2.6 : 3.2));
			float margin = style == 3 ? 0.0 : 0.7;
			float usable = max(width - 2.0 * margin, 1.0);
			float n = max(floor(usable / bay), 1.0);
			float b = (u - margin) / (usable / n);
			float fx = fract(b);
			bool inside = u > margin && u < width - margin;
			id = vec2(floor(b), floor(storey)) + seed;
			vec4 rect = vec4(0.2, 0.8, 0.26, 0.8);
			if (style == 1) {
				rect = vec4(0.0, 1.0, 0.3, 0.92);
			} else if (style == 2) {
				rect = vec4(0.28, 0.72, 0.2, 0.76);
			} else if (style == 3) {
				rect = vec4(0.0, 1.0, 0.1, 0.97);
			}
			if (inside && fx >= rect.x && fx <= rect.y && fy >= rect.z && fy <= rect.w) {
				glazed = true;
				wx = (fx - rect.x) / max(rect.y - rect.x, 0.01);
				wy = (fy - rect.z) / (rect.w - rect.z);
				// Encadrement, meneau et traverse.
				float frame = 0.06;
				bool edge = wy < frame || wy > 1.0 - frame;
				if (style == 0 || style == 2) {
					edge = edge || wx < frame || wx > 1.0 - frame || abs(wx - 0.5) < 0.025;
				} else {
					edge = edge || fx < 0.03 || fx > 0.97;
				}
				if (edge) {
					glazed = false;
					color = style == 3 ? vec3(0.32, 0.34, 0.36) : (style == 1 ? frame_dark : frame_light);
					roughness = 0.5;
					metal = style == 3 ? 0.6 : 0.0;
				}
			} else if (style == 0 && inside && fx >= rect.x - 0.03 && fx <= rect.y + 0.03 && fy >= rect.z - 0.06 && fy < rect.z) {
				// Appui de fenêtre.
				color = frame_light * 0.9;
			} else if (style == 2 && inside && fx >= rect.x - 0.04 && fx <= rect.y + 0.04 && fy > rect.w && fy < rect.w + 0.07) {
				// Linteau de pierre.
				color = vec3(0.72, 0.68, 0.6);
			} else if (style == 1 && fy < 0.3) {
				// Allège : bandeau de béton entre les vitrages.
				color = wall * grime * mix(0.95, 1.08, step(0.15, fy));
			} else if (style == 3) {
				// Nez de dalle du mur-rideau.
				color = wall * 0.8;
				metal = 0.4;
				roughness = 0.4;
			} else if (fy < 0.025) {
				// Ligne de dalle.
				color = wall * grime * 0.88;
			}
		}
		if (glazed) {
			float h = hash(id);
			// Reflet : verre sombre, plus ou moins lisse ; tours plus bleues.
			color = glass * mix(0.8, 1.3, h);
			if (style == 3) {
				color = mix(color, vec3(0.16, 0.22, 0.28), 0.6);
			}
			roughness = mix(0.04, 0.18, hash(id + 1.0));
			metal = style == 3 ? 0.85 : 0.55;
			// Rideaux ou stores en haut de certaines fenêtres.
			if (y >= GROUND && hash(id + 2.0) > 0.62 && wy > mix(0.35, 0.7, hash(id + 4.0))) {
				color = mix(vec3(0.62, 0.58, 0.52), vec3(0.45, 0.47, 0.5), step(0.5, hash(id + 5.0)));
				roughness = 0.9;
				metal = 0.0;
			}
			// Ombre du linteau sur le haut du vitrage.
			if (style != 3 && wy > 0.86) {
				color *= 0.55;
			}
			if (y >= GROUND && step(1.0 - look.a, hash(id + 7.0)) > 0.5) {
				glow = lit * mix(0.5, 1.0, hash(id + 8.0));
			}
		}
		ALBEDO = color;
		ROUGHNESS = roughness;
		METALLIC = metal;
		EMISSION = glow;
	}
}
""" % [GROUND_FLOOR, FLOOR]
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _box(color: Color, roughness: float, per_instance_color: bool = false) -> BoxMesh:
	var box := BoxMesh.new()
	var material := _material(color, roughness)
	material.vertex_color_use_as_albedo = per_instance_color
	box.material = material
	return box


## Copies de `mesh` aux transformations `transforms` (taille comprise).
func _instances(node_name: String, mesh: Mesh, transforms: Array[Transform3D], custom: bool = false) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = custom
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
		multimesh.set_instance_color(i, Color.WHITE)
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multimesh
	_built.add_child(instance)
	return instance

@tool
class_name OpeningCredits
extends Node3D
## Générique du jeu, joué au lancement (scène principale), une fois : à
## l'aube, un Osprey file au ras d'une vallée désertique, ralentit en
## basculant ses nacelles et s'immobilise face au soleil levant ; le titre
## s'inscrit, puis fondu vers le menu.
##
## Le vol, les plans et les textes sont ceux d'une `IntroCinematic` sans
## équipe (enfant `Cinematic`), réglables dans l'éditeur de la même façon.
## Le relief, le ciel et la lumière sont construits ici (aussi dans
## l'éditeur). Échap (`skip_cinematic`), Entrée (`ui_accept`) ou un clic
## (`select`) le passent ; l'option « Générique au lancement du jeu »
## (`Settings.opening_credits`) le désactive.

## Générique fini (ou sauté, ou désactivé).
signal done

## Vrai une fois le générique joué (ou sauté) : pas deux fois par lancement.
static var played: bool = false
## Vrai juste après le générique : le menu s'ouvre sur un fondu du noir.
static var fade_menu_in: bool = false

## Côté du relief (m) et pas de la grille.
const SIZE := Vector2(1600.0, 1000.0)
const STEP := 8.0
## Fond de la vallée (|z| sous cette valeur) : bas et presque plat, pour le
## vol au ras du sol et les caméras posées.
const VALLEY_HALF := 70.0
## Graine du relief (le même à chaque lancement).
const SEED := 1972

var _built: Node3D


func _ready() -> void:
	_build_world()
	if Engine.is_editor_hint():
		return
	var cinematic := get_node_or_null(^"Cinematic") as IntroCinematic
	if played or not Settings.opening_credits() or cinematic == null:
		# Pas de générique : la cinématique ne démarre pas.
		if cinematic:
			cinematic.free()
		_to_menu.call_deferred(false)
		return
	played = true
	# Ciel de l'aube : dégradés sans bandes.
	get_viewport().use_debanding = true
	cinematic.finished.connect(_to_menu.bind(true))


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
func _to_menu(fade: bool) -> void:
	played = true
	fade_menu_in = fade
	done.emit()
	if is_inside_tree() and get_tree().current_scene == self:
		get_tree().change_scene_to_file(LevelCatalog.MENU_SCENE)


## Hauteur du relief en (x, z) : vallée presque plate le long de l'axe X,
## crêtes et montagnes de part et d'autre.
static func height_at(noise: FastNoiseLite, x: float, z: float) -> float:
	var ground := noise.get_noise_2d(x * 0.6, z * 0.6) * 2.0
	var away := smoothstep(VALLEY_HALF, VALLEY_HALF + 220.0, absf(z))
	var ridges := (noise.get_noise_2d(x * 0.25 + 500.0, z * 0.25) * 0.5 + 0.5)
	var peaks := absf(noise.get_noise_2d(x * 0.12 - 300.0, z * 0.12 + 90.0))
	return ground + away * (25.0 + ridges * 55.0 + peaks * 70.0)


func _build_world() -> void:
	if is_instance_valid(_built):
		_built.queue_free()
	_built = Node3D.new()
	_built.name = "World"
	add_child(_built)
	var noise := FastNoiseLite.new()
	noise.seed = SEED
	noise.frequency = 0.004
	noise.fractal_octaves = 4
	_build_sky()
	_build_terrain(noise)
	_scatter(noise)


func _build_sky() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.16, 0.30)
	sky_material.sky_horizon_color = Color(0.95, 0.58, 0.36)
	sky_material.sky_curve = 0.12
	sky_material.ground_bottom_color = Color(0.10, 0.08, 0.07)
	sky_material.ground_horizon_color = Color(0.62, 0.44, 0.33)
	sky_material.sun_angle_max = 12.0
	sky_material.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.55
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.05
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.78, 0.55, 0.42)
	environment.fog_density = 0.0016
	environment.fog_aerial_perspective = 0.6
	environment.fog_sky_affect = 0.25
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_built.add_child(world_environment)
	# Soleil levant, bas à l'est (+X), un peu au nord.
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.72, 0.48)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 600.0
	_built.add_child(sun)
	sun.basis = Basis.looking_at(Vector3(-1.0, -0.13, 0.25).normalized(), Vector3.UP)


## Relief en grille, couleurs par sommet : sable au fond, roche sur les
## pentes et en altitude.
func _build_terrain(noise: FastNoiseLite) -> void:
	var columns := int(SIZE.x / STEP)
	var rows := int(SIZE.y / STEP)
	var origin := Vector3(-SIZE.x * 0.5 + 200.0, 0.0, -SIZE.y * 0.5)
	var heights := PackedFloat32Array()
	heights.resize((columns + 1) * (rows + 1))
	for r in rows + 1:
		for c in columns + 1:
			heights[r * (columns + 1) + c] = height_at(noise, origin.x + c * STEP, origin.z + r * STEP)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sand := Color(0.66, 0.52, 0.38)
	var dust := Color(0.56, 0.44, 0.33)
	var rock := Color(0.38, 0.31, 0.27)
	for r in rows + 1:
		for c in columns + 1:
			var h := heights[r * (columns + 1) + c]
			var hx := heights[r * (columns + 1) + mini(c + 1, columns)] - heights[r * (columns + 1) + maxi(c - 1, 0)]
			var hz := heights[mini(r + 1, rows) * (columns + 1) + c] - heights[maxi(r - 1, 0) * (columns + 1) + c]
			var normal := Vector3(-hx, 2.0 * STEP, -hz).normalized()
			var steep := clampf((1.0 - normal.y) * 4.0, 0.0, 1.0)
			var speckle := noise.get_noise_2d(origin.x + c * STEP * 7.0, origin.z + r * STEP * 7.0) * 0.5 + 0.5
			var color := sand.lerp(dust, speckle).lerp(rock, maxf(steep, clampf((h - 30.0) / 60.0, 0.0, 0.8)))
			tool.set_color(color)
			tool.set_normal(normal)
			tool.add_vertex(origin + Vector3(c * STEP, h, r * STEP))
	for r in rows:
		for c in columns:
			var a := r * (columns + 1) + c
			var b := a + 1
			var d := a + columns + 1
			var e := d + 1
			tool.add_index(a)
			tool.add_index(b)
			tool.add_index(d)
			tool.add_index(b)
			tool.add_index(e)
			tool.add_index(d)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	var ground := MeshInstance3D.new()
	ground.name = "Terrain"
	ground.mesh = tool.commit()
	ground.material_override = material
	_built.add_child(ground)


## Rochers et touffes dans la vallée : ils défilent sous l'appareil et
## donnent la vitesse.
func _scatter(noise: FastNoiseLite) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	var kinds: Array = [
		[SphereMesh.new(), Color(0.42, 0.35, 0.30), 900, Vector2(0.6, 2.6), 0.55],
		[SphereMesh.new(), Color(0.30, 0.33, 0.20), 1400, Vector2(0.4, 1.3), 0.7],
	]
	for kind: Array in kinds:
		var sphere := kind[0] as SphereMesh
		sphere.radial_segments = 7
		sphere.rings = 4
		var material := StandardMaterial3D.new()
		material.albedo_color = kind[1]
		material.roughness = 1.0
		sphere.material = material
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = sphere
		multimesh.instance_count = kind[2]
		for i in multimesh.instance_count:
			var x := random.randf_range(-650.0, 450.0)
			var z := random.randf_range(-VALLEY_HALF - 90.0, VALLEY_HALF + 90.0)
			var size := random.randf_range((kind[3] as Vector2).x, (kind[3] as Vector2).y)
			var shape := Basis.from_scale(Vector3(size * random.randf_range(0.8, 1.4), size * (kind[4] as float), size))
			shape = Basis(Vector3.UP, random.randf() * TAU) * shape
			multimesh.set_instance_transform(i, Transform3D(shape, Vector3(x, height_at(noise, x, z) - size * 0.15, z)))
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multimesh
		_built.add_child(instance)

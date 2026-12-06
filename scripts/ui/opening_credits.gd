@tool
class_name OpeningCredits
extends Node3D
## Générique du jeu, joué au lancement (scène principale), une fois : à
## l'aube, un Osprey file entre les immeubles d'une grande ville, au-dessus
## d'un boulevard, ralentit en basculant ses nacelles et s'immobilise au
## bout de l'avenue, face au soleil qui se lève sur le fleuve ; le titre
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
## Graine de la ville (la même à chaque lancement).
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
	_build_buildings(random)


func _build_sky() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.16, 0.30)
	sky_material.sky_horizon_color = Color(0.95, 0.58, 0.36)
	sky_material.sky_curve = 0.12
	sky_material.ground_bottom_color = Color(0.08, 0.08, 0.09)
	sky_material.ground_horizon_color = Color(0.55, 0.42, 0.36)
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
	environment.fog_light_color = Color(0.74, 0.56, 0.46)
	environment.fog_density = 0.0022
	environment.fog_aerial_perspective = 0.6
	environment.fog_sky_affect = 0.25
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_built.add_child(world_environment)
	# Soleil levant, bas à l'est (+X), dans l'axe du boulevard : la lumière
	# rasante l'enfile entre les façades.
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.72, 0.48)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 700.0
	_built.add_child(sun)
	sun.basis = Basis.looking_at(Vector3(-1.0, -0.12, 0.08).normalized(), Vector3.UP)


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
	# Fleuve : eau sombre et lisse, qui renvoie le ciel de l'aube.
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
	_instances("Trunks", _box(Color(0.25, 0.2, 0.16), 1.0), trunks)
	var crown := SphereMesh.new()
	crown.radius = 0.5
	crown.height = 1.0
	crown.radial_segments = 8
	crown.rings = 5
	crown.material = _material(Color(0.20, 0.30, 0.15), 1.0)
	_instances("Crowns", crown, crowns)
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
	# Voitures garées le long des trottoirs : caisse et habitacle.
	var bodies: Array[Transform3D] = []
	var cabins: Array[Transform3D] = []
	var colors: Array[Color] = []
	var palette: Array[Color] = [Color(0.12, 0.12, 0.13), Color(0.75, 0.75, 0.73), Color(0.45, 0.08, 0.07), Color(0.12, 0.2, 0.35), Color(0.5, 0.5, 0.52)]
	for side: float in [-1.0, 1.0]:
		x = CITY_START + random.randf_range(0.0, 20.0)
		while x < CITY_END - 10.0:
			if random.randf() < 0.75:
				var z := side * (AVENUE_HALF - 1.6)
				bodies.append(Transform3D(Basis.from_scale(Vector3(4.4, 0.8, 1.8)), Vector3(x, 0.65, z)))
				cabins.append(Transform3D(Basis.from_scale(Vector3(2.3, 0.6, 1.6)), Vector3(x - 0.2, 1.35, z)))
				var color := palette[random.randi() % palette.size()]
				colors.append(color)
				colors.append(color.darkened(0.3))
			x += random.randf_range(5.5, 9.0)
	var car_bodies := _instances("Cars", _box(Color.WHITE, 0.4, true), bodies)
	var car_cabins := _instances("Cabins", _box(Color.WHITE, 0.2, true), cabins)
	for i in bodies.size():
		car_bodies.multimesh.set_instance_color(i, colors[i * 2])
		car_cabins.multimesh.set_instance_color(i, colors[i * 2 + 1])


## Immeubles : îlots de part et d'autre du boulevard, de plus en plus
## hauts vers le centre (tours), façades à fenêtres dont certaines encore
## allumées ; édicules sur les toits ; rive d'en face en silhouettes.
func _build_buildings(random: RandomNumberGenerator) -> void:
	var boxes: Array[Transform3D] = []
	var looks: Array[Color] = []
	var roofs: Array[Transform3D] = []
	var x := CITY_START
	while x < CITY_END - 10.0:
		var width := minf(BLOCK, CITY_END - x)
		for side: float in [-1.0, 1.0]:
			var row := 0
			var z := FACADE
			while z < CITY_DEPTH:
				_fill_block(random, Rect2(x, z if side > 0.0 else -z - BLOCK, width, BLOCK), row, x, boxes, looks, roofs)
				z += BLOCK + STREET
				row += 1
		x += BLOCK + STREET
	# Rive d'en face : silhouettes basses dans la brume.
	var far := -1800.0
	while far < 1800.0:
		var size := Vector3(random.randf_range(25.0, 60.0), random.randf_range(15.0, 70.0), random.randf_range(25.0, 60.0))
		var at := Vector3(FAR_BANK + 40.0 + random.randf_range(0.0, 300.0), size.y * 0.5, far)
		boxes.append(Transform3D(Basis.from_scale(size), at))
		looks.append(Color(random.randf(), random.randf(), random.randf(), 0.1))
		far += size.z + random.randf_range(5.0, 30.0)
	var mesh := BoxMesh.new()
	mesh.material = _facade_material()
	var buildings := _instances("Buildings", mesh, boxes, true)
	for i in looks.size():
		buildings.multimesh.set_instance_custom_data(i, looks[i])
	_instances("Rooftops", _box(Color(0.30, 0.29, 0.28), 0.9), roofs)


## Un îlot `area` (rang `row` depuis le boulevard) : un à quatre immeubles.
func _fill_block(random: RandomNumberGenerator, area: Rect2, row: int, x: float, boxes: Array[Transform3D], looks: Array[Color], roofs: Array[Transform3D]) -> void:
	var split_x := random.randf() < 0.6
	var split_z := random.randf() < 0.5
	var xs: Array[Vector2] = [Vector2(area.position.x, area.size.x)]
	if split_x and area.size.x > 30.0:
		var cut := area.size.x * random.randf_range(0.35, 0.65)
		xs = [Vector2(area.position.x, cut - 2.0), Vector2(area.position.x + cut + 2.0, area.size.x - cut - 2.0)]
	var zs: Array[Vector2] = [Vector2(area.position.y, area.size.y)]
	if split_z:
		var cut := area.size.y * random.randf_range(0.4, 0.6)
		zs = [Vector2(area.position.y, cut - 2.0), Vector2(area.position.y + cut + 2.0, area.size.y - cut - 2.0)]
	# Tours vers le centre (x < -200), rangs 1 à 4 ; immeubles plus bas au
	# loin et près du fleuve.
	var center := 1.0 - clampf(absf(x + 450.0) / 600.0, 0.0, 1.0)
	for along in xs:
		for across in zs:
			var height := random.randf_range(18.0, 45.0) + center * random.randf_range(0.0, 35.0)
			if row >= 1 and row <= 4 and random.randf() < 0.18 + center * 0.3:
				height = random.randf_range(70.0, 150.0) * (0.6 + center * 0.4)
			if row > 5:
				height *= 0.7
			var size := Vector3(along.y, height, across.y)
			# Les tours sont en retrait et plus fines.
			if height > 70.0:
				size.x *= 0.8
				size.z *= 0.8
			var at := Vector3(along.x + along.y * 0.5, height * 0.5, across.x + across.y * 0.5)
			boxes.append(Transform3D(Basis.from_scale(size), at))
			looks.append(Color(random.randf(), random.randf(), random.randf(), random.randf_range(0.0, 0.08)))
			if random.randf() < 0.55:
				var roof := Vector3(size.x * random.randf_range(0.2, 0.45), random.randf_range(2.5, 5.0), size.z * random.randf_range(0.2, 0.45))
				roofs.append(Transform3D(Basis.from_scale(roof), at + Vector3(random.randf_range(-0.2, 0.2) * size.x, height * 0.5 + roof.y * 0.5, random.randf_range(-0.2, 0.2) * size.z)))


## Façades : enduit ou béton (teinte par immeuble), fenêtres en grille
## (une travée de 3 m, un étage de 3,3 m) qui reflètent le ciel ; à l'aube,
## quelques-unes (alpha de la donnée d'instance) encore éclairées.
func _facade_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform vec3 wall_light = vec3(0.70, 0.66, 0.58);
uniform vec3 wall_dark = vec3(0.30, 0.30, 0.32);
uniform vec3 brick = vec3(0.45, 0.24, 0.18);
uniform vec3 glass = vec3(0.10, 0.13, 0.17);
uniform vec3 lit = vec3(1.0, 0.78, 0.48);
varying vec3 world_pos;
varying vec3 world_normal;
varying vec4 look;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	look = INSTANCE_CUSTOM;
}

void fragment() {
	// Béton gris à enduit clair, un immeuble sur quatre en brique.
	vec3 wall = mix(wall_dark, wall_light, look.r) * mix(0.85, 1.1, look.g);
	wall = mix(wall, brick * mix(0.8, 1.15, look.g), step(0.75, look.b));
	ALBEDO = wall;
	ROUGHNESS = 0.9;
	if (abs(world_normal.y) < 0.5) {
		float u = abs(world_normal.x) > 0.5 ? world_pos.z : world_pos.x;
		vec2 cell = vec2(u / 3.0, world_pos.y / 3.3);
		vec2 f = fract(cell);
		float window = step(0.16, f.x) * step(f.x, 0.84) * step(0.28, f.y) * step(f.y, 0.86);
		window *= step(3.3, world_pos.y);
		vec2 id = floor(cell) + look.gb * 517.0;
		float on = step(1.0 - look.a, hash(id)) * window;
		ALBEDO = mix(wall, glass, window);
		ROUGHNESS = mix(0.9, 0.12, window);
		METALLIC = window * 0.5;
		EMISSION = lit * on * 1.6;
	} else {
		ALBEDO = wall * 0.6;
	}
}
"""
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

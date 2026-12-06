@tool
class_name MenuHangar
extends Node3D
## Décor 3D derrière le menu principal : un hangar de nuit, l'Osprey rampe
## ouverte, les trois opérateurs de l'équipe (leur tenue de l'écran
## Opérateurs) qui se préparent ; la caméra glisse lentement.
##
## Tout se place dans l'éditeur (scène `menu_hangar.tscn`) :
## - `Camera` et son enfant `End` : les deux bouts du travelling, parcouru
##   en `sweep_time` secondes, aller et retour, en visant `Focus` ;
## - `Aircraft` : l'Osprey (nez vers -Z, rampe vers +Z) ;
## - `Weapon` : le premier opérateur, debout, vérifie et épaule son arme ;
## - `Seated` : le deuxième, assis sur une caisse, suit le troisième des yeux ;
## - `Pacing` et son enfant `End` : le troisième fait les cent pas entre eux.
## - `Board` : tableau de mission (carte et nom de la mission survolée dans
##   le menu, `show_mission`), que l'équipe regarde ;
## - `Rack` : râtelier d'armes (devant vers +Z).
## Le hangar, les accessoires, les lumières et les figurants sont construits
## ici, ni enregistrés ni sélectionnables (sans propriétaire).

## Aller (ou retour) du travelling (s).
@export_range(5.0, 300.0, 0.5, "suffix:s") var sweep_time: float = 32.0
## Vitesse de marche du troisième opérateur, pause à chaque bout.
@export_range(0.3, 3.0, 0.05, "suffix:m/s") var pacing_speed: float = 1.3
@export_range(0.0, 10.0, 0.1, "suffix:s") var pacing_pause: float = 1.8

## Hangar : demi-largeur, fond (porte), avant, hauteur des murs, faîte.
const HALF_WIDTH := 18.0
const BACK := -18.0
const FRONT := 16.0
const WALL := 11.0
const RIDGE := 13.5
## Porte du fond : demi-largeur, hauteur.
const DOOR := Vector2(14.0, 9.5)
## Cycle du premier opérateur (s) : rechargement, repos, visée, repos.
const WEAPON_CYCLE: Array[float] = [2.0, 1.6, 3.2, 2.4]
## Caisse du deuxième : taille, recul de son bord avant derrière les pieds.
const CRATE := Vector3(0.62, 0.45, 0.5)
const CRATE_BEHIND := 0.3

## Fin de la montée à bord (`board`) : le menu peut lancer la mission.
signal boarded

## Montée à bord : durée (s), vitesse de marche (m/s), écart entre deux
## opérateurs (s).
const BOARD_TIME := 4.2
const BOARD_SPEED := 2.4
const BOARD_STAGGER := 0.45
## Vitesse du passage au garde-à-vous et retour (par s).
const ATTENTION_RATE := 2.5

## Faux : pas de montée à bord, la mission se lance aussitôt (tests, sauf
## les siens).
static var boarding_enabled: bool = true

var _built: Node3D
var _view: Camera3D
var _time: float = 0.0
## Horloge des gestes d'attente : arrêtée quand l'équipe regarde le joueur.
var _idle_time: float = 0.0
## Attention de l'équipe (0 à 1) et son but : une mission survolée ou en
## préparation dans le menu.
var _attention: float = 0.0
var _attention_goal: bool = false
## Montée à bord : temps écoulé (négatif : pas commencée), trajets.
var _boarding: float = -1.0
var _board_paths: Array = []
var _osprey: OspreyModel
## Tableau de mission : carte (matériau) et titre.
var _board: Node3D
var _board_map: StandardMaterial3D
var _board_title: Label3D

## Armes du râtelier, de gauche à droite.
const RACK_WEAPONS: Array[StringName] = [&"carbine", &"famas", &"scar_l", &"dmr", &"m249", &"pump_shotgun"]
## Figurants : modèle et support (Node3D qui porte la position).
var _figures: Array[SoldierModel] = []
var _holders: Array[Node3D] = []


func _ready() -> void:
	_build()


func _build() -> void:
	if is_instance_valid(_built):
		_built.queue_free()
	_figures.clear()
	_holders.clear()
	_built = Node3D.new()
	_built.name = "Built"
	add_child(_built)
	_build_environment()
	_build_shell()
	_build_lights()
	_build_props()
	_build_board()
	_build_rack()
	_build_aircraft()
	_build_crew()
	if not Engine.is_editor_hint():
		_view = Camera3D.new()
		_view.name = "View"
		_view.far = 200.0
		_built.add_child(_view)
		_view.make_current()
	_animate(0.0)


func _process(delta: float) -> void:
	_time += delta
	if _boarding >= 0.0:
		var was := _boarding
		_boarding += delta
		_animate_boarding(_boarding)
		if _view:
			_move_camera(_time)
		if was < BOARD_TIME and _boarding >= BOARD_TIME:
			boarded.emit()
		return
	_attention = move_toward(_attention, 1.0 if _attention_goal else 0.0, delta * ATTENTION_RATE)
	if _attention < 0.5:
		_idle_time += delta
	_animate(_idle_time)
	_look_at_player()


## Une mission survolée ou ouverte dans le menu : l'équipe s'interrompt et
## regarde le joueur (`on`), ou reprend.
func set_attention(on: bool) -> void:
	_attention_goal = on


## Mission lancée : les trois opérateurs se lèvent, prennent leur arme et
## montent par la rampe dans la soute ; `boarded` à la fin (`BOARD_TIME`).
## Sans montée à bord (`boarding_enabled`), `boarded` tout de suite.
func board() -> void:
	if _boarding >= 0.0:
		return
	if not boarding_enabled or _osprey == null or _figures.size() < 3:
		boarded.emit.call_deferred()
		return
	_boarding = 0.0
	_board_paths.clear()
	var tip := _ramp_tip()
	var floor := _osprey.to_global(Vector3(0, _osprey.floor_height, _osprey.cabin_back))
	var across := _osprey.global_basis.x.normalized()
	var aft := _osprey.global_basis.z.normalized()
	for i in _figures.size():
		var side := float(i) - 1.0
		var start := _holders[i].global_position
		var points: Array[Vector3] = [
			start,
			tip + aft * 1.4 + across * side * 0.6,
			tip + across * side * 0.25,
			floor + across * side * 0.25,
			floor - aft * (1.6 + 1.1 * i),
		]
		_board_paths.append(points)
	_animate_boarding(0.0)


## Montée à bord en cours.
func is_boarding() -> bool:
	return _boarding >= 0.0


## Bout de la rampe abaissée (monde).
func _ramp_tip() -> Vector3:
	if _osprey.ramp_pivot:
		return _osprey.ramp_pivot.to_global(Vector3(0, 0, _osprey.ramp_length()))
	return _osprey.global_position


## Opérateurs pendant la montée : lever (0,4 s, le deuxième quitte sa
## caisse), puis marche d'un bon pas le long de leur trajet, l'un après
## l'autre, arme en main.
func _animate_boarding(t: float) -> void:
	for i in _figures.size():
		var figure := _figures[i]
		var holder := _holders[i]
		var points: Array[Vector3] = _board_paths[i]
		figure.look_target = Vector3.INF
		figure.aiming = false
		figure.reload_progress = -1.0
		figure.seated = false
		figure.posture = SoldierModel.Posture.STANDING
		var walk := t - 0.4 - BOARD_STAGGER * i
		if walk <= 0.0:
			figure.move_ratio = 0.0
			continue
		var left := walk * BOARD_SPEED
		var at := points[points.size() - 1]
		var heading := Vector3.ZERO
		for k in points.size() - 1:
			var leg := points[k].distance_to(points[k + 1])
			heading = points[k + 1] - points[k]
			if left <= leg:
				at = points[k].lerp(points[k + 1], left / maxf(leg, 0.001))
				break
			left -= leg
		var flat := Vector3(heading.x, 0.0, heading.z)
		var arrived := at.is_equal_approx(points[points.size() - 1])
		holder.global_position = at
		if flat.length() > 0.01:
			holder.global_basis = Basis.looking_at(flat.normalized(), Vector3.UP)
		figure.move_ratio = 0.0 if arrived else BOARD_SPEED / 3.0


## Regard vers le joueur (la caméra) selon l'attention : le marcheur
## s'arrête et se tourne, celui qui épaulait baisse son arme.
func _look_at_player() -> void:
	if _figures.size() < 3:
		return
	if _attention <= 0.0 or _view == null:
		# Regards rendus (le deuxième suit le marcheur, `_animate_seated`).
		_figures[0].look_target = Vector3.INF
		_figures[2].look_target = Vector3.INF
		return
	var eye := _view.global_position
	for i in _figures.size():
		var figure := _figures[i]
		figure.look_target = eye
		if _attention >= 0.5:
			figure.aiming = false
			figure.reload_progress = -1.0
			figure.move_ratio = 0.0
	# Le marcheur se tourne vers la caméra, celui qui tenait son arme à
	# moitié.
	for k: int in [0, 2]:
		var holder := _holders[k]
		var to_eye := eye - holder.global_position
		to_eye.y = 0.0
		if to_eye.length() > 0.1:
			var facing := Basis.looking_at(to_eye.normalized(), Vector3.UP)
			var share := smoothstep(0.0, 1.0, _attention) * (0.55 if k == 0 else 1.0)
			holder.global_basis = holder.global_basis.orthonormalized().slerp(facing, share)


# --- Construction ------------------------------------------------------------------

func _material(color: Color, roughness: float = 0.85, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


func _box(size: Vector3, at: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	if parent == null:
		parent = _built
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance


func _drum(at: Vector3, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.29
	mesh.bottom_radius = 0.29
	mesh.height = 0.88
	mesh.radial_segments = 16
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at + Vector3(0, 0.44, 0)
	_built.add_child(instance)


func _build_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.015, 0.025, 0.05)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.30, 0.34, 0.40)
	environment.ambient_light_energy = 0.9
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.7
	environment.glow_bloom = 0.05
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.08, 0.10, 0.14)
	environment.fog_density = 0.012
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_built.add_child(world_environment)


## Sol peint, murs, porte ouverte sur la nuit, toit sur fermes.
func _build_shell() -> void:
	var concrete := _material(Color(0.36, 0.37, 0.36), 0.9)
	var paint := _glow(Color(0.85, 0.65, 0.1), 0.05)
	var wall := _material(Color(0.30, 0.33, 0.33), 0.8, 0.2)
	var steel := _material(Color(0.22, 0.23, 0.24), 0.6, 0.6)
	var depth := FRONT - BACK
	var middle := (FRONT + BACK) * 0.5
	_box(Vector3(HALF_WIDTH * 2.0, 0.2, depth), Vector3(0, -0.1, middle), concrete)
	# Marquages : bandes de l'aire de l'appareil, allée de circulation.
	for x: float in [-6.5, 6.5]:
		_box(Vector3(0.18, 0.01, depth - 2.0), Vector3(x, 0.005, middle), paint)
	_box(Vector3(13.0, 0.01, 0.18), Vector3(0, 0.005, 10.5), paint)
	# Murs : côtés, avant, fond de part et d'autre de la porte.
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.3, WALL, depth), Vector3(side * HALF_WIDTH, WALL * 0.5, middle), wall)
		var jamb := HALF_WIDTH - DOOR.x
		_box(Vector3(jamb, WALL, 0.3), Vector3(side * (DOOR.x + jamb * 0.5), WALL * 0.5, BACK), wall)
	_box(Vector3(HALF_WIDTH * 2.0, WALL - DOOR.y, 0.3), Vector3(0, (WALL + DOOR.y) * 0.5, BACK), wall)
	_box(Vector3(HALF_WIDTH * 2.0, WALL, 0.3), Vector3(0, WALL * 0.5, FRONT), wall)
	# Pignons, sous les pans du toit.
	for z: float in [BACK, FRONT]:
		var prism := PrismMesh.new()
		prism.size = Vector3(HALF_WIDTH * 2.0, RIDGE - WALL, 0.3)
		var gable := MeshInstance3D.new()
		gable.mesh = prism
		gable.material_override = wall
		gable.position = Vector3(0, (WALL + RIDGE) * 0.5, z)
		_built.add_child(gable)
	# Vantaux de la porte, repliés contre les murs.
	for side: float in [-1.0, 1.0]:
		_box(Vector3(2.2, DOOR.y, 0.25), Vector3(side * (DOOR.x - 1.1), DOOR.y * 0.5, BACK - 0.35), steel)
	# Toit : deux pans sur fermes (entrait, arbalétriers, poinçon).
	var slope := atan2(RIDGE - WALL, HALF_WIDTH)
	var rafter := sqrt(HALF_WIDTH * HALF_WIDTH + (RIDGE - WALL) * (RIDGE - WALL))
	for side: float in [-1.0, 1.0]:
		var roof := _box(Vector3(rafter, 0.15, depth), Vector3(side * HALF_WIDTH * 0.5, (WALL + RIDGE) * 0.5 + 0.2, middle), wall)
		roof.rotation.z = -side * slope
		# Dans l'éditeur, sans toit : on voit l'intérieur d'en haut.
		roof.visible = not Engine.is_editor_hint()
	var z := BACK + 3.0
	while z < FRONT:
		_box(Vector3(HALF_WIDTH * 2.0, 0.25, 0.25), Vector3(0, WALL, z), steel)
		_box(Vector3(0.2, RIDGE - WALL, 0.2), Vector3(0, (WALL + RIDGE) * 0.5, z), steel)
		for side: float in [-1.0, 1.0]:
			var beam := _box(Vector3(rafter, 0.3, 0.25), Vector3(side * HALF_WIDTH * 0.5, (WALL + RIDGE) * 0.5, z), steel)
			beam.rotation.z = -side * slope
		z += 4.0
	# Dehors : aire sombre et feux de piste dans la nuit.
	_box(Vector3(200.0, 0.2, 120.0), Vector3(0, -0.12, BACK - 60.0), _material(Color(0.05, 0.05, 0.06), 1.0))
	var blue := _glow(Color(0.25, 0.45, 1.0), 6.0)
	var amber := _glow(Color(1.0, 0.6, 0.2), 5.0)
	for k in 16:
		for side: float in [-1.0, 1.0]:
			_box(Vector3(0.25, 0.2, 0.25), Vector3(side * (10.0 + k * 0.4), 0.1, BACK - 12.0 - k * 6.0), blue if k % 4 else amber)


## Rampes de néons sous les fermes, lampe de travail sur l'équipe.
func _build_lights() -> void:
	var neon := _glow(Color(0.85, 0.92, 1.0), 5.0)
	var housing := _material(Color(0.15, 0.15, 0.16), 0.5, 0.5)
	for x: float in [-9.0, 0.0, 9.0]:
		var z := BACK + 5.0
		while z < FRONT - 2.0:
			_box(Vector3(0.35, 0.1, 2.6), Vector3(x, 9.6, z), housing)
			_box(Vector3(0.22, 0.05, 2.4), Vector3(x, 9.53, z), neon)
			z += 7.0
	for at: Vector3 in [Vector3(-9, 9.3, -6), Vector3(9, 9.3, -6), Vector3(0, 9.3, 1), Vector3(-9, 9.3, 8), Vector3(9, 9.3, 8)]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(0.78, 0.86, 1.0)
		lamp.light_energy = 1.4
		lamp.omni_range = 15.0
		lamp.omni_attenuation = 1.2
		lamp.position = at
		_built.add_child(lamp)
	# Lampe de travail sur trépied, chaude, qui éclaire l'équipe.
	var work := SpotLight3D.new()
	work.light_color = Color(1.0, 0.82, 0.6)
	work.light_energy = 8.0
	work.spot_attenuation = 0.6
	work.spot_range = 14.0
	work.spot_angle = 38.0
	work.shadow_enabled = true
	_built.add_child(work)
	var stand := Vector3(-4.6, 2.5, 10.4)
	var aim := Vector3(0.0, 0.8, 6.0)
	work.position = stand
	work.look_at(aim)
	var metal := _material(Color(0.12, 0.12, 0.12), 0.5, 0.7)
	_box(Vector3(0.05, 2.3, 0.05), Vector3(stand.x, 1.15, stand.z), metal)
	# Projecteur : sans ombre (la lumière naît dedans).
	var head := _box(Vector3(0.4, 0.3, 0.2), stand, metal)
	head.look_at_from_position(stand, aim)
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lens := _box(Vector3(0.34, 0.24, 0.02), Vector3(0, 0, -0.11), _glow(Color(1.0, 0.85, 0.6), 4.0), head)
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Lueur de la soute, par la rampe ouverte.
	var cabin := OmniLight3D.new()
	cabin.light_color = Color(1.0, 0.85, 0.65)
	cabin.light_energy = 0.9
	cabin.omni_range = 6.0
	var aircraft := get_node_or_null(^"Aircraft") as Node3D
	cabin.position = (aircraft.position if aircraft else Vector3.ZERO) + Vector3(0, 2.4, 0.5)
	_built.add_child(cabin)


## Caisses, fûts, établi, chariot d'outils.
func _build_props() -> void:
	var wood := _material(Color(0.42, 0.33, 0.22), 0.9)
	var olive := _material(Color(0.26, 0.29, 0.2), 0.8)
	var drum_green := _material(Color(0.2, 0.26, 0.18), 0.6, 0.3)
	var drum_red := _material(Color(0.45, 0.1, 0.08), 0.6, 0.3)
	var metal := _material(Color(0.25, 0.26, 0.27), 0.5, 0.6)
	for spec: Array in [
		[Vector3(1.2, 0.9, 1.0), Vector3(-6.2, 0.45, 8.6), olive, 0.1],
		[Vector3(1.2, 0.9, 1.0), Vector3(-6.0, 1.35, 8.7), olive, -0.05],
		[Vector3(1.0, 0.7, 0.8), Vector3(-4.8, 0.35, 9.2), wood, 0.3],
		[Vector3(2.0, 0.6, 0.6), Vector3(-6.4, 0.3, 6.9), olive, 0.0],
		[Vector3(1.4, 1.0, 1.1), Vector3(10.5, 0.5, 11.5), wood, 0.2],
		[Vector3(1.4, 1.0, 1.1), Vector3(11.8, 0.5, 12.2), wood, -0.3],
		[Vector3(1.4, 1.0, 1.1), Vector3(11.0, 1.5, 11.8), wood, 0.05],
		[Vector3(1.6, 0.8, 1.2), Vector3(-13.5, 0.4, -4.0), olive, 0.0],
		[Vector3(1.6, 0.8, 1.2), Vector3(-13.5, 1.2, -4.1), olive, 0.1],
	]:
		var crate := _box(spec[0], spec[1], spec[2])
		crate.rotation.y = spec[3]
	for at: Vector3 in [Vector3(13.6, 0, 4.0), Vector3(14.3, 0, 4.6), Vector3(13.9, 0, 5.4), Vector3(-14.0, 0, 11.0)]:
		_drum(at, drum_green)
	_drum(Vector3(14.6, 0, 3.4), drum_red)
	# Établi contre le mur de droite, avec une caisse d'armes ouverte.
	_box(Vector3(0.9, 0.08, 3.0), Vector3(16.8, 0.95, 9.0), wood)
	for z: float in [7.7, 10.3]:
		_box(Vector3(0.8, 0.95, 0.08), Vector3(16.8, 0.47, z), metal)
	_box(Vector3(0.5, 0.25, 1.1), Vector3(16.8, 1.12, 9.2), olive)
	# Chariot d'outils rouge près de l'appareil.
	var red := _material(Color(0.6, 0.08, 0.06), 0.5, 0.4)
	_box(Vector3(0.9, 1.0, 0.5), Vector3(5.6, 0.55, 3.2), red)
	_box(Vector3(0.94, 0.04, 0.54), Vector3(5.6, 1.07, 3.2), metal)
	# Caisse du deuxième opérateur.
	var seated := get_node_or_null(^"Seated") as Node3D
	if seated:
		var crate := _box(CRATE, Vector3.ZERO, olive)
		crate.transform = seated.transform * Transform3D(Basis(), Vector3(0, CRATE.y * 0.5, CRATE_BEHIND + CRATE.z * 0.5))


## Tableau blanc sur pieds : carte de la mission, son nom, notes et
## photos aimantées, plumier.
func _build_board() -> void:
	var place := get_node_or_null(^"Board") as Node3D
	_board = Node3D.new()
	_board.name = "Board"
	_built.add_child(_board)
	_board.transform = place.transform if place else Transform3D(Basis(Vector3.UP, -0.74), Vector3(2.6, 0, 2.6))
	var metal := _material(Color(0.62, 0.64, 0.66), 0.4, 0.7)
	var white := _material(Color(0.9, 0.9, 0.88), 0.35)
	var dark := _material(Color(0.12, 0.12, 0.13), 0.7)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.05, 1.95, 0.05), Vector3(side * 0.92, 0.98, 0), metal, _board)
		_box(Vector3(0.06, 0.04, 0.62), Vector3(side * 0.92, 0.04, 0), metal, _board)
		for z: float in [-0.29, 0.29]:
			_box(Vector3(0.07, 0.07, 0.07), Vector3(side * 0.92, 0.035, z), dark, _board)
	_box(Vector3(1.86, 1.16, 0.05), Vector3(0, 1.45, 0), metal, _board)
	_box(Vector3(1.78, 1.08, 0.02), Vector3(0, 1.45, 0.025), white, _board)
	# Carte (vue du dessus de la mission) à gauche.
	var map := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.04, 0.8)
	map.mesh = quad
	_board_map = _material(Color.WHITE, 0.6)
	_board_map.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	map.material_override = _board_map
	map.position = Vector3(-0.3, 1.4, 0.037)
	_board.add_child(map)
	# Itinéraire au feutre rouge sur la carte, cible entourée.
	var red := _material(Color(0.75, 0.08, 0.06), 0.6)
	for step: Array in [[Vector3(-0.66, 1.15, 0.039), 0.5, 0.0], [Vector3(-0.42, 1.25, 0.039), 0.3, 0.9], [Vector3(-0.2, 1.42, 0.039), 0.3, 0.5]]:
		var stroke := _box(Vector3(0.18, 0.012, 0.004), step[0], red, _board)
		stroke.rotation.z = step[2]
	for k in 8:
		var angle := TAU * k / 8.0
		var mark := _box(Vector3(0.05, 0.01, 0.004), Vector3(-0.1 + cos(angle) * 0.07, 1.5 + sin(angle) * 0.07, 0.039), red, _board)
		mark.rotation.z = angle + PI * 0.5
	# Photos et notes aimantées à droite.
	var photo := _material(Color(0.32, 0.34, 0.3), 0.7)
	var paper := _material(Color(0.95, 0.93, 0.8), 0.8)
	var magnet := _material(Color(0.1, 0.3, 0.7), 0.4)
	for spec: Array in [[Vector3(0.43, 1.7, 0.04), photo, Vector2(0.2, 0.15)], [Vector3(0.69, 1.68, 0.04), photo, Vector2(0.2, 0.15)],
			[Vector3(0.45, 1.36, 0.04), paper, Vector2(0.24, 0.3)], [Vector3(0.72, 1.3, 0.04), paper, Vector2(0.2, 0.24)]]:
		_box(Vector3(spec[2].x, spec[2].y, 0.004), spec[0], spec[1], _board)
		_box(Vector3(0.025, 0.025, 0.012), spec[0] + Vector3(0, spec[2].y * 0.5 - 0.02, 0.006), magnet, _board)
	for k in 4:
		_box(Vector3(0.16 - k * 0.02, 0.008, 0.002), Vector3(0.45, 1.44 - k * 0.04, 0.043), dark, _board)
	# Plumier et feutres.
	_box(Vector3(1.3, 0.03, 0.08), Vector3(0, 0.89, 0.06), metal, _board)
	for k in 3:
		var pen := _box(Vector3(0.12, 0.018, 0.018), Vector3(-0.3 + k * 0.18, 0.915, 0.07), [red, dark, magnet][k], _board)
		pen.rotation.y = 0.1 * k
	# Baladeuse fixée en haut du tableau, qui l'éclaire.
	_box(Vector3(0.05, 0.3, 0.05), Vector3(0, 2.15, 0.0), metal, _board)
	_box(Vector3(0.22, 0.08, 0.14), Vector3(0, 2.3, 0.12), dark, _board)
	var lamp := SpotLight3D.new()
	lamp.light_color = Color(1.0, 0.92, 0.78)
	lamp.light_energy = 3.0
	lamp.spot_range = 3.5
	lamp.spot_angle = 50.0
	lamp.position = Vector3(0, 2.28, 0.5)
	lamp.rotation.x = -1.2
	_board.add_child(lamp)
	_board_title = Label3D.new()
	_board_title.pixel_size = 0.0022
	_board_title.font_size = 48
	_board_title.outline_size = 0
	_board_title.modulate = Color(0.1, 0.12, 0.2)
	_board_title.position = Vector3(0, 1.9, 0.04)
	_board_title.width = 1600.0
	_board_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_board.add_child(_board_title)
	if not Engine.is_editor_hint():
		var level := LevelCatalog.find(Settings.last_level())
		if level.is_empty() and not LevelCatalog.levels().is_empty():
			level = LevelCatalog.levels()[0]
		show_mission(level)


## Affiche sur le tableau la mission `level` (entrée de `LevelCatalog`) :
## sa vue du dessus (ou un quadrillage si elle n'a pas encore été jouée)
## et son nom.
func show_mission(level: Dictionary) -> void:
	if _board_map == null or level.is_empty():
		return
	var texture := LevelPreview.load_texture(LevelCatalog.key_of(level))
	_board_map.albedo_texture = texture if texture else _blank_map()
	_board_title.text = "OPÉRATION « %s »" % String(level.get("title", "")).to_upper()


## Carte sans aperçu : papier quadrillé.
static func _blank_map() -> Texture2D:
	var image := Image.create(128, 100, false, Image.FORMAT_RGB8)
	image.fill(Color(0.82, 0.8, 0.66))
	for x in range(0, 128, 16):
		for y in 100:
			image.set_pixel(x, y, Color(0.6, 0.62, 0.55))
	for y in range(0, 100, 16):
		for x in 128:
			image.set_pixel(x, y, Color(0.6, 0.62, 0.55))
	return ImageTexture.create_from_image(image)


## Râtelier : socle à encoches, montants, barre de maintien, armes
## debout (canon en haut) ; étagère avec deux pistolets et des boîtes de
## munitions.
func _build_rack() -> void:
	var place := get_node_or_null(^"Rack") as Node3D
	var rack := Node3D.new()
	rack.name = "Rack"
	_built.add_child(rack)
	rack.transform = place.transform if place else Transform3D(Basis(Vector3.UP, 0.95), Vector3(-4.6, 0, 5.2))
	var steel := _material(Color(0.2, 0.22, 0.2), 0.55, 0.5)
	var rubber := _material(Color(0.06, 0.06, 0.06), 0.9)
	var olive := _material(Color(0.26, 0.29, 0.2), 0.8)
	var width := 0.26 * RACK_WEAPONS.size() + 0.2
	_box(Vector3(width, 0.1, 0.42), Vector3(0, 0.05, 0), steel, rack)
	_box(Vector3(width - 0.06, 0.03, 0.3), Vector3(0, 0.115, 0.02), rubber, rack)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.05, 1.55, 0.05), Vector3(side * width * 0.5, 0.78, -0.16), steel, rack)
	_box(Vector3(width, 0.05, 0.05), Vector3(0, 1.05, -0.16), steel, rack)
	# Barre de maintien à l'avant, au-dessus des carcasses.
	_box(Vector3(width, 0.03, 0.03), Vector3(0, 0.8, 0.16), steel, rack)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.03, 0.8, 0.03), Vector3(side * width * 0.5, 0.4, 0.16), steel, rack)
	# Étagère du haut.
	_box(Vector3(width, 0.04, 0.34), Vector3(0, 1.55, -0.02), steel, rack)
	for k in RACK_WEAPONS.size():
		var weapon := SoldierModel.weapon_prop(RACK_WEAPONS[k])
		# Debout : canon (-Z) vers le haut, dessus (+Y) vers l'avant, crosse
		# posée dans l'encoche du socle.
		weapon.basis = Basis(Vector3.RIGHT, PI * 0.5)
		var butt := _weapon_extent(weapon).end.z
		weapon.position = Vector3(-width * 0.5 + 0.23 + k * 0.26, 0.13 + butt, 0.0)
		rack.add_child(weapon)
	for k in 2:
		var pistol := SoldierModel.weapon_prop([&"hk45", &"pistol"][k])
		pistol.basis = Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.FORWARD, PI * 0.5)
		pistol.position = Vector3(-width * 0.5 + 0.35 + k * 0.4, 1.6, 0.0)
		rack.add_child(pistol)
	for k in 3:
		_box(Vector3(0.28, 0.16, 0.18), Vector3(width * 0.5 - 0.25 - k * 0.32, 1.65, -0.04), olive, rack)
	# Réglette au néon sous l'étagère, qui éclaire les armes.
	_box(Vector3(width - 0.3, 0.03, 0.05), Vector3(0, 1.5, 0.1), _glow(Color(0.85, 0.95, 1.0), 2.0), rack)
	var tube := OmniLight3D.new()
	tube.light_color = Color(0.85, 0.95, 1.0)
	tube.light_energy = 1.2
	tube.omni_range = 2.2
	tube.position = Vector3(0, 1.4, 0.45)
	rack.add_child(tube)


## Encombrement d'une arme (`SoldierModel.weapon_prop`) dans son propre
## repère.
static func _weapon_extent(weapon: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var stack: Array = [[weapon, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var node := item[0] as Node3D
		for child in node.get_children():
			var part := child as Node3D
			if part == null:
				continue
			var frame: Transform3D = item[1] * part.transform
			var mesh := part as MeshInstance3D
			if mesh and mesh.mesh:
				var piece := frame * mesh.mesh.get_aabb()
				box = piece if first else box.merge(piece)
				first = false
			stack.append([part, frame])
	return box


func _build_aircraft() -> void:
	var place := get_node_or_null(^"Aircraft") as Node3D
	var model := OspreyModel.new()
	model.name = "Osprey"
	_built.add_child(model)
	_osprey = model
	model.reset_flight(90.0)
	model.set_gear(true)
	model.rotor_speed = 0.0
	model.set_lights(false)
	var holder := Node3D.new()
	_built.add_child(holder)
	holder.transform = place.transform if place else Transform3D.IDENTITY
	model.reparent(holder, false)
	if model.ramp_pivot:
		model.ramp_pivot.rotation.x = model.ramp_open_angle
		model.ramp_pivot.scale.z = 1.0
		model.call(&"_pose_doors", 0.0)


## Trois opérateurs : profils de l'équipe en jeu, figurants nus dans
## l'éditeur.
func _build_crew() -> void:
	var profiles: Array[OperatorProfile] = []
	if not Engine.is_editor_hint():
		var roster := OperatorRoster.current()
		for i in 3:
			profiles.append(roster.profile(i + 1))
	for i in 3:
		var holder := Node3D.new()
		holder.name = "Operator%d" % (i + 1)
		_built.add_child(holder)
		var figure := SoldierModel.new()
		figure.silent = true
		holder.add_child(figure)
		if i < profiles.size() and profiles[i]:
			figure.outfit = profiles[i]
		_figures.append(figure)
		_holders.append(holder)


# --- Animation ---------------------------------------------------------------------

func _animate(t: float) -> void:
	if _figures.size() < 3:
		return
	_animate_weapon(t)
	_animate_pacing(t)
	_animate_seated()
	if _view:
		_move_camera(t)


## Premier opérateur : recharge, repos, épaule, repos.
func _animate_weapon(t: float) -> void:
	var post := get_node_or_null(^"Weapon") as Node3D
	var figure := _figures[0]
	_holders[0].transform = post.transform if post else Transform3D.IDENTITY
	var total := 0.0
	for span in WEAPON_CYCLE:
		total += span
	var at := fmod(t, total)
	figure.reload_progress = at / WEAPON_CYCLE[0] if at < WEAPON_CYCLE[0] else -1.0
	var aim_from := WEAPON_CYCLE[0] + WEAPON_CYCLE[1]
	figure.aiming = at >= aim_from and at < aim_from + WEAPON_CYCLE[2]


## Troisième : marche de `Pacing` à son enfant `End`, demi-tour, retour.
func _animate_pacing(t: float) -> void:
	var post := get_node_or_null(^"Pacing") as Node3D
	var figure := _figures[2]
	var holder := _holders[2]
	if post == null:
		return
	var end := post.get_node_or_null(^"End") as Node3D
	var a := post.position
	var b := post.transform * (end.position if end else Vector3(0, 0, -3))
	var walk := a.distance_to(b) / pacing_speed
	var leg := walk + pacing_pause
	var at := fmod(t, leg * 2.0)
	var going := at < leg
	var local := at if going else at - leg
	var from := a if going else b
	var to := b if going else a
	var heading := (to - from).normalized()
	if local < walk:
		holder.position = from.lerp(to, local / walk)
		holder.basis = Basis.looking_at(heading, Vector3.UP)
		figure.move_ratio = pacing_speed / 3.0
	else:
		# Pause : il se tourne vers le tableau, le regarde, puis fait
		# demi-tour.
		holder.position = to
		var pause := (local - walk) / maxf(pacing_pause, 0.01)
		var turn := smoothstep(0.55, 1.0, pause)
		var back := Basis.looking_at(heading, Vector3.UP).slerp(Basis.looking_at(-heading, Vector3.UP), turn)
		var board := board_focus()
		figure.look_target = Vector3.INF
		if board != Vector3.INF and is_inside_tree():
			var to_board := board - holder.global_position
			to_board.y = 0.0
			if to_board.length() > 0.1:
				var study := Basis.looking_at(to_board.normalized(), Vector3.UP)
				var share := smoothstep(0.0, 0.25, pause) * (1.0 - smoothstep(0.55, 0.8, pause))
				back = back.slerp(holder.get_parent_node_3d().global_basis.inverse() * study, share)
				figure.look_target = board if share > 0.3 else Vector3.INF
		holder.basis = back
		figure.move_ratio = 0.0


## Point du tableau que l'équipe regarde (la carte), monde.
func board_focus() -> Vector3:
	if _board == null or not _board.is_inside_tree():
		return Vector3.INF
	return _board.to_global(Vector3(-0.25, 1.45, 0.0))


## Deuxième : assis, il étudie le tableau et suit de temps en temps le
## troisième des yeux.
func _animate_seated() -> void:
	var post := get_node_or_null(^"Seated") as Node3D
	var figure := _figures[1]
	_holders[1].transform = post.transform if post else Transform3D.IDENTITY
	figure.posture = SoldierModel.Posture.CROUCHED
	figure.seated = true
	if is_inside_tree():
		var board := board_focus()
		var at_walker := board == Vector3.INF or fmod(_idle_time, 9.0) > 6.0
		figure.look_target = _holders[2].global_position + Vector3(0, 1.6, 0) if at_walker else board


## Travelling aller-retour de `Camera` à `End`, en visant `Focus` ; le
## décalage horizontal de `Camera` (`h_offset`) pousse le sujet à droite,
## hors du menu.
func _move_camera(t: float) -> void:
	var start := get_node_or_null(^"Camera") as Camera3D
	if start == null:
		return
	var end := start.get_node_or_null(^"End") as Node3D
	var phase := fmod(t / sweep_time, 2.0)
	var blend := smoothstep(0.0, 1.0, phase if phase < 1.0 else 2.0 - phase)
	var place := start.global_transform
	if end:
		place = place.interpolate_with(end.global_transform, blend)
	var focus := get_node_or_null(^"Focus") as Node3D
	if focus and place.origin.distance_to(focus.global_position) > 0.01:
		place = place.looking_at(focus.global_position, Vector3.UP)
	_view.global_transform = place
	_view.fov = start.fov
	_view.h_offset = start.h_offset
	_view.v_offset = start.v_offset

@tool
class_name Water
extends Node3D
## Eau : nappe rectangulaire de `depth` m de fond (rivière, bassin, bord de
## mer). Le sol reste où il est : la surface est dessinée au ras du sol, et
## ce qui entre dans l'eau s'y enfonce (le modèle descend).
##
## - Gué (`depth` jusqu'à `FORD_DEPTH`) : tout le monde passe, à pied comme
##   en véhicule, au ralenti (`WADE_SPEED`, `VEHICLE_SPEED`) et à grand
##   bruit (`WADE_NOISE`, `WADE_RUN_NOISE`).
## - Eau profonde (au-delà) : retirée de la navigation, donc infranchissable
##   à pied et en véhicule. Elle a sa propre zone de navigation (`Swim`,
##   couche `NAV_LAYER`), raccordée aux berges, que seuls les nageurs
##   empruntent (`Commando.can_swim`) : ils nagent où ils veulent, allongés,
##   la tête hors de l'eau (`SWIM_SINK`), lentement (`SWIM_SPEED`, ou
##   `FIN_SPEED` avec des palmes) et sans pouvoir tirer ; en ressortant, ils
##   mettent `SHORE_TIME` s à ressortir leur arme. En tenue de nageur, ils
##   plongent (`Commando.toggle_underwater`) : sous la surface, les gardes ne les
##   voient plus, le temps d'une réserve d'air (`DIVE_AIR_TIME`).
##
## Houle (`swell`, m) : la surface ondule en longues vagues (pleine mer) ;
## seul le dessin bouge, pas la nage ni la navigation.
##
## Repère : centrée sur l'origine, au sol ; `size` en x et z.

const GROUP := &"waters"
## Fond le plus grand d'un gué (m).
const FORD_DEPTH := 0.8
## Surface au-dessus du sol (m) ; berge de boue autour (m).
const SURFACE := 0.03
const BANK := 0.5
## Gué : part de la vitesse gardée à pied, et bruit des pas dans l'eau
## (rayon en m, au pas et en courant ; intervalle en s).
const WADE_SPEED := 0.55
const WADE_NOISE := 6.0
const WADE_RUN_NOISE := 10.0
const WADE_NOISE_INTERVAL := 0.6
## Gué : part de la vitesse gardée par un véhicule, et enfoncement le plus
## grand de sa caisse (m).
const VEHICLE_SPEED := 0.45
const VEHICLE_SINK := 0.45
## Couche de navigation de l'eau profonde, réservée aux nageurs.
const NAV_LAYER := 0b10
## Nage en surface : enfoncement du modèle allongé (m ; la tête, les
## épaules et le dos affleurent), vitesse (m/s).
const SWIM_SINK := 0.3
const SWIM_SPEED := 1.3
## Avec des palmes (tenue de nageur).
const FIN_SPEED := 2.0
## Plongée (tenue de nageur, recycleur) : enfoncement du modèle (m, sous
## la surface), vitesse (m/s), durée d'une réserve d'air pleine et temps
## pour la refaire en surface ou à terre (s).
const DIVE_SINK := 1.1
const DIVE_SPEED := 1.5
const DIVE_AIR_TIME := 45.0
const AIR_RECOVERY_TIME := 15.0
## Apnée (sans recycleur) : durée d'une plongée (s), vitesse (m/s).
const APNEA_AIR_TIME := 14.0
const APNEA_SPEED := 1.0
## Sortie de l'eau : temps pour ôter ses palmes et sortir l'arme du sac
## étanche (s), part de la vitesse gardée pendant ce temps.
const SHORE_TIME := 3.0
const SHORE_SPEED := 0.5
## Temps (s) pendant lequel un opérateur sorti de l'eau ruisselle et laisse
## des traces mouillées (`WetTracks`).
const DRIP_TIME := 12.0
## La zone de nage déborde de l'eau de la marge laissée par la navigation
## à pied (rayon d'un homme), pour se raccorder à la berge.
const SHORE := 0.5
## Coques et autres masses posées dans l'eau profonde que les nageurs
## contournent : nœuds de ce groupe, avec `swim_footprint()` (contour au
## ras de l'eau, monde, (x, z)). La zone de nage est alors découpée.
const SWIM_BLOCKERS := &"swim_blockers"
## Pleine mer sans berge : attente (images de physique) avant de prendre la
## hauteur d'une autre zone de nage.
const OPEN_SEA_WAIT := 120
## Hauteur (m) autour du sol de la nappe où l'on est encore dans l'eau.
const REACH := 1.5
const FORD_COLOR := Color(0.2, 0.36, 0.38, 0.72)
const DEEP_COLOR := Color(0.07, 0.16, 0.24, 0.92)
const MUD_COLOR := Color(0.3, 0.24, 0.16)

## Emprise (x, z) et fond (m).
@export var size := Vector2(12.0, 30.0):
	set(value):
		size = Vector2(maxf(value.x, 0.5), maxf(value.y, 0.5))
		_queue_rebuild()
@export_range(0.05, 10.0, 0.05, "or_greater", "suffix:m") var depth: float = 0.4:
	set(value):
		depth = maxf(value, 0.05)
		_queue_rebuild()
## Houle : hauteur des longues vagues (m) ; 0 : surface plate.
@export_range(0.0, 1.0, 0.01, "suffix:m") var swell: float = 0.0:
	set(value):
		swell = value
		_queue_rebuild()
## Pas de la houle (m entre deux sommets de vertex) : la surface est
## subdivisée d'autant.
const SWELL_STEP := 3.0

var _rebuild_queued: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	_build()
	if not Engine.is_editor_hint():
		WetTracks.ensure(self)


## Réglage changé dans l'éditeur (inspecteur, annulation) : reconstruit.
func _queue_rebuild() -> void:
	if not is_node_ready() or _rebuild_queued:
		return
	_rebuild_queued = true
	_rebuild.call_deferred()


func _rebuild() -> void:
	_rebuild_queued = false
	for child in get_children():
		if child.owner == null:
			remove_child(child)
			child.queue_free()
	_build()
	update_gizmos()


## Vrai si l'eau est trop profonde pour un gué.
func is_deep() -> bool:
	return depth > FORD_DEPTH


## Vrai si `point` (monde) est dans la nappe.
func contains(point: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var local := to_local(point)
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.y * 0.5 and absf(local.y) <= REACH


## Nappe qui contient `point`, ou null ; la plus profonde si plusieurs se
## recouvrent (un gué posé en travers d'une rivière compte comme un gué :
## voir `ford_at`).
static func at(tree: SceneTree, point: Vector3) -> Water:
	var best: Water = null
	for node in tree.get_nodes_in_group(GROUP):
		var water := node as Water
		if water and water.contains(point) and (best == null or water.depth > best.depth):
			best = water
	return best


## Vrai si `point` est sous un ouvrage posé sur l'eau (piste flottante,
## navire au mouillage, pétrolier : `SWIM_BLOCKERS`).
static func under_blocker(tree: SceneTree, point: Vector3) -> bool:
	var flat := Vector2(point.x, point.z)
	for node in tree.get_nodes_in_group(SWIM_BLOCKERS):
		if node.has_method(&"swim_footprint") and Geometry2D.is_point_in_polygon(flat, node.call(&"swim_footprint")):
			return true
	return false


## Fond du gué où se trouve `point` (m) ; 0 hors de l'eau ou en eau
## profonde.
static func ford_at(tree: SceneTree, point: Vector3) -> float:
	var water := at(tree, point)
	return water.depth if water and not water.is_deep() else 0.0


func _build() -> void:
	var bank := MeshInstance3D.new()
	bank.name = "Bank"
	var bank_mesh := PlaneMesh.new()
	bank_mesh.size = size + Vector2.ONE * BANK
	bank.mesh = bank_mesh
	var mud := StandardMaterial3D.new()
	mud.albedo_color = MUD_COLOR
	mud.roughness = 1.0
	bank.material_override = mud
	bank.position.y = 0.01
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bank)
	var surface := MeshInstance3D.new()
	surface.name = "Surface"
	var plane := PlaneMesh.new()
	plane.size = size
	if swell > 0.0:
		plane.subdivide_width = mini(int(size.x / SWELL_STEP), 200)
		plane.subdivide_depth = mini(int(size.y / SWELL_STEP), 200)
	surface.mesh = plane
	surface.material_override = _surface_material()
	# Houle : la surface monte d'autant, pour que le creux des vagues reste
	# au-dessus du fond.
	surface.position.y = SURFACE + swell
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	if is_deep():
		_build_obstacle()
		if not Engine.is_editor_hint():
			_build_swim_region()


## Surface : couleur selon le fond, rides qui passent.
func _surface_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode blend_mix, cull_back;
uniform vec4 tint : source_color;
uniform float swell = 0.0;
varying vec3 world;
varying float crest;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = sin(world.x * 0.11 + world.z * 0.05 + TIME * 0.55);
	float b = sin(world.z * 0.17 - world.x * 0.04 + TIME * 0.8);
	crest = 0.6 * a + 0.4 * b;
	VERTEX.y += swell * crest;
	if (swell > 0.0) {
		float dx = swell * (0.6 * cos(world.x * 0.11 + world.z * 0.05 + TIME * 0.55) * 0.11 - 0.4 * cos(world.z * 0.17 - world.x * 0.04 + TIME * 0.8) * 0.04);
		float dz = swell * (0.6 * cos(world.x * 0.11 + world.z * 0.05 + TIME * 0.55) * 0.05 + 0.4 * cos(world.z * 0.17 - world.x * 0.04 + TIME * 0.8) * 0.17);
		NORMAL = normalize(vec3(-dx, 1.0, -dz));
	}
}
void fragment() {
	float ripple = sin(world.x * 1.3 + world.z * 0.4 + TIME * 0.9) + 0.6 * sin(world.z * 2.1 - world.x * 0.7 - TIME * 0.7) + 0.4 * sin((world.x - world.z) * 3.3 + TIME * 1.3);
	ALBEDO = tint.rgb + vec3(0.012) * ripple + vec3(0.05) * smoothstep(0.75, 1.0, crest) * step(0.001, swell);
	ALPHA = tint.a;
	ROUGHNESS = 0.06;
	METALLIC = 0.3;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	var share := clampf((depth - 0.2) / 1.5, 0.0, 1.0)
	material.set_shader_parameter(&"tint", FORD_COLOR.lerp(DEEP_COLOR, share))
	material.set_shader_parameter(&"swell", swell)
	return material


## Eau profonde : découpée dans le maillage de navigation.
func _build_obstacle() -> void:
	var obstacle := NavigationObstacle3D.new()
	obstacle.name = "Deep"
	obstacle.avoidance_enabled = false
	obstacle.affect_navigation_mesh = true
	# Sans `carve` : la marge du rayon de chaque unité (homme, véhicule) est
	# gardée autour de l'eau.
	obstacle.carve_navigation_mesh = false
	obstacle.height = 2.0
	add_child(obstacle)
	# Contour dans le repère du monde : l'obstacle ne suit que la position.
	obstacle.top_level = true
	obstacle.global_transform = Transform3D(Basis.IDENTITY, global_position + Vector3.DOWN * 0.5)
	var corners := PackedVector3Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(global_basis * Vector3(corner.x * size.x * 0.5, 0.0, corner.y * size.y * 0.5))
	obstacle.vertices = corners


## Hauteur d'une zone de nage déjà faite (une autre nappe), ou INF.
func _other_swim_height() -> float:
	for node in get_tree().get_nodes_in_group(GROUP):
		var water := node as Water
		if water == null or water == self:
			continue
		var swim := water.get_node_or_null(^"Swim") as NavigationRegion3D
		if swim and swim.navigation_mesh and swim.navigation_mesh.vertices.size() > 0:
			return swim.navigation_mesh.vertices[0].y
	return INF


## Contours (monde, (x, z)) des masses posées dans la zone `corners`.
func _swim_blockers(corners: PackedVector3Array) -> Array[PackedVector2Array]:
	var area := Rect2(Vector2(corners[0].x, corners[0].z), Vector2.ZERO)
	for corner in corners:
		area = area.expand(Vector2(corner.x, corner.z))
	var found: Array[PackedVector2Array] = []
	for node in get_tree().get_nodes_in_group(SWIM_BLOCKERS):
		if not node.has_method(&"swim_footprint"):
			continue
		var outline: PackedVector2Array = node.call(&"swim_footprint")
		var bounds := Rect2(outline[0], Vector2.ZERO)
		for point in outline:
			bounds = bounds.expand(point)
		if area.intersects(bounds):
			found.append(outline)
	return found


## Zone de nage découpée autour des masses : cuisson d'un plan à la
## hauteur `height`, les contours en obstacles projetés.
func _bake_around(mesh: NavigationMesh, map: RID, corners: PackedVector3Array, height: float, blockers: Array[PackedVector2Array]) -> void:
	mesh.cell_size = NavigationServer3D.map_get_cell_size(map)
	mesh.cell_height = NavigationServer3D.map_get_cell_height(map)
	mesh.agent_radius = 0.0
	mesh.agent_max_climb = 0.0
	mesh.region_min_size = 0.0
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	var source := NavigationMeshSourceGeometryData3D.new()
	var plane := PackedVector3Array([corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]])
	for i in plane.size():
		plane[i].y = height
	source.add_faces(plane, Transform3D.IDENTITY)
	for outline in blockers:
		var points := PackedVector3Array()
		for point in outline:
			points.append(Vector3(point.x, 0.0, point.y))
		source.add_projected_obstruction(points, height - 2.0, 4.0, true)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	# La cuisson pose le plan au-dessus de ses voxels : ramené à la hauteur
	# de la berge, pour que pieds d'échelles et bords s'y raccordent.
	var vertices := mesh.vertices
	for i in vertices.size():
		vertices[i].y = height
	mesh.vertices = vertices


## Zone de nage : un rectangle à la surface, sur la couche des nageurs. Il
## n'est créé qu'une fois la navigation de la carte prête, à la hauteur du
## maillage de la berge, pour que leurs bords se raccordent.
func _build_swim_region() -> void:
	var map := get_world_3d().navigation_map
	var reach := size * 0.5 + Vector2.ONE * (SHORE + 0.3)
	var probes: Array[Vector3] = []
	for side: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		probes.append(global_position + global_basis * Vector3(side.x * reach.x, 0.0, side.y * reach.y))
	var height := INF
	var ready_frames := 0
	for attempt in 900:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if NavigationServer3D.map_get_iteration_id(map) == 0:
			continue
		ready_frames += 1
		# Pleine mer, aucune berge à portée : à la hauteur des autres zones.
		if ready_frames > OPEN_SEA_WAIT:
			height = _other_swim_height()
			if height != INF:
				break
		for probe in probes:
			var shore := NavigationServer3D.map_get_closest_point(map, probe)
			# Une berge au ras de l'eau, pas un pont qui la surplombe.
			if Vector2(shore.x - probe.x, shore.z - probe.z).length() < 0.6 and absf(shore.y - global_position.y) < REACH:
				height = shore.y
				break
		if height != INF:
			break
	if height == INF or has_node(^"Swim"):
		return
	var region := NavigationRegion3D.new()
	region.name = "Swim"
	region.navigation_layers = NAV_LAYER
	var half := size * 0.5 + Vector2.ONE * SHORE
	var mesh := NavigationMesh.new()
	var corners := PackedVector3Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		# Sommets dans le repère du monde, à la hauteur de la berge.
		var at := global_position + global_basis * Vector3(corner.x * half.x, 0.0, corner.y * half.y)
		corners.append(Vector3(at.x, height, at.z))
	var blockers := _swim_blockers(corners)
	if blockers.is_empty():
		mesh.vertices = corners
		mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	else:
		_bake_around(mesh, map, corners, height, blockers)
	region.navigation_mesh = mesh
	region.top_level = true
	add_child(region)
	region.global_transform = Transform3D.IDENTITY

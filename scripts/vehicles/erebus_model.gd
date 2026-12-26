@tool
class_name ErebusModel
extends FacetModel
## Erebus : remorqueur spatial (d'après le Nostromo du film « Alien »)
## construit en code, en facettes : long cou en caisson terminé par une face avant
## plate (arête centrale en bec longée de tuyaux, sondes aux coins
## inférieurs), corps qui s'élargit vers l'arrière jusqu'au
## bloc moteur massif (trois grandes tuyères), bosse sur le dos portant le
## poste de commandement et les modules de vie de l'équipage (quartiers,
## dôme d'observation, réservoirs, radiateurs), coque grise couverte de
## structures, posé sur quatre jambes. Deux longs propulseurs latéraux
## pivotent sur leurs bras (`thrust`, 0 à l'horizontale pour la croisière,
## 1 dressés, tuyère vers le sol, pour décoller et se poser) ; `burn`
## allume leurs flammes. Repère : nez vers -X, haut
## +Y, tribord -Z ; posé, les pieds au sol (Y = 0). Cotes du film divisées par deux : 122 m de long,
## 82 m de large à l'arrière, 113 m aux propulseurs.
##
## Intérieur (`_build_interior`), plancher bas à `DECK` : poste de pilotage
## dans le caisson avant, coursive le long du cou (ordinateur central,
## infirmerie, centre de commandement, cuisine et salle de repos
## communes), soute à véhicules (quatre Stingray
## sur le monte-charge ventral `Lift`, passerelles, pont roulant), salle des
## machines au fond, machineries le long des flancs de la soute ; pont
## haut au-dessus de la soute (armurerie, salle de conférence,
## douze chambres individuelles avec salle d'eau) ; passerelle du poste de commandement. Deux
## ascenseurs relient les ponts. `cut_height` coupe la coque (et
## l'intérieur) au-dessus d'une hauteur pour voir dedans.

## Sections de la coque : [x, demi-largeur, bas, haut, chanfrein haut,
## chanfrein bas] (m), du museau au bloc moteur.
const HULL := [
	[-62.0, 10.0, 8.5, 18.0, 2.0, 2.0],
	[-58.0, 11.0, 7.5, 19.5, 2.5, 2.0],
	[-46.0, 11.0, 7.5, 20.0, 2.5, 2.0],
	[-34.0, 11.5, 7.5, 20.5, 3.0, 2.0],
	[-24.0, 12.0, 8.0, 21.0, 3.0, 2.5],
	[-8.0, 18.0, 7.5, 23.5, 4.0, 3.0],
	[10.0, 28.0, 7.0, 26.5, 5.0, 3.0],
	[28.0, 36.0, 7.0, 30.5, 6.0, 4.0],
	[46.0, 40.0, 7.5, 33.5, 7.0, 4.0],
	[57.0, 41.0, 8.0, 34.0, 7.0, 4.0],
	[61.0, 39.0, 9.0, 32.5, 6.0, 4.0],
]
## Grandes tuyères arrière : z du centre ; hauteur, rayon à la sortie.
const ENGINES := [-23.0, 0.0, 23.0]
const ENGINE_Y := 19.0
const ENGINE_RADIUS := 8.0
## Jambes : (x, z) du pied ; hauteur du ventre au-dessus.
const LEGS := [Vector2(-32.0, 11.0), Vector2(-32.0, -11.0), Vector2(36.0, 27.0), Vector2(36.0, -27.0)]
const GREY := Color(0.24, 0.25, 0.26)
const LIGHT := Color(0.4, 0.405, 0.4)
const DARK := Color(0.09, 0.095, 0.1)
const RUST := Color(0.42, 0.33, 0.24)

## Propulseurs latéraux : pivot (x, hauteur, écart à l'axe) ; longueur
## devant et derrière le pivot (tuyère comprise), rayon.
const POD_PIVOT := Vector3(30.0, 32.0, 49.0)
const POD_FRONT := 44.0
const POD_REAR := 28.0
const POD_RADIUS := 7.5

## Orientation des propulseurs : 0 horizontaux (croisière), 1 dressés,
## tuyère vers le sol (décollage, atterrissage).
@export_range(0.0, 1.0) var thrust: float = 0.0:
	set(value):
		thrust = clampf(value, 0.0, 1.0)
		_pose_pods()
## Régime des réacteurs (0 à 1) : flammes des propulseurs, et des trois
## tuyères arrière quand les propulseurs sont couchés (croisière).
@export_range(0.0, 1.0) var burn: float = 0.0:
	set(value):
		burn = clampf(value, 0.0, 1.0)
		_pose_flames()

## Ponts (m) : plancher bas, plancher haut (au-dessus de la soute),
## plancher de la passerelle du poste de commandement.
const DECK := 9.0
const UPPER := 21.6
## Chambres individuelles du pont haut : nombre de chaque côté, largeur.
const CABINS_PER_SIDE := 6
const CABIN_WIDTH := 5.0
const BRIDGE := 40.4
## Soute : x de début et de fin, demi-largeur, plafond ; monte-charge
## ventral (x de début et de fin, demi-largeur) et son dessus abaissé, au
## ras du sol (le plateau s'enfonce dans le sol : on y entre de plain-pied).
const HOLD := Vector4(4.0, 46.0, 17.0, 21.0)
const LIFT := Vector3(8.0, 42.0, 14.0)
const LIFT_LOW := 0.06
## Places des quatre Stingray sur le monte-charge, deux rangées de deux
## (repère du vaisseau, nez vers l'avant ; un Stingray fait 14,6 m de long
## et 12 m de large).
const STINGRAY_BAYS: Array[Vector3] = [
	Vector3(15.0, DECK, 7.2), Vector3(15.0, DECK, -7.2),
	Vector3(33.3, DECK, 7.2), Vector3(33.3, DECK, -7.2),
]

## Postes de mitrailleuse lourde : [nom, point d'appui, haut de la
## tourelle, direction de tir au repos]. Dessus (deux sur le caisson avant,
## un sur la bosse arrière), flancs (sur des balcons en saillie, deux par
## côté) et dessous (tourelles suspendues sous le cou et sous l'arrière).
const GUN_MOUNTS := [
	[&"TopFrontL", Vector3(-38.0, 20.3, 6.0), Vector3.UP, Vector3.LEFT],
	[&"TopFrontR", Vector3(-38.0, 20.3, -6.0), Vector3.UP, Vector3.LEFT],
	[&"TopRear", Vector3(46.0, 38.8, 0.0), Vector3.UP, Vector3.RIGHT],
	[&"SideFrontL", Vector3(-28.0, 14.6, 15.6), Vector3.UP, Vector3.BACK],
	[&"SideFrontR", Vector3(-28.0, 14.6, -15.6), Vector3.UP, Vector3.FORWARD],
	[&"SideRearL", Vector3(12.0, 15.0, 33.6), Vector3.UP, Vector3.BACK],
	[&"SideRearR", Vector3(12.0, 15.0, -33.6), Vector3.UP, Vector3.FORWARD],
	[&"BellyFront", Vector3(-40.0, 7.5, 0.0), Vector3.DOWN, Vector3.LEFT],
	[&"BellyRear", Vector3(50.0, 7.6, 0.0), Vector3.DOWN, Vector3.RIGHT],
]

## Monte-charge : 0 en haut (plancher de la soute), 1 au sol.
@export_range(0.0, 1.0) var lift_down: float = 0.0:
	set(value):
		lift_down = clampf(value, 0.0, 1.0)
		_pose_lift()
## Hauteur de coupe (repère du vaisseau) : tout ce qui est au-dessus est
## caché, pour voir l'intérieur ; infini : pas de coupe.
@export var cut_height: float = INF:
	set(value):
		cut_height = value
		_apply_cut()

var _rng := RandomNumberGenerator.new()
var _pods: Array[Node3D] = []
var _lift: Node3D
## Tourelles des postes de mitrailleuse, par nom (`GUN_MOUNTS`) : pivot
## d'axe vertical (haut de la tourelle), bouche vers -Z.
var gun_turrets: Dictionary = {}
var _cut_materials: Array[ShaderMaterial] = []
## Flammes : des propulseurs (dans leur pivot), des tuyères arrière.
## Nom peint sur les flancs (textes).
var _labels: Array[Node3D] = []
## Bras des propulseurs (maillages fixes).
var _pod_arms: Array[Node3D] = []
var _pod_flames: Array[Node3D] = []
var _main_flames: Array[Node3D] = []


func _ready() -> void:
	_build()


func _build() -> void:
	for child in get_children():
		if child.has_meta(&"built"):
			remove_child(child)
			child.queue_free()
	_materials = {
		&"hull": _plain(GREY, 0.75, 0.25),
		&"light": _plain(LIGHT, 0.7, 0.2),
		&"dark": _plain(DARK, 0.85, 0.3),
		&"rust": _plain(RUST, 0.9, 0.1),
		&"steel": _plain(Color(0.6, 0.6, 0.62), 0.4, 0.7),
		&"yellow": _plain(Color(0.85, 0.66, 0.12), 0.6, 0.1),
		&"window": _glow(Color(1.0, 0.82, 0.5)),
		&"engine": _glow(Color(0.55, 0.75, 1.0)),
		&"red": _glow(Color(1.0, 0.1, 0.05)),
		&"green": _glow(Color(0.1, 1.0, 0.2)),
		&"floor": _plain(Color(0.2, 0.21, 0.22), 0.9, 0.4),
		&"wall": _plain(Color(0.7, 0.69, 0.64), 0.8, 0.05),
		&"panel": _plain(Color(0.46, 0.46, 0.43), 0.75, 0.1),
		&"lamp": _glow(Color(0.95, 0.95, 0.85)),
		&"screen": _glow(Color(0.35, 1.0, 0.5)),
		&"amber": _glow(Color(1.0, 0.6, 0.15)),
		&"cryo": _glow(Color(0.6, 0.85, 1.0)),
		&"view": _glow(Color(0.12, 0.2, 0.32)),
		&"plate": _plain(GREY.lightened(0.08), 0.7, 0.25),
		&"plate_dark": _plain(GREY.darkened(0.25), 0.8, 0.3),
		&"grime": _plain(Color(0.12, 0.11, 0.1), 1.0, 0.0),
	}
	_cut_materials.clear()
	_rng.seed = 1979
	_build_hull()
	_build_nose()
	_build_engines()
	_build_spine()
	_build_command()
	_build_habitat()
	_build_greebles()
	_build_gun_bases()
	_build_plating()
	_build_belly()
	_build_engine_details()
	_build_thrusters()
	_build_conduits()
	_build_sensors()
	_build_legs()
	_build_lights()
	var mesh := _commit("Hull")
	mesh.set_meta(&"built", true)
	_make_cuttable(mesh)
	_labels.clear()
	_paint_name()
	_build_interior()
	var inside := _commit("Interior")
	inside.set_meta(&"built", true)
	_make_cuttable(inside)
	_build_lift()
	_build_room_lights()
	gun_turrets.clear()
	for mount: Array in GUN_MOUNTS:
		_build_turret(mount)
	_pods.clear()
	_pod_arms.clear()
	_pod_flames.clear()
	_main_flames.clear()
	for side: float in [-1.0, 1.0]:
		_build_pod(side)
	for z: float in ENGINES:
		var flame := _flame(self, Vector3(69.0, ENGINE_Y, z), ENGINE_RADIUS * 0.6)
		flame.set_meta(&"built", true)
		_main_flames.append(flame)
	_pose_pods()
	_pose_flames()


## Bascule des propulseurs : rotation autour de l'axe des bras, la tuyère
## (arrière) descend vers le sol.
func _pose_pods() -> void:
	for pod in _pods:
		pod.rotation.z = -PI * 0.5 * smoothstep(0.0, 1.0, thrust)


## Flammes selon `burn` ; les tuyères arrière ne poussent qu'en croisière.
## Le cœur des tuyères (matériau `engine`) brille avec le régime.
func _pose_flames() -> void:
	var main := burn * (1.0 - smoothstep(0.2, 0.7, thrust))
	for flame in _pod_flames:
		flame.visible = burn > 0.05
		flame.scale = Vector3(lerpf(0.3, 1.0, burn), 1.0, 1.0)
	for flame in _main_flames:
		flame.visible = main > 0.05
		flame.scale = Vector3(lerpf(0.3, 1.0, main), 1.0, 1.0)
	if _materials.has(&"engine"):
		(_materials[&"engine"] as StandardMaterial3D).emission_energy_multiplier = lerpf(2.5, 9.0, burn)


## Flamme additive d'axe +X, large à la tuyère : un cœur clair dans une
## gaine bleutée ; sa longueur est l'échelle en X du nœud rendu.
func _flame(parent: Node3D, at: Vector3, radius: float) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Flame"
	holder.position = at
	holder.visible = false
	parent.add_child(holder)
	for layer: Array in [[1.0, radius * 5.0, Color(0.45, 0.65, 1.0, 0.5)], [0.55, radius * 3.0, Color(0.85, 0.92, 1.0, 0.7)]]:
		var cone := CylinderMesh.new()
		cone.top_radius = radius * float(layer[0])
		cone.bottom_radius = radius * 0.1
		cone.height = float(layer[1])
		cone.radial_segments = 20
		cone.rings = 1
		cone.cap_top = false
		cone.cap_bottom = false
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = layer[2]
		var mesh := MeshInstance3D.new()
		mesh.mesh = cone
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Haut du cône (large) à la tuyère, pointe vers +X.
		mesh.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(float(layer[1]) * 0.5, 0.0, 0.0))
		holder.add_child(mesh)
	return holder


## Monte-charge : descend de la soute au sol.
func _pose_lift() -> void:
	if _lift:
		_lift.position.y = -(DECK - LIFT_LOW) * smoothstep(0.0, 1.0, lift_down)
	_apply_cut()


## Rangées d'une suite de sections (`HULL`…), décalées de `offset`.
static func _rings(rows: Array, offset: Vector3 = Vector3.ZERO) -> Array[PackedVector3Array]:
	var rings: Array[PackedVector3Array] = []
	for row: Array in rows:
		rings.append(FacetModel.ring(Vector3(row[0], 0.0, 0.0) + offset, Vector3.BACK, Vector3.UP, row[1], row[2], row[3], row[4], row[5]))
	return rings


## Section de la coque interpolée à `x` : [demi-largeur, bas, haut].
static func section(x: float) -> Vector3:
	for i in HULL.size() - 1:
		var a: Array = HULL[i]
		var b: Array = HULL[i + 1]
		if x <= b[0]:
			var t := clampf(inverse_lerp(a[0], b[0], x), 0.0, 1.0)
			return Vector3(lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t))
	var last: Array = HULL[HULL.size() - 1]
	return Vector3(last[1], last[2], last[3])


## Chanfreins de la coque interpolés à `x` : (haut, bas).
static func chamfers(x: float) -> Vector2:
	for i in HULL.size() - 1:
		var a: Array = HULL[i]
		var b: Array = HULL[i + 1]
		if x <= b[0]:
			var t := clampf(inverse_lerp(a[0], b[0], x), 0.0, 1.0)
			return Vector2(lerpf(a[4], b[4], t), lerpf(a[5], b[5], t))
	var last: Array = HULL[HULL.size() - 1]
	return Vector2(last[4], last[5])


func _build_hull() -> void:
	# Dessus clair, flancs gris, ventre sombre ; une bande de plaques
	# rouillées sur le bas des flancs du corps.
	_loft(_rings(HULL), func(s: int, i: int) -> StringName:
		if i == 7:
			return &"light"
		if i == 3:
			return &"dark"
		if (i == 2 or i == 4) and s >= 5:
			return &"rust"
		return &"hull")
	# Ventre du caisson avant : plaque sombre.
	_box(&"dark", Vector3(-50.0, 7.3, 0.0), Vector3(16.0, 0.8, 14.0))
	# Plaques en relief sur les flancs du cou et du corps.
	for side: float in [-1.0, 1.0]:
		for x: float in [-44.0, -30.0, -16.0, 0.0, 16.0, 32.0, 48.0]:
			var sec := section(x)
			_box(&"light" if int(x) % 32 == 0 else &"hull", Vector3(x, (sec.y + sec.z) * 0.5, side * (sec.x + 0.4)), Vector3(9.0, (sec.z - sec.y) * 0.45, 0.8))
			_box(&"dark", Vector3(x + 5.5, (sec.y + sec.z) * 0.5, side * (sec.x + 0.2)), Vector3(1.2, (sec.z - sec.y) * 0.6, 0.5))


## Face avant (caisson plat du cou) : arête centrale en bec qui déborde
## et redescend sur la face, tuyaux coudés le long de l'arête, fourreaux
## aux deux coins inférieurs d'où sortent de longues sondes, petite
## parabole sur le côté, fentes vitrées du poste de pilotage.
func _build_nose() -> void:
	_loft(_rings([
		[-64.5, 1.2, 16.5, 18.6, 0.4, 0.0],
		[-60.0, 3.2, 17.5, 21.8, 1.2, 0.0],
		[-48.0, 4.2, 18.5, 22.8, 1.5, 0.0],
		[-32.0, 3.6, 19.5, 22.6, 1.2, 0.0],
		[-20.0, 1.8, 20.0, 21.6, 0.6, 0.0],
	]), func(_s: int, i: int) -> StringName:
		return &"light" if i == 7 else &"hull")
	# Bec qui redescend sur la face avant.
	_loft(_rings([
		[-64.8, 1.0, 11.0, 17.0, 0.5, 0.5],
		[-62.0, 2.0, 11.5, 17.5, 0.6, 0.5],
	]), func(_s: int, i: int) -> StringName:
		return &"dark" if i == 7 else &"hull")
	for k in 6:
		_box(&"dark", Vector3(-56.0 + k * 5.0, 22.3 + k * 0.05, 0.0), Vector3(0.6, 1.2, 6.0))
	# Tuyaux coudés à tribord de l'arête : ils montent de la face avant,
	# courent sur le caisson et plongent dans le corps.
	for k in 2:
		var z := -5.6 - k * 1.5
		var r := 0.75 - k * 0.15
		var path: Array[Vector3] = [
			Vector3(-62.2, 15.0, z), Vector3(-61.0, 19.6, z), Vector3(-56.0, 20.4, z),
			Vector3(-44.0, 20.6, z - 0.6), Vector3(-36.0, 21.2, z + 1.4), Vector3(-26.0, 21.6, z + 1.6),
		]
		for i in path.size() - 1:
			_cylinder(&"steel", path[i], path[i + 1], r, 8)
			_cylinder(&"dark", path[i + 1] - Vector3(0.3, 0.0, 0.0), path[i + 1] + Vector3(0.3, 0.0, 0.0), r * 1.4, 8)
	# Fourreaux des coins inférieurs et leurs sondes.
	for side: float in [-1.0, 1.0]:
		var at := Vector3(-60.0, 10.8, side * 7.6)
		_cylinder(&"hull", at, at - Vector3(5.0, 0.0, 0.0), 2.6, 12)
		_cylinder(&"dark", at - Vector3(1.0, 0.0, 0.0), at - Vector3(2.0, 0.0, 0.0), 2.9, 12)
		_cylinder(&"steel", at - Vector3(5.0, 0.0, 0.0), at - Vector3(6.5, 0.0, 0.0), 1.4, 10)
		_cylinder(&"steel", at - Vector3(6.5, 0.0, 0.0), at - Vector3(18.0 if side > 0.0 else 14.0, 0.0, 0.0), 0.35, 6)
		_cylinder(&"dark", at - Vector3(9.0, 0.0, 0.0), at - Vector3(9.6, 0.0, 0.0), 0.7, 8)
		# Caissons plats de part et d'autre du bec, sur la face.
		_box(&"hull", Vector3(-62.3, 14.5, side * 5.5), Vector3(0.8, 3.0, 4.0))
		# Fentes vitrées du poste de pilotage, en haut de la face.
		_box(&"window", Vector3(-62.45, 17.0, side * 4.6), Vector3(0.1, 0.6, 3.6))
	# Petite parabole et antennes sur le côté bâbord du caisson.
	_cylinder(&"steel", Vector3(-52.0, 19.5, 9.5), Vector3(-52.0, 21.5, 10.5), 0.3, 6)
	_cylinder(&"light", Vector3(-52.0, 21.5, 10.5), Vector3(-52.0, 21.8, 11.2), 1.8, 12)
	_cylinder(&"steel", Vector3(-44.0, 20.0, 8.0), Vector3(-44.0, 25.0, 8.0), 0.2, 6)
	# Plaques en relief et trappes sur le dessus du caisson.
	for x: float in [-58.0, -50.0, -42.0, -36.0]:
		for side: float in [-1.0, 1.0]:
			_box(&"hull" if int(x) % 4 == 0 else &"light", Vector3(x, 20.1, side * 7.0), Vector3(5.0, 0.4, 3.0))
	_box(&"yellow", Vector3(-40.0, 20.4, 6.5), Vector3(2.0, 0.15, 2.0))


## Bloc moteur : trois grandes tuyères évasées dans la face arrière, cœur
## lumineux, petites tuyères de manœuvre autour.
func _build_engines() -> void:
	for z: float in ENGINES:
		var center := Vector3(61.0, ENGINE_Y, z)
		_bell(center, ENGINE_RADIUS * 0.7, ENGINE_RADIUS, 8.0)
		_cylinder(&"dark", center + Vector3(-1.0, 0.0, 0.0), center + Vector3(0.5, 0.0, 0.0), ENGINE_RADIUS * 0.72, 14)
		_cylinder(&"engine", center + Vector3(0.6, 0.0, 0.0), center + Vector3(0.9, 0.0, 0.0), ENGINE_RADIUS * 0.4, 14)
	for z: float in [-36.0, 36.0]:
		for y: float in [12.0, 27.0]:
			_cylinder(&"steel", Vector3(60.0, y, z), Vector3(63.5, y, z), 1.8, 8)
	# Cadre du bloc moteur autour des tuyères.
	_box(&"dark", Vector3(61.5, 30.0, 0.0), Vector3(2.0, 2.0, 72.0))
	_box(&"dark", Vector3(61.5, 9.5, 0.0), Vector3(2.0, 2.0, 72.0))


## Tuyère évasée d'axe +X : rayon `r0` à la gorge, `r1` à la sortie.
func _bell(throat: Vector3, r0: float, r1: float, length: float) -> void:
	var rings: Array[PackedVector3Array] = []
	for k in 4:
		var t := k / 3.0
		var radius := lerpf(r0, r1, t * t)
		var ring := PackedVector3Array()
		for i in 16:
			var angle := TAU * i / 16.0
			ring.append(throat + Vector3(length * t, sin(angle) * radius, cos(angle) * radius))
		rings.append(ring)
	# Ouverte aux deux bouts : on voit le fond sombre et le cœur lumineux.
	var axis_mid := throat + Vector3(length * 0.5, 0.0, 0.0)
	for k in rings.size() - 1:
		for i in 16:
			var j := (i + 1) % 16
			var inside := Vector3(rings[k][i].x, axis_mid.y, axis_mid.z)
			_quad(&"steel", rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i], inside)


## Propulseur latéral `side` (+1 bâbord) sur son pivot : bras fixe depuis
## le flanc, moyeu, puis la nacelle (repère du pivot : axe +X vers la
## tuyère) qui tourne avec lui ; prise d'air sombre à l'avant, tuyère
## évasée et cœur lumineux à l'arrière, feu de position (rouge bâbord, vert
## tribord) au bout.
func _build_pod(side: float) -> void:
	var at := Vector3(POD_PIVOT.x, POD_PIVOT.y, side * POD_PIVOT.z)
	# Bras et moyeu, dans la coque.
	var root := section(POD_PIVOT.x).x * 0.75
	_box(&"hull", Vector3(at.x, at.y - 1.0, side * (root + POD_PIVOT.z - POD_RADIUS) * 0.5), Vector3(9.0, 5.0, POD_PIVOT.z - POD_RADIUS - root + 1.0))
	_box(&"dark", Vector3(at.x, at.y + 1.6, side * (root + POD_PIVOT.z - POD_RADIUS) * 0.5), Vector3(6.0, 0.4, POD_PIVOT.z - POD_RADIUS - root))
	_cylinder(&"steel", at - Vector3(0.0, 0.0, side * (POD_RADIUS + 1.6)), at - Vector3(0.0, 0.0, side * (POD_RADIUS - 0.5)), 3.4, 12)
	var arm := _commit("PodArm")
	arm.set_meta(&"built", true)
	_pod_arms.append(arm)
	var pivot := Node3D.new()
	pivot.name = "PodL" if side > 0.0 else "PodR"
	pivot.position = at
	pivot.set_meta(&"built", true)
	add_child(pivot)
	_pods.append(pivot)
	var r := POD_RADIUS
	_loft(_rings([
		[-POD_FRONT, r * 0.6, -r * 0.6, r * 0.6, 1.5, 1.5],
		[-POD_FRONT + 6.0, r * 0.95, -r * 0.95, r * 0.95, 3.0, 3.0],
		[-10.0, r, -r, r, 3.0, 3.0],
		[POD_REAR - 12.0, r, -r, r, 3.0, 3.0],
		[POD_REAR - 6.0, r * 0.8, -r * 0.8, r * 0.8, 2.5, 2.5],
	]), func(_s: int, i: int) -> StringName:
		if i == 7:
			return &"light"
		if i == 3:
			return &"dark"
		return &"hull")
	# Prise d'air, bagues, caissons et plaques le long de la nacelle.
	_box(&"dark", Vector3(-POD_FRONT - 0.1, 0.0, 0.0), Vector3(0.4, r * 0.9, r * 0.9))
	for x: float in [-POD_FRONT + 6.0, -10.0, POD_REAR - 12.0]:
		_box(&"dark", Vector3(x, 0.0, 0.0), Vector3(1.0, r * 2.1, r * 2.1))
	for x: float in [-34.0, -26.0, -18.0, -2.0, 6.0]:
		_box(&"light" if int(x) % 16 == 0 else &"hull", Vector3(x, r * 0.3, side * (r + 0.3)), Vector3(6.0, r * 0.9, 0.6))
		_box(&"hull", Vector3(x + 2.0, r + 0.3, _rng.randf_range(-2.0, 2.0)), Vector3(4.0, 0.8, 2.5))
	_cylinder(&"dark", Vector3(-38.0, r * 0.55, side * (r * 0.75)), Vector3(10.0, r * 0.55, side * (r * 0.75)), 0.5, 6)
	# Grille de l'entrée d'air (barreaux croisés, cônes au fond) et
	# lèvre ; membrures et conduites le long du dessous ; bagues de la
	# tuyère.
	var lip := -POD_FRONT - 0.3
	for i in 4:
		for j in 4:
			var cell := Vector3(0.0, -r * 0.3 + i * r * 0.2, -r * 0.3 + j * r * 0.2)
			_cylinder(&"plate_dark", cell + Vector3(-POD_FRONT - 0.1, 0.0, 0.0), cell + Vector3(lip - 0.4, 0.0, 0.0), 0.5, 4)
	for k in 5:
		var t := -r * 0.4 + k * r * 0.2
		_box(&"steel", Vector3(lip - 0.6, t, 0.0), Vector3(0.3, 0.2, r * 0.85))
		_box(&"steel", Vector3(lip - 0.6, 0.0, t), Vector3(0.3, r * 0.85, 0.2))
	# Cadre de l'entrée d'air.
	for t: float in [-1.0, 1.0]:
		_box(&"plate", Vector3(lip - 0.4, t * r * 0.5, 0.0), Vector3(1.2, 0.7, r * 1.1))
		_box(&"plate", Vector3(lip - 0.4, 0.0, t * r * 0.5), Vector3(1.2, r * 1.1, 0.7))
	for x in range(int(-POD_FRONT) + 10, int(POD_REAR) - 12, 4):
		_box(&"plate_dark", Vector3(x, -r - 0.15, 0.0), Vector3(0.8, 0.4, r * 1.2))
		_box(&"plate", Vector3(x + 2.0, 0.0, -side * (r + 0.1)), Vector3(3.6, r * 1.1, 0.25))
	for k in 2:
		_cylinder(&"dark", Vector3(-POD_FRONT + 8.0, -r * 0.8, (k - 0.5) * 3.0), Vector3(POD_REAR - 9.0, -r * 0.8, (k - 0.5) * 3.0), 0.35, 6)
	_bell(Vector3(POD_REAR - 6.0, 0.0, 0.0), r * 0.55, r * 0.85, 6.0)
	for k in 3:
		_cylinder(&"dark", Vector3(POD_REAR - 6.0 + k * 2.0, 0.0, 0.0), Vector3(POD_REAR - 5.6 + k * 2.0, 0.0, 0.0), r * (0.6 + k * 0.08), 16)
	_cylinder(&"engine", Vector3(POD_REAR - 5.6, 0.0, 0.0), Vector3(POD_REAR - 5.0, 0.0, 0.0), r * 0.5, 14)
	_box(&"red" if side > 0.0 else &"green", Vector3(-POD_FRONT + 3.0, r * 0.95, side * r * 0.6), Vector3(1.0, 1.0, 1.0))
	var mesh := _commit("Pod", pivot)
	mesh.set_meta(&"built", true)
	_pod_flames.append(_flame(pivot, Vector3(POD_REAR, 0.0, 0.0), r * 0.7))


## Dos : longue bosse au-dessus du corps, tour d'antennes et paraboles,
## conduites le long de l'échine.
func _build_spine() -> void:
	_loft(_rings([
		[-20.0, 4.0, 21.0, 23.5, 1.0, 0.0],
		[0.0, 8.0, 24.5, 28.0, 2.0, 0.0],
		[30.0, 12.0, 30.0, 37.0, 3.0, 0.0],
		[52.0, 13.0, 33.5, 39.5, 3.0, 0.0],
		[58.0, 11.0, 33.5, 37.5, 2.5, 0.0],
	]), func(_s: int, i: int) -> StringName:
		return &"light" if i == 7 else &"hull")
	# Tour d'antennes : fût, plateformes, mât et parabole.
	var tower := Vector3(54.0, 38.5, -7.0)
	_box(&"hull", tower + Vector3(0.0, 6.0, 0.0), Vector3(4.0, 12.0, 4.0))
	for y: float in [4.0, 9.0]:
		_box(&"dark", tower + Vector3(0.0, y, 0.0), Vector3(6.5, 0.6, 6.5))
	_cylinder(&"steel", tower + Vector3(0.0, 12.0, 0.0), tower + Vector3(0.0, 22.0, 0.0), 0.35, 6)
	_cylinder(&"steel", tower + Vector3(0.0, 17.0, 0.0), tower + Vector3(0.0, 17.0, 3.5), 0.2, 6)
	_cylinder(&"light", tower + Vector3(-1.0, 13.5, -4.0), tower + Vector3(-0.2, 14.5, -4.0), 3.0, 12)
	# Petites antennes et parabole sur l'arrière du dos.
	_cylinder(&"light", Vector3(56.0, 38.5, 7.0), Vector3(56.5, 40.0, 7.0), 2.2, 12)
	for x: float in [10.0, 20.0, 46.0]:
		_cylinder(&"steel", Vector3(x, 33.0 if x > 30.0 else 27.5, -4.0), Vector3(x, (33.0 if x > 30.0 else 27.5) + 5.0, -4.0), 0.2, 6)
	# Conduites le long de l'échine.
	for z: float in [-3.0, 3.0]:
		_cylinder(&"dark", Vector3(-28.0, 22.2, z), Vector3(0.0, 23.5, z), 0.6, 6)


## Poste de commandement sur la bosse : socle, pont inférieur, passerelle
## vitrée tout autour sous une visière débordante, mâts et projecteurs.
func _build_command() -> void:
	var x0 := 16.0
	var x1 := 36.0
	_box(&"hull", Vector3((x0 + x1) * 0.5, 36.0, 0.0), Vector3(x1 - x0, 8.0, 16.0))
	_box(&"dark", Vector3((x0 + x1) * 0.5, 40.2, 0.0), Vector3(x1 - x0 - 2.0, 0.4, 14.0))
	# Passerelle : plus large, vitres en bandeau sur les quatre faces.
	var bridge := Vector3((x0 + x1) * 0.5 - 2.0, 43.0, 0.0)
	_loft(_rings([
		[x0 - 4.0, 7.0, 40.4, 45.5, 1.5, 1.2],
		[x0 - 1.0, 10.0, 40.4, 46.0, 1.5, 1.5],
		[x1 - 3.0, 10.0, 40.4, 46.0, 1.5, 1.5],
		[x1, 8.0, 40.4, 45.5, 1.5, 1.2],
	]), func(_s: int, i: int) -> StringName:
		return &"light" if i == 7 else &"hull")
	for side: float in [-1.0, 1.0]:
		_box(&"window", Vector3(bridge.x, 43.2, side * 10.05), Vector3(x1 - x0 - 2.0, 1.4, 0.1))
		_quad(&"window", Vector3(x0 - 4.05, 42.6, side * 0.5), Vector3(x0 - 4.05, 44.0, side * 0.5), Vector3(x0 - 1.05, 44.0, side * 9.4), Vector3(x0 - 1.05, 42.6, side * 9.4), bridge)
	_box(&"window", Vector3(x0 - 4.05, 43.3, 0.0), Vector3(0.1, 1.4, 6.0))
	_box(&"window", Vector3(x1 + 0.05, 43.3, 0.0), Vector3(0.1, 1.4, 10.0))
	# Visière débordante et toit encombré.
	_box(&"dark", Vector3(bridge.x, 46.3, 0.0), Vector3(x1 - x0 + 8.0, 0.6, 22.0))
	_box(&"hull", Vector3(bridge.x + 4.0, 47.5, 0.0), Vector3(10.0, 1.8, 8.0))
	_box(&"dark", Vector3(bridge.x - 6.0, 47.0, 4.0), Vector3(3.0, 1.2, 3.0))
	_cylinder(&"steel", Vector3(bridge.x + 6.0, 48.4, -2.0), Vector3(bridge.x + 6.0, 56.0, -2.0), 0.3, 6)
	_cylinder(&"steel", Vector3(bridge.x + 2.0, 48.4, 2.5), Vector3(bridge.x + 2.0, 53.0, 2.5), 0.25, 6)
	_cylinder(&"light", Vector3(bridge.x - 2.0, 48.4, -3.5), Vector3(bridge.x - 1.6, 49.4, -3.5), 1.8, 12)
	# Escalier de service vers le dos (palier, volée en marches).
	for k in 6:
		_box(&"steel", Vector3(x1 + 1.0 + k * 0.9, 39.5 - k * 0.9, -6.0), Vector3(0.9, 0.25, 2.0))


## Infrastructure de vie de l'équipage, sur le dos : deux longs modules de
## quartiers (hublots éclairés) de part et d'autre de la bosse, reliés au
## poste par des coursives ; dôme d'observation sur l'avant de la bosse ;
## réservoirs (eau, oxygène), radiateurs et sas à l'arrière.
func _build_habitat() -> void:
	for side: float in [-1.0, 1.0]:
		var z := side * 15.5
		var a := Vector3(-8.0, section(-8.0).z + 2.8, z)
		var b := Vector3(28.0, section(28.0).z + 2.8, z)
		_cylinder(&"light", a, b, 3.0, 10)
		_cylinder(&"dark", a - Vector3(1.5, 0.0, 0.0), a, 2.2, 10)
		for t in 9:
			var at := a.lerp(b, (t + 0.5) / 9.0)
			_box(&"window", at + Vector3(0.0, 0.6, side * 3.0), Vector3(1.4, 0.7, 0.1))
			_box(&"dark", at + Vector3(1.9, 0.0, 0.0), Vector3(0.5, 6.3, 6.3))
		# Second module plus court, en contrebas sur le flanc du dos.
		var c := Vector3(0.0, section(0.0).z + 1.6, side * 21.0)
		var d := Vector3(22.0, section(22.0).z + 1.6, side * 23.0)
		_cylinder(&"hull", c, d, 2.2, 8)
		for t in 6:
			_box(&"window", c.lerp(d, (t + 0.5) / 6.0) + Vector3(0.0, 0.4, side * 2.2), Vector3(1.2, 0.6, 0.1))
		# Coursives vers le poste de commandement et entre modules.
		_box(&"hull", Vector3(20.0, b.y - 0.5, side * 11.5), Vector3(3.0, 2.6, 8.0))
		_box(&"hull", Vector3(8.0, section(8.0).z + 2.0, side * 18.5), Vector3(2.4, 2.2, 4.0))
		# Réservoirs verticaux et radiateurs à l'arrière.
		for k in 3:
			var tank := Vector3(42.0 + k * 4.6, section(42.0 + k * 4.6).z - 0.5, side * 20.0)
			_cylinder(&"light" if k == 1 else &"steel", tank, tank + Vector3(0.0, 6.0, 0.0), 2.0, 10)
			_cylinder(&"dark", tank + Vector3(0.0, 6.0, 0.0), tank + Vector3(0.0, 6.6, 0.0), 1.2, 8)
		for k in 5:
			var fin := Vector3(40.0 + k * 3.2, section(40.0).z + 2.5, side * 28.0)
			_box(&"dark", fin, Vector3(0.3, 5.0, 8.0))
		_box(&"hull", Vector3(48.0, section(40.0).z + 0.2, side * 28.0), Vector3(16.0, 0.6, 9.0))
		# Sas d'accès sur le flanc du dos, avec son liseré jaune.
		_box(&"hull", Vector3(-2.0, section(-2.0).z + 1.2, side * 9.5), Vector3(4.0, 3.0, 3.0))
		_box(&"yellow", Vector3(-2.0, section(-2.0).z + 2.8, side * 9.5), Vector3(4.2, 0.3, 3.2))
	# Dôme d'observation (mess de l'équipage) sur l'avant de la bosse.
	var dome := Vector3(-12.0, 24.5, 0.0)
	_cylinder(&"hull", dome, dome + Vector3(0.0, 1.5, 0.0), 6.0, 16)
	_cylinder(&"window", dome + Vector3(0.0, 1.5, 0.0), dome + Vector3(0.0, 2.7, 0.0), 5.6, 16)
	_cylinder(&"light", dome + Vector3(0.0, 2.7, 0.0), dome + Vector3(0.0, 3.6, 0.0), 4.8, 16)
	_cylinder(&"light", dome + Vector3(0.0, 3.6, 0.0), dome + Vector3(0.0, 4.2, 0.0), 3.4, 16)


## Structures en relief (« greebles ») sur le dos et les flancs : caissons,
## tuyaux, plaques, tirés d'une graine fixe.
func _build_greebles() -> void:
	var keys: Array[StringName] = [&"hull", &"light", &"dark", &"hull", &"dark"]
	# Dos : rangées longitudinales (pas de 3 m), longs caissons bas.
	for k in 160:
		var x := snappedf(_rng.randf_range(-54.0, 58.0), 3.0)
		var sec := section(x)
		var z := snappedf(_rng.randf_range(-sec.x * 0.7, sec.x * 0.7), 2.5)
		var size := Vector3(_rng.randf_range(2.0, 7.0), _rng.randf_range(0.3, 1.2), _rng.randf_range(1.0, 2.4))
		var key := keys[_rng.randi() % keys.size()]
		# Sur le dos de la coque (sous la bosse, au bord de celle-ci).
		_box(key, Vector3(x, sec.z - 0.2 + size.y * 0.5, z), size)
	# Flancs : plaques alignées sur trois ponts.
	for k in 150:
		var x := snappedf(_rng.randf_range(-50.0, 58.0), 2.0)
		var sec := section(x)
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		var y := lerpf(sec.y + 3.0, sec.z - 3.0, (_rng.randi() % 3) / 2.0)
		var size := Vector3(_rng.randf_range(1.0, 6.0), _rng.randf_range(0.5, 3.0), _rng.randf_range(0.3, 1.2))
		_box(keys[_rng.randi() % keys.size()], Vector3(x, y, side * (sec.x + size.z * 0.5)), size)
	# Longs tuyaux sur les flancs.
	for side: float in [-1.0, 1.0]:
		for y: float in [12.0, 15.0]:
			var a := section(-20.0)
			var b := section(40.0)
			_cylinder(&"dark", Vector3(-20.0, y, side * (a.x + 0.6)), Vector3(40.0, y, side * (b.x + 0.6)), 0.5, 6)


## Jambes d'atterrissage : fût, vérin, genouillère et large patin.
func _build_legs() -> void:
	for foot: Vector2 in LEGS:
		var sec := section(foot.x)
		var top := Vector3(foot.x, sec.y + 0.5, foot.y * 0.85)
		var base := Vector3(foot.x, 1.2, foot.y)
		_cylinder(&"dark", top, base, 1.4, 8)
		_cylinder(&"steel", top + Vector3(3.0, 0.0, 0.0), base + Vector3(1.0, 1.5, 0.0), 0.6, 6)
		_box(&"hull", base + Vector3(0.0, 2.5, 0.0), Vector3(3.6, 2.0, 3.6))
		_box(&"dark", Vector3(foot.x, 0.5, foot.y), Vector3(6.0, 1.0, 6.0))
		# Bandes jaunes et noires sur le fût.
		_box(&"yellow", (top + base) * 0.5, Vector3(3.0, 1.0, 3.0))
		# Second vérin, rotule, boulons du patin, chevrons du genou, case
		# de la jambe dans le ventre et projecteur.
		_cylinder(&"steel", top - Vector3(3.0, 0.0, 0.0), base + Vector3(-1.0, 1.5, 0.0), 0.5, 6)
		_cylinder(&"dark", top - Vector3(3.6, 0.0, 0.0), top + Vector3(3.6, 0.0, 0.0), 0.7, 8)
		_cylinder(&"steel", base + Vector3(0.0, 1.5, -2.2), base + Vector3(0.0, 1.5, 2.2), 0.6, 8)
		for corner: Vector2 in [Vector2(-2.4, -2.4), Vector2(2.4, -2.4), Vector2(-2.4, 2.4), Vector2(2.4, 2.4)]:
			_cylinder(&"steel", Vector3(foot.x + corner.x, 1.0, foot.y + corner.y), Vector3(foot.x + corner.x, 1.25, foot.y + corner.y), 0.3, 6)
		for k in 4:
			_box(&"yellow" if k % 2 == 0 else &"dark", base + Vector3(-1.35 + k * 0.9, 2.5, 1.82), Vector3(0.9, 2.0, 0.05))
		_box(&"plate_dark", Vector3(foot.x, sec.y - 0.1, foot.y * 0.85), Vector3(8.0, 0.3, 6.0))
		for side: float in [-1.0, 1.0]:
			_box(&"yellow", Vector3(foot.x + side * 4.0, sec.y - 0.2, foot.y * 0.85), Vector3(0.3, 0.12, 6.0))
		_box(&"lamp", top + Vector3(0.0, -1.6, signf(foot.y) * 1.5), Vector3(0.6, 0.4, 0.6))


## Fenêtres éclairées le long du cou, feux de position (rouge bâbord, vert
## tribord) au bout des nacelles.
func _build_lights() -> void:
	for side: float in [-1.0, 1.0]:
		for x: float in [-28.0, -24.0, -20.0, -4.0, 0.0, 4.0]:
			var sec := section(x)
			_box(&"window", Vector3(x, sec.z - 4.0, side * (sec.x + 0.05)), Vector3(1.6, 0.8, 0.1))


## Cloison (pavé) entre deux points du plan (x, z), de `y0` à `y1`.
func _wall(key: StringName, a: Vector2, b: Vector2, y0: float, y1: float, thickness: float = 0.3) -> void:
	var center := Vector3((a.x + b.x) * 0.5, (y0 + y1) * 0.5, (a.y + b.y) * 0.5)
	var size := Vector3(maxf(absf(b.x - a.x), thickness), y1 - y0, maxf(absf(b.y - a.y), thickness))
	_box(key, center, size)


## Cloison le long de x (à `z`), de `x0` à `x1`, percée de portes (centres
## en x, largeur 1,6 m, hauteur 2,4 m).
func _wall_x(z: float, x0: float, x1: float, y0: float, y1: float, doors: Array = []) -> void:
	var cuts: Array[float] = [x0]
	for d: float in doors:
		cuts.append(d - 0.8)
		cuts.append(d + 0.8)
	cuts.append(x1)
	for i in range(0, cuts.size(), 2):
		_wall(&"wall", Vector2(cuts[i], z), Vector2(cuts[i + 1], z), y0, y1)
	for d: float in doors:
		_wall(&"wall", Vector2(d - 0.8, z), Vector2(d + 0.8, z), y0 + 2.4, y1)
		_wall(&"dark", Vector2(d - 0.9, z), Vector2(d + 0.9, z), y0 + 2.4, y0 + 2.6, 0.4)


## Cloison le long de z (à `x`), de `z0` à `z1`, percée d'une porte au
## milieu de largeur `door` (0 : pleine).
func _wall_z(x: float, z0: float, z1: float, y0: float, y1: float, door: float = 1.6) -> void:
	if door <= 0.0:
		_wall(&"wall", Vector2(x, z0), Vector2(x, z1), y0, y1)
		return
	var mid := (z0 + z1) * 0.5
	_wall(&"wall", Vector2(x, z0), Vector2(x, mid - door * 0.5), y0, y1)
	_wall(&"wall", Vector2(x, mid + door * 0.5), Vector2(x, z1), y0, y1)
	_wall(&"wall", Vector2(x, mid - door * 0.5), Vector2(x, mid + door * 0.5), y0 + minf(4.0, door * 0.6 + 1.8), y1)
	_wall(&"yellow", Vector2(x, mid - door * 0.5 - 0.15), Vector2(x, mid - door * 0.5), y0, y0 + 2.4, 0.4)
	_wall(&"yellow", Vector2(x, mid + door * 0.5), Vector2(x, mid + door * 0.5 + 0.15), y0, y0 + 2.4, 0.4)


## Siège : assise, dossier tourné vers -X (vers l'avant) si `facing` < 0.
func _seat(at: Vector3, facing: float = -1.0) -> void:
	_box(&"dark", at + Vector3(0.0, 0.25, 0.0), Vector3(0.5, 0.5, 0.5))
	_box(&"panel", at + Vector3(0.0, 0.55, 0.0), Vector3(0.7, 0.15, 0.7))
	_box(&"panel", at + Vector3(-facing * 0.35, 1.0, 0.0), Vector3(0.15, 0.9, 0.7))


## Pupitre : caisson incliné, écrans lumineux.
func _console(at: Vector3, width: float, facing: float = -1.0, screen: StringName = &"screen") -> void:
	_box(&"panel", at + Vector3(0.0, 0.5, 0.0), Vector3(0.8, 1.0, width))
	_box(&"dark", at + Vector3(facing * 0.1, 1.05, 0.0), Vector3(0.7, 0.1, width - 0.1))
	for k in maxi(int(width / 0.9), 1):
		var z := -width * 0.5 + 0.45 + k * 0.9
		_box(screen, at + Vector3(facing * -0.25, 1.45, z), Vector3(0.05, 0.5, 0.65))


## Intérieur : planchers, cloisons, mobilier et lampes des ponts.
func _build_interior() -> void:
	_build_cockpit()
	_build_corridor()
	_build_hold()
	_build_machineries()
	_build_engine_room()
	_build_upper_deck()
	_build_bridge_room()
	_detail_interior()


## Poste de pilotage dans le caisson avant : estrade des deux pilotes
## face au pupitre principal (écrans multifonctions, casquette, vitres
## tête haute) et au grand écran de vue avant ; manches, palonniers,
## pylône central des gaz ; pupitres latéraux ; plafond d'interrupteurs ;
## derrière, postes du navigateur (bâbord) et du mécanicien (tribord),
## strapontins, casiers, extincteur et trousse de secours contre la
## cloison.
func _build_cockpit() -> void:
	_box(&"floor", Vector3(-56.0, DECK - 0.15, 0.0), Vector3(12.0, 0.3, 13.0))
	# Estrade des pilotes, marche hachurée.
	_box(&"plate_dark", Vector3(-58.0, DECK + 0.15, 0.0), Vector3(7.0, 0.3, 11.0))
	_box(&"yellow", Vector3(-54.45, DECK + 0.31, 0.0), Vector3(0.12, 0.02, 11.0))
	var dais := DECK + 0.3
	# Pupitre principal, casquette, écrans multifonctions.
	_box(&"panel", Vector3(-60.6, dais + 0.55, 0.0), Vector3(1.6, 1.1, 11.0))
	_box(&"dark", Vector3(-60.4, dais + 1.15, 0.0), Vector3(1.9, 0.12, 11.2))
	for k in 8:
		var z := -4.9 + k * 1.4
		_box(&"screen" if k % 3 != 1 else &"amber", Vector3(-59.78, dais + 0.75, z), Vector3(0.04, 0.55, 0.95))
	# Grand écran de vue avant (ligne d'horizon), vitres tête haute.
	_box(&"dark", Vector3(-61.75, dais + 3.4, 0.0), Vector3(0.2, 3.6, 11.0))
	_box(&"view", Vector3(-61.62, dais + 3.4, 0.0), Vector3(0.04, 3.2, 10.6))
	_box(&"amber", Vector3(-61.58, dais + 3.1, 0.0), Vector3(0.02, 0.04, 10.6))
	for z: float in [-2.6, 2.6]:
		_box(&"cryo", Vector3(-59.2, dais + 1.7, z), Vector3(0.03, 0.55, 0.8))
		_box(&"steel", Vector3(-59.2, dais + 1.4, z), Vector3(0.05, 0.05, 0.8))
		# Fauteuil de pilote, manche, palonniers.
		_chair(Vector3(-57.6, dais, z), Vector3.LEFT, true)
		_cylinder(&"steel", Vector3(-58.5, dais + 0.4, z + 0.5), Vector3(-58.5, dais + 1.0, z + 0.5), 0.05, 6)
		_box(&"dark", Vector3(-58.5, dais + 1.03, z + 0.5), Vector3(0.12, 0.14, 0.1))
		for dz: float in [-0.2, 0.2]:
			_box(&"dark", Vector3(-59.3, dais + 0.1, z + dz), Vector3(0.35, 0.12, 0.15))
		# Pupitre latéral de chaque pilote.
		var out := signf(z)
		_box(&"panel", Vector3(-57.5, dais + 0.4, out * 4.8), Vector3(3.0, 0.8, 1.2))
		_box(&"screen", Vector3(-57.5, dais + 0.82, out * 4.8), Vector3(1.0, 0.03, 0.7))
		_box(&"amber", Vector3(-56.4, dais + 0.82, out * 4.8), Vector3(0.6, 0.03, 0.5))
	# Pylône central des gaz.
	_box(&"panel", Vector3(-58.2, dais + 0.45, 0.0), Vector3(2.4, 0.9, 1.1))
	for dz: float in [-0.25, 0.0, 0.25]:
		_cylinder(&"steel", Vector3(-58.6, dais + 0.9, dz), Vector3(-58.8, dais + 1.3, dz), 0.04, 6)
		_box(&"dark", Vector3(-58.8, dais + 1.32, dz), Vector3(0.15, 0.08, 0.12))
	_box(&"screen", Vector3(-57.6, dais + 0.91, 0.0), Vector3(0.9, 0.03, 0.8))
	# Plafond d'interrupteurs au-dessus des pilotes.
	_box(&"dark", Vector3(-58.5, 15.5, 0.0), Vector3(4.0, 0.4, 9.0))
	for i in 8:
		for j in 3:
			_box(&"amber" if (i + j) % 4 == 0 else (&"screen" if (i * j) % 5 == 1 else &"plate"), Vector3(-58.5 + j * 0.4, 15.28, -3.6 + i * 1.0), Vector3(0.15, 0.04, 0.15))
	# Postes du navigateur (bâbord, carte stellaire) et du mécanicien
	# (tribord, schémas des moteurs), face aux flancs.
	for side: float in [-1.0, 1.0]:
		_box(&"panel", Vector3(-53.0, DECK + 0.5, side * 6.3), Vector3(3.0, 1.0, 0.9))
		_box(&"dark", Vector3(-53.0, DECK + 2.0, side * 6.7), Vector3(3.0, 1.8, 0.1))
		_box(&"view" if side > 0.0 else &"amber", Vector3(-53.0, DECK + 2.0, side * 6.64), Vector3(2.8, 1.6, 0.03))
		_box(&"screen", Vector3(-53.0, DECK + 1.02, side * 6.2), Vector3(2.0, 0.03, 0.5))
		_chair(Vector3(-53.0, DECK, side * 5.1), Vector3(0.0, 0.0, side), false)
	# Cloison arrière : strapontins, casiers, extincteur, trousse.
	for k in 3:
		_box(&"panel", Vector3(-50.5, DECK + 0.55, -3.2 - k * 0.9), Vector3(0.45, 0.08, 0.7))
		_box(&"panel", Vector3(-50.2, DECK + 1.0, -3.2 - k * 0.9), Vector3(0.1, 0.8, 0.7))
	for k in 3:
		_box(&"panel", Vector3(-50.5, DECK + 1.1, 2.4 + k * 1.0), Vector3(0.7, 2.2, 0.9))
	_cylinder(&"red", Vector3(-50.3, DECK + 0.1, -6.8), Vector3(-50.3, DECK + 0.9, -6.8), 0.15, 8)
	_box(&"green", Vector3(-50.18, DECK + 1.6, -6.8), Vector3(0.05, 0.4, 0.5))
	for x: float in [-56.0, -52.0]:
		_box(&"lamp", Vector3(x, 16.4, 0.0), Vector3(2.4, 0.1, 0.6))
	_wall_z(-50.0, -8.0, 8.0, DECK, 17.0)


## Fauteuil tourné vers `face` (axe x ou z) : pied, assise, dossier,
## appui-tête si `head`, accoudoirs.
func _chair(at: Vector3, face: Vector3, head: bool) -> void:
	var across := Vector3(face.z, 0.0, face.x).abs()
	var along := face.abs()
	_cylinder(&"dark", at, at + Vector3(0.0, 0.4, 0.0), 0.12, 6)
	_box(&"panel", at + Vector3(0.0, 0.5, 0.0), across * 0.6 + along * 0.6 + Vector3(0.0, 0.15, 0.0))
	_box(&"panel", at - face * 0.32 + Vector3(0.0, 1.0, 0.0), across * 0.6 + along * 0.12 + Vector3(0.0, 0.9, 0.0))
	if head:
		_box(&"dark", at - face * 0.34 + Vector3(0.0, 1.6, 0.0), across * 0.35 + along * 0.14 + Vector3(0.0, 0.3, 0.0))
	for s in [-1.0, 1.0]:
		_box(&"dark", at + across * s * 0.33 + Vector3(0.0, 0.75, 0.0), across * 0.08 + along * 0.5 + Vector3(0.0, 0.06, 0.0))


## Pont bas dans le cou, de la cloison du poste de pilotage à la soute :
## centre de commandement (pleine largeur), coursive entre l'ordinateur
## central et l'infirmerie, cuisine commune puis salle de repos (pleine
## largeur).
func _build_corridor() -> void:
	_box(&"floor", Vector3(-23.0, DECK - 0.15, 0.0), Vector3(54.0, 0.3, 19.0))
	_build_command_center()
	# Coursive entre l'ordinateur et l'infirmerie.
	for side: float in [-1.0, 1.0]:
		_wall_x(side * 2.0, -36.0, -24.0, DECK, 16.5, [-30.0])
		_wall(&"wall", Vector2(-24.0, side * 2.0), Vector2(-24.0, side * 9.5), DECK, 16.5)
	for z: float in [-1.4, 1.4]:
		_cylinder(&"steel", Vector3(-36.0, 15.9, z), Vector3(-24.0, 15.9, z), 0.12, 6)
		_box(&"steel", Vector3(-30.0, DECK + 1.0, z * 1.25), Vector3(12.0, 0.06, 0.06))
	for x in range(-35, -24, 3):
		_box(&"lamp", Vector3(x, 16.3, 0.0), Vector3(1.6, 0.1, 0.8))
	# Ordinateur central (bâbord) : armoires blanches à voyants, pupitre,
	# plafond de petites lampes.
	for k in 5:
		var x := -35.0 + k * 2.0
		_box(&"wall", Vector3(x, DECK + 1.5, 8.6), Vector3(1.6, 3.0, 1.0))
		for j in 4:
			_box(&"amber" if (k + j) % 3 == 0 else &"screen", Vector3(x - 0.3 + (j % 2) * 0.6, DECK + 1.2 + (j >> 1) * 0.9, 8.05), Vector3(0.25, 0.12, 0.05))
	_console(Vector3(-28.0, DECK, 5.5), 2.4, 1.0)
	_seat(Vector3(-26.8, DECK, 5.5), 1.0)
	for i in 5:
		for j in 3:
			_box(&"lamp", Vector3(-34.5 + i * 2.0, 16.0, 3.6 + j * 2.0), Vector3(0.5, 0.05, 0.5))
	# Infirmerie (tribord) : table d'examen sous son arceau, caisson de
	# soins, armoires à croix verte.
	_box(&"wall", Vector3(-30.0, DECK + 0.5, -6.0), Vector3(4.0, 1.0, 1.6))
	_box(&"panel", Vector3(-30.0, DECK + 2.2, -6.0), Vector3(0.4, 0.4, 2.4))
	for z: float in [-7.3, -4.7]:
		_box(&"panel", Vector3(-30.0, DECK + 1.2, z), Vector3(0.4, 2.4, 0.2))
	_cylinder(&"wall", Vector3(-35.5, DECK + 0.9, -8.4), Vector3(-33.0, DECK + 0.9, -8.4), 0.7, 10)
	_cylinder(&"cryo", Vector3(-35.3, DECK + 1.15, -8.4), Vector3(-33.2, DECK + 1.15, -8.4), 0.5, 10)
	_box(&"panel", Vector3(-34.2, DECK + 0.3, -8.4), Vector3(2.8, 0.6, 1.2))
	for k in 2:
		_box(&"wall", Vector3(-26.5 + k * 1.4, DECK + 1.6, -8.9), Vector3(1.2, 3.2, 0.8))
		_box(&"green", Vector3(-26.5 + k * 1.4, DECK + 2.4, -8.48), Vector3(0.4, 0.12, 0.04))
		_box(&"green", Vector3(-26.5 + k * 1.4, DECK + 2.4, -8.48), Vector3(0.12, 0.4, 0.04))
	_build_kitchen()
	_build_lounge()
	_wall_z(2.0, -9.5, 9.5, DECK, 19.0, 3.0)


## Centre de commandement : table tactique lumineuse au milieu, mur
## d'écrans de part et d'autre de la porte avant, rangées de pupitres le
## long des flancs, poste du chef de mission, carte holographique.
func _build_command_center() -> void:
	var middle := Vector3(-43.0, DECK, 0.0)
	_box(&"panel", middle + Vector3(0.0, 0.5, 0.0), Vector3(6.0, 1.0, 3.2))
	_box(&"screen", middle + Vector3(0.0, 1.02, 0.0), Vector3(5.6, 0.05, 2.8))
	_cylinder(&"cryo", middle + Vector3(0.0, 1.1, 0.0), middle + Vector3(0.0, 1.2, 0.0), 1.0, 12)
	for x: float in [-45.0, -43.0, -41.0]:
		for z: float in [-2.2, 2.2]:
			_seat(Vector3(x, DECK, z), signf(z))
	for z: float in [-1.0, 1.0]:
		# Mur d'écrans à l'avant, de part et d'autre de la porte.
		_box(&"dark", Vector3(-49.7, DECK + 3.0, z * 5.0), Vector3(0.3, 3.4, 7.0))
		for k in 3:
			_box(&"screen" if k != 1 else &"amber", Vector3(-49.5, DECK + 3.0, z * (2.6 + k * 2.4)), Vector3(0.05, 3.0, 2.2))
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var x := -47.0 + k * 3.5
			_console(Vector3(x, DECK, side * 8.4), 2.8, -1.0, &"screen" if k != 1 else &"amber")
			_seat(Vector3(x, DECK, side * 7.2), side)
	_box(&"panel", Vector3(-37.5, DECK + 0.4, 0.0), Vector3(1.4, 0.8, 4.0))
	_seat(Vector3(-37.0, DECK + 0.8, 0.0), 1.0)
	for x: float in [-47.0, -43.0, -39.0]:
		_box(&"lamp", Vector3(x, 16.3, 0.0), Vector3(1.0, 0.1, 6.0))
	_wall_z(-36.0, -9.5, 9.5, DECK, 16.5)


## Cuisine commune : plans de travail, plaques, évier, réfrigérateurs et
## hotte contre le flanc tribord, îlot central, grande table et ses
## chaises côté bâbord.
func _build_kitchen() -> void:
	_box(&"wall", Vector3(-18.0, DECK + 0.5, -8.6), Vector3(11.0, 1.0, 1.4))
	_box(&"panel", Vector3(-18.0, DECK + 2.7, -9.0), Vector3(11.0, 1.0, 0.6))
	for k in 4:
		_cylinder(&"dark", Vector3(-21.0 + (k % 2) * 0.7, DECK + 1.0, -8.3 - (k >> 1) * 0.6), Vector3(-21.0 + (k % 2) * 0.7, DECK + 1.03, -8.3 - (k >> 1) * 0.6), 0.25, 8)
	_box(&"amber", Vector3(-20.65, DECK + 0.6, -7.88), Vector3(1.2, 0.08, 0.02))
	_box(&"steel", Vector3(-20.65, DECK + 3.4, -8.4), Vector3(1.8, 0.6, 1.2))
	_box(&"steel", Vector3(-16.5, DECK + 1.02, -8.6), Vector3(1.4, 0.05, 0.9))
	for k in 2:
		_box(&"wall", Vector3(-12.9 - k * 1.3, DECK + 1.2, -8.6), Vector3(1.2, 2.4, 1.2))
		_box(&"steel", Vector3(-12.9 - k * 1.3 + 0.45, DECK + 1.5, -7.98), Vector3(0.06, 0.8, 0.06))
	# Îlot et tabourets.
	_box(&"wall", Vector3(-18.0, DECK + 0.5, -4.5), Vector3(5.0, 1.0, 1.4))
	for k in 4:
		_cylinder(&"panel", Vector3(-20.0 + k * 1.3, DECK, -3.2), Vector3(-20.0 + k * 1.3, DECK + 0.7, -3.2), 0.25, 8)
	# Table commune.
	_box(&"wall", Vector3(-18.0, DECK + 0.8, 4.5), Vector3(8.0, 0.12, 2.4))
	_box(&"dark", Vector3(-18.0, DECK + 0.4, 4.5), Vector3(7.0, 0.8, 0.5))
	for k in 4:
		for z: float in [2.7, 6.3]:
			_seat(Vector3(-20.7 + k * 1.8, DECK, z), 1.0 if z < 4.5 else -1.0)
	for x: float in [-21.0, -15.0]:
		_box(&"lamp", Vector3(x, 16.8, 4.5), Vector3(1.4, 0.1, 1.4))
		_box(&"lamp", Vector3(x, 16.8, -6.0), Vector3(2.0, 0.1, 0.6))
	_wall(&"wall", Vector2(-12.0, 9.5), Vector2(-12.0, 4.0), DECK, 17.0)
	_wall(&"wall", Vector2(-12.0, -9.5), Vector2(-12.0, -4.0), DECK, 17.0)


## Salle de repos commune : canapés en L face au mur d'écran, table
## basse, fauteuils, bibliothèque, table de jeu, plantes.
func _build_lounge() -> void:
	var sofa := Vector3(-5.0, DECK, 4.0)
	_box(&"rust", sofa + Vector3(0.0, 0.25, 0.0), Vector3(5.0, 0.5, 1.0))
	_box(&"rust", sofa + Vector3(0.0, 0.7, -0.45), Vector3(5.0, 0.9, 0.25))
	_box(&"rust", sofa + Vector3(-2.9, 0.25, 1.4), Vector3(1.0, 0.5, 3.8))
	_box(&"rust", sofa + Vector3(-3.3, 0.7, 1.4), Vector3(0.25, 0.9, 3.8))
	_box(&"dark", sofa + Vector3(0.0, 0.25, 2.0), Vector3(2.2, 0.5, 1.2))
	_box(&"screen", Vector3(-5.0, DECK + 2.4, 9.3), Vector3(4.5, 2.4, 0.05))
	for x: float in [-1.0, 0.6]:
		_box(&"rust", Vector3(x, DECK + 0.3, 7.0), Vector3(1.0, 0.6, 1.0))
		_box(&"rust", Vector3(x, DECK + 0.8, 6.55), Vector3(1.0, 0.8, 0.2))
	# Bibliothèque contre le flanc tribord, table de jeu, plantes.
	_box(&"panel", Vector3(-5.0, DECK + 1.4, -9.0), Vector3(5.0, 2.8, 0.6))
	for k in 4:
		_box(&"dark", Vector3(-5.0, DECK + 0.4 + k * 0.7, -8.75), Vector3(4.6, 0.05, 0.4))
	_box(&"green", Vector3(-1.0, DECK + 0.8, -4.5), Vector3(2.6, 0.05, 1.5))
	_box(&"panel", Vector3(-1.0, DECK + 0.4, -4.5), Vector3(2.4, 0.75, 1.3))
	for at: Vector3 in [Vector3(-10.5, DECK, 8.5), Vector3(0.8, DECK, -8.6), Vector3(-10.5, DECK, -8.6)]:
		_cylinder(&"dark", at, at + Vector3(0.0, 0.6, 0.0), 0.35, 8)
		_cylinder(&"green", at + Vector3(0.0, 0.6, 0.0), at + Vector3(0.0, 1.6, 0.0), 0.5, 6)
	for x: float in [-8.0, -2.0]:
		_box(&"lamp", Vector3(x, 17.6, 0.0), Vector3(1.6, 0.1, 1.6))


## Machineries, de part et d'autre de la soute entre son mur et la coque :
## à bâbord le support de vie (recycleurs d'air, citernes d'eau, pompes,
## filtres), à tribord l'énergie (deux groupes générateurs, armoires
## électriques, chemins de câbles). Une porte depuis la soute.
func _build_machineries() -> void:
	var x0 := 16.0
	var x1 := 44.0
	for side: float in [-1.0, 1.0]:
		var z0 := side * (HOLD.z + 0.75)
		var mid := side * (HOLD.z + 4.6)
		_box(&"floor", Vector3((x0 + x1) * 0.5, DECK - 0.15, mid), Vector3(x1 - x0, 0.3, 7.8))
		_wall_z(x0, z0, side * (HOLD.z + 8.5), DECK, HOLD.w, 0.0)
		_wall_z(x1, z0, side * (HOLD.z + 8.5), DECK, HOLD.w, 0.0)
		for z: float in [0.6, 1.2]:
			_cylinder(&"steel" if z < 1.0 else &"dark", Vector3(x0, 19.6, side * (HOLD.z + 1.0 + z)), Vector3(x1, 19.6, side * (HOLD.z + 1.0 + z)), 0.2, 6)
		for x in range(int(x0) + 3, int(x1), 6):
			_box(&"lamp", Vector3(x, 19.9, mid), Vector3(1.6, 0.1, 0.6))
		if side > 0.0:
			# Support de vie : recycleurs, citernes, pompes, filtres.
			for k in 3:
				var at := Vector3(19.0 + k * 3.2, DECK, side * (HOLD.z + 6.0))
				_cylinder(&"wall", at, at + Vector3(0.0, 3.2, 0.0), 1.1, 12)
				_cylinder(&"dark", at + Vector3(0.0, 3.2, 0.0), at + Vector3(0.0, 3.5, 0.0), 0.9, 12)
				_box(&"screen", at + Vector3(0.0, 1.8, -side * 1.1), Vector3(0.6, 0.4, 0.05))
			for k in 2:
				_cylinder(&"plate", Vector3(30.0 + k * 4.5, DECK + 1.6, side * (HOLD.z + 6.2)), Vector3(33.5 + k * 4.5, DECK + 1.6, side * (HOLD.z + 6.2)), 1.5, 12)
			for k in 3:
				var at := Vector3(41.0, DECK, side * (HOLD.z + 2.2 + k * 1.2))
				_box(&"panel", at + Vector3(0.0, 0.5, 0.0), Vector3(1.2, 1.0, 0.9))
				_cylinder(&"red", at + Vector3(0.0, 1.2, 0.0), at + Vector3(0.0, 1.25, 0.0), 0.3, 8)
			_cylinder(&"steel", Vector3(19.0, DECK + 3.4, side * (HOLD.z + 6.0)), Vector3(41.0, DECK + 1.2, side * (HOLD.z + 2.2)), 0.18, 6)
		else:
			# Énergie : groupes générateurs, armoires électriques.
			for k in 2:
				var at := Vector3(20.0 + k * 9.0, DECK + 1.3, side * (HOLD.z + 5.2))
				_box(&"plate_dark", at - Vector3(0.0, 0.9, 0.0), Vector3(6.4, 0.6, 2.8))
				_cylinder(&"plate", at - Vector3(2.8, 0.0, 0.0), at + Vector3(2.0, 0.0, 0.0), 1.2, 12)
				_cylinder(&"yellow", at + Vector3(2.0, 0.0, 0.0), at + Vector3(3.0, 0.0, 0.0), 0.9, 12)
				for r in 4:
					_cylinder(&"dark", at + Vector3(-2.2 + r * 1.2, 0.0, 0.0), at + Vector3(-2.0 + r * 1.2, 0.0, 0.0), 1.3, 12)
			for k in 4:
				var at := Vector3(37.0 + k * 1.6, DECK + 1.2, side * (HOLD.z + 7.4))
				_box(&"panel", at, Vector3(1.4, 2.4, 0.8))
				for j in 3:
					_box(&"green" if j != 1 else &"amber", at + Vector3(-0.3 + j * 0.3, 0.6, -side * 0.42), Vector3(0.12, 0.12, 0.03))
			_box(&"dark", Vector3((x0 + x1) * 0.5, 19.0, side * (HOLD.z + 7.0)), Vector3(x1 - x0, 0.15, 0.8))
## Puits d'ascenseur vitré de `at` jusqu'au plancher `top`.
func _lift_shaft(at: Vector3, top: float) -> void:
	for corner: Vector2 in [Vector2(-1.2, -1.2), Vector2(1.2, -1.2), Vector2(-1.2, 1.2), Vector2(1.2, 1.2)]:
		_box(&"steel", at + Vector3(corner.x, (top - at.y) * 0.5 + 1.2, corner.y), Vector3(0.2, top - at.y + 2.4, 0.2))
	_box(&"dark", at + Vector3(0.0, 0.1, 0.0), Vector3(2.2, 0.2, 2.2))
	_box(&"yellow", at + Vector3(-1.25, 0.02, 0.0), Vector3(0.2, 0.06, 2.4))
	_box(&"cryo", at + Vector3(0.0, top - at.y + 2.3, 0.0), Vector3(1.6, 0.1, 1.6))


## Soute à véhicules : plancher autour du puits du monte-charge (rives
## hachurées), membrures, passerelles le long des murs, pont roulant,
## établi, caisses et fûts, plafonniers.
func _build_hold() -> void:
	var x0 := HOLD.x
	var x1 := HOLD.y
	var half := HOLD.z
	# Plancher en quatre bandes autour du puits.
	_box(&"floor", Vector3((x0 + LIFT.x) * 0.5, DECK - 0.15, 0.0), Vector3(LIFT.x - x0, 0.3, half * 2.0))
	_box(&"floor", Vector3((LIFT.y + x1) * 0.5, DECK - 0.15, 0.0), Vector3(x1 - LIFT.y, 0.3, half * 2.0))
	for side: float in [-1.0, 1.0]:
		_box(&"floor", Vector3((LIFT.x + LIFT.y) * 0.5, DECK - 0.15, side * (LIFT.z + half) * 0.5), Vector3(LIFT.y - LIFT.x, 0.3, half - LIFT.z))
		_box(&"yellow", Vector3((LIFT.x + LIFT.y) * 0.5, DECK + 0.01, side * (LIFT.z + 0.3)), Vector3(LIFT.y - LIFT.x, 0.04, 0.5))
	for x: float in [LIFT.x - 0.3, LIFT.y + 0.3]:
		_box(&"yellow", Vector3(x, DECK + 0.01, 0.0), Vector3(0.5, 0.04, LIFT.z * 2.0))
	# Membrures le long des murs et du plafond.
	for x in range(int(x0) + 3, int(x1), 6):
		for side: float in [-1.0, 1.0]:
			_box(&"panel", Vector3(x, (DECK + HOLD.w) * 0.5, side * (half + 0.3)), Vector3(0.8, HOLD.w - DECK, 0.6))
		_box(&"panel", Vector3(x, HOLD.w - 0.3, 0.0), Vector3(0.8, 0.6, half * 2.0))
	for side: float in [-1.0, 1.0]:
		_wall_x(side * (half + 0.6), x0, x1, DECK, HOLD.w, [30.0])
		# Passerelle à mi-hauteur, garde-corps, échelle.
		_box(&"floor", Vector3((x0 + x1) * 0.5, 15.0, side * (half - 1.2)), Vector3(x1 - x0, 0.25, 2.4))
		_box(&"steel", Vector3((x0 + x1) * 0.5, 16.1, side * (half - 2.4)), Vector3(x1 - x0, 0.08, 0.08))
		for x in range(int(x0) + 2, int(x1), 4):
			_box(&"steel", Vector3(x, 15.6, side * (half - 2.4)), Vector3(0.08, 1.0, 0.08))
		for k in 10:
			_box(&"steel", Vector3(x1 - 2.0, DECK + 0.6 * k + 0.4, side * (half - 0.3)), Vector3(0.8, 0.06, 0.06))
		# Rails du pont roulant.
		_box(&"dark", Vector3((x0 + x1) * 0.5, HOLD.w - 1.0, side * (half - 2.0)), Vector3(x1 - x0, 0.6, 0.6))
	# Pont roulant : poutre transversale, palan et crochet.
	_box(&"yellow", Vector3(20.0, HOLD.w - 1.6, 0.0), Vector3(1.0, 0.8, half * 2.0 - 3.0))
	_box(&"dark", Vector3(20.0, HOLD.w - 2.4, 4.0), Vector3(1.4, 0.8, 1.4))
	_cylinder(&"steel", Vector3(20.0, HOLD.w - 2.8, 4.0), Vector3(20.0, 17.0, 4.0), 0.05, 4)
	# Plafonniers.
	for x in range(int(x0) + 6, int(x1), 6):
		for z: float in [-8.0, 0.0, 8.0]:
			_box(&"lamp", Vector3(x, HOLD.w - 0.7, z), Vector3(2.0, 0.1, 0.5))
	# Établi, caisses, fûts et râtelier contre les murs.
	_box(&"panel", Vector3(7.0, DECK + 0.5, -15.5), Vector3(5.0, 1.0, 1.4))
	_box(&"dark", Vector3(7.0, DECK + 1.8, -16.5), Vector3(5.0, 1.6, 0.2))
	for k in 4:
		_box(&"rust" if k % 2 == 0 else &"panel", Vector3(42.0 + (k % 2) * 1.6, DECK + 0.6 + (k >> 1) * 1.2, 15.0), Vector3(1.4, 1.2, 1.4))
	for k in 5:
		_cylinder(&"yellow" if k % 2 == 0 else &"rust", Vector3(42.0 - k * 1.1, DECK, -15.4), Vector3(42.0 - k * 1.1, DECK + 1.3, -15.4), 0.45, 8)
	# Ascenseur vers le pont haut, dans l'angle avant tribord ; glissières
	# du monte-charge aux quatre coins du puits.
	_lift_shaft(Vector3(5.6, DECK, -12.5), UPPER)
	for x: float in [LIFT.x - 0.4, LIFT.y + 0.4]:
		for side: float in [-1.0, 1.0]:
			_box(&"steel", Vector3(x, (DECK + HOLD.w) * 0.5, side * (LIFT.z + 0.4)), Vector3(0.5, HOLD.w - DECK, 0.5))
	# Porte vers la salle des machines.
	_wall_z(x1, -half, half, DECK, HOLD.w, 3.0)


## Salle des machines derrière la soute : réacteur vertical à cœur
## lumineux, conduites vers les tuyères, passerelle et pupitre.
func _build_engine_room() -> void:
	_box(&"floor", Vector3(52.5, DECK - 0.15, 0.0), Vector3(13.0, 0.3, 30.0))
	var core := Vector3(52.0, DECK, 0.0)
	_cylinder(&"panel", core, core + Vector3(0.0, 1.0, 0.0), 3.4, 12)
	_cylinder(&"cryo", core + Vector3(0.0, 1.0, 0.0), core + Vector3(0.0, 10.0, 0.0), 2.0, 12)
	for y: float in [3.0, 6.0, 9.0]:
		_cylinder(&"dark", core + Vector3(0.0, y, 0.0), core + Vector3(0.0, y + 0.5, 0.0), 2.5, 12)
	_cylinder(&"panel", core + Vector3(0.0, 10.0, 0.0), core + Vector3(0.0, 11.5, 0.0), 3.4, 12)
	for z: float in [-23.0, 0.0, 23.0]:
		_cylinder(&"steel", core + Vector3(2.0, 5.0, signf(z) * 2.0), Vector3(59.0, ENGINE_Y, z * 0.9), 0.8, 8)
	for side: float in [-1.0, 1.0]:
		_console(Vector3(48.0, DECK, side * 8.0), 3.0, -1.0, &"amber")
		_cylinder(&"steel", Vector3(56.0, DECK, side * 10.0), Vector3(56.0, 18.0, side * 10.0), 0.5, 8)
	_box(&"lamp", Vector3(52.0, 21.0, 6.0), Vector3(3.0, 0.1, 0.6))
	_box(&"lamp", Vector3(52.0, 21.0, -6.0), Vector3(3.0, 0.1, 0.6))


## Pont haut au-dessus de la soute : armurerie et salle de conférence à
## l'avant, chambres de part et d'autre d'une coursive, ascenseurs.
func _build_upper_deck() -> void:
	_box(&"floor", Vector3(26.0, UPPER - 0.15, 0.0), Vector3(40.0, 0.3, 26.0))
	_build_armory()
	_build_conference()
	_wall_z(16.0, -12.0, 12.0, UPPER, 27.0, 2.0)
	# Douze chambres individuelles : coursive centrale, six chambres de
	# chaque côté (5 m sur 10), chacune avec sa salle d'eau (douche,
	# toilettes, lavabo) au fond.
	for side: float in [-1.0, 1.0]:
		var doors: Array = []
		for k in CABINS_PER_SIDE:
			doors.append(16.0 + k * CABIN_WIDTH + 1.5)
		_wall_x(side * 2.0, 16.0, 46.0, UPPER, 27.0, doors)
		for k in CABINS_PER_SIDE:
			var x0 := 16.0 + k * CABIN_WIDTH
			_wall(&"wall", Vector2(x0 + CABIN_WIDTH, side * 2.0), Vector2(x0 + CABIN_WIDTH, side * 12.0), UPPER, 27.0)
			_cabin(x0, side)
	for x in range(18, 46, 4):
		_box(&"lamp", Vector3(x, 26.6, 0.0), Vector3(1.4, 0.1, 0.7))
	for z: float in [-1.2, 1.2]:
		_cylinder(&"steel", Vector3(16.0, 26.4, z), Vector3(46.0, 26.4, z), 0.1, 6)
	# Ascenseur vers la passerelle du poste de commandement.
	_lift_shaft(Vector3(33.0, UPPER, 0.0), BRIDGE)


## Passerelle du poste de commandement : pupitre de barre sous les vitres
## avant et ses deux timoniers, postes de quart le long des vitres
## latérales (détection, transmissions, armement à bâbord ; machines,
## navigation, support de vie à tribord), fauteuil du commandant sur son
## estrade avec ses accoudoirs à écrans, table holographique, écrans
## suspendus, mur d'état à l'arrière, casiers, échelle de la trappe du
## toit.
func _build_bridge_room() -> void:
	_box(&"floor", Vector3(24.0, BRIDGE - 0.15, 0.0), Vector3(23.0, 0.3, 19.0))
	for z: float in [-6.0, 6.0]:
		_box(&"grime", Vector3(24.0, BRIDGE + 0.01, z), Vector3(20.0, 0.02, 0.1))
	# Pupitre de barre sous les vitres avant, timoniers.
	_box(&"panel", Vector3(13.8, BRIDGE + 0.5, 0.0), Vector3(1.2, 1.0, 8.4))
	_box(&"dark", Vector3(14.0, BRIDGE + 1.05, 0.0), Vector3(1.4, 0.1, 8.6))
	for k in 6:
		_box(&"screen" if k % 2 == 0 else &"amber", Vector3(14.43, BRIDGE + 0.7, -3.4 + k * 1.36), Vector3(0.04, 0.45, 1.0))
	for z: float in [-2.2, 2.2]:
		_chair(Vector3(15.6, BRIDGE, z), Vector3.LEFT, true)
		_cylinder(&"steel", Vector3(14.7, BRIDGE + 0.6, z), Vector3(14.6, BRIDGE + 1.15, z), 0.05, 6)
	# Postes de quart le long des vitres latérales.
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var x := 18.5 + k * 4.5
			var key: StringName = [&"screen", &"amber", &"red"][k] if side > 0.0 else [&"amber", &"view", &"screen"][k]
			_box(&"panel", Vector3(x, BRIDGE + 0.5, side * 7.4), Vector3(3.2, 1.0, 1.0))
			_box(&"dark", Vector3(x, BRIDGE + 1.05, side * 7.35), Vector3(3.4, 0.1, 1.2))
			for j in 2:
				_box(key, Vector3(x - 0.75 + j * 1.5, BRIDGE + 0.7, side * 6.88), Vector3(1.2, 0.45, 0.04))
			_box(&"dark", Vector3(x, BRIDGE + 1.6, side * 7.6), Vector3(2.8, 0.9, 0.08))
			_box(key, Vector3(x, BRIDGE + 1.6, side * 7.55), Vector3(2.6, 0.75, 0.03))
			_chair(Vector3(x, BRIDGE, side * 6.1), Vector3(0.0, 0.0, side), false)
	# Estrade et fauteuil du commandant, accoudoirs à écrans.
	_box(&"plate_dark", Vector3(25.0, BRIDGE + 0.2, 0.0), Vector3(4.0, 0.4, 5.0))
	_box(&"yellow", Vector3(22.98, BRIDGE + 0.41, 0.0), Vector3(0.06, 0.02, 5.0))
	_chair(Vector3(25.0, BRIDGE + 0.4, 0.0), Vector3.LEFT, true)
	for z: float in [-0.75, 0.75]:
		_box(&"panel", Vector3(24.8, BRIDGE + 1.0, z), Vector3(0.8, 0.2, 0.35))
		_box(&"screen", Vector3(24.7, BRIDGE + 1.12, z), Vector3(0.45, 0.03, 0.25))
	# Table holographique : socle, plateau, anneaux et étoiles.
	var holo := Vector3(29.5, BRIDGE, 0.0)
	_cylinder(&"panel", holo, holo + Vector3(0.0, 0.9, 0.0), 1.5, 16)
	_cylinder(&"cryo", holo + Vector3(0.0, 0.9, 0.0), holo + Vector3(0.0, 0.95, 0.0), 1.3, 16)
	for k in 3:
		var y := 1.4 + k * 0.45
		_cylinder(&"cryo", holo + Vector3(0.0, y, 0.0), holo + Vector3(0.0, y + 0.02, 0.0), 1.1 - k * 0.3, 16)
	for k in 9:
		var angle := TAU * k / 9.0
		_box(&"amber" if k % 3 == 0 else &"cryo", holo + Vector3(cos(angle) * 0.8, 1.3 + (k % 4) * 0.3, sin(angle) * 0.8), Vector3(0.08, 0.08, 0.08))
	# Écrans suspendus au-dessus de la barre, mur d'état à l'arrière.
	for z: float in [-4.0, 0.0, 4.0]:
		_box(&"dark", Vector3(15.5, 45.0, z), Vector3(0.2, 1.2, 3.0))
		_box(&"screen" if z != 0.0 else &"view", Vector3(15.62, 45.0, z), Vector3(0.04, 1.0, 2.8))
		_box(&"steel", Vector3(15.5, 45.8, z), Vector3(0.06, 0.4, 0.06))
	_box(&"dark", Vector3(35.6, BRIDGE + 2.6, -4.5), Vector3(0.2, 2.2, 7.0))
	for k in 4:
		_box(&"screen" if k % 2 == 0 else &"amber", Vector3(35.48, BRIDGE + 2.6, -7.0 + k * 1.7), Vector3(0.04, 1.8, 1.5))
	# Casiers et échelle vers la trappe du toit.
	for k in 3:
		_box(&"panel", Vector3(35.0, BRIDGE + 1.1, 0.0 + k * 1.0), Vector3(0.7, 2.2, 0.9))
	for k in 8:
		_box(&"steel", Vector3(35.1, BRIDGE + 0.4 + k * 0.6, 3.6), Vector3(0.06, 0.06, 0.8))
	_box(&"dark", Vector3(34.3, 45.95, 3.6), Vector3(1.6, 0.1, 1.6))
	for x: float in [18.0, 24.0, 30.0]:
		_box(&"lamp", Vector3(x, 45.7, 0.0), Vector3(2.0, 0.1, 1.0))
		_box(&"lamp", Vector3(x, 45.7, 6.5), Vector3(1.2, 0.1, 0.5))
		_box(&"lamp", Vector3(x, 45.7, -6.5), Vector3(1.2, 0.1, 0.5))


## Monte-charge ventral (nœud `Lift`) : tablier hachuré, garde-corps,
## vérins ; à sa place, en haut, il ferme le puits de la soute.
func _build_lift() -> void:
	_lift = Node3D.new()
	_lift.name = "Lift"
	_lift.set_meta(&"built", true)
	add_child(_lift)
	var center := Vector3((LIFT.x + LIFT.y) * 0.5, DECK, 0.0)
	_box(&"floor", center + Vector3(0.0, -0.4, 0.0), Vector3(LIFT.y - LIFT.x - 0.2, 0.8, LIFT.z * 2.0 - 0.2))
	_box(&"dark", center + Vector3(0.0, -0.9, 0.0), Vector3(LIFT.y - LIFT.x - 0.2, 0.2, LIFT.z * 2.0 - 0.2))
	for side: float in [-1.0, 1.0]:
		_box(&"yellow", center + Vector3(0.0, 0.02, side * (LIFT.z - 0.6)), Vector3(LIFT.y - LIFT.x - 1.0, 0.04, 0.4))
	for x: float in [LIFT.x + 1.0, LIFT.y - 1.0]:
		_box(&"yellow", Vector3(x, DECK + 0.02, 0.0), Vector3(0.4, 0.04, LIFT.z * 2.0 - 1.0))
	for z: float in [-9.0, 0.0, 9.0]:
		_box(&"amber", center + Vector3(0.0, -1.02, z), Vector3(3.0, 0.05, 0.5))
	# Emplacements des Stingray : cadre peint et quatre crochets d'arrimage.
	for bay: Vector3 in STINGRAY_BAYS:
		var mid := bay + Vector3(0.83, 0.0, 0.0)
		for side: float in [-1.0, 1.0]:
			_box(&"light", mid + Vector3(0.0, 0.02, side * 5.6), Vector3(14.0, 0.03, 0.2))
			_box(&"light", mid + Vector3(side * 7.0, 0.02, 0.0), Vector3(0.2, 0.03, 11.4))
			for dx: float in [-4.0, 4.0]:
				_box(&"yellow", mid + Vector3(dx, 0.15, side * 3.0), Vector3(0.5, 0.3, 0.5))
	var mesh := _commit("LiftDeck", _lift)
	_make_cuttable(mesh, false)
	_pose_lift()


## Matériaux de coque coupables (même rendu, faces intérieures sombres,
## fragments au-dessus de `cut_height` écartés ; ouverture du puits sous le
## ventre quand le monte-charge descend).
func _make_cuttable(mesh_instance: MeshInstance3D, with_hole: bool = true) -> void:
	var mesh := mesh_instance.mesh
	for i in mesh.get_surface_count():
		var source := mesh.surface_get_material(i) as StandardMaterial3D
		var material := ShaderMaterial.new()
		material.shader = _cut_shader()
		material.set_shader_parameter(&"albedo", source.albedo_color)
		material.set_shader_parameter(&"roughness", source.roughness)
		material.set_shader_parameter(&"metallic", source.metallic)
		material.set_shader_parameter(&"emission", source.emission if source.emission_enabled else Color.BLACK)
		material.set_shader_parameter(&"emission_energy", source.emission_energy_multiplier)
		material.set_shader_parameter(&"inside", Color(0.16, 0.16, 0.15))
		material.set_shader_parameter(&"hole", Vector4(LIFT.x, LIFT.y, LIFT.z, DECK - 0.8 if with_hole else -1.0e9))
		mesh_instance.set_surface_override_material(i, material)
		_cut_materials.append(material)
	_apply_cut()


func _apply_cut() -> void:
	for material in _cut_materials:
		material.set_shader_parameter(&"cut_y", cut_height if is_finite(cut_height) else 1.0e9)
		material.set_shader_parameter(&"hole_open", 1.0 if lift_down > 0.01 else 0.0)
	# Tourelles et propulseurs au-dessus de la coupe cachés (ils ne sont pas
	# coupables).
	for turret: Node3D in gun_turrets.values():
		turret.visible = not (is_finite(cut_height) and turret.position.y > cut_height)
	var pods_shown := not (is_finite(cut_height) and cut_height < POD_PIVOT.y - POD_RADIUS)
	for part: Node3D in _pods + _pod_arms:
		part.visible = pods_shown
	for label in _labels:
		label.visible = not (is_finite(cut_height) and label.position.y > cut_height)


static var _shader: Shader


static func _cut_shader() -> Shader:
	if _shader:
		return _shader
	_shader = Shader.new()
	_shader.code = "\n".join(PackedStringArray([
		"shader_type spatial;",
		"render_mode cull_disabled;",
		"uniform vec4 albedo : source_color = vec4(1.0);",
		"uniform float roughness = 0.7;",
		"uniform float metallic = 0.0;",
		"uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);",
		"uniform float emission_energy = 1.0;",
		"uniform vec4 inside : source_color = vec4(0.2, 0.2, 0.2, 1.0);",
		"uniform float cut_y = 1.0e9;",
		"uniform vec4 hole = vec4(0.0);",
		"uniform float hole_open = 0.0;",
		"varying vec3 local_position;",
		"void vertex() {",
		"	local_position = VERTEX;",
		"}",
		"void fragment() {",
		"	if (local_position.y > cut_y) {",
		"		discard;",
		"	}",
		"	if (hole_open > 0.5 && local_position.y < hole.w && local_position.x > hole.x && local_position.x < hole.y && abs(local_position.z) < hole.z) {",
		"		discard;",
		"	}",
		"	ALBEDO = FRONT_FACING ? albedo.rgb : inside.rgb;",
		"	ROUGHNESS = roughness;",
		"	METALLIC = metallic;",
		"	EMISSION = FRONT_FACING ? emission.rgb * emission_energy : vec3(0.0);",
		"}",
	]))
	return _shader


## Socles des postes de mitrailleuse, dans la coque : couronne d'appui ;
## sur les flancs, balcon en saillie (plancher, garde-corps, jambes de
## force) qui porte la tourelle ; trappe d'accès sombre.
func _build_gun_bases() -> void:
	for mount: Array in GUN_MOUNTS:
		var at: Vector3 = mount[1]
		var up: Vector3 = mount[2]
		_cylinder(&"dark", at - up * 0.8, at + up * 0.15, 2.3, 14)
		_cylinder(&"steel", at + up * 0.05, at + up * 0.2, 2.0, 14)
		if (mount[0] as StringName).begins_with("Side"):
			var out := signf(at.z)
			var hull_side := section(at.x).x
			var depth := absf(at.z) - hull_side + 3.0
			_box(&"hull", Vector3(at.x, at.y - 0.9, out * (hull_side + depth * 0.5 - 1.0)), Vector3(8.0, 1.6, depth))
			_box(&"yellow", Vector3(at.x, at.y - 0.08, out * (absf(at.z) + 2.6)), Vector3(8.0, 0.05, 0.3))
			for dx: float in [-3.6, 3.6]:
				_cylinder(&"dark", Vector3(at.x + dx, at.y - 1.7, out * (absf(at.z) + 2.0)), Vector3(at.x + dx * 0.5, at.y - 6.0, out * (hull_side + 0.2)), 0.35, 6)
				_box(&"steel", Vector3(at.x + dx, at.y + 0.5, out * (absf(at.z) + 1.0)), Vector3(0.12, 1.1, 3.6))
			_box(&"steel", Vector3(at.x, at.y + 1.05, out * (absf(at.z) + 2.8)), Vector3(7.3, 0.12, 0.12))
			_box(&"dark", Vector3(at.x, at.y + 1.1, out * (hull_side + 0.1)), Vector3(1.6, 2.4, 0.3))


## Tourelle d'un poste (`GUN_MOUNTS`) : coupole pivotante à bandeau vitré,
## fente de tir, deux mitrailleuses lourdes jumelées (manchons de
## refroidissement, freins de bouche), caisses de munitions, poignées et
## siège du tireur à l'arrière. Repère du pivot : haut +Y, tir vers -Z.
func _build_turret(mount: Array) -> void:
	var up: Vector3 = mount[2]
	var aim: Vector3 = mount[3]
	var pivot := Node3D.new()
	pivot.name = "Gun%s" % mount[0]
	pivot.position = mount[1] + up * 0.2
	var z := -aim
	pivot.basis = Basis(up.cross(z), up, z)
	pivot.set_meta(&"built", true)
	add_child(pivot)
	gun_turrets[mount[0]] = pivot
	_cylinder(&"hull", Vector3.ZERO, Vector3(0.0, 1.5, 0.0), 1.8, 14)
	_cylinder(&"window", Vector3(0.0, 1.5, 0.0), Vector3(0.0, 1.95, 0.0), 1.7, 14)
	_cylinder(&"light", Vector3(0.0, 1.95, 0.0), Vector3(0.0, 2.35, 0.0), 1.55, 14)
	_cylinder(&"light", Vector3(0.0, 2.35, 0.0), Vector3(0.0, 2.55, 0.0), 1.0, 14)
	# Masque blindé à l'avant, fente de tir.
	_box(&"dark", Vector3(0.0, 1.1, -1.7), Vector3(2.2, 1.2, 0.4))
	_box(&"hull", Vector3(0.0, 1.1, -1.95), Vector3(1.4, 0.8, 0.3))
	for x: float in [-0.32, 0.32]:
		var y := 1.15
		_cylinder(&"dark", Vector3(x, y, -1.8), Vector3(x, y, -3.3), 0.17, 8)
		_cylinder(&"steel", Vector3(x, y, -3.3), Vector3(x, y, -4.6), 0.08, 6)
		_cylinder(&"dark", Vector3(x, y, -4.6), Vector3(x, y, -4.9), 0.13, 8)
		_box(&"rust", Vector3(x * 3.2, y - 0.1, -1.1), Vector3(0.35, 0.45, 0.6))
	# Poignées et siège du tireur, derrière les armes.
	_box(&"steel", Vector3(0.0, 1.1, -0.5), Vector3(1.0, 0.08, 0.08))
	_box(&"panel", Vector3(0.0, 0.5, 0.5), Vector3(0.6, 0.15, 0.6))
	_box(&"panel", Vector3(0.0, 0.9, 0.85), Vector3(0.6, 0.8, 0.12))
	_box(&"red", Vector3(0.0, 2.56, 0.6), Vector3(0.25, 0.1, 0.25))
	var mesh := _commit("Turret", pivot)
	mesh.set_meta(&"built", true)


## Bordé : plaques en léger relief, en trois tons, sur les flancs (partie
## droite de chaque section) et le dessus de la coque, joints sombres entre
## les rangées, coulures sous les évents.
func _build_plating() -> void:
	var tones: Array[StringName] = [&"plate", &"hull", &"plate_dark", &"hull", &"plate"]
	var x := -60.0
	while x < 60.0:
		var sec := section(x + 2.0)
		var row_cut := chamfers(x + 2.0)
		var y0 := sec.y + row_cut.y + 0.4
		var y1 := sec.z - row_cut.x - 0.4
		for side: float in [-1.0, 1.0]:
			var y := y0
			while y + 1.0 < y1:
				var height := minf(_rng.randf_range(1.6, 3.2), y1 - y)
				_box(tones[_rng.randi() % tones.size()], Vector3(x + 2.0, y + height * 0.5, side * (sec.x + 0.08)), Vector3(3.8, height - 0.2, 0.16))
				y += height
			# Joint vertical sombre.
			_box(&"grime", Vector3(x + 4.0, (y0 + y1) * 0.5, side * (sec.x + 0.05)), Vector3(0.15, y1 - y0, 0.1))
			# Coulure sous un évent, de temps en temps.
			if _rng.randf() < 0.3:
				var vent := _rng.randf_range(y0 + 3.0, y1 - 1.0)
				_box(&"dark", Vector3(x + 1.0, vent, side * (sec.x + 0.2)), Vector3(1.4, 0.5, 0.2))
				_box(&"grime", Vector3(x + 1.0, vent - 1.6, side * (sec.x + 0.1)), Vector3(0.6, 2.8, 0.12))
		# Dessus : dalles en quinconce.
		var half := sec.x * 0.5
		var z := -half + fmod(absf(x), 3.0)
		while z < half:
			_box(tones[_rng.randi() % tones.size()], Vector3(x + 2.0, sec.z + 0.06, z + 1.4), Vector3(3.8, 0.12, 2.6))
			z += 3.0
		x += 4.0


## Ventre : membrures transversales, trappes de service, crochets
## d'arrimage, feux jaunes le long des bords, plaques renforcées autour du
## puits du monte-charge.
func _build_belly() -> void:
	for x in range(-56, 60, 6):
		var sec := section(x)
		if x > LIFT.x - 2 and x < LIFT.y + 2:
			for side: float in [-1.0, 1.0]:
				_box(&"plate_dark", Vector3(x, sec.y - 0.15, side * (LIFT.z + 0.5 + (sec.x * 0.6 - LIFT.z) * 0.5)), Vector3(0.8, 0.3, sec.x * 0.6 - LIFT.z - 1.0))
		else:
			_box(&"plate_dark", Vector3(x, sec.y - 0.15, 0.0), Vector3(0.8, 0.3, sec.x * 1.1))
		if x % 12 == 0:
			for side: float in [-1.0, 1.0]:
				_box(&"amber", Vector3(x, sec.y - 0.05, side * sec.x * 0.58), Vector3(0.6, 0.1, 0.6))
	for k in 10:
		var x := _rng.randf_range(-54.0, 58.0)
		if x > LIFT.x - 3.0 and x < LIFT.y + 3.0:
			continue
		var sec := section(x)
		var z := _rng.randf_range(-sec.x * 0.4, sec.x * 0.4)
		_box(&"dark", Vector3(x, sec.y - 0.08, z), Vector3(3.0, 0.16, 2.0))
		_box(&"yellow", Vector3(x, sec.y - 0.12, z + 1.1), Vector3(3.0, 0.08, 0.2))
	# Cadre renforcé et crochets autour du puits du monte-charge.
	for side: float in [-1.0, 1.0]:
		_box(&"steel", Vector3((LIFT.x + LIFT.y) * 0.5, 6.8, side * (LIFT.z + 0.4)), Vector3(LIFT.y - LIFT.x + 1.6, 0.4, 0.8))
		_box(&"steel", Vector3(LIFT.x - 0.4 if side < 0.0 else LIFT.y + 0.4, 6.8, 0.0), Vector3(0.8, 0.4, LIFT.z * 2.0 + 1.6))
		for x: float in [LIFT.x + 4.0, LIFT.y - 4.0]:
			_box(&"dark", Vector3(x, 6.3, side * (LIFT.z + 1.2)), Vector3(1.0, 1.0, 1.0))


## Bloc moteur : bagues et vérins d'orientation sur chaque tuyère,
## boucliers thermiques entre elles, grilles d'évacuation, échelons.
func _build_engine_details() -> void:
	for z: float in ENGINES:
		var center := Vector3(61.0, ENGINE_Y, z)
		for k in 3:
			var t := 2.0 + k * 2.2
			var radius := lerpf(ENGINE_RADIUS * 0.7, ENGINE_RADIUS, pow(t / 8.0, 2.0)) + 0.15
			_cylinder(&"dark", center + Vector3(t, 0.0, 0.0), center + Vector3(t + 0.4, 0.0, 0.0), radius, 16)
		for angle: float in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
			var dir := Vector3(0.0, sin(angle), cos(angle))
			_cylinder(&"steel", center + dir * ENGINE_RADIUS * 0.9 + Vector3(-0.5, 0.0, 0.0), center + dir * ENGINE_RADIUS * 0.8 + Vector3(4.0, 0.0, 0.0), 0.3, 6)
	for z: float in [-11.5, 11.5]:
		_box(&"plate_dark", Vector3(63.0, ENGINE_Y, z), Vector3(5.0, 16.0, 1.0))
		for y in range(12, 28, 3):
			_box(&"steel", Vector3(65.6, y, z), Vector3(0.2, 0.2, 1.2))
	for z: float in [-31.0, 31.0]:
		for k in 5:
			_box(&"dark", Vector3(62.6, 14.0 + k * 2.6, z), Vector3(0.3, 1.6, 3.0))
	for k in 8:
		_box(&"steel", Vector3(62.4, 10.5 + k * 0.6, -35.0), Vector3(0.6, 0.06, 1.0))


## Tuyères de manœuvre en grappes de quatre aux coins avant et arrière,
## feux à éclats sur les flancs.
func _build_thrusters() -> void:
	var quads: Array[Vector3] = [
		Vector3(-55.0, 18.0, 11.2), Vector3(-55.0, 18.0, -11.2),
		Vector3(56.0, 31.0, 41.5), Vector3(56.0, 31.0, -41.5),
		Vector3(56.0, 10.0, 42.5), Vector3(56.0, 10.0, -42.5),
	]
	for at in quads:
		var out := signf(at.z)
		_box(&"plate_dark", at, Vector3(2.6, 2.6, 1.0))
		for d: Vector3 in [Vector3(0.0, 0.0, out), Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0) if at.x < 0.0 else Vector3(1.0, 0.0, 0.0)]:
			var base := at + d * 1.2
			_cylinder(&"steel", base, base + d * 0.8, 0.45 if d.y == 0.0 else 0.35, 8)
	for x: float in [-40.0, -10.0, 20.0, 50.0]:
		var sec := section(x)
		for side: float in [-1.0, 1.0]:
			_box(&"red" if side > 0.0 else &"green", Vector3(x, sec.y + 2.2, side * (sec.x + 0.4)), Vector3(0.5, 0.5, 0.3))


## Nom peint sur les deux flancs du cou (« EREBUS ») et immatriculation
## en dessous.
func _paint_name() -> void:
	var paint := _plain(Color(0.82, 0.8, 0.72), 0.8, 0.0)
	for side: float in [-1.0, 1.0]:
		for line: Array in [["EREBUS", 0.022, 15.2, 1.1], ["ER-2147  REMORQUEUR LOURD", 0.006, 12.6, 1.1]]:
			var text := MeshInstance3D.new()
			var mesh := TextMesh.new()
			mesh.text = line[0]
			mesh.font_size = 128
			mesh.pixel_size = line[1]
			mesh.depth = 0.05
			mesh.material = paint
			text.mesh = mesh
			text.name = "Name" if line[0] == "EREBUS" else "Registry"
			var x := -42.0
			text.position = Vector3(x, line[2], side * (section(x).x + float(line[3])))
			text.rotation.y = 0.0 if side > 0.0 else PI
			text.set_meta(&"built", true)
			add_child(text)
			_labels.append(text)


## Conduites extérieures : faisceaux de trois tuyaux le long des flancs du
## corps (colliers tous les 5 m), rangées de hublots, bandeau sombre sous
## le chanfrein du dessus, câbles entre les modules de vie, ailettes de
## refroidissement sur les flancs de la bosse, grilles sur le bloc moteur.
func _build_conduits() -> void:
	for side: float in [-1.0, 1.0]:
		var x := -30.0
		while x < 54.0:
			var a := section(x)
			var b := section(x + 6.0)
			for k in 3:
				var ya := a.z - chamfers(x).x - 1.6 - k * 0.7
				var yb := b.z - chamfers(x + 6.0).x - 1.6 - k * 0.7
				_cylinder(&"steel" if k == 1 else &"dark", Vector3(x, ya, side * (a.x + 0.45)), Vector3(x + 6.0, yb, side * (b.x + 0.45)), 0.28, 6)
			if int(x) % 12 == 0:
				_box(&"plate_dark", Vector3(x, a.z - chamfers(x).x - 2.3, side * (a.x + 0.4)), Vector3(0.5, 2.6, 0.9))
			x += 6.0
		# Hublots du corps, éclairés pour la plupart.
		x = -2.0
		while x < 52.0:
			var sec := section(x)
			if _rng.randf() < 0.8:
				_box(&"window", Vector3(x, sec.y + chamfers(x).y + 2.6, side * (sec.x + 0.22)), Vector3(1.0, 0.7, 0.08))
			x += 2.5
		# Bandeau sombre sous le chanfrein du dessus.
		x = -50.0
		while x < 58.0:
			var sec := section(x + 2.0)
			_box(&"grime", Vector3(x + 2.0, sec.z - chamfers(x + 2.0).x - 0.25, side * (sec.x + 0.2)), Vector3(3.9, 0.35, 0.1))
			x += 4.0
		# Ailettes sur les flancs de la bosse.
		for k in 12:
			var fx := 28.0 + k * 2.0
			_box(&"plate_dark", Vector3(fx, 33.5 + k * 0.2, side * (12.8 + k * 0.05)), Vector3(0.25, 3.0, 1.6))
		# Câbles entre les modules de vie et la bosse.
		for fx: float in [0.0, 12.0, 24.0]:
			_cylinder(&"dark", Vector3(fx, section(fx).z + 4.6, side * 15.5), Vector3(fx, section(fx).z + 2.0, side * 9.0), 0.15, 4)
	# Grilles d'évacuation sur le dessus du bloc moteur.
	for k in 6:
		_box(&"dark", Vector3(54.0 + k * 1.2, 34.1, 20.0), Vector3(0.6, 0.15, 8.0))
		_box(&"dark", Vector3(54.0 + k * 1.2, 34.1, -20.0), Vector3(0.6, 0.15, 8.0))


## Capteurs : petites coupoles et paraboles sur la bosse, forêt d'antennes
## sur le caisson avant, projecteurs sous le cou, balises sur la tour.
func _build_sensors() -> void:
	for at: Vector3 in [Vector3(-2.0, 28.0, 4.5), Vector3(6.0, 29.6, -5.0), Vector3(14.0, 31.4, 5.5)]:
		_cylinder(&"plate", at, at + Vector3(0.0, 0.8, 0.0), 1.2, 12)
		_cylinder(&"light", at + Vector3(0.0, 0.8, 0.0), at + Vector3(0.0, 1.3, 0.0), 0.9, 12)
		_cylinder(&"light", at + Vector3(0.0, 1.3, 0.0), at + Vector3(0.0, 1.6, 0.0), 0.5, 12)
	for at: Vector3 in [Vector3(-56.0, 19.6, 7.5), Vector3(-54.0, 19.8, -8.0), Vector3(-48.0, 20.0, -8.5)]:
		_cylinder(&"steel", at, at + Vector3(0.0, 3.5, 0.0), 0.12, 4)
		_box(&"dark", at + Vector3(0.0, 0.3, 0.0), Vector3(0.8, 0.6, 0.8))
	_cylinder(&"steel", Vector3(-58.0, 19.6, 6.0), Vector3(-58.0, 21.5, 6.0), 0.15, 4)
	_cylinder(&"light", Vector3(-58.4, 21.5, 6.0), Vector3(-57.6, 22.4, 6.0), 1.1, 10)
	for side: float in [-1.0, 1.0]:
		_box(&"plate_dark", Vector3(-57.0, 7.6, side * 5.5), Vector3(2.0, 0.8, 1.6))
		_box(&"lamp", Vector3(-58.05, 7.6, side * 5.5), Vector3(0.1, 0.5, 1.2))
	_box(&"red", Vector3(54.0, 61.0, -7.0), Vector3(0.6, 0.6, 0.6))
	_box(&"red", Vector3(30.0, 56.2, -2.0), Vector3(0.5, 0.5, 0.5))


## Détails de l'intérieur : conduites et chemins de câbles au plafond,
## caillebotis, mains courantes, mobilier supplémentaire de chaque pièce.
func _detail_interior() -> void:
	# Soute : grosses conduites au plafond, cabine de contrôle vitrée sur la
	# passerelle avant, râteliers d'outils, enrouleurs de tuyaux, chariot
	# élévateur, bandes de danger au pied des murs.
	for z: float in [-10.0, -8.6, 10.0]:
		_cylinder(&"steel" if z > 0.0 else &"dark", Vector3(HOLD.x, HOLD.w - 0.6, z), Vector3(HOLD.y, HOLD.w - 0.6, z), 0.35, 8)
	_box(&"panel", Vector3(5.6, 16.6, 0.0), Vector3(2.6, 3.0, 8.0))
	_box(&"window", Vector3(6.95, 17.2, 0.0), Vector3(0.05, 1.2, 7.0))
	_box(&"floor", Vector3(5.6, 15.0, 0.0), Vector3(3.0, 0.25, 8.6))
	for side: float in [-1.0, 1.0]:
		for k in 6:
			_box(&"yellow" if k % 2 == 0 else &"dark", Vector3(HOLD.x + 3.0 + k * 6.5, DECK + 0.4, side * (HOLD.z + 0.25)), Vector3(3.2, 0.8, 0.1))
		_box(&"dark", Vector3(18.0, DECK + 2.2, side * (HOLD.z + 0.2)), Vector3(6.0, 2.4, 0.2))
		for k in 7:
			_box(&"steel", Vector3(15.6 + k * 0.8, DECK + 2.0, side * (HOLD.z - 0.05)), Vector3(0.08, 1.2, 0.1))
		_cylinder(&"yellow", Vector3(36.0, DECK + 1.6, side * (HOLD.z - 0.1)), Vector3(36.0, DECK + 1.6, side * (HOLD.z - 1.0)), 0.8, 12)
		_cylinder(&"dark", Vector3(36.0, DECK + 1.6, side * (HOLD.z - 0.1)), Vector3(36.0, DECK + 1.6, side * (HOLD.z - 1.05)), 0.35, 8)
	var loader := Vector3(44.6, DECK, 6.0)
	_box(&"yellow", loader + Vector3(0.0, 0.7, 0.0), Vector3(2.4, 1.0, 1.6))
	_box(&"dark", loader + Vector3(0.4, 1.7, 0.0), Vector3(1.0, 1.0, 1.4))
	_box(&"steel", loader + Vector3(-1.4, 1.2, 0.0), Vector3(0.15, 2.4, 1.4))
	for z: float in [-0.45, 0.45]:
		_box(&"steel", loader + Vector3(-2.0, 0.1, z), Vector3(1.2, 0.08, 0.18))
	for d: Vector2 in [Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(-0.8, 0.8), Vector2(0.8, 0.8)]:
		_cylinder(&"dark", loader + Vector3(d.x, 0.3, d.y * 1.05), loader + Vector3(d.x, 0.3, d.y * 0.85), 0.3, 8)
	# Salle des machines : passerelle autour du réacteur, vannes, tuyaux.
	var core := Vector3(52.0, DECK, 0.0)
	for side: float in [-1.0, 1.0]:
		_box(&"floor", core + Vector3(0.0, 6.0, side * 3.6), Vector3(8.4, 0.2, 1.4))
		_box(&"floor", core + Vector3(side * 3.6, 6.0, 0.0), Vector3(1.4, 0.2, 5.8))
		_box(&"steel", core + Vector3(0.0, 7.0, side * 4.25), Vector3(8.4, 0.06, 0.06))
		_cylinder(&"red", Vector3(48.0, DECK + 1.4, side * 12.0), Vector3(48.2, DECK + 1.4, side * 12.0), 0.45, 10)
		_cylinder(&"steel", Vector3(46.5, DECK + 1.4, side * 12.0), Vector3(58.0, DECK + 1.4, side * 12.0), 0.3, 8)
		_cylinder(&"dark", Vector3(46.5, 19.5, side * 5.0), Vector3(58.0, 19.5, side * 5.0), 0.4, 8)
	for k in 10:
		_box(&"steel", core + Vector3(4.4, 0.6 * k + 0.3, 0.0), Vector3(0.06, 0.06, 0.8))



## Éclairage des pièces : lampes omnidirectionnelles sans ombre, teinte
## chaude dans les quartiers, froide dans la soute et les machines.
const ROOM_LIGHTS := [
	[Vector3(-56.0, 15.5, 0.0), 12.0, Color(0.9, 0.95, 1.0)],
	[Vector3(-43.0, 15.0, 0.0), 13.0, Color(0.85, 0.95, 1.0)],
	[Vector3(-30.0, 15.0, 0.0), 12.0, Color(1.0, 0.95, 0.85)],
	[Vector3(-18.0, 16.0, 0.0), 13.0, Color(1.0, 0.92, 0.8)],
	[Vector3(-5.0, 16.5, 0.0), 13.0, Color(1.0, 0.85, 0.65)],
	[Vector3(30.0, 18.0, 21.6), 16.0, Color(0.85, 0.95, 1.0)],
	[Vector3(30.0, 18.0, -21.6), 16.0, Color(1.0, 0.9, 0.7)],
	[Vector3(15.0, 19.5, 0.0), 22.0, Color(0.9, 0.95, 1.0)],
	[Vector3(35.0, 19.5, 0.0), 22.0, Color(0.9, 0.95, 1.0)],
	[Vector3(52.0, 19.0, 0.0), 16.0, Color(0.7, 0.85, 1.0)],
	[Vector3(7.0, 24.3, 0.0), 10.0, Color(1.0, 0.85, 0.7)],
	[Vector3(13.0, 24.5, 0.0), 10.0, Color(0.9, 0.95, 1.0)],
	[Vector3(21.0, 25.5, 0.0), 13.0, Color(1.0, 0.9, 0.75)],
	[Vector3(31.0, 25.5, 0.0), 13.0, Color(1.0, 0.9, 0.75)],
	[Vector3(41.0, 25.5, 0.0), 13.0, Color(1.0, 0.9, 0.75)],
	[Vector3(24.0, 45.0, 0.0), 14.0, Color(0.9, 0.95, 1.0)],
]


func _build_room_lights() -> void:
	for spec: Array in ROOM_LIGHTS:
		var lamp := OmniLight3D.new()
		lamp.position = spec[0]
		lamp.omni_range = spec[1]
		lamp.light_color = spec[2]
		lamp.light_energy = 1.4
		lamp.shadow_enabled = false
		lamp.set_meta(&"built", true)
		add_child(lamp)


## Chambre individuelle de `x0` à `x0` + `CABIN_WIDTH`, côté `side` :
## salle d'eau au fond côté avant (cloisons, porte, douche vitrée,
## toilettes, lavabo et miroir), lit le long du fond, bureau et chaise près
## de la porte, armoire, lampes.
func _cabin(x0: float, side: float) -> void:
	var back := side * 11.8
	# Salle d'eau : 2,6 m sur 3 m au fond, côté avant de la chambre.
	_wall(&"wall", Vector2(x0, side * 8.8), Vector2(x0 + 1.4, side * 8.8), UPPER, 27.0, 0.15)
	_wall(&"wall", Vector2(x0 + 2.4, side * 8.8), Vector2(x0 + 2.6, side * 8.8), UPPER, 27.0, 0.15)
	_wall(&"wall", Vector2(x0 + 1.4, side * 8.8), Vector2(x0 + 2.4, side * 8.8), UPPER + 2.3, 27.0, 0.15)
	_wall(&"wall", Vector2(x0 + 2.6, side * 8.8), Vector2(x0 + 2.6, back), UPPER, 27.0, 0.15)
	_box(&"wall", Vector3(x0 + 1.3, UPPER + 0.02, side * 10.3), Vector3(2.5, 0.04, 2.9))
	# Douche : bac, paroi vitrée, pomme.
	_box(&"steel", Vector3(x0 + 0.6, UPPER + 0.06, side * 11.1), Vector3(1.0, 0.12, 1.2))
	_box(&"cryo", Vector3(x0 + 1.15, UPPER + 1.1, side * 11.1), Vector3(0.04, 2.0, 1.2))
	_cylinder(&"steel", Vector3(x0 + 0.3, UPPER + 2.1, side * 11.5), Vector3(x0 + 0.6, UPPER + 2.1, side * 11.5), 0.12, 8)
	# Toilettes et lavabo, miroir.
	_box(&"wall", Vector3(x0 + 2.0, UPPER + 0.25, side * 11.4), Vector3(0.6, 0.5, 0.6))
	_box(&"wall", Vector3(x0 + 2.0, UPPER + 0.7, side * 11.7), Vector3(0.6, 0.6, 0.2))
	_box(&"wall", Vector3(x0 + 2.2, UPPER + 0.85, side * 9.4), Vector3(0.6, 0.15, 0.7))
	_box(&"screen", Vector3(x0 + 2.52, UPPER + 1.6, side * 9.4), Vector3(0.03, 0.7, 0.6))
	_box(&"lamp", Vector3(x0 + 1.3, 26.6, side * 10.3), Vector3(0.6, 0.1, 0.6))
	# Lit le long du fond (tête contre la cloison du fond).
	_box(&"panel", Vector3(x0 + 3.8, UPPER + 0.25, side * 9.9), Vector3(1.8, 0.5, 3.4))
	_box(&"wall", Vector3(x0 + 3.8, UPPER + 0.55, side * 9.9), Vector3(1.7, 0.12, 3.2))
	_box(&"rust", Vector3(x0 + 3.8, UPPER + 0.65, side * 11.1), Vector3(1.2, 0.15, 0.5))
	_box(&"panel", Vector3(x0 + 3.8, UPPER + 1.0, side * 11.75), Vector3(1.8, 1.2, 0.15))
	# Bureau et chaise près de la porte, armoire.
	_box(&"wall", Vector3(x0 + 3.9, UPPER + 0.75, side * 3.4), Vector3(1.6, 0.08, 0.8))
	_box(&"dark", Vector3(x0 + 3.9, UPPER + 0.37, side * 3.4), Vector3(1.4, 0.7, 0.1))
	_box(&"screen", Vector3(x0 + 3.9, UPPER + 1.2, side * 3.1), Vector3(0.7, 0.45, 0.04))
	_seat(Vector3(x0 + 3.9, UPPER, side * 4.3), side)
	_box(&"panel", Vector3(x0 + 0.5, UPPER + 1.1, side * 6.5), Vector3(0.8, 2.2, 2.0))
	_box(&"lamp", Vector3(x0 + 3.3, 26.6, side * 6.5), Vector3(1.0, 0.1, 1.0))


## Hauteur du plafond des pièces avant du pont haut (la coque y est plus
## basse qu'au-dessus des chambres).
const FORE_CEILING := 25.3


## Armurerie, à l'avant du pont haut (x 4 à 10), où arrive l'ascenseur de
## la soute : râteliers de fusils le long de la cloison avant, casiers à
## équipement et mannequins de gilets le long des flancs, caisses de
## munitions, établi d'entretien au milieu, grille de sécurité.
func _build_armory() -> void:
	_box(&"floor", Vector3(7.0, UPPER - 0.15, 0.0), Vector3(6.0, 0.3, 24.0))
	# Râteliers : panneaux sombres, fusils debout, bandeau rouge.
	for k in 4:
		var z := -9.0 + k * 6.0
		if absf(z) < 1.0:
			continue
		_box(&"dark", Vector3(4.4, UPPER + 1.3, z), Vector3(0.3, 2.4, 4.6))
		for g in 8:
			var at := Vector3(4.65, UPPER + 1.1, z - 1.9 + g * 0.54)
			_box(&"plate_dark", at, Vector3(0.12, 1.1, 0.08))
			_box(&"plate_dark", at + Vector3(0.06, 0.15, 0.0), Vector3(0.14, 0.25, 0.06))
		_box(&"red", Vector3(4.58, UPPER + 2.55, z), Vector3(0.04, 0.08, 4.4))
	_box(&"dark", Vector3(4.4, UPPER + 1.3, 3.0), Vector3(0.3, 2.4, 4.6))
	for g in 6:
		_box(&"plate_dark", Vector3(4.65, UPPER + 1.0 + (g % 2) * 0.8, 1.2 + (g >> 1) * 1.6), Vector3(0.15, 0.25, 1.2))
	for side: float in [-1.0, 1.0]:
		# Casiers à équipement le long du flanc.
		for k in 3:
			_box(&"panel", Vector3(7.4 + k * 0.95, UPPER + 1.1, side * 11.5), Vector3(0.85, 2.2, 0.7))
			_box(&"amber", Vector3(7.4 + k * 0.95, UPPER + 1.6, side * 11.13), Vector3(0.1, 0.1, 0.03))
		# Mannequins de gilets pare-balles et casques.
		for k in 2:
			var at := Vector3(6.0 + k * 1.6, UPPER, side * 8.6)
			_cylinder(&"steel", at, at + Vector3(0.0, 1.2, 0.0), 0.05, 6)
			_box(&"plate_dark", at + Vector3(0.0, 1.4, 0.0), Vector3(0.5, 0.7, 0.35))
			_cylinder(&"plate_dark", at + Vector3(0.0, 1.85, 0.0), at + Vector3(0.0, 2.1, 0.0), 0.15, 8)
		# Caisses de munitions.
		for k in 3:
			_box(&"rust" if k % 2 == 0 else &"plate_dark", Vector3(9.2, UPPER + 0.3 + (k >> 1) * 0.6, side * (5.5 + (k % 2) * 1.0)), Vector3(0.9, 0.6, 0.9))
	# Établi d'entretien et lampe au-dessus.
	_box(&"panel", Vector3(7.0, UPPER + 0.45, 0.0), Vector3(1.4, 0.9, 3.6))
	_box(&"steel", Vector3(7.0, UPPER + 0.92, 0.0), Vector3(1.4, 0.05, 3.6))
	_box(&"plate_dark", Vector3(7.0, UPPER + 1.0, -0.6), Vector3(0.15, 0.12, 1.0))
	_box(&"lamp", Vector3(7.0, FORE_CEILING - 0.3, 0.0), Vector3(1.0, 0.1, 3.0))
	for z: float in [-7.0, 7.0]:
		_box(&"lamp", Vector3(7.0, FORE_CEILING - 0.3, z), Vector3(1.4, 0.1, 1.4))
	# Cloison grillagée vers la salle de conférence, porte au milieu.
	_wall_z(10.0, -12.0, 12.0, UPPER, FORE_CEILING, 1.6)
	for k in 10:
		_box(&"steel", Vector3(9.8, (UPPER + FORE_CEILING) * 0.5, -11.0 + k * 2.4 if absf(-11.0 + k * 2.4) > 1.2 else 11.5), Vector3(0.06, FORE_CEILING - UPPER, 0.06))


## Salle de conférence (x 10 à 16) pour établir les plans d'attaque :
## longue table à carte tactique lumineuse et douze sièges, mur d'écrans
## à chaque bout, tableau de mission, pupitre de l'orateur.
func _build_conference() -> void:
	_box(&"floor", Vector3(13.0, UPPER - 0.15, 0.0), Vector3(6.0, 0.3, 24.0))
	_box(&"wall", Vector3(13.0, UPPER + 0.75, -1.5), Vector3(2.4, 0.1, 13.0))
	_box(&"dark", Vector3(13.0, UPPER + 0.38, -1.5), Vector3(1.2, 0.75, 11.0))
	_box(&"screen", Vector3(13.0, UPPER + 0.81, -1.5), Vector3(1.6, 0.03, 10.0))
	for k in 3:
		_box(&"amber", Vector3(13.0 + (k - 1) * 0.4, UPPER + 0.83, -5.0 + k * 3.2), Vector3(0.2, 0.02, 0.2))
	for k in 6:
		var z := -6.5 + k * 2.0
		_seat(Vector3(11.4, UPPER, z), 1.0)
		_seat(Vector3(14.6, UPPER, z), -1.0)
	# Bout de table : siège du chef de mission ; murs d'écrans aux deux bouts.
	_seat(Vector3(13.0, UPPER, -8.8), 1.0)
	for side: float in [-1.0, 1.0]:
		_box(&"dark", Vector3(13.0, UPPER + 2.0, side * 11.7), Vector3(5.0, 2.6, 0.2))
		_box(&"screen" if side < 0.0 else &"amber", Vector3(13.0, UPPER + 2.0, side * 11.58), Vector3(4.6, 2.2, 0.04))
	# Tableau de mission sur la cloison arrière, pupitre de l'orateur.
	_box(&"wall", Vector3(15.8, UPPER + 1.8, -7.0), Vector3(0.1, 1.6, 3.0))
	for k in 4:
		_box(&"red" if k == 2 else &"dark", Vector3(15.74, UPPER + 1.4 + (k % 2) * 0.6, -8.0 + (k >> 1) * 1.6), Vector3(0.03, 0.3, 0.4))
	_box(&"panel", Vector3(13.0, UPPER + 0.6, 10.0), Vector3(0.8, 1.2, 0.6))
	_box(&"screen", Vector3(13.0, UPPER + 1.22, 9.85), Vector3(0.6, 0.04, 0.3))
	for z: float in [-6.0, -1.5, 3.0]:
		_box(&"lamp", Vector3(13.0, FORE_CEILING - 0.3, z), Vector3(1.2, 0.1, 2.0))

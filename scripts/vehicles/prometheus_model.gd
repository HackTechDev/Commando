@tool
class_name PrometheusModel
extends FacetModel
## Vaisseau Prometheus construit en code, en formes géométriques simples
## (prismes octogonaux, cylindres à facettes, pavés), comme le convertible :
## les gros volumes et les cotes de la maquette STL
## (`CommandoAsset/vehicles/prometheus`), la livrée des photos. Coque, quatre
## nacelles moteur sur leurs bras, jambes sous chaque nacelle et plateforme
## ventrale, chacune sur son pivot. Repère : nez vers -X, haut +Y, tribord
## -Z ; posé, les pieds au sol (Y = 0). 111 m de long.
##
## Deux configurations et la bascule de l'une à l'autre (`flight`, 0 posé,
## 1 en vol) :
## - posé (la maquette) : nacelles dressées (entrée d'air en haut, tuyère
##   vers le sol), jambes déployées, plateforme descendue jusqu'au sol ;
## - en vol (les photos) : plateforme remontée, jambes repliées, nacelles
##   basculées d'un quart de tour (entrée d'air vers l'avant), bras inclinés
##   (avant vers le bas, arrière vers le haut), tuyères allumées.

## Pivots relevés sur la maquette (1 unité = 20 m) : nacelles (x, hauteur de
## la rotule), écart de la rotule et de l'emplanture du bras à l'axe, haut
## des jambes ; plateforme (m).
const UNIT := 20.0
const PODS := [Vector2(-0.45, 1.02), Vector2(1.76, 1.03)]
const POD_Y := 1.66
const ARM_ROOT := 0.78
const LEG_TOP := 0.62
## Pivot de la plateforme posée : tablier au ras du sol (dessus à
## `DECK_LOW`), qui remonte de `LIFT_RISE` jusqu'au plancher de la soute.
const LIFT_PIVOT := Vector3(10.0, 2.4, 0.0)

## Bascule : inclinaison des bras en vol (degrés, avant vers le bas,
## arrière vers le haut) ; montée de la
## plateforme (m) ; durée par défaut (s).
const ARM_ROLL := 32.0
## Bras télescopiques : allongement en vol (m), pour décaler les nacelles en
## hauteur comme sur les photos (la lame de la maquette est courte).
const ARM_EXTEND := 9.0
## Jambes repliées (degrés) : la cuisse se relève vers l'extérieur jusqu'à
## l'horizontale, la jambe se replie dessous vers la tuyère.
const HIP_FOLD := 55.0
const KNEE_FOLD := -130.0
const LIFT_RISE := 14.4
const TRANSITION_TIME := 9.0
## Étapes de la bascule (début, fin, en part de `flight`) : plateforme et
## jambes, nacelles, bras, tuyères.
const STAGE_GEAR := Vector2(0.0, 0.3)
const STAGE_PODS := Vector2(0.25, 0.75)
const STAGE_ARMS := Vector2(0.6, 1.0)
const STAGE_GLOW := Vector2(0.7, 1.0)

## Intérieur (m, repère du modèle) : dessus du tablier en bas, plancher
## de la soute (tablier en haut), soute (x, z), puits de la plateforme,
## plancher du poste de pilotage (mezzanine) et son emprise, galerie qui y
## monte le long du flanc bâbord (début, fin en x ; z de son bord intérieur
## et largeur), ventre de la coque au-dessus des vérins.
const DECK_LOW := 0.6
## Largeur des rives inclinées du tablier (m).
const LIP := 3.0
const HOLD_FLOOR := 15.0
const HOLD := Rect2(-20.0, -12.0, 58.0, 24.0)
const SHAFT := Rect2(-1.5, -8.5, 23.0, 17.0)
const COCKPIT_FLOOR := 23.0
const COCKPIT := Rect2(-20.0, -12.0, 12.0, 24.0)
const GALLERY := Vector4(35.0, -8.0, 9.0, 3.0)
const BELLY := 8.6
## Mobilier (boîtes, repère du modèle ; aussi des obstacles) : pupitres
## du poste face aux hublots, rangements et caisses de la soute (portes
## latérales dégagées).
const INTERIOR_PROPS: Array[AABB] = [
	AABB(Vector3(-19.8, 23.0, -9.0), Vector3(1.4, 1.1, 18.0)),
	AABB(Vector3(-17.0, 23.0, 7.6), Vector3(7.0, 1.1, 1.4)),
	AABB(Vector3(-17.0, 23.0, -11.8), Vector3(7.0, 1.1, 1.4)),
	AABB(Vector3(-9.0, 15.0, -11.8), Vector3(7.0, 2.4, 1.2)),
	AABB(Vector3(30.0, 15.0, -11.8), Vector3(7.5, 2.0, 1.6)),
	AABB(Vector3(33.0, 15.0, 2.0), Vector3(4.0, 2.2, 4.0)),
	AABB(Vector3(34.5, 15.0, -5.0), Vector3(3.0, 1.6, 4.0)),
]
## Portes latérales (une par flanc, au ras du plancher) : x de début, bas,
## largeur, hauteur (m) ; seuil qui prolonge le plancher jusqu'au bord.
const DOOR := Rect2(-15.2, 15.0, 4.4, 7.3)
const DOOR_SILL := 15.7
## Coupe de la coque (soute occupée) : hauteur au-dessus du plancher ;
## volume coupé (x de début et de fin, demi-largeur).
const CUT_ABOVE := 2.6
const CUT_REGION := Vector3(-24.6, 40.5, 15.65)
const INTERIOR := Color(0.42, 0.43, 0.41)

## Coque : sections octogonales (x, demi-largeur, bas, haut, chanfrein du
## haut, chanfrein du bas), en m. Le nez est un plateau large posé sur une
## quille étroite (sa section en champignon) ; le corps, un caisson arrondi
## qui s'affine vers la queue.
const NOSE_DECK := [
	[-55.7, 4.5, 18.6, 21.0, 1.2, 1.0],
	[-50.0, 7.5, 17.6, 23.6, 2.0, 2.2],
	[-42.0, 12.0, 19.0, 28.0, 3.5, 3.5],
	[-34.0, 12.4, 19.5, 31.0, 4.0, 3.5],
	[-26.5, 11.0, 19.0, 30.0, 4.0, 3.0],
]
const NOSE_KEEL := [
	[-50.0, 2.0, 16.5, 19.0, 0.5, 0.5],
	[-46.0, 4.0, 12.5, 21.0, 1.0, 2.0],
	[-30.0, 5.2, 11.5, 21.0, 1.0, 2.5],
	[-26.0, 4.6, 13.0, 21.0, 1.0, 2.0],
]
const BODY := [
	[-24.5, 12.5, 10.5, 29.5, 4.5, 4.0],
	[-16.0, 15.0, 7.0, 30.5, 5.0, 5.0],
	[-4.0, 15.5, 5.5, 30.0, 5.0, 5.5],
	[2.0, 15.2, 8.8, 29.0, 4.5, 3.5],
	[24.0, 15.2, 8.6, 28.5, 4.5, 3.5],
	[40.0, 14.0, 5.0, 24.2, 4.0, 3.5],
	[48.0, 9.5, 8.4, 23.0, 3.5, 2.5],
	[55.7, 6.0, 7.0, 19.0, 2.5, 2.0],
]
## Nacelle (repère de la rotule, posée : axe vertical, entrée d'air en haut) :
## anneaux (hauteur, rayon), décalage du centre vers la coque, tuyère.
const POD_RINGS := [
	Vector2(-8.4, 7.4), Vector2(-3.0, 8.8), Vector2(3.6, 9.5), Vector2(9.0, 8.6),
	Vector2(12.4, 7.0), Vector2(14.3, 4.6),
]
const POD_INWARD := 2.2
const POD_SIDES := 12
## Ventilateur de l'entrée d'air : hauteur sur la nacelle, vitesse à plein
## régime (rad/s).
const FAN_HEIGHT := 14.75
const FAN_SPEED := 9.0
## Tuyère (repère de la nacelle, sous la rotule) : centre, rayon (m).
const NOZZLE := Vector3(0.0, -16.6, 0.0)
const NOZZLE_RADIUS := 3.0
## Flamme des tuyères : longueur au ralenti et à plein régime (m), lueur
## (énergie, portée).
const FLAME_LENGTH := Vector2(3.0, 11.0)
const FLAME_LIGHT := 3.0
const FLAME_LIGHT_RANGE := 22.0

## Livrée : immatriculation peinte sur les flancs.
const REGISTRATION := "PR-07"
## Feux : éclat des feux anticollision (s) et période, éclat double des
## flashs blancs ; projecteurs d'atterrissage (portée, ouverture, énergie,
## allumage en s).
const BEACON_PERIOD := 1.2
const BEACON_FLASH := 0.15
const STROBE_PERIOD := 1.6
const STROBE_FLASH := 0.06
const SEARCH_RANGE := 140.0
const SEARCH_ANGLE := 24.0
const SEARCH_ENERGY := 8.0
const SEARCH_FADE := 1.5

const WHITE := Color(0.74, 0.75, 0.73)
const GREY := Color(0.55, 0.56, 0.55)
const DARK := Color(0.13, 0.14, 0.11)
const YELLOW := Color(0.86, 0.70, 0.12)
const STEEL := Color(0.32, 0.33, 0.33)
const GLASS := Color(0.08, 0.1, 0.12)
const GLOW := Color(1.0, 0.72, 0.4)

## Configuration affichée dans l'éditeur (et au départ).
@export var in_flight: bool = false:
	set(value):
		in_flight = value
		flight = 1.0 if value else 0.0

## 0 posé, 1 en vol (bascule en cours entre les deux).
## Régime des moteurs (0 à 1, piloté par le Prometheus) : rotation des
## ventilateurs, flamme des tuyères.
var power: float = 0.0
var flight: float = 0.0:
	set(value):
		flight = clampf(value, 0.0, 1.0)
		_pose()

var _arms: Array[Node3D] = []
var _mounts: Array[Node3D] = []
var _slides: Array[Node3D] = []
## Centre de chaque nacelle (repère de sa bascule).
var _centers: Array[Vector3] = []
var _tilts: Array[Node3D] = []
var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
## Axe de repliage de chaque jambe (repère de la nacelle).
var _leg_axes: Array[Vector3] = []
var _glows: Array[MeshInstance3D] = []
## Ventilateurs des entrées d'air, qui tournent avec le régime.
var _fans: Array[Node3D] = []
## Flammes des tuyères et leur lueur.
var _flames: Array[MeshInstance3D] = []
var _heats: Array[OmniLight3D] = []
## Feux anticollision rouges, flashs blancs, projecteurs d'atterrissage.
var _beacons: Array[Node3D] = []
var _strobes: Array[Node3D] = []
var _searchlights: Array[SpotLight3D] = []
var _clock: float = 0.0
var _wrecked: bool = false
## Projecteurs d'atterrissage allumés (piloté par le Prometheus).
var landing_lights: bool = false
var _lift: Node3D
## Rampe d'accès (tablier en bas) et vérins entre tablier et ventre.
var _jacks: Array[MeshInstance3D] = []
## Plateforme montée hors vol (0 au sol, 1 au plancher de la soute) ; la
## bascule en vol la monte aussi.
var lift_up: float = 0.0:
	set(value):
		lift_up = clampf(value, 0.0, 1.0)
		_pose()
## Coque coupée au-dessus de cette hauteur (m, repère du modèle ; INF :
## entière), dans `CUT_REGION`.
var cut_height: float = INF:
	set(value):
		cut_height = value
		_apply_cut()
## Portes latérales ouvertes (trou dans la coque, battants effacés).
var doors_open: bool = false:
	set(value):
		doors_open = value
		_apply_cut()
var _hull_mesh: MeshInstance3D
var _cut_materials: Array[ShaderMaterial] = []
var _glow_material: StandardMaterial3D
var _tween: Tween


func _ready() -> void:
	_build()
	_pose()


## Centre de la nacelle `index` (monde), pour les collisions en vol.
func pod_center(index: int) -> Vector3:
	return _tilts[index].to_global(_centers[index])


## Épave : couleurs assombries et noircies, tuyères éteintes.
func set_wrecked() -> void:
	for key: StringName in _materials:
		var material := _materials[key] as StandardMaterial3D
		material.albedo_color = material.albedo_color.darkened(0.6).lerp(Color(0.08, 0.07, 0.06), 0.3)
		material.emission_enabled = false
	for glow in _glows:
		glow.visible = false
	_wrecked = true
	_sync_cut_materials()
	for light in _searchlights:
		light.visible = false
	_update_flames()


## Bascule vers la configuration en vol (`to_flight`) ou posée en
## `duration` secondes (aussitôt si 0) ; renvoie le Tween (null si aussitôt).
func transition(to_flight: bool, duration: float = TRANSITION_TIME) -> Tween:
	if _tween:
		_tween.kill()
		_tween = null
	var from := flight
	in_flight = to_flight
	var goal := 1.0 if to_flight else 0.0
	if duration <= 0.0:
		flight = goal
		return null
	# `in_flight` a posé la configuration d'arrivée : on repart d'où l'on
	# était, durée au prorata du chemin qui reste (bascule interrompue).
	flight = from
	var left := absf(goal - from)
	_tween = create_tween()
	_tween.tween_property(self, "flight", goal, duration * maxf(left, 0.01))
	return _tween


## Vrai pendant une bascule.
func is_transitioning() -> bool:
	return _tween != null and _tween.is_running()


func _build() -> void:
	for child in get_children():
		if child.has_meta(&"built"):
			remove_child(child)
			child.queue_free()
	_arms.clear()
	_mounts.clear()
	_slides.clear()
	_centers.clear()
	_tilts.clear()
	_hips.clear()
	_knees.clear()
	_leg_axes.clear()
	_glows.clear()
	_fans.clear()
	_jacks.clear()
	_cut_materials.clear()
	_flames.clear()
	_heats.clear()
	_beacons.clear()
	_strobes.clear()
	_searchlights.clear()
	_wrecked = false
	_materials = {
		&"hull": _plain(WHITE, 0.7, 0.1),
		&"grey": _plain(GREY, 0.7, 0.2),
		&"dark": _plain(DARK, 0.8, 0.1),
		&"yellow": _plain(YELLOW, 0.6, 0.0),
		&"steel": _plain(STEEL, 0.5, 0.6),
		&"glass": _plain(GLASS, 0.15, 0.3),
		&"hole": _plain(Color(0.05, 0.05, 0.05), 1.0, 0.0),
		&"red": _glow(Color(1.0, 0.15, 0.1)),
		&"green": _glow(Color(0.2, 1.0, 0.3)),
		&"lamp": _glow(Color(1.0, 0.97, 0.88)),
		&"floor": _plain(INTERIOR, 0.85, 0.2),
		&"screen": _glow(Color(0.35, 0.8, 1.0)),
		&"soot": _stain(Color(0.06, 0.055, 0.05, 0.55)),
		&"grime": _stain(Color(0.32, 0.27, 0.2, 0.32)),
	}
	_glow_material = StandardMaterial3D.new()
	_glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_material.albedo_color = GLOW
	_glow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_build_hull()
	_detail_hull()
	_livery_hull()
	_hull_mesh = _commit("Hull")
	_hull_mesh.set_meta(&"built", true)
	_make_cuttable(_hull_mesh)
	_build_interior()
	_commit("Interior").set_meta(&"built", true)
	_build_jacks()
	_build_lights()
	_lift = _pivot(self, "Lift", LIFT_PIVOT)
	_build_lift()
	_livery_lift()
	_commit("Mesh", _lift)
	for i in 4:
		var pod: Vector2 = PODS[i / 2]
		# Tribord (-Z) pour les nacelles paires.
		var side := -1.0 if i % 2 == 0 else 1.0
		var arm := _pivot(self, "Arm%d" % i, Vector3(pod.x, pod.y, side * ARM_ROOT) * UNIT)
		_build_arm(side)
		_commit("Mesh", arm)
		# Coulisse du bras (allongée en vol), puis la rotule, qui garde la
		# nacelle d'aplomb.
		var slide := _pivot(arm, "Slide", Vector3(0.0, 0.0, side * (POD_Y - ARM_ROOT) * UNIT))
		_build_slide(side)
		_commit("Mesh", slide)
		var mount := _pivot(slide, "PodMount", Vector3.ZERO)
		var tilt := _pivot(mount, "Tilt", Vector3.ZERO)
		var center := Vector3(-1.0, 0.0, -side * POD_INWARD)
		_build_pod(center, side)
		_detail_pod(center, side)
		_livery_pod(center, side)
		_commit("Mesh", tilt)
		var strobe := _lamp(tilt, "Strobe", center + Vector3(0.0, 3.6, side * 9.6), Vector3(0.6, 0.6, 0.6), &"lamp")
		_strobes.append(strobe)
		var fan := _pivot(tilt, "Fan", center + Vector3.UP * FAN_HEIGHT)
		_build_fan()
		_commit("Mesh", fan)
		_fans.append(fan)
		var legs := _pivot(tilt, "Legs", Vector3(0.0, (LEG_TOP - pod.y) * UNIT, 0.0))
		_build_legs(legs, legs.position, center, pod.y * UNIT)
		var glow := MeshInstance3D.new()
		glow.name = "Glow"
		var disc := CylinderMesh.new()
		disc.top_radius = NOZZLE_RADIUS
		disc.bottom_radius = NOZZLE_RADIUS * 0.85
		disc.height = 0.4
		disc.radial_segments = 24
		glow.mesh = disc
		glow.material_override = _glow_material
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.position = center + NOZZLE + Vector3.DOWN * 0.3
		tilt.add_child(glow)
		_build_flame(tilt, center + NOZZLE)
		_arms.append(arm)
		_mounts.append(mount)
		_centers.append(center + Vector3.UP * 3.0)
		_slides.append(slide)
		_tilts.append(tilt)
		_glows.append(glow)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock += delta
	if power > 0.0:
		for fan in _fans:
			fan.rotate_y(FAN_SPEED * power * delta)
	_update_flames()
	# Feux anticollision et flashs, moteurs en marche ; projecteurs.
	var lit := power > 0.02 and not _wrecked
	for k in _beacons.size():
		_beacons[k].visible = lit and not _beacons[k].get_meta(&"cut", false) and fmod(_clock + k * BEACON_PERIOD * 0.5, BEACON_PERIOD) < BEACON_FLASH
	var phase := fmod(_clock, STROBE_PERIOD)
	for strobe in _strobes:
		strobe.visible = lit and (phase < STROBE_FLASH or (phase > 0.2 and phase < 0.2 + STROBE_FLASH))
	var target := SEARCH_ENERGY if landing_lights and not _wrecked else 0.0
	for light in _searchlights:
		light.light_energy = move_toward(light.light_energy, target, SEARCH_ENERGY / SEARCH_FADE * delta)
		light.visible = light.light_energy > 0.01


func _pivot(parent: Node3D, node_name: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = at
	node.set_meta(&"built", true)
	parent.add_child(node)
	return node


## Anneaux d'une suite de sections de coque (`NOSE_DECK`, `BODY`…).
## `offset` déplace le tout (bas-flancs).
static func _sections(rows: Array, offset: Vector3 = Vector3.ZERO) -> Array[PackedVector3Array]:
	var rings: Array[PackedVector3Array] = []
	for row: Array in rows:
		rings.append(FacetModel.ring(Vector3(row[0], 0.0, 0.0) + offset, Vector3.BACK, Vector3.UP, row[1], row[2], row[3], row[4], row[5]))
	return rings


func _build_hull() -> void:
	# Facettes d'un anneau `ring` : 7 le dessus, 0 et 6 les chanfreins du
	# haut, 1 et 5 les flancs, 2 et 4 les chanfreins du bas, 3 le dessous.
	# Nez : dessus et haut des flancs noir olive.
	_loft(_sections(NOSE_DECK), func(_s: int, i: int) -> StringName:
		return &"dark" if i in [7, 0, 6] else &"hull")
	_loft(_sections(NOSE_KEEL))
	# Corps : dos noir jusqu'aux nacelles avant, plateau du milieu clair,
	# arrière du dos noir jusqu'à la queue.
	_loft(_sections(BODY), func(s: int, i: int) -> StringName:
		if i == 7 and s != 3:
			return &"dark"
		return &"hull")
	# Col entre le nez et le corps, en retrait.
	_box(&"grey", Vector3(-25.5, 21.0, 0.0), Vector3(3.0, 15.0, 19.0))
	# Chevron jaune au bord d'attaque du plateau du nez, verrière dessous.
	for s in [-1.0, 1.0]:
		_quad(&"yellow", Vector3(-53.0, 22.9, s * 4.0), Vector3(-41.0, 28.6, s * 12.2), Vector3(-39.6, 28.7, s * 12.2), Vector3(-51.6, 23.0, s * 4.0), Vector3(-45.0, 0.0, s * 8.0))
		_quad(&"glass", Vector3(-55.75, 19.3, s * 2.8), Vector3(-55.75, 20.4, s * 2.8), Vector3(-50.05, 22.2, s * 6.6), Vector3(-50.05, 19.8, s * 6.6), Vector3(-40.0, 20.0, 0.0))
	# Repère du cockpit (jaune) sur le plateau du nez, barre en T derrière.
	_box(&"yellow", Vector3(-38.5, 31.05, 0.0), Vector3(8.0, 0.2, 7.0))
	_box(&"yellow", Vector3(-28.8, 30.25, -4.5), Vector3(3.0, 0.2, 5.0))
	# Bosse du poste de pilotage, sur le dos.
	_loft(_sections([
		[-22.0, 6.0, 29.0, 32.0, 2.0, 0.0],
		[-12.0, 7.0, 29.0, 33.5, 2.5, 0.0],
		[-4.0, 5.0, 29.0, 32.0, 2.0, 0.0],
	]), func(_s: int, i: int) -> StringName:
		return &"dark" if i in [7, 0, 6] else &"grey")
	_box(&"yellow", Vector3(-10.0, 32.0, 0.0), Vector3(1.6, 3.2, 14.4))
	# Bas-flancs entre les nacelles (de part et d'autre du corps), plaques
	# sombres sur le dessus.
	for s in [-1.0, 1.0]:
		_loft(_sections([
			[2.0, 4.6, 15.0, 25.0, 1.8, 1.5],
			[25.0, 4.6, 15.0, 25.0, 1.8, 1.5],
		], Vector3(0.0, 0.0, s * 19.6)), func(_s: int, i: int) -> StringName:
			return &"grey" if i == 7 else &"hull")
		# Emplantures des bras : blocs sur les flancs.
		for pod: Vector2 in PODS:
			_box(&"grey", Vector3(pod.x * UNIT, pod.y * UNIT, s * 14.8), Vector3(10.0, 7.0, 3.0))
		# Rangées de hublots et trappes sombres le long des flancs.
		_box(&"dark", Vector3(-12.0, 21.0, s * 15.55), Vector3(16.0, 1.2, 0.2))
		_box(&"dark", Vector3(36.0, 18.0, s * 14.1), Vector3(8.0, 6.0, 0.2))
	# Trois capots ronds sur le milieu du dos (moteurs), sombres.
	_cylinder(&"grey", Vector3(6.0, 29.5, 0.0), Vector3(26.0, 29.5, 0.0), 3.2, 8)
	for s in [-1.0, 1.0]:
		_cylinder(&"grey", Vector3(8.0, 28.6, s * 8.5), Vector3(24.0, 28.6, s * 8.5), 2.4, 8)
	# Trappes arrondies sur l'arrière du dos, claires.
	for s in [-1.0, 1.0]:
		_cylinder(&"hull", Vector3(34.0, 25.2, s * 3.2), Vector3(42.0, 25.2, s * 3.2), 2.0, 8)
	# Quille sous l'arrière du corps.
	_box(&"grey", Vector3(30.5, 7.2, 0.0), Vector3(19.0, 4.8, 16.0))
	# Tuyères de queue.
	for s in [-1.0, 0.0, 1.0]:
		_cylinder(&"steel", Vector3(55.0, 10.0, s * 3.0), Vector3(57.0, 10.0, s * 3.0), 1.4, 8)
	# Antennes du dos.
	_cylinder(&"steel", Vector3(-12.0, 33.0, 4.0), Vector3(-12.0, 40.0, 4.0), 0.3, 6)
	_cylinder(&"steel", Vector3(8.0, 32.0, -3.0), Vector3(8.0, 38.0, -3.0), 0.25, 6)


## Plateforme ventrale (repère de son pivot, descendue) : tablier, garde-
## corps, vérins qui la relient au ventre.
func _build_lift() -> void:
	# Tablier (repère du pivot : dessus à `DECK_LOW` posé).
	var top := DECK_LOW - LIFT_PIVOT.y
	var size := Vector3(SHAFT.size.x, 1.2, SHAFT.size.y)
	_box(&"grey", Vector3(0.0, top - 0.6, 0.0), size)
	_box(&"dark", Vector3(0.0, top + 0.02, 0.0), Vector3(size.x - 4.0, 0.06, size.z - 4.0))
	# Rives inclinées tout autour, pour monter du sol de tous côtés.
	var ground := top - DECK_LOW
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var lip := LIP
	for s: float in [-1.0, 1.0]:
		_quad(&"grey", Vector3(s * hx, top, -hz), Vector3(s * hx, top, hz), Vector3(s * (hx + lip), ground, hz + lip), Vector3(s * (hx + lip), ground, -hz - lip), Vector3(0, ground - 2.0, 0))
		_quad(&"grey", Vector3(-hx, top, s * hz), Vector3(hx, top, s * hz), Vector3(hx + lip, ground, s * (hz + lip)), Vector3(-hx - lip, ground, s * (hz + lip)), Vector3(0, ground - 2.0, 0))
	# Anneaux d'arrimage sur le tablier.
	for x: float in [-7.0, 0.0, 7.0]:
		for z: float in [-5.5, 5.5]:
			_box(&"steel", Vector3(x, top + 0.08, z), Vector3(0.6, 0.12, 0.6))


## Vérins entre le tablier et le ventre (étirés selon la hauteur du
## tablier, cachés quand il est dans la soute).
func _build_jacks() -> void:
	for x: float in [-6.0, 6.0]:
		for z: float in [-5.0, 5.0]:
			var jack := MeshInstance3D.new()
			jack.name = "Jack"
			var tube := CylinderMesh.new()
			tube.top_radius = 0.7
			tube.bottom_radius = 0.7
			tube.height = 1.0
			tube.radial_segments = 8
			tube.rings = 1
			tube.material = _materials[&"steel"]
			jack.mesh = tube
			jack.position = Vector3(LIFT_PIVOT.x + x, 0.0, z)
			jack.set_meta(&"built", true)
			add_child(jack)
			_jacks.append(jack)


## Intérieur (non coupé) : planchers de la soute autour du puits, galerie
## et poste de pilotage (pupitres, sièges), mobilier, lampes murales.
func _build_interior() -> void:
	var slab := 0.4
	var front := Rect2(HOLD.position.x, HOLD.position.y, SHAFT.position.x - HOLD.position.x, HOLD.size.y)
	var rear := Rect2(SHAFT.end.x, HOLD.position.y, HOLD.end.x - SHAFT.end.x, HOLD.size.y)
	for r: Rect2 in [front, rear]:
		_box(&"floor", Vector3(r.get_center().x, HOLD_FLOOR - slab * 0.5, r.get_center().y), Vector3(r.size.x, slab, r.size.y))
	var width := HOLD.end.y - SHAFT.end.y
	for s: float in [-1.0, 1.0]:
		_box(&"floor", Vector3(SHAFT.get_center().x, HOLD_FLOOR - slab * 0.5, s * (SHAFT.end.y + width * 0.5)), Vector3(SHAFT.size.x, slab, width))
		# Bandes de danger au bord du puits.
		_hazard(Vector3(SHAFT.get_center().x, HOLD_FLOOR, s * (SHAFT.end.y + 0.5)), Vector3.RIGHT, Vector3(0, 0, s), Vector3.UP, SHAFT.size.x, 1.0)
	for x: float in [SHAFT.position.x - 0.5, SHAFT.end.x + 0.5]:
		_hazard(Vector3(x, HOLD_FLOOR, 0.0), Vector3.BACK, Vector3.RIGHT if x > 0.0 else Vector3.LEFT, Vector3.UP, SHAFT.size.y, 1.0)
	# Poste de pilotage : plancher, garde-corps au bord (ouvert sur la
	# galerie), pupitres face aux hublots, sièges.
	_box(&"floor", Vector3(COCKPIT.get_center().x, COCKPIT_FLOOR - slab * 0.5, COCKPIT.get_center().y), Vector3(COCKPIT.size.x, slab, COCKPIT.size.y))
	var rail_x := COCKPIT.end.x - 0.15
	var rail_to := GALLERY.z
	_box(&"steel", Vector3(rail_x, COCKPIT_FLOOR + 1.0, (COCKPIT.position.y + rail_to) * 0.5), Vector3(0.12, 0.12, rail_to - COCKPIT.position.y))
	var post := COCKPIT.position.y
	while post <= rail_to:
		_box(&"steel", Vector3(rail_x, COCKPIT_FLOOR + 0.5, post), Vector3(0.12, 1.0, 0.12))
		post += 3.0
	for prop: AABB in INTERIOR_PROPS:
		_box(&"dark" if prop.size.y < 1.5 else &"grey", prop.get_center(), prop.size)
		if prop.position.y >= COCKPIT_FLOOR - 0.1:
			# Écrans sur le dessus des pupitres.
			_box(&"screen", prop.get_center() + Vector3(0, prop.size.y * 0.5 + 0.03, 0), Vector3(prop.size.x * 0.7, 0.04, prop.size.z * 0.8))
	for z: float in [-3.0, 0.0, 3.0]:
		var seat := Vector3(-15.5 if z != 0.0 else -12.0, COCKPIT_FLOOR, z)
		_box(&"dark", seat + Vector3(0, 0.45, 0), Vector3(0.9, 0.2, 0.9))
		_box(&"dark", seat + Vector3(0.4, 1.0, 0), Vector3(0.15, 1.1, 0.9))
		_cylinder(&"steel", seat, seat + Vector3(0, 0.4, 0), 0.12, 6)
	# Galerie : pente le long du flanc bâbord, garde-corps côté soute.
	var a := Vector3(GALLERY.x, HOLD_FLOOR, GALLERY.z + GALLERY.w * 0.5)
	var b := Vector3(GALLERY.y, COCKPIT_FLOOR, GALLERY.z + GALLERY.w * 0.5)
	var along := b - a
	var tilt := Basis(Vector3.BACK, -atan2(along.y, -along.x))
	_obox(&"floor", (a + b) * 0.5 - tilt.y * 0.2, tilt, Vector3(along.length(), 0.4, GALLERY.w))
	var inner := Vector3(0, 0, -GALLERY.w * 0.5)
	_cylinder(&"steel", a + inner + Vector3.UP, b + inner + Vector3.UP, 0.07, 6)
	for k in 9:
		var p := a.lerp(b, float(k) / 8.0) + inner
		_cylinder(&"steel", p, p + Vector3.UP, 0.06, 6)
	# Seuils des portes latérales, bordés de jaune.
	for s: float in [-1.0, 1.0]:
		var sill_z := s * (HOLD.end.y + (DOOR_SILL - HOLD.end.y) * 0.5)
		_box(&"floor", Vector3(DOOR.get_center().x, HOLD_FLOOR - 0.2, sill_z), Vector3(DOOR.size.x, 0.4, DOOR_SILL - HOLD.end.y))
		_box(&"yellow", Vector3(DOOR.get_center().x, HOLD_FLOOR + 0.01, s * (DOOR_SILL - 0.2)), Vector3(DOOR.size.x, 0.03, 0.3))
	# Lampes murales, sous la coupe.
	for x: float in [-4.0, 10.0, 24.0, 34.0]:
		for s: float in [-1.0, 1.0]:
			_box(&"lamp", Vector3(x, HOLD_FLOOR + 2.2, s * (HOLD.end.y - 0.05)), Vector3(1.2, 0.3, 0.1))


## Bras en lame (repère de son emplanture) jusqu'à la rotule de la nacelle.
func _build_arm(side: float) -> void:
	var length := (POD_Y - ARM_ROOT) * UNIT
	_box(&"hull", Vector3(0.0, 1.0, side * length * 0.45), Vector3(9.0, 3.0, length * 0.9))
	_box(&"dark", Vector3(0.0, 2.55, side * length * 0.45), Vector3(6.0, 0.15, length * 0.8))
	# Contrefiche sous la lame.
	_cylinder(&"steel", Vector3(0.0, -3.0, side * 1.0), Vector3(0.0, 0.0, side * length * 0.8), 0.9, 8)
	# Bout de la lame : collier de la coulisse.
	_box(&"grey", Vector3(0.0, 0.4, side * length * 0.9), Vector3(9.6, 3.8, 1.6))
	# Vérins jumeaux sur la lame, gaines dessous.
	for x in [-2.6, 2.6]:
		_cylinder(&"steel", Vector3(x, 3.0, side * 1.5), Vector3(x, 3.0, side * (length - 4.5)), 0.5, 6)
		_cylinder(&"grey", Vector3(x, 3.0, side * 1.5), Vector3(x, 3.0, side * length * 0.45), 0.8, 6)
	_cylinder(&"dark", Vector3(-3.6, -0.8, side * 2.0), Vector3(-3.6, -0.8, side * (length - 4.0)), 0.35, 6)


## Coulisse du bras (repère de son bout, à la rotule) : poutre plus mince
## qui rentre dans la lame, rotule au bout.
func _build_slide(side: float) -> void:
	var back := ARM_EXTEND + 4.0
	_box(&"steel", Vector3(0.0, 0.6, -side * back * 0.5), Vector3(6.4, 2.2, back))
	_box(&"yellow", Vector3(0.0, 1.75, -side * 1.6), Vector3(6.0, 0.1, 1.2))
	_cylinder(&"grey", Vector3(-4.2, 0.0, 0.0), Vector3(4.2, 0.0, 0.0), 3.0, 12)
	_cylinder(&"dark", Vector3(-4.5, 0.0, 0.0), Vector3(4.5, 0.0, 0.0), 1.6, 8)


## Nacelle posée (repère de la rotule) : fût à facettes, capot clair, dôme
## d'entrée d'air noir barré de jaune, tuyère dessous.
func _build_pod(center: Vector3, side: float) -> void:
	var rings: Array[PackedVector3Array] = []
	for r: Vector2 in POD_RINGS:
		var points := PackedVector3Array()
		for k in POD_SIDES:
			var angle := TAU * (k + 0.5) / POD_SIDES
			points.append(center + Vector3(cos(angle) * r.y, r.x, sin(angle) * r.y))
		rings.append(points)
	_loft(rings, func(s: int, _i: int) -> StringName:
		return &"dark" if s >= POD_RINGS.size() - 2 else &"hull")
	# Bandeau gris au plus large, bande jaune en travers du dôme.
	_cylinder(&"grey", center + Vector3(0.0, 2.6, 0.0), center + Vector3(0.0, 4.6, 0.0), 9.8, POD_SIDES)
	_cylinder(&"dark", center + Vector3(0.0, 14.2, 0.0), center + Vector3(0.0, 14.45, 0.0), 4.7, POD_SIDES)
	# Tuyère sous le fût, repère jaune au bout.
	_cylinder(&"steel", center + Vector3(0.0, -8.4, 0.0), center + Vector3(0.0, -14.5, 0.0), 3.8, 10)
	_cylinder(&"yellow", center + Vector3(0.0, -14.5, 0.0), center + Vector3(0.0, -16.6, 0.0), 3.4, 10)


## Quatre jambes en diagonale sous la nacelle (repère de la rotule, sol à
## `-height`), articulées : la cuisse (et ses vérins) pivote à la hanche, la
## jambe et le sabot au genou. Chaque pièce est construite autour de son
## pivot, sous `legs` (dont la position est `legs_at` dans ce repère).
func _build_legs(legs: Node3D, legs_at: Vector3, center: Vector3, height: float) -> void:
	var ground := -height
	var top := (LEG_TOP * UNIT) - height
	for k in 4:
		var angle := TAU * (k + 0.5) / 4.0
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var across := Vector3(-out.z, 0.0, out.x)
		var hip := center + out * 6.0 + Vector3.UP * (top - 0.5)
		var knee := center + out * 9.5 + Vector3.UP * (ground + 7.0)
		var ankle := center + out * 10.0 + Vector3.UP * (ground + 1.6)
		# Hanche : chape, cuisse, vérins de part et d'autre.
		_cylinder(&"dark", across * -1.6, across * 1.6, 1.3, 8)
		_cylinder(&"grey", Vector3.ZERO, knee - hip, 1.4, 8)
		for t in [-1.7, 1.7]:
			var side: Vector3 = across * t
			_cylinder(&"grey", side + (knee - hip) * 0.05, side + (knee - hip) * 0.5, 0.6, 6)
			_cylinder(&"steel", side + (knee - hip) * 0.5, side + (knee - hip) * 0.92, 0.4, 6)
		var hip_node := _pivot(legs, "Hip%d" % k, hip - legs_at)
		_commit("Mesh", hip_node)
		# Genou : rotule, jambe, sabot à orteils.
		_box(&"grey", Vector3.ZERO, Vector3(2.8, 2.8, 2.8))
		_cylinder(&"steel", Vector3.ZERO, ankle - knee, 1.0, 8)
		_box(&"dark", center + out * 10.6 + Vector3.UP * (ground + 0.6) - knee, Vector3(4.6, 1.2, 4.6))
		for t in [-1.4, 1.4]:
			_box(&"steel", center + out * 13.2 + across * t + Vector3.UP * (ground + 0.35) - knee, Vector3(1.3, 0.7, 1.3))
		var knee_node := _pivot(hip_node, "Knee", knee - hip)
		_commit("Mesh", knee_node)
		_hips.append(hip_node)
		_knees.append(knee_node)
		_leg_axes.append(across)


## Pavé orienté (`basis`, colonnes unitaires) de centre `center`.
func _obox(key: StringName, center: Vector3, basis: Basis, size: Vector3) -> void:
	var h := size * 0.5
	var c: Array[Vector3] = []
	for i in 8:
		c.append(center + basis * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	for face: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		_quad(key, c[face[0]], c[face[1]], c[face[2]], c[face[3]], center)


## Couronne d'axe vertical (rayons intérieur et extérieur) entre `y0` et `y1`.
func _annulus(key: StringName, center: Vector3, y0: float, y1: float, inner: float, outer: float, sides: int) -> void:
	for k in sides:
		var a := TAU * (k + 0.5) / sides
		var b := TAU * (k + 1.5) / sides
		var da := Vector3(cos(a), 0.0, sin(a))
		var db := Vector3(cos(b), 0.0, sin(b))
		var lo := center + Vector3.UP * y0
		var hi := center + Vector3.UP * y1
		var mid := center + Vector3.UP * ((y0 + y1) * 0.5) + (da + db).normalized() * (inner + outer) * 0.5
		_quad(key, lo + da * outer, lo + db * outer, hi + db * outer, hi + da * outer, mid)
		_quad(key, lo + da * inner, lo + db * inner, hi + db * inner, hi + da * inner, mid)
		_quad(key, hi + da * inner, hi + db * inner, hi + db * outer, hi + da * outer, mid)


## Hauteur et demi-largeur du dessus du plateau du nez à l'abscisse `x`.
static func _nose_top(x: float) -> Vector2:
	for k in NOSE_DECK.size() - 1:
		var a: Array = NOSE_DECK[k]
		var b: Array = NOSE_DECK[k + 1]
		if x <= b[0]:
			var t := inverse_lerp(a[0], b[0], x)
			return Vector2(lerpf(a[3], b[3], t), lerpf(a[1], b[1], t) * 0.55)
	return Vector2(NOSE_DECK[-1][3], NOSE_DECK[-1][1] * 0.55)


## Bande peinte sur le dessus du nez, de `x0` à `x1`, centrée à la part
## `ratio` de la demi-largeur du dessus (elle suit l'évasement du nez).
func _nose_stripe(key: StringName, x0: float, x1: float, ratio: float, width: float) -> void:
	var steps := 6
	for k in steps:
		var xa := lerpf(x0, x1, float(k) / steps)
		var xb := lerpf(x0, x1, float(k + 1) / steps)
		var ta := _nose_top(xa)
		var tb := _nose_top(xb)
		var za := ta.y * ratio
		var zb := tb.y * ratio
		var h := width * 0.5
		_quad(key, Vector3(xa, ta.x + 0.06, za - h), Vector3(xb, tb.x + 0.06, zb - h), Vector3(xb, tb.x + 0.06, zb + h), Vector3(xa, ta.x + 0.06, za + h), Vector3((xa + xb) * 0.5, -10.0, (za + zb) * 0.5))


## Détails de la coque : bandes du nez, visière, aileron de menton, nacelle
## de capteurs, hublots, lignes de panneaux, grilles, tuyères ventrales,
## feux.
func _detail_hull() -> void:
	# Deux bandes jaunes le long du nez, raccord en travers.
	for ratio in [-0.62, 0.62]:
		_nose_stripe(&"yellow", -52.0, -27.0, ratio, 0.8)
	_nose_stripe(&"yellow", -33.0, -31.5, 0.0, 9.2)
	# Visière sombre au bout du nez, phares dessous.
	_box(&"hole", Vector3(-55.8, 18.9, 0.0), Vector3(0.5, 0.9, 7.6))
	for z in [-2.4, 2.4]:
		_box(&"lamp", Vector3(-53.0, 17.4, z), Vector3(0.8, 0.3, 0.8))
	# Aileron sous le menton.
	_obox(&"hull", Vector3(-49.0, 14.0, 0.0), Basis(Vector3.BACK, deg_to_rad(-35.0)), Vector3(2.4, 7.5, 0.5))
	# Nacelle de capteurs sur le flanc tribord, mât d'antenne à bâbord.
	_cylinder(&"hull", Vector3(-18.0, 23.5, -17.0), Vector3(-8.0, 23.5, -17.0), 2.2, 10)
	_cylinder(&"dark", Vector3(-19.5, 23.5, -17.0), Vector3(-18.0, 23.5, -17.0), 1.6, 10)
	_box(&"grey", Vector3(-13.0, 23.5, -15.8), Vector3(5.0, 1.2, 1.4))
	_cylinder(&"steel", Vector3(-14.0, 30.0, 14.0), Vector3(-14.0, 44.0, 14.0), 0.35, 6)
	_cylinder(&"steel", Vector3(-12.5, 30.0, 14.0), Vector3(-12.5, 40.0, 14.0), 0.25, 6)
	for s in [-1.0, 1.0]:
		# Hublots du poste et du pont, en rangée.
		for k in 7:
			_box(&"glass", Vector3(-21.0 + k * 2.4, 25.5, s * 15.36), Vector3(1.2, 1.0, 0.2))
		# Lignes de panneaux sur les flancs du corps.
		for y in [13.0, 25.0]:
			_box(&"grey", Vector3(8.0, y, s * 15.32), Vector3(60.0, 0.25, 0.15))
		for x in [-18.0, -8.0, 30.0, 38.0]:
			_box(&"grey", Vector3(x, 19.0, s * 15.32), Vector3(0.25, 12.0, 0.15))
		# Grilles à l'avant des bas-flancs (lames) et volets sur leur côté.
		_box(&"hole", Vector3(1.95, 20.0, s * 19.6), Vector3(0.2, 6.0, 6.0))
		for k in 6:
			_box(&"steel", Vector3(1.8, 17.5 + k * 1.0, s * 19.6), Vector3(0.15, 0.3, 6.0))
		# Porte latérale : cadre, battant, poignée, marche.
		_box(&"grey", Vector3(-13.0, 18.0, s * 15.34), Vector3(4.6, 8.6, 0.12))
		_box(&"dark", Vector3(-13.0, 18.0, s * 15.42), Vector3(4.0, 8.0, 0.1))
		_box(&"yellow", Vector3(-11.6, 18.0, s * 15.5), Vector3(0.3, 1.0, 0.1))
		_box(&"steel", Vector3(-13.0, 13.4, s * 15.8), Vector3(3.6, 0.25, 1.0))
		# Tuyauteries le long du bas du corps, colliers.
		for y in [14.2, 15.2]:
			_cylinder(&"steel", Vector3(-8.0, y, s * 15.65), Vector3(1.5, y, s * 15.65), 0.32, 6)
		for x in [-6.0, -2.0]:
			_box(&"grey", Vector3(x, 14.7, s * 15.5), Vector3(0.5, 1.8, 0.5))
		# Coude qui monte vers la prise d'air du dos.
		_cylinder(&"steel", Vector3(-8.0, 15.2, s * 15.65), Vector3(-8.0, 24.0, s * 15.65), 0.32, 6)
		for k in 5:
			_box(&"dark", Vector3(8.0 + k * 3.2, 20.0, s * 24.25), Vector3(1.6, 5.0, 0.2))
		# Prises d'air ovales en haut des flancs, à l'avant du dos.
		_cylinder(&"hole", Vector3(-6.0, 27.5, s * 10.0), Vector3(1.5, 27.5, s * 10.0), 1.8, 8)
		_cylinder(&"grey", Vector3(-7.0, 27.5, s * 10.0), Vector3(-6.0, 27.5, s * 10.0), 2.3, 8)
		# Feux de position : rouge à bâbord (+Z), vert à tribord.
		_box(&"red" if s > 0.0 else &"green", Vector3(14.0, 25.2, s * 24.4), Vector3(1.2, 0.5, 0.5))
	# Trappe du dos (cadre, battant), grille d'extraction.
	_box(&"grey", Vector3(-1.0, 29.72, 0.0), Vector3(5.0, 0.12, 5.0))
	_box(&"dark", Vector3(-1.0, 29.8, 0.0), Vector3(4.4, 0.1, 4.4))
	_box(&"yellow", Vector3(-1.0, 29.88, 1.6), Vector3(1.2, 0.08, 0.3))
	_box(&"hole", Vector3(33.0, 26.12, 0.0), Vector3(4.0, 0.12, 6.0))
	for k in 5:
		_box(&"steel", Vector3(31.4 + k * 0.8, 26.2, 0.0), Vector3(0.22, 0.12, 6.0))
	# Capots du dos : nervures, ouïes.
	for k in 6:
		_box(&"dark", Vector3(8.0 + k * 3.2, 32.75, 0.0), Vector3(0.6, 0.3, 3.6))
	for s in [-1.0, 1.0]:
		_box(&"steel", Vector3(16.0, 31.0, s * 8.5), Vector3(14.0, 0.3, 0.8))
	# Antenne parabolique sur l'arrière du dos.
	_cylinder(&"steel", Vector3(30.0, 28.5, 0.0), Vector3(30.0, 31.0, 0.0), 0.4, 6)
	_cylinder(&"hull", Vector3(30.0, 31.0, 0.0), Vector3(30.0, 31.6, 0.0), 2.4, 10)
	# Quatre tuyères sous la queue.
	for z in [-4.5, -1.5, 1.5, 4.5]:
		_cylinder(&"steel", Vector3(38.0, 6.6, z), Vector3(46.5, 6.6, z), 1.35, 8)
		_cylinder(&"hole", Vector3(46.5, 6.6, z), Vector3(46.7, 6.6, z), 0.9, 8)
	# Cloisons de la soute (intérieures, vues en coupe).
	for x in [HOLD.position.x - 0.1, HOLD.end.x + 0.1]:
		_box(&"floor", Vector3(x, 22.0, 0.0), Vector3(0.2, 14.0, HOLD.size.y + 2.0))
	# Feu blanc de queue.
	_box(&"lamp", Vector3(55.9, 18.0, 0.0), Vector3(0.4, 0.5, 1.2))


## Détails d'une nacelle : entrée d'air (lèvre jaune, ventilateur, barre
## jaune), capot noir sur le dos (le haut en vol), bidons et nervures sur le
## flanc extérieur, jupe de tubes autour de la tuyère.
func _detail_pod(center: Vector3, side: float) -> void:
	_annulus(&"yellow", center, 14.0, 15.0, 4.3, 5.3, POD_SIDES)
	# Fond de l'entrée d'air (sous le ventilateur), croisillon fixe.
	_cylinder(&"hole", center + Vector3(0.0, 13.6, 0.0), center + Vector3(0.0, 13.8, 0.0), 4.4, POD_SIDES)
	_box(&"yellow", center + Vector3(0.0, 15.15, 0.0), Vector3(10.4, 0.35, 0.9))
	# Grille d'aération sur le flanc intérieur : fond noir, lames.
	var inner := center + Vector3(0.0, 4.5, -side * 9.15)
	_box(&"hole", inner, Vector3(5.0, 4.0, 0.2))
	for k in 5:
		_box(&"steel", inner + Vector3(0.0, -1.6 + k * 0.8, -side * 0.12), Vector3(5.0, 0.22, 0.12))
	# Tuyauterie : collecteur qui relie les bidons, descente vers la tuyère.
	_cylinder(&"steel", center + Vector3(-3.4, 5.0, side * 10.9), center + Vector3(3.4, 5.0, side * 10.9), 0.35, 6)
	_cylinder(&"steel", center + Vector3(3.4, 5.0, side * 10.9), center + Vector3(5.5, -7.0, side * 8.0), 0.35, 6)
	# Trappe de visite sur le fût : cadre, poignée.
	var hatch := center + Vector3(-8.68, -2.0, 0.0)
	_box(&"grey", hatch, Vector3(0.12, 4.0, 4.4))
	_box(&"dark", hatch + Vector3(-0.08, 0.0, 0.0), Vector3(0.1, 3.4, 3.8))
	_box(&"yellow", hatch + Vector3(-0.15, 0.0, 1.2), Vector3(0.1, 0.9, 0.3))
	# Capot noir, du côté qui devient le dessus en vol (+X).
	_box(&"dark", center + Vector3(8.6, 6.5, 0.0), Vector3(2.2, 11.0, 8.0))
	_box(&"yellow", center + Vector3(9.75, 10.5, 0.0), Vector3(0.1, 1.0, 8.0))
	# Bidons sur le flanc extérieur (`side`), coiffés d'un cône.
	for dx in [-3.4, 0.0, 3.4]:
		var base := center + Vector3(dx, -6.0, side * 9.4)
		_cylinder(&"hull", base, base + Vector3.UP * 12.0, 1.3, 8)
		_cylinder(&"grey", base + Vector3.UP * 12.0, base + Vector3.UP * 13.2, 0.8, 8)
		_cylinder(&"steel", base + Vector3.UP * 13.2, base + Vector3.UP * 14.4, 0.25, 6)
	# Nervures du fût.
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0 + PI * 0.25
		var d := Vector3(cos(a), 0.0, sin(a))
		_obox(&"grey", center + d * 9.05 + Vector3.UP * -2.0, Basis(Vector3.UP, -a), Vector3(1.2, 9.0, 0.9))
	# Jupe : tubes entre le fût et la tuyère.
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var d := Vector3(cos(a), 0.0, sin(a))
		_cylinder(&"steel", center + d * 6.2 + Vector3.UP * -8.0, center + d * 4.2 + Vector3.UP * -13.5, 0.4, 6)
	_annulus(&"grey", center, -13.0, -12.2, 3.7, 4.6, 10)


## Dessus du tablier (m, repère du modèle).
func deck_top() -> float:
	return _lift.position.y - LIFT_PIVOT.y + DECK_LOW if _lift else DECK_LOW


## Remplace les matériaux de la coque par leur version coupable (même
## rendu, faces intérieures visibles quand on coupe).
func _make_cuttable(mesh_instance: MeshInstance3D) -> void:
	var mesh := mesh_instance.mesh
	for i in mesh.get_surface_count():
		var source := mesh.surface_get_material(i) as StandardMaterial3D
		if source == null:
			continue
		var material := ShaderMaterial.new()
		material.shader = _cut_shader(source.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
		material.set_meta(&"source", source)
		mesh_instance.set_surface_override_material(i, material)
		_cut_materials.append(material)
	_sync_cut_materials()
	_apply_cut()


func _sync_cut_materials() -> void:
	for material in _cut_materials:
		var source := material.get_meta(&"source") as StandardMaterial3D
		material.set_shader_parameter(&"albedo", source.albedo_color)
		material.set_shader_parameter(&"roughness", source.roughness)
		material.set_shader_parameter(&"metallic", source.metallic)
		material.set_shader_parameter(&"emission", source.emission if source.emission_enabled else Color.BLACK)
		material.set_shader_parameter(&"emission_energy", source.emission_energy_multiplier)
		material.set_shader_parameter(&"inside", Color(0.05, 0.05, 0.05) if _wrecked else INTERIOR.darkened(0.35))
		material.set_shader_parameter(&"region", CUT_REGION)


func _apply_cut() -> void:
	for material in _cut_materials:
		material.set_shader_parameter(&"cut_y", cut_height if is_finite(cut_height) else 1.0e9)
		material.set_shader_parameter(&"door", Vector4(DOOR.position.x, DOOR.end.x, DOOR.position.y, DOOR.end.y))
		material.set_shader_parameter(&"door_open", 1.0 if doors_open else 0.0)
	# Feu du dos (sur la bosse du poste) caché en coupe.
	if not _beacons.is_empty():
		_beacons[0].set_meta(&"cut", is_finite(cut_height))


static var _shaders: Dictionary = {}


## Matériau de coque coupable : faces intérieures teintées, fragments
## au-dessus de `cut_y` dans `region` (x de début, x de fin, demi-largeur)
## écartés.
static func _cut_shader(alpha: bool) -> Shader:
	if _shaders.has(alpha):
		return _shaders[alpha]
	var shader := Shader.new()
	var code := PackedStringArray([
		"shader_type spatial;",
		"render_mode cull_disabled%s;" % (", depth_draw_opaque" if alpha else ""),
		"uniform vec4 albedo : source_color = vec4(1.0);",
		"uniform float roughness = 0.7;",
		"uniform float metallic = 0.0;",
		"uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);",
		"uniform float emission_energy = 1.0;",
		"uniform vec4 inside : source_color = vec4(0.3, 0.3, 0.3, 1.0);",
		"uniform float cut_y = 1.0e9;",
		"uniform vec3 region = vec3(0.0);",
		"uniform vec4 door = vec4(0.0);",
		"uniform float door_open = 0.0;",
		"varying vec3 local_position;",
		"void vertex() {",
		"	local_position = VERTEX;",
		"}",
		"void fragment() {",
		"	if (local_position.y > cut_y && local_position.x > region.x && local_position.x < region.y && abs(local_position.z) < region.z) {",
		"		discard;",
		"	}",
		"	if (door_open > 0.5 && local_position.x > door.x && local_position.x < door.y && local_position.y > door.z && local_position.y < door.w && abs(local_position.z) > 13.0) {",
		"		discard;",
		"	}",
		"	ALBEDO = FRONT_FACING ? albedo.rgb : inside.rgb;",
		"	ROUGHNESS = roughness;",
		"	METALLIC = metallic;",
		"	EMISSION = FRONT_FACING ? emission.rgb * emission_energy : vec3(0.0);",
		"	ALPHA = albedo.a;" if alpha else "",
		"}",
	])
	shader.code = "\n".join(code)
	_shaders[alpha] = shader
	return shader


## Matériau de salissure : couleur translucide, sans ombre portée.
static func _stain(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


## Demi-largeur du corps à l'abscisse `x` (table `BODY`).
static func _body_half(x: float) -> float:
	for k in BODY.size() - 1:
		var a: Array = BODY[k]
		var b: Array = BODY[k + 1]
		if x <= b[0]:
			return lerpf(a[1], b[1], clampf((x - a[0]) / (b[0] - a[0]), 0.0, 1.0))
	return BODY[BODY.size() - 1][1]


## Bande de danger : chevrons jaunes et noirs inclinés, sur le plan de
## normale `normal`, de `length` le long de `along` et `width` en travers.
func _hazard(origin: Vector3, along: Vector3, across: Vector3, normal: Vector3, length: float, width: float) -> void:
	var count := maxi(int(round(length / width)), 2)
	var step := length / count
	var lean := width * 0.6
	var start := origin - along * length * 0.5 - across * width * 0.5 + normal * 0.03
	for k in count:
		var a := start + along * (k * step)
		var b := a + along * step
		var top := across * width + along * lean
		var key := &"yellow" if k % 2 == 0 else &"dark"
		_quad(key, a, b, b + top, a + top, origin - normal)


## Pictogramme de danger : triangle jaune bordé de noir, point
## d'exclamation, sur le plan de normale `normal` (`up` : le haut).
func _warning(center: Vector3, normal: Vector3, up: Vector3, size: float) -> void:
	var right := up.cross(normal).normalized()
	var lift := normal * 0.04
	var corners := func(scale: float, offset: Vector3) -> Array[Vector3]:
		var h := size * scale
		return [center + offset + up * h * 0.6, center + offset - up * h * 0.4 - right * h * 0.58, center + offset - up * h * 0.4 + right * h * 0.58]
	var outer: Array[Vector3] = corners.call(1.0, lift)
	var inner: Array[Vector3] = corners.call(0.78, lift * 1.6)
	_tri(&"dark", outer[0], outer[1], outer[2], center - normal)
	_tri(&"yellow", inner[0], inner[1], inner[2], center - normal)
	var mark := center + lift * 2.2
	_obox(&"dark", mark + up * size * 0.08, Basis(right, up, normal), Vector3(size * 0.09, size * 0.32, 0.02))
	_obox(&"dark", mark - up * size * 0.2, Basis(right, up, normal), Vector3(size * 0.09, size * 0.08, 0.02))


## Immatriculation peinte (texte plat) sur la face de normale `normal`.
func _paint_number(parent: Node3D, at: Vector3, normal: Vector3, height: float, up: Vector3 = Vector3.UP) -> void:
	var label := Label3D.new()
	label.name = "Registration"
	label.text = REGISTRATION
	label.font_size = 128
	label.pixel_size = height / 128.0
	label.outline_size = 0
	label.modulate = DARK
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.position = at
	label.basis = Basis.looking_at(-normal, up)
	label.set_meta(&"built", true)
	parent.add_child(label)


## Livrée de la coque : immatriculation, bandes de danger autour de la
## plateforme, pictogrammes, salissures (suie derrière les capots
## moteurs, crasse au bas des flancs et sur la rampe).
func _livery_hull() -> void:
	for s in [-1.0, 1.0]:
		# Immatriculation sur le dessus des bas-flancs (lisible d'en haut),
		# pictogramme à l'avant de leur flanc, près de la grille.
		_paint_number(self, Vector3(13.5, 25.04, s * 19.6), Vector3.UP, 2.4, Vector3(0.0, 0.0, -1.0))
		_warning(Vector3(4.3, 20.3, s * 24.42), Vector3(0.0, 0.0, s), Vector3.UP, 2.6)
		# Crasse au bas des flancs, par tronçons de la table `BODY`.
		for k in range(1, 5):
			var a: Array = BODY[k]
			var b: Array = BODY[k + 1]
			var za: float = s * (float(a[1]) + 0.04)
			var zb: float = s * (float(b[1]) + 0.04)
			_quad(&"grime", Vector3(a[0], 12.2, za), Vector3(b[0], 12.2, zb), Vector3(b[0], 14.2, zb), Vector3(a[0], 14.2, za), Vector3(0.0, 13.0, 0.0))
	# Suie derrière les trois capots ronds du dos (dessus en pente).
	for z in [-8.5, 0.0, 8.5]:
		var w := 2.2 if z == 0.0 else 1.6
		var y0 := 29.0 if z == 0.0 else 28.55
		_quad(&"soot", Vector3(26.0, y0 + 0.05, z - w), Vector3(26.0, y0 + 0.05, z + w), Vector3(36.0, 25.33, z + w * 0.6), Vector3(36.0, 25.33, z - w * 0.6), Vector3(30.0, 0.0, z))
	# Suie sous les quatre tuyères de queue.
	_box(&"soot", Vector3(42.0, 5.25, 0.0), Vector3(9.0, 0.05, 12.0))


## Livrée de la plateforme : bandes de danger sur le bord avant du tablier
## et au pied de la rampe, crasse sur la rampe.
func _livery_lift() -> void:
	var top := DECK_LOW - LIFT_PIVOT.y
	for x in [-1.0, 1.0]:
		_hazard(Vector3(x * (SHAFT.size.x * 0.5 - 0.8), top, 0.0), Vector3.BACK, Vector3(-x, 0, 0), Vector3.UP, SHAFT.size.y, 1.4)
	_quad(&"grime", Vector3(-9.0, top + 0.05, -3.0), Vector3(-9.0, top + 0.05, 3.0), Vector3(9.0, top + 0.05, 3.0), Vector3(9.0, top + 0.05, -3.0), Vector3(0, top - 5.0, 0))


## Livrée d'une nacelle : pictogramme sur le capot noir, suie autour de la
## tuyère, numéro de nacelle.
func _livery_pod(center: Vector3, side: float) -> void:
	_warning(center + Vector3(9.72, 5.0, 0.0), Vector3.RIGHT, Vector3.UP, 3.4)
	_annulus(&"soot", center, -8.38, -8.3, 3.9, 7.5, 12)


## Feux anticollision (dessus du poste, haut de la queue) et projecteurs
## d'atterrissage (sous le nez, sous les bas-flancs), éteints au départ.
func _build_lights() -> void:
	_beacons.append(_lamp(self, "Beacon", Vector3(-12.0, 33.7, 0.0), Vector3(0.9, 0.5, 0.9), &"red"))
	_beacons.append(_lamp(self, "Beacon", Vector3(50.0, 23.2, 0.0), Vector3(0.9, 0.5, 0.9), &"red"))
	for spot: Vector3 in [Vector3(-52.0, 16.5, 0.0), Vector3(8.0, 14.6, -19.6), Vector3(8.0, 14.6, 19.6)]:
		var light := SpotLight3D.new()
		light.name = "Searchlight"
		light.position = spot
		# Vers le bas, un peu vers l'avant (-X).
		light.basis = Basis.looking_at(Vector3(-0.45, -1.0, 0.0).normalized(), Vector3.LEFT)
		light.spot_range = SEARCH_RANGE
		light.spot_angle = SEARCH_ANGLE
		light.spot_attenuation = 0.6
		light.light_color = Color(1.0, 0.96, 0.85)
		light.light_energy = 0.0
		light.shadow_enabled = false
		light.visible = false
		light.set_meta(&"built", true)
		add_child(light)
		_searchlights.append(light)


## Flamme de tuyère (cône orange additif, pointe vers le bas du repère de
## la nacelle) et sa lueur, sous `at`.
func _build_flame(tilt: Node3D, at: Vector3) -> void:
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	var cone := CylinderMesh.new()
	# Hauteur 1 : l'échelle en Y donne la longueur.
	cone.top_radius = NOZZLE_RADIUS * 0.85
	cone.bottom_radius = 0.2
	cone.height = 1.0
	cone.radial_segments = 16
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	flame.mesh = cone
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(1.0, 0.5, 0.15, 0.8)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame.material_override = material
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.position = at
	flame.visible = false
	flame.set_meta(&"built", true)
	tilt.add_child(flame)
	_flames.append(flame)
	var heat := OmniLight3D.new()
	heat.name = "Heat"
	heat.light_color = Color(1.0, 0.55, 0.2)
	heat.omni_range = FLAME_LIGHT_RANGE
	heat.shadow_enabled = false
	heat.position = at + Vector3.DOWN * 3.0
	heat.visible = false
	heat.set_meta(&"built", true)
	tilt.add_child(heat)
	_heats.append(heat)


## Flammes selon le régime, qui vacillent ; éteintes à l'arrêt ou en épave.
func _update_flames() -> void:
	var lit := power > 0.05 and not _wrecked
	for k in _flames.size():
		var flame := _flames[k]
		flame.visible = lit
		_heats[k].visible = lit
		if not lit:
			continue
		var flicker := 1.0 + 0.12 * sin(_clock * 31.0 + k * 1.7) + 0.08 * sin(_clock * 57.0 + k)
		var length := lerpf(FLAME_LENGTH.x, FLAME_LENGTH.y, power) * flicker
		flame.scale = Vector3(1.0, length, 1.0)
		flame.position.y = NOZZLE.y - length * 0.5
		_heats[k].light_energy = FLAME_LIGHT * power * flicker


## Petit feu (pavé lumineux), caché au départ.
func _lamp(parent: Node3D, node_name: String, at: Vector3, size: Vector3, key: StringName) -> MeshInstance3D:
	var lamp := MeshInstance3D.new()
	lamp.name = node_name
	var cube := BoxMesh.new()
	cube.size = size
	lamp.mesh = cube
	lamp.material_override = _materials[key]
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.position = at
	lamp.visible = false
	lamp.set_meta(&"built", true)
	parent.add_child(lamp)
	return lamp


## Ventilateur (repère de son moyeu) : pales vrillées, moyeu.
func _build_fan() -> void:
	_cylinder(&"grey", Vector3(0.0, -0.35, 0.0), Vector3(0.0, 0.55, 0.0), 1.2, 8)
	for k in 10:
		var a := TAU * k / 10.0
		var basis := Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 0.5)
		_obox(&"steel", Vector3(cos(a), 0.0, sin(a)) * 2.7, basis, Vector3(3.0, 0.15, 1.1))


## Avancement (0 à 1, adouci) de l'étape `stage` pour `flight`.
func _stage(stage: Vector2) -> float:
	return smoothstep(stage.x, stage.y, flight)


func _pose() -> void:
	if _arms.is_empty():
		return
	var gear := _stage(STAGE_GEAR)
	var pods := _stage(STAGE_PODS)
	var arms := _stage(STAGE_ARMS)
	var glow := _stage(STAGE_GLOW)
	var deck := maxf(gear, lift_up)
	_lift.position = LIFT_PIVOT + Vector3.UP * LIFT_RISE * deck
	var deck_top := DECK_LOW + LIFT_RISE * deck
	for jack in _jacks:
		var length := BELLY - deck_top
		jack.visible = length > 0.3
		jack.scale = Vector3(1.0, maxf(length, 0.01), 1.0)
		jack.position.y = deck_top + length * 0.5
	# La jambe se replie au genou un peu après que la cuisse s'est relevée.
	var hip_fold := deg_to_rad(HIP_FOLD) * smoothstep(0.0, 0.8, gear)
	var knee_fold := deg_to_rad(KNEE_FOLD) * smoothstep(0.15, 1.0, gear)
	for k in _hips.size():
		_hips[k].basis = Basis(_leg_axes[k], hip_fold)
		_knees[k].basis = Basis(_leg_axes[k], knee_fold)
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var rear := i >= 2
		# Arrière vers le haut, avant vers le bas : tribord (-Z) monte quand
		# on tourne dans le sens positif autour de X.
		var roll := deg_to_rad(ARM_ROLL) * arms * (1.0 if rear else -1.0) * -side
		_arms[i].rotation.x = roll
		_slides[i].position.z = side * ((POD_Y - ARM_ROOT) * UNIT + ARM_EXTEND * arms)
		# La nacelle reste d'aplomb sur son bras incliné.
		_mounts[i].rotation.x = -roll
		# Entrée d'air (le haut) vers l'avant (-X).
		_tilts[i].rotation.z = PI * 0.5 * pods
		_glows[i].visible = glow > 0.01
	_glow_material.albedo_color = Color(GLOW, glow * 0.9)

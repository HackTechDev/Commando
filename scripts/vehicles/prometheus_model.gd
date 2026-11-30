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
const LIFT_PIVOT := Vector3(10.0, 8.6, 0.0)

## Bascule : inclinaison des bras en vol (degrés, avant vers le bas,
## arrière vers le haut) ; jambes repliées (échelle) ; montée de la
## plateforme (m) ; durée par défaut (s).
const ARM_ROLL := 32.0
const LEGS_FOLDED := Vector3(0.8, 0.3, 0.8)
const LIFT_RISE := 8.2
const TRANSITION_TIME := 9.0
## Étapes de la bascule (début, fin, en part de `flight`) : plateforme et
## jambes, nacelles, bras, tuyères.
const STAGE_GEAR := Vector2(0.0, 0.3)
const STAGE_PODS := Vector2(0.25, 0.75)
const STAGE_ARMS := Vector2(0.6, 1.0)
const STAGE_GLOW := Vector2(0.7, 1.0)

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
## Tuyère (repère de la nacelle, sous la rotule) : centre, rayon (m).
const NOZZLE := Vector3(0.0, -16.6, 0.0)
const NOZZLE_RADIUS := 3.0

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
var flight: float = 0.0:
	set(value):
		flight = clampf(value, 0.0, 1.0)
		_pose()

var _arms: Array[Node3D] = []
var _mounts: Array[Node3D] = []
var _tilts: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _glows: Array[MeshInstance3D] = []
var _lift: Node3D
var _glow_material: StandardMaterial3D
var _tween: Tween


func _ready() -> void:
	_build()
	_pose()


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
	_tilts.clear()
	_legs.clear()
	_glows.clear()
	_materials = {
		&"hull": _plain(WHITE, 0.7, 0.1),
		&"grey": _plain(GREY, 0.7, 0.2),
		&"dark": _plain(DARK, 0.8, 0.1),
		&"yellow": _plain(YELLOW, 0.6, 0.0),
		&"steel": _plain(STEEL, 0.5, 0.6),
		&"glass": _plain(GLASS, 0.15, 0.3),
	}
	_glow_material = StandardMaterial3D.new()
	_glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_material.albedo_color = GLOW
	_glow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_build_hull()
	_commit("Hull").set_meta(&"built", true)
	_lift = _pivot(self, "Lift", LIFT_PIVOT)
	_build_lift()
	_commit("Mesh", _lift)
	for i in 4:
		var pod: Vector2 = PODS[i / 2]
		# Tribord (-Z) pour les nacelles paires.
		var side := -1.0 if i % 2 == 0 else 1.0
		var arm := _pivot(self, "Arm%d" % i, Vector3(pod.x, pod.y, side * ARM_ROOT) * UNIT)
		_build_arm(side)
		_commit("Mesh", arm)
		var mount := _pivot(arm, "PodMount", Vector3(0.0, 0.0, side * (POD_Y - ARM_ROOT) * UNIT))
		var tilt := _pivot(mount, "Tilt", Vector3.ZERO)
		var center := Vector3(-1.0, 0.0, -side * POD_INWARD)
		_build_pod(center, side)
		_commit("Mesh", tilt)
		var legs := _pivot(tilt, "Legs", Vector3(0.0, (LEG_TOP - pod.y) * UNIT, 0.0))
		# Jambes construites dans le repère de la nacelle (sol à -hauteur de
		# la rotule), décalées sous leur pivot.
		_build_legs(center, pod.y * UNIT)
		_commit("Mesh", legs).position = -legs.position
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
		_arms.append(arm)
		_mounts.append(mount)
		_tilts.append(tilt)
		_legs.append(legs)
		_glows.append(glow)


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
	var deck := Vector3(0.0, -2.6, 0.0)
	_box(&"grey", deck, Vector3(23.0, 1.6, 17.0))
	_box(&"dark", deck + Vector3(0.0, 0.85, 0.0), Vector3(19.0, 0.1, 13.0))
	# Bord avant jaune.
	_box(&"yellow", deck + Vector3(-11.4, 0.85, 0.0), Vector3(0.6, 0.12, 17.0))
	# Pieds jusqu'au sol (le pivot est à 8,6 m).
	for x in [-10.0, 10.0]:
		for z in [-7.5, 7.5]:
			_box(&"steel", Vector3(x, -6.0, z), Vector3(1.0, 5.2, 1.0))
	# Vérins vers le ventre et garde-corps.
	for x in [-6.0, 6.0]:
		for z in [-5.0, 5.0]:
			_cylinder(&"steel", deck + Vector3(x, 0.8, z), Vector3(x, 3.0, z), 0.7, 8)
	for z in [-8.2, 8.2]:
		_box(&"steel", deck + Vector3(0.0, 1.8, z), Vector3(21.0, 0.25, 0.25))


## Bras en lame (repère de son emplanture) jusqu'à la rotule de la nacelle.
func _build_arm(side: float) -> void:
	var length := (POD_Y - ARM_ROOT) * UNIT
	_box(&"hull", Vector3(0.0, 1.0, side * length * 0.45), Vector3(9.0, 3.0, length * 0.9))
	_box(&"dark", Vector3(0.0, 2.55, side * length * 0.45), Vector3(6.0, 0.15, length * 0.8))
	# Contrefiche sous la lame.
	_cylinder(&"steel", Vector3(0.0, -3.0, side * 1.0), Vector3(0.0, 0.0, side * length * 0.8), 0.9, 8)
	# Rotule.
	_cylinder(&"grey", Vector3(-4.2, 0.0, side * length), Vector3(4.2, 0.0, side * length), 3.0, 12)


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
	_box(&"yellow", center + Vector3(0.0, 13.4, side * 0.8), Vector3(12.0, 2.4, 1.4))
	# Tuyère sous le fût, repère jaune au bout.
	_cylinder(&"steel", center + Vector3(0.0, -8.4, 0.0), center + Vector3(0.0, -14.5, 0.0), 3.8, 10)
	_cylinder(&"yellow", center + Vector3(0.0, -14.5, 0.0), center + Vector3(0.0, -16.6, 0.0), 3.4, 10)


## Quatre jambes en diagonale sous la nacelle (repère de la rotule, sol à
## `-height`) : cuisse, jambe, pied.
func _build_legs(center: Vector3, height: float) -> void:
	var ground := -height
	var top := (LEG_TOP * UNIT) - height
	for k in 4:
		var angle := TAU * (k + 0.5) / 4.0
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var hip := center + out * 6.0 + Vector3.UP * (top - 0.5)
		var knee := center + out * 9.5 + Vector3.UP * (ground + 7.0)
		var ankle := center + out * 10.0 + Vector3.UP * (ground + 1.6)
		_cylinder(&"grey", hip, knee, 1.4, 8)
		_cylinder(&"steel", knee, ankle, 1.0, 8)
		_box(&"grey", knee, Vector3(2.8, 2.8, 2.8))
		_box(&"dark", center + out * 10.6 + Vector3.UP * (ground + 0.6), Vector3(4.6, 1.2, 4.6))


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
	_lift.position = LIFT_PIVOT + Vector3.UP * LIFT_RISE * gear
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var rear := i >= 2
		# Arrière vers le haut, avant vers le bas : tribord (-Z) monte quand
		# on tourne dans le sens positif autour de X.
		var roll := deg_to_rad(ARM_ROLL) * arms * (1.0 if rear else -1.0) * -side
		_arms[i].rotation.x = roll
		# La nacelle reste d'aplomb sur son bras incliné.
		_mounts[i].rotation.x = -roll
		# Entrée d'air (le haut) vers l'avant (-X).
		_tilts[i].rotation.z = PI * 0.5 * pods
		_legs[i].scale = Vector3.ONE.lerp(LEGS_FOLDED, gear)
		_glows[i].visible = glow > 0.01
	_glow_material.albedo_color = Color(GLOW, glow * 0.9)

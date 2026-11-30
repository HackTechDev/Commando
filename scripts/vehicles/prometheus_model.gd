@tool
class_name PrometheusModel
extends Node3D
## Vaisseau Prometheus d'après la maquette STL (`tools/prometheus_mesh.py`,
## ressources `assets/models/prometheus`) et les photos de la maquette :
## coque, quatre nacelles moteur sur leurs bras, jambes sous chaque nacelle
## et plateforme ventrale, chacune sur son pivot. Repère : nez vers -X, haut
## +Y, tribord -Z ; posé, les pieds au sol (Y = 0). 111 m de long.
##
## Deux configurations et la bascule de l'une à l'autre (`flight`, 0 posé,
## 1 en vol) :
## - posé (la maquette) : nacelles dressées (entrée d'air en haut, tuyère
##   vers le sol), jambes déployées, plateforme descendue jusqu'au sol ;
## - en vol (les photos) : plateforme remontée, jambes repliées, nacelles
##   basculées d'un quart de tour (entrée d'air vers l'avant), bras inclinés
##   (avant vers le bas, arrière vers le haut), tuyères allumées.

## Maquette : 1 unité = 20 m (`SCALE` de l'outil) ; pivots en mètres, repère
## du jeu, comme dans `tools/prometheus_mesh.py` (`PODS`, `POD_Y`,
## `ARM_ROOT`, `LEG_TOP`, `LIFT`).
const UNIT := 20.0
const PODS := [Vector2(-0.45, 1.02), Vector2(1.76, 1.03)]
const POD_Y := 1.66
const ARM_ROOT := 0.78
const LEG_TOP := 0.62
const LIFT_PIVOT := Vector3(0.5 * UNIT, 0.43 * UNIT, 0.0)
const MESHES := {
	&"hull": preload("res://assets/models/prometheus/hull.res"),
	&"lift": preload("res://assets/models/prometheus/lift.res"),
	&"arm_0": preload("res://assets/models/prometheus/arm_0.res"),
	&"arm_1": preload("res://assets/models/prometheus/arm_1.res"),
	&"arm_2": preload("res://assets/models/prometheus/arm_2.res"),
	&"arm_3": preload("res://assets/models/prometheus/arm_3.res"),
	&"pod_0": preload("res://assets/models/prometheus/pod_0.res"),
	&"pod_1": preload("res://assets/models/prometheus/pod_1.res"),
	&"pod_2": preload("res://assets/models/prometheus/pod_2.res"),
	&"pod_3": preload("res://assets/models/prometheus/pod_3.res"),
	&"legs_0": preload("res://assets/models/prometheus/legs_0.res"),
	&"legs_1": preload("res://assets/models/prometheus/legs_1.res"),
	&"legs_2": preload("res://assets/models/prometheus/legs_2.res"),
	&"legs_3": preload("res://assets/models/prometheus/legs_3.res"),
}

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
## Tuyère (repère de la nacelle, sous la rotule) : centre, rayon (m).
const NOZZLE := Vector3(0.0, -16.6, 0.0)
const NOZZLE_RADIUS := 3.0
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
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.72
	material.metallic = 0.15
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glow_material = StandardMaterial3D.new()
	_glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_material.albedo_color = GLOW
	_glow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_add_mesh(self, &"hull", material).set_meta(&"built", true)
	_lift = _pivot(self, "Lift", LIFT_PIVOT)
	_add_mesh(_lift, &"lift", material)
	for i in 4:
		var pod: Vector2 = PODS[i / 2]
		# Tribord (-Z) pour les nacelles paires.
		var side := -1.0 if i % 2 == 0 else 1.0
		var arm := _pivot(self, "Arm%d" % i, Vector3(pod.x, pod.y, side * ARM_ROOT) * UNIT)
		_add_mesh(arm, StringName("arm_%d" % i), material)
		var mount := _pivot(arm, "PodMount", Vector3(0.0, 0.0, side * (POD_Y - ARM_ROOT) * UNIT))
		var tilt := _pivot(mount, "Tilt", Vector3.ZERO)
		_add_mesh(tilt, StringName("pod_%d" % i), material)
		var legs := _pivot(tilt, "Legs", Vector3(0.0, (LEG_TOP - pod.y) * UNIT, 0.0))
		var leg_mesh := _add_mesh(legs, StringName("legs_%d" % i), material)
		leg_mesh.position = -legs.position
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
		glow.position = NOZZLE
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


func _add_mesh(parent: Node3D, key: StringName, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	mesh.mesh = MESHES[key]
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh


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

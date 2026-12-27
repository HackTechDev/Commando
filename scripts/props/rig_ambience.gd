class_name RigAmbience
extends Node3D
## Ambiance d'une plateforme pétrolière (`OilRig`), enfant de celle-ci :
## - écume qui bat au pied de chaque jambe (anneaux blancs animés) ;
## - mouettes perchées sur les garde-corps, qui s'envolent en criant quand
##   un opérateur passe à moins de `GULL_STARTLE` m, puis disparaissent au
##   large ;
## - sons en boucle : ronronnement des machines (turbines, compresseur,
##   groupe électrogène) et vent du large.
## La houle elle-même est celle des nappes d'eau (`Water.swell`).

## Rayon de l'écume autour d'une jambe (m) : intérieur, extérieur.
const FOAM_INNER := 1.9
const FOAM_OUTER := 3.6
## Perchoirs des mouettes (repère de la plateforme) et cap.
const PERCHES: Array[Vector3] = [
	Vector3(-32.0, 11.1, 6.0), Vector3(-32.0, 11.1, 9.0), Vector3(32.0, 19.1, 16.0),
	Vector3(-44.0, 31.0, -10.2), Vector3(6.0, 0.25, 43.2), Vector3(14.0, 0.25, 43.4),
]
## Distance (m) d'un opérateur qui fait s'envoler une mouette ; durée du
## vol avant de disparaître (s) ; vitesse (m/s) ; montée (m/s).
const GULL_STARTLE := 6.0
const GULL_FLIGHT := 9.0
const GULL_SPEED := 7.0
const GULL_CLIMB := 2.2
## Sons : machines (repère, portée en m), vent (volume).
const MACHINES: Array[Vector3] = [Vector3(-4.0, 28.0, -2.0), Vector3(-6.0, 20.0, 13.5), Vector3(25.0, 11.0, 10.0)]
const MACHINE_REACH := 34.0
const WIND_DB := -20.0

## Mouettes encore perchées, et en vol : [nœud, temps de vol, cap].
var gulls: Array[Node3D] = []
var _flying: Array = []
var _check_left: float = 0.0


func _ready() -> void:
	_build_foam()
	_build_gulls()
	if not Engine.is_editor_hint():
		_build_sounds()


func _build_foam() -> void:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled;
uniform float inner;
uniform float outer;
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	float r = length(local.xz);
	float band = clamp((r - inner) / (outer - inner), 0.0, 1.0);
	float angle = atan(local.z, local.x);
	float wave = 0.5 + 0.5 * sin(angle * 5.0 + TIME * 1.7) * sin(angle * 3.0 - TIME * 1.1);
	float pulse = 0.5 + 0.5 * sin(TIME * 1.3 - r * 2.0);
	float edge = smoothstep(0.0, 0.15, band) * (1.0 - smoothstep(0.35 + 0.45 * pulse * wave, 1.0, band));
	ALBEDO = vec3(0.9, 0.94, 0.96);
	ALPHA = edge * 0.7;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"inner", FOAM_INNER)
	material.set_shader_parameter(&"outer", FOAM_OUTER)
	var rig := get_parent() as OilRig
	for leg: Vector2 in rig.all_legs() if rig else OilRig.LEGS:
		var disc := MeshInstance3D.new()
		disc.name = "Foam"
		var plane := PlaneMesh.new()
		plane.size = Vector2(FOAM_OUTER, FOAM_OUTER) * 2.0
		disc.mesh = plane
		disc.material_override = material
		disc.position = Vector3(leg.x, 0.5, leg.y)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(disc)


## Mouette posée : corps blanc, dos et ailes gris, bec jaune.
func _build_gulls() -> void:
	var white := _material(Color(0.93, 0.93, 0.9))
	var grey := _material(Color(0.55, 0.58, 0.6))
	var beak := _material(Color(0.95, 0.75, 0.15))
	for i in PERCHES.size():
		var gull := Node3D.new()
		gull.name = "Gull%d" % i
		gull.position = PERCHES[i]
		gull.rotation.y = float(i) * 1.7
		add_child(gull)
		_part(gull, Vector3(0.16, 0.14, 0.38), Vector3(0, 0.12, 0), white)
		_part(gull, Vector3(0.12, 0.11, 0.12), Vector3(0, 0.24, -0.2), white)
		_part(gull, Vector3(0.03, 0.03, 0.08), Vector3(0, 0.23, -0.3), beak)
		for side: float in [-1.0, 1.0]:
			var wing := Node3D.new()
			wing.name = "WingL" if side < 0.0 else "WingR"
			wing.position = Vector3(side * 0.08, 0.17, 0.02)
			gull.add_child(wing)
			_part(wing, Vector3(0.32, 0.02, 0.12), Vector3(side * 0.16, 0, 0), grey)
			# Posée : ailes repliées le long du corps.
			wing.rotation.y = side * 1.4
		gulls.append(gull)


func _part(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = at
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material


func _build_sounds() -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx == null:
		return
	for i in MACHINES.size():
		var player := AudioStreamPlayer3D.new()
		player.name = "Machines%d" % i
		player.stream = sfx.stream(&"machinery")
		player.bus = &"SFX"
		player.position = MACHINES[i]
		player.unit_size = 8.0
		player.max_distance = MACHINE_REACH
		player.volume_db = -6.0
		player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		player.autoplay = true
		add_child(player)
	var wind := AudioStreamPlayer.new()
	wind.name = "Wind"
	wind.stream = sfx.stream(&"wind")
	wind.bus = &"SFX"
	wind.volume_db = WIND_DB
	wind.autoplay = true
	add_child(wind)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_fly(delta)
	_check_left -= delta
	if _check_left > 0.0 or gulls.is_empty():
		return
	_check_left = 0.2
	for gull in gulls.duplicate():
		for node in get_tree().get_nodes_in_group(&"commandos"):
			var unit := node as Commando
			if unit and not unit.is_dead and unit.global_position.distance_to(gull.global_position) < GULL_STARTLE:
				startle(gull, unit.global_position)
				break


## La mouette `gull` s'envole en criant, à l'opposé de `from`.
func startle(gull: Node3D, from: Vector3) -> void:
	if not gulls.has(gull):
		return
	gulls.erase(gull)
	var away := gull.global_position - from
	away.y = 0.0
	if away.length() < 0.1:
		away = Vector3.FORWARD
	_flying.append([gull, 0.0, away.normalized()])
	gull.look_at(gull.global_position + away.normalized(), Vector3.UP)
	for side in ["WingL", "WingR"]:
		(gull.get_node(side) as Node3D).rotation.y = 0.0
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx:
		sfx.play_at(&"gull", gull.global_position, -4.0, 0.15)


func _fly(delta: float) -> void:
	for flight: Array in _flying.duplicate():
		var gull: Node3D = flight[0]
		var time: float = flight[1] + delta
		flight[1] = time
		var heading: Vector3 = flight[2]
		gull.global_position += heading * GULL_SPEED * delta + Vector3.UP * GULL_CLIMB * delta
		var flap := sin(time * 14.0) * 0.9
		for side in ["WingL", "WingR"]:
			var wing := gull.get_node(side) as Node3D
			wing.rotation.z = flap if side == "WingL" else -flap
		if time >= GULL_FLIGHT:
			_flying.erase(flight)
			gull.queue_free()

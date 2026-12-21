@tool
class_name SerenityEngines
extends Node3D
## Propulsion et feux du Serenity, posés sur les pièces de son modèle :
## - nacelles d'ailes : leurs pièces passent sous un pivot commun (`tilt`,
##   0 : tuyères vers le bas, 1 : vers l'arrière), avec flamme et lueur ;
## - réacteur arrière : disque ardent, flamme et lueurs ambrées, en poussée
##   vers l'avant surtout ;
## - anneau gravitationnel, qui tourne ;
## - feux rouges anticollision et éclats blancs, moteurs en marche ;
##   projecteurs d'atterrissage près du sol ;
## - poussière du sol sous chaque nacelle (`Downwash`).
##
## Repère : celui du vaisseau (avant vers -Z). `update` à chaque image.

## Pièces du modèle qui tournent avec les nacelles, et axe de rotation.
const NACELLE_PARTS: Array[String] = ["4 - WingEngines", "WingEngineCovers", "WingEngineGreebles", "WingEngineInteriorHydraulics",
	"WingEngineInteriorPistons", "WingEngineLeftLight", "WingEngineRightLight", "WingEngineThrusterFlaps", "WingEngineTurbine"]
const PIVOT := Vector3(0.0, 22.0, 2.75)
const RING_PART := "5 - GravityRing"
const RING_CENTER := Vector3(0.0, 22.5, 28.9)
const RING_SPEED := 0.7
## Tuyère d'une nacelle (repère du vaisseau, nacelle à l'horizontale), rayon,
## longueur de la flamme au ralenti et à plein régime (m).
const NOZZLE := Vector3(43.0, 22.0, 13.0)
const NOZZLE_RADIUS := 4.6
const FLAME := Vector2(3.0, 15.0)
## Réacteur arrière : tuyère, rayon, flamme ; lueurs entre les nervures.
const REACTOR := Vector3(0.0, 22.2, 77.4)
const REACTOR_RADIUS := 4.4
const REACTOR_FLAME := Vector2(2.0, 22.0)
const REACTOR_LIGHTS: Array[Vector3] = [Vector3(0.0, 40.0, 60.0), Vector3(-17.0, 22.0, 62.0), Vector3(17.0, 22.0, 62.0)]
const HOT := Color(1.0, 0.55, 0.2)
const AMBER := Color(1.0, 0.72, 0.3)
## Feux : clignotants rouges (période, éclat, s), éclats blancs doubles.
const BEACONS: Array[Vector3] = [Vector3(0.0, 42.4, 28.0), Vector3(0.0, 3.9, -2.0)]
const BEACON_PERIOD := 1.4
const BEACON_FLASH := 0.18
const STROBES: Array[Vector3] = [Vector3(-49.9, 24.0, 6.0), Vector3(49.9, 24.0, 6.0), Vector3(0.0, 38.6, 75.6)]
const STROBE_PERIOD := 1.6
const STROBE_FLASH := 0.07
## Projecteurs d'atterrissage : place, énergie, hauteur où ils s'éteignent (m).
const LANDING_LIGHTS: Array[Vector3] = [Vector3(-5.0, 27.6, -70.0), Vector3(5.0, 27.6, -70.0), Vector3(-9.0, 5.0, 16.0), Vector3(9.0, 5.0, 16.0)]
const LANDING_ENERGY := 9.0
const LANDING_HEIGHT := 60.0
## Poussière : rayon sous une nacelle et hauteur des tuyères où elle cesse (m).
const DUST_RADIUS := 24.0
const DUST_HEIGHT := 55.0

## Régime (0 à 1).
var power: float = 0.0
## Tuyères des nacelles : 0 vers le bas, 1 vers l'arrière.
var tilt: float = 1.0:
	set(value):
		tilt = value
		if nacelles:
			nacelles.basis = Basis(Vector3.RIGHT, (1.0 - tilt) * PI * 0.5)
## Pivot des nacelles.
var nacelles: Node3D
var ring: Node3D
var dust: Array[Downwash] = []

var _clock: float = 0.0
var _flames: Array[Node3D] = []
var _heats: Array[OmniLight3D] = []
var _reactor_flame: Node3D
var _reactor_glow: StandardMaterial3D
var _reactor_heats: Array[OmniLight3D] = []
var _beacons: Array[Node3D] = []
var _strobes: Array[Node3D] = []
var _spots: Array[SpotLight3D] = []


## Rattache les pièces mobiles de `model` et construit les effets.
func build(model: Node3D) -> void:
	nacelles = _mount(model, "Nacelles", PIVOT, NACELLE_PARTS)
	ring = _mount(model, "Ring", RING_CENTER, [RING_PART])
	for side: float in [-1.0, 1.0]:
		var at := NOZZLE * Vector3(side, 1.0, 1.0) - PIVOT
		_flames.append(_flame(nacelles, at, NOZZLE_RADIUS))
		_heats.append(_glow_light(nacelles, at + Vector3(0, 0, 9.0), 45.0, HOT))
	_reactor_flame = _flame(self, REACTOR, REACTOR_RADIUS)
	_reactor_glow = StandardMaterial3D.new()
	_reactor_glow.albedo_color = Color(0.12, 0.07, 0.03)
	_reactor_glow.emission_enabled = true
	_reactor_glow.emission = AMBER
	_reactor_glow.emission_energy_multiplier = 0.0
	var disc := MeshInstance3D.new()
	disc.name = "ReactorDisc"
	var mesh := CylinderMesh.new()
	mesh.top_radius = REACTOR_RADIUS
	mesh.bottom_radius = REACTOR_RADIUS
	mesh.height = 0.2
	mesh.material = _reactor_glow
	disc.mesh = mesh
	disc.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), REACTOR)
	add_child(disc)
	_reactor_heats.append(_glow_light(self, REACTOR + Vector3(0, 0, 6.0), 50.0, AMBER))
	for at in REACTOR_LIGHTS:
		_reactor_heats.append(_glow_light(self, at, 26.0, AMBER))
	for at in BEACONS:
		_beacons.append(_lamp(at, Color(1.0, 0.08, 0.05), 0.5, 30.0))
	for at in STROBES:
		_strobes.append(_lamp(at, Color(0.9, 0.95, 1.0), 0.45, 40.0))
	for at in LANDING_LIGHTS:
		var spot := SpotLight3D.new()
		spot.light_color = Color(1.0, 0.96, 0.86)
		spot.spot_range = 90.0
		spot.spot_angle = 32.0
		spot.light_energy = 0.0
		spot.visible = false
		spot.position = at
		spot.rotation.x = deg_to_rad(-68.0)
		add_child(spot)
		_spots.append(spot)
	tilt = tilt
	if not Engine.is_editor_hint():
		for side in 2:
			var cloud := Downwash.make(DUST_RADIUS, DUST_HEIGHT)
			add_child(cloud)
			dust.append(cloud)


## Pivot au point `at` (axes du vaisseau), portant les pièces nommées.
static func _mount(model: Node3D, node_name: String, at: Vector3, parts: Array[String]) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name
	# Sous le modèle (qui a sa propre orientation), mais dans les axes du
	# vaisseau : un porteur annule la transformation du modèle.
	var holder := Node3D.new()
	holder.name = node_name + "Mount"
	holder.transform = model.transform.affine_inverse() * Transform3D(Basis.IDENTITY, at)
	model.add_child(holder)
	holder.add_child(pivot)
	for part in parts:
		var mesh := model.find_child(part, true, false) as Node3D
		if mesh == null:
			push_warning("Serenity : pièce absente du modèle, %s" % part)
			continue
		var place := holder.transform.affine_inverse() * Serenity.relative(mesh, model)
		mesh.get_parent().remove_child(mesh)
		pivot.add_child(mesh)
		mesh.transform = place
	return pivot


## Flamme additive, pointe vers +Z ; sa longueur est l'échelle en Z.
func _flame(parent: Node3D, at: Vector3, radius: float) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Flame"
	holder.position = at
	holder.visible = false
	parent.add_child(holder)
	# Un cœur clair dans une gaine orange.
	for layer: Array in [[1.0, 1.0, Color(1.0, 0.45, 0.12, 0.55)], [0.55, 0.6, Color(1.0, 0.85, 0.55, 0.7)]]:
		var cone := CylinderMesh.new()
		cone.top_radius = radius * float(layer[0])
		cone.bottom_radius = radius * 0.12
		cone.height = float(layer[1])
		cone.radial_segments = 24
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
		mesh.set_meta(Serenity.EFFECT_META, true)
		# Haut du cône (large) à la tuyère, pointe vers +Z.
		mesh.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, float(layer[1]) * 0.5))
		holder.add_child(mesh)
	return holder


func _glow_light(parent: Node3D, at: Vector3, reach: float, color: Color) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.omni_range = reach
	light.position = at
	light.visible = false
	parent.add_child(light)
	return light


## Feu clignotant : petite sphère vive et sa lueur.
func _lamp(at: Vector3, color: Color, radius: float, reach: float) -> Node3D:
	var lamp := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 10
	ball.rings = 5
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 6.0
	ball.material = material
	lamp.mesh = ball
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.position = at
	lamp.visible = false
	add_child(lamp)
	var light := OmniLight3D.new()
	light.light_color = color
	light.omni_range = reach
	light.light_energy = 3.0
	lamp.add_child(light)
	return lamp


## À chaque image : régime `power`, hauteur `height` (m) du vaisseau.
func update(delta: float, height: float) -> void:
	if nacelles == null:
		return
	_clock += delta
	ring.rotate_z(RING_SPEED * power * delta)
	var lit := power > 0.05
	for k in 2:
		var flicker := 1.0 + 0.1 * sin(_clock * 31.0 + k * 1.7) + 0.07 * sin(_clock * 57.0 + k)
		_flames[k].visible = lit
		_flames[k].scale = Vector3(1.0, 1.0, lerpf(FLAME.x, FLAME.y, power) * flicker)
		_heats[k].visible = lit
		_heats[k].light_energy = 5.0 * power * flicker
	# Le réacteur arrière ne pousse que tuyères vers l'arrière.
	var thrust := power * lerpf(0.25, 1.0, tilt)
	var pulse := 1.0 + 0.08 * sin(_clock * 23.0) + 0.05 * sin(_clock * 41.0)
	_reactor_glow.emission_energy_multiplier = 6.0 * thrust * pulse
	_reactor_flame.visible = thrust > 0.3
	_reactor_flame.scale = Vector3(1.0, 1.0, lerpf(REACTOR_FLAME.x, REACTOR_FLAME.y, thrust) * pulse)
	for heat in _reactor_heats:
		heat.visible = lit
		heat.light_energy = 5.0 * thrust * pulse
	for k in _beacons.size():
		_beacons[k].visible = lit and fmod(_clock + k * BEACON_PERIOD * 0.5, BEACON_PERIOD) < BEACON_FLASH
	var phase := fmod(_clock, STROBE_PERIOD)
	for strobe in _strobes:
		strobe.visible = lit and (phase < STROBE_FLASH or (phase > 0.2 and phase < 0.2 + STROBE_FLASH))
	var beam := LANDING_ENERGY if lit and height < LANDING_HEIGHT else 0.0
	for spot in _spots:
		spot.light_energy = move_toward(spot.light_energy, beam, LANDING_ENERGY * delta)
		spot.visible = spot.light_energy > 0.01
	for k in dust.size():
		if lit:
			var side := -1.0 if k == 0 else 1.0
			var source := nacelles.to_global(NOZZLE * Vector3(side, 1.0, 1.0) - PIVOT)
			# Tuyères vers l'arrière : le souffle ne frappe plus le sol.
			dust[k].update_blow(source, power * (1.0 - tilt), delta)
		elif dust[k].emitting:
			dust[k].stop()

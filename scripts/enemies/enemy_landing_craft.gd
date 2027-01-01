class_name EnemyLandingCraft
extends Node3D
## Aéroglisseur ennemi qui amène des renforts par la mer
## (`Reinforcements.aircraft` Aéroglisseur), comme l'`EnemyTransport` les
## amène par les airs. Il arrive du large en ligne droite, derrière le point
## du nœud (son -Z vers la plage), freine, s'échoue, se dégonfle et abaisse
## sa rampe ; les soldats en descendent un à un (`on_landed`, avec le pied
## de la rampe), puis il relève sa rampe, recule vers le large et disparaît.
##
## Livrée ennemie (sable). Sa coque arrête les balles et les encaisse à
## peine (`STRUCTURE`) ; une explosion contre elle le détruit : il reste
## échoué là, calciné, et ceux encore à bord ne débarquent pas
## (`destroyed`, `on_destroyed`). Bruyant : on l'entend venir, mais il
## n'attire pas les gardes (c'est le leur).

## Approche : distance (m), vitesse (m/s) ; attente rampe abaissée (s).
const APPROACH_DISTANCE := 170.0
const APPROACH_SPEED := 9.0
const UNLOAD_TIME := 12.0
const RAMP_TIME := 2.5
const LIFT_TIME := 2.5
const LIFT_HEIGHT := 0.6
## Sortie : au-delà du bout de la rampe (m).
const EXIT_AHEAD := 1.5
const STRUCTURE := 3000.0
const BULLET_SHARE := 0.02
## Part du rayon d'une explosion qui le détruit (distance à la coque).
const BLAST_SHARE := 0.8
const LIVERY := Color(0.62, 0.55, 0.4)

var model: HovercraftModel
## Appelé une fois échoué, rampe abaissée : `on_landed(sorties: Array[Vector3])`.
var on_landed: Callable
## Appelé quand il est détruit.
var on_destroyed: Callable
var structure: float = STRUCTURE
var destroyed: bool = false
var _hull: VehiclePart
var _trip: Tween
var _landing: Transform3D
## Position le long de l'approche (m avant le point d'échouage ; négatif :
## il repart) et gonflage de la jupe.
var _away: float = APPROACH_DISTANCE:
	set(value):
		_away = value
		_pose()
var _lift: float = 1.0:
	set(value):
		_lift = value
		if model:
			model.lift = value
		_pose()
var _spray: CPUParticles3D


## Aéroglisseur en route vers `landing` (monde), créé sous `parent` ;
## `start_at` : trajet repris d'une sauvegarde, avancé d'autant (s).
static func dispatch(parent: Node, landing: Transform3D, landed: Callable, start_at: float = 0.0) -> EnemyLandingCraft:
	var craft := EnemyLandingCraft.new()
	craft.name = "EnemyLandingCraft"
	craft.on_landed = landed
	parent.add_child(craft)
	craft._sail(landing)
	if start_at > 0.0 and craft._trip:
		craft._trip.custom_step(start_at)
	return craft


func _enter_tree() -> void:
	add_to_group(Explosion.VEHICLES_GROUP)


## Temps écoulé depuis le départ de l'approche (s), pour la sauvegarde.
func elapsed() -> float:
	return _trip.get_total_elapsed_time() if _trip and _trip.is_valid() else 0.0


func _pose() -> void:
	if not is_inside_tree():
		return
	global_transform = Transform3D(_landing.basis.orthonormalized(), _landing.origin + _landing.basis.z.normalized() * _away + Vector3.UP * _lift * LIFT_HEIGHT)


func _sail(landing: Transform3D) -> void:
	_landing = landing
	model = HovercraftModel.new()
	model.name = "Model"
	add_child(model)
	model.lift_height = LIFT_HEIGHT
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var material := (mesh as MeshInstance3D).material_override as StandardMaterial3D
		if material == model._m_hull or material == model._m_white:
			var tinted := material.duplicate() as StandardMaterial3D
			tinted.albedo_color = LIVERY if material == model._m_hull else LIVERY.lightened(0.15)
			(mesh as MeshInstance3D).material_override = tinted
	_build_hull()
	_build_spray()
	model.running = true
	model.throttle = 1.0
	model.ramp_angle = HovercraftModel.RAMP_UP
	_lift = 1.0
	_away = APPROACH_DISTANCE
	# Freinage constant jusqu'à l'échouage.
	var time := 2.0 * APPROACH_DISTANCE / APPROACH_SPEED
	_trip = create_tween()
	_trip.tween_method(func(t: float) -> void:
		var left := time - t
		_away = 0.5 * (APPROACH_SPEED / time) * left * left, 0.0, time, time)
	_trip.tween_callback(func() -> void: model.throttle = 0.0)
	_trip.tween_property(self, "_lift", 0.0, LIFT_TIME)
	_trip.tween_callback(func() -> void:
		model.running = false
		_spray.emitting = false)
	_trip.tween_property(model, "ramp_angle", 0.0, RAMP_TIME)
	_trip.tween_callback(func() -> void:
		if on_landed.is_valid():
			on_landed.call(exit_points()))
	_trip.tween_interval(UNLOAD_TIME)
	_trip.tween_property(model, "ramp_angle", HovercraftModel.RAMP_UP, RAMP_TIME)
	_trip.tween_callback(func() -> void:
		model.running = true
		model.throttle = 0.6
		_spray.emitting = true)
	_trip.tween_property(self, "_lift", 1.0, LIFT_TIME)
	_trip.tween_property(self, "_away", APPROACH_DISTANCE, APPROACH_DISTANCE / (APPROACH_SPEED * 0.5)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_trip.tween_callback(queue_free)


## Pied de la rampe abaissée (monde), où sortent les soldats.
func exit_points() -> Array[Vector3]:
	var foot := _landing * HovercraftModel.at(HovercraftModel.RAMP_TIP + EXIT_AHEAD, 0.0, 0.0)
	return [foot]


func _build_hull() -> void:
	_hull = VehiclePart.new()
	_hull.name = "Hull"
	_hull.vehicle = self
	_hull.collision_layer = Tiltrotor.LAYER_OCCLUDERS
	_hull.collision_mask = 0
	add_child(_hull)
	_hull.add_box(hull_box())


## Coque (repère de l'engin) : ce que les balles et les souffles touchent.
static func hull_box() -> AABB:
	return Hovercraft.plan_box(-HovercraftModel.HALF_LENGTH, HovercraftModel.HALF_LENGTH, -HovercraftModel.HALF_BEAM, HovercraftModel.HALF_BEAM, 0.0, HovercraftModel.DECK + 1.0)


func _build_spray() -> void:
	_spray = make_spray()
	add_child(_spray)


## Embruns soufflés tout autour de la jupe (aussi `HovercraftPatrol`).
static func make_spray() -> CPUParticles3D:
	var spray := CPUParticles3D.new()
	spray.amount = 300
	spray.lifetime = 1.3
	spray.local_coords = false
	var rim := HovercraftModel.outline(-0.4, 96)
	var out := HovercraftModel.normals(rim)
	var points := PackedVector3Array()
	var directions := PackedVector3Array()
	for i in rim.size():
		points.append(HovercraftModel.at(rim[i].x, rim[i].y, 0.5))
		directions.append((HovercraftModel.at(out[i].x, out[i].y, 0.0) + Vector3.UP * 0.35).normalized())
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS
	spray.emission_points = points
	spray.emission_normals = directions
	spray.spread = 12.0
	spray.initial_velocity_min = 3.0
	spray.initial_velocity_max = 7.0
	spray.gravity = Vector3(0, -3.0, 0)
	var ball := SphereMesh.new()
	ball.radius = 0.4
	ball.height = 0.8
	ball.radial_segments = 6
	ball.rings = 3
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = 1
	ball.material = material
	spray.mesh = ball
	spray.color = Hovercraft.SPRAY_COLOR
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.75))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	spray.color_ramp = fade
	return spray


func take_shot(damage: float, _at: Vector3, _from: Vector3) -> void:
	if destroyed:
		return
	structure = maxf(structure - damage * BULLET_SHARE, 0.0)
	if structure <= 0.0:
		destroy()


## Souffle d'une explosion (`Explosion`) : détruit s'il touche la coque.
func blast(at: Vector3, radius: float) -> void:
	if destroyed:
		return
	var local := to_local(at)
	var box := hull_box()
	if local.distance_to(local.clamp(box.position, box.end)) <= radius * BLAST_SHARE:
		destroy()


## Détruit : il reste là, calciné ; ceux encore à bord ne débarquent pas.
func destroy() -> void:
	if destroyed:
		return
	destroyed = true
	structure = 0.0
	if _trip:
		_trip.kill()
		_trip = null
	model.running = false
	model.lift = 0.0
	_lift = 0.0
	_spray.emitting = false
	var char := StandardMaterial3D.new()
	char.albedo_color = Color(0.12, 0.11, 0.1)
	char.roughness = 1.0
	for node in model.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = char
	var smoke := Sabre.make_smoke()
	smoke.position = Vector3(0, HovercraftModel.DECK + 1.0, 0)
	smoke.amount = 60
	smoke.emission_sphere_radius = 6.0
	smoke.scale_amount_max = 6.0
	add_child(smoke)
	Sfx.play_at(&"explosion", global_position + Vector3.UP * 4.0, 4.0)
	if on_destroyed.is_valid():
		on_destroyed.call()

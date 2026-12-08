@tool
class_name BoatPatrol
extends Node3D
## Patrouille en canot : un semi-rigide et ses deux hommes suivent le tracé
## `patrol_path` sur l'eau, en boucle (tracé fermé) ou en va-et-vient. Son
## phare éclaire devant lui. Un opérateur exposé (`Searchlight.exposed`)
## dans son cône de vue, ou tout près du bord, pendant `DETECT_TIME` s est
## repéré : l'alerte est donnée aux gardes des environs
## (`Searchlight.raise_alarm`) et le canot vient tourner autour de lui.
##
## Un nageur en plongée lui échappe, même sous la coque (sauf s'il laisse
## des bulles, `Commando.leaves_bubbles`).
##
## Armé (`armed`), le guetteur de l'avant tire par rafales sur celui que le
## canot tient sous son phare, tant qu'il reste à découvert et à portée.
##
## On le neutralise : chaque homme encaisse `CREW_HEALTH` (balle qui frappe
## près de lui, souffle), les boudins `HULL_HEALTH`. Barreur à terre : le
## canot s'arrête ; guetteur à terre : plus de tir, vue réduite au tour du
## bord ; les deux, ou boudins crevés (il coule) : neutralisé, phare
## éteint, l'objectif `objective_id` est rempli. Une balle qui le touche
## sans le neutraliser le fait se tourner vers le tireur et donner
## l'alerte. Ce n'est pas un `Enemy` : on le vise au tir libre, à la
## grenade ou à la charge.

const GROUP := &"boat_patrols"
const DETECT_TIME := 1.0
## Temps (s) passé sur place après avoir repéré quelqu'un.
const HOLD_TIME := 8.0
const SPOTTED := "Repéré par la patrouille en canot"
## Vitesse de virage (rad/s).
const TURN_RATE := 1.4
## Résistance de chaque homme, des boudins.
const CREW_HEALTH := 50.0
const HULL_HEALTH := 160.0
## Distance (m) d'un impact à un homme pour qu'il le prenne.
const CREW_REACH := 0.75
const HELMSMAN := 0
const LOOKOUT := 1
## Tir : visée avant la première rafale (s), rafale, cadence, pause (s),
## dégâts par balle, chance de toucher (près, à portée max), marge de
## portée au-delà de la vue (m), bruit (m).
const AIM_TIME := 1.2
const BURST := 3
const ROUND_INTERVAL := 0.14
const BURST_PAUSE := 1.8
const DAMAGE := 14.0
const HIT_NEAR := 0.5
const HIT_FAR := 0.18
const FIRE_MARGIN := 6.0
const GUN_NOISE := 40.0
const HIT_ALERT := "Tirs sur le canot : alerte"
## Naufrage : enfoncement (m), durée (s).
const SINK_DEPTH := 0.75
const SINK_TIME := 5.0

@export var patrol_path: Path3D
## Vitesse (m/s).
@export var speed: float = 3.0
## Portée (m) et demi-angle (degrés) du cône de vue, devant le canot.
@export var sight: float = 16.0
@export_range(5.0, 90.0) var half_angle: float = 35.0
## Rayon (m) où l'équipage voit tout autour, phare ou non.
@export var near: float = 4.5
## Le guetteur de l'avant tire sur celui que le canot a repéré.
@export var armed: bool = true
## Objectif rempli quand le canot est neutralisé (vide : aucun).
@export var objective_id: StringName = &""

## Résistance restante des deux hommes (barreur, guetteur) et des boudins.
var crew_health: Array[float] = [CREW_HEALTH, CREW_HEALTH]
var hull_health: float = HULL_HEALTH
var is_neutralized: bool = false
var is_sunk: bool = false

var _offset: float = 0.0
var _direction: float = 1.0
var _seen: Dictionary = {}
var _hold_left: float = 0.0
var _time: float = 0.0
var _model: Node3D
var _lamp: SpotLight3D
var _wake: MeshInstance3D
var _crew: Array[SoldierModel] = []
var _hull: Hull
## Celui que le canot tient sous son phare, et son tir.
var _target: Commando
var _aim_left: float = 0.0
var _rounds_left: int = 0
var _cooldown: float = 0.0
var _sink: float = 0.0


## Coque : le corps que les balles frappent (couche des objets, ni passage
## ni vue bloqués).
class Hull:
	extends StaticBody3D
	var boat: BoatPatrol

	func take_shot(damage: float, at: Vector3, from: Vector3) -> void:
		boat.take_shot(damage, at, from)


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP)
	add_to_group(QuickSave.GROUP)
	add_to_group(Explosion.VEHICLES_GROUP)


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		return
	_hull = Hull.new()
	_hull.name = "Hull"
	_hull.boat = self
	_hull.collision_layer = 0b10000
	_hull.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.3, 1.7, 5.4)
	shape.shape = box
	shape.position = Vector3(0, 0.85, -0.2)
	_hull.add_child(shape)
	add_child(_hull)


## Vrai si l'équipage voit `point` : tout près, ou dans le cône du phare.
func watches(point: Vector3) -> bool:
	var to := Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	var distance := to.length()
	if is_neutralized:
		return false
	if distance <= near:
		return true
	if distance > sight or not crew_alive(LOOKOUT):
		return false
	return (-global_basis.z).angle_to(to) <= deg_to_rad(half_angle)


## Vrai pendant qu'il tient quelqu'un sous son phare.
func is_holding() -> bool:
	return _hold_left > 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	if is_neutralized:
		_drift(delta)
		return
	_lamp.visible = LevelRoot.is_night(self)
	if _hold_left > 0.0:
		_hold_left -= delta
		_engage(delta)
	elif crew_alive(HELMSMAN):
		_target = null
		_follow_path(delta)
	# Roulis et tangage légers.
	_model.rotation = Vector3(0.03 * sin(_time * 1.7), 0.0, 0.04 * sin(_time * 1.1))
	_wake.visible = _hold_left <= 0.0 and crew_alive(HELMSMAN)
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null:
			continue
		var held: float = _seen.get(unit, 0.0)
		if Searchlight.exposed(unit) and watches(unit.global_position):
			held += delta
			if held >= DETECT_TIME:
				held = 0.0
				_spot_unit(unit)
		else:
			held = maxf(held - delta, 0.0)
		_seen[unit] = held


func _spot_unit(unit: Commando) -> void:
	_hold_left = HOLD_TIME
	unit.flash_message(SPOTTED)
	Searchlight.raise_alarm(get_tree(), unit.global_position)
	if _target != unit:
		_target = unit
		_aim_left = AIM_TIME
		_rounds_left = 0
	_face(unit.global_position)


func _face(point: Vector3) -> void:
	if not crew_alive(HELMSMAN):
		return
	var to := point - global_position
	if Vector2(to.x, to.z).length() > 0.5:
		rotation.y = atan2(-to.x, -to.z)


## Vrai si l'homme `index` (`HELMSMAN`, `LOOKOUT`) est encore debout.
func crew_alive(index: int) -> bool:
	return crew_health[index] > 0.0


## Le guetteur tire par rafales sur celui que le canot tient, tant qu'il
## est à découvert et à portée.
func _engage(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if not armed or not crew_alive(LOOKOUT) or not is_instance_valid(_target) or _target.is_dead:
		return
	if not Searchlight.exposed(_target):
		return
	var distance := _target.global_position.distance_to(global_position)
	if distance > sight + FIRE_MARGIN:
		return
	_face(_target.global_position)
	_aim_left -= delta
	if _aim_left > 0.0 or _cooldown > 0.0:
		return
	if _rounds_left <= 0:
		_rounds_left = BURST
		EventBus.noise_emitted.emit(global_position, GUN_NOISE, &"gunshot")
	_rounds_left -= 1
	_cooldown = ROUND_INTERVAL if _rounds_left > 0 else BURST_PAUSE
	_fire_round(_target, distance)


func _fire_round(target: Commando, distance: float) -> void:
	var from := to_global(Vector3(0, 1.0, -1.6))
	var aim := target.global_position + Vector3.UP * (0.2 if target.is_swimming() else 1.0)
	var chance := lerpf(HIT_NEAR, HIT_FAR, clampf(distance / (sight + FIRE_MARGIN), 0.0, 1.0))
	var ignored: Array[RID] = [target.get_rid(), _hull.get_rid()]
	chance *= Cover.measure(get_world_3d(), from, target.global_position, VisionComponent.seen_posture(target), ignored).hit_factor()
	var scene := get_tree().current_scene as Node3D
	if scene == null:
		scene = get_parent() as Node3D
	var rng := GameRng.of(self)
	var end := aim + Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 0.5), rng.randf_range(-1, 1)) * 0.8
	if rng.randf() < chance:
		end = aim
		ShotImpact.hit(scene, target, aim, from, DAMAGE, false)
		target.health.take_damage(DAMAGE)
	Tracer.spawn(scene, from, end, Color(1.0, 0.55, 0.3))
	Sfx.play_at(&"shot", from, 1.0)


# --- Dégâts ---------------------------------------------------------------------

## Balle en `at` (monde), tirée de `from` : l'homme tout proche la prend,
## sinon les boudins.
func take_shot(damage: float, at: Vector3, from: Vector3) -> void:
	if is_neutralized:
		return
	var local := to_local(at)
	var hit_man := -1
	var best := CREW_REACH
	for index in _crew.size():
		if not crew_alive(index):
			continue
		var gap := Vector2(local.x - _crew[index].position.x, local.z - _crew[index].position.z).length()
		if gap < best and local.y > 0.35:
			best = gap
			hit_man = index
	if hit_man >= 0:
		_hurt_crew(hit_man, damage)
	else:
		_hurt_hull(damage)
	if is_neutralized:
		return
	# Touché sans être neutralisé : il se tourne vers le tireur, alerte.
	_hold_left = maxf(_hold_left, HOLD_TIME)
	_face(from)
	if Searchlight.raise_alarm(get_tree(), from) > 0:
		for node in get_tree().get_nodes_in_group(&"commandos"):
			var unit := node as Commando
			if unit and unit.global_position.distance_to(from) < 2.0:
				unit.flash_message(HIT_ALERT)


## Souffle d'une explosion en `at`, de rayon `radius`.
func blast(at: Vector3, radius: float) -> void:
	if is_neutralized:
		return
	var distance := Vector2(at.x - global_position.x, at.z - global_position.z).length()
	var reach := radius + 2.0
	if distance >= reach:
		return
	var share := 1.0 - distance / reach
	_hurt_hull(HULL_HEALTH * 1.6 * share)
	for index in _crew.size():
		_hurt_crew(index, CREW_HEALTH * 2.0 * share)


func _hurt_crew(index: int, damage: float) -> void:
	if not crew_alive(index):
		return
	crew_health[index] = maxf(crew_health[index] - damage, 0.0)
	if not crew_alive(index):
		_drop_crew(index)
		if not crew_alive(HELMSMAN) and not crew_alive(LOOKOUT):
			_neutralize(false)


func _hurt_hull(damage: float) -> void:
	hull_health = maxf(hull_health - damage, 0.0)
	if hull_health <= 0.0:
		_neutralize(true)


## L'homme s'affaisse au fond du canot.
func _drop_crew(index: int) -> void:
	var man := _crew[index]
	# Le barreur tombe à la renverse vers le moteur, le guetteur en travers
	# du boudin ; figés là.
	if index == HELMSMAN:
		man.rotation = Vector3(1.4, 0.0, 0.0)
		man.position += Vector3(0.0, 0.3, 0.25)
	else:
		man.rotation = Vector3(0.0, 0.0, 1.35)
		man.position += Vector3(-0.2, 0.25, 0.0)
	man.process_mode = Node.PROCESS_MODE_DISABLED


func _neutralize(sunk: bool) -> void:
	if is_neutralized:
		return
	is_neutralized = true
	is_sunk = sunk
	Sfx.play_at(&"explosion" if sunk else &"hit", global_position + Vector3.UP, -6.0)
	_target = null
	_hold_left = 0.0
	_lamp.visible = false
	_wake.visible = false
	for index in _crew.size():
		if crew_alive(index):
			crew_health[index] = 0.0
			_drop_crew(index)
	if objective_id != &"":
		EventBus.objective_completed.emit(objective_id)


## Neutralisé : il dérive, gîte ; boudins crevés, il s'enfonce.
func _drift(delta: float) -> void:
	_model.rotation = Vector3(0.05 * sin(_time * 0.9), 0.0, 0.12 + 0.05 * sin(_time * 0.7))
	if is_sunk and _sink < 1.0:
		_sink = minf(_sink + delta / SINK_TIME, 1.0)
		_model.position.y = -SINK_DEPTH * _sink
		_model.rotation.x = 0.25 * _sink


func _follow_path(delta: float) -> void:
	if patrol_path == null or patrol_path.curve == null:
		return
	var curve := patrol_path.curve
	var length := curve.get_baked_length()
	if length < 0.5:
		return
	var closed := curve.point_count > 2 and curve.get_point_position(0).distance_to(curve.get_point_position(curve.point_count - 1)) < 0.5
	_offset += speed * delta * _direction
	if closed:
		_offset = fposmod(_offset, length)
	elif _offset >= length or _offset <= 0.0:
		_offset = clampf(_offset, 0.0, length)
		_direction = -_direction
	var at := patrol_path.global_transform * curve.sample_baked(_offset)
	var ahead_offset := _offset + 1.5 * _direction
	ahead_offset = fposmod(ahead_offset, length) if closed else clampf(ahead_offset, 0.0, length)
	var ahead := patrol_path.global_transform * curve.sample_baked(ahead_offset)
	global_position = Vector3(at.x, global_position.y, at.z)
	var heading := Vector2(ahead.x - at.x, ahead.z - at.z)
	if heading.length() > 0.05:
		rotation.y = rotate_toward(rotation.y, atan2(-heading.x, -heading.y), TURN_RATE * delta)


## Semi-rigide : boudins, étrave relevée, plancher, console, moteur
## hors-bord, deux hommes, phare à l'avant. L'avant vers -Z.
func _build() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)
	var rubber := _mat(Color(0.12, 0.13, 0.14), 0.85)
	var floor_mat := _mat(Color(0.3, 0.32, 0.33), 0.9)
	var steel := _mat(Color(0.22, 0.23, 0.24), 0.5)
	# Boudins latéraux et étrave en pointe relevée.
	for side: float in [-1.0, 1.0]:
		_tube(Vector3(side * 0.85, 0.32, 2.0), Vector3(side * 0.85, 0.34, -1.3), 0.3, rubber).name = "Tube"
		_tube(Vector3(side * 0.85, 0.34, -1.3), Vector3(0.0, 0.62, -2.9), 0.28, rubber)
		_tube(Vector3(side * 0.85, 0.32, 2.0), Vector3(side * 0.85, 0.3, 2.45), 0.3, rubber)
	_box(Vector3(1.4, 0.1, 4.2), Vector3(0, 0.12, -0.1), floor_mat).name = "Floor"
	_box(Vector3(1.5, 0.5, 0.12), Vector3(0, 0.33, 2.05), floor_mat).name = "Transom"
	# Console de pilotage, pare-brise, volant, arceau.
	_box(Vector3(0.7, 0.75, 0.5), Vector3(0, 0.55, 0.3), steel).name = "Console"
	_box(Vector3(0.66, 0.3, 0.03), Vector3(0, 1.05, 0.1), _mat(Color(0.1, 0.14, 0.17), 0.1)).rotation.x = -0.35
	for side: float in [-0.6, 0.6]:
		_tube(Vector3(side, 0.4, 1.7), Vector3(side, 1.75, 1.5), 0.03, steel)
	_tube(Vector3(-0.6, 1.75, 1.5), Vector3(0.6, 1.75, 1.5), 0.03, steel).name = "Arch"
	# Moteur hors-bord.
	_box(Vector3(0.42, 0.55, 0.6), Vector3(0, 0.85, 2.4), _mat(Color(0.07, 0.07, 0.08), 0.4)).name = "Outboard"
	_box(Vector3(0.14, 0.7, 0.2), Vector3(0, 0.3, 2.45), steel)
	# Sillage.
	_wake = _box(Vector3(1.3, 0.01, 3.2), Vector3(0, Water.SURFACE + 0.03, 4.2), _foam())
	_wake.name = "Wake"
	# Équipage : le barreur à la console, le guetteur à l'avant.
	for seat: Vector3 in [Vector3(0, 0.17, 0.85), Vector3(0, 0.17, -1.1)]:
		var man := SoldierModel.new()
		man.name = "Crew"
		man.position = seat
		man.rotation.y = 0.0
		_model.add_child(man)
		_crew.append(man)
		if seat.z < 0.0:
			man.posture = SoldierModel.Posture.CROUCHED
	# Phare.
	_tube(Vector3(0, 1.75, 1.5), Vector3(0, 1.95, 1.5), 0.02, steel)
	_tube(Vector3(0, 1.98, 1.58), Vector3(0, 1.98, 1.38), 0.1, steel).name = "Lamp"
	_lamp = SpotLight3D.new()
	_lamp.name = "Headlight"
	_lamp.position = Vector3(0, 1.98, 1.3)
	_lamp.rotation.x = -0.12
	_lamp.light_color = Color(1.0, 0.96, 0.85)
	_lamp.light_energy = 5.0
	_lamp.spot_range = sight + 2.0
	_lamp.spot_angle = half_angle
	_lamp.spot_attenuation = 0.5
	_model.add_child(_lamp)


func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _foam() -> StandardMaterial3D:
	var material := _mat(Color(0.85, 0.9, 0.95, 0.3), 1.0)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.render_priority = 1
	return material


func _box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	_model.add_child(instance)
	return instance


## Boudin ou tube de `from` à `to`.
func _tube(from: Vector3, to: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = from.distance_to(to) + radius * 2.0
	mesh.radial_segments = 12
	instance.mesh = mesh
	instance.material_override = material
	instance.transform = Transform3D(PatrolBoatModel._basis_along(to - from, Vector3.UP), (from + to) * 0.5)
	_model.add_child(instance)
	return instance


## Sauvegarde rapide (`QuickSave`).
func save_state() -> Dictionary:
	return {"offset": _offset, "direction": _direction, "crew": crew_health.duplicate(), "hull": hull_health, "sunk": is_sunk,
		"at": [global_position.x, global_position.z, rotation.y]}


func load_state(data: Dictionary) -> void:
	_offset = data.get("offset", _offset)
	_direction = data.get("direction", _direction)
	var at: Array = data.get("at", [])
	if at.size() == 3:
		global_position = Vector3(at[0], global_position.y, at[1])
		rotation.y = at[2]
	hull_health = data.get("hull", HULL_HEALTH)
	var crew: Array = data.get("crew", [CREW_HEALTH, CREW_HEALTH])
	for index in mini(crew.size(), _crew.size()):
		crew_health[index] = float(crew[index])
		if not crew_alive(index):
			_drop_crew(index)
	if hull_health <= 0.0 or (not crew_alive(HELMSMAN) and not crew_alive(LOOKOUT)):
		# Déjà neutralisé à la sauvegarde : pas d'objectif rempli deux fois.
		var id := objective_id
		objective_id = &""
		_neutralize(hull_health <= 0.0 or bool(data.get("sunk", false)))
		objective_id = id
		if is_sunk:
			_sink = 1.0
			_model.position.y = -SINK_DEPTH
			_model.rotation.x = 0.25

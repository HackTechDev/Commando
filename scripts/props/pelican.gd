@tool
class_name Pelican
extends StaticBody3D
## Le Pélican, cargo original à décollage vertical, posé : extérieur
## (`PelicanModel`) et deux ponts aménagés (`PelicanInterior`), praticables à
## pied.
##
## On monte par la porte-rampe arrière (`cargo_open`), au pupitre
## (`TriggerZone` à méta `pelican_action` = "cargo") ; elle n'est praticable
## qu'une fois au sol. Une zone à méta `pelican_objective` remplit l'objectif
## de cet identifiant.
##
## Vol (`fly_circuit`, méta `pelican_action` = "circuit") : rampe refermée, il
## s'élève à la verticale, bascule ses propulseurs vers l'arrière, fait un
## tour à gauche, revient au-dessus de sa place en les redressant et s'y pose
## à la verticale ; la rampe se rouvre s'il y a quelqu'un à bord. Seule la
## cellule (`airframe`) bouge : en vol, l'appareil n'a plus de collision. Ce
## qui est à bord (opérateurs, ennemis, caisses) est emporté, figé ; les
## opérateurs portent la méta `CARRIER_META` (vues subjectives, caméra).
##
## Évasion (`extraction`) : la place du pilote met les réacteurs en route si
## toute l'équipe en vie est à bord et les autres objectifs remplis
## (`extract_problem`). Ils chauffent `WARMUP_TIME` s, rampe comme elle est :
## leur bruit attire les gardes, il faut tenir la soute. Puis la rampe se
## ferme, il décolle et quitte la carte : mission réussie. Le début du
## préchauffage est annoncé par l'objectif `ENGINES_SIGNAL` (renforts).
## `codes_objective` est rempli dès qu'un opérateur a pris les documents d'un
## officier.
##
## Vue de dessus, avec un opérateur à bord : la coque s'estompe
## (`OcclusionFader`), les hauts de cloisons et plafonds sont retirés, et le
## pont supérieur est caché si l'équipe est en bas (opérateurs sélectionnés
## d'abord). À la première et à la troisième personne, tout reste en place.

const LAYER_FLOOR := 1 << 0
const LAYER_OCCLUDERS := 1 << 1
## Porte-rampe : charnière au seuil arrière, longueur, durée de la manœuvre.
const HINGE := Vector3(0.0, PelicanInterior.LOWER, PelicanModel.BACK)
const RAMP_LENGTH := 6.6
const OPEN_TIME := 5.0
## Opacité retirée à la coque quand un opérateur est à bord.
const ABOARD_FADE := 0.97
const CRATE := preload("res://scenes/props/crate.tscn")
const CHECK_INTERVAL := 0.1

## Méta d'un opérateur emporté : la cellule (Node3D) qui le porte.
const CARRIER_META := &"carrier"

## Vol : hauteurs du stationnaire et du circuit (m), vitesse (m/s),
## accélération et freinage (m/s²), longueur des branches et rayon des
## virages (m).
const HOVER_HEIGHT := 20.0
const CIRCUIT_HEIGHT := 45.0
const CRUISE_SPEED := 32.0
const ACCEL := 4.0
const BRAKE := 3.0
const LEG := 220.0
const TURN_RADIUS := 100.0
## Vitesse la plus faible sur le trajet (m/s), pas du trajet (m).
const CREEP_SPEED := 0.8
const PATH_STEP := 4.0
## Durées (s) : mise en régime, montée et descente à la verticale.
const SPOOL_TIME := 2.5
const LIFT_TIME := 8.0
const DESCENT_TIME := 10.0
## Vitesses où les propulseurs commencent et finissent de basculer (m/s), et
## vitesse du basculement (par s).
const TILT_SPEEDS := Vector2(3.0, 24.0)
const TILT_RATE := 0.35
## Assiette : piqué par accélération (radians par m/s²), inclinaison par
## vitesse de virage (s), maximum (radians), lissage.
const PITCH_PER_ACCEL := 0.018
const BANK_PER_TURN := 1.1
const BANK_MAX := 0.42
const ATTITUDE_SMOOTHING := 1.8
## Réacteurs : volume et hauteur du son, portée ; bruit au sol à plein
## régime (m), hauteur où il ne s'entend plus, intervalle (s).
const ENGINE_VOLUME := Vector2(-22.0, 4.0)
const ENGINE_PITCH := Vector2(0.75, 1.3)
const ENGINE_RANGE := 500.0
const ENGINE_NOISE := 70.0
const NOISE_CEILING := 100.0
const NOISE_INTERVAL := 1.5
## Poussière soulevée au sol sous cette hauteur (m).
const DUST_HEIGHT := 16.0
## Après l'atterrissage, les zones à bord voient les opérateurs « entrer » à
## nouveau : elles sont ignorées pendant ce temps (s).
const LANDING_GRACE := 1.0

## Évasion : préchauffage (s), rappel à mi-chemin, régime ; trajet du départ
## (longueur et hauteur atteinte, m) ; intervalle des vérifications (s).
const WARMUP_TIME := 20.0
const WARMUP_POWER := 0.6
const ENGINES_SIGNAL := &"pelican_engines"
const DEPART_LENGTH := 700.0
const DEPART_HEIGHT := 130.0
const TEAM_CHECK := 0.5

enum Flight { PARKED, WARMING, CLOSING, SPOOLING, LIFTING, CRUISING, DESCENDING }

@export_range(0.0, 1.0) var cargo_open: float = 0.0:
	set(value):
		cargo_open = clampf(value, 0.0, 1.0)
		_pose_ramp()

## Objectif rempli après un tour avec au moins un opérateur à bord.
@export var flight_objective: StringName = &""

@export_group("Mission")
## Vaisseau d'évasion : part avec l'équipe et réussit la mission.
@export var extraction: bool = false
@export var extraction_objective: StringName = &""
## Rempli quand un opérateur a pris les documents d'un officier (codes de
## démarrage).
@export var codes_objective: StringName = &""
@export_group("")

## Cellule mobile : modèle et aménagement.
var airframe: Node3D
var flight: Flight = Flight.PARKED
## Régime des réacteurs (0 à 1).
var power: float = 0.0
var model: PelicanModel
var interior: PelicanInterior
## Pont supérieur affiché (vue de dessus) ; toujours vrai sans personne à bord.
var upper_shown: bool = true

var _ramp: Node3D
var _ramp_floor: StaticBody3D
var _door_plug: StaticBody3D
var _upper_floor: StaticBody3D
var _tween: Tween
var _check_left: float = 0.0
var _path: Curve3D
var _travel: float = 0.0
var _phase_time: float = 0.0
var _last_speed: float = 0.0
var _yaw: float = 0.0
var _pitch: float = 0.0
var _bank: float = 0.0
## Emportés : nœud → [place dans la cellule, mode de traitement, couche].
var _carried: Dictionary = {}
var _engine: AudioStreamPlayer3D
var _dust: GPUParticles3D
var _noise_left: float = 0.0
var _grace_left: float = 0.0
## Parti pour de bon (évasion) ; codes déjà pris ; ennemis du pont supérieur
## cachés avec lui.
var departed: bool = false
var _codes_taken: bool = false
var _reminded: bool = false
var _team_check_left: float = 0.0
var _hidden_enemies: Array[Node3D] = []


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group(QuickSave.GROUP)



func _ready() -> void:
	for child in get_children():
		child.free()
	collision_layer = LAYER_OCCLUDERS
	collision_mask = 0
	airframe = Node3D.new()
	airframe.name = "Airframe"
	add_child(airframe)
	model = PelicanModel.new()
	model.name = "Model"
	airframe.add_child(model)
	interior = PelicanInterior.new()
	interior.name = "Interior"
	interior.set_meta(OcclusionFader.KEEP_META, true)
	airframe.add_child(interior)
	interior.build()
	_build_collision()
	_build_floors()
	_build_ramp()
	_build_lights()
	_load_crates()
	_build_engines()
	_pose_ramp()
	_apply_door(cargo_open >= 1.0)


# --- Construction -----------------------------------------------------------

func _build_collision() -> void:
	for box in interior.solids:
		_add_box(self, box)
	for slope in interior.slopes:
		var shape := _add_box(self, AABB(-(slope[1] as Vector3) * 0.5, slope[1]))
		shape.transform = Transform3D(Basis(Vector3.RIGHT, slope[2]), slope[0])
	var front := PelicanModel.FRONT
	var length := PelicanModel.BACK - front
	# Ventre, dos, flancs.
	_add_box(self, AABB(Vector3(-8.0, PelicanModel.BOTTOM, front), Vector3(16.0, 2.15 - PelicanModel.BOTTOM, length)))
	_add_box(self, AABB(Vector3(-7.8, PelicanInterior.CEILING + 0.05, front), Vector3(15.6, 1.9, length)))
	# Tête (dessous, bâbord, au-dessus du poste), bec, queue.
	_add_box(self, AABB(Vector3(-7.4, 2.2, -36.5), Vector3(14.8, 4.4, 8.4)))
	_add_box(self, AABB(Vector3(-7.4, 6.6, -35.0), Vector3(8.6, 4.4, 6.9)))
	_add_box(self, AABB(Vector3(1.4, 11.1, -33.4), Vector3(6.0, 0.8, 5.4)))
	_add_box(self, AABB(Vector3(-2.2, 3.0, -51.0), Vector3(4.4, 4.2, 14.5)))
	_add_box(self, AABB(Vector3(-5.5, 9.6, 26.0), Vector3(11.0, 3.6, 8.0)))
	_add_box(self, AABB(Vector3(-4.5, 12.0, 34.0), Vector3(9.0, 1.2, 11.0)))
	for side: float in [-1.0, 1.0]:
		_add_box(self, _mirrored(side, Vector2(7.75, 9.2), Vector2(2.0, 11.0), Vector2(front, PelicanModel.BACK)))
		# Hanche, à côté de la rampe.
		_add_box(self, _mirrored(side, Vector2(5.3, 8.8), Vector2(1.6, 10.0), Vector2(PelicanModel.BACK, 31.0)))
		_add_box(self, _mirrored(side, Vector2(9.0, 16.0), Vector2(12.0, 15.4), Vector2(-17.0, 7.0)))
		_add_box(self, _mirrored(side, Vector2(16.0, 24.0), Vector2(10.2, 14.8), Vector2(-14.0, 3.5)))
		_add_box(self, _mirrored(side, Vector2(9.0, 13.5), Vector2(8.9, 10.8), Vector2(13.0, 21.6)))
		for at in PelicanModel.THRUSTERS:
			var r: float = at[3]
			_add_box(self, _mirrored(side, Vector2(at[0] - r, at[0] + r), Vector2(at[1] - at[4] * 0.55, at[1] + at[4] * 0.5), Vector2(at[2] - r, at[2] + r)))
		for leg in PelicanModel.LEGS:
			_add_box(self, _mirrored(side, Vector2(leg.x - 1.5, leg.x + 1.5), Vector2(0.0, 2.0), Vector2(leg.y - 2.3, leg.y + 1.3)))


## Boîte du côté `side`, de |x|, y et z donnés par leurs bornes.
static func _mirrored(side: float, x: Vector2, y: Vector2, z: Vector2) -> AABB:
	return AABB(Vector3(x.x if side > 0.0 else -x.y, y.x, z.x), Vector3(x.y - x.x, y.y - y.x, z.y - z.x))


func _build_floors() -> void:
	var half := PelicanInterior.HALF
	var lower := PelicanInterior.LOWER
	var upper := PelicanInterior.UPPER
	var hold := PelicanInterior.HOLD
	var bridge := PelicanInterior.BRIDGE
	var front := PelicanInterior.FRONT
	var faces := PackedVector3Array()
	_floor(faces, Rect2(-half, front, half * 2.0, PelicanModel.BACK - front), lower)
	_floor_body("LowerFloor", faces)
	faces = PackedVector3Array()
	_floor(faces, Rect2(-half, hold, half * 2.0, bridge - hold), upper)
	for side: float in [-1.0, 1.0]:
		var walk := PelicanInterior.SIDE_WALK
		_floor(faces, Rect2(walk if side > 0.0 else -half, bridge, half - walk, PelicanInterior.SIDE_END - bridge), upper)
		var a := side * PelicanInterior.STAIR_IN
		var b := side * walk
		_quad(faces, Vector3(a, lower, PelicanInterior.STAIR_FOOT), Vector3(b, lower, PelicanInterior.STAIR_FOOT), Vector3(b, upper, bridge), Vector3(a, upper, bridge))
	_floor_body("Walkways", faces)
	faces = PackedVector3Array()
	_floor(faces, Rect2(-half, front, half * 2.0, hold - front), upper)
	_floor(faces, Rect2(PelicanInterior.COCKPIT.x, PelicanInterior.COCKPIT_FRONT, PelicanInterior.COCKPIT.y - PelicanInterior.COCKPIT.x, front - PelicanInterior.COCKPIT_FRONT), upper)
	_upper_floor = _floor_body("UpperFloor", faces)


func _build_ramp() -> void:
	var half := PelicanModel.DOOR_HALF
	var faces := PackedVector3Array()
	var foot := ramp_foot()
	_quad(faces, Vector3(-half, HINGE.y, HINGE.z), Vector3(half, HINGE.y, HINGE.z), Vector3(half, 0.0, foot), Vector3(-half, 0.0, foot))
	_ramp_floor = _floor_body("RampFloor", faces)
	_door_plug = StaticBody3D.new()
	_door_plug.name = "DoorPlug"
	_door_plug.collision_mask = 0
	add_child(_door_plug)
	_add_box(_door_plug, AABB(Vector3(-half, HINGE.y, HINGE.z - 0.3), Vector3(half * 2.0, PelicanModel.DOOR_TOP - HINGE.y, 0.4)))
	# Plateau le long de +Z, strié, bandes de bord.
	_ramp = Node3D.new()
	_ramp.name = "Ramp"
	_ramp.position = HINGE
	interior.add_child(_ramp)
	_slab(Vector3(0, -0.15, RAMP_LENGTH * 0.5), Vector3(half * 2.0, 0.3, RAMP_LENGTH), PelicanModel.HULL_DARK)
	for side: float in [-1.0, 1.0]:
		_slab(Vector3(side * (half - 0.2), 0.01, RAMP_LENGTH * 0.5), Vector3(0.3, 0.04, RAMP_LENGTH), PelicanModel.ORANGE)
	for n in 12:
		_slab(Vector3(0, 0.01, 0.4 + n * 0.52), Vector3(half * 2.0 - 1.0, 0.04, 0.08), PelicanModel.METAL)


func _slab(center: Vector3, size: Vector3, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.75
	box.material = material
	mesh.mesh = box
	mesh.position = center
	_ramp.add_child(mesh)


## Éclairage : soute, couloirs et salles (sans ombres).
func _build_lights() -> void:
	var warm := Color(1.0, 0.87, 0.7)
	var low := PelicanInterior.LOWER + 3.2
	var high := PelicanInterior.UPPER + 2.8
	for light: Array in [
		[Vector3(0, 8.5, 2.0), 14.0, 1.3, warm, true], [Vector3(0, 8.5, 12.0), 14.0, 1.3, warm, true], [Vector3(0, 8.5, 21.0), 14.0, 1.3, warm, true],
		[Vector3(-4.6, low, -11.5), 8.0, 1.6, Color(0.45, 1.0, 0.85), true], [Vector3(4.5, low, -11.5), 8.0, 1.2, warm, true],
		[Vector3(-4.6, low, -22.5), 8.0, 1.4, Color(0.85, 0.95, 1.0), true], [Vector3(4.5, low, -22.5), 8.0, 1.1, warm, true], [Vector3(0, low, -17.0), 9.0, 0.7, warm, true],
		[Vector3(-4.5, high, -9.5), 7.0, 0.9, warm, false], [Vector3(4.5, high, -9.5), 7.0, 0.9, warm, false],
		[Vector3(-4.5, high, -16.5), 7.0, 0.9, warm, false], [Vector3(4.5, high, -16.5), 7.0, 0.9, warm, false],
		[Vector3(-3.2, high, -24.5), 9.0, 1.2, warm, false], [Vector3(4.7, high, -25.5), 8.0, 0.8, Color(0.55, 0.8, 1.0), false],
	]:
		var lamp := OmniLight3D.new()
		lamp.position = light[0]
		lamp.omni_range = light[1]
		lamp.light_energy = light[2]
		lamp.light_color = light[3]
		# Les lampes du pont supérieur s'éteignent avec lui.
		(interior if light[4] else interior.get_node(^"Upper")).add_child(lamp)


## Cargaison : caisses escaladables, en piles, l'allée centrale libre.
func _load_crates() -> void:
	for at: Vector3 in [Vector3(-2.2, 0, 4.0), Vector3(-2.2, 0, 5.25), Vector3(-2.2, 1.2, 4.6), Vector3(2.2, 0, 10.5), Vector3(3.45, 0, 10.5), Vector3(2.2, 0, 11.75),
			Vector3(2.8, 1.2, 10.5), Vector3(-6.6, 0, 11.0), Vector3(-6.6, 0, 12.25), Vector3(-6.6, 0, 13.5), Vector3(-6.6, 1.2, 12.25), Vector3(-2.6, 0, 15.5), Vector3(6.7, 0, 15.5), Vector3(6.7, 0, 16.75)]:
		var crate := CRATE.instantiate() as Node3D
		crate.position = at + Vector3.UP * PelicanInterior.LOWER
		crate.set_meta(OcclusionFader.KEEP_META, true)
		add_child(crate)


# --- Porte-rampe ------------------------------------------------------------

## Bout de la rampe au sol (z).
static func ramp_foot() -> float:
	return HINGE.z + sqrt(RAMP_LENGTH * RAMP_LENGTH - HINGE.y * HINGE.y)


func _pose_ramp() -> void:
	if _ramp:
		_ramp.rotation.x = lerpf(-PI * 0.5, asin(HINGE.y / RAMP_LENGTH), ease(cargo_open, -2.0))


## Rampe praticable (au sol) ou porte fermée ; recalcule la navigation.
func _apply_door(down: bool) -> void:
	_ramp_floor.collision_layer = LAYER_FLOOR if down else 0
	_door_plug.collision_layer = 0 if down else LAYER_OCCLUDERS
	if is_inside_tree() and not Engine.is_editor_hint():
		EventBus.navigation_obstacle_moved.emit()


func ramp_down() -> bool:
	return _ramp_floor != null and _ramp_floor.collision_layer != 0


func open_cargo() -> void:
	_animate(1.0)
	_tween.tween_callback(_apply_door.bind(true))


func close_cargo() -> void:
	_apply_door(false)
	_animate(0.0)


func _animate(goal: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "cargo_open", goal, OPEN_TIME * absf(goal - cargo_open))


func trigger(zone: Node) -> void:
	if zone == null or flight != Flight.PARKED or _grace_left > 0.0:
		return
	var action := String(zone.get_meta(&"pelican_action", ""))
	if action == "circuit" and extraction:
		start_engines()
	elif action == "circuit":
		fly_circuit()
	elif action == "cargo":
		if cargo_open < 0.5:
			open_cargo()
		else:
			close_cargo()
	var id := StringName(zone.get_meta(&"pelican_objective", ""))
	if id != &"":
		EventBus.objective_completed.emit(id)


# --- Vol --------------------------------------------------------------------

## Vrai du décollage à l'atterrissage.
func is_flying() -> bool:
	return flight > Flight.CLOSING


## Fait un tour de piste (refuse s'il est déjà parti) ; referme la rampe.
func fly_circuit() -> bool:
	if flight != Flight.PARKED:
		return false
	flight = Flight.CLOSING
	EventBus.radio_message.emit("Pilote : « Je ferme la rampe. On décolle, accrochez-vous. »")
	if cargo_open > 0.0:
		close_cargo()
		_tween.tween_callback(_take_off)
	else:
		_take_off()
	return true


## Raison pour laquelle l'évasion ne peut pas commencer ("" : prêt).
func extract_problem() -> String:
	var objectives := get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	if objectives and not objectives.done_except(String(extraction_objective)):
		return "Démarrage impossible : il reste des objectifs"
	var aboard := passengers()
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and not unit in aboard:
			return "Il manque quelqu'un à bord"
	return "" if not aboard.is_empty() else "Personne à bord"


## Met les réacteurs en route (évasion). Renvoie faux si c'est impossible ;
## l'opérateur à la place du pilote dit pourquoi.
func start_engines() -> bool:
	if flight != Flight.PARKED or departed:
		return false
	var problem := extract_problem()
	if problem != "":
		for unit in passengers():
			if unit.global_position.distance_to(to_global(PelicanInterior.PILOT)) < 2.0:
				unit.flash_message(problem)
		return false
	_reminded = false
	_enter_phase(Flight.WARMING)
	EventBus.radio_message.emit("Équipe : « Réacteurs en route. Vingt secondes de chauffe : tenez la soute ! »")
	EventBus.objective_completed.emit(ENGINES_SIGNAL)
	return true


## Préchauffage : attend aussi que toute l'équipe soit à bord.
func _warm_up(delta: float) -> void:
	_phase_time += delta
	if not _reminded and _phase_time >= WARMUP_TIME * 0.5:
		_reminded = true
		EventBus.radio_message.emit("Équipe : « Encore dix secondes ! »")
	if _phase_time < WARMUP_TIME:
		return
	_team_check_left -= delta
	if _team_check_left > 0.0:
		return
	_team_check_left = TEAM_CHECK
	if extract_problem() == "":
		_enter_phase(Flight.PARKED)
		fly_circuit()


func _on_departed() -> void:
	flight = Flight.PARKED
	departed = true
	power = 0.0
	airframe.visible = false
	for body: Variant in _carried:
		if is_instance_valid(body):
			(body as Node3D).visible = false
	if extraction_objective != &"":
		EventBus.objective_completed.emit(extraction_objective)
	EventBus.mission_ended.emit(true, "RÉUSSITE — l'équipe s'est enfuie à bord du Pélican")


## Trajet du départ définitif : droit devant, en montant.
static func departure_path() -> Curve3D:
	var curve := Curve3D.new()
	var count := ceili(DEPART_LENGTH / PATH_STEP)
	for i in count + 1:
		var t := float(i) / count
		curve.add_point(Vector3(0.0, lerpf(HOVER_HEIGHT, DEPART_HEIGHT, smoothstep(0.05, 1.0, t)), -DEPART_LENGTH * t))
	return curve


func _take_off() -> void:
	_path = departure_path() if extraction else circuit_path()
	_travel = 0.0
	_last_speed = 0.0
	_yaw = 0.0
	_pitch = 0.0
	_bank = 0.0
	_grab()
	_set_solid(false)
	_enter_phase(Flight.SPOOLING)


func _enter_phase(next: Flight) -> void:
	flight = next
	_phase_time = 0.0


## Trajet en croisière, du stationnaire au stationnaire : montée, demi-tour à
## gauche, vent arrière, demi-tour, descente (repère de l'appareil posé).
static func circuit_path() -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = 1.0
	var r := TURN_RADIUS
	var leg := func(x: float, from: float, to: float, low: float, high: float) -> void:
		var count := ceili(absf(to - from) / PATH_STEP)
		for i in count:
			var t := float(i) / count
			curve.add_point(Vector3(x, lerpf(low, high, smoothstep(0.15, 1.0, t)), lerpf(from, to, t)))
	var turn := func(z: float, from: float) -> void:
		var count := ceili(PI * r / PATH_STEP)
		for i in count:
			var a := from + PI * i / count
			curve.add_point(Vector3(-r + r * cos(a), CIRCUIT_HEIGHT, z - r * sin(a)))
	leg.call(0.0, 0.0, -LEG, HOVER_HEIGHT, CIRCUIT_HEIGHT)
	turn.call(-LEG, 0.0)
	leg.call(-2.0 * r, -LEG, LEG, CIRCUIT_HEIGHT, CIRCUIT_HEIGHT)
	turn.call(LEG, PI)
	# Symétrique de la montée : la descente finit en palier.
	var count := ceili(LEG / PATH_STEP)
	for i in count + 1:
		var t := float(i) / count
		curve.add_point(Vector3(0.0, lerpf(CIRCUIT_HEIGHT, HOVER_HEIGHT, smoothstep(0.0, 0.85, t)), LEG * (1.0 - t)))
	return curve


## Vitesse à la distance `at` d'un trajet de longueur `total`.
static func cruise_speed(at: float, total: float) -> float:
	var start := CREEP_SPEED * CREEP_SPEED
	return minf(CRUISE_SPEED, minf(sqrt(start + 2.0 * ACCEL * maxf(at, 0.0)), sqrt(start + 2.0 * BRAKE * maxf(total - at, 0.0))))


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_grace_left -= delta
	_update_engines(delta)
	if codes_objective != &"" and not _codes_taken:
		_watch_codes()
	if flight == Flight.WARMING:
		_warm_up(delta)
	if not is_flying():
		return
	_phase_time += delta
	var at := Vector3.ZERO
	var pitch_goal := 0.0
	var bank_goal := 0.0
	var tilt_goal := 0.0
	match flight:
		Flight.SPOOLING:
			if _phase_time >= SPOOL_TIME:
				_enter_phase(Flight.LIFTING)
		Flight.LIFTING:
			at.y = HOVER_HEIGHT * smoothstep(0.0, 1.0, _phase_time / LIFT_TIME)
			if _phase_time >= LIFT_TIME:
				_enter_phase(Flight.CRUISING)
		Flight.CRUISING:
			var total := _path.get_baked_length()
			# Départ définitif : pas de freinage au bout.
			var speed := cruise_speed(_travel, INF if extraction else total)
			_travel += speed * delta
			at = _path.sample_baked(_travel)
			var ahead := _path.sample_baked(minf(_travel + 5.0, total)) - _path.sample_baked(maxf(_travel - 5.0, 0.0))
			var yaw := atan2(-ahead.x, -ahead.z)
			bank_goal = clampf(wrapf(yaw - _yaw, -PI, PI) / delta * BANK_PER_TURN, -BANK_MAX, BANK_MAX)
			_yaw = yaw
			# Il pique en accélérant, se cabre en freinant.
			pitch_goal = -(speed - _last_speed) / delta * PITCH_PER_ACCEL
			_last_speed = speed
			tilt_goal = smoothstep(TILT_SPEEDS.x, TILT_SPEEDS.y, speed)
			if _travel >= total and extraction:
				_on_departed()
				return
			if _travel >= total:
				_yaw = 0.0
				_enter_phase(Flight.DESCENDING)
		Flight.DESCENDING:
			at.y = HOVER_HEIGHT * (1.0 - smoothstep(0.0, 1.0, _phase_time / DESCENT_TIME))
			if _phase_time >= DESCENT_TIME:
				_land()
				return
	model.thruster_tilt = move_toward(model.thruster_tilt, tilt_goal, TILT_RATE * delta)
	var blend := 1.0 - exp(-ATTITUDE_SMOOTHING * delta)
	_pitch = lerpf(_pitch, pitch_goal, blend)
	_bank = lerpf(_bank, bank_goal, blend)
	airframe.transform = Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, _bank)), at)
	_carry()


func _watch_codes() -> void:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		if node is Commando and (node as Commando).has_documents:
			_codes_taken = true
			EventBus.objective_completed.emit(codes_objective)
			return


func _land() -> void:
	airframe.transform = Transform3D.IDENTITY
	model.thruster_tilt = 0.0
	flight = Flight.PARKED
	_grace_left = LANDING_GRACE
	_set_solid(true)
	var travelled := _carried.keys().any(func(node: Variant) -> bool: return is_instance_valid(node) and node is Commando)
	_release()
	if travelled:
		EventBus.radio_message.emit("Pilote : « Posé. J'ouvre la rampe. »")
		open_cargo()
		if flight_objective != &"":
			EventBus.objective_completed.emit(flight_objective)


## Collisions de l'appareil : aucune en vol.
func _set_solid(solid: bool) -> void:
	collision_layer = LAYER_OCCLUDERS if solid else 0
	for body: Node in get_children():
		if body is StaticBody3D and body != _ramp_floor and body != _door_plug and not body is Climbable:
			(body as StaticBody3D).collision_layer = LAYER_FLOOR if solid else 0
	if solid:
		_apply_door(cargo_open >= 1.0)
	else:
		_ramp_floor.collision_layer = 0
		_door_plug.collision_layer = 0
		EventBus.navigation_obstacle_moved.emit()


## Emporte ce qui est à bord : opérateurs, ennemis et caisses.
func _grab() -> void:
	_carried.clear()
	for group: StringName in [&"commandos", Enemy.ALL_GROUP, &"climbables"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as CollisionObject3D
			if body == null or _carried.has(body) or not is_aboard(to_local(body.global_position)):
				continue
			if body is Commando:
				(body as Commando).stop()
				body.set_meta(CARRIER_META, airframe)
			_carried[body] = [airframe.global_transform.affine_inverse() * body.global_transform, body.process_mode, body.collision_layer]
			if body is Climbable:
				body.collision_layer = 0
			else:
				body.process_mode = Node.PROCESS_MODE_DISABLED


func _carry() -> void:
	for body: Variant in _carried:
		if is_instance_valid(body):
			(body as Node3D).global_transform = airframe.global_transform * (_carried[body][0] as Transform3D)


func _release() -> void:
	_carry()
	for body: Variant in _carried:
		if not is_instance_valid(body):
			continue
		if body is Climbable:
			(body as Climbable).collision_layer = _carried[body][2]
		else:
			(body as Node).process_mode = _carried[body][1]
		if (body as Node).has_meta(CARRIER_META):
			(body as Node).remove_meta(CARRIER_META)
	_carried.clear()


func _build_engines() -> void:
	if Engine.is_editor_hint():
		return
	_engine = AudioStreamPlayer3D.new()
	_engine.name = "EngineSound"
	_engine.stream = Sfx.stream(&"jet")
	_engine.bus = &"SFX"
	_engine.position = Vector3(0.0, 8.0, 0.0)
	_engine.unit_size = 35.0
	_engine.max_distance = ENGINE_RANGE
	airframe.add_child(_engine)
	# Poussière chassée en couronne sous les propulseurs.
	_dust = GPUParticles3D.new()
	_dust.name = "Dust"
	_dust.emitting = false
	_dust.amount = 140
	_dust.lifetime = 2.6
	_dust.visibility_aabb = AABB(Vector3(-60, -2, -60), Vector3(120, 20, 120))
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	motion.emission_ring_axis = Vector3.UP
	motion.emission_ring_radius = 20.0
	motion.emission_ring_inner_radius = 9.0
	motion.emission_ring_height = 0.4
	motion.radial_velocity_min = 5.0
	motion.radial_velocity_max = 11.0
	motion.gravity = Vector3(0.0, 0.7, 0.0)
	motion.damping_min = 1.5
	motion.damping_max = 3.0
	motion.scale_min = 4.0
	motion.scale_max = 9.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	motion.color_ramp = ramp
	_dust.process_material = motion
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(0.5, 0.0)
	var soft := Gradient.new()
	soft.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	puff.gradient = soft
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.proximity_fade_enabled = true
	material.proximity_fade_distance = 2.5
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(0.6, 0.54, 0.45, 0.28)
	material.albedo_texture = puff
	var quad := QuadMesh.new()
	quad.material = material
	_dust.draw_pass_1 = quad
	add_child(_dust)


## Régime, éclat, son, poussière, et bruit au sol (il intrigue les gardes).
func _update_engines(delta: float) -> void:
	var goal := 0.0
	match flight:
		Flight.WARMING, Flight.CLOSING:
			goal = WARMUP_POWER if extraction else 0.0
		Flight.SPOOLING, Flight.LIFTING, Flight.DESCENDING:
			goal = 1.0
		Flight.CRUISING:
			goal = 0.75
	power = move_toward(power, goal, delta * (0.45 if goal > power else 0.25))
	model.burn = power
	var height := airframe.position.y
	_dust.emitting = power > 0.45 and height < DUST_HEIGHT
	_noise_left -= delta
	var reach := ENGINE_NOISE * power * clampf(1.0 - height / NOISE_CEILING, 0.0, 1.0)
	if reach > 1.0 and _noise_left <= 0.0:
		_noise_left = NOISE_INTERVAL
		var under := airframe.global_position
		EventBus.noise_emitted.emit(Vector3(under.x, global_position.y, under.z), reach, &"distraction")
	if power > 0.0:
		_engine.volume_db = lerpf(ENGINE_VOLUME.x, ENGINE_VOLUME.y, power)
		_engine.pitch_scale = lerpf(ENGINE_PITCH.x, ENGINE_PITCH.y, power)
		if not _engine.playing:
			_engine.play()
	elif _engine.playing:
		_engine.stop()


# --- À bord -----------------------------------------------------------------

## Vrai si `at` (repère du nœud) est à bord.
static func is_aboard(at: Vector3) -> bool:
	if at.y < PelicanInterior.LOWER - 0.5 or at.y > PelicanInterior.CEILING:
		return false
	if absf(at.x) <= PelicanInterior.HALF and at.z >= PelicanInterior.FRONT and at.z <= PelicanModel.BACK:
		return true
	return at.x >= PelicanInterior.COCKPIT.x and at.x <= PelicanInterior.COCKPIT.y \
			and at.z >= PelicanInterior.COCKPIT_FRONT and at.z <= PelicanInterior.FRONT and at.y >= PelicanInterior.UPPER - 0.5


## Opérateurs vivants à bord.
func passengers() -> Array[Commando]:
	var found: Array[Commando] = []
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and is_aboard(airframe.to_local(unit.global_position)):
			found.append(unit)
	return found


## Estompage de la coque (`OcclusionFader`).
func occlusion_fade() -> float:
	return ABOARD_FADE if not passengers().is_empty() else OcclusionFader.FADE


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		_update_cutaway()


## Coupe des ponts en vue de dessus.
func _update_cutaway() -> void:
	var aboard := passengers()
	# En vol, la coque n'est plus estompée : tout est en place.
	var cut := not aboard.is_empty() and not OcclusionFader.first_person and not is_flying()
	var chosen := aboard.filter(func(unit: Commando) -> bool: return unit in SelectionManager.selected)
	if chosen.is_empty():
		chosen = aboard
	upper_shown = not cut or chosen.any(func(unit: Commando) -> bool: return airframe.to_local(unit.global_position).y > PelicanInterior.UPPER - 0.6)
	(interior.get_node(^"Upper") as Node3D).visible = upper_shown
	for tops: NodePath in [^"LowerTops", ^"UpperTops"]:
		(interior.get_node(tops) as Node3D).visible = not cut
	model.markings.visible = not cut
	# Les ennemis du pont caché le sont aussi.
	for enemy in _hidden_enemies:
		if is_instance_valid(enemy):
			enemy.visible = true
	_hidden_enemies.clear()
	if not upper_shown:
		for node in get_tree().get_nodes_in_group(Enemy.ALL_GROUP):
			var enemy := node as Enemy
			var at := to_local(enemy.global_position) if enemy else Vector3.ZERO
			if enemy and enemy.visible and is_aboard(at) and at.y > PelicanInterior.UPPER - 0.6 and at.z < PelicanInterior.HOLD:
				enemy.visible = false
				_hidden_enemies.append(enemy)
	# Pont caché : les clics le traversent.
	_upper_floor.set_meta(OcclusionFader.FADED_META, not upper_shown)


# --- Sauvegarde rapide ------------------------------------------------------

## En vol, l'appareil est enregistré posé ; la rampe et le préchauffage sont
## repris où ils en étaient.
func save_state() -> Dictionary:
	return {"open": cargo_open >= 0.5, "warming": _phase_time if flight == Flight.WARMING else -1.0, "codes": _codes_taken}


func load_state(data: Dictionary) -> void:
	if _tween:
		_tween.kill()
	_codes_taken = data.get("codes", false)
	cargo_open = 1.0 if data.get("open", false) else 0.0
	_apply_door(cargo_open >= 1.0)
	var warming: float = data.get("warming", -1.0)
	_enter_phase(Flight.WARMING if warming >= 0.0 else Flight.PARKED)
	_phase_time = maxf(warming, 0.0)
	_reminded = warming >= WARMUP_TIME * 0.5
	_grace_left = LANDING_GRACE


# --- Outils -----------------------------------------------------------------

static func _add_box(body: Node3D, box: AABB) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = box.size
	shape.shape = box_shape
	shape.position = box.get_center()
	body.add_child(shape)
	return shape


func _floor_body(body_name: String, faces: PackedVector3Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = LAYER_FLOOR
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	concave.backface_collision = true
	concave.set_faces(faces)
	shape.shape = concave
	body.add_child(shape)
	add_child(body)
	return body


static func _floor(faces: PackedVector3Array, area: Rect2, y: float) -> void:
	_quad(faces, Vector3(area.position.x, y, area.position.y), Vector3(area.end.x, y, area.position.y), Vector3(area.end.x, y, area.end.y), Vector3(area.position.x, y, area.end.y))


## Quadrilatère d'un sol, face praticable vers le haut.
static func _quad(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for tri: Array in [[a, b, c], [a, c, d]]:
		var p: Vector3 = tri[0]
		var q: Vector3 = tri[1]
		var r: Vector3 = tri[2]
		faces.append_array([p, r, q] if (q - p).cross(r - p).y > 0.0 else [p, q, r])

@tool
class_name SkyMaster
extends StaticBody3D
## HCA-40 Sky Master posé (`SkyMasterModel`) : corps de collision (fuselage,
## ailes, nacelles, dérives, jambes du train) dans la couche des occultants.
## Le ventre est à 3 m du sol : on passe dessous, entre les jambes du train.
## La soute est creuse : plancher praticable (couche du sol), parois et
## plafond ; portes ouvertes, on y monte à pied par la rampe avant ou la
## porte-rampe arrière, et on la traverse. Portes fermées, le nez et la
## porte arrière la bouchent.
##
## Le nez-soute et la porte-rampe arrière s'ouvrent et se ferment en
## `OPEN_TIME` s (`open_cargo`, `close_cargo`), ou sont réglés d'emblée
## (`cargo_open`, `rear_open`). Les rampes deviennent praticables une fois
## au sol et cessent de l'être dès qu'elles se relèvent ; la navigation est
## recalculée à chaque fois. Un `TriggerZone` qui le désigne (pupitre d'une
## carte d'essai) ouvre la soute si elle est fermée, la ferme sinon ; avec
## la méta `sky_master_action` à « circuit », il fait un tour de piste.
##
## Tour de piste (`fly_circuit`) : soute refermée, il roule droit devant en
## accélérant, décolle, monte, vire deux fois à gauche (vent arrière), se
## présente en finale dans l'axe, se pose et freine pour s'arrêter à sa
## place de départ. Seul le modèle bouge : en vol, l'appareil n'a plus de
## collision (la navigation est recalculée au départ et à l'arrivée). Les
## opérateurs restés dans la soute sont emportés, figés, et reprennent vie
## à l'arrêt.
##
## Extraction (`extraction`) : posé soute ouverte, il attend l'équipe. Quand
## tous les opérateurs en vie sont dans la soute et les autres objectifs
## remplis, le pilote l'annonce, referme la soute au bout de
## `DEPART_DELAY` s (annulé si quelqu'un redescend), décolle droit devant et
## monte jusqu'à quitter la carte : objectif `extraction_objective` rempli,
## mission réussie.
##
## Arrivée (`start_away`) : absent au départ, il arrive quand l'objectif
## `arrive_after` est rempli (ou sur `arrive`) : finale depuis le bord de
## la carte, atterrissage, arrêt à sa place, puis il ouvre sa soute.
##
## Dégâts (`structure`) : les balles l'éraflent (blindé), les explosions
## (grenade, charge, roquette) l'entament selon la distance à la coque.
## Jauge dès le premier dégât, fumée puis feu aux nacelles ; détruit, il
## explose et reste en épave noircie (en vol, il s'écrase là où il est) ;
## ceux qui sont à bord y restent. Avion d'extraction détruit : mission
## échouée.

const LAYER_FLOOR := 1 << 0
const LAYER_OCCLUDERS := 1 << 1
const OPEN_TIME := 6.0
## Bas du fuselage (dessous du ventre), haut du dos.
const BELLY := 3.0
const BACK := 10.0
## Demi-largeur du fuselage, de la praticable des rampes.
const HULL_HALF := 6.5
const RAMP_HALF := 3.6
## Avant du nez, épaisseur des portes fermées.
const NOSE_TIP := -27.0
const DOOR_THICK := 0.6

## Tour de piste (repère de l'appareil posé, l'avant vers -Z) : vitesse
## en vol, accélération au roulage, freinage après l'atterrissage (m/s,
## m/s²), hauteur du circuit, pente de montée et de descente (degrés),
## rayon des virages, longueur de la branche après la montée.
const CRUISE_SPEED := 45.0
const ROLL_ACCEL := 5.0
const BRAKE := 4.0
const CIRCUIT_HEIGHT := 50.0
const CLIMB_SLOPE := 10.0
const DESCENT_SLOPE := 6.0
const TURN_RADIUS := 220.0
const UPWIND := 210.0
## Pas d'échantillonnage du trajet (m), des virages (degrés).
const PATH_STEP := 2.0
const ARC_STEP := 3.0
## Assiette : cabré en vol (degrés), inclinaison par vitesse de virage
## (s), inclinaison maximale (degrés), lissage.
const AIR_PITCH := 4.0
const BANK_PER_TURN := 2.0
const BANK_MAX := 30.0
const ATTITUDE_SMOOTHING := 2.5
## Train : rentré à cette distance après le décollage, sorti à cette
## distance avant le toucher (m) ; durée de la manœuvre (s).
const GEAR_UP_AFTER := 40.0
const GEAR_DOWN_BEFORE := 600.0
const GEAR_TIME := 5.0
## Réacteurs : montée et retombée du régime (par s), régime au ralenti,
## volume et hauteur du son du ralenti au plein régime, portée.
const SPOOL_UP := 0.5
const SPOOL_DOWN := 0.25
const IDLE_POWER := 0.35
const ENGINE_VOLUME := Vector2(-22.0, 6.0)
const ENGINE_PITCH := Vector2(0.6, 1.1)
const ENGINE_RANGE := 600.0
## Bruit des réacteurs au sol, sous l'appareil (m, à plein régime ;
## proportionnel au régime) : les gardes à portée, méfiants, viennent voir.
## Intervalle entre deux bruits (s).
const ENGINE_NOISE := 80.0
const NOISE_INTERVAL := 1.5
## Départ définitif : hauteur atteinte, longueur de la montée (m).
const DEPART_HEIGHT := 150.0
const DEPART_CLIMB := 1400.0
## Extraction : attente avant le départ, toute l'équipe à bord (s) ;
## intervalle des vérifications (s).
const DEPART_DELAY := 4.0
const CHECK_INTERVAL := 0.5
## Dégâts : structure neuve, part d'une balle, dégâts d'une explosion au
## contact de la coque ; parts de structure où il fume, où il brûle.
const STRUCTURE := 1600.0
const BULLET_SHARE := 0.1
const BLAST_DAMAGE := 500.0
const SMOKE_SHARE := 0.6
const FIRE_SHARE := 0.3
## Épave : chute (s), explosions (rayon, dégâts, bruit), enfoncement de
## l'épave écrasée, train rentré (m).
const FALL_TIME := 3.5
const WRECK_BLAST := 12.0
const WRECK_DAMAGE := 160.0
const WRECK_NOISE := 150.0
const CRASH_SINK := 2.6
## Feux de l'épave (repère du modèle) : nacelles hautes, basses, dos.
const FIRE_SPOTS: Array[Vector3] = [Vector3(9.2, 11.0, -3.0), Vector3(-17.0, 5.6, 0.0), Vector3(-9.2, 11.0, -3.0), Vector3(17.0, 5.6, 0.0), Vector3(0.0, 10.6, 6.0), Vector3(0.0, 10.2, -12.0)]
## Vitesse au départ et à l'arrêt du roulage (m/s).
const ROLL_START := 1.0
const ROLL_STOP := 0.5

@export_range(0.0, 1.0) var cargo_open: float = 0.0:
	set(value):
		cargo_open = value
		if model:
			model.cargo_open = value
@export_range(0.0, 1.0) var rear_open: float = 0.0:
	set(value):
		rear_open = value
		if model:
			model.rear_open = value

## Objectif accompli quand la soute a fini de s'ouvrir.
@export var open_objective: StringName = &""
@export_group("Mission")
## Avion d'extraction : part avec l'équipe et réussit la mission.
@export var extraction: bool = false
@export var extraction_objective: StringName = &""
## Absent au départ de la mission ; arrive une fois cet objectif rempli
## ("" : seulement sur `arrive`).
@export var start_away: bool = false
@export var arrive_after: StringName = &""
@export_group("")

var model: SkyMasterModel
var _tween: Tween
## Sols des rampes, bouchons du nez et de l'arrière (portes fermées).
var _nose_floor: StaticBody3D
var _rear_floor: StaticBody3D
var _nose_plug: StaticBody3D
var _rear_plug: StaticBody3D
## En tour de piste ; trajet échantillonné (repère de l'appareil posé),
## distance parcourue ; distances du décollage et du toucher.
var flying: bool = false
var _path: PackedVector3Array = PackedVector3Array()
var _travel: float = 0.0
var _liftoff: float = 0.0
var _touchdown: float = 0.0
var _pitch: float = 0.0
var _bank: float = 0.0
var _yaw: float = 0.0
## Opérateurs emportés : opérateur → [place dans le repère du modèle,
## mode de traitement].
var _carried: Dictionary = {}
## Régime des réacteurs (0 : arrêtés, 1 : plein régime), son.
var power: float = 0.0
## Parti pour de bon (extraction) ; en vol de départ ; compte à rebours
## avant le départ (en cours si `_boarding`) ; prochaine vérification.
var departed: bool = false
var _departing: bool = false
## Pas encore arrivé (`start_away`) ; en finale d'arrivée.
var away: bool = false
var _arriving: bool = false
var _boarding: bool = false
var _boarding_left: float = 0.0
var _check_left: float = 0.0
var _engine: AudioStreamPlayer3D
var _noise_left: float = 0.0
## Structure restante ; détruit (épave) ; jauge, feux ; chute en cours.
var structure: float = STRUCTURE
var destroyed: bool = false
var _gauge: Label3D
var _fires: Array[Node3D] = []
var _fall: Tween


func _ready() -> void:
	for child in get_children():
		child.free()
	model = SkyMasterModel.new()
	model.name = "Model"
	add_child(model)
	model.cargo_open = cargo_open
	model.rear_open = rear_open
	collision_layer = LAYER_OCCLUDERS
	collision_mask = 0
	for box: AABB in hull_boxes():
		_add_box(self, box)
	_build_floors()
	_apply_doors(cargo_open >= 1.0, rear_open >= 1.0)
	_build_engine_sound()
	if not Engine.is_editor_hint():
		add_to_group(Explosion.VEHICLES_GROUP)
	if start_away and not Engine.is_editor_hint():
		away = true
		model.visible = false
		_set_solid(false)
		EventBus.objective_completed.connect(_on_objective_completed)


## Volumes de collision du fuselage, soute exceptée (repère de l'appareil).
static func hull_boxes() -> Array[AABB]:
	var floor_y := SkyMasterModel.HOLD_FLOOR
	var top := SkyMasterModel.HOLD_TOP
	var half := SkyMasterModel.HOLD_HALF
	var front := SkyMasterModel.HOLD_FRONT
	var back := SkyMasterModel.HOLD_BACK
	var boxes: Array[AABB] = [
		# Dessous du plancher, plafond.
		AABB(Vector3(-half, BELLY, front), Vector3(half * 2.0, floor_y - 0.05 - BELLY, back - front)),
		AABB(Vector3(-half, top, front), Vector3(half * 2.0, BACK - top, back - front)),
		# Atterrisseur avant.
		AABB(Vector3(-0.9, 0.0, -19.3), Vector3(1.8, BELLY, 1.6)),
	]
	for side: float in [-1.0, 1.0]:
		# Parois de la soute (flancs du fuselage).
		var inner := half if side > 0.0 else -HULL_HALF
		boxes.append(AABB(Vector3(inner, BELLY, front), Vector3(HULL_HALF - half, BACK - BELLY, back - front)))
		# Aile, train principal, nacelle basse, dérive.
		var x0: float = HULL_HALF if side > 0.0 else -22.5
		boxes.append(AABB(Vector3(x0, 3.6, -10.0), Vector3(16.0, 3.4, 28.0)))
		boxes.append(AABB(Vector3(side * SkyMasterModel.MAIN_GEAR_X - 1.4, 0.0, -1.9), Vector3(2.8, BELLY, 7.2)))
		boxes.append(AABB(Vector3(side * 17.0 - 3.3, 2.3, -9.0), Vector3(6.6, 3.4, 14.5)))
		boxes.append(AABB(Vector3(side * 22.8 - 0.6, 1.4, 1.0), Vector3(1.2, 13.0, 13.8)))
	return boxes


## Bout au sol d'une rampe : `-1` vers l'avant, `1` vers l'arrière.
static func ramp_foot(direction: float) -> float:
	var hinge := SkyMasterModel.HOLD_FRONT if direction < 0.0 else SkyMasterModel.HOLD_BACK
	var length := SkyMasterModel.NOSE_RAMP.x if direction < 0.0 else SkyMasterModel.REAR_RAMP.x
	var floor_y := SkyMasterModel.HOLD_FLOOR
	return hinge + direction * sqrt(length * length - floor_y * floor_y)


## Le point `at` (repère de l'appareil) est-il dans la soute ?
static func in_hold(at: Vector3) -> bool:
	return absf(at.x) <= SkyMasterModel.HOLD_HALF and at.z >= SkyMasterModel.HOLD_FRONT and at.z <= SkyMasterModel.HOLD_BACK and at.y >= SkyMasterModel.HOLD_FLOOR - 0.5


func _build_floors() -> void:
	var floor_y := SkyMasterModel.HOLD_FLOOR
	var half := SkyMasterModel.HOLD_HALF
	var front := SkyMasterModel.HOLD_FRONT
	var back := SkyMasterModel.HOLD_BACK
	var faces := PackedVector3Array()
	_floor_quad(faces, Vector3(-half, floor_y, front), Vector3(half, floor_y, front), Vector3(half, floor_y, back), Vector3(-half, floor_y, back))
	_floor_body("HoldFloor", faces)
	var nose := PackedVector3Array()
	var tip := ramp_foot(-1.0)
	_floor_quad(nose, Vector3(-RAMP_HALF, 0.0, tip), Vector3(RAMP_HALF, 0.0, tip), Vector3(RAMP_HALF, floor_y, front), Vector3(-RAMP_HALF, floor_y, front))
	_nose_floor = _floor_body("NoseRampFloor", nose)
	var rear := PackedVector3Array()
	tip = ramp_foot(1.0)
	_floor_quad(rear, Vector3(-RAMP_HALF, floor_y, back), Vector3(RAMP_HALF, floor_y, back), Vector3(RAMP_HALF, 0.0, tip), Vector3(-RAMP_HALF, 0.0, tip))
	_rear_floor = _floor_body("RearRampFloor", rear)
	# Portes fermées : le nez (jusqu'à sa pointe) et la porte arrière.
	_nose_plug = _plug("NosePlug", AABB(Vector3(-HULL_HALF + 0.5, BELLY + 0.4, NOSE_TIP), Vector3(HULL_HALF * 2.0 - 1.0, 5.5, front - NOSE_TIP)))
	_rear_plug = _plug("RearPlug", AABB(Vector3(-half, BELLY, back - DOOR_THICK), Vector3(half * 2.0, BACK - BELLY, DOOR_THICK)))


## Quadrilatère d'un sol, face praticable vers le haut (sens horaire vu
## d'en haut : la navigation ne marche que sur l'avant des faces).
static func _floor_quad(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for tri: Array in [[a, b, c], [a, c, d]]:
		var p: Vector3 = tri[0]
		var q: Vector3 = tri[1]
		var r: Vector3 = tri[2]
		if (q - p).cross(r - p).y > 0.0:
			faces.append_array([p, r, q])
		else:
			faces.append_array([p, q, r])


func _floor_body(body_name: String, faces: PackedVector3Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = LAYER_FLOOR
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var mesh := ConcavePolygonShape3D.new()
	mesh.backface_collision = true
	mesh.set_faces(faces)
	shape.shape = mesh
	body.add_child(shape)
	add_child(body)
	return body


func _plug(body_name: String, box: AABB) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_mask = 0
	_add_box(body, box)
	add_child(body)
	return body


static func _add_box(body: Node3D, box: AABB) -> void:
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = box.size
	shape.shape = box_shape
	shape.position = box.get_center()
	body.add_child(shape)


## Rampes praticables (au sol) ou portes fermées, à l'avant et à l'arrière.
func _apply_doors(nose_down: bool, rear_down: bool) -> void:
	if _nose_floor == null:
		return
	_nose_floor.collision_layer = LAYER_FLOOR if nose_down else 0
	_nose_plug.collision_layer = 0 if nose_down else LAYER_OCCLUDERS
	_rear_floor.collision_layer = LAYER_FLOOR if rear_down else 0
	_rear_plug.collision_layer = 0 if rear_down else LAYER_OCCLUDERS
	if is_inside_tree() and not Engine.is_editor_hint():
		EventBus.navigation_obstacle_moved.emit()


## Vrai si les deux rampes sont au sol (on entre à pied dans la soute).
func ramps_down() -> bool:
	return _nose_floor != null and _nose_floor.collision_layer != 0


## Ouvre le nez-soute (puis la rampe avant) et la porte-rampe arrière.
func open_cargo() -> void:
	_animate(1.0)
	_tween.chain().tween_callback(_apply_doors.bind(true, true))


## Referme : les rampes cessent d'être praticables dès qu'elles se relèvent.
func close_cargo() -> void:
	_apply_doors(false, false)
	_animate(0.0)


## Pupitre (`TriggerZone`) : ouvre ou ferme la soute, ou tour de piste
## (méta `sky_master_action` à « circuit »).
func trigger(zone: Node) -> void:
	if flying or destroyed:
		return
	if zone and String(zone.get_meta(&"sky_master_action", "")) == "circuit":
		fly_circuit()
		return
	if cargo_open < 0.5:
		open_cargo()
		_tween.chain().tween_callback(_opened)
	else:
		close_cargo()


func _opened() -> void:
	if open_objective != &"":
		EventBus.objective_completed.emit(open_objective)


func _animate(goal: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "cargo_open", goal, OPEN_TIME * absf(goal - cargo_open))
	_tween.tween_property(self, "rear_open", goal, OPEN_TIME * 0.7 * absf(goal - rear_open))


# --- Tour de piste ---------------------------------------------------------

## Fait un tour de piste (refuse en vol) ; referme d'abord la soute.
func fly_circuit() -> bool:
	if flying or destroyed:
		return false
	flying = true
	if cargo_open > 0.0 or rear_open > 0.0:
		close_cargo()
		_tween.chain().tween_callback(_take_off)
	else:
		_take_off()
	return true


func _take_off() -> void:
	power = maxf(power, IDLE_POWER)
	if _departing:
		var departure := departure_points()
		_path = departure["points"]
		_liftoff = departure["liftoff"]
		_touchdown = INF
	else:
		_build_path()
	_travel = 0.0
	_yaw = 0.0
	_pitch = 0.0
	_bank = 0.0
	_grab_passengers()
	_set_solid(false)


## Trajet du tour de piste, échantillonné tous les `PATH_STEP` m.
static func circuit_points() -> Dictionary:
	var h := CIRCUIT_HEIGHT
	var roll := CRUISE_SPEED * CRUISE_SPEED / (2.0 * ROLL_ACCEL)
	var climb := h / tan(deg_to_rad(CLIMB_SLOPE))
	var descent := h / tan(deg_to_rad(DESCENT_SLOPE))
	var rollout := CRUISE_SPEED * CRUISE_SPEED / (2.0 * BRAKE)
	var r := TURN_RADIUS
	var turn_z := -(roll + climb + UPWIND)
	var final_z := rollout + descent + 70.0
	var points := PackedVector3Array()
	_line(points, Vector3.ZERO, Vector3(0, 0, -roll))
	var liftoff := _length(points)
	_line(points, Vector3(0, 0, -roll), Vector3(0, h, -roll - climb))
	_line(points, Vector3(0, h, -roll - climb), Vector3(0, h, turn_z))
	# Virage à gauche (vers -X), demi-tour.
	_arc(points, Vector3(-r, h, turn_z), r, 0.0, PI, -1.0)
	_line(points, Vector3(-2.0 * r, h, turn_z), Vector3(-2.0 * r, h, final_z))
	_arc(points, Vector3(-r, h, final_z), r, PI, TAU, -1.0)
	_line(points, Vector3(0, h, final_z), Vector3(0, h, rollout + descent))
	_line(points, Vector3(0, h, rollout + descent), Vector3(0, 0, rollout))
	var touchdown := _length(points)
	_line(points, Vector3(0, 0, rollout), Vector3.ZERO)
	return {"points": points, "liftoff": liftoff, "touchdown": touchdown}


static func _line(points: PackedVector3Array, from: Vector3, to: Vector3) -> void:
	var count := maxi(1, ceili(from.distance_to(to) / PATH_STEP))
	for i in count + 1:
		var p := from.lerp(to, float(i) / count)
		if points.is_empty() or points[points.size() - 1].distance_to(p) > 0.01:
			points.append(p)


## Arc horizontal de centre `center` et de rayon `r`, de l'angle `from` à
## `to` (angle 0 : +X, sens trigonométrique vu de dessus, `z` vers -Z).
static func _arc(points: PackedVector3Array, center: Vector3, r: float, from: float, to: float, _side: float) -> void:
	var steps := maxi(2, ceili(rad_to_deg(absf(to - from)) / ARC_STEP))
	for i in steps + 1:
		var a := lerpf(from, to, float(i) / steps)
		var p := center + Vector3(r * cos(a), 0.0, -r * sin(a))
		if points.is_empty() or points[points.size() - 1].distance_to(p) > 0.01:
			points.append(p)


static func _length(points: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	return total


func _build_path() -> void:
	var circuit := circuit_points()
	_path = circuit["points"]
	_liftoff = circuit["liftoff"]
	_touchdown = circuit["touchdown"]


## Point du trajet à la distance `at`.
func _sample(at: float) -> Vector3:
	at = clampf(at, 0.0, INF)
	var walked := 0.0
	for i in range(1, _path.size()):
		var step := _path[i - 1].distance_to(_path[i])
		if walked + step >= at:
			return _path[i - 1].lerp(_path[i], (at - walked) / maxf(step, 0.0001))
		walked += step
	return _path[_path.size() - 1]


## Vitesse à la distance `at` : accélère au roulage, croise, freine après
## le toucher pour s'arrêter au bout.
func _speed(at: float, total: float) -> float:
	var accel := INF if _arriving else sqrt(ROLL_START * ROLL_START + 2.0 * ROLL_ACCEL * at)
	var brake := sqrt(ROLL_STOP * ROLL_STOP + 2.0 * BRAKE * maxf(total - at, 0.0))
	return minf(CRUISE_SPEED, minf(accel, brake))


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or destroyed:
		return
	_update_engines(delta)
	if extraction and not flying and not departed:
		_watch_boarding(delta)
	if not flying or _path.is_empty():
		return
	var total := _length_cached()
	var speed := _speed(_travel, total)
	_travel += speed * delta
	# Plein régime au roulage et à la montée, réduit en croisière, ralenti
	# après le toucher.
	var goal := 1.0 if _travel < _liftoff + 300.0 and not _arriving else (0.75 if _travel < _touchdown else IDLE_POWER)
	power = move_toward(power, goal, SPOOL_UP * delta)
	var gear_goal := 0.0 if _travel > _liftoff + GEAR_UP_AFTER and _travel < _touchdown - GEAR_DOWN_BEFORE else 1.0
	model.gear_down = move_toward(model.gear_down, gear_goal, delta / GEAR_TIME)
	if _travel >= total:
		if _departing:
			_on_departed()
		else:
			_land()
		return
	var here := _sample(_travel)
	var ahead := _sample(_travel + 6.0) - _sample(_travel - 6.0)
	var yaw := atan2(-ahead.x, -ahead.z)
	var turn := wrapf(yaw - _yaw, -PI, PI) / maxf(delta, 0.0001)
	_yaw = yaw
	var airborne := _travel > _liftoff and _travel < _touchdown
	var slope := atan2(ahead.y, Vector2(ahead.x, ahead.z).length())
	var pitch_goal := slope + deg_to_rad(AIR_PITCH) if airborne else 0.0
	var bank_goal := clampf(turn * BANK_PER_TURN, -deg_to_rad(BANK_MAX), deg_to_rad(BANK_MAX)) if airborne else 0.0
	var blend := 1.0 - exp(-ATTITUDE_SMOOTHING * delta)
	_pitch = lerpf(_pitch, pitch_goal, blend)
	_bank = lerpf(_bank, bank_goal, blend)
	model.transform = Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, _bank)), here)
	_carry()


var _total_length: float = -1.0
var _total_for: int = -1


func _length_cached() -> float:
	if _total_for != _path.size():
		_total_length = _length(_path)
		_total_for = _path.size()
	return _total_length


func _land() -> void:
	model.transform = Transform3D.IDENTITY
	flying = false
	_path = PackedVector3Array()
	_set_solid(true)
	_release_passengers()
	if _arriving:
		_arriving = false
		EventBus.radio_message.emit("Pilote : « Posé. J'ouvre la soute, montez à bord par l'arrière. »")
		open_cargo()


## Collisions de l'appareil : rien en vol, à sa place une fois posé.
func _set_solid(solid: bool) -> void:
	collision_layer = LAYER_OCCLUDERS if solid else 0
	for child in get_children():
		if child is StaticBody3D:
			(child as StaticBody3D).collision_layer = 0
	if solid:
		get_node("HoldFloor").collision_layer = LAYER_FLOOR
		_apply_doors(cargo_open >= 1.0, rear_open >= 1.0)
	elif not Engine.is_editor_hint():
		EventBus.navigation_obstacle_moved.emit()


## Embarque les opérateurs de la soute : figés, portés par le modèle.
func _grab_passengers() -> void:
	_carried.clear()
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead or not in_hold(to_local(unit.global_position)):
			continue
		unit.stop()
		_carried[unit] = [model.global_transform.affine_inverse() * unit.global_transform, unit.process_mode]
		unit.process_mode = Node.PROCESS_MODE_DISABLED


func _carry() -> void:
	for unit: Node3D in _carried:
		if is_instance_valid(unit):
			unit.global_transform = model.global_transform * (_carried[unit][0] as Transform3D)


func _release_passengers() -> void:
	_carry()
	for unit: Node3D in _carried:
		if is_instance_valid(unit):
			unit.process_mode = _carried[unit][1]
	_carried.clear()


# --- Réacteurs -------------------------------------------------------------

func _build_engine_sound() -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx == null or Engine.is_editor_hint():
		return
	_engine = AudioStreamPlayer3D.new()
	_engine.name = "EngineSound"
	_engine.stream = sfx.stream(&"jet")
	_engine.bus = &"SFX"
	_engine.position = Vector3(0.0, 8.0, 0.0)
	_engine.unit_size = 40.0
	_engine.max_distance = ENGINE_RANGE
	_engine.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	model.add_child(_engine)


## Posé, le régime retombe jusqu'à l'arrêt (au ralenti s'il attend
## l'équipe pour l'extraction) ; le son et le bruit suivent le régime.
func _update_engines(delta: float) -> void:
	if not flying:
		var waiting := extraction and not away and not departed
		power = move_toward(power, IDLE_POWER if waiting else 0.0, SPOOL_DOWN * delta)
	_noise_left -= delta
	if noise_radius() > 1.0 and _noise_left <= 0.0 and not away and not departed:
		_noise_left = NOISE_INTERVAL
		EventBus.noise_emitted.emit(noise_point(), noise_radius(), &"distraction")
	if _engine == null:
		return
	if power > 0.0:
		_engine.volume_db = lerpf(ENGINE_VOLUME.x, ENGINE_VOLUME.y, power)
		_engine.pitch_scale = lerpf(ENGINE_PITCH.x, ENGINE_PITCH.y, power)
		if not _engine.playing:
			_engine.play()
	elif _engine.playing:
		_engine.stop()


# --- Extraction ------------------------------------------------------------

## Trajet du départ définitif : roulage, puis montée droit devant jusqu'à
## `DEPART_HEIGHT`.
static func departure_points() -> Dictionary:
	var roll := CRUISE_SPEED * CRUISE_SPEED / (2.0 * ROLL_ACCEL)
	var points := PackedVector3Array()
	_line(points, Vector3.ZERO, Vector3(0, 0, -roll))
	var liftoff := _length(points)
	_line(points, Vector3(0, 0, -roll), Vector3(0, DEPART_HEIGHT, -roll - DEPART_CLIMB))
	return {"points": points, "liftoff": liftoff}


## Opérateurs en vie dans la soute (ou emportés).
func passengers() -> Array[Commando]:
	var units: Array[Commando] = []
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and (_carried.has(unit) or in_hold(to_local(unit.global_position))):
			units.append(unit)
	return units


## Vrai si toute l'équipe en vie est dans la soute (et au moins un
## opérateur).
func team_aboard() -> bool:
	var aboard := passengers()
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and not aboard.has(unit):
			return false
	return not aboard.is_empty()


## Raison pour laquelle il ne part pas encore ("" : prêt).
func extract_problem() -> String:
	if not extraction:
		return "pas d'extraction prévue"
	if departed or flying:
		return "déjà parti"
	if cargo_open < 1.0:
		return "soute fermée"
	if not team_aboard():
		return "toute l'équipe doit être à bord"
	var objectives := get_tree().get_first_node_in_group(Objectives.GROUP) as Objectives
	if objectives and not objectives.done_except(String(extraction_objective)):
		return "objectifs en cours"
	return ""


func _watch_boarding(delta: float) -> void:
	if _boarding:
		_boarding_left -= delta
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var ready := extract_problem() == ""
	if not _boarding:
		if ready:
			_boarding = true
			_boarding_left = DEPART_DELAY
			EventBus.radio_message.emit("Pilote : « Tout le monde est à bord. Fermeture de la soute, on décolle. »")
	elif not ready:
		_boarding = false
		EventBus.radio_message.emit("Pilote : « Quelqu'un est redescendu. J'attends. »")
	elif _boarding_left <= 0.0:
		_boarding = false
		depart()


## Part pour de bon avec ceux qui sont à bord (refuse en vol).
func depart() -> bool:
	if flying or departed:
		return false
	_departing = true
	return fly_circuit()


func _on_departed() -> void:
	flying = false
	departed = true
	_path = PackedVector3Array()
	model.visible = false
	power = 0.0
	for unit: Node3D in _carried:
		if is_instance_valid(unit):
			unit.visible = false
	if extraction_objective != &"":
		EventBus.objective_completed.emit(extraction_objective)
	if extraction:
		EventBus.mission_ended.emit(true, "RÉUSSITE — équipe extraite par le Sky Master")


# --- Arrivée ---------------------------------------------------------------

## Trajet de l'arrivée : descente depuis le bord de la carte jusqu'à la
## hauteur du circuit, finale, toucher, freinage jusqu'à sa place.
static func arrival_points() -> Dictionary:
	var h := CIRCUIT_HEIGHT
	var descent := h / tan(deg_to_rad(DESCENT_SLOPE))
	var rollout := CRUISE_SPEED * CRUISE_SPEED / (2.0 * BRAKE)
	var final_z := rollout + descent
	var points := PackedVector3Array()
	_line(points, Vector3(0, DEPART_HEIGHT, final_z + DEPART_CLIMB), Vector3(0, h, final_z + 300.0))
	_line(points, Vector3(0, h, final_z + 300.0), Vector3(0, h, final_z))
	_line(points, Vector3(0, h, final_z), Vector3(0, 0, rollout))
	var touchdown := _length(points)
	_line(points, Vector3(0, 0, rollout), Vector3.ZERO)
	return {"points": points, "touchdown": touchdown}


func _on_objective_completed(id: StringName) -> void:
	if away and arrive_after != &"" and id == arrive_after:
		arrive()


## Arrive en finale et se pose (seulement s'il est absent).
func arrive() -> bool:
	if not away:
		return false
	away = false
	_arriving = true
	flying = true
	var arrival := arrival_points()
	_path = arrival["points"]
	_liftoff = -1.0
	_touchdown = arrival["touchdown"]
	_travel = 0.0
	_yaw = 0.0
	_pitch = 0.0
	_bank = 0.0
	power = 0.75
	model.gear_down = 0.0
	model.transform = Transform3D(Basis.IDENTITY, _path[0])
	model.visible = true
	EventBus.radio_message.emit("Pilote : « Radar éteint, je viens vous chercher. Posé dans une minute. »")
	return true


## Rayon du bruit des réacteurs : suit le régime, décroît avec la hauteur
## (nul au-delà de 120 m).
func noise_radius() -> float:
	var height := model.position.y if model else 0.0
	return ENGINE_NOISE * power * clampf(1.0 - height / 120.0, 0.0, 1.0)


## Point du sol sous l'appareil, d'où part le bruit.
func noise_point() -> Vector3:
	var at := model.global_position if model else global_position
	return Vector3(at.x, global_position.y, at.z)


# --- Dégâts ----------------------------------------------------------------

## Balle qui frappe la coque : éclat, ricochet, un peu de structure ; tirée
## depuis la soute, elle ne l'abîme pas.
func take_shot(damage: float, at: Vector3, from: Vector3) -> void:
	if destroyed or away or departed:
		return
	ShotImpact.spark(get_parent() as Node3D, at, from)
	Sfx.play_at(&"ricochet", at, -4.0)
	if in_hold(model.to_local(from)):
		return
	_damage(damage * BULLET_SHARE)


## Explosion : dégâts selon la distance à la coque.
func blast(at: Vector3, radius: float) -> void:
	if destroyed or away or departed:
		return
	var distance := distance_to_hull(at)
	if distance <= radius:
		_damage(BLAST_DAMAGE * (1.0 - distance / maxf(radius, 0.1)))


## Distance (m) de `point` (monde) aux volumes de la coque, là où est le
## modèle (en vol aussi).
func distance_to_hull(point: Vector3) -> float:
	var local := model.to_local(point)
	var best := INF
	for box: AABB in hull_boxes():
		best = minf(best, local.clamp(box.position, box.end).distance_to(local))
	return best


func _damage(amount: float) -> void:
	structure = maxf(structure - amount, 0.0)
	_show_damage()
	if structure <= 0.0:
		_destroy()


## Jauge dès le premier dégât ; fumée sur deux nacelles, puis feu, puis
## partout (épave).
func _show_damage() -> void:
	if _gauge == null:
		_gauge = Label3D.new()
		_gauge.name = "Structure"
		_gauge.fixed_size = true
		_gauge.font_size = 26
		_gauge.outline_size = 8
		_gauge.pixel_size = 0.0012
		_gauge.outline_modulate = Color(0.0, 0.0, 0.0, 0.8)
		_gauge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_gauge.no_depth_test = true
		_gauge.shaded = false
		_gauge.position = Vector3(0.0, 18.0, 0.0)
		model.add_child(_gauge)
	var share := structure / STRUCTURE
	_gauge.text = "Détruit" if destroyed else "Structure %d %%" % ceili(share * 100.0)
	_gauge.modulate = Color(1.0, 0.35, 0.25) if share <= SMOKE_SHARE else Color(1.0, 0.85, 0.4)
	var wanted := 0
	if destroyed:
		wanted = FIRE_SPOTS.size()
	elif share <= FIRE_SHARE:
		wanted = 3
	elif share <= SMOKE_SHARE:
		wanted = 2
	while _fires.size() < wanted:
		var k := _fires.size()
		var fire := _make_fire(k >= 2, 2.0 if k < 4 else 3.0)
		model.add_child(fire)
		fire.position = FIRE_SPOTS[k]
		_fires.append(fire)


func _make_fire(flames_too: bool, size: float) -> Node3D:
	var fire := Node3D.new()
	fire.name = "Fire"
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if flames_too:
		fire.add_child(Prometheus._puffs(material, 40, 0.9, 1.0 * size, Vector3(0, 2.5, 0), Color(1.0, 0.55, 0.12, 0.95), Color(0.9, 0.2, 0.05, 0.0)))
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.55, 0.2)
		light.light_energy = 3.0
		light.omni_range = 6.0 * size
		fire.add_child(light)
	var smoke := Prometheus._puffs(material, 36, 6.0, 1.8 * size, Vector3(0.6, 1.4, 0), Color(0.12, 0.11, 0.1, 0.75), Color(0.3, 0.3, 0.3, 0.0))
	smoke.position.y = 1.5
	fire.add_child(smoke)
	return fire


## Détruit : en vol, il pique et s'écrase ; au sol, il explose sur place.
func _destroy() -> void:
	if destroyed:
		return
	destroyed = true
	_boarding = false
	if _tween:
		_tween.kill()
	_show_damage()
	if extraction:
		get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
			EventBus.mission_ended.emit(false, "ÉCHEC — Sky Master détruit"))
	if flying and model.position.y > 1.0:
		_fall = create_tween()
		var from := model.transform
		var forward := -from.basis.z
		var ground := Vector3(from.origin.x + forward.x * model.position.y * 1.5, 0.0, from.origin.z + forward.z * model.position.y * 1.5)
		_fall.tween_method(func(t: float) -> void:
			var at := from.origin.lerp(ground, t)
			at.y = lerpf(from.origin.y, 0.0, t * t)
			model.transform = Transform3D(Basis.from_euler(Vector3(lerpf(_pitch, deg_to_rad(-12.0), t), _yaw, _bank * (1.0 - t))), at)
			_carry(), 0.0, 1.0, FALL_TIME)
		_fall.tween_callback(_wreck.bind(true))
	else:
		_wreck(flying)


## Épave là où il gît : explosions, tout noirci, ceux qui sont à bord
## tués ; solide, portes closes (écrasé : posé sur le ventre).
func _wreck(crashed: bool) -> void:
	var was_flying := flying
	flying = false
	_departing = false
	_arriving = false
	_path = PackedVector3Array()
	power = 0.0
	if _engine:
		_engine.stop()
	# Le nœud vient là où gît l'épave (les collisions la suivent).
	var lying := model.global_transform
	var yaw := lying.basis.get_euler().y
	global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(lying.origin.x, global_position.y - (CRASH_SINK if crashed else 0.0), lying.origin.z))
	model.transform = Transform3D.IDENTITY
	model.gear_down = 0.0 if crashed else model.gear_down
	model.set_wrecked()
	var scene := get_tree().current_scene if get_tree().current_scene else get_parent()
	for k in 3:
		Explosion.detonate(scene, model.to_global(FIRE_SPOTS[k]), WRECK_BLAST, WRECK_DAMAGE, WRECK_NOISE)
	# Ceux qui sont à bord ne s'en sortent pas.
	var aboard := passengers()
	for unit: Node3D in _carried:
		if is_instance_valid(unit):
			unit.process_mode = _carried[unit][1]
			unit.visible = true
			unit.global_position.y = global_position.y + SkyMasterModel.HOLD_FLOOR
	_carried.clear()
	for unit in aboard:
		if not unit.is_dead and unit.health:
			unit.health.take_damage(10000.0)
	if _tween:
		_tween.kill()
	cargo_open = 0.0
	rear_open = 0.0
	if was_flying or crashed:
		_set_solid(true)
	else:
		_apply_doors(false, false)

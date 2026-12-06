@tool
class_name Viper
extends Sabre
## Viper : blindé lourd à coupole (`ViperModel`), huit places.
##
## Reprend du `Sabre` l'embarquement (clic droit), la conduite par clic droit
## au sol avec points de passage, le menu de bord, les armes de bord (feu à
## volonté ou tir désigné), le leurre au ralenti, la roue libre, le
## ravitaillement, la réparation, l'abri et la sauvegarde. Diffère par :
## - la taille : 28 m de long, 15 m de large ; lent (`VIPER_SPEED`), braque
##   large (`VIPER_TURN`) ; il ne tient dans aucune soute ;
## - l'équipage, enfermé (invisible, protégé : les balles visant un occupant
##   frappent le blindage) : conducteur, tireur de la coupole, deux tireurs
##   des rotules du cou, quatre passagers ;
## - on monte par l'échelle d'un flanc, celle du côté où l'on arrive : pied
##   de l'échelle, deux gestes d'escalade (`LADDER`), puis à l'intérieur ; on
##   descend un par un par l'échelle d'un flanc (celui de l'abri, au
##   débarquement d'assaut) ;
## - les armes : la coupole porte trois canons (`CANNON_*` : longue portée,
##   obus explosifs, lents à pointer, ni trop près ni trop bas) ; les deux
##   rotules du cou, des mitrailleuses jumelées (les 7,62 du `Sabre`, une
##   par flanc) ; les paniers de la coupole, des roquettes (le missile du
##   `Sabre`, `ROCKETS` coups, d'un panier puis de l'autre) ;
## - le blindage (`ARMOR`) : les balles ne font qu'une petite part de leurs
##   dégâts, la structure est très haute (`VIPER_STRUCTURE`).
## Ni plateau (pour les corps), ni transport aérien.

const VIPER_SPEED := 5.0
const VIPER_TURN := 0.45
const ARMOR := 0.15
const VIPER_STRUCTURE := 2400.0
## Part du souffle encaissée.
const BLAST_SHARE := 0.3
## Vue des sentinelles : portée lointaine plus longue (très haut), centre visé.
const SIGHT_FACTOR := 1.6
const SIGHT_HEIGHT := 7.0
## Places (repère du véhicule) : conducteur, tireur de la coupole, rotules
## droite et gauche, passagers.
const CREW_SEATS: Array[Vector3] = ViperModel.CREW_SEATS
const VIPER_SEAT_ORDER: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7]
const VIPER_VIP_SEAT_ORDER: Array[int] = [4, 5, 6, 7]
## Échelle de chaque flanc (côté droit ; x opposé à gauche) : pied au sol,
## barreau du milieu, marchepied du haut ; écart entre deux opérateurs (s).
const LADDER: Array[Vector3] = [Vector3(3.9, 0.0, -0.1), Vector3(3.3, 1.3, -0.1), Vector3(3.05, 2.6, -0.1)]
const LADDER_SPACING := 1.2
## Canons de la coupole : réglages de `MountedGun`, distance minimale (m),
## souffle des obus (rayon, dégâts, bruit).
const CANNON_RANGE := 80.0
const CANNON_DAMAGE := 150.0
const CANNON_BURST := 3
const CANNON_ROUND_INTERVAL := 0.3
const CANNON_BURST_PAUSE := 3.0
const CANNON_SPREAD := 0.012
const CANNON_NOISE := 90.0
const CANNON_TURN := 0.9
const CANNON_MIN_RANGE := 12.0
const SHELL_RADIUS := 2.5
const SHELL_DAMAGE := 70.0
const SHELL_NOISE := 50.0
## Roquettes des paniers (le missile du `Sabre`).
const ROCKETS := 12
## Lance-fumigènes : salves embarquées ; chaque salve fait naître un nuage
## (`SmokeCloud`) à chacun de ces points (repère du véhicule : un anneau
## plus serré à l'avant), après `SMOKE_FLIGHT` s de vol ; bruit des départs.
const SMOKE_SALVOS := 3
const SMOKE_POINTS: Array[Vector3] = [
	Vector3(-6.0, 0.0, -20.0), Vector3(6.0, 0.0, -20.0), Vector3(-13.0, 0.0, -10.0), Vector3(13.0, 0.0, -10.0),
	Vector3(-13.0, 0.0, 3.0), Vector3(13.0, 0.0, 3.0), Vector3(-8.0, 0.0, 16.0), Vector3(8.0, 0.0, 16.0),
]
const SMOKE_FLIGHT := 0.7
## Phares de nuit : portée des faisceaux (m, posés haut) ; les gardes qui
## voient les phares allumés à moins de `HEADLIGHT_LURE` m (vue dégagée)
## viennent voir, vérifié toutes les `LURE_INTERVAL` s.
const VIPER_HEADLIGHT_RANGE := 42.0
const HEADLIGHT_LURE := 70.0
const LURE_INTERVAL := 2.5
const SMOKE_NOISE := 25.0
## Bouche des paniers de roquettes (repère de la coupole).
const POD_MOUTH := Vector3(4.6, 0.5, 5.2)

## Opérateurs sur l'échelle en montant ; file de ceux qui descendent :
## [opérateur, but, à couvert, flanc] ; attente avant le prochain (s).
var _climbing: Dictionary = {}
var _leavers: Array = []
var _ladder_wait: float = 0.0
## Panier de la prochaine roquette (1 : droite, −1 : gauche).
var _next_pod: float = 1.0
## Salves de fumigènes qui restent.
var smoke_salvos: int = SMOKE_SALVOS
## Avant le prochain appel des phares aux gardes (s).
var _lure_left: float = 0.0
## Suspension posée (à l'arrêt, plus besoin de la recalculer).
var _settled: bool = false
## Dégâts progressifs, par palier (`damage_stage`) : 0 intact, 1 touché
## (structure sous `STAGE_TOUCHED`), 2 en feu (sous `STAGE_BURNING`).
## Vitesse gardée, dispersion des tirs (facteur), vitesse de la coupole.
const STAGE_TOUCHED := 0.5
const STAGE_BURNING := 0.25
const STAGE_SPEED: Array[float] = [1.0, 0.8, 0.55]
const STAGE_SPREAD: Array[float] = [1.0, 1.8, 3.0]
const STAGE_TURN: Array[float] = [1.0, 0.8, 0.45]
## Palier montré (fumée, feu, roue arrachée, annonces).
var _stage_shown: int = 0
var _stage_smoke: CPUParticles3D
var _fire: CPUParticles3D

## Caisse découpée (`toggle_aircraft_hull`) : l'équipage se voit à sa
## place et se désigne (clic gauche, clic milieu pour son menu de bord).
var crew_shown: bool = false
## Découpe de la caisse autour des occupants.
var _cutaway: VehicleCutaway
## Diesel et moteur de la coupole ; poussière et ornières.
var _sounds: ViperSounds
var _trail: VehicleTrail


func _ready() -> void:
	model = ViperModel.new()
	model.name = "Model"
	model.livery = livery
	add_child(model)
	if Engine.is_editor_hint():
		return
	seats.resize(CREW_SEATS.size())
	vip_seats.resize(CREW_SEATS.size())
	missiles = ROCKETS
	structure = VIPER_STRUCTURE
	collision_layer = LAYER_OCCLUDERS
	collision_mask = 0
	_build_collision()
	var viper := model as ViperModel
	_build_dome_collision(viper.dome_body)
	_gun = MountedGun.new(self, viper.gun_pivot, ViperModel.CANNON_MUZZLE)
	_gun.reach = CANNON_RANGE
	_gun.damage = CANNON_DAMAGE
	_gun.burst = CANNON_BURST
	_gun.round_interval = CANNON_ROUND_INTERVAL
	_gun.burst_pause = CANNON_BURST_PAUSE
	_gun.spread = CANNON_SPREAD
	_gun.noise = CANNON_NOISE
	_gun.turn_speed = CANNON_TURN
	_gun.aim_tolerance = 0.06
	_gun.tracer_color = Color(1.0, 0.85, 0.5)
	_gun.sound = &"autocannon"
	_gun.sound_volume = 6.0
	_gun.excluded = body_rids
	_gun.covers = _cannon_covers
	_gun.on_impact = _shell_burst
	for index in SIDE_GUN_SEATS.size():
		var side := MountedGun.new(self, viper.side_gun_pivots[index], ViperModel.BALL_MUZZLE)
		side.reach = SIDE_RANGE
		side.damage = SIDE_DAMAGE
		side.burst = SIDE_BURST
		side.round_interval = SIDE_ROUND_INTERVAL
		side.burst_pause = SIDE_BURST_PAUSE
		side.spread = SIDE_SPREAD
		side.noise = SIDE_NOISE
		side.excluded = body_rids
		side.covers = _side_covers.bind(index)
		_side_guns.append(side)
	_sounds = ViperSounds.new(self)
	_trail = VehicleTrail.new(self, true)
	_watch_night()
	_build_headlights()
	for i in _lamps.size():
		_lamps[i].position = ViperModel.HEADLIGHTS[i] + Vector3(0.0, 0.0, -0.05)
	for unit in crew():
		unit.stop()
		unit.process_mode = Node.PROCESS_MODE_DISABLED
	VehicleNavigation.prepare(self, nav_radius())


## Caisse, poste, épaulements, cou, plateau, garde-boue, roues et bras (on
## passe sous le plateau et sous l'avant de la caisse).
func _build_collision() -> void:
	for box in collision_boxes():
		_add_box(box)


## Caisse, flancs, cou, plateau, garde-boue, roues, bras (repère du
## véhicule) : partagées avec le Viper ennemi (`EnemyViper`).
static func collision_boxes() -> Array[AABB]:
	var boxes: Array[AABB] = [
		AABB(Vector3(-2.8, 2.0, -8.7), Vector3(5.6, 4.0, 11.1)),
		AABB(Vector3(-2.8, 6.0, -4.6), Vector3(5.6, 1.9, 6.2)),
	]
	for s: float in [-1.0, 1.0]:
		boxes.append(AABB(Vector3(minf(s * 2.6, s * 5.1), 3.6, -8.5), Vector3(2.5, 2.4, 4.5)))
	boxes.append(AABB(Vector3(-2.5, 7.9, -1.0), Vector3(5.0, 1.8, 6.6)))
	boxes.append(AABB(Vector3(-3.0, 3.2, 1.4), Vector3(6.0, 1.9, 12.9)))
	for s: float in [-1.0, 1.0]:
		for z: float in [2.1, 12.95]:
			boxes.append(AABB(Vector3(minf(s * 3.0, s * 6.2), 3.7, z - 0.85), Vector3(3.2, 1.3, 1.7)))
	for hub: Vector2 in ViperModel.FRONT_WHEELS:
		for s: float in [-1.0, 1.0]:
			var r := ViperModel.FRONT_RADIUS
			boxes.append(AABB(Vector3(s * hub.x - 0.5, 0.0, hub.y - r), Vector3(1.0, r * 2.0, r * 2.0)))
	for z: float in ViperModel.REAR_AXLES:
		for s: float in [-1.0, 1.0]:
			var r := ViperModel.REAR_RADIUS
			boxes.append(AABB(Vector3(s * ViperModel.REAR_TRACK - 0.96, 0.0, z - r), Vector3(1.92, r * 2.0, r * 2.0)))
	for s: float in [-1.0, 1.0]:
		boxes.append(AABB(Vector3(minf(s * 3.0, s * 4.7), 1.4, ViperModel.ARM_TIP.z - 0.6), Vector3(1.7, 3.0, 4.0)))
	return boxes


## Coupole : soucoupe, nez, carter des canons, paniers (repère de la
## coupole) ; elle arrête les balles et masque la vue, et tourne avec elle.
func _build_dome_collision(dome: VehiclePart) -> void:
	add_dome_shapes(dome, self)


## Formes de la coupole sur `dome`, qui renvoie ses coups à `vehicle`.
static func add_dome_shapes(dome: VehiclePart, vehicle: Node3D) -> void:
	dome.vehicle = vehicle
	dome.collision_layer = LAYER_OCCLUDERS
	var hub := ViperModel.DOME_HUB
	var shape := CollisionShape3D.new()
	var disc := CylinderShape3D.new()
	disc.radius = 6.0
	disc.height = 2.6
	shape.shape = disc
	shape.position = Vector3(0.0, 2.45, hub)
	dome.add_child(shape)
	dome.add_box(AABB(Vector3(-2.2, 1.0, -9.7), Vector3(4.4, 2.6, 7.0)))
	dome.add_box(AABB(Vector3(-2.7, -1.05, -9.3), Vector3(5.4, 2.2, 6.3)))
	for s: float in [-1.0, 1.0]:
		dome.add_box(AABB(Vector3(s * 4.6 - 0.8, -0.05, 2.9), Vector3(1.6, 1.1, 2.2)))


func body_rids() -> Array[RID]:
	var rids: Array[RID] = [get_rid()]
	var viper := model as ViperModel
	if viper and viper.dome_body:
		rids.append(viper.dome_body.get_rid())
	return rids


# --- Conduite -----------------------------------------------------------------------

## On ne part pas pendant que quelqu'un monte ou descend une échelle.
func drive_problem() -> String:
	if not _climbing.is_empty() or not _leavers.is_empty():
		return "on monte ou on descend par l'échelle"
	return super()


func _top_speed() -> float:
	return VIPER_SPEED * STAGE_SPEED[damage_stage()]


func _turn_rate() -> float:
	return VIPER_TURN


## Emprise : bras avant, roues jumelées, plateau.
func footprint() -> AABB:
	return AABB(Vector3(-7.7, 0.3, -14.6), Vector3(15.4, 9.0, 29.0))


func nav_radius() -> float:
	return 7.0


func half_extent() -> Vector2:
	return Vector2(7.7, 14.6)


func vehicle_label() -> String:
	return "Viper"


## Il écrase murets et caisses au pas (`Crushable`).
func crushes_obstacles() -> bool:
	return true


func crew_enclosed() -> bool:
	return true


func max_structure() -> float:
	return VIPER_STRUCTURE


# --- Armes -----------------------------------------------------------------------

## Les canons ne visent ni trop près ni trop bas (site minimal de la coupole).
func _cannon_covers(point: Vector3) -> bool:
	var local := to_local(point) - ViperModel.TURRET_PIVOT
	var flat := Vector2(local.x, local.z).length()
	return flat >= CANNON_MIN_RANGE and atan2(local.y, flat) >= deg_to_rad(ViperModel.GUN_PITCH_MIN + 1.0)


## Obus explosif : souffle au point d'impact.
func _shell_burst(at: Vector3) -> void:
	var scene := get_tree().current_scene as Node3D
	if scene == null:
		scene = get_parent() as Node3D
	Explosion.detonate(scene, at, SHELL_RADIUS, SHELL_DAMAGE, SHELL_NOISE)


## Rotule droite (0) : flanc droit ; rotule gauche (1) : flanc gauche.
func _side_covers(point: Vector3, index: int) -> bool:
	var local := to_local(point)
	return local.x > 1.5 if index == 0 else local.x < -1.5


## Les roquettes partent d'un panier de la coupole, puis de l'autre.
func _missile_tube() -> Vector3:
	var viper := model as ViperModel
	var mouth := Vector3(POD_MOUTH.x * _next_pod, POD_MOUTH.y, POD_MOUTH.z)
	_next_pod = -_next_pod
	return viper.turret.to_global(mouth)


func missile_problem(unit: Commando) -> String:
	if missiles <= 0:
		return "plus de roquette"
	return super(unit)


# --- Places ---------------------------------------------------------------------

func _seat_order() -> Array[int]:
	return VIPER_SEAT_ORDER


func _vip_seat_order() -> Array[int]:
	return VIPER_VIP_SEAT_ORDER


func _seat_point(index: int) -> Vector3:
	return _seat_frame(index).origin


## Place `index` (monde) : aux pieds de l'occupant, -Z devant lui ; elle suit
## l'assiette du modèle et le poste de tir qui pivote.
func _seat_frame(index: int) -> Transform3D:
	var viper := model as ViperModel
	if viper == null:
		return global_transform * Transform3D(Basis.IDENTITY, CREW_SEATS[index])
	return viper.global_transform * viper.seat_transform(index)


## Cap (monde) de l'occupant de la place `index`.
func _seat_yaw(index: int) -> float:
	var forward := -_seat_frame(index).basis.z
	return atan2(-forward.x, -forward.z)


func _place(unit: Commando, index: int) -> void:
	unit.add_collision_exception_with(self)
	unit.velocity = Vector3.ZERO
	unit.global_position = _seat_point(index)
	unit.global_rotation = Vector3(0.0, _seat_yaw(index), 0.0)
	unit.posture = SoldierModel.Posture.CROUCHED
	unit.seated = true
	unit.visible = crew_shown


func _place_vip(vip: Vip, index: int) -> void:
	vip.add_collision_exception_with(self)
	vip.velocity = Vector3.ZERO
	vip.global_position = _seat_point(index)
	vip.global_rotation = Vector3(0.0, _seat_yaw(index), 0.0)
	vip.posture = SoldierModel.Posture.CROUCHED
	vip.seated = true
	vip.visible = crew_shown


func _carry_crew() -> void:
	for index in seats.size():
		var unit := seats[index]
		if unit:
			unit.global_position = _seat_point(index)
			unit.global_rotation = Vector3(0.0, _seat_yaw(index), 0.0)
			unit.velocity = Vector3.ZERO
		var vip := vip_seats[index]
		if vip:
			vip.global_position = _seat_point(index)
			vip.global_rotation = Vector3(0.0, _seat_yaw(index), 0.0)


## Échelle du flanc `side` (1 : droite, −1 : gauche), monde, du pied au haut.
func _ladder(side: float) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for point in LADDER:
		points.append(to_global(Vector3(point.x * side, point.y, point.z)))
	return points


## Flanc dont l'échelle est la plus proche de `from`.
func _side_toward(from: Vector3) -> float:
	return 1.0 if to_local(from).x >= 0.0 else -1.0


## Place au sol de qui descend de la place `index` : en arc au pied de
## l'échelle de gauche.
func _exit_point(index: int) -> Vector3:
	var offset := Vector3(-0.9 - (index % 2) * 0.9, 0.0, (index / 2 - 1.5) * 0.9)
	return _on_navmesh(to_global(Vector3(-LADDER[0].x, 0.0, LADDER[0].z) + offset))


func boarding_point(from: Vector3) -> Vector3:
	return _on_navmesh(_ladder(_side_toward(from))[0])


## Ceux qui viennent monter : au pied d'une échelle, échelle libre, ils
## grimpent jusqu'au marchepied du haut, puis prennent leur place.
func _update_boarders() -> void:
	for unit: Commando in _boarders.keys():
		if _climbing.has(unit):
			continue
		if not is_instance_valid(unit) or unit.is_dead or unit.riding != null:
			_boarders.erase(unit)
			continue
		var foot := boarding_point(unit.global_position)
		# Un autre ordre l'emmène ailleurs : il ne monte plus.
		if unit._agent.target_position.distance_to(foot) > 1.5 and not unit.is_walking():
			_boarders.erase(unit)
			continue
		var distance := Vector2(unit.global_position.x - foot.x, unit.global_position.z - foot.z).length()
		if distance > BOARD_REACH or _ladder_wait > 0.0:
			continue
		if _free_seat() < 0:
			_boarders.erase(unit)
			continue
		unit.stop()
		var ladder := _ladder(_side_toward(unit.global_position))
		var done := _on_climbed_in.bind(unit, ladder)
		if unit.step_up(ladder[1], func() -> void: unit.step_up(ladder[2], done)):
			_climbing[unit] = true
			_ladder_wait = LADDER_SPACING


## En haut de l'échelle : il entre et s'assoit (s'il n'y a plus de place,
## il redescend).
func _on_climbed_in(unit: Commando, ladder: Array[Vector3]) -> void:
	_climbing.erase(unit)
	if not is_instance_valid(unit) or unit.is_dead:
		_boarders.erase(unit)
		return
	if is_driving or is_wrecked or not seat(unit):
		_boarders.erase(unit)
		unit.step_up(ladder[1], func() -> void: unit.step_up(ladder[0]))


func dismount(unit: Commando) -> bool:
	var index := seat_of(unit)
	if index < 0 or is_driving:
		return false
	seats[index] = null
	if index == GUNNER_SEAT:
		set_gun_firing(false)
	var side_index := SIDE_GUN_SEATS.find(index)
	if side_index >= 0:
		side_firing[side_index] = false
	unit.riding = null
	_leave(unit, _exit_point(index), false)
	return true


## `unit` (plus à bord) sort par une échelle : il attend son tour à
## l'intérieur (caché, figé), paraît en haut, descend, puis va à `goal`
## (accroupi si `to_cover`). Sur une épave, tout le monde est dehors d'un coup.
func _leave(unit: Commando, goal: Vector3, to_cover: bool) -> void:
	unit.velocity = Vector3.ZERO
	unit.posture = SoldierModel.Posture.STANDING
	if is_wrecked:
		unit.remove_collision_exception_with(self)
		unit.visible = true
		unit.process_mode = Node.PROCESS_MODE_INHERIT
		unit.global_position = goal
		return
	unit.visible = false
	unit.process_mode = Node.PROCESS_MODE_DISABLED
	_leavers.append([unit, goal, to_cover, _side_toward(goal)])


## Le suivant de la file, échelle libre : du haut de l'échelle au pied,
## puis à son but.
func _update_leavers() -> void:
	if _leavers.is_empty() or _ladder_wait > 0.0:
		return
	var entry: Array = _leavers.pop_front()
	var unit: Commando = entry[0]
	if not is_instance_valid(unit):
		return
	var ladder := _ladder(entry[3])
	unit.process_mode = Node.PROCESS_MODE_INHERIT
	unit.visible = true
	unit.global_position = ladder[2]
	if unit.is_dead:
		unit.remove_collision_exception_with(self)
		return
	_ladder_wait = LADDER_SPACING
	var done := _on_climbed_out.bind(unit, entry[1], entry[2])
	if not unit.step_up(ladder[1], func() -> void:
		if not unit.step_up(ladder[0], done):
			done.call()):
		done.call()


func _on_climbed_out(unit: Commando, goal: Vector3, to_cover: bool) -> void:
	if not is_instance_valid(unit):
		return
	unit.remove_collision_exception_with(self)
	if unit.is_dead:
		return
	if to_cover and unit.posture != SoldierModel.Posture.CROUCHED:
		unit.toggle_posture(SoldierModel.Posture.CROUCHED)
	unit.move_to(goal, false)


func is_unloading() -> bool:
	return not _leavers.is_empty()


## Débarquement d'assaut : les passagers sortent l'un après l'autre par
## l'échelle du côté de l'abri, puis s'accroupissent derrière la caisse.
func assault_dismount() -> bool:
	if is_driving or stowed_in or slung_by:
		return false
	var party := assault_party()
	if party.is_empty():
		return false
	var spots := cover_points(party.size())
	for i in party.size():
		var unit := party[i]
		seats[seat_of(unit)] = null
		unit.riding = null
		_leave(unit, spots[i], true)
	return true


## Sortie immédiate de la file (épave, rechargement) : chacun à son but.
func _flush_leavers() -> void:
	for entry: Array in _leavers:
		var unit: Commando = entry[0]
		if not is_instance_valid(unit):
			continue
		unit.process_mode = Node.PROCESS_MODE_INHERIT
		unit.visible = true
		unit.remove_collision_exception_with(self)
		unit.global_position = entry[1]
	_leavers.clear()
	_climbing.clear()


func dismount_vip(vip: Vip) -> bool:
	var index := vip_seats.find(vip)
	if index < 0 or is_driving:
		return false
	vip_seats[index] = null
	vip.riding = null
	vip.remove_collision_exception_with(self)
	vip.visible = true
	vip.process_mode = Node.PROCESS_MODE_INHERIT
	vip.global_position = _exit_point(index)
	vip.velocity = Vector3.ZERO
	vip.posture = SoldierModel.Posture.STANDING
	return true


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if crew_shown and not _has_crew():
		_show_crew(false)
	if crew_shown:
		_cutaway.set_holes(_occupant_feet())
	_update_headlight_lure(delta)
	# Un occupant tombé ressort (le `Sabre` libère sa place).
	for unit in seats:
		if unit and is_instance_valid(unit) and unit.is_dead:
			unit.visible = true
			unit.remove_collision_exception_with(self)
	super(delta)
	if _sounds:
		_sounds.update(delta, seats[DRIVER_SEAT] != null and not is_wrecked, is_driving, (model as ViperModel).turret.rotation.y)
	if _trail and not is_wrecked:
		_trail.update(is_driving)
	if not is_driving:
		_carry_crew()
	_ladder_wait = maxf(_ladder_wait - delta, 0.0)
	if not is_driving:
		_update_leavers()
	if is_driving or not _settled:
		_update_suspension(delta)


## Suspension : sol sous chaque roue (rayon vers le bas), transmis au
## modèle (caisse inclinée, bras avant pivotés, roues qui débattent). À
## l'arrêt, une fois posé, on ne recalcule plus.
func _update_suspension(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var heights := PackedFloat32Array()
	for contact in ViperModel.contacts():
		var from := to_global(Vector3(contact.x, 3.0, contact.y))
		var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 6.0, 1, body_rids())
		var hit := space.intersect_ray(query)
		heights.append(to_local(hit["position"]).y if not hit.is_empty() else 0.0)
	(model as ViperModel).settle(heights, delta if is_driving else 1.0)
	_settled = not is_driving


# --- Ravitaillement et réparation ------------------------------------------------

func supply_point() -> Vector3:
	return _on_navmesh(_ladder(-1.0)[0])


func supply_place() -> String:
	return "au pied de l'échelle"


func repair_point() -> Vector3:
	return _on_navmesh(to_global(Vector3(0.0, 0.0, ViperModel.ARM_TIP.z - 1.5)))


# --- Vue des sentinelles ---------------------------------------------------------

func sight_zone(_zone: VisionComponent.Zone, vision: VisionComponent) -> VisionComponent.Zone:
	var center := global_position + Vector3.UP * SIGHT_HEIGHT
	var local := vision.to_local(center)
	var flat := Vector2(local.x, local.z)
	var far := vision.config.far_range * SIGHT_FACTOR
	if _night:
		far = HEADLIGHT_SIGHT if headlights else vision.config.near_range * 2.0
	if flat.length() > far or absf(atan2(flat.x, -flat.y)) > deg_to_rad(vision.config.fov_degrees) * 0.5:
		return VisionComponent.Zone.NONE
	var eye := vision.global_position + Vector3.UP * vision.config.eye_height
	var query := PhysicsRayQueryParameters3D.create(eye, center, LAYER_OCCLUDERS, body_rids())
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		return VisionComponent.Zone.NONE
	return VisionComponent.Zone.NEAR if flat.length() <= vision.config.near_range else VisionComponent.Zone.FAR


# --- Dégâts ----------------------------------------------------------------------

## Pneus (crevés au hasard), moteur (à l'avant), blindage.
func take_shot(damage: float, at: Vector3, _from: Vector3) -> void:
	if is_wrecked:
		return
	var local := to_local(at)
	var hubs: Array[Vector3] = []
	for hub: Vector2 in ViperModel.FRONT_WHEELS:
		for s: float in [-1.0, 1.0]:
			hubs.append(Vector3(s * hub.x, ViperModel.FRONT_RADIUS, hub.y))
	for z: float in ViperModel.REAR_AXLES:
		for s: float in [-1.0, 1.0]:
			hubs.append(Vector3(s * ViperModel.REAR_TRACK, ViperModel.REAR_RADIUS, z))
	for hub in hubs:
		if local.distance_to(hub) < hub.y + 0.1 and GameRng.chance(self, TIRE_CHANCE):
			_puncture()
			break
	if local.z < -4.0 and local.y < 7.5:
		_hit_engine(damage * ARMOR)
	_damage(damage * ARMOR)


## Les balles qui visent un occupant frappent le blindage.
func shields_rider(damage: float, from: Vector3) -> bool:
	if is_wrecked:
		return false
	var toward := to_local(from)
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.FORWARD
	var rng := GameRng.of(self)
	var at := Vector3(toward.x * 2.9, rng.randf_range(3.0, 8.0), clampf(toward.z * 9.0, -8.5, 13.5))
	take_shot(damage, to_global(at), from)
	return true


func blast(at: Vector3, radius: float) -> void:
	if is_wrecked:
		return
	var distance := maxf(at.distance_to(global_position + Vector3.UP * 3.0) - 6.0, 0.0)
	if distance > radius:
		return
	var share := (1.0 - distance / radius) * BLAST_SHARE
	_hit_engine(ENGINE_TOUGHNESS * 0.5 * share)
	if share > 0.2:
		_puncture()
	_damage(VIPER_STRUCTURE * 0.3 * share)


func _wreck() -> void:
	if is_wrecked:
		return
	super()
	_flush_leavers()


# --- Dégâts progressifs --------------------------------------------------------

## Palier de dégâts : 0 intact, 1 touché (sous 50 %), 2 en feu (sous 25 %).
## L'épave est à part (`is_wrecked`).
func damage_stage() -> int:
	if is_wrecked:
		return 0
	var share := structure / max_structure()
	if share < STAGE_BURNING:
		return 2
	if share < STAGE_TOUCHED:
		return 1
	return 0


## Jauge et fumée du Sabre, puis le palier du Viper : tir moins précis,
## coupole plus lente, fumée épaisse, puis incendie et roue de tête
## arrachée.
func _show_damage() -> void:
	super()
	if _smoke:
		# Fumée du moteur : sous le capot du Viper, pas du Sabre.
		_smoke.position = Vector3(0.0, 6.4, -7.0)
		_smoke.scale_amount_min = 2.0
		_smoke.scale_amount_max = 4.0
	var stage := damage_stage()
	if _gun:
		_gun.spread = CANNON_SPREAD * STAGE_SPREAD[stage]
		_gun.turn_speed = CANNON_TURN * STAGE_TURN[stage]
	for side in _side_guns:
		side.spread = SIDE_SPREAD * STAGE_SPREAD[stage]
	if stage >= 1 and _stage_smoke == null:
		_stage_smoke = make_smoke()
		_stage_smoke.name = "StageSmoke"
		# Du plateau arrière (compartiment des batteries), que la coupole ne
		# cache pas.
		_stage_smoke.position = Vector3(0.6, 6.0, 7.0)
		_stage_smoke.amount = 40
		_stage_smoke.lifetime = 4.0
		_stage_smoke.emission_sphere_radius = 1.5
		_stage_smoke.scale_amount_min = 2.5
		_stage_smoke.scale_amount_max = 5.0
		add_child(_stage_smoke)
	if _stage_smoke:
		_stage_smoke.emitting = stage >= 1
		_stage_smoke.color = Color(0.1, 0.09, 0.08, 0.75) if stage >= 2 else Color(0.4, 0.39, 0.37, 0.55)
	if stage >= 2 and _fire == null:
		_fire = make_fire()
		_fire.position = Vector3(-1.6, 5.3, 11.0)
		add_child(_fire)
	if _fire:
		_fire.emitting = stage >= 2
	var viper := model as ViperModel
	if viper:
		viper.lose_head_wheel(stage >= 2, get_parent() if stage > _stage_shown else null)
	if stage > _stage_shown and _stage_shown >= 0:
		if stage == 1:
			_announce("Viper touché : vitesse et tir réduits")
		elif stage == 2:
			_announce("Viper en feu : roue arrachée, coupole grippée")
	_stage_shown = stage


## Flammes : langues orangées qui montent vite et s'éteignent.
static func make_fire() -> CPUParticles3D:
	var fire := CPUParticles3D.new()
	fire.name = "Fire"
	fire.amount = 36
	fire.lifetime = 0.8
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fire.emission_box_extents = Vector3(1.0, 0.2, 1.4)
	fire.direction = Vector3.UP
	fire.spread = 12.0
	fire.gravity = Vector3(0.0, 3.0, 0.0)
	fire.initial_velocity_min = 1.0
	fire.initial_velocity_max = 2.2
	fire.scale_amount_min = 0.6
	fire.scale_amount_max = 1.3
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.6))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	fire.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.55, 0.12, 0.9))
	ramp.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
	fire.color_ramp = ramp
	var puff := SphereMesh.new()
	puff.radius = 0.35
	puff.height = 0.7
	puff.radial_segments = 6
	puff.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	puff.material = material
	fire.mesh = puff
	return fire


## Épave : noircie (comme le Sabre), roue arrachée, bras effondré, coupole
## basculée (`ViperModel.wreck`).
func _set_wreck_look() -> void:
	super()
	if _sounds:
		_sounds.stop()
	if _trail:
		_trail.stop()
	_show_crew(false)
	if _fire:
		_fire.emitting = false
	if _stage_smoke:
		_stage_smoke.emitting = false
	(model as ViperModel).wreck()


# --- Caisse transparente ------------------------------------------------------

## Vrai si un opérateur (ou un VIP) vivant est assis à bord.
func _has_crew() -> bool:
	for index in seats.size():
		var unit := seats[index]
		if is_instance_valid(unit) and not unit.is_dead:
			return true
		var vip := vip_seats[index]
		if is_instance_valid(vip) and not vip.is_dead:
			return true
	return false


## Rend la caisse transparente (ou à nouveau opaque) si un opérateur est à
## bord. Vrai si elle a changé.
func toggle_cutaway() -> bool:
	if is_wrecked or not _has_crew():
		return false
	_show_crew(not crew_shown)
	return true


## Bascule la caisse de tous les Viper occupés. Vrai si au moins un a changé.
static func toggle_cutaways(tree: SceneTree) -> bool:
	var done := false
	for node in tree.get_nodes_in_group(GROUP):
		var viper := node as Viper
		if viper and viper.toggle_cutaway():
			done = true
	return done


## Caisse découpée au-dessus et autour de chaque occupant (le reste reste
## opaque) et occupants visibles à leur place, ou l'inverse.
func _show_crew(shown: bool) -> void:
	crew_shown = shown
	if model:
		if _cutaway == null:
			_cutaway = VehicleCutaway.new(model)
		if shown:
			_cutaway.apply()
			_cutaway.set_holes(_occupant_feet())
		else:
			_cutaway.clear()
		(model as ViperModel).light_cabin(shown)
	for index in seats.size():
		var unit := seats[index]
		if is_instance_valid(unit) and not unit.is_dead and unit.riding == self:
			unit.visible = shown
		var vip := vip_seats[index]
		if is_instance_valid(vip) and not vip.is_dead:
			vip.visible = shown


## Pieds des occupants visibles (opérateurs et VIP assis).
func _occupant_feet() -> Array[Vector3]:
	var feet: Array[Vector3] = []
	for index in seats.size():
		var unit := seats[index]
		if is_instance_valid(unit) and not unit.is_dead and unit.visible:
			feet.append(unit.global_position)
		var vip := vip_seats[index]
		if is_instance_valid(vip) and not vip.is_dead and vip.visible:
			feet.append(vip.global_position)
	return feet


## Occupants désignables (caisse transparente) : opérateurs assis.
func shown_riders() -> Array[Commando]:
	var result: Array[Commando] = []
	if not crew_shown:
		return result
	for unit in seats:
		if is_instance_valid(unit) and not unit.is_dead and unit.riding == self and unit.visible:
			result.append(unit)
	return result


func save_state() -> Dictionary:
	var data := super()
	data["smoke_salvos"] = smoke_salvos
	return data


func load_state(data: Dictionary) -> void:
	_flush_leavers()
	super(data)
	smoke_salvos = data.get("smoke_salvos", SMOKE_SALVOS)
	_settled = false


# --- Phares ----------------------------------------------------------------------

## Sur les phares du modèle, à l'avant de la caisse.
func _headlight_mounts() -> Array[Vector3]:
	var mounts: Array[Vector3] = []
	for lamp: Vector3 in ViperModel.HEADLIGHTS:
		mounts.append(lamp + Vector3(0.0, 0.0, -0.06))
	return mounts


func _headlight_range() -> float:
	return VIPER_HEADLIGHT_RANGE


func _headlight_tilt() -> float:
	return -0.12


func _headlight_power() -> float:
	return 2.6


## De nuit, phares allumés : les gardes qui les voient (vue dégagée, à moins
## de `HEADLIGHT_LURE` m) viennent voir devant le Viper.
func _update_headlight_lure(delta: float) -> void:
	if not (_night and headlights) or is_wrecked:
		_lure_left = 0.0
		return
	_lure_left -= delta
	if _lure_left > 0.0:
		return
	_lure_left = LURE_INTERVAL
	for enemy in lured_enemies():
		enemy.investigate(_on_navmesh(to_global(Vector3(0.0, 0.0, ViperModel.ARM_TIP.z - 6.0))))


## Gardes (debout, pas en alerte) qui voient les phares allumés.
func lured_enemies() -> Array[Enemy]:
	var result: Array[Enemy] = []
	var space := get_world_3d().direct_space_state
	var lamp := to_global(Vector3(0.0, ViperModel.HEADLIGHTS[0].y, ViperModel.HEADLIGHTS[0].z))
	for node in get_tree().get_nodes_in_group(Enemy.ALL_GROUP):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead or enemy.is_stunned() or enemy.state == Enemy.State.ALERT:
			continue
		var eye := enemy.global_position + Vector3.UP * 1.6
		if eye.distance_to(lamp) > HEADLIGHT_LURE:
			continue
		var query := PhysicsRayQueryParameters3D.create(eye, lamp, LAYER_OCCLUDERS, body_rids())
		if space.intersect_ray(query).is_empty():
			result.append(enemy)
	return result


# --- Lance-fumigènes --------------------------------------------------------------

## Raison pour laquelle on ne peut pas tirer une salve (vide : c'est
## possible).
func smoke_problem() -> String:
	if is_wrecked:
		return "épave"
	if smoke_salvos <= 0:
		return "plus de fumigène"
	return ""


## Salve de fumigènes : départs bruyants des tubes, puis un nuage à chaque
## point de l'anneau autour du Viper (au sol). Vrai si elle est partie.
func launch_smoke() -> bool:
	if smoke_problem() != "":
		return false
	smoke_salvos -= 1
	var viper := model as ViperModel
	for tube in viper.smoke_tubes() if viper else []:
		Sfx.play_at(&"thump", tube, 2.0)
	EventBus.noise_emitted.emit(global_position, SMOKE_NOISE, &"distraction")
	var parent := get_parent()
	var points: Array[Vector3] = []
	for point in SMOKE_POINTS:
		var at := to_global(point)
		at.y = global_position.y
		points.append(at)
	get_tree().create_timer(SMOKE_FLIGHT).timeout.connect(func() -> void:
		if not is_instance_valid(parent):
			return
		for at in points:
			SmokeCloud.spawn(parent, at))
	_announce("Fumigènes : %d salve%s restante%s" % [smoke_salvos, "s" if smoke_salvos > 1 else "", "s" if smoke_salvos > 1 else ""])
	return true


# --- Couvert ---------------------------------------------------------------------

func cover_points(count: int) -> Array[Vector3]:
	return CoverSpots.points(get_world_3d(), global_transform, 3.2, 9.0, threat_direction(), count)


# --- Ce que le Viper ne fait pas -------------------------------------------------

func has_bed() -> bool:
	return false


func bed_problem(_unit: Commando) -> String:
	return "pas de plateau"


func unload_problem() -> String:
	return "pas de plateau"


func load_problem(_aircraft: Tiltrotor) -> String:
	return "trop lourd pour la soute"


## Le Viper a ses propres sons (`ViperSounds`).
func _make_engine_sound() -> EngineSound:
	return null

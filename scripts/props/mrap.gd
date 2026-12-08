@tool
class_name Mrap
extends Sabre
## Véhicule blindé à l'épreuve des mines (`MrapModel`, d'après le Cougar
## 6×6) : dix places (conducteur, tireur de la tourelle, chef de bord, sept
## passagers sur les banquettes de l'arrière).
##
## Reprend du `Sabre` l'embarquement (clic droit), la conduite par clic
## droit au sol avec points de passage, le menu de bord, la 12,7 en tourelle
## (feu à volonté ou tir désigné), le leurre au ralenti, la roue libre, le
## ravitaillement, la réparation, l'abri et la sauvegarde. Diffère par :
## - la conduite : plus lent (`MRAP_SPEED`), braque moins sec
##   (`MRAP_TURN`), plus long et plus large ;
## - l'équipage, enfermé dans la caisse : invisible et protégé (les balles
##   visant un passager frappent le blindage) ; seul le tireur dépasse de la
##   tourelle, derrière ses boucliers ; les sentinelles repèrent le véhicule
##   lui-même (`sight_zone`) ;
## - on monte et on descend par la porte arrière, qui s'ouvre (marchepied
##   déplié) à l'approche de ceux qui montent, à chaque montée ou descente,
##   puis se referme ; fermée en route. Pour monter, l'opérateur marche
##   jusqu'au pied de l'échelle (`LADDER_FOOT`), grimpe le marchepied
##   (geste d'escalade, `Commando.step_up`) jusqu'au seuil (`SILL`) et
##   disparaît dans la caisse ; pour descendre, il paraît sur le seuil,
##   descend l'échelle et gagne sa place derrière le véhicule (ou un abri,
##   au débarquement d'assaut). Un seul à la fois sur l'échelle
##   (`LADDER_SPACING`) ;
## - le blindage (`ARMOR`) : les balles ne font qu'une part de leurs dégâts,
##   la structure est plus haute (`MRAP_STRUCTURE`) ; une mine ou une
##   explosion l'abîme moins (coque en V) ;
## - le ravitaillement se prend à la porte arrière.
## Ni plateau, ni missile, ni 7,62, ni transport aérien (trop lourd).

## Ordre des places : conducteur, chef de bord, banquettes (de la porte
## vers l'avant), puis la tourelle ; les VIP prennent les banquettes.
const MRAP_SEAT_ORDER: Array[int] = [0, 2, 9, 8, 7, 6, 5, 4, 3, 1]
const MRAP_VIP_SEAT_ORDER: Array[int] = [9, 8, 7, 6, 5, 4, 3]

var _door_hold: float = 0.0
## Opérateurs sur l'échelle en montant (restent dans `_boarders` jusqu'à
## leur place) ; file de ceux qui descendent : [opérateur, but, à couvert] ;
## attente avant le prochain sur l'échelle (s).
var _climbing: Dictionary = {}
var _leavers: Array = []
var _ladder_wait: float = 0.0
## Suspension posée (à l'arrêt, plus besoin de la recalculer).
var _settled: bool = false
## Poussière et ornières sur sol meuble (`VehicleTrail`).
var _trail: VehicleTrail

const MRAP_SPEED := 6.5
const MRAP_TURN := 1.1
const ARMOR := 0.3
const MRAP_STRUCTURE := 900.0
## Part du souffle encaissée (coque en V).
const BLAST_SHARE := 0.45
## Vue des sentinelles : portée lointaine un peu plus longue (gros, haut).
const SIGHT_FACTOR := 1.25
## Porte arrière : point au sol derrière le marchepied.
const REAR_EXIT := Vector3(0.0, 0.0, 4.4)
## Échelle arrière : pied (au sol, derrière le marchepied), seuil de la
## porte (dans la caisse), écart entre deux opérateurs qui l'empruntent (s).
const LADDER_FOOT := Vector3(0.0, 0.0, 4.15)
const SILL := Vector3(0.0, 1.05, 3.05)
const LADDER_SPACING := 0.9
## Écart toléré à l'axe de l'échelle au pied (m) : au-delà, on s'y recale.
const LADDER_ALIGN := 0.45
## Porte arrière : reste ouverte ce temps (s) après une montée ou une
## descente ; s'ouvre quand quelqu'un qui monte arrive à cette distance (m)
## du point de montée.
const DOOR_HOLD := 2.0
const DOOR_REACH := 5.0
## Repérage du véhicule par les sentinelles : centre visé.
const SIGHT_HEIGHT := 1.9


func _ready() -> void:
	model = MrapModel.new()
	model.name = "Model"
	model.livery = livery
	add_child(model)
	if Engine.is_editor_hint():
		return
	_trail = VehicleTrail.for_mrap(self, true)
	seats.resize(MrapModel.CREW_SEATS.size())
	vip_seats.resize(MrapModel.CREW_SEATS.size())
	missiles = 0
	structure = MRAP_STRUCTURE
	collision_layer = LAYER_OCCLUDERS
	collision_mask = 0
	# Caisse, capot, ailes et roues.
	var half := MrapModel.HALF
	_add_box(AABB(Vector3(-half, MrapModel.BELT, MrapModel.CAB_FRONT), Vector3(half * 2.0, MrapModel.ROOF - MrapModel.BELT, MrapModel.HULL_BACK - MrapModel.CAB_FRONT)))
	_add_box(AABB(Vector3(-0.85, 0.45, MrapModel.CAB_FRONT - 0.1), Vector3(1.7, MrapModel.BELT - 0.45, MrapModel.HULL_BACK - MrapModel.CAB_FRONT + 0.1)))
	_add_box(AABB(Vector3(-half, 0.7, MrapModel.HOOD_FRONT - 0.25), Vector3(half * 2.0, MrapModel.HOOD_TOP - 0.7, MrapModel.CAB_FRONT - MrapModel.HOOD_FRONT + 0.25)))
	_add_box(AABB(Vector3(-0.6, MrapModel.ROOF, MrapModel.TURRET.z - 0.7), Vector3(1.2, 0.7, 1.3)))
	for wheel in MrapModel.WHEELS_6:
		var r := MrapModel.TYRE_RADIUS
		_add_box(AABB(Vector3(wheel.x - MrapModel.TYRE_WIDTH * 0.5, 0.0, wheel.y - r), Vector3(MrapModel.TYRE_WIDTH, r * 2.0, r * 2.0)))
	_gun = MountedGun.new(self, model.gun_pivot, MrapModel.MRAP_MUZZLE)
	_gun.reach = GUN_RANGE
	_gun.damage = GUN_DAMAGE
	_gun.burst = GUN_BURST
	_gun.round_interval = GUN_ROUND_INTERVAL
	_gun.burst_pause = GUN_BURST_PAUSE
	_gun.spread = GUN_SPREAD
	_gun.noise = GUN_NOISE
	_gun.excluded = body_rids
	_watch_night()
	_build_headlights()
	for i in _lamps.size():
		_lamps[i].position = MrapModel.HEADLIGHTS[i] + Vector3(0.0, 0.0, -0.05)
	VehicleNavigation.prepare(self, nav_radius())


# --- Conduite -----------------------------------------------------------------------

## On ne part pas pendant que quelqu'un monte ou descend l'échelle.
func drive_problem() -> String:
	if not _climbing.is_empty() or not _leavers.is_empty():
		return "on monte ou on descend par l'arrière"
	return super()


func _top_speed() -> float:
	return MRAP_SPEED


func _turn_rate() -> float:
	return MRAP_TURN


## Emprise : caisse, capot, pare-chocs, marchepied arrière et roues.
func footprint() -> AABB:
	return AABB(Vector3(-1.35, 0.3, -3.85), Vector3(2.7, 2.4, 7.65))


func nav_radius() -> float:
	return 1.6


func half_extent() -> Vector2:
	return Vector2(1.4, 3.8)


func vehicle_label() -> String:
	return "MRAP"


func crew_enclosed() -> bool:
	return true


# --- Places ---------------------------------------------------------------------

func _seat_order() -> Array[int]:
	return MRAP_SEAT_ORDER


func _vip_seat_order() -> Array[int]:
	return MRAP_VIP_SEAT_ORDER


func _seat_point(index: int) -> Vector3:
	return to_global(MrapModel.CREW_SEATS[index])


## Dans la caisse : invisible, accroupi ; le tireur, debout dans la
## tourelle, reste visible. La caisse ne le repousse pas (exception de
## collision, levée à la descente).
func _place(unit: Commando, index: int) -> void:
	unit.add_collision_exception_with(self)
	unit.velocity = Vector3.ZERO
	unit.global_position = _seat_point(index)
	unit.global_rotation = Vector3(0.0, global_rotation.y, 0.0)
	var gunner_seat := index == GUNNER_SEAT
	unit.posture = SoldierModel.Posture.STANDING if gunner_seat else SoldierModel.Posture.CROUCHED
	unit.visible = gunner_seat


func _place_vip(vip: Vip, index: int) -> void:
	vip.add_collision_exception_with(self)
	vip.velocity = Vector3.ZERO
	vip.global_position = _seat_point(index)
	vip.global_rotation = Vector3(0.0, global_rotation.y, 0.0)
	vip.posture = SoldierModel.Posture.CROUCHED
	vip.visible = false


func _carry_crew() -> void:
	for index in seats.size():
		var unit := seats[index]
		if unit:
			unit.global_position = _seat_point(index)
			unit.global_rotation = Vector3(0.0, global_rotation.y, 0.0)
			unit.velocity = Vector3.ZERO
		var vip := vip_seats[index]
		if vip:
			vip.global_position = _seat_point(index)
			vip.global_rotation = Vector3(0.0, global_rotation.y, 0.0)


## Point de sortie, derrière la porte arrière, décalé selon la place : en
## trois colonnes à droite de la porte ouverte (elle se rabat à gauche).
func _exit_point(index: int) -> Vector3:
	var offset := Vector3(-0.1 + (index % 3) * 0.8, 0.0, (index / 3) * 0.7)
	return _on_navmesh(to_global(REAR_EXIT + offset))


func boarding_point(_from: Vector3) -> Vector3:
	return _on_navmesh(to_global(LADDER_FOOT))


## Ceux qui viennent monter : arrivés au pied de l'échelle, porte ouverte
## et échelle libre, ils grimpent le marchepied jusqu'au seuil, puis
## prennent leur place.
func _update_boarders() -> void:
	var door_open := (model as MrapModel).is_door_open()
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
		if distance > BOARD_REACH or not door_open or _ladder_wait > 0.0:
			continue
		# Dans l'axe de l'échelle avant de grimper : s'il s'est arrêté à côté
		# (place prise), il s'y recale.
		if distance > LADDER_ALIGN:
			if not unit.is_walking():
				unit.move_to(foot, false)
			continue
		if _free_seat() < 0:
			_boarders.erase(unit)
			continue
		unit.stop()
		if unit.step_up(to_global(SILL), _on_climbed_in.bind(unit)):
			_climbing[unit] = true
			_ladder_wait = LADDER_SPACING
			_door_hold = DOOR_HOLD


## En haut de l'échelle : il entre et s'assoit (s'il n'y a plus de place,
## il redescend).
func _on_climbed_in(unit: Commando) -> void:
	_climbing.erase(unit)
	if not is_instance_valid(unit) or unit.is_dead:
		_boarders.erase(unit)
		return
	if is_driving or is_wrecked or not seat(unit):
		_boarders.erase(unit)
		unit.step_up(to_global(LADDER_FOOT))


func seat(unit: Commando, index: int = -1) -> bool:
	if not super(unit, index):
		return false
	_door_hold = DOOR_HOLD
	return true


func seat_vip(vip: Vip) -> bool:
	if not super(vip):
		return false
	_door_hold = DOOR_HOLD
	return true


func dismount(unit: Commando) -> bool:
	var index := seat_of(unit)
	if index < 0 or is_driving:
		return false
	_door_hold = DOOR_HOLD
	seats[index] = null
	if index == GUNNER_SEAT:
		set_gun_firing(false)
	unit.riding = null
	# Sur un aéroglisseur en route : il saute sur le pont, derrière.
	var deck := Hovercraft.moving_under(self)
	if deck:
		unit.global_position = _exit_point(index)
		unit.velocity = Vector3.ZERO
		unit.visible = true
		unit.process_mode = Node.PROCESS_MODE_INHERIT
		deck.adopt_walker(unit)
		return true
	_leave(unit, _exit_point(index), false)
	return true


## `unit` (plus à bord) sort par l'arrière : il attend son tour dans la
## caisse (caché, figé), paraît sur le seuil, descend l'échelle, puis va à
## `goal` (accroupi si `to_cover`). Sur une épave, tout le monde est dehors
## d'un coup.
func _leave(unit: Commando, goal: Vector3, to_cover: bool) -> void:
	unit.velocity = Vector3.ZERO
	unit.posture = SoldierModel.Posture.STANDING
	if is_wrecked:
		unit.remove_collision_exception_with(self)
		unit.visible = true
		unit.global_position = goal
		return
	unit.visible = false
	unit.global_position = to_global(SILL)
	unit.process_mode = Node.PROCESS_MODE_DISABLED
	_leavers.append([unit, goal, to_cover])


## Le suivant de la file, porte ouverte et échelle libre : du seuil au pied
## de l'échelle, puis à son but.
func _update_leavers() -> void:
	if _leavers.is_empty():
		return
	_door_hold = maxf(_door_hold, 0.5)
	if _ladder_wait > 0.0 or not (model as MrapModel).is_door_open():
		return
	var entry: Array = _leavers.pop_front()
	var unit: Commando = entry[0]
	if not is_instance_valid(unit):
		return
	unit.process_mode = Node.PROCESS_MODE_INHERIT
	unit.visible = true
	unit.global_position = to_global(SILL)
	if unit.is_dead:
		unit.remove_collision_exception_with(self)
		return
	_ladder_wait = LADDER_SPACING
	var goal: Vector3 = entry[1]
	var to_cover: bool = entry[2]
	if not unit.step_up(to_global(LADDER_FOOT), _on_climbed_out.bind(unit, goal, to_cover)):
		_on_climbed_out(unit, goal, to_cover)


func _on_climbed_out(unit: Commando, goal: Vector3, to_cover: bool) -> void:
	if not is_instance_valid(unit):
		return
	unit.remove_collision_exception_with(self)
	if unit.is_dead:
		return
	# À couvert : accroupi d'abord, puis quelques pas accroupis jusqu'à
	# l'abri (courir le ferait se relever).
	if to_cover and unit.posture != SoldierModel.Posture.CROUCHED:
		unit.toggle_posture(SoldierModel.Posture.CROUCHED)
	unit.move_to(goal, false)


## Opérateurs encore à bord ou dans la file de sortie (la caisse se vide).
func is_unloading() -> bool:
	return not _leavers.is_empty()


## Débarquement d'assaut : les passagers sortent l'un après l'autre par
## l'échelle, puis courent s'accroupir derrière la caisse, côté opposé aux
## ennemis.
func assault_dismount() -> bool:
	if is_driving or stowed_in or slung_by:
		return false
	var party := assault_party()
	if party.is_empty():
		return false
	var spots := cover_points(party.size())
	for i in party.size():
		var unit := party[i]
		var index := seat_of(unit)
		seats[index] = null
		unit.riding = null
		_leave(unit, spots[i], true)
	_door_hold = DOOR_HOLD
	return true


## Sortie immédiate de la file (rechargement d'une sauvegarde) : chacun
## au sol, derrière le véhicule.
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
	_door_hold = DOOR_HOLD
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
	# Un passager tombé ressort de la caisse (le `Sabre` libère sa place).
	for unit in seats:
		if unit and is_instance_valid(unit) and unit.is_dead:
			unit.visible = true
			unit.remove_collision_exception_with(self)
	super(delta)
	if _trail and not is_wrecked:
		_trail.update(is_driving)
	# À l'arrêt aussi, chacun reste à sa place (la caisse est pleine).
	if not is_driving:
		_carry_crew()
	_ladder_wait = maxf(_ladder_wait - delta, 0.0)
	if not is_driving:
		_update_leavers()
	_update_door(delta)
	if is_driving or not _settled:
		_update_suspension(delta)


## Suspension : sol sous chaque roue (rayon vers le bas), transmis au
## modèle qui incline la caisse et fait débattre les roues. À l'arrêt, une
## fois posé, on ne recalcule plus.
func _update_suspension(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var heights := PackedFloat32Array()
	for wheel in MrapModel.WHEELS_6:
		var from := to_global(Vector3(wheel.x, 2.0, wheel.y))
		var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 4.0, 1, body_rids())
		var hit := space.intersect_ray(query)
		heights.append(to_local(hit["position"]).y if not hit.is_empty() else 0.0)
	(model as MrapModel).settle(heights, delta if is_driving else 1.0)
	_settled = not is_driving


## Porte arrière : ouverte à l'arrêt tant que quelqu'un monte ou descend
## (ou s'approche pour monter), fermée en route et sur une épave.
func _update_door(delta: float) -> void:
	_door_hold = maxf(_door_hold - delta, 0.0)
	var want := _door_hold > 0.0 or not _climbing.is_empty() or not _leavers.is_empty()
	if not want:
		var entry := to_global(REAR_EXIT)
		for unit: Commando in _boarders:
			if is_instance_valid(unit) and unit.global_position.distance_to(entry) <= DOOR_REACH:
				want = true
				break
	if is_driving or is_wrecked:
		want = false
	var mrap := model as MrapModel
	if want != (mrap._door_target > 0.5):
		mrap.set_door_open(want)
		Sfx.play_at(&"clink", to_global(Vector3(0.0, 1.5, MrapModel.HULL_BACK)), -4.0)


# --- Ravitaillement et réparation ------------------------------------------------

## Point au sol derrière la porte arrière.
func supply_point() -> Vector3:
	return _on_navmesh(to_global(REAR_EXIT))


## Point où se tient le réparateur, devant le pare-chocs.
func repair_point() -> Vector3:
	return _on_navmesh(to_global(Vector3(0.0, 0.0, MrapModel.HOOD_FRONT - 1.0)))


# --- Vue des sentinelles ---------------------------------------------------------

## L'équipage est caché dans la caisse : c'est le véhicule que la sentinelle
## voit (de plus loin qu'un homme, `SIGHT_FACTOR`), la nuit seulement de
## près tous feux éteints.
func sight_zone(_zone: VisionComponent.Zone, vision: VisionComponent) -> VisionComponent.Zone:
	var center := global_position + Vector3.UP * SIGHT_HEIGHT
	var local := vision.to_local(center)
	var flat := Vector2(local.x, local.z)
	var far := vision.config.far_range * SIGHT_FACTOR
	if _night:
		far = HEADLIGHT_SIGHT if headlights else vision.config.near_range * 1.5
	if flat.length() > far or absf(atan2(flat.x, -flat.y)) > deg_to_rad(vision.config.fov_degrees) * 0.5:
		return VisionComponent.Zone.NONE
	var eye := vision.global_position + Vector3.UP * vision.config.eye_height
	var query := PhysicsRayQueryParameters3D.create(eye, center, LAYER_OCCLUDERS, body_rids())
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		return VisionComponent.Zone.NONE
	return VisionComponent.Zone.NEAR if flat.length() <= vision.config.near_range else VisionComponent.Zone.FAR


# --- Dégâts ----------------------------------------------------------------------

## Blindage : une part des dégâts. Une balle près d'une roue peut crever un
## pneu ; dans le capot, elle abîme le moteur.
func take_shot(damage: float, at: Vector3, _from: Vector3) -> void:
	if is_wrecked:
		return
	var local := to_local(at)
	for wheel in MrapModel.WHEELS_6:
		if local.y < MrapModel.TYRE_RADIUS * 2.0 and Vector2(local.x - wheel.x, local.z - wheel.y).length() < 0.8 \
				and GameRng.chance(self, TIRE_CHANCE):
			_puncture()
			break
	if local.z < MrapModel.CAB_FRONT:
		_hit_engine(damage * ARMOR)
	_damage(damage * ARMOR)


## Les balles tirées sur un passager frappent le blindage (le tireur est
## derrière les boucliers de la tourelle).
func shields_rider(damage: float, from: Vector3) -> bool:
	if is_wrecked:
		return false
	var toward := to_local(from)
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.FORWARD
	var at := Vector3(toward.x * MrapModel.HALF, GameRng.of(self).randf_range(1.5, 2.6), clampf(toward.z * 3.0, -3.4, 3.1))
	take_shot(damage, to_global(at), from)
	return true


func blast(at: Vector3, radius: float) -> void:
	if is_wrecked:
		return
	var distance := maxf(at.distance_to(global_position + Vector3.UP * 1.2) - 2.5, 0.0)
	if distance > radius:
		return
	var share := (1.0 - distance / radius) * BLAST_SHARE
	_hit_engine(ENGINE_TOUGHNESS * 0.7 * share)
	if share > 0.3:
		_puncture()
	_damage(MRAP_STRUCTURE * 0.5 * share)


func _wreck() -> void:
	if is_wrecked:
		return
	for unit in crew():
		unit.visible = true
	super()
	_flush_leavers()


## Épave : noircie (comme le Sabre), roue arrachée, caisse affaissée,
## tourelle basculée (`MrapModel.wreck`).
func _set_wreck_look() -> void:
	super()
	if _trail:
		_trail.stop()
	(model as MrapModel).wreck()


func load_state(data: Dictionary) -> void:
	_flush_leavers()
	super(data)
	_settled = false


func max_structure() -> float:
	return MRAP_STRUCTURE


# --- Couvert ---------------------------------------------------------------------

func cover_points(count: int) -> Array[Vector3]:
	return CoverSpots.points(get_world_3d(), global_transform, MrapModel.HALF + 0.1, 3.4, threat_direction(), count)


# --- Ce que le MRAP ne fait pas ---------------------------------------------------

func supply_place() -> String:
	return "à la porte arrière"


func has_bed() -> bool:
	return false


func side_gun_of(_unit: Commando) -> int:
	return -1


func missile_problem(_unit: Commando) -> String:
	return "pas de missile"


func bed_problem(_unit: Commando) -> String:
	return "pas de plateau"


func unload_problem() -> String:
	return "pas de plateau"


func load_problem(_aircraft: Tiltrotor) -> String:
	return "trop lourd pour la soute"


## Diesel du MRAP, plus grave que le moteur du Sabre.
func _make_engine_sound() -> EngineSound:
	return EngineSound.new(self, &"diesel", Vector3(0.0, 1.4, -2.2), MRAP_SPEED, 80.0).tune(-10.0, 1.0, 0.85, 1.15)

@tool
class_name Hovercraft
extends Sabre
## Grand aéroglisseur de débarquement (`HovercraftModel`) : un véhicule sur
## lequel on marche. À l'arrêt, rampe abaissée, son pont, ses escaliers et
## son hélipont sont des sols (la navigation de la carte les suit) : les
## opérateurs montent à pied par la rampe, les véhicules y roulent, un
## hélicoptère se pose sur l'hélipont.
##
## Reprend du `Sabre` l'embarquement (clic droit), le menu de bord, la
## conduite par clic droit avec points de passage, l'arme servie, les phares
## et la sauvegarde. Diffère par :
## - les places : six, dans les deux passerelles (dont le haut s'efface quand
##   on y est) et à la tourelle avant tribord ; on y entre par la porte de la
##   passerelle la plus proche, côté pont, ou à pied (les passerelles sont
##   des pièces ouvertes). Trois postes d'armes en plus, pris depuis le menu
##   de bord : tourelle bâbord, mitrailleuses de plat-bord ; missiles des
##   lance-missiles de toit ;
## - la rampe : commandée aussi à la main depuis le menu de bord ;
## - la marche : sur terre comme sur l'eau, droit vers le point visé ou en
##   contournant les obstacles (`CraftRoute`), avec de l'inertie : il
##   accélère lentement, chasse en virage, freine de loin, pivote sur place
##   et recule vers un point proche derrière lui. Il relève
##   d'abord sa rampe et gonfle sa jupe (il se soulève) ; à l'arrêt il
##   glisse sur son élan, se dégonfle, rabaisse sa rampe, et la carte
##   refait sa navigation ;
## - la cargaison : tout ce qui est à bord au départ (véhicules, aéronefs
##   posés, opérateurs et ennemis à pied sur le pont) voyage avec lui ; les
##   piétons restent actifs : un opérateur marche sur le pont et prend les
##   escaliers (`walk_on_deck`), entre dans la passerelle ou dans un
##   véhicule arrimé et en sort (`board_from_deck`, `adopt_walker`), tire
##   depuis sa place (précision réduite par la vitesse, `steadiness`) ; au
##   pavois et debout, il tire par-dessus et s'expose (`at_rail`) ; un
##   ennemi surpris à bord se bat depuis sa place ;
## - les dégâts : les balles n'entament presque pas la structure, mais
##   elles usent la jupe (touchée en bas) et les hélices ; une charge crève
##   la jupe (il se traîne en mer, s'échoue à terre), détruit une hélice (il
##   tourne en rond ; les deux : plus de poussée) ou met le feu au pont.
##   Immobilisé ou détruit, il remplit `objective_id` (cible de sabotage) ;
## - le bruit : entendu à `LOUD_NOISE` m en marche, `SLOW_NOISE` au régime
##   lent (`set_slow`) ;
## - à l'arrêt en mer, rampe baissée : un passage (`TraversalLink`, échelle)
##   relie le bas de la rampe à l'eau, devant elle ; seuls les nageurs, qui
##   ont la navigation de l'eau, l'empruntent (`SWIM_LINK_ALONG`).
## Ni plateau, ni transport aérien, ni VIP.
##
## Repère : l'avant vers -Z, l'origine au sol au milieu de l'engin.

const HOVER_SPEED := 6.0
const HOVER_TURN := 0.35
## Inertie : accélération et freinage (m/s²) ; adhérence (par s : part de
## l'écart entre le cap et la route rattrapée, le reste chasse).
const HOVER_ACCEL := 0.9
const HOVER_BRAKE := 1.0
const HOVER_GRIP := 0.8
## Part du freinage sur laquelle il compte pour s'arrêter au point visé.
const BRAKE_MARGIN := 0.55
## Marche arrière : vitesse (m/s), point visé derrière (rad) et proche (m).
const BACK_SPEED := 2.5
const BACK_ANGLE := 2.2
const BACK_RANGE := 70.0
## Écart de cap (rad) au-delà duquel il pivote sur place avant d'avancer.
const PIVOT_ANGLE := 0.8
## Jupe : hauteur gagnée gonflée (m), durée du gonflage (s).
const LIFT_HEIGHT := 0.6
const LIFT_TIME := 2.5
## Passage vers l'eau : point de la rampe où il part (part de la rampe, de
## la charnière au bout), et distance devant le bout de la rampe où il
## arrive dans l'eau (m).
const SWIM_LINK_ALONG := 0.7
const SWIM_LINK_REACH := 1.6
## Rayon (m) autour d'un point de passage intermédiaire.
const BEND_REACH := 9.0
const SPRAY_COLOR := Color(0.92, 0.95, 0.97, 0.8)
const SAND_COLOR := Color(0.74, 0.66, 0.5, 0.7)
const HOVER_STRUCTURE := 6000.0
const BULLET_SHARE := 0.02
## Durée de la manœuvre de la rampe (s).
const RAMP_TIME := 2.5
## Sous la rampe, le flanc de la jupe s'arrête à cette distance (m) sous
## elle.
const RAMP_WALL_DROP := 3.0
## Point d'appontage, le long de l'engin (m vers l'avant).
const PAD_SPOT := -8.9
## Recherche de route : rayon de l'engin (m), pas de la grille (m).
const ROUTE_RADIUS := 19.0
const ROUTE_STEP := 10.0
const LAYER_FLOOR := 0b01
const HELM_SEAT := 0
const HOVER_SEAT_ORDER: Array[int] = [0, 2, 5, 3, 4, 1]
## Ordre des places pour qui monte par la porte bâbord.
const PORT_SEAT_ORDER: Array[int] = [3, 4, 0, 2, 5, 1]
## Places de la passerelle tribord, de la passerelle bâbord.
const STARBOARD_SEATS: Array[int] = [0, 2, 5]
const PORT_SEATS: Array[int] = [3, 4]
## Autres postes d'armes, pris depuis le menu de bord : tourelle bâbord,
## mitrailleuses de plat-bord tribord et bâbord (dans l'ordre de
## `_side_guns`).
const POST_SEATS: Array[int] = [6, 7, 8]
const SEAT_COUNT := 9
const RAIL_RANGE := 45.0
const RAIL_DAMAGE := 45.0
## Missiles des lance-missiles de toit.
const HOVER_MISSILES := 6
## Dégâts localisés : résistance de la jupe et d'une hélice ; part d'une
## balle qui les entame ; vitesse restante jupe crevée, une hélice perdue.
const SKIRT_HEALTH := 500.0
const FAN_HEALTH := 350.0
const SKIRT_BULLET := 0.25
const FAN_BULLET := 0.5
const TORN_SPEED := 0.35
const ONE_FAN_SPEED := 0.55
## Jupe crevée : elle ne se gonfle plus qu'à cette part.
const TORN_LIFT := 0.4
## Incendie sur le pont : durée (s), dégâts de structure par seconde, rayon
## (m) et dégâts par seconde pour qui reste dedans, nombre au plus.
const FIRE_TIME := 45.0
const FIRE_DAMAGE := 12.0
const FIRE_RADIUS := 3.5
const FIRE_BURN := 8.0
const MAX_FIRES := 3
## Bruit en marche (m) : plein régime, régime lent ; vitesse du régime lent.
## Marche sur le pont en route : pas et course (m/s), pas de la grille de
## recherche (m), marge autour des obstacles (m).
const DECK_WALK := 1.6
const DECK_RUN := 3.2
const DECK_STEP := 1.0
const DECK_MARGIN := 0.6
## Distance (m) du bord où l'on est « au pavois » ; part de la précision
## perdue à pleine vitesse par un tireur du pont.
const RAIL_REACH := 1.6
const DECK_SWAY := 0.45
## Distance (m) à reprendre en mer pour « repartir » (`away_objective`).
const AWAY_DISTANCE := 60.0
## Relief : pente la plus forte qu'il franchit (rapport), distance (m) sur
## laquelle elle se mesure, vitesse (m/s) à laquelle il monte ou descend,
## demi-écarts (m) des points où il sonde le sol (long, travers).
const MAX_GRADE := 0.3
const GRADE_REACH := 12.0
const CLIMB_RATE := 1.5
const GROUND_PROBE := Vector2(25.0, 12.0)
const TOO_STEEP := "Pente trop forte"
const LOUD_NOISE := 90.0
const SLOW_NOISE := 30.0
const SLOW_SPEED := 2.5

## Objectif rempli quand l'engin est immobilisé (jupe crevée, les deux
## hélices détruites) ou détruit : cible de sabotage.
@export var objective_id: StringName = &""
## Numéro de coque et livrée (`HovercraftModel.Paint`) du modèle.
@export var hull_number: String = "782"
@export_enum("Gris:0", "Camouflage:1", "Sable:2") var paint: int = 0
## Objectifs remplis quand un opérateur prend les commandes, quand un
## véhicule du pont est débarqué à terre, quand l'engin s'arrête en mer,
## quand un aéronef revient apponter (vides : aucun).
@export var helm_objective: StringName = &""
@export var unload_objective: StringName = &""
@export var sail_objective: StringName = &""
@export var pad_objective: StringName = &""
## Mission de débarquement : une fois l'objectif `away_after` rempli (vide :
## dès le début), l'engin arrêté en mer à plus de `AWAY_DISTANCE` de
## l'endroit où il était alors, tous les opérateurs vivants à bord, remplit
## `away_objective` et, si `ends_mission`, termine la mission ; hors
## d'usage avant cela, il la fait échouer.
@export var away_objective: StringName = &""
@export var away_after: StringName = &""
@export var ends_mission: bool = false
## Canon de la tourelle avant.
const CANNON_RANGE := 70.0
const CANNON_DAMAGE := 110.0
const CANNON_ARC := 2.4

## Objets emportés pendant le trajet : {node, offset, frozen}.
var _cargo: Array[Dictionary] = []
## Piétons qui marchent sur le pont pendant le trajet : par unité, {path
## (repère du véhicule), index, speed}.
var _walks: Dictionary = {}
var _last_yaw: float = 0.0
## Corps du relief franchissable, relevés au départ.
var _relief: Array[RID] = []
var _parts: Array[CollisionObject3D] = []
var _floor: StaticBody3D
var _ramp_body: StaticBody3D
## Passage de la rampe à l'eau (à l'arrêt en mer), ou null.
var swim_link: TraversalLink
var _bow_tween: Tween
## Vitesse le long du cap (m/s, négative en marche arrière), route réelle
## (elle chasse), gonflage de la jupe (0 à 1), hauteur au repos, fin de
## course en cours (il glisse, se dégonfle, puis rabaisse sa rampe).
var _speed: float = 0.0
var _velocity := Vector3.ZERO
var _lift: float = 0.0
var _rest_y: float = 0.0
var _settling: bool = false
var _backing: bool = false
## Rampe voulue à l'arrêt (menu de bord) : abaissée, ou gardée relevée.
var ramp_wanted_down: bool = true
## Jupe (0 intacte, 1 crevée), hélices détruites (tribord, bâbord), régime
## lent (plus discret), incendies du pont : {node, left}.
var skirt_damage: float = 0.0
var fans_out: Array[bool] = [false, false]
var slow_mode: bool = false
var _fan_health: Array[float] = [FAN_HEALTH, FAN_HEALTH]
var _fires: Array[Dictionary] = []
var _immobilized_told: bool = false
var _watch_left: float = 0.0
## Point d'où il faut s'éloigner pour repartir (INF : pas encore demandé).
var _away_from := Vector3.INF
var _away_watched: bool = false
var _away_done: bool = false
## Véhicules vus sur le pont, aéronefs vus en vol loin de l'hélipont (ids).
var _was_aboard: Dictionary = {}
var _was_away: Dictionary = {}
var _spray: CPUParticles3D
var _wake: CPUParticles3D
var _wash: Array[CPUParticles3D] = []


func _ready() -> void:
	var craft := HovercraftModel.new()
	craft.name = "Model"
	craft.hull_number = hull_number
	craft.paint = paint
	model = craft
	add_child(model)
	if Engine.is_editor_hint():
		return
	seats.resize(SEAT_COUNT)
	vip_seats.resize(SEAT_COUNT)
	missiles = HOVER_MISSILES
	side_firing = [false, false, false]
	structure = HOVER_STRUCTURE
	collision_layer = LAYER_OCCLUDERS
	collision_mask = 0
	_build_bodies()
	_gun = MountedGun.new(self, model.gun_pivot, HovercraftModel.MUZZLE)
	_gun.reach = CANNON_RANGE
	_gun.damage = CANNON_DAMAGE
	_gun.burst = 4
	_gun.round_interval = 0.16
	_gun.burst_pause = 1.2
	_gun.spread = GUN_SPREAD
	_gun.noise = GUN_NOISE + 10.0
	_gun.excluded = body_rids
	_gun.covers = _cannon_covers
	# Tourelle bâbord, puis mitrailleuses de plat-bord.
	var port := MountedGun.new(self, craft.port_gun_pivot, HovercraftModel.MUZZLE)
	port.reach = CANNON_RANGE
	port.damage = CANNON_DAMAGE
	port.burst = 4
	port.round_interval = 0.16
	port.burst_pause = 1.2
	port.spread = GUN_SPREAD
	port.noise = GUN_NOISE + 10.0
	port.excluded = body_rids
	port.covers = _cannon_covers
	_side_guns.append(port)
	for index in 2:
		var rail := MountedGun.new(self, craft.rail_gun_pivots[index], HovercraftModel.RAIL_MUZZLE)
		rail.reach = RAIL_RANGE
		rail.damage = RAIL_DAMAGE
		rail.burst = SIDE_BURST
		rail.round_interval = SIDE_ROUND_INTERVAL
		rail.burst_pause = SIDE_BURST_PAUSE
		rail.spread = SIDE_SPREAD
		rail.noise = SIDE_NOISE
		rail.excluded = body_rids
		rail.covers = _rail_covers.bind(1.0 if index == 0 else -1.0)
		_side_guns.append(rail)
	_watch_night()
	_build_headlights()
	_rest_y = global_position.y
	_craft().lift_height = LIFT_HEIGHT
	_build_effects()
	_update_lights()
	_update_swim_link.call_deferred()
	# Aire de rangement et radeaux de la plage arrière.
	var gear := _parts[2] as VehiclePart
	gear.add_box(plan_box(-33.0, -26.3, -14.3, -12.3, HovercraftModel.DECK, HovercraftModel.DECK + 1.2))
	gear.add_box(plan_box(-34.0, -27.3, 12.1, 13.9, HovercraftModel.DECK, HovercraftModel.DECK + 1.7))
	gear.add_box(plan_box(-31.4, -26.9, 10.0, 11.7, HovercraftModel.DECK, HovercraftModel.DECK + 1.4))


func _craft() -> HovercraftModel:
	return model as HovercraftModel


func _cannon_covers(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(Vector2(local.x, local.z).angle_to(Vector2(0, -1))) <= CANNON_ARC


## Champ d'une mitrailleuse de plat-bord : son bord (`side` : 1 tribord).
func _rail_covers(point: Vector3, side: float) -> bool:
	var local := to_local(point)
	local.y = 0.0
	return local.length() > HovercraftModel.HALF_BEAM and local.normalized().x * side > 0.35


func _side_seats() -> Array[int]:
	return POST_SEATS


func side_gun_name(index: int) -> String:
	return "Tourelle bâbord" if index == 0 else "Mitrailleuse"


func side_gun_field(index: int) -> String:
	if index == 0:
		return "sur l'avant et les côtés, %d m" % int(CANNON_RANGE)
	return ("par le travers tribord" if index == 1 else "par le travers bâbord") + ", %d m" % int(RAIL_RANGE)


## Nom du poste d'armes `seat_index` (menu de bord).
static func post_name(seat_index: int) -> String:
	match seat_index:
		6:
			return "Tourelle bâbord"
		7:
			return "Mitrailleuse tribord"
	return "Mitrailleuse bâbord"


# --- Corps ----------------------------------------------------------------------

## Boîte (repère du véhicule) de `s0` à `s1` vers l'avant, de `t0` à `t1`
## vers tribord, de `low` à `high`.
static func plan_box(s0: float, s1: float, t0: float, t1: float, low: float, high: float) -> AABB:
	return AABB(Vector3(minf(t0, t1), low, -maxf(s0, s1)), Vector3(absf(t1 - t0), high - low, absf(s1 - s0)))


## Sols (pont, escaliers, hélipont, rampe) et obstacles, pièce par pièce :
## chaque corps porte ses maillages, que l'occlusion estompe à part.
func _build_bodies() -> void:
	var craft := _craft()
	var deck := HovercraftModel.DECK
	var pad := HovercraftModel.PAD
	# Sols.
	var faces := PackedVector3Array()
	var rim := HovercraftModel.outline(HovercraftModel.HULL_INSET, 72)
	for i in rim.size():
		var a := rim[i]
		var b := rim[(i + 1) % rim.size()]
		_floor_tri(faces, Vector3(0, deck, 0), HovercraftModel.at(a.x, a.y, deck), HovercraftModel.at(b.x, b.y, deck))
	for piece in HovercraftModel.pad_pieces():
		for i in range(1, piece.size() - 1):
			_floor_tri(faces, HovercraftModel.at(piece[0].x, piece[0].y, pad), HovercraftModel.at(piece[i].x, piece[i].y, pad), HovercraftModel.at(piece[i + 1].x, piece[i + 1].y, pad))
	for side: float in [1.0, -1.0]:
		_quad(faces, HovercraftModel.at(HovercraftModel.STAIR_FOOT, HovercraftModel.STAIR_IN * side, deck), HovercraftModel.at(HovercraftModel.STAIR_FOOT, HovercraftModel.STAIR_OUT * side, deck),
			HovercraftModel.at(HovercraftModel.STAIR_HEAD, HovercraftModel.STAIR_OUT * side, pad), HovercraftModel.at(HovercraftModel.STAIR_HEAD, HovercraftModel.STAIR_IN * side, pad))
	_floor = _mesh_body("Floor", faces, LAYER_FLOOR)
	var ramp := PackedVector3Array()
	_quad(ramp, HovercraftModel.at(HovercraftModel.RAMP_HINGE - 1.5, -HovercraftModel.RAMP_HALF, deck), HovercraftModel.at(HovercraftModel.RAMP_HINGE - 1.5, HovercraftModel.RAMP_HALF, deck),
		HovercraftModel.at(HovercraftModel.RAMP_HINGE, HovercraftModel.RAMP_HALF, deck), HovercraftModel.at(HovercraftModel.RAMP_HINGE, -HovercraftModel.RAMP_HALF, deck))
	_quad(ramp, HovercraftModel.at(HovercraftModel.RAMP_HINGE, -HovercraftModel.RAMP_HALF, deck), HovercraftModel.at(HovercraftModel.RAMP_HINGE, HovercraftModel.RAMP_HALF, deck),
		HovercraftModel.at(HovercraftModel.RAMP_TIP, HovercraftModel.RAMP_HALF, 0.0), HovercraftModel.at(HovercraftModel.RAMP_TIP, -HovercraftModel.RAMP_HALF, 0.0))
	_ramp_body = _mesh_body("RampFloor", ramp, LAYER_FLOOR)
	# Coque : flanc de la jupe, pavois, entrées d'air, tourelles.
	var walls := PackedVector3Array()
	var skirt := HovercraftModel.outline(0.3, 72)
	for i in skirt.size():
		var a := skirt[i]
		var b := skirt[(i + 1) % skirt.size()]
		# Pas sous la rampe : elle traverse l'étrave.
		var top := deck - 0.05
		if minf(a.x, b.x) > 30.0 and minf(absf(a.y), absf(b.y)) < HovercraftModel.RAMP_HALF + 0.8:
			var slope := (deck - HovercraftModel.RAMP_TIP_HEIGHT) / (HovercraftModel.RAMP_TIP - HovercraftModel.RAMP_HINGE)
			# Bien plus bas que la rampe : l'emprise (horizontale) d'un
			# véhicule qui la gravit dépasse sous elle, vers l'avant.
			top = deck - (maxf(a.x, b.x) - HovercraftModel.RAMP_HINGE) * slope - RAMP_WALL_DROP
			if top < 0.2:
				continue
		_quad(walls, HovercraftModel.at(a.x, a.y, 0.0), HovercraftModel.at(b.x, b.y, 0.0), HovercraftModel.at(b.x, b.y, top), HovercraftModel.at(a.x, a.y, top))
	var coaming := HovercraftModel.outline(1.9, 120)
	for i in coaming.size():
		var a := coaming[i]
		var b := coaming[(i + 1) % coaming.size()]
		if minf(a.x, b.x) > 10.5 and minf(absf(a.y), absf(b.y)) > HovercraftModel.RAMP_HALF + 0.6:
			_quad(walls, HovercraftModel.at(a.x, a.y, deck), HovercraftModel.at(b.x, b.y, deck), HovercraftModel.at(b.x, b.y, deck + 1.1), HovercraftModel.at(a.x, a.y, deck + 1.1))
	var hull := _part("HullBody", [&"Hull", &"Ramp"])
	var shape := CollisionShape3D.new()
	var mesh := ConcavePolygonShape3D.new()
	mesh.backface_collision = true
	mesh.set_faces(walls)
	shape.shape = mesh
	hull.add_child(shape)
	for side: float in [1.0, -1.0]:
		hull.add_box(plan_box(-30.85, -26.35, 5.0 * side, 9.5 * side, deck, deck + 1.3))
		hull.add_box(plan_box(HovercraftModel.TURRET.x - 1.15, HovercraftModel.TURRET.x + 1.15, HovercraftModel.TURRET.y * side - 1.15, HovercraftModel.TURRET.y * side + 1.15, deck, deck + 1.6))
		hull.add_box(plan_box(19.5, 22.1, 7.75 * side, 13.45 * side, deck, deck + 1.0))
		# Roufs.
		var house := _part("HouseR" if side > 0.0 else "HouseL", [&"HouseR", &"RoofR"] if side > 0.0 else [&"HouseL", &"RoofL"])
		var inner := HovercraftModel.HOUSE_IN * side
		var outer := HovercraftModel.HOUSE_OUT * side
		# Passerelle : quatre cloisons, ouvertes à la porte côté pont (on y
		# entre à pied), et le pupitre.
		var high := deck + HovercraftModel.BRIDGE_HEIGHT
		var thick := 0.4 * side
		house.add_box(plan_box(HovercraftModel.BRIDGE_BACK, HovercraftModel.BRIDGE_FRONT, outer - thick, outer, deck, high))
		house.add_box(plan_box(HovercraftModel.BRIDGE_FRONT - 0.4, HovercraftModel.BRIDGE_FRONT, inner, outer, deck, high))
		house.add_box(plan_box(HovercraftModel.BRIDGE_BACK, HovercraftModel.BRIDGE_BACK + 0.4, inner, outer, deck, high))
		house.add_box(plan_box(HovercraftModel.BRIDGE_BACK, HovercraftModel.DOOR_AT - HovercraftModel.DOOR_HALF, inner, inner + thick, deck, high))
		house.add_box(plan_box(HovercraftModel.DOOR_AT + HovercraftModel.DOOR_HALF, HovercraftModel.BRIDGE_FRONT, inner, inner + thick, deck, high))
		house.add_box(plan_box(17.3, 17.9, (inner + outer) * 0.5 - 1.7, (inner + outer) * 0.5 + 1.7, deck, deck + 1.05))
		house.add_box(plan_box(HovercraftModel.PAD_FRONT, HovercraftModel.BRIDGE_BACK, inner, outer, deck, deck + HovercraftModel.MID_HEIGHT))
		house.add_box(plan_box(HovercraftModel.PAD_BACK, HovercraftModel.PAD_FRONT, inner, outer, deck, pad - HovercraftModel.PAD_THICKNESS))
	# Hélipont (dessous de la dalle) et mât.
	var deck_body := _part("PadBody", [&"Pad"])
	var under := pad - HovercraftModel.PAD_THICKNESS
	deck_body.add_box(plan_box(HovercraftModel.PAD_BACK - 3.0, HovercraftModel.PAD_FRONT, -HovercraftModel.PAD_HALF, HovercraftModel.PAD_HALF, under, pad - 0.06))
	deck_body.add_box(plan_box(HovercraftModel.PAD_FRONT, 3.4, -4.8, 4.8, under, pad - 0.06))
	deck_body.add_box(plan_box(-25.0, -20.0, -3.3, 3.3, pad, pad + 12.0))
	for side: float in [1.0, -1.0]:
		deck_body.add_box(plan_box(-24.6, -18.0, HovercraftModel.PAD_HALF * side, 13.6 * side, under, pad - 0.06))
	# Hélices carénées, nacelles, gouvernails.
	var fans := _part("FanBody", [&"Fans"])
	for side: float in [1.0, -1.0]:
		var across := HovercraftModel.FAN_SIDE * side
		var radius := HovercraftModel.FAN_RADIUS
		fans.add_box(plan_box(HovercraftModel.FAN_AT - 4.4, HovercraftModel.FAN_AT + 1.5, across - radius, across + radius, HovercraftModel.FAN_HEIGHT - radius, HovercraftModel.FAN_HEIGHT + radius))
		fans.add_box(plan_box(HovercraftModel.FAN_AT + 1.5, -26.2, across - 1.05, across + 1.05, deck, HovercraftModel.FAN_HEIGHT + 1.05))


## Quadrilatère en deux triangles, face praticable vers le haut.
func _quad(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_floor_tri(faces, a, b, c)
	_floor_tri(faces, a, c, d)


## Triangle d'un sol : la navigation ne marche que sur les faces dont
## l'avant (sens horaire) regarde vers le haut.
func _floor_tri(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	if (b - a).cross(c - a).y > 0.0:
		faces.append_array([a, c, b])
	else:
		faces.append_array([a, b, c])


## Corps de sol fait de `faces` (triangles).
func _mesh_body(body_name: String, faces: PackedVector3Array, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var mesh := ConcavePolygonShape3D.new()
	mesh.backface_collision = true
	mesh.set_faces(faces)
	shape.shape = mesh
	body.add_child(shape)
	add_child(body)
	_parts.append(body)
	return body


## Corps d'obstacle qui prend sous lui les groupes `groups` du modèle.
func _part(part_name: String, groups: Array) -> VehiclePart:
	var part := VehiclePart.new()
	part.name = part_name
	part.vehicle = self
	part.collision_layer = LAYER_OCCLUDERS
	part.collision_mask = 0
	add_child(part)
	_parts.append(part)
	for group: StringName in groups:
		var node := _craft().parts.get(group) as Node3D
		if node:
			node.get_parent().remove_child(node)
			part.add_child(node)
	return part


func body_rids() -> Array[RID]:
	var rids: Array[RID] = [get_rid()]
	for part in _parts:
		rids.append(part.get_rid())
	return rids


# --- Places ---------------------------------------------------------------------

func _seat_order() -> Array[int]:
	return HOVER_SEAT_ORDER


func _vip_seat_order() -> Array[int]:
	return []


## Places dans le repère du véhicule : aux commandes et à côté dans la
## passerelle tribord, à la tourelle tribord, deux dans la passerelle
## bâbord, une au fond de la passerelle tribord ; puis les postes d'armes :
## tourelle bâbord, mitrailleuses de plat-bord.
static func seat_local(index: int) -> Vector3:
	var deck := HovercraftModel.DECK
	match index:
		HELM_SEAT:
			return HovercraftModel.at(16.7, 9.1, deck)
		GUNNER_SEAT:
			return HovercraftModel.at(HovercraftModel.TURRET.x - 2.0, HovercraftModel.TURRET.y, deck)
		2:
			return HovercraftModel.at(16.7, 10.9, deck)
		3:
			return HovercraftModel.at(16.7, -9.1, deck)
		4:
			return HovercraftModel.at(16.7, -10.9, deck)
		6:
			return HovercraftModel.at(HovercraftModel.TURRET.x - 2.0, -HovercraftModel.TURRET.y, deck)
		7:
			return HovercraftModel.at(HovercraftModel.RAIL_GUN_AT, 13.7, deck)
		8:
			return HovercraftModel.at(HovercraftModel.RAIL_GUN_AT, -13.7, deck)
	return HovercraftModel.at(13.2, 10.6, deck)


func _seat_point(index: int) -> Vector3:
	return to_global(seat_local(index))


## Debout à son poste. Les cloisons ne le repoussent pas (exceptions de
## collision, levées à la descente).
func _place(unit: Commando, index: int) -> void:
	for part in _parts:
		unit.add_collision_exception_with(part)
	unit.velocity = Vector3.ZERO
	unit.global_position = _seat_point(index)
	unit.global_rotation = Vector3(0.0, global_rotation.y + _seat_yaw(index), 0.0)
	unit.posture = SoldierModel.Posture.STANDING
	_show_bridges()


## Cap du poste `index` : face à la route, ou au large aux mitrailleuses.
func _seat_yaw(index: int) -> float:
	if index == 7:
		return -PI * 0.5
	return PI * 0.5 if index == 8 else 0.0


func _carry_crew() -> void:
	for index in seats.size():
		var unit := seats[index]
		if unit:
			unit.global_position = _seat_point(index)
			unit.global_rotation = Vector3(0.0, global_rotation.y + _seat_yaw(index), 0.0)
			unit.velocity = Vector3.ZERO


## Vrai si `point` (monde) est dans la passerelle du bord `side`.
func in_bridge(point: Vector3, side: float) -> bool:
	var local := to_local(point)
	var across := local.x * side
	return across > HovercraftModel.HOUSE_IN and across < HovercraftModel.HOUSE_OUT and -local.z > HovercraftModel.BRIDGE_BACK \
			and -local.z < HovercraftModel.BRIDGE_FRONT and local.y > HovercraftModel.DECK - 0.5 and local.y < HovercraftModel.DECK + HovercraftModel.BRIDGE_HEIGHT


## Haut d'une passerelle effacé tant qu'il y a quelqu'un dedans, assis ou
## entré à pied.
func _show_bridges() -> void:
	var open_right := STARBOARD_SEATS.any(func(index: int) -> bool: return seats[index] != null)
	var open_left := PORT_SEATS.any(func(index: int) -> bool: return seats[index] != null)
	if is_inside_tree():
		for node in get_tree().get_nodes_in_group(&"commandos"):
			var unit := node as Commando
			if unit == null or unit.is_dead or unit.riding != null:
				continue
			open_right = open_right or in_bridge(unit.global_position, 1.0)
			open_left = open_left or in_bridge(unit.global_position, -1.0)
	_craft().open_roof(1.0, open_right)
	_craft().open_roof(-1.0, open_left)


## Porte de la passerelle du bord `side` (1 tribord, -1 bâbord), côté pont.
func door_point(side: float = 1.0) -> Vector3:
	return to_global(HovercraftModel.at(HovercraftModel.DOOR_AT, (HovercraftModel.HOUSE_IN - 1.6) * side, HovercraftModel.DECK))


## Bord (1 tribord, -1 bâbord) dont la porte est la plus proche de `from`.
func nearest_side(from: Vector3) -> float:
	return 1.0 if from.distance_to(door_point(1.0)) <= from.distance_to(door_point(-1.0)) else -1.0


func boarding_point(from: Vector3) -> Vector3:
	return _on_navmesh(door_point(nearest_side(from)))


func request_board(unit: Commando, run: bool) -> bool:
	return not is_wrecked and super(unit, run)


func _on_navmesh(point: Vector3) -> Vector3:
	# En route, la navigation du pont est restée au point de départ.
	return point if is_under_way() else super(point)


## Sans place demandée : dans la passerelle dont la porte est la plus
## proche, tant qu'il y reste une place.
func seat(unit: Commando, index: int = -1) -> bool:
	if index < 0:
		var order := HOVER_SEAT_ORDER if nearest_side(unit.global_position) > 0.0 else PORT_SEAT_ORDER
		for candidate in order:
			if seats[candidate] == null:
				index = candidate
				break
	if not super(unit, index):
		return false
	drop_walker(unit)
	return true


## Bord de la place `index` : celui de sa passerelle ou de son poste.
static func seat_side(index: int) -> float:
	return -1.0 if index == 3 or index == 4 or index == 6 or index == 8 else 1.0


func dismount(unit: Commando) -> bool:
	var index := seat_of(unit)
	if index < 0:
		return false
	seats[index] = null
	if index == GUNNER_SEAT:
		set_gun_firing(false)
	unit.riding = null
	unit.process_mode = Node.PROCESS_MODE_INHERIT
	for part in _parts:
		unit.remove_collision_exception_with(part)
	# Par la porte de son bord ; sur place depuis un poste du pont.
	var out := _seat_point(index)
	if index != GUNNER_SEAT and not POST_SEATS.has(index):
		out = door_point(seat_side(index)) + global_basis.z * (index - 2.5) * 0.8
	unit.global_position = _on_navmesh(out)
	unit.velocity = Vector3.ZERO
	# En route : il devient un piéton du pont.
	adopt_walker(unit)
	_show_bridges()
	return true


func _physics_process(delta: float) -> void:
	if not Engine.is_editor_hint():
		_walk_cargo(delta)
	super(delta)
	if Engine.is_editor_hint():
		return
	if not is_driving and _settling:
		_settle(delta)
	_carry_crew()
	_show_bridges()
	_update_effects()
	_update_fires(delta)
	_watch_objectives(delta)


# --- Marche ---------------------------------------------------------------------

func _top_speed() -> float:
	var speed := SLOW_SPEED if slow_mode else HOVER_SPEED
	if skirt_torn():
		speed = minf(speed, HOVER_SPEED * TORN_SPEED)
	if fans_out[0] or fans_out[1]:
		speed = minf(speed, HOVER_SPEED * ONE_FAN_SPEED)
	return speed * SeaWeather.speed_factor(get_tree())


func _turn_rate() -> float:
	return HOVER_TURN


## Emprise, rampe relevée : jupe, hélices et gouvernails.
func footprint() -> AABB:
	return AABB(Vector3(-17.0, 0.3, -37.4), Vector3(34.0, 26.0, 81.2))


func nav_radius() -> float:
	return 17.0


func half_extent() -> Vector2:
	return Vector2(HovercraftModel.HALF_BEAM, HovercraftModel.HALF_LENGTH)


func vehicle_label() -> String:
	return "Aéroglisseur"


func _headlight_mounts() -> Array[Vector3]:
	return [Vector3(-10.0, HovercraftModel.DECK + 2.2, -19.4), Vector3(10.0, HovercraftModel.DECK + 2.2, -19.4)]


## Vrai si la rampe est abaissée (on monte et on descend à pied).
func ramp_down() -> bool:
	return _craft().ramp_angle <= 0.01


## Vrai si la rampe est relevée.
func ramp_up() -> bool:
	return _craft().ramp_angle >= HovercraftModel.RAMP_UP - 0.02


## Vrai si un opérateur, un ennemi ou un véhicule est sur la rampe.
func ramp_occupied() -> bool:
	for group: StringName in [Sabre.GROUP, &"commandos", Enemy.ALL_GROUP]:
		for node in get_tree().get_nodes_in_group(group):
			var thing := node as Node3D
			if thing == null or thing == self:
				continue
			if thing is Commando and (thing as Commando).riding != null:
				continue
			var local := to_local(thing.global_position)
			if -local.z > HovercraftModel.RAMP_HINGE - 0.5 and -local.z < HovercraftModel.RAMP_TIP + 1.0 and absf(local.x) < HovercraftModel.RAMP_HALF + 0.8 and local.y < HovercraftModel.DECK + 1.0:
				return true
	return false


func drive_problem() -> String:
	var problem := super()
	if problem == "" and fans_out[0] and fans_out[1]:
		return "hélices détruites"
	if problem == "" and skirt_torn() and not on_water():
		return "jupe crevée : échoué"
	if problem == "" and not is_driving and not ramp_up() and ramp_occupied():
		return "quelqu'un sur la rampe"
	return problem


## Route jusqu'à `target`, sur terre comme sur l'eau : droit au but, ou en
## contournant les obstacles (`CraftRoute`).
func _set_path(target: Vector3) -> String:
	target.y = global_position.y
	if global_position.distance_to(target) < 2.0:
		return "trop près"
	if too_steep(target):
		return TOO_STEEP
	var exclude := _route_exclusions()
	_relief = _relief_rids()
	exclude.append_array(_relief)
	var free := func(point: Vector3) -> bool:
		return on_map(point) and CraftRoute.disc_clear(self, point, ROUTE_RADIUS, 0.4, 12.0, exclude) and not too_steep(point)
	var route := CraftRoute.find(global_position, target, ROUTE_STEP, free)
	# Pas de route à sa taille (point serré contre un obstacle) : droit
	# dessus, il s'arrêtera devant.
	if route.size() < 2:
		# Point perché (replat d'une falaise) : il n'y montera pas.
		if ground_at(target) - _rest_y > MAX_GRADE * GRADE_REACH:
			return TOO_STEEP
		route = PackedVector3Array([global_position, target])
	_path = route
	_path_index = 1
	_blocked_left = BLOCK_GIVE_UP
	_stuck_left = STUCK_GIVE_UP
	_reverse_left = 0.0
	_maneuvers = 0
	return ""


## Corps à ignorer en cherchant la route : les siens et ceux de ce qui est à
## bord (la cargaison n'est prise en charge qu'au départ).
func _route_exclusions() -> Array[RID]:
	var rids := body_rids()
	for group: StringName in [Sabre.GROUP, Tiltrotor.GROUP]:
		for node in get_tree().get_nodes_in_group(group):
			var thing := node as Node3D
			if thing == null or thing == self or not is_aboard(thing.global_position):
				continue
			if thing is CollisionObject3D:
				rids.append((thing as CollisionObject3D).get_rid())
			for child in thing.find_children("*", "CollisionObject3D", true, false):
				rids.append((child as CollisionObject3D).get_rid())
	return rids


## Au départ : rampe relevée, hélices lancées, jupe gonflée, cargaison
## prise en charge.
func _begin_driving() -> void:
	if is_driving:
		return
	super()
	if not _settling and _lift <= 0.0:
		_rest_y = global_position.y
	_settling = false
	_backing = false
	_take_cargo()
	_craft().running = true
	_move_ramp(HovercraftModel.RAMP_UP)


## Fin de course : il glisse sur son élan, se dégonfle, puis rabaisse sa
## rampe (`_settle`) ; la cargaison n'est rendue qu'une fois posé.
func stop_driving() -> void:
	if not is_driving:
		return
	super()
	_settling = true
	_craft().throttle = 0.0
	_craft().rudder = 0.0
	_show_bridges()


## Vrai tant qu'il finit sa course (élan, dégonflage).
func is_settling() -> bool:
	return _settling


func _settle(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, HOVER_BRAKE * 1.5 * delta)
	if _velocity.length() > 0.05 or absf(_speed) > 0.05:
		_slide(0.0, delta)
	if absf(_speed) < 0.3:
		_set_lift(_lift - delta / LIFT_TIME)
	_carry_cargo()
	if _lift <= 0.0 and absf(_speed) < 0.05:
		_settling = false
		_speed = 0.0
		_velocity = Vector3.ZERO
		_craft().running = false
		_release_cargo()
		if sail_objective != &"" and on_water() and not is_wrecked:
			EventBus.objective_completed.emit(sail_objective)
			sail_objective = &""
		if ramp_wanted_down:
			_move_ramp(0.0)
		else:
			EventBus.navigation_obstacle_moved.emit()


func _set_lift(value: float) -> void:
	_lift = clampf(value, 0.0, 1.0)
	_craft().lift = _lift
	global_position.y = _rest_y + _lift * LIFT_HEIGHT


## Un pas : virage de `step` rad, puis avance le long d'une route qui
## rattrape le cap peu à peu (il chasse). Renvoie faux contre un obstacle.
func _slide(step: float, delta: float) -> bool:
	var frame := global_transform.rotated_local(Vector3.UP, step)
	_velocity = _velocity.lerp(-frame.basis.z * _speed, 1.0 - exp(-HOVER_GRIP * delta))
	_velocity.y = 0.0
	frame.origin += _velocity * delta
	var steep := _velocity.length() > 0.2 and too_steep(frame.origin + _velocity.normalized() * GROUND_PROBE.x)
	if steep or VehicleClearance.hits(self, frame, footprint(), _own_rids()):
		if steep and driver():
			driver().flash_message(TOO_STEEP)
		_velocity = Vector3.ZERO
		_speed = 0.0
		return false
	# Il épouse le relief (plage en pente, dune), à plat.
	_rest_y = move_toward(_rest_y, terrain_height(frame), CLIMB_RATE * delta)
	frame.origin.y = _rest_y + _lift * LIFT_HEIGHT
	global_transform = frame
	return true


# --- Relief ----------------------------------------------------------------------

## Corps du relief franchissable (`Dune`, `Hill`) : ni obstacles ni murs
## pour lui.
func _relief_rids() -> Array[RID]:
	var rids: Array[RID] = []
	for node in get_tree().get_nodes_in_group(Dune.GROUP):
		var body := node as CollisionObject3D
		if body:
			rids.append(body.get_rid())
	return rids


## Hauteur du sol (m) à la verticale de `point` (monde), hors de l'engin et
## de sa cargaison ; 0 si rien n'est touché.
func ground_at(point: Vector3) -> float:
	var from := Vector3(point.x, 60.0, point.z)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 80.0, 1, _carried_rids())
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return (hit["position"] as Vector3).y if not hit.is_empty() else 0.0


## Vrai s'il y a du sol ou de l'eau sous `point` : la route ne sort pas de
## la carte pour contourner un obstacle.
func on_map(point: Vector3) -> bool:
	var from := Vector3(point.x, 60.0, point.z)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 80.0, 0b1000001, _carried_rids())
	query.collide_with_areas = true
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Hauteur à laquelle il se pose en `frame` : le sol sous son milieu, pour
## moitié, et sous son avant, son arrière et ses flancs.
func terrain_height(frame: Transform3D) -> float:
	var forward := -frame.basis.z
	var right := frame.basis.x
	var around := 0.0
	for offset: Vector3 in [forward * GROUND_PROBE.x, -forward * GROUND_PROBE.x, right * GROUND_PROBE.y, -right * GROUND_PROBE.y]:
		around += ground_at(frame.origin + offset)
	return ground_at(frame.origin) * 0.5 + around * 0.125


## Vrai si le sol monte ou descend trop vite autour de `point` (monde) :
## falaise, talus raide.
func too_steep(point: Vector3) -> bool:
	var here := ground_at(point)
	for offset: Vector3 in [Vector3(GRADE_REACH, 0, 0), Vector3(-GRADE_REACH, 0, 0), Vector3(0, 0, GRADE_REACH), Vector3(0, 0, -GRADE_REACH)]:
		if absf(ground_at(point + offset) - here) > MAX_GRADE * GRADE_REACH:
			return true
	return false


## Raison pour laquelle on ne peut pas manœuvrer la rampe à la main (vide :
## c'est possible).
func ramp_problem() -> String:
	if is_wrecked:
		return "épave"
	if is_driving or _settling:
		return "en route"
	if ramp_wanted_down and ramp_occupied():
		return "quelqu'un sur la rampe"
	return ""


## Rampe abaissée (`down`) ou gardée relevée à l'arrêt, depuis le menu de
## bord. Elle se relève toujours au départ.
func set_ramp(down: bool) -> bool:
	if ramp_problem() != "":
		return false
	ramp_wanted_down = down
	_move_ramp(0.0 if down else HovercraftModel.RAMP_UP)
	return true


## Manœuvre la rampe ; abaissée, elle redevient un sol ; dans les deux cas
## la carte refait sa navigation.
func _move_ramp(angle: float) -> void:
	if _bow_tween:
		_bow_tween.kill()
	_ramp_body.collision_layer = 0
	_remove_swim_link()
	_bow_tween = create_tween()
	_bow_tween.tween_property(model, "ramp_angle", angle, RAMP_TIME * absf(_craft().ramp_angle - angle) / HovercraftModel.RAMP_UP)
	if angle <= 0.0:
		_bow_tween.tween_callback(func() -> void:
			_ramp_body.collision_layer = LAYER_FLOOR
			_update_swim_link()
			EventBus.navigation_obstacle_moved.emit())
	elif not is_driving:
		_bow_tween.tween_callback(func() -> void: EventBus.navigation_obstacle_moved.emit())


## Passage de la rampe à l'eau : posé à l'arrêt en mer, rampe baissée.
func _update_swim_link() -> void:
	_remove_swim_link()
	if not is_inside_tree() or is_driving or _settling or not ramp_down() or not on_water():
		return
	var top := HovercraftModel.RAMP_HINGE + (HovercraftModel.RAMP_TIP - HovercraftModel.RAMP_HINGE) * SWIM_LINK_ALONG
	swim_link = TraversalLink.new()
	swim_link.name = "SwimLink"
	swim_link.kind = TraversalLink.Kind.LADDER
	swim_link.face_distance = 0.6
	swim_link.start_position = HovercraftModel.at(HovercraftModel.RAMP_TIP + SWIM_LINK_REACH, 0.0, 0.2)
	swim_link.end_position = HovercraftModel.at(top, 0.0, lerpf(HovercraftModel.DECK, HovercraftModel.RAMP_TIP_HEIGHT, SWIM_LINK_ALONG))
	add_child(swim_link)


func _remove_swim_link() -> void:
	if swim_link and is_instance_valid(swim_link):
		swim_link.queue_free()
	swim_link = null


## Point d'appontage (monde) : milieu de l'hélipont.
func pad_spot() -> Vector3:
	return to_global(HovercraftModel.at(PAD_SPOT, 0.0, HovercraftModel.PAD))


## Vrai si `point` (monde) est sur l'hélipont ou au-dessus.
func over_pad(point: Vector3) -> bool:
	var local := to_local(point)
	return local.y > HovercraftModel.PAD - 1.0 and -local.z < HovercraftModel.PAD_FRONT and -local.z > HovercraftModel.PAD_BACK \
			and absf(local.x) < HovercraftModel.PAD_HALF


## Aéroglisseur dont l'hélipont est sous `point` (monde), ou null.
static func with_pad_under(tree: SceneTree, point: Vector3) -> Hovercraft:
	for node in tree.get_nodes_in_group(Sabre.GROUP):
		var craft := node as Hovercraft
		if craft and not craft.is_wrecked and craft.over_pad(point):
			return craft
	return null


## Vrai si `point` (monde) est à bord : au-dessus du pont, dans le contour.
func is_aboard(point: Vector3) -> bool:
	var local := to_local(point)
	return local.y > HovercraftModel.DECK - 1.0 and HovercraftModel.inside(-local.z, local.x, 1.0)


## Tout ce qui est à bord et n'est pas à une place du véhicule. Les
## piétons restent actifs (`Commando.deck_of`, `Enemy.carried_by`) : ils ne
## se déplacent plus d'eux-mêmes, mais voient, tirent et encaissent.
func _take_cargo() -> void:
	_cargo.clear()
	_last_yaw = global_rotation.y
	var tree := get_tree()
	for group: StringName in [Sabre.GROUP, Tiltrotor.GROUP, &"commandos", Enemy.ALL_GROUP]:
		for node in tree.get_nodes_in_group(group):
			var thing := node as Node3D
			if thing == null or thing == self or not is_aboard(thing.global_position):
				continue
			if _cargo_entry(thing) >= 0:
				continue
			if thing is Commando and (thing as Commando).riding != null:
				continue
			_add_cargo(thing)


func _add_cargo(thing: Node3D) -> void:
	var walker := thing is CharacterBody3D
	if walker:
		if thing.has_method(&"stop"):
			thing.call(&"stop")
		if thing is Commando:
			(thing as Commando).deck_of = self
		elif thing is Enemy:
			(thing as Enemy).carried_by = self
		(thing as CharacterBody3D).velocity = Vector3.ZERO
		var soldier := thing.get_node_or_null(^"SoldierModel") as SoldierModel
		if soldier:
			soldier.motion_frame = self
	_cargo.append({"node": thing, "offset": global_transform.affine_inverse() * thing.global_transform, "frozen": walker})


## Les véhicules et aéronefs suivent tout entiers ; un piéton ne suit qu'en
## position, et tourne avec l'engin (il garde son propre cap).
func _carry_cargo() -> void:
	var turned := wrapf(global_rotation.y - _last_yaw, -PI, PI)
	_last_yaw = global_rotation.y
	for entry in _cargo:
		var thing := entry["node"] as Node3D
		if not is_instance_valid(thing):
			continue
		if entry["frozen"]:
			thing.global_position = to_global((entry["offset"] as Transform3D).origin)
			thing.global_rotation.y += turned
			continue
		thing.global_transform = global_transform * (entry["offset"] as Transform3D)
		if thing is Sabre:
			(thing as Sabre)._carry_crew()


func _release_cargo() -> void:
	_walks.clear()
	for entry in _cargo:
		_free_walker(entry["node"] as Node3D)
	_cargo.clear()


func _free_walker(thing: Node3D) -> void:
	if not is_instance_valid(thing):
		return
	if thing is Commando and (thing as Commando).deck_of == self:
		(thing as Commando).deck_of = null
	elif thing is Enemy and (thing as Enemy).carried_by == self:
		(thing as Enemy).carried_by = null
	var soldier := thing.get_node_or_null(^"SoldierModel") as SoldierModel
	if soldier and soldier.motion_frame == self:
		soldier.motion_frame = null


# --- Piétons en route -----------------------------------------------------------

## Aéroglisseur en marche qui emporte `unit` à pied sur son pont, ou null.
static func carrying_walker(unit: Commando) -> Hovercraft:
	if unit == null or not is_instance_valid(unit.deck_of) or unit.riding != null:
		return null
	return unit.deck_of if unit.deck_of.is_under_way() else null


## Aéroglisseur en marche qui emporte `thing` (véhicule, aéronef), ou null.
static func moving_under(thing: Node3D) -> Hovercraft:
	if thing == null or not thing.is_inside_tree():
		return null
	for node in thing.get_tree().get_nodes_in_group(Sabre.GROUP):
		var craft := node as Hovercraft
		if craft and craft != thing and craft.is_under_way() and craft._cargo_entry(thing) >= 0:
			return craft
	return null


## Vrai en route (trajet ou arrêt en cours).
func is_under_way() -> bool:
	return is_driving or _settling


func _cargo_entry(thing: Node3D) -> int:
	for index in _cargo.size():
		if _cargo[index]["node"] == thing:
			return index
	return -1


func _level_of(local: Vector3) -> bool:
	return local.y > (HovercraftModel.DECK + HovercraftModel.PAD) * 0.5


## Bouts d'un escalier (repère du véhicule) : pied sur le pont, tête sur
## l'hélipont, côté `side`.
static func stair_ends(side: float) -> Array[Vector3]:
	var t := (HovercraftModel.STAIR_IN + HovercraftModel.STAIR_OUT) * 0.5 * side
	return [HovercraftModel.at(HovercraftModel.STAIR_FOOT + DECK_MARGIN + 0.5, t, HovercraftModel.DECK),
		HovercraftModel.at(HovercraftModel.STAIR_HEAD - DECK_MARGIN - 0.5, t, HovercraftModel.PAD)]


## Point libre du niveau le plus proche de `point` (repère du véhicule), ou
## INF à plus de 3 m.
func _free_near(point: Vector3, on_pad: bool) -> Vector3:
	if deck_free(point, on_pad):
		return point
	for ring in range(1, 7):
		for k in 12:
			var angle := TAU * k / 12.0
			var spot := point + Vector3(cos(angle), 0.0, sin(angle)) * ring * 0.5
			if deck_free(spot, on_pad):
				return spot
	return Vector3.INF


## Route sur le pont de `from` à `to` (repère du véhicule), par un escalier
## si les niveaux diffèrent ; vide s'il n'y en a pas.
func deck_route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var start_pad := _level_of(from)
	var goal_pad := _level_of(to)
	to.y = HovercraftModel.PAD if goal_pad else HovercraftModel.DECK
	to = _free_near(to, goal_pad)
	if to == Vector3.INF:
		return PackedVector3Array()
	if start_pad == goal_pad:
		return CraftRoute.find(from, to, DECK_STEP, func(point: Vector3) -> bool: return deck_free(point, start_pad))
	var best := PackedVector3Array()
	var best_length := INF
	for side: float in [1.0, -1.0]:
		var ends := stair_ends(side)
		var near: Vector3 = ends[1] if start_pad else ends[0]
		var far: Vector3 = ends[0] if start_pad else ends[1]
		var first := CraftRoute.find(from, near, DECK_STEP, func(point: Vector3) -> bool: return deck_free(point, start_pad))
		var last := CraftRoute.find(far, to, DECK_STEP, func(point: Vector3) -> bool: return deck_free(point, goal_pad))
		if first.size() < 2 or last.size() < 2:
			continue
		var route := first.duplicate()
		route.append_array(last)
		var length := 0.0
		for i in range(1, route.size()):
			length += route[i].distance_to(route[i - 1])
		if length < best_length:
			best_length = length
			best = route
	return best


## `unit`, emporté à pied, marche jusqu'à `target` (monde) sur le pont
## pendant le trajet : il contourne roufs, véhicules et aéronefs, et prend
## un escalier pour changer de niveau (pont, hélipont). `then` est appelé
## à l'arrivée. Renvoie faux si c'est impossible.
func walk_on_deck(unit: Commando, target: Vector3, run: bool, then: Callable = Callable()) -> bool:
	var index := _cargo_entry(unit)
	if index < 0:
		return false
	var from := (_cargo[index]["offset"] as Transform3D).origin
	var to := to_local(target)
	if to.y < HovercraftModel.DECK - 1.0 or not HovercraftModel.inside(-to.z, to.x, 1.0):
		unit.flash_message("En route : on reste à bord")
		return false
	var route := deck_route(from, to)
	if route.size() < 2:
		unit.flash_message("Pas de passage sur le pont")
		return false
	_walks[unit] = {"path": route, "index": 1, "speed": DECK_RUN if run else DECK_WALK, "then": then}
	return true


## Allure de `unit` sur le pont (m/s) : nulle à l'arrêt.
func deck_speed(unit: Commando) -> float:
	return float(_walks[unit]["speed"]) if _walks.has(unit) else 0.0


## Vrai si `unit` est au pavois (ou au bord de l'hélipont), à moins de
## `RAIL_REACH` m du bord : debout, il tire par-dessus et s'expose.
func at_rail(unit: Node3D) -> bool:
	var local := to_local(unit.global_position)
	if _level_of(local):
		return absf(local.x) > HovercraftModel.PAD_HALF - RAIL_REACH or -local.z < HovercraftModel.PAD_BACK + RAIL_REACH
	return not HovercraftModel.inside(-local.z, local.x, 3.4 + RAIL_REACH)


## Part de la précision qui reste à un tireur du pont : entière à l'arrêt,
## réduite avec la vitesse.
func steadiness() -> float:
	return 1.0 - DECK_SWAY * clampf(_velocity.length() / HOVER_SPEED, 0.0, 1.0)


## En route, `unit` (à pied sur le pont) va monter dans `vehicle` : la
## passerelle de l'engin, ou un véhicule arrimé.
func board_from_deck(unit: Commando, vehicle: Sabre, run: bool) -> bool:
	if _cargo_entry(unit) < 0 or (vehicle != self and _cargo_entry(vehicle) < 0) or vehicle._free_seat() < 0:
		return false
	var door := vehicle.boarding_point(unit.global_position)
	return walk_on_deck(unit, door, run, func() -> void:
		if is_instance_valid(vehicle) and vehicle.seat(unit):
			drop_walker(unit))


## `unit` n'est plus un piéton du pont (il a pris une place).
func drop_walker(unit: Commando) -> void:
	var index := _cargo_entry(unit)
	if index < 0:
		return
	_walks.erase(unit)
	_free_walker(unit)
	_cargo.remove_at(index)


## `unit`, descendu en route d'une place ou d'un véhicule arrimé, devient
## un piéton du pont.
func adopt_walker(unit: Commando) -> void:
	if _cargo_entry(unit) >= 0 or not is_under_way():
		return
	var local := to_local(unit.global_position)
	var on_pad := _level_of(local)
	local.y = HovercraftModel.PAD if on_pad else HovercraftModel.DECK
	var spot := _free_near(local, on_pad)
	unit.global_position = to_global(spot if spot != Vector3.INF else local)
	unit.velocity = Vector3.ZERO
	_add_cargo(unit)


## Vrai si un piéton tient en `point` (repère du véhicule), sur l'hélipont
## (`on_pad`) ou sur le pont : dans le contour, hors des roufs, des
## escaliers, des tourelles, de la plage arrière, des véhicules et des
## aéronefs emportés.
func deck_free(point: Vector3, on_pad: bool) -> bool:
	var s := -point.z
	var t := point.x
	if on_pad:
		if s > HovercraftModel.PAD_FRONT - DECK_MARGIN or s < HovercraftModel.PAD_BACK or absf(t) > HovercraftModel.PAD_HALF - DECK_MARGIN:
			return false
	else:
		if not HovercraftModel.inside(s, t, 3.4) or s < HovercraftModel.PAD_BACK - 2.0:
			return false
		var across := absf(t)
		if across > HovercraftModel.HOUSE_IN - DECK_MARGIN and across < HovercraftModel.HOUSE_OUT + DECK_MARGIN \
				and s > HovercraftModel.PAD_BACK - DECK_MARGIN and s < 22.1 + DECK_MARGIN:
			return false
		if across > HovercraftModel.STAIR_IN - DECK_MARGIN and across < HovercraftModel.STAIR_OUT and s > HovercraftModel.STAIR_HEAD - DECK_MARGIN and s < HovercraftModel.STAIR_FOOT + DECK_MARGIN:
			return false
		if Vector2(s - HovercraftModel.TURRET.x, across - HovercraftModel.TURRET.y).length() < 1.2 + DECK_MARGIN:
			return false
		if across < 1.2 + DECK_MARGIN and s > HovercraftModel.PAD_FRONT - DECK_MARGIN and s < 2.6 + DECK_MARGIN:
			return false
	for entry in _cargo:
		var thing := entry["node"] as Node3D
		var frame := entry["offset"] as Transform3D
		if absf(frame.origin.y - point.y) > 2.0:
			continue
		var local := frame.affine_inverse() * point
		if thing is Sabre:
			var half := (thing as Sabre).half_extent()
			if absf(local.x) < half.x + DECK_MARGIN and absf(local.z) < half.y + DECK_MARGIN:
				return false
		elif thing is Tiltrotor and Vector2(local.x, local.z).length() < 4.5:
			return false
	return true


## Fait avancer les piétons en marche sur le pont (dans le repère du
## véhicule ; `_carry_cargo` les replace dans le monde).
func _walk_cargo(delta: float) -> void:
	for key: Variant in _walks.keys():
		var unit := key as Commando
		var index := _cargo_entry(unit) if is_instance_valid(unit) else -1
		if index < 0 or unit.is_dead:
			_walks.erase(key)
			continue
		var walk: Dictionary = _walks[key]
		var path: PackedVector3Array = walk["path"]
		var frame := _cargo[index]["offset"] as Transform3D
		var left := float(walk["speed"]) * delta
		while left > 0.0 and int(walk["index"]) < path.size():
			var goal := path[int(walk["index"])]
			var gap := goal - frame.origin
			if gap.length() <= left:
				frame.origin = goal
				left -= gap.length()
				walk["index"] = int(walk["index"]) + 1
			else:
				frame.origin += gap.normalized() * left
				if Vector2(gap.x, gap.z).length() > 0.05:
					unit.global_rotation.y = global_rotation.y + atan2(-gap.x, -gap.z)
				left = 0.0
		_cargo[index]["offset"] = frame
		if int(walk["index"]) >= path.size():
			_walks.erase(unit)
			var then: Callable = walk.get("then", Callable())
			if then.is_valid():
				then.call()


## Vrai si `unit` marche sur le pont en route.
func is_walking_on_deck(unit: Commando) -> bool:
	return _walks.has(unit)


## Corps à ignorer en avançant : les siens et ceux de sa cargaison.
func _own_rids() -> Array[RID]:
	var rids := _carried_rids()
	rids.append_array(_relief)
	return rids


## Ses corps et ceux de sa cargaison.
func _carried_rids() -> Array[RID]:
	var rids := body_rids()
	for entry in _cargo:
		var thing := entry["node"] as Node3D
		if not is_instance_valid(thing):
			continue
		if thing is CollisionObject3D:
			rids.append((thing as CollisionObject3D).get_rid())
		for child in thing.find_children("*", "CollisionObject3D", true, false):
			rids.append((child as CollisionObject3D).get_rid())
	return rids


## Un pas : rampe relevée et jupe gonflée d'abord ; puis il vire vers le
## point et prend de la vitesse lentement, pivote sur place si le point est
## de côté, recule s'il est tout près derrière ; il freine de loin et ne
## passe pas à travers un obstacle.
func _drive(delta: float) -> void:
	if driver() == null or driver().is_dead:
		stop_driving()
		return
	_noise_left -= delta
	if _noise_left <= 0.0:
		_noise_left = NOISE_INTERVAL
		EventBus.noise_emitted.emit(global_position, noise_radius(), &"distraction")
	if _path_index >= _path.size():
		stop_driving()
		return
	if (fans_out[0] and fans_out[1]) or (skirt_torn() and not on_water()):
		_announce("Hélices détruites" if fans_out[0] and fans_out[1] else "Jupe crevée : échoué")
		stop_driving()
		return
	var full := TORN_LIFT if skirt_torn() else 1.0
	_set_lift(minf(_lift + delta / LIFT_TIME, full) if _lift <= full else _lift - delta / LIFT_TIME)
	if _craft().ramp_angle < HovercraftModel.RAMP_UP - 0.02 or _lift < full:
		_carry_cargo()
		return
	var to_next := _path[_path_index] - global_position
	to_next.y = 0.0
	var last := _path_index == _path.size() - 1
	if to_next.length() <= (WAYPOINT_REACH + 1.5 if last else BEND_REACH):
		_path_index += 1
		_backing = false
		if _path_index >= _path.size() and not _next_waypoint():
			stop_driving()
		_carry_cargo()
		return
	var heading := to_next.normalized()
	var turn := (-global_basis.z).signed_angle_to(heading, Vector3.UP)
	var remaining := _remaining()
	# Marche arrière : point tout proche derrière (tenue tant qu'il reste
	# dans le dos).
	if not _backing and absf(turn) > BACK_ANGLE and remaining <= BACK_RANGE:
		_backing = true
	elif _backing and absf(turn) < PI * 0.5:
		_backing = false
	if _backing:
		turn = global_basis.z.signed_angle_to(heading, Vector3.UP)
	var goal := 0.0
	if absf(turn) <= PIVOT_ANGLE:
		goal = _top_speed() * lerpf(1.0, 0.35, absf(turn) / PIVOT_ANGLE)
	if _night and not headlights:
		goal *= NIGHT_DARK_SHARE
	if _backing:
		goal = minf(goal, BACK_SPEED)
	# Arrêt long : il freine de loin, sur la distance qu'il lui faut.
	if last and waypoints.is_empty():
		goal = minf(goal, sqrt(2.0 * HOVER_BRAKE * BRAKE_MARGIN * maxf(remaining - WAYPOINT_REACH - 1.5, 0.0)) + 0.3)
	if _backing:
		goal = -goal
	_speed = move_toward(_speed, goal, (HOVER_ACCEL if absf(goal) > absf(_speed) else HOVER_BRAKE) * delta)
	var step := clampf(turn, -_turn_rate() * delta, _turn_rate() * delta)
	# Une hélice perdue : la poussée de l'autre le fait tourner vers le côté
	# mort ; il ne vire plus de l'autre bord et tourne en rond.
	if fans_out[0] != fans_out[1]:
		var dead := 1.0 if fans_out[0] else -1.0
		if step * dead > 0.0:
			step = 0.0
		if absf(turn) > 0.05 and step == 0.0:
			step = -dead * _turn_rate() * 0.5 * delta
	_craft().throttle = clampf(maxf(absf(goal), absf(_speed)) / HOVER_SPEED, 0.0, 1.0) if absf(turn) <= PIVOT_ANGLE else 0.6
	_craft().rudder = lerpf(_craft().rudder, clampf(turn * 1.5, -1.0, 1.0) * HovercraftModel.RUDDER_MAX * (-1.0 if _backing else 1.0), minf(1.0, delta * 3.0))
	if not _slide(step, delta):
		_stuck_left -= delta
		if _stuck_left <= 0.0:
			driver().flash_message("Passage bloqué")
			stop_driving()
		_carry_cargo()
		return
	_stuck_left = STUCK_GIVE_UP
	_carry_crew()
	_carry_cargo()


## Rayon (m) du bruit en marche : très bruyant, moins au régime lent.
func noise_radius() -> float:
	return SLOW_NOISE if slow_mode else LOUD_NOISE


## Régime lent (`slow`) : il se traîne mais s'entend de bien moins loin.
func set_slow(slow: bool) -> bool:
	if is_wrecked:
		return false
	slow_mode = slow
	_announce("Régime lent : %d m/s, entendu à %d m" % [int(SLOW_SPEED), int(SLOW_NOISE)] if slow else "Plein régime : entendu à %d m" % int(LOUD_NOISE))
	return true


# --- Feux et objectifs ----------------------------------------------------------

## Feux de navigation et balisage de l'hélipont : la nuit, phares allumés
## (tous feux éteints sinon).
func _update_lights() -> void:
	var lit := _night and headlights and not is_wrecked
	_craft().lights_on = lit
	_craft().pad_lit = lit


func _on_night_changed(night: bool) -> void:
	super(night)
	_update_lights()


func set_headlights(on: bool, announce: bool = true) -> bool:
	var done := super(on, announce)
	_update_lights()
	return done


## Suivi des objectifs de carte, deux fois par seconde.
func _watch_objectives(delta: float) -> void:
	_watch_left -= delta
	if _watch_left > 0.0:
		return
	_watch_left = 0.5
	if not _away_watched:
		_away_watched = true
		if away_objective != &"" or ends_mission:
			if away_after == &"":
				_away_from = global_position
			else:
				EventBus.objective_completed.connect(_on_away_objective)
	if helm_objective != &"" and seats[HELM_SEAT] != null:
		EventBus.objective_completed.emit(helm_objective)
		helm_objective = &""
	if is_driving or _settling:
		return
	_check_away()
	for node in get_tree().get_nodes_in_group(Sabre.GROUP):
		var vehicle := node as Sabre
		if vehicle == null or vehicle == self:
			continue
		var key := vehicle.get_instance_id()
		if is_aboard(vehicle.global_position):
			_was_aboard[key] = true
		elif unload_objective != &"" and _was_aboard.has(key) and not vehicle.is_driving \
				and absf(to_local(vehicle.global_position).z) > HovercraftModel.RAMP_TIP:
			EventBus.objective_completed.emit(unload_objective)
			unload_objective = &""
	for node in get_tree().get_nodes_in_group(Tiltrotor.GROUP):
		var aircraft := node as Tiltrotor
		if aircraft == null:
			continue
		var key := aircraft.get_instance_id()
		if aircraft.is_in_air() and not over_pad(aircraft.global_position):
			_was_away[key] = true
		elif pad_objective != &"" and _was_away.has(key) and not aircraft.is_in_air() and over_pad(aircraft.global_position):
			EventBus.objective_completed.emit(pad_objective)
			pad_objective = &""


func _on_away_objective(id: StringName) -> void:
	if id == away_after and _away_from == Vector3.INF:
		_away_from = global_position


## Vrai si tous les opérateurs vivants (au moins un) sont à bord.
func team_aboard() -> bool:
	var alive := 0
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		if not is_aboard(unit.global_position):
			return false
		alive += 1
	return alive > 0


## Reparti : à l'arrêt en mer, assez loin, toute l'équipe à bord.
func _check_away() -> void:
	if _away_done or _away_from == Vector3.INF or is_wrecked or not on_water():
		return
	if global_position.distance_to(_away_from) < AWAY_DISTANCE or not team_aboard():
		return
	_away_done = true
	if away_objective != &"":
		EventBus.objective_completed.emit(away_objective)
	if ends_mission:
		EventBus.mission_ended.emit(true, "RÉUSSITE — équipe repartie en mer")


# --- Embruns, sable, sillage ----------------------------------------------------

func _puffs(amount: int, life: float, size: float, color: Color) -> CPUParticles3D:
	var puffs := CPUParticles3D.new()
	puffs.amount = amount
	puffs.lifetime = life
	puffs.local_coords = false
	puffs.emitting = false
	puffs.scale_amount_min = 0.6
	puffs.scale_amount_max = 1.6
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 2.0
	ball.radial_segments = 6
	ball.rings = 3
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 1.0
	# Après la nappe d'eau, transparente elle aussi.
	material.render_priority = 1
	ball.material = material
	puffs.mesh = ball
	puffs.color = color
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.75))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	puffs.color_ramp = fade
	add_child(puffs)
	return puffs


## Embruns ou sable chassés tout autour de la jupe, sillage derrière en mer,
## souffle des hélices.
func _build_effects() -> void:
	_spray = _puffs(420, 1.3, 0.4, SPRAY_COLOR)
	_spray.name = "Spray"
	var rim := HovercraftModel.outline(-0.4, 96)
	var out := HovercraftModel.normals(rim)
	var points := PackedVector3Array()
	var directions := PackedVector3Array()
	for i in rim.size():
		points.append(HovercraftModel.at(rim[i].x, rim[i].y, 0.5))
		directions.append((HovercraftModel.at(out[i].x, out[i].y, 0.0) + Vector3.UP * 0.35).normalized())
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS
	_spray.emission_points = points
	_spray.emission_normals = directions
	_spray.spread = 12.0
	_spray.initial_velocity_min = 3.0
	_spray.initial_velocity_max = 7.0
	_spray.gravity = Vector3(0, -3.0, 0)
	_wake = _puffs(120, 5.0, 0.9, SPRAY_COLOR)
	_wake.name = "Wake"
	_wake.position = HovercraftModel.at(-HovercraftModel.HALF_LENGTH, 0.0, 0.25)
	_wake.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_wake.emission_box_extents = Vector3(HovercraftModel.HALF_BEAM - 2.0, 0.05, 1.0)
	_wake.gravity = Vector3.ZERO
	_wake.initial_velocity_min = 0.0
	_wake.initial_velocity_max = 0.4
	_wake.scale_amount_min = 1.0
	_wake.scale_amount_max = 2.6
	for side: float in [1.0, -1.0]:
		var wash := _puffs(50, 0.8, 0.45, Color(0.85, 0.87, 0.9, 0.22))
		wash.name = "WashR" if side > 0.0 else "WashL"
		wash.position = HovercraftModel.at(HovercraftModel.FAN_AT - 5.0, HovercraftModel.FAN_SIDE * side, HovercraftModel.FAN_HEIGHT)
		wash.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		wash.emission_sphere_radius = 3.5
		wash.direction = Vector3(0, -0.1, 1)
		wash.spread = 14.0
		wash.initial_velocity_min = 12.0
		wash.initial_velocity_max = 20.0
		wash.gravity = Vector3.ZERO
		_wash.append(wash)


## Vrai si l'engin est sur l'eau.
func on_water() -> bool:
	return Water.at(get_tree(), Vector3(global_position.x, _rest_y, global_position.z)) != null


func _update_effects() -> void:
	if _spray == null:
		return
	var wet := on_water()
	_spray.emitting = _lift > 0.3 and not is_wrecked
	_spray.color = SPRAY_COLOR if wet else SAND_COLOR
	_wake.emitting = wet and _velocity.length() > 1.0
	for index in _wash.size():
		var wash := _wash[index]
		wash.emitting = _craft().fan_speed > 0.45
		# En marche arrière, les hélices soufflent vers l'avant.
		wash.direction = Vector3(0, -0.1, -1.0 if _speed < -0.2 else 1.0)


# --- Dégâts ---------------------------------------------------------------------

func max_structure() -> float:
	return HOVER_STRUCTURE


## Balle reçue : elle entame la jupe (touchée en bas) ou une hélice, et à
## peine la structure.
func take_shot(damage: float, at: Vector3, _from: Vector3) -> void:
	if is_wrecked:
		return
	var local := to_local(at)
	var fan := fan_at(local, 0.5)
	if fan >= 0:
		_hit_fan(fan, damage * FAN_BULLET)
	elif local.y < HovercraftModel.SKIRT_TOP - 0.5:
		_hit_skirt(damage * SKIRT_BULLET)
	_damage(damage * BULLET_SHARE)


func shields_rider(damage: float, from: Vector3) -> bool:
	if is_wrecked or GameRng.of(self).randf() >= RIDER_COVER:
		return false
	take_shot(damage, to_global(Vector3(0.0, HovercraftModel.DECK + 2.0, 0.0)), from)
	return true


## Explosion : contre une hélice elle la détruit, contre la jupe elle la
## crève, sur le pont elle allume un incendie ; la structure encaisse.
func blast(at: Vector3, radius: float) -> void:
	if is_wrecked:
		return
	var local := to_local(at)
	var distance := Vector2(maxf(absf(local.x) - HovercraftModel.HALF_BEAM, 0.0), maxf(absf(local.z) - HovercraftModel.HALF_LENGTH, 0.0)).length()
	if distance >= radius * 2.0:
		return
	var fan := fan_at(local, radius)
	if fan >= 0:
		_hit_fan(fan, FAN_HEALTH)
	if local.y < HovercraftModel.DECK - 0.5 and distance <= radius:
		_hit_skirt(SKIRT_HEALTH)
	elif fan < 0 and local.y >= HovercraftModel.DECK - 0.5 and HovercraftModel.inside(-local.z, local.x, 1.0):
		start_fire(Vector3(local.x, HovercraftModel.DECK, local.z))
	_damage(600.0 * (1.0 - distance / (radius * 2.0)))


## Hélice (0 tribord, 1 bâbord) à moins de `reach` m de `local` (repère du
## véhicule), ou -1.
func fan_at(local: Vector3, reach: float) -> int:
	for index in 2:
		var hub := HovercraftModel.at(HovercraftModel.FAN_AT, HovercraftModel.FAN_SIDE * (1.0 if index == 0 else -1.0), HovercraftModel.FAN_HEIGHT)
		var offset := local - hub
		if absf(offset.z) <= 3.0 + reach and Vector2(offset.x, offset.y).length() <= HovercraftModel.FAN_RADIUS + reach:
			return index
	return -1


## Vrai si la jupe est crevée.
func skirt_torn() -> bool:
	return skirt_damage >= 1.0


func _hit_skirt(damage: float) -> void:
	if skirt_torn():
		return
	skirt_damage = minf(skirt_damage + damage / SKIRT_HEALTH, 1.0)
	if skirt_torn():
		_craft().skirt_torn = true
		_announce("Jupe crevée : " + ("il se traîne" if on_water() else "échoué"))
		_check_immobilized()


func _hit_fan(index: int, damage: float) -> void:
	if fans_out[index]:
		return
	_fan_health[index] -= damage
	if _fan_health[index] > 0.0:
		return
	fans_out[index] = true
	_craft().kill_fan(index)
	var smoke := Sabre.make_smoke()
	smoke.name = "FanSmoke%d" % index
	smoke.position = HovercraftModel.at(HovercraftModel.FAN_AT, HovercraftModel.FAN_SIDE * (1.0 if index == 0 else -1.0), HovercraftModel.FAN_HEIGHT)
	smoke.amount = 40
	smoke.scale_amount_max = 4.0
	add_child(smoke)
	_announce("Hélice %s détruite" % ("tribord" if index == 0 else "bâbord") + (" : plus de poussée" if fans_out[0] and fans_out[1] else " : il tourne en rond"))
	_check_immobilized()


## Vrai si l'engin ne peut plus avancer : détruit, sans hélice, ou jupe
## crevée à terre.
func is_immobilized() -> bool:
	return is_wrecked or (fans_out[0] and fans_out[1]) or (skirt_torn() and not on_water())


func _check_immobilized() -> void:
	if _immobilized_told or not is_immobilized():
		return
	_immobilized_told = true
	if objective_id != &"":
		EventBus.objective_completed.emit(objective_id)
	if ends_mission and not _away_done:
		EventBus.mission_ended.emit(false, "ÉCHEC — aéroglisseur hors d'usage")


## Incendie sur le pont en `local` (repère du véhicule) : il ronge la
## structure et brûle qui reste dedans, puis s'éteint.
func start_fire(local: Vector3) -> void:
	if _fires.size() >= MAX_FIRES:
		return
	var fire := Node3D.new()
	fire.name = "DeckFire"
	fire.position = local
	add_child(fire)
	var flames := CPUParticles3D.new()
	flames.amount = 40
	flames.lifetime = 0.9
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 1.2
	flames.direction = Vector3.UP
	flames.spread = 20.0
	flames.gravity = Vector3(0, 3.0, 0)
	flames.initial_velocity_min = 1.0
	flames.initial_velocity_max = 2.5
	flames.scale_amount_min = 0.6
	flames.scale_amount_max = 1.6
	var tongue := SphereMesh.new()
	tongue.radius = 0.35
	tongue.height = 0.9
	tongue.radial_segments = 6
	tongue.rings = 3
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.55, 0.12, 0.85)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tongue.material = glow
	flames.mesh = tongue
	fire.add_child(flames)
	var smoke := Sabre.make_smoke()
	smoke.position = Vector3(0, 1.0, 0)
	smoke.amount = 40
	smoke.scale_amount_max = 4.0
	fire.add_child(smoke)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 2.0
	light.omni_range = 9.0
	light.position = Vector3(0, 1.5, 0)
	fire.add_child(light)
	_fires.append({"node": fire, "left": FIRE_TIME})
	_announce("Incendie sur le pont")


## Vrai s'il y a le feu à bord.
func on_fire() -> bool:
	return not _fires.is_empty()


func _update_fires(delta: float) -> void:
	for index in range(_fires.size() - 1, -1, -1):
		var entry := _fires[index]
		var fire := entry["node"] as Node3D
		entry["left"] = float(entry["left"]) - delta
		if entry["left"] <= 0.0 or is_wrecked:
			fire.queue_free()
			_fires.remove_at(index)
			continue
		_damage(FIRE_DAMAGE * delta)
		for group: StringName in [&"commandos", Enemy.ALL_GROUP]:
			for node in get_tree().get_nodes_in_group(group):
				var unit := node as Node3D
				if unit and unit.global_position.distance_to(fire.global_position) <= FIRE_RADIUS and unit.get(&"health") is HealthComponent:
					(unit.get(&"health") as HealthComponent).take_damage(FIRE_BURN * delta)


func _wreck() -> void:
	if is_wrecked:
		return
	super()
	_speed = 0.0
	_velocity = Vector3.ZERO
	_show_bridges()
	_update_lights()
	_check_immobilized()


func _set_wreck_look() -> void:
	var char := StandardMaterial3D.new()
	char.albedo_color = Color(0.12, 0.11, 0.1)
	char.roughness = 1.0
	for node in find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = char


func repair_problem() -> String:
	return "trop gros pour une réparation de fortune"


func cover_points(_count: int) -> Array[Vector3]:
	return []


func cover_problem() -> String:
	return "pas d'abri derrière un aéroglisseur"


# --- Ce que l'aéroglisseur ne fait pas ------------------------------------------

func supply_place() -> String:
	return "à la porte de la passerelle"


func supply_point() -> Vector3:
	return boarding_point(global_position)


func has_bed() -> bool:
	return false


func _missile_tube() -> Vector3:
	var tubes := _craft().launchers
	return to_global(tubes[missiles % tubes.size()])


func bed_problem(_unit: Commando) -> String:
	return "pas de plateau"


func unload_problem() -> String:
	return "pas de plateau"


func load_problem(_aircraft: Tiltrotor) -> String:
	return "un aéroglisseur ne monte pas dans une soute"


func idle_problem() -> String:
	return "pas de ralenti"


func _make_engine_sound() -> EngineSound:
	return EngineSound.new(self, &"diesel", Vector3(0.0, 10.0, 36.0), HOVER_SPEED, 140.0).tune(-4.0, 1.0, 0.7, 1.0)


# --- Sauvegarde -----------------------------------------------------------------

func save_state() -> Dictionary:
	var data := super()
	data["ramp_up"] = not ramp_wanted_down
	data["skirt"] = skirt_damage
	data["fans_out"] = fans_out.duplicate()
	data["slow"] = slow_mode
	data["away_done"] = _away_done
	if _away_from != Vector3.INF:
		data["away_from"] = [_away_from.x, _away_from.y, _away_from.z]
	return data


func load_state(data: Dictionary) -> void:
	super(data)
	_release_cargo()
	_settling = false
	_speed = 0.0
	_velocity = Vector3.ZERO
	_rest_y = global_position.y
	_lift = 0.0
	_craft().lift = 0.0
	_craft().running = false
	if _bow_tween:
		_bow_tween.kill()
	for entry in _fires:
		(entry["node"] as Node3D).queue_free()
	_fires.clear()
	skirt_damage = data.get("skirt", 0.0)
	_craft().skirt_torn = skirt_torn()
	slow_mode = data.get("slow", false)
	_away_done = data.get("away_done", false)
	var from: Array = data.get("away_from", [])
	_away_from = Vector3(from[0], from[1], from[2]) if from.size() == 3 else (global_position if away_after == &"" and (away_objective != &"" or ends_mission) else Vector3.INF)
	var lost: Array = data.get("fans_out", [false, false])
	for index in 2:
		if bool(lost[index]) and not fans_out[index]:
			fans_out[index] = true
			_craft().kill_fan(index)
	_immobilized_told = is_immobilized()
	ramp_wanted_down = not data.get("ramp_up", false)
	_craft().ramp_angle = 0.0 if ramp_wanted_down else HovercraftModel.RAMP_UP
	_ramp_body.collision_layer = LAYER_FLOOR if ramp_wanted_down else 0
	_show_bridges()

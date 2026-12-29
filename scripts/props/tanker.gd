@tool
class_name Tanker
extends Node3D
## Pétrolier amarré à une bouée de chargement (en tête, vers -Z) : une
## coque de `LENGTH` m, pont à `DECK_HEIGHT` m au-dessus de l'eau, que l'on
## visite. Sur le pont : collecteur et tuyauteries au milieu, passerelle
## surélevée dans l'axe, grues à manches, treuils, gaillard d'avant ; à
## l'arrière, le château (`Tower` de trois niveaux : escalier intérieur,
## portes sur le pont, toit-terrasse) et sa cheminée. Deux échelles de
## pilote, une par bord, montent de l'eau au pont.
##
## La coque, haute et longue, cache ce qui passe derrière elle : une
## embarcation peut s'en servir pour approcher sans être vue. La bouée,
## sa manche flottante et l'aussière de tête sont à `BUOY_DISTANCE` m
## devant l'étrave.
##
## Repère : milieu de la coque au niveau de la mer, étrave vers -Z.
##
## Objectifs (vides : aucun) : `bridge_objective`, un opérateur sur la
## passerelle (dernier étage du château) sans garde debout dans le château ;
## `loading_objective`, un opérateur qui reste `CUT_TIME` s contre la bouée
## (à la nage) largue la manche de chargement.

## Coque et pont : sol (marche, clics) et obstacle ; superstructures :
## obstacle.
const LAYER_FLOOR := 0b11
const LAYER_SOLID := 0b10
const LENGTH := 140.0
const BEAM := 24.0
const DECK_HEIGHT := 9.0
const DRAFT := 8.0
## Longueur du gaillard d'avant, de l'étrave à sa cloison (m).
const BOW := 22.0
## Rampes du pont au gaillard : écart à l'axe, longueur au sol (m).
const RAMP_X := 7.5
const RAMP_RUN := 7.0
const BUOY_DISTANCE := 40.0
const BUOY_RADIUS := 5.0
## Château : emprise, centre (repère du nœud, sur le pont).
const CASTLE := Vector2(20.0, 12.0)
const CASTLE_Z := 54.0

## Marge (m) autour de la coque, retirée de la zone de nage.
const SWIM_MARGIN := 0.6
## Bouée : distance (m) au bord où l'on travaille, temps pour larguer la
## manche (s) ; intervalle des vérifications (s).
const CUT_REACH := 3.0
const CUT_TIME := 4.0
const CHECK_INTERVAL := 0.5

@export var bridge_objective: StringName = &""
@export var loading_objective: StringName = &""

var bridge_taken: bool = false
var loading_cut: bool = false
var _hose: Node3D
var _cut_held: float = 0.0
var _check_left: float = 0.0

var castle: Tower
var _aft: StaticBody3D
var _materials: Dictionary = {}


func _ready() -> void:
	_materials = {
		"hull": _material(Color(0.12, 0.16, 0.2), 0.7, 0.3),
		"boot": _material(Color(0.5, 0.12, 0.1), 0.8, 0.1),
		"deck": _material(Color(0.42, 0.18, 0.14), 0.85, 0.1),
		"white": _material(Color(0.88, 0.88, 0.85), 0.7, 0.0),
		"pipe": _material(Color(0.55, 0.56, 0.5), 0.6, 0.5),
		"yellow": _material(Color(0.9, 0.7, 0.1), 0.6, 0.2),
		"dark": _material(Color(0.12, 0.12, 0.13), 0.7, 0.3),
		"red": _material(Color(0.75, 0.15, 0.1), 0.6, 0.2),
		"orange": _material(Color(1.0, 0.45, 0.05), 0.7, 0.0),
		"hose": _material(Color(0.08, 0.08, 0.08), 0.9, 0.0),
		"light_white": _light(Color(1.0, 0.97, 0.85)),
		"light_red": _light(Color(1.0, 0.1, 0.05)),
		"light_green": _light(Color(0.1, 1.0, 0.3)),
	}
	_build_hull()
	_build_deck_gear()
	_build_castle()
	_build_buoy()
	if not Engine.is_editor_hint():
		add_to_group(Water.SWIM_BLOCKERS)
		add_to_group(QuickSave.GROUP)


## Centre de la bouée, à la surface (global).
func buoy_point() -> Vector3:
	return to_global(Vector3(0, 0, -LENGTH * 0.5 - BUOY_DISTANCE))


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or (bridge_objective == &"" and loading_objective == &""):
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	if bridge_objective != &"" and not bridge_taken:
		_check_bridge()
	if loading_objective != &"" and not loading_cut:
		_check_buoy()


func _check_bridge() -> void:
	var taker: Commando = null
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and castle.storey_of(unit.global_position + Vector3.UP * 0.3) == castle.storeys - 1:
			taker = unit
	if taker == null:
		return
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy and not enemy.is_dead and not enemy.is_stunned() and castle.storey_of(enemy.global_position + Vector3.UP * 0.3) >= 0:
			return
	bridge_taken = true
	EventBus.objective_completed.emit(bridge_objective)
	EventBus.radio_message.emit("%s : « Passerelle du pétrolier prise. Le navire est à nous. »" % taker.display_name)


func _check_buoy() -> void:
	var center := buoy_point()
	var worker: Commando = null
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead or absf(unit.global_position.y - center.y) > 1.5:
			continue
		if Vector2(unit.global_position.x - center.x, unit.global_position.z - center.z).length() <= BUOY_RADIUS + CUT_REACH:
			worker = unit
	if worker == null:
		_cut_held = 0.0
		return
	if _cut_held == 0.0:
		worker.flash_message("Largage de la manche…")
	_cut_held += CHECK_INTERVAL
	if _cut_held >= CUT_TIME:
		cut_loading()
		EventBus.radio_message.emit("%s : « Manche larguée, le chargement est coupé. »" % worker.display_name)


## Largue la manche de chargement (elle disparaît).
func cut_loading() -> void:
	loading_cut = true
	if _hose:
		_hose.visible = false
	if loading_objective != &"":
		EventBus.objective_completed.emit(loading_objective)


func save_state() -> Dictionary:
	return {"bridge": bridge_taken, "cut": loading_cut}


func load_state(data: Dictionary) -> void:
	bridge_taken = data.get("bridge", false)
	loading_cut = data.get("cut", false)
	if _hose:
		_hose.visible = not loading_cut
		for side: float in [-1.0, 1.0]:
			var ladder := Ladder.new()
			ladder.name = "PilotLadder%s" % ("Port" if side < 0.0 else "Starboard")
			ladder.height = DECK_HEIGHT
			ladder.top_inset = 0.8
			ladder.foot_distance = 0.9
			ladder.transform = Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(side * BEAM * 0.5, 0.0, 8.0))
			add_child(ladder)


## Contour de la coque au ras de l'eau (monde, (x, z)), marge comprise :
## la zone de nage le contourne (`Water.SWIM_BLOCKERS`). Pris au livet (le
## pont déborde la flottaison à l'avant).
func swim_footprint() -> PackedVector2Array:
	var sides := TankerModel.stations()
	var starboard: Array[Vector2] = []
	for k in sides.size():
		var p := sides[k][0]
		var z := p.z - SWIM_MARGIN if k == 0 else (p.z + SWIM_MARGIN if k == sides.size() - 1 else p.z)
		starboard.append(Vector2(p.x + SWIM_MARGIN, z))
	var local: Array[Vector2] = starboard.duplicate()
	for k in range(starboard.size() - 1, -1, -1):
		local.append(Vector2(-starboard[k].x, starboard[k].y))
	var outline := PackedVector2Array()
	for point in local:
		var at := to_global(Vector3(point.x, 0.0, point.y))
		outline.append(Vector2(at.x, at.z))
	return outline


# --- Coque ----------------------------------------------------------------------

## Coque (`TankerModel`) ; collisions d'après ses couples : avant et arrière
## convexes jusqu'au pont principal, partie droite en pavé, gaillard convexe
## au-dessus ; deux rampes du pont au gaillard ; lisses, pavois, marques.
func _build_hull() -> void:
	var hull := _body("Hull", LAYER_FLOOR)
	var model := TankerModel.new()
	model.name = "Shell"
	hull.add_child(model)
	var sides := TankerModel.stations()
	var fore := PackedVector3Array()
	var aft := PackedVector3Array()
	var castle_deck := PackedVector3Array()
	for side in sides:
		var z := side[0].z
		for p in side:
			var low := Vector3(p.x, minf(p.y, DECK_HEIGHT), p.z)
			if z <= -40.0:
				fore.append(low)
				fore.append(Vector3(-low.x, low.y, low.z))
			if z >= 45.0:
				aft.append(low)
				aft.append(Vector3(-low.x, low.y, low.z))
		if z <= TankerModel.FORECASTLE_END and side[0].y > DECK_HEIGHT:
			for y: float in [DECK_HEIGHT, TankerModel.FORECASTLE_Y]:
				castle_deck.append(Vector3(side[0].x, y, side[0].z))
				castle_deck.append(Vector3(-side[0].x, y, side[0].z))
	for points: PackedVector3Array in [fore, aft, castle_deck]:
		var shape := CollisionShape3D.new()
		var convex := ConvexPolygonShape3D.new()
		convex.points = points
		shape.shape = convex
		hull.add_child(shape)
	var middle := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(BEAM, DECK_HEIGHT + DRAFT, 85.0)
	middle.shape = box
	middle.position = Vector3(0.0, (DECK_HEIGHT - DRAFT) * 0.5, 2.5)
	hull.add_child(middle)
	_build_forecastle_ramps(hull)
	var deco := _body("Bulwark", 0)
	_build_rails(deco, sides)
	_build_marks(deco)


## Rampes en escalier du pont principal au gaillard, sur chaque bord.
func _build_forecastle_ramps(hull: StaticBody3D) -> void:
	var rise := TankerModel.FORECASTLE_Y - DECK_HEIGHT
	var foot := TankerModel.FORECASTLE_END + RAMP_RUN
	var slope := atan2(rise, RAMP_RUN)
	for side: float in [-1.0, 1.0]:
		var x := side * RAMP_X
		var center := Vector3(x, DECK_HEIGHT + rise * 0.5 - 0.15, foot - RAMP_RUN * 0.5)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.6, 0.3, RAMP_RUN / cos(slope) + 0.3)
		shape.shape = box
		shape.transform = Transform3D(Basis(Vector3.RIGHT, slope), center)
		hull.add_child(shape)
		var steps := 9
		for k in steps:
			var t := (k + 0.5) / steps
			_box(hull, Vector3(1.6, 0.12, RAMP_RUN / steps + 0.05), Vector3(x, DECK_HEIGHT + rise * t - 0.06, foot - RAMP_RUN * t), "pipe", false)
		for edge: float in [-0.8, 0.8]:
			_beam(hull, Vector3(x + edge, DECK_HEIGHT + 1.0, foot), Vector3(x + edge, TankerModel.FORECASTLE_Y + 1.0, TankerModel.FORECASTLE_END), 0.06, "white")
			_beam(hull, Vector3(x + edge, DECK_HEIGHT, foot), Vector3(x + edge, DECK_HEIGHT + 1.0, foot), 0.06, "white")


## Pavois plein autour du gaillard, lisses à chandeliers le long du pont
## principal et au tableau.
func _build_rails(deco: StaticBody3D, sides: Array[PackedVector3Array]) -> void:
	for mirror: float in [-1.0, 1.0]:
		for k in sides.size() - 1:
			var a := sides[k][0]
			var b := sides[k + 1][0]
			if a.z == b.z:
				continue
			var pa := Vector3(mirror * (a.x - 0.1), a.y, a.z)
			var pb := Vector3(mirror * (b.x - 0.1), b.y, b.z)
			if a.y > DECK_HEIGHT:
				# Pavois du gaillard : tôle pleine, lisse blanche.
				_beam(deco, pa + Vector3.UP * 0.65, pb + Vector3.UP * 0.65, 0.15, "hull", 1.3)
				_beam(deco, pa + Vector3.UP * 1.32, pb + Vector3.UP * 1.32, 0.2, "white")
				continue
			var count := maxi(1, ceili(pa.distance_to(pb) / 3.0))
			for n in count:
				var p := pa.lerp(pb, float(n) / count)
				_beam(deco, p, p + Vector3.UP * 1.1, 0.07, "white")
			for h: float in [0.55, 1.1]:
				_beam(deco, pa + Vector3.UP * h, pb + Vector3.UP * h, 0.05, "white")
	var stern := sides[sides.size() - 1][0]
	for h: float in [0.55, 1.1]:
		_beam(deco, Vector3(-stern.x + 0.1, DECK_HEIGHT + h, stern.z - 0.1), Vector3(stern.x - 0.1, DECK_HEIGHT + h, stern.z - 0.1), 0.05, "white")
	# Cloison du gaillard : portes du magasin et du local du maître d'équipage.
	for x: float in [-3.0, 3.0]:
		_box(deco, Vector3(1.0, 2.0, 0.05), Vector3(x, DECK_HEIGHT + 1.0, TankerModel.FORECASTLE_END + 0.03), "dark", false)


## Nom à l'avant (deux bords) et au tableau, port d'attache, marques de
## tirant d'eau, repère du propulseur d'étrave.
func _build_marks(deco: StaticBody3D) -> void:
	for side: float in [-1.0, 1.0]:
		# Nom le long du flanc évasé : même pente que la coque à cette hauteur.
		var sides := TankerModel.stations()
		var front_x := _hull_x_at(sides, -47.0, 7.4)
		var back_x := _hull_x_at(sides, -39.0, 7.4)
		var name_plate := _label(deco, "NORDIC SPIRIT", 100)
		name_plate.position = Vector3(side * ((front_x + back_x) * 0.5 + 0.4), 7.4, -43.0)
		name_plate.rotation.y = side * (PI * 0.5 + atan2(back_x - front_x, 8.0))
		var thruster := _label(deco, "⊗", 260)
		thruster.position = Vector3(side * 7.3, 2.2, -60.0)
		thruster.rotation.y = side * PI * 0.5 - side * 0.3
		for mark: Array in [[2.0, "10M"], [4.0, "12M"], [6.0, "14M"]]:
			var draft := _label(deco, mark[1], 70)
			draft.position = Vector3(side * (BEAM * 0.5 + 0.03), mark[0], 0.0)
			draft.rotation.y = side * PI * 0.5
	var stern := _label(deco, "NORDIC SPIRIT", 150)
	stern.position = Vector3(0.0, 6.6, 70.05)
	var port := _label(deco, "BERGEN", 100)
	port.position = Vector3(0.0, 5.2, 70.05)


func _label(parent: Node3D, text: String, size: int) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.01
	label.modulate = Color(0.92, 0.92, 0.9)
	label.outline_size = 0
	parent.add_child(label)
	return label


# --- Équipement du pont -------------------------------------------------------------

func _build_deck_gear() -> void:
	var y := DECK_HEIGHT
	var solid := _body("DeckGear", LAYER_SOLID)
	var deco := _body("DeckDecor", 0)
	# Passerelle surélevée dans l'axe (décor, on passe dessous).
	var z_start := TankerModel.FORECASTLE_END + 1.0
	var z_end := CASTLE_Z - CASTLE.y * 0.5 - 1.0
	_box(deco, Vector3(1.4, 0.1, z_end - z_start), Vector3(-3.0, y + 2.4, (z_start + z_end) * 0.5), "yellow", false)
	var z := z_start
	while z < z_end:
		_beam(deco, Vector3(-3.6, y, z), Vector3(-3.6, y + 2.4, z), 0.12, "yellow")
		_beam(deco, Vector3(-2.4, y, z), Vector3(-2.4, y + 2.4, z), 0.12, "yellow")
		z += 6.0
	# Nappes de tuyaux le long du pont (couvert bas).
	for k in 4:
		var x := 1.0 + k * 0.7
		_cylinder_z(solid, 0.25, z_end - z_start, Vector3(x, y + 0.5, (z_start + z_end) * 0.5), "pipe", k == 0)
	# Collecteur au milieu : blocs de vannes, bras de chargement.
	for side: float in [-1.0, 1.0]:
		for k in 4:
			var at := Vector3(side * 7.0, y + 0.8, -6.0 + k * 3.0)
			_box(solid, Vector3(4.0, 1.6, 1.0), at, "red" if k % 2 == 0 else "pipe", true)
		_beam(deco, Vector3(side * 5.0, y, 6.0), Vector3(side * 8.0, y + 7.0, 2.0), 0.4, "white")
		_beam(deco, Vector3(side * 8.0, y + 7.0, 2.0), Vector3(side * 11.0, y + 4.0, 0.0), 0.3, "white")
	_box(solid, Vector3(10.0, 2.0, 3.0), Vector3(0, y + 1.0, 0.0), "pipe", true)
	# Bittes le long des bords.
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var bollard := Vector3(side * 9.5, y + 0.4, -30.0 + k * 30.0)
			_box(solid, Vector3(0.6, 0.8, 1.4), bollard, "dark", true)
	# Grues à manches.
	for zc: float in [-20.0, 20.0]:
		_box(solid, Vector3(1.2, 6.0, 1.2), Vector3(-9.0, y + 3.0, zc), "white", true)
		_beam(deco, Vector3(-9.0, y + 6.0, zc), Vector3(-2.0, y + 9.0, zc + 4.0), 0.35, "white")
	# Trous d'homme des citernes, en deux files ; mâts de dégazage ; canons
	# à mousse.
	var z_hatch := -38.0
	while z_hatch < 42.0:
		if z_hatch < -9.0 or z_hatch > 6.0:
			for side: float in [-1.0, 1.0]:
				_cylinder_y(deco, 0.55, 0.45, Vector3(side * 5.5, y + 0.22, z_hatch), "red")
				_cylinder_y(deco, 0.35, 0.1, Vector3(side * 5.5, y + 0.5, z_hatch), "dark")
		z_hatch += 10.0
	for zv: float in [-34.0, -14.0, 16.0, 36.0]:
		for side: float in [-1.0, 1.0]:
			_beam(solid, Vector3(side * 9.0, y, zv), Vector3(side * 9.0, y + 4.5, zv), 0.3, "pipe")
			_cylinder_y(deco, 0.35, 0.5, Vector3(side * 9.0, y + 4.7, zv), "white")
	for at: Vector3 in [Vector3(-10.0, y, -12.0), Vector3(10.0, y, -12.0), Vector3(-6.0, y, 46.0), Vector3(6.0, y, 46.0)]:
		_beam(solid, at, at + Vector3.UP * 1.6, 0.35, "red")
		_beam(deco, at + Vector3.UP * 1.6, at + Vector3(0.0, 2.0, -1.0), 0.2, "red")
	_build_forecastle_gear()


## Gaillard : guindeaux et leurs chaînes jusqu'aux écubiers, ancres
## au bossoir, mât avant et son feu, chaumards, poste de chargement par
## l'étrave (pétrolier navette).
func _build_forecastle_gear() -> void:
	var y := TankerModel.FORECASTLE_Y
	var solid := _body("ForecastleGear", LAYER_SOLID)
	var deco := _body("ForecastleDecor", 0)
	for side: float in [-1.0, 1.0]:
		var winch := Vector3(side * 3.4, y, -57.0)
		_box(solid, Vector3(2.6, 0.6, 2.8), winch + Vector3(0, 0.3, 0), "dark", true)
		_cylinder_x(solid, 0.75, 1.0, winch + Vector3(0, 1.2, 0), "dark", false)
		_cylinder_x(deco, 0.95, 0.15, winch + Vector3(-0.55, 1.2, 0), "pipe", false)
		_cylinder_x(deco, 0.95, 0.15, winch + Vector3(0.55, 1.2, 0), "pipe", false)
		_box(deco, Vector3(1.0, 1.0, 1.2), winch + Vector3(side * 1.6, 0.9, 0.6), "white", false)
		# Chaîne : du barbotin au stoppeur, puis à l'écubier de pont.
		var stopper := Vector3(side * 4.6, y, -60.0)
		var hawse := Vector3(side * 5.4, y, -62.2)
		_box(deco, Vector3(0.6, 0.5, 1.2), stopper + Vector3(0, 0.25, 0), "yellow", false)
		_beam(deco, winch + Vector3(0, 1.0, -0.6), stopper + Vector3(0, 0.4, 0), 0.25, "hose")
		_beam(deco, stopper + Vector3(0, 0.4, 0), hawse + Vector3(0, 0.1, 0), 0.25, "hose")
		_cylinder_y(deco, 0.55, 0.12, hawse + Vector3(0, 0.06, 0), "dark")
		# Ancre au bossoir, contre le flanc évasé, sous l'écubier de coque.
		var sides := TankerModel.stations()
		var x := _hull_x_at(sides, -61.5, 7.6)
		_cylinder_x(deco, 0.7, 0.3, Vector3(side * (x + 0.05), 8.6, -61.5), "dark", false)
		var anchor := Vector3(side * (x + 0.35), 6.6, -61.5)
		_box(deco, Vector3(0.35, 2.6, 0.35), anchor, "dark", false)
		_box(deco, Vector3(0.4, 0.4, 2.2), anchor + Vector3(0, -1.2, 0), "dark", false)
		for f: float in [-1.0, 1.0]:
			_beam(deco, anchor + Vector3(0, -1.2, f * 1.1), anchor + Vector3(0, -0.3, f * 1.4), 0.3, "dark")
		# Chaumards et bittes d'amarrage.
		_box(solid, Vector3(0.6, 0.8, 1.4), Vector3(side * 7.0, y + 0.4, -52.0), "dark", true)
		_box(deco, Vector3(1.2, 0.8, 0.5), Vector3(side * 2.2, y + 0.9, -68.3), "dark", false)
	# Poste de chargement par l'étrave : caisson, trappe sur l'avant.
	_box(solid, Vector3(3.2, 2.4, 3.6), Vector3(0, y + 1.2, -64.5), "white", true)
	_box(deco, Vector3(1.6, 1.2, 0.05), Vector3(0, y + 1.0, -66.32), "dark", false)
	_box(deco, Vector3(0.5, 0.5, 2.0), Vector3(0, y + 0.25, -67.6), "yellow", false)
	# Mât avant : feu de tête de mât, cloche, vergue.
	var mast := Vector3(0, y, -53.0)
	_beam(solid, mast, mast + Vector3.UP * 9.0, 0.35, "white")
	_box(deco, Vector3(2.4, 0.15, 0.15), mast + Vector3(0, 7.0, 0), "white", false)
	_box(deco, Vector3(0.3, 0.3, 0.3), mast + Vector3(0, 9.15, 0), "light_white", false)
	_cylinder_y(deco, 0.25, 0.4, mast + Vector3(0, 3.0, -0.4), "yellow")


## Demi-largeur de la coque à `z` et à la hauteur `y` (interpolée entre les
## couples, sur le flanc entre le livet et la flottaison).
func _hull_x_at(sides: Array[PackedVector3Array], z: float, y: float) -> float:
	for k in sides.size() - 1:
		var a := sides[k]
		var b := sides[k + 1]
		if a[1].z <= z and z <= b[1].z and b[1].z > a[1].z:
			var t := (z - a[1].z) / (b[1].z - a[1].z)
			var deck := lerpf(a[0].x, b[0].x, t)
			var flank := lerpf(a[1].x, b[1].x, t)
			var top := lerpf(a[0].y, b[0].y, t)
			return lerpf(flank, deck, clampf((y - 4.0) / (top - 4.0), 0.0, 1.0))
	return BEAM * 0.5


# --- Château --------------------------------------------------------------------

func _build_castle() -> void:
	castle = Tower.new()
	castle.name = "Castle"
	castle.storeys = 3
	castle.storey_height = 3.0
	castle.size = CASTLE
	castle.wall_texture = ""
	castle.wall_color = Color(0.9, 0.9, 0.87)
	castle.floor_color = Color(0.5, 0.5, 0.48)
	castle.roof_color = Color(0.35, 0.36, 0.36)
	castle.doors = [Vector3(1, 2.0, 0), Vector3(3, -2.0, 0), Vector3(0, -6.0, 0)]
	castle.windows = [Vector2(2, 3.0), Vector2(2, 7.0), Vector2(0, -6.0), Vector2(0, 0.0), Vector2(0, 6.0), Vector2(1, -3.0), Vector2(3, 3.0)]
	castle.position = Vector3(0.0, DECK_HEIGHT, CASTLE_Z)
	add_child(castle)
	var deco := _body("Funnel", LAYER_SOLID)
	_aft = _body("AftGear", LAYER_SOLID)
	var y := DECK_HEIGHT + castle.storeys * castle.storey_height
	var front := CASTLE_Z - CASTLE.y * 0.5
	# Passerelle de navigation : ailerons de part et d'autre, au niveau du
	# dernier étage, abris de bout d'aileron, feux de côté (rouge à bâbord).
	var wing_y := DECK_HEIGHT + (castle.storeys - 1) * castle.storey_height
	_box(deco, Vector3(BEAM - 0.6, 0.3, 2.6), Vector3(0, wing_y - 0.15, front + 1.3), "white", false)
	for side: float in [-1.0, 1.0]:
		_box(deco, Vector3(1.8, 2.6, 2.2), Vector3(side * (BEAM * 0.5 - 1.1), wing_y + 1.3, front + 1.3), "white", false)
		_box(deco, Vector3(0.05, 0.9, 1.6), Vector3(side * (BEAM * 0.5 - 0.18), wing_y + 1.8, front + 1.3), "dark", false)
		_box(deco, Vector3(0.3, 0.3, 0.3), Vector3(side * (BEAM * 0.5 - 0.1), wing_y + 2.8, front + 1.3), "light_green" if side > 0.0 else "light_red", false)
		for h: float in [0.55, 1.1]:
			_beam(deco, Vector3(side * 10.0, wing_y + h, front), Vector3(side * (BEAM * 0.5 - 2.0), wing_y + h, front), 0.05, "white")
	# Cheminée sur l'arrière du toit : bande blanche, initiale, couronne
	# noire, deux tuyaux d'échappement.
	var funnel := Vector3(0, y, CASTLE_Z + CASTLE.y * 0.5 - 2.0)
	_box(deco, Vector3(4.2, 7.0, 3.4), funnel + Vector3(0, 3.5, 0), "red", true)
	_box(deco, Vector3(4.25, 1.0, 3.45), funnel + Vector3(0, 4.3, 0), "white", false)
	_box(deco, Vector3(4.3, 0.8, 3.5), funnel + Vector3(0, 6.6, 0), "dark", false)
	for dx: float in [-0.8, 0.8]:
		_cylinder_y(deco, 0.3, 1.4, funnel + Vector3(dx, 7.7, 0.4), "dark")
	for side: float in [-1.0, 1.0]:
		var initial := _label(deco, "N", 180)
		initial.modulate = Color(0.75, 0.15, 0.1)
		initial.position = funnel + Vector3(side * 2.15, 4.3, 0)
		initial.rotation.y = side * PI * 0.5
	# Mât radar : deux antennes, dôme satellite, feu de tête.
	var radar := Vector3(0, y, CASTLE_Z - 3.0)
	_beam(deco, radar, radar + Vector3.UP * 7.0, 0.25, "white")
	_box(deco, Vector3(3.6, 0.2, 0.4), radar + Vector3(0, 5.0, 0), "dark", false)
	_box(deco, Vector3(2.6, 0.18, 0.35), radar + Vector3(0, 6.4, 0.4), "dark", false)
	_box(deco, Vector3(3.0, 0.12, 0.12), radar + Vector3(0, 4.0, 0), "white", false)
	_cylinder_y(deco, 0.7, 0.9, radar + Vector3(1.4, 4.5, 0), "white")
	_box(deco, Vector3(0.3, 0.3, 0.3), radar + Vector3(0, 7.15, 0), "light_white", false)
	# Canot de sauvetage en chute libre, sur sa rampe à la poupe.
	_box(deco, Vector3(3.0, 3.0, 7.0), Vector3(0, DECK_HEIGHT + 2.6, LENGTH * 0.5 - 4.5), "orange", true, Basis(Vector3.RIGHT, -0.5))
	for dx: float in [-1.7, 1.7]:
		_beam(deco, Vector3(dx, DECK_HEIGHT, 62.0), Vector3(dx, DECK_HEIGHT + 4.6, 62.0), 0.25, "white")
		_beam(deco, Vector3(dx, DECK_HEIGHT + 4.6, 62.0), Vector3(dx, DECK_HEIGHT + 0.6, 69.5), 0.25, "white")
	# Canot de secours à tribord, sous son bossoir ; radeaux en conteneurs.
	_box(deco, Vector3(1.8, 1.1, 4.6), Vector3(10.4, DECK_HEIGHT + 2.6, CASTLE_Z - 3.0), "orange", false)
	_beam(deco, Vector3(9.0, DECK_HEIGHT, CASTLE_Z - 3.0), Vector3(9.0, DECK_HEIGHT + 4.2, CASTLE_Z - 3.0), 0.3, "white")
	_beam(deco, Vector3(9.0, DECK_HEIGHT + 4.2, CASTLE_Z - 3.0), Vector3(10.4, DECK_HEIGHT + 3.7, CASTLE_Z - 3.0), 0.25, "white")
	for k in 3:
		_cylinder_x(deco, 0.45, 1.3, Vector3(-10.6, DECK_HEIGHT + 0.7, 62.0 + k * 1.2), "white", false)
	# Pont arrière : treuils d'amarrage, bittes.
	for side: float in [-1.0, 1.0]:
		_cylinder_x(_aft, 0.6, 1.6, Vector3(side * 5.5, DECK_HEIGHT + 0.8, 64.0), "dark", true)
		_box(_aft, Vector3(0.6, 0.8, 1.4), Vector3(side * 8.5, DECK_HEIGHT + 0.4, 67.5), "dark", true)


# --- Bouée de chargement --------------------------------------------------------

func _build_buoy() -> void:
	var buoy := _body("Buoy", LAYER_SOLID)
	var at := Vector3(0, 0, -LENGTH * 0.5 - BUOY_DISTANCE)
	var drum := CylinderMesh.new()
	drum.top_radius = BUOY_RADIUS
	drum.bottom_radius = BUOY_RADIUS + 0.5
	drum.height = 4.0
	_mesh(buoy, drum, Transform3D(Basis(), at + Vector3(0, 0.5, 0)), "orange")
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = BUOY_RADIUS
	cylinder.height = 6.0
	shape.shape = cylinder
	shape.position = at
	buoy.add_child(shape)
	var turntable := CylinderMesh.new()
	turntable.top_radius = 2.0
	turntable.bottom_radius = 2.4
	turntable.height = 1.6
	_mesh(buoy, turntable, Transform3D(Basis(), at + Vector3(0, 3.3, 0)), "dark")
	_box(buoy, Vector3(0.8, 2.0, 0.8), at + Vector3(0, 5.0, 0), "yellow", false)
	# Aussière de tête (tendue) et manche flottante (en arcs sur l'eau).
	var bow := Vector3(0, DECK_HEIGHT - 1.0, -LENGTH * 0.5 + 1.0)
	_beam(buoy, at + Vector3(0, 3.0, BUOY_RADIUS - 1.0), bow, 0.18, "dark")
	var start := at + Vector3(2.0, 0.3, BUOY_RADIUS)
	var end := Vector3(BEAM * 0.5 + 2.0, 0.3, -2.0)
	var previous := start
	_hose = Node3D.new()
	_hose.name = "Hose"
	add_child(_hose)
	for k in range(1, 15):
		var t := k / 14.0
		var point := start.lerp(end, t) + Vector3(sin(t * PI) * 8.0, 0.0, 0.0)
		_beam(_hose, previous, point, 0.5, "hose")
		previous = point
	_beam(_hose, end, Vector3(BEAM * 0.5 - 1.0, DECK_HEIGHT + 0.6, -2.0), 0.5, "hose")


# --- Outils ---------------------------------------------------------------------

func _light(color: Color) -> StandardMaterial3D:
	var material := _material(color, 0.4, 0.0)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 2.5
	return material


func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _body(body_name: String, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	add_child(body)
	return body


func _mesh(parent: Node3D, mesh: Mesh, frame: Transform3D, material: String) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _materials[material]
	instance.transform = frame
	parent.add_child(instance)


func _box(body: StaticBody3D, size: Vector3, at: Vector3, material: String, collide: bool, basis: Basis = Basis()) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	_mesh(body, cube, Transform3D(basis, at), material)
	if collide:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.transform = Transform3D(basis, at)
		body.add_child(shape)


func _cylinder_z(body: StaticBody3D, radius: float, length: float, at: Vector3, material: String, collide: bool) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = length
	_mesh(body, cylinder, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), material)
	if collide:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(radius * 2.0 + 2.1, radius * 2.0, length)
		shape.shape = box
		shape.position = at + Vector3(1.05, 0, 0)
		body.add_child(shape)


## Cylindre vertical (décor) centré sur `at`.
func _cylinder_y(body: Node3D, radius: float, length: float, at: Vector3, material: String) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = length
	cylinder.radial_segments = 12
	_mesh(body, cylinder, Transform3D(Basis(), at), material)


func _cylinder_x(body: StaticBody3D, radius: float, length: float, at: Vector3, material: String, collide: bool) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = length
	_mesh(body, cylinder, Transform3D(Basis(Vector3.BACK, PI * 0.5), at), material)
	if collide:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(length, radius * 2.0, radius * 2.0)
		shape.shape = box
		shape.position = at
		body.add_child(shape)


## Poutre de `a` à `b` (décor) ; `height` aplatit la section.
func _beam(body: Node3D, a: Vector3, b: Vector3, width: float, material: String, height: float = -1.0) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var direction := (b - a) / length
	var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var cube := BoxMesh.new()
	cube.size = Vector3(width, height if height > 0.0 else width, length)
	_mesh(body, cube, Transform3D(Basis.looking_at(direction, up), (a + b) * 0.5), material)

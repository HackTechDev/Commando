@tool
class_name OffshoreAirstrip
extends Node3D
## Piste d'atterrissage flottante : plateforme d'acier de `LENGTH` × `WIDTH`
## m, pont à `DECK_Y` m au-dessus de l'eau, posée sur des flotteurs. La piste
## (`RUNWAY_WIDTH` m, dans l'axe x) est peinte : seuils en touches de piano,
## axe en tirets, marques de toucher, balisage lumineux des bords (vert aux
## seuils). Sur le côté (+Z), un parking et trois hangars ouverts vers la
## piste (portes coulissantes en partie ouvertes), une ligne jaune de
## roulage vers chacun, une tour de contrôle au bout. Un appontement
## à hauteur de bastingage et une rampe montent au pont, côté -Z.
##
## Dans les hangars : au premier, une mezzanine (bureau du chef d'escale et
## registre des vols, `FlightLog`) au-dessus des établis ; au deuxième, un
## avion en maintenance sous bâche et ses servantes ; au troisième, caisses,
## fûts de kérosène (`FuelDrums`, explosifs) et chariot à bagages. Le haut
## des murs et le toit d'un hangar (`Shell`) s'effacent quand un opérateur
## est dedans.
##
## Tour de contrôle praticable : un escalier extérieur de quatre volées
## tourne autour du fût jusqu'à la cabine vitrée (pupitres, radio). Un
## opérateur dans la cabine, plus aucun garde debout : la tour est prise
## (`tower_taken`) ; le balisage de la piste s'éteint, la radio de
## l'aérodrome (`radio_call`) ne peut plus appeler de renforts, et l'objectif
## `tower_objective` est rempli.
##
## Balisage commandé : un opérateur qui reste `SWITCH_TIME` s sur le disque
## jaune du pupitre de la cabine (`SWITCH_TOWER`) ou du coffret électrique
## du pont (`SWITCH_BOX`) allume ou éteint les feux de la piste. De nuit, un
## appareil ne se pose pas sur une piste éteinte (`landing_problem`) : des
## renforts aéroportés qui devaient s'y poser font demi-tour.
##
## Pont, rampe, ponton : sol (marche, clics) ; murs, tour : obstacles.
##
## Repère : centre de la plateforme au niveau de la mer ; piste selon x.

const LAYER_FLOOR := 0b11
const LAYER_SOLID := 0b10
const LENGTH := 220.0
const WIDTH := 46.0
const DECK_Y := 4.0
const DECK_THICKNESS := 1.2
const RUNWAY_WIDTH := 30.0
## Bord de la piste côté hangars (z local) : la bande de hangars va de là au
## bord du pont.
const RUNWAY_EDGE := 8.0
const HANGAR_SIZE := Vector3(30.0, 11.0, 14.0)
const HANGAR_X: Array[float] = [-60.0, -18.0, 24.0]
const TOWER := Vector3(78.0, 0.0, 15.0)
## Ponton et rampe d'accès (côté -Z).
const PONTOON := Rect2(18.0, -WIDTH * 0.5 - 13.4, 10.0, 6.0)
const PONTOON_Y := 1.6
const RAMP_WIDTH := 3.0
const SWIM_MARGIN := 0.6
## Bas des murs gardé en vue quand le toit s'efface (m).
const CUT := 1.2
## Mezzanine du premier hangar (x, z locaux), hauteur ; rampe d'accès
## (x, de z0 à z1).
const MEZZANINE := Rect2(-74.0, 15.5, 12.6, 7.0)
const MEZZANINE_Y := DECK_Y + 3.6
const MEZZ_RAMP := Rect2(-63.0, 9.5, 1.4, 6.0)
const CHECK_INTERVAL := 0.15
## Tour : demi-côté du fût, largeur de l'escalier, hauteur d'une volée,
## plancher et hauteur de la cabine.
const TOWER_HALF := 3.0
const TOWER_STAIR := 1.4
const TOWER_FLIGHT := 3.0
const CAB_Y := DECK_Y + 4.0 * TOWER_FLIGHT
const CAB_HEIGHT := 3.2
const CAB_HALF := TOWER_HALF + TOWER_STAIR
## Commandes du balisage (disques, repère local) : pupitre de la cabine,
## coffret électrique au bout ouest du pont ; temps sur le disque.
const SWITCH_TOWER := Vector3(TOWER.x + CAB_HALF - 1.6, CAB_Y, TOWER.z + 1.0)
const SWITCH_BOX := Vector3(-LENGTH * 0.5 + 6.0, DECK_Y, WIDTH * 0.5 - 2.0)
const SWITCH_TIME := 1.5
const SWITCH_REACH := 0.7
const GROUP := &"airstrips"

## Rempli quand la tour est prise (vide : aucun).
@export var tower_objective: StringName = &""
## Renforts que la radio de l'aérodrome appelle ; prendre la tour les coupe.
@export var radio_call: Reinforcements

var tower_taken: bool = false
var runway_lit: bool = true
var _tower_shell: Node3D
var _switch_time: float = 0.0
var _switch_latched: bool = false
var _edge_lights: Node3D

var _materials: Dictionary = {}
var _shells: Array[Node3D] = []
var _check_left: float = 0.0


func _ready() -> void:
	_materials = {
		"deck": _material(Color(0.24, 0.25, 0.26), 0.9, 0.2),
		"steel": _material(Color(0.46, 0.47, 0.47), 0.6, 0.5),
		"paint": _material(Color(0.92, 0.92, 0.9), 0.8, 0.0),
		"yellow": _material(Color(0.95, 0.75, 0.1), 0.7, 0.0),
		"float": _material(Color(0.7, 0.25, 0.12), 0.8, 0.2),
		"wall": _material(Color(0.62, 0.66, 0.7), 0.7, 0.3),
		"roof": _material(Color(0.3, 0.33, 0.36), 0.7, 0.4),
		"door": _material(Color(0.5, 0.54, 0.58), 0.6, 0.4),
		"dark": _material(Color(0.1, 0.1, 0.11), 0.8, 0.2),
		"glass": _material(Color(0.25, 0.45, 0.55), 0.2, 0.6),
		"wood": _material(Color(0.4, 0.3, 0.2), 0.8, 0.0),
		"tarp": _material(Color(0.5, 0.48, 0.36), 0.95, 0.0),
		"crate": _material(Color(0.42, 0.36, 0.24), 0.9, 0.0),
		"red": _material(Color(0.6, 0.12, 0.1), 0.7, 0.1),
		"blue": _material(Color(0.18, 0.28, 0.45), 0.8, 0.1),
	}
	for child in get_children():
		child.queue_free()
	_shells.clear()
	_build_deck()
	_build_markings()
	_build_lights()
	for x in HANGAR_X:
		_build_hangar(x)
	_build_workshop(HANGAR_X[0])
	_build_maintenance(HANGAR_X[1])
	_build_store(HANGAR_X[2])
	_build_tower()
	_build_access()
	_build_switches()
	if not Engine.is_editor_hint():
		add_to_group(Water.SWIM_BLOCKERS)
		add_to_group(QuickSave.GROUP)
		add_to_group(GROUP)


## Emprise retirée de la zone de nage (`Water`) : le pont, avec la rampe et
## le ponton qui en dépassent côté -Z.
func swim_footprint() -> PackedVector2Array:
	var half := Vector2(LENGTH * 0.5, WIDTH * 0.5) + Vector2.ONE * SWIM_MARGIN
	var left := PONTOON.position.x - SWIM_MARGIN
	var right := PONTOON.end.x + SWIM_MARGIN
	var bottom := PONTOON.position.y - SWIM_MARGIN
	var out := PackedVector2Array()
	for corner: Vector2 in [Vector2(-half.x, -half.y), Vector2(left, -half.y), Vector2(left, bottom), Vector2(right, bottom),
			Vector2(right, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]:
		var at := to_global(Vector3(corner.x, 0.0, corner.y))
		out.append(Vector2(at.x, at.z))
	return out


func _build_deck() -> void:
	var floor_body := _body("Deck", LAYER_FLOOR)
	_box(floor_body, Vector3(LENGTH, DECK_THICKNESS, WIDTH), Vector3(0, DECK_Y - DECK_THICKNESS * 0.5, 0), "deck", true)
	# Flotteurs et jambes sous le pont.
	var under := _body("Floats", LAYER_SOLID)
	for x in range(-100, 101, 25):
		for z: float in [-WIDTH * 0.5 + 4.0, WIDTH * 0.5 - 4.0]:
			_box(under, Vector3(6.0, 2.4, 6.0), Vector3(x, 0.2, z), "float", false)
			_box(under, Vector3(1.2, DECK_Y - 1.2, 1.2), Vector3(x, 0.8 + (DECK_Y - 1.2) * 0.5, z), "steel", false)
	# Bordure d'acier et lisse basse.
	for z: float in [-WIDTH * 0.5, WIDTH * 0.5]:
		_box(under, Vector3(LENGTH, 0.3, 0.3), Vector3(0, DECK_Y + 0.15, z), "yellow", false)
	for x: float in [-LENGTH * 0.5, LENGTH * 0.5]:
		_box(under, Vector3(0.3, 0.3, WIDTH), Vector3(x, DECK_Y + 0.15, 0), "yellow", false)


func _build_markings() -> void:
	var paint := Node3D.new()
	paint.name = "Markings"
	add_child(paint)
	var y := DECK_Y + 0.01
	var center := RUNWAY_EDGE - RUNWAY_WIDTH * 0.5
	var half := LENGTH * 0.5
	# Bords de piste.
	for z: float in [RUNWAY_EDGE - 0.6, RUNWAY_EDGE - RUNWAY_WIDTH + 0.6]:
		_paint(paint, Vector3(LENGTH - 6.0, 0.02, 0.5), Vector3(0, y, z), "paint")
	# Seuils : touches de piano.
	for side: float in [-1.0, 1.0]:
		for k in 8:
			var z := center - RUNWAY_WIDTH * 0.5 + 2.6 + k * 3.55
			_paint(paint, Vector3(12.0, 0.02, 1.6), Vector3(side * (half - 10.0), y, z), "paint")
		# Marques de toucher.
		for z: float in [center - 6.0, center + 6.0]:
			_paint(paint, Vector3(16.0, 0.02, 3.0), Vector3(side * (half - 42.0), y, z), "paint")
		# Numéros simplifiés : deux barres.
		_paint(paint, Vector3(1.2, 0.02, 7.0), Vector3(side * (half - 24.0), y, center - 2.5), "paint")
		_paint(paint, Vector3(1.2, 0.02, 7.0), Vector3(side * (half - 24.0), y, center + 2.5), "paint")
	# Axe en tirets.
	var x := -half + 34.0
	while x < half - 34.0:
		_paint(paint, Vector3(7.0, 0.02, 0.6), Vector3(x + 3.5, y, center), "paint")
		x += 13.0
	# Lignes de roulage jaunes, de l'axe vers chaque hangar.
	for hx in HANGAR_X:
		_paint(paint, Vector3(0.4, 0.02, WIDTH * 0.5 - center - HANGAR_SIZE.z * 0.5), Vector3(hx, y, (center + WIDTH * 0.5 - HANGAR_SIZE.z) * 0.5), "yellow")
	_paint(paint, Vector3(LENGTH - 40.0, 0.02, 0.4), Vector3(0, y, RUNWAY_EDGE + 1.5), "yellow")


func _build_lights() -> void:
	var lights := Node3D.new()
	lights.name = "EdgeLights"
	add_child(lights)
	_edge_lights = lights
	var white := _glow(Color(1.0, 0.95, 0.8))
	var green := _glow(Color(0.2, 1.0, 0.3))
	var red := _glow(Color(1.0, 0.15, 0.1))
	var half := LENGTH * 0.5
	var x := -half + 4.0
	while x <= half - 4.0:
		for z: float in [RUNWAY_EDGE, RUNWAY_EDGE - RUNWAY_WIDTH]:
			_lamp(lights, Vector3(x, DECK_Y + 0.12, z), white)
		x += 10.0
	for k in 7:
		var z := RUNWAY_EDGE - RUNWAY_WIDTH + 3.0 + k * 4.0
		_lamp(lights, Vector3(-half + 1.0, DECK_Y + 0.12, z), green)
		_lamp(lights, Vector3(half - 1.0, DECK_Y + 0.12, z), red)


func _build_hangar(x: float) -> void:
	var body := _body("Hangar%d" % int(x), LAYER_SOLID)
	var shell := Node3D.new()
	shell.name = "Shell%d" % int(x)
	add_child(shell)
	_shells.append(shell)
	var size := HANGAR_SIZE
	var back := WIDTH * 0.5 - 0.3
	var front := back - size.z
	var y := DECK_Y
	var cz := (back + front) * 0.5
	# Mur du fond, murs latéraux (le devant est ouvert vers la piste) : le
	# bas reste en vue, le haut s'efface avec le toit.
	_wall(body, shell, Vector3(size.x, size.y, 0.4), Vector3(x, y, back))
	for side: float in [-1.0, 1.0]:
		_wall(body, shell, Vector3(0.4, size.y, size.z), Vector3(x + side * size.x * 0.5, y, cz))
	# Toit cintré : trois pans.
	var span := size.x / 3.0
	for k in 3:
		var tilt := (float(k) - 1.0) * -0.18
		var rise := 1.2 if k == 1 else 0.6
		_box(shell, Vector3(span + 0.6, 0.35, size.z + 0.8), Vector3(x + (float(k) - 1.0) * span, y + size.y + rise, cz), "roof", false, Basis(Vector3.BACK, tilt))
	# Fronton au-dessus des portes, portes coulissantes ouvertes aux deux
	# tiers (rangées contre les murs latéraux).
	_box(shell, Vector3(size.x, 2.0, 0.4), Vector3(x, y + size.y - 1.0, front), "wall", false)
	for side: float in [-1.0, 1.0]:
		_wall(body, shell, Vector3(size.x * 0.17, size.y - 2.0, 0.3), Vector3(x + side * (size.x * 0.5 - size.x * 0.085), y, front - 0.4), "door")
	# Numéro du hangar, bandeau sombre au fronton.
	_box(shell, Vector3(6.0, 1.2, 0.05), Vector3(x, y + size.y - 1.0, front - 0.23), "dark", false)
	# Lampe intérieure.
	if not Engine.is_editor_hint():
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.92, 0.75)
		light.light_energy = 1.2
		light.omni_range = 16.0
		light.position = Vector3(x, y + size.y - 1.5, cz)
		add_child(light)


## Mur de `size` posé sur `base` : obstacle entier, bas (`CUT`) dans
## `body`, haut dans `shell`.
func _wall(body: StaticBody3D, shell: Node3D, size: Vector3, base: Vector3, material: String = "wall") -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = base + Vector3.UP * size.y * 0.5
	body.add_child(shape)
	_box(body, Vector3(size.x, CUT, size.z), base + Vector3.UP * CUT * 0.5, material, false)
	_box(shell, Vector3(size.x, size.y - CUT, size.z), base + Vector3.UP * (CUT + (size.y - CUT) * 0.5), material, false)


## Premier hangar : établis sous une mezzanine (bureau du chef d'escale,
## registre des vols), rampe d'accès, garde-corps.
func _build_workshop(x: float) -> void:
	var body := _body("Workshop", LAYER_SOLID)
	var floor_body := _body("Mezzanine", LAYER_FLOOR)
	var y := DECK_Y
	var m := MEZZANINE
	_box(floor_body, Vector3(m.size.x, 0.3, m.size.y), Vector3(m.get_center().x, MEZZANINE_Y - 0.15, m.get_center().y), "steel", true)
	for px: float in [m.position.x + 0.3, m.end.x - 0.3]:
		_box(body, Vector3(0.3, MEZZANINE_Y - y, 0.3), Vector3(px, (y + MEZZANINE_Y) * 0.5, m.position.y + 0.3), "steel", true)
	# Rampe, de la dalle à la mezzanine.
	var r := MEZZ_RAMP
	var rise := MEZZANINE_Y - y
	var slope := atan2(rise, r.size.y)
	_box(floor_body, Vector3(r.size.x, 0.25, r.size.y / cos(slope) + 0.3), Vector3(r.get_center().x, y + rise * 0.5 - 0.12, r.get_center().y), "steel", true, Basis(Vector3.RIGHT, -slope))
	# Garde-corps du bord de la mezzanine, sauf l'arrivée de la rampe.
	_box(body, Vector3(r.position.x - m.position.x, 1.0, 0.08), Vector3((m.position.x + r.position.x) * 0.5, MEZZANINE_Y + 0.5, m.position.y), "yellow", true)
	_box(body, Vector3(0.08, 1.0, m.size.y), Vector3(m.end.x, MEZZANINE_Y + 0.5, m.get_center().y), "yellow", true)
	# Bureau vitré du chef d'escale.
	_box(body, Vector3(0.1, 2.4, m.size.y), Vector3(m.position.x + 5.0, MEZZANINE_Y + 1.2, m.get_center().y), "glass", true)
	_box(body, Vector3(2.0, 0.75, 1.0), Vector3(m.position.x + 2.5, MEZZANINE_Y + 0.375, m.position.y + 3.5), "wood", true)
	_box(body, Vector3(0.6, 1.6, 1.2), Vector3(m.position.x + 0.5, MEZZANINE_Y + 0.8, m.end.y - 1.0), "steel", true)
	_box(body, Vector3(0.5, 0.5, 0.5), Vector3(m.position.x + 2.5, MEZZANINE_Y + 0.25, m.position.y + 2.5), "blue", false)
	if not Engine.is_editor_hint():
		var flight_log := FlightLog.new()
		flight_log.name = "FlightLog"
		flight_log.position = Vector3(m.position.x + 2.5, MEZZANINE_Y + 0.75, m.position.y + 3.5)
		add_child(flight_log)
	# Établis et armoires à outils contre le fond, sous la mezzanine.
	for k in 3:
		_box(body, Vector3(3.0, 0.9, 0.9), Vector3(x - 12.0 + k * 3.6, y + 0.45, WIDTH * 0.5 - 1.0), "steel", true)
		_box(body, Vector3(0.4, 0.3, 0.3), Vector3(x - 12.5 + k * 3.6, y + 1.05, WIDTH * 0.5 - 1.0), "red", false)
	for k in 2:
		_box(body, Vector3(1.0, 1.8, 0.6), Vector3(x + 9.0 + k * 1.2, y + 0.9, WIDTH * 0.5 - 0.9), "red", true)


## Deuxième hangar : avion léger en maintenance, couvert d'une bâche, sur
## chandelles ; servantes d'outils, escabeau.
func _build_maintenance(x: float) -> void:
	var body := _body("Maintenance", LAYER_SOLID)
	var y := DECK_Y
	var cz := WIDTH * 0.5 - 0.3 - HANGAR_SIZE.z * 0.5
	# Fuselage (nez vers la piste), ailes, empennage : bâchés.
	_box(body, Vector3(2.4, 2.4, 11.0), Vector3(x, y + 2.2, cz), "tarp", true)
	_box(body, Vector3(1.6, 1.8, 2.0), Vector3(x, y + 2.0, cz - 6.2), "tarp", false)
	_box(body, Vector3(13.0, 0.35, 2.6), Vector3(x, y + 2.9, cz - 1.0), "tarp", true)
	_box(body, Vector3(4.8, 0.25, 1.5), Vector3(x, y + 2.7, cz + 5.0), "tarp", false)
	_box(body, Vector3(0.25, 2.2, 1.6), Vector3(x, y + 4.2, cz + 5.0), "tarp", false)
	# Hélice démontée posée au sol, chandelles sous les ailes.
	_box(body, Vector3(2.6, 0.15, 0.3), Vector3(x + 5.5, y + 0.1, cz - 5.5), "dark", false)
	for side: float in [-1.0, 1.0]:
		_box(body, Vector3(0.3, 2.7, 0.3), Vector3(x + side * 4.5, y + 1.35, cz - 1.0), "yellow", false)
	# Servantes et escabeau.
	for k in 2:
		_box(body, Vector3(0.8, 1.0, 0.5), Vector3(x - 9.0 + k * 18.0, y + 0.5, cz + 3.0), "red", true)
	_box(body, Vector3(0.8, 2.2, 1.6), Vector3(x + 3.0, y + 1.1, cz + 2.0), "steel", true)


## Troisième hangar : caisses, fûts de kérosène, chariot à bagages.
func _build_store(x: float) -> void:
	var body := _body("Store", LAYER_SOLID)
	var y := DECK_Y
	var back := WIDTH * 0.5 - 0.3
	for i in 4:
		for j in 2:
			for h in 2 - (i % 2):
				_box(body, Vector3(1.4, 1.2, 1.4), Vector3(x - 12.0 + i * 1.5, y + 0.6 + h * 1.2, back - 1.0 - j * 1.5), "crate", true)
	# Chariot à bagages : plateau, timon, valises.
	_box(body, Vector3(3.0, 0.5, 1.6), Vector3(x + 2.0, y + 0.45, back - 6.0), "dark", true)
	_box(body, Vector3(0.1, 0.1, 1.4), Vector3(x + 2.0, y + 0.35, back - 7.4), "steel", false)
	for k in 4:
		_box(body, Vector3(0.6, 0.45 + 0.1 * (k % 2), 0.9), Vector3(x + 0.9 + k * 0.75, y + 0.95, back - 6.0), "blue" if k % 2 == 0 else "red", false)
	if not Engine.is_editor_hint():
		var drums := FuelDrums.new()
		drums.name = "FuelDrums"
		drums.position = Vector3(x + 10.0, y, back - 2.0)
		add_child(drums)


## Efface le haut d'un hangar quand un opérateur est dedans.
func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var inside: Array[bool] = [false, false, false]
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Node3D
		if unit == null:
			continue
		var local := to_local(unit.global_position)
		if local.y < DECK_Y - 0.5 or local.y > DECK_Y + HANGAR_SIZE.y or local.z < WIDTH * 0.5 - HANGAR_SIZE.z - 0.8:
			continue
		for k in HANGAR_X.size():
			if absf(local.x - HANGAR_X[k]) < HANGAR_SIZE.x * 0.5:
				inside[k] = true
	for k in _shells.size():
		# Vue subjective : les hangars restent entiers.
		_shells[k].visible = not inside[k] or OcclusionFader.first_person
	var in_cab := false
	for node in get_tree().get_nodes_in_group(&"commandos"):
		if in_tower_cab((node as Node3D).global_position):
			in_cab = true
	if _tower_shell:
		_tower_shell.visible = not in_cab or OcclusionFader.first_person
	_check_tower()
	_watch_switches()


## Hangar où se trouve `point` (monde), -1 : dehors.
func hangar_at(point: Vector3) -> int:
	var local := to_local(point)
	if local.y < DECK_Y - 0.5 or local.y > DECK_Y + HANGAR_SIZE.y or local.z < WIDTH * 0.5 - HANGAR_SIZE.z - 0.3:
		return -1
	for k in HANGAR_X.size():
		if absf(local.x - HANGAR_X[k]) < HANGAR_SIZE.x * 0.5:
			return k
	return -1


## Coin `k` (0 à 3, sens trigonométrique depuis le coin -X -Z) de
## l'escalier de la tour, au milieu de la volée (x, z locaux à la tour).
static func tower_corner(k: int) -> Vector2:
	var h := TOWER_HALF + TOWER_STAIR * 0.5
	return [Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)][k % 4]


func _build_tower() -> void:
	var body := _body("Tower", LAYER_SOLID)
	var floor_body := _body("TowerStairs", LAYER_FLOOR)
	var base := Vector3(TOWER.x, DECK_Y, TOWER.z)
	_box(body, Vector3(2.0 * TOWER_HALF, CAB_Y - DECK_Y, 2.0 * TOWER_HALF), base + Vector3(0, (CAB_Y - DECK_Y) * 0.5, 0), "wall", true)
	# Quatre volées autour du fût, paliers aux coins.
	for k in 4:
		var a := tower_corner(k)
		var b := tower_corner(k + 1)
		var y0 := DECK_Y + k * TOWER_FLIGHT
		var along := (b - a).normalized()
		var run := a.distance_to(b) - TOWER_STAIR
		var start := a + along * TOWER_STAIR * 0.5
		var mid := start + along * run * 0.5
		var slope := atan2(TOWER_FLIGHT, run)
		var yaw := atan2(along.x, along.y)
		var tilt := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -slope)
		_box(floor_body, Vector3(TOWER_STAIR, 0.25, run / cos(slope) + 0.3), Vector3(base.x + mid.x, y0 + TOWER_FLIGHT * 0.5 - 0.12, base.z + mid.y), "steel", true, tilt)
		# Limon extérieur et main courante.
		var out := Vector2(-along.y, along.x)
		if out.dot(mid) < 0.0:
			out = -out
		var rail := mid + out * TOWER_STAIR * 0.5
		_box(body, Vector3(0.08, 0.08, run / cos(slope)), Vector3(base.x + rail.x, y0 + TOWER_FLIGHT * 0.5 + 1.0, base.z + rail.y), "yellow", false, tilt)
		if k < 3:
			var landing := tower_corner(k + 1)
			_box(floor_body, Vector3(TOWER_STAIR, 0.25, TOWER_STAIR), Vector3(base.x + landing.x, y0 + TOWER_FLIGHT - 0.12, base.z + landing.y), "steel", true)
	# Cabine : plancher (percé au-dessus de la dernière volée), allège,
	# vitrage, toit ; le haut s'efface quand un opérateur y est.
	var hole := Rect2(-CAB_HALF, -TOWER_HALF, TOWER_STAIR, 2.0 * CAB_HALF - TOWER_STAIR)
	for rect in RequinModel.split(Rect2(-CAB_HALF, -CAB_HALF, 2.0 * CAB_HALF, 2.0 * CAB_HALF), [hole]):
		_box(floor_body, Vector3(rect.size.x, 0.3, rect.size.y), Vector3(base.x + rect.get_center().x, CAB_Y - 0.15, base.z + rect.get_center().y), "roof", true)
	_tower_shell = Node3D.new()
	_tower_shell.name = "TowerShell"
	add_child(_tower_shell)
	for side in 4:
		var a := Vector2(-CAB_HALF, -CAB_HALF).rotated(-PI * 0.5 * side)
		var b := Vector2(CAB_HALF, -CAB_HALF).rotated(-PI * 0.5 * side)
		var mid := (a + b) * 0.5
		var size := Vector3(absf(b.x - a.x) + 0.1, 0.0, absf(b.y - a.y) + 0.1)
		_box(body, size + Vector3(0, 1.0, 0), Vector3(base.x + mid.x, CAB_Y + 0.5, base.z + mid.y), "wall", true)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size + Vector3(0, CAB_HEIGHT - 1.0, 0)
		shape.shape = box
		shape.position = Vector3(base.x + mid.x, CAB_Y + 1.0 + (CAB_HEIGHT - 1.0) * 0.5, base.z + mid.y)
		body.add_child(shape)
		_box(_tower_shell, size + Vector3(0, CAB_HEIGHT - 1.0, 0), shape.position, "glass", false)
	_box(_tower_shell, Vector3(2.0 * CAB_HALF + 0.8, 0.4, 2.0 * CAB_HALF + 0.8), base + Vector3(0, CAB_Y + CAB_HEIGHT + 0.2 - DECK_Y, 0), "roof", false)
	_box(_tower_shell, Vector3(0.15, 4.0, 0.15), base + Vector3(2.0, CAB_Y + CAB_HEIGHT + 2.4 - DECK_Y, 2.0), "steel", false)
	# Manche à air au bout du mât.
	_box(_tower_shell, Vector3(0.6, 0.6, 2.2), base + Vector3(2.0, CAB_Y + CAB_HEIGHT + 4.2 - DECK_Y, 3.1), "float", false)
	# Pupitres face à la piste, radio de l'aérodrome.
	var cab := Vector3(base.x, CAB_Y, base.z)
	for k in 3:
		_box(body, Vector3(2.0, 0.9, 0.8), cab + Vector3(-2.2 + k * 2.2, 0.45, -CAB_HALF + 0.7), "dark", true)
		_box(body, Vector3(1.6, 0.6, 0.06), cab + Vector3(-2.2 + k * 2.2, 1.25, -CAB_HALF + 0.45), "glass", false)
	_box(body, Vector3(0.8, 1.4, 2.0), cab + Vector3(CAB_HALF - 0.6, 0.7, 1.0), "steel", true)
	_box(body, Vector3(0.06, 0.3, 0.6), cab + Vector3(CAB_HALF - 1.03, 1.2, 1.0), "red", false)
	if not Engine.is_editor_hint():
		var light := OmniLight3D.new()
		light.light_color = Color(0.85, 0.95, 1.0)
		light.light_energy = 0.8
		light.omni_range = 8.0
		light.position = cab + Vector3(0, 2.6, 0)
		_tower_shell.add_child(light)


## Vrai si `point` (monde) est dans la cabine de la tour.
func in_tower_cab(point: Vector3) -> bool:
	var local := to_local(point) - Vector3(TOWER.x, 0.0, TOWER.z)
	return absf(local.x) < CAB_HALF and absf(local.z) < CAB_HALF and local.y > CAB_Y - 0.5 and local.y < CAB_Y + CAB_HEIGHT


## Allume ou éteint le balisage de la piste.
func set_runway_lights(lit: bool) -> void:
	runway_lit = lit
	if _edge_lights:
		_edge_lights.visible = lit


## Tour prise : un opérateur dans la cabine, aucun garde debout dedans.
func _check_tower() -> void:
	if tower_taken:
		return
	var taker: Commando = null
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead and in_tower_cab(unit.global_position):
			taker = unit
			break
	if taker == null:
		return
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy and not enemy.is_dead and enemy.state != Enemy.State.STUNNED and in_tower_cab(enemy.global_position):
			return
	tower_taken = true
	set_runway_lights(false)
	var cut := ""
	if radio_call and radio_call.is_counting():
		radio_call.cancel()
		cut = " L'appel de renforts est coupé."
	EventBus.radio_message.emit("%s : « Tour de contrôle prise. Balisage éteint, radio de l'aérodrome coupée.%s »" % [taker.display_name, cut])
	if tower_objective != &"":
		EventBus.objective_completed.emit(tower_objective)


## Disques jaunes des commandes du balisage, coffret électrique.
func _build_switches() -> void:
	var disc := _glow(Color(1.0, 0.8, 0.1))
	disc.emission_energy_multiplier = 0.4
	for at: Vector3 in [SWITCH_TOWER, SWITCH_BOX]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.4
		mesh.bottom_radius = 0.4
		mesh.height = 0.02
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.material_override = disc
		instance.position = at + Vector3.UP * 0.03
		add_child(instance)
	var body := _body("PowerBox", LAYER_SOLID)
	_box(body, Vector3(1.2, 1.6, 0.6), SWITCH_BOX + Vector3(0, 0.8, 1.2), "dark", true)
	_box(body, Vector3(1.0, 0.25, 0.05), SWITCH_BOX + Vector3(0, 1.3, 0.88), "yellow", false)


## Un opérateur sur un disque de commande : le balisage bascule au bout de
## `SWITCH_TIME` s ; il doit en descendre pour le rebasculer.
func _watch_switches() -> void:
	var on_switch: Commando = null
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		var local := to_local(unit.global_position)
		for at: Vector3 in [SWITCH_TOWER, SWITCH_BOX]:
			if absf(local.y - at.y) < 1.0 and Vector2(local.x - at.x, local.z - at.z).length() < SWITCH_REACH:
				on_switch = unit
	if on_switch == null:
		_switch_time = 0.0
		_switch_latched = false
		return
	if _switch_latched:
		return
	_switch_time += CHECK_INTERVAL
	if _switch_time < SWITCH_TIME:
		return
	_switch_latched = true
	set_runway_lights(not runway_lit)
	EventBus.radio_message.emit("%s : « Balisage de la piste %s. »" % [on_switch.display_name, "allumé" if runway_lit else "éteint"])


## Raison pour laquelle un appareil ne peut pas se poser à `point` (monde),
## vide sinon : de nuit, sur une piste au balisage éteint.
static func landing_problem(tree: SceneTree, point: Vector3) -> String:
	for node in tree.get_nodes_in_group(GROUP):
		var strip := node as OffshoreAirstrip
		if strip == null or strip.runway_lit or not LevelRoot.is_night(strip):
			continue
		var local := strip.to_local(point)
		if absf(local.x) <= LENGTH * 0.5 and absf(local.z) <= WIDTH * 0.5:
			return "piste non balisée"
	return ""


func save_state() -> Dictionary:
	return {"tower_taken": tower_taken, "runway_lit": runway_lit}


func load_state(data: Dictionary) -> void:
	tower_taken = data.get("tower_taken", false)
	set_runway_lights(data.get("runway_lit", true))


func _build_access() -> void:
	var floor_body := _body("Access", LAYER_FLOOR)
	# Appontement sur flotteurs, à hauteur de bastingage.
	var pontoon_center := Vector3(PONTOON.get_center().x, PONTOON_Y - 0.25, PONTOON.get_center().y)
	_box(floor_body, Vector3(PONTOON.size.x, 0.5, PONTOON.size.y), pontoon_center, "steel", true)
	for dx: float in [-PONTOON.size.x * 0.35, PONTOON.size.x * 0.35]:
		_box(floor_body, Vector3(2.0, PONTOON_Y + 0.4, PONTOON.size.y - 1.0), pontoon_center + Vector3(dx, -PONTOON_Y * 0.5 - 0.2, 0), "float", false)
	# Rampe perpendiculaire au bord -Z : du ponton au pont, de face.
	var x := PONTOON.get_center().x
	var rise := DECK_Y - PONTOON_Y
	var run := rise / tan(deg_to_rad(18.0))
	var start := Vector3(x, PONTOON_Y, PONTOON.end.y)
	var end := Vector3(x, DECK_Y, PONTOON.end.y + run)
	var mid := (start + end) * 0.5
	var slope := atan2(rise, run)
	var tilt := Basis(Vector3.RIGHT, -slope)
	_box(floor_body, Vector3(RAMP_WIDTH, 0.3, run / cos(slope) + 0.4), mid + Vector3(0, -0.15, 0), "steel", true, tilt)
	var rails := _body("AccessRails", LAYER_SOLID)
	for side: float in [-1.0, 1.0]:
		_box(rails, Vector3(0.08, 0.08, run / cos(slope)), mid + Vector3(side * RAMP_WIDTH * 0.5, 1.0, 0), "yellow", false, tilt)


# --- Outils ---------------------------------------------------------------------

func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 2.5
	return material


func _body(body_name: String, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	add_child(body)
	return body


func _box(parent: Node3D, size: Vector3, at: Vector3, material: String, collide: bool, basis: Basis = Basis()) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = cube
	instance.material_override = _materials[material]
	instance.transform = Transform3D(basis, at)
	parent.add_child(instance)
	if collide:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.transform = Transform3D(basis, at)
		parent.add_child(shape)


func _paint(parent: Node3D, size: Vector3, at: Vector3, material: String) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = cube
	instance.material_override = _materials[material]
	instance.position = at
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)


func _lamp(parent: Node3D, at: Vector3, material: Material) -> void:
	var dot := SphereMesh.new()
	dot.radius = 0.18
	dot.height = 0.3
	var instance := MeshInstance3D.new()
	instance.mesh = dot
	instance.material_override = material
	instance.position = at
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)

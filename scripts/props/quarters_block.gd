@tool
class_name QuartersBlock
extends Tower
## Bloc d'habitation de plateforme : un immeuble à étages (`Tower`) de
## 24 × 22 m et trois niveaux, cloisonné et meublé. L'escalier occupe
## l'angle nord-ouest ; à chaque étage, un couloir est-ouest le longe et
## dessert par des portes (simples baies) une rangée de pièces au nord et
## une autre au sud.
##
## - Rez-de-chaussée : armurerie (râteliers, caisses ; munitions, grenades,
##   fumigènes et trousses à ramasser), douches et vestiaire, cantine,
##   cuisine.
## - Premier étage : quatre chambres et un dortoir.
## - Second étage : salle de commandement, salle de repos, transmissions.
## - Toit-terrasse bordé d'un parapet.
##
## Cloisons et meubles s'effacent avec la coupe comme les murs (bas et haut
## de cloison, meubles avec le bas des murs). `room_at` nomme la pièce où se
## trouve un point.
##
## Repère : celui de `Tower` (centré, au sol ; escalier côté -Z).

## Couloir : bord nord (fin des volées) et largeur (m).
const CORRIDOR_WIDTH := 1.8
## Armoire de l'infirmerie (premier étage) : z local.
const INFIRMARY_CABINET_Z := 6.5
## Largeur des baies des cloisons (m).
const DOORWAY := 1.8

## Armurerie : ce qu'on y ramasse (genre, quantité) et où (x, z locaux).
const ARMORY_SUPPLIES: Array = [
	[SupplyPickup.Kind.AMMO, 4, Vector2(-1.8, -7.9)],
	[SupplyPickup.Kind.AMMO, 4, Vector2(-0.6, -7.9)],
	[SupplyPickup.Kind.GRENADES, 3, Vector2(1.8, -7.9)],
	[SupplyPickup.Kind.SMOKE, 3, Vector2(1.8, -9.1)],
	[SupplyPickup.Kind.MEDKIT, 2, Vector2(0.6, -9.1)],
]

## Pièces : {"name", "storey", "rect" (x, z locaux)}.
var rooms: Array[Dictionary] = []
## Armurerie fermée à clé : porte verrouillée dans sa baie, que la clé
## `armory_key` (`KeyPickup`, souvent portée par un garde) déverrouille ; on
## peut aussi la crocheter ou la faire sauter. Vide : baie ouverte.
var armory_key: StringName = &""
var armory_door: Door
var _materials: Dictionary = {}


func _init() -> void:
	storeys = 3
	storey_height = 3.2
	size = Vector2(24.0, 22.0)
	wall_texture = ""
	wall_color = Color(0.82, 0.83, 0.8)
	floor_color = Color(0.5, 0.52, 0.5)
	roof_color = Color(0.36, 0.38, 0.38)
	stair_color = Color(0.45, 0.46, 0.46)
	var corridor_z := _corridor_mid()
	doors = [Vector3(3, corridor_z, 0), Vector3(1, -corridor_z, 0), Vector3(0, -4.0, 0)]
	windows = [Vector2(0, -9.0), Vector2(0, 1.0), Vector2(0, 6.0), Vector2(0, 10.0),
			Vector2(2, 0.0), Vector2(2, -5.0), Vector2(2, -9.0),
			Vector2(1, -2.0), Vector2(1, -7.0), Vector2(3, 2.0), Vector2(3, 7.0)]


func _ready() -> void:
	super()
	_materials = {
		"wood": _plain(Color(0.55, 0.4, 0.26)),
		"metal": _plain(Color(0.6, 0.62, 0.64)),
		"white": _plain(Color(0.9, 0.9, 0.88)),
		"blue": _plain(Color(0.25, 0.36, 0.55)),
		"green": _plain(Color(0.2, 0.42, 0.25)),
		"dark": _plain(Color(0.16, 0.17, 0.18)),
		"red": _plain(Color(0.6, 0.2, 0.16)),
		"tile": _plain(Color(0.78, 0.86, 0.88)),
	}
	var screen := _plain(Color(0.3, 0.75, 0.9))
	screen.emission_enabled = true
	screen.emission = Color(0.3, 0.75, 0.9)
	screen.emission_energy_multiplier = 0.8
	_materials["screen"] = screen
	_build_storey0()
	_build_storey1()
	_build_storey2()


# --- Plan -----------------------------------------------------------------------

## Bout est de l'escalier (x), bord nord du couloir (z).
func _stair_east() -> float:
	return -size.x * 0.5 + thickness + 2.0 * LANDING + RUN


func _north() -> float:
	return -size.y * 0.5 + thickness + 2.0 * LANE


func _corridor_mid() -> float:
	return -size.y * 0.5 + thickness + 2.0 * LANE + CORRIDOR_WIDTH * 0.5


## Pièce où se trouve `point` (monde), ou "".
func room_at(point: Vector3) -> String:
	var local := to_local(point)
	var storey := storey_of(point)
	for room in rooms:
		if int(room["storey"]) == storey and (room["rect"] as Rect2).has_point(Vector2(local.x, local.z)):
			return room["name"]
	return ""


func _room(room_name: String, storey: int, x0: float, x1: float, z0: float, z1: float) -> void:
	rooms.append({"name": room_name, "storey": storey, "rect": Rect2(x0, z0, x1 - x0, z1 - z0)})


## Cloisons communes d'un étage : couloir (au nord, de l'escalier au mur
## est ; au sud, sur toute la largeur), fond de la cage d'escalier, et les
## cloisons nord-sud `north_walls` (rangée nord) et `south_walls` (rangée
## sud). Baies : positions x sur les cloisons du couloir.
func _layout(storey: int, north_doors: Array[float], south_doors: Array[float], north_walls: Array[float], south_walls: Array[float]) -> void:
	var inside := _interior()
	var north := _north()
	var south := north + CORRIDOR_WIDTH
	var east := _stair_east()
	_partition(storey, Vector2(east, inside.position.y), Vector2(east, north), [])
	_partition(storey, Vector2(east, north), Vector2(inside.end.x, north), north_doors)
	_partition(storey, Vector2(inside.position.x, south), Vector2(inside.end.x, south), south_doors)
	for x in north_walls:
		_partition(storey, Vector2(x, inside.position.y), Vector2(x, north), [])
	for x in south_walls:
		_partition(storey, Vector2(x, south), Vector2(x, inside.end.y), [])
	_room("couloir", storey, inside.position.x, inside.end.x, north, south)


## Cloison de `a` à `b` (alignée sur un axe), percée de baies centrées sur
## les positions `doorways` (x ou z selon l'axe).
func _partition(storey: int, a: Vector2, b: Vector2, doorways: Array[float]) -> void:
	var along := Vector3(b.x - a.x, 0.0, b.y - a.y)
	var length := along.length()
	along /= length
	var body := _body("Partition%d_%d" % [storey, get_child_count()], LAYER_OCCLUDERS)
	body.transform = Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), Vector3(a.x, storey * storey_height, a.y))
	var top := storey_height - SLAB
	var cursor := 0.0
	var gaps: Array[float] = []
	for at in doorways:
		gaps.append(absf(at - (a.x if absf(along.x) > 0.5 else a.y)))
	gaps.sort()
	for gap in gaps:
		_wall_block(body, cursor, gap - DOORWAY * 0.5, 0.0, top, storey)
		_wall_block(body, gap - DOORWAY * 0.5, gap + DOORWAY * 0.5, 2.1, top, storey)
		cursor = gap + DOORWAY * 0.5
	_wall_block(body, cursor, length, 0.0, top, storey)


# --- Mobilier -------------------------------------------------------------------

func _furniture_body(storey: int) -> StaticBody3D:
	return _body("Furniture%d_%d" % [storey, get_child_count()], LAYER_OCCLUDERS)


## Meuble : boîte (repère local, posée sur le sol de l'étage `storey`).
func _piece(body: StaticBody3D, storey: int, material: String, center: Vector2, size_: Vector3, lift: float = 0.0, collide: bool = true) -> void:
	var at := Vector3(center.x, storey * storey_height + lift + size_.y * 0.5, center.y)
	_block(body, size_, at, _materials[material], &"low", storey, collide)


func _table(body: StaticBody3D, storey: int, center: Vector2, size_: Vector2, material: String = "wood") -> void:
	_piece(body, storey, material, center, Vector3(size_.x, 0.06, size_.y), 0.72)
	_piece(body, storey, "dark", center, Vector3(size_.x * 0.9, 0.72, size_.y * 0.8), 0.0, true)


func _bench(body: StaticBody3D, storey: int, center: Vector2, size_: Vector2) -> void:
	_piece(body, storey, "dark", center, Vector3(size_.x, 0.45, size_.y))


func _bed(body: StaticBody3D, storey: int, center: Vector2, along_x: bool) -> void:
	var size_ := Vector3(2.0, 0.45, 0.95) if along_x else Vector3(0.95, 0.45, 2.0)
	_piece(body, storey, "dark", center, size_)
	_piece(body, storey, "blue", center, Vector3(size_.x - 0.1, 0.12, size_.z - 0.1), 0.45, false)


func _bunk(body: StaticBody3D, storey: int, center: Vector2) -> void:
	_piece(body, storey, "metal", center, Vector3(0.95, 1.9, 2.0))
	for lift: float in [0.45, 1.5]:
		_piece(body, storey, "blue", center, Vector3(0.97, 0.12, 1.9), lift, false)


func _lockers(body: StaticBody3D, storey: int, center: Vector2, length: float, along_x: bool) -> void:
	_piece(body, storey, "blue", center, Vector3(length, 1.9, 0.5) if along_x else Vector3(0.5, 1.9, length))


func _console(body: StaticBody3D, storey: int, center: Vector2, along_x: bool, length: float) -> void:
	var size_ := Vector3(length, 0.8, 0.8) if along_x else Vector3(0.8, 0.8, length)
	_piece(body, storey, "dark", center, size_)
	var screen := Vector3(length * 0.9, 0.5, 0.05) if along_x else Vector3(0.05, 0.5, length * 0.9)
	_piece(body, storey, "screen", center, screen, 0.95, false)


## Rez-de-chaussée : douches et vestiaire (nord), cantine et cuisine (sud).
func _build_storey0() -> void:
	var s := 0
	var inside := _interior()
	var east := _stair_east()
	var north := _north()
	var south := north + CORRIDOR_WIDTH
	var kitchen := 4.0
	var armory := 4.5
	_layout(s, [0.6, 8.0], [-8.0, -1.0, 8.0], [armory], [kitchen])
	_room("armurerie", s, east, armory, inside.position.y, north)
	if armory_key != &"":
		armory_door = Door.new()
		armory_door.name = "ArmoryDoor"
		armory_door.width = DOORWAY
		armory_door.wall_thickness = thickness
		armory_door.locked = true
		armory_door.key_id = armory_key
		armory_door.position = Vector3(0.6, 0.0, north)
		add_child(armory_door)
		built_doors.append(armory_door)
	_room("douches", s, armory, inside.end.x, inside.position.y, north)
	_room("cantine", s, inside.position.x, kitchen, south, inside.end.y)
	_room("cuisine", s, kitchen, inside.end.x, south, inside.end.y)
	var body := _furniture_body(s)
	# Armurerie : râteliers d'armes contre le mur nord, caisses de munitions,
	# établi ; de quoi se ravitailler.
	for k in 4:
		var rack := Vector2(east + 1.0 + k * 1.7, inside.position.y + 0.3)
		_piece(body, s, "dark", rack, Vector3(1.5, 1.8, 0.4))
		for g in 4:
			_piece(body, s, "green", rack + Vector2(-0.5 + g * 0.33, 0.24), Vector3(0.08, 1.1, 0.06), 0.4, false)
	_piece(body, s, "green", Vector2(armory - 0.6, -7.6), Vector3(0.8, 0.5, 1.2))
	_piece(body, s, "green", Vector2(armory - 0.6, -7.6), Vector3(0.7, 0.4, 1.0), 0.5, false)
	if not Engine.is_editor_hint():
		for i in ARMORY_SUPPLIES.size():
			var spec: Array = ARMORY_SUPPLIES[i]
			var pickup := SupplyPickup.new()
			pickup.name = "ArmorySupply%d" % i
			pickup.kind = spec[0]
			pickup.amount = spec[1]
			var at: Vector2 = spec[2]
			pickup.position = Vector3(at.x, 0.0, at.y)
			add_child(pickup)
	# Douches : cabines le long du mur nord, cloisons carrelées ; bancs et
	# casiers du vestiaire.
	var stall := 1.3
	var x := armory + 1.6
	while x + stall <= inside.end.x - 0.2:
		_piece(body, s, "tile", Vector2(x, inside.position.y + 0.55), Vector3(0.08, 2.0, 1.1))
		_piece(body, s, "metal", Vector2(x + stall * 0.5, inside.position.y + 0.12), Vector3(0.15, 0.1, 0.15), 2.0, false)
		_piece(body, s, "tile", Vector2(x + stall * 0.5, inside.position.y + 0.55), Vector3(stall - 0.1, 0.04, 1.0), 0.0, false)
		x += stall
	_piece(body, s, "tile", Vector2(x, inside.position.y + 0.55), Vector3(0.08, 2.0, 1.1))
	_lockers(body, s, Vector2(armory + 0.45, (inside.position.y + north) * 0.5), 2.4, false)
	_bench(body, s, Vector2(armory + 2.0, north - 1.8), Vector2(1.6, 0.4))
	# Cantine : six tables et leurs bancs, comptoir de service.
	for tx: float in [-9.0, -5.5, -2.0]:
		for tz: float in [0.5, 6.5]:
			_table(body, s, Vector2(tx, tz), Vector2(1.0, 3.0))
			_bench(body, s, Vector2(tx - 0.8, tz), Vector2(0.35, 3.0))
			_bench(body, s, Vector2(tx + 0.8, tz), Vector2(0.35, 3.0))
	_piece(body, s, "metal", Vector2(kitchen - 0.7, 6.0), Vector3(0.8, 1.0, 4.5))
	# Cuisine : fourneaux contre le mur est, îlot, réfrigérateurs.
	_piece(body, s, "metal", Vector2(inside.end.x - 0.45, 0.5), Vector3(0.8, 0.9, 5.0))
	_piece(body, s, "dark", Vector2(inside.end.x - 0.45, -0.5), Vector3(0.7, 0.05, 2.0), 0.9, false)
	_piece(body, s, "metal", Vector2(8.0, 5.0), Vector3(2.4, 0.9, 1.2))
	for k in 3:
		_piece(body, s, "white", Vector2(inside.end.x - 0.45, 7.5 + k * 0.9), Vector3(0.75, 1.9, 0.8))


## Premier étage : chambres 1 et 2 (nord), dortoir, chambres 3 et 4 (sud).
func _build_storey1() -> void:
	var s := 1
	var inside := _interior()
	var east := _stair_east()
	var north := _north()
	var south := north + CORRIDOR_WIDTH
	var split := 4.3
	_layout(s, [0.6, 8.0], [-8.0, -2.0, 4.4, 9.3], [split], [2.0, 6.85])
	_room("chambre 1", s, east, split, inside.position.y, north)
	_room("chambre 2", s, split, inside.end.x, inside.position.y, north)
	_room("dortoir", s, inside.position.x, 2.0, south, inside.end.y)
	_room("chambre 3", s, 2.0, 6.85, south, inside.end.y)
	_room("infirmerie", s, 6.85, inside.end.x, south, inside.end.y)
	var body := _furniture_body(s)
	# Chambres du nord : lit contre le mur nord, bureau, armoire.
	for x0: float in [east, split]:
		_bed(body, s, Vector2(x0 + 1.4, inside.position.y + 0.55), true)
		_table(body, s, Vector2(x0 + 4.6, inside.position.y + 0.5), Vector2(1.2, 0.6))
		_piece(body, s, "wood", Vector2(x0 + 6.6, inside.position.y + 0.4), Vector3(0.9, 2.0, 0.6))
	# Dortoir : deux rangées de couchettes superposées, casiers.
	for bx: float in [-10.9, -5.8]:
		for bz: float in [-1.5, 2.0, 5.5, 9.0]:
			_bunk(body, s, Vector2(bx, bz))
	_lockers(body, s, Vector2(1.5, 4.0), 4.0, false)
	_table(body, s, Vector2(-3.0, 7.0), Vector2(1.0, 2.0))
	# Chambre du sud : lit au fond, bureau, armoire.
	var cx := 2.0 + 2.42
	_bed(body, s, Vector2(cx - 1.0, inside.end.y - 1.2), false)
	_table(body, s, Vector2(cx + 1.4, 2.0), Vector2(0.6, 1.2))
	_piece(body, s, "wood", Vector2(cx + 1.6, 6.5), Vector3(0.6, 2.0, 0.9))
	# Infirmerie : lit médical, paillasse, armoire à pharmacie (croix rouge).
	var ix := 6.85 + 2.42
	_piece(body, s, "metal", Vector2(ix - 1.0, inside.end.y - 1.2), Vector3(0.9, 0.7, 2.0))
	_piece(body, s, "white", Vector2(ix - 1.0, inside.end.y - 1.2), Vector3(0.85, 0.1, 1.95), 0.7, false)
	_table(body, s, Vector2(ix + 1.4, 2.0), Vector2(0.6, 1.2), "white")
	_piece(body, s, "white", Vector2(ix + 1.6, INFIRMARY_CABINET_Z), Vector3(0.6, 2.0, 0.9))
	_piece(body, s, "red", Vector2(ix + 1.29, INFIRMARY_CABINET_Z), Vector3(0.02, 0.5, 0.14), 1.25, false)
	_piece(body, s, "red", Vector2(ix + 1.29, INFIRMARY_CABINET_Z), Vector3(0.02, 0.14, 0.5), 1.43, false)
	var infirmary := Infirmary.new()
	infirmary.name = "Infirmary"
	add_child(infirmary)
	infirmary.position = Vector3(ix + 0.75, s * storey_height, INFIRMARY_CABINET_Z)


## Second étage : transmissions (nord), salle de commandement et salle de
## repos (sud).
func _build_storey2() -> void:
	var s := 2
	var inside := _interior()
	var east := _stair_east()
	var north := _north()
	var south := north + CORRIDOR_WIDTH
	var split := 3.0
	_layout(s, [4.0], [-8.0, -1.0, 7.0], [], [split])
	_room("transmissions", s, east, inside.end.x, inside.position.y, north)
	_room("salle de commandement", s, inside.position.x, split, south, inside.end.y)
	_room("salle de repos", s, split, inside.end.x, south, inside.end.y)
	var body := _furniture_body(s)
	# Transmissions : pupitres radio le long du mur nord, baies.
	_console(body, s, Vector2(3.5, inside.position.y + 0.45), true, 6.0)
	for k in 3:
		_piece(body, s, "dark", Vector2(8.0 + k * 1.1, inside.position.y + 0.4), Vector3(0.8, 2.0, 0.6))
	# Commandement : table des cartes, pupitres le long des murs ouest et
	# sud, grand écran.
	_table(body, s, Vector2(-4.5, 3.5), Vector2(4.0, 2.4), "green")
	_console(body, s, Vector2(inside.position.x + 0.45, 3.5), false, 9.0)
	_console(body, s, Vector2(-4.5, inside.end.y - 0.45), true, 8.0)
	_piece(body, s, "screen", Vector2(-4.5, inside.end.y - 0.05), Vector3(5.0, 1.6, 0.05), 1.4, false)
	# Salle de repos : canapés, table basse, télévision, billard.
	_piece(body, s, "red", Vector2(7.3, inside.end.y - 0.55), Vector3(3.2, 0.8, 0.9))
	_piece(body, s, "red", Vector2(inside.end.x - 0.55, 6.5), Vector3(0.9, 0.8, 2.6))
	_piece(body, s, "wood", Vector2(7.3, 7.6), Vector3(1.6, 0.4, 0.8))
	_piece(body, s, "dark", Vector2(7.3, south + 0.3), Vector3(1.8, 1.0, 0.1), 1.0, false)
	_piece(body, s, "green", Vector2(7.3, 1.5), Vector3(1.3, 0.85, 2.4))

@tool
class_name RequinInterior
extends ShipInterior
## Aménagement intérieur du Requin (`RequinShip`), sur deux niveaux reliés
## par deux escaliers, plus la soute :
##
## - pont principal (`Main`, `RequinModel.MAIN`) : un couloir axial dessert
##   à bâbord l'infirmerie, quatre cabines de deux couchettes et les
##   sanitaires ; à tribord la cuisine, le carré et la salle de repos. Au
##   fond, un couloir transversal mène à la soute (trois Stingray sur leurs
##   ascenseurs, établis, caisses, fûts) et à l'escalier qui monte ;
## - pont de la passerelle (`Bridge`, `RequinModel.BRIDGE`) : le poste de
##   commandement derrière le vitrage avant, la salle des opérations, la
##   cabine du commandant, les transmissions, la salle de briefing ; au fond,
##   l'escalier qui monte au pont d'envol.
##
## Le visible est réuni en `Main`, `MainTops`, `Bridge`, `BridgeTops`
## (`ShipInterior._finish`) ; volumes solides dans `solids`.
##
## Repère : celui du navire (`RequinModel`).

const MAIN := RequinModel.MAIN
const BRIDGE := RequinModel.BRIDGE
## Hauteur des cloisons d'un niveau (sous la dalle du dessus).
const MAIN_WALL := BRIDGE - MAIN - 0.3
const BRIDGE_WALL := RequinModel.TOP - BRIDGE - 0.3
## Pont principal : demi-largeur intérieure, avant ; passerelle : idem.
const MAIN_HALF := 22.0
const MAIN_FRONT := -47.0
const BRIDGE_HALF := 21.5
const BRIDGE_FRONT := -46.0
## Cloison entre les quartiers et la soute ; couloir transversal (z).
const HOLD_WALL := RequinModel.HOUSE_BACK
const CROSS := 4.0
## Soute : demi-largeur, fond.
const HOLD_HALF := 23.0
const HOLD_BACK := 88.0
const CORRIDOR := 1.5


func build() -> void:
	_materials = {
		&"wall": _plain(Color(0.62, 0.65, 0.66), 0.85, 0.15), &"steel": _plain(Color(0.45, 0.47, 0.48), 0.4, 0.7),
		&"dark": _plain(Color(0.08, 0.09, 0.1), 0.7, 0.3), &"orange": _plain(Color(0.3, 0.33, 0.36), 0.6, 0.3),
		&"yellow": _plain(Color(0.85, 0.68, 0.15), 0.6, 0.2), &"white": _plain(Color(0.88, 0.9, 0.9), 0.5, 0.1),
		&"floor": _plain(Color(0.3, 0.36, 0.33), 0.9, 0.1), &"hold": _plain(Color(0.36, 0.38, 0.38), 0.9, 0.3),
		&"blue": _plain(Color(0.2, 0.28, 0.38), 0.8, 0.1), &"blanket": _plain(Color(0.25, 0.3, 0.22), 1.0, 0.0),
		&"wood": _plain(Color(0.38, 0.28, 0.18), 0.75, 0.0), &"clinic": _plain(Color(0.75, 0.85, 0.88), 0.6, 0.1),
		&"red_cloth": _plain(Color(0.45, 0.14, 0.11), 1.0, 0.0), &"green": _plain(Color(0.24, 0.36, 0.2), 0.9, 0.0),
		&"drum": _plain(Color(0.2, 0.32, 0.22), 0.6, 0.4), &"crate": _plain(Color(0.42, 0.36, 0.24), 0.9, 0.0),
		&"lamp": _glow(Color(1.0, 0.9, 0.7)), &"cyan": _glow(Color(0.25, 0.75, 0.95)), &"amber": _glow(Color(1.0, 0.62, 0.15)),
		&"alarm": _glow(Color(1.0, 0.15, 0.1)), &"reactor": _glow(Color(0.3, 1.0, 0.4)),
	}
	_build_quarters()
	_build_hold()
	_finish("Main")
	_build_bridge()
	_finish("Bridge")


# --- Pont principal -------------------------------------------------------------

func _build_quarters() -> void:
	var y := MAIN
	var h := MAIN_WALL
	# Enveloppe : avant (porte sur la plage avant), flancs.
	_wall(y, Vector2(-MAIN_HALF, MAIN_FRONT), Vector2(MAIN_HALF, MAIN_FRONT), h, [MAIN_HALF])
	for side: float in [-1.0, 1.0]:
		_wall(y, Vector2(side * MAIN_HALF, MAIN_FRONT), Vector2(side * MAIN_HALF, HOLD_WALL), h)
	# Cloison de la soute : deux portes sur le couloir transversal.
	_wall(y, Vector2(-MAIN_HALF, HOLD_WALL), Vector2(MAIN_HALF, HOLD_WALL), h, [MAIN_HALF - 6.0, MAIN_HALF + 6.0])
	# Couloir axial.
	_wall(y, Vector2(-CORRIDOR, MAIN_FRONT), Vector2(-CORRIDOR, CROSS), h, [5.0, 13.0, 19.0, 25.0, 31.0, 42.5])
	_wall(y, Vector2(CORRIDOR, MAIN_FRONT), Vector2(CORRIDOR, CROSS), h, [6.0, 18.0, 28.0, 42.5])
	# Fond des pièces, sur le couloir transversal.
	_wall(y, Vector2(-MAIN_HALF, CROSS), Vector2(-CORRIDOR, CROSS), h)
	_wall(y, Vector2(CORRIDOR, CROSS), Vector2(MAIN_HALF, CROSS), h)
	# Bâbord : infirmerie, quatre cabines, sanitaires.
	for z: float in [-37.0, -31.0, -25.0, -19.0, -13.0]:
		_wall(y, Vector2(-MAIN_HALF, z), Vector2(-CORRIDOR, z), h)
	# Tribord : cuisine (porte sur le carré), carré, salle de repos.
	_wall(y, Vector2(CORRIDOR, -35.0), Vector2(MAIN_HALF, -35.0), h, [10.5])
	_wall(y, Vector2(CORRIDOR, -13.0), Vector2(MAIN_HALF, -13.0), h)
	_build_infirmary(y)
	for k in 4:
		_build_cabin(y, -37.0 + k * 6.0)
	_build_washroom(y)
	_build_galley(y)
	_build_mess(y)
	_build_lounge(y)
	_build_stair(y, 1.0)
	_sign("INFIRMERIE", Vector3(-CORRIDOR - 0.15, y + 2.6, -42.0), -PI * 0.5)
	_sign("CARRÉ", Vector3(CORRIDOR + 0.15, y + 2.6, -24.0), PI * 0.5)
	_sign("SOUTE", Vector3(0.0, y + 2.9, HOLD_WALL - 0.15), PI)
	_ceiling(y + h, Rect2(-MAIN_HALF, MAIN_FRONT, 2.0 * MAIN_HALF, HOLD_WALL - MAIN_FRONT))


func _build_infirmary(y: float) -> void:
	for z: float in [-44.5, -40.0]:
		_put(&"steel", Vector3(-17.5, y, z), Vector3(2.1, 0.55, 1.0), true)
		_put(&"white", Vector3(-17.5, y + 0.55, z), Vector3(2.0, 0.15, 0.9))
		_put(&"clinic", Vector3(-18.3, y + 0.7, z), Vector3(0.4, 0.12, 0.7))
	_put(&"clinic", Vector3(-21.5, y, -41.0), Vector3(0.6, 2.0, 3.0), true)
	_put(&"alarm", Vector3(-21.15, y + 1.6, -41.0), Vector3(0.05, 0.3, 0.3))
	_put(&"white", Vector3(-6.0, y, -45.8), Vector3(3.0, 0.9, 0.8), true)


func _build_cabin(y: float, z0: float) -> void:
	# Deux couchettes superposées contre le mur extérieur, un casier, un
	# bureau.
	for dz: float in [1.2, 4.8]:
		var z := z0 + dz
		_put(&"steel", Vector3(-19.5, y, z), Vector3(4.0, 0.45, 1.0), true)
		_put(&"blanket", Vector3(-19.5, y + 0.45, z), Vector3(3.9, 0.18, 0.9))
		_put(&"steel", Vector3(-19.5, y + 1.4, z), Vector3(4.0, 0.08, 1.0))
		_put(&"blanket", Vector3(-19.5, y + 1.48, z), Vector3(3.9, 0.15, 0.9))
	_put(&"steel", Vector3(-3.0, y, z0 + 1.0), Vector3(1.6, 2.0, 0.7), true)
	_put(&"wood", Vector3(-11.0, y, z0 + 3.0), Vector3(1.2, 0.75, 1.8), true)
	_seat(Vector3(-10.0, y, z0 + 3.0), -PI * 0.5, &"blue")


func _build_washroom(y: float) -> void:
	for k in 4:
		var z := -11.5 + k * 2.4
		_put(&"white", Vector3(-21.0, y, z), Vector3(1.6, 0.1, 1.9))
		_put(&"clinic", Vector3(-19.9, y, z), Vector3(0.08, 2.0, 1.9), false)
	for k in 3:
		_put(&"white", Vector3(-9.0 + k * 2.2, y, 3.3), Vector3(1.4, 0.9, 0.6), true)


func _build_galley(y: float) -> void:
	_put(&"steel", Vector3(12.0, y, -46.3), Vector3(18.0, 0.9, 0.9), true)
	_put(&"dark", Vector3(8.0, y + 0.9, -46.3), Vector3(3.0, 0.05, 0.8))
	_put(&"steel", Vector3(21.3, y, -41.0), Vector3(0.9, 0.9, 10.0), true)
	_put(&"steel", Vector3(12.0, y, -40.5), Vector3(8.0, 0.9, 1.6), true)
	_put(&"white", Vector3(20.8, y, -36.2), Vector3(1.6, 2.1, 1.0), true)


func _build_mess(y: float) -> void:
	for row in 2:
		for col in 2:
			var at := Vector3(6.5 + col * 8.5, y, -30.5 + row * 9.0)
			_put(&"wood", at, Vector3(6.0, 0.75, 1.2), true)
			for side: float in [-1.0, 1.0]:
				_put(&"blue", at + Vector3(0, 0, side * 1.1), Vector3(6.0, 0.45, 0.45), true)
	_put(&"steel", Vector3(21.3, y, -24.0), Vector3(0.9, 1.0, 6.0), true)


func _build_lounge(y: float) -> void:
	_put(&"red_cloth", Vector3(12.0, y, -3.0), Vector3(6.0, 0.8, 1.0), true)
	_put(&"red_cloth", Vector3(15.5, y, -6.5), Vector3(1.0, 0.8, 5.0), true)
	_put(&"wood", Vector3(11.5, y, -6.5), Vector3(3.0, 0.45, 2.0), true)
	_put(&"dark", Vector3(12.0, y, -12.3), Vector3(3.0, 1.0, 0.5), true)
	_put(&"cyan", Vector3(12.0, y + 1.2, -12.45), Vector3(2.6, 1.4, 0.05))


## Escalier du couloir transversal (`up` : +1 vers tribord, -1 vers
## bâbord), du sol `y` au niveau du dessus : une rampe que la navigation
## suit, des marches dessinées.
func _build_stair(y: float, up: float) -> void:
	var rise := (BRIDGE - MAIN) if y < BRIDGE else (RequinModel.TOP - BRIDGE)
	var foot: float = RequinShip.STAIR_FOOT_X * up
	var head: float = RequinShip.STAIR_HEAD_X * up
	var z := RequinShip.STAIR_Z
	var steps := 14
	for k in steps:
		var x := lerpf(foot, head, (k + 0.5) / steps)
		_put(&"steel", Vector3(x, y + rise * k / steps, z), Vector3(absf(head - foot) / steps + 0.02, rise / steps, RequinShip.STAIR_WIDTH))
	# Main courante côté couloir.
	_cylinder(&"yellow", Vector3(foot, y + RAIL, z - RequinShip.STAIR_WIDTH * 0.5 - 0.05), Vector3(head, y + rise + RAIL, z - RequinShip.STAIR_WIDTH * 0.5 - 0.05), 0.04, 6)


## Plafond (bas de la dalle du dessus), en vue de côté seulement.
func _ceiling(y: float, area: Rect2) -> void:
	_top(&"wall", Vector3(area.get_center().x, y + 0.05, area.get_center().y), Vector3(area.size.x, 0.1, area.size.y))
	var z := area.position.y + 4.0
	while z < area.end.y:
		_top(&"lamp", Vector3(0.0, y - 0.03, z), Vector3(0.4, 0.05, 1.6))
		z += 8.0


# --- Soute ----------------------------------------------------------------------

func _build_hold() -> void:
	var y := MAIN
	var h := RequinModel.TOP - MAIN - 0.35
	for side: float in [-1.0, 1.0]:
		_wall(y, Vector2(side * HOLD_HALF, HOLD_WALL), Vector2(side * HOLD_HALF, HOLD_BACK), h, [], &"hold")
	_wall(y, Vector2(-HOLD_HALF, HOLD_BACK), Vector2(HOLD_HALF, HOLD_BACK), h, [], &"hold")
	# Marquage au sol des ascenseurs, bandes de sécurité.
	for z: float in RequinShip.LIFT_Z:
		var half: Vector2 = RequinShip.LIFT_SIZE * 0.5
		for side: float in [-1.0, 1.0]:
			_put(&"yellow", Vector3(side * (half.x + 0.4), y, z), Vector3(0.3, 0.02, RequinShip.LIFT_SIZE.y + 1.1))
			_put(&"yellow", Vector3(0.0, y, z + side * (half.y + 0.4)), Vector3(RequinShip.LIFT_SIZE.x + 1.1, 0.02, 0.3))
		# Feu tournant d'ascenseur.
		_put(&"amber", Vector3(-half.x - 1.2, y, z - half.y), Vector3(0.3, 2.4, 0.3))
	# Bâbord : atelier (établis, étagères).
	for k in 3:
		var z := 22.0 + k * 22.0
		_put(&"steel", Vector3(-21.8, y, z), Vector3(1.2, 0.95, 6.0), true)
		_put(&"dark", Vector3(-21.8, y + 0.95, z - 1.5), Vector3(0.8, 0.4, 0.6))
		_shelf(Vector3(-22.4, y, z + 6.5), 5.0, Vector3(0, 0, 1), [&"crate", &"drum", &"steel"])
	# Tribord : munitions et carburant (caisses, fûts).
	for k in 3:
		var z := 20.0 + k * 22.0
		for j in 2:
			for i in 2 - j:
				_put(&"crate", Vector3(19.0 + j * 1.4, y + i * 1.0, z), Vector3(1.3, 1.0, 1.3), true)
		for i in 4:
			_cylinder(&"drum", Vector3(21.6, y, z + 6.0 + i * 1.0), Vector3(21.6, y + 1.2, z + 6.0 + i * 1.0), 0.42, 10)
		_solid(Vector3(21.6, y + 0.6, z + 7.5), Vector3(1.0, 1.2, 4.0))
	# Chariot à munitions.
	_put(&"yellow", Vector3(13.0, y, 84.5), Vector3(2.4, 0.9, 1.4), true)
	_sign("ASCENSEUR 1", Vector3(-HOLD_HALF + 0.15, y + 3.0, RequinShip.LIFT_Z[0]), PI * 0.5)
	_sign("ASCENSEUR 2", Vector3(-HOLD_HALF + 0.15, y + 3.0, RequinShip.LIFT_Z[1]), PI * 0.5)
	_sign("ASCENSEUR 3", Vector3(-HOLD_HALF + 0.15, y + 3.0, RequinShip.LIFT_Z[2]), PI * 0.5)
	# Plafond de la soute : poutres et lampes.
	var z := HOLD_WALL + 6.0
	while z < HOLD_BACK:
		_top(&"steel", Vector3(0.0, y + h - 0.3, z), Vector3(2.0 * HOLD_HALF, 0.6, 0.4))
		for x: float in [-15.0, 15.0]:
			_top(&"lamp", Vector3(x, y + h - 0.65, z), Vector3(1.6, 0.08, 0.4))
		z += 11.0


# --- Pont de la passerelle -----------------------------------------------------------

func _build_bridge() -> void:
	var y := BRIDGE
	var h := BRIDGE_WALL
	# Plancher (le pont principal le voit par en dessous).
	for rect: Rect2 in RequinModel.split(Rect2(-BRIDGE_HALF - 0.5, BRIDGE_FRONT - 1.5, 2.0 * BRIDGE_HALF + 1.0, HOLD_WALL - BRIDGE_FRONT + 1.5), [RequinShip.stair_hole(1.0)]):
		_put(&"floor", Vector3(rect.get_center().x, y - 0.3, rect.get_center().y), Vector3(rect.size.x, 0.3, rect.size.y))
	# Enveloppe : vitrage avant (bas de cloison), flancs, fond (vide de la
	# soute derrière).
	_wall(y, Vector2(-BRIDGE_HALF, BRIDGE_FRONT), Vector2(BRIDGE_HALF, BRIDGE_FRONT), 1.0, [], &"dark")
	for side: float in [-1.0, 1.0]:
		_wall(y, Vector2(side * BRIDGE_HALF, BRIDGE_FRONT), Vector2(side * BRIDGE_HALF, HOLD_WALL), h)
	_wall(y, Vector2(-BRIDGE_HALF, HOLD_WALL), Vector2(BRIDGE_HALF, HOLD_WALL), h)
	# Poste de commandement | salle des opérations.
	_wall(y, Vector2(-BRIDGE_HALF, -30.0), Vector2(BRIDGE_HALF, -30.0), h, [BRIDGE_HALF])
	# Salle des opérations | couloir et pièces.
	_wall(y, Vector2(-BRIDGE_HALF, -18.0), Vector2(-CORRIDOR, -18.0), h)
	_wall(y, Vector2(CORRIDOR, -18.0), Vector2(BRIDGE_HALF, -18.0), h)
	_wall(y, Vector2(-CORRIDOR, -18.0), Vector2(-CORRIDOR, CROSS), h, [5.0, 16.0])
	_wall(y, Vector2(CORRIDOR, -18.0), Vector2(CORRIDOR, CROSS), h, [11.0])
	_wall(y, Vector2(-BRIDGE_HALF, -8.0), Vector2(-CORRIDOR, -8.0), h)
	_wall(y, Vector2(-BRIDGE_HALF, CROSS), Vector2(-CORRIDOR, CROSS), h)
	_wall(y, Vector2(CORRIDOR, CROSS), Vector2(BRIDGE_HALF, CROSS), h)
	_build_command_post(y)
	_build_operations(y)
	_build_captain(y)
	_build_radio(y)
	_build_briefing(y)
	_build_stair(y, -1.0)
	# Garde-corps autour de l'arrivée de l'escalier du dessous.
	var hole := RequinShip.stair_hole(1.0)
	_rail(Vector3(hole.position.x, y, hole.position.y), Vector3(hole.end.x, y, hole.position.y))
	_rail(Vector3(hole.position.x, y, hole.position.y), Vector3(hole.position.x, y, hole.end.y))
	_sign("POSTE DE COMMANDEMENT", Vector3(0.0, y + 2.6, -30.15), PI)
	_sign("OPÉRATIONS", Vector3(0.0, y + 2.6, -18.15), PI)
	_ceiling(y + h, Rect2(-BRIDGE_HALF, BRIDGE_FRONT, 2.0 * BRIDGE_HALF, HOLD_WALL - BRIDGE_FRONT))


## Passerelle : pupitres en arc face au vitrage, fauteuil du commandant,
## table à cartes, barre.
func _build_command_post(y: float) -> void:
	for k in 7:
		var x := -15.0 + k * 5.0
		_console(Vector3(x, y, -44.6 + absf(x) * 0.05), 3.6, -1.0, [&"cyan", &"amber", &"reactor"][k % 3])
	for x: float in [-10.0, -5.0, 5.0, 10.0]:
		_seat(Vector3(x, y, -42.6), 0.0, &"blue")
	# Barre et fauteuil du commandant, au milieu.
	_put(&"dark", Vector3(0.0, y, -41.8), Vector3(1.2, 1.1, 0.8), true)
	_cylinder(&"steel", Vector3(0, y + 1.3, -41.9), Vector3(0, y + 1.3, -42.3), 0.35, 12)
	_seat(Vector3(0.0, y, -38.0), 0.0, &"red_cloth")
	_put(&"wood", Vector3(-14.0, y, -34.0), Vector3(3.0, 1.0, 2.0), true)
	_put(&"white", Vector3(-14.0, y + 1.0, -34.0), Vector3(2.8, 0.02, 1.8))
	_put(&"steel", Vector3(16.0, y, -32.0), Vector3(5.0, 1.8, 0.8), true)


func _build_operations(y: float) -> void:
	# Table tactique lumineuse, écrans muraux, postes des opérateurs.
	_put(&"dark", Vector3(0.0, y, -24.0), Vector3(8.0, 0.95, 4.0), true)
	_put(&"cyan", Vector3(0.0, y + 0.95, -24.0), Vector3(7.6, 0.03, 3.6))
	for x: float in [-12.0, 12.0]:
		_put(&"dark", Vector3(x, y + 1.0, -29.6), Vector3(6.0, 2.2, 0.15))
		_put(&"cyan", Vector3(x, y + 1.1, -29.5), Vector3(5.6, 1.9, 0.05))
	for side: float in [-1.0, 1.0]:
		for k in 3:
			_console(Vector3(side * 19.5, y, -27.0 + k * 3.0), 2.2, 0.0, &"amber")


func _build_captain(y: float) -> void:
	_put(&"steel", Vector3(-19.0, y, -15.5), Vector3(4.0, 0.5, 2.0), true)
	_put(&"blue", Vector3(-19.0, y + 0.5, -15.5), Vector3(3.9, 0.2, 1.9))
	_put(&"wood", Vector3(-8.0, y, -12.0), Vector3(3.0, 0.75, 1.5), true)
	_seat(Vector3(-8.0, y, -10.8), PI, &"red_cloth")
	_put(&"steel", Vector3(-3.0, y, -16.8), Vector3(1.6, 2.0, 0.7), true)


func _build_radio(y: float) -> void:
	_shelf(Vector3(-21.0, y, -2.0), 9.0, Vector3(0, 0, 1), [&"dark", &"steel"])
	for k in 3:
		_console(Vector3(-12.0 + k * 3.5, y, -7.0), 2.6, 1.0, &"reactor")
		_seat(Vector3(-12.0 + k * 3.5, y, -5.6), PI, &"blue")


func _build_briefing(y: float) -> void:
	_put(&"wood", Vector3(12.0, y, -7.0), Vector3(3.0, 0.75, 12.0), true)
	for k in 5:
		for side: float in [-1.0, 1.0]:
			_seat(Vector3(12.0 + side * 2.2, y, -11.8 + k * 2.4), -side * PI * 0.5, &"blue")
	_put(&"dark", Vector3(12.0, y + 0.8, -17.7), Vector3(6.0, 2.4, 0.1))
	_put(&"white", Vector3(12.0, y + 0.9, -17.6), Vector3(5.6, 2.1, 0.05))

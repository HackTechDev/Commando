@tool
class_name SerenityInterior
extends ShipInterior
## Aménagement intérieur du Serenity (carte d'essai), d'après les plans et
## rendus de référence rangés avec le modèle. Quatre niveaux, tous reliés par
## des escaliers praticables :
##
## - `HOLD` : la soute et, derrière sa cloison, le salon des passagers,
##   l'infirmerie et six chambres ;
## - `WALK` : les passerelles de la soute et le pont qui la traverse ;
## - `MID` : le palier avant de la soute et les quartiers de l'équipage, sous
##   le couloir avant ;
## - `TOP` : le couloir avant, le réfectoire, le couloir arrière, la salle des
##   machines ; et, quelques marches plus haut (`BRIDGE`), la passerelle de
##   pilotage.
##
## On monte par l'avant (soute, passerelles, équipage, couloir) ou par la cage
## d'escalier arrière (salon, couloir arrière). Le visible est réuni en quatre
## parties (`Lower` : la soute, `Aft` : l'arrière du pont inférieur, `Mid`,
## `Upper`) ; les sols praticables sont dans `floors`.

const HOLD := 5.6
const WALK := 13.6
const MID := 20.0
const TOP := 26.4
const BRIDGE := 31.0
## Demi-largeur, avant, arrière de la soute ; seuil et demi-largeur de la
## porte-rampe.
const HALF := 12.2
const FRONT := -15.6
const BACK := 22.0
const DOOR_HALF := 7.2
const DOOR_TOP := 13.8
## Passerelles : largeur ; escaliers le long d'elles : largeur ; pont
## transversal (z).
const WALKWAY := 3.0
const INNER := HALF - WALKWAY
const STAIR := 2.4
const CROSS := Vector2(0.5, 3.0)
const LANDING := FRONT + 3.0
## Arrière, pont inférieur : demi-largeur, cloison des chambres, fond.
const AFT_HALF := 11.2
const DORMS := 43.0
const AFT_END := 58.0
## Cage d'escalier arrière (x de part et d'autre des deux volées, z).
const WELL := Rect2(-11.0, 23.2, 5.6, 19.4)
const WELL_FORE := 26.0
const WELL_AFT := 40.0
const CREW_HALF := 8.4
const CREW_END := -36.0
const AISLE := 1.4
## Pont supérieur : demi-largeurs du couloir avant, du réfectoire, du couloir
## arrière et des machines ; leurs limites (z).
const HALL_HALF := 4.0
const HALL_END := -50.0
const MESS_HALF := 9.6
const MESS := Vector2(-14.0, 22.0)
const REAR_HALF := 4.4
const ENGINE_HALF := 9.4
const ENGINE := Vector2(44.0, 60.0)
## Escalier du quartier de l'équipage, puis de la passerelle de pilotage.
const HATCH := -47.0
const HELM := Vector2(-76.0, -58.0)
const HELM_HALF := 7.4
## Place du pilote, derrière le siège de droite (repère bleu : tour de piste).
const PILOT := Vector3(3.4, BRIDGE, -69.4)
## Hauteur des salles.
const ROOM := 4.2
## Volumes occupés : la coque y est creusée (`tools/godot/serenity_scene.gd`)
## et l'on y est « à bord » (`Serenity.is_aboard`).
const ROOMS: Array[AABB] = [
	AABB(Vector3(-HALF, HOLD, FRONT), Vector3(HALF * 2.0, TOP - HOLD, BACK - FRONT)),
	AABB(Vector3(-AFT_HALF, HOLD, BACK), Vector3(AFT_HALF * 2.0, ROOM + 0.6, AFT_END - BACK)),
	AABB(Vector3(-11.2, HOLD, 23.0), Vector3(6.0, TOP - HOLD, 19.8)),
	AABB(Vector3(-CREW_HALF, MID, CREW_END), Vector3(CREW_HALF * 2.0, TOP - MID, FRONT - CREW_END)),
	AABB(Vector3(-1.6, MID, HATCH), Vector3(3.2, TOP - MID, CREW_END - HATCH)),
	AABB(Vector3(-HALL_HALF, TOP, HALL_END), Vector3(HALL_HALF * 2.0, ROOM, MESS.x - HALL_END)),
	AABB(Vector3(-MESS_HALF, TOP, MESS.x), Vector3(MESS_HALF * 2.0, 6.0, MESS.y - MESS.x)),
	AABB(Vector3(-REAR_HALF, TOP, MESS.y), Vector3(REAR_HALF * 2.0, ROOM, ENGINE.x - MESS.y)),
	AABB(Vector3(-11.2, TOP, 39.8), Vector3(7.0, ROOM, 3.0)),
	AABB(Vector3(-ENGINE_HALF, TOP, ENGINE.x), Vector3(ENGINE_HALF * 2.0, 7.0, ENGINE.y - ENGINE.x)),
	AABB(Vector3(-1.4, TOP, HELM.y), Vector3(2.8, BRIDGE - TOP + 3.0, HALL_END - HELM.y)),
	AABB(Vector3(-HELM_HALF, BRIDGE, HELM.x), Vector3(HELM_HALF * 2.0, 5.0, HELM.y - HELM.x)),
]

## Bouts de garde-corps à contourner au large : le navmesh y est écarté, sinon
## l'opérateur, tournant trop court, bute de face sur la rampe.
var turns: Array[Vector3] = []
## Sols praticables par partie : triangles.
var floors := {"Lower": PackedVector3Array(), "Aft": PackedVector3Array(), "Mid": PackedVector3Array(), "Upper": PackedVector3Array()}
var _level := "Lower"


func build() -> void:
	_materials = {
		# Soute : gris vert usé.
		&"hold": _plain(Color(0.25, 0.28, 0.27), 0.85, 0.3), &"rib": _plain(Color(0.16, 0.18, 0.18), 0.8, 0.35),
		&"plate": _plain(Color(0.3, 0.31, 0.3), 0.8, 0.35), &"skin": _plain(Color(0.53, 0.5, 0.45), 0.75, 0.3), &"grate": _plain(Color(0.24, 0.25, 0.26), 0.6, 0.6),
		# Salon et chambres : beiges.
		&"beige": _plain(Color(0.56, 0.5, 0.42), 0.9, 0.0), &"carpet": _plain(Color(0.36, 0.31, 0.26), 1.0, 0.0),
		# Couloirs, équipage et pilotage : bleu gris.
		&"blue": _plain(Color(0.2, 0.28, 0.35), 0.75, 0.3), &"blue_dark": _plain(Color(0.11, 0.16, 0.21), 0.75, 0.3),
		# Réfectoire : ocre et bois.
		&"ochre": _plain(Color(0.63, 0.52, 0.33), 0.9, 0.0), &"wood": _plain(Color(0.3, 0.21, 0.14), 0.75, 0.0), &"wood_light": _plain(Color(0.42, 0.33, 0.24), 0.8, 0.0),
		# Machines : rouge brique.
		&"brick": _plain(Color(0.33, 0.21, 0.18), 0.8, 0.25), &"rust": _plain(Color(0.43, 0.26, 0.19), 0.6, 0.45),
		&"wall": _plain(Color(0.46, 0.48, 0.47), 0.85, 0.2), &"steel": _plain(Color(0.45, 0.47, 0.48), 0.4, 0.7),
		&"dark": _plain(Color(0.08, 0.09, 0.1), 0.7, 0.3), &"orange": _plain(Color(0.34, 0.29, 0.24), 0.6, 0.3),
		&"yellow": _plain(Color(0.68, 0.55, 0.2), 0.6, 0.3), &"white": _plain(Color(0.85, 0.87, 0.87), 0.5, 0.1),
		&"clinic": _plain(Color(0.42, 0.55, 0.64), 0.6, 0.1), &"blanket": _plain(Color(0.2, 0.33, 0.42), 1.0, 0.0),
		&"red_cloth": _plain(Color(0.5, 0.16, 0.12), 1.0, 0.0), &"green": _plain(Color(0.24, 0.42, 0.2), 1.0, 0.0),
		&"violet": _plain(Color(0.38, 0.2, 0.4), 1.0, 0.0), &"cream": _plain(Color(0.76, 0.7, 0.55), 0.7, 0.1),
		&"copper": _plain(Color(0.65, 0.36, 0.2), 0.35, 0.8),
		&"lamp": _glow(Color(1.0, 0.86, 0.62)), &"cold": _glow(Color(0.75, 0.9, 1.0)), &"cyan": _glow(Color(0.25, 0.75, 0.95)),
		&"amber": _glow(Color(1.0, 0.62, 0.15)), &"reactor": _glow(Color(1.0, 0.45, 0.2)), &"alarm": _glow(Color(1.0, 0.15, 0.1)),
	}
	_build_hold()
	_finish("Lower")
	_level = "Aft"
	_build_aft_stairs()
	_build_lounge()
	_build_infirmary()
	_build_dorms()
	_finish("Aft")
	_level = "Mid"
	_build_crew()
	_finish("Mid")
	_level = "Upper"
	_build_fore_hall()
	_build_mess()
	_build_rear_hall()
	_build_engine_room()
	_build_helm()
	_finish("Upper")


# --- Outils -----------------------------------------------------------------

## Sol praticable et son plateau visible : `area` en (x, z).
func _deck(key: StringName, area: Rect2, y: float, thick: float = 0.2) -> void:
	var center := area.get_center()
	_box(key, Vector3(center.x, y - thick * 0.5, center.y), Vector3(area.size.x, thick, area.size.y))
	_floor(Vector3(area.position.x, y, area.position.y), Vector3(area.end.x, y, area.position.y), Vector3(area.end.x, y, area.end.y), Vector3(area.position.x, y, area.end.y))


## Face praticable, tournée vers le haut.
func _floor(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var faces: PackedVector3Array = floors[_level]
	for tri: Array in [[a, b, c], [a, c, d]]:
		var up: bool = ((tri[1] as Vector3) - tri[0]).cross((tri[2] as Vector3) - tri[0]).y > 0.0
		faces.append_array([tri[0], tri[2], tri[1]] if up else tri)
	floors[_level] = faces


## Escalier droit de `foot` à `head` (milieu des marches extrêmes), le long de
## Z : marches ajourées, limons et garde-corps des côtés voulus.
func _stairs(foot: Vector3, head: Vector3, width: float, rails: Array = [-1.0, 1.0], key: StringName = &"grate") -> void:
	var rise := head.y - foot.y
	var steps := roundi(rise / 0.25)
	for i in steps:
		var at := foot.lerp(head, (i + 0.5) / steps)
		_box(key, Vector3(at.x, foot.y + rise * (i + 1) / steps - 0.04, at.z), Vector3(width, 0.08, absf(head.z - foot.z) / steps * 1.05))
	var across := Vector3(width * 0.5, 0.0, 0.0)
	_floor(foot - across, foot + across, head + across, head - across)
	for side: float in [-1.0, 1.0]:
		var a := foot + across * side
		var b := head + across * side
		_cylinder(&"rib", a - Vector3.UP * 0.08, b - Vector3.UP * 0.08, 0.13, 6)
		if side in rails:
			_rail(a, b)
			# Collision plus courte que la rampe : inclinée, elle dépasserait sur
			# les paliers et coincerait qui tourne à l'angle.
			slopes.append([(a + b) * 0.5 + Vector3.UP * RAIL * 0.5, Vector3(0.08, RAIL, a.distance_to(b) - RAIL * 1.6), atan(rise / (foot.z - head.z))])


## Plafond solide sans rien de visible (verrières) : `OcclusionFader` sait
## ainsi que le vaisseau cache l'équipe.
func _roof(area: Rect2, y: float) -> void:
	var center := area.get_center()
	_solid(Vector3(center.x, y + 0.15, center.y), Vector3(area.size.x, 0.3, area.size.y))


## Plafond à la hauteur `y`, avec ses poutres.
func _ceiling(key: StringName, area: Rect2, y: float, beams: int = 0) -> void:
	var center := area.get_center()
	_top(key, Vector3(center.x, y + 0.05, center.y), Vector3(area.size.x, 0.1, area.size.y))
	_roof(area, y)
	for n in beams:
		_top(&"rib", Vector3(center.x, y - 0.12, area.position.y + area.size.y * (n + 0.5) / beams), Vector3(area.size.x, 0.24, 0.22))


## Encadrement ovale d'un sas, autour d'une porte percée dans une cloison
## perpendiculaire à Z.
func _hatch(at: Vector3, key: StringName = &"steel") -> void:
	var last := Vector3.ZERO
	for i in 25:
		var angle := TAU * i / 24.0
		var point := at + Vector3(cos(angle) * 1.12, 1.25 + sin(angle) * 1.4, 0.0)
		if i > 0 and point.y > at.y + CUT and last.y > at.y + CUT - 0.4:
			var middle := (point + last) * 0.5
			_top(key, middle, (point - last).abs() + Vector3(0.12, 0.12, 0.42))
		last = point
	for side: float in [-1.0, 1.0]:
		_put(key, at + Vector3(side * 1.02, 0, 0), Vector3(0.16, CUT, 0.42))


## Placards muraux à tiroirs le long de Z, contre le flanc `side`.
func _lockers(x: float, z0: float, z1: float, y: float, side: float, key: StringName, front: StringName, height: float = 2.4) -> void:
	var count := maxi(1, roundi((z1 - z0) / 1.3))
	var step := (z1 - z0) / count
	_solid(Vector3(x, y + height * 0.5, (z0 + z1) * 0.5), Vector3(0.6, height, z1 - z0))
	for n in count:
		var z := z0 + step * (n + 0.5)
		_put(key, Vector3(x, y, z), Vector3(0.6, CUT, step))
		_top(key, Vector3(x, y + (CUT + height) * 0.5, z), Vector3(0.6, height - CUT, step))
		for row in 3:
			var h := 0.35 + row * 0.8
			var part := [Vector3(x - side * 0.32, y + h, z), Vector3(0.05, 0.6, step * 0.84)]
			var pull := [Vector3(x - side * 0.36, y + h + 0.18, z), Vector3(0.05, 0.05, 0.3)]
			if h < CUT - 0.3:
				_box(front, part[0], part[1])
				_box(&"steel", pull[0], pull[1])
			else:
				_top(front, part[0], part[1])
				_top(&"steel", pull[0], pull[1])


## Lit : cadre, matelas, couverture, oreiller ; tête du côté `head` (z).
func _bed(at: Vector3, cloth: StringName, head: float, size: Vector2 = Vector2(1.2, 2.2)) -> void:
	_put(&"wood", at, Vector3(size.x, 0.42, size.y))
	_put(&"white", at + Vector3.UP * 0.42, Vector3(size.x - 0.1, 0.16, size.y - 0.1))
	_put(cloth, at + Vector3(0, 0.58, -head * 0.3), Vector3(size.x - 0.04, 0.05, size.y * 0.7))
	_put(&"white", at + Vector3(0, 0.58, head * (size.y * 0.5 - 0.35)), Vector3(size.x * 0.6, 0.12, 0.38))
	_solid(at + Vector3.UP * 0.35, Vector3(size.x, 0.7, size.y))


func _chair(at: Vector3, toward: Vector3, key: StringName) -> void:
	var back := -toward.normalized()
	for x: float in [-0.18, 0.18]:
		for z: float in [-0.18, 0.18]:
			_put(key, at + Vector3(x, 0, z), Vector3(0.05, 0.44, 0.05))
	_put(key, at + Vector3.UP * 0.44, Vector3(0.46, 0.05, 0.46))
	_put(key, at + Vector3.UP * 0.49 + back * 0.21, Vector3(0.46, 0.5, 0.46) - back.abs() * 0.41)


## Canapé, dossier du côté `back` (vecteur unitaire).
func _sofa(at: Vector3, length: float, back: Vector3, key: StringName) -> void:
	var along := Vector3(absf(back.z), 0, absf(back.x))
	var deep := back.abs()
	_put(key, at, along * length + deep * 0.95 + Vector3(0, 0.42, 0), true)
	_put(key, at + back * 0.4 + Vector3.UP * 0.42, along * length + deep * 0.22 + Vector3(0, 0.5, 0))
	for end: float in [-0.5, 0.5]:
		_put(key, at + along * end * length + Vector3.UP * 0.42, along * 0.2 + deep * 0.9 + Vector3(0, 0.22, 0))
	for n in int(length / 0.9):
		_put(&"cream" if n % 2 else &"red_cloth", at + along * (-length * 0.5 + 0.6 + n * 0.9) + back * 0.2 + Vector3.UP * 0.42, along * 0.4 + deep * 0.14 + Vector3(0, 0.34, 0))


func _plant(at: Vector3, tall: float) -> void:
	_cylinder(&"rust", at, at + Vector3.UP * 0.35, 0.22, 10)
	for n in 7:
		var lean := Vector3(cos(n * 2.4), 0, sin(n * 2.4)) * 0.3 * tall
		_cylinder(&"green", at + Vector3.UP * 0.3, at + lean + Vector3.UP * (0.4 + tall * (0.6 + 0.08 * n)), 0.05, 5)


# --- Soute ------------------------------------------------------------------

func _build_hold() -> void:
	var height := TOP - HOLD - 0.3
	var depth := BACK - FRONT
	var middle := (FRONT + BACK) * 0.5
	var back := BACK - WALKWAY
	var x := INNER - STAIR * 0.5
	_deck(&"plate", Rect2(-HALF, FRONT, HALF * 2.0, depth), HOLD)
	# Flancs : panneaux, membrures, lisses, bandeaux lumineux, faux sas.
	for side: float in [-1.0, 1.0]:
		_wall(HOLD, Vector2(side * HALF, FRONT), Vector2(side * HALF, BACK), height, [], &"hold")
		for n in 10:
			var z := FRONT + 1.6 + n * 3.84
			_put(&"rib", Vector3(side * (HALF - 0.25), HOLD, z), Vector3(0.45, CUT, 0.5))
			_top(&"rib", Vector3(side * (HALF - 0.25), HOLD + (CUT + height) * 0.5, z), Vector3(0.45, height - CUT, 0.5))
			_top(&"lamp", Vector3(side * (HALF - 0.52), HOLD + 4.0, z), Vector3(0.06, 1.1, 0.2))
			_top(&"cold", Vector3(side * (HALF - 0.52), WALK + 3.0, z), Vector3(0.06, 0.8, 0.2))
			if n < 9:
				for row in 6:
					_top(&"plate" if (n + row) % 3 else &"rib", Vector3(side * (HALF - 0.14), HOLD + 2.2 + row * 3.0, z + 1.92), Vector3(0.1, 2.5, 2.7))
		for h: float in [6.5, 7.0, 16.6]:
			_top(&"copper" if h == 7.0 else &"steel", Vector3(side * (HALF - 0.55), HOLD + h, middle), Vector3(0.2, 0.2, depth))
		# Sas des navettes, au milieu de chaque passerelle : fermés.
		for part: Array in [[&"steel", 2.6, 0.24], [&"blue_dark", 2.1, 0.32], [&"steel", 0.5, 0.42]]:
			_top(part[0], Vector3(side * (HALF - 0.3), WALK + 1.4, 9.6), Vector3(part[2], part[1] * 1.05, part[1]))
		_top(&"alarm", Vector3(side * (HALF - 0.4), WALK + 3.1, 9.6), Vector3(0.2, 0.14, 0.4))
	# Coins avant, au ras de la coque : de sa couleur, vus du dehors.
	for side: float in [-1.0, 1.0]:
		_top(&"skin", Vector3(side * (HALF + 0.14), HOLD + 5.0, FRONT + 3.0), Vector3(0.06, 10.4, 6.5))
		_top(&"skin", Vector3(side * (DOOR_HALF + HALF) * 0.5, HOLD + 5.0, FRONT - 0.14), Vector3(HALF - DOOR_HALF + 0.3, 10.4, 0.06))
	# Cloison avant : porte-rampe en bas, quartiers de l'équipage en haut.
	for side: float in [-1.0, 1.0]:
		_wall(HOLD, Vector2(side * DOOR_HALF, FRONT), Vector2(side * HALF, FRONT), DOOR_TOP - HOLD, [], &"hold")
		_put(&"yellow", Vector3(side * (DOOR_HALF + 0.15), HOLD, FRONT + 0.15), Vector3(0.3, CUT, 0.4))
		_top(&"yellow", Vector3(side * (DOOR_HALF + 0.15), HOLD + 4.6, FRONT + 0.15), Vector3(0.3, 7.0, 0.4))
	_panel(HOLD, Vector2(-HALF, FRONT), Vector2(HALF, FRONT), DOOR_TOP - HOLD, MID - HOLD, &"hold")
	_wall(MID, Vector2(-HALF, FRONT), Vector2(HALF, FRONT), TOP - MID - 0.3, [HALF], &"hold")
	_hatch(Vector3(0, MID, FRONT))
	_sign("ÉQUIPAGE", Vector3(0, MID + 3.1, FRONT + 0.15), 0.0)
	# Cloison arrière : grand disque du générateur de gravité, porte du salon.
	_wall(HOLD, Vector2(-HALF, BACK), Vector2(HALF, BACK), height, [HALF], &"hold")
	_hatch(Vector3(0, HOLD, BACK))
	_sign("PASSAGERS", Vector3(0, HOLD + 3.1, BACK - 0.15), PI)
	var disc := Vector3(0, WALK + 5.0, BACK - 0.15)
	for part: Array in [[&"rib", 5.6, 0.1], [&"plate", 5.0, 0.2], [&"rib", 2.6, 0.3], [&"steel", 1.9, 0.45], [&"dark", 1.2, 0.6]]:
		_top_round(part[0], disc, disc + Vector3(0, 0, -part[2]), part[1])
	for n in 20:
		var ray := Vector3(cos(TAU * n / 20.0), sin(TAU * n / 20.0), 0)
		_top(&"steel", disc + ray * 3.8 + Vector3(0, 0, -0.25), ray.abs() * 2.0 + Vector3(0.14, 0.14, 0.1))
	_ceiling(&"hold", Rect2(-HALF, FRONT, HALF * 2.0, depth), TOP - 0.35, 9)
	# Passerelles en U, pont transversal et palier de l'équipage.
	for side: float in [-1.0, 1.0]:
		_deck(&"grate", Rect2(INNER if side > 0.0 else -HALF, FRONT, WALKWAY, depth), WALK)
		_rail(Vector3(side * INNER, WALK, FRONT + 0.2), Vector3(side * INNER, WALK, CROSS.x))
		_rail(Vector3(side * INNER, WALK, CROSS.y), Vector3(side * INNER, WALK, back))
		for n in 6:
			_cylinder(&"steel", Vector3(side * INNER, WALK - 0.2, FRONT + 3.0 + n * 6.0), Vector3(side * (HALF - 0.2), WALK - 2.6, FRONT + 3.0 + n * 6.0), 0.1, 6)
		# Du plancher aux passerelles, puis du pont transversal au palier.
		_stairs(Vector3(side * x, HOLD, 5.0), Vector3(side * x, WALK, back), STAIR)
		_stairs(Vector3(side * x, WALK, CROSS.x), Vector3(side * x, MID, LANDING), STAIR)
	for side: float in [-1.0, 1.0]:
		turns.append(Vector3(side * INNER, WALK, CROSS.y))
		for edge: float in [INNER, INNER - STAIR]:
			turns.append(Vector3(side * edge, WALK, back))
			turns.append(Vector3(side * edge, WALK, CROSS.x))
			turns.append(Vector3(side * edge, MID, LANDING))
	_deck(&"grate", Rect2(-INNER, back, INNER * 2.0, WALKWAY), WALK)
	_deck(&"grate", Rect2(-INNER, CROSS.x, INNER * 2.0, CROSS.y - CROSS.x), WALK)
	_deck(&"grate", Rect2(-HALF, FRONT, HALF * 2.0, WALKWAY), MID)
	var gap := INNER - STAIR
	_rail(Vector3(-gap, WALK, back), Vector3(gap, WALK, back))
	_rail(Vector3(-gap, WALK, CROSS.x), Vector3(gap, WALK, CROSS.x))
	_rail(Vector3(-INNER, WALK, CROSS.y), Vector3(INNER, WALK, CROSS.y))
	_rail(Vector3(-gap, MID, LANDING), Vector3(gap, MID, LANDING))
	for side: float in [-1.0, 1.0]:
		_rail(Vector3(side * INNER, MID, LANDING), Vector3(side * HALF, MID, LANDING))
	# Trappe et marquages au sol, anneaux d'arrimage.
	for edge: Array in [[Vector3(0, HOLD, -4.0), Vector3(4.4, 0.02, 0.14)], [Vector3(0, HOLD, 0.0), Vector3(4.4, 0.02, 0.14)], [Vector3(-2.2, HOLD, -2.0), Vector3(0.14, 0.02, 4.0)], [Vector3(2.2, HOLD, -2.0), Vector3(0.14, 0.02, 4.0)]]:
		_put(&"yellow", edge[0], edge[1])
	for side: float in [-1.0, 1.0]:
		for n in 8:
			_put(&"steel", Vector3(side * 5.6, HOLD, FRONT + 2.5 + n * 4.6), Vector3(0.3, 0.05, 0.3))
	# Palan sur rail, bouteilles, fûts, banc de musculation, établi, combinaisons.
	_top(&"yellow", Vector3(0, TOP - 1.0, middle), Vector3(0.4, 0.5, depth - 2.0))
	_top(&"dark", Vector3(0, TOP - 1.6, -8.0), Vector3(1.0, 0.8, 1.2))
	_top(&"steel", Vector3(0, TOP - 4.6, -8.0), Vector3(0.08, 5.4, 0.08))
	_top(&"yellow", Vector3(0, TOP - 7.4, -8.0), Vector3(0.35, 0.5, 0.2))
	for n in 6:
		var at := Vector3(11.2 - (n % 2) * 1.0, HOLD, -12.5 + (n / 2) * 1.05)
		_cylinder(&"rust" if n % 3 else &"blanket", at, at + Vector3.UP * 1.1, 0.45, 14)
		_solid(at + Vector3.UP * 0.55, Vector3(0.9, 1.1, 0.9))
	for n in 5:
		_cylinder(&"green" if n % 2 else &"white", Vector3(-11.4, HOLD, 14.0 + n * 0.55), Vector3(-11.4, HOLD + 1.6, 14.0 + n * 0.55), 0.21, 10)
	_solid(Vector3(-11.4, HOLD + 0.8, 15.1), Vector3(0.5, 1.6, 2.8))
	_put(&"dark", Vector3(-10.4, HOLD, -9.0), Vector3(0.5, 0.45, 1.6), true)
	_put(&"red_cloth", Vector3(-10.4, HOLD + 0.45, -9.0), Vector3(0.45, 0.1, 1.6))
	for side: float in [-1.0, 1.0]:
		_put(&"steel", Vector3(-10.4 + side * 0.5, HOLD, -9.6), Vector3(0.08, CUT, 0.08))
		_cylinder(&"dark", Vector3(-10.4 + side * 0.95, HOLD + 1.1, -9.6), Vector3(-10.4 + side * 0.8, HOLD + 1.1, -9.6), 0.3, 14)
	_cylinder(&"steel", Vector3(-11.4, HOLD + 1.1, -9.6), Vector3(-9.4, HOLD + 1.1, -9.6), 0.03, 6)
	_put(&"wood", Vector3(11.2, HOLD + 0.85, 12.0), Vector3(1.1, 0.1, 5.0))
	_put(&"steel", Vector3(11.2, HOLD, 12.0), Vector3(0.9, 0.85, 4.6), true)
	for n in 7:
		_put([&"rust", &"steel", &"yellow"][n % 3], Vector3(11.3, HOLD + 0.95, 9.9 + n * 0.68), Vector3(0.4, 0.12 + 0.06 * (n % 4), 0.35))
	for n in 4:
		var at := Vector3(-11.6, HOLD, 2.0 + n * 1.1)
		_put(&"rust" if n % 2 else &"cream", at + Vector3.UP * 0.35, Vector3(0.45, 1.1, 0.7))
		_top(&"white", at + Vector3.UP * 1.75, Vector3(0.42, 0.42, 0.42))
		_put(&"steel", at, Vector3(0.7, 0.3, 0.95))
	_solid(Vector3(-11.6, HOLD + 1.0, 3.65), Vector3(0.7, 2.0, 4.3))
	_console(Vector3(9.4, HOLD, FRONT + 0.7), 2.2, 1.0, &"amber")


## Cage d'escalier arrière : trois volées, du salon au couloir arrière.
func _build_aft_stairs() -> void:
	var right := WELL.end.x - 1.3
	var left := WELL.position.x + 1.3
	_stairs(Vector3(right, HOLD, WELL_FORE), Vector3(right, WALK, WELL_AFT), 2.4)
	_deck(&"grate", Rect2(WELL.position.x, WELL_AFT, WELL.size.x, WELL.end.y - WELL_AFT), WALK)
	_stairs(Vector3(left, WALK, WELL_AFT), Vector3(left, MID, WELL_FORE), 2.4)
	_deck(&"grate", Rect2(WELL.position.x, WELL.position.y, WELL.size.x, WELL_FORE - WELL.position.y), MID)
	_stairs(Vector3(right, MID, WELL_FORE), Vector3(right, TOP, WELL_AFT), 2.4)
	# Parois : ouverte sur le salon au pied des marches.
	var height := TOP - HOLD
	_wall(HOLD, Vector2(WELL.position.x - 0.1, WELL.position.y), Vector2(WELL.position.x - 0.1, WELL.end.y), height, [], &"beige")
	_wall(HOLD, Vector2(WELL.end.x + 0.1, WELL_FORE + 0.6), Vector2(WELL.end.x + 0.1, WELL.end.y), height, [], &"beige")
	_panel(HOLD, Vector2(WELL.end.x + 0.1, WELL.position.y), Vector2(WELL.end.x + 0.1, WELL_FORE + 0.6), ROOM, height, &"beige")
	_wall(HOLD, Vector2(WELL.position.x, WELL.end.y + 0.1), Vector2(WELL.end.x, WELL.end.y + 0.1), height, [], &"beige")
	_panel(HOLD, Vector2(WELL.position.x, WELL.position.y - 0.1), Vector2(WELL.end.x, WELL.position.y - 0.1), ROOM, height, &"beige")
	for n in 4:
		_top(&"lamp", Vector3(WELL.end.x - 0.05, HOLD + 3.0 + n * 5.4, 33.0), Vector3(0.08, 0.3, 1.0))


# --- Pont inférieur arrière -------------------------------------------------

func _build_lounge() -> void:
	_deck(&"carpet", Rect2(-AFT_HALF, BACK, AFT_HALF * 2.0, AFT_END - BACK), HOLD)
	_ceiling(&"beige", Rect2(WELL.end.x + 0.2, BACK + 0.1, AFT_HALF - WELL.end.x - 0.2, DORMS - BACK), HOLD + ROOM, 6)
	for side: float in [-1.0, 1.0]:
		_wall(HOLD, Vector2(side * AFT_HALF, BACK), Vector2(side * AFT_HALF, AFT_END), ROOM, [], &"beige")
	# Colonnes, appliques, tapis.
	for z: float in [27.0, 34.0, 41.0]:
		_put(&"wood", Vector3(2.7, HOLD, z), Vector3(0.35, CUT, 0.35), true)
		_top(&"wood", Vector3(2.7, HOLD + (CUT + ROOM) * 0.5, z), Vector3(0.35, ROOM - CUT, 0.35))
	for n in 4:
		_top(&"lamp", Vector3(-1.2, HOLD + ROOM - 0.05, 24.5 + n * 5.0), Vector3(1.2, 0.08, 0.5))
	_put(&"red_cloth", Vector3(-1.4, HOLD, 33.6), Vector3(4.6, 0.02, 6.4))
	_put(&"yellow", Vector3(-1.4, HOLD + 0.02, 33.6), Vector3(3.8, 0.01, 5.6))
	_put(&"red_cloth", Vector3(-1.4, HOLD + 0.03, 33.6), Vector3(3.5, 0.01, 5.3))
	# Canapés, fauteuil, table basse, lampadaire, livres.
	_sofa(Vector3(-4.3, HOLD, 33.6), 3.6, Vector3.LEFT, &"cream")
	_sofa(Vector3(-1.4, HOLD, 37.4), 2.6, Vector3.BACK, &"green")
	_put(&"wood", Vector3(-1.5, HOLD + 0.36, 33.6), Vector3(1.1, 0.07, 2.0))
	_put(&"wood", Vector3(-1.5, HOLD, 33.6), Vector3(0.7, 0.36, 1.5), true)
	for n in 3:
		_put([&"red_cloth", &"blanket", &"white"][n], Vector3(-1.6 + n * 0.1, HOLD + 0.43 + n * 0.05, 33.1), Vector3(0.36, 0.05, 0.5))
	_put(&"copper", Vector3(-1.4, HOLD + 0.43, 34.2), Vector3(0.14, 0.16, 0.14))
	_cylinder(&"dark", Vector3(-4.4, HOLD, 36.6), Vector3(-4.4, HOLD + 1.05, 36.6), 0.04, 6)
	_top(&"lamp", Vector3(-4.4, HOLD + 1.6, 36.6), Vector3(0.4, 0.4, 0.4))
	_plant(Vector3(-4.6, HOLD, 41.9), 1.3)
	_plant(Vector3(1.9, HOLD, 23.0), 1.0)
	_shelf(Vector3(-0.0 + 2.3, HOLD, 37.6), 3.4, Vector3.BACK, [&"red_cloth", &"wood_light", &"blanket", &"cream"])


## Infirmerie : cloison vitrée sur le salon, table d'opération au centre.
func _build_infirmary() -> void:
	var x0 := 3.2
	var z0 := BACK + 1.6
	var z1 := 38.0
	_wall(HOLD, Vector2(x0, z0), Vector2(AFT_HALF, z0), ROOM, [], &"clinic")
	_wall(HOLD, Vector2(x0, z1), Vector2(AFT_HALF, z1), ROOM, [], &"clinic")
	# Soubassement, porte, et baies vitrées (vides) entre des montants.
	_wall(HOLD, Vector2(x0, z0), Vector2(x0, z1), 1.3, [6.4], &"clinic")
	_solid(Vector3(x0, HOLD + 2.8, (z0 + 30.0 - 0.9) * 0.5), Vector3(WALL, 2.8, 29.1 - z0))
	_solid(Vector3(x0, HOLD + 2.8, (30.9 + z1) * 0.5), Vector3(WALL, 2.8, z1 - 30.9))
	_top(&"clinic", Vector3(x0, HOLD + 3.7, (z0 + z1) * 0.5), Vector3(WALL, 1.0, z1 - z0))
	for z: float in [z0 + 0.1, 26.3, 29.0, 31.0, 34.5, z1 - 0.1]:
		_top(&"steel", Vector3(x0, HOLD + 2.2, z), Vector3(0.26, 2.0, 0.2))
	_put(&"white", Vector3((x0 + AFT_HALF) * 0.5, HOLD, (z0 + z1) * 0.5), Vector3(AFT_HALF - x0 - 0.2, 0.03, z1 - z0 - 0.2))
	_top(&"cold", Vector3(7.2, HOLD + ROOM - 0.08, 30.8), Vector3(4.0, 0.08, 6.0))
	_sign("INFIRMERIE", Vector3(x0 - 0.15, HOLD + 3.7, 30.0), -PI * 0.5)
	var bed := Vector3(7.2, HOLD, 30.8)
	_cylinder(&"steel", bed, bed + Vector3.UP * 0.7, 0.3, 12)
	_put(&"blue", bed + Vector3.UP * 0.7, Vector3(0.95, 0.16, 2.3))
	_put(&"white", bed + Vector3(0, 0.86, -0.85), Vector3(0.6, 0.1, 0.4))
	_put(&"clinic", bed + Vector3(0, 0.86, 0.4), Vector3(0.9, 0.03, 1.3))
	_solid(bed + Vector3.UP * 0.5, Vector3(0.95, 1.0, 2.3))
	for n in 3:
		var arm := Vector3(cos(TAU * n / 3.0), 0, sin(TAU * n / 3.0))
		_top(&"steel", bed + Vector3.UP * 3.1 + arm * 0.5, arm.abs() * 1.0 + Vector3(0.07, 0.07, 0.07))
		_top(&"cold", bed + Vector3.UP * 2.9 + arm * 0.8, Vector3(0.45, 0.14, 0.45))
	_top(&"steel", bed + Vector3.UP * 3.6, Vector3(0.12, 1.0, 0.12))
	_put(&"steel", bed + Vector3(-1.3, 0, -0.7), Vector3(0.6, 0.85, 0.45), true)
	for n in 5:
		_put(&"white" if n % 2 else &"steel", bed + Vector3(-1.5 + n * 0.1, 0.85, -0.7), Vector3(0.04, 0.03, 0.25))
	_cylinder(&"steel", bed + Vector3(0.9, 0, -1.0), bed + Vector3(0.9, 1.05, -1.0), 0.03, 6)
	_top(&"cyan", bed + Vector3(0.9, 1.75, -1.0), Vector3(0.45, 0.35, 0.08))
	# Paillasse et vitrines le long du flanc, évier, couchette de garde.
	_put(&"clinic", Vector3(AFT_HALF - 0.5, HOLD, 30.0), Vector3(0.75, 0.9, 9.0), true)
	_put(&"steel", Vector3(AFT_HALF - 0.5, HOLD + 0.9, 30.0), Vector3(0.8, 0.05, 9.0))
	for n in 9:
		_put(&"steel", Vector3(AFT_HALF - 0.9, HOLD + 0.6, 26.0 + n), Vector3(0.04, 0.05, 0.4))
		_put([&"white", &"cyan", &"red_cloth", &"amber"][n % 4], Vector3(AFT_HALF - 0.45, HOLD + 0.95, 26.2 + n * 0.95), Vector3(0.2, 0.15 + 0.07 * (n % 3), 0.2))
		_top(&"clinic", Vector3(AFT_HALF - 0.35, HOLD + 2.6, 26.0 + n), Vector3(0.5, 1.1, 0.94))
		_top(&"cold", Vector3(AFT_HALF - 0.62, HOLD + 2.6, 26.0 + n), Vector3(0.03, 0.8, 0.7))
	_bed(Vector3(9.6, HOLD, z1 - 1.5), &"clinic", 1.0)
	_shelf(Vector3(6.2, HOLD, z1 - 0.45), 3.0, Vector3.RIGHT, [&"white", &"clinic", &"red_cloth"])
	_seat(bed + Vector3(-1.5, 0, 0.9), -PI * 0.5, &"blue")


## Six chambres de passagers, de part et d'autre d'un couloir.
func _build_dorms() -> void:
	var step := (AFT_END - DORMS) / 3.0
	_wall(HOLD, Vector2(-AFT_HALF, DORMS), Vector2(AFT_HALF, DORMS), ROOM, [AFT_HALF], &"beige")
	_hatch(Vector3(0, HOLD, DORMS), &"wood")
	_sign("CHAMBRES", Vector3(0, HOLD + 3.1, DORMS - 0.15), PI)
	_wall(HOLD, Vector2(-AFT_HALF, AFT_END), Vector2(AFT_HALF, AFT_END), ROOM, [], &"beige")
	_ceiling(&"beige", Rect2(-AFT_HALF, DORMS, AFT_HALF * 2.0, AFT_END - DORMS), HOLD + ROOM, 6)
	_put(&"green", Vector3(0, HOLD, (DORMS + AFT_END) * 0.5), Vector3(1.4, 0.02, AFT_END - DORMS))
	_put(&"wood", Vector3(0, HOLD, AFT_END - 0.5), Vector3(1.2, 0.8, 0.5), true)
	_plant(Vector3(0, HOLD + 0.8, AFT_END - 0.5), 0.7)
	var number := 1
	for side: float in [-1.0, 1.0]:
		_wall(HOLD, Vector2(side * AISLE, DORMS), Vector2(side * AISLE, AFT_END), ROOM, [step * 0.5, step * 1.5, step * 2.5], &"beige")
		for n in 3:
			var z := DORMS + step * (n + 0.5)
			if n > 0:
				_wall(HOLD, Vector2(side * AISLE, z - step * 0.5), Vector2(side * AFT_HALF, z - step * 0.5), ROOM, [], &"beige")
			_sign("%d" % number, Vector3(side * (AISLE - 0.13), HOLD + 2.75, z), -side * PI * 0.5)
			var cloth: StringName = [&"blanket", &"red_cloth", &"green", &"cream", &"violet", &"yellow"][number - 1]
			_bed(Vector3(side * (AFT_HALF - 0.85), HOLD, z + 1.0), cloth, 1.0)
			_put(&"wood", Vector3(side * (AFT_HALF - 0.6), HOLD, z - 1.6), Vector3(0.9, 0.75, 1.3), true)
			_put(&"lamp", Vector3(side * (AFT_HALF - 0.4), HOLD + 0.75, z - 1.9), Vector3(0.16, 0.3, 0.16))
			_put(&"white", Vector3(side * (AFT_HALF - 0.7), HOLD + 0.75, z - 1.4), Vector3(0.3, 0.02, 0.4))
			_chair(Vector3(side * (AFT_HALF - 1.6), HOLD, z - 1.6), Vector3(side, 0, 0), &"wood")
			_put(cloth, Vector3(side * 6.4, HOLD, z), Vector3(3.0, 0.02, 2.4))
			_put(&"wood", Vector3(side * 4.0, HOLD, z + 2.0), Vector3(1.6, CUT, 0.6))
			_top(&"wood", Vector3(side * 4.0, HOLD + 1.55, z + 2.0), Vector3(1.6, 0.9, 0.6))
			_solid(Vector3(side * 4.0, HOLD + 1.0, z + 2.0), Vector3(1.6, 2.0, 0.6))
			_put(&"rust", Vector3(side * 7.0, HOLD, z + 1.9), Vector3(0.9, 0.45, 0.5), true)
			# Paravent coulissant de la porte.
			_top(&"cream", Vector3(side * (AISLE + 0.2), HOLD + 1.7, z + 1.6), Vector3(0.05, 1.2, 1.3))
			_top(&"lamp", Vector3(side * 6.0, HOLD + ROOM - 0.05, z), Vector3(0.9, 0.06, 0.4))
			number += 1


# --- Quartiers de l'équipage ------------------------------------------------

func _build_crew() -> void:
	var height := TOP - MID - 0.3
	var step := (FRONT - CREW_END) / 3.0
	var middle := (FRONT + CREW_END) * 0.5
	_deck(&"blue_dark", Rect2(-CREW_HALF, CREW_END, CREW_HALF * 2.0, FRONT - CREW_END), MID)
	_put(&"grate", Vector3(0, MID, middle), Vector3(1.4, 0.03, FRONT - CREW_END))
	for side: float in [-1.0, 1.0]:
		_wall(MID, Vector2(side * CREW_HALF, CREW_END), Vector2(side * CREW_HALF, FRONT), height, [], &"blue")
		_wall(MID, Vector2(side * AISLE, CREW_END), Vector2(side * AISLE, FRONT), height, [step * 0.5, step * 1.5, step * 2.5], &"blue")
		_wall(MID, Vector2(side * AISLE, CREW_END), Vector2(side * CREW_HALF, CREW_END), height, [], &"blue")
		for n in range(1, 3):
			_wall(MID, Vector2(side * AISLE, CREW_END + step * n), Vector2(side * CREW_HALF, CREW_END + step * n), height, [], &"blue")
		# Tuyauteries du couloir.
		for k in 3:
			_top([&"cream", &"steel", &"red_cloth"][k], Vector3(side * (0.7 + k * 0.25), MID + 3.6 + k * 0.12, middle), Vector3(0.18, 0.18, FRONT - CREW_END))
	for n in 4:
		_top(&"cold", Vector3(0, MID + 3.9, CREW_END + 2.5 + n * 5.0), Vector3(0.4, 0.06, 1.2))
	var names: Array[String] = ["CAPITAINE", "SECOND", "MÉCANO", "MERCENAIRE", "PILOTE", "DOUCHES"]
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := FRONT - step * (i / 2 + 0.5)
		_sign(names[i], Vector3(side * (AISLE - 0.13), MID + 2.75, z), -side * PI * 0.5)
		if i == 5:
			_build_washroom(side, z)
		else:
			_build_quarters(side, z, i)
	# Escalier vers le couloir avant, entre deux parois.
	_stairs(Vector3(0, MID, CREW_END), Vector3(0, TOP, HATCH), 2.4)
	for side: float in [-1.0, 1.0]:
		_wall(MID, Vector2(side * 1.5, HATCH), Vector2(side * 1.5, CREW_END), height, [], &"blue_dark")
		for n in 4:
			_top(&"cold", Vector3(side * 1.36, MID + 2.2 + n * 1.1, CREW_END - 1.8 - n * 2.4), Vector3(0.05, 0.16, 0.5))
	_wall(MID, Vector2(-1.5, HATCH - 0.2), Vector2(1.5, HATCH - 0.2), height, [], &"blue_dark")


## Cabine d'équipage : lit, bureau, placard, échelle, objets propres à chacun.
func _build_quarters(side: float, z: float, index: int) -> void:
	var cloth: StringName = [&"rust", &"violet", &"green", &"blanket", &"yellow"][index]
	var flank := side * (CREW_HALF - 0.8)
	_bed(Vector3(flank, MID, z + 2.0), cloth, 1.0, Vector2(1.3, 2.3))
	_put(&"steel", Vector3(flank + side * 0.1, MID, z - 1.6), Vector3(0.8, 0.75, 1.8), true)
	_put(&"dark", Vector3(flank + side * 0.3, MID + 0.75, z - 1.6), Vector3(0.08, 0.36, 0.6))
	_put(&"cyan", Vector3(flank + side * 0.25, MID + 0.8, z - 1.6), Vector3(0.03, 0.26, 0.5))
	_put(&"lamp", Vector3(flank, MID + 0.75, z - 2.3), Vector3(0.14, 0.3, 0.14))
	_chair(Vector3(flank - side * 0.9, MID, z - 1.6), Vector3(side, 0, 0), &"wood")
	_put(cloth, Vector3(side * 4.8, MID, z), Vector3(3.0, 0.02, 3.0))
	_put(&"blue_dark", Vector3(side * 3.0, MID, z + 3.0), Vector3(1.8, CUT, 0.6))
	_top(&"blue_dark", Vector3(side * 3.0, MID + 1.65, z + 3.0), Vector3(1.8, 1.1, 0.6))
	_solid(Vector3(side * 3.0, MID + 1.1, z + 3.0), Vector3(1.8, 2.2, 0.6))
	for n in 3:
		_top(&"steel", Vector3(side * (2.4 + n * 0.6), MID + 1.6, z + 2.68), Vector3(0.05, 0.4, 0.04))
	# Échelle de secours vers le couloir, décorative.
	for rung in 12:
		var at := Vector3(side * 2.2, MID + 0.3 + rung * 0.45, z - 3.05)
		if rung < 2:
			_box(&"steel", at, Vector3(0.6, 0.05, 0.05))
		else:
			_top(&"steel", at, Vector3(0.6, 0.05, 0.05))
	_top(&"lamp", Vector3(side * 4.9, MID + 4.6, z), Vector3(0.8, 0.06, 0.4))
	var prop := Vector3(side * 5.2, MID, z - 2.8)
	match index:
		0:  # Capitaine : manteau, malle, étui.
			_put(&"wood", prop, Vector3(1.4, 0.55, 0.7), true)
			_put(&"rust", prop + Vector3.UP * 0.55, Vector3(0.9, 0.12, 0.5))
		1:  # Second : paravent et tapis d'entraînement.
			_put(&"violet", prop, Vector3(1.8, 0.05, 0.8))
			_put(&"dark", prop + Vector3(0.6, 0.05, 0), Vector3(0.3, 0.3, 0.3))
		2:  # Mécano : pièces, hamac roulé, guirlande.
			_put(&"copper", prop, Vector3(0.6, 0.4, 0.5), true)
			_put(&"steel", prop + Vector3(0.7, 0, 0.1), Vector3(0.4, 0.25, 0.4))
			for n in 8:
				_top([&"amber", &"cyan", &"alarm"][n % 3], Vector3(side * (2.0 + n * 0.8), MID + 3.0 - 0.1 * (n % 2), z - 3.2), Vector3(0.1, 0.1, 0.1))
		3:  # Mercenaire : râtelier et poids.
			_put(&"dark", prop, Vector3(2.0, 1.05, 0.4), true)
			for n in 5:
				_put(&"steel", prop + Vector3(-0.8 + n * 0.4, 0.1, 0.24), Vector3(0.07, 0.95, 0.07))
			_cylinder(&"dark", prop + Vector3(0, 0.2, 1.2), prop + Vector3(0.5, 0.2, 1.2), 0.18, 10)
		4:  # Pilote : dinosaures sur une étagère.
			_put(&"wood", prop, Vector3(1.8, 0.8, 0.5), true)
			for n in 4:
				_put([&"green", &"rust", &"yellow"][n % 3], prop + Vector3(-0.6 + n * 0.4, 0.8, 0), Vector3(0.24, 0.14, 0.1))
				_put([&"green", &"rust", &"yellow"][n % 3], prop + Vector3(-0.5 + n * 0.4, 0.9, 0), Vector3(0.07, 0.18, 0.07))


func _build_washroom(side: float, z: float) -> void:
	_put(&"clinic", Vector3(side * 4.9, MID, z), Vector3(6.6, 0.02, 6.2))
	for n in 2:
		var at := Vector3(side * (CREW_HALF - 1.0), MID, z - 2.0 + n * 2.2)
		_put(&"white", at, Vector3(1.5, 0.12, 1.6))
		_put(&"clinic", at + Vector3(0, 0, 0.95), Vector3(1.6, CUT, 0.1), true)
		_top(&"steel", at + Vector3(side * 0.5, 2.3, 0), Vector3(0.3, 0.08, 0.3))
	for n in 3:
		_put(&"steel", Vector3(side * (2.8 + n * 1.1), MID, z - 2.9), Vector3(0.7, 0.85, 0.5), true)
		_put(&"white", Vector3(side * (2.8 + n * 1.1), MID + 0.85, z - 2.85), Vector3(0.5, 0.04, 0.35))
		_top(&"cold", Vector3(side * (2.8 + n * 1.1), MID + 1.8, z - 3.2), Vector3(0.6, 0.8, 0.04))
	_put(&"steel", Vector3(side * 4.0, MID, z + 2.6), Vector3(0.5, 0.45, 0.6), true)


# --- Pont supérieur ---------------------------------------------------------

## Couloir avant : flancs inclinés à persiennes, caillebotis, tuyaux, et
## l'escalier du poste de pilotage au bout.
func _build_fore_hall() -> void:
	# Sol autour de la trémie de l'escalier de l'équipage.
	var length := MESS.x - HALL_END
	for side: float in [-1.0, 1.0]:
		_deck(&"blue_dark", Rect2(1.4 if side > 0.0 else -HALL_HALF, HATCH, HALL_HALF - 1.4, CREW_END - HATCH), TOP)
		_rail(Vector3(side * 1.4, TOP, HATCH), Vector3(side * 1.4, TOP, CREW_END + 0.1))
	_deck(&"blue_dark", Rect2(-HALL_HALF, HALL_END, HALL_HALF * 2.0, HATCH - HALL_END), TOP)
	_deck(&"blue_dark", Rect2(-HALL_HALF, CREW_END, HALL_HALF * 2.0, MESS.x - CREW_END), TOP)
	_rail(Vector3(-1.4, TOP, CREW_END + 0.1), Vector3(1.4, TOP, CREW_END + 0.1))
	for n in 5:
		_put(&"grate", Vector3(0, TOP, CREW_END + 2.6 + n * 4.2), Vector3(2.0, 0.03, 3.8))
		for side: float in [-1.0, 1.0]:
			_put(&"steel", Vector3(side * 0.85, TOP + 0.03, CREW_END + 0.62 + n * 4.2), Vector3(0.14, 0.02, 0.14))
	_ceiling(&"blue_dark", Rect2(-HALL_HALF, HALL_END, HALL_HALF * 2.0, length), TOP + ROOM, 12)
	for side: float in [-1.0, 1.0]:
		_wall(TOP, Vector2(side * HALL_HALF, HALL_END), Vector2(side * HALL_HALF, MESS.x), ROOM, [], &"blue")
		for n in 9:
			var z := HALL_END + 2.0 + n * 4.0
			_louvre(side, z)
		for k in 4:
			var at := Vector3(side * (3.6 - k * 0.42), TOP + 3.3 + k * 0.2, 0)
			_top([&"dark", &"cream", &"steel", &"red_cloth"][k] if side < 0.0 else [&"dark", &"steel", &"red_cloth", &"steel"][k], Vector3(at.x, at.y, (HALL_END + MESS.x) * 0.5), Vector3(0.2 if k != 1 else 0.32, 0.2 if k != 1 else 0.32, length))
	# Cloison du fond : sas du poste de pilotage, hublot, masques, extincteur.
	_wall(TOP, Vector2(-HALL_HALF, HALL_END), Vector2(HALL_HALF, HALL_END), ROOM, [HALL_HALF], &"blue")
	_hatch(Vector3(0, TOP, HALL_END))
	_sign("PILOTAGE", Vector3(0, TOP + 3.1, HALL_END + 0.15), 0.0)
	_top(&"cyan", Vector3(-2.6, TOP + 1.7, HALL_END + 0.12), Vector3(0.5, 0.5, 0.06))
	_put(&"alarm", Vector3(2.4, TOP + 0.4, HALL_END + 0.3), Vector3(0.22, 0.6, 0.22))
	_top(&"dark", Vector3(2.4, TOP + 1.9, HALL_END + 0.2), Vector3(0.4, 0.5, 0.2))
	# Les marches elles-mêmes, entre deux parois.
	_stairs(Vector3(0, TOP, HALL_END), Vector3(0, BRIDGE, HELM.y), 2.2, [-1.0, 1.0], &"wood")
	for side: float in [-1.0, 1.0]:
		_wall(TOP, Vector2(side * 1.35, HELM.y), Vector2(side * 1.35, HALL_END), BRIDGE - TOP + 2.6, [], &"blue_dark")


## Panneau incliné à persiennes, avec ses trois veilleuses.
func _louvre(side: float, z: float) -> void:
	var foot := side * (HALL_HALF - 0.75)
	var head := side * (HALL_HALF - 0.15)
	for edge: float in [-1.75, 1.75]:
		_quad(&"blue_dark", Vector3(foot, TOP, z + edge - 0.14), Vector3(foot, TOP, z + edge + 0.14), Vector3(lerpf(foot, head, 0.4), TOP + CUT, z + edge + 0.14), Vector3(lerpf(foot, head, 0.4), TOP + CUT, z + edge - 0.14), Vector3(side * 9.0, TOP, z))
		_top(&"blue_dark", Vector3(side * (HALL_HALF - 0.3), TOP + 1.9, z + edge), Vector3(0.4, 1.6, 0.28))
	_put(&"blue", Vector3(side * (HALL_HALF - 0.4), TOP, z), Vector3(0.6, 0.35, 3.4))
	for n in 3:
		_box(&"cold", Vector3(side * (HALL_HALF - 0.72), TOP + 0.2, z - 0.9 + n * 0.9), Vector3(0.04, 0.12, 0.26))
	for n in 11:
		var h := 0.5 + n * 0.2
		var at := Vector3(lerpf(foot, head, h / 2.8), TOP + h, z)
		if h < CUT:
			_box(&"steel", at, Vector3(0.1, 0.09, 3.1))
		else:
			_top(&"steel", at, Vector3(0.1, 0.09, 3.1))
	_solid(Vector3(side * (HALL_HALF - 0.4), TOP + 1.0, z), Vector3(0.7, 2.0, 3.6))


## Réfectoire : grande table de bois, cuisine, coin salon sous la coupole.
func _build_mess() -> void:
	var high := 5.4
	var depth := MESS.y - MESS.x
	var middle := (MESS.x + MESS.y) * 0.5
	_deck(&"wood_light", Rect2(-MESS_HALF, MESS.x, MESS_HALF * 2.0, depth), TOP)
	for side: float in [-1.0, 1.0]:
		_wall(TOP, Vector2(side * MESS_HALF, MESS.x), Vector2(side * MESS_HALF, MESS.y), high, [], &"ochre")
		for n in 9:
			_top(&"wood", Vector3(side * (MESS_HALF - 0.2), TOP + (CUT + high) * 0.5, MESS.x + 2.0 + n * 4.0), Vector3(0.25, high - CUT, 0.35))
		# Lambris, rinceaux verts peints au-dessus.
		_put(&"wood", Vector3(side * (MESS_HALF - 0.14), TOP, middle), Vector3(0.1, 1.0, depth))
		for n in 70:
			_top(&"green" if n % 4 else &"red_cloth", Vector3(side * (MESS_HALF - 0.12), TOP + 1.6 + 0.2 * sin(n * 0.9), MESS.x + 0.5 + n * 0.5), Vector3(0.04, 0.16, 0.34))
	_wall(TOP, Vector2(-MESS_HALF, MESS.x), Vector2(MESS_HALF, MESS.x), high, [MESS_HALF], &"ochre")
	_wall(TOP, Vector2(-MESS_HALF, MESS.y), Vector2(MESS_HALF, MESS.y), high, [MESS_HALF], &"ochre")
	_hatch(Vector3(0, TOP, MESS.x))
	_hatch(Vector3(0, TOP, MESS.y))
	_sign("MACHINES", Vector3(0, TOP + 3.1, MESS.y - 0.15), PI)
	_ceiling(&"ochre", Rect2(-MESS_HALF, MESS.x, MESS_HALF * 2.0, 22.0), TOP + high, 6)
	_roof(Rect2(-MESS_HALF, 8.0, MESS_HALF * 2.0, 12.6), TOP + high)
	_ceiling(&"ochre", Rect2(-MESS_HALF, 20.6, MESS_HALF * 2.0, 1.4), TOP + high)
	# Table et chaises dépareillées.
	var table := Vector3(-3.4, TOP, -3.0)
	_put(&"red_cloth", table, Vector3(5.6, 0.02, 9.6))
	_put(&"wood", table + Vector3.UP * 0.72, Vector3(2.2, 0.1, 6.4))
	for z: float in [-2.4, 2.4]:
		_put(&"wood", table + Vector3(0, 0, z), Vector3(1.4, 0.72, 0.25))
	_solid(table + Vector3.UP * 0.42, Vector3(2.2, 0.84, 6.4))
	for n in 4:
		for side: float in [-1.0, 1.0]:
			_chair(table + Vector3(side * 1.55, 0, -2.3 + n * 1.55), Vector3(-side, 0, 0), [&"wood", &"cream", &"rust", &"steel"][(n + int(side + 1.0)) % 4])
			_cylinder(&"white", table + Vector3(side * 0.75, 0.82, -2.3 + n * 1.55), table + Vector3(side * 0.75, 0.85, -2.3 + n * 1.55), 0.17, 12)
			_put(&"copper", table + Vector3(side * 0.45, 0.82, -2.0 + n * 1.55), Vector3(0.09, 0.13, 0.09))
	for end: float in [-1.0, 1.0]:
		_chair(table + Vector3(0, 0, end * 3.7), Vector3(0, 0, -end), &"wood")
	for n in 3:
		_put([&"rust", &"green", &"yellow"][n], table + Vector3(0, 0.82, -1.4 + n * 1.4), Vector3(0.4, 0.14, 0.4))
		_top(&"steel", table + Vector3(0, 4.3, -2.0 + n * 2.0), Vector3(0.04, 2.2, 0.04))
		_top(&"lamp", table + Vector3(0, 3.1, -2.0 + n * 2.0), Vector3(0.5, 0.3, 0.5))
	# Claustras bas entre la table et le salon, garnis de plantes.
	for side: float in [-1.0, 1.0]:
		_put(&"wood", Vector3(side * 6.6, TOP, 5.6), Vector3(5.8, 1.0, 0.4), true)
		for n in 5:
			_put(&"rust", Vector3(side * (4.4 + n * 1.1), TOP + 1.0, 5.6), Vector3(0.7, 0.16, 0.26))
			for k in 3:
				_top(&"green", Vector3(side * (4.2 + n * 1.1 + k * 0.2), TOP + 1.3 + 0.08 * ((n + k) % 3), 5.6), Vector3(0.12, 0.3 + 0.1 * ((n + k) % 3), 0.2))
	_build_galley()
	_build_saloon(high)


## Cuisine : comptoir, îlot, fourneau, placards, réserve froide.
func _build_galley() -> void:
	var x := MESS_HALF - 0.65
	_put(&"steel", Vector3(x, TOP, -5.0), Vector3(1.0, 0.9, 11.0), true)
	_put(&"wood", Vector3(x, TOP + 0.9, -5.0), Vector3(1.06, 0.06, 11.0))
	_put(&"steel", Vector3(4.6, TOP, -5.6), Vector3(1.0, 0.95, 6.0), true)
	_put(&"wood", Vector3(4.6, TOP + 0.95, -5.6), Vector3(1.3, 0.07, 6.2))
	for n in 8:
		_put(&"blue", Vector3(x - 0.52, TOP + 0.12, -9.9 + n * 1.38), Vector3(0.03, 0.66, 1.2))
		_top(&"wood", Vector3(x + 0.2, TOP + 2.5, -9.9 + n * 1.38), Vector3(0.6, 1.0, 1.3))
		_top(&"copper", Vector3(x - 0.13, TOP + 2.4, -9.6 + n * 1.38), Vector3(0.04, 0.05, 0.2))
	for n in 4:
		_cylinder(&"dark", Vector3(x - 0.2 + (n % 2) * 0.45, TOP + 0.96, -3.0 + (n / 2) * 0.5), Vector3(x - 0.2 + (n % 2) * 0.45, TOP + 0.99, -3.0 + (n / 2) * 0.5), 0.17, 12)
	_cylinder(&"copper", Vector3(x - 0.2, TOP + 0.99, -3.0), Vector3(x - 0.2, TOP + 1.25, -3.0), 0.17, 12)
	_put(&"dark", Vector3(x, TOP + 0.955, -6.4), Vector3(0.6, 0.02, 0.9))
	_cylinder(&"steel", Vector3(x + 0.35, TOP + 0.96, -6.4), Vector3(x + 0.35, TOP + 1.35, -6.4), 0.03, 6)
	for n in 6:
		_put([&"white", &"copper", &"green", &"rust"][n % 4], Vector3(4.5 + 0.2 * (n % 2), TOP + 1.02, -7.8 + n * 0.85), Vector3(0.25, 0.12 + 0.05 * (n % 3), 0.25))
		_top([&"copper", &"steel"][n % 2], Vector3(4.6, TOP + 2.3, -7.8 + n * 0.85), Vector3(0.05, 0.4, 0.34))
	_top(&"steel", Vector3(4.6, TOP + 2.55, -5.6), Vector3(0.08, 0.08, 6.0))
	for n in 3:
		var at := Vector3(3.4, TOP, -7.4 + n * 1.8)
		_cylinder(&"steel", at, at + Vector3.UP * 0.65, 0.05, 6)
		_cylinder(&"rust", at + Vector3.UP * 0.65, at + Vector3.UP * 0.72, 0.22, 12)
	_put(&"white", Vector3(x, TOP, 1.6), Vector3(1.1, CUT, 1.6))
	_top(&"white", Vector3(x, TOP + 1.65, 1.6), Vector3(1.1, 1.1, 1.6))
	_solid(Vector3(x, TOP + 1.1, 1.6), Vector3(1.1, 2.2, 1.6))
	_shelf(Vector3(6.4, TOP, MESS.x + 0.45), 4.0, Vector3.RIGHT, [&"rust", &"cream", &"green", &"copper"])


## Coin salon : banquettes, jeu de dames, colonnes sous la coupole vitrée.
func _build_saloon(high: float) -> void:
	var at := Vector3(0, TOP, 14.0)
	for n in 24:
		var a := Vector3(cos(TAU * n / 24.0), 0, sin(TAU * n / 24.0))
		_top(&"wood", at + a * 6.0 + Vector3.UP * (high + 0.1), Vector3(1.5, 0.6, 1.5))
		if n % 2 == 0:
			_top(&"lamp", at + a * 5.3 + Vector3.UP * (high - 0.15), Vector3(0.5, 0.1, 0.5))
	for n in 4:
		var post := at + Vector3(4.4 if n % 2 else -4.4, 0, 4.4 if n > 1 else -4.4)
		_put(&"wood", post, Vector3(0.35, CUT, 0.35), true)
		_top(&"wood", post + Vector3.UP * (CUT + high) * 0.5, Vector3(0.35, high - CUT, 0.35))
	_put(&"red_cloth", at + Vector3(-5.6, 0, 0), Vector3(5.4, 0.02, 6.4))
	_sofa(Vector3(-8.7, TOP, 14.0), 5.0, Vector3.LEFT, &"red_cloth")
	_sofa(Vector3(-5.9, TOP, 17.6), 3.0, Vector3.BACK, &"cream")
	_put(&"wood", Vector3(-6.1, TOP, 14.0), Vector3(1.3, 0.42, 1.3), true)
	for n in 16:
		_put(&"cream" if (n + n / 4) % 2 else &"dark", Vector3(-6.4 + (n % 4) * 0.2, TOP + 0.42, 13.7 + (n / 4) * 0.2), Vector3(0.2, 0.02, 0.2))
	_plant(Vector3(-8.9, TOP, 19.8), 1.5)
	_plant(Vector3(-8.9, TOP, 9.4), 1.1)
	_shelf(Vector3(9.1, TOP, 9.0), 5.0, Vector3.BACK, [&"red_cloth", &"blanket", &"wood", &"cream", &"green"])
	# Petite table ronde côté tribord.
	var nook := Vector3(6.4, TOP, 15.6)
	_cylinder(&"wood", nook, nook + Vector3.UP * 0.7, 0.12, 8)
	_cylinder(&"wood", nook + Vector3.UP * 0.7, nook + Vector3.UP * 0.78, 0.9, 18)
	_solid(nook + Vector3.UP * 0.4, Vector3(1.4, 0.8, 1.4))
	for n in 3:
		var a := Vector3(cos(TAU * n / 3.0), 0, sin(TAU * n / 3.0))
		_chair(nook + a * 1.4, Vector3(-a.x, 0, 0) if absf(a.x) > absf(a.z) else Vector3(0, 0, -a.z), &"wood")
	_put(&"white", nook + Vector3.UP * 0.78, Vector3(0.3, 0.06, 0.3))


## Couloir arrière : placards, conduites, débouché de la cage d'escalier.
func _build_rear_hall() -> void:
	var depth := ENGINE.x - MESS.y
	var middle := (MESS.y + ENGINE.x) * 0.5
	_deck(&"plate", Rect2(-REAR_HALF, MESS.y, REAR_HALF * 2.0, depth), TOP)
	_deck(&"plate", Rect2(WELL.position.x, WELL_AFT, -REAR_HALF - WELL.position.x, WELL.end.y - WELL_AFT), TOP)
	_put(&"grate", Vector3(0, TOP, middle), Vector3(1.8, 0.03, depth))
	var landing := (WELL_AFT + WELL.end.y) * 0.5
	_wall(TOP, Vector2(-REAR_HALF, MESS.y), Vector2(-REAR_HALF, ENGINE.x), ROOM, [landing - MESS.y])
	_wall(TOP, Vector2(REAR_HALF, MESS.y), Vector2(REAR_HALF, ENGINE.x), ROOM)
	_sign("PASSAGERS", Vector3(-REAR_HALF + 0.13, TOP + 2.75, landing), PI * 0.5)
	# Bout du palier, et garde-corps au-dessus de la volée du milieu.
	_wall(TOP, Vector2(WELL.position.x, WELL.end.y + 0.1), Vector2(-REAR_HALF, WELL.end.y + 0.1), ROOM)
	_wall(TOP, Vector2(WELL.position.x - 0.1, WELL.position.y), Vector2(WELL.position.x - 0.1, WELL.end.y), ROOM)
	_rail(Vector3(WELL.position.x, TOP, WELL_AFT), Vector3(WELL.end.x - 2.5, TOP, WELL_AFT))
	_ceiling(&"wall", Rect2(-REAR_HALF, MESS.y, REAR_HALF * 2.0, depth), TOP + ROOM, 7)
	_lockers(-REAR_HALF + 0.45, MESS.y + 1.2, WELL_AFT - 1.2, TOP, -1.0, &"wall", &"cream")
	_lockers(REAR_HALF - 0.45, MESS.y + 1.2, ENGINE.x - 1.2, TOP, 1.0, &"wall", &"cream")
	for side: float in [-1.0, 1.0]:
		for k in 2:
			_top(&"copper" if k else &"steel", Vector3(side * (3.0 - k * 0.4), TOP + ROOM - 0.4, middle), Vector3(0.22, 0.22, depth))
	for n in 4:
		_top(&"lamp", Vector3(0, TOP + ROOM - 0.3, MESS.y + 3.0 + n * 5.3), Vector3(0.6, 0.06, 1.4))


## Salle des machines : le moteur couché dans l'axe, conduites, établi, hamac.
func _build_engine_room() -> void:
	var high := 6.4
	var depth := ENGINE.y - ENGINE.x
	var middle := (ENGINE.x + ENGINE.y) * 0.5
	_deck(&"brick", Rect2(-ENGINE_HALF, ENGINE.x, ENGINE_HALF * 2.0, depth), TOP)
	for side: float in [-1.0, 1.0]:
		_wall(TOP, Vector2(side * ENGINE_HALF, ENGINE.x), Vector2(side * ENGINE_HALF, ENGINE.y), high, [], &"brick")
		_put(&"grate", Vector3(side * 4.6, TOP, middle), Vector3(1.8, 0.03, depth))
		for n in 5:
			var z := ENGINE.x + 1.8 + n * 3.1
			_put(&"rust", Vector3(side * (ENGINE_HALF - 0.3), TOP, z), Vector3(0.4, CUT, 0.5))
			_top(&"rust", Vector3(side * (ENGINE_HALF - 0.3), TOP + (CUT + high) * 0.5, z), Vector3(0.4, high - CUT, 0.5))
			# Conduites montantes et leurs brides.
			_cylinder(&"copper", Vector3(side * (ENGINE_HALF - 0.45), TOP, z + 1.1), Vector3(side * (ENGINE_HALF - 0.45), TOP + CUT, z + 1.1), 0.18, 10)
			_top(&"copper", Vector3(side * (ENGINE_HALF - 0.45), TOP + 3.0, z + 1.1), Vector3(0.32, 3.8, 0.32))
		for h: float in [2.2, 3.2]:
			_top(&"steel", Vector3(side * (ENGINE_HALF - 0.75), TOP + h, middle), Vector3(0.25, 0.25, depth - 1.0))
	_wall(TOP, Vector2(-ENGINE_HALF, ENGINE.x), Vector2(ENGINE_HALF, ENGINE.x), high, [ENGINE_HALF], &"brick")
	_wall(TOP, Vector2(-ENGINE_HALF, ENGINE.y), Vector2(ENGINE_HALF, ENGINE.y), high, [], &"brick")
	_hatch(Vector3(0, TOP, ENGINE.x))
	_ceiling(&"brick", Rect2(-ENGINE_HALF, ENGINE.x, ENGINE_HALF * 2.0, depth), TOP + high, 5)
	# Moteur : berceau, tambour annelé, volutes, cœur lumineux.
	var axis := Vector3(0, TOP + 2.3, 0)
	for z: float in [50.4, 53.2, 56.0]:
		_put(&"dark", Vector3(0, TOP, z), Vector3(3.6, 0.9, 0.6))
	for part: Array in [[&"rust", 49.4, 57.6, 1.35], [&"steel", 48.6, 49.4, 0.9], [&"reactor", 48.3, 48.6, 0.7], [&"steel", 57.6, 59.8, 1.0]]:
		_cylinder(part[0], axis + Vector3.BACK * part[1], axis + Vector3.BACK * part[2], part[3], 24)
	for n in 7:
		_cylinder(&"steel" if n % 2 else &"brick", axis + Vector3.BACK * (49.8 + n * 1.15), axis + Vector3.BACK * (50.15 + n * 1.15), 1.62, 24)
	for n in 8:
		var a := Vector3(cos(TAU * n / 8.0), sin(TAU * n / 8.0), 0) * 1.5
		_cylinder(&"copper", axis + a + Vector3.BACK * 49.6, axis + a + Vector3.BACK * 57.4, 0.09, 8)
	_solid(Vector3(0, TOP + 1.9, 54.0), Vector3(3.6, 3.8, 11.6))
	_rail(Vector3(-2.6, TOP, 47.4), Vector3(-1.2, TOP, 47.4))
	_rail(Vector3(1.2, TOP, 47.4), Vector3(2.6, TOP, 47.4))
	# Établi et armoire, pupitre, hamac entre deux membrures, caisse à outils.
	_put(&"wood", Vector3(-ENGINE_HALF + 1.2, TOP + 0.85, 50.0), Vector3(1.0, 0.08, 4.2))
	_put(&"steel", Vector3(-ENGINE_HALF + 1.2, TOP, 50.0), Vector3(0.85, 0.85, 4.0), true)
	for n in 7:
		_put([&"copper", &"steel", &"yellow", &"rust"][n % 4], Vector3(-ENGINE_HALF + 1.2, TOP + 0.93, 48.3 + n * 0.55), Vector3(0.3, 0.1 + 0.07 * (n % 3), 0.3))
	_console(Vector3(6.4, TOP, ENGINE.x + 0.7), 2.8, 1.0, &"amber")
	_put(&"yellow", Vector3(4.6, TOP, 49.0), Vector3(0.6, 0.4, 0.9), true)
	for n in 9:
		var t := n / 8.0
		_put([&"red_cloth", &"cream", &"green"][n % 3], Vector3(7.6, TOP + 0.55 + 0.5 * pow(t * 2.0 - 1.0, 2.0), 53.0 + t * 3.2), Vector3(1.0, 0.06, 0.42))
	_solid(Vector3(7.6, TOP + 0.5, 54.6), Vector3(1.0, 1.0, 3.4))


## Poste de pilotage : deux nacelles de pilotage courbes à l'avant, pupitres
## latéraux, baies d'instruments et gaines au plafond.
func _build_helm() -> void:
	var depth := HELM.y - HELM.x
	var middle := (HELM.x + HELM.y) * 0.5
	_deck(&"blue_dark", Rect2(-HELM_HALF, HELM.x, HELM_HALF * 2.0, depth), BRIDGE)
	_put(&"grate", Vector3(0, BRIDGE, -61.0), Vector3(2.2, 0.03, 5.6))
	_wall(BRIDGE, Vector2(-HELM_HALF, HELM.y), Vector2(HELM_HALF, HELM.y), ROOM, [HELM_HALF], &"blue")
	_hatch(Vector3(0, BRIDGE, HELM.y))
	# Flancs pleins à l'arrière, vitrés (vides) à l'avant ; montants et arches.
	for side: float in [-1.0, 1.0]:
		_wall(BRIDGE, Vector2(side * HELM_HALF, -66.0), Vector2(side * HELM_HALF, HELM.y), ROOM, [], &"blue")
		_put(&"blue", Vector3(side * HELM_HALF, BRIDGE, (HELM.x - 66.0) * 0.5), Vector3(WALL, 0.8, -66.0 - HELM.x))
		_solid(Vector3(side * HELM_HALF, BRIDGE + ROOM * 0.5, (HELM.x - 66.0) * 0.5), Vector3(WALL, ROOM, -66.0 - HELM.x))
		for n in 4:
			_top(&"blue_dark", Vector3(side * HELM_HALF, BRIDGE + 2.4, HELM.x + n * 3.3), Vector3(0.24, 3.2, 0.24))
		_top(&"blue_dark", Vector3(side * HELM_HALF, BRIDGE + ROOM, (HELM.x - 66.0) * 0.5), Vector3(0.3, 0.3, -66.0 - HELM.x))
		_top(&"blue_dark", Vector3(side * 2.4, BRIDGE + 2.4, HELM.x), Vector3(0.24, 3.4, 0.24))
	_put(&"blue", Vector3(0, BRIDGE, HELM.x), Vector3(HELM_HALF * 2.0, 0.8, WALL))
	_solid(Vector3(0, BRIDGE + ROOM * 0.5, HELM.x), Vector3(HELM_HALF * 2.0, ROOM, WALL))
	for z: float in [HELM.x, -71.0, -66.0]:
		_top(&"blue_dark", Vector3(0, BRIDGE + ROOM, z), Vector3(HELM_HALF * 2.0, 0.3, 0.3))
	_ceiling(&"blue_dark", Rect2(-HELM_HALF, -66.0, HELM_HALF * 2.0, HELM.y + 66.0), BRIDGE + ROOM, 3)
	_roof(Rect2(-HELM_HALF, HELM.x, HELM_HALF * 2.0, -66.0 - HELM.x), BRIDGE + ROOM)
	# Deux postes de pilotage : pupitre courbe, manche, écrans, siège.
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 3.4, BRIDGE, -71.6)
		for n in 7:
			var angle := lerpf(-1.25, 1.25, n / 6.0)
			var spot := at + Vector3(sin(angle) * 1.7, 0, -cos(angle) * 1.7)
			_put(&"blue", spot, Vector3(0.78, 0.8, 0.78))
			_put(&"steel", spot + Vector3.UP * 0.8, Vector3(0.7, 0.05, 0.7))
			for k in 4:
				_put([&"amber", &"cyan", &"alarm", &"lamp"][(n + k) % 4], spot + Vector3(-0.22 + (k % 2) * 0.3, 0.85, -0.15 + (k / 2) * 0.25), Vector3(0.14, 0.02, 0.1))
			if n % 2 == 1:
				_put(&"dark", spot + Vector3(0, 0.85, -0.2), Vector3(0.6, 0.42, 0.12))
				_put(&"cyan", spot + Vector3(0, 0.9, -0.13), Vector3(0.5, 0.32, 0.02))
		_solid(at + Vector3(0, 0.45, -1.4), Vector3(3.8, 0.9, 1.4))
		_seat(at + Vector3(0, 0, 0.3), 0.0, &"rust")
		_cylinder(&"dark", at + Vector3(0, 0, -0.55), at + Vector3(0, 0.85, -0.45), 0.05, 6)
		_cylinder(&"dark", at + Vector3(-0.3, 0.88, -0.45), at + Vector3(0.3, 0.88, -0.45), 0.04, 6)
		# Baies d'instruments et pupitres latéraux.
		var x := side * (HELM_HALF - 0.6)
		_put(&"blue", Vector3(x, BRIDGE, -62.4), Vector3(0.95, 0.85, 6.0), true)
		_put(&"steel", Vector3(x, BRIDGE + 0.85, -62.4), Vector3(1.0, 0.05, 6.0))
		for n in 12:
			_put([&"amber", &"lamp", &"cyan", &"alarm"][(n * 3) % 4], Vector3(x - side * 0.15 + 0.2 * (n % 2), BRIDGE + 0.9, -65.0 + n * 0.46), Vector3(0.18, 0.03, 0.22))
		for n in 3:
			_top(&"cream" if n == 1 else &"dark", Vector3(side * (HELM_HALF - 0.3), BRIDGE + 2.2, -64.4 + n * 2.0), Vector3(0.4, 1.7, 1.5))
			for k in 9:
				_top([&"amber", &"cyan", &"lamp", &"alarm"][(k + n) % 4], Vector3(side * (HELM_HALF - 0.52), BRIDGE + 1.6 + (k / 3) * 0.5, -64.8 + n * 2.0 + (k % 3) * 0.4), Vector3(0.04, 0.12, 0.2))
		_seat(Vector3(x - side * 1.1, BRIDGE, -62.4), -side * PI * 0.5, &"blanket")
		# Gaines souples au plafond.
		for n in 10:
			_top(&"steel", Vector3(side * (1.5 + n * 0.55), BRIDGE + ROOM - 0.5 - 0.35 * sin(n * 0.34), -65.4 + 0.3 * n), Vector3(0.5, 0.28, 0.28))
	_cylinder(&"cyan", PILOT, PILOT + Vector3.UP * 0.03, 0.6, 24)
	# Petites mascottes sur le pupitre, fanal vert, bouteille d'air.
	for n in 3:
		_put([&"green", &"rust", &"yellow"][n], Vector3(-4.4 + n * 0.3, BRIDGE + 0.85, -72.9), Vector3(0.18, 0.12, 0.1))
	_top(&"green", Vector3(2.4, BRIDGE + 3.4, HELM.y - 0.3), Vector3(0.4, 0.4, 0.4))
	_put(&"alarm", Vector3(-2.0, BRIDGE, HELM.y - 0.35), Vector3(0.24, 0.7, 0.24))

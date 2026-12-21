@tool
class_name WardogModel
extends HexapodModel
## Robot quadrupède de reconnaissance et d'attaque (`Wardog`), construit en
## code d'après les vues de face, de côté, de dessus et de trois quarts
## fournies : torse blindé vert olive à plaques chanfreinées, tête de
## capteurs au bout d'un cou articulé (caméras, bandeau lumineux), deux
## missiles à bandes jaunes le long des flancs, cadre porte-charge sur le
## dos avec une tourelle en caisson (`gun_pivot`), deux antennes fouets,
## flexibles noirs en boucle sur l'arrière ; quatre pattes de chien
## (épaule et hanche à gros vérins ronds, coude vers l'arrière, genou vers
## l'avant, jarret, pieds à quatre griffes).
##
## Hérite de `HexapodModel` sa marche (pieds plantés au sol, caisse qui suit
## le relief, foulée anticipée) avec ses propres réglages : trot, les pattes
## en diagonale (avant gauche et arrière droite, puis l'inverse) se lèvent
## ensemble. Les pattes sont résolues en cinématique inverse dans leur plan
## (l'épaule s'incline vers le pied) ; le dernier segment (paturon, canon du
## jarret) garde son inclinaison et le pied reste à plat.
##
## Avec un équipage, la tête balaie de gauche à droite (radar du `Hexapod`).
## Un missile tiré disparaît de son rail (`show_missiles`).
##
## Taille : le torse a la longueur du fuselage du Convertible (20 m) et
## contient les quatre places ; le reste suit les proportions des images. Le
## robot est construit à petite échelle puis agrandi d'un bloc (`SIZE`,
## toutes les mesures ci-dessous sont avant agrandissement). `STRETCH`
## allongerait le torse seul (nœud `Hull`) ; il vaut 1 pour rester fidèle.
##
## Montée à bord (`hatch_goal`) : il se baisse (le torse descend à
## `CROUCH_Y`, ventre à trois mètres et demi du sol, pattes repliées), la
## porte de chaque flanc s'abat vers le bas, puis la rampe repliée en
## accordéon bascule et se déplie panneau par panneau jusqu'au sol
## (`ramp_points`) ; l'inverse pour repartir (`HATCH_STAGES`).
##
## Allures et attitudes de chien : le dos ondule au trot ; en course
## (`bounding`), il galope, pattes avant ensemble puis pattes arrière
## (`BOUND`), nez en l'air puis en bas ; il penche dans les virages
## (`LEAN`) ; à l'arrêt, la tête flaire de droite et de gauche, nez au sol par
## moments ; au bout de `SIT_AFTER` s sans bouger, il s'assoit sur son
## arrière-train (pattes arrière sous lui, jarrets à plat), et se relève dès
## qu'on veut le faire marcher (`wants_walk`, `is_ready_to_walk`).
##
## Dressé sur les pattes arrière (`rear_goal`) : torse cabré et reculé
## au-dessus des pieds arrière, glissés sous lui ; pattes avant pendantes,
## repliées devant le poitrail. Il retombe sur quatre pattes avant de
## marcher ou de se baisser.
##
## Saut (piloté par le `Wardog`) : `jump_squat` (accroupi), `jump_pitch`
## (nez en l'air au départ, en bas à l'arrivée), `airborne` (pattes
## repliées sous lui, de 0 au sol à 1 en l'air).
##
## Repère : l'avant vers -Z, posé au sol (y = 0) ; environ 23 m du nez de la
## tête à la croupe, 9 m de large aux épaulières, 16 m au sommet de la tête.

## Agrandissement du modèle, allongement du torse.
const SIZE := 5.2
const STRETCH := 1.0
## Hauteur de l'axe du torse au repos.
const BODY_Y := 2.0
## Épaules et hanches (repère du torse) ; pieds au repos (repère du modèle).
## Les mesures viennent des vues de côté, de dessus et de face (planche de
## référence), à 155 px pour une unité du modèle.
const DOG_HIPS: Array[Vector3] = [
	Vector3(-0.47, -0.54, -0.94 * STRETCH), Vector3(0.47, -0.54, -0.94 * STRETCH),
	Vector3(-0.47, -0.41, 1.13 * STRETCH), Vector3(0.47, -0.41, 1.13 * STRETCH),
]
const DOG_FEET: Array[Vector3] = [
	Vector3(-0.47, 0.0, -0.94 * STRETCH - 0.48), Vector3(0.47, 0.0, -0.94 * STRETCH - 0.48),
	Vector3(-0.47, 0.0, 1.13 * STRETCH + 0.48), Vector3(0.47, 0.0, 1.13 * STRETCH + 0.48),
]
## Trot : diagonales.
const DIAGONALS: Array[Array] = [[0, 3], [1, 2]]
## Galop bondissant : les deux pattes avant, puis les deux arrière.
const BOUND: Array[Array] = [[0, 1], [2, 3]]
## Ondulation du dos au trot, tangage du galop (rad), roulis dans les
## virages (par rad/s de pivot, à pleine vitesse).
const TROT_PITCH := 0.025
const BOUND_PITCH := 0.09
const LEAN := 0.2
## Assis : après combien de secondes immobile, en combien de secondes ;
## torse cabré et descendu, pattes arrière glissées sous lui, jarrets à plat.
const SIT_AFTER := 8.0
const SIT_TIME := 1.4
const SIT_PITCH := 0.3
const SIT_DROP := 0.3
const SIT_SHIFT: Array[float] = [0.0, 0.0, -1.0, -1.0]
const SIT_HOCK_TILT := 1.45
## Dressé : cabré (rad), torse monté et reculé, pieds arrière glissés en
## avant, pieds avant pendants sous la hanche (repère du torse), durée.
const REAR_PITCH := 0.8
const REAR_RISE := 0.75
const REAR_BACK := 0.6
const REAR_SHIFT: Array[float] = [0.0, 0.0, -0.4, -0.4]
const REAR_PAW := Vector3(0.0, -0.85, -0.3)
const REAR_TIME := 1.6
## Pattes repliées en l'air (décalage des pieds, repère du modèle) : avant
## ramenées sous le poitrail, arrière tendues sous la croupe.
const TUCK_FEET: Array[Vector3] = [
	Vector3(0.0, 0.85, 0.45), Vector3(0.0, 0.85, 0.45),
	Vector3(0.0, 0.7, -0.35), Vector3(0.0, 0.7, -0.35),
]
## Segments : bras et avant-bras, cuisse et jambe ; dernier segment (paturon
## devant, canon du jarret derrière), sa longueur et son inclinaison vers
## l'arrière (rad) ; hauteur de la cheville au-dessus du sol. Pattes presque
## droites, comme sur les images.
const ARM := 0.47
const FOREARM := 0.47
const THIGH := 0.69
const SHIN := 0.57
const PASTERN := 0.45
const PASTERN_TILT := 0.52
const HOCK := 0.4
const HOCK_TILT := 0.5
const PAW_HEIGHT := 0.2
## Plancher de la cabine (repère du torse), au niveau du seuil des portes.
const FLOOR_Y := -0.15
## Places de l'équipage, au plancher (repère du torse) : pilote au poitrail,
## tireur sous la tourelle, deux passagers à l'arrière face à face ; leur
## cap (0 : vers l'avant).
const DOG_SEATS: Array[Vector3] = [
	Vector3(0.0, FLOOR_Y, -1.28), Vector3(0.0, FLOOR_Y, -0.62),
	Vector3(-0.3, FLOOR_Y, 0.55), Vector3(0.3, FLOOR_Y, 0.55),
	Vector3(0.3, FLOOR_Y, 0.55),
]
const DOG_SEAT_YAWS: Array[float] = [0.0, 0.0, -PI * 0.5, PI * 0.5, PI * 0.5]
## Assise d'un siège (0,45 m une fois agrandi).
const SEAT_HEIGHT := 0.45 / SIZE
## Bouche de l'arme de la tourelle (repère de `gun_pivot`).
const LAUNCHER_MUZZLE := Vector3(0.0, 0.67, -0.85)
## Missiles : flanc (x), hauteur et nez (repère du torse), rayon, longueur.
const MISSILE_X := 0.74
const MISSILE_Y := 0.3
const MISSILE_NOSE := -2.35
const MISSILE_RADIUS := 0.17
const MISSILE_LENGTH := 3.1
## Balayage de la tête : amplitude (rad) et vitesse (rad/s).
## Posture baissée : hauteur du torse ; les pieds glissent (avant : un peu
## en arrière, coudes repliés vers l'arrière ; arrière : sous le ventre,
## genoux en avant) et les métacarpes et jarrets se couchent, pour que le
## haut des pattes reste au-dessus du bas.
const CROUCH_Y := 1.35
const CROUCH_SHIFT: Array[float] = [0.17, 0.17, -0.91, -0.91]
const CROUCH_PASTERN_TILT := 1.2
const CROUCH_HOCK_TILT := 1.3
## Portes des flancs (repère du torse) : seuil, hauteur, demi-longueur,
## surface extérieure ; la charnière est au seuil.
const DOOR_Z := 0.0
const DOOR_SILL := -0.15
const DOOR_HEIGHT := 0.44
const DOOR_HALF := 0.3
const DOOR_X := 0.535
## Rampe : panneaux repliés en accordéon, charnière au seuil.
const RAMP_X := 0.5
const RAMP_PANELS := 6
const RAMP_PANEL := 0.42
const RAMP_HALF := 0.25
const RAMP_THICK := 0.02
## Durées (s) : se baisser, ouvrir les portes, basculer les rampes, les
## déplier.
const HATCH_STAGES: Array[float] = [2.0, 0.8, 1.0, 2.0]

const SCAN_ANGLE := 0.45
const SCAN_SPEED := 0.9

## Torse allongé (il porte le cadre, les rails et les missiles), tête (elle
## balaie), missiles (gauche, droite).
var hull: Node3D
var head: Node3D
var missile_nodes: Array[Node3D] = []

## Derniers segments et pieds de chaque patte.
var _lasts: Array[Node3D] = []
var _paws: Array[Node3D] = []
var _scan: float = 0.0
## Vrai : se baisser et ouvrir ; faux : refermer et se relever.
var hatch_goal: bool = false
## Avancée de l'ouverture (s, de 0 à la somme de `HATCH_STAGES`).
var _hatch: float = 0.0
## Avancée de la posture baissée (0 à 1), pieds au moment de s'y mettre
## (repère du modèle).
var _crouch: float = 0.0
var _crouch_from: Array[Vector3] = []
## Le véhicule veut marcher (il se relève) ; il court (galop).
var wants_walk: bool = false
var bounding: bool = false
## Assis (0 à 1), temps immobile ; tête : cible du flair et temps restant.
var _sit: float = 0.0
var _idle_time: float = 0.0
var _sniff := Vector2.ZERO
var _sniff_left: float = 0.0
var _clock: float = 0.0
## Saut : accroupi (unités du modèle), tangage, pattes en l'air (0 à 1).
var jump_squat: float = 0.0
var jump_pitch: float = 0.0
var airborne: float = 0.0
## Se dresser sur les pattes arrière ; avancée (0 à 1).
var rear_goal: bool = false
var _rear: float = 0.0
## Par flanc (gauche, droit) : porte, panneaux de rampe.
var _doors: Array[Node3D] = []
var _ramps: Array[Array] = []


func _ready() -> void:
	scale = Vector3.ONE * SIZE
	rest_feet = DOG_FEET
	gait_groups = DIAGONALS
	rest_height = BODY_Y
	# Foulée (m, monde) à l'échelle du robot.
	step_trigger = 0.34 * SIZE
	lead = 0.2
	# Du pas lent (0,75 s par foulée) à la course (0,16 s) : la foulée ne
	# dépasse pas ce que les pattes atteignent.
	swing_slow = 0.75
	swing_fast = 0.16
	fast_speed = 18.0
	land_ahead = 0.06
	max_stride = 1.1 * SIZE
	lift = 0.26 * SIZE
	bob_height = 0.05
	sway_width = 0.0
	pitch_span = DOG_FEET[2].z - DOG_FEET[0].z
	roll_span = 1.36
	wreck_height = 0.85
	# Le radar (la tête qui balaie) attend un équipage.
	radar_on = false
	_make_dog_materials()
	_build_dog()
	_rest_pose()


## Places dans le repère du véhicule : elles suivent le torse (posture
## baissée, balancement).
func seat_spots() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var frame := transform * (body.transform if body else Transform3D(Basis(), Vector3.UP * BODY_Y))
	for seat in DOG_SEATS:
		spots.append(frame * seat)
	return spots


func gun_muzzle() -> Vector3:
	return LAUNCHER_MUZZLE


## Missiles encore sur leurs rails : le gauche part le premier.
func show_missiles(count: int) -> void:
	if missile_nodes.size() == 2:
		missile_nodes[0].visible = count >= 2
		missile_nodes[1].visible = count >= 1


## Tête : balaie avec un équipage (radar), revient dans l'axe sinon.
## Posture et portes suivent `hatch_goal`.
func _animate(delta: float) -> void:
	if head == null:
		return
	_clock += delta
	var total := _hatch_total()
	# Assis : il se relève avant d'ouvrir.
	if not (hatch_goal and (_sit > 0.0 or _rear > 0.0)):
		_hatch = move_toward(_hatch, total if hatch_goal else 0.0, delta)
	_crouch = smoothstep(0.0, 1.0, _stage(0))
	rest_height = lerpf(BODY_Y, CROUCH_Y, _crouch)
	var speed := _velocity.length()
	var still := speed < 0.2 and absf(_turn_rate) < 0.05 and not wants_walk and not hatch_goal and _hatch <= 0.0 and not rear_goal and _rear <= 0.0
	# Dressé : seulement debout, assis ni baissé.
	var rear_wanted := rear_goal and not wants_walk and not hatch_goal and _hatch <= 0.0 and _sit <= 0.0
	_rear = move_toward(_rear, 1.0 if rear_wanted else 0.0, delta / REAR_TIME)
	_idle_time = _idle_time + delta if still else 0.0
	_sit = move_toward(_sit, 1.0 if _idle_time > SIT_AFTER else 0.0, delta / SIT_TIME)
	_place_crouched_feet()
	_pose_hatches()
	# Galop en course : on change d'allure entre deux foulées.
	var gait: Array[Array] = BOUND if bounding else DIAGONALS
	if gait_groups != gait and _swinging_group < 0:
		gait_groups = gait
	bob_height = 0.12 if gait_groups == BOUND else 0.05
	_move_head(delta, speed)


## Tête : balaie avec un équipage (radar) ; en marche, un peu basse dans
## l'axe ; à l'arrêt, elle flaire (cibles tirées au hasard, petits coups de
## nez quand elle est basse).
func _move_head(delta: float, speed: float) -> void:
	var goal := Vector2.ZERO
	if radar_on:
		_scan += delta * SCAN_SPEED
		goal = Vector2(sin(_scan) * SCAN_ANGLE, -0.04)
	elif speed > 0.3 or wants_walk:
		goal = Vector2(0.0, -0.1)
	else:
		_sniff_left -= delta
		if _sniff_left <= 0.0:
			_sniff_left = randf_range(1.5, 4.0)
			_sniff = Vector2(randf_range(-0.45, 0.45), randf_range(-0.42, 0.12))
		goal = _sniff
		if goal.y < -0.25:
			goal.y += sin(_clock * 9.0) * 0.03
	head.rotation.y = lerpf(head.rotation.y, goal.x, minf(1.0, delta * 2.5))
	head.rotation.x = lerpf(head.rotation.x, goal.y, minf(1.0, delta * 2.5))


## Tangage, hauteur et roulis ajoutés : assis, ondulation du trot, galop,
## penché dans les virages.
func _pose_extra() -> Vector3:
	var rear := smoothstep(0.0, 1.0, _rear)
	var pitch := SIT_PITCH * _sit + jump_pitch + REAR_PITCH * rear
	var height := -SIT_DROP * _sit - jump_squat + REAR_RISE * rear
	if _swinging_group >= 0:
		var wave := sin(_swing[gait_groups[_swinging_group][0]] * PI)
		if gait_groups == BOUND:
			# Les pattes avant décollent : nez en l'air ; les arrière : en bas.
			pitch += wave * BOUND_PITCH * (1.0 if 0 in gait_groups[_swinging_group] else -1.0)
		else:
			pitch += wave * TROT_PITCH * (1.0 if _swinging_group == 0 else -1.0)
	var roll := _turn_rate * LEAN * clampf(_velocity.length() / 8.0, 0.0, 1.0)
	return Vector3(pitch, height, roll)


## Dressé ou en l'air : les pattes avant ne portent plus.
func _supports(index: int) -> bool:
	return airborne <= 0.0 and (index >= 2 or _rear <= 0.0)


func _pose_shift() -> float:
	return REAR_BACK * smoothstep(0.0, 1.0, _rear)


## Debout sur ses quatre pattes, portes fermées : il peut marcher.
func is_ready_to_walk() -> bool:
	return _hatch <= 0.0 and _sit <= 0.0 and _rear <= 0.0


## Dressé (ou en train de se dresser).
func is_reared() -> bool:
	return _rear > 0.0


# --- Portes et rampes ---------------------------------------------------------------

func _hatch_total() -> float:
	var total := 0.0
	for duration in HATCH_STAGES:
		total += duration
	return total


## Avancée (0 à 1) de l'étape `index` de l'ouverture.
func _stage(index: int) -> float:
	var start := 0.0
	for k in index:
		start += HATCH_STAGES[k]
	return clampf((_hatch - start) / HATCH_STAGES[index], 0.0, 1.0)


## Baissé, portes ouvertes, rampes au sol.
func is_hatch_open() -> bool:
	return _hatch >= _hatch_total()


## Debout, portes fermées.
func is_hatch_closed() -> bool:
	return _hatch <= 0.0


## Pieds glissés vers leur place baissée, puis rendus à leur place debout.
func _place_crouched_feet() -> void:
	var weight := maxf(maxf(_crouch, _sit), _rear)
	hold_feet = weight > 0.0 or airborne > 0.0 or jump_squat > 0.0
	# En l'air : pattes repliées, posées au sol à la réception.
	if airborne > 0.0 and is_inside_tree():
		for i in _feet.size():
			var ground := _ground(to_global(DOG_FEET[i]))
			_feet[i] = ground.lerp(to_global(DOG_FEET[i] + TUCK_FEET[i]), airborne)
		return
	if weight <= 0.0 or not is_inside_tree():
		_crouch_from.clear()
		return
	if _crouch_from.is_empty():
		for foot in _feet:
			_crouch_from.append(to_local(foot))
	for i in _feet.size():
		var start := _crouch_from[i]
		var shift := (CROUCH_SHIFT[i] * _crouch + SIT_SHIFT[i] * _sit + REAR_SHIFT[i] * _rear) / weight
		var goal := DOG_FEET[i] + Vector3(0.0, 0.0, shift)
		var local := start.lerp(Vector3(goal.x, start.y, goal.z), weight)
		_feet[i] = to_global(local)
		# Dressé : les pattes avant quittent le sol et pendent devant lui.
		if i < 2 and _rear > 0.0:
			var paw := to_global(body.transform * (DOG_HIPS[i] + REAR_PAW))
			_feet[i] = _feet[i].lerp(paw, smoothstep(0.0, 1.0, _rear))


func _pose_hatches() -> void:
	if _doors.is_empty():
		return
	var door := ease(_stage(1), -2.0)
	var tilt := ease(_stage(2), -2.0)
	var unfold := _stage(3) * (RAMP_PANELS - 1)
	var length := RAMP_PANELS * RAMP_PANEL
	for index in 2:
		var side := -1.0 if index == 0 else 1.0
		# La porte s'abat vers l'extérieur et pend sous le seuil.
		_doors[index].rotation.z = -side * door * PI * 0.94
		var panels: Array = _ramps[index]
		var hinge := panels[0] as Node3D
		# Pente qui pose le bout de la rampe au sol.
		var height := to_local(hinge.global_position).y if is_inside_tree() else CROUCH_Y + DOOR_SILL
		var slope := -asin(clampf(height / length, 0.0, 1.0))
		hinge.rotation.z = side * lerpf(PI * 0.5, slope, tilt)
		hinge.visible = _hatch > 0.0
		for k in range(1, RAMP_PANELS):
			var opened := ease(clampf(unfold - (k - 1), 0.0, 1.0), -2.0)
			(panels[k] as Node3D).rotation.z = side * lerpf(PI, 0.0, opened)


## Maillages du corps (torse et bassin, ouvertures, portes), que l'on
## estompe sur l'équipage ; ni pattes, ni tête, ni armes.
func hull_meshes() -> Array[MeshInstance3D]:
	var meshes: Array[MeshInstance3D] = []
	for node: Node3D in [hull, body] + _doors:
		for child in node.get_children():
			if child is MeshInstance3D and child.name in ["Torso", "Openings", "Door"]:
				meshes.append(child)
	return meshes


## Chemin de la rampe du flanc `side` (monde) : bout au sol, charnière du
## seuil, intérieur du torse.
func ramp_points(side: float) -> Array[Vector3]:
	var panels: Array = _ramps[0 if side < 0.0 else 1]
	var last := panels[RAMP_PANELS - 1] as Node3D
	return [
		last.to_global(Vector3(side * RAMP_PANEL, 0.0, 0.0)),
		(panels[0] as Node3D).global_position,
		body.to_global(Vector3(side * 0.2, DOOR_SILL, DOOR_Z)),
	] as Array[Vector3]


## Portes (charnière au seuil) et rampes repliées derrière, ouverture
## sombre dans le flanc.
func _build_hatches() -> void:
	for side: float in [-1.0, 1.0]:
		_box(&"dark", Vector3(side * (RAMP_X + 0.005), DOOR_SILL + DOOR_HEIGHT * 0.5, DOOR_Z), Vector3(0.005, DOOR_HEIGHT, DOOR_HALF * 2.0))
	_commit("Openings", body)
	for side: float in [-1.0, 1.0]:
		var door := Node3D.new()
		door.name = "Door"
		door.position = Vector3(side * DOOR_X, DOOR_SILL, DOOR_Z)
		body.add_child(door)
		_box(&"panel", Vector3(0.0, DOOR_HEIGHT * 0.5, 0.0), Vector3(0.02, DOOR_HEIGHT, DOOR_HALF * 2.0))
		_box(&"armor", Vector3(side * 0.012, DOOR_HEIGHT * 0.5, 0.0), Vector3(0.006, DOOR_HEIGHT - 0.06, DOOR_HALF * 2.0 - 0.06))
		for k in 2:
			_box(&"seam", Vector3(side * 0.016, DOOR_HEIGHT * (0.3 + 0.4 * k), 0.0), Vector3(0.004, 0.012, DOOR_HALF * 1.6))
		_box(&"metal", Vector3(side * 0.018, DOOR_HEIGHT * 0.55, DOOR_HALF * 0.75), Vector3(0.01, 0.06, 0.03))
		_commit("Door", door)
		_doors.append(door)
		var panels: Array[Node3D] = []
		var parent: Node3D = body
		for k in RAMP_PANELS:
			var panel := Node3D.new()
			panel.name = "Ramp%d" % k
			# Repliés en accordéon : chaque panneau se pose sur le précédent.
			if k == 0:
				panel.position = Vector3(side * RAMP_X, DOOR_SILL, DOOR_Z)
			else:
				panel.position = Vector3(side * RAMP_PANEL, 0.0 if k % 2 == 1 else -2.0 * RAMP_THICK, 0.0)
			parent.add_child(panel)
			_box(&"panel", Vector3(side * RAMP_PANEL * 0.5, -RAMP_THICK * 0.5, 0.0), Vector3(RAMP_PANEL - 0.004, RAMP_THICK, RAMP_HALF * 2.0))
			for tread in 3:
				_box(&"dark", Vector3(side * RAMP_PANEL * (0.2 + 0.3 * tread), 0.002, 0.0), Vector3(0.025, 0.004, RAMP_HALF * 1.8))
			_box(&"stripe", Vector3(side * RAMP_PANEL * 0.5, 0.002, RAMP_HALF - 0.02), Vector3(RAMP_PANEL - 0.02, 0.004, 0.03))
			_box(&"stripe", Vector3(side * RAMP_PANEL * 0.5, 0.002, -RAMP_HALF + 0.02), Vector3(RAMP_PANEL - 0.02, 0.004, 0.03))
			_commit("Panel", panel)
			panels.append(panel)
			parent = panel
		_ramps.append(panels)
	_pose_hatches()


# --- Intérieur ------------------------------------------------------------------------

## Cabine dans le torse (`Interior`, jamais estompée : méta
## `OcclusionFader.KEEP_META`) : plancher, poste de pilotage au poitrail
## (siège, pupitre, écrans des caméras de la tête), poste du tireur sous la
## tourelle (siège, périscope, poignées), sas entre les portes, banquettes
## des passagers face à face, râteliers contre la croupe.
func _build_interior() -> void:
	var interior := Node3D.new()
	interior.name = "Interior"
	interior.set_meta(&"occlusion_keep", true)
	body.add_child(interior)
	var f := FLOOR_Y
	# Plancher, et bandes du sas entre les portes.
	_box(&"floor", Vector3(0.0, f - 0.01, -0.45), Vector3(0.8, 0.02, 2.3))
	for z: float in [-DOOR_HALF, DOOR_HALF]:
		for k in 8:
			_box(&"stripe" if k % 2 == 0 else &"dark", Vector3(-0.35 + k * 0.1, f + 0.001, z), Vector3(0.1, 0.002, 0.03))
	for k in 6:
		_box(&"seam", Vector3(0.0, f + 0.001, -1.5 + k * 0.4), Vector3(0.7, 0.002, 0.008))
	# Poste de pilotage : siège, pupitre en arc, écrans, manches.
	_chair(DOG_SEATS[0], 0.0)
	_box(&"panel", Vector3(0.0, f + 0.1, -1.55), Vector3(0.5, 0.2, 0.1))
	_box(&"dark", Vector3(0.0, f + 0.205, -1.52), Vector3(0.48, 0.01, 0.14))
	for k in 3:
		var x := (k - 1) * 0.15
		_box(&"dark", Vector3(x, f + 0.28, -1.6 + absf(x) * 0.3), Vector3(0.13, 0.11, 0.01))
		_box(&"screen", Vector3(x, f + 0.28, -1.594 + absf(x) * 0.3), Vector3(0.11, 0.09, 0.002))
	for k in 5:
		_box(&"amber" if k % 2 == 0 else &"screen", Vector3(-0.16 + k * 0.08, f + 0.211, -1.53), Vector3(0.02, 0.002, 0.015))
	for side: float in [-1.0, 1.0]:
		_box(&"dark", Vector3(side * 0.09, f + 0.12, -1.38), Vector3(0.015, 0.08, 0.015))
		_box(&"panel", Vector3(side * 0.15, f + 0.07, -1.28), Vector3(0.04, 0.06, 0.16))
	# Cloison basse derrière le pilote.
	_box(&"panel", Vector3(-0.27, f + 0.08, -1.05), Vector3(0.3, 0.16, 0.02))
	_box(&"panel", Vector3(0.27, f + 0.08, -1.05), Vector3(0.3, 0.16, 0.02))
	# Poste du tireur : siège, colonne du périscope, poignées, écran.
	_chair(DOG_SEATS[1], 0.0)
	_box(&"dark", Vector3(0.0, f + 0.32, -0.76), Vector3(0.06, 0.5, 0.06))
	_box(&"metal", Vector3(0.0, f + 0.3, -0.73), Vector3(0.12, 0.05, 0.04))
	for side: float in [-1.0, 1.0]:
		_box(&"dark", Vector3(side * 0.08, f + 0.27, -0.72), Vector3(0.015, 0.05, 0.015))
	_box(&"screen", Vector3(0.0, f + 0.3, -0.709), Vector3(0.07, 0.03, 0.002))
	# Banquettes des passagers, dossier contre le flanc.
	for side: float in [-1.0, 1.0]:
		_box(&"panel", Vector3(side * 0.37, f + SEAT_HEIGHT * 0.5, 0.58), Vector3(0.1, SEAT_HEIGHT, 0.36))
		_box(&"cloth", Vector3(side * 0.37, f + SEAT_HEIGHT + 0.006, 0.58), Vector3(0.1, 0.012, 0.34))
		_box(&"cloth", Vector3(side * 0.43, f + SEAT_HEIGHT + 0.08, 0.58), Vector3(0.02, 0.14, 0.34))
		for k in 2:
			_box(&"stripe", Vector3(side * 0.42, f + SEAT_HEIGHT + 0.05, 0.47 + k * 0.22), Vector3(0.012, 0.1, 0.012))
	# Râteliers et casiers contre la croupe, plafonniers.
	_box(&"panel", Vector3(0.0, f + 0.2, 0.8), Vector3(0.7, 0.4, 0.06))
	for k in 5:
		_box(&"dark", Vector3(-0.24 + k * 0.12, f + 0.22, 0.765), Vector3(0.02, 0.3, 0.012))
		_box(&"metal", Vector3(-0.24 + k * 0.12, f + 0.3, 0.76), Vector3(0.03, 0.12, 0.015))
	# Coque estompée : la cabine ne fait pas d'ombre à sa place.
	_commit("Cabin", interior).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Siège au plancher `at`, tourné de `yaw` (0 : vers l'avant).
func _chair(at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var h := SEAT_HEIGHT
	_box(&"metal", at + turn * Vector3(0.0, h * 0.5, 0.01), turn * Vector3(0.03, h, 0.03))
	_box(&"cloth", at + turn * Vector3(0.0, h + 0.008, 0.0), Vector3(0.12, 0.016, 0.11))
	_box(&"cloth", at + turn * Vector3(0.0, h + 0.1, 0.06), Vector3(0.12, 0.18, 0.02))


# --- Construction ------------------------------------------------------------------

func _make_dog_materials() -> void:
	_materials[&"armor"] = _plain(Color(0.33, 0.37, 0.2), 0.78, 0.15)
	_materials[&"panel"] = _plain(Color(0.28, 0.32, 0.17), 0.82, 0.12)
	_materials[&"seam"] = _plain(Color(0.17, 0.19, 0.11), 0.85, 0.1)
	_materials[&"dark"] = _plain(Color(0.07, 0.07, 0.07), 0.6, 0.4)
	_materials[&"metal"] = _plain(Color(0.32, 0.33, 0.33), 0.35, 0.8)
	_materials[&"rubber"] = _plain(Color(0.05, 0.05, 0.05), 0.95, 0.0)
	_materials[&"missile"] = _plain(Color(0.36, 0.4, 0.22), 0.6, 0.2)
	_materials[&"stripe"] = _plain(Color(0.93, 0.76, 0.08), 0.55, 0.1)
	_materials[&"red"] = _glow(Color(0.95, 0.1, 0.05))
	_materials[&"lamp"] = _glow(Color(1.0, 0.93, 0.78))
	_materials[&"screen"] = _glow(Color(0.25, 0.8, 0.95))
	_materials[&"amber"] = _glow(Color(1.0, 0.6, 0.15))
	_materials[&"cloth"] = _plain(Color(0.2, 0.22, 0.16), 0.95, 0.0)
	_materials[&"floor"] = _plain(Color(0.22, 0.23, 0.22), 0.7, 0.5)
	var glass := _plain(Color(0.3, 0.32, 0.3, 0.6), 0.05, 0.6)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materials[&"glass"] = glass
	var lens := _plain(Color(0.05, 0.07, 0.1), 0.05, 0.9)
	_materials[&"lens"] = lens


func _build_dog() -> void:
	body = Node3D.new()
	body.name = "Body"
	body.position = Vector3(0.0, BODY_Y, 0.0)
	add_child(body)
	hull = Node3D.new()
	hull.name = "Hull"
	hull.scale = Vector3(1.0, 1.0, STRETCH)
	body.add_child(hull)
	_build_torso()
	_build_back()
	_build_neck()
	_commit("Torso", hull)
	_build_head()
	_build_launcher()
	for side: float in [-1.0, 1.0]:
		_build_missile(side)
	for i in DOG_HIPS.size():
		_build_dog_leg(i)
	_build_hatches()
	_build_interior()


## Torse (profil relevé sur la vue de côté) : poitrail haut et profond, dos
## plat, ventre qui remonte vers une croupe fine ; dessous sombre. Plaques de
## flanc, joint sous le rebord du dos, grille, feux arrière.
func _build_torso() -> void:
	# z, demi-largeur, bas, haut, chanfreins (haut, bas), repère du torse.
	var sections: Array[Array] = [
		[-1.97, 0.36, -0.3, 0.22, 0.1, 0.12],
		[-1.85, 0.46, -0.42, 0.32, 0.14, 0.18],
		[-1.48, 0.52, -0.57, 0.38, 0.16, 0.2],
		[-1.1, 0.54, -0.67, 0.41, 0.16, 0.22],
		[-0.55, 0.53, -0.6, 0.4, 0.15, 0.2],
		[-0.19, 0.51, -0.5, 0.39, 0.14, 0.16],
		[0.32, 0.5, -0.17, 0.4, 0.14, 0.08],
		[0.9, 0.52, -0.12, 0.41, 0.14, 0.08],
		[1.55, 0.48, -0.02, 0.43, 0.12, 0.06],
		[1.9, 0.36, 0.15, 0.38, 0.1, 0.04],
		[1.96, 0.3, 0.18, 0.34, 0.06, 0.03],
	]
	var rings: Array[PackedVector3Array] = []
	for s in sections:
		rings.append(ring(Vector3(0.0, 0.0, s[0]), Vector3.RIGHT, Vector3.UP, s[1], s[2], s[3], s[4], s[5]))
	_loft(rings, func(_section: int, facet: int) -> StringName: return &"dark" if facet == 3 else (&"panel" if facet == 7 else &"armor"))
	for side: float in [-1.0, 1.0]:
		# Grandes plaques : poitrail, flanc (jusqu'à la taille), arrière.
		_side_plate(&"armor", side, 0.46, [Vector2(-1.92, 0.18), Vector2(-1.55, 0.3), Vector2(-1.4, -0.1), Vector2(-1.55, -0.5), Vector2(-1.85, -0.36)], 0.05)
		_side_plate(&"panel", side, 0.52, [Vector2(-1.3, 0.22), Vector2(-0.34, 0.24), Vector2(-0.34, -0.47), Vector2(-0.6, -0.55), Vector2(-1.2, -0.5)])
		_side_plate(&"panel", side, 0.5, [Vector2(0.45, 0.3), Vector2(1.6, 0.32), Vector2(1.8, 0.2), Vector2(1.55, 0.14), Vector2(0.6, 0.02)])
		# Rebord du dos et son joint, le long du flanc.
		_box(&"armor", Vector3(side * 0.53, 0.33, -0.1), Vector3(0.04, 0.06, 3.3))
		_box(&"seam", Vector3(side * 0.535, 0.27, -0.1), Vector3(0.02, 0.015, 3.2))
		_box(&"seam", Vector3(side * 0.555, -0.1, -0.5), Vector3(0.01, 0.4, 0.02))
		# Grille d'aération du flanc, feux arrière.
		for k in 5:
			_box(&"dark", Vector3(side * 0.5, -0.05, 0.4 + k * 0.06), Vector3(0.02, 0.09, 0.03))
		_box(&"red", Vector3(side * 0.16, 0.27, 1.965), Vector3(0.08, 0.04, 0.02))
	_box(&"dark", Vector3(0.0, 0.26, 1.962), Vector3(0.18, 0.1, 0.02))
	_build_pelvis()


## Bassin : caisson blindé sous la croupe, entre les cuissards, qui porte
## l'axe des hanches ; il relie les pattes arrière au torse.
func _build_pelvis() -> void:
	var hip := DOG_HIPS[2]
	var pelvis: Array[PackedVector3Array] = [
		ring(Vector3(0.0, 0.0, 0.62), Vector3.RIGHT, Vector3.UP, 0.44, -0.3, 0.02, 0.04, 0.14),
		ring(Vector3(0.0, 0.0, 0.85), Vector3.RIGHT, Vector3.UP, 0.48, -0.58, 0.05, 0.05, 0.16),
		ring(Vector3(0.0, 0.0, 1.45), Vector3.RIGHT, Vector3.UP, 0.48, -0.58, 0.08, 0.05, 0.16),
		ring(Vector3(0.0, 0.0, 1.72), Vector3.RIGHT, Vector3.UP, 0.4, -0.32, 0.1, 0.05, 0.12),
	]
	_loft(pelvis, func(_section: int, facet: int) -> StringName: return &"dark" if facet == 3 else &"armor")
	# Axe des hanches, d'un cuissard à l'autre.
	_cylinder(&"dark", Vector3(-0.5, hip.y, hip.z / STRETCH), Vector3(0.5, hip.y, hip.z / STRETCH), 0.2, 16)
	for side: float in [-1.0, 1.0]:
		_side_plate(&"panel", side, 0.48, [Vector2(0.9, 0.02), Vector2(1.4, 0.04), Vector2(1.5, -0.3), Vector2(1.3, -0.52), Vector2(0.95, -0.5), Vector2(0.85, -0.25)], 0.02)
		_box(&"seam", Vector3(side * 0.505, -0.27, 1.15), Vector3(0.01, 0.02, 0.5))


## Dos : plaque centrale sombre à trois boulons (vue de dessus), cadre
## porte-charge (longerons, montants, traverses, poignées), antennes fouets,
## flexibles noirs en U sur la croupe.
func _build_back() -> void:
	_box(&"dark", Vector3(0.0, 0.42, -0.1), Vector3(0.42, 0.03, 1.1))
	for k in 3:
		_cylinder(&"metal", Vector3(0.0, 0.43, -0.45 + k * 0.35), Vector3(0.0, 0.46, -0.45 + k * 0.35), 0.035, 8)
	for side: float in [-1.0, 1.0]:
		_box(&"metal", Vector3(side * 0.4, 0.58, 0.1), Vector3(0.06, 0.06, 2.4))
		for z: float in [-1.0, 0.1, 1.2]:
			_box(&"dark", Vector3(side * 0.4, 0.49, z), Vector3(0.07, 0.16, 0.07))
		for z: float in [-1.15, 1.35]:
			_box(&"metal", Vector3(side * 0.4, 0.68, z), Vector3(0.03, 0.14, 0.03))
			_box(&"metal", Vector3(side * 0.4, 0.74, z + (0.06 if z > 0.0 else -0.06)), Vector3(0.03, 0.03, 0.15))
	for z: float in [-1.0, 1.2]:
		_box(&"metal", Vector3(0.0, 0.58, z), Vector3(0.8, 0.05, 0.06))
	for spot: Vector3 in [Vector3(0.28, 0.61, 0.55), Vector3(0.34, 0.61, 0.95)]:
		_box(&"dark", spot, Vector3(0.12, 0.06, 0.12))
		_cylinder(&"dark", spot, spot + Vector3(0.0, 0.2, 0.0), 0.045, 8)
		_cylinder(&"metal", spot + Vector3(0.0, 0.2, 0.0), spot + Vector3(0.0, 1.45, 0.0), 0.012, 5)
		_cylinder(&"dark", spot + Vector3(0.0, 1.43, 0.0), spot + Vector3(0.0, 1.47, 0.0), 0.025, 6)
	var loop: Array[Vector3] = []
	for k in 9:
		var a := PI * k / 8.0
		loop.append(Vector3(-cos(a) * 0.24, 0.46, 1.5 + sin(a) * 0.25))
	loop.push_front(Vector3(-0.24, 0.46, 0.6))
	loop.append(Vector3(0.24, 0.46, 0.6))
	for k in loop.size() - 1:
		_cylinder(&"rubber", loop[k], loop[k + 1], 0.035, 6)


## Cou : bloc blindé qui monte du haut du poitrail sous l'arrière de la
## tête, flexibles des deux côtés, boîtier capteur noir devant l'épaule.
func _build_neck() -> void:
	var low := Vector3(0.0, 0.18, -1.7)
	var high := Vector3(0.0, 0.62, -1.5)
	var a := ring(low, Vector3.RIGHT, Vector3.BACK, 0.3, -0.28, 0.24, 0.08, 0.08)
	var b := ring(high, Vector3.RIGHT, Vector3.BACK, 0.27, -0.24, 0.2, 0.07, 0.07)
	_loft([a, b] as Array[PackedVector3Array], func(_s: int, _f: int) -> StringName: return &"armor")
	for side: float in [-1.0, 1.0]:
		var hose: Array[Vector3] = [Vector3(side * 0.3, 0.28, -1.45), Vector3(side * 0.33, 0.5, -1.55), Vector3(side * 0.3, 0.66, -1.72), Vector3(side * 0.26, 0.74, -1.62)]
		for k in hose.size() - 1:
			_cylinder(&"rubber", hose[k], hose[k + 1], 0.035, 6)
	_box(&"dark", Vector3(-0.3, 0.16, -1.98), Vector3(0.2, 0.16, 0.12))
	_box(&"metal", Vector3(-0.3, 0.16, -2.045), Vector3(0.11, 0.07, 0.01))


## Tête (profil relevé sur la vue de côté) : long caisson en coin, plus haut
## au milieu, face inclinée vers l'avant, bas plat, arrière qui descend sur le
## cou ; articulation ronde sur chaque joue ; face sombre à bandeau lumineux
## et trois objectifs.
func _build_head() -> void:
	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, 0.75, -1.94 * STRETCH + 0.42)
	body.add_child(head)
	var sections: Array[Array] = [
		[-0.86, 0.22, 0.0, 0.14, 0.04, 0.03],
		[-0.74, 0.27, -0.15, 0.18, 0.06, 0.05],
		[-0.6, 0.3, -0.22, 0.23, 0.08, 0.06],
		[-0.1, 0.32, -0.23, 0.33, 0.1, 0.07],
		[0.3, 0.34, -0.31, 0.3, 0.1, 0.08],
		[0.8, 0.33, -0.33, 0.17, 0.08, 0.08],
		[0.94, 0.28, -0.08, 0.1, 0.04, 0.03],
	]
	var rings: Array[PackedVector3Array] = []
	for s in sections:
		rings.append(ring(Vector3(0.0, 0.0, s[0]), Vector3.RIGHT, Vector3.UP, s[1], s[2], s[3], s[4], s[5]))
	_loft(rings, func(_section: int, facet: int) -> StringName: return &"panel" if facet == 7 else &"armor")
	for side: float in [-1.0, 1.0]:
		_side_plate(&"panel", side, 0.31, [Vector2(-0.65, 0.18), Vector2(0.05, 0.28), Vector2(0.2, 0.05), Vector2(0.05, -0.2), Vector2(-0.6, -0.18)])
		# Articulation de la tête sur la joue.
		_cylinder(&"dark", Vector3(side * 0.3, -0.16, 0.35), Vector3(side * 0.4, -0.16, 0.35), 0.16, 14)
		_cylinder(&"metal", Vector3(side * 0.4, -0.16, 0.35), Vector3(side * 0.42, -0.16, 0.35), 0.08, 10)
		_box(&"seam", Vector3(side * 0.335, 0.1, -0.35), Vector3(0.01, 0.3, 0.015))
	_box(&"seam", Vector3(0.0, 0.335, -0.1), Vector3(0.4, 0.01, 0.015))
	# Face inclinée : cadre sombre, bandeau lumineux en haut, objectifs.
	var top := Vector3(0.0, 0.13, -0.86)
	var bottom := Vector3(0.0, -0.14, -0.75)
	var normal := Vector3(0.0, -0.38, -0.92).normalized()
	var lift := normal * 0.012
	_quad(&"dark", top + Vector3(-0.19, 0.0, 0.0) + lift, top + Vector3(0.19, 0.0, 0.0) + lift, bottom + Vector3(0.23, 0.0, 0.0) + lift, bottom + Vector3(-0.23, 0.0, 0.0) + lift, Vector3(0.0, 0.0, -0.5))
	var at := func(u: float, v: float) -> Vector3: return top.lerp(bottom, v) + Vector3(u, 0.0, 0.0) + normal * 0.015
	_quad(&"lamp", at.call(-0.15, 0.08), at.call(0.15, 0.08), at.call(0.15, 0.24), at.call(-0.15, 0.24), Vector3(0.0, 0.0, -0.5))
	for lens: Vector3 in [Vector3(-0.08, 0.55, 0.055), Vector3(0.08, 0.55, 0.055), Vector3(0.0, 0.8, 0.035)]:
		var center: Vector3 = at.call(lens.x, lens.y)
		_cylinder(&"metal", center - normal * 0.005, center + normal * 0.02, lens.z + 0.015, 12)
		_cylinder(&"lens", center + normal * 0.02, center + normal * 0.03, lens.z, 12)
	_commit("Sensors", head)


## Tourelle en caisson sur un pied tournant, au milieu du dos : bras
## latéraux, couronne dentée, caisson chanfreiné à poignées et loquets,
## embrasure et canon courts à l'avant.
func _build_launcher() -> void:
	var ring_z := -0.25 * STRETCH
	_cylinder(&"dark", Vector3(0.0, 0.45, ring_z), Vector3(0.0, 0.64, ring_z), 0.22, 14)
	_cylinder(&"metal", Vector3(0.0, 0.62, ring_z), Vector3(0.0, 0.66, ring_z), 0.26, 14)
	_commit("LauncherRing", body)
	gun_pivot = Node3D.new()
	gun_pivot.name = "GunPivot"
	gun_pivot.position = Vector3(0.0, 0.64, ring_z)
	body.add_child(gun_pivot)
	_box(&"dark", Vector3(0.0, 0.2, 0.12), Vector3(0.18, 0.4, 0.18))
	for side: float in [-1.0, 1.0]:
		_box(&"panel", Vector3(side * 0.42, 0.38, 0.0), Vector3(0.06, 0.5, 0.22))
		_cylinder(&"dark", Vector3(side * 0.39, 0.62, 0.0), Vector3(side * 0.48, 0.62, 0.0), 0.15, 14)
		_cylinder(&"metal", Vector3(side * 0.48, 0.62, 0.0), Vector3(side * 0.5, 0.62, 0.0), 0.08, 10)
	_box(&"dark", Vector3(0.0, 0.08, 0.0), Vector3(0.9, 0.05, 0.2))
	var box: Array[PackedVector3Array] = [
		ring(Vector3(0.0, 0.72, 0.52), Vector3.RIGHT, Vector3.UP, 0.36, -0.36, 0.36, 0.07, 0.05),
		ring(Vector3(0.0, 0.72, -0.52), Vector3.RIGHT, Vector3.UP, 0.36, -0.36, 0.36, 0.07, 0.05),
	]
	_loft(box, func(_s: int, facet: int) -> StringName: return &"panel" if facet == 7 else &"armor")
	# Nervures, poignées et loquets.
	for side: float in [-1.0, 1.0]:
		_box(&"seam", Vector3(side * 0.362, 0.72, 0.0), Vector3(0.01, 0.46, 0.85))
		_box(&"armor", Vector3(side * 0.37, 0.72, 0.0), Vector3(0.02, 0.38, 0.7))
		for z: float in [-0.3, 0.3]:
			_box(&"metal", Vector3(side * 0.39, 0.95, z), Vector3(0.03, 0.05, 0.08))
	for z: float in [-0.25, 0.25]:
		_box(&"metal", Vector3(-0.15, 1.11, z), Vector3(0.03, 0.06, 0.03))
		_box(&"metal", Vector3(0.15, 1.11, z), Vector3(0.03, 0.06, 0.03))
		_box(&"metal", Vector3(0.0, 1.14, z), Vector3(0.33, 0.025, 0.03))
	_box(&"dark", Vector3(0.0, 0.67, -0.525), Vector3(0.3, 0.2, 0.02))
	_cylinder(&"metal", Vector3(0.0, 0.67, -0.52), Vector3(0.0, 0.67, -0.85), 0.035, 8)
	_cylinder(&"dark", Vector3(0.0, 0.67, -0.77), Vector3(0.0, 0.67, -0.85), 0.05, 8)
	_commit("Launcher", gun_pivot)


## Missile le long du flanc `side` : corps à trois bandes jaunes, autodirecteur
## vitré, ailettes longues et empennage en croix, rail de lancement.
func _build_missile(side: float) -> void:
	_box(&"metal", Vector3(side * 0.6, MISSILE_Y, -0.75), Vector3(0.12, 0.08, 2.0))
	_box(&"dark", Vector3(side * 0.58, MISSILE_Y - 0.06, -0.75), Vector3(0.1, 0.05, 1.6))
	_commit("Rail%s" % ("L" if side < 0.0 else "R"), hull)
	var missile := Node3D.new()
	missile.name = "Missile%s" % ("L" if side < 0.0 else "R")
	missile.position = Vector3(side * MISSILE_X, MISSILE_Y, MISSILE_NOSE)
	hull.add_child(missile)
	var r := MISSILE_RADIUS
	var tail := MISSILE_LENGTH
	_cylinder(&"missile", Vector3(0.0, 0.0, 0.2), Vector3(0.0, 0.0, tail), r, 14)
	_cylinder(&"missile", Vector3(0.0, 0.0, 0.08), Vector3(0.0, 0.0, 0.2), r * 0.86, 14)
	_cylinder(&"metal", Vector3(0.0, 0.0, 0.04), Vector3(0.0, 0.0, 0.08), r * 0.7, 14)
	_cylinder(&"glass", Vector3(0.0, 0.0, -0.02), Vector3(0.0, 0.0, 0.04), r * 0.62, 14)
	_cylinder(&"lens", Vector3(0.0, 0.0, 0.02), Vector3(0.0, 0.0, 0.05), r * 0.3, 10)
	for z: float in [0.38, 1.55, 2.25]:
		_cylinder(&"stripe", Vector3(0.0, 0.0, z), Vector3(0.0, 0.0, z + 0.1), r + 0.004, 14)
	# Ailettes longues (à plat) et empennage en croix.
	_box(&"missile", Vector3(0.0, 0.0, 1.95), Vector3(r * 2.0 + 0.3, 0.015, 1.5))
	_box(&"missile", Vector3(0.0, 0.0, tail - 0.12), Vector3(r * 2.0 + 0.28, 0.015, 0.2))
	_box(&"missile", Vector3(0.0, 0.0, tail - 0.12), Vector3(0.015, r * 2.0 + 0.28, 0.2))
	_box(&"seam", Vector3(side * r * 0.98, 0.05, 1.0), Vector3(0.01, 0.08, 0.3))
	_commit("Body", missile)
	missile_nodes.append(missile)


## Patte `index` (0, 1 : avant ; 2, 3 : arrière) : épaule qui s'incline
## (axe Z), segments articulés (axe X), chacun le long de son -Y. Grosse
## épaulière ou cuissard blindé, plus large que le torse (vue de dessus),
## gros disque de hanche sur le cuissard.
func _build_dog_leg(index: int) -> void:
	var front := index < 2
	var side := -1.0 if DOG_HIPS[index].x < 0.0 else 1.0
	var lengths := [ARM, FOREARM, PASTERN] if front else [THIGH, SHIN, HOCK]
	var hip := Node3D.new()
	hip.name = "Hip%d" % index
	hip.position = DOG_HIPS[index]
	body.add_child(hip)
	var upper := Node3D.new()
	upper.name = "Upper"
	hip.add_child(upper)
	if front:
		_side_plate(&"armor", side, 0.0, [Vector2(-0.5, 0.3), Vector2(0.1, 0.42), Vector2(0.32, 0.2), Vector2(0.3, -0.2), Vector2(0.0, -0.36), Vector2(-0.45, -0.1)], 0.3)
		_side_plate(&"panel", side, 0.3, [Vector2(-0.38, 0.22), Vector2(0.08, 0.32), Vector2(0.22, 0.14), Vector2(0.2, -0.14), Vector2(-0.02, -0.26), Vector2(-0.34, -0.06)], 0.02)
		_cylinder(&"dark", Vector3(side * 0.32, -0.02, 0.05), Vector3(side * 0.35, -0.02, 0.05), 0.1, 12)
	else:
		_side_plate(&"armor", side, 0.02, [Vector2(-0.4, 0.42), Vector2(0.25, 0.48), Vector2(0.45, 0.2), Vector2(0.42, -0.35), Vector2(0.15, -0.62), Vector2(-0.2, -0.55), Vector2(-0.42, -0.1)], 0.28)
		# Gros disque de hanche : couronne sombre, moyeu gris, axe.
		_cylinder(&"dark", Vector3(side * 0.3, 0.0, 0.0), Vector3(side * 0.34, 0.0, 0.0), 0.34, 20)
		_cylinder(&"metal", Vector3(side * 0.34, 0.0, 0.0), Vector3(side * 0.36, 0.0, 0.0), 0.17, 16)
		_cylinder(&"dark", Vector3(side * 0.36, 0.0, 0.0), Vector3(side * 0.375, 0.0, 0.0), 0.06, 8)
	_limb(&"armor", 0.1, lengths[0] - 0.05, 0.18, 0.16, 0.2 if front else 0.24, 0.16)
	_box(&"panel", Vector3(0.0, -lengths[0] * 0.6, -0.17 if front else -0.17), Vector3(0.26, lengths[0] * 0.5, 0.03))
	_commit("Upper", upper)
	var lower := Node3D.new()
	lower.name = "Lower"
	lower.position = Vector3(0.0, -lengths[0], 0.0)
	upper.add_child(lower)
	_joint(side, 0.12 if front else 0.19, 0.2)
	_limb(&"armor", 0.04, lengths[1] - 0.04, 0.17, 0.15, 0.17, 0.14)
	# Vérins noirs derrière le segment, plaque devant.
	_cylinder(&"dark", Vector3(-0.07, -0.1, 0.17), Vector3(-0.07, -lengths[1] + 0.1, 0.15), 0.035, 8)
	_cylinder(&"dark", Vector3(0.07, -0.1, 0.17), Vector3(0.07, -lengths[1] + 0.1, 0.15), 0.035, 8)
	_box(&"panel", Vector3(0.0, -lengths[1] * 0.5, -0.155), Vector3(0.24, lengths[1] * 0.6, 0.03))
	_commit("Lower", lower)
	var last := Node3D.new()
	last.name = "Last"
	last.position = Vector3(0.0, -lengths[1], 0.0)
	lower.add_child(last)
	_joint(side, 0.11 if front else 0.13, 0.18)
	_limb(&"armor", 0.04, lengths[2] - 0.02, 0.15, 0.14, 0.14, 0.13)
	_box(&"dark", Vector3(0.0, -lengths[2] * 0.5, 0.14), Vector3(0.1, lengths[2] * 0.6, 0.03))
	_commit("Last", last)
	var paw := Node3D.new()
	paw.name = "Paw"
	paw.position = Vector3(0.0, -lengths[2], 0.0)
	last.add_child(paw)
	_build_paw()
	_commit("Paw", paw)
	_coxae.append(hip)
	_femurs.append(upper)
	_tibias.append(lower)
	_lasts.append(last)
	_paws.append(paw)


## Articulation : disque noir (axe X) de demi-largeur `half`, chapeau
## métallique dehors, moyeu dedans.
func _joint(side: float, radius: float, half: float) -> void:
	_cylinder(&"dark", Vector3(-half, 0.0, 0.0), Vector3(half, 0.0, 0.0), radius, 16)
	_cylinder(&"metal", Vector3(side * half, 0.0, 0.0), Vector3(side * (half + 0.02), 0.0, 0.0), radius * 0.55, 12)
	_cylinder(&"dark", Vector3(side * (half + 0.02), 0.0, 0.0), Vector3(side * (half + 0.03), 0.0, 0.0), radius * 0.2, 8)
	_cylinder(&"rubber", Vector3(-side * half, 0.0, 0.0), Vector3(-side * (half + 0.01), 0.0, 0.0), radius * 0.6, 10)


## Pied long et large (vue de côté : 0,58 de long, 0,2 de haut ; vue de face :
## 0,49 de large) : talon, plante, quatre doigts à griffes vers l'avant.
func _build_paw() -> void:
	_box(&"armor", Vector3(0.0, -0.1, 0.02), Vector3(0.34, 0.2, 0.22))
	_box(&"rubber", Vector3(0.0, -0.17, 0.1), Vector3(0.24, 0.06, 0.1))
	_box(&"panel", Vector3(0.0, -0.12, -0.16), Vector3(0.44, 0.16, 0.2))
	for k in 4:
		var x := -0.165 + k * 0.11
		var reach := 0.0 if k == 0 or k == 3 else 0.04
		_box(&"armor", Vector3(x, -0.13, -0.3 - reach), Vector3(0.095, 0.13, 0.14))
		_box(&"seam", Vector3(x, -0.065, -0.3 - reach), Vector3(0.07, 0.01, 0.1))
		_box(&"dark", Vector3(x, -0.17, -0.41 - reach), Vector3(0.07, 0.07, 0.1))


## Segment de patte octogonal chanfreiné le long de -Y, de `start` à `end`
## (m sous l'articulation) ; demi-largeur (x) et demi-épaisseur (z) en haut
## et en bas.
func _limb(key: StringName, start: float, end: float, width_top: float, width_bottom: float, depth_top: float, depth_bottom: float) -> void:
	var rings: Array[PackedVector3Array] = [
		ring(Vector3(0.0, -start, 0.0), Vector3.RIGHT, Vector3.BACK, width_top, -depth_top, depth_top, depth_top * 0.35, depth_top * 0.35),
		ring(Vector3(0.0, -end, 0.0), Vector3.RIGHT, Vector3.BACK, width_bottom, -depth_bottom, depth_bottom, depth_bottom * 0.35, depth_bottom * 0.35),
	]
	_loft(rings, func(_s: int, _f: int) -> StringName: return key)


## Plaque de blindage pleine (polygone convexe `outline`, points (z, y))
## posée sur le flanc `side`, à `x` de l'axe, épaisse de `thickness`.
func _side_plate(key: StringName, side: float, x: float, outline: Array[Vector2], thickness: float = 0.03) -> void:
	var outer := PackedVector3Array()
	var inner := PackedVector3Array()
	for p in outline:
		outer.append(Vector3(side * (x + thickness), p.y, p.x))
		inner.append(Vector3(side * x, p.y, p.x))
	var center := (_centroid(outer) + _centroid(inner)) * 0.5
	var mid_outer := _centroid(outer)
	var mid_inner := _centroid(inner)
	for i in outline.size():
		var j := (i + 1) % outline.size()
		_tri(key, mid_outer, outer[i], outer[j], center)
		# Face intérieure aussi : vue de l'autre côté, la plaque reste pleine.
		_tri(key, mid_inner, inner[i], inner[j], center)
		_quad(key, outer[i], outer[j], inner[j], inner[i], center)


# --- Pattes --------------------------------------------------------------------------

## Cinématique inverse : l'épaule s'incline vers le pied ; le dernier segment
## part de la cheville (au-dessus du pied) avec son inclinaison ; bras et
## avant-bras (coude vers l'arrière) ou cuisse et jambe (genou vers l'avant)
## rejoignent son haut ; le pied reste à plat.
func _solve_legs() -> void:
	var basis := global_basis if is_inside_tree() else Basis()
	for i in _coxae.size():
		var front := i < 2
		var upper_length := ARM if front else THIGH
		var lower_length := FOREARM if front else SHIN
		var last_length := PASTERN if front else HOCK
		var tilt := lerpf(PASTERN_TILT, CROUCH_PASTERN_TILT, _crouch) if front else lerpf(lerpf(HOCK_TILT, CROUCH_HOCK_TILT, _crouch), SIT_HOCK_TILT, _sit)
		var ankle_world := _feet[i] + basis * Vector3(0.0, PAW_HEIGHT, 0.0)
		var joint_world := ankle_world + basis * (Vector3(0.0, cos(tilt), sin(tilt)) * last_length)
		var to_local := func(point: Vector3) -> Vector3: return (body.to_local(point) if is_inside_tree() else point - body.position) - DOG_HIPS[i]
		var joint: Vector3 = to_local.call(joint_world)
		var ankle: Vector3 = to_local.call(ankle_world)
		var roll := atan2(joint.x, -joint.y)
		_coxae[i].rotation = Vector3(0.0, 0.0, roll)
		var unroll := Basis(Vector3.BACK, roll).inverse()
		joint = unroll * joint
		ankle = unroll * ankle
		var target := Vector2(joint.z, joint.y)
		var reach := clampf(target.length(), 0.25, upper_length + lower_length - 0.01)
		var aim := atan2(-target.x, -target.y)
		var bend := acos(clampf((upper_length * upper_length + reach * reach - lower_length * lower_length) / (2.0 * upper_length * reach), -1.0, 1.0))
		var upper_angle := aim - bend if front else aim + bend
		var knee := Vector2(-sin(upper_angle), -cos(upper_angle)) * upper_length
		var lower_angle := atan2(-(target.x - knee.x), -(target.y - knee.y))
		var end := knee + Vector2(-sin(lower_angle), -cos(lower_angle)) * lower_length
		var last_angle := atan2(-(ankle.z - end.x), -(ankle.y - end.y))
		_femurs[i].rotation = Vector3(upper_angle, 0.0, 0.0)
		_tibias[i].rotation = Vector3(lower_angle - upper_angle, 0.0, 0.0)
		_lasts[i].rotation = Vector3(last_angle - lower_angle, 0.0, 0.0)
		_paws[i].rotation = Vector3(-last_angle, 0.0, -roll)

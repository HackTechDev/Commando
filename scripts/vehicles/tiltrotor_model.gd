@tool
class_name TiltrotorModel
extends FacetModel
## Convertible quadrirotor (fictif), construit en code comme les soldats :
## long fuselage à facettes au nez en bec, deux paires d'ailes courtes, quatre
## nacelles hautes et chanfreinées portant chacune un rotor, tourelle sous le
## menton, canon latéral, crochets d'élingage et train d'atterrissage.
##
## Repère : l'avant vers -Z, posé au sol (y = 0) ; environ 17 m de long et
## 17 m d'envergure rotors compris (avant mise à l'échelle par `Tiltrotor`).
## Soute ouverte à l'arrière : la queue relevée laisse passer une rampe
## abaissée jusqu'au sol ; plancher, bancs et cloison du cockpit à l'intérieur
## (`Interior`, qui reste opaque quand la coque devient translucide). Les facettes sont en ombrage plat ; les
## rotors tournent à `rotor_speed` tours par seconde (disque flou au-delà de
## `BLUR_SPEED`).

## ENEMY : livrée de l'ennemi (sable et brun), pour ses appareils de
## renforts (`EnemyTransport`).
enum Livery { OLIVE, GREY, WINTER, ENEMY }

## Nacelles : centre au sol (x, z) ; les rotors tournent en sens contraires
## d'un côté à l'autre.
const NACELLES: Array[Vector2] = [Vector2(-4.8, -3.0), Vector2(4.8, -3.0), Vector2(-5.2, 4.4), Vector2(5.2, 4.4)]
const NACELLE_BOTTOM := 1.2
const NACELLE_TOP := 5.4
const NACELLE_HALF := Vector2(0.72, 0.95)
const ROTOR_RADIUS := 3.3
const BLUR_SPEED := 2.5
## Ailes : position (z) et hauteur.
const WINGS: Array[float] = [-3.0, 4.4]
const WING_HEIGHT := 3.0
## Sections du fuselage, de la pointe à la queue : z, demi-largeur, bas,
## haut, chanfrein haut, chanfrein bas.
const HULL: Array[Array] = [
	[-8.3, 0.12, 2.0, 2.2, 0.05, 0.05],
	[-7.2, 0.6, 1.7, 2.6, 0.2, 0.2],
	[-5.9, 1.0, 1.35, 2.85, 0.45, 0.35],
	[-4.6, 1.45, 1.1, 3.35, 0.6, 0.45],
	[-3.0, 1.65, 1.0, 3.6, 0.6, 0.5],
	[2.5, 1.7, 1.0, 3.55, 0.6, 0.5],
	[5.0, 1.65, 1.05, 3.5, 0.55, 0.3],
	[7.0, 1.45, 2.65, 3.45, 0.35, 0.2],
	[8.3, 1.0, 3.0, 3.35, 0.15, 0.1],
]
## Soute : plancher (hauteur), de la cloison du cockpit à la rampe (z),
## demi-largeur intérieure ; rampe abaissée jusqu'au sol en `RAMP_END`.
const FLOOR := 1.15
const CABIN_FRONT := -3.2
const CABIN_BACK := 5.0
const CABIN_HALF_WIDTH := 1.5
const CABIN_CEILING := 3.4
## Hauteur des parois intérieures (sous les chanfreins hauts de la coque).
const CABIN_WALL_TOP := 2.9
const RAMP_END := 8.8
## Poste de pilotage du quadrirotor : avant du plancher, places (x, z).
const COCKPIT_FRONT := -5.6
const PILOT_X := 0.55
const PILOT_Z := -4.4
## Pivot du canon latéral (côté droit du cockpit).
const DOOR_GUN := Vector3(1.75, 2.45, -4.3)
const RAMP_HALF_WIDTH := 1.3
## Angle de la rampe autour de sa charnière (rotation sur X) : abaissée
## jusqu'au sol, ou relevée sous la queue.
const RAMP_OPEN_ANGLE := 0.2939
## Relevée, elle va de la charnière au bout de la queue (le bout se replie :
## longueur ramenée à `RAMP_CLOSED_LENGTH`).
const RAMP_CLOSED_ANGLE := -0.5109
const RAMP_CLOSED_LENGTH := 0.953
## Facettes de dessous de la queue, ouvertes sur la soute : (section,
## segment) des chanfreins bas et du fond.
const TAIL_OPENING: Array[Vector2i] = [Vector2i(6, 2), Vector2i(6, 3), Vector2i(6, 4), Vector2i(7, 2), Vector2i(7, 3), Vector2i(7, 4)]
## Transparence de la coque quand un opérateur est à bord.
const CUTAWAY := 0.85
## Facettes vitrées : (section de départ, segment de l'anneau).
const GLASS: Array[Vector2i] = [Vector2i(2, 0), Vector2i(2, 6), Vector2i(3, 0), Vector2i(3, 6)]

const COLORS := {
	Livery.OLIVE: Color(0.46, 0.47, 0.39),
	Livery.GREY: Color(0.56, 0.57, 0.55),
	Livery.WINTER: Color(0.75, 0.76, 0.78),
	Livery.ENEMY: Color(0.55, 0.47, 0.34),
}

@export var livery: Livery = Livery.OLIVE
@export var tail_number: String = "07"
## Tours par seconde (0 : rotors arrêtés).
@export var rotor_speed: float = 0.0
@export_range(2, 6) var blade_count: int = 3

## Cotes de la cellule (repère du modèle, avant la mise à l'échelle
## `game_scale` par `Tiltrotor`) : celles du quadrirotor ; une autre cellule
## (`OspreyModel`) les redéfinit dans `_init`.
var game_scale: float = 1.25
var floor_height: float = FLOOR
## Train rentré quoi qu'il arrive (stationnaire loin du sol, générique) ;
## cellules à train escamotable seulement.
var gear_locked_up: bool = false
var cabin_front: float = CABIN_FRONT
var cabin_back: float = CABIN_BACK
var cabin_half_width: float = CABIN_HALF_WIDTH
var cabin_ceiling: float = CABIN_CEILING
var ramp_end: float = RAMP_END
var ramp_half_width: float = RAMP_HALF_WIDTH
## Hauteur des rebords de la rampe (m ; 0 : aucun).
var ramp_rail: float = 0.0
var ramp_open_angle: float = RAMP_OPEN_ANGLE
var ramp_closed_angle: float = RAMP_CLOSED_ANGLE
var ramp_closed_length: float = RAMP_CLOSED_LENGTH
## Vol du quadrirotor : centre de l'assiette (repère du modèle), piqué par
## m/s de croisière, cabré de l'arrondi, limites (degrés), lissage (1/s),
## avance et limite d'inclinaison des disques (rad).
const QUAD_CENTER := Vector3(0, 2.2, 0.5)
const QUAD_CRUISE_PITCH := 0.12
const QUAD_FLARE := 5.0
const QUAD_PITCH_LIMIT := 14.0
const QUAD_BANK_LIMIT := 25.0
const QUAD_ATTITUDE_RATE := 2.5
const QUAD_DISC_LEAD := 0.8
const QUAD_DISC_LIMIT := 0.14
## Durée de la pose d'un dévers, de la première roue à la dernière (s).
const SETTLE_TIME := 1.2
## Conversion du quadrirotor : bascule maximale des nacelles vers l'avant
## (degrés depuis la verticale), vitesses (m/s) où elle commence et où elle
## est complète, vitesse des vérins (°/s), part de l'accélération (° par
## m/s²), hauteur (m) sous laquelle elles restent dressées, part de la
## croisière où elles sont couchées en vol rapide.
const QUAD_TILT_MAX := 70.0
const QUAD_TILT_FROM := 8.0
const QUAD_TILT_FULL := 30.0
const QUAD_TILT_RATE := 30.0
const QUAD_TILT_ACCEL := 2.0
const QUAD_TILT_HEIGHT := 2.0
const QUAD_CRUISE_CONVERTED := 0.8
## Vitesse du vol rapide du quadrirotor (m/s).
const QUAD_CRUISE_SPEED := 40.0
## Porte d'équipage du quadrirotor, à bâbord sous l'aile avant : de z à z,
## flanc (x), course de la porte coulissante vers l'avant.
const QUAD_DOOR_Z := Vector2(-3.1, -2.15)
const QUAD_DOOR_X := -1.66
const QUAD_DOOR_TOP := 2.62
const QUAD_DOOR_SLIDE := 1.05
## Potence de la corde, sous l'aile avant, au-dessus de la porte : pied
## contre le flanc, bout (où pend la corde).
const HOIST_ROOT := Vector3(-1.62, 2.66, -2.625)
const HOIST_TIP := Vector3(-2.55, 2.66, -2.625)
## Point visé par les tireurs, crochets d'élingage (milieu sous la coque),
## réservoirs (de part et d'autre, x positif), points qui doivent toucher un
## sol plat pour se poser.
var aim_point := Vector3(0.0, 2.2, 0.5)
var sling_hooks: Array[Vector3] = [Vector3(0.0, 0.55, -3.0), Vector3(0.0, 0.55, 4.4)]
var fuel_tank := Vector3(CABIN_HALF_WIDTH + 0.6 + 0.32, 1.2 / 1.25, 0.5)
var footprint: Array[Vector3] = [Vector3(0, 0, -8.0), Vector3(0, 0, 8.0), Vector3(-5.2, 0, 4.4), Vector3(5.2, 0, 4.4), Vector3(-4.8, 0, -3.0), Vector3(4.8, 0, -3.0)]
## Pose en dévers (cellules à roues) : points de contact des roues, pente
## admise (degrés, 0 : sol plat exigé). `ground_tilt` (tangage, roulis en
## rad) est l'assiette au sol, autour de la roue qui touche la première
## (`ground_pivot`) ; `_settle` va de 0 (en vol) à 1 (toutes roues posées).
var wheel_points: Array[Vector3] = []
var slope_limit: float = 0.0
var ground_tilt := Vector2.ZERO
var ground_pivot := Vector3.ZERO
var _settle: float = 0.0
var _quad_attitude := Vector2.ZERO
var _quad_disc := Vector2.ZERO
## Bascule des nacelles du quadrirotor vers l'avant (degrés depuis la
## verticale), sur leurs pivots (`quad_pivots`).
var quad_tilt: float = 0.0:
	set(value):
		quad_tilt = clampf(value, 0.0, QUAD_TILT_MAX)
		for pivot in quad_pivots:
			pivot.rotation.x = -deg_to_rad(quad_tilt)
var quad_pivots: Array[Node3D] = []
## Porte d'équipage coulissante (quadrirotor) et son marchepied ; bout de
## la potence de corde (`Vector3.INF` : cellule sans potence).
var _quad_door: Node3D
var _quad_step: Node3D
var _quad_door_tween: Tween
var _hoist_tip := Vector3.INF
var _pivot_lights: Array[MeshInstance3D] = []
var _rotor_mounts: Array[Node3D] = []
## Sens de rotation de chaque rotor (+1, -1).
var rotor_turn: Array[float] = []
## Un véhicule (Sabre) peut se garer dans la soute.
var carries_vehicle: bool = true
## Pivot du canon latéral.
var door_gun_at: Vector3 = DOOR_GUN
## Bouche du canon latéral dans le repère de son pivot.
var gun_muzzle := Vector3(0.0, 0.02, -1.62)
## Nom de la rampe dans le menu de bord (« la porte » pour le DAP).
var ramp_word: String = "la rampe"
## Soute trop basse pour s'y tenir debout : on s'y accroupit.
var crouch_aboard: bool = false
## Passes d'appui feu en réserve (canonnière ; 0 : aucune).
var fire_passes: int = 0
## Vitesse de croisière en mode avion (m/s ; 0 : pas de mode avion).
var cruise_speed: float = 0.0
## Tour de piste (`Tiltrotor.fly_tour`) : vitesse (m/s ; 0 : pas de tour),
## accélération et freinage (m/s²), hauteur, branches et rayon des virages (m).
var tour_speed: float = 0.0
var tour_accel: float = 4.0
var tour_brake: float = 3.0
var tour_height: float = 45.0
var tour_leg: float = 170.0
var tour_radius: float = 75.0
## Vrai si l'appareil tient dans la soute d'un vaisseau (`Tiltrotor.dock`).
var fits_hold: bool = false
## En trajet rapide commandé (posé par `Tiltrotor`).
var cruising: bool = false
## Cellule réelle (`Tiltrotor`) : vol scripté d'après les durées et les
## trajectoires ci-dessous, allure déduite du mouvement (`update_flight`),
## poussière et son des rotors. Le quadrirotor garde son vol simple.
var realistic_flight: bool = false
## Mise en route et arrêt des rotors, manœuvre de la rampe, montée ou
## descente du vol stationnaire (s).
var spin_up_time: float = 6.5
var spin_down_time: float = 9.0
var ramp_time: float = 1.2
var hover_time: float = 6.5
## Départ : décollage vertical (m, s), stationnaire de contrôle (s), puis
## accélération vers l'avant et montée (m/s²) pendant `departure_time`.
var liftoff_height: float = 6.0
var liftoff_time: float = 4.5
var liftoff_hold: float = 1.2
var departure_accel: float = 3.2
var departure_climb: float = 0.5
var departure_time: float = 16.0
## Arrivée : distance (m) et hauteur au-dessus du stationnaire au départ,
## vitesse (m/s) ; freinage constant sur une pente fixe, puis descente
## finale (s).
var arrival_distance: float = 420.0
var arrival_height: float = 55.0
var arrival_speed: float = 56.0
var final_time: float = 7.0
## Rayon du nuage de poussière (m), son des rotors (`Sfx`).
var downwash_radius: float = 11.0
var rotor_sound: StringName = &"proprotor"
## Chute d'un appareil abattu (`Tiltrotor`) : vrille (rad/s : perte du
## rotor de queue), roulis vers le côté touché (degrés), régime gardé par
## l'autorotation (part du régime de vol), durée de la chute (s).
var crash_spin: float = 0.0
var crash_roll: float = 0.0
var crash_rotor: float = 0.12
var crash_time: float = 2.5
## Écart d'assiette imposé (tangage, roulis en degrés) : chute, à-coups.
var upset := Vector2.ZERO
## Épave : roulis où elle reste couchée (degrés, vers le côté touché) ;
## assiette de l'épave posée (tangage, roulis en rad, `rest_frame`).
var crash_rest_roll: float = 15.0
var wreck_tilt := Vector2.ZERO
## Claquement des pales sous charge (`Sfx`), mêlé selon la charge du rotor.
var slap_sound: StringName = &"proprotor_slap"
## Maillages estompés avec la coque quand un opérateur est à bord (en plus
## de la coque elle-même).
var _faded: Array[MeshInstance3D] = []

var rotors: Array[Node3D] = []
## Matériau de la coque (assombri quand l'appareil brûle).
var hull_material: StandardMaterial3D

var _blur_discs: Array[MeshInstance3D] = []
var _body: MeshInstance3D
## Charnière de la rampe (sa rotation sur X l'abaisse ou la relève).
var ramp_pivot: Node3D
## Pivot du canon latéral (bouche vers -Z).
var door_gun: Node3D
## Affûts servis par les opérateurs (`Tiltrotor.man_gun`), dans l'ordre du
## menu : `pivot` (bouche vers -Z), `muzzle` (bouche dans son repère),
## `side` (axe du champ de tir, repère du modèle), `station` (poste du
## servant : au plancher, orienté comme lui), `ramp` (vrai : ne tire que
## rampe abaissée), `name` et `detail` (menu de bord).
var gun_mounts: Array[Dictionary] = []
## Stroboscope infrarouge : visible seulement en vision nocturne.
var ir_strobe: MeshInstance3D
var _lights: MeshInstance3D
var _ramp_tween: Tween
var _cut: float = 0.0
var _cut_goal: float = 0.0


func _ready() -> void:
	_make_materials()
	_build()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not is_equal_approx(_cut, _cut_goal):
		_cut = move_toward(_cut, _cut_goal, delta * 3.0)
		if _body:
			MeshFade.apply(_body, _cut)
		for mesh in _faded:
			MeshFade.apply(mesh, _cut)
	if rotor_speed == 0.0:
		return
	for i in rotors.size():
		rotors[i].rotate_y(rotor_turn[i] * rotor_speed * TAU * delta)
	for disc in _blur_discs:
		disc.visible = absf(rotor_speed) >= BLUR_SPEED


## Opérateur à bord : la coque devient translucide (fondu) pour montrer la
## soute.
func set_cutaway(cut: bool) -> void:
	_cut_goal = CUTAWAY if cut else 0.0
	# Sans quoi l'ombre de la coque noie la soute.
	if _body:
		_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if cut else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Vrai si la coque est (en partie) translucide.
func is_cut() -> bool:
	return _cut_goal > 0.0


## Appareil détruit : coque calcinée, pales tordues.
func set_wrecked() -> void:
	rotor_speed = 0.0
	hull_material.albedo_texture = null
	hull_material.albedo_color = Color(0.13, 0.12, 0.11)
	hull_material.metallic = 0.0
	hull_material.roughness = 1.0
	for disc in _blur_discs:
		disc.visible = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for rotor in rotors:
		for blade in rotor.get_children():
			if blade.name.begins_with("Blade"):
				(blade as Node3D).rotation.x += rng.randf_range(-0.5, -0.15)
				(blade as Node3D).rotation.z += rng.randf_range(-0.25, 0.25)


func _make_materials() -> void:
	hull_material = StandardMaterial3D.new()
	hull_material.albedo_color = _livery_color()
	hull_material.roughness = 0.75
	hull_material.metallic = 0.25
	# Vue de la soute par l'arrière : l'intérieur de la coque se voit aussi.
	hull_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if livery == Livery.WINTER:
		hull_material.albedo_color = Color.WHITE
		hull_material.albedo_texture = _winter_camo()
		hull_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		hull_material.uv1_triplanar = true
		hull_material.uv1_scale = Vector3.ONE * 0.3
	_materials[&"hull"] = hull_material
	_materials[&"dark"] = _plain(Color(0.12, 0.13, 0.13), 0.6, 0.3)
	_materials[&"panel"] = _plain(_livery_color().darkened(0.25), 0.8, 0.2)
	var glass := _plain(Color(0.06, 0.08, 0.1), 0.12, 0.6)
	_materials[&"glass"] = glass
	_materials[&"yellow"] = _plain(Color(0.85, 0.62, 0.1), 0.5, 0.4)
	_materials[&"tyre"] = _plain(Color(0.07, 0.07, 0.07), 0.95, 0.0)
	_materials[&"floor"] = _plain(Color(0.2, 0.21, 0.2), 0.9, 0.3)
	_materials[&"seat"] = _plain(Color(0.28, 0.3, 0.24), 0.95, 0.0)
	_materials[&"red"] = _glow(Color(1.0, 0.12, 0.08))
	_materials[&"green"] = _glow(Color(0.15, 1.0, 0.3))
	_materials[&"white"] = _glow(Color(1.0, 0.95, 0.85))


## Teinte de la coque pour la livrée choisie.
func _livery_color() -> Color:
	return COLORS[livery]


## Places assises (repère du modèle) : origine au plancher, là où se tient
## l'occupant, orientée comme lui (avant vers -Z). À 0,34 m au moins (rayon
## de l'opérateur) des parois de collision, sans quoi il s'y coince. Dans l'ordre où on les
## attribue ; leur nombre est la capacité de la soute.
func seat_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for k in 8:
		var z := CABIN_FRONT + 1.8 + k * 0.78
		for side: float in [-1.0, 1.0]:
			out.append(Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(side * (CABIN_HALF_WIDTH - 0.3), FLOOR, z)))
	return out


## Équipage (figurants, `Tiltrotor`) : `at` (au plancher, orienté),
## `posture` (`SoldierModel.Posture`), `armed`, `gun` (affût qu'il tient :
## il s'efface quand un opérateur le sert ; -1 : aucun). Le quadrirotor
## fictif n'en montre pas.
func crew_points() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	# Quadrirotor en vol réaliste : pilote et copilote dans le poste.
	if realistic_flight:
		for side: float in [-1.0, 1.0]:
			out.append({"at": Transform3D(Basis.IDENTITY, Vector3(side * PILOT_X, FLOOR, PILOT_Z)), "posture": SoldierModel.Posture.CROUCHED, "armed": false, "gun": -1})
	return out


## Charnière de la rampe (repère du modèle) : la rampe s'étend le long de
## son +Z, et pivote sur son X. Rampe arrière au bout du plancher pour le
## quadrirotor et l'Osprey.
func ramp_hinge() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, floor_height, cabin_back))


## Point (repère du modèle) que l'appareil amène au-dessus du point visé
## en vol stationnaire : bout de la potence du quadrirotor (la corde y
## pend), bout de la rampe abaissée sinon.
func hover_reference() -> Vector3:
	if _hoist_tip != Vector3.INF:
		return _hoist_tip
	return ramp_tip_local()


## Bout de la rampe abaissée (repère du modèle).
func ramp_tip_local() -> Vector3:
	return ramp_hinge() * (Basis(Vector3.RIGHT, ramp_open_angle) * Vector3(0, 0, ramp_length()))


## Assiette au sol sur un dévers, à composer avant celle du vol : posé sur
## la roue amont, l'appareil bascule d'abord en roulis puis en tangage
## (une roue après l'autre) ; au décollage, il se remet à plat en quittant
## le sol, la roue amont en dernier.
func ground_frame(height: float, delta: float) -> Transform3D:
	if ground_tilt == Vector2.ZERO:
		_settle = 0.0
		return Transform3D.IDENTITY
	_settle = move_toward(_settle, 1.0 if height < 0.05 else 0.0, delta / SETTLE_TIME)
	var roll := smoothstep(0.0, 0.6, _settle)
	var pitch := smoothstep(0.4, 1.0, _settle)
	var turn := Basis.from_euler(Vector3(ground_tilt.x * pitch, 0.0, ground_tilt.y * roll))
	return Transform3D(turn, ground_pivot - turn * ground_pivot)


## Porte d'équipage praticable à pied : [devant la porte au sol, dans la
## soute] (repère du modèle), vide s'il n'y en a pas. Ouverte avec la rampe.
func crew_door_entry() -> Array[Vector3]:
	if _quad_door == null:
		return []
	var middle := (QUAD_DOOR_Z.x + QUAD_DOOR_Z.y) * 0.5
	return [Vector3(QUAD_DOOR_X - 1.0, 0.0, middle), Vector3(-0.85, FLOOR, middle + 0.25)]


## Départs des roquettes et bouches des canons d'appui (repère du modèle).
func fire_points() -> Dictionary:
	return {"rockets": [], "cannons": []}


## Épave couchée (`wreck_tilt`) : bascule autour de l'arête basse du côté
## où elle penche, qui reste au sol.
func rest_frame() -> Transform3D:
	if wreck_tilt == Vector2.ZERO:
		return Transform3D.IDENTITY
	var turn := Basis.from_euler(Vector3(wreck_tilt.x, 0.0, wreck_tilt.y))
	var edge := Vector3(-signf(wreck_tilt.y) * (cabin_half_width + 0.3), 0.0, 0.0)
	return Transform3D(turn, edge - turn * edge)


## Point (repère du modèle) où pend la corde de rappel et de treuil :
## `Vector3.INF` pour le bout de la rampe abaissée.
func rope_anchor() -> Vector3:
	return _hoist_tip


## Point (repère du modèle) où s'accroche la corde lisse d'une descente
## rapide (générique) : comme `rope_anchor` sauf cellule qui a mieux.
func fast_rope_hook() -> Vector3:
	return rope_anchor()


## Vitrage transparent (plan pris du poste de pilotage) ou teinté opaque.
func clear_glass(clear: bool) -> void:
	var glass := _materials.get(&"glass") as StandardMaterial3D
	if glass == null:
		return
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if clear else BaseMaterial3D.TRANSPARENCY_DISABLED
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED if clear else BaseMaterial3D.CULL_BACK
	glass.albedo_color.a = 0.12 if clear else 1.0


## Allure au début d'une arrivée à `speed` m/s (cellules réelles).
func prepare_arrival(speed: float) -> void:
	quad_tilt = _quad_conversion(speed, false) if realistic_flight else 0.0
	_quad_attitude = Vector2.ZERO
	_quad_disc = Vector2.ZERO
	ground_tilt = Vector2.ZERO
	_settle = 0.0
	transform = Transform3D(Basis.from_scale(Vector3.ONE * game_scale), Vector3.ZERO)
	for mount in _rotor_mounts:
		mount.rotation = Vector3.ZERO


## Assiette du modèle dans le repère de l'appareil (les passagers la
## suivent), sans l'échelle du modèle.
func attitude() -> Transform3D:
	if realistic_flight:
		return Transform3D(transform.basis.orthonormalized(), transform.origin)
	return Transform3D.IDENTITY


## Camouflage numérique hiver : carrés de gris et de blanc.
static func _winter_camo() -> ImageTexture:
	var palette: Array[Color] = [Color(0.92, 0.93, 0.95), Color(0.78, 0.8, 0.83), Color(0.6, 0.62, 0.65), Color(0.4, 0.42, 0.45)]
	var weights: Array[float] = [0.35, 0.3, 0.22, 0.13]
	var image := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for cx in 16:
		for cy in 16:
			var pick := rng.randf()
			var index := 0
			while index < weights.size() - 1 and pick > weights[index]:
				pick -= weights[index]
				index += 1
			image.fill_rect(Rect2i(cx * 4, cy * 4, 4, 4), palette[index])
	return ImageTexture.create_from_image(image)


## Boîtes de collision (repère du modèle) : `hull` pour la coque (nez,
## parois, toit, ailes, nacelles), `floor` pour le plancher de la soute
## (jusqu'au sol : on ne passe pas sous l'appareil).
func collision_boxes() -> Dictionary:
	var half := CABIN_HALF_WIDTH
	var hull: Array[AABB] = []
	hull.append(AABB(Vector3(-1.75, 0.0, -8.3), Vector3(3.5, 3.6, CABIN_FRONT + 8.3)))
	for side: float in [-1.0, 1.0]:
		var inner := half if side > 0.0 else -2.1
		hull.append(AABB(Vector3(inner, FLOOR, CABIN_FRONT), Vector3(2.1 - half, 3.6 - FLOOR, 7.6 - CABIN_FRONT)))
	hull.append(AABB(Vector3(-2.1, CABIN_CEILING, CABIN_FRONT), Vector3(4.2, 0.4, CABIN_BACK - CABIN_FRONT)))
	hull.append(AABB(Vector3(-1.6, 2.75, CABIN_BACK), Vector3(3.2, 0.75, 8.4 - CABIN_BACK)))
	for z in WINGS:
		var span := absf(NACELLES[0 if z < 0.0 else 2].x)
		for side: float in [-1.0, 1.0]:
			var from := 2.1 if side > 0.0 else -span
			hull.append(AABB(Vector3(from, WING_HEIGHT - 0.3, z - 1.2), Vector3(span - 2.1, 0.6, 2.4)))
	for at in NACELLES:
		hull.append(AABB(Vector3(at.x - NACELLE_HALF.x, 0.0, at.y - NACELLE_HALF.y), Vector3(NACELLE_HALF.x * 2.0, NACELLE_TOP, NACELLE_HALF.y * 2.0)))
	var floor_boxes: Array[AABB] = [AABB(Vector3(-2.1, 0.0, CABIN_FRONT), Vector3(4.2, FLOOR, CABIN_BACK - CABIN_FRONT))]
	return {"hull": hull, "floor": floor_boxes}


## Vol (`Tiltrotor`, à chaque image en l'air ou près du sol) : vitesse et
## accélération dans le repère de l'appareil (m/s, m/s²), vitesse de lacet
## (rad/s), hauteur au-dessus du sol (m).
##
## Quadrirotor (`use_quad_flight`) : comme un multirotor, toute la cellule
## penche pour avancer (piqué à l'accélération et en croisière, cabré au
## freinage et à l'arrondi), roule en virage et en glissade ; chaque disque
## de rotor devance le fuselage. Posé en dévers, il bascule sur ses roues
## (`ground_frame`). Le modèle garde son échelle (`game_scale`).
func update_flight(velocity: Vector3, acceleration: Vector3, yaw_rate: float, height: float, delta: float) -> void:
	if not realistic_flight:
		return
	var forward := -velocity.z
	var push := -acceleration.z
	# Conversion : les nacelles basculent vers l'avant avec la vitesse,
	# penchées par l'accélération, redressées au freinage et près du sol
	# (les disques y toucheraient).
	var tilt_goal := _quad_conversion(forward, cruising) + clampf(push * QUAD_TILT_ACCEL, -8.0, 10.0)
	if height < QUAD_TILT_HEIGHT:
		tilt_goal = 0.0
	quad_tilt = move_toward(quad_tilt, clampf(tilt_goal, 0.0, QUAD_TILT_MAX), QUAD_TILT_RATE * delta)
	# Nacelles couchées, ce sont elles qui tirent : la cellule ne pique
	# presque plus, elle suit la pente de sa trajectoire.
	var airplane := quad_tilt / QUAD_TILT_MAX
	var pitch := (-rad_to_deg(atan(push / 9.81)) - clampf(forward * QUAD_CRUISE_PITCH, 0.0, 8.0)) * (1.0 - airplane * 0.8)
	if forward > 5.0:
		pitch += rad_to_deg(atan2(velocity.y, forward)) * airplane * 0.8
	if velocity.y < -0.2 and height < 3.0:
		pitch += QUAD_FLARE * (1.0 - height / 3.0)
	pitch = clampf(pitch + upset.x, -QUAD_PITCH_LIMIT, QUAD_PITCH_LIMIT)
	var turning := 0.0 if upset != Vector2.ZERO else velocity.length() * yaw_rate
	var roll := clampf(rad_to_deg(atan(turning / 9.81)) - rad_to_deg(atan(acceleration.x / 9.81)) + upset.y, -QUAD_BANK_LIMIT, QUAD_BANK_LIMIT)
	var free := clampf((height - 0.15) / 1.5, 0.0, 1.0)
	var goal := Vector2(deg_to_rad(pitch), deg_to_rad(roll)) * free
	_quad_attitude = _quad_attitude.lerp(goal, 1.0 - exp(-QUAD_ATTITUDE_RATE * delta))
	var turn := Basis.from_euler(Vector3(_quad_attitude.x, 0.0, _quad_attitude.y))
	var frame := ground_frame(height, delta) * rest_frame() * Transform3D(turn, QUAD_CENTER - turn * QUAD_CENTER)
	transform = Transform3D(Basis.from_scale(Vector3.ONE * game_scale), Vector3.ZERO) * frame
	# Disques : ils devancent l'assiette (l'écart restant à prendre).
	var lead := ((goal - _quad_attitude) * QUAD_DISC_LEAD).clamp(-Vector2.ONE * QUAD_DISC_LIMIT, Vector2.ONE * QUAD_DISC_LIMIT)
	_quad_disc = _quad_disc.lerp(lead, 1.0 - exp(-8.0 * delta))
	for mount in _rotor_mounts:
		mount.rotation = Vector3(_quad_disc.x, 0.0, _quad_disc.y)


## Bascule des nacelles (degrés) à la vitesse `speed` : couloir de
## conversion ; en vol rapide (`fast`), couchées dès `QUAD_CRUISE_CONVERTED`
## de la croisière.
func _quad_conversion(speed: float, fast: bool) -> float:
	if fast and cruise_speed > 0.0:
		return QUAD_TILT_MAX * clampf(speed / (cruise_speed * QUAD_CRUISE_CONVERTED), 0.0, 1.0)
	return QUAD_TILT_MAX * smoothstep(QUAD_TILT_FROM, QUAD_TILT_FULL, speed)


## Réglages du quadrirotor en vol réaliste (appelé par `Tiltrotor` pour
## cette cellule seulement : les autres gardent les valeurs par défaut,
## celles de l'Osprey). Fictif et vif : mise en route courte, arrivée
## rapide et proche, poussière large (quatre rotors), chute en roulis vers
## le rotor perdu.
func use_quad_flight() -> void:
	realistic_flight = true
	# Vol rapide, nacelles couchées (bridé à l'échelle des cartes).
	cruise_speed = QUAD_CRUISE_SPEED
	spin_up_time = 2.5
	spin_down_time = 3.0
	hover_time = 4.5
	liftoff_height = 4.0
	liftoff_time = 2.5
	liftoff_hold = 0.6
	departure_accel = 4.0
	departure_climb = 1.0
	departure_time = 9.0
	arrival_distance = 130.0
	arrival_height = 25.0
	arrival_speed = 20.0
	final_time = 4.5
	downwash_radius = 14.0
	crash_spin = 1.2
	crash_roll = 22.0
	crash_rotor = 0.4
	crash_time = 3.5
	crash_rest_roll = 10.0
	# Roue avant et roues médianes du train principal.
	wheel_points = [Vector3(-1.55, 0, 0.95), Vector3(1.55, 0, 0.95), Vector3(0, 0, -4.9)]
	slope_limit = 6.0


func _build() -> void:
	for at in NACELLES:
		rotor_turn.append(1.0 if at.x > 0.0 else -1.0)
	_build_hull()
	_build_wings()
	_build_weapons()
	_build_gear()
	_build_hoist_boom()
	_body = _commit("Body")
	_build_interior()
	_commit("Interior")
	_build_ramp()
	_build_quad_door()
	_build_door_gun()
	for i in NACELLES.size():
		_build_nacelle(i)
	for i in NACELLES.size():
		_build_rotor(i)
	_build_lights()


# --- Pièces -----------------------------------------------------------------

func _build_hull() -> void:
	var rings: Array[PackedVector3Array] = []
	for s in HULL:
		rings.append(ring(Vector3(0, 0, s[0]), Vector3.RIGHT, Vector3.UP, s[1], s[2], s[3], s[4], s[5]))
	_loft(rings, func(section: int, segment: int) -> StringName:
		if TAIL_OPENING.has(Vector2i(section, segment)):
			return &""
		return &"glass" if GLASS.has(Vector2i(section, segment)) else &"hull")
	# Dos : carénage de transmission entre les ailes.
	var spine: Array[PackedVector3Array] = []
	for s: Array in [[-3.4, 0.35, 3.5, 3.62], [-2.4, 0.75, 3.5, 4.05], [4.6, 0.75, 3.45, 4.0], [5.6, 0.3, 3.35, 3.5]]:
		spine.append(ring(Vector3(0, 0, s[0]), Vector3.RIGHT, Vector3.UP, s[1], s[2], s[3], 0.2, 0.0))
	_loft(spine)
	# Flancs bas, élargis (logements du train).
	var sponson: Array[PackedVector3Array] = []
	for s: Array in [[-2.0, 1.2, 1.15, 1.6], [-1.2, 2.05, 1.0, 2.1], [3.2, 2.05, 1.0, 2.1], [4.2, 1.7, 1.05, 1.6]]:
		sponson.append(ring(Vector3(0, 0, s[0]), Vector3.RIGHT, Vector3.UP, s[1], s[2], s[3], 0.45, 0.25))
	# Sans le dessus : caché dans la coque, il traversait la soute à
	# hauteur de taille (vu de l'intérieur).
	_loft(sponson, func(_section: int, segment: int) -> StringName:
		return &"" if segment == 7 else &"hull")
	# Hublots latéraux et trappe arrière.
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.4, 0.4]:
			_box(&"dark", Vector3(side * 1.71, 2.75, z), Vector3(0.04, 0.4, 0.6))
		_box(&"panel", Vector3(side * 2.06, 1.55, 1.0), Vector3(0.03, 0.55, 2.6))


## Soute : plancher, bancs le long des flancs, cloison du cockpit.
func _build_interior() -> void:
	var length := CABIN_BACK - CABIN_FRONT
	var middle := (CABIN_FRONT + CABIN_BACK) * 0.5
	_box(&"floor", Vector3(0, FLOOR - 0.04, middle), Vector3(CABIN_HALF_WIDTH * 2.0, 0.08, length))
	# Cloison du cockpit, au profil de la coque (un peu en retrait).
	var bulkhead: Array[PackedVector3Array] = []
	for dz: float in [0.0, 0.1]:
		bulkhead.append(ring(Vector3(0, 0, CABIN_FRONT + dz), Vector3.RIGHT, Vector3.UP, 1.55, FLOOR, 3.5, 0.62, 0.0))
	_loft(bulkhead, func(_s: int, _i: int) -> StringName: return &"dark")
	for side: float in [-1.0, 1.0]:
		# Paroi intérieure, banc et dossier en toile.
		_box(&"panel", Vector3(side * (CABIN_HALF_WIDTH + 0.03), (FLOOR + CABIN_WALL_TOP) * 0.5, middle), Vector3(0.06, CABIN_WALL_TOP - FLOOR, length))
		_box(&"seat", Vector3(side * (CABIN_HALF_WIDTH - 0.25), FLOOR + 0.42, middle + 0.4), Vector3(0.45, 0.08, length - 2.0))
		_box(&"seat", Vector3(side * (CABIN_HALF_WIDTH - 0.04), FLOOR + 0.8, middle + 0.4), Vector3(0.05, 0.6, length - 2.0))
		for k in 5:
			var z := CABIN_FRONT + 1.6 + k * (length - 2.4) / 4.0
			_box(&"dark", Vector3(side * (CABIN_HALF_WIDTH - 0.25), FLOOR + 0.2, z), Vector3(0.04, 0.4, 0.04))
	# Poste de pilotage, devant la cloison (vu par la coque estompée) :
	# plancher, deux sièges côte à côte, planche de bord, console centrale.
	_box(&"floor", Vector3(0, FLOOR - 0.04, (COCKPIT_FRONT + CABIN_FRONT) * 0.5), Vector3(2.2, 0.08, CABIN_FRONT - COCKPIT_FRONT))
	for side: float in [-1.0, 1.0]:
		_box(&"seat", Vector3(side * PILOT_X, FLOOR + 0.45, PILOT_Z + 0.25), Vector3(0.55, 0.12, 0.55))
		_box(&"dark", Vector3(side * PILOT_X, FLOOR + 0.95, PILOT_Z + 0.55), Vector3(0.55, 0.95, 0.12))
	_box(&"dark", Vector3(0, FLOOR + 0.85, COCKPIT_FRONT + 0.35), Vector3(1.9, 0.6, 0.15))
	_box(&"dark", Vector3(0, FLOOR + 1.18, COCKPIT_FRONT + 0.45), Vector3(1.9, 0.06, 0.35))
	_box(&"dark", Vector3(0, FLOOR + 0.35, PILOT_Z - 0.1), Vector3(0.32, 0.7, 0.9))


## Rampe arrière, sur sa charnière au bord du plancher (`ramp_pivot`) : un
## plateau le long de +Z, bandes jaunes sur les bords. Abaissée jusqu'au sol
## ou relevée sous la queue (`set_ramp_closed`).
func _build_ramp() -> void:
	ramp_pivot = Node3D.new()
	ramp_pivot.name = "RampPivot"
	ramp_pivot.position = Vector3(0, FLOOR, CABIN_BACK)
	ramp_pivot.rotation.x = ramp_open_angle
	add_child(ramp_pivot)
	var length := ramp_length()
	_box(&"floor", Vector3(0, -0.05, length * 0.5), Vector3(RAMP_HALF_WIDTH * 2.0, 0.1, length))
	for side: float in [-1.0, 1.0]:
		_box(&"yellow", Vector3(side * (RAMP_HALF_WIDTH - 0.1), 0.005, length * 0.5), Vector3(0.16, 0.01, length))
	_commit("Ramp", ramp_pivot)


## Longueur de la rampe (de la charnière au sol, abaissée).
func ramp_length() -> float:
	return Vector2(floor_height, ramp_end - cabin_back).length()


## Relève (`closed`) ou abaisse la rampe, en `duration` secondes.
func set_ramp_closed(closed: bool, duration: float = 0.0) -> void:
	var angle := ramp_closed_angle if closed else ramp_open_angle
	var length := ramp_closed_length if closed else 1.0
	_slide_quad_door(closed, duration)
	if _ramp_tween:
		_ramp_tween.kill()
	if duration <= 0.0:
		ramp_pivot.rotation.x = angle
		ramp_pivot.scale.z = length
		return
	_ramp_tween = create_tween().set_parallel()
	_ramp_tween.tween_property(ramp_pivot, "rotation:x", angle, duration).set_trans(Tween.TRANS_SINE)
	_ramp_tween.tween_property(ramp_pivot, "scale:z", length, duration)


## Potence de la corde de rappel et de treuil (quadrirotor) : bras sous
## l'aile avant, à bâbord, au-dessus de la porte d'équipage ; treuil et
## poulie.
func _build_hoist_boom() -> void:
	_hoist_tip = HOIST_TIP
	_cylinder(&"dark", HOIST_ROOT, HOIST_TIP + Vector3(-0.1, 0, 0), 0.05, 8)
	# Treuil, contre l'intrados, et poulie au bout.
	_box(&"panel", Vector3((HOIST_ROOT.x + HOIST_TIP.x) * 0.5 + 0.2, HOIST_ROOT.y - 0.02, HOIST_ROOT.z + 0.22), Vector3(0.4, 0.14, 0.22))
	_cylinder(&"panel", HOIST_TIP + Vector3(0, -0.02, -0.05), HOIST_TIP + Vector3(0, -0.02, 0.05), 0.1, 10)


## Porte d'équipage (quadrirotor) : embrasure sombre sur le flanc bâbord,
## porte coulissante à hublot (`_quad_door`, qui s'efface vers l'avant
## quand la rampe s'abaisse) et marchepied rabattable (`_quad_step`).
func _build_quad_door() -> void:
	var middle := (QUAD_DOOR_Z.x + QUAD_DOOR_Z.y) * 0.5
	var width := QUAD_DOOR_Z.y - QUAD_DOOR_Z.x
	var tall := QUAD_DOOR_TOP - FLOOR
	_box(&"dark", Vector3(QUAD_DOOR_X - 0.005, FLOOR + tall * 0.5, middle), Vector3(0.03, tall, width))
	# Rail de la porte, le long du flanc.
	_box(&"panel", Vector3(QUAD_DOOR_X - 0.03, QUAD_DOOR_TOP + 0.05, middle - QUAD_DOOR_SLIDE * 0.5), Vector3(0.05, 0.06, width + QUAD_DOOR_SLIDE))
	_commit("CrewDoorFrame")
	_quad_door = Node3D.new()
	_quad_door.name = "CrewDoor"
	_quad_door.position = Vector3(QUAD_DOOR_X - 0.045, FLOOR + tall * 0.5, middle)
	add_child(_quad_door)
	_box(&"hull", Vector3.ZERO, Vector3(0.05, tall - 0.04, width - 0.04))
	_box(&"dark", Vector3(-0.03, 0.3, 0.0), Vector3(0.02, 0.36, 0.45))
	_box(&"panel", Vector3(-0.04, -0.1, width * 0.5 - 0.14), Vector3(0.04, 0.06, 0.16))
	_commit("Mesh", _quad_door)
	_quad_step = Node3D.new()
	_quad_step.name = "CrewStep"
	_quad_step.position = Vector3(QUAD_DOOR_X - 0.02, FLOOR - 0.05, middle)
	add_child(_quad_step)
	_box(&"panel", Vector3(-0.2, -0.38, 0.0), Vector3(0.4, 0.05, width - 0.15))
	for z: float in [-width * 0.5 + 0.12, width * 0.5 - 0.12]:
		_box(&"dark", Vector3(-0.2, -0.19, z), Vector3(0.04, 0.4, 0.04))
	_commit("Mesh", _quad_step)
	_pose_quad_door(0.0)


## Porte d'équipage : 0 ouverte (effacée vers l'avant, marchepied sorti),
## 1 fermée (marchepied rabattu contre le flanc).
func _pose_quad_door(closed: float) -> void:
	if _quad_door == null:
		return
	var middle := (QUAD_DOOR_Z.x + QUAD_DOOR_Z.y) * 0.5
	var open := 1.0 - closed
	_quad_door.position.z = middle - QUAD_DOOR_SLIDE * open
	_quad_door.position.x = QUAD_DOOR_X - 0.045 - 0.05 * clampf(open * 4.0, 0.0, 1.0)
	_quad_step.rotation.z = -closed * PI * 0.5
	_quad_step.set_meta(&"closed", closed)


func _slide_quad_door(closed: bool, duration: float) -> void:
	if _quad_door == null:
		return
	if _quad_door_tween:
		_quad_door_tween.kill()
	var goal := 1.0 if closed else 0.0
	if duration <= 0.0:
		_pose_quad_door(goal)
		return
	_quad_door_tween = create_tween()
	_quad_door_tween.tween_method(_pose_quad_door, float(_quad_step.get_meta(&"closed", 0.0)), goal, duration).set_trans(Tween.TRANS_SINE)


func _build_wings() -> void:
	for z in WINGS:
		var x := NACELLES[0].x if z < 0.0 else NACELLES[2].x
		var rings: Array[PackedVector3Array] = []
		for tip: float in [x, 0.0, -x]:
			var chord := 2.5 if is_zero_approx(tip) else 1.9
			rings.append(ring(Vector3(tip, 0, z), Vector3.BACK, Vector3.UP, chord * 0.5, WING_HEIGHT - 0.3, WING_HEIGHT + 0.3, 0.18, 0.12))
		_loft(rings)


## Nacelle sur son pivot, à hauteur de l'aile (`quad_pivots`) : elle
## bascule vers l'avant en vol (`quad_tilt`), son rotor avec elle.
func _build_nacelle(index: int) -> void:
	var at := NACELLES[index]
	var pivot := Node3D.new()
	pivot.name = "Nacelle%d" % index
	pivot.position = Vector3(at.x, WING_HEIGHT, at.y)
	add_child(pivot)
	quad_pivots.append(pivot)
	var origin := Vector3(0, -WING_HEIGHT, 0)
	var rings: Array[PackedVector3Array] = []
	# Anneaux horizontaux, du bas (effilé) au haut.
	for s: Array in [[NACELLE_BOTTOM, 0.7], [NACELLE_BOTTOM + 0.45, 1.0], [NACELLE_TOP - 0.35, 1.0], [NACELLE_TOP, 0.78]]:
		var scale: float = s[1]
		rings.append(ring(origin + Vector3.UP * s[0], Vector3.RIGHT, Vector3.BACK, NACELLE_HALF.x * scale, -NACELLE_HALF.y * scale, NACELLE_HALF.y * scale, 0.22 * scale, 0.22 * scale))
	_loft(rings)
	var outward := signf(at.x)
	# Prises d'air sombres, sur la face extérieure et à l'avant.
	_box(&"dark", origin + Vector3(outward * (NACELLE_HALF.x + 0.01), 2.1, 0.2), Vector3(0.03, 0.55, 0.5))
	_box(&"dark", origin + Vector3(outward * (NACELLE_HALF.x + 0.01), 3.4, 0.2), Vector3(0.03, 0.4, 0.5))
	_box(&"dark", origin + Vector3(0, 1.75, -NACELLE_HALF.y - 0.01), Vector3(0.45, 0.4, 0.03))
	_box(&"panel", origin + Vector3(0, NACELLE_TOP + 0.08, 0), Vector3(0.7, 0.16, 0.9))
	# Numéro de l'appareil, à l'avant et sur le flanc extérieur.
	for face: int in 2:
		var label := Label3D.new()
		label.text = tail_number
		label.font_size = 96
		label.outline_size = 0
		label.pixel_size = 0.005
		label.modulate = Color(0.12, 0.12, 0.13)
		label.double_sided = false
		label.shaded = true
		if face == 0:
			label.position = origin + Vector3(0, 3.7, -NACELLE_HALF.y - 0.02)
			label.rotation.y = PI
		else:
			label.position = origin + Vector3(outward * (NACELLE_HALF.x + 0.02), 4.25, -0.1)
			label.rotation.y = outward * PI * 0.5
		label.name = "Number%d_%d" % [index, face]
		pivot.add_child(label)
	_faded.append(_commit("Mesh", pivot))


func _build_weapons() -> void:
	# Tourelle sous le menton : boule, berceau et deux canons.
	var turret := Vector3(0, 1.25, -6.1)
	_box(&"dark", turret + Vector3(0, 0.2, 0), Vector3(0.5, 0.25, 0.6))
	_cylinder(&"dark", turret + Vector3(-0.3, 0, 0), turret + Vector3(0.3, 0, 0), 0.32, 12)
	for side: float in [-0.1, 0.1]:
		_cylinder(&"dark", turret + Vector3(side, -0.05, -0.2), turret + Vector3(side, -0.05, -1.1), 0.05, 6)
	# Support du canon latéral, côté droit du cockpit (le canon pivote :
	# `_build_door_gun`).
	_box(&"panel", DOOR_GUN + Vector3(-0.22, 0.0, 0.0), Vector3(0.3, 0.3, 0.6))
	_box(&"dark", DOOR_GUN + Vector3(-0.05, -0.12, 0.0), Vector3(0.12, 0.08, 0.12))
	# Crochets d'élingage sous les ailes.
	for z in WINGS:
		var hook := Vector3(0, 1.0, z)
		_cylinder(&"dark", hook, hook + Vector3(0, -0.35, 0), 0.12, 8)
		_box(&"yellow", hook + Vector3(0, -0.45, 0), Vector3(0.28, 0.12, 0.08))


## Canon latéral sur son pivot (orienté par `Tiltrotor`) : boîtier,
## canon, poignées, caisse de munitions, bande ; bouche en (0, 0.02, -1.6).
func _build_door_gun() -> void:
	door_gun = Node3D.new()
	door_gun.name = "DoorGunPivot"
	door_gun.position = door_gun_at
	add_child(door_gun)
	_gun_mesh()
	_commit("DoorGun", door_gun)
	gun_mounts.append({"pivot": door_gun, "muzzle": gun_muzzle, "side": Vector3.RIGHT,
		"station": Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(CABIN_HALF_WIDTH - 0.5, FLOOR, CABIN_FRONT + 0.3)),
		"ramp": false, "name": "Canon latéral", "detail": "feu à volonté, côté droit (bruyant)"})


## Mitrailleuse de 12,7 sur pivot (à commettre par l'appelant).
func _gun_mesh() -> void:
	_box(&"dark", Vector3(0, 0, -0.1), Vector3(0.16, 0.2, 0.6))
	_cylinder(&"dark", Vector3(0, 0.02, -0.4), Vector3(0, 0.02, -1.6), 0.055, 8)
	_cylinder(&"dark", Vector3(0, 0.02, -1.45), Vector3(0, 0.02, -1.62), 0.075, 8)
	_box(&"dark", Vector3(0, -0.16, 0.12), Vector3(0.05, 0.16, 0.06))
	_box(&"dark", Vector3(0, 0.0, 0.24), Vector3(0.22, 0.05, 0.05))
	_box(&"panel", Vector3(0.15, -0.06, -0.05), Vector3(0.12, 0.18, 0.26))
	_box(&"yellow", Vector3(0.09, 0.02, -0.08), Vector3(0.03, 0.03, 0.12))


func _build_gear() -> void:
	var wheels: Array[Vector3] = [Vector3(0, 0.3, -4.9)]
	for side: float in [-1.0, 1.0]:
		wheels.append(Vector3(side * 1.55, 0.36, 0.2))
		wheels.append(Vector3(side * 1.55, 0.36, 1.7))
	for i in wheels.size():
		var wheel := wheels[i]
		var radius := wheel.y
		_cylinder(&"dark", wheel + Vector3(0, 0, 0), wheel + Vector3(0, 1.1 - wheel.y, 0), 0.07, 6)
		_cylinder(&"tyre", wheel + Vector3(-0.14, 0, 0), wheel + Vector3(0.14, 0, 0), radius, 12)


func _build_rotor(index: int) -> void:
	var at := NACELLES[index]
	# Support du disque (il s'incline en vol), rotor qui tourne dessus.
	var mount := Node3D.new()
	mount.name = "RotorMount%d" % index
	mount.position = Vector3(0, NACELLE_TOP + 0.16 - WING_HEIGHT, 0)
	quad_pivots[index].add_child(mount)
	_rotor_mounts.append(mount)
	var rotor := Node3D.new()
	rotor.name = "Rotor%d" % index
	mount.add_child(rotor)
	rotors.append(rotor)
	_cylinder(&"dark", Vector3.ZERO, Vector3(0, 0.4, 0), 0.3, 12)
	_cylinder(&"panel", Vector3(0, 0.4, 0), Vector3(0, 0.62, 0), 0.18, 10)
	_commit("Hub", rotor)
	for b in blade_count:
		var blade := Node3D.new()
		blade.name = "Blade%d" % b
		blade.rotation.y = TAU * b / blade_count + index * 0.4
		blade.position.y = 0.3
		rotor.add_child(blade)
		# Pale effilée, légèrement vrillée.
		var root := PackedVector3Array([Vector3(0.25, 0.04, -0.22), Vector3(0.25, 0.04, 0.22), Vector3(0.25, -0.04, 0.22), Vector3(0.25, -0.04, -0.22)])
		var tip := PackedVector3Array([Vector3(ROTOR_RADIUS, 0.05, -0.12), Vector3(ROTOR_RADIUS, 0.02, 0.18), Vector3(ROTOR_RADIUS, -0.02, 0.18), Vector3(ROTOR_RADIUS, 0.01, -0.12)])
		var rings: Array[PackedVector3Array] = [root, tip]
		_loft(rings, func(_s: int, _i: int) -> StringName: return &"dark")
		_commit("Mesh", blade)
	var disc := MeshInstance3D.new()
	disc.name = "Blur"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = ROTOR_RADIUS
	cylinder.bottom_radius = ROTOR_RADIUS
	cylinder.height = 0.02
	cylinder.radial_segments = 32
	disc.mesh = cylinder
	var blur := StandardMaterial3D.new()
	blur.albedo_color = Color(0.1, 0.1, 0.1, 0.22)
	blur.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blur.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material_override = blur
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.position.y = 0.3
	disc.visible = false
	rotor.add_child(disc)
	_blur_discs.append(disc)


## Feux de position (rouge à gauche, vert à droite), feu de nez et feux bas.
func _build_lights() -> void:
	# Feux des nacelles, sur leurs pivots (ils basculent avec elles).
	for i in NACELLES.size():
		var at := NACELLES[i]
		var key := &"red" if at.x < 0.0 else &"green"
		_box(key, Vector3(signf(at.x) * 0.45, NACELLE_TOP - 0.15 - WING_HEIGHT, -0.6), Vector3(0.1, 0.1, 0.1))
		_box(&"white", Vector3(0, NACELLE_BOTTOM - 0.02 - WING_HEIGHT, 0), Vector3(0.18, 0.04, 0.18))
		_pivot_lights.append(_commit("Lights", quad_pivots[i]))
	_box(&"red", Vector3(0, 2.1, -8.32), Vector3(0.18, 0.08, 0.04))
	_lights = _commit("Lights")
	# Stroboscope infrarouge sur le dos (`Tiltrotor` le fait clignoter).
	ir_strobe = MeshInstance3D.new()
	ir_strobe.name = "IrStrobe"
	var bulb := BoxMesh.new()
	bulb.size = Vector3(0.4, 0.2, 0.4)
	ir_strobe.mesh = bulb
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 1.0, 1.0)
	ir_strobe.material_override = glow
	ir_strobe.position = Vector3(0, 4.15, 1.0)
	ir_strobe.visible = false
	add_child(ir_strobe)


## Feux de position allumés ou éteints (vol de nuit tous feux éteints).
func set_lights(on: bool) -> void:
	for mesh in _pivot_lights:
		mesh.visible = on
	if _lights:
		_lights.visible = on

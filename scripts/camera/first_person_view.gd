class_name FirstPersonView
extends Camera3D
## Vue subjective d'un opérateur, avec un seul opérateur sélectionné : à la
## première personne (`first_person_view`, la caméra à hauteur de ses yeux,
## son corps caché, ses mains et son arme visibles : `FirstPersonWeapon`) ou à la troisième (`third_person_view`, la caméra
## derrière son épaule, `third_person`). La caméra isométrique est
## suspendue. L'une des deux touches passe d'une vue à l'autre, celle de la
## vue en cours y met fin.
##
## Discrétion : les cônes de vision, qui se lisent mal d'ici, sont masqués
## (`VisionComponent`). Quand un garde voit
## l'opérateur, le bord de l'écran se colore, du jaune au rouge à mesure
## qu'il le repère, et une flèche près du réticule indique d'où.
##
## Son propre bruit s'affiche en bas de l'écran : portée du dernier bruit
## (pas de course, équipement, tir…) et ondes, rouges si un garde l'entend.
##
## À la troisième personne, `swap_shoulder` passe la caméra d'une épaule à
## l'autre, pour regarder derrière un angle de mur. Elle ne traverse pas les murs : elle
## s'avance devant l'obstacle entre la tête de l'opérateur et elle.
##
## Les touches de la caméra (flèches, ZQSD) le dirigent : avant et arrière
## le font marcher (Maj : courir) par la navigation habituelle, gauche et
## droite le font tourner ; les touches de rotation de la caméra (A, E) le
## font marcher de côté, celles d'inclinaison (R, F) lèvent et baissent les
## yeux. Glisser molette (`camera_drag`) : regarder
## autour, à gauche et à droite (l'opérateur tourne avec la vue), en haut et
## en bas. À l'arrêt, il regarde où regarde la vue.
##
## Regard libre (`free_look`, réglage gardé d'une partie à l'autre) : la
## souris tourne la vue sans maintenir la molette ; le curseur est capturé,
## et rendu dès qu'un menu s'ouvre ou que le jeu est en pause.
##
## Réticule au centre de l'écran : les clics dans la scène (ordres, actions)
## visent le réticule, pas le curseur (`aim_point`) ; il rougit sur un
## ennemi, et un clic gauche tire alors aussitôt (`Commando.shoot_now`).
## L'interface et les menus du clic molette gardent le curseur.
##
## Visée (`view_aim`, maintenue) : la vue se resserre, la souris ralentit et
## l'opérateur ne court plus. Avec un fusil à lunette (`SCOPED`), à la
## première personne, elle passe dans la lunette. C'est une aide à la vue :
## la précision du tir ne change pas.
##
## Touche d'action (`view_action`) : ouvre, ramasse, assomme, grimpe… selon
## ce que vise le réticule ; `PlayerController.view_action` choisit l'action
## et en donne le nom, écrit sous le réticule (`action_label`).
##
## Les murs restent opaques : pendant la vue, rien ne devient transparent
## (`OcclusionFader.first_person`), et les indicatifs des opérateurs ne se
## voient plus à travers les murs (le sien est caché).
##
## Emporté par un vaisseau en vol (méta `Pelican.CARRIER_META`), il ne marche
## plus, mais la vue se tourne librement et suit les mouvements de
## l'appareil : on regarde le paysage depuis le poste de pilotage.
##
## Un autre opérateur sélectionné seul (touches 1 à 6, portrait, clic sur
## lui) : la vue passe à lui (`switch_to`), à la même personne.
##
## Retour à la vue isométrique : même touche, sélection vide ou de plusieurs
## opérateurs, ou opérateur mort.

## Hauteur des yeux selon la posture (m).
const EYES := {
	SoldierModel.Posture.STANDING: 1.65,
	SoldierModel.Posture.CROUCHED: 1.05,
	SoldierModel.Posture.PRONE: 0.35,
}
## Vitesse de rotation (degrés par seconde), inclinaison de départ et
## limites de la vue (degrés).
const TURN_SPEED := 120.0
const TILT_SPEED := 60.0
const PITCH := -2.0
const PITCH_MIN := -70.0
const PITCH_MAX := 60.0
## Regard à la souris : degrés par pixel de glisser.
const MOUSE_SENSITIVITY := 0.25
## Champ de vision (degrés) : normal, en visée, dans une lunette ; vitesse
## du passage de l'un à l'autre.
const FOV := 75.0
const AIM_FOV := 45.0
const SCOPE_FOV := 14.0
const ZOOM_SMOOTHING := 12.0
## Armes principales à lunette grossissante.
const SCOPED: Array[StringName] = [&"dmr", &"hk417", &"hecate"]
## Rayon de la lunette (part de la hauteur d'écran).
const SCOPE_RADIUS := 0.44
## Troisième personne, selon la posture : caméra à droite, au-dessus et en
## arrière des yeux (m). Plus près accroupi, plus près et plus haut couché
## (on voit le sol devant lui).
const THIRD_OFFSETS := {
	SoldierModel.Posture.STANDING: Vector3(0.7, 0.5, 4.0),
	SoldierModel.Posture.CROUCHED: Vector3(0.6, 0.45, 3.0),
	SoldierModel.Posture.PRONE: Vector3(0.4, 0.8, 2.2),
}
## Troisième personne à bord d'un vaisseau en vol.
const ABOARD_OFFSET := Vector3(0.5, 0.3, 1.5)
## Vitesse du glissement d'une place à l'autre au changement de posture.
const THIRD_SMOOTHING := 6.0
## Marge laissée devant un obstacle (m).
const THIRD_MARGIN := 0.3
## Couches qui arrêtent la caméra (sols et occultants).
const MASK_BLOCKING := 0b11
## Pas d'un ordre de marche devant l'opérateur, et délai entre deux ordres.
const STEP := 3.0
const ORDER_INTERVAL := 0.2
## Suivi du relief (`_step_goal`) : pas (m) et hauteur (m) des points essayés,
## et avancée minimale (m) pour s'y fier.
const PROBE_STEP := 0.25
const PROBE_LIFT := 0.2
const PROBE_MIN := 0.75

## Couches des ennemis (comme `PlayerController.MASK_ENEMIES`).
const MASK_ENEMIES := 0b11000
const RETICLE_COLOR := Color(1.0, 1.0, 1.0, 0.85)
const RETICLE_ENEMY := Color(1.0, 0.25, 0.2, 0.95)
## Branches du réticule : écart au centre et longueur (pixels).
const RETICLE_GAP := 5.0
const RETICLE_ARM := 9.0
const TEXT_SIZE := 18

## Discrétion : bord d'écran coloré quand un garde voit l'opérateur, de
## `SEEN_COLOR` (il commence à le repérer) à `SPOTTED_COLOR` (repéré), et
## flèches autour du réticule vers chaque garde.
const SEEN_COLOR := Color(1.0, 0.75, 0.15)
const SPOTTED_COLOR := Color(1.0, 0.12, 0.08)
## Part de la hauteur d'écran prise par le bord, et opacités (dès qu'il est
## vu, puis repéré).
const EDGE_WIDTH := 0.16
const EDGE_ALPHA := Vector2(0.25, 0.7)
const EDGE_SMOOTHING := 8.0
const MARKER_RADIUS := 70.0

## Bruit de l'opérateur : temps d'affichage (s), écart au-delà duquel un
## bruit n'est pas le sien (m), portées à partir desquelles la deuxième et
## la troisième onde s'allument, et place (au-dessus du bas de l'écran).
const NOISE_TIME := 1.3
const NOISE_NEAR := 1.2
const NOISE_STEPS: Array[float] = [0.0, 5.0, 12.0]
const NOISE_BOTTOM := 56.0

## Groupe de la vue en cours (une au plus).
const GROUP := &"first_person_view"

var unit: Commando
## Vue à la troisième personne (sinon à la première).
var third_person: bool = false
## Épaule derrière laquelle se place la caméra : 1 droite, -1 gauche.
var shoulder: float = 1.0
## Place courante de la caméra à la troisième personne (glisse vers celle
## de la posture).
var _offset: Vector3 = THIRD_OFFSETS[SoldierModel.Posture.STANDING]
var yaw: float = 0.0
var pitch: float = deg_to_rad(PITCH)

## Vaisseau en vol qui emporte l'opérateur : `yaw` est alors relatif à lui.
var _carrier: Node3D
var _rig: CameraRig
var _rig_camera: Camera3D
var _model: Node3D
var _walking: bool = false
var _order_left: float = 0.0
## Indicatifs des opérateurs modifiés : étiquette → [visible, no_depth_test].
var _labels: Dictionary = {}
var _reticle: Control
## Arme et mains, à la première personne.
var _weapon: FirstPersonWeapon
var _on_enemy: bool = false
## Exposition (0 : personne ne le voit, 1 : repéré), lissée pour l'affichage,
## et gardes qui le voient : [angle par rapport à la vue, exposition].
var exposure: float = 0.0
var _edge: float = 0.0
var _watchers: Array[Vector2] = []
## En visée ; dans la lunette.
var aiming: bool = false
var scoped: bool = false
## Portée du dernier bruit de l'opérateur (m ; 0 : silencieux), et vrai si
## un garde l'a entendu.
var noise_radius: float = 0.0
var noise_heard: bool = false
var _noise_left: float = 0.0
## Action proposée au réticule (vide : aucune).
var action_label: String = ""
var _captured: bool = false


## Passe en vue subjective sur `target` (à la troisième personne si
## `third`). Vue déjà active : passe à l'autre personne, ou en sort si c'est
## la même. Renvoie la vue active, ou null.
static func toggle(target: Commando, third: bool = false, tree: SceneTree = null) -> FirstPersonView:
	if tree == null and target:
		tree = target.get_tree()
	var active := tree.get_first_node_in_group(GROUP) as FirstPersonView if tree else null
	if active:
		if active.third_person == third:
			active.leave()
			return null
		active.set_third_person(third)
		return active
	if target == null or target.is_dead or not target.is_inside_tree():
		return null
	var view := FirstPersonView.new()
	view.name = "FirstPersonView"
	view.unit = target
	view.third_person = third
	target.get_tree().current_scene.add_child(view)
	return view


func _ready() -> void:
	add_to_group(GROUP)
	# En pause, la vue ne bouge plus mais doit rendre le curseur.
	process_mode = Node.PROCESS_MODE_ALWAYS
	OcclusionFader.first_person = true
	fov = FOV
	near = 0.05
	far = 2000.0
	yaw = unit.rotation.y
	EventBus.noise_emitted.connect(_on_noise)
	_rig_camera = get_viewport().get_camera_3d()
	_rig = _rig_camera.get_parent() as CameraRig if _rig_camera else null
	if _rig:
		_rig.set_process(false)
		_rig.set_process_unhandled_input(false)
	# Son propre corps cacherait la vue.
	_model = unit.get_node_or_null(^"SoldierModel") as Node3D
	_add_weapon()
	set_third_person(third_person)
	_set_labels()
	_build_reticle()
	_place()
	make_current()


## Passe la vue à l'opérateur `target`.
func switch_to(target: Commando) -> void:
	if _walking and is_instance_valid(unit):
		unit.stop()
	_walking = false
	_order_left = 0.0
	if is_instance_valid(_model):
		_model.visible = true
	_restore_labels()
	unit = target
	_carrier = null
	yaw = unit.rotation.y
	pitch = deg_to_rad(PITCH)
	exposure = 0.0
	_edge = 0.0
	_noise_left = 0.0
	action_label = ""
	_model = unit.get_node_or_null(^"SoldierModel") as Node3D
	_weapon.queue_free()
	_add_weapon()
	set_third_person(third_person)
	_set_labels()
	_place()


func _add_weapon() -> void:
	_weapon = FirstPersonWeapon.new()
	_weapon.unit = unit
	add_child(_weapon)


## Première ou troisième personne : le corps n'est visible qu'à la troisième.
func set_third_person(third: bool) -> void:
	third_person = third
	if is_instance_valid(_model):
		_model.visible = third
	_show_weapon()


## Le curseur est capturé en regard libre, sauf jeu en pause ou menu
## circulaire ouvert (il faut alors le curseur).
func _update_mouse() -> void:
	var menu := get_tree().get_first_node_in_group(RadialMenu.GROUP) as RadialMenu
	var wanted := is_in_group(GROUP) and Settings.free_look() and not get_tree().paused and not (menu and menu.is_open())
	if wanted != _captured:
		_captured = wanted
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if wanted else Input.MOUSE_MODE_VISIBLE


## L'arme devant la caméra : à la première personne seulement.
func _show_weapon() -> void:
	if _weapon:
		_weapon.process_mode = Node.PROCESS_MODE_DISABLED if third_person else Node.PROCESS_MODE_PAUSABLE
		if third_person:
			_weapon.visible = false


## Retour à la vue isométrique, centrée sur l'opérateur.
func leave() -> void:
	if _walking and is_instance_valid(unit):
		unit.stop()
	if is_instance_valid(_model):
		_model.visible = true
	if is_instance_valid(_rig):
		_rig.set_process(true)
		_rig.set_process_unhandled_input(true)
		if is_instance_valid(unit):
			_rig.focus_on(unit.global_position)
	if is_instance_valid(_rig_camera):
		_rig_camera.make_current()
	remove_from_group(GROUP)
	OcclusionFader.first_person = false
	_restore_labels()
	_update_mouse()
	queue_free()


func _exit_tree() -> void:
	# Niveau quitté en vue subjective.
	if is_in_group(GROUP):
		OcclusionFader.first_person = false
	if _captured:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Indicatifs : cachés par les murs ; le sien, caché tout à fait.
func _set_labels() -> void:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		for label_name: NodePath in [^"Callsign", ^"Hint"]:
			var label := (node as Node).get_node_or_null(label_name) as Label3D
			if label == null:
				continue
			_labels[label] = [label.visible, label.no_depth_test]
			label.no_depth_test = false
			if node == unit:
				label.visible = false


func _restore_labels() -> void:
	for label: Variant in _labels:
		if is_instance_valid(label):
			var saved: Array = _labels[label]
			(label as Label3D).visible = saved[0]
			(label as Label3D).no_depth_test = saved[1]
	_labels.clear()


## Change d'épaule (`swap_shoulder`), à la troisième personne.
func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event.is_action_pressed(&"free_look"):
		Settings.set_value("gameplay", "free_look", not Settings.free_look())
		unit.flash_message("Regard libre : %s" % ("oui" if Settings.free_look() else "non"))
		get_viewport().set_input_as_handled()
	elif third_person and event.is_action_pressed(&"swap_shoulder"):
		shoulder = -shoulder
		get_viewport().set_input_as_handled()


## Glisser molette : regarder autour (sans consommer l'événement : un clic
## molette court ouvre toujours les menus).
func _input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and not get_tree().paused and (_captured or Input.is_action_pressed(&"camera_drag")):
		look(motion.relative)


## Tourne la vue de `pixels` (glisser de la souris).
func look(pixels: Vector2) -> void:
	# Vue resserrée : même déplacement à l'écran.
	var degrees := MOUSE_SENSITIVITY * fov / FOV
	yaw -= deg_to_rad(pixels.x * degrees)
	pitch = clampf(pitch - deg_to_rad(pixels.y * degrees), deg_to_rad(PITCH_MIN), deg_to_rad(PITCH_MAX))


## Point visé à l'écran par les clics dans la scène : le réticule, au centre.
## `fallback` si aucune vue subjective n'est en cours.
static func aim_point(tree: SceneTree, fallback: Vector2) -> Vector2:
	var view := tree.get_first_node_in_group(GROUP) as FirstPersonView
	return view.get_viewport().get_visible_rect().size * 0.5 if view else fallback


func _build_reticle() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Reticle"
	add_child(layer)
	_reticle = Control.new()
	_reticle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reticle.draw.connect(_draw_reticle)
	layer.add_child(_reticle)


func _draw_reticle() -> void:
	if scoped:
		_draw_scope()
	_draw_exposure()
	_draw_noise()
	var center := _reticle.size * 0.5
	var color := RETICLE_ENEMY if _on_enemy else RETICLE_COLOR
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var from := center + direction * RETICLE_GAP
		_reticle.draw_line(from + Vector2.ONE, from + direction * RETICLE_ARM + Vector2.ONE, Color(0.0, 0.0, 0.0, 0.6), 2.0)
		_reticle.draw_line(from, from + direction * RETICLE_ARM, color, 2.0)
	_reticle.draw_circle(center, 1.5, color)
	if action_label != "":
		_draw_text("[%s] %s" % [KeyNames.label(&"view_action"), action_label], center + Vector2(0.0, 48.0), Color.WHITE)


## Retient un bruit de l'opérateur (ou tout contre lui).
func _on_noise(at: Vector3, radius: float, type: StringName) -> void:
	if not is_instance_valid(unit) or at.distance_to(unit.global_position + Vector3.UP * 0.8) > NOISE_NEAR:
		return
	var reaction := HearingComponent.reaction_to(type)
	if reaction == HearingComponent.Reaction.IGNORE:
		return
	if reaction == HearingComponent.Reaction.INVESTIGATE:
		# Pluie, neige : il porte moins loin.
		radius *= WeatherParticles.hearing_factor_of(get_tree())
	# Un bruit plus faible ne cache pas le précédent.
	if _noise_left > 0.0 and radius < noise_radius:
		return
	noise_radius = radius
	_noise_left = NOISE_TIME
	noise_heard = get_tree().get_nodes_in_group(Enemy.ALL_GROUP).any(func(node: Node) -> bool:
		var enemy := node as Enemy
		if enemy == null or enemy.is_body():
			return false
		var ears := enemy.get_node_or_null(^"HearingComponent") as HearingComponent
		return ears != null and not ears.deaf and ears.loudness(at, radius) > 0.0)


func _update_noise(delta: float) -> void:
	_noise_left -= delta
	if _noise_left <= 0.0:
		noise_radius = 0.0
		noise_heard = false


## Haut-parleur, ondes et portée du bruit, en bas au centre.
func _draw_noise() -> void:
	var at := Vector2(_reticle.size.x * 0.5, _reticle.size.y - NOISE_BOTTOM)
	var color := Color(0.75, 0.8, 0.85, 0.55)
	if noise_radius > 0.0:
		color = SPOTTED_COLOR if noise_heard else SEEN_COLOR
	var body := PackedVector2Array([Vector2(-16, -4), Vector2(-10, -4), Vector2(-3, -10), Vector2(-3, 10), Vector2(-10, 4), Vector2(-16, 4)])
	for i in body.size():
		body[i] += at
	_reticle.draw_colored_polygon(body, color)
	for n in NOISE_STEPS.size():
		var lit := noise_radius > NOISE_STEPS[n]
		_reticle.draw_arc(at, 7.0 + n * 6.0, -0.75, 0.75, 12, color if lit else Color(color, 0.2), 2.5, true)
	var text := "Silencieux"
	if noise_radius > 0.0:
		text = "Bruit : %d m%s" % [roundi(noise_radius), ", entendu" if noise_heard else ""]
	_draw_text(text, at + Vector2(0.0, 32.0), color)


## Texte centré sur `at`, bordé de noir.
func _draw_text(text: String, at: Vector2, color: Color) -> void:
	var font := _reticle.get_theme_default_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_SIZE).x
	var from := at - Vector2(width * 0.5, 0.0)
	_reticle.draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_SIZE, 6, Color(0.0, 0.0, 0.0, 0.8))
	_reticle.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_SIZE, color)


## Lunette : tout est noir hors du cercle, fils croisés et graduations.
func _draw_scope() -> void:
	var center := _reticle.size * 0.5
	var radius := _reticle.size.y * SCOPE_RADIUS
	var outside := center.length() - radius + 4.0
	_reticle.draw_arc(center, radius + outside * 0.5, 0.0, TAU, 96, Color.BLACK, outside)
	_reticle.draw_arc(center, radius, 0.0, TAU, 96, Color(0.0, 0.0, 0.0, 0.5), 6.0, true)
	var ink := Color(0.0, 0.0, 0.0, 0.85)
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_reticle.draw_line(center + direction * radius * 0.5, center + direction * radius, ink, 5.0)
		_reticle.draw_line(center + direction * 18.0, center + direction * radius * 0.5, ink, 1.5)
		for n in range(1, 5):
			var mark := center + direction * radius * 0.1 * n
			_reticle.draw_line(mark - direction.orthogonal() * 4.0, mark + direction.orthogonal() * 4.0, ink, 1.5)


## Arme principale à lunette, en main.
func _has_scope() -> bool:
	return unit.profile != null and unit.profile.primary in SCOPED and not unit.using_secondary and unit._model.is_weapon_ready()


func _update_aim(delta: float) -> void:
	aiming = Input.is_action_pressed(&"view_aim")
	var through := aiming and not third_person and _has_scope() and not unit.is_reloading()
	fov = lerpf(fov, SCOPE_FOV if through else (AIM_FOV if aiming else FOV), 1.0 - exp(-ZOOM_SMOOTHING * delta))
	# Le cercle de la lunette n'apparaît qu'une fois la vue resserrée.
	scoped = through and fov < AIM_FOV
	_weapon.raised_to_eye = aiming
	_weapon.hidden_by_scope = scoped


## Bord d'écran et flèches vers les gardes qui voient l'opérateur.
func _draw_exposure() -> void:
	if _edge > 0.01:
		var tint := SEEN_COLOR.lerp(SPOTTED_COLOR, _edge)
		var edge := Color(tint, lerpf(EDGE_ALPHA.x, EDGE_ALPHA.y, _edge) * minf(_edge * 10.0, 1.0))
		var clear := Color(tint, 0.0)
		var size := _reticle.size
		var width := size.y * EDGE_WIDTH
		var outer: Array[Vector2] = [Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]
		var inner: Array[Vector2] = [Vector2(width, width), Vector2(size.x - width, width), size - Vector2(width, width), Vector2(width, size.y - width)]
		for i in 4:
			var j := (i + 1) % 4
			_reticle.draw_polygon(PackedVector2Array([outer[i], outer[j], inner[j], inner[i]]), PackedColorArray([edge, edge, clear, clear]))
	var center := _reticle.size * 0.5
	for watcher in _watchers:
		# Angle 0 : droit devant (en haut de l'écran).
		var out := Vector2.UP.rotated(watcher.x)
		var side := out.orthogonal() * 9.0
		var base := center + out * MARKER_RADIUS
		_reticle.draw_colored_polygon(PackedVector2Array([base + out * 14.0, base + side, base - side]),
				Color(SEEN_COLOR.lerp(SPOTTED_COLOR, watcher.y), 0.9))


## Relève les gardes qui voient l'opérateur.
func _update_exposure(delta: float) -> void:
	_watchers.clear()
	exposure = 0.0
	for node in get_tree().get_nodes_in_group(Enemy.ALL_GROUP):
		var enemy := node as Enemy
		var seen := enemy.exposure_of(unit) if enemy else 0.0
		if seen <= 0.0:
			continue
		exposure = maxf(exposure, seen)
		var to_enemy := enemy.global_position - unit.global_position
		_watchers.append(Vector2(wrapf(yaw - atan2(-to_enemy.x, -to_enemy.z), -PI, PI), seen))
	_edge = lerpf(_edge, exposure, 1.0 - exp(-EDGE_SMOOTHING * delta))


## Le réticule rougit sur un ennemi (le décor l'arrête).
func _update_reticle() -> void:
	var center := get_viewport().get_visible_rect().size * 0.5
	var from := project_ray_origin(center)
	var query := PhysicsRayQueryParameters3D.create(from, from + project_ray_normal(center) * 300.0, MASK_ENEMIES | 0b11)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var on_enemy := not hit.is_empty() and hit["collider"] is Enemy
	if on_enemy != _on_enemy:
		_on_enemy = on_enemy
	_reticle.queue_redraw()


func _process(delta: float) -> void:
	var chosen := SelectionManager.selected[0] if SelectionManager.selected.size() == 1 else null
	if chosen == null or chosen.is_dead:
		leave()
		return
	if chosen != unit:
		switch_to(chosen)
	_update_mouse()
	if get_tree().paused:
		return
	_update_aim(delta)
	yaw += Input.get_axis(&"camera_right", &"camera_left") * deg_to_rad(TURN_SPEED) * fov / FOV * delta
	pitch = clampf(pitch + Input.get_axis(&"camera_tilt_down", &"camera_tilt_up") * deg_to_rad(TILT_SPEED) * fov / FOV * delta, deg_to_rad(PITCH_MIN), deg_to_rad(PITCH_MAX))
	# Avant, arrière, et pas de côté (touches de rotation de la caméra).
	var walk := Vector3(Input.get_axis(&"camera_rotate_left", &"camera_rotate_right"), 0.0,
			Input.get_axis(&"camera_forward", &"camera_back")).limit_length()
	_update_carrier()
	_order_left -= delta
	var cabin := unit.riding as Wardog
	if _carrier:
		_walking = false
	elif cabin and cabin.seat_of(unit) >= 0:
		# À bord du Wardog : il se lève et marche dans la cabine.
		_walking = false
		if not walk.is_zero_approx():
			cabin.cabin_step(unit, Basis(Vector3.UP, yaw) * walk, delta, Input.is_action_pressed(&"action_variant") and not aiming)
		unit.rotation.y = yaw
	elif unit.is_snap_shooting():
		# Tir direct : la marche reprend une fois le coup parti.
		_walking = false
		_order_left = 0.0
	elif not walk.is_zero_approx():
		if _order_left <= 0.0:
			_order_left = ORDER_INTERVAL
			var direction := Basis(Vector3.UP, yaw) * walk.normalized()
			unit.move_to(_step_goal(direction), Input.is_action_pressed(&"action_variant") and not aiming)
			_walking = true
		# Il garde les yeux dans l'axe de la vue, même de côté ou à reculons.
		unit.rotation.y = yaw
	elif _walking:
		_walking = false
		_order_left = 0.0
		unit.stop()
	else:
		# À l'arrêt : l'opérateur regarde où regarde la vue.
		unit.rotation.y = yaw
	_place(delta)
	_update_exposure(delta)
	_update_noise(delta)
	_update_reticle()


## But d'un pas dans `direction` : `STEP` m plus loin en suivant le sol
## praticable, de proche en proche. Un point visé à la hauteur de l'opérateur
## tomberait sous une rampe ou un escalier, et le laisserait au pied. Devant un
## obstacle (mur, porte), le point droit devant : la navigation décide.
func _step_goal(direction: Vector3) -> Vector3:
	var from := unit.global_position
	var ahead := from + direction * STEP
	var map := unit.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return ahead
	var point := NavigationServer3D.map_get_closest_point(map, from)
	if absf(point.y - from.y) > 1.0:
		return ahead
	for i in int(STEP / PROBE_STEP):
		point = NavigationServer3D.map_get_closest_point(map, point + direction * PROBE_STEP + Vector3.UP * PROBE_LIFT)
	return point if (point - from).dot(direction) >= PROBE_MIN else ahead


## Entre dans le repère du vaisseau qui l'emporte, ou en sort, sans que la
## vue saute.
func _update_carrier() -> void:
	var carrier: Node3D = unit.get_meta(Pelican.CARRIER_META) if unit.has_meta(Pelican.CARRIER_META) else null
	if carrier == _carrier:
		return
	if is_instance_valid(_carrier):
		yaw += _carrier.global_rotation.y
	if carrier:
		yaw -= carrier.global_rotation.y
	_carrier = carrier


func _place(delta: float = -1.0) -> void:
	if is_instance_valid(_carrier):
		_place_aboard()
		return
	var eyes := unit.global_position + Vector3.UP * float(EYES.get(unit.posture, EYES[SoldierModel.Posture.STANDING]))
	rotation = Vector3(pitch, yaw, 0.0)
	if not third_person:
		global_position = eyes
		return
	var goal: Vector3 = THIRD_OFFSETS.get(unit.posture, THIRD_OFFSETS[SoldierModel.Posture.STANDING])
	goal.x *= shoulder
	_offset = goal if delta < 0.0 else _offset.lerp(goal, 1.0 - exp(-THIRD_SMOOTHING * delta))
	var wanted := eyes + Basis.from_euler(rotation) * _offset
	# Un mur entre la tête et la caméra : la caméra s'avance devant lui.
	var query := PhysicsRayQueryParameters3D.create(eyes, wanted, MASK_BLOCKING, [unit.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var point: Vector3 = hit["position"]
		wanted = point + (eyes - point).normalized() * minf(THIRD_MARGIN, point.distance_to(eyes))
	global_position = wanted


## Place de la caméra à bord d'un vaisseau en vol : dans son repère, incliné
## avec lui. L'appareil n'a plus de collision : à la troisième personne, la
## caméra reste tout près pour ne pas sortir de la pièce.
func _place_aboard() -> void:
	var deck := _carrier.global_basis.orthonormalized()
	var eyes := unit.global_position + deck.y * float(EYES.get(unit.posture, EYES[SoldierModel.Posture.STANDING]))
	global_basis = deck * Basis.from_euler(Vector3(pitch, yaw, 0.0))
	global_position = eyes
	if third_person:
		global_position += global_basis * (ABOARD_OFFSET * Vector3(shoulder, 1.0, 1.0))

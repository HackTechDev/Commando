class_name ShipCinematic
extends Node3D
## Cinématique d'ouverture filmée en jeu : rien n'est mis en scène, le jeu
## tourne et des plans de caméra filment ce qui se passe vraiment (« Pont
## du Prometheus » : le Prometheus arrive, se pose et descend sa
## plateforme, l'équipe à bord). Bandes noires, titre, sous-titres, fondus
## et interface masquée comme `IntroCinematic`, étiquettes des opérateurs
## aussi ; la souris ne donne pas d'ordres pendant la scène.
##
## Sous le nœud : `Shots`, plans de caméra (`CinematicShot`, repère du
## nœud) ; cible `AIRCRAFT` : le vaisseau (`ship`), repère `AIRCRAFT` :
## plan accroché au vaisseau ; `TEAM` : le milieu de l'équipe, là où elle
## est. Échap (`skip_cinematic`) la passe : le vaisseau se pose aussitôt
## s'il le sait (`Prometheus.land_now`). L'option « Cinématique d'ouverture » la
## désactive, comme `IntroCinematic.enabled` (tests, pilotes de rendu).

signal finished

## Le vaisseau filmé (Prometheus, Mantis… : son modèle s'il en a un).
@export var ship: NodePath
## Durée totale ; le fondu de fin commence à `fade_out`.
@export_range(1.0, 180.0, 0.05, "or_greater", "suffix:s") var duration: float = 58.0
@export_range(0.0, 180.0, 0.05, "or_greater", "suffix:s") var fade_out: float = 56.5
@export_group("Textes")
## Titre (vide : titre de la mission et heure), visible de `title_time.x`
## à `title_time.y` (s).
@export_multiline var title_text: String = ""
@export var title_time := Vector2(1.0, 5.5)
@export var subtitles: Array[CinematicLine] = []
## Indication « Échap : passer » en haut à droite (faux : trailer).
@export var skip_hint: bool = true

var _time: float = 0.0
var _running: bool = false
var _ship: Node3D
var _camera: Camera3D
var _previous_camera: Camera3D
var _overlay: CanvasLayer
var _fade: ColorRect
var _title: Label
var _subtitle: Label
var _hint: Label
var _hidden_layers: Array[CanvasLayer] = []
var _mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _radio_line: CinematicLine = null
## Ce qu'on a masqué sur les opérateurs (étiquettes, cercles de sélection).
var _hidden_marks: Array[Node3D] = []


func _ready() -> void:
	if not IntroCinematic.enabled or QuickSave.is_resuming() or not Settings.intro_cinematic():
		queue_free()
		return
	_ship = get_node_or_null(ship) as Node3D
	if _ship == null:
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_wait_for_level.call_deferred()


func _wait_for_level() -> void:
	var node := get_parent()
	while node and not node is LevelRoot:
		node = node.get_parent()
	var level := node as LevelRoot
	if level and not level.is_level_ready:
		await level.level_ready
	if is_inside_tree():
		start()


## Lance la scène : interface masquée, caméra de la cinématique.
func start() -> void:
	if _running:
		return
	_running = true
	OcclusionFader.suspended += 1
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_hide_interface()
	_hide_marks()
	_previous_camera = get_viewport().get_camera_3d()
	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.top_level = true
	_camera.near = 0.1
	_camera.far = 4000.0
	add_child(_camera)
	# Sans les cônes de vision des gardes (calque des surimpressions).
	_camera.cull_mask &= ~LevelPreview.OVERLAY_LAYER
	_camera.make_current()
	_build_overlay()
	_update(0.0)


func is_running() -> bool:
	return _running


## Passe directement à la fin : le vaisseau se pose aussitôt.
func skip() -> void:
	if not _running:
		return
	if is_instance_valid(_ship) and _ship.has_method(&"land_now"):
		_ship.call(&"land_now")
	_finish()


func _input(event: InputEvent) -> void:
	if _running and event.is_action_pressed(&"skip_cinematic"):
		get_viewport().set_input_as_handled()
		skip()


func _process(delta: float) -> void:
	if not _running:
		return
	_time += delta
	if _time >= duration:
		_finish()
		return
	_hide_labels()
	_update(_time)


func _update(t: float) -> void:
	_shoot(t)
	_dress(t)


func _shots() -> Array[CinematicShot]:
	var shots: Array[CinematicShot] = []
	var group := get_node_or_null(^"Shots")
	if group:
		for child in group.get_children():
			if child is CinematicShot:
				shots.append(child)
	shots.sort_custom(func(a: CinematicShot, b: CinematicShot) -> bool: return a.start < b.start)
	return shots


## Caméra au plan en cours (travelling, cible, focale).
func _shoot(t: float) -> void:
	var shots := _shots()
	if shots.is_empty():
		return
	var index := 0
	for k in shots.size():
		if shots[k].start <= t:
			index = k
	var shot := shots[index]
	var stop := shots[index + 1].start if index + 1 < shots.size() else duration
	var progress := clampf((t - shot.start) / maxf(stop - shot.start, 0.001), 0.0, 1.0)
	var move := smoothstep(0.0, 1.0, progress) if shot.smooth_move else progress
	var to_shot := global_transform.affine_inverse()
	var place := to_shot * shot.global_transform
	var end := shot.end_marker()
	if end:
		place = place.interpolate_with(to_shot * end.global_transform, move)
	var base := global_transform
	if shot.frame == CinematicShot.Frame.AIRCRAFT and is_instance_valid(_ship):
		base = _subject().global_transform
	var view := base * place
	if shot.shake > 0.0:
		view.origin += view.basis * Vector3(sin(t * 23.0), cos(t * 19.0), 0) * shot.shake
	if shot.aim != CinematicShot.Target.NONE:
		var first := _target(shot.aim, shot.aim_offset)
		var last := first
		if shot.aim_end != CinematicShot.Target.NONE:
			last = _target(shot.aim_end, shot.aim_end_offset)
		var blend := smoothstep(shot.aim_blend.x, maxf(shot.aim_blend.y, shot.aim_blend.x + 0.001), progress)
		var look := first.lerp(last, blend)
		if view.origin.distance_to(look) > 0.01:
			view = view.looking_at(look, Vector3.UP)
	_camera.global_transform = view.orthonormalized()
	_camera.fov = lerpf(shot.fov, shot.end_fov if shot.end_fov > 0.0 else shot.fov, move)


## Point visé (monde) : cible `kind`, décalée de `offset` (repère du nœud).
func _target(kind: CinematicShot.Target, offset: Vector3) -> Vector3:
	match kind:
		CinematicShot.Target.AIRCRAFT:
			if is_instance_valid(_ship):
				return _subject().global_position + global_basis * offset
		CinematicShot.Target.TEAM:
			return _team_center() + global_basis * offset
	return global_transform * offset


## Ce que la caméra suit : le modèle du vaisseau (Prometheus), ou le nœud
## lui-même (Mantis, qui se déplace en bloc).
func _subject() -> Node3D:
	var model := _ship.get(&"model") as Node3D if &"model" in _ship else null
	return model if model else _ship


func _team_center() -> Vector3:
	var sum := Vector3.ZERO
	var count := 0
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit and not unit.is_dead:
			sum += unit.global_position
			count += 1
	return sum / float(count) if count > 0 else global_position


func _hide_interface() -> void:
	_hidden_layers.clear()
	var scene := get_tree().current_scene
	if scene == null:
		return
	for node in scene.find_children("*", "CanvasLayer", true, false):
		var layer := node as CanvasLayer
		if layer is NightVision or not layer.visible:
			continue
		layer.visible = false
		_hidden_layers.append(layer)


## Étiquettes et marques des opérateurs (tout sauf leur modèle), visibles
## à travers la coque : masquées pendant la scène.
func _hide_marks() -> void:
	_hidden_marks.clear()
	for node in get_tree().get_nodes_in_group(&"commandos"):
		for child in node.get_children():
			var shown := child as Node3D
			if shown and shown.name != &"SoldierModel" and shown.visible:
				shown.visible = false
				_hidden_marks.append(shown)


## Étiquettes d'interface posées dans la scène (état d'un véhicule, alerte
## d'un garde…), dont certaines apparaissent en cours de route : masquées
## à mesure.
func _hide_labels() -> void:
	for node in get_tree().current_scene.find_children("*", "Label3D", true, false):
		var label := node as Label3D
		if label.visible and (label.fixed_size or label.no_depth_test):
			label.visible = false
			_hidden_marks.append(label)


func _build_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.name = "CinematicOverlay"
	_overlay.layer = 90
	add_child(_overlay)
	# Écran entier qui garde les clics : pas d'ordres pendant la scène.
	var shield := Control.new()
	shield.anchor_right = 1.0
	shield.anchor_bottom = 1.0
	shield.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(shield)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0 - IntroCinematic.LETTERBOX
		bar.anchor_bottom = IntroCinematic.LETTERBOX if top else 1.0
		_overlay.add_child(bar)
	_title = _label(34, Color(0.92, 0.95, 0.9))
	_title.anchor_left = 0.06
	_title.anchor_right = 0.94
	_title.anchor_top = 0.62
	_title.anchor_bottom = 0.8
	_title.text = _title_text()
	_subtitle = _label(22, Color(0.95, 0.93, 0.82))
	_subtitle.anchor_left = 0.1
	_subtitle.anchor_right = 0.9
	_subtitle.anchor_top = 1.0 - IntroCinematic.LETTERBOX - 0.09
	_subtitle.anchor_bottom = 1.0 - IntroCinematic.LETTERBOX - 0.01
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint = _label(14, Color(0.7, 0.7, 0.7))
	_hint.anchor_left = 0.6
	_hint.anchor_right = 0.98
	_hint.anchor_top = 0.015
	_hint.anchor_bottom = IntroCinematic.LETTERBOX - 0.015
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.text = "%s : passer" % KeyNames.label(&"skip_cinematic")
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.anchor_right = 1.0
	_fade.anchor_bottom = 1.0
	_overlay.add_child(_fade)


func _label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 6)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay.add_child(label)
	return label


func _title_text() -> String:
	if not title_text.is_empty():
		return title_text
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path.is_empty():
		return ""
	var path := scene.scene_file_path.get_base_dir().path_join(MissionInfo.FILE_NAME)
	var info := load(path) as MissionInfo if ResourceLoader.exists(path) else null
	if info == null:
		return ""
	var heading := info.title.to_upper()
	if not info.time.is_empty():
		heading += "\n%s — %s" % [info.time, IntroCinematic.insertion_label(info.time)]
	return heading


## Bandes, titre, sous-titres, fondus (et battement au noir aux coupes).
func _dress(t: float) -> void:
	var fade := 1.0 - smoothstep(0.0, 1.2, t)
	fade = maxf(fade, smoothstep(fade_out, duration - 0.15, t))
	for shot in _shots():
		if shot.cut_to_black and shot.start > 0.0:
			fade = maxf(fade, 1.0 - clampf(absf(t - shot.start) / 0.12, 0.0, 1.0))
	_fade.color.a = fade
	_title.modulate.a = smoothstep(title_time.x, title_time.x + 0.8, t) * (1.0 - smoothstep(title_time.y - 0.7, title_time.y, t))
	_hint.modulate.a = 0.8 * (1.0 - smoothstep(5.0, 6.0, t)) if skip_hint else 0.0
	var line := ""
	var radio: CinematicLine = null
	for entry in subtitles:
		if entry and t >= entry.start and t < entry.end:
			line = entry.text
			radio = entry if entry.radio else null
	_subtitle.text = line
	if radio != _radio_line:
		_radio_line = radio
		if radio and Sfx.has_sound(&"radio"):
			Sfx.play_ui(&"radio", -10.0)


## Fin (ou scène passée) : caméra et interface rendues.
## Cinématique retirée en cours (carte quittée) : l'occlusion reprend.
func _exit_tree() -> void:
	if _running:
		OcclusionFader.suspended = maxi(OcclusionFader.suspended - 1, 0)


func _finish() -> void:
	if not _running:
		return
	_running = false
	OcclusionFader.suspended = maxi(OcclusionFader.suspended - 1, 0)
	for layer in _hidden_layers:
		if is_instance_valid(layer):
			layer.visible = true
	for shown in _hidden_marks:
		if is_instance_valid(shown):
			shown.visible = true
	Input.mouse_mode = _mouse_mode
	if is_instance_valid(_previous_camera):
		_previous_camera.make_current()
	finished.emit()
	queue_free()

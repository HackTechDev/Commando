class_name QuickSaver
extends Label
## Touches de sauvegarde rapide (`quick_save`, `quick_load`) et leur message,
## en bas de l'écran, au-dessus des menus. Une sauvegarde par mission
## (`QuickSave.path_for`).
##
## Une action qui ne se reprendrait pas à mi-chemin (`QuickSave.blocker` :
## escalade, coup, projectile en vol…) fait attendre la sauvegarde : elle
## part dès que l'action est finie, ou est abandonnée après `PATIENCE` s.
##
## En campagne, ni sauvegarde ni chargement : les pertes y sont définitives.

## Attente maximale (s de jeu) de la fin d'une action.
const PATIENCE := 15.0
const SHOW_TIME := 2.5
const FADE_TIME := 0.5
const CAMPAIGN := "Pas de sauvegarde rapide en campagne : les pertes sont définitives"

## Temps de jeu restant (s) pour une sauvegarde qui attend ; 0 : aucune.
var waiting: float = 0.0
var _show_left: float = 0.0


func _ready() -> void:
	name = "QuickSaver"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_size_override(&"font_size", 20)
	add_theme_color_override(&"font_color", Color(1.0, 0.85, 0.4))
	add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	add_theme_constant_override(&"outline_size", 6)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_bottom = -150.0
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"quick_save"):
		request_save()
	elif event.is_action_pressed(&"quick_load"):
		load_last()
	else:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if waiting > 0.0 and not get_tree().paused:
		waiting -= delta
		var reason := QuickSave.blocker(_level())
		if reason.is_empty():
			waiting = 0.0
			_save()
		elif waiting <= 0.0:
			waiting = 0.0
			_say("Sauvegarde abandonnée : %s" % reason, false)
	if _show_left > 0.0 and waiting <= 0.0:
		_show_left -= delta
		modulate.a = clampf(_show_left / FADE_TIME, 0.0, 1.0)
		visible = _show_left > 0.0


## Sauvegarde la partie, ou dès que l'action en cours est finie. Renvoie
## vrai si c'est fait tout de suite.
func request_save() -> bool:
	var level := _level()
	if CampaignSession.is_active():
		_say(CAMPAIGN, false)
		return false
	# Chargement ou cinématique.
	if level == null or not level.is_level_ready or OcclusionFader.suspended > 0:
		return false
	var hud := get_parent() as Hud
	if hud.objectives.is_over:
		_say("Mission terminée : plus de sauvegarde", false)
		return false
	var reason := QuickSave.blocker(level)
	if reason.is_empty():
		waiting = 0.0
		return _save()
	waiting = PATIENCE
	_say("Sauvegarde en attente : %s" % reason, true)
	return false


## Recharge la sauvegarde de cette mission. Renvoie faux s'il n'y en a pas,
## ou si elle ne convient plus.
func load_last() -> bool:
	if CampaignSession.is_active():
		_say(CAMPAIGN, false)
		return false
	var level := _level()
	if level == null or not level.is_level_ready:
		return false
	if not has_save():
		_say("Aucune sauvegarde pour cette mission", false)
		return false
	if not QuickSave.load_level(get_tree(), QuickSave.read(QuickSave.path_for(level.level_key()))):
		_say("Sauvegarde illisible, ou d'une autre version du jeu", false)
		return false
	return true


## Vrai s'il y a une sauvegarde de cette mission à charger.
func has_save() -> bool:
	var level := _level()
	return level != null and not CampaignSession.is_active() and FileAccess.file_exists(QuickSave.path_for(level.level_key()))


## Partie rendue (`QuickSave.resume`) : vue et pause tactique.
func resumed(data: Dictionary) -> void:
	var view: Dictionary = data.get("view", {})
	Roof.view_level = view.get("storey", -1)
	var rig := _camera_rig()
	if rig and view.has("camera"):
		rig.load_view(view["camera"])
	(get_parent() as Hud).set_tactical_pause(view.get("paused", false))
	_say("Partie rechargée", true)


func _save() -> bool:
	var level := _level()
	var data := QuickSave.capture(level)
	var rig := _camera_rig()
	data["view"] = {"storey": Roof.view_level, "paused": (get_parent() as Hud).is_tactical_pause()}
	if rig:
		data["view"]["camera"] = rig.save_view()
	var done := QuickSave.write(QuickSave.path_for(level.level_key()), data)
	_say("Partie sauvegardée — %s : recharger" % KeyNames.label(&"quick_load") if done else "Échec de la sauvegarde", done)
	return done


func _say(message: String, good: bool) -> void:
	text = message
	modulate.a = 1.0
	visible = true
	_show_left = SHOW_TIME
	Sfx.play_ui(&"order" if good else &"denied")


func _level() -> LevelRoot:
	return get_parent().get_parent() as LevelRoot


func _camera_rig() -> CameraRig:
	var rigs := _level().find_children("*", "CameraRig", true, false)
	return rigs[0] as CameraRig if not rigs.is_empty() else null

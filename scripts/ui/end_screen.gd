class_name EndScreen
extends Control
## Fin de mission : compte rendu d'opération de l'état-major, sur le
## terminal de la transmission du départ (`StaffTransmission`). Résultat et
## message de la mission, puis, tapés lettre à lettre : objectifs (remplis,
## manqués), chronologie (heure H, fin, durée, première alerte), état de
## chaque opérateur, bilan (ennemis tués ou assommés, repérages, corps
## découverts, tirs et précision), appréciation de l'état-major et
## nouveaux records (`MissionRecords`). À droite, la carte de la mission
## avec les trajets de l'équipe (`DebriefMap`). Le relevé vient de
## `MissionReport`.
##
## Après une extraction par appareil, une courte scène de départ
## (`ExitCinematic`) précède le compte rendu.
##
## Propose de recommencer, de revenir au menu, ou de continuer à jouer (la
## partie n'est pas bloquée). Le jeu est en pause tant qu'il est affiché.
## Échap (`skip_cinematic`) ou un clic sur le texte le tapent d'un coup.

signal restart_requested
signal load_requested
signal menu_requested

## Délai avant l'affichage : on voit la chute de l'opérateur ou l'arrivée du
## VIP.
const DELAY := 1.2
## Lettres tapées par seconde.
const TYPE_SPEED := 160.0
const STATUS_MARKS := {Objectives.Status.PENDING: "[ ]", Objectives.Status.DONE: "[✔]", Objectives.Status.FAILED: "[✘]"}
const ALERT_NAMES: Array[String] = ["CALME", "MÉFIANCE", "ALERTE GÉNÉRALE"]

## Faux : la fin de mission ne s'affiche pas (tests de jeu, qui
## continuent après la mort d'un opérateur).
static var enabled: bool = true

var success: bool = false
var message: String = ""
## Appréciation et records de cette fin (après `show_result`).
var grade: MissionReport.Grade = MissionReport.Grade.REVIEW
var new_records: Dictionary = {}
var report_text: String = ""
var _title: Label
var _message: Label
## Date et durée de l'opération (`OperationClock`).
var _duration: Label
var _report: Label
var _map: DebriefMap
var _restart: Button
## Vrai s'il y a une sauvegarde à charger (`QuickSaver.has_save`).
var can_load: Callable
var _load: Button
var _was_paused: bool = false
var _shown_chars: float = 0.0
var _type_time: float = 0.0
var _last_type: float = -INF
## Déjà affiché une fois : un second événement de fin ne le rouvre pas.
var _shown: bool = false


func _ready() -> void:
	name = "EndScreen"
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	# La mort d'un opérateur est annoncée par les objectifs (`Objectives`).
	EventBus.mission_ended.connect(_on_mission_ended)


func _on_mission_ended(won: bool, text: String) -> void:
	if _shown or not enabled:
		return
	_shown = true
	success = won
	message = text
	await get_tree().create_timer(DELAY, true, false, true).timeout
	if not is_inside_tree():
		return
	# Extraction par appareil : scène de départ, puis le compte rendu.
	if won:
		var exit := ExitCinematic.for_tree(get_tree())
		if exit:
			get_tree().current_scene.add_child(exit)
			await exit.finished
			if not is_inside_tree():
				return
	show_result()


## Affiche le résultat (sans délai).
func show_result() -> void:
	_title.text = "MISSION RÉUSSIE" if success else "MISSION ÉCHOUÉE"
	_title.add_theme_color_override(&"font_color", Color(0.45, 0.9, 0.5) if success else Color(1.0, 0.35, 0.3))
	_message.text = message
	var clock := OperationClock.of(get_tree())
	_duration.visible = clock != null
	if clock:
		_duration.text = "Opération du %s — durée %s" % [clock.date_text(), clock.duration_text()]
	var report := MissionReport.of(get_tree())
	grade = report.grade(success) if report else (MissionReport.Grade.EFFECTIVE if success else MissionReport.Grade.REVIEW)
	var level := get_tree().current_scene
	new_records = {}
	if success and level is LevelRoot:
		var time := clock.elapsed if clock else (report.elapsed() if report else 0.0)
		new_records = MissionRecords.record((level as LevelRoot).level_key(), grade, time)
	report_text = compose(report, clock)
	_report.text = report_text
	_report.visible_characters = 0
	_shown_chars = 0.0
	if level:
		_map.setup(level, report)
	_was_paused = get_tree().paused
	get_tree().paused = true
	_load.visible = can_load.is_valid() and can_load.call()
	visible = true
	Sfx.play_ui(&"radio")
	_restart.grab_focus()


func is_open() -> bool:
	return visible


## Texte du compte rendu tapé (tout d'un coup).
func finish_typing() -> void:
	_shown_chars = report_text.length()
	_report.visible_characters = -1
	_map.reveal_all()


func is_typed() -> bool:
	return _report.visible_characters < 0 or _shown_chars >= report_text.length()


## Referme l'écran : la partie continue.
func continue_playing() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = _was_paused


func _process(delta: float) -> void:
	if not visible or is_typed():
		return
	var before := int(_shown_chars)
	_shown_chars += TYPE_SPEED * delta
	_type_time += delta
	_last_type = StaffTransmission.type_sound(report_text, before, int(_shown_chars), _type_time, _last_type)
	_report.visible_characters = int(_shown_chars) if _shown_chars < report_text.length() else -1


func _input(event: InputEvent) -> void:
	if visible and not is_typed() and event.is_action_pressed(&"skip_cinematic"):
		get_viewport().set_input_as_handled()
		finish_typing()


# --- Texte ---------------------------------------------------------------------

## Compte rendu (sans le titre ni le message, affichés au-dessus).
func compose(report: MissionReport, clock: OperationClock) -> String:
	var lines: Array[String] = []
	var level := get_tree().current_scene
	var title := LevelCatalog.title_of(level.scene_file_path) if level else ""
	lines.append("COMPTE RENDU D'OPÉRATION — %s" % title.to_upper())
	lines.append("")
	var hud := get_parent() as Hud
	if hud and hud.objectives and not hud.objectives.entries.is_empty():
		lines.append("OBJECTIFS :")
		for entry in hud.objectives.entries:
			var optional := Objectives.OPTIONAL.has(String(entry["id"]))
			lines.append("  %s %s%s" % [STATUS_MARKS[entry["status"]], String(entry["text"]).to_upper(), "" if not optional or String(entry["text"]).to_lower().begins_with("bonus") else " (BONUS)"])
		lines.append("")
	if clock:
		lines.append("CHRONOLOGIE :")
		var start := clock.mission_time if MissionInfo.is_time(clock.mission_time) else ""
		lines.append("  HEURE H %s — FIN %s — DURÉE %s" % [start if not start.is_empty() else "—", clock.hour_text(), clock.duration_text()])
	if report:
		if not clock:
			lines.append("CHRONOLOGIE :")
		var alarm := "AUCUNE ALERTE GÉNÉRALE" if report.first_alarm < 0.0 else "PREMIÈRE ALERTE GÉNÉRALE À %s" % OperationClock.format_duration(report.first_alarm)
		lines.append("  %s — ALERTE MAXIMALE : %s" % [alarm, ALERT_NAMES[report.max_alert]])
		lines.append("")
		lines.append("ÉQUIPE :")
		for entry in report.team_status():
			lines.append("  %-10s %-8s PV %3d / %d" % [String(entry["name"]).to_upper(), entry["state"], int(ceil(entry["health"])), int(entry["max_health"])])
		lines.append("")
		var down := report.neutralized()
		lines.append("BILAN :")
		lines.append("  ENNEMIS NEUTRALISÉS : %d (TUÉS %d, ASSOMMÉS %d)" % [down.x + down.y, down.x, down.y])
		lines.append("  ÉQUIPE REPÉRÉE : %d FOIS — CORPS DÉCOUVERTS : %d" % [report.spotted, report.bodies_found])
		var accuracy := report.accuracy()
		lines.append("  TIRS : %d%s" % [report.shots, "" if accuracy < 0.0 else " — PRÉCISION %d %%" % roundi(accuracy * 100.0)])
	lines.append("")
	lines.append("APPRÉCIATION DE L'ÉTAT-MAJOR : %s" % MissionReport.GRADE_NAMES[grade])
	lines.append("  « %s »" % MissionReport.GRADE_WORDS[grade])
	var records: Array[String] = []
	if new_records.get("grade", false):
		records.append("APPRÉCIATION")
	if new_records.get("time", false):
		records.append("TEMPS")
	if not records.is_empty():
		lines.append("")
		lines.append("NOUVEAU RECORD : %s" % ", ".join(records))
	return "\n".join(lines)


# --- Construction --------------------------------------------------------------

func _build() -> void:
	var mono := StaffTransmission.mono_font()
	var background := ColorRect.new()
	background.color = Color(0.01, 0.03, 0.02, 0.97)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 50)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	margin.add_child(column)
	_title = Label.new()
	_title.name = "Title"
	_title.add_theme_font_size_override(&"font_size", 40)
	column.add_child(_title)
	_message = Label.new()
	_message.name = "Message"
	_message.add_theme_font_size_override(&"font_size", 20)
	column.add_child(_message)
	_duration = Label.new()
	_duration.name = "Duration"
	_duration.add_theme_color_override(&"font_color", StaffTransmission.DIM)
	column.add_child(_duration)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"separation", 40)
	column.add_child(row)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	_report = Label.new()
	_report.name = "Report"
	_report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report.mouse_filter = Control.MOUSE_FILTER_STOP
	_report.add_theme_font_override(&"font", mono)
	_report.add_theme_font_size_override(&"font_size", 19)
	_report.add_theme_color_override(&"font_color", StaffTransmission.GREEN)
	_report.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			finish_typing())
	scroll.add_child(_report)
	var side := VBoxContainer.new()
	side.add_theme_constant_override(&"separation", 6)
	row.add_child(side)
	var caption := Label.new()
	caption.text = "VUE SATELLITE — TRAJETS DE L'ÉQUIPE"
	caption.add_theme_font_override(&"font", mono)
	caption.add_theme_font_size_override(&"font_size", 14)
	caption.add_theme_color_override(&"font_color", StaffTransmission.DIM)
	side.add_child(caption)
	_map = DebriefMap.new()
	_map.name = "Map"
	_map.custom_minimum_size = Vector2(620, 520)
	side.add_child(_map)
	var legend := Label.new()
	legend.text = "✕ rouge : tué   ✕ jaune : assommé   ○ : équipe repérée"
	legend.add_theme_font_size_override(&"font_size", 14)
	legend.add_theme_color_override(&"font_color", StaffTransmission.DIM)
	side.add_child(legend)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 10)
	column.add_child(buttons)
	_restart = Button.new()
	_restart.name = "Restart"
	_restart.text = "Recommencer"
	_restart.pressed.connect(func() -> void:
		visible = false
		restart_requested.emit())
	buttons.add_child(_restart)
	_load = Button.new()
	_load.name = "Load"
	_load.text = "Charger la sauvegarde"
	_load.pressed.connect(func() -> void: load_requested.emit())
	buttons.add_child(_load)
	var keep := Button.new()
	keep.name = "Continue"
	keep.text = "Continuer à jouer"
	keep.pressed.connect(continue_playing)
	buttons.add_child(keep)
	var menu := Button.new()
	menu.name = "Menu"
	menu.text = "Menu principal"
	menu.pressed.connect(func() -> void:
		visible = false
		get_tree().paused = false
		menu_requested.emit())
	buttons.add_child(menu)

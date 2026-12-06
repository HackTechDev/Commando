class_name StaffTransmission
extends Control
## Transmission d'état-major, pendant le chargement d'une mission : un
## message chiffré se tape lettre à lettre, au cliquetis du téléscripteur
## (opération, date et heure H, objectifs, autorisation), à côté de la vue satellite de la carte qui
## zoome lentement ; la barre de réception suit le chargement.
##
## Le texte vient des informations de la mission (`LevelCatalog`, issues de
## `mission.tres`). Fini (`done`) quand le message est tapé, la mission
## chargée (`set_loaded`) et le message resté un instant à l'écran. Échap
## (`skip_cinematic`), Entrée (`ui_accept`) ou un clic (`select`) tapent
## d'un coup le reste du message, puis, la mission chargée, le ferment.
## Option « Transmission d'état-major avant les missions »
## (`Settings.staff_transmission`).

signal done

## Faux : pas de transmission (tests, sauf les siens).
static var enabled: bool = true

## Lettres tapées par seconde ; message laissé à l'écran une fois tapé (s).
const TYPE_SPEED := 70.0
const HOLD := 1.6
## Vue satellite : taille, zoom de départ et d'arrivée, durée du zoom (s).
const VIEW_SIZE := Vector2(680, 480)
const ZOOM := Vector2(1.0, 1.9)
const ZOOM_TIME := 9.0
## Volume de la frappe (dB) ; deux frappes au plus près (s).
const TYPE_VOLUME := -16.0
const TYPE_INTERVAL := 0.03
const GREEN := Color(0.55, 1.0, 0.6)
const DIM := Color(0.35, 0.65, 0.4)

var _text: String = ""
var _shown: float = 0.0
var _last_type: float = -INF
var _time: float = 0.0
var _held: float = 0.0
var _loaded: bool = false
var _finished: bool = false
var _message: Label
var _progress: ProgressBar
var _progress_label: Label
var _picture: TextureRect
var _coords: Label


## Police à chasse fixe du terminal (aussi pour le compte rendu de fin).
static func mono_font() -> Font:
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["DejaVu Sans Mono", "Liberation Mono", "Courier New", "monospace"])
	return mono


## Frappe du téléscripteur si de nouvelles lettres de `text` (de `from` à
## `to`) s'affichent, hors blancs, et si la dernière (`last`, à l'instant
## `now`) date d'au moins `TYPE_INTERVAL` ; renvoie l'instant de la
## dernière frappe.
static func type_sound(text: String, from: int, to: int, now: float, last: float) -> float:
	if now - last < TYPE_INTERVAL:
		return last
	for i in range(from, mini(to, text.length())):
		if text[i] != " " and text[i] != "\n":
			Sfx.play_ui(&"type", TYPE_VOLUME)
			return now
	return last


## Message de la mission `level` (entrée de `LevelCatalog`).
static func message_for(level: Dictionary) -> String:
	var lines: Array[String] = [
		"TRANSMISSION CHIFFRÉE — ÉTAT-MAJOR",
		"DE : COMMANDEMENT DES OPÉRATIONS SPÉCIALES",
		"À : DÉTACHEMENT COMMANDO — ALPHA, BRAVO, CHARLIE",
		"",
		"OPÉRATION %s" % String(level.get("title", "")).to_upper(),
	]
	var when: Array[String] = []
	if level.has("date"):
		when.append("DATE : %s" % level["date"])
	if level.has("time"):
		when.append("HEURE H : %s" % level["time"])
	if not when.is_empty():
		lines.append(" — ".join(when))
	lines.append("")
	lines.append("OBJECTIFS :")
	for objective: Dictionary in LevelCatalog.objectives_of(level):
		lines.append("  — %s" % String(objective.get("text", "")).to_upper())
	lines.append("")
	lines.append("AUTORISATION ACCORDÉE. BONNE CHANCE.")
	lines.append("FIN DE TRANSMISSION.")
	return "\n".join(lines)


func setup(level: Dictionary) -> void:
	_text = message_for(level)
	_build(level)
	Sfx.play_ui(&"radio")


func _build(level: Dictionary) -> void:
	name = "StaffTransmission"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var background := ColorRect.new()
	background.color = Color(0.01, 0.03, 0.02)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var mono := mono_font()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 70)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 24)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"separation", 50)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	_message = Label.new()
	_message.name = "Message"
	_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_message.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.add_theme_font_override(&"font", mono)
	_message.add_theme_font_size_override(&"font_size", 28)
	_message.add_theme_color_override(&"font_color", GREEN)
	_message.text = ""
	row.add_child(_message)
	row.add_child(_build_view(level, mono))
	# Barre de réception et aide.
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override(&"separation", 20)
	column.add_child(bottom)
	_progress_label = _small(mono, "RÉCEPTION DES DONNÉES…")
	_progress_label.custom_minimum_size.x = 380
	bottom.add_child(_progress_label)
	_progress = ProgressBar.new()
	_progress.name = "Reception"
	_progress.show_percentage = false
	_progress.custom_minimum_size = Vector2(0, 10)
	_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = DIM
	_progress.add_theme_stylebox_override(&"fill", fill)
	var empty := StyleBoxFlat.new()
	empty.bg_color = Color(0.05, 0.12, 0.07)
	_progress.add_theme_stylebox_override(&"background", empty)
	bottom.add_child(_progress)
	var hint := _small(mono, "%s, %s ou clic : passer" % [KeyNames.label(&"skip_cinematic"), KeyNames.label(&"ui_accept")])
	bottom.add_child(hint)
	# Lignes de balayage sur tout l'écran.
	var scan := ColorRect.new()
	scan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform float time = 0.0;
void fragment() {
	float line = step(0.5, fract(FRAGCOORD.y * 0.5));
	float roll = smoothstep(0.0, 0.04, abs(fract(SCREEN_UV.y - time * 0.08) - 0.5));
	COLOR = vec4(0.0, 0.0, 0.0, 0.18 * line + 0.06 * (1.0 - roll));
}"""
	var material := ShaderMaterial.new()
	material.shader = shader
	scan.material = material
	scan.name = "Scanlines"
	add_child(scan)


func _small(font: Font, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", 15)
	label.add_theme_color_override(&"font_color", DIM)
	return label


## Vue satellite : l'aperçu de la carte, teinté, qui zoome, réticule et
## coordonnées ; sans aperçu (carte jamais jouée), « image indisponible ».
func _build_view(level: Dictionary, font: Font) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	box.add_child(_small(font, "VUE SATELLITE — ZONE D'OPÉRATION"))
	var frame := Panel.new()
	frame.name = "Satellite"
	frame.custom_minimum_size = VIEW_SIZE
	frame.clip_contents = true
	var border := StyleBoxFlat.new()
	border.bg_color = Color(0.02, 0.06, 0.04)
	border.border_color = DIM
	border.set_border_width_all(2)
	frame.add_theme_stylebox_override(&"panel", border)
	box.add_child(frame)
	var texture := LevelPreview.load_texture(LevelCatalog.key_of(level))
	if texture:
		_picture = TextureRect.new()
		_picture.texture = texture
		_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_picture.size = VIEW_SIZE
		_picture.pivot_offset = VIEW_SIZE * 0.5
		# Teinte verte de l'imagerie, éclaircie (cartes de nuit).
		_picture.modulate = Color(1.0, 1.7, 1.15)
		frame.add_child(_picture)
	else:
		var none := _small(font, "IMAGE INDISPONIBLE\n(aucun passage sur la zone)")
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		none.size = VIEW_SIZE
		frame.add_child(none)
	# Réticule.
	for vertical: bool in [false, true]:
		var line := ColorRect.new()
		line.color = Color(GREEN, 0.5)
		line.size = Vector2(2, VIEW_SIZE.y) if vertical else Vector2(VIEW_SIZE.x, 2)
		line.position = Vector2(VIEW_SIZE.x * 0.5, 0) if vertical else Vector2(0, VIEW_SIZE.y * 0.5)
		frame.add_child(line)
	_coords = _small(font, "")
	box.add_child(_coords)
	return box


## Avancement du chargement (0 à 1).
func set_progress(ratio: float) -> void:
	if _progress:
		_progress.value = clampf(ratio, 0.0, 1.0) * 100.0
		_progress_label.text = "RÉCEPTION DES DONNÉES… %d %%" % int(_progress.value)


## Mission chargée : la transmission peut se fermer.
func set_loaded() -> void:
	_loaded = true
	set_progress(1.0)
	_progress_label.text = "DONNÉES REÇUES"


func is_typed() -> bool:
	return _shown >= _text.length()


func _process(delta: float) -> void:
	if _finished:
		return
	_time += delta
	if not is_typed():
		var before := int(_shown)
		_shown = minf(_shown + TYPE_SPEED * delta, _text.length())
		_last_type = type_sound(_text, before, int(_shown), _time, _last_type)
		_message.text = _text.substr(0, int(_shown)) + ("█" if fmod(_time, 0.6) < 0.35 else " ")
	else:
		_message.text = _text
		_held += delta
	if _picture:
		var zoom := lerpf(ZOOM.x, ZOOM.y, smoothstep(0.0, 1.0, _time / ZOOM_TIME))
		_picture.scale = Vector2.ONE * zoom
	if _coords:
		_coords.text = "LAT %07.4f  LON %08.4f  ZOOM ×%.1f" % [34.0 + fmod(_time * 0.0137, 0.01), 41.0 + fmod(_time * 0.0091, 0.01), _picture.scale.x if _picture else 1.0]
	var scan := get_node_or_null(^"Scanlines") as ColorRect
	if scan:
		(scan.material as ShaderMaterial).set_shader_parameter(&"time", _time)
	if is_typed() and _loaded and _held >= HOLD:
		_finish()


func _input(event: InputEvent) -> void:
	if _finished:
		return
	if event.is_action_pressed(&"skip_cinematic") or event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"select"):
		get_viewport().set_input_as_handled()
		if not is_typed():
			_shown = _text.length()
		elif _loaded:
			_finish()


func _finish() -> void:
	_finished = true
	Sfx.play_ui(&"radio")
	done.emit()

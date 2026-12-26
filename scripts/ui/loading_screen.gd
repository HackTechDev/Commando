class_name LoadingScreen
extends CanvasLayer
## Écran de chargement affiché par-dessus le niveau pendant que la navigation
## se génère en arrière-plan (le jeu est en pause, cet écran seul s'anime).
## Fond : une scène de l'équipe en mission, choisie selon l'ambiance de la
## carte (`BACKGROUNDS`, camouflage conseillé ou nuit), assombrie sous le
## texte.

## Intervalle entre deux étapes de l'animation des points, en secondes.
const DOT_INTERVAL := 0.35
## Fonds par ambiance (`MissionInfo.camo`, ou "night") ; une ambiance
## absente prend ceux du désert.
const BACKGROUND_DIR := "res://assets/ui/loading/"
const BACKGROUNDS := {
	&"desert": ["desert_airbase.jpg", "desert_village.jpg"],
	&"urban": ["urban_rain.jpg"],
	&"snow": ["snow_station.jpg"],
	&"night": ["night_convoy.jpg"],
}

var _status: Label
var _stage: String = "Préparation"
var _dots: int = 0
var _elapsed: float = 0.0
## Image de fond affichée (nom de fichier), vide sans image.
var background_file: String = ""


## `mood` : ambiance de la carte (camouflage conseillé, ou "night").
func _init(title: String = "", mood: StringName = &"") -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	var background := ColorRect.new()
	background.color = Color(0.11, 0.12, 0.12)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Bloque les clics destinés au niveau et au HUD.
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(background)
	var picture := _background(mood)
	if picture:
		var image := TextureRect.new()
		image.name = "Background"
		image.texture = picture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.set_anchors_preset(Control.PRESET_FULL_RECT)
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		background.add_child(image)
		var shade := ColorRect.new()
		shade.color = Color(0.0, 0.0, 0.0, 0.35)
		shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		background.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if picture:
		# Sous les opérateurs, qui occupent le milieu de l'image.
		center.anchor_top = 0.74
		center.anchor_bottom = 0.94
	background.add_child(center)
	# Bandeau sombre derrière le texte, lisible sur toute image.
	var band := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.06, 0.72)
	style.set_corner_radius_all(6)
	style.content_margin_left = 36.0
	style.content_margin_right = 36.0
	style.content_margin_top = 18.0
	style.content_margin_bottom = 18.0
	band.add_theme_stylebox_override(&"panel", style)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(band)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	band.add_child(column)
	var heading := Label.new()
	heading.name = "Title"
	heading.text = title if not title.is_empty() else "Chargement"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override(&"font_size", 32)
	heading.add_theme_color_override(&"font_color", Color(0.86, 0.9, 0.82))
	column.add_child(heading)
	_status = Label.new()
	_status.name = "Status"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override(&"font_color", Color(0.7, 0.74, 0.7))
	column.add_child(_status)
	_refresh()


## Image de fond pour `mood` (au hasard parmi celles de l'ambiance), ou
## null si aucune n'est lisible.
func _background(mood: StringName) -> Texture2D:
	var files: Array = BACKGROUNDS.get(mood, BACKGROUNDS[&"desert"])
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var file: String = files[rng.randi_range(0, files.size() - 1)]
	var path := BACKGROUND_DIR + file
	if not ResourceLoader.exists(path):
		return null
	background_file = file
	return load(path) as Texture2D


## Étape affichée sous le titre (sans les points animés).
func set_status(stage: String) -> void:
	if stage.is_empty() or stage == _stage:
		return
	_stage = stage
	_refresh()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= DOT_INTERVAL:
		_elapsed = 0.0
		_dots = (_dots + 1) % 4
		_refresh()


func _refresh() -> void:
	# Points de largeur fixe (espaces insécables) : le texte ne bouge pas.
	_status.text = _stage + ".".repeat(_dots) + " ".repeat(3 - _dots)

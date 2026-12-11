class_name ShortFilm
extends CanvasLayer
## Court-métrage du menu principal : le trailer du jeu (vidéo Ogg Theora
## `trailer.ogv`, rangée hors du projet avec les autres ressources
## externes, `AssetPaths.videos_dir`), lu en plein écran sur fond noir.
## Échap (`skip_cinematic`), Entrée (`ui_accept`) ou un clic (`select`)
## l'arrêtent ; à la fin, retour au menu. La vidéo est fabriquée par
## `tools/trailer/` (voir `tools/trailer/README.md`).

## Lecture finie ou arrêtée.
signal closed

const FILE_NAME := "trailer.ogv"

var _player: VideoStreamPlayer
var _screen: Control


## Fichier (chemin absolu) de la vidéo.
static func video_path() -> String:
	return AssetPaths.videos_dir().path_join(FILE_NAME)


static func available() -> bool:
	return FileAccess.file_exists(video_path())


func _ready() -> void:
	layer = 80
	visible = false
	_screen = ColorRect.new()
	(_screen as ColorRect).color = Color.BLACK
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_screen)
	var frame := AspectRatioContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.ratio = 16.0 / 9.0
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(frame)
	_player = VideoStreamPlayer.new()
	_player.expand = true
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player.finished.connect(close)
	frame.add_child(_player)
	set_process_input(false)


func is_playing() -> bool:
	return visible


## Lance le court-métrage (rien si la vidéo manque).
func open() -> void:
	if not available():
		return
	var stream := VideoStreamTheora.new()
	stream.file = video_path()
	_player.stream = stream
	visible = true
	set_process_input(true)
	_player.play()


func close() -> void:
	if not visible:
		return
	_player.stop()
	_player.stream = null
	visible = false
	set_process_input(false)
	closed.emit()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"skip_cinematic") or event.is_action_pressed(&"ui_accept") \
			or event.is_action_pressed(&"select"):
		get_viewport().set_input_as_handled()
		close()

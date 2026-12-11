extends GutTest
## Court-métrage du menu (trailer) : bouton à gauche d'« Opérateurs »,
## désactivé sans la vidéo ; lecture arrêtée par Échap.

const FILE := "user://test_settings.cfg"

var _menu: MainMenu


func before_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	Settings.use_file(FILE)


func after_each() -> void:
	OS.unset_environment("COMMANDO_VIDEOS")
	if is_instance_valid(_menu):
		_menu.free()
	Settings.use_file(Settings.PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))


func _open_menu() -> MainMenu:
	_menu = (load(LevelCatalog.MENU_SCENE) as PackedScene).instantiate() as MainMenu
	add_child(_menu)
	return _menu


func test_button_sits_left_of_operators() -> void:
	var menu := _open_menu()
	var film := menu.get_node(^"%ShortFilm") as Button
	var operators := menu.get_node(^"%Operators") as Button
	assert_eq(film.text, "Court-métrage")
	assert_eq(film.get_parent(), operators.get_parent())
	assert_eq(film.get_index() + 1, operators.get_index())


func test_button_disabled_without_the_video() -> void:
	OS.set_environment("COMMANDO_VIDEOS", "/nonexistent/commando_videos")
	assert_false(ShortFilm.available())
	var menu := _open_menu()
	assert_true((menu.get_node(^"%ShortFilm") as Button).disabled)
	menu.short_film.open()
	assert_false(menu.short_film.is_playing(), "rien sans la vidéo")


func test_plays_and_stops_on_skip() -> void:
	if not ShortFilm.available():
		pending("vidéo du trailer absente (%s)" % ShortFilm.video_path())
		return
	var menu := _open_menu()
	menu.short_film.open()
	assert_true(menu.short_film.is_playing())
	var closed := [false]
	menu.short_film.closed.connect(func() -> void: closed[0] = true)
	var esc := InputEventAction.new()
	esc.action = &"skip_cinematic"
	esc.pressed = true
	menu.short_film._input(esc)
	assert_false(menu.short_film.is_playing())
	assert_true(closed[0])

extends GutTest
## Menu, suite (5.5) : autres cartes UFO:AI, dernière carte jouée, aperçus.

const FILE := "user://test_settings.cfg"

var _menu: MainMenu


func before_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	Settings.use_file(FILE)


func after_each() -> void:
	if is_instance_valid(_menu):
		_menu.free()
	Settings.use_file(Settings.PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))


func _open_menu() -> MainMenu:
	_menu = (load(LevelCatalog.MENU_SCENE) as PackedScene).instantiate() as MainMenu
	add_child(_menu)
	return _menu


func test_other_ufo_maps_are_offered() -> void:
	var extras := LevelCatalog.extra_levels()
	if not DirAccess.dir_exists_absolute(AssetPaths.maps_dir()):
		pending("dossier des cartes absent")
		return
	for level in extras:
		assert_eq(level["scene"], LevelCatalog.GENERIC_SCENE)
		assert_true(String(level["map"]).ends_with(".map"))
		for known in LevelCatalog.levels():
			assert_ne(level["map"], known.get("map", ""), "pas de doublon avec le catalogue")
	var menu := _open_menu()
	for level in extras:
		assert_not_null(menu.play_button(LevelCatalog.key_of(level)), "carte %s proposée" % level["map"])


func test_last_played_map_comes_first() -> void:
	var escort: Dictionary = LevelCatalog.levels()[1]
	Settings.set_last_level(LevelCatalog.key_of(escort))
	var menu := _open_menu()
	var first := menu.get_node("%Levels").get_child(0)
	assert_eq(first.get_meta(&"key"), LevelCatalog.key_of(escort), "en tête de liste")
	assert_true(menu.play_button(LevelCatalog.key_of(escort)).has_focus(), "sélectionnée")


func test_generic_level_builds_the_requested_map() -> void:
	var extras := LevelCatalog.extra_levels()
	if extras.is_empty():
		pending("aucune carte hors catalogue")
		return
	UfoMapLevel.requested_map = extras[0]["map"]
	assert_eq(LevelCatalog.title_of(LevelCatalog.GENERIC_SCENE), extras[0]["title"])
	assert_eq(LevelCatalog.key_for(LevelCatalog.GENERIC_SCENE, extras[0]["map"]), extras[0]["map"])
	assert_eq(LevelCatalog.find(extras[0]["map"])["title"], extras[0]["title"])
	UfoMapLevel.requested_map = ""


func test_preview_file_is_named_after_the_level() -> void:
	assert_eq(LevelPreview.file_for("res://scenes/levels/escort/escort.tscn"), "user://previews/escort.png")
	assert_eq(LevelPreview.file_for("dam.map"), "user://previews/dam.png")


# --- Onglets « Mission » et « Test » ---------------------------------------------

func _visible_keys(menu: MainMenu) -> Array[String]:
	var keys: Array[String] = []
	for card in menu._levels.get_children():
		if card is PanelContainer and (card as Control).visible:
			keys.append(card.get_meta(&"key"))
	return keys


func test_tabs_split_missions_and_test_maps() -> void:
	var menu := _open_menu()
	assert_eq(menu.tab, MainMenu.Tab.MISSION, "onglet Mission par défaut")
	var missions := _visible_keys(menu)
	assert_true(missions.has("res://scenes/levels/convoy/convoy.tscn"))
	assert_true(missions.has("res://scenes/levels/tutorial/tutorial.tscn"))
	assert_false(missions.has("res://scenes/levels/sandbox/sandbox.tscn"))
	assert_false(missions.has("res://scenes/levels/test_osprey/test_osprey.tscn"))
	menu.show_tab(MainMenu.Tab.TEST)
	var tests := _visible_keys(menu)
	assert_true(tests.has("res://scenes/levels/sandbox/sandbox.tscn"))
	assert_true(tests.has("res://scenes/levels/test_osprey/test_osprey.tscn"))
	assert_false(tests.has("res://scenes/levels/convoy/convoy.tscn"))
	for level in LevelCatalog.extra_levels():
		assert_true(tests.has(LevelCatalog.key_of(level)), "carte UFO:AI du dossier en Test")
	assert_eq(missions.size() + tests.size(), LevelCatalog.all_levels().size(), "chaque carte dans un onglet")


func test_test_maps_are_flagged() -> void:
	for level in LevelCatalog.levels():
		var scene: String = level["scene"]
		var name := scene.get_file().get_basename()
		if name.begins_with("test_") or name in ["sandbox", "guard_yard"]:
			assert_true(LevelCatalog.is_test(level), "%s : carte d'essai" % name)


func test_menu_opens_on_the_tab_of_the_last_map() -> void:
	Settings.set_last_level("res://scenes/levels/test_mrap/test_mrap.tscn")
	var menu := _open_menu()
	assert_eq(menu.tab, MainMenu.Tab.TEST)
	assert_eq(_visible_keys(menu)[0], "res://scenes/levels/test_mrap/test_mrap.tscn", "en tête de son onglet")


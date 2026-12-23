extends LevelTest
## Opérateurs ajoutés à l'équipe (`OperatorRoster.add_operator`) : posés sur
## la carte avec l'équipe, chacun avec son portrait et sa touche.

var _previous: OperatorRoster


func before_each() -> void:
	super.before_each()
	_previous = OperatorRoster.current()
	var roster := OperatorRoster.new()
	roster.persistent = false
	while roster.add_operator() >= 0:
		pass
	OperatorRoster.use(roster)


func after_each() -> void:
	super.after_each()
	OperatorRoster.use(_previous)


func test_added_operators_join_the_team_on_the_map() -> void:
	await load_level()
	var units: Array[Commando] = []
	for child in node("Units").get_children():
		if child is Commando:
			units.append(child as Commando)
	assert_eq(units.size(), OperatorRoster.MAX_SIZE, "sept opérateurs")
	var golf := node("Units/Golf") as Commando
	assert_not_null(golf)
	if golf == null:
		return
	assert_eq(golf.unit_index, 7)
	assert_eq(golf.display_name, "Golf")
	var map: RID = level.get_world_3d().navigation_map
	for unit in units:
		var on_map := NavigationServer3D.map_get_closest_point(map, unit.global_position)
		assert_lt(Vector2(on_map.x - unit.global_position.x, on_map.z - unit.global_position.z).length(), 0.3, "%s sur la navigation" % unit.name)
		for other in units:
			if other != unit:
				assert_gt(unit.global_position.distance_to(other.global_position), 1.0, "%s et %s écartés" % [unit.name, other.name])
	assert_eq(level.find_children("*", "UnitPortrait", true, false).size(), OperatorRoster.MAX_SIZE, "un portrait chacun")
	var key := InputEventAction.new()
	key.action = &"select_unit_7"
	key.pressed = true
	Input.parse_input_event(key)
	await frames(3)
	assert_eq(SelectionManager.selected, [golf] as Array[Commando], "touche du septième")

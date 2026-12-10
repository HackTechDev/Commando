extends GutTest
## Effectif de campagne (`CampaignRoster`) : copie de l'équipe du joueur,
## recrues, mort définitive, remplacement, réserve épuisée.


func _roster(recruits: int = 3) -> CampaignRoster:
	return CampaignRoster.start(OperatorRoster.new(), recruits, 7)


func test_start_copies_the_team_and_adds_recruits() -> void:
	var source := OperatorRoster.new()
	var roster := CampaignRoster.start(source, 3, 7)
	assert_eq(roster.members.size(), 6)
	assert_eq(roster.team, [0, 1, 2] as Array[int])
	assert_eq(roster.profile(0).callsign, "Alpha")
	assert_ne(roster.profile(0), source.operators[0], "copie : le profil du joueur n'est pas partagé")
	assert_eq(roster.profile(3).callsign, "Delta")
	assert_false(roster.profile(3).name.is_empty())
	assert_eq(roster.reserve(), [3, 4, 5] as Array[int])
	assert_true(roster.can_deploy())


func test_recruits_are_reproducible() -> void:
	assert_eq(_roster().profile(4).name, _roster().profile(4).name)


func test_death_is_permanent_and_frees_the_place() -> void:
	var roster := _roster()
	roster.record_death(1, "La Tour")
	assert_true(roster.is_dead(1))
	assert_eq(roster.members[1]["died_in"], "La Tour")
	assert_eq(roster.vacancies(), [1] as Array[int])
	assert_false(roster.can_deploy())
	assert_null(roster.mission_roster(), "pas de départ à deux")
	assert_false(roster.assign(1, 1), "un mort ne revient pas")
	assert_true(roster.assign(1, 4))
	assert_eq(roster.team, [0, 4, 2] as Array[int])
	assert_true(roster.can_deploy())
	assert_eq(roster.mission_roster().profile(2).callsign, roster.profile(4).callsign, "la recrue part à la place de Bravo")


func test_fill_vacancies_takes_the_first_reserve() -> void:
	var roster := _roster()
	roster.record_death(0, "x")
	roster.record_death(2, "x")
	roster.fill_vacancies()
	assert_eq(roster.team, [3, 1, 4] as Array[int])


func test_exhausted_when_fewer_than_three_alive() -> void:
	var roster := _roster(1)
	roster.record_death(0, "x")
	roster.fill_vacancies()
	assert_false(roster.is_exhausted())
	roster.record_death(1, "x")
	roster.fill_vacancies()
	assert_true(roster.is_exhausted())
	assert_false(roster.can_deploy())


func test_round_trip_through_a_dictionary() -> void:
	var roster := _roster()
	roster.record_death(2, "Col silencieux")
	roster.assign(2, 5)
	roster.profile(0).wound = 0.4
	var back := CampaignRoster.from_dict(JSON.parse_string(JSON.stringify(roster.to_dict())))
	assert_eq(back.members.size(), 6)
	assert_eq(back.team, [0, 1, 5] as Array[int])
	assert_true(back.is_dead(2))
	assert_eq(back.members[2]["died_in"], "Col silencieux")
	assert_eq(back.profile(5).callsign, roster.profile(5).callsign)
	assert_almost_eq(back.profile(0).wound, 0.4, 0.001, "la blessure se reporte")


func test_unreadable_data_gives_empty_places() -> void:
	var back := CampaignRoster.from_dict({"team": [9, "x"]})
	assert_eq(back.team, [-1, -1, -1] as Array[int])
	assert_true(back.is_exhausted())

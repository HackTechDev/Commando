class_name CampaignRoster
extends RefCounted
## Effectif d'une campagne (propre à un emplacement, `CampaignSave.roster`) :
## les opérateurs du joueur (trois à sept), copiés au début, et une réserve
## de recrues générées. Chaque opérateur copié a sa place en mission ; on
## en ouvre d'autres, jusqu'à sept, avec des membres de la réserve. Un
## opérateur tué l'est pour toute la campagne et sa place reste vide
## jusqu'au choix d'un remplaçant ; faute de remplaçant, l'équipe part sans
## lui, à trois au moins. Le fichier des opérateurs du joueur n'est jamais
## modifié.

## Opérateurs en mission au moins : en dessous, la campagne est perdue.
const TEAM_SIZE := OperatorRoster.SIZE
## Places en mission au plus.
const MAX_PLACES := OperatorRoster.MAX_SIZE
## Indicatifs des recrues, dans l'ordre.
const CALLSIGNS: Array[String] = ["Delta", "Echo", "Foxtrot", "Golf", "Hotel", "India", "Juliett", "Kilo", "Lima", "Mike"]
const FIRST_NAMES_MALE: Array[String] = ["Julien", "Thomas", "Yanis", "Hugo", "Antoine", "Malik", "Lucas", "Nicolas", "Bastien", "Omar"]
const FIRST_NAMES_FEMALE: Array[String] = ["Claire", "Sarah", "Léa", "Nadia", "Camille", "Manon", "Élodie", "Amina"]
const LAST_NAMES: Array[String] = ["Garnier", "Lefèvre", "Roussel", "Haddad", "Marchand", "Perrin", "Kowalski", "Diallo", "Fontaine", "Mercier", "Lambert", "Nguyen"]

## Membres : [{"profile": OperatorProfile, "dead": bool, "died_in": String,
## "died_on": String}].
var members: Array[Dictionary] = []
## Membre occupant chaque place (index dans `members`), -1 : place vide.
var team: Array[int] = []


## Effectif de départ : les opérateurs de `source` (copiés) et `recruits`
## recrues tirées de `seed`.
static func start(source: OperatorRoster, recruits: int, seed: int = 0) -> CampaignRoster:
	var roster := CampaignRoster.new()
	var places := clampi(source.operators.size(), TEAM_SIZE, MAX_PLACES)
	var used: Array[String] = []
	for i in places:
		var profile := source.operators[i].copy() if i < source.operators.size() else OperatorProfile.defaults(i)
		roster.members.append(_member(profile))
		roster.team.append(i)
		used.append(profile.callsign)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	# Indicatifs des recrues : ceux que l'équipe ne porte pas déjà.
	var next := 0
	for i in recruits:
		while next < CALLSIGNS.size() - 1 and used.has(CALLSIGNS[next]):
			next += 1
		roster.members.append(_member(recruit(next, rng)))
		next += 1
	return roster


static func _member(profile: OperatorProfile) -> Dictionary:
	return {"profile": profile, "dead": false, "died_in": "", "died_on": ""}


## Recrue numéro `index` (indicatif, nom et visage tirés de `rng`), avec
## l'équipement par défaut.
static func recruit(index: int, rng: RandomNumberGenerator) -> OperatorProfile:
	var profile := OperatorProfile.defaults(0)
	var female := rng.randf() < 0.3
	profile.body = &"female" if female else &"male"
	profile.callsign = CALLSIGNS[index % CALLSIGNS.size()]
	# Bande nominative : à la suite de celles de l'équipe (NEK-666 à 672).
	profile.name_tape = "NEK-%d" % (666 + OperatorRoster.MAX_SIZE + index)
	var firsts := FIRST_NAMES_FEMALE if female else FIRST_NAMES_MALE
	profile.name = "%s %s" % [firsts[rng.randi() % firsts.size()], LAST_NAMES[rng.randi() % LAST_NAMES.size()]]
	profile.skin = rng.randi() % GearCatalog.SKINS.size()
	var styles: Array = GearCatalog.HAIR_STYLES.keys()
	profile.hair_style = styles[rng.randi() % styles.size()]
	profile.hair_color = rng.randi() % GearCatalog.HAIR_COLORS.size()
	var beards: Array = GearCatalog.BEARDS.keys()
	profile.beard = &"none" if female else beards[rng.randi() % beards.size()]
	profile.missions = 0
	profile.successes = 0
	profile.best_grade = -1
	return profile


func profile(member: int) -> OperatorProfile:
	return members[member]["profile"]


func is_dead(member: int) -> bool:
	return members[member]["dead"]


## Membres vivants, morts (index dans `members`).
func alive() -> Array[int]:
	return _where(false)


func dead() -> Array[int]:
	return _where(true)


func _where(dead_state: bool) -> Array[int]:
	var result: Array[int] = []
	for i in members.size():
		if members[i]["dead"] == dead_state:
			result.append(i)
	return result


## Vivants qui n'ont pas de place : remplaçants possibles.
func reserve() -> Array[int]:
	var result: Array[int] = []
	for i in alive():
		if not team.has(i):
			result.append(i)
	return result


## Places vides (à partir de 0).
func vacancies() -> Array[int]:
	var result: Array[int] = []
	for place in team.size():
		if team[place] < 0:
			result.append(place)
	return result


## Le membre de la place `place` est tué pendant `mission_title` : mort
## pour la campagne, sa place se libère.
func record_death(place: int, mission_title: String) -> void:
	var member := team[place]
	if member < 0:
		return
	members[member]["dead"] = true
	members[member]["died_in"] = mission_title
	members[member]["died_on"] = Time.get_date_string_from_system()
	team[place] = -1


## Met le membre `member` (vivant, en réserve) à la place `place`.
func assign(place: int, member: int) -> bool:
	if place < 0 or place >= team.size() or not reserve().has(member):
		return false
	team[place] = member
	return true


## Vrai si l'on peut ouvrir une place de plus (`MAX_PLACES`) pour un membre
## de la réserve.
func can_add_place() -> bool:
	return team.size() < MAX_PLACES and not reserve().is_empty()


## Ouvre une place pour le membre `member` (vivant, en réserve) ; renvoie
## faux si l'équipe est complète ou s'il n'est pas en réserve.
func add_place(member: int) -> bool:
	if team.size() >= MAX_PLACES or not reserve().has(member):
		return false
	team.append(member)
	return true


## Places occupées, dans l'ordre : l'équipe de mission (opérateur 1, 2…).
func deployed_places() -> Array[int]:
	var result: Array[int] = []
	for place in team.size():
		if team[place] >= 0:
			result.append(place)
	return result


## Remplit les places vides avec les premiers de la réserve.
func fill_vacancies() -> void:
	for place in vacancies():
		var free := reserve()
		if free.is_empty():
			return
		team[place] = free[0]


## Vrai si l'équipe peut partir : trois opérateurs au moins, et pas de
## place vide qu'un membre de la réserve pourrait prendre.
func can_deploy() -> bool:
	if deployed_places().size() < TEAM_SIZE:
		return false
	return vacancies().is_empty() or reserve().is_empty()


## Vrai s'il ne reste plus assez de vivants pour partir : campagne perdue.
func is_exhausted() -> bool:
	return alive().size() < TEAM_SIZE


## Équipe de mission, à donner à `OperatorRoster.use` : les profils des
## places occupées (`deployed_places`, dans l'ordre), partagés (blessures
## et bilan de la mission se reportent dans l'effectif), ou null si
## l'équipe ne peut pas partir.
func mission_roster() -> OperatorRoster:
	if not can_deploy():
		return null
	var roster := OperatorRoster.new()
	roster.persistent = false
	roster.operators.clear()
	for place in deployed_places():
		roster.operators.append(profile(team[place]))
	return roster


func to_dict() -> Dictionary:
	var list: Array[Dictionary] = []
	for member in members:
		list.append({
			"profile": (member["profile"] as OperatorProfile).to_dict(),
			"dead": member["dead"],
			"died_in": member["died_in"],
			"died_on": member["died_on"],
		})
	return {"members": list, "team": team.duplicate()}


## Effectif relu (vide si `data` est illisible).
static func from_dict(data: Dictionary) -> CampaignRoster:
	var roster := CampaignRoster.new()
	var list: Variant = data.get("members", [])
	if list is Array:
		for i in (list as Array).size():
			var raw: Variant = list[i]
			if not raw is Dictionary:
				continue
			var entry := raw as Dictionary
			var profile_data: Variant = entry.get("profile", {})
			var member := _member(OperatorProfile.from_dict(profile_data if profile_data is Dictionary else {}, mini(i, TEAM_SIZE - 1)))
			member["dead"] = bool(entry.get("dead", false))
			member["died_in"] = str(entry.get("died_in", ""))
			member["died_on"] = str(entry.get("died_on", ""))
			roster.members.append(member)
	var places: Variant = data.get("team", [])
	var count := TEAM_SIZE
	if places is Array:
		count = clampi((places as Array).size(), TEAM_SIZE, MAX_PLACES)
	for place in count:
		var member := -1
		if places is Array and place < (places as Array).size():
			member = int(places[place])
		if member >= roster.members.size() or (member >= 0 and roster.is_dead(member)):
			member = -1
		roster.team.append(member)
	return roster

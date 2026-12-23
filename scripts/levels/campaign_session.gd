class_name CampaignSession
extends RefCounted
## Campagne en cours (ouverte depuis l'onglet « Campagnes ») : l'emplacement
## joué, partagé par la carte d'opérations, le lancement des missions et le
## retour de mission. Vide hors campagne.
##
## Une mission se lance avec l'équipe de campagne (`OperatorRoster.use`,
## équipe non enregistrée dans le fichier des opérateurs) ; elle est notée
## jouée dans l'emplacement dès le lancement. À sa fin (`end_mission`), les
## morts sont rayés de l'effectif, les blessures et le bilan suivent les
## profils, le résultat et ses effets sont enregistrés. Abandonnée (retour à
## la carte d'opérations avant la fin), elle compte comme ratée.

## Carte d'opérations de la campagne.
const OPERATIONS_SCENE := "res://scenes/ui/operations_map.tscn"

static var active: CampaignSave
## Mission en cours, et l'effectif dont les profils sont en jeu.
static var mission: CampaignMission
static var _team: CampaignRoster
## Message radio du début de la mission en cours (vigilance), ou vide.
static var note: String = ""


## Vrai si une campagne est en cours.
static func is_active() -> bool:
	return active != null


## Vrai pendant une mission de campagne pas encore terminée.
static func in_mission() -> bool:
	return active != null and mission != null


static func close() -> void:
	active = null
	mission = null
	_team = null
	note = ""
	Enemy.vigilance = 1.0
	OperatorRoster._current = null


## Lance `entry` avec l'équipe de campagne : camouflage conseillé pour la
## carte, mission notée jouée, puis la scène.
static func start_mission(tree: SceneTree, entry: CampaignMission) -> Error:
	if active == null or entry == null:
		return ERR_UNCONFIGURED
	_team = CampaignRoster.from_dict(active.roster)
	var roster := _team.mission_roster()
	if roster == null:
		return ERR_CANT_CREATE
	var info_path := MissionInfo.path_for(entry.scene)
	if ResourceLoader.exists(info_path):
		var info := load(info_path) as MissionInfo
		if info:
			for profile in roster.operators:
				profile.set_camo(StringName(info.camo))
	OperatorRoster.use(roster)
	mission = entry
	Enemy.vigilance = CampaignInfo.vigilance_for(entry, active.facts)
	note = CampaignInfo.vigilance_note(Enemy.vigilance)
	active.roster = _team.to_dict()
	var error := active.launch(entry.id)
	if error != OK:
		return error
	return tree.change_scene_to_file(entry.scene)


## Fin de la mission en cours (`success`) : morts rayés, profils (blessures,
## bilan) et résultat enregistrés. À appeler après les opérateurs, qui notent
## leur blessure sur le même signal.
static func end_mission(tree: SceneTree, success: bool) -> void:
	if not in_mission():
		return
	var title := mission.title()
	# Un mort quitte le groupe « commandos » : on parcourt la scène.
	var scene := tree.current_scene
	# Opérateur n : n-ième place occupée au départ (relevé avant les morts,
	# qui vident leur place).
	var deployed := _team.deployed_places()
	for node in scene.find_children("*", "Node3D", true, false) if scene else []:
		var unit := node as Commando
		if unit and unit.use_roster and unit.is_dead and unit.unit_index <= deployed.size():
			_team.record_death(deployed[unit.unit_index - 1], title)
	var report := MissionReport.of(tree)
	active.roster = _team.to_dict()
	active.finish(success, report.elapsed() if report else 0.0)
	mission = null
	note = ""
	Enemy.vigilance = 1.0


## Retour à la carte d'opérations ; une mission pas terminée compte comme
## ratée (abandon).
static func return_to_map(tree: SceneTree) -> void:
	if in_mission():
		end_mission(tree, false)
	OperatorRoster._current = null
	tree.paused = false
	tree.change_scene_to_file(OPERATIONS_SCENE)

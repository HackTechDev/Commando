extends GutTest
## Première campagne (« Opération Sirocco ») : sur le chemin des réussites,
## quelle que soit la voie choisie aux choix exclusifs, chaque véhicule du
## jeu sert au moins une fois (règle de `CAMPAIGN.md`). Les scènes sont lues
## comme du texte, sans être chargées.

const CAMPAIGN := "res://campaigns/sirocco.tres"
## Véhicules que l'équipe peut prendre : script, ou cellule du convertible.
const VEHICLES: Array[String] = ["convertible", "osprey", "dap", "sabre", "mrap", "hovercraft", "viper", "patrol_boat", "hexapod", "mantis", "prometheus", "sky_master"]
const SCRIPTS := {
	"sabre": "res://scripts/props/sabre.gd",
	"mrap": "res://scripts/props/mrap.gd",
	"hovercraft": "res://scripts/props/hovercraft.gd",
	"viper": "res://scripts/props/viper.gd",
	"patrol_boat": "res://scripts/props/patrol_boat.gd",
	"hexapod": "res://scripts/props/hexapod.gd",
	"mantis": "res://scripts/props/mantis.gd",
	"prometheus": "res://scripts/props/prometheus.gd",
	"sky_master": "res://scripts/props/sky_master.gd",
}
const TILTROTOR := "res://scripts/props/tiltrotor.gd"
const AIRFRAMES := ["convertible", "osprey", "dap"]


## Véhicules d'une scène : scripts des nœuds, cellule de chaque convertible.
static func vehicles_in(scene_path: String) -> Array[String]:
	var text := FileAccess.get_file_as_string(scene_path)
	var ids := {}
	for line in text.split("\n"):
		if line.begins_with("[ext_resource") and line.contains("type=\"Script\""):
			var path := line.get_slice("path=\"", 1).get_slice("\"", 0)
			var id := line.get_slice(" id=\"", 1).get_slice("\"", 0)
			ids[id] = path
	var found: Array[String] = []
	for chunk in text.split("\n["):
		var script_line := ""
		var airframe := 0
		for line in chunk.split("\n"):
			if line.begins_with("script = ExtResource(\""):
				script_line = ids.get(line.get_slice("\"", 1), "")
			elif line.begins_with("airframe = "):
				airframe = line.get_slice("= ", 1).to_int()
		var name := ""
		if script_line == TILTROTOR:
			name = AIRFRAMES[clampi(airframe, 0, AIRFRAMES.size() - 1)]
		else:
			for vehicle: String in SCRIPTS:
				if SCRIPTS[vehicle] == script_line:
					name = vehicle
		if not name.is_empty() and not found.has(name):
			found.append(name)
	return found


## Chemins des réussites : chaque mission obligatoire jouée et réussie ; une
## branche par voie d'un choix exclusif. Renvoie les listes de missions.
static func success_paths(campaign: CampaignInfo, facts: Array[StringName] = [], played: Array[CampaignMission] = []) -> Array:
	var open: Array[CampaignMission] = []
	for entry in campaign.available(facts):
		if not entry.optional:
			open.append(entry)
	if open.is_empty():
		return [played]
	# Missions qui en ferment une autre encore ouverte : une branche chacune.
	var choices: Array[CampaignMission] = []
	for entry in open:
		for other in open:
			if other != entry and other.excludes.has(entry.played_fact()):
				choices.append(entry)
				break
	if choices.is_empty():
		choices.append(open[0])
	var paths := []
	for entry in choices:
		var next: Array[StringName] = facts.duplicate()
		next.append(entry.played_fact())
		next.append_array(CampaignInfo.result_facts(entry, true))
		var path: Array[CampaignMission] = played.duplicate()
		path.append(entry)
		paths.append_array(success_paths(campaign, next, path))
	return paths


func test_scene_reading_finds_known_vehicles() -> void:
	assert_eq(vehicles_in("res://scenes/levels/beachhead/beachhead.tscn").has("dap"), true)
	assert_eq(vehicles_in("res://scenes/levels/beachhead/beachhead.tscn").has("hovercraft"), true)
	assert_eq(vehicles_in("res://scenes/levels/mantis_lz/mantis_lz.tscn").has("osprey"), true)
	assert_eq(vehicles_in("res://scenes/levels/harbor/harbor.tscn").has("patrol_boat"), true)


func test_both_routes_reach_the_final_mission() -> void:
	var campaign := load(CAMPAIGN) as CampaignInfo
	var paths := success_paths(campaign)
	assert_eq(paths.size(), 2, "le col ou la ligne de front")
	for path: Array in paths:
		var last := path[path.size() - 1] as CampaignMission
		assert_true(last.final, "chaque voie finit sur la mission finale")


func test_every_vehicle_is_used_on_every_success_route() -> void:
	var campaign := load(CAMPAIGN) as CampaignInfo
	for path: Array in success_paths(campaign):
		var used: Array[String] = []
		var names: Array[String] = []
		for entry: CampaignMission in path:
			names.append(String(entry.id))
			for vehicle in vehicles_in(entry.scene):
				if not used.has(vehicle):
					used.append(vehicle)
		for vehicle in VEHICLES:
			assert_true(used.has(vehicle), "%s absent de la voie %s" % [vehicle, ", ".join(names)])

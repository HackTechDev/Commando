class_name WetTracks
extends SnowTracks
## Traces mouillées : un opérateur qui sort de l'eau (`Water`) ruisselle
## pendant `Water.DRIP_TIME` s et laisse des empreintes sombres, sur le
## quai comme à l'intérieur. Elles sèchent en `WET_LIFETIME` s. Un garde au
## calme qui en voit de fraîches va voir, et suit la piste
## (`Enemy._look_for_tracks`), comme pour la neige.
##
## Posées par la première étendue d'eau de la carte (`ensure`).

const WET_GROUP := &"wet_tracks"
const WET_LIFETIME := 60.0
const WET_NOTICE_AGE := 40.0


## Traces mouillées de la scène en cours, ou null.
static func wet_of(tree: SceneTree) -> WetTracks:
	return tree.get_first_node_in_group(WET_GROUP) as WetTracks if tree else null


## Pose les traces mouillées de la carte de `node`, s'il n'y en a pas.
static func ensure(node: Node) -> void:
	var tree := node.get_tree()
	if tree == null or wet_of(tree) != null:
		return
	var root := tree.current_scene if tree.current_scene else node.get_parent()
	# Marque posée tout de suite : une autre étendue d'eau n'en pose pas
	# d'autres avant que celles-ci entrent dans la scène.
	if root.has_meta(WET_GROUP):
		return
	root.set_meta(WET_GROUP, true)
	var prints := WetTracks.new()
	prints.name = "WetTracks"
	root.add_child.call_deferred(prints)


func _init() -> void:
	lifetime = WET_LIFETIME
	notice_age = WET_NOTICE_AGE
	tint = Color(0.06, 0.07, 0.09)


func _group() -> StringName:
	return WET_GROUP


func _print_height(unit: Commando) -> float:
	return unit.global_position.y


## Il ruisselle encore, à pied et hors de l'eau.
func _on_snow(unit: Commando) -> bool:
	return unit.is_dripping() and not unit.airborne_in and not unit.riding

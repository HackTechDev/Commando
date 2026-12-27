class_name SeaWeather
extends Node
## Météo changeante en mer : après `change_after` s de mission, le vent
## forcit en `ramp_time` s jusqu'au coup de vent, qui dure `storm_time` s
## avant de retomber d'autant (0 : il ne retombe pas). Une minute avant, la
## météo est annoncée à la radio.
##
## Avec le vent (`wind`, de 0 à 1) : la houle de toutes les nappes d'eau
## grossit (de leur `swell` jusqu'à `storm_swell`, à l'écran seulement) ;
## la vedette et l'aéroglisseur ralentissent (`speed_factor`) ; au-delà de
## `GROUNDED_WIND`, le convertible ne peut plus décoller (`flight_problem`).

const GROUP := &"sea_weather"
const ANNOUNCE_AHEAD := 60.0
## Vitesse des bateaux qui reste au plus fort du vent.
const STORM_SPEED := 0.6
## Vent au-delà duquel le convertible reste au sol.
const GROUNDED_WIND := 0.7

@export var change_after: float = 480.0
@export var ramp_time: float = 60.0
@export var storm_time: float = 240.0
@export_range(0.0, 1.0, 0.01, "suffix:m") var storm_swell: float = 0.4

var wind: float = 0.0
var _elapsed: float = 0.0
var _announced: bool = false
var _calm_told: bool = false
var _base_swell: Dictionary = {}
var _grounded: bool = false


static func of(tree: SceneTree) -> SeaWeather:
	return tree.get_first_node_in_group(GROUP) as SeaWeather


## Part de la vitesse des bateaux qui reste avec le vent du moment.
static func speed_factor(tree: SceneTree) -> float:
	var weather := of(tree)
	return lerpf(1.0, STORM_SPEED, weather.wind) if weather else 1.0


## Raison pour laquelle un appareil ne peut pas décoller (vide : il peut).
static func flight_problem(tree: SceneTree) -> String:
	var weather := of(tree)
	return "vent trop fort" if weather and weather.wind >= GROUNDED_WIND else ""


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(QuickSave.GROUP)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if not _announced and _elapsed >= change_after - ANNOUNCE_AHEAD:
		_announced = true
		EventBus.radio_message.emit("Météo : le vent forcit d'ici une minute. Houle forte, bateaux ralentis, le convertible restera cloué au sol au plus fort du coup de vent.")
	var target := _wind_at(_elapsed)
	if not is_equal_approx(target, wind):
		_set_wind(target)


## Vent à `t` s de mission.
func _wind_at(t: float) -> float:
	var ramp := maxf(ramp_time, 0.1)
	if t < change_after:
		return 0.0
	if t < change_after + ramp:
		return (t - change_after) / ramp
	if storm_time <= 0.0 or t < change_after + ramp + storm_time:
		return 1.0
	return clampf(1.0 - (t - change_after - ramp - storm_time) / ramp, 0.0, 1.0)


func _set_wind(value: float) -> void:
	wind = value
	for node in get_tree().get_nodes_in_group(Water.GROUP):
		var water := node as Water
		var surface := water.get_node_or_null(^"Surface") as MeshInstance3D if water else null
		var material := surface.material_override as ShaderMaterial if surface else null
		if material == null:
			continue
		if not _base_swell.has(water):
			_base_swell[water] = water.swell
		var base: float = _base_swell[water]
		var live := lerpf(base, maxf(storm_swell, base), wind)
		material.set_shader_parameter(&"swell", live)
		# La surface monte d'autant, comme à la construction : le creux des
		# vagues reste au-dessus du fond.
		surface.position.y = Water.SURFACE + live
	var grounded := wind >= GROUNDED_WIND
	if grounded != _grounded:
		_grounded = grounded
		if grounded:
			EventBus.radio_message.emit("Météo : coup de vent. Le convertible ne peut plus décoller.")
	if wind <= 0.0 and _elapsed > change_after and not _calm_told:
		_calm_told = true
		EventBus.radio_message.emit("Météo : le vent est retombé.")


func save_state() -> Dictionary:
	return {"elapsed": _elapsed, "announced": _announced, "calm": _calm_told}


func load_state(data: Dictionary) -> void:
	_elapsed = data.get("elapsed", 0.0)
	_announced = data.get("announced", false)
	_calm_told = data.get("calm", false)
	_grounded = _wind_at(_elapsed) >= GROUNDED_WIND
	_set_wind(_wind_at(_elapsed))

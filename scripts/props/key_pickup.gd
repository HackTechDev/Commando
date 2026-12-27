@tool
class_name KeyPickup
extends Node3D
## Clé à ramasser : posée sur la carte, ou laissée par le garde qui la
## portait (`Enemy.key_id`), abattu ou assommé. Un opérateur à pied qui
## passe dessus (à 0,9 m) la prend : les portes de même `key_id`
## (`Door.key_id`) se déverrouillent. Un repère doré au sol aide à la
## retrouver.

const GROUP := &"key_pickups"
const PICKUP_RADIUS := 0.9
const PICKUP_HEIGHT := 0.8
const CHECK_INTERVAL := 0.1
const COLOR := Color(1.0, 0.82, 0.2)

## Portes qu'elle ouvre (`Door.key_id`).
@export var key_id: StringName = &""
## Nom affiché (« clé de l'armurerie »).
@export var label: String = "clé"

## Garde qui la portait (il ne l'a plus une fois ramassée), ou null.
var bearer: Enemy
## Ramassée (posée sur la carte : gardé par la sauvegarde).
var taken: bool = false
var _check_left: float = 0.0


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group(GROUP)
		if bearer == null:
			add_to_group(QuickSave.GROUP)


func _ready() -> void:
	_build()


## Laisse la clé `key_id` de `enemy` au sol, près de lui.
static func drop(enemy: Enemy) -> KeyPickup:
	var parent := enemy.get_tree().current_scene
	if parent == null:
		parent = enemy.get_parent()
	var pickup := KeyPickup.new()
	pickup.bearer = enemy
	pickup.key_id = enemy.key_id
	pickup.label = enemy.key_label
	pickup.name = "Key"
	parent.add_child(pickup)
	pickup.global_position = enemy.global_position - enemy.global_basis.x * 0.6
	return pickup


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or taken:
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead or unit.riding or unit.airborne_in:
			continue
		var offset := unit.global_position - global_position
		if absf(offset.y) > PICKUP_HEIGHT or Vector2(offset.x, offset.z).length() > PICKUP_RADIUS:
			continue
		take(unit)
		return


## `unit` prend la clé : les portes qu'elle ouvre se déverrouillent.
func take(unit: Commando) -> void:
	taken = true
	visible = false
	if is_instance_valid(bearer):
		bearer.key_id = &""
	var opened := 0
	for node in get_tree().get_nodes_in_group(Door.GROUP):
		var door := node as Door
		if door and door.key_id == key_id and door.is_locked:
			door.unlock()
			opened += 1
	EventBus.radio_message.emit("%s : « J'ai la %s. »" % [unit.display_name, label])
	Sfx.play_at(&"clink", global_position, -4.0)
	if bearer:
		queue_free()


func save_state() -> Dictionary:
	return {"taken": taken}


func load_state(data: Dictionary) -> void:
	taken = data.get("taken", false)
	visible = not taken


func _build() -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = COLOR
	gold.metallic = 0.8
	gold.roughness = 0.3
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.03
	torus.outer_radius = 0.06
	ring.mesh = torus
	ring.material_override = gold
	ring.position = Vector3(-0.07, 0.03, 0.0)
	add_child(ring)
	var shank := MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = Vector3(0.16, 0.02, 0.025)
	shank.mesh = bar
	shank.material_override = gold
	shank.position = Vector3(0.05, 0.03, 0.0)
	add_child(shank)
	var mark := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.35
	disc.bottom_radius = 0.35
	disc.height = 0.01
	mark.mesh = disc
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(COLOR, 0.5)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mark.material_override = glow
	mark.position = Vector3(0, 0.01, 0)
	add_child(mark)

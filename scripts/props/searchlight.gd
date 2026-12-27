@tool
class_name Searchlight
extends Node3D
## Projecteur de surveillance sur mât : son faisceau balaie l'eau (ou le
## sol) devant lui (-Z), d'un bord à l'autre de `sweep`, en `period` s. La
## nuit, un opérateur exposé qui reste `DETECT_TIME` s dans la tache de
## lumière est repéré : l'alerte est donnée aux gardes des environs
## (`raise_alarm`) et le faisceau le suit un moment.
##
## Un nageur en plongée (`Commando.is_underwater`) lui échappe. Une balle
## dans la lanterne (tir libre) l'éteint pour de bon.

const GROUP := &"searchlights"
## Temps passé dans le faisceau avant d'être repéré (s) ; il s'oublie à la
## même vitesse hors du faisceau.
const DETECT_TIME := 0.8
## Temps pendant lequel le faisceau suit l'opérateur repéré (s).
const LOCK_TIME := 6.0
## Rayon (m) dans lequel les gardes sont alertés.
const ALERT_RADIUS := 70.0
const SPOTTED := "Repéré par le projecteur"
const BREAK_NOISE := 10.0

## Hauteur de la lanterne (m).
@export var height: float = 5.0:
	set(value):
		height = maxf(value, 1.0)
		_queue_rebuild()
## Distance du pied à la tache de lumière, rayon de la tache (m).
@export var reach: float = 20.0
@export var radius: float = 4.0
## Arc balayé (degrés, centré sur -Z) et durée d'un aller et retour (s).
@export_range(0.0, 180.0) var sweep: float = 80.0
@export var period: float = 16.0
@export var color := Color(1.0, 0.96, 0.82)
## Dénivelé (m) entre le pied du mât et la surface balayée : un projecteur
## posé sur un pont éclaire la mer en contrebas.
@export var spot_drop: float = 0.0

## Lanterne brisée par une balle.
var broken: bool = false
## Courant : coupé (plateforme privée de courant, `OilRig.cut_power`), le
## projecteur s'éteint.
var powered: bool = true
var _time: float = 0.0
var _head: Node3D
var _beam: SpotLight3D
var _spot: MeshInstance3D
var _lens: MeshInstance3D
## Temps passé dans le faisceau, par opérateur.
var _seen: Dictionary = {}
var _locked: Commando
var _lock_left: float = 0.0
var _rebuild_queued: bool = false


## Corps de la lanterne : une balle la brise.
class Lantern extends StaticBody3D:
	func take_shot(_damage: float, at: Vector3, _from: Vector3) -> void:
		(get_parent().get_parent() as Searchlight).shatter(at)


## Vrai si `unit` peut être vu à découvert : en vie, à pied, ni en plongée
## ni sous un toit.
static func exposed(unit: Commando) -> bool:
	if unit == null or unit.is_dead or unit.is_evacuated:
		return false
	# En plongée, seul celui qui laisse des bulles (sans recycleur) se voit.
	if unit.is_underwater() and not unit.leaves_bubbles():
		return false
	if unit.airborne_in or unit.riding:
		return false
	return Building.at(unit.get_tree(), unit.global_position + Vector3.UP * 0.3) == null


## Donne l'alerte : les gardes à moins de `radius` m courent vers `at`.
static func raise_alarm(tree: SceneTree, at: Vector3, radius: float = ALERT_RADIUS) -> int:
	var count := 0
	for node in tree.get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead or enemy.is_stunned():
			continue
		if enemy.global_position.distance_to(at) <= radius:
			enemy.hear_alarm(at)
			count += 1
	GameState.refresh_alert()
	return count


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP)
	add_to_group(QuickSave.GROUP)


func _ready() -> void:
	_build()
	_aim(spot_point())


func _queue_rebuild() -> void:
	if not is_node_ready() or _rebuild_queued:
		return
	_rebuild_queued = true
	_rebuild.call_deferred()


func _rebuild() -> void:
	_rebuild_queued = false
	for child in get_children():
		if child.owner == null:
			remove_child(child)
			child.queue_free()
	_build()
	_aim(spot_point())


## Allumé : la nuit, lanterne intacte.
func is_lit() -> bool:
	return not broken and powered and (Engine.is_editor_hint() or LevelRoot.is_night(self))


## Centre de la tache de lumière, au sol.
func spot_point() -> Vector3:
	if _locked != null and is_instance_valid(_locked):
		var at := _locked.global_position
		return Vector3(at.x, at.y if spot_drop > 0.0 else global_position.y, at.z)
	var angle := deg_to_rad(sweep) * 0.5 * sin(TAU * _time / maxf(period, 0.1))
	return global_position + global_basis * (Vector3.FORWARD.rotated(Vector3.UP, angle) * reach) + Vector3.DOWN * spot_drop


## Vrai si `point` est dans la tache de lumière.
func lights(point: Vector3) -> bool:
	var spot := spot_point()
	return Vector2(point.x - spot.x, point.z - spot.z).length() <= radius


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var lit := is_lit()
	_beam.visible = lit
	_spot.visible = lit
	_lens.visible = lit
	if not lit:
		_seen.clear()
		_locked = null
		return
	if _locked != null:
		_lock_left -= delta
		# Il le lâche hors de portée, en plongée ou à couvert.
		if _lock_left <= 0.0 or not is_instance_valid(_locked) or not exposed(_locked) \
				or _locked.global_position.distance_to(global_position) > reach + radius * 2.0:
			_locked = null
	else:
		_time += delta
	_aim(spot_point())
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null:
			continue
		var held: float = _seen.get(unit, 0.0)
		if exposed(unit) and lights(unit.global_position):
			held += delta
			if held >= DETECT_TIME:
				held = 0.0
				_spot_unit(unit)
		else:
			held = maxf(held - delta, 0.0)
		_seen[unit] = held


func _spot_unit(unit: Commando) -> void:
	_locked = unit
	_lock_left = LOCK_TIME
	unit.flash_message(SPOTTED)
	raise_alarm(get_tree(), unit.global_position)


## Une balle brise la lanterne.
func shatter(at: Vector3) -> void:
	if broken:
		return
	broken = true
	Sfx.play_at(&"glass", at, -2.0)
	EventBus.noise_emitted.emit(at, BREAK_NOISE, &"impact")


## Tourne la lanterne et pose la tache de lumière en `spot`.
func _aim(spot: Vector3) -> void:
	if _head == null:
		return
	var from := _head.global_position
	if from.distance_to(spot) > 0.1:
		_head.look_at(spot, Vector3.UP)
	_spot.global_position = spot + Vector3.UP * 0.12
	_beam.spot_range = from.distance_to(spot) + 3.0
	_beam.spot_angle = rad_to_deg(atan(radius / maxf(from.distance_to(spot), 1.0))) + 2.0


func _build() -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.2, 0.21, 0.22)
	steel.metallic = 0.6
	steel.roughness = 0.5
	# Mât en treillis : quatre montants, entretoises, plateforme.
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var leg := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = 0.035
		tube.bottom_radius = 0.045
		tube.height = height - 0.3
		tube.radial_segments = 8
		leg.mesh = tube
		leg.material_override = steel
		leg.position = Vector3(corner.x * 0.28, (height - 0.3) * 0.5, corner.y * 0.28)
		add_child(leg)
	var levels := int(height / 1.1)
	for level in range(1, levels + 1):
		var frame := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.62, 0.04, 0.62)
		frame.mesh = box
		frame.material_override = steel
		frame.position.y = (height - 0.3) * float(level) / levels
		add_child(frame)
	# Lanterne orientable : tambour, verre lumineux, lumière.
	_head = Node3D.new()
	_head.name = "Head"
	_head.position.y = height
	add_child(_head)
	var drum := MeshInstance3D.new()
	var can := CylinderMesh.new()
	can.top_radius = 0.26
	can.bottom_radius = 0.22
	can.height = 0.42
	drum.mesh = can
	drum.material_override = steel
	drum.rotation.x = PI / 2.0
	_head.add_child(drum)
	_lens = MeshInstance3D.new()
	_lens.name = "Lens"
	var glass := CylinderMesh.new()
	glass.top_radius = 0.23
	glass.bottom_radius = 0.23
	glass.height = 0.02
	_lens.mesh = glass
	var glow := StandardMaterial3D.new()
	glow.albedo_color = color
	glow.emission_enabled = true
	glow.emission = color
	glow.emission_energy_multiplier = 4.0
	_lens.material_override = glow
	_lens.rotation.x = PI / 2.0
	_lens.position.z = -0.22
	_head.add_child(_lens)
	_beam = SpotLight3D.new()
	_beam.name = "Beam"
	_beam.light_color = color
	_beam.light_energy = 6.0
	_beam.spot_attenuation = 0.4
	_beam.shadow_enabled = true
	_beam.position.z = -0.25
	_head.add_child(_beam)
	var lantern := Lantern.new()
	lantern.name = "Lantern"
	if not Engine.is_editor_hint():
		lantern.collision_layer = 0b10
		lantern.collision_mask = 0
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.32
	shape.shape = ball
	lantern.add_child(shape)
	_head.add_child(lantern)
	# Tache de lumière : disque clair posé au sol, visible sur l'eau.
	_spot = MeshInstance3D.new()
	_spot.name = "Spot"
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.01
	disc.radial_segments = 40
	_spot.mesh = disc
	var shine := StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.albedo_color = Color(color, 0.22)
	shine.render_priority = 1
	_spot.material_override = shine
	_spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spot.top_level = true
	add_child(_spot)


## Sauvegarde rapide (`QuickSave`).
func save_state() -> Dictionary:
	return {"broken": broken, "time": _time}


func load_state(data: Dictionary) -> void:
	broken = data.get("broken", false)
	_time = data.get("time", _time)

class_name EnemyDiver
extends Node3D
## Plongeur ennemi : il patrouille sous l'eau le long de `route` (points en
## coordonnées globales, en boucle), au recycleur (pas de bulles), lampe
## devant lui. On voit son reflet à la surface et le halo de sa lampe.
##
## Il repère, dans le cône de sa lampe (`SIGHT_ANGLE`, `reach` m), un
## nageur en surface ou un plongeur qui laisse des bulles (apnée sans
## recycleur) ; un nageur de combat au recycleur, seulement à moins de
## `CLOSE_RANGE` m. Repéré `DETECT_TIME` s : l'alerte est donnée aux gardes
## des environs (`Searchlight.raise_alarm`), puis il se tait `COOLDOWN` s.
##
## Neutralisé par un opérateur en plongée qui arrive à moins de
## `TAKEDOWN_RANGE` m hors du cône de sa lampe (par derrière ou de côté), ou
## par une explosion proche : il coule.

const SPEED := 1.1
const TURN_SPEED := 2.0
const SIGHT_ANGLE := 55.0
const CLOSE_RANGE := 4.0
const DETECT_TIME := 1.0
const COOLDOWN := 10.0
const TAKEDOWN_RANGE := 1.6
const SPOTTED := "Repéré par un plongeur !"
const SINK_TIME := 4.0

@export var route: PackedVector3Array = PackedVector3Array()
@export var reach: float = 12.0

var is_dead: bool = false
var _model: SoldierModel
var _halo: MeshInstance3D
var _target: int = 0
var _seen: Dictionary = {}
var _cooldown: float = 0.0
var _sink: float = 0.0


func _ready() -> void:
	add_to_group(QuickSave.GROUP)
	add_to_group(Explosion.VEHICLES_GROUP)
	_build()
	if route.size() > 0:
		global_position = Vector3(route[0].x, Water.SURFACE, route[0].z)
		_target = 1 % route.size()


## Direction de sa lampe (horizontale).
func facing() -> Vector3:
	return -global_basis.z


## Vrai s'il voit `unit` (dans le cône de sa lampe, assez près).
func sees(unit: Commando) -> bool:
	if is_dead or unit == null or unit.is_dead or unit.is_evacuated or unit.airborne_in or unit.riding:
		return false
	if not unit.is_swimming():
		return false
	var to := unit.global_position - global_position
	to.y = 0.0
	var range_ok := reach
	if unit.is_underwater() and not unit.leaves_bubbles():
		range_ok = CLOSE_RANGE
	if to.length() > range_ok:
		return false
	return to.length() < 0.5 or facing().angle_to(to) <= deg_to_rad(SIGHT_ANGLE)


func blast(at: Vector3, radius: float) -> void:
	if not is_dead and Vector2(at.x - global_position.x, at.z - global_position.z).length() < radius + 2.0:
		_die()


func _physics_process(delta: float) -> void:
	if is_dead:
		if _sink < SINK_TIME:
			_sink += delta
			_model.position.y = -_sink * 0.5
			if _sink >= SINK_TIME:
				visible = false
		return
	_swim(delta)
	_watch(delta)


func _swim(delta: float) -> void:
	if route.size() < 2:
		_model.move_ratio = 0.0
		return
	var goal := Vector3(route[_target].x, Water.SURFACE, route[_target].z)
	var to := goal - global_position
	to.y = 0.0
	if to.length() < 0.5:
		_target = (_target + 1) % route.size()
		return
	var wanted := atan2(-to.x, -to.z)
	rotation.y = rotate_toward(rotation.y, wanted, TURN_SPEED * delta)
	var step := minf(SPEED * delta, to.length())
	global_position += facing() * step
	_model.move_ratio = SPEED / 1.4


func _watch(delta: float) -> void:
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		# Neutralisation par un nageur de combat hors du cône de sa lampe.
		var flat := unit.global_position - global_position
		flat.y = 0.0
		if unit.is_underwater() and flat.length() <= TAKEDOWN_RANGE \
				and facing().angle_to(flat) > deg_to_rad(SIGHT_ANGLE):
			unit.flash_message("Plongeur ennemi neutralisé")
			_die()
			return
	if _cooldown > 0.0:
		_cooldown -= delta
		return
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null:
			continue
		var held: float = _seen.get(unit, 0.0)
		if sees(unit):
			held += delta
			if held >= DETECT_TIME:
				_seen.clear()
				_cooldown = COOLDOWN
				unit.flash_message(SPOTTED)
				Searchlight.raise_alarm(get_tree(), unit.global_position)
				return
		else:
			held = maxf(held - delta, 0.0)
		_seen[unit] = held


func _die() -> void:
	is_dead = true
	_seen.clear()
	_halo.visible = false
	_model.move_ratio = 0.0


func save_state() -> Dictionary:
	return {"dead": is_dead, "at": global_position, "yaw": rotation.y, "target": _target}


func load_state(data: Dictionary) -> void:
	is_dead = data.get("dead", false)
	global_position = data.get("at", global_position)
	rotation.y = data.get("yaw", rotation.y)
	_target = data.get("target", _target)
	_sink = SINK_TIME if is_dead else 0.0
	visible = not is_dead
	_halo.visible = not is_dead
	_seen.clear()


func _build() -> void:
	_model = SoldierModel.new()
	_model.name = "Model"
	var dress := OperatorProfile.new()
	dress.set_clothing(&"diver")
	_model.outfit = dress
	_model.swimming = true
	add_child(_model)
	_model.set_armed(false)
	# Reflet clair à la surface (comme un plongeur du joueur), et tache de
	# sa lampe devant lui.
	var shade := StandardMaterial3D.new()
	shade.albedo_color = Color(0.55, 0.8, 0.85, 0.3)
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.render_priority = 1
	var shadow := MeshInstance3D.new()
	shadow.name = "DiveShadow"
	shadow.mesh = _disc(0.55)
	shadow.material_override = shade
	shadow.scale = Vector3(1.0, 1.0, 1.6)
	shadow.position = Vector3(0, 0.03, 0)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.95, 0.6, 0.1)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.render_priority = 1
	_halo = MeshInstance3D.new()
	_halo.name = "Torch"
	_halo.mesh = _disc(reach * 0.3)
	_halo.material_override = glow
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.scale = Vector3(1.0, 1.0, 1.5)
	_halo.position = Vector3(0, 0.04, -reach * 0.5)
	add_child(_halo)


func _disc(radius: float) -> CylinderMesh:
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.01
	disc.radial_segments = 32
	return disc

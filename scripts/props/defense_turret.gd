@tool
class_name DefenseTurret
extends Node3D
## Tourelle de défense : mitrailleuse lourde de 12,7 sur affût pivotant,
## derrière un bouclier, dans un muret blindé en demi-cercle ouvert à
## l'arrière. Un opérateur qui se tient au poste du servant (disque rouge,
## derrière l'affût) la sert : elle cherche seule l'ennemi debout le plus
## proche dans son champ (`arc` degrés de part et d'autre de l'avant, -Z),
## pivote vers lui et tire des rafales (`MountedGun`). Elle se tait dès
## qu'il quitte le poste.
##
## Tenue par l'ennemi : un garde au poste (`crew`, de préférence
## `stationary`) la sert dès qu'il est en alerte. Elle cherche alors
## l'opérateur visible le plus proche dans son champ (portée réduite de
## nuit, moitié moins loin s'il est couché), vise `ENEMY_AIM` s et tire des
## rafales (chance de toucher selon la distance et le couvert). Il faut
## l'approcher sans être vu, abattre ou assommer le servant, ou faire
## sauter la tourelle : une charge ou une grenade tout près la détruit
## (`blast`), canon affaissé, et plus personne ne la sert.
##
## Repère : au sol, avant vers -Z.

const GROUP := &"defense_turrets"
## Muret et affût : obstacle (vue, balles), comme les murs.
const LAYER_SOLID := 0b10
## Poste du servant (repère du nœud) et distance (horizontale) pour le servir.
const STATION := Vector3(0.0, 0.0, 0.95)
const STATION_REACH := 0.8
## Hauteur de l'axe de l'arme, bouche dans son repère.
const GUN_HEIGHT := 1.45
const GUN_MUZZLE := Vector3(0.0, 0.0, -1.75)
## Mitrailleuse lourde : portée (m), dégâts, rafale, écart, bruit.
const GUN_RANGE := 90.0
const GUN_DAMAGE := 55.0
const GUN_BURST := 6
const GUN_SPREAD := 0.025
const GUN_NOISE := 85.0
## Servie par l'ennemi : portée de nuit (m), visée avant la première
## rafale (s), cadence, pause entre rafales (s), dégâts, chance de toucher
## (près, à portée max), recherche de cible (s).
const ENEMY_NIGHT_RANGE := 50.0
const ENEMY_AIM := 1.2
const ENEMY_ROUND_INTERVAL := 0.1
const ENEMY_BURST_PAUSE := 1.1
const ENEMY_DAMAGE := 40.0
const ENEMY_HIT_NEAR := 0.55
const ENEMY_HIT_FAR := 0.12
const ENEMY_SCAN := 0.3
## Distance (m) en plus du rayon d'une explosion qui détruit la tourelle.
const BLAST_MARGIN := 1.0
## Muret : rayon, hauteur, épaisseur (m).
const RING_RADIUS := 1.5
const RING_HEIGHT := 1.05
const RING_THICKNESS := 0.25

## Demi-champ de tir (degrés, de part et d'autre de l'avant).
@export_range(20.0, 180.0, 1.0) var arc: float = 120.0

var gun: MountedGun
## Servant au poste, ou null.
var gunner: Commando
## Garde au poste (tourelle tenue par l'ennemi), ou null.
var crew: Enemy
## Détruite par une explosion : plus personne ne la sert.
var is_destroyed: bool = false
## Courant (tourelle stabilisée, alimentée par sa plateforme) : coupé,
## elle ne tire plus.
var powered: bool = true
var _pivot: Node3D
var _body: StaticBody3D
var _station_mark: MeshInstance3D
var _target: Unit
var _aim_left: float = 0.0
var _rounds_left: int = 0
var _cooldown: float = 0.0
var _scan_left: float = 0.0


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group(GROUP)
		add_to_group(&"cut_content")
		add_to_group(Explosion.VEHICLES_GROUP)
		add_to_group(QuickSave.GROUP)


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		return
	gun = MountedGun.new(self, _pivot, GUN_MUZZLE)
	gun.reach = GUN_RANGE
	gun.damage = GUN_DAMAGE
	gun.burst = GUN_BURST
	gun.spread = GUN_SPREAD
	gun.noise = GUN_NOISE
	gun.excluded = func() -> Array[RID]: return [_body.get_rid()]
	gun.covers = covers


## Vrai si `point` (monde) est dans le champ de tir.
func covers(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(Vector2(local.x, local.z).angle_to(Vector2(0, -1))) <= deg_to_rad(arc)


## Opérateur vivant au poste du servant, ou null.
func gunner_at_station() -> Commando:
	var station := to_global(STATION)
	for node in get_tree().get_nodes_in_group(&"commandos"):
		var unit := node as Commando
		if unit == null or unit.is_dead:
			continue
		var offset := unit.global_position - station
		if absf(offset.y) < 1.0 and Vector2(offset.x, offset.z).length() < STATION_REACH:
			return unit
	return null


## Garde vivant, debout et libre au poste du servant, ou null.
func crew_at_station() -> Enemy:
	var station := to_global(STATION)
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead or enemy.state == Enemy.State.STUNNED or enemy.state == Enemy.State.GRABBED:
			continue
		var offset := enemy.global_position - station
		if absf(offset.y) < 1.0 and Vector2(offset.x, offset.z).length() < STATION_REACH + 0.4:
			return enemy
	return null


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or is_destroyed:
		return
	var unit := gunner_at_station()
	if unit != gunner:
		gunner = unit
		if unit:
			EventBus.radio_message.emit("%s : « À la mitrailleuse. »" % unit.display_name)
	gun.update(delta, unit != null and powered)
	if unit or not powered:
		crew = null
		_target = null
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	_scan_left -= delta
	if _scan_left <= 0.0:
		_scan_left = ENEMY_SCAN
		crew = crew_at_station()
		var seen: Unit = _visible_target() if crew and crew.state == Enemy.State.ALERT else null
		if seen != _target:
			if seen and _target == null:
				_aim_left = ENEMY_AIM
				_rounds_left = 0
				EventBus.noise_emitted.emit(global_position, 40.0, &"help")
			_target = seen
	if _target == null or not is_instance_valid(_target) or _target.is_dead:
		_target = null
		return
	var local := to_local(_target.global_position)
	_pivot.rotation.y = lerp_angle(_pivot.rotation.y, atan2(-local.x, -local.z), minf(1.0, delta * 4.0))
	_aim_left -= delta
	if _aim_left > 0.0 or _cooldown > 0.0:
		return
	if _rounds_left <= 0:
		_rounds_left = GUN_BURST
		EventBus.noise_emitted.emit(global_position, GUN_NOISE, &"gunshot")
	_rounds_left -= 1
	_cooldown = ENEMY_ROUND_INTERVAL if _rounds_left > 0 else ENEMY_BURST_PAUSE
	_fire_at(_target)


## Opérateur (ou VIP) le plus proche en vue, dans le champ et à portée.
func _visible_target() -> Unit:
	var best: Unit = null
	var best_distance := INF
	var reach := ENEMY_NIGHT_RANGE if LevelRoot.is_night(self) else GUN_RANGE
	var space := get_world_3d().direct_space_state
	var eye := to_global(Vector3.UP * GUN_HEIGHT)
	for unit in Unit.targets(get_tree()):
		var limit := reach * (0.5 if unit.posture == SoldierModel.Posture.PRONE else 1.0)
		var aim := unit.global_position + Vector3.UP * 1.0
		var distance := eye.distance_to(aim)
		if distance > limit or distance >= best_distance or not covers(aim):
			continue
		var query := PhysicsRayQueryParameters3D.create(eye, aim, 0b10, [_body.get_rid()])
		if not space.intersect_ray(query).is_empty():
			continue
		best = unit
		best_distance = distance
	return best


func _fire_at(target: Unit) -> void:
	var from := _pivot.to_global(GUN_MUZZLE)
	var aim := target.global_position + Vector3.UP * 1.0
	var distance := from.distance_to(aim)
	var chance := lerpf(ENEMY_HIT_NEAR, ENEMY_HIT_FAR, clampf(distance / GUN_RANGE, 0.0, 1.0))
	chance *= Cover.measure(get_world_3d(), from, target.global_position, target.posture, [target.get_rid()]).hit_factor()
	var scene := get_tree().current_scene as Node3D
	if scene == null:
		scene = get_parent() as Node3D
	var rng := GameRng.of(self)
	var end := aim + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 0.6), rng.randf_range(-1, 1)) * 0.9
	if rng.randf() < chance:
		end = aim
		ShotImpact.hit(scene, target, aim, from, ENEMY_DAMAGE, false)
		target.health.take_damage(ENEMY_DAMAGE)
	Tracer.spawn(scene, from, end, Color(1.0, 0.55, 0.3))
	Sfx.play_at(&"shot", from, 2.0)


## Explosion de rayon `radius` en `at` : tout près, la tourelle est
## détruite.
func blast(at: Vector3, radius: float) -> void:
	if is_destroyed or at.distance_to(to_global(Vector3.UP * 0.8)) > radius + BLAST_MARGIN:
		return
	destroy()


func destroy() -> void:
	is_destroyed = true
	gunner = null
	crew = null
	_target = null
	if gun:
		gun.reset()
	_show_wreck()


func _show_wreck() -> void:
	_pivot.rotation = Vector3(-0.45, _pivot.rotation.y, 0.25)
	if _station_mark:
		_station_mark.visible = false
	var soot := _material(Color(0.08, 0.08, 0.08), 1.0, 0.0)
	for mesh in _pivot.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_override = soot


func save_state() -> Dictionary:
	return {"destroyed": is_destroyed}


func load_state(data: Dictionary) -> void:
	if data.get("destroyed", false) and not is_destroyed:
		destroy()


# --- Modèle ---------------------------------------------------------------------

func _build() -> void:
	var armor := _material(Color(0.36, 0.39, 0.34), 0.8, 0.3)
	var metal := _material(Color(0.16, 0.17, 0.17), 0.5, 0.7)
	var olive := _material(Color(0.3, 0.32, 0.22), 0.8, 0.1)
	var red := _material(Color(0.85, 0.18, 0.12), 0.6, 0.0)
	red.emission_enabled = true
	red.emission = Color(0.85, 0.18, 0.12)
	red.emission_energy_multiplier = 0.4
	_body = StaticBody3D.new()
	_body.name = "Body"
	_body.collision_layer = LAYER_SOLID
	_body.collision_mask = 0
	add_child(_body)
	# Muret en demi-cercle devant l'affût, plaques jointives.
	var plates := 7
	for k in plates:
		var angle := lerpf(-PI * 0.5, PI * 0.5, (k + 0.5) / plates)
		var direction := Vector3(sin(angle), 0.0, -cos(angle))
		var width := RING_RADIUS * PI / plates + 0.08
		var at := direction * RING_RADIUS + Vector3.UP * RING_HEIGHT * 0.5
		var basis := Basis(Vector3.UP, -angle)
		_box(_body, Vector3(width, RING_HEIGHT, RING_THICKNESS), Transform3D(basis, at), armor, true)
	# Socle et pivot.
	_cylinder(_body, 0.22, GUN_HEIGHT - 0.2, Vector3(0, (GUN_HEIGHT - 0.2) * 0.5, 0), metal, true)
	_cylinder(_body, 0.45, 0.12, Vector3(0, 0.06, 0), metal, false)
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	_pivot.position = Vector3.UP * GUN_HEIGHT
	add_child(_pivot)
	# Boîte de culasse, canon à manchon refroidisseur, caisse de munitions,
	# poignées, bouclier.
	_box(_pivot, Vector3(0.24, 0.24, 0.9), Transform3D(Basis(), Vector3(0, 0, -0.1)), metal, false)
	var barrel := Basis(Vector3.RIGHT, PI * 0.5)
	_cylinder_at(_pivot, 0.05, 1.3, Transform3D(barrel, Vector3(0, 0.02, -1.1)), metal)
	_cylinder_at(_pivot, 0.075, 0.55, Transform3D(barrel, Vector3(0, 0.02, -0.75)), metal)
	_box(_pivot, Vector3(0.3, 0.25, 0.35), Transform3D(Basis(), Vector3(-0.28, -0.05, -0.15)), olive, false)
	_box(_pivot, Vector3(0.36, 0.06, 0.06), Transform3D(Basis(), Vector3(0, 0, 0.4)), metal, false)
	_box(_pivot, Vector3(1.1, 0.75, 0.05), Transform3D(Basis(), Vector3(0, 0.12, -0.6)), armor, false)
	# Poste du servant.
	var mark := MeshInstance3D.new()
	mark.name = "Station"
	var disc := CylinderMesh.new()
	disc.top_radius = 0.4
	disc.bottom_radius = 0.4
	disc.height = 0.02
	mark.mesh = disc
	mark.material_override = red
	mark.position = STATION + Vector3.UP * 0.02
	add_child(mark)
	_station_mark = mark


func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _box(parent: Node3D, size: Vector3, frame: Transform3D, material: Material, collide: bool) -> void:
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	mesh.mesh = cube
	mesh.material_override = material
	mesh.transform = frame
	parent.add_child(mesh)
	if collide:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.transform = frame
		_body.add_child(shape)


func _cylinder(parent: Node3D, radius: float, height: float, at: Vector3, material: Material, collide: bool) -> void:
	_cylinder_at(parent, radius, height, Transform3D(Basis(), at), material)
	if collide:
		var shape := CollisionShape3D.new()
		var cylinder := CylinderShape3D.new()
		cylinder.radius = radius
		cylinder.height = height
		shape.shape = cylinder
		shape.position = at
		_body.add_child(shape)


func _cylinder_at(parent: Node3D, radius: float, height: float, frame: Transform3D, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	mesh.mesh = cylinder
	mesh.material_override = material
	mesh.transform = frame
	parent.add_child(mesh)

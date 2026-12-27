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
## Muret : rayon, hauteur, épaisseur (m).
const RING_RADIUS := 1.5
const RING_HEIGHT := 1.05
const RING_THICKNESS := 0.25

## Demi-champ de tir (degrés, de part et d'autre de l'avant).
@export_range(20.0, 180.0, 1.0) var arc: float = 120.0

var gun: MountedGun
## Servant au poste, ou null.
var gunner: Commando
var _pivot: Node3D
var _body: StaticBody3D


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group(GROUP)
		add_to_group(&"cut_content")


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


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var unit := gunner_at_station()
	if unit != gunner:
		gunner = unit
		if unit:
			EventBus.radio_message.emit("%s : « À la mitrailleuse. »" % unit.display_name)
	gun.update(delta, unit != null)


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

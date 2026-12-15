class_name FlyoverScenery
extends Node3D
## Campagne autour d'une aire de vol, vue d'en haut seulement : parcelles,
## routes, arbres et rochers sans collision, tirés au sort (tirage fixe) hors
## de l'aire. Elle donne l'échelle et la vitesse pendant un survol.

## Demi-côté de l'aire laissée libre, et du paysage (m).
@export var clear_half: float = 100.0
@export var reach: float = 900.0
@export var trees: int = 1600
@export var seed_value: int = 7

const PLOT := 120.0
const PLOT_COLORS: Array[Color] = [Color(0.4, 0.46, 0.26), Color(0.58, 0.53, 0.31), Color(0.35, 0.42, 0.24), Color(0.5, 0.42, 0.29), Color(0.44, 0.5, 0.33)]

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = seed_value
	_build_plots()
	_build_roads()
	var crown := SphereMesh.new()
	crown.radius = 2.6
	crown.height = 6.5
	crown.radial_segments = 8
	crown.rings = 4
	_scatter(crown, Color(0.2, 0.31, 0.15), trees, 3.6, Vector2(0.6, 1.5))
	var rock := SphereMesh.new()
	rock.radius = 2.0
	rock.height = 2.4
	rock.radial_segments = 6
	rock.rings = 3
	_scatter(rock, Color(0.45, 0.43, 0.4), trees / 8, 0.5, Vector2(0.4, 1.8))


func _build_plots() -> void:
	var half := int(reach / PLOT)
	for x in range(-half, half + 1):
		for z in range(-half, half + 1):
			var at := Vector2(x, z) * PLOT
			if maxf(absf(at.x), absf(at.y)) < clear_half + PLOT * 0.5 or _rng.randf() < 0.25:
				continue
			var plane := PlaneMesh.new()
			plane.size = Vector2(PLOT - 5.0, PLOT - 5.0)
			_add(plane, PLOT_COLORS[_rng.randi() % PLOT_COLORS.size()], Vector3(at.x, -0.04, at.y))


func _build_roads() -> void:
	for line: float in [-1.5, 2.5]:
		for along_x: bool in [true, false]:
			var plane := PlaneMesh.new()
			plane.size = Vector2(reach * 2.0, 6.0) if along_x else Vector2(6.0, reach * 2.0)
			_add(plane, Color(0.3, 0.29, 0.28), Vector3(0.0, -0.02, line * PLOT) if along_x else Vector3(line * PLOT, -0.02, 0.0))


func _add(mesh: PrimitiveMesh, color: Color, at: Vector3) -> void:
	mesh.material = _material(color)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	add_child(instance)


## `count` copies de `mesh`, hors de l'aire.
func _scatter(mesh: PrimitiveMesh, color: Color, count: int, height: float, scales: Vector2) -> void:
	mesh.material = _material(color)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = count
	for i in count:
		var at := Vector2.ZERO
		while maxf(absf(at.x), absf(at.y)) < clear_half:
			at = Vector2(_rng.randf_range(-reach, reach), _rng.randf_range(-reach, reach))
		var size := _rng.randf_range(scales.x, scales.y)
		multi.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(at.x, height * size * 0.8, at.y)))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	add_child(instance)


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	return material

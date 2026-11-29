class_name Tracer
extends MeshInstance3D
## Trait lumineux éphémère matérialisant un tir.

const THICKNESS := 0.06
const DURATION := 0.18


## Crée un traceur entre deux points du monde, enfant de `parent`.
static func spawn(parent: Node, from: Vector3, to: Vector3, color: Color = Color(1.0, 0.85, 0.4)) -> void:
	var length := from.distance_to(to)
	if length < 0.01:
		return
	var box := BoxMesh.new()
	box.size = Vector3(THICKNESS, THICKNESS, length)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	var tracer := Tracer.new()
	tracer.mesh = box
	tracer.material_override = material
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(tracer)
	tracer.look_at_from_position((from + to) * 0.5, to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	var tween := tracer.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, DURATION)
	tween.tween_callback(tracer.queue_free)


## Traceur en vol : un trait de `length` mètres file de `from` à `to` à
## `speed` m/s, puis `arrived` est appelé (impact). `width` : épaisseur ;
## une couleur au-delà de 1 brille (lueur de l'environnement, la nuit).
static func fly(parent: Node, from: Vector3, to: Vector3, speed: float, color: Color, length: float, width: float, arrived: Callable) -> void:
	var distance := from.distance_to(to)
	if distance < 0.01:
		arrived.call()
		return
	var box := BoxMesh.new()
	box.size = Vector3(width, width, minf(length, distance))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = color
	var tracer := Tracer.new()
	tracer.mesh = box
	tracer.material_override = material
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(tracer)
	var dir := (to - from) / distance
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT
	var half := dir * box.size.z * 0.5
	tracer.look_at_from_position(from + half, to, up)
	var tween := tracer.create_tween()
	tween.tween_property(tracer, "global_position", to - half, distance / speed)
	tween.tween_callback(arrived)
	tween.tween_callback(tracer.queue_free)

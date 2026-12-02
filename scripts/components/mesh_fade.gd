class_name MeshFade
extends RefCounted
## Fondu d'un maillage par ses matériaux (canal alpha), à la place de
## `GeometryInstance3D.transparency`, que le rendu Compatibility (export web)
## ignore : la coque du convertible et le haut des bâtiments restaient alors
## opaques.
##
## Au premier appel, chaque surface reçoit sa propre copie du matériau (en
## surcharge de surface), pour ne pas estomper les autres maillages qui
## partagent l'original. Un matériau à shader s'estompe s'il porte une
## variante transparente de son shader (méta `FADE_SHADER_META`, uniforme
## `fade`) : on passe de l'une à l'autre.

const META := &"mesh_fade"
## Fondu demandé par le propriétaire du maillage (`apply`) et par
## l'occlusion (`occlude`) : le plus fort des deux l'emporte.
const OWNER_META := &"mesh_fade_owner"
const OCCLUSION_META := &"mesh_fade_occlusion"
## Sur un `ShaderMaterial` : la variante transparente de son shader.
const FADE_SHADER_META := &"fade_shader"


## Estompe `mesh` : 0 opaque (matériaux d'origine), 1 invisible.
static func apply(mesh: MeshInstance3D, fade: float) -> void:
	mesh.set_meta(OWNER_META, fade)
	_render(mesh)


## Estompe `mesh` parce qu'il cache un opérateur (`OcclusionFader`), sans
## défaire le fondu de son propriétaire (toit, étage coupé).
static func occlude(mesh: MeshInstance3D, fade: float) -> void:
	mesh.set_meta(OCCLUSION_META, fade)
	_render(mesh)


static func _render(mesh: MeshInstance3D) -> void:
	var fade := maxf(float(mesh.get_meta(OWNER_META, 0.0)), float(mesh.get_meta(OCCLUSION_META, 0.0)))
	var entries := _entries(mesh)
	var faded := fade > 0.001
	for entry: Dictionary in entries:
		if entry.has("shader_material"):
			var shaded := entry["shader_material"] as ShaderMaterial
			shaded.shader = entry["faded"] if faded else entry["opaque"]
			shaded.set_shader_parameter(&"fade", fade)
			continue
		var material := entry["material"] as BaseMaterial3D
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if faded else entry["transparency"]
		var color := material.albedo_color
		color.a = float(entry["alpha"]) * (1.0 - fade)
		material.albedo_color = color


## Crée les copies des matériaux de `mesh` sans rien estomper (avant qu'un
## autre ne surcharge ses surfaces, `VehicleCutaway`).
static func prepare(mesh: MeshInstance3D) -> void:
	_entries(mesh)


## Copies des matériaux de `mesh` (créées au premier appel) : matériau,
## transparence et alpha d'origine.
static func _entries(mesh: MeshInstance3D) -> Array:
	if mesh.has_meta(META):
		return mesh.get_meta(META)
	var entries: Array = []
	var override := mesh.material_override
	mesh.material_override = null
	for surface in mesh.mesh.get_surface_count():
		var source := override
		if source == null:
			source = mesh.get_surface_override_material(surface)
		if source == null:
			source = mesh.mesh.surface_get_material(surface)
		var shaded := source as ShaderMaterial
		if shaded and shaded.has_meta(FADE_SHADER_META):
			var shaded_copy := shaded.duplicate() as ShaderMaterial
			mesh.set_surface_override_material(surface, shaded_copy)
			entries.append({"shader_material": shaded_copy, "opaque": shaded.shader, "faded": shaded.get_meta(FADE_SHADER_META)})
			continue
		var base := source as BaseMaterial3D
		if base == null:
			# Matériau à shader ou absent : on laisse la surface telle quelle.
			if override:
				mesh.set_surface_override_material(surface, override)
			continue
		var copy := base.duplicate() as BaseMaterial3D
		mesh.set_surface_override_material(surface, copy)
		entries.append({"material": copy, "transparency": base.transparency, "alpha": base.albedo_color.a})
	mesh.set_meta(META, entries)
	return entries

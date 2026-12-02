class_name VehicleCutaway
extends RefCounted
## Découpe d'un véhicule autour de ses occupants (caisse du Viper, touche O).
##
## La caisse reste opaque ; seul ce qui est entre la caméra et chaque
## occupant, dans un petit rayon et au-dessus de ses pieds, disparaît en
## pointillé (comme le décor des cartes UFO:AI autour des opérateurs). Les
## ombres restent entières.
##
## `apply` remplace chaque surface par une copie à découpe de son matériau
## d'origine : un `StandardMaterial3D` devient un shader uni équivalent ; un
## `ShaderMaterial` qui porte une variante à découpe (méta `CUT_META`,
## construite avec `inject` et `FRAGMENT`) prend cette variante. `clear`
## remet les surfaces comme elles étaient.

## Sur un `ShaderMaterial` : la variante à découpe de son shader.
const CUT_META := &"cut_shader"
## Sur un maillage : jamais découpé (aménagement intérieur).
const KEEP_META := &"cut_keep"
## Occupants découpés au plus.
const MAX_HOLES := 8
## Torse d'un occupant accroupi au-dessus de ses pieds ; hauteur au-dessus
## des pieds sous laquelle rien n'est découpé (le plancher) (m).
const TORSO := 0.7
const FEET := 0.3

## Déclarations à placer après `shader_type` (`inject`).
const UNIFORMS := """
uniform vec4 cut_holes[8];
uniform int cut_count = 0;
// Rayon (à l'écran, en mètres) de la découpe pleine, puis du fondu ; marge
// devant l'occupant en deçà de laquelle rien n'est découpé.
const float CUT_RADIUS = 3.8;
const float CUT_FADE = 0.6;
const float CUT_DEPTH = 0.6;
float cut_dither(vec2 frag) {
	int x = int(mod(frag.x, 4.0));
	int y = int(mod(frag.y, 4.0));
	const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (BAYER[x + y * 4] + 0.5) / 16.0;
}
// xyz : torse de l'occupant ; w : hauteur (monde) sous laquelle on garde.
float cut_hide(vec3 view_pos, vec3 world, mat4 view) {
	float hide = 0.0;
	for (int i = 0; i < cut_count; i++) {
		vec4 op = cut_holes[i];
		if (world.y < op.w) {
			continue;
		}
		vec3 op_view = (view * vec4(op.xyz, 1.0)).xyz;
		if (view_pos.z < op_view.z + CUT_DEPTH) {
			continue;
		}
		float d = length(view_pos.xy - op_view.xy);
		hide = max(hide, 1.0 - smoothstep(CUT_RADIUS, CUT_RADIUS + CUT_FADE, d));
	}
	return hide;
}
"""
## À placer dans `fragment()`.
const FRAGMENT := "if (!IN_SHADOW_PASS && cut_hide(VERTEX, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, VIEW_MATRIX) > cut_dither(FRAGCOORD.xy)) { discard; }"

const PLAIN_CODE := """shader_type spatial;
render_mode %MODE%;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float roughness = 1.0;
uniform float metallic = 0.0;
uniform vec3 emission = vec3(0.0);
void fragment() {
	ALBEDO = albedo_color.rgb;
	ROUGHNESS = roughness;
	METALLIC = metallic;
	EMISSION = emission;
	%CUT%
	%ALPHA%
}
"""

static var _plain_shaders: Dictionary = {}

var _root: Node3D
## Surfaces remplacées : [maillage, surface, surcharge d'avant].
var _saved: Array = []
## Copies à découpe (par matériau d'origine) : on y pose les occupants.
var _copies: Dictionary = {}


func _init(root: Node3D) -> void:
	_root = root


## Ajoute les déclarations de la découpe à un code de shader spatial.
static func inject(code: String) -> String:
	return code.replace("shader_type spatial;", "shader_type spatial;\n" + UNIFORMS)


func is_active() -> bool:
	return not _saved.is_empty()


## Pose les matériaux à découpe sur tous les maillages du véhicule.
func apply() -> void:
	if is_active():
		return
	for node in _root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or mesh.material_override != null or mesh.has_meta(KEEP_META):
			continue
		# Le fondu d'occlusion fait ses copies d'abord : on les remettra.
		MeshFade.prepare(mesh)
		for surface in mesh.mesh.get_surface_count():
			var cut := _cut_copy(mesh.mesh.surface_get_material(surface))
			if cut == null:
				continue
			_saved.append([mesh, surface, mesh.get_surface_override_material(surface)])
			mesh.set_surface_override_material(surface, cut)


## Remet les matériaux d'avant.
func clear() -> void:
	for entry: Array in _saved:
		var mesh := entry[0] as MeshInstance3D
		if is_instance_valid(mesh):
			mesh.set_surface_override_material(entry[1], entry[2])
	_saved.clear()


## Occupants (pieds, `MAX_HOLES` au plus) autour desquels découper.
func set_holes(feet: Array[Vector3]) -> void:
	var holes: Array[Vector4] = []
	for at in feet.slice(0, MAX_HOLES):
		holes.append(Vector4(at.x, at.y + TORSO, at.z, at.y + FEET))
	while holes.size() < MAX_HOLES:
		holes.append(Vector4.ZERO)
	var count := mini(feet.size(), MAX_HOLES)
	for copy: ShaderMaterial in _copies.values():
		copy.set_shader_parameter(&"cut_holes", holes)
		copy.set_shader_parameter(&"cut_count", count)


func _cut_copy(source: Material) -> ShaderMaterial:
	if source == null:
		return null
	if _copies.has(source):
		return _copies[source]
	var copy: ShaderMaterial = null
	var shaded := source as ShaderMaterial
	var base := source as StandardMaterial3D
	if shaded and shaded.has_meta(CUT_META):
		copy = shaded.duplicate() as ShaderMaterial
		copy.shader = shaded.get_meta(CUT_META)
	elif base:
		var blend := base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
		copy = ShaderMaterial.new()
		copy.shader = _plain_shader(blend, base.cull_mode == BaseMaterial3D.CULL_DISABLED)
		copy.set_shader_parameter(&"albedo_color", base.albedo_color)
		copy.set_shader_parameter(&"roughness", base.roughness)
		copy.set_shader_parameter(&"metallic", base.metallic)
		var glow := Color.BLACK
		if base.emission_enabled:
			glow = base.emission.srgb_to_linear() * base.emission_energy_multiplier
		copy.set_shader_parameter(&"emission", Vector3(glow.r, glow.g, glow.b))
	if copy:
		_copies[source] = copy
	return copy


static func _plain_shader(blend: bool, double_sided: bool) -> Shader:
	var key := Vector2i(int(blend), int(double_sided))
	if _plain_shaders.has(key):
		return _plain_shaders[key]
	var mode := "blend_mix, depth_draw_never" if blend else "depth_draw_opaque"
	mode += ", cull_disabled" if double_sided else ", cull_back"
	var shader := Shader.new()
	shader.code = inject(PLAIN_CODE.replace("%MODE%", mode).replace("%CUT%", FRAGMENT) \
		.replace("%ALPHA%", "ALPHA = albedo_color.a;" if blend else ""))
	_plain_shaders[key] = shader
	return shader

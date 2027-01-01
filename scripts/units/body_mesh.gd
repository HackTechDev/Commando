class_name BodyMesh
extends RefCounted
## Volumes du corps des soldats (`SoldierModel`), sculptés par sections :
## chaque section horizontale est une super-ellipse (demi-largeur, avancée
## vers l'avant, recul vers le dos, exposant : 2 pour une ellipse, plus pour
## un contour plus carré), et les sections sont raccordées par des courbes
## douces. Des bosses (pectoraux, poitrine, fessiers, omoplates) creusent ou
## gonflent la surface devant ou dans le dos.
##
## Torse : repère du bassin (y = 0 à l'articulation des hanches, avant vers
## -z). Membres : repère de l'articulation du haut, membre pendant vers -y ;
## `x` positif vers l'extérieur du corps (mirroir selon le côté).

## Section : y, demi-largeur, avancée, recul, exposant, décalage x, décalage z.
const TORSO_MALE: Array = [
	[0.635, 0.012, 0.012, 0.012, 2.0, 0.0, 0.004],
	[0.61, 0.062, 0.05, 0.055, 2.0, 0.0, 0.004],
	[0.585, 0.106, 0.054, 0.07, 2.2, 0.0, 0.006],
	[0.55, 0.17, 0.072, 0.088, 2.7, 0.0, 0.006],
	[0.5, 0.198, 0.095, 0.106, 3.0, 0.0, 0.004],
	[0.43, 0.178, 0.112, 0.12, 2.6, 0.0, 0.0],
	[0.36, 0.168, 0.113, 0.114, 2.5, 0.0, 0.0],
	[0.28, 0.158, 0.107, 0.1, 2.4, 0.0, 0.0],
	[0.2, 0.152, 0.1, 0.086, 2.3, 0.0, 0.0],
	[0.13, 0.162, 0.097, 0.091, 2.4, 0.0, 0.0],
	[0.06, 0.172, 0.095, 0.104, 2.5, 0.0, 0.0],
	[0.0, 0.168, 0.093, 0.11, 2.4, 0.0, 0.004],
	[-0.06, 0.13, 0.075, 0.085, 2.2, 0.0, 0.006],
	[-0.095, 0.05, 0.04, 0.04, 2.0, 0.0, 0.006],
	[-0.105, 0.01, 0.01, 0.01, 2.0, 0.0, 0.006],
]
const TORSO_FEMALE: Array = [
	[0.625, 0.01, 0.01, 0.01, 2.0, 0.0, 0.004],
	[0.605, 0.054, 0.045, 0.05, 2.0, 0.0, 0.004],
	[0.58, 0.091, 0.048, 0.061, 2.2, 0.0, 0.006],
	[0.548, 0.153, 0.064, 0.078, 2.6, 0.0, 0.006],
	[0.5, 0.182, 0.086, 0.096, 2.9, 0.0, 0.004],
	[0.43, 0.158, 0.098, 0.11, 2.5, 0.0, 0.0],
	[0.36, 0.148, 0.1, 0.104, 2.4, 0.0, 0.0],
	[0.28, 0.138, 0.094, 0.092, 2.3, 0.0, 0.0],
	[0.2, 0.13, 0.086, 0.079, 2.2, 0.0, 0.0],
	[0.13, 0.155, 0.09, 0.09, 2.3, 0.0, 0.0],
	[0.06, 0.18, 0.093, 0.108, 2.4, 0.0, 0.0],
	[0.0, 0.182, 0.092, 0.116, 2.4, 0.0, 0.006],
	[-0.06, 0.142, 0.075, 0.09, 2.2, 0.0, 0.008],
	[-0.095, 0.055, 0.04, 0.042, 2.0, 0.0, 0.008],
	[-0.105, 0.01, 0.01, 0.01, 2.0, 0.0, 0.008],
]
## Bosse : x, y du centre (x en valeur absolue : symétrique), rayons en x et
## en y, hauteur (m ; négative : creux), côté (-1 devant, 1 dans le dos).
const TORSO_BUMPS_MALE: Array = [
	# Clavicules (deux bosses allongées chacune), creux dessous et entre elles.
	[0.05, 0.556, 0.035, 0.012, 0.01, -1.0],
	[0.12, 0.545, 0.045, 0.012, 0.011, -1.0],
	[0.11, 0.517, 0.045, 0.014, -0.005, -1.0],
	[0.0, 0.572, 0.016, 0.014, -0.004, -1.0],
	# Trapèzes : haut du dos, puis entre les omoplates.
	[0.06, 0.565, 0.05, 0.035, 0.009, 1.0],
	[0.0, 0.46, 0.07, 0.08, 0.005, 1.0],
	[0.072, 0.4, 0.062, 0.05, 0.011, -1.0],
	[0.0, 0.2, 0.05, 0.08, 0.004, -1.0],
	[0.085, 0.42, 0.055, 0.07, 0.009, 1.0],
	[0.0, 0.3, 0.014, 0.22, -0.006, 1.0],
	[0.068, 0.0, 0.052, 0.065, 0.017, 1.0],
]
const TORSO_BUMPS_FEMALE: Array = [
	[0.045, 0.55, 0.032, 0.011, 0.007, -1.0],
	[0.11, 0.54, 0.04, 0.011, 0.008, -1.0],
	[0.1, 0.513, 0.04, 0.013, -0.004, -1.0],
	[0.0, 0.566, 0.014, 0.013, -0.003, -1.0],
	[0.055, 0.558, 0.045, 0.032, 0.005, 1.0],
	[0.0, 0.46, 0.06, 0.075, 0.003, 1.0],
	[0.066, 0.37, 0.05, 0.05, 0.04, -1.0],
	[0.086, 0.42, 0.05, 0.065, 0.006, 1.0],
	[0.0, 0.3, 0.012, 0.22, -0.005, 1.0],
	[0.07, 0.0, 0.056, 0.068, 0.024, 1.0],
]
## Bras (pivot de l'épaule) : le haut du deltoïde rentre dans le torse.
const UPPER_ARM: Array = [
	[0.05, 0.004, 0.004, 0.004, 2.0, -0.055, 0.0],
	[0.045, 0.026, 0.03, 0.032, 2.0, -0.05, 0.0],
	[0.032, 0.042, 0.047, 0.05, 2.0, -0.036, 0.0],
	[0.005, 0.054, 0.058, 0.06, 2.0, -0.016, 0.0],
	[-0.04, 0.058, 0.06, 0.062, 2.0, -0.006, 0.0],
	[-0.09, 0.056, 0.057, 0.059, 2.0, -0.002, 0.002],
	[-0.15, 0.054, 0.058, 0.057, 2.0, 0.0, 0.0],
	[-0.22, 0.05, 0.05, 0.05, 2.0, 0.0, 0.0],
	[-0.28, 0.045, 0.045, 0.046, 2.0, 0.0, 0.0],
	[-0.31, 0.03, 0.03, 0.03, 2.0, 0.0, 0.0],
	[-0.32, 0.008, 0.008, 0.008, 2.0, 0.0, 0.0],
]
## Avant-bras (pivot du coude), jusqu'à la manchette du gant.
const FOREARM: Array = [
	[0.035, 0.008, 0.008, 0.008, 2.0, 0.0, 0.0],
	[0.025, 0.038, 0.038, 0.04, 2.0, 0.0, 0.0],
	[-0.04, 0.05, 0.048, 0.046, 2.0, 0.0, 0.0],
	[-0.11, 0.045, 0.042, 0.04, 2.0, 0.0, 0.0],
	[-0.19, 0.037, 0.034, 0.032, 2.0, 0.0, 0.0],
	[-0.245, 0.032, 0.03, 0.029, 2.0, 0.0, 0.0],
	[-0.26, 0.008, 0.008, 0.008, 2.0, 0.0, 0.0],
]
## Cuisse (pivot de la hanche) : fessier en haut, quadriceps devant.
const THIGH: Array = [
	[0.07, 0.012, 0.012, 0.012, 2.0, -0.01, 0.0],
	[0.05, 0.07, 0.065, 0.075, 2.0, -0.006, 0.0],
	[0.0, 0.094, 0.088, 0.098, 2.1, 0.0, 0.0],
	[-0.08, 0.09, 0.087, 0.088, 2.1, 0.0, -0.004],
	[-0.2, 0.08, 0.08, 0.074, 2.0, 0.0, -0.004],
	[-0.33, 0.068, 0.066, 0.06, 2.0, 0.0, 0.0],
	[-0.42, 0.06, 0.058, 0.056, 2.0, 0.0, 0.0],
	[-0.46, 0.035, 0.035, 0.035, 2.0, 0.0, 0.0],
	[-0.47, 0.008, 0.008, 0.008, 2.0, 0.0, 0.0],
]
## Jambe (pivot du genou) : mollet saillant dans le dos.
const SHIN: Array = [
	[0.05, 0.008, 0.008, 0.008, 2.0, 0.0, 0.0],
	[0.04, 0.045, 0.045, 0.045, 2.0, 0.0, 0.0],
	[-0.01, 0.06, 0.056, 0.058, 2.0, 0.0, 0.0],
	[-0.11, 0.057, 0.048, 0.07, 2.0, 0.0, 0.0],
	[-0.2, 0.05, 0.043, 0.055, 2.0, 0.0, 0.0],
	[-0.29, 0.042, 0.04, 0.043, 2.0, 0.0, 0.0],
	[-0.32, 0.01, 0.01, 0.01, 2.0, 0.0, 0.0],
]

## Reliefs des membres : angle autour du membre (degrés ; 0 devant, 90 vers
## l'extérieur, 180 derrière, -90 vers l'intérieur), y du centre (repère des
## sections), demi-largeur angulaire (degrés), rayon en y, hauteur (m ;
## négative : méplat). Reflétés d'un côté à l'autre.
const THIGH_RELIEF: Array = [
	[20.0, -0.19, 45.0, 0.11, 0.008],
	[-50.0, -0.36, 30.0, 0.045, 0.008],
	[180.0, -0.2, 50.0, 0.12, 0.005],
	[-100.0, -0.08, 35.0, 0.08, 0.004],
	[95.0, -0.26, 20.0, 0.1, -0.004],
]
const SHIN_RELIEF: Array = [
	[0.0, 0.015, 28.0, 0.028, 0.008],
	[-150.0, -0.1, 38.0, 0.06, 0.009],
	[155.0, -0.09, 30.0, 0.05, 0.004],
	[5.0, -0.16, 22.0, 0.1, -0.004],
]
const UPPER_ARM_RELIEF: Array = [
	[90.0, -0.06, 50.0, 0.05, 0.0045],
	[35.0, -0.04, 35.0, 0.045, 0.004],
	[0.0, -0.15, 40.0, 0.07, 0.007],
	[180.0, -0.12, 45.0, 0.08, 0.007],
]
const FOREARM_RELIEF: Array = [
	[60.0, -0.06, 50.0, 0.06, 0.007],
	[-60.0, -0.075, 45.0, 0.06, 0.004],
	[180.0, 0.005, 25.0, 0.02, 0.005],
]
## Dosage global des reliefs des membres.
const RELIEF_GAIN := 1.9

const SEGMENTS := 28
const STEPS := 3
## Corps à facettes : côtés et rangées à la taille des facettes de la tête
## low poly (`LowPolyHead`), ombrage plat. Faux : ancien corps lisse.
static var facets := true
## Taille visée d'une facette (m) : celle de la tête.
const FACET_SIZE := 0.036

static var _cache: Dictionary = {}


## Torse entre `bottom` et `top` (y, repère du bassin) : la partie du
## pantalon et celle de la veste.
## Torse nu de l'étoffe (sans épaisseur) : porte l'ombre des creux en
## couleur de sommet (`_shade`).
static func torso(female: bool, bottom: float, top: float, bulk: float = 1.0) -> ArrayMesh:
	var key := "torso_shaded/%s/%s/%s/%s" % [female, bottom, top, bulk] + _style()
	if not _cache.has(key):
		_cache[key] = _loft(_torso_sections(female, bulk), _torso_bumps(female, bulk), bottom, top, 0.0, Vector2(NAN, 0.0), [], false, [&"torso"])
	return _cache[key]


## Torse entre `bottom` et `top`, à déformer par un squelette : os 0 le
## buste, os 1 les hanches ; la part des hanches passe de 1 à 0 autour de
## `skin.x`, sur `skin.y` m de part et d'autre.
static func torso_skinned(female: bool, bottom: float, top: float, bulk: float, skin: Vector2) -> ArrayMesh:
	var key := "torso_skin/%s/%s/%s/%s/%s" % [female, bottom, top, bulk, skin] + _style()
	if not _cache.has(key):
		_cache[key] = _loft(_torso_sections(female, bulk), _torso_bumps(female, bulk), bottom, top, 0.0, skin, [], false, [&"torso"])
	return _cache[key]


## Cou à déformer par un squelette : tronc de cône de rayons `bottom_radius`
## (en bas) et `top_radius`, haut de `height`, centré en `center`, aplati
## d'avant en arrière (`depth`). Os : 0 la tête (le haut), 1 le milieu du
## cou, 2 le buste (le bas).
static func neck(top_radius: float, bottom_radius: float, height: float, center: Vector3, depth: float, lean: float = 0.0) -> ArrayMesh:
	var key := "neck/%s/%s/%s/%s/%s/%s" % [top_radius, bottom_radius, height, center, depth, lean] + _style()
	if _cache.has(key):
		return _cache[key]
	var tool := SurfaceTool.new()
	tool.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF if facets else 0)
	var sides := 12 if facets else 20
	var rings := 5 if facets else 9
	for i in rings:
		var t := float(i) / (rings - 1)
		var torso := 1.0 - smoothstep(0.0, 0.45, t)
		var head := smoothstep(0.55, 1.0, t)
		var radius := lerpf(bottom_radius, top_radius, t)
		var y := center.y - height * 0.5 + height * t
		for j in sides:
			var angle := TAU * j / sides
			tool.set_bones(PackedInt32Array([0, 1, 2, 0]))
			tool.set_weights(PackedFloat32Array([head, 1.0 - head - torso, torso, 0.0]))
			tool.add_vertex(Vector3(center.x + sin(angle) * radius, y, center.z + lean * (t - 0.5) + cos(angle) * radius * depth))
	for i in rings - 1:
		for j in sides:
			var a := i * sides + j
			var a1 := i * sides + (j + 1) % sides
			var b := a + sides
			var b1 := a1 + sides
			# Faces avant dans le sens horaire, vues du dehors.
			for index: int in [a, b, a1, a1, b, b1]:
				tool.add_index(index)
	if facets:
		tool.deindex()
	tool.generate_normals()
	_cache[key] = tool.commit()
	return _cache[key]


## Doigts d'une main, à déformer par un squelette. Chaque doigt :
## [base (repère de la main), direction, longueur de la phalange de base,
## longueur du bout (0 : doigt d'un seul os, le pouce), rayon à la base,
## rayon au bout]. Os : 0 la main ; puis, doigt après doigt, la phalange de
## base et le bout (un seul pour un doigt d'un seul os), dans l'ordre.
## Tube arrondi aux deux bouts ; la base se fond dans la main, chaque
## jointure entre ses deux phalanges.
static func hand(digits: Array) -> ArrayMesh:
	var key := "hand/%s" % [digits] + _style()
	if _cache.has(key):
		return _cache[key]
	var tool := SurfaceTool.new()
	tool.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF if facets else 0)
	var sides := 6 if facets else 8
	const BLEND := 0.006
	var bone := 1
	var offset := 0
	for digit: Array in digits:
		var base: Vector3 = digit[0]
		var axis: Vector3 = (digit[1] as Vector3).normalized()
		var first: float = digit[2]
		var second: float = digit[3]
		var r0: float = digit[4]
		var r1: float = digit[5]
		var length := first + second
		var side := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.RIGHT).normalized()
		var other := axis.cross(side)
		var lower := bone + 1 if second > 0.0 else bone
		# Anneaux : bout arrondi à la base (dans la paume), corps, bout arrondi.
		var rings: Array[Vector2] = []
		for k in 3:
			var a := PI * 0.5 * (1.0 - float(k) / 3.0)
			rings.append(Vector2(-r0 * sin(a), r0 * cos(a)))
		for k in 7:
			var t := float(k) / 6.0
			rings.append(Vector2(length * t, lerpf(r0, r1, t)))
		for k in range(1, 4):
			var a := PI * 0.5 * float(k) / 3.0
			rings.append(Vector2(length + r1 * sin(a), maxf(r1 * cos(a), 0.0005)))
		for ring in rings:
			var d := ring.x
			var hand_share := smoothstep(BLEND, -BLEND, d)
			var tip_share := smoothstep(first - BLEND, first + BLEND, d) if second > 0.0 else 0.0
			var weights := PackedFloat32Array([hand_share, (1.0 - hand_share) * (1.0 - tip_share), (1.0 - hand_share) * tip_share, 0.0])
			for j in sides:
				var angle := TAU * j / sides
				tool.set_bones(PackedInt32Array([0, bone, lower, 0]))
				tool.set_weights(weights)
				tool.add_vertex(base + axis * d + (side * cos(angle) + other * sin(angle)) * ring.y)
		for i in rings.size() - 1:
			for j in sides:
				var a := offset + i * sides + j
				var a1 := offset + i * sides + (j + 1) % sides
				var b := a + sides
				var b1 := a1 + sides
				for index: int in [a, b, a1, a1, b, b1]:
					tool.add_index(index)
		offset += rings.size() * sides
		bone = lower + 1
	if facets:
		tool.deindex()
	tool.generate_normals()
	_cache[key] = tool.commit()
	return _cache[key]


## Bande qui entoure le torse entre `bottom` et `top`, décollée de `grow`
## (m) : ceinturon, sangle ventrale du gilet, bas d'un blouson.
## `bulk` : corpulence (1 : moyenne ; plus : plus large et plus épais, avec
## du ventre au-delà de 1,05).
static func band(female: bool, bottom: float, top: float, grow: float, bulk: float = 1.0) -> ArrayMesh:
	var key := "torso/%s/%s/%s/%s/%s" % [female, bottom, top, grow, bulk] + _style()
	if not _cache.has(key):
		_cache[key] = _loft(_torso_sections(female, bulk), _torso_bumps(female, bulk), bottom, top, grow)
	return _cache[key]


## Sections du torse pour une corpulence : largeur et profondeur à
## l'échelle, sauf au cou.
static func _torso_sections(female: bool, bulk: float) -> Array:
	var source: Array = TORSO_FEMALE if female else TORSO_MALE
	if bulk == 1.0:
		return source
	var out: Array = []
	for row: Array in source:
		var scaled := row.duplicate()
		var k := lerpf(bulk, 1.0, smoothstep(0.56, 0.6, row[0]))
		for i in [1, 2, 3]:
			scaled[i] = row[i] * k
		out.append(scaled)
	return out


## Bosses du torse pour une corpulence : plus marquées, et un ventre.
static func _torso_bumps(female: bool, bulk: float) -> Array:
	var source: Array = TORSO_BUMPS_FEMALE if female else TORSO_BUMPS_MALE
	if bulk == 1.0:
		return source
	var out: Array = []
	for bump: Array in source:
		var scaled := bump.duplicate()
		scaled[4] = bump[4] * bulk
		out.append(scaled)
	if bulk > 1.05:
		out.append([0.0, 0.19, 0.1, 0.09, (bulk - 1.0) * 0.16, -1.0])
	return out


## Membre : `kind` parmi upper_arm, forearm, thigh, shin ; `scale` épaissit
## (ou affine) la section ; `flare` déporte le haut vers l'extérieur
## (hanches féminines) ; `side` : -1 gauche, 1 droite.
static func limb(kind: StringName, side: float, scale: float = 1.0, flare: float = 0.0) -> ArrayMesh:
	var key := "%s/%s/%s/%s" % [kind, side, scale, flare] + _style()
	if _cache.has(key):
		return _cache[key]
	var source: Array = {&"upper_arm": UPPER_ARM, &"forearm": FOREARM, &"thigh": THIGH, &"shin": SHIN}[kind]
	var sections: Array = []
	var top: float = source[0][0]
	for row: Array in source:
		var lift := clampf(1.0 - (top - row[0]) / 0.2, 0.0, 1.0)
		sections.append([row[0], row[1] * scale, row[2] * scale, row[3] * scale, row[4], (row[5] + flare * lift) * side, row[6]])
	_cache[key] = _loft(sections, [], -INF, INF)
	return _cache[key]


## Membre entier d'un seul tenant, à déformer par un squelette : cuisse et
## jambe (`&"leg"`) ou bras et avant-bras (`&"arm"`), dans le repère de
## l'articulation du haut, l'articulation du milieu (genou, coude) à
## `-joint`. Les sections des deux parties sont raccordées sous la jointure ;
## chaque sommet porte deux os (0 : partie haute, 1 : partie basse), leur
## part passant de l'un à l'autre sur `blend` m de part et d'autre de la
## jointure : le membre plie en douceur au lieu de se casser.
## `upper_length` et `lower_length` étirent les deux parties dans leur
## longueur (1 : proportions des sections).
## `tone` dose les reliefs des muscles (0 : membre lisse). Os : 0 le haut,
## 1 le bas, 2 l'os d'aide de la jointure.
static func skinned_limb(kind: StringName, side: float, joint: float, upper_scale: float, lower_scale: float, flare: float = 0.0, blend: float = 0.06, upper_length: float = 1.0, lower_length: float = 1.0, tone: float = 1.0) -> ArrayMesh:
	var key := "skin/%s/%s/%s/%s/%s/%s/%s/%s/%s/%s" % [kind, side, joint, upper_scale, lower_scale, flare, blend, upper_length, lower_length, tone] + _style()
	if _cache.has(key):
		return _cache[key]
	var upper: Array = THIGH if kind == &"leg" else UPPER_ARM
	var lower: Array = SHIN if kind == &"leg" else FOREARM
	# Haut : jusqu'au-dessus de la jointure ; bas : depuis son renflement.
	var upper_end := -0.42 if kind == &"leg" else -0.28
	var lower_start := -0.01 if kind == &"leg" else -0.04
	var sections: Array = []
	var top: float = upper[0][0]
	for row: Array in upper:
		if row[0] < upper_end - 0.0001:
			continue
		var lift := clampf(1.0 - (top - row[0]) / 0.2, 0.0, 1.0)
		var y: float = row[0] * upper_length if row[0] < 0.0 else row[0]
		sections.append([y, row[1] * upper_scale, row[2] * upper_scale, row[3] * upper_scale, row[4], (row[5] + flare * lift) * side, row[6]])
	for row: Array in lower:
		if row[0] > lower_start + 0.0001:
			continue
		var y: float = row[0] * lower_length if row[0] < 0.0 else row[0]
		sections.append([y - joint, row[1] * lower_scale, row[2] * lower_scale, row[3] * lower_scale, row[4], row[5] * side, row[6]])
	# Reliefs ramenés dans le repère du membre entier, reflétés selon le côté.
	var relief: Array = []
	for part: Array in [[THIGH_RELIEF if kind == &"leg" else UPPER_ARM_RELIEF, upper_length, upper_scale, 0.0], [SHIN_RELIEF if kind == &"leg" else FOREARM_RELIEF, lower_length, lower_scale, joint]]:
		for bump: Array in part[0]:
			var y: float = bump[1] * part[1] if bump[1] < 0.0 else bump[1]
			relief.append([deg_to_rad(bump[0]) * side, y - part[3], deg_to_rad(bump[2]), bump[3] * part[1], bump[4] * part[2] * tone * RELIEF_GAIN])
	_cache[key] = _loft(sections, [], -INF, INF, 0.0, Vector2(-joint, blend), relief, true, [kind, side, joint])
	return _cache[key]


## Part de l'os du bas (genou, coude) à la hauteur `y`, la jointure en
## `skin.x`, fondu sur `skin.y` m de part et d'autre.
static func lower_share(y: float, skin: Vector2) -> float:
	return smoothstep(skin.x + skin.y, skin.x - skin.y, y)


## Profondeur (z) du devant du torse à la hauteur `y` et à l'écart `x` de
## l'axe (même surface que `torso`).
static func torso_front(y: float, x: float, female: bool, bulk: float = 1.0) -> float:
	return _torso_depth(y, x, female, -1.0, bulk)


## Profondeur (z) du dos du torse à la hauteur `y` et à l'écart `x`.
static func torso_back(y: float, x: float, female: bool, bulk: float = 1.0) -> float:
	return _torso_depth(y, x, female, 1.0, bulk)


static func _torso_depth(y: float, x: float, female: bool, facing: float, bulk: float = 1.0) -> float:
	var section := _section_at(_torso_sections(female, bulk), y)
	var u := clampf(absf(x - section[5]) / maxf(section[1], 0.001), 0.0, 1.0)
	var c := pow(1.0 - pow(u, section[4]), 1.0 / section[4])
	var depth: float = (section[2] if facing < 0.0 else section[3]) * c
	depth += _bumps(_torso_bumps(female, bulk), x, y, facing, sqrt(c))
	return section[6] + facing * depth


## Section interpolée (Catmull-Rom) à la hauteur `y` ; les sections vont du
## haut vers le bas.
static func _section_at(sections: Array, y: float) -> Array:
	if y >= sections[0][0]:
		return sections[0]
	for i in sections.size() - 1:
		var a: Array = sections[i]
		var b: Array = sections[i + 1]
		if y < b[0]:
			continue
		var t: float = (a[0] - y) / maxf(a[0] - b[0], 0.0001)
		var before: Array = sections[maxi(i - 1, 0)]
		var after: Array = sections[mini(i + 2, sections.size() - 1)]
		var out: Array = [y]
		for k in range(1, 7):
			out.append(maxf(_catmull(before[k], a[k], b[k], after[k], t), 0.001 if k < 5 else -1.0))
		return out
	return sections[sections.size() - 1]


static func _grown(section: Array, grow: float) -> Array:
	if grow == 0.0:
		return section
	var out := section.duplicate()
	for k in [1, 2, 3]:
		out[k] = section[k] + grow
	return out


static func _catmull(p0: float, p1: float, p2: float, p3: float, t: float) -> float:
	var t2 := t * t
	return 0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t2 * t)


## Gonflement total des bosses du côté `facing` en (x, y) ; `weight` : part
## de la surface tournée vers ce côté (0 sur les flancs).
## Teinte multipliée à l'étoffe du corps au sommet d'angle `angle` (0
## devant, repère du maillage), d'écart `x` à l'axe de la section (de
## demi-largeur `half`), à la hauteur `y` : ombre des creux (aisselles,
## entrejambe, pli du coude, arrière du genou, sous le col) et salissure
## terreuse des genoux et des coudes.
static func _shade(shade: Array, angle: float, x: float, y: float, half: float) -> Color:
	var dark := 0.0
	var dirt := 0.0
	if shade[0] == &"torso":
		# Sous les bras (flancs hauts) et entrejambe (bas du bassin).
		var side := absf(x) / maxf(half, 0.001)
		dark += 0.5 * smoothstep(0.7, 1.0, side) * _bell(y, 0.43, 0.07)
		dark += 0.5 * smoothstep(-0.03, -0.1, y) * (1.0 - smoothstep(0.3, 0.9, side))
		dark += 0.3 * smoothstep(0.56, 0.62, y)
	else:
		var side: float = shade[1]
		var joint: float = -shade[2]
		var inner := _arc(angle, deg_to_rad(-90.0) * side, 0.9)
		if shade[0] == &"leg":
			dark += 0.5 * _arc(angle, PI, 0.9) * _bell(y, joint, 0.07)
			dark += 0.5 * inner * smoothstep(-0.04, 0.04, y)
			dirt += _arc(angle, 0.0, 1.1) * _bell(y, joint - 0.01, 0.09)
			# Boue en bas du pantalon, plus haut devant.
			dirt += smoothstep(joint - 0.16 + 0.05 * _arc(angle, 0.0, 1.5), joint - 0.28, y)
		else:
			dark += 0.45 * _arc(angle, 0.0, 0.8) * _bell(y, joint, 0.06)
			dark += 0.5 * inner * smoothstep(-0.08, 0.0, y)
			dirt += 0.8 * _arc(angle, PI, 0.9) * _bell(y, joint, 0.06)
	var light := 1.0 - minf(dark, 0.55)
	return Color(light, light, light).lerp(Color(light * 0.82, light * 0.68, light * 0.47), minf(dirt, 1.0))


## Cloche de Gauss centrée en `center`, de rayon `radius`.
static func _bell(value: float, center: float, radius: float) -> float:
	var d := (value - center) / radius
	return exp(-d * d)


## Proximité angulaire (1 sur `center`, nulle au-delà de `width` radians).
static func _arc(angle: float, center: float, width: float) -> float:
	return 1.0 - smoothstep(0.0, width, absf(angle_difference(angle, center)))


## Suffixe des clés du cache : le style (lisse ou à facettes).
static func _style() -> String:
	return "/facets" if facets else ""


## Côtés d'un tronçon : fixe (lisse), ou selon sa plus grande circonférence
## (à facettes), pour des facettes de la taille de celles de la tête.
static func _segments(sections: Array) -> int:
	if not facets:
		return SEGMENTS
	var most := 0.0
	for section: Array in sections:
		var half_depth: float = (section[2] + section[3]) * 0.5
		most = maxf(most, TAU * sqrt((section[1] * section[1] + half_depth * half_depth) * 0.5))
	return clampi(roundi(most / FACET_SIZE), 8, 28)


## Relief du haut du bras (repère de l'épaule) à l'angle `angle` (degrés,
## 90 vers l'extérieur) et à la hauteur `y` : pour poser l'équipement dessus.
static func upper_arm_relief(angle: float, y: float, length: float, scale: float, tone: float) -> float:
	var relief: Array = []
	for bump: Array in UPPER_ARM_RELIEF:
		var at: float = bump[1] * length if bump[1] < 0.0 else bump[1]
		relief.append([deg_to_rad(bump[0]), at, deg_to_rad(bump[2]), bump[3] * length, bump[4] * scale * tone * RELIEF_GAIN])
	return _relief(relief, deg_to_rad(angle), y)


## Relief radial d'un membre à l'angle `angle` (0 devant) et à la hauteur `y`.
static func _relief(relief: Array, angle: float, y: float) -> float:
	var total := 0.0
	for bump: Array in relief:
		var da: float = angle_difference(bump[0], angle) / bump[2]
		var dy: float = (y - bump[1]) / bump[3]
		total += bump[4] * exp(-(da * da + dy * dy))
	return total


static func _bumps(bumps: Array, x: float, y: float, facing: float, weight: float) -> float:
	var total := 0.0
	for bump: Array in bumps:
		if bump[5] != facing:
			continue
		var dx: float = (absf(x) - bump[0]) / bump[2]
		if bump[0] == 0.0:
			dx = x / bump[2]
		var dy: float = (y - bump[1]) / bump[3]
		total += bump[4] * exp(-(dx * dx + dy * dy)) * weight
	return total


## Surface fermée par les sections (les premières et dernières doivent se
## resserrer en pointe), entre `bottom` et `top`.
## `joint_bone` : un os d'aide (2) à la jointure prend la part du milieu
## (poids de Bernstein : (1 - s)², 2s(1 - s), s²), pour garder le volume.
## `shade` : [&"torso"] ou [&"leg" / &"arm", côté, jointure] ; ombre des
## creux et salissure en couleur de sommet (`_shade`).
static func _loft(sections: Array, bumps: Array, bottom: float, top: float, grow: float = 0.0, skin: Vector2 = Vector2(NAN, 0.0), relief: Array = [], joint_bone: bool = false, shade: Array = []) -> ArrayMesh:
	var heights: Array[float] = []
	var segments := _segments(sections)
	for i in sections.size() - 1:
		var a: float = sections[i][0]
		var b: float = sections[i + 1][0]
		# À facettes : rangées sur les sections (posées sur les repères du
		# corps), subdivisées au pas des facettes de la tête.
		var steps := STEPS if not facets else maxi(1, ceili(absf(a - b) / FACET_SIZE))
		for s in steps:
			heights.append(lerpf(a, b, float(s) / steps))
	heights.append(sections[sections.size() - 1][0])
	var rows: Array[float] = []
	for y in heights:
		if y <= top + 0.0001 and y >= bottom - 0.0001:
			rows.append(y)
	if top < heights[0] and (rows.is_empty() or rows[0] < top):
		rows.push_front(top)
	if bottom > heights[heights.size() - 1] and rows[rows.size() - 1] > bottom:
		rows.append(bottom)
	var tool := SurfaceTool.new()
	var skinned := not is_nan(skin.x)
	if skinned:
		tool.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF if facets else 0)
	for y in rows:
		var section := _grown(_section_at(sections, y), grow)
		if skinned:
			var share := lower_share(y, skin)
			if joint_bone:
				tool.set_bones(PackedInt32Array([0, 1, 2, 0]))
				tool.set_weights(PackedFloat32Array([(1.0 - share) * (1.0 - share), share * share, 2.0 * share * (1.0 - share), 0.0]))
			else:
				tool.set_bones(PackedInt32Array([0, 1, 0, 0]))
				tool.set_weights(PackedFloat32Array([1.0 - share, share, 0.0, 0.0]))
		var n: float = section[4]
		for j in segments:
			var angle := TAU * j / segments
			var s := sin(angle)
			var c := cos(angle)
			var x: float = section[5] + section[1] * signf(s) * pow(absf(s), 2.0 / n)
			var weight := pow(absf(c), 2.0 / n)
			var z: float
			if c >= 0.0:
				z = section[6] - section[2] * weight - _bumps(bumps, x - section[5], y, -1.0, sqrt(weight))
			else:
				z = section[6] + section[3] * weight + _bumps(bumps, x - section[5], y, 1.0, sqrt(weight))
			if not relief.is_empty():
				var push := _relief(relief, angle, y)
				x += s * push
				z -= c * push
			if not shade.is_empty():
				tool.set_color(_shade(shade, angle, x - section[5], y, section[1]))
			tool.add_vertex(Vector3(x, y, z))
	for i in rows.size() - 1:
		for j in segments:
			var a := i * segments + j
			var a1 := i * segments + (j + 1) % segments
			var b := a + segments
			var b1 := a1 + segments
			for index: int in [a, b, a1, a1, b, b1]:
				tool.add_index(index)
	# Bouchons plats aux bouts coupés (torse partagé entre deux étoffes).
	var center := rows.size() * segments
	for end: int in [0, rows.size() - 1]:
		var y: float = rows[end]
		if (end == 0 and y >= heights[0] - 0.0001) or (end > 0 and y <= heights[heights.size() - 1] + 0.0001):
			continue
		var section := _grown(_section_at(sections, y), grow)
		if not shade.is_empty():
			tool.set_color(Color.WHITE)
		tool.add_vertex(Vector3(section[5], y, section[6]))
		for j in segments:
			var a := end * segments + j
			var a1 := end * segments + (j + 1) % segments
			for index: int in ([center, a, a1] if end == 0 else [center, a1, a]):
				tool.add_index(index)
		center += 1
	if facets:
		tool.deindex()
	tool.generate_normals()
	return tool.commit()

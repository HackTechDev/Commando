@tool
class_name PrometheusPad
extends ProductionPlatform
## Aire d'atterrissage du Prometheus, en mer, surélevée sur trois étages :
## 130 × 100 m sur quinze jambes, l'aire au sommet (`PAD_Y`), assez grande
## pour le vaisseau (111 × 83 m), le nez vers l'ouest. Comme une plateforme
## de production : rampes le long du bord nord d'un niveau à l'autre,
## appontement et rampe depuis la mer au sud, passerelle au deuxième niveau
## vers un ouvrage voisin (`bridge_to`), coupe des niveaux au-dessus d'un
## opérateur.
##
## - niveau 1 (10 m) : citernes de carburant, pompes, groupe électrogène ;
## - niveau 2 (18 m) : atelier et magasin (caisses, chariots, établis),
##   poste de contrôle de l'aire ;
## - niveau 3 (26 m) : quartiers de l'équipe au sol, salle d'opérations ;
## - sommet (34 m) : aire peinte (cercle, croix, carré des jambes), feux de
##   bord, abris d'angle.
##
## Le Prometheus se pose au centre : son nœud en (0, `PAD_Y`, 0).

const PAD_HALF := Vector2(65.0, 50.0)
const PAD_LEVELS: Array[float] = [10.0, 18.0, 26.0, 34.0]
const PAD_Y := 34.0
const PAD_LEGS_X: Array[float] = [-60.0, -30.0, 0.0, 30.0, 60.0]
const PAD_LEGS_Z: Array[float] = [-40.0, 0.0, 40.0]
## Feux de bord : écart (m).
const EDGE_LIGHT_STEP := 10.0


func half() -> Vector2:
	return PAD_HALF


func heights() -> Array[float]:
	return PAD_LEVELS


func legs() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for x in PAD_LEGS_X:
		for z in PAD_LEGS_Z:
			out.append(Vector2(x, z))
	return out


## Centre de l'aire (monde), là où se pose le vaisseau.
func landing_point() -> Vector3:
	return to_global(Vector3(0.0, PAD_Y, 0.0))


func _deck_material(level: int) -> String:
	return "pad" if level == PAD_LEVELS.size() - 1 else "grating"


func _build_equipment() -> void:
	_materials["lamp_blue"] = _lamp(Color(0.3, 0.5, 1.0))
	_materials["lamp_amber"] = _lamp(Color(1.0, 0.7, 0.2))
	_build_fuel(_levels[0], PAD_LEVELS[0])
	_build_workshop(_levels[1], PAD_LEVELS[1])
	_build_quarters(_levels[2], PAD_LEVELS[2])
	_build_pad(_levels[3], PAD_Y)


func _lamp(color: Color) -> StandardMaterial3D:
	var material := _material(color, 0.4, 0.0)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 3.0
	return material


## Niveau 1 : citernes couchées sur berceaux, pompes, groupe électrogène,
## conteneurs.
func _build_fuel(node: Node3D, y: float) -> void:
	var body := _body("Fuel", LAYER_SOLID)
	for k in 4:
		var z := -24.0 + k * 9.0
		_cyl(node, "white", Vector3(-48.0, y + 2.2, z), Vector3(-36.0, y + 2.2, z), 1.9, 16)
		for x: float in [-46.0, -38.0]:
			_box(node, "steel", Vector3(x, y + 0.5, z), Vector3(0.6, 1.0, 3.0))
		_shape(body, Vector3(-42.0, y + 2.0, z), Vector3(12.0, 4.0, 4.0))
		_cyl(node, "pipe", Vector3(-36.0, y + 1.0, z), Vector3(-28.0, y + 1.0, z), 0.3, 8)
	for k in 3:
		var at := Vector3(-24.0, y, -20.0 + k * 9.0)
		_box(node, "blue", at + Vector3(0, 1.0, 0), Vector3(4.0, 2.0, 2.6))
		_shape(body, at + Vector3(0, 1.0, 0), Vector3(4.0, 2.0, 2.6))
	_box(node, "green", Vector3(30.0, y + 2.0, -18.0), Vector3(14.0, 4.0, 6.0))
	_cyl(node, "steel", Vector3(35.0, y + 4.0, -18.0), Vector3(35.0, y + 12.0, -18.0), 0.7, 12)
	_shape(body, Vector3(30.0, y + 2.0, -18.0), Vector3(14.0, 4.0, 6.0))
	for k in 4:
		var at := Vector3(20.0 + (k % 2) * 7.0, y + 1.3 + (k / 2) * 2.6, 20.0)
		_box(node, ["orange", "red", "blue", "green"][k], at, Vector3(6.0, 2.6, 2.5))
	_shape(body, Vector3(23.5, y + 2.6, 20.0), Vector3(13.0, 5.2, 2.5))


## Niveau 2 : atelier (établis, rangées de caisses, chariots) et poste de
## contrôle vitré face à la passerelle.
func _build_workshop(node: Node3D, y: float) -> void:
	var body := _body("Workshop", LAYER_SOLID)
	for row in 3:
		for k in 5:
			var at := Vector3(-44.0 + k * 6.0, y + 0.8, -20.0 + row * 10.0)
			_box(node, "orange" if (k + row) % 2 == 0 else "steel", at, Vector3(2.4, 1.6, 2.4))
			_shape(body, at, Vector3(2.4, 1.6, 2.4))
	for k in 3:
		var at := Vector3(-6.0 + k * 8.0, y, 22.0)
		_box(node, "steel", at + Vector3(0, 0.9, 0), Vector3(5.0, 0.15, 1.6))
		_box(node, "dark", at + Vector3(0, 0.45, 0), Vector3(4.6, 0.9, 1.2))
		_shape(body, at + Vector3(0, 0.5, 0), Vector3(5.0, 1.0, 1.6))
	for k in 2:
		var at := Vector3(10.0 + k * 6.0, y, -16.0)
		_box(node, "yellow", at + Vector3(0, 0.8, 0), Vector3(1.8, 1.6, 3.0))
		_box(node, "dark", at + Vector3(0, 2.0, 0.4), Vector3(1.6, 0.1, 1.8))
		_shape(body, at + Vector3(0, 0.8, 0), Vector3(1.8, 1.6, 3.0))
	var control := Vector3(44.0, y, 18.0)
	_box(node, "white", control + Vector3(0, 1.6, 0), Vector3(10.0, 3.2, 7.0))
	_box(node, "glass", control + Vector3(-5.02, 1.9, 0), Vector3(0.05, 1.4, 5.5))
	_box(node, "glass", control + Vector3(0, 1.9, -3.52), Vector3(8.0, 1.4, 0.05))
	_box(node, "dark", control + Vector3(1.0, 1.05, 3.52), Vector3(1.1, 2.1, 0.05))
	_shape(body, control + Vector3(0, 1.6, 0), Vector3(10.0, 3.2, 7.0))


## Niveau 3 : modules d'habitation en deux rangées, salle d'opérations.
func _build_quarters(node: Node3D, y: float) -> void:
	var body := _body("Quarters", LAYER_SOLID)
	for row in 2:
		for k in 5:
			var at := Vector3(-42.0 + k * 9.0, y, -12.0 + row * 14.0)
			_box(node, "white", at + Vector3(0, 1.5, 0), Vector3(7.5, 3.0, 4.0))
			for wx: float in [-2.0, 2.0]:
				_box(node, "glass", at + Vector3(wx, 1.8, 2.02 * (1.0 if row == 1 else -1.0)), Vector3(1.0, 0.8, 0.05))
			_box(node, "dark", at + Vector3(0, 1.1, 2.02 * (-1.0 if row == 1 else 1.0)), Vector3(1.0, 2.1, 0.05))
			_shape(body, at + Vector3(0, 1.5, 0), Vector3(7.5, 3.0, 4.0))
	var ops := Vector3(38.0, y, 0.0)
	_box(node, "blue", ops + Vector3(0, 1.7, 0), Vector3(14.0, 3.4, 10.0))
	_box(node, "glass", ops + Vector3(0, 2.0, -5.02), Vector3(11.0, 1.4, 0.05))
	_box(node, "dark", ops + Vector3(-7.02, 1.05, 2.0), Vector3(0.05, 2.1, 1.1))
	_shape(body, ops + Vector3(0, 1.7, 0), Vector3(14.0, 3.4, 10.0))


## Sommet : marquages, feux de bord, abris d'angle, manches à air.
func _build_pad(node: Node3D, y: float) -> void:
	var top := y + 0.012
	# Grand cercle jaune, croix blanche, carré des jambes du vaisseau.
	var segments := 48
	for k in segments:
		var a0 := TAU * k / segments
		var a1 := TAU * (k + 1) / segments
		_beam(node, "yellow", Vector3(cos(a0) * 38.0, top, sin(a0) * 38.0), Vector3(cos(a1) * 38.0, top, sin(a1) * 38.0), 0.8)
	for axis: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		_beam(node, "white", axis * -30.0 + Vector3(0, top, 0), axis * 30.0 + Vector3(0, top, 0), 0.6)
	var square := 13.0
	var corners: Array[Vector3] = [Vector3(-square, top, -square), Vector3(square, top, -square), Vector3(square, top, square), Vector3(-square, top, square)]
	for k in 4:
		_beam(node, "white", corners[k], corners[(k + 1) % 4], 0.5)
	# Flèche d'approche (nez à l'ouest) et bande périphérique.
	_beam(node, "yellow", Vector3(-44.0, top, 0.0), Vector3(-52.0, top, 0.0), 1.2)
	for side: float in [-1.0, 1.0]:
		_beam(node, "yellow", Vector3(-52.0, top, 0.0), Vector3(-47.0, top, side * 4.0), 1.0)
	var edge := _corners()
	for k in 4:
		var a := edge[k]
		var b := edge[(k + 1) % 4]
		var inset := (Vector2.ZERO - (a + b) * 0.5).normalized() * 1.2
		_beam(node, "white", Vector3(a.x + inset.x, top, a.y + inset.y), Vector3(b.x + inset.x, top, b.y + inset.y), 0.4)
		# Feux de bord : bleus, ambre aux angles.
		var count := int(a.distance_to(b) / EDGE_LIGHT_STEP)
		for n in count + 1:
			var p := a.lerp(b, float(n) / count) + inset * 0.6
			_box(node, "lamp_amber" if n == 0 else "lamp_blue", Vector3(p.x, y + 0.15, p.y), Vector3(0.4, 0.3, 0.4))
	# Abris d'angle (hors de l'emprise du vaisseau) et manches à air.
	var body := _body("PadCabins", LAYER_SOLID)
	for corner: Vector2 in [Vector2(60.0, 45.0), Vector2(-60.0, 45.0), Vector2(60.0, -45.0)]:
		var at := Vector3(corner.x, y, corner.y)
		_box(node, "white", at + Vector3(0, 1.4, 0), Vector3(4.0, 2.8, 3.0))
		_box(node, "glass", at + Vector3(0, 1.8, -1.52 * signf(corner.y)), Vector3(3.0, 0.9, 0.05))
		_shape(body, at + Vector3(0, 1.4, 0), Vector3(4.0, 2.8, 3.0))
		_beam(node, "steel", at + Vector3(2.6, 0, 0), at + Vector3(2.6, 5.0, 0), 0.12)
		_cyl(node, "orange", at + Vector3(2.6, 4.8, 0), at + Vector3(4.2, 4.6, 0.3), 0.3, 8)
	# Projecteurs sur mâts, aux quatre coins, tournés vers le centre.
	for corner: Vector2 in [Vector2(-62.0, -47.0), Vector2(62.0, -47.0), Vector2(-62.0, 47.0), Vector2(62.0, 47.0)]:
		var foot := Vector3(corner.x, y, corner.y)
		var head := foot + Vector3.UP * 9.0
		_beam(node, "steel", foot, head, 0.25)
		_box(node, "dark", head, Vector3(1.0, 0.6, 1.0))
		if not Engine.is_editor_hint():
			var flood := SpotLight3D.new()
			flood.light_color = Color(1.0, 0.95, 0.85)
			flood.light_energy = 2.0
			flood.spot_range = 70.0
			flood.spot_angle = 45.0
			flood.transform = Transform3D(Basis.looking_at(Vector3(0.0, y, 0.0) - head), head)
			node.add_child(flood)

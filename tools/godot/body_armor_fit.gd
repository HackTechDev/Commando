## Relève les cotes du buste et du bassin de l'opérateur (homme, corpulence
## 1) pour le script Blender de l'armure (`tools/blender/body_armor.py`) :
## sections du torse (demi-largeur, avant et arrière à 13 écarts) et recul
## des plaques du gilet porte-plaques, dans le repère du torse.
##
##   $G --headless --path . --script tools/godot/body_armor_fit.gd
extends SceneTree

const OUT := "res://tools/blender/body_armor_fit.json"
## Recopiés de `SoldierModel` (inaccessible en `--script` : il dépend des
## autoloads) : PLATE_FRONT, PLATE_BACK, PLATE_CUT, PLATE_CURVE.
const PLATE_FRONT := [0.135, 0.245, 0.555, 0.028]
const PLATE_BACK := [0.142, 0.22, 0.56, 0.028]
const PLATE_CUT := Vector2(0.05, 0.07)
const PLATE_CURVE := 1.6


func _init() -> void:
	var rows: Array = []
	var y := -0.1
	while y < 0.645:
		var section := BodyMesh._section_at(BodyMesh._torso_sections(false, 1.0), y)
		var half: float = section[1]
		var front: Array = []
		var back: Array = []
		for i in 13:
			var x := half * (i / 6.0 - 1.0)
			front.append(snappedf(BodyMesh.torso_front(y, x, false), 0.0001))
			back.append(snappedf(BodyMesh.torso_back(y, x, false), 0.0001))
		rows.append({"y": snappedf(y, 0.001), "half": snappedf(half, 0.0001), "front": front, "back": back})
		y += 0.02
	# Recul des plaques, calculé comme `SoldierModel._build_plate_carrier`.
	var front_z := 0.0
	var back_z := 0.0
	var pf: Array = PLATE_FRONT
	var pb: Array = PLATE_BACK
	for i in 9:
		var x := lerpf(-pf[0], pf[0], i / 8.0)
		for j in 7:
			var yf := lerpf(pf[1], pf[2] - PLATE_CUT.y, j / 6.0)
			front_z = minf(front_z, BodyMesh.torso_front(yf, x, false) - x * x * PLATE_CURVE)
			var yb := lerpf(pb[1], pb[2], j / 6.0)
			back_z = maxf(back_z, BodyMesh.torso_back(yb, x, false) + x * x * PLATE_CURVE)
	var data := {
		"rows": rows,
		"plate_front_z": snappedf(front_z - 0.004, 0.0001),
		"plate_back_z": snappedf(back_z + 0.004, 0.0001),
		"plate_curve": PLATE_CURVE,
		"head_y": 0.57,
		"leg_x": 0.11,
	}
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	print("cotes écrites : ", OUT)
	quit()

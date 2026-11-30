extends SceneTree
## Range les maillages préparés par `tools/prometheus_mesh.py`
## (`build/prometheus_mesh/<partie>.bin`) en ressources du jeu
## (`assets/models/prometheus/<partie>.res`). Usage :
##     $G --headless --path . --script tools/godot/prometheus_mesh.gd

const SOURCE := "res://build/prometheus_mesh"
const TARGET := "res://assets/models/prometheus"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TARGET))
	var parts: Array[String] = ["hull", "lift"]
	for i in 4:
		parts.append_array(["arm_%d" % i, "pod_%d" % i, "legs_%d" % i])
	for part in parts:
		var bytes := FileAccess.get_file_as_bytes("%s/%s.bin" % [SOURCE, part])
		if bytes.is_empty():
			push_error("%s.bin introuvable : lancer d'abord tools/prometheus_mesh.py" % part)
			quit(1)
			return
		var count := bytes.decode_u32(0)
		var corners := bytes.decode_u32(4)
		var at := 8
		var positions := bytes.slice(at, at + count * 12).to_float32_array()
		at += count * 12
		var normals := bytes.slice(at, at + count * 12).to_float32_array()
		at += count * 12
		var colors := bytes.slice(at, at + count * 12).to_float32_array()
		at += count * 12
		var indices := bytes.slice(at, at + corners * 4).to_int32_array()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _vectors(positions)
		arrays[Mesh.ARRAY_NORMAL] = _vectors(normals)
		var tint := PackedColorArray()
		tint.resize(count)
		for i in count:
			tint[i] = Color(colors[i * 3], colors[i * 3 + 1], colors[i * 3 + 2])
		arrays[Mesh.ARRAY_COLOR] = tint
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		var path := "%s/%s.res" % [TARGET, part]
		var error := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		print("%s : %d sommets, %d triangles -> %s (%s)" % [part, count, corners / 3, path, error_string(error)])
	quit()


func _vectors(values: PackedFloat32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(values.size() / 3)
	for i in out.size():
		out[i] = Vector3(values[i * 3], values[i * 3 + 1], values[i * 3 + 2])
	return out

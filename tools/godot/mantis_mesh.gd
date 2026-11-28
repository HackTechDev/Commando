extends SceneTree
## Range les maillages préparés par `tools/mantis_mesh.py`
## (`build/mantis_mesh/<partie>.bin`) en ressources du jeu
## (`assets/models/mantis/<partie>.res`). Usage :
##     $G --headless --path . --script tools/godot/mantis_mesh.gd

const SOURCE := "res://build/mantis_mesh"
const TARGET := "res://assets/models/mantis"
const PARTS := ["hull", "upper", "panel_left", "panel_right"]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TARGET))
	for part: String in PARTS:
		var bytes := FileAccess.get_file_as_bytes("%s/%s.bin" % [SOURCE, part])
		if bytes.is_empty():
			push_error("%s.bin introuvable : lancer d'abord tools/mantis_mesh.py" % part)
			quit(1)
			return
		var count := bytes.decode_u32(0)
		var positions := bytes.slice(4, 4 + count * 12).to_float32_array()
		var normals := bytes.slice(4 + count * 12, 4 + count * 24).to_float32_array()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _vectors(positions)
		arrays[Mesh.ARRAY_NORMAL] = _vectors(normals)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		var path := "%s/%s.res" % [TARGET, part]
		var error := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		print("%s : %d sommets -> %s (%s)" % [part, count, path, error_string(error)])
	quit()


func _vectors(values: PackedFloat32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(values.size() / 3)
	for i in out.size():
		out[i] = Vector3(values[i * 3], values[i * 3 + 1], values[i * 3 + 2])
	return out

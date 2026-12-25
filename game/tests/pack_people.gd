extends SceneTree
## Joins the pieces that people are made of into people/pieces.bin, each at two
## levels of detail. godot --headless -s tests/pack_people.gd -- folder_of_pieces

## Triangles wanted [close by, far off].
const WANT := {"arms": [2300, 260], "face": [3400, 420], "hair": [1500, 260], "bare": [1100, 220], "top": [2900, 420], "legs": [1700, 340]}
const TOPS := ["tee", "shirt", "sweat", "striped", "flannel", "denim", "wind", "polo"]


func _read(path: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	var n := f.get_32()
	var m := f.get_32()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
	a[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array()
	a[Mesh.ARRAY_COLOR] = f.get_buffer(n * 16).to_color_array()
	a[Mesh.ARRAY_BONES] = f.get_buffer(n * 16).to_int32_array()
	a[Mesh.ARRAY_WEIGHTS] = f.get_buffer(n * 16).to_float32_array()
	a[Mesh.ARRAY_INDEX] = f.get_buffer(m * 12).to_int32_array()
	return a


func _level(a: Array, want: int) -> PackedInt32Array:
	var best: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if best.size() / 3 <= want * 1.15:
		return best
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 60.0, [])
	for k in im.get_surface_lod_count(0):
		var index := im.get_surface_lod_indices(0, k)
		if absf(index.size() / 3.0 - want) < absf(best.size() / 3.0 - want):
			best = index
	return best


func _snap(v: float, step: float) -> float:
	return roundf(v / step) * step


func _initialize() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	var out := {}
	for file in DirAccess.get_files_at(from):
		var name := file.get_basename()
		if not file.ends_with(".bin") or name.begins_with("live"):
			continue
		var a := _read(from + "/" + file)
		var kind := name.get_slice("_", 0)
		if kind.length() == 1:
			var what := name.get_slice("_", 1)
			kind = what if WANT.has(what) else ("top" if what in TOPS else "legs")
		var line := name
		for level in 2:
			var index := _level(a, WANT[kind][level])
			var used := {}
			var small := PackedInt32Array()
			var order := PackedInt32Array()
			for i in index:
				if not used.has(i):
					used[i] = order.size()
					order.append(i)
				small.append(used[i])
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var uv := PackedVector2Array()
			var c := PackedColorArray()
			var b := PackedInt32Array()
			var w := PackedFloat32Array()
			for i in order:
				v.append((a[Mesh.ARRAY_VERTEX][i] as Vector3).snapped(Vector3.ONE * 0.0002))
				n.append((a[Mesh.ARRAY_NORMAL][i] as Vector3).snapped(Vector3.ONE * 0.02))
				uv.append((a[Mesh.ARRAY_TEX_UV][i] as Vector2).snapped(Vector2.ONE / 8192.0))
				var col: Color = a[Mesh.ARRAY_COLOR][i]
				c.append(Color8(roundi(col.r * 255.0), roundi(clampf(col.g, 0, 1) * 255.0), 0))
				for k in 4:
					b.append(a[Mesh.ARRAY_BONES][i * 4 + k])
					w.append(_snap(a[Mesh.ARRAY_WEIGHTS][i * 4 + k], 0.01))
			out["%s_%d" % [name, level]] = [v, n, uv, c, b, w, small]
			line += "  %d/%d" % [order.size(), small.size() / 3]
		print(line)
	var facts := {}
	for i in 10:
		facts["face%d" % i] = JSON.parse_string(FileAccess.get_file_as_string("%s/face_%d.json" % [from, i]))
	for file in DirAccess.get_files_at(from):
		if file.begins_with("hair") and file.ends_with(".json"):
			facts[file.get_basename()] = JSON.parse_string(FileAccess.get_file_as_string(from + "/" + file))
	var f := FileAccess.open_compressed("res://people/pieces.bin", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_var([out, facts])
	f.close()
	for i in 10:
		var g := FileAccess.open_compressed("res://people/live_%d.bin" % i, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		g.store_buffer(FileAccess.get_file_as_bytes("%s/live_%d.bin" % [from, i]))
	quit()

extends SceneTree
## Writes the two-wheelers out for tools/faces/v4/bikes.py. -- out
const B := preload("res://scripts/bikes4.gd")

func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	for name in ["scooter", "rugged", "enduro", "enduro_square", "bicycle"]:
		var spec := {"kind": "scooter" if name in ["scooter", "rugged"] else "big", "square": name in ["rugged", "enduro_square"], "paint": "paint", "accent": "accent"}
		write(out, name, B.bicycle() if name == "bicycle" else B.Bikes.make(spec))
		if name != "bicycle":
			write(out, "frame_" + name, B.Bikes.make(spec, false))
			for info in B.Bikes.wheels(spec):
				write(out, "spin_%d%s" % [roundi(info[2] * 1000.0), "k" if info[4] else ""], {"car_detail": B.Bikes.wheel(info)})
	quit()

func write(out: String, name: String, parts: Dictionary) -> void:
		for key in parts:
			var a: Array = (parts[key] as ArrayMesh).surface_get_arrays(0)
			var f := FileAccess.open("%s/%s.%s.raw" % [out, name, key], FileAccess.WRITE)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			f.store_32(v.size())
			f.store_buffer(v.to_byte_array())
			f.store_buffer((a[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array())
			f.store_buffer((a[Mesh.ARRAY_TEX_UV] as PackedVector2Array).to_byte_array())
			f.store_32(0 if a[Mesh.ARRAY_COLOR] == null else 1)
			if a[Mesh.ARRAY_COLOR] != null:
				f.store_buffer((a[Mesh.ARRAY_COLOR] as PackedColorArray).to_byte_array())

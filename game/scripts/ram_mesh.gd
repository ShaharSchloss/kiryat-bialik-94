extends Mesh
## A shape kept in the game's own memory, for SurfaceTool.append_from. An
## ArrayMesh lives with the graphics card, and in a browser each append reads it
## back from there and waits for the answer: thousands of times while the world
## is built.

var arrays: Array


func _init(from: Array) -> void:
	arrays = from


static var _made := {}


## A ready-made shape, without an index buffer (see Geo.plain). Even its first
## arrays come from the graphics card, so shapes of the same measures share them.
static func of(mesh: PrimitiveMesh) -> Mesh:
	var key := [mesh.get_class()]
	if mesh is CylinderMesh:
		key += [mesh.top_radius, mesh.bottom_radius, mesh.height, mesh.radial_segments, mesh.rings,
			mesh.cap_top, mesh.cap_bottom]
	elif mesh is SphereMesh:
		key += [mesh.radius, mesh.height, mesh.radial_segments, mesh.rings, mesh.is_hemisphere]
	elif mesh is BoxMesh:
		key += [mesh.size, mesh.subdivide_width, mesh.subdivide_height, mesh.subdivide_depth]
	else:
		key = [mesh]
	if not _made.has(key):
		var st := SurfaceTool.new()
		st.create_from_arrays(mesh.get_mesh_arrays())
		st.deindex()
		_made[key] = new(st.commit_to_arrays())
	return _made[key]


func _get_surface_count() -> int:
	return 1


func _surface_get_arrays(_index: int) -> Array:
	return arrays


func _surface_get_array_len(_index: int) -> int:
	return arrays[ARRAY_VERTEX].size()


func _surface_get_array_index_len(_index: int) -> int:
	return 0


func _surface_get_format(_index: int) -> int:
	return ARRAY_FORMAT_VERTEX | ARRAY_FORMAT_NORMAL | ARRAY_FORMAT_TANGENT | ARRAY_FORMAT_TEX_UV


func _surface_get_primitive_type(_index: int) -> int:
	return PRIMITIVE_TRIANGLES


func _surface_get_blend_shape_arrays(_index: int) -> Array[Array]:
	return []


func _surface_get_lods(_index: int) -> Dictionary:
	return {}


func _surface_get_material(_index: int) -> Material:
	return null


func _get_blend_shape_count() -> int:
	return 0


func _get_aabb() -> AABB:
	return AABB()

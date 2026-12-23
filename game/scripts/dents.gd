extends RefCounted
## Crumpled bodywork. A dent is {at, way, depth}: the corner that was struck, the
## direction the blow went in and how far it pushed, all in the car's own frame.

const RADIUS := 1.45
const MOST := 6  # older dents are dropped


static func add(spec: Dictionary, at: Vector3, way: Vector3, depth: float) -> void:
	var dents: Array = spec.get("dents", []).duplicate()
	dents.append({"at": at, "way": way.normalized(), "depth": clampf(depth, 0.05, 0.34)})
	while dents.size() > MOST:
		dents.pop_front()
	spec.dents = dents


## The same point always moves the same way, so that faces stay joined.
static func _moved(v: Vector3, dents: Array) -> Vector3:
	var out := v
	for dent in dents:
		var near := 1.0 - v.distance_to(dent.at) / RADIUS
		if near <= 0.0:
			continue
		var h := sin(v.x * 37.1 + v.y * 91.7 + v.z * 53.3) * 43758.5453
		var rough := h - floorf(h)
		out += (dent.way as Vector3) * (dent.depth as float) * near * (0.6 + 0.8 * rough)
		out.y -= (dent.depth as float) * near * rough * 0.45
	return out


static func apply(mesh: ArrayMesh, dents: Array) -> ArrayMesh:
	if dents.is_empty():
		return mesh
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in vertices.size():
			vertices[i] = _moved(vertices[i], dents)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out

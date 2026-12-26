extends RefCounted
## Small mesh helpers. Godot front faces wind clockwise; `tri` sorts that out
## from the normal you give it.

const RamMesh := preload("res://scripts/ram_mesh.gd")


static func tri(st: SurfaceTool, p: Array, n: Array, uv: Array) -> void:
	var order := [0, 1, 2]
	var face: Vector3 = n[0] + n[1] + n[2]
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(face) > 0.0:
		order = [0, 2, 1]
	for i in order:
		st.set_normal(n[i])
		st.set_uv(uv[i])
		st.add_vertex(p[i])


## Four corners in order around the face.
static func quad(st: SurfaceTool, p: Array, n: Array, uv: Array) -> void:
	tri(st, [p[0], p[1], p[2]], [n[0], n[1], n[2]], [uv[0], uv[1], uv[2]])
	tri(st, [p[0], p[2], p[3]], [n[0], n[2], n[3]], [uv[0], uv[2], uv[3]])


## Upright card facing `normal`, `uv` = texture rectangle.
static func card(st: SurfaceTool, centre: Vector3, right: Vector3, up: Vector3, normal: Vector3,
		uv := Rect2(0, 0, 1, 1)) -> void:
	var a := uv.position
	var b := uv.end
	quad(st, [centre - right * 0.5 + up * 0.5, centre + right * 0.5 + up * 0.5,
			centre + right * 0.5 - up * 0.5, centre - right * 0.5 - up * 0.5],
		[normal, normal, normal, normal],
		[a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])


## The shape without an index buffer, to be appended (not drawn). A SurfaceTool
## that mixes indexed and plain geometry silently drops the plain part, so
## everything goes in plain.
static func plain(mesh: PrimitiveMesh) -> Mesh:
	return RamMesh.of(mesh)


static func tool() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

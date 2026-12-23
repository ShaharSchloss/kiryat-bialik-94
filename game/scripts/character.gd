extends RefCounted
## A low-poly person as five meshes (trunk with head, two legs, two arms), all
## coloured per vertex so every student shares one material.

const Geo := preload("res://scripts/geo.gd")

static var _material: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.85
	return _material


static func _add(st: SurfaceTool, mesh: PrimitiveMesh, pos: Vector3, color: Color,
		stretch := Vector3.ONE, turn := Vector3.ZERO) -> void:
	var arrays := mesh.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var basis := Basis.from_euler(turn) * Basis.from_scale(stretch)
	var normal_basis := basis.inverse().transposed()
	for i in indices:
		st.set_color(color)
		st.set_normal((normal_basis * normals[i]).normalized())
		st.add_vertex(basis * verts[i] + pos)


static func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 9
	m.rings = 3
	return m


static func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 10
	m.rings = 6
	return m


static func _taper(bottom: float, top: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = height
	m.radial_segments = 8
	m.rings = 0
	return m


static func _node(parent: Node3D, st: SurfaceTool, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material()
	node.add_child(mi)
	parent.add_child(node)
	return node


## look: shirt, pants, skin, hair (Color), bag (Color or null), long_hair, skirt.
static func make(look: Dictionary) -> Dictionary:
	var root := Node3D.new()
	var shirt: Color = look.get("shirt", Color(0.86, 0.85, 0.80))
	var pants: Color = look.get("pants", Color(0.13, 0.22, 0.40))
	var skin: Color = look.get("skin", Color(0.72, 0.50, 0.37))
	var hair: Color = look.get("hair", Color(0.12, 0.07, 0.04))
	var skirt: bool = look.get("skirt", false)

	var trunk := Geo.tool()
	_add(trunk, _capsule(0.21, 0.72), Vector3(0, 1.19, 0), shirt, Vector3(1.12, 1.0, 0.72))
	if skirt:
		_add(trunk, _taper(0.25, 0.17, 0.36), Vector3(0, 0.80, 0), pants, Vector3(1.0, 1.0, 0.8))
	else:
		_add(trunk, _taper(0.175, 0.19, 0.16), Vector3(0, 0.89, 0), pants, Vector3(1.05, 1.0, 0.75))
	_add(trunk, _taper(0.19, 0.19, 0.04), Vector3(0, 0.965, 0), Color(0.10, 0.07, 0.05), Vector3(1.04, 1.0, 0.76))
	_add(trunk, _taper(0.06, 0.07, 0.10), Vector3(0, 1.54, 0), skin)
	_add(trunk, _sphere(0.135), Vector3(0, 1.68, 0), skin, Vector3(0.95, 1.1, 1.0))
	_add(trunk, _sphere(0.145), Vector3(0, 1.735, 0.025), hair, Vector3(1.0, 0.85, 1.02))
	_add(trunk, _sphere(0.028), Vector3(0, 1.66, -0.135), skin)
	for x in [-0.047, 0.047]:
		_add(trunk, _sphere(0.017), Vector3(x, 1.70, -0.125), Color(0.05, 0.04, 0.04))
	if look.get("long_hair", false):
		_add(trunk, _capsule(0.12, 0.40), Vector3(0, 1.58, 0.075), hair, Vector3(1.15, 1.0, 0.6))
	var bag = look.get("bag")
	if bag != null:
		_add(trunk, _capsule(0.14, 0.42), Vector3(0, 1.22, 0.20), bag, Vector3(1.05, 1.0, 0.7))
	var body := MeshInstance3D.new()
	body.mesh = trunk.commit()
	body.material_override = material()
	root.add_child(body)

	var legs: Array[Node3D] = []
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var leg := Geo.tool()
		_add(leg, _taper(0.072, 0.105, 0.80), Vector3(0, -0.40, 0), skin if skirt else pants)
		_add(leg, _capsule(0.075, 0.28), Vector3(0, -0.82, -0.055), Color(0.90, 0.90, 0.88),
			Vector3(1.0, 1.0, 0.85), Vector3(PI * 0.5, 0, 0))
		legs.append(_node(root, leg, Vector3(0.105 * side, 0.88, 0)))
		var arm := Geo.tool()
		_add(arm, _capsule(0.072, 0.30), Vector3(0, -0.09, 0), shirt)
		_add(arm, _taper(0.036, 0.055, 0.46), Vector3(0, -0.39, 0), skin)
		_add(arm, _sphere(0.048), Vector3(0, -0.64, 0), skin)
		var shoulder := _node(root, arm, Vector3(0.285 * side, 1.42, 0))
		shoulder.rotation.z = 0.08 * side
		arms.append(shoulder)
	return {"root": root, "legs": legs, "arms": arms}


static func swing(parts: Dictionary, phase: float, amount: float) -> void:
	var angle := sin(phase) * amount
	parts.legs[0].rotation.x = angle
	parts.legs[1].rotation.x = -angle
	parts.arms[0].rotation.x = -angle
	parts.arms[1].rotation.x = angle

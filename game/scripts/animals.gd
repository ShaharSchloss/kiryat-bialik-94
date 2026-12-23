extends RefCounted
## Street cats and dogs, built from simple shapes.

const COATS := {
	"cat": [Color(0.80, 0.42, 0.12), Color(0.12, 0.11, 0.11), Color(0.45, 0.42, 0.38), Color(0.82, 0.78, 0.70)],
	"dog": [Color(0.62, 0.45, 0.24), Color(0.18, 0.13, 0.10), Color(0.78, 0.70, 0.55)],
}


static func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	return m


static func _part(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.rotation = turn
	mi.visibility_range_end = 45.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _ball(radius: float, long: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = long
	mesh.radial_segments = 10
	mesh.rings = 5
	return mesh


static func _tube(bottom: float, top: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 6
	mesh.rings = 0
	return mesh


## {root, legs, tail, head}; the animal faces -Z and stands at y 0.
static func make(kind: String, coat: int) -> Dictionary:
	var dog := kind == "dog"
	var scale := 1.55 if dog else 1.0
	var root := Node3D.new()
	var fur := _mat(COATS[kind][coat % COATS[kind].size()])
	var dark := _mat(Color(0.06, 0.05, 0.05))
	var body := _part(root, _ball(0.11 * scale, 0.42 * scale), Vector3(0, 0.25 * scale, 0), fur, Vector3(PI * 0.5, 0, 0))
	body.scale = Vector3(1.0, 1.0, 1.15)
	var head := Node3D.new()
	head.position = Vector3(0, 0.36 * scale, -0.22 * scale)
	root.add_child(head)
	_part(head, _ball(0.085 * scale, 0.155 * scale), Vector3.ZERO, fur)
	_part(head, _ball(0.04 * scale, (0.12 if dog else 0.07) * scale), Vector3(0, -0.02 * scale, -0.08 * scale), fur, Vector3(PI * 0.5, 0, 0))
	_part(head, _ball(0.018 * scale, 0.034 * scale), Vector3(0, -0.012 * scale, (-0.14 if dog else -0.115) * scale), dark)
	for side in [-1.0, 1.0]:
		_part(head, _ball(0.012 * scale, 0.024 * scale), Vector3(side * 0.035 * scale, 0.018 * scale, -0.072 * scale), dark)
		if dog:  # hanging ears
			_part(head, _ball(0.03 * scale, 0.11 * scale), Vector3(side * 0.08 * scale, -0.01, 0.01), dark, Vector3(0, 0, side * 0.3))
		else:
			_part(head, _tube(0.032, 0.0, 0.07), Vector3(side * 0.045, 0.085, 0.0), fur, Vector3(0, 0, -side * 0.2))
	var legs: Array[Node3D] = []
	for x in [-0.065, 0.065]:
		for z in [-0.13, 0.14]:
			var hip := Node3D.new()
			hip.position = Vector3(x * scale, 0.21 * scale, z * scale)
			root.add_child(hip)
			_part(hip, _tube(0.022 * scale, 0.032 * scale, 0.21 * scale), Vector3(0, -0.105 * scale, 0), fur)
			legs.append(hip)
	var tail := Node3D.new()
	tail.position = Vector3(0, 0.30 * scale, 0.21 * scale)
	tail.rotation.x = 0.7 if dog else 0.35
	root.add_child(tail)
	var length := (0.22 if dog else 0.34) * scale
	_part(tail, _tube(0.022 * scale, 0.012 * scale, length), Vector3(0, length * 0.5, 0), fur)
	return {"root": root, "legs": legs, "tail": tail, "head": head, "kind": kind, "phase": 0.0}


## `speed` in m/s drives the legs; a still animal sits or waits and swings its tail.
static func move(animal: Dictionary, speed: float, time: float, delta: float) -> void:
	animal.phase += speed * delta * 9.0
	var swing := clampf(speed, 0.0, 1.0) * 0.6
	for i in 4:
		var hip: Node3D = animal.legs[i]
		# Diagonal legs move together.
		hip.rotation.x = sin(animal.phase + (0.0 if i == 0 or i == 3 else PI)) * swing
	var tail: Node3D = animal.tail
	if animal.kind == "dog":
		tail.rotation.z = sin(time * 9.0) * 0.5
	else:
		tail.rotation.z = sin(time * 1.7) * 0.35

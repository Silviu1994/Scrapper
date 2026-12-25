extends RefCounted

const TEAL := "246361"
const INK := "19363e"
const IVORY := "e7daba"
const AMBER := "de7b2c"
const AXIS := Vector3(90, 0, 0)

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	match spec.key:
		"grille":
			_grille(root)
		"blades":
			_blades(root, face)
		"motor":
			Geo.drum(root, 0.209, size.z, Vector3.ZERO, TEAL, AXIS, 32)
			for i in 8:
				Geo.drum(root, 0.232, 0.012, Vector3(0, 0, 0.02 * (i - 3.5)), Geo.EDGE, AXIS, 32)
			Geo.drum(root, 0.082, 0.047, Vector3(0, 0, face), INK, AXIS, 24)
			Geo.drum(root, 0.041, 0.057, Vector3(0, 0, face + 0.026), AMBER, AXIS)
		"cover":
			Geo.box(root, size, Vector3.ZERO, TEAL)
			Geo.box(root, Vector3(0.316, 0.225, 0.018), Vector3(0, 0, face), IVORY)
			Geo.drum(root, 0.08, 0.048, Vector3(-0.049, 0, face + 0.025), INK, AXIS, 20)
			Geo.box(root, Vector3(0.032, 0.126, 0.056), Vector3(-0.049, 0, face + 0.037), AMBER,
				false, Vector3(0, 0, 33))
			for i in 3:
				Geo.box(root, Vector3(0.056, 0.023, 0.026), Vector3(0.091, (i - 1) * 0.049, face), INK)
		"board":
			Geo.box(root, size, Vector3.ZERO, "126d50")
			for i in 6:
				Geo.box(root, Vector3(0.279, 0.007, 0.01), Vector3(0, (i - 2.5) * 0.03, face), "d9af58")
				Geo.box(root, Vector3(0.032, 0.019, 0.024), Vector3(0.135, (i - 2.5) * 0.03, face), IVORY)
			for i in 3:
				Geo.drum(root, 0.029, 0.053, Vector3(-0.126, (i - 1) * 0.074, face), INK, AXIS)
			Geo.box(root, Vector3(0.131, 0.132, 0.035), Vector3(0, 0, face + 0.008), INK)
		"stand":
			_stand(root, face)

static func _ring(root: Node3D, center: Vector3, radius: float, wire: float, paint: String) -> void:
	var ring := TorusMesh.new()
	ring.rings = 48
	ring.ring_segments = 8
	ring.inner_radius = radius - wire
	ring.outer_radius = radius + wire
	Geo.mesh_node(root, ring, center, paint, AXIS, false)

static func _grille(root: Node3D) -> void:
	_ring(root, Vector3.ZERO, 0.616, 0.024, AMBER)
	for i in 4:
		_ring(root, Vector3.ZERO, 0.205 + 0.105 * i, 0.007, INK)
	for i in 16:
		var angle := i * 22.5
		var radial := Vector3.RIGHT.rotated(Vector3.BACK, deg_to_rad(angle))
		Geo.box(root, Vector3(0.53, 0.014, 0.017), radial * 0.35, INK, false, Vector3(0, 0, angle))
		if i % 4 == 2:
			Geo.drum(root, 0.076, 0.048, radial * 0.574, AMBER, AXIS, 16)
	Geo.drum(root, 0.145, 0.044, Vector3.ZERO, TEAL, AXIS, 24)
	Geo.label(root, "AIR  05", Vector3(0, 0, 0.026), 0.055, IVORY)

# Five swept, pitched blades share one mesh. Each station is the radius,
# trailing edge and leading edge in the plane of the wheel.
static func _blades(root: Node3D, face: float) -> void:
	const PROFILE := [
		Vector3(0.147, -0.07, 0.055), Vector3(0.275, -0.091, 0.12),
		Vector3(0.416, -0.145, 0.132), Vector3(0.489, -0.182, 0.112),
		Vector3(0.525, -0.159, 0.067), Vector3(0.551, -0.064, 0.015)
	]
	var wheel := ImmediateMesh.new()
	wheel.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in 5:
		var rotation := Basis(Vector3.BACK, TAU * blade / 5 + 0.18)
		for i in range(1, PROFILE.size()):
			var a: Vector3 = PROFILE[i - 1]
			var b: Vector3 = PROFILE[i]
			var points := [
				rotation * Vector3(a.x, a.y, -0.03), rotation * Vector3(a.x, a.z, 0.03),
				rotation * Vector3(b.x, b.z, 0.03), rotation * Vector3(b.x, b.y, -0.03)
			]
			var normal: Vector3 = (points[3] - points[0]).cross(points[1] - points[0]).normalized()
			for side: int in [1, -1]:
				for index: int in [0, 1, 2, 0, 2, 3]:
					var p: Vector3 = points[index * side]
					wheel.surface_set_normal(normal * side)
					wheel.surface_set_uv(Vector2(p.x, p.y))
					wheel.surface_add_vertex(p)
	wheel.surface_end()
	Geo.mesh_node(root, wheel, Vector3.ZERO, IVORY, Vector3.ZERO, false)
	Geo.drum(root, 0.199, 2 * face, Vector3.ZERO, TEAL, AXIS, 32, 0.93)
	Geo.drum(root, 0.052, 0.032, Vector3(0, 0, face), Geo.EDGE, AXIS, 12)

static func _stand(root: Node3D, face: float) -> void:
	Geo.box(root, Vector3(0.74, 0.21, 0.41), Vector3(0, -0.675, 0), INK)
	Geo.box(root, Vector3(0.66, 0.411, 0.35), Vector3(0, -0.365, face - 0.175), Geo.STEEL)
	Geo.box(root, Vector3(0.716, 0.027, 0.156), Vector3(0, -0.155, face + 0.073), TEAL)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.038, 0.38, 0.145), Vector3(side * 0.339, -0.358, face + 0.0725), TEAL)
		Geo.box(root, Vector3(0.104, 0.045, 0.736), Vector3(side * 0.305, -0.7575, 0.164), Geo.RUBBER)
	Geo.box(root, Vector3(0.294, 0.77, 0.215), Vector3(0, 0.224, -0.08), TEAL)
	var center := Vector3(0, 0.57, 0.12)
	Geo.drum(root, 0.212, 0.22, center + Vector3.FORWARD * 0.025, INK, AXIS, 24)
	# All support rods and the rear guard travel with the pedestal.
	_ring(root, center, 0.616, 0.024, TEAL)
	_ring(root, center + Vector3.BACK * 0.46, 0.616, 0.016, Geo.STEEL)
	for i in 8:
		var angle := i * 45.0
		var radial := Vector3.RIGHT.rotated(Vector3.BACK, deg_to_rad(angle))
		Geo.box(root, Vector3(0.456, 0.038, 0.034), center + radial * 0.389, TEAL, false, Vector3(0, 0, angle))
		Geo.drum(root, 0.015, 0.46, center + radial * 0.616 + Vector3.BACK * 0.23, Geo.STEEL, AXIS)

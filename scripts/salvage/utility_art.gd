extends RefCounted

const WOOD := "855137"
const BARK := "553831"
const INK := "243238"
const IVORY := "f3e5b7"
const JADE := "548b83"
const GOLD := "e4942f"
const FRONT := Vector3(90, 0, 0)

static func build(root: Node3D, spec: Dictionary) -> void:
	if spec.kind == "cable":
		_cable(root, spec.points)
		return
	Geo.drum(root, 0.187, 4.12, Vector3.ZERO, WOOD, Vector3.ZERO, 10, 0.82)
	Geo.box(root, Vector3(0.64, 0.52, 0.44), Vector3(0, -1.88, 0), INK)
	Geo.box(root, Vector3(0.59, 0.09, 0.46), Vector3(0, -2.02, 0), GOLD)
	for y: float in [-1.57, -1.22, 0.4, 1.48]:
		Geo.drum(root, 0.203, 0.11, Vector3(0, y, 0), Geo.STEEL, Vector3.ZERO, 10)
	Geo.box(root, Vector3(0.43, 0.63, 0.056), Vector3(0, -0.75, 0.177), INK)
	Geo.box(root, Vector3(0.376, 0.55, 0.025), Vector3(0, -0.75, 0.207), IVORY)
	Geo.label(root, "01" if spec.key == "pole_l" else "02", Vector3(0, -0.697, 0.224), 0.22, INK)
	Geo.label(root, "LINE", Vector3(0, -0.92, 0.225), 0.08, BARK)
	Geo.box(root, Vector3(0.63, 0.34, 0.12), Vector3(0, 0.42, 0.16), INK)
	Geo.box(root, Vector3(0.89, 0.16, 0.23), Vector3(0, 1.57, 0.094), BARK)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.07, 0.57, 0.057), Vector3(side * 0.181, 1.29, 0.067),
			Geo.STEEL, false, Vector3(0, 0, -39 * side))
		Geo.drum(root, 0.044, 0.44, Vector3(side * 0.318, 1.85, 0.094), INK)
		for i in 3:
			Geo.drum(root, 0.098, 0.079, Vector3(side * 0.318, 1.75 + i * 0.107, 0.094), JADE, Vector3.ZERO, 10, 0.65)
	Geo.drum(root, 0.181, 0.11, Vector3(0, 2.077, 0), Geo.STEEL, Vector3.ZERO, 10)

static func _cable(root: Node3D, points: PackedVector2Array) -> void:
	var half := (points[3].x + points[2].x) / 2.0
	for side: int in [-1, 1]:
		var anchor := Vector3(side * half, 0, 0)
		Geo.box(root, Vector3(0.61, 0.34, 0.16), anchor, GOLD)
		Geo.box(root, Vector3(0.245, 0.31, 0.056), anchor + Vector3.BACK * 0.083, INK)
		Geo.label(root, "A" if side < 0 else "B", anchor + Vector3.BACK * 0.117, 0.16, IVORY)
		Geo.drum(root, 0.059, 1.51, anchor + Vector3(0, 0.87, 0), Geo.RUBBER)
		for y: float in [0.2, 0.89, 1.51]:
			Geo.drum(root, 0.085, 0.115, anchor + Vector3(0, y, 0), GOLD)
		Geo.box(root, Vector3(0.17, 0.14, 0.29), anchor + Vector3(0, 1.606, -0.098), INK)
	# One static parabolic span. All segments travel as one cable load.
	var prev := Vector3(-half, 1.61, 0)
	for i in range(1, 17):
		var t := i / 8.0 - 1.0
		var next := Vector3(half * t, 1.61 - 0.69 * (1.0 - t * t), 0)
		var delta := next - prev
		Geo.drum(root, 0.049, delta.length() + 0.01, (next + prev) / 2.0, Geo.RUBBER,
			Vector3(0, 0, rad_to_deg(atan2(delta.y, delta.x)) - 90), 8)
		prev = next

static func coil(root: Node3D) -> void:
	for i in 4:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.189
		ring.outer_radius = 0.245
		ring.rings = 20
		ring.ring_segments = 8
		Geo.mesh_node(root, ring, Vector3(0, i * 0.055 - 0.028, 0), Geo.RUBBER, Vector3.ZERO, false)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.21, 0.067, 0.13), Vector3(0.055 * side, 0, 0.059 * side), GOLD)
		Geo.drum(root, 0.033, 0.08, Vector3(0.09 * side, 0, 0.059 * side), INK)

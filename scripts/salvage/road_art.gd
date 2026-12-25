extends RefCounted

# Local XY lies flat on the paving. A narrow, recessed seam leaves the full
# three-metre base continuous at every edge, including four-way junctions.
static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var top := size.z * 0.5
	Geo.box(root, size, Vector3.ZERO, "303b3e")
	Geo.box(root, Vector3(size.x - 0.036, size.y - 0.036, 0.01), Vector3(0, 0, top), "586467")
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(2.94, 0.023, 0.014), Vector3(0, side * 1.458, top), "717b79")
		Geo.box(root, Vector3(0.023, 2.94, 0.014), Vector3(side * 1.458, 0, top), "717b79")
		# Lifting slots and raised lips stamped into opposite sides.
		for end: int in [-1, 1]:
			var grip := Vector3(end * 0.97, side * 0.72, top)
			Geo.box(root, Vector3(0.2, 0.065, 0.018), grip, "313b40")
			Geo.box(root, Vector3(0.16, 0.012, 0.02), grip + Vector3.UP * 0.027 * side, "89928f")
	for point: Vector2 in spec.points:
		var center := Vector3(point.x, point.y, top)
		Geo.drum(root, 0.134, 0.014, center, Geo.DARK, Vector3(90, 0, 0), 16)
		Geo.drum(root, 0.101, 0.019, center, Geo.EDGE, Vector3(90, 0, 0), 16)

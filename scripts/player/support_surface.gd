extends RefCounted

# The flat top of an object standing on the plot, used like a bench.
const FACE_TOLERANCE := 0.03
const SMALLEST := 0.4
# Rest on the heads of the screws in a lid, not inside them.
const SCREW_GAP := 0.014
const EPSILON := 0.0001

static func top_of(part: ScrapComponent) -> AABB:
	return part.global_transform * AABB(-part.data.size * 0.5, part.data.size)

static func under(hit: Dictionary) -> bool:
	var part := hit.get("collider") as ScrapComponent
	if not part or part.packed or not ScrapLine.device_part(part.data) or hit.normal.y < 0.99:
		return false
	var top := top_of(part)
	return absf(hit.position.y - top.end.y) < FACE_TOLERANCE and minf(top.size.x, top.size.z) >= SMALLEST

# Where the load goes, before checking for room. A load wider than the surface
# hangs over evenly enough that the whole surface stays beneath it.
static func place(part: ScrapComponent, hit: Vector3, facing: Basis, bounds: AABB, grid: float) -> Dictionary:
	var top := top_of(part)
	var box := Transform3D(facing, Vector3.ZERO) * bounds
	var raised := part.bolts.any(func(head: Node3D) -> bool:
		return head.visible and head.global_position.y > top.end.y - 0.005)
	var point := Vector3(0, top.end.y + (SCREW_GAP if raised else 0.001) - box.position.y, 0)
	var fits := true
	for axis: int in [Vector3.AXIS_X, Vector3.AXIS_Z]:
		var middle := top.get_center()[axis]
		var slack := absf(top.size[axis] - box.size[axis]) * 0.5
		fits = fits and box.size[axis] <= top.size[axis] * 2.0 + EPSILON
		point[axis] = middle + clampf(snappedf(hit[axis] - middle, grid), -slack, slack) - box.get_center()[axis]
	return {"point": point, "fits": fits}

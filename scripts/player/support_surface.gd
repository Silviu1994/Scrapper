extends RefCounted

# The flat top of the worktable, or of any object standing on the plot.
const FACE_TOLERANCE := 0.03
const SMALLEST := 0.4
const GAP := 0.001
const EPSILON := 0.0001

static func top_of(body: CollisionObject3D) -> AABB:
	if body is Worktable:
		return body.top()
	var part := body as ScrapComponent
	return part.global_transform * AABB(-part.data.size * 0.5, part.data.size)

static func under(hit: Dictionary) -> bool:
	var table := hit.get("collider") as Worktable
	if table:
		# Aiming at its edge or a leg also means its top. Folded on its hooks it has none.
		return not table.folded and hit.normal.y > -0.5
	var part := hit.get("collider") as ScrapComponent
	if (not part or part.packed or not ScrapLine.device_part(part.data) or part.data.get("fixed", false)
			or hit.normal.y < 0.99):
		return false
	# Nothing is set on what rides on the cart.
	if part.get_parent() is Cart or part.get_parent().get_parent() is Cart:
		return false
	var top := top_of(part)
	return absf(hit.position.y - top.end.y) < FACE_TOLERANCE and minf(top.size.x, top.size.z) >= SMALLEST

# Where the load goes, before checking for room. A load wider than the surface
# hangs over evenly enough that the whole surface stays beneath it.
static func place(body: CollisionObject3D, hit: Vector3, facing: Basis, bounds: AABB, grid: float) -> Dictionary:
	var top := top_of(body)
	var box := Transform3D(facing, Vector3.ZERO) * bounds
	var point := Vector3(0, top.end.y + GAP - box.position.y, 0)
	var fits := true
	for axis: int in [Vector3.AXIS_X, Vector3.AXIS_Z]:
		var middle := top.get_center()[axis]
		var slack := absf(top.size[axis] - box.size[axis]) * 0.5
		fits = fits and box.size[axis] <= top.size[axis] * 2.0 + EPSILON
		point[axis] = middle + clampf(snappedf(hit[axis] - middle, grid), -slack, slack) - box.get_center()[axis]
	return {"point": point, "fits": fits}

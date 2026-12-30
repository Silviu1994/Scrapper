extends RefCounted

# A part thrown outward that strikes a pitched roof slides on down it and off the eave. The slopes
# come from the catalog's iron sheets, so they are the same whether the iron is still on or not.
const OUTWARD := 0.3 # How much of the throw must point down the slope.
const PAST := 0.35 # Where it leaves the eave, past its edge, and how far over it.
const OVER := 0.25
const SIDE := 0.3 # Kept in from the gable ends on the way down.

# Each slope: the way down "out", its sideways axis, the eave and ridge along them, and the rise.
static func slopes(catalog: Dictionary) -> Array:
	var found := {}
	for id: String in catalog:
		var spec: Dictionary = catalog[id]
		if spec.kind != "slope":
			continue
		var down: Vector3 = -spec.basis.y
		var out := Vector3(down.x, 0, down.z).normalized()
		var side := out.cross(Vector3.UP)
		var foot: Vector3 = spec.center + down * spec.size.y * 0.5
		var top: Vector3 = spec.center - down * spec.size.y * 0.5
		var across: float = spec.center.dot(side)
		var key := [spec.get("object_id"), out.snapped(Vector3.ONE * 0.1)]
		var slope: Dictionary = found.get_or_add(key, {"out": out, "side": side, "eave": -INF, "ridge": INF,
				"left": INF, "right": -INF, "low": 0.0, "rise": -down.y / Vector2(down.x, down.z).length()})
		if foot.dot(out) > slope.eave:
			slope.eave = foot.dot(out)
			slope.low = foot.y
		slope.ridge = minf(slope.ridge, top.dot(out))
		slope.left = minf(slope.left, across - spec.size.x * 0.5)
		slope.right = maxf(slope.right, across + spec.size.x * 0.5)
	return found.values()

static func height(slope: Dictionary, point: Vector3) -> float:
	return slope.low + (slope.eave - point.dot(slope.out)) * slope.rise

# Under the slope's roof: its iron, its rafters and the attic floor.
static func covers(slope: Dictionary, point: Vector3) -> bool:
	var along := point.dot(slope.out)
	var across := point.dot(slope.side)
	return (along > slope.ridge - 0.3 and along < slope.eave + 0.1
			and across > slope.left - 0.3 and across < slope.right + 0.3
			and point.y > slope.low - 0.4 and point.y < height(slope, point) + 0.8)

# The way off for an arc that struck a slope: {"upto": the points of the arc that are kept, "tail":
# where it goes from there, "out"}. {} where it did not, or the way is closed. `clear` says whether
# nothing stands between two points.
static func way_off(catalog: Dictionary, points: Array, normal: Vector3, ahead: Vector3, clear: Callable) -> Dictionary:
	var impact: Vector3 = points.back()
	for slope: Dictionary in slopes(catalog):
		if ahead.dot(slope.out) < OUTWARD or not covers(slope, impact):
			continue
		var across := clampf(impact.dot(slope.side), slope.left + SIDE, slope.right - SIDE)
		var eave: Vector3 = slope.out * (slope.eave + PAST) + slope.side * across
		eave.y = slope.low + OVER
		var on_top := normal.y > 0.0 and impact.y > height(slope, impact) - 0.25
		var lifted := impact + Vector3.UP * (OVER if on_top else 0.15)
		if clear.call(lifted, eave):
			return {"upto": points.size(), "tail": [lifted, eave], "out": slope.out}
		# Struck from underneath: up through the first opening on the way there, and over the top.
		for i in points.size():
			var point: Vector3 = points[i]
			var above := Vector3(point.x, height(slope, point) + PAST, point.z)
			if above.y > point.y and covers(slope, point) and clear.call(point, above) and clear.call(above, eave):
				return {"upto": i + 1, "tail": [above, eave], "out": slope.out}
	return {}

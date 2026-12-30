extends RefCounted

# Saved components stay in line.dropped for ownership accounting.
# One unit is the thickness of a motherboard standing on its edge.
# All footprints start at whole units from the left and front edges.
const UNIT := 0.05
const COLUMNS := 40
const WIDTH := COLUMNS * UNIT
const DEPTH_UNITS := 15
const BOTTOM_UNITS := 21
const FRAME_DEPTH := (DEPTH_UNITS + 1) * UNIT
const EXTENSION := (BOTTOM_UNITS - DEPTH_UNITS) * UNIT
const DEPTH_STEP := UNIT
const FRONT := DEPTH_UNITS * UNIT * 0.5
const DEEP_FRONT := FRONT + EXTENSION
const HEIGHTS := [0.20, 1.16, 1.74]

static func standard_size(spec: Dictionary) -> Vector3:
	# Recipes describe their art in metres. Convert once at the mount,
	# so the item keeps its dimensions through removal, carrying and storage.
	var source: Vector3 = spec.size
	var units := (source / UNIT).round().max(Vector3.ONE)
	if spec.kind == "board":
		units.z = 1
	# Boards turn their local X axis into shelf depth.
	if spec.kind == "board":
		units.x = minf(units.x, BOTTOM_UNITS)
	return units * UNIT

static func accepts(spec: Dictionary) -> bool:
	# Shared library components declare whether they come off whole.
	return spec.get("recovery", "") == "intact"

# Match the loose geometry of ScrapComponent, resting on its broad face.
static func flat_basis(size: Vector3) -> Basis:
	match size.min_axis_index():
		Vector3.AXIS_Z: return Basis(Vector3.RIGHT, -PI * 0.5)
		Vector3.AXIS_X: return Basis(Vector3.BACK, PI * 0.5)
	return Basis.IDENTITY

# Long loads fit across the deep shelf after a quarter turn.
static func rack_basis(loose: Vector3, upright := false) -> Basis:
	if upright:
		# Long boards run front to back on their long edge.
		if loose.x > 0.90:
			return Basis(Vector3.UP, PI / 2) * Basis(Vector3.RIGHT, PI / 2)
		return Basis(Vector3.BACK, PI / 2)
	return Basis(Vector3.UP, PI / 2) if loose.z > BOTTOM_UNITS * UNIT + 0.0001 and loose.x < loose.z else Basis.IDENTITY

static func size_of(spec: Dictionary) -> Vector3:
	var size: Vector3 = spec.size
	var flat := Transform3D(flat_basis(size), Vector3.ZERO) * AABB(Vector3.ZERO, size)
	var turn := rack_basis(flat.size, spec.kind == "board")
	return (Transform3D(turn, Vector3.ZERO) * flat).size

static func span(size: Vector3) -> int:
	return roundi(size.x / UNIT)

static func label(row: int) -> String:
	return "B%d" % (row + 1)

static func _footprint(slot: Array, size: Vector3) -> Rect2:
	var point := center(slot, size)
	var half := Vector2(size.x, size.z) * 0.5
	return Rect2(Vector2(point.x, point.z) - half, 2 * half).grow(-0.00005)

static func _clear(rect: Rect2, occupied: Array[Rect2]) -> bool:
	for other in occupied:
		if other.intersects(rect):
			return false
	return true

static func nearest(slots: Dictionary, catalog: Dictionary, row: int, x: float, size: Vector3,
		depth: int) -> Array:
	var occupied: Array[Rect2] = []
	for id: String in slots:
		var other: Array = slots[id]
		if other[0] == row:
			occupied.append(_footprint(other, size_of(catalog[id])))
	# Aim at the centre, snap the left edge. Odd widths centre half a unit
	# from a grid line so a one-unit board sits flush against a wider motor.
	var width := span(size)
	var aimed_column := (x + WIDTH * 0.5) / UNIT - width * 0.5
	var best: Array = []
	var score := INF
	var limit := max_depth(row, size)
	var desired := clampi(depth, 0, limit)
	for d in limit + 1:
		var distance := absi(d - desired)
		if distance >= score:
			continue
		for column in COLUMNS - width + 1:
			var cost := absf(column - aimed_column) + distance
			if cost >= score:
				continue
			var slot := [row, column, d, "unit"]
			if _clear(_footprint(slot, size), occupied):
				best = slot
				score = cost
	return best

static func fits(size: Vector3, row: int) -> bool:
	var ceiling: float = HEIGHTS[row + 1] - 0.06 if row + 1 < HEIGHTS.size() else 2.20
	return (size.x <= WIDTH and size.y <= ceiling - HEIGHTS[row] + 0.0001
		and size.z <= (BOTTOM_UNITS if row == 0 else DEPTH_UNITS) * UNIT + 0.0001)

# Only called after a slot search failed. Check whether loose spacing rather
# than actual shelf area prevents this load fitting.
static func fragmented(slots: Dictionary, catalog: Dictionary, row: int, size: Vector3) -> bool:
	var depth_units := BOTTOM_UNITS if row == 0 else DEPTH_UNITS
	var available := COLUMNS * depth_units
	var needed := span(size) * roundi(size.z / UNIT)
	var has_smaller := false
	for id: String in slots:
		if slots[id][0] != row:
			continue
		var part := size_of(catalog[id])
		var area := span(part) * roundi(part.z / UNIT)
		available -= area
		has_smaller = has_smaller or area < needed
	return has_smaller and available >= needed

static func max_depth(row: int, size: Vector3) -> int:
	return maxi(0, (BOTTOM_UNITS if row == 0 else DEPTH_UNITS) - ceili(size.z / UNIT - 0.0001))

static func center(slot: Array, size: Vector3) -> Vector3:
	var row := int(slot[0])
	var x := (int(slot[1]) + span(size) * 0.5) * UNIT - WIDTH * 0.5
	var front := (DEEP_FRONT if row == 0 else FRONT) - int(slot[2]) * DEPTH_STEP
	return Vector3(x, HEIGHTS[row] + size.y * 0.5, front - size.z * 0.5)

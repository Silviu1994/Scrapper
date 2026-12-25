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
const OLD_STEP := 0.10
const OLD_BOARD_HEIGHTS := [0.20, 1.46, 1.84]
const OLD_BOARD_COUNT := 12

static func standard_size(spec: Dictionary) -> Vector3:
	# Older recipes describe their art in metres. Convert once at the mount,
	# so the item keeps its dimensions through removal, carrying and storage.
	var source: Vector3 = spec.size
	var units := (source / UNIT).round().max(Vector3.ONE)
	if spec.kind == "board":
		units.z = 1
	# These long industrial loads turn their local X axis into shelf depth.
	if spec.kind in ["board", "machine"]:
		units.x = minf(units.x, BOTTOM_UNITS)
	return units * UNIT

static func accepts(spec: Dictionary) -> bool:
	if spec.has("recovery"):
		return spec.recovery == "intact"
	# Older inline recipes and wrecks have no shared component definition.
	if spec.kind in ["board", "motor"] or spec.get("electronics", 0) > 0:
		return true
	match spec.get("map_symbol", ""):
		"refrigerator": return spec.key == "compressor"
		"compressor": return spec.key == "head"
		"computer": return spec.key in ["power", "drive"]
		"generator": return spec.key == "alternator"
		"pump", "washer", "dishwasher": return spec.key == "pump"
	return false

static func matches_ingredient(spec: Dictionary, ingredient: String) -> bool:
	if not accepts(spec):
		return false
	match ingredient:
		"Motor": return spec.kind == "motor"
		"Motherboard": return spec.kind == "board"
		"Power unit": return spec.get("electronics", 0) > 0
		"Power module": return spec.kind not in ["motor", "board", "wreck"] and spec.get("electronics", 0) == 0
	return false

# Match the loose geometry of ScrapComponent, resting on its broad face.
static func flat_basis(size: Vector3) -> Basis:
	match size.min_axis_index():
		Vector3.AXIS_Z: return Basis(Vector3.RIGHT, -PI * 0.5)
		Vector3.AXIS_X: return Basis(Vector3.BACK, PI * 0.5)
	return Basis.IDENTITY

# Long pump motors fit across the deep shelf after a quarter turn.
static func rack_basis(loose: Vector3, upright := false) -> Basis:
	if upright:
		# Long industrial boards run front to back on their long edge.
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

# Only older saves can contain rows 3..5 from the former board rack.
static func heights(row: int) -> Array:
	return OLD_BOARD_HEIGHTS if row >= HEIGHTS.size() else HEIGHTS

static func label(row: int) -> String:
	return "B%d" % (row + 1)

static func fits(size: Vector3, row: int) -> bool:
	var levels := heights(row)
	var level := row % HEIGHTS.size()
	var ceiling: float = levels[level + 1] - 0.06 if level + 1 < levels.size() else 2.20
	var width := WIDTH / OLD_BOARD_COUNT - 0.02 if row >= HEIGHTS.size() else WIDTH
	return (size.x <= width and size.y <= ceiling - levels[level] + 0.0001
		and size.z <= (BOTTOM_UNITS if row == 0 else DEPTH_UNITS) * UNIT + 0.0001)

static func max_depth(row: int, size: Vector3) -> int:
	if row >= HEIGHTS.size():
		return 0
	return maxi(0, (BOTTOM_UNITS if row == 0 else DEPTH_UNITS) - ceili(size.z / UNIT - 0.0001))

# Free "upright" boards already used the current geometry, while "edge"
# boards and 10 cm columns used the previous component footprints.
static func _uses_unit_sizes(slot: Array) -> bool:
	return slot.size() == 4 and slot[3] in ["unit", "upright"]

static func _saved_size(spec: Dictionary, slot: Array) -> Vector3:
	if _uses_unit_sizes(slot):
		return size_of(spec)
	var size: Vector3 = spec.get("source_size", spec.size)
	var flat := (Transform3D(flat_basis(size), Vector3.ZERO) * AABB(Vector3.ZERO, size)).size
	if slot[0] >= HEIGHTS.size():
		return Vector3(flat.y, flat.x, flat.z)
	if slot.size() == 4:
		return Vector3(flat.x, flat.z, flat.y) if flat.x > 0.90 else Vector3(flat.y, flat.x, flat.z)
	return Vector3(flat.z, flat.y, flat.x) if flat.z > 1.0401 and flat.x < flat.z else flat

static func center(slot: Array, size: Vector3) -> Vector3:
	var row := int(slot[0])
	var x := (int(slot[1]) + span(size) * 0.5) * UNIT - WIDTH * 0.5
	if slot.size() == 4 and slot[3] != "unit":
		x = float(slot[1])
	elif row >= HEIGHTS.size():
		x = (int(slot[1]) + 0.5) * WIDTH / OLD_BOARD_COUNT - WIDTH * 0.5
	elif slot.size() < 4:
		x = (int(slot[1]) + ceili(size.x / OLD_STEP - 0.0001) * 0.5) * OLD_STEP - WIDTH * 0.5
	var y: float = heights(row)[row % HEIGHTS.size()] + size.y * 0.5
	var front := 0.67 if size.z > 0.74 else 0.37
	if _uses_unit_sizes(slot):
		front = (DEEP_FRONT if row == 0 else FRONT) - int(slot[2]) * DEPTH_STEP
	elif slot.size() >= 3:
		front = (0.67 if row == 0 else 0.37) - int(slot[2]) * DEPTH_STEP
	return Vector3(x, y, front - size.z * 0.5)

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

static func restore(saved: Dictionary, catalog: Dictionary) -> Dictionary:
	var placed := {}
	var legacy: Array[String] = []
	for id: String in saved:
		var slot: Array = saved[id]
		if slot.size() != 4 or slot[3] != "unit":
			legacy.append(id)
			continue
		var copy := slot.duplicate()
		copy[0] = int(slot[0])
		placed[id] = copy
	# Keep current positions intact. Repack older parts around them, trying
	# their old row and centre first, including the retired motherboard rack.
	for id in legacy:
		var old: Array = saved[id]
		var row := int(old[0])
		var spec: Dictionary = catalog[id]
		var previous := center(old, _saved_size(spec, old))
		var size := size_of(spec)
		var preferred := row % HEIGHTS.size()
		for offset in HEIGHTS.size():
			var level := (preferred + offset) % HEIGHTS.size()
			if not fits(size, level):
				continue
			var front := DEEP_FRONT if level == 0 else FRONT
			var depth := roundi((front - previous.z - size.z * 0.5) / DEPTH_STEP)
			var target := nearest(placed, catalog, level, previous.x, size, depth)
			if not target.is_empty():
				placed[id] = target
				break
	return placed

static func valid(slots: Dictionary, dropped: Dictionary, catalog: Dictionary) -> bool:
	var occupied := {}
	for id in slots:
		if not id is String or not dropped.has(id) or not catalog.has(id) or not accepts(catalog[id]):
			return false
		var slot: Variant = slots[id]
		if not slot is Array or slot.size() not in [2, 3, 4]:
			return false
		var free_x := false
		if slot.size() == 4:
			if not slot[3] is String or slot[3] not in ["edge", "upright", "unit"]:
				return false
			free_x = slot[3] != "unit"
			if free_x and catalog[id].kind != "board":
				return false
		for i in mini(3, slot.size()):
			var field: Variant = slot[i]
			if typeof(field) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(field):
				return false
			if (i != 1 or not free_x) and field != int(field):
				return false
		var row := int(slot[0])
		var legacy := row >= HEIGHTS.size()
		if row < 0 or row >= HEIGHTS.size() + OLD_BOARD_HEIGHTS.size():
			return false
		if legacy and (slot.size() == 4 or catalog[id].kind != "board"):
			return false
		var size := _saved_size(catalog[id], slot)
		if not fits(size, row):
			return false
		if free_x:
			if absf(float(slot[1])) + size.x * 0.5 > WIDTH * 0.5 + 0.0001:
				return false
		else:
			var count := COLUMNS - span(size) + 1
			if not _uses_unit_sizes(slot):
				count = OLD_BOARD_COUNT if legacy else 21 - ceili(size.x / OLD_STEP - 0.0001)
			if slot[1] < 0 or slot[1] >= count:
				return false
		if slot.size() >= 3 and (slot[2] < 0 or slot[2] > max_depth(row, size)):
			return false
		var rect := _footprint(slot, size)
		if not occupied.has(row):
			var entries: Array[Rect2] = []
			occupied[row] = entries
		if not _clear(rect, occupied[row]):
			return false
		occupied[row].append(rect)
	return true

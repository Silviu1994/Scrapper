extends RefCounted

# Overlapping boards with white trim. The rows sit at the same heights on every panel, so the
# board lines run on from one panel to the next and round the corners.
const BOARD := "d2bf96"
const SHADE := "8a7450" # The shadow under each board, so the lines still show from the road.
const TRIM := "f0e9d8"
const BATTEN := "8a6a48"
const ROWS := 15
const BOTTOM := 0.01 # Where a panel starts, above the house floor.
# Heights above the house floor. A course starts at the foot and at the head of a window, so
# no board has to be notched round one.
const SKIRTING := 0.22
const FRIEZE := 2.92
const PITCH := (FRIEZE - SKIRTING) / ROWS
const LEAN := 0.012 # Each board stands this far out over the one below.
const THICK := 0.012
const LAP := 0.012
# Low on the second board and on the last but one, through the lowest and the highest batten.
const SCREW_HEIGHTS: Array[float] = [SKIRTING + PITCH * 13 + 0.035, SKIRTING + PITCH + 0.035]
const PROUD := 0.025 # Trim stands out this far in front of the boards.
const CASING := 0.09
const CORNER := 0.135
# Paint wears pale along the edge of every box. These hide that where two panels meet.
const FILLER := 0.02

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var hole := Rect2()
	if spec.has("opening"):
		hole = Rect2(Vector2(spec.opening_x, spec.opening_y) - spec.opening * 0.5, spec.opening)
	var finish: Dictionary = spec.get("finish", {})
	var floor_y := -size.y * 0.5 - BOTTOM
	for row in ROWS:
		_row(root, size, hole, floor_y + SKIRTING + row * PITCH, row > 0, spec.ends, finish.get("board", BOARD), finish.get("edge", SHADE))
	_battens(root, size, floor_y)
	var face := size.z * 0.5
	var foot := floor_y + SKIRTING + size.y * 0.5
	var head := size.y * 0.5 - floor_y - FRIEZE
	_band(root, size, (foot - size.y) * 0.5, foot, spec.ends)
	_band(root, size, (size.y - head) * 0.5, head, spec.ends)
	for side: int in spec.ends:
		_end(root, size, side, spec.ends[side])
	if spec.has("opening"):
		_window(root, hole, face, spec.opening.y > 0.5)

# The skirting, and the board under the eaves.
static func _band(root: Node3D, size: Vector3, middle: float, tall: float, ends: Dictionary) -> void:
	Geo.box(root, Vector3(size.x, tall, size.z + 0.008), Vector3(0, middle, 0.004), TRIM)
	for side: int in ends:
		if ends[side] == "joint":
			Geo.box(root, Vector3(FILLER, tall, 0.01),
					Vector3(side * (size.x - FILLER) * 0.5, middle, size.z * 0.5 + 0.004), TRIM)

# One course of boards, cut round the window.
static func _row(root: Node3D, size: Vector3, hole: Rect2, bottom: float, shade: bool, ends: Dictionary,
		paint: String, edge_paint: String) -> void:
	var half := size.x * 0.5
	var top := bottom + PITCH
	if not hole.has_area() or absf(hole.position.y - top) > 0.002:
		top += LAP
	for side: int in ends:
		if ends[side] == "joint":
			_board(root, size.z * 0.5 + 0.001, Vector2(half - FILLER, half) if side > 0 else Vector2(-half, FILLER - half),
					bottom, Vector2(bottom, top), paint)
	if not hole.has_area() or hole.position.y >= top - 0.002 or hole.end.y <= bottom + 0.002:
		_board(root, size.z * 0.5, Vector2(-half, half), bottom, Vector2(bottom, top), paint)
	else:
		_board(root, size.z * 0.5, Vector2(-half, hole.position.x), bottom, Vector2(bottom, top), paint)
		_board(root, size.z * 0.5, Vector2(hole.end.x, half), bottom, Vector2(bottom, top), paint)
		_board(root, size.z * 0.5, Vector2(hole.position.x, hole.end.x), bottom, Vector2(bottom, hole.position.y), paint)
		_board(root, size.z * 0.5, Vector2(hole.position.x, hole.end.x), bottom, Vector2(hole.end.y, top), paint)
	if not shade:
		return
	var runs := [Vector2(-half, half)]
	if hole.has_area() and bottom > hole.position.y + 0.002 and bottom - 0.008 < hole.end.y:
		runs = [Vector2(-half, hole.position.x), Vector2(hole.end.x, half)]
	for run: Vector2 in runs:
		if run.y - run.x > 0.005:
			Geo.box(root, Vector3(run.y - run.x, 0.008, 0.004),
					Vector3((run.x + run.y) * 0.5, bottom - 0.004, size.z * 0.5 - LEAN), edge_paint)

# `along` and `tall` bound the piece; the slope is that of the whole course starting at `bottom`.
static func _board(root: Node3D, face: float, along: Vector2, bottom: float, tall: Vector2, paint: String) -> void:
	if along.y - along.x < 0.005 or tall.y - tall.x < 0.005:
		return
	var middle := (tall.x + tall.y) * 0.5
	var front := face - LEAN * (middle - bottom) / PITCH
	Geo.box(root, Vector3(along.y - along.x, tall.y - tall.x, THICK),
			Vector3((along.x + along.y) * 0.5, middle, front - THICK * 0.5), paint,
			false, Vector3(-rad_to_deg(atan2(LEAN, PITCH)), 0, 0))

# The boards are nailed to three battens, and the battens are screwed to the wall.
static func _battens(root: Node3D, size: Vector3, floor_y: float) -> void:
	var deep := size.z - LEAN - THICK
	for height: float in [SCREW_HEIGHTS[1], 1.3, SCREW_HEIGHTS[0]]:
		Geo.box(root, Vector3(size.x - 0.02, 0.09, deep), Vector3(0, floor_y + height, (deep - size.z) * 0.5), BATTEN)

static func _end(root: Node3D, size: Vector3, side: int, kind: String) -> void:
	if kind == "joint":
		return
	var wide := CASING + 0.02 if kind == "casing" else CORNER
	var past := PROUD if kind == "outer_corner" else 0.0
	Geo.box(root, Vector3(wide + past, size.y + 0.002, size.z + PROUD),
			Vector3(side * (size.x - wide + past) * 0.5, 0, PROUD * 0.5), TRIM)

# Casing, glazing bars, a cap over the top and a sill that stands out.
static func _window(root: Node3D, hole: Rect2, face: float, glazed: bool) -> void:
	var middle := hole.get_center()
	var back := -face - 0.0025
	var deep := face + PROUD - back
	var z := (face + PROUD + back) * 0.5
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(CASING, hole.size.y, deep),
				Vector3(middle.x + side * (hole.size.x + CASING) * 0.5, middle.y, z), TRIM)
		Geo.box(root, Vector3(hole.size.x + CASING * 2, CASING, deep),
				Vector3(middle.x, middle.y + side * (hole.size.y + CASING) * 0.5, z), TRIM)
	if not glazed:
		return
	Geo.box(root, Vector3(0.035, hole.size.y, 0.03), Vector3(middle.x, middle.y, back + 0.017), TRIM)
	Geo.box(root, Vector3(hole.size.x, 0.035, 0.028), Vector3(middle.x, middle.y, back + 0.017), TRIM)
	Geo.box(root, Vector3(0.98, 0.04, deep + 0.025),
			Vector3(middle.x, hole.end.y + CASING + 0.02, z + 0.0125), TRIM)
	Geo.box(root, Vector3(0.98, 0.05, deep + 0.045),
			Vector3(middle.x, hole.position.y - 0.02, z + 0.0225), TRIM)

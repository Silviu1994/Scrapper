extends RefCounted

const INK := "243842"
const BONE := "e7d8b8"
const GLASS := "193645"
const AMBER := "eda634"
const RED := "b8482a"
const DECK := "485c61"

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.kind:
		"wall":
			if spec.get("upper", false):
				_clerestory(root, spec)
			else:
				_lower_panel(root, spec)
		"beam":
			_column(root, spec.size)
		"roof":
			_roof(root, spec)
		"floor":
			_landing(root, spec)
		"stairs":
			_flight(root, spec.size)

static func _lower_panel(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	Geo.box(root, size, Vector3.ZERO, spec.paint)
	for i in 11:
		Geo.box(root, Vector3(0.055, size.y - 0.18, size.z + 0.028),
			Vector3((i - 5) * size.x / 12, 0, 0), spec.paint)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(size.x, 0.11, size.z + 0.055),
			Vector3(0, side * (size.y - 0.11) / 2, 0), INK)
		Geo.box(root, Vector3(0.068, size.y - 0.22, size.z + 0.048),
			Vector3(side * (size.x - 0.068) / 2, 0, 0), INK)
	Geo.box(root, Vector3(size.x, 0.14, size.z + 0.059), Vector3(0, -0.83, 0), AMBER)
	var entry: Vector3 = spec.footprint.entry
	var pose: Transform3D = spec.footprint.pose
	var center: Vector3 = pose.affine_inverse() * spec.center
	if spec.edge != "front" or not is_equal_approx(center.x, entry.x + spec.footprint.spacing):
		return
	# The white mill mark and the arrows belong to the same removable sign panel.
	Geo.box(root, Vector3(2.6, 1.24, 0.05), Vector3(0, 0.24, face + 0.028), BONE)
	Geo.box(root, Vector3(2.52, 1.16, 0.02), Vector3(0, 0.24, face + 0.061), RED)
	Geo.label(root, "MILL  " + spec.bay, Vector3(0, 0.45, face + 0.076), 0.51, BONE)
	Geo.label(root, "STAIRS", Vector3(0.43, -0.07, face + 0.076), 0.21, BONE)
	for i in 3:
		for side: int in [-1, 1]:
			Geo.box(root, Vector3(0.16, 0.068, 0.01),
				Vector3(-0.94 + i * 0.25, -0.07 + side * 0.047, face + 0.077),
				BONE, false, Vector3(0, 0, side * 40))

# The upper shells face inward for access from the deck. Carry the pressed
# window frame straight through the skin so both views show the same grid.
static func _clerestory(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var depth := size.z + 0.064
	Geo.box(root, size, Vector3.ZERO, BONE)
	for i in 9:
		Geo.box(root, Vector3(0.058, 0.95, size.z + 0.024),
			Vector3((i - 4) * size.x / 10, -0.74, 0), BONE)
	Geo.box(root, Vector3(size.x - 0.19, 1.25, size.z + 0.036), Vector3(0, 0.41, 0), GLASS)
	for i in 6:
		Geo.box(root, Vector3(0.051, 1.25, depth), Vector3((i - 2.5) * (size.x - 0.19) / 5, 0.41, 0), INK)
	for i in [-1, 0, 1]:
		Geo.box(root, Vector3(size.x - 0.13, 0.055, depth + 0.004),
			Vector3(0, 0.41 + i * 0.625, 0), INK)
	Geo.box(root, Vector3(size.x, 0.22, depth), Vector3(0, -1.39, 0), RED)
	Geo.box(root, Vector3(size.x, 0.115, depth), Vector3(0, 1.442, 0), INK)

static func _column(root: Node3D, size: Vector3) -> void:
	Geo.box(root, Vector3(0.086, size.y, size.z), Vector3.ZERO, INK)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(size.x, size.y, 0.048), Vector3(0, 0, side * (size.z - 0.048) / 2), INK)
		Geo.box(root, Vector3(size.x, 0.155, size.z + 0.028), Vector3(0, side * (size.y - 0.155) / 2, 0), INK)
	Geo.box(root, Vector3(size.x, 0.24, size.z + 0.035), Vector3.ZERO, INK)
	for i in 4:
		Geo.box(root, Vector3(size.x, 0.078, size.z + 0.025), Vector3(0, 0.24 + i * 0.144 - size.y / 2, 0), AMBER)

# Both horizontal assemblies use local +Z down and +Y towards the entry.
static func _roof(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	Geo.box(root, size, Vector3.ZERO, INK)
	for i in 8:
		Geo.box(root, Vector3(0.06, size.y, 0.05),
			Vector3((i - 3.5) * size.x / 8, 0, -size.z / 2), DECK)
	var count := roundi(size.y / 1.5)
	for i in count:
		Geo.box(root, Vector3(size.x, 0.079, 0.067),
			Vector3(0, (i - count * 0.5) * 1.5 + 0.68, size.z / 2), DECK)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(size.x, 0.045, 0.14), Vector3(0, side * size.y / 2, -0.05), RED)
	_mark_seats(root, spec)

static func _mark_seats(root: Node3D, spec: Dictionary) -> void:
	for xy: Vector2 in spec.points:
		Geo.box(root, Vector3(0.36, 0.36, 0.018), Vector3(xy.x, xy.y, spec.size.z / 2),
			AMBER, false, Vector3(0, 0, 45))

static func _landing(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var hole: Vector2 = spec.footprint.stair_opening
	var end := (size.y - hole.y) * 0.5
	var span := (size.x - hole.x) * 0.5
	var top := -size.z * 0.5
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(size.x, end, size.z), Vector3(0, side * (hole.y + end) / 2, 0), DECK)
		Geo.box(root, Vector3(span, hole.y, size.z), Vector3(side * (hole.x + span) / 2, 0, 0), DECK)
		# A narrow raised seam and a painted line follow the actual cut edge.
		Geo.box(root, Vector3(0.08, hole.y, size.z + 0.044),
			Vector3(side * (hole.x + 0.08) / 2, 0, 0), INK)
		Geo.box(root, Vector3(0.105, hole.y, 0.012), Vector3(side * (hole.x / 2 + 0.16), 0, top), AMBER)
		Geo.box(root, Vector3(hole.x + 0.42, 0.14, 0.012), Vector3(0, side * (hole.y / 2 + 0.08), top), AMBER)
		Geo.box(root, Vector3(0.15, size.y, 0.08), Vector3(side * (size.x / 2 - 0.18), 0, -top), INK)
		# At the high end of the flight two chevrons point back down the stairs.
		for i in 2:
			Geo.box(root, Vector3(0.67, 0.11, 0.014),
				Vector3(side * 0.28, -hole.y / 2 - 0.55 - i * 0.41, top), BONE, false, Vector3(0, 0, side * -30))
	_mark_seats(root, spec)

static func _flight(root: Node3D, size: Vector3) -> void:
	var count := roundi(size.y / 0.1875)
	var run := size.z / count
	var rise := size.y / count
	# Finish the top step flush with the landing. The two base shoes
	# leave the middle of the flight clear of protruding service bolts.
	for i in count:
		var y := (i + 1) * rise - size.y / 2
		var z := size.z / 2 - (i + 0.5) * run
		Geo.box(root, Vector3(size.x - 0.15, 0.065, run), Vector3(0, y - 0.0325, z), DECK)
		Geo.box(root, Vector3(size.x - 0.15, 0.069, 0.057), Vector3(0, y - 0.0325, z + run / 2 - 0.023), AMBER)
	var angle := rad_to_deg(atan2(size.y, size.z))
	var length := Vector2(size.z, size.y).length()
	for side: int in [-1, 1]:
		var x := side * (size.x / 2 - 0.048)
		Geo.box(root, Vector3(0.096, 0.23, length - 0.13), Vector3(x, -0.025, 0), INK, false, Vector3(angle, 0, 0))
		Geo.box(root, Vector3(0.102, 0.028, length - 0.18), Vector3(x, 0.091, 0), AMBER, false, Vector3(angle, 0, 0))
		Geo.box(root, Vector3(0.39, 0.39, 0.16), Vector3(side * 0.65, 0.195 - size.y / 2, size.z / 2 - 0.08), RED)

extends RefCounted

const Table := preload("res://scripts/salvage/garden_table_art.gd")
const Case := preload("res://scripts/salvage/wardrobe_art.gd")
const Rails := preload("res://scripts/salvage/seating_frame_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const TUBE := 0.045
# Heights above the floor: the underside of the seat, and of the arm tubes.
const SEAT := 0.42
const ARM := 0.61
const TAB := Vector3(0.1, 0.008, 0.07)
# Where the seat screws go up, matching the seat's points in the recipe.
const SCREW_X := 0.5
const SCREW_Z: Array[float] = [-0.17, 0.21]

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"bench_frame":
			_frame(root, spec)
		"bench_seat":
			_seat(root, spec.size)
		"bench_back":
			_back(root, spec.size)

# Posts and arms first, then the rails under the seat, then the screw tabs.
static func collision(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	var floor_y := -size.y * 0.5
	var x := (size.x - TUBE) * 0.5
	var z := (size.z - TUBE) * 0.5
	var sections: Array[AABB] = []
	for side: int in [-1, 1]:
		sections.append(_box(Vector3(side * x, 0, -z), Vector3(TUBE, size.y, TUBE)))
		sections.append(_box(Vector3(side * x, floor_y + ARM * 0.5, z), Vector3(TUBE, ARM, TUBE)))
		sections.append(_box(Vector3(side * x, floor_y + ARM + TUBE * 0.5, TUBE * 0.5), Vector3(TUBE, TUBE, size.z - TUBE)))
	var rail := floor_y + SEAT - TUBE * 0.5
	for side: int in [-1, 1]:
		sections.append(_box(Vector3(side * x, rail, 0), Vector3(TUBE, TUBE, size.z - TUBE * 2)))
		sections.append(_box(Vector3(0, rail, side * z), Vector3(size.x - TUBE * 2, TUBE, TUBE)))
	# A middle rail stops the wide seat sagging.
	sections.append(_box(Vector3(0, rail, 0), Vector3(TUBE, TUBE, size.z - TUBE * 2)))
	for side: int in [-1, 1]:
		for at: float in SCREW_Z:
			sections.append(_box(Vector3(side * (x - TUBE * 0.5 - TAB.x * 0.5), floor_y + SEAT - TAB.y * 0.5, at), TAB))
	return sections

static func _frame(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var floor_y := -size.y * 0.5
	var sections := collision(spec)
	var steel := Rails._surface(Case._steel)
	var brass := Rails._surface(Case._brass)
	for i: int in [0, 3]:
		Table.post(steel, brass, sections[i], true)
		var upright := sections[i + 1]
		upright.size.y += 0.006 # Weld into the curved underside of the arm.
		Table.post(steel, brass, upright)
		_arm(steel, brass, sections[i + 2])
	for i in range(6, 11):
		var rail := sections[i]
		var weld := Vector3.RIGHT if rail.size.x > rail.size.z else Vector3.BACK
		Case._board(root, rail.size + weld * 0.006, rail.get_center(), Case._steel, 0.005)
	var front := sections[9]
	var trim := Vector3(0, front.end.y - 0.008, front.end.z)
	Rails._bar(brass, trim, Vector3.RIGHT, front.size.x - 0.01, 0.005, 0.003)
	Table.fitting(root, steel, Case._steel, "BenchFrame")
	Table.fitting(root, brass, Case._brass, "BrassTrim")
	for i in range(11, sections.size()):
		# Stop the front tabs where they meet the front crossbar.
		var tab := sections[i]
		tab.size.z = minf(tab.size.z, front.position.z - tab.position.z)
		Sol.plate(root, tab.size, tab.get_center(), Sol.STEEL, 0.002)
	for side: int in [-1, 1]:
		for at: float in SCREW_Z:
			Geo.drum(root, 0.009, 0.002, Vector3(side * SCREW_X, floor_y + SEAT - TAB.y, at), Sol.INK, Vector3.ZERO, 16)
	for hole: Vector3 in spec.get("holes", []):
		Geo.drum(root, 0.009, 0.002, Vector3(hole.x, hole.y, -size.z * 0.5), Sol.INK, Vector3(90, 0, 0), 16)
	Sol.tag(root, Vector3(0, front.get_center().y - 0.005, front.end.z + 0.001), 0.078, "P1")

# A shallow scoop for the elbow and a rolled nose over the front post.
static func _arm(steel: SurfaceTool, brass: SurfaceTool, section: AABB) -> void:
	var half := section.size.z * 0.5
	var at := section.get_center()
	Rails._sweep(steel, at, Vector3.BACK, [
		Vector4(-half - 0.004, 0.021, 0.021, 0),
		Vector4(-half + 0.04, 0.022, 0.022, 0),
		Vector4(-half * 0.15, 0.016, 0.019, -0.004),
		Vector4(half - 0.08, 0.021, 0.022, 0),
		Vector4(half - 0.012, 0.022, 0.022, 0),
		Vector4(half - 0.004, 0.019, 0.02, 0),
		Vector4(half, 0.014, 0.016, 0)])
	var cap := at + Vector3.BACK * (half - TUBE * 0.5) + Vector3.RIGHT * signf(at.x) * 0.021
	Rails._bar(brass, cap, Vector3.RIGHT, 0.003, 0.02, 0.02)

# Local +Z faces the frame on both loads. Short recessed hardwood keys
# link the slats so the seat and back each lift as a single piece.
static func _slats(root: Node3D, size: Vector3, count: int, gap: float, prefix: String) -> void:
	var width := (size.y - gap * (count - 1)) / count
	for i in count:
		var y := (i - (count - 1) * 0.5) * (width + gap)
		Table.plank(root, Vector3(size.x, width, size.z), Vector3.UP * y, prefix + str(i + 1), i + count)
		if i == 0:
			continue
		for side: int in [-1, 1]:
			var at := Vector3(side * (size.x * 0.5 - 0.092), y - (width + gap) * 0.5, 0)
			Case._board(root, Vector3(0.055, gap + 0.01, size.z * 0.42), at, Case._panel, 0.002)

static func _seat(root: Node3D, size: Vector3) -> void:
	_slats(root, size, 3, 0.009, "SeatSlat")

static func _back(root: Node3D, size: Vector3) -> void:
	_slats(root, size, 2, 0.014, "BackSlat")

static func _box(at: Vector3, size: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)

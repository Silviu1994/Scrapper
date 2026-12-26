extends RefCounted

const Furniture := preload("res://scripts/salvage/home_furniture_art.gd")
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
	for i in sections.size():
		# Posts and arms are dark, as are the rails. The tabs are bright steel.
		var tab := i >= sections.size() - 4
		Sol.plate(root, sections[i].size, sections[i].get_center(), Sol.STEEL if tab else Sol.IRON, 0.002 if tab else 0.008)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			var foot := Vector3(side * (size.x - TUBE) * 0.5, floor_y, end * (size.z - TUBE) * 0.5)
			Geo.box(root, Vector3(TUBE + 0.008, 0.03, TUBE + 0.008), foot + Vector3.UP * 0.015, Geo.RUBBER)
			Geo.box(root, Vector3(TUBE + 0.004, 0.02, TUBE + 0.004), foot + Vector3.UP * 0.12, Sol.ORANGE)
		# Empty holes in the tabs, seen once the seat screws are out.
		for at: float in SCREW_Z:
			Geo.drum(root, 0.009, 0.002, Vector3(side * SCREW_X, floor_y + SEAT - TAB.y, at), Sol.INK, Vector3.ZERO, 12)
	# And on the back of the posts, where the back was screwed on.
	for hole: Vector3 in spec.get("holes", []):
		Geo.drum(root, 0.009, 0.002, Vector3(hole.x, hole.y, -size.z * 0.5), Sol.INK, Vector3(90, 0, 0), 12)
	Sol.tag(root, Vector3(0, floor_y + SEAT - TUBE * 0.5, size.z * 0.5 - 0.003), 0.12, "P1")

# Three boards, front to back. Local Z is down.
static func _seat(root: Node3D, size: Vector3) -> void:
	var width := (size.y - 0.012) / 3.0
	for i in 3:
		Furniture._wood(root, Vector3(size.x, width, size.z), Vector3(0, (i - 1) * (width + 0.006), 0), 0.012)

# Two wide slats with a shadow line between them.
static func _back(root: Node3D, size: Vector3) -> void:
	Furniture._wood(root, size, Vector3.ZERO, 0.012)
	for face: int in [-1, 1]:
		Geo.box(root, Vector3(size.x - 0.04, 0.006, 0.001), Vector3(0, 0, face * size.z * 0.5), "5c3d28")

static func _box(at: Vector3, size: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)

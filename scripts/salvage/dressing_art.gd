extends RefCounted

# The dressing: three bays in one steel frame. Tall double doors at both ends,
# two small doors over five drawers in the middle.
const Sol := preload("res://scripts/salvage/sol_component.gd")
const Home := preload("res://scripts/salvage/home_furniture_art.gd")
const PAINT := "a8927c"
const HANDLE := "45484e"
const WALL := 0.03
# The two walls between the bays, from the middle.
const DIVIDER := 0.333
const DIVIDER_WIDTH := 0.02
const PLINTH := 0.08
# Where the screws of the tall doors sit, from the floor.
const HINGE_HEIGHTS := [0.33, 1.73]
# The steel rail the middle doors are screwed to, hidden by the top drawer.
const RAIL_HEIGHT := 0.84
# Screws along the lip under the middle doors, from the middle.
const RAIL_SCREWS := [-0.26, -0.08, 0.08, 0.26]
# The middle of the tall doors, in front of the middle of the frame.
const FRONT := 0.3
# The lip under the middle doors, in the part's own space.
const LIP_HEIGHT := 0.065
const LIP_DEPTH := 0.016
const LIP_Z := -0.017

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"dressing_drawers":
			_drawers(root, size)
		"middle_doors":
			_middle_doors(root, size)
		"left_doors", "right_doors":
			_tall_doors(root, size)
		"dressing_frame":
			_frame(root, size)

# The frame is open at the front, and the middle doors' lip is set back behind them.
static func collision(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	var half := size * 0.5
	var floor_y := -half.y
	var sections: Array[AABB] = []
	for side: int in [-1, 1]:
		sections.append(_box(Vector3(side * (half.x - WALL * 0.5), 0, 0), Vector3(WALL, size.y, size.z)))
		sections.append(_box(Vector3(side * DIVIDER, 0, -0.01), Vector3(DIVIDER_WIDTH, size.y, size.z - 0.02)))
	sections.append(_box(Vector3(0, half.y - 0.02, 0), Vector3(size.x, 0.04, size.z)))
	sections.append(_box(Vector3(0, floor_y + PLINTH * 0.5, -0.02), Vector3(size.x, PLINTH, size.z - 0.04)))
	sections.append(_box(Vector3(0, 0, -half.z + 0.006), Vector3(size.x, size.y, 0.012)))
	return sections

static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	if spec.key == "dressing_frame":
		return collision(spec)
	if spec.key != "middle_doors":
		return [_box(Vector3.ZERO, size)]
	var bottom := -size.y * 0.5
	return [
		_box(Vector3(0, LIP_HEIGHT * 0.5, size.z * 0.5 - 0.015), Vector3(size.x, size.y - LIP_HEIGHT, 0.03)),
		_box(Vector3(0, bottom + LIP_HEIGHT * 0.5, LIP_Z), Vector3(size.x, LIP_HEIGHT, LIP_DEPTH)),
	]

static func _box(at: Vector3, size: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)

# Five drawers in one load: a painted front with a handle, and an open tray behind it.
static func _drawers(root: Node3D, size: Vector3) -> void:
	var height := size.y / 5.0
	var front := size.z * 0.5 - 0.015
	var depth := size.z - 0.03
	var back := -size.z * 0.5
	var middle := back + depth * 0.5
	for row in 5:
		var floor_y := -size.y * 0.5 + row * height
		var y := floor_y + height * 0.5
		Geo.box(root, Vector3(size.x, height - 0.006, 0.03), Vector3(0, y, front), PAINT)
		Geo.box(root, Vector3(0.14, 0.016, 0.016), Vector3(0, y + 0.03, size.z * 0.5 + 0.008), HANDLE)
		Home._wood(root, Vector3(size.x - 0.05, 0.012, depth), Vector3(0, floor_y + 0.02, middle), 0.002)
		for side: int in [-1, 1]:
			Home._wood(root, Vector3(0.012, height - 0.07, depth), Vector3(side * (size.x * 0.5 - 0.031), y - 0.012, middle), 0.002)
		Home._wood(root, Vector3(size.x - 0.05, height - 0.07, 0.012), Vector3(0, y - 0.012, back + 0.006), 0.002)

static func _middle_doors(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	var height := size.y - LIP_HEIGHT
	var width := half.x - 0.003
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(width, height, 0.03), Vector3(side * (width * 0.5 + 0.002), LIP_HEIGHT * 0.5, half.z - 0.015), PAINT)
		Geo.box(root, Vector3(0.018, 0.17, 0.016), Vector3(side * 0.035, -half.y + LIP_HEIGHT + 0.13, half.z + 0.008), HANDLE)
	Geo.box(root, Vector3(size.x, LIP_HEIGHT, LIP_DEPTH), Vector3(0, -half.y + LIP_HEIGHT * 0.5, LIP_Z), Geo.STEEL)

# Two doors in one load, turned so local X is up and -Y is the right.
static func _tall_doors(root: Node3D, size: Vector3) -> void:
	var upright := Geo.group(root, Vector3.ZERO, "Doors")
	upright.basis = Basis(Vector3.BACK, -PI / 2)
	var width := size.y * 0.5 - 0.002
	for side: int in [-1, 1]:
		Geo.box(upright, Vector3(width, size.x, size.z), Vector3(side * (width * 0.5 + 0.002), 0, 0), PAINT)
		Geo.box(upright, Vector3(0.02, 1.05, 0.02), Vector3(side * 0.035, -0.28, size.z * 0.5 + 0.01), HANDLE)

# Painted steel: walls, a hat shelf and a rail in each end bay, shelves in the middle.
static func _frame(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	var floor_y := -half.y
	var sections := collision({"size": size})
	for i in sections.size():
		# Outer walls and top show from outside; the rest is bare steel.
		var outside := i == 0 or i == 2 or i == 4
		var paint: String = PAINT if outside else (Sol.STEEL if i == 6 else Sol.CREAM)
		if i != 5:
			Sol.plate(root, sections[i].size, sections[i].get_center(), paint, 0.004)
	Geo.box(root, Vector3(size.x, PLINTH, 0.02), Vector3(0, floor_y + PLINTH * 0.5, half.z - 0.05), PAINT)
	var bay := half.x - WALL - DIVIDER - DIVIDER_WIDTH * 0.5
	for side: int in [-1, 1]:
		var x := side * (DIVIDER + DIVIDER_WIDTH * 0.5 + bay * 0.5)
		Sol.plate(root, Vector3(bay, 0.02, size.z - 0.05), Vector3(x, floor_y + 1.66, -0.02), Sol.STEEL, 0.002)
		Geo.drum(root, 0.014, bay, Vector3(x, floor_y + 1.56, 0), "bfc7cb", Vector3(0, 0, 90))
		# Steel tabs for the tall doors: one edge on the outer wall, one on the divider.
		for edge: float in [half.x, DIVIDER]:
			for height: float in HINGE_HEIGHTS:
				var inward := -0.003 if is_equal_approx(edge, half.x) else 0.003
				var at := Vector3(side * (edge + inward), floor_y + height, FRONT - 0.015)
				Sol.plate(root, Vector3(0.006, 0.05, 0.06), at, Sol.IRON, 0.001)
				var face := Vector3(side * edge, floor_y + height, FRONT)
				Geo.drum(root, 0.009, 0.002, face, Sol.INK, Vector3(0, 0, 90), 12)
	var middle := DIVIDER * 2 - DIVIDER_WIDTH
	for height: float in [1.25, 1.62]:
		Sol.plate(root, Vector3(middle, 0.02, size.z - 0.07), Vector3(0, floor_y + height, -0.035), Sol.STEEL, 0.002)
	# The rail under the middle doors, with the holes their screws leave.
	Sol.plate(root, Vector3(middle, 0.05, 0.02), Vector3(0, floor_y + RAIL_HEIGHT, 0.255), Sol.IRON, 0.003)
	for x: float in RAIL_SCREWS:
		Geo.drum(root, 0.009, 0.002, Vector3(x, floor_y + RAIL_HEIGHT, 0.266), Sol.INK, Vector3(90, 0, 0), 12)
	# Runners for the five drawers.
	for side: int in [-1, 1]:
		for row in 5:
			var y := floor_y + PLINTH + 0.158 * row + 0.03
			Geo.box(root, Vector3(0.008, 0.012, 0.4), Vector3(side * (DIVIDER - DIVIDER_WIDTH * 0.5 - 0.004), y, 0.04), "bfc7cb")
	Sol.tag(root, Vector3(0, half.y - 0.14, -half.z + 0.016), 0.14, "R2")

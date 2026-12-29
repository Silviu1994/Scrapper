extends RefCounted

# The dressing: three bays in one steel frame. Tall double doors at both ends,
# two small doors over five drawers in the middle.
const Sol := preload("res://scripts/salvage/sol_component.gd")
const Storage := preload("res://scripts/salvage/storage_art.gd")
const Wardrobe := preload("res://scripts/salvage/wardrobe_art.gd")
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
			Storage.drawers(root, size, 5)
		"middle_doors":
			_middle_doors(root, size)
		"left_doors", "right_doors":
			Wardrobe.doors(root, size)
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

# The mounting lip sits just behind the top drawer. Its screw seats show
# once the bank is lifted, with a matching row of holes on the frame rail.
static func _middle_doors(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	var at := Vector3(0, LIP_HEIGHT * 0.5, half.z - 0.015)
	var pair := Geo.group(root, at, "UpperPair")
	pair.rotation.z = PI * 0.5
	Wardrobe.doors(pair, Vector3(size.y - LIP_HEIGHT, size.x, 0.03))
	Wardrobe._board(root, Vector3(size.x, LIP_HEIGHT, LIP_DEPTH),
			Vector3(0, -half.y + LIP_HEIGHT * 0.5, LIP_Z), Wardrobe._steel, 0.002)

static func _shelf(root: Node3D, size: Vector3, at: Vector3) -> void:
	var board := Wardrobe._board(root, size, at, Wardrobe._enamel, 0.004)
	board.name = "Shelf" + str(root.get_child_count())
	Wardrobe._board(root, Vector3(size.x, 0.027, 0.01), at + Vector3.BACK * size.z * 0.5, Wardrobe._steel, 0.003)

static func _frame(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	var floor_y := -half.y
	var sections := collision({"size": size})
	# Fit the visible boards between their neighbours. Keep the original
	# collision sections, which extend through the joints.
	var cap := sections[4]
	var back := sections[6]
	for i in sections.size():
		var board := sections[i]
		var finish: Material = Wardrobe._enamel if i in [1, 3, 6] else Wardrobe._steel
		if i in [1, 3, 6]:
			board.size.y -= cap.size.y
		if i in [5, 6]:
			board.position.x += WALL
			board.size.x -= WALL * 2
		if i in [1, 3, 5]:
			board.position.z += back.size.z
			board.size.z -= back.size.z
		if i in [1, 3]:
			board.position.y += PLINTH
			board.size.y -= PLINTH
		Wardrobe._board(root, board.size, board.get_center(), finish, 0.004)
	# A narrow raised crown and matching plinth surround the door leaves.
	for side: int in [-1, 1]:
		var y := half.y - 0.01 if side > 0 else floor_y + PLINTH * 0.5
		var height := 0.02 if side > 0 else PLINTH
		var depth := 0.036 if side > 0 else 0.076
		var edge := Vector3(0, y, half.z + 0.03)
		Wardrobe._board(root, Vector3(size.x, height, depth), edge + Vector3.FORWARD * depth * 0.5,
				Wardrobe._steel, 0.005)
		Wardrobe._board(root, Vector3(size.x - 0.024, 0.005, 0.002), edge, Wardrobe._brass, 0.001)
	var bay := half.x - WALL - DIVIDER - DIVIDER_WIDTH * 0.5
	for side: int in [-1, 1]:
		var x := side * (DIVIDER + DIVIDER_WIDTH * 0.5 + bay * 0.5)
		_shelf(root, Vector3(bay, 0.02, size.z - 0.05), Vector3(x, floor_y + 1.66, -0.02))
		var center := Vector3(x, floor_y + 1.56, 0)
		var bar := Geo.drum(root, 0.015, bay, center, Geo.rust(Sol.STEEL, true), Vector3(0, 0, 90))
		bar.material_override = Wardrobe._brass
		bar.name = "HangingRail" + str(root.get_child_count())
		for end: int in [-1, 1]:
			var socket := center + Vector3.RIGHT * end * (bay * 0.5 - 0.01)
			Wardrobe._board(root, Vector3(0.022, 0.074, 0.064), socket, Wardrobe._steel, 0.006)
		# Steel tabs for the tall doors: one edge on the outer wall, one on the divider.
		for edge: float in [half.x, DIVIDER]:
			for height: float in HINGE_HEIGHTS:
				var inward := -0.003 if is_equal_approx(edge, half.x) else 0.003
				var at := Vector3(side * (edge + inward), floor_y + height, FRONT - 0.015)
				Wardrobe._board(root, Vector3(0.006, 0.05, 0.06), at, Wardrobe._steel, 0.001)
				var face := Vector3(side * edge, floor_y + height, FRONT)
				Geo.drum(root, 0.009, 0.002, face, Sol.INK, Vector3(0, 0, 90), 12)
	var middle := DIVIDER * 2 - DIVIDER_WIDTH
	for height: float in [1.25, 1.62]:
		_shelf(root, Vector3(middle, 0.02, size.z - 0.07), Vector3(0, floor_y + height, -0.035))
	# The rail under the middle doors, with the holes their screws leave.
	Sol.plate(root, Vector3(middle, 0.05, 0.02), Vector3(0, floor_y + RAIL_HEIGHT, 0.255), Sol.IRON, 0.003)
	for x: float in RAIL_SCREWS:
		Geo.drum(root, 0.009, 0.002, Vector3(x, floor_y + RAIL_HEIGHT, 0.266), Sol.INK, Vector3(90, 0, 0), 12)
	Storage.runners(root, middle, floor_y + PLINTH, 0.158, 5, 0.069)
	Sol.tag(root, Vector3(0, half.y - 0.14, -half.z + 0.016), 0.14, "R2")

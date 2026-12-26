extends RefCounted

# Storage and kitchen pieces: wood fronts and tops over Sol steel.
const Sol := preload("res://scripts/salvage/sol_component.gd")
const Home := preload("res://scripts/salvage/home_furniture_art.gd")
const Modules := preload("res://scripts/salvage/device_module_art.gd")
const CHROME := "bfc7cb"
const WALL := 0.03
const POST := 0.04
const RAIL := 0.032
# Shelf heights from the middle of the bookshelf.
const SHELVES := [-0.75, -0.25, 0.25, 0.75]
# The TV cabinet's steel tabs: their outer face is where the screw heads sit.
const TAB_FACE := 0.696
const TAB := 0.006
# Faded covers.
const COVERS := ["8a4b3c", "4f6b64", "b08a4a", "55607a", "7a6f52", "a3654a", "cdbf9c"]

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"wardrobe_doors":
			_doors(root, size)
		"wardrobe_box":
			_wardrobe(root, size)
		"tv_doors":
			_tv_doors(root, size)
		"tv_top":
			# Turned so its end screws face left and right. Draw it flat, grain along the front.
			var board := Geo.group(root, Vector3.ZERO, "Board")
			board.basis = Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD)
			Home._wood(board, Vector3(size.y, size.x, size.z), Vector3.ZERO, 0.012)
		"tv_box":
			_tv_box(root, size)
		"counter_top", "chest_top":
			Home._wood(root, size, Vector3.ZERO, 0.012)
		"sink_top":
			_cut_top(root, size)
		"counter_box":
			_cabinet(root, size)
		"drawers":
			_drawers(root, size)
		"chest_box":
			_chest(root, size)
			Modules.lid_tabs(root, spec)
		"tap":
			Home._tap(root)
		"basin":
			Home._basin(root, size)
		"shelves":
			# The part stands on its side, so its local X is up.
			for height: float in SHELVES:
				Home._wood(root, Vector3(0.03, size.y, size.z - 0.02), Vector3(height, 0, 0), 0.006)
		"books_low", "books_high":
			_books(root, spec)
		"drawer":
			_drawer(root, size)
		"bedside_top":
			Home._wood(root, size, Vector3.ZERO, 0.008)
		"bedside_frame":
			_bedside(root, spec)
		"bookshelf_frame":
			var sections := collision(spec)
			for i in sections.size():
				Sol.plate(root, sections[i].size, sections[i].get_center(), Sol.IRON if i < 4 else Sol.CREAM, 0.004)
			Sol.tag(root, Vector3(0, size.y * 0.5 - 0.06, -size.z * 0.5 + 0.03), 0.12, "K1")

# The shelves are boards with room for the books between them, not one block.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	if spec.key != "shelves":
		return [_box(Vector3.ZERO, size)]
	var boards: Array[AABB] = []
	for height: float in SHELVES:
		boards.append(_box(Vector3(height, 0, 0), Vector3(0.03, size.y, size.z - 0.02)))
	return boards

# A row of spines with a gap, and two books laid flat on the low shelf or one
# slumped against the row on the high one. Each bookshelf gets its own mix.
static func _books(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var half := size * 0.5
	var mix := RandomNumberGenerator.new()
	mix.seed = hash(String(spec.get("object_id", "")) + String(spec.key))
	var low: bool = spec.key == "books_low"
	var x := -half.x if low else -0.11
	var end := 0.04 if low else half.x
	while x < end - 0.03:
		var thick := minf(mix.randf_range(0.03, 0.05), end - x)
		var tall := mix.randf_range(0.215, size.y)
		var deep := mix.randf_range(0.15, 0.18)
		var at := Vector3(x + thick * 0.5, -half.y + tall * 0.5, half.z - 0.01 - deep * 0.5)
		Geo.box(root, Vector3(thick - 0.003, tall, deep), at, COVERS[mix.randi() % COVERS.size()])
		Geo.box(root, Vector3(thick - 0.007, 0.022, 0.002), Vector3(at.x, -half.y + tall * 0.72, half.z - 0.009), Home.PILLOW)
		x += thick
	if low:
		for i in 2:
			Geo.box(root, Vector3(0.22 - i * 0.004, 0.038, 0.16), Vector3(half.x - 0.11, -half.y + 0.019 + i * 0.039, 0),
					COVERS[mix.randi() % COVERS.size()], false, Vector3(0, i * 9 - 4, 0))
	else:
		# Its top corner rests on the first book of the row.
		Geo.box(root, Vector3(0.036, 0.23, 0.165), Vector3(-0.175, -half.y + 0.117, 0),
				COVERS[mix.randi() % COVERS.size()], false, Vector3(0, 0, -20))

# Only the parts with open space inside need their own collision.
static func collision(spec: Dictionary) -> Array[AABB]:
	if spec.key == "tap":
		return Home.tap_sections()
	if spec.key == "bedside_frame":
		return _bedside_sections(spec.size)
	var size: Vector3 = spec.size
	var x := (size.x - POST) * 0.5
	var z := (size.z - POST) * 0.5
	var sections: Array[AABB] = []
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			sections.append(_box(Vector3(side * x, 0, end * z), Vector3(POST, size.y, POST)))
	for height: float in SHELVES:
		for side: int in [-1, 1]:
			sections.append(_box(Vector3(side * x, height, 0), Vector3(RAIL, 0.05, size.z - POST * 2)))
	for height: float in [-size.y * 0.5 + 0.06, size.y * 0.5 - 0.06]:
		sections.append(_box(Vector3(0, height, -z), Vector3(size.x - POST * 2, 0.06, 0.02)))
	return sections

# Posts, the rails the top is screwed through, the drawer runners, a shelf and a back brace.
static func _bedside_sections(size: Vector3) -> Array[AABB]:
	var sections: Array[AABB] = []
	var floor_y := -size.y * 0.5
	var x := (size.x - POST) * 0.5
	var z := (size.z - POST) * 0.5
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			sections.append(_box(Vector3(side * x, 0, end * z), Vector3(POST, size.y, POST)))
	for side: int in [-1, 1]:
		sections.append(_box(Vector3(side * x, size.y * 0.5 - 0.02, 0), Vector3(POST, 0.04, size.z - POST * 2)))
		sections.append(_box(Vector3(side * (x - 0.01), floor_y + 0.295, 0), Vector3(POST + 0.02, 0.03, size.z - POST * 2)))
	sections.append(_box(Vector3(0, floor_y + 0.11, 0), Vector3(size.x - POST * 2, 0.02, size.z - 0.04)))
	sections.append(_box(Vector3(0, floor_y + 0.25, -z), Vector3(size.x - POST * 2, 0.04, 0.02)))
	return sections

static func _bedside(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var sections := _bedside_sections(size)
	for i in sections.size():
		var center := sections[i].get_center()
		Sol.plate(root, sections[i].size, center, Sol.IRON if i < 4 else (Sol.CREAM if i < 8 else Sol.STEEL), 0.004)
		if i < 4:
			Geo.box(root, Vector3(POST + 0.008, 0.025, POST + 0.008), Vector3(center.x, -size.y * 0.5 + 0.0125, center.z), Geo.RUBBER)
	# Where the top screws went through the side rails.
	for tab: Dictionary in spec.get("lid_tabs", []):
		Geo.drum(root, 0.009, 0.002, tab.rim, Sol.INK, Vector3(0, 0, 90), 12)
	Sol.tag(root, Vector3(0, -size.y * 0.5 + 0.11, size.z * 0.5 - 0.02), 0.09, "N1")

# A front with a knob, on an open wooden box.
static func _drawer(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	Home._wood(root, Vector3(size.x, size.y, 0.022), Vector3(0, 0, half.z - 0.011), 0.006)
	var depth := size.z - 0.022
	for side: int in [-1, 1]:
		Home._wood(root, Vector3(0.014, size.y - 0.04, depth), Vector3(side * (half.x - 0.022), -0.01, -0.011), 0.003)
	Home._wood(root, Vector3(size.x - 0.044, size.y - 0.04, 0.014), Vector3(0, -0.01, -half.z + 0.007), 0.003)
	Home._wood(root, Vector3(size.x - 0.044, 0.012, depth), Vector3(0, -half.y + 0.022, -0.011), 0.003)
	Geo.drum(root, 0.018, 0.022, Vector3(0, 0, half.z + 0.011), CHROME, Vector3(90, 0, 0), 16)

static func _box(at: Vector3, size: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)

# Two doors in one load. The part is turned, so local X is up and -Y is the right.
static func _doors(root: Node3D, size: Vector3) -> void:
	var width := size.y * 0.5 - 0.004
	for side: int in [-1, 1]:
		Home._wood(root, Vector3(size.x, width, size.z), Vector3(0, side * (width * 0.5 + 0.004), 0), 0.008)
		Geo.box(root, Vector3(0.2, 0.022, 0.02), Vector3(0, side * 0.05, size.z * 0.5 + 0.008), CHROME)
		for height: float in [-0.75, 0.75]:
			Geo.box(root, Vector3(0.09, 0.04, 0.004), Vector3(height, side * (size.y * 0.5 - 0.022), size.z * 0.5 + 0.002), CHROME)

# Two doors in one load, turned like the wardrobe's: local X is up.
static func _tv_doors(root: Node3D, size: Vector3) -> void:
	var width := size.y * 0.5 - 0.003
	for side: int in [-1, 1]:
		Home._wood(root, Vector3(size.x, width, size.z), Vector3(0, side * (width * 0.5 + 0.003), 0), 0.008)
		Geo.box(root, Vector3(0.12, 0.022, 0.018), Vector3(0, side * 0.05, size.z * 0.5 + 0.007), CHROME)

# A low steel box on feet, open at the front and top. The tabs on its sides take the screws.
static func _tv_box(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	var floor_y := -half.y + 0.05
	var height := size.y - 0.05
	var middle := floor_y + height * 0.5
	for side: int in [-1, 1]:
		Sol.plate(root, Vector3(WALL, height, size.z), Vector3(side * (half.x - WALL * 0.5), middle, 0), Sol.CREAM, 0.006)
		Sol.plate(root, Vector3(size.x - WALL * 2, 0.03, WALL), Vector3(0, half.y - 0.015, side * (half.z - WALL * 0.5)), Sol.IRON, 0.004)
		for end: int in [-1, 1]:
			Geo.box(root, Vector3(0.05, 0.05, 0.05), Vector3(side * (half.x - 0.06), -half.y + 0.025, end * (half.z - 0.06)), Geo.RUBBER)
		var x := side * (TAB_FACE - TAB * 0.5)
		# Two tabs rise past each end of the top, two reach forward past each door.
		for z: float in [-0.18, 0.18]:
			# The box sits 15 mm behind the middle of the cabinet.
			var at := z + 0.015
			Sol.plate(root, Vector3(TAB, 0.08, 0.05), Vector3(x, half.y, at), Sol.STEEL, 0.001)
			Geo.drum(root, 0.009, 0.002, Vector3(side * TAB_FACE, half.y + 0.02, at), Sol.INK, Vector3(0, 0, 90), 12)
		for y: float in [-0.11, 0.11]:
			# The doors' middle is 25 mm above the box's.
			var at := y + 0.025
			Sol.plate(root, Vector3(TAB, 0.05, 0.05), Vector3(x, at, half.z + 0.015), Sol.STEEL, 0.001)
			Geo.drum(root, 0.009, 0.002, Vector3(side * TAB_FACE, at, half.z + 0.015), Sol.INK, Vector3(0, 0, 90), 12)
	Sol.plate(root, Vector3(size.x - WALL * 2, 0.03, size.z), Vector3(0, floor_y + 0.015, 0), Sol.IRON, 0.004)
	Sol.plate(root, Vector3(size.x - WALL * 2, height - 0.03, 0.012), Vector3(0, middle, -half.z + 0.006), Sol.STEEL, 0.002)
	Sol.plate(root, Vector3(WALL, height - 0.06, size.z - 0.02), Vector3(0, middle, -0.01), Sol.CREAM, 0.004)
	Sol.tag(root, Vector3(0, half.y - 0.015, half.z - 0.002), 0.09, "V1")

# An open steel box with a hat shelf and a hanging rail.
static func _wardrobe(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	for side: int in [-1, 1]:
		Sol.plate(root, Vector3(WALL, size.y, size.z), Vector3(side * (half.x - WALL * 0.5), 0, 0), Sol.CREAM, 0.006)
		Sol.plate(root, Vector3(size.x, WALL * 2, size.z), Vector3(0, side * (half.y - WALL), 0), Sol.IRON, 0.006)
	Sol.plate(root, Vector3(size.x - WALL * 2, size.y - WALL * 4, 0.012), Vector3(0, 0, -half.z + 0.006), Sol.STEEL, 0.002)
	Sol.plate(root, Vector3(size.x - WALL * 2, 0.02, size.z - 0.04), Vector3(0, half.y - 0.35, -0.01), Sol.STEEL, 0.002)
	Geo.drum(root, 0.014, size.x - WALL * 2, Vector3(0, half.y - 0.45, 0), CHROME, Vector3(0, 0, 90))
	Sol.tag(root, Vector3(0, half.y - 0.2, -half.z + 0.016), 0.14, "R1")

# A steel cabinet with two doors, open at the top for the worktop.
static func _cabinet(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	for side: int in [-1, 1]:
		Sol.plate(root, Vector3(WALL, size.y, size.z), Vector3(side * (half.x - WALL * 0.5), 0, 0), Sol.CREAM, 0.006)
		Sol.plate(root, Vector3(size.x - WALL * 2, 0.04, WALL), Vector3(0, half.y - 0.02, side * (half.z - WALL * 0.5)), Sol.IRON, 0.004)
		var door := half.x - WALL - 0.006
		var x := side * (door * 0.5 + 0.003)
		Sol.plate(root, Vector3(door, size.y - 0.16, 0.022), Vector3(x, 0.02, half.z - 0.011), Sol.CREAM, 0.006)
		Geo.box(root, Vector3(0.022, 0.16, 0.022), Vector3(side * 0.05, 0.2, half.z + 0.006), CHROME)
	Sol.plate(root, Vector3(size.x - WALL * 2, size.y - 0.1, 0.012), Vector3(0, 0, -half.z + 0.02), Sol.STEEL, 0.002)
	Sol.plate(root, Vector3(size.x - WALL * 2, 0.03, size.z - 0.04), Vector3(0, -half.y + 0.085, 0), Sol.STEEL, 0.002)
	Geo.box(root, Vector3(size.x - WALL * 2, 0.07, 0.02), Vector3(0, -half.y + 0.035, half.z - 0.06), Geo.RUBBER)
	Sol.tag(root, Vector3(0, half.y - 0.02, half.z - 0.002), 0.09, "K2")

# Three drawers in one load: a front with a handle, and an open tray behind it.
static func _drawers(root: Node3D, size: Vector3) -> void:
	var height := size.y / 3.0
	var front := size.z * 0.5 - 0.015
	var depth := size.z - 0.03
	var back := -size.z * 0.5
	var middle := back + depth * 0.5
	for row in 3:
		var floor_y := -size.y * 0.5 + row * height
		var y := floor_y + height * 0.5
		Home._wood(root, Vector3(size.x, height - 0.008, 0.03), Vector3(0, y, front), 0.008)
		Geo.box(root, Vector3(0.2, 0.022, 0.02), Vector3(0, y + 0.04, size.z * 0.5 + 0.008), CHROME)
		Home._wood(root, Vector3(size.x - 0.05, 0.012, depth), Vector3(0, floor_y + 0.03, middle), 0.002)
		for side: int in [-1, 1]:
			Home._wood(root, Vector3(0.014, height - 0.08, depth), Vector3(side * (size.x * 0.5 - 0.032), y - 0.015, middle), 0.002)
		Home._wood(root, Vector3(size.x - 0.05, height - 0.08, 0.014), Vector3(0, y - 0.015, back + 0.007), 0.002)

# A steel box on a plinth, open at the front and top, with a runner for each drawer.
static func _chest(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	for side: int in [-1, 1]:
		Sol.plate(root, Vector3(WALL, size.y, size.z), Vector3(side * (half.x - WALL * 0.5), 0, 0), Sol.CREAM, 0.006)
		Sol.plate(root, Vector3(size.x - WALL * 2, 0.04, WALL), Vector3(0, half.y - 0.02, side * (half.z - WALL * 0.5)), Sol.IRON, 0.004)
		for row in 3:
			var y := -half.y + 0.11 + row * 0.24
			Geo.box(root, Vector3(0.012, 0.016, size.z - 0.05), Vector3(side * (half.x - WALL - 0.006), y, 0), CHROME)
	Sol.plate(root, Vector3(size.x - WALL * 2, size.y - 0.07, 0.008), Vector3(0, 0.035, -half.z + 0.004), Sol.STEEL, 0.002)
	Sol.plate(root, Vector3(size.x - WALL * 2, 0.03, size.z), Vector3(0, -half.y + 0.085, 0), Sol.IRON, 0.004)
	Geo.box(root, Vector3(size.x - WALL * 2, 0.07, 0.02), Vector3(0, -half.y + 0.035, half.z - 0.05), Geo.RUBBER)
	Sol.tag(root, Vector3(0, half.y - 0.02, half.z - 0.002), 0.09, "D1")

# Four boards round the basin. Local Y points to the back.
static func _cut_top(root: Node3D, size: Vector3) -> void:
	var hole := Vector2(0.58, 0.48)
	for side: int in [-1, 1]:
		var wing := (size.x - hole.x) * 0.5
		Home._wood(root, Vector3(wing, size.y, size.z), Vector3(side * (size.x - wing) * 0.5, 0, 0), 0.01)
		var strip := (size.y - hole.y) * 0.5
		Home._wood(root, Vector3(hole.x + 0.02, strip, size.z), Vector3(0, side * (size.y - strip) * 0.5, 0), 0.004)

extends RefCounted

# Storage and kitchen pieces: wood fronts and tops over Sol steel.
const Sol := preload("res://scripts/salvage/sol_component.gd")
const TV := preload("res://scripts/salvage/tv_cabinet_art.gd")
const Bookshelf := preload("res://scripts/salvage/bookshelf_art.gd")
const Storage := preload("res://scripts/salvage/storage_art.gd")
const Bedside := preload("res://scripts/salvage/bedside_art.gd")
const Wardrobe := preload("res://scripts/salvage/wardrobe_art.gd")
const Home := preload("res://scripts/salvage/home_furniture_art.gd")
const Modules := preload("res://scripts/salvage/device_module_art.gd")
const CHROME := "bfc7cb"
const WALL := 0.03
const POST := 0.04
# Shelf heights from the middle of the bookshelf.
const SHELVES := [-0.75, -0.25, 0.25, 0.75]

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"wardrobe_doors":
			Wardrobe.doors(root, size)
		"wardrobe_box":
			Wardrobe.casing(root, spec, WALL)
		"tv_doors":
			TV.doors(root, size)
		"tv_top":
			TV.top(root, size)
		"tv_box":
			TV.casing(root, size, WALL)
		"chest_top":
			Storage.top(root, size)
		"counter_top":
			Home._wood(root, size, Vector3.ZERO, 0.012)
		"sink_top":
			_cut_top(root, size)
		"counter_box":
			_cabinet(root, size)
		"drawers":
			Storage.drawers(root, size, 3)
		"chest_box":
			Storage.chest(root, size, WALL)
			Modules.lid_tabs(root, spec)
		"tap":
			Home._tap(root)
		"basin":
			Home._basin(root, size)
		"shelves":
			Bookshelf.boards(root, part_sections(spec), SHELVES.size())
		"books_low", "books_high":
			Bookshelf.books(root, spec)
		"drawer":
			Bedside.drawer(root, size)
		"bedside_top":
			Bedside.top(root, size)
		"bedside_frame":
			Bedside.frame(root, spec, _bedside_sections(size))
		"bookshelf_frame":
			Bookshelf.frame(root, spec, collision(spec))

# The two rear battens join the shelf boards into a lift-out unit.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	if spec.key != "shelves":
		return [_box(Vector3.ZERO, size)]
	var boards: Array[AABB] = []
	for height: float in SHELVES:
		boards.append(_box(Vector3(height, 0, 0), Vector3(0.03, size.y, size.z - 0.02)))
	for side: int in [-1, 1]:
		boards.append(_box(Vector3(0, side * size.y / 3.0, -size.z * 0.5 + 0.025),
			Vector3(SHELVES.back() * 2 + 0.03, 0.044, 0.03)))
	return boards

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
			sections.append(_box(Vector3(side * x, height, 0), Vector3(POST, 0.05, size.z - POST * 2)))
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

static func _box(at: Vector3, size: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)

# A steel cabinet with two doors, open at the top for the worktop.
static func _cabinet(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	for side: int in [-1, 1]:
		Sol.plate(root, Vector3(WALL, size.y, size.z), Vector3(side * (half.x - WALL * 0.5), 0, 0), Sol.CREAM, 0.006)
		Sol.plate(root, Vector3(size.x - WALL * 2, 0.04, WALL), Vector3(0, half.y - 0.02, side * (half.z - WALL * 0.5)), Sol.IRON, 0.004)
		var door := half.x - WALL - 0.006
		var x := side * (door * 0.5 + 0.003)
		Sol.plate(root, Vector3(door, size.y - 0.16, 0.022), Vector3(x, 0.02, half.z - 0.011), Sol.CREAM, 0.006)
		Geo.box(root, Vector3(0.022, 0.16, 0.022), Vector3(side * 0.05, 0.2, half.z + 0.006), Geo.rust(CHROME, true))
	Sol.plate(root, Vector3(size.x - WALL * 2, size.y - 0.1, 0.012), Vector3(0, 0, -half.z + 0.02), Sol.STEEL, 0.002)
	Sol.plate(root, Vector3(size.x - WALL * 2, 0.03, size.z - 0.04), Vector3(0, -half.y + 0.085, 0), Sol.STEEL, 0.002)
	Geo.box(root, Vector3(size.x - WALL * 2, 0.07, 0.02), Vector3(0, -half.y + 0.035, half.z - 0.06), Geo.RUBBER)
	Sol.tag(root, Vector3(0, half.y - 0.02, half.z - 0.002), 0.09, "K2")

# Four boards round the basin. Local Y points to the back.
static func _cut_top(root: Node3D, size: Vector3) -> void:
	var hole := Vector2(0.58, 0.48)
	for side: int in [-1, 1]:
		var wing := (size.x - hole.x) * 0.5
		Home._wood(root, Vector3(wing, size.y, size.z), Vector3(side * (size.x - wing) * 0.5, 0, 0), 0.01)
		var strip := (size.y - hole.y) * 0.5
		Home._wood(root, Vector3(hole.x + 0.02, strip, size.z), Vector3(0, side * (size.y - strip) * 0.5, 0), 0.004)

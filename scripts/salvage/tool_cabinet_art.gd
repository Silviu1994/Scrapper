extends RefCounted

# The mine workshop's tall steel cabinet on four castors: two doors over a shelf, three drawers
# that lift out under them, and a back sheet screwed on behind.
const Sol := preload("res://scripts/salvage/sol_component.gd")
const DOOR_SKIN := 0.465
# The box's own middle is this high.
const MIDDLE := 0.9
const WHEEL := 0.08
# Where the box's walls start, over the castors.
const SILL := 0.19
# The drawers' middles, as the recipe places them, and how far under each its tray ends.
const DRAWERS := [0.33, 0.545, 0.76]
const TRAY := 0.096

# The box is hollow, so that what is inside stays in reach. The other parts are solid.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	if spec.key != "box":
		return [_box(Vector3.ZERO, spec.size)]
	var sections: Array[AABB] = []
	for side: int in [-1, 1]:
		sections.append(_at(Vector3(side * 0.485, 0.9825, -0.0035), Vector3(0.03, 1.585, 0.451)))
		for z: float in [-0.17, 0.17]:
			sections.append(_at(Vector3(side * 0.44, 0.095, z), Vector3(0.08, 0.19, 0.16)))
	sections.append(_at(Vector3(0, 1.785, -0.0035), Vector3(1.0, 0.03, 0.451)))
	sections.append(_at(Vector3(0, SILL + 0.015, -0.0035), Vector3(0.94, 0.03, 0.451)))
	sections.append(_at(Vector3(0, 0.872, -0.0035), Vector3(0.94, 0.026, 0.451)))
	return sections

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"left_door":
			_door(root, spec.size, -1, 0.0)
		"right_door":
			_door(root, spec.size, 1, 2.3)
		"shelf":
			_shelf(root, spec.size)
		"back":
			_back(root, spec.size)
		"box":
			_casing(root)
		_:
			_drawer(root, spec.size, {"top_drawer": 4.1, "middle_drawer": 5.9, "bottom_drawer": 7.4}[spec.key])

static func _box(at: Vector3, size: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)

# Measured from the floor, in the box's own space.
static func _at(at: Vector3, size: Vector3) -> AABB:
	return _box(at + Vector3.DOWN * MIDDLE, size)

# A cream front with rust of its own, so that no two show the same blotch.
static func _leaf(root: Node3D, size: Vector3, at: Vector3, seed: float) -> void:
	Geo.rounded_box(root, size, at, Geo.rust(Sol.CREAM), 0.006).set_instance_shader_parameter("rust_seed", seed)

# A vented leaf. Its two hinges reach over the box's post, where their screws go.
static func _door(root: Node3D, size: Vector3, side: int, seed: float) -> void:
	var middle := -side * (size.x - DOOR_SKIN) * 0.5
	_leaf(root, Vector3(DOOR_SKIN, size.y, size.z), Vector3(middle, 0, 0), seed)
	for i in 4:
		Geo.box(root, Vector3(0.22, 0.012, 0.004), Vector3(middle, 0.34 - i * 0.032, 0.0115), Geo.DARK)
	Sol.plate(root, Vector3(DOOR_SKIN - 0.05, 0.05, 0.004), Vector3(middle, -0.33, 0.01), Sol.ORANGE, 0.001)
	var grip := Vector3(-side * 0.205, -0.02, 0.032)
	Geo.box(root, Vector3(0.022, 0.19, 0.016), grip, Geo.DARK)
	for end: int in [-1, 1]:
		Geo.box(root, Vector3(0.022, 0.022, 0.024), grip + Vector3(0, end * 0.084, -0.012), Geo.DARK)
	for height: float in [-0.3, 0.3]:
		Sol.plate(root, Vector3(0.034, 0.09, 0.02), Vector3(side * 0.232, height, 0), Sol.IRON, 0.002)
		Geo.drum(root, 0.008, 0.1, Vector3(side * 0.214, height, 0.012), Geo.EDGE, Vector3.ZERO, 10)
	if side > 0:
		Sol.tag(root, Vector3(middle, 0.17, 0.012), 0.12, "M7")

static func _shelf(root: Node3D, size: Vector3) -> void:
	Sol.plate(root, Vector3(size.x, 0.014, size.z), Vector3(0, -0.005, 0), Sol.STEEL, 0.004)
	Sol.plate(root, Vector3(size.x, size.y, 0.016), Vector3(0, 0, size.z * 0.5 - 0.008), Sol.IRON, 0.004)
	Sol.plate(root, Vector3(size.x, size.y, 0.012), Vector3(0, 0, -size.z * 0.5 + 0.006), Sol.STEEL, 0.003)

# An open steel tray behind a cream front with a long grip.
static func _drawer(root: Node3D, size: Vector3, seed: float) -> void:
	var front := size.z * 0.5 - 0.011
	_leaf(root, Vector3(size.x, size.y - 0.008, 0.022), Vector3(0, 0, front), seed)
	Geo.box(root, Vector3(0.36, 0.022, 0.016), Vector3(0, 0.045, front + 0.028), Geo.DARK)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.02, 0.022, 0.02), Vector3(side * 0.17, 0.045, front + 0.018), Geo.DARK)
	Sol.plate(root, Vector3(0.11, 0.04, 0.004), Vector3(-0.3, -0.045, front + 0.012), Sol.ORANGE, 0.001)
	var depth := size.z - 0.03
	var z := -0.015
	for side: int in [-1, 1]:
		Sol.plate(root, Vector3(0.014, 0.13, depth), Vector3(side * (size.x * 0.5 - 0.027), 0.065 - TRAY, z), Sol.IRON, 0.002)
	Sol.plate(root, Vector3(size.x - 0.06, 0.13, 0.012), Vector3(0, 0.065 - TRAY, -size.z * 0.5 + 0.006), Sol.IRON, 0.002)
	Sol.plate(root, Vector3(size.x - 0.05, 0.012, depth), Vector3(0, 0.006 - TRAY, z), Sol.STEEL, 0.002)

static func _back(root: Node3D, size: Vector3) -> void:
	Sol.plate(root, size, Vector3.ZERO, Sol.IRON, 0.004)
	for x: float in [-0.25, 0.0, 0.25]:
		Sol.plate(root, Vector3(0.05, size.y - 0.16, 0.004), Vector3(x, 0, size.z * 0.5), Sol.STEEL, 0.001)

static func _casing(root: Node3D) -> void:
	var wall := 1.775 - SILL
	var half_way := SILL + wall * 0.5 - MIDDLE
	for side: int in [-1, 1]:
		var x := side * 0.485
		Sol.plate(root, Vector3(0.028, wall, 0.44), Vector3(x, half_way, -0.0035), Sol.CREAM, 0.006)
		for z: float in [-0.214, 0.207]:
			Sol.plate(root, Vector3(0.035, wall, 0.03), Vector3(side * 0.4825, half_way, z), Sol.STEEL, 0.004)
		# Each drawer's tray rides on a runner under each side.
		for level: float in DRAWERS:
			_named(Geo.box(root, Vector3(0.05, 0.012, 0.39),
					Vector3(side * 0.45, level - TRAY - 0.006 - MIDDLE, -0.005), Geo.EDGE), "Runner")
		# A ledge for the shelf.
		_named(Geo.box(root, Vector3(0.045, 0.012, 0.36), Vector3(side * 0.4525, 1.3215 - MIDDLE, -0.01), Geo.EDGE), "Ledge")
		# Holes left by the doors and the back, under their screws.
		for height: float in [1.03, 1.63]:
			Geo.drum(root, 0.008, 0.001, Vector3(side * 0.483, height - MIDDLE, 0.2224), Geo.DARK, Vector3(90, 0, 0), 12)
		for height: float in [0.24, 1.74]:
			Geo.drum(root, 0.008, 0.001, Vector3(side * 0.48, height - MIDDLE, -0.2294), Geo.DARK, Vector3(90, 0, 0), 12)
		for z: float in [-0.17, 0.17]:
			_castor(root, Vector3(side * 0.44, -MIDDLE, z))
	Sol.plate(root, Vector3(1.0, 0.03, 0.451), Vector3(0, 1.785 - MIDDLE, -0.0035), Sol.STEEL, 0.008)
	Sol.plate(root, Vector3(0.94, 0.018, 0.006), Vector3(0, 1.785 - MIDDLE, 0.223), Sol.ORANGE, 0.001)
	Sol.plate(root, Vector3(0.94, 0.03, 0.451), Vector3(0, SILL + 0.015 - MIDDLE, -0.0035), Sol.IRON, 0.005)
	Sol.plate(root, Vector3(0.94, 0.026, 0.451), Vector3(0, 0.872 - MIDDLE, -0.0035), Sol.STEEL, 0.004)

# What carries something keeps a name of its own, so it stays a mesh that can be found.
static func _named(mesh: MeshInstance3D, title: String) -> void:
	mesh.name = title + str(mesh.get_index())

# A swivel plate, a fork and a fat rubber wheel, standing on the floor at `foot`.
static func _castor(root: Node3D, foot: Vector3) -> void:
	Sol.plate(root, Vector3(0.1, 0.012, 0.12), foot + Vector3.UP * (SILL - 0.006), Sol.IRON, 0.003)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.01, 0.105, 0.06), foot + Vector3(side * 0.035, 0.127, 0), Geo.STEEL)
	var hub := foot + Vector3.UP * WHEEL
	_named(Geo.drum(root, WHEEL, 0.056, hub, Geo.RUBBER, Vector3(0, 0, 90), 24), "Wheel")
	Geo.drum(root, 0.042, 0.062, hub, Geo.STEEL, Vector3(0, 0, 90), 16)
	Geo.drum(root, 0.016, 0.09, hub, Geo.EDGE, Vector3(0, 0, 90), 10)

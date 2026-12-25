extends RefCounted

# A floor boiler: a cast iron heat exchanger on a steel stand, closed in by sheets.
const Sol := preload("res://scripts/salvage/sol_component.gd")
const Modules := preload("res://scripts/salvage/device_module_art.gd")
const AXIS := Vector3(90, 0, 0)

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"lid": _sheet(root, size, Sol.CREAM)
		"console": _console(root, size)
		"door": _door(root, size)
		"back": _back(root, size)
		"left", "right": _side(root, size)
		"frame": _frame(root, spec)

# Solid only where there is steel, so the tool reaches inside once a sheet is off.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	if spec.key != "frame":
		return [_box(Vector3.ZERO, size)]
	var sections: Array[AABB] = [_box(Vector3(0, -0.715, 0), Vector3(0.7, 0.04, 0.6)),
		_box(Vector3(0, -0.005, -0.075), Vector3(0.46, 0.78, 0.25))]
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			sections.append(_box(Vector3(x * 0.305, 0.02, z * 0.255), Vector3(0.03, 1.43, 0.03)))
	return sections

static func _box(center: Vector3, size: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)

static func _sheet(root: Node3D, size: Vector3, color: String) -> void:
	Sol.plate(root, size, Vector3.ZERO, color, 0.008)

static func _side(root: Node3D, size: Vector3) -> void:
	_sheet(root, size, Sol.CREAM)
	Sol.plate(root, Vector3(size.x - 0.11, 0.05, 0.004), Vector3(0, 0.3, size.z * 0.5 - 0.001), Sol.ORANGE, 0.001)

static func _console(root: Node3D, size: Vector3) -> void:
	_sheet(root, size, Sol.CREAM)
	var face := size.z * 0.5
	Sol.plate(root, Vector3(0.5, 0.21, 0.006), Vector3(0, 0, face), Sol.IRON, 0.006)
	# A temperature gauge, a flame lamp and the thermostat dial.
	Geo.drum(root, 0.058, 0.008, Vector3(-0.14, 0.015, face + 0.004), Sol.STEEL, AXIS, 32)
	Geo.drum(root, 0.048, 0.002, Vector3(-0.14, 0.015, face + 0.009), "eee6cf", AXIS, 32)
	Geo.box(root, Vector3(0.006, 0.042, 0.002), Vector3(-0.128, 0.027, face + 0.011), Sol.ORANGE, false, Vector3(0, 0, -35))
	Geo.drum(root, 0.016, 0.012, Vector3(0, 0.015, face + 0.007), Sol.ORANGE, AXIS, 16)
	Geo.drum(root, 0.046, 0.026, Vector3(0.14, 0.015, face + 0.014), Sol.CREAM, AXIS, 24)
	Geo.box(root, Vector3(0.008, 0.038, 0.004), Vector3(0.14, 0.033, face + 0.028), Sol.INK)
	Sol.tag(root, Vector3(0, -0.068, face + 0.004), 0.13, "B1")

static func _door(root: Node3D, size: Vector3) -> void:
	_sheet(root, size, Sol.CREAM)
	var face := size.z * 0.5
	Sol.plate(root, Vector3(size.x - 0.16, 0.05, 0.004), Vector3(0.02, 0.45, face - 0.001), Sol.ORANGE, 0.001)
	# Air for the burner comes in through the slots, level with its fan.
	Sol.plate(root, Vector3(0.34, 0.2, 0.004), Vector3(0, -0.16, face - 0.001), Sol.STEEL, 0.001)
	for i in 5:
		Geo.box(root, Vector3(0.28, 0.012, 0.004), Vector3(0, -0.23 + i * 0.035, face + 0.002), Sol.INK)
	# A round sight glass onto the flame, and the handle.
	Geo.drum(root, 0.045, 0.012, Vector3(0, 0.12, face + 0.004), Sol.STEEL, AXIS, 24)
	Geo.drum(root, 0.03, 0.004, Vector3(0, 0.12, face + 0.011), Sol.INK, AXIS, 24)
	Sol.plate(root, Vector3(0.026, 0.16, 0.022), Vector3(0.28, 0.02, face + 0.018), Sol.IRON, 0.008)
	for y: float in [-0.4, 0.4]:
		Geo.drum(root, 0.014, 0.1, Vector3(-size.x * 0.5 + 0.012, y, face + 0.006), Sol.STEEL, Vector3.ZERO, 12)

static func _back(root: Node3D, size: Vector3) -> void:
	_sheet(root, size, Sol.STEEL)
	var face := size.z * 0.5
	for i in 6:
		Geo.box(root, Vector3(0.34, 0.012, 0.004), Vector3(0, -0.6 + i * 0.035, face), Sol.INK)
	Sol.tag(root, Vector3(0, 0.45, face), 0.16, "B1")

static func _frame(root: Node3D, spec: Dictionary) -> void:
	# The stand: a base plate, four posts and two rails.
	Sol.plate(root, Vector3(0.7, 0.04, 0.6), Vector3(0, -0.715, 0), Sol.IRON, 0.008)
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			Geo.box(root, Vector3(0.03, 1.43, 0.03), Vector3(x * 0.305, 0.02, z * 0.255), Sol.STEEL)
		Geo.box(root, Vector3(0.02, 0.02, 0.48), Vector3(x * 0.305, 0.72, 0), Sol.STEEL)
		# The exchanger stands on two legs, clear of the pump.
		Geo.box(root, Vector3(0.04, 0.36, 0.04), Vector3(x * 0.19, -0.53, -0.02), Sol.IRON)
	# Cast iron sections bolted together side by side.
	for i in 5:
		Sol.plate(root, Vector3(0.084, 0.78, 0.25), Vector3((i - 2) * 0.092, -0.005, -0.075), Sol.IRON, 0.025)
	Geo.drum(root, 0.012, 0.48, Vector3(0, 0.3, -0.2), Sol.STEEL, Vector3(0, 0, 90), 12)
	Geo.drum(root, 0.085, 0.1, Vector3(0, 0.43, -0.1), Sol.STEEL, Vector3.ZERO, 24)
	Geo.drum(root, 0.07, 0.01, Vector3(0, 0.482, -0.1), Sol.INK, Vector3.ZERO, 24)
	# The plate the burner flange bolts to.
	Sol.plate(root, Vector3(0.36, 0.34, 0.012), Vector3(0, -0.175, 0.046), Sol.STEEL, 0.004)
	# Return pipe down into the pump and on to the floor.
	for run: Array in [[-0.415, 0.09], [-0.67, 0.05]]:
		Geo.drum(root, 0.028, run[1], Vector3(0.1, run[0], -0.14), Sol.COPPER, Vector3.ZERO, 16)
	Geo.drum(root, 0.04, 0.016, Vector3(0.1, -0.452, -0.14), Sol.BRASS, Vector3.ZERO, 12)
	Geo.drum(root, 0.04, 0.016, Vector3(0.1, -0.648, -0.14), Sol.BRASS, Vector3.ZERO, 12)
	# A bar behind the board, and the bracket that holds the pump.
	Geo.box(root, Vector3(0.62, 0.04, 0.012), Vector3(0, 0.58, 0.198), Sol.STEEL)
	for x: int in [-1, 1]:
		Geo.box(root, Vector3(0.02, 0.04, 0.066), Vector3(x * 0.305, 0.58, 0.225), Sol.STEEL)
	Geo.box(root, Vector3(0.42, 0.035, 0.012), Vector3(0.0, -0.545, -0.028), Sol.STEEL)
	# Threaded seats stay behind when a part is lifted out.
	for mount: Dictionary in spec.get("brackets", []):
		var pose: Transform3D = mount.pose
		for point: Vector2 in mount.points:
			var at := pose * Vector3(point.x, point.y, 0)
			Geo.drum(root, 0.022, 0.016, at - pose.basis.z * 0.005, "9cb3b8", AXIS, 12)
			Geo.drum(root, 0.009, 0.003, at + pose.basis.z * 0.003, Sol.INK, AXIS, 12)
	Modules.lid_tabs(root, spec)

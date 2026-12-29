extends RefCounted

const Washer := preload("res://scripts/salvage/washer_art.gd")
const Form := preload("res://scripts/salvage/fridge_interior_art.gd")
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Breaker := preload("res://scripts/salvage/breaker_bank_art.gd")
const AXIS := Vector3(90, 0, 0)
const ENAMEL := "dfc8a9"
const IRON := "3d3731"
const STEEL := "8d8478"
const INK := "231f1b"
const ORANGE := "db5d16"
const BACKPLATE_FACE := -0.162
const STRIPE_HEIGHT := 1.633
static var _enamel := Geo.rust_material(ENAMEL)
static var _iron := Geo.rust_material(IRON, true)
static var _gasket := Geo.material("312923")

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"door": _door(root, spec)
		"top": _cap(root)
		"left", "right", "rear": _sheet(root, spec)
		"frame": _frame(root, spec)

static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	match spec.key:
		"door":
			return [_box(Vector3(0, 0, -0.013), Vector3(0.858, size.y, 0.028)),
				_box(Vector3(0, 0, 0.0105), Vector3(0.858, size.y, 0.033))]
		"frame":
			return [
				_ground_box(Vector3(0, 0.122, 0), Vector3(0.998, 0.244, 0.50)),
				_ground_box(Vector3(0, 1.071, -0.179), Vector3(0.906, 1.65, 0.034)),
				_ground_box(Vector3(-0.470, 1.07, 0.188), Vector3(0.053, 1.654, 0.120)),
				_ground_box(Vector3(0.470, 1.07, 0.188), Vector3(0.053, 1.654, 0.120)),
				_ground_box(Vector3(0, 1.950, 0.191), Vector3(0.85, 0.094, 0.115)),
				_ground_box(Vector3(0, 0.282, 0.187), Vector3(0.87, 0.074, 0.121)),
				_ground_box(Vector3(-0.469, 1.07, -0.184), Vector3(0.061, 1.65, 0.090)),
				_ground_box(Vector3(0.469, 1.07, -0.184), Vector3(0.061, 1.65, 0.090)),
			]
	return [_box(Vector3.ZERO, size)]

static func _box(center: Vector3, size: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)

static func _ground_box(at: Vector3, size: Vector3) -> AABB:
	return _box(at - Vector3.UP, size)

static func _steel(root: Node3D, label: String, size: Vector3, at: Vector3, color := STEEL,
		radius := 0.005) -> MeshInstance3D:
	var panel := Geo.rounded_box(root, size, at, color, radius)
	panel.name = label
	panel.material_override = Geo.rust_material(color, true)
	return panel

static func _sheet(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	Washer._skin(root, "CabinetSheet", size, 0.014, Vector2(0.005, 0.004), Vector3.ZERO, _enamel)
	if spec.key == "rear":
		for edge: float in [-1.0, 1.0]:
			_steel(root, "SheetReturn", Vector3(0.032, size.y - 0.049, 0.012),
				Vector3(edge * 0.449, 0, -0.009))
		return
	# The painted identification band follows the cabinet side at the same
	# height as the stripe on the narrow front returns.
	Geo.box(root, Vector3(size.x - 0.005, 0.061, 0.001),
		Vector3(0, STRIPE_HEIGHT - 1.0675, size.z * 0.5), Geo.rust(ORANGE))

static func _cap(root: Node3D) -> void:
	# One formed cap wraps over both shoulders. Its screws go through the
	# rear flange into the top crossmember, leaving the crown uninterrupted.
	const RADIUS := 0.108
	var contour := PackedVector2Array([Vector2(-0.5, -0.054), Vector2(0.5, -0.054)])
	for edge: int in [1, -1]:
		for i in 13:
			var angle := (i / 12.0 + (0.0 if edge > 0 else 1.0)) * PI / 2.0
			var curve := Vector2.from_angle(angle) * RADIUS
			if i == 0 and edge > 0 or i == 12 and edge < 0:
				continue
			contour.append(Vector2(edge * (0.5 - RADIUS) + curve.x, -0.054 + curve.y))
	var crown := Geo.prism(root, contour, -0.223, 0.223, ENAMEL)
	crown.name = "FormedCrown"
	crown.rotation.y = PI / 2.0
	crown.material_override = _enamel

static func _door(root: Node3D, spec: Dictionary) -> void:
	var face: float = spec.size.z * 0.5
	var skin_size := Vector3(0.858, spec.size.y, spec.size.z)
	Washer._skin(root, "EnamelDoor", skin_size, 0.074, Vector2(0.009, 0.007), Vector3.ZERO, _enamel)
	Washer._skin(root, "DoorStiffener", Vector3(0.764, 1.48, 0.013), 0.052,
		Vector2(0.004, 0.003), Vector3(0, 0, -0.025), _iron)
	for pt: Vector2 in spec.points:
		_steel(root, "DoorHingeLeaf", Vector3(0.056, 0.143, 0.023),
			Vector3(pt.x, pt.y, -0.013), IRON, 0.009)
		Geo.drum(root, 0.015, 0.144, Vector3(pt.x - 0.022, pt.y, 0.002), Geo.rust(IRON, true), Vector3.ZERO, 24)
	Sol.badge(root, Vector3(0.069, 0.567, face + 0.001), 0.194)
	_latch(root, Vector3(0.300, 0.104, face))
	_isolator(root, Vector3(0.187, -0.253, face))
	_warning(root, Vector3(0.187, -0.523, face + 0.002))

static func _latch(root: Node3D, at: Vector3) -> void:
	# A folded rim surrounds the shadowed finger pocket.
	var recess: Array[Vector4] = [
		Vector4(0.062, -0.122, 0.122, 0), Vector4(0.062, -0.122, 0.122, 0.012),
		Vector4(0.055, -0.115, 0.115, 0.019), Vector4(0.038, -0.092, 0.092, 0.019),
		Vector4(0.032, -0.086, 0.086, 0.004)]
	Form._mold(root, "RecessedPullRim", recess, 0.022, _iron).position = at
	Geo.rounded_box(root, Vector3(0.066, 0.173, 0.005), at + Vector3.BACK * 0.003, INK, 0.002)
	Geo.rounded_box(root, Vector3(0.043, 0.125, 0.006), at + Vector3.BACK * 0.007, "49403a", 0.003)

static func _isolator(root: Node3D, at: Vector3) -> void:
	var knob := Geo.group(root, at, "RotaryIsolator")
	Geo.rounded_box(knob, Vector3(0.181, 0.181, 0.019), Vector3.BACK * 0.007, "bc7c31", 0.009)
	Geo.drum(knob, 0.081, 0.017, Vector3.BACK * 0.021, "692e16", AXIS, 40)
	Geo.drum(knob, 0.073, 0.018, Vector3.BACK * 0.034, ORANGE, AXIS, 40)
	Geo.rounded_box(knob, Vector3(0.033, 0.124, 0.024), Vector3.BACK * 0.048, "ef751e", 0.010)
	Geo.box(knob, Vector3(0.006, 0.032, 0.002), Vector3(0, 0.032, 0.061), "ffcf83")

static func _warning(root: Node3D, at: Vector3) -> void:
	var triangle := Geo.group(root, at, "ElectricalWarning")
	for layer in 2:
		var scale_factor := 1.0 - layer * 0.17
		var points := PackedVector2Array([Vector2(-0.077, -0.053), Vector2(0.077, -0.053), Vector2(0, 0.077)])
		for i in points.size():
			points[i] *= scale_factor
		var plate := Geo.prism(triangle, points, -0.002, 0.002, INK if layer == 0 else "edb634")
		plate.rotation.y = PI / 2.0
		plate.position.z = 0.003 * layer
	Geo.box(triangle, Vector3(0.014, 0.043, 0.002), Vector3(0.004, 0.023, 0.007), INK, false, Vector3(0, 0, -23))
	Geo.box(triangle, Vector3(0.031, 0.010, 0.002), Vector3(0.004, 0.002, 0.007), INK)
	Geo.box(triangle, Vector3(0.011, 0.048, 0.002), Vector3(0.002, -0.015, 0.007), INK, false, Vector3(0, 0, -32))

static func _frame(root: Node3D, spec: Dictionary) -> void:
	var chassis := Geo.group(root, Vector3.DOWN, "Chassis")
	_plinth(chassis)
	_bezel(chassis)
	_steel(chassis, "ServiceBackplate", Vector3(0.904, 1.650, 0.029), Vector3(0, 1.071, -0.1765), "4e4540")
	for edge: float in [-1.0, 1.0]:
		for depth: float in [-0.193, 0.164]:
			_steel(chassis, "Upright", Vector3(0.055, 1.65, 0.060), Vector3(edge * 0.454, 1.072, depth), "514942")
		for height: float in [0.286, 1.861]:
			_steel(chassis, "SideCrossmember", Vector3(0.058, 0.060, 0.391),
				Vector3(edge * 0.456, height, -0.019), "514942")
	_steel(chassis, "CapCrossmember", Vector3(0.828, 0.099, 0.033), Vector3(0, 1.939, -0.214), "514942")
	_mounts(root, spec.brackets)
	_harness(chassis)

static func _bezel(root: Node3D) -> void:
	var face: Array[Vector4] = [
		Vector4(0.500, 0.244, 2.000, 0.176), Vector4(0.500, 0.244, 2.000, 0.222),
		Vector4(0.497, 0.247, 1.997, 0.235), Vector4(0.490, 0.254, 1.990, 0.246),
		Vector4(0.476, 0.268, 1.976, 0.250), Vector4(0.448, 0.303, 1.943, 0.250),
		Vector4(0.439, 0.314, 1.932, 0.244), Vector4(0.439, 0.314, 1.932, 0.200)]
	Form._mold(root, "RolledEnamelBezel", face, 0.094, _enamel)
	var lip: Array[Vector4] = [
		Vector4(0.438, 0.315, 1.931, 0.241), Vector4(0.438, 0.315, 1.931, 0.209),
		Vector4(0.422, 0.332, 1.914, 0.196), Vector4(0.404, 0.348, 1.898, 0.196),
		Vector4(0.404, 0.348, 1.898, 0.158)]
	Form._mold(root, "RecessedDoorLip", lip, 0.077, _gasket)
	for height: float in [1.621, 0.645]:
		var at := Vector3(-0.435, height, 0.213)
		_steel(root, "FrameHingeSeat", Vector3(0.072, 0.139, 0.021), at + Vector3(-0.023, 0, -0.010), IRON, 0.008)
		var bore := Geo.drum(root, 0.012, 0.003, at, INK, AXIS, 20)
		bore.name = "HingeBoreUpper" if height > 1.0 else "HingeBoreLower"
	_steel(root, "LatchKeeper", Vector3(0.035, 0.090, 0.020), Vector3(0.415, 1.227, 0.184), IRON)
	for edge: float in [-1.0, 1.0]:
		Geo.box(root, Vector3(0.031, 0.061, 0.001), Vector3(edge * 0.487, STRIPE_HEIGHT, 0.248), Geo.rust(ORANGE))

static func _plinth(root: Node3D) -> void:
	_steel(root, "VentedPlinth", Vector3(0.998, 0.244, 0.498), Vector3(0, 0.122, 0), IRON, 0.019)
	_steel(root, "PlinthReturn", Vector3(0.998, 0.015, 0.481), Vector3(0, 0.243, -0.003), STEEL, 0.005)
	for col in 3:
		for row in 2:
			var at := Vector3((col - 1) * 0.222, 0.104 + row * 0.062, 0.249)
			Washer._skin(root, "VentEdge", Vector3(0.183, 0.036, 0.005), 0.018,
				Vector2(0.003, 0.002), at, _iron)
			Washer._skin(root, "VentSlot", Vector3(0.168, 0.023, 0.006), 0.010,
				Vector2(0.002, 0.001), at + Vector3.BACK * 0.001, _gasket)
	for edge: float in [-1.0, 1.0]:
		var at := Vector3(edge * 0.408, 0.056, 0.251)
		Geo.drum(root, 0.016, 0.006, at, STEEL, AXIS, 20)
		Geo.drum(root, 0.010, 0.006, at + Vector3.BACK * 0.004, "c3b9a7", AXIS, 6)

static func _mounts(root: Node3D, mounts: Array) -> void:
	for mount: Dictionary in mounts:
		var pose: Transform3D = mount.pose
		var named := Geo.group(root, pose.origin, String(mount.module).to_pascal_case() + "Mount")
		var depth := pose.origin.z - BACKPLATE_FACE
		var width: float = {"motherboard": 0.531, "breaker_bank": 0.627, "transformer": 0.462}[mount.module]
		_steel(named, "SupportChannel", Vector3(width, 0.059, depth), Vector3(0, 0, -depth * 0.5), "6c6358")
		if mount.module == "motherboard":
			_steel(named, "ControlTray", Vector3(width, 0.292, 0.034), Vector3(0, 0, -0.044), "4d4a3e")
		elif mount.module == "transformer":
			_steel(named, "TransformerCradle", Vector3(width, 0.043, 0.300), Vector3(0, -0.126, 0.029), STEEL)
		for pt: Vector2 in mount.points:
			var at := Vector3(pt.x, pt.y, 0)
			Geo.drum(named, 0.023, 0.017, at - Vector3.BACK * 0.004, Geo.rust(STEEL, true), AXIS, 24)
			Geo.drum(named, 0.010, 0.002, at + Vector3.BACK * 0.005, INK, AXIS, 16)

static func _harness(root: Node3D) -> void:
	var loom := Geo.group(root, Vector3.ZERO, "Harness")
	var insulation := ["be4f18", "ec8933", "c0ac88", "765841", "39322c"]
	_steel(loom, "LogicSocket", Vector3(0.285, 0.042, 0.045), Vector3(-0.103, 1.492, 0.067), "46533e")
	_steel(loom, "LowerTerminalRail", Vector3(0.480, 0.051, 0.053), Vector3(-0.103, 0.681, 0.037), STEEL)
	for i in 5:
		var terminal_x := -0.103 + (i - 2) * Breaker.TERMINAL_PITCH
		var logic_x := -0.103 + (i - 2) * 0.046
		var breakout := 1.401 - absf(i - 2) * 0.029
		var z := 0.002 + Breaker.TERMINAL_DEPTH
		var upper := Vector3(terminal_x, 1.092 + Breaker.TERMINAL_LEVEL, z)
		var lower := Vector3(terminal_x, 1.092 - Breaker.TERMINAL_LEVEL, z)
		var logic := Vector3(logic_x, 1.488, z)
		var rail := Vector3(terminal_x, 0.681, z)
		var lead: Array[Vector3] = [logic, upper]
		if i != 2:
			lead = [logic, Vector3(logic_x, breakout, z), Vector3(terminal_x, breakout, z), upper]
		_wire(loom, "ControlLead%d" % i, lead, insulation[i], 0.0065)
		_wire(loom, "BreakerLead%d" % i, [lower, rail], insulation[i], 0.0095)
		for socket: Vector3 in [logic, upper, lower, rail]:
			Geo.drum(loom, 0.013, 0.018, socket, "af895b", Vector3.ZERO, 20)
	for i in 3:
		var stripe_x := 0.264 + i * 0.043
		var gland_x := 0.202 + i * 0.070
		var outlet := Vector3(gland_x, 0.290, 0.064)
		var terminal := Vector3(0.165, 1.597 + i * 0.037, 0.064)
		_wire(loom, "Feeder%d" % i,
			[terminal, Vector3(stripe_x, terminal.y, terminal.z), Vector3(stripe_x, 0.620 - i * 0.058, terminal.z),
				Vector3(gland_x, 0.620 - i * 0.058, outlet.z), outlet], insulation[i], 0.011)
		Geo.drum(loom, 0.021, 0.028, outlet - Vector3.UP * 0.018, STEEL, Vector3.ZERO, 12).name = "CableGland"
		Geo.drum(loom, 0.017, 0.012, outlet + Vector3.UP * 0.001, INK, Vector3.ZERO, 20)
		_steel(loom, "SideTerminal", Vector3(0.039, 0.029, 0.039), terminal, "936f3d")
	for height: float in [0.807, 1.319]:
		var at := Vector3(0.307, height, 0.064)
		_steel(loom, "ClipStandoff", Vector3(0.127, 0.026, 0.216), at - Vector3.BACK * 0.113, IRON)
		_steel(loom, "HarnessClip", Vector3(0.140, 0.023, 0.015), at + Vector3.BACK * 0.013, STEEL)
	# Leads from the fixed distribution terminal to the transformer sockets.
	for i in 3:
		var terminal_x := -0.103 + (i - 1) * 0.043
		var takeoff := Vector3(terminal_x, 0.657, 0.054)
		var terminal := Vector3(terminal_x, 0.421, 0.099)
		_wire(loom, "TransformerLead%d" % i, [takeoff,
			Vector3(terminal_x, 0.604, 0.054), Vector3(terminal_x, 0.604, 0.125),
			Vector3(terminal_x, 0.421, 0.125), terminal], insulation[i], 0.006)
		Geo.drum(loom, 0.012, 0.012, terminal + Vector3.BACK * 0.005, "af895b", AXIS, 16)

static func _wire(root: Node3D, label: String, path: Array[Vector3], color: String, radius: float) -> void:
	Form._tube(root, label, path, radius, Vector3(0.43, 0.32, 0.84).normalized(), Geo.material(color))

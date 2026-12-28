extends "res://scripts/salvage/appliance.gd"

const Fridge := preload("res://scripts/salvage/fridge_art.gd")
const Finish := preload("res://scripts/salvage/fridge_chassis_art.gd")
const Tubes := preload("res://scripts/salvage/fridge_interior_art.gd")
const Sol := preload("res://scripts/salvage/washer_casing.gd")

const AXIS := Vector3(90, 0, 0)
const CROSS := Vector3(0, 0, 90)
const FAN := Vector2(-0.21, 0.008)
const OPENING := 0.267
const RIM_STEPS := 96
const BASE := Vector3(0, 0.04, 0)

const COMP_DISCHARGE := Vector3(0.436, 0.288, -0.063)
const COMP_SUCTION := Vector3(0.436, 0.288, 0.063)
const COIL_UPPER := Vector3(0.385, 0.633, -0.200)
const COIL_LOWER := Vector3(0.385, 0.177, -0.200)
const COMP_TERMINAL := Vector3(0.369, 0.225, 0)
const MOTOR_TERMINAL := Vector3(-0.092, 0.462, -0.094)
const BOARD_POWER := Vector3(0.24, 0.681, -0.073)
const BOARD_CONTROL := Vector3(0.24, 0.653, 0.100)

static var _enamel := Finish.finish("e4caa7", 0.08, 0.27)
static var _steel := Finish.finish("5e5e5b", 0.52, 0.36)
static var _nickel := Finish.finish("b9c3c4", 0.72, 0.29)
static var _fin := Finish.finish("7d9296", 0.6, 0.43)
static var _rubber := Finish.finish("272b2c", 0.0, 0.63)
static var _blade := Finish.finish("353e40", 0.12, 0.32)
static var _copper := Finish.finish("c77843", 0.58, 0.32)
static var _brass := Finish.finish("b88a49", 0.61, 0.34)
static var _orange := Finish.finish("cc571d", 0.13, 0.31)
static var _ceramic := Finish.finish("dfd4ba", 0.05, 0.41)
static var _blue := Finish.finish("425c77", 0.02, 0.47)

# These adapters travel with the shared load. They do not appear on other appliances.
func mount(catalog: Dictionary, instance_id: String, origin: Vector3, yaw: float) -> void:
	super.mount(catalog, instance_id, origin, yaw)
	for key: String in ["motor", "board", "compressor"]:
		catalog[_prefix(instance_id) + key].art = art

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"top": _top(root, spec.size)
		"grille": _front(root, spec.size)
		"left", "cover": _side(root, spec.size, spec.key == "cover")
		"fan": _fan(root)
		"coil": _coil(root)
		"chassis": _chassis(root, spec)
		"motor", "board", "compressor":
			ModuleArt.build(root, spec)
			_module_adapter(root, spec.key)

# Closed panels and guards block the tool. The supporting frame only blocks
# it where a rail, tray, bulkhead or upright actually occupies the opening.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	if spec.key != "chassis":
		var size: Vector3 = spec.size
		return [AABB(-size * 0.5, size)]
	var sections: Array[AABB] = [
		_section(Vector3(0.989, 0.031, 0.492), Vector3(0, 0.064, 0)),
		_section(Vector3(0.104, 0.05, 0.48), Vector3(-0.36, 0.025, 0)),
		_section(Vector3(0.104, 0.05, 0.48), Vector3(0.36, 0.025, 0)),
		_section(Vector3(0.016, 0.639, 0.41), Vector3(0.078, 0.405, 0)),
		_section(Vector3(0.375, 0.014, 0.241), Vector3(0.277, 0.625, 0)),
	]
	for x: float in [-0.46, 0.46]:
		for z: float in [-0.184, 0.184]:
			sections.append(_section(Vector3(0.027, 0.651, 0.058), Vector3(x, 0.405, z)))
	return sections

static func _section(size: Vector3, at: Vector3) -> AABB:
	return AABB(at - BASE - size * 0.5, size)

static func _box(root: Node3D, title: String, size: Vector3, at: Vector3, finish: Material,
		radius := 0.0) -> MeshInstance3D:
	var mesh := Geo.rounded_box(root, size, at, Geo.EDGE, radius) if radius > 0 else Geo.box(root, size, at, Geo.EDGE)
	mesh.material_override = finish
	mesh.name = title
	return mesh

static func _drum(root: Node3D, title: String, radius: float, length: float, at: Vector3,
		finish: Material, rotation := AXIS, sides := 24) -> void:
	var mesh := Geo.drum(root, radius, length, at, Geo.EDGE, rotation, sides)
	mesh.material_override = finish
	mesh.name = title

static func _top(root: Node3D, size: Vector3) -> void:
	Fridge._place(root, "RolledEnamelLid", Fridge._skin(size, 0.034, Vector2(0.018, 0.012)), Vector3.ZERO, _enamel)
	_box(root, "FoldedLidLiner", Vector3(0.931, 0.436, 0.009), Vector3(0, 0, -0.013), _steel, 0.004)

# Each station follows the same rays from the fan axis. The first six rings
# turn the outside edge, and the next five pull the circular edge into a throat.
static func _front_skin(size: Vector3) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile: Array[Vector2] = [
		Vector2(0.006, -0.015), Vector2(0.001, -0.011), Vector2(0, -0.005),
		Vector2(0.001, 0.005), Vector2(0.005, 0.012), Vector2(0.012, 0.015),
		Vector2(OPENING + 0.009, 0.015), Vector2(OPENING + 0.005, 0.013),
		Vector2(OPENING + 0.002, 0.008), Vector2(OPENING, 0.001),
		Vector2(OPENING, -0.016), Vector2(OPENING + 0.006, -0.019),
		Vector2(0.006, -0.015),
	]
	var outline := PackedFloat32Array()
	var half := Vector2(size.x, size.y) * 0.5
	for i in RIM_STEPS:
		var ray := Vector2.from_angle(i * TAU / RIM_STEPS)
		var lower := 0.0
		var upper := size.x
		for refine in 16:
			var distance := (lower + upper) * 0.5
			var edge := (FAN + ray * distance).abs() - half + Vector2.ONE * 0.035
			if edge.max(Vector2.ZERO).length() + minf(maxf(edge.x, edge.y), 0.0) > 0.035:
				upper = distance
			else:
				lower = distance
		outline.append(lower)
	for row in profile.size():
		var roll := profile[row]
		for i in RIM_STEPS:
			var radius := outline[i] - roll.x if roll.x < 0.02 else roll.x
			var at := FAN + Vector2.from_angle(i * TAU / RIM_STEPS) * radius
			mesh.add_vertex(Vector3(at.x, at.y, roll.y))
		if row > 0:
			Fridge._join(mesh, row, RIM_STEPS)
	mesh.generate_normals()
	return mesh.commit()

static func _ring(root: Node3D, title: String, radius: float, wire: float, at: Vector3, finish: Material) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - wire
	mesh.outer_radius = radius + wire
	mesh.rings = 72
	mesh.ring_segments = 8
	Fridge._place(root, title, mesh, at, finish).rotation_degrees = AXIS

static func _front(root: Node3D, size: Vector3) -> void:
	Fridge._place(root, "PressedEnamelFront", _front_skin(size), Vector3.ZERO, _enamel)
	var guard := Geo.group(root, Vector3(FAN.x, FAN.y, 0.001), "WireGuard")
	_ring(guard, "CrimpedRim", 0.270, 0.004, Vector3.ZERO, _steel)
	_ring(guard, "OrangeInlay", 0.270, 0.0018, Vector3.BACK * 0.004, _orange)
	for i in 14:
		_ring(guard, "ConcentricWire", 0.022 + 0.0187 * i, 0.00185, Vector3.BACK * 0.001, _nickel)
	for i in 6:
		var radial := Vector3.UP.rotated(Vector3.BACK, i * TAU / 6)
		var spoke := Geo.group(guard, radial * 0.136 - Vector3.BACK * 0.002, "RadialBrace")
		spoke.rotation.z = i * TAU / 6
		_drum(spoke, "SteelRod", 0.0027, 0.27, Vector3.ZERO, _steel, Vector3.ZERO)
	_drum(guard, "CentreButton", 0.023, 0.006, Vector3.BACK * 0.003, _orange)
	Sol.badge(root, Vector3(0.265, 0.134, 0.016), 0.162)
	root.get_child(-1).name = "SolBadge"
	_box(root, "OrangeRule", Vector3(0.128, 0.005, 0.0015), Vector3(0.265, -0.006, 0.0155), _orange, 0.0007)
	Geo.label(root, "OUTDOOR UNIT", Vector3(0.265, -0.040, 0.0165), 0.014, "54433b")
	Geo.label(root, "AC–24", Vector3(0.265, -0.070, 0.0165), 0.027, "403a35")

static func _side(root: Node3D, size: Vector3, service: bool) -> void:
	var title := "ServiceCover" if service else "LeftEnamelPanel"
	Fridge._place(root, title, Fridge._skin(size, 0.024, Vector2(0.012, 0.010)), Vector3.ZERO, _enamel)
	_box(root, "FoldedReturn", Vector3(0.387, 0.597, 0.008), Vector3(0, 0, -0.014), _steel, 0.003)
	if not service:
		return
	_box(root, "ServicePlaque", Vector3(0.202, 0.052, 0.003), Vector3(0, -0.162, 0.016), _steel, 0.004)
	_box(root, "WarningStripe", Vector3(0.009, 0.052, 0.003), Vector3(-0.095, -0.162, 0.017), _orange)
	Geo.label(root, "SERVICE", Vector3(0.004, -0.162, 0.019), 0.019, "f3e5cd")

static func _blade_mesh() -> ArrayMesh:
	# Radius, leading edge, trailing edge and pitch at five stations.
	var profile: Array[Vector4] = [
		Vector4(0.030, -0.22, 0.61, 0.014), Vector4(0.079, -0.27, 0.72, 0.017),
		Vector4(0.144, -0.39, 0.58, 0.021), Vector4(0.205, -0.34, 0.42, 0.020),
		Vector4(0.246, -0.21, 0.28, 0.014), Vector4(0.258, -0.085, 0.155, 0.009),
	]
	const CHORD := 10
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for station: Vector4 in profile:
		# Each loop goes over the cambered high side and back under the low side.
		for side: int in [1, -1]:
			for i in CHORD:
				var t := float(i if side > 0 else CHORD - 1 - i) / (CHORD - 1)
				var angle := lerpf(station.y, station.z, t)
				var depth := (0.5 - t) * station.w * 1.8 + sin(t * PI) * station.w * 0.4
				var thickness := (0.0014 + sin(t * PI) * 0.0025) * side
				mesh.add_vertex(Vector3(sin(angle) * station.x, cos(angle) * station.x, depth + thickness))
	const RING := CHORD * 2
	for row in range(1, profile.size()):
		Fridge._join(mesh, row, RING)
	var tip := (profile.size() - 1) * RING
	for i in range(CHORD - 1):
		var next := i + 1
		var opposite := RING - 1 - i
		for index: int in [i, opposite - 1, opposite, i, next, opposite - 1,
				tip + i, tip + opposite - 1, tip + next, tip + i, tip + opposite, tip + opposite - 1]:
			mesh.add_index(index)
	mesh.generate_normals()
	return mesh.commit()

static func _fan(root: Node3D) -> void:
	var blade := _blade_mesh()
	for i in 4:
		var paddle := Fridge._place(root, "CamberedBlade", blade, Vector3.ZERO, _blade)
		paddle.rotation.z = (i + 0.46) * TAU / 4
	_drum(root, "ImpellerHub", 0.059, 0.055, Vector3.BACK * 0.003, _steel)
	_drum(root, "HubCollar", 0.043, 0.007, Vector3.BACK * 0.0295, _nickel)
	_drum(root, "HubPaintMark", 0.046, 0.004, Vector3.BACK * 0.024, _orange)

static func _coil(root: Node3D) -> void:
	for x: float in [-0.46, 0.46]:
		_box(root, "CoilEndSheet", Vector3(0.08, 0.649, 0.05), Vector3(x, 0, 0), _enamel, 0.008)
	for y: float in [-0.305, 0.305]:
		_box(root, "CoilHeaderRail", Vector3(0.852, 0.037, 0.048), Vector3(0, y, 0), _steel, 0.007)
	var fins := Geo.group(root, Vector3.ZERO, "FinPack")
	for i in 91:
		var x := lerpf(-0.385, 0.385, i / 90.0)
		var fin := Geo.box(fins, Vector3(0.0019, 0.57, 0.039), Vector3(x, 0, -0.002), Geo.EDGE)
		fin.material_override = _fin
	Geo.batch_static(fins)
	for i in 8:
		_box(root, "FinGuard", Vector3(0.85, 0.003, 0.007), Vector3(0, (i - 3.5) * 0.076, 0.020), _steel)
	var turns: Array[Vector3] = [Vector3(-0.385, -0.228, -0.025), Vector3(-0.404, -0.228, -0.004)]
	for row in 12:
		var y := lerpf(-0.228, 0.228, row / 11.0)
		var x := 0.411 if row % 2 == 0 else -0.411
		turns.append(Vector3(x, y, -0.004))
		if row < 11:
			turns.append(Vector3(x, y + 0.456 / 11.0, -0.004))
	turns.append(Vector3(-0.385, 0.228, -0.025))
	_tube(root, "SerpentineCopper", turns, 0.0065, _copper)
	for y: float in [0.228, -0.228]:
		_drum(root, "CoilUnion", 0.013, 0.012, Vector3(-0.385, y, -0.019), _brass, AXIS, 8)
		_drum(root, "UnionBore", 0.006, 0.001, Vector3(-0.385, y, -0.0255), _rubber)
	Geo.label(root, "CONDENSER", Vector3(0, 0.305, 0.026), 0.021, "ddd5c1")

static func _chassis(root: Node3D, spec: Dictionary) -> void:
	var frame := Geo.group(root, -BASE, "SteelChassis")
	var sections := part_sections(spec)
	for i in sections.size():
		var section := sections[i]
		var names := ["PressedBasePan", "FloorSkidLeft", "FloorSkidRight", "FanBulkhead", "ControlTray"]
		var title: String = names[i] if i < names.size() else "CornerUpright"
		var finish := _rubber if i == 1 or i == 2 else _steel
		_box(frame, title, section.size, section.get_center() + BASE, finish, minf(0.009, section.size[section.size.min_axis_index()] * 0.45))
	ModuleArt.lid_tabs(root, spec)
	for y: float in [0.087, 0.72]:
		for z: float in [-0.206, 0.206]:
			_box(frame, "CrossRail", Vector3(0.946, 0.019, 0.031), Vector3(0, y, z), _steel, 0.004)
		for x: float in [-0.469, 0.469]:
			_box(frame, "SideFlange", Vector3(0.012, 0.025, 0.393), Vector3(x, y, 0.008), _steel, 0.003)
	for y: float in [0.12, 0.69]:
		for x: float in [-0.46, 0.46]:
			for z: float in [-0.190, 0.214]:
				_box(frame, "EndPanelSeat", Vector3(0.053, 0.044, 0.020), Vector3(x, y, z), _steel, 0.005)
				_drum(frame, "PanelBore", 0.006, 0.002, Vector3(x, y, z + signf(z) * 0.0105), _rubber)
		for z: float in [-0.16, 0.18]:
			_box(frame, "LeftSeat", Vector3(0.014, 0.046, 0.045), Vector3(-0.466, y, z), _steel, 0.004)
			_drum(frame, "LeftBore", 0.006, 0.002, Vector3(-0.474, y, z), _rubber, CROSS)
	for side: int in [-1, 1]:
		var y := 0.405 + side * 0.285
		_box(frame, "ServiceTab", Vector3(0.013, 0.057, 0.047), Vector3(0.466, y + side * 0.017, 0.01), _steel, 0.004)
		_drum(frame, "ServiceBore", 0.006, 0.002, Vector3(0.473, y, 0.01), _rubber, CROSS)
	for mount: Dictionary in spec.brackets:
		var pose: Transform3D = mount.pose
		pose.origin += BASE
		match mount.module:
			"motor": _motor_mount(frame, pose, mount.points)
			"motherboard": _board_mount(frame, pose, mount.points)
			"compressor": _compressor_mount(frame, pose, mount.points)
	_plumbing(frame)
	_wiring(frame)

static func _motor_mount(root: Node3D, pose: Transform3D, points: PackedVector2Array) -> void:
	for x: float in [-0.10, 0.10]:
		var y := pose.origin.y + 0.105
		_box(root, "MotorUpright", Vector3(0.037, y - 0.079, 0.017),
				Vector3(pose.origin.x + x, (y + 0.079) * 0.5, pose.origin.z - 0.01), _steel, 0.004)
	for point: Vector2 in points:
		var at := pose * Vector3(point.x, point.y, 0)
		_drum(root, "MotorSeat", 0.025, 0.014, at - Vector3.BACK * 0.007, _nickel)
		_drum(root, "MotorBore", 0.009, 0.002, at + Vector3.BACK * 0.001, _rubber)

static func _board_mount(root: Node3D, pose: Transform3D, points: PackedVector2Array) -> void:
	for z: float in [-0.151, 0.151]:
		_box(root, "TraySupport", Vector3(0.387, 0.023, 0.103), Vector3(0.273, 0.621, z), _steel, 0.005)
	for point: Vector2 in points:
		var at := pose * Vector3(point.x, point.y, 0)
		_drum(root, "BoardStandoff", 0.016, 0.012, at - Vector3.UP * 0.004, _nickel, Vector3.ZERO)
		_drum(root, "BoardBore", 0.007, 0.002, at + Vector3.UP * 0.002, _rubber, Vector3.ZERO)

static func _compressor_mount(root: Node3D, pose: Transform3D, points: PackedVector2Array) -> void:
	for z: float in [-0.15, 0.15]:
		_box(root, "IsolatorSkid", Vector3(0.339, 0.019, 0.054), Vector3(0.207, 0.089, z), _steel, 0.005)
		_box(root, "CradleUpright", Vector3(0.023, 0.267, 0.053), Vector3(0.027, 0.212, z), _steel, 0.006)
		_box(root, "RubberSaddle", Vector3(0.262, 0.017, 0.106), Vector3(0.24, 0.085, z * 0.57), _rubber, 0.008)
	for point: Vector2 in points:
		var at := pose * Vector3(point.x, point.y, 0)
		_drum(root, "VibrationMount", 0.028, 0.020, at - Vector3.RIGHT * 0.008, _rubber, CROSS)
		_drum(root, "CompressorCup", 0.016, 0.004, at + Vector3.RIGHT * 0.001, _nickel, CROSS)
		_drum(root, "CompressorBore", 0.008, 0.002, at + Vector3.RIGHT * 0.004, _rubber, CROSS)

static func _tube(root: Node3D, title: String, path: Array[Vector3], radius: float, finish: Material) -> void:
	Tubes._tube(root, title, path, radius, Vector3(1, 1, 1).normalized(), finish)

static func _module_adapter(root: Node3D, key: String) -> void:
	match key:
		"motor":
			_drum(root, "DriveShaft", 0.013, 0.062, Vector3.BACK * 0.175, _nickel)
			_drum(root, "ShaftShoulder", 0.025, 0.012, Vector3.BACK * 0.152, _steel)
			_box(root, "MotorSocket", Vector3(0.044, 0.032, 0.031), Vector3(0.100, 0.049, -0.075), _ceramic, 0.005)
			_box(root, "MotorSocketKey", Vector3(0.003, 0.012, 0.018), Vector3(0.123, 0.049, -0.075), _rubber)
		"board":
			_box(root, "ControlSocket", Vector3(0.168, 0.017, 0.018), Vector3(0, -0.093, -0.006), _orange, 0.003)
			_box(root, "ControlSocketKey", Vector3(0.137, 0.002, 0.009), Vector3(0, -0.102, -0.006), _rubber)
		"compressor":
			_box(root, "CompressorSocket", Vector3(0.058, 0.026, 0.033), Vector3(0, -0.012, 0.129), _ceramic, 0.005)
			_box(root, "CompressorSocketKey", Vector3(0.037, 0.003, 0.021), Vector3(0, 0.002, 0.134), _rubber)

static func _plumbing(root: Node3D) -> void:
	_box(root, "ServicePortBracket", Vector3(0.095, 0.15, 0.024), Vector3(0.412, 0.487, 0.193), _steel, 0.007)
	var gas_port := Vector3(0.437, 0.526, 0.174)
	var liquid_port := Vector3(0.437, 0.449, 0.174)
	for at: Vector3 in [gas_port, liquid_port]:
		_drum(root, "ValveBody", 0.023, 0.031, at, _brass, CROSS, 8)
		_drum(root, "ServiceCap", 0.017, 0.012, at + Vector3.RIGHT * 0.019, _nickel, CROSS, 8)
		_drum(root, "ValveBranch", 0.014, 0.025, at + Vector3.FORWARD * 0.01, _copper)
	_tube(root, "DischargeLine", [COMP_DISCHARGE, Vector3(0.452, 0.288, -0.063),
			Vector3(0.452, 0.323, -0.103), Vector3(0.442, 0.366, -0.163),
			Vector3(0.423, 0.590, -0.177), Vector3(0.385, 0.633, -0.174), COIL_UPPER], 0.0075, _copper)
	_tube(root, "SuctionLine", [COMP_SUCTION, Vector3(0.452, 0.288, 0.063),
			Vector3(0.452, 0.345, 0.085), Vector3(0.438, 0.497, 0.108),
			Vector3(0.437, 0.526, 0.147), gas_port], 0.010, _copper)
	_tube(root, "LiquidLine", [COIL_LOWER, Vector3(0.385, 0.177, -0.170), Vector3(0.420, 0.111, -0.159),
			Vector3(0.422, 0.111, 0.105), Vector3(0.426, 0.151, 0.164),
			Vector3(0.437, 0.420, 0.158), liquid_port], 0.0058, _copper)
	for at: Vector3 in [COMP_DISCHARGE, COMP_SUCTION]:
		_drum(root, "CompressorLineCoupling", 0.014, 0.012, at + Vector3.RIGHT * 0.006, _brass, CROSS, 8)
		_drum(root, "CompressorUnionBore", 0.006, 0.001, at - Vector3.RIGHT * 0.001, _rubber, CROSS)
	for at: Vector3 in [COIL_UPPER, COIL_LOWER]:
		_drum(root, "CondenserLineCoupling", 0.013, 0.012, at + Vector3.BACK * 0.006, _brass, AXIS, 8)
		_drum(root, "CondenserUnionBore", 0.006, 0.001, at + Vector3.FORWARD * 0.001, _rubber)
	for clip: Vector3 in [Vector3(0.434, 0.46, -0.168), Vector3(0.438, 0.478, 0.105),
			Vector3(0.421, 0.111, 0), Vector3(0.432, 0.262, 0.161)]:
		_box(root, "PipeSaddle", Vector3(0.038, 0.016, 0.023), clip + Vector3.RIGHT * 0.012, _steel, 0.005)
		_box(root, "SaddleLiner", Vector3(0.023, 0.019, 0.020), clip, _rubber, 0.005)
	_box(root, "ServicePipeStay", Vector3(0.026, 0.36, 0.075), Vector3(0.454, 0.338, 0.148), _steel, 0.003)
	_box(root, "BasePipeStay", Vector3(0.046, 0.035, 0.026), Vector3(0.424, 0.094, 0), _steel, 0.003)

static func _wiring(root: Node3D) -> void:
	var inlet := Vector3(0.442, 0.402, 0.199)
	_box(root, "MainsInletBracket", Vector3(0.055, 0.081, 0.017), inlet - Vector3.BACK * 0.009, _steel, 0.006)
	_box(root, "MainsInlet", Vector3(0.045, 0.052, 0.027), inlet, _rubber, 0.006)
	for i in 3:
		_box(root, "InletContact", Vector3(0.005, 0.017, 0.003), inlet + Vector3((i - 1) * 0.011, 0, 0.014), _brass)
	_box(root, "PowerHeaderPlug", Vector3(0.083, 0.017, 0.026), BOARD_POWER + Vector3.UP * 0.007, _ceramic, 0.004)
	_box(root, "ControlEdgePlug", Vector3(0.159, 0.016, 0.022), BOARD_CONTROL + Vector3.BACK * 0.013, _rubber, 0.004)
	_box(root, "MotorPlug", Vector3(0.022, 0.026, 0.029), MOTOR_TERMINAL + Vector3.RIGHT * 0.012, _orange, 0.004)
	_box(root, "CompressorPlug", Vector3(0.042, 0.023, 0.027), COMP_TERMINAL + Vector3.UP * 0.014, _orange, 0.004)
	for side: int in [-1, 1]:
		var x := 0.016 * side
		_tube(root, "PowerLead", [inlet + Vector3(0, x, -0.014), Vector3(0.451, 0.456 + x, 0.172),
				Vector3(0.452, 0.636 + x, 0.14), Vector3(0.426, 0.678 + x * 0.3, -0.138),
				BOARD_POWER + Vector3(x, 0.009, -0.014)], 0.0048, _blue if side > 0 else _rubber)
		var z := 0.010 * side
		_tube(root, "FanControlLead", [BOARD_CONTROL + Vector3(-0.06 + x * 0.5, 0.003, 0.021),
				Vector3(0.103, 0.636, 0.131 + z), Vector3(0.093, 0.547, 0.141 + z),
				Vector3(0.065, 0.482, 0.151 + z), Vector3(0.059, 0.477, -0.095 + z),
				MOTOR_TERMINAL + Vector3(0.023, 0.003, z * 0.5)], 0.0039, _orange if side > 0 else _rubber)
		_tube(root, "CompressorControlLead", [BOARD_CONTROL + Vector3(0.06 + x * 0.5, 0.002, 0.022),
				Vector3(0.405, 0.611, 0.131 + z), Vector3(0.452, 0.390, 0.162 + z),
				Vector3(0.445, 0.243, 0.103 + z), Vector3(0.417, 0.242, 0.049 + z),
				COMP_TERMINAL + Vector3(0, 0.021, z * 0.5)], 0.0043, _blue if side > 0 else _rubber)
	for at: Vector3 in [Vector3(0.088, 0.531, 0.145), Vector3(0.061, 0.478, 0.023),
			Vector3(0.455, 0.48, 0.159), Vector3(0.45, 0.355, 0.15), Vector3(0.428, 0.678, -0.112)]:
		_box(root, "HarnessClip", Vector3(0.024, 0.022, 0.027), at, _steel, 0.005)
		_box(root, "ClipInsulator", Vector3(0.019, 0.016, 0.031), at, _rubber, 0.005)
	_box(root, "PowerLeadStay", Vector3(0.014, 0.041, 0.245), Vector3(0.437, 0.658, 0.011), _steel, 0.004)
	_drum(root, "FanHarnessGrommet", 0.019, 0.022, Vector3(0.078, 0.497, 0.148), _rubber, CROSS)
	_box(root, "MotorPlugStay", Vector3(0.147, 0.012, 0.019), Vector3(0.002, 0.456, -0.094), _steel, 0.004)

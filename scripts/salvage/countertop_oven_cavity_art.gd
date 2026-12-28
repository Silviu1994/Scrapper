extends RefCounted

const Oven := preload("res://scripts/salvage/oven_art.gd")
const RangeCavity := Oven.Cavity
const Routing := Oven.Routing
const Wash := Oven.Wash
const Modules := Oven.MODULES
const AXIS := Oven.AXIS
const CROSS := Vector3(0, 0, 90)
const BASE := Vector3(0, 0.02, 0)
const LINER_BACK := -0.153
const AC_INLET := Vector3(0.367, 0.162, -0.224)
const FASCIA_SOCKET := Vector3(0.024, 0.567, 0.165)
const RACK_LEVELS := [0.147, 0.212, 0.274]
const ELEMENT_LEVELS := [0.107, 0.330]

static var _rear_enamel := _rear_finish()

static func _rear_finish() -> StandardMaterial3D:
	var finish := RangeCavity._enamel.duplicate() as StandardMaterial3D
	# The same stamped wall is exposed on both sides when the rear cover comes off.
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	return finish

static func frame_sections() -> Array[AABB]:
	var sections := _rails()
	sections.append_array(_liner_sections())
	sections.append(_section(Vector3(0.824, 0.310, 0.020), Vector3(0, 0.221, LINER_BACK)))
	for i in sections.size():
		sections[i].position -= BASE
	return sections

static func _section(size: Vector3, at: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)

static func _rails() -> Array[AABB]:
	var rails: Array[AABB] = []
	for x: float in [-0.454, 0.454]:
		for z: float in [-0.204, 0.203]:
			rails.append(_section(Vector3(0.036, 0.609, 0.033), Vector3(x, 0.335, z)))
		for y: float in [0.047, 0.602]:
			rails.append(_section(Vector3(0.035, 0.029, 0.442), Vector3(x, y, 0)))
	for z: float in [-0.204, 0.203]:
		for y: float in [0.047, 0.602]:
			rails.append(_section(Vector3(0.884, 0.029, 0.034), Vector3(0, y, z)))
	return rails

static func _liner_sections() -> Array[AABB]:
	var sections: Array[AABB] = []
	for side: int in [-1, 1]:
		sections.append(_section(Vector3(0.019, 0.306, 0.341), Vector3(side * 0.407, 0.221, 0.012)))
		sections.append(_section(Vector3(0.824, 0.016, 0.341), Vector3(0, 0.221 + side * 0.145, 0.012)))
	return sections

static func build(root: Node3D, spec: Dictionary) -> void:
	var cage := Geo.group(root, -BASE, "Chassis")
	for rail: AABB in _rails():
		Wash.plate(cage, "CabinetRail", rail.size, rail.get_center(), Wash.steel)
	Wash.plate(cage, "FrameBed", Vector3(0.938, 0.020, 0.426), Vector3(0, 0.032, 0), Wash.dark)
	for x: float in [-0.407, 0.407]:
		for z: float in [-0.161, 0.161]:
			Wash.plate(cage, "FootShoe", Vector3(0.083, 0.021, 0.065), Vector3(x, 0.024, z), Wash.steel)
			Geo.rounded_box(cage, Vector3(0.071, 0.018, 0.058), Vector3(x, 0.009, z), Geo.RUBBER, 0.008).name = "RubberFoot%d%d" % [int(x > 0), int(z > 0)]
	_mounts(cage)
	Modules.lid_tabs(root, spec)
	_cavity(cage)
	for mount: Dictionary in spec.brackets:
		var pose: Transform3D = mount.pose
		pose.origin += BASE
		var points: PackedVector2Array = mount.points
		match mount.module:
			"motherboard": _board_bay(cage, pose, points)
			"heating_element": _heater_bay(cage, pose, points)

static func _mounts(cage: Node3D) -> void:
	Wash.plate(cage, "Kickplate", Vector3(0.932, 0.056, 0.028), Vector3(0, 0.047, 0.211), Wash.dark)
	for side: int in [-1, 1]:
		var suffix := "Left" if side < 0 else "Right"
		var x := side * 0.435
		Wash.plate(cage, "DoorHingeSeat" + suffix, Vector3(0.060, 0.051, 0.045),
			Vector3(x, 0.096, 0.187), Wash.steel)
		Wash.seat(cage, Vector3(x, 0.096, 0.207), AXIS)
		Wash.plate(cage, "FasciaBracket" + suffix, Vector3(0.058, 0.050, 0.057),
			Vector3(x, 0.555, 0.209), Wash.steel)
		Wash.seat(cage, Vector3(x, 0.555, 0.236), AXIS)
		for y: float in [0.085, 0.585]:
			Wash.plate(cage, "RearPanelFlange", Vector3(0.063, 0.044, 0.023),
				Vector3(x, y, -0.219), Wash.steel)
			Wash.seat(cage, Vector3(x, y, -0.230), AXIS)
			for z: float in [-0.190, 0.190]:
				Wash.plate(cage, "SidePanelFlange", Vector3(0.032, 0.043, 0.049),
					Vector3(side * 0.464, y, z), Wash.steel)
				Wash.seat(cage, Vector3(side * 0.480, y, z), CROSS)

static func _cavity(cage: Node3D) -> void:
	var cavity := Geo.group(cage, Vector3.ZERO, "OvenCavity")
	for section: AABB in _liner_sections():
		Wash.plate(cavity, "EnamelLiner", section.size, section.get_center(), RangeCavity._enamel)
	var back := Oven._sheet_pressing(Vector3(0.822, 0.306, 0.022), Vector4(0.105, -0.101, 0.109, 0.104),
		Vector2(0.008, 0.012))
	Oven.Fridge._place(cavity, "EnamelRearLiner", back, Vector3(0, 0.221, LINER_BACK), _rear_enamel)
	for y: float in [0.077, 0.361]:
		for z: float in [-0.137, 0.165]:
			Wash.plate(cavity, "LinerCrossmember", Vector3(0.910, 0.025, 0.030), Vector3(0, y, z), Wash.steel)
		for side: int in [-1, 1]:
			Wash.plate(cavity, "LinerHanger", Vector3(0.058, 0.031, 0.379), Vector3(side * 0.428, y, 0), Wash.steel)
			Wash.plate(cavity, "LinerSeatTie", Vector3(0.037, 0.035, 0.074), Vector3(side * 0.453, y, 0.191), Wash.steel)
	Routing._mold(cavity, "LinerMouth", [
		Vector4(0.439, 0.061, 0.389, 0.167), Vector4(0.439, 0.061, 0.389, 0.176),
		Vector4(0.428, 0.067, 0.383, 0.183), Vector4(0.395, 0.079, 0.361, 0.183),
		Vector4(0.385, 0.088, 0.352, 0.175), Vector4(0.385, 0.088, 0.352, 0.167)
	], 0.028, RangeCavity._enamel)
	Routing._mold(cavity, "DoorGasket", [
		Vector4(0.421, 0.082, 0.368, 0.180), Vector4(0.421, 0.082, 0.368, 0.187),
		Vector4(0.415, 0.086, 0.364, 0.192), Vector4(0.409, 0.090, 0.360, 0.188),
		Vector4(0.409, 0.090, 0.360, 0.181)
	], 0.024, RangeCavity._gasket)
	_fan(cavity)
	_rack(cavity)
	_element(cavity, "LowerElement", ELEMENT_LEVELS[0], false)
	_element(cavity, "UpperElement", ELEMENT_LEVELS[1], true)

static func _fan(cavity: Node3D) -> void:
	var fan := Geo.group(cavity, Vector3(0, 0.225, LINER_BACK), "ConvectionFan")
	Wash._disc(fan, 0.113, 0.046, Vector3(0, 0, -0.025), AXIS, Wash.dark).name = "Recess"
	var shroud := TorusMesh.new()
	shroud.inner_radius = 0.088
	shroud.outer_radius = 0.103
	shroud.rings = 40
	shroud.ring_segments = 10
	var rim := Geo.mesh_node(fan, shroud, Vector3(0, 0, 0.017), Geo.DARK, AXIS, false)
	rim.name = "GrilleRim"
	rim.material_override = RangeCavity._enamel
	for i in 7:
		var angle := i * TAU / 7
		var at := Vector3(0, 0.051, 0.005).rotated(Vector3.BACK, angle)
		var blade := Geo.box(fan, Vector3(0.019, 0.056, 0.006), at, Geo.STEEL, false,
			Vector3(0, -24, rad_to_deg(angle) - 25))
		blade.material_override = RangeCavity._heater
	Wash._disc(fan, 0.025, 0.025, Vector3(0, 0, 0.002), AXIS, Wash.satin).name = "FanHub"
	var guard := Geo.group(fan, Vector3(0, 0, 0.020), "ProtectiveGrille")
	for i in range(-4, 5):
		var y := i * 0.019
		var half_width := sqrt(0.096 * 0.096 - y * y)
		Wash._disc(guard, 0.0031, 2 * half_width, Vector3(0, y, 0), CROSS, Wash.steel)
	for x: float in [-0.044, 0.044]:
		Wash._disc(guard, 0.0028, 0.167, Vector3(x, 0, -0.003), Vector3.ZERO, Wash.steel)

static func _rack(cavity: Node3D) -> void:
	for i in RACK_LEVELS.size():
		var y: float = RACK_LEVELS[i]
		var rails := Geo.group(cavity, Vector3(0, y, 0), "RackLevel%d" % i)
		for side: int in [-1, 1]:
			Wash.plate(rails, "RunnerLeft" if side < 0 else "RunnerRight", Vector3(0.034, 0.012, 0.302),
				Vector3(side * 0.389, -0.011, 0.018), RangeCavity._heater)
	var rack := Geo.group(cavity, Vector3(0, RACK_LEVELS[0], 0), "WireRack")
	for side: int in [-1, 1]:
		Wash._disc(rack, 0.0055, 0.277, Vector3(side * 0.379, 0, 0.018), AXIS, RangeCavity._chrome)
		Wash._disc(rack, 0.0055, 0.758, Vector3(0, 0, 0.018 + side * 0.135), CROSS, RangeCavity._chrome)
	for i in 16:
		Wash._disc(rack, 0.0033, 0.270, Vector3((i - 7.5) * 0.046, 0, 0.018), AXIS, RangeCavity._chrome)

static func _element(cavity: Node3D, label: String, y: float, upper: bool) -> void:
	var element := Geo.group(cavity, Vector3(0, y, 0), label)
	var clip_y := 0.016 if upper else -0.016
	for side: int in [-1, 1]:
		Wash._disc(element, 0.014, 0.033, Vector3(side * 0.179, 0, LINER_BACK), AXIS, RangeCavity._ceramic)
		Wash.plate(element, "ElementClip", Vector3(0.022, 0.038, 0.022),
			Vector3(side * 0.244, clip_y, 0.051), Wash.steel)
	Routing._tube(element, "SheathedLoop", [
		Vector3(-0.179, 0, -0.174), Vector3(-0.179, 0, -0.093),
		Vector3(-0.244, 0, -0.049), Vector3(-0.244, 0, 0.113),
		Vector3(0.244, 0, 0.113), Vector3(0.244, 0, -0.049),
		Vector3(0.179, 0, -0.093), Vector3(0.179, 0, -0.174)
	], 0.0065, Vector3.UP, RangeCavity._heater)

static func _heater_bay(cage: Node3D, pose: Transform3D, points: PackedVector2Array) -> void:
	var bay := Geo.group(cage, Vector3.ZERO, "RearServiceBay")
	Wash.plate(bay, "HeaterRail", Vector3(0.894, 0.042, 0.028),
		pose.origin - pose.basis.z * 0.014, Wash.steel)
	for side: int in [-1, 1]:
		Wash.plate(bay, "HeaterRailTie", Vector3(0.039, 0.039, 0.271),
			Vector3(side * 0.452, pose.origin.y, 0.071), Wash.steel)
		Wash.plate(bay, "LoomChannel", Vector3(0.046, 0.415, 0.018),
			Vector3(side * 0.395, 0.305, -0.170), Wash.steel)
	for point: Vector2 in points:
		Wash.seat(bay, pose * Vector3(point.x, point.y, 0), AXIS)
	Wash._disc(bay, 0.049, 0.049, Vector3(0, 0.225, -0.193), AXIS, Wash.steel).name = "FanHousing"
	# The ceramic terminal centres on the shared heating element are at +/-150 mm.
	var terminal_z := (pose.origin + pose.basis.z * 0.25).z + 0.007
	for i in ELEMENT_LEVELS.size():
		var side := -1 if i == 0 else 1
		var y: float = ELEMENT_LEVELS[i]
		var terminal := Vector3(side * 0.150, pose.origin.y + side * 0.046, terminal_z)
		var material := RangeCavity.Finish.finish("ad7853" if i == 0 else "a24a33", 0.07, 0.49)
		Wash.fitting(bay, "HeaterTerminal" + ("Upper" if i == 1 else "Lower"), terminal, AXIS, 0.012)
		Wash.plate(bay, "ElementDockRail", Vector3(0.812, 0.025, 0.022),
			Vector3(0, y, -0.163), Wash.steel)
		for pole: int in [-1, 1]:
			var end := Vector3(pole * 0.179, y, -0.177)
			var channel := pole * (0.378 + i * 0.016)
			var strip := Vector3(channel, terminal.y + pole * 0.007, -0.211)
			Wash.fitting(bay, "ElementDock", end, AXIS, 0.010)
			Routing._tube(bay, "ElementFeed", [
				end, Vector3(channel, y, -0.192), Vector3(channel, y + 0.025, -0.205),
				strip, Vector3(terminal.x, strip.y, -0.211), terminal
			], 0.0034, Vector3(1, 1, 1), material)
			Wash.plate(bay, "ElementLeadClip", Vector3(0.026, 0.019, 0.037),
				Vector3(channel, y + 0.019, -0.185), Wash.satin)
	_power_harness(bay, Vector3(0.150, pose.origin.y + 0.046, terminal_z))

static func _board_bay(cage: Node3D, pose: Transform3D, points: PackedVector2Array) -> void:
	var bay := Geo.group(cage, Vector3.ZERO, "BoardBay")
	var y := pose.origin.y
	Wash.plate(bay, "BoardTray", Vector3(0.338, 0.013, 0.222), Vector3(0, y - 0.007, 0), Wash.satin)
	for x: float in [-0.301, 0.301]:
		Wash.plate(bay, "TraySupport", Vector3(0.313, 0.027, 0.061), Vector3(x, y - 0.016, 0), Wash.steel)
		Wash.plate(bay, "TrayTie", Vector3(0.022, 0.028, 0.419),
			Vector3(signf(x) * 0.454, y - 0.012, 0), Wash.steel)
	for point: Vector2 in points:
		Wash._disc(bay, 0.013, 0.017, pose * Vector3(point.x, point.y, 0.009), Vector3.ZERO, Wash.steel)
		Wash.seat(bay, pose * Vector3(point.x, point.y, 0.018), Vector3.ZERO)
	var board_dock := Vector3(0, 0.600, 0.103)
	Wash.plate(bay, "ConsoleLogicPlug", Vector3(0.062, 0.020, 0.018), FASCIA_SOCKET, Wash.satin)
	Wash.plate(bay, "LogicPlugSupport", Vector3(0.077, 0.037, 0.062),
		Vector3(0.024, 0.569, 0.196), Wash.steel)
	Wash.plate(bay, "BoardLogicDock", Vector3(0.175, 0.017, 0.025), board_dock, Wash.dark)
	Routing._logic_ribbon(bay, "LogicRibbon", [
		board_dock, Vector3(0.015, 0.598, 0.132), Vector3(0.024, 0.577, 0.150), FASCIA_SOCKET
	])

static func _power_harness(bay: Node3D, heater_terminal: Vector3) -> void:
	var power := Vector3(0, 0.610, -0.082)
	Wash.plate(bay, "BoardPowerDock", Vector3(0.070, 0.021, 0.026), power, Wash.dark)
	Wash.plate(bay, "RearSocketDock", Vector3(0.055, 0.031, 0.018), AC_INLET, Wash.dark)
	Wash.plate(bay, "SocketMount", Vector3(0.098, 0.047, 0.028),
		Vector3(0.403, 0.162, -0.208), Wash.steel)
	Wash.plate(bay, "PowerChannel", Vector3(0.040, 0.444, 0.018),
		Vector3(0.431, 0.380, -0.183), Wash.steel)
	Wash.plate(bay, "PowerRail", Vector3(0.883, 0.021, 0.076), Vector3(0, 0.584, -0.128), Wash.steel)
	for i in RangeCavity.WIRE_COLORS.size():
		var at := (i - 1) * 0.009
		var material := RangeCavity.Finish.finish(RangeCavity.WIRE_COLORS[i], 0.05, 0.48)
		Routing._tube(bay, "MainsLead%d" % i, [
			AC_INLET + Vector3(at, 0, 0), Vector3(0.428 + at, 0.164, -0.207),
			Vector3(0.428 + at, 0.606, -0.204), Vector3(0.380, 0.608, -0.136 + at),
			Vector3(at, 0.608, -0.136 + at), power + Vector3(at, 0, 0)
		], 0.0035, Vector3(1, 1, 1), material)
	for i in 2:
		var at := (i * 2 - 1) * 0.011
		Routing._tube(bay, "HeaterPowerLead", [
			power + Vector3(at, 0, 0), Vector3(0.376 + at, 0.613, -0.105),
			Vector3(0.404 + at, 0.604, -0.189), Vector3(0.404 + at, heater_terminal.y + at, -0.213),
			heater_terminal + Vector3(0, at, 0)
		], 0.0037, Vector3(1, 1, 1), RangeCavity._heater)
	for y: float in [0.254, 0.416, 0.558]:
		Wash.plate(bay, "MainsClip", Vector3(0.053, 0.016, 0.036),
			Vector3(0.427, y, -0.192), Wash.satin)

extends RefCounted

const Wash := preload("res://scripts/salvage/dishwasher_wash_art.gd")
const Routing := preload("res://scripts/salvage/fridge_interior_art.gd")
const Finish := preload("res://scripts/salvage/fridge_chassis_art.gd")
const Casing := preload("res://scripts/salvage/washer_casing.gd")
const Modules := preload("res://scripts/salvage/device_module_art.gd")
const AXIS := Vector3(90, 0, 0)
const CROSS := Vector3(0, 0, 90)
const BASE := Vector3(0, 0.0275, -0.025)
const AC_INLET := Vector3(0.365, 0.16, -0.463)
const FASCIA_SOCKET := Vector3(0.025, 0.875, 0.395)
const HEATER_DOCK := Vector3(0.375, 0.500, -0.423)
const TOP_SOCKET := Vector3(-0.334, 0.953, 0.176)
const LINER_BACK := -0.127
const WIRE_COLORS := ["a24937", "ba8b57", "476f78"]

const ENAMEL := "33322e"
static var _enamel := Geo.rust_material(ENAMEL)
static var _liner_enamel := Geo.rust_material(ENAMEL, false, false, true)
static var _gasket := Finish.finish("302826", 0.02, 0.65)
static var _chrome := Geo.rust_material("b5b8b5", true)
static var _heater := Finish.finish("756f61", 0.65, 0.40)
static var _ceramic := Finish.finish("e2d6af", 0.08, 0.43)

# The cabinet is measured from the floor. Collision sections are relative to the base body.
static func frame_sections() -> Array[AABB]:
	var sections := _rails()
	sections.append_array(_liner_sections())
	for i in sections.size():
		sections[i].position -= BASE
	return sections

static func _section(size: Vector3, at: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)

static func _rails() -> Array[AABB]:
	var sections: Array[AABB] = []
	for x: float in [-0.444, 0.444]:
		for z: float in [-0.448, 0.401]:
			sections.append(_section(Vector3(0.040, 0.904, 0.039), Vector3(x, 0.503, z)))
		for y: float in [0.073, 0.941]:
			sections.append(_section(Vector3(0.040, 0.025, 0.859), Vector3(x, y, -0.024)))
	for z: float in [-0.448, 0.401]:
		for y: float in [0.073, 0.941]:
			sections.append(_section(Vector3(0.888, 0.025, 0.039), Vector3(0, y, z)))
	return sections

static func _liner_sections() -> Array[AABB]:
	var sections: Array[AABB] = []
	for side: int in [-1, 1]:
		sections.append(_section(Vector3(0.025, 0.594, 0.54), Vector3(side * 0.406, 0.416, 0.141)))
		sections.append(_section(Vector3(0.812, 0.018, 0.54), Vector3(0, 0.416 + side * 0.294, 0.141)))
	sections.append(_section(Vector3(0.81, 0.594, 0.018), Vector3(0, 0.416, LINER_BACK)))
	return sections

static func build(root: Node3D, spec: Dictionary) -> void:
	Casing.base(root, spec.size)
	var cage := Geo.group(root, -BASE, "Chassis")
	for rail: AABB in _rails():
		Wash.plate(cage, "CabinetRail", rail.size, rail.get_center(), Wash.steel)
	Wash.plate(cage, "Kickplate", Vector3(0.92, 0.066, 0.030), Vector3(0, 0.049, 0.416), Wash.dark)
	_mounts(cage)
	Modules.lid_tabs(root, spec)
	_cavity(cage)
	for mount: Dictionary in spec.brackets:
		var local_pose: Transform3D = mount.pose
		var pose := Transform3D(Basis.IDENTITY, BASE) * local_pose
		var points: PackedVector2Array = mount.points
		match mount.module:
			"motherboard": _board_bay(cage, pose, points)
			"heating_element": _heater_bay(cage, pose, points)

static func _mounts(cage: Node3D) -> void:
	for side: int in [-1, 1]:
		var suffix := "Left" if side < 0 else "Right"
		var x := side * 0.435
		Wash.plate(cage, "DoorHingeSeat" + suffix, Vector3(0.055, 0.073, 0.047),
			Vector3(x, 0.12, 0.417), Wash.steel)
		Wash.seat(cage, Vector3(x, 0.12, 0.438), AXIS)
		Wash.plate(cage, "FasciaBracket" + suffix, Vector3(0.056, 0.062, 0.073),
			Vector3(x, 0.85, 0.431), Wash.steel)
		Wash.seat(cage, Vector3(x, 0.85, 0.468), AXIS)
		for y: float in [0.098, 0.918]:
			Wash.plate(cage, "RearPanelFlange", Vector3(0.064, 0.042, 0.015), Vector3(x, y, -0.4665), Wash.steel)
			Wash.seat(cage, Vector3(x, y, -0.474), AXIS)
			for z: float in [-0.429, 0.395]:
				Wash.plate(cage, "SidePanelFlange", Vector3(0.015, 0.042, 0.052),
					Vector3(side * 0.454, y, z), Wash.steel)
				Wash.seat(cage, Vector3(side * 0.461, y, z), CROSS)
		for z: float in [-0.480, 0.460]:
			var rail_z := -0.448 if z < 0 else 0.401
			Wash.plate(cage, "CooktopSeat", Vector3(0.050, 0.020, absf(z - rail_z) + 0.03),
				Vector3(x, 0.950, (z + rail_z) * 0.5), Wash.steel)

static func _cavity(cage: Node3D) -> void:
	var cavity := Geo.group(cage, Vector3.ZERO, "OvenCavity")
	for section: AABB in _liner_sections():
		Wash.plate(cavity, "EnamelLiner", section.size, section.get_center(), _enamel)
	for y: float in [0.119, 0.710]:
		for z: float in [-0.114, 0.386]:
			Wash.plate(cavity, "LinerCrossmember", Vector3(0.885, 0.023, 0.029), Vector3(0, y, z), Wash.steel)
		for side: int in [-1, 1]:
			Wash.plate(cavity, "LinerHanger", Vector3(0.057, 0.035, 0.54), Vector3(side * 0.423, y, 0.141), Wash.steel)
			Wash.plate(cavity, "LinerSeatTie", Vector3(0.035, 0.032, 0.345), Vector3(side * 0.444, y, -0.282), Wash.steel)
	Routing._mold(cavity, "LinerMouth", [
		Vector4(0.440, 0.096, 0.735, 0.395), Vector4(0.440, 0.096, 0.735, 0.407),
		Vector4(0.427, 0.106, 0.725, 0.411), Vector4(0.397, 0.124, 0.700, 0.411),
		Vector4(0.386, 0.134, 0.691, 0.402), Vector4(0.386, 0.134, 0.691, 0.389)
	], 0.030, _liner_enamel)
	Routing._mold(cavity, "DoorGasket", [
		Vector4(0.421, 0.126, 0.706, 0.407), Vector4(0.421, 0.126, 0.706, 0.414),
		Vector4(0.415, 0.132, 0.700, 0.418), Vector4(0.409, 0.138, 0.694, 0.414),
		Vector4(0.409, 0.138, 0.694, 0.407)
	], 0.032, _gasket)
	_fan(cavity)
	_rack(cavity, "LowerRack", 0.267)
	_rack(cavity, "UpperRack", 0.477)
	_element(cavity, "LowerElement", 0.157)
	_element(cavity, "UpperElement", 0.648)

static func _fan(cavity: Node3D) -> void:
	var fan := Geo.group(cavity, Vector3(0, 0.398, LINER_BACK), "ConvectionFan")
	var recess := Wash._disc(fan, 0.157, 0.039, Vector3(0, 0, 0.018), AXIS, Wash.dark)
	recess.name = "Recess"
	var shroud := TorusMesh.new()
	shroud.inner_radius = 0.138
	shroud.outer_radius = 0.163
	shroud.rings = 48
	shroud.ring_segments = 12
	var rim := Geo.mesh_node(fan, shroud, Vector3(0, 0, 0.043), Geo.DARK, AXIS, false)
	rim.name = "GrilleRim"
	rim.material_override = _enamel
	for i in 9:
		var angle := i * TAU / 9
		var at := Vector3(0, 0.081, 0.04).rotated(Vector3.BACK, angle)
		var blade := Geo.box(fan, Vector3(0.027, 0.080, 0.009), at, Geo.rust(Geo.STEEL, true), false,
			Vector3(0, -26, rad_to_deg(angle) - 25))
		blade.material_override = _heater
	Wash._disc(fan, 0.036, 0.026, Vector3(0, 0, 0.034), AXIS, Wash.satin).name = "FanHub"
	var guard := Geo.group(fan, Vector3(0, 0, 0.052), "ProtectiveGrille")
	for i in range(-4, 5):
		var y := i * 0.026
		var half_width := sqrt(0.153 * 0.153 - y * y)
		Wash._disc(guard, 0.0042, 2 * half_width, Vector3(0, y, 0), CROSS, Wash.steel)
	for x: float in [-0.066, 0.066]:
		Wash._disc(guard, 0.0040, 0.276, Vector3(x, 0, -0.003), Vector3.ZERO, Wash.steel)
	for x: float in [-0.126, 0.126]:
		Wash.seat(fan, Vector3(x, 0.092, 0.045), AXIS)

static func _rack(cavity: Node3D, label: String, y: float) -> void:
	var rack := Geo.group(cavity, Vector3(0, y, 0), label)
	var runners := Geo.group(cavity, Vector3(0, y, 0), label + "Runners")
	for side: int in [-1, 1]:
		Wash.plate(runners, "Runner", Vector3(0.038, 0.014, 0.451), Vector3(side * 0.379, -0.013, 0.147), _heater)
		Wash._disc(rack, 0.006, 0.437, Vector3(side * 0.375, 0, 0.147), AXIS, _chrome)
	for z: float in [-0.068, 0.362]:
		Wash._disc(rack, 0.006, 0.750, Vector3(0, 0, z), CROSS, _chrome)
	for i in 17:
		Wash._disc(rack, 0.0037, 0.430, Vector3((i - 8) * 0.042, -0.001, 0.147), AXIS, _chrome)

static func _element(cavity: Node3D, label: String, y: float) -> void:
	var element := Geo.group(cavity, Vector3(0, y, 0), label)
	for side: int in [-1, 1]:
		Wash._disc(element, 0.018, 0.038, Vector3(side * 0.198, 0, LINER_BACK), AXIS, _ceramic)
		Wash.plate(element, "ElementClip", Vector3(0.024, 0.054, 0.023), Vector3(side * 0.249, 0.028 if y > 0.4 else -0.023, 0.18), Wash.steel)
	Routing._tube(element, "SheathedLoop", [
		Vector3(-0.198, 0, -0.142), Vector3(-0.198, 0, -0.064),
		Vector3(-0.249, 0, -0.020), Vector3(-0.249, 0, 0.311),
		Vector3(0.249, 0, 0.311), Vector3(0.249, 0, -0.020),
		Vector3(0.198, 0, -0.064), Vector3(0.198, 0, -0.142)
	], 0.007, Vector3.UP, _heater)

static func _heater_bay(cage: Node3D, pose: Transform3D, points: PackedVector2Array) -> void:
	var bay := Geo.group(cage, Vector3.ZERO, "RearServiceBay")
	Wash.plate(bay, "HeaterRail", Vector3(0.891, 0.046, 0.024),
		pose.origin - pose.basis.z * 0.013, Wash.steel)
	for side: int in [-1, 1]:
		Wash.plate(bay, "HeaterRailTie", Vector3(0.039, 0.046, 0.260),
			Vector3(side * 0.444, pose.origin.y, -0.322), Wash.steel)
	for point: Vector2 in points:
		Wash.seat(bay, pose * Vector3(point.x, point.y, 0), AXIS)
	Wash._disc(bay, 0.071, 0.054, Vector3(0, 0.398, -0.151), AXIS, Wash.steel).name = "FanHousing"
	# These plugs meet the two ceramic terminals on the standard heater's service face.
	var heater_face := pose.origin + pose.basis.z * 0.25
	Wash.plate(bay, "HeaterFeedDock", Vector3(0.073, 0.053, 0.026), HEATER_DOCK, Wash.dark)
	Wash.plate(bay, "HeaterFeedBracket", Vector3(0.087, 0.038, 0.030),
		Vector3(0.419, 0.500, -0.428), Wash.steel)
	for side: int in [-1, 1]:
		var terminal_y := 0.500 + side * 0.046
		var plug := Vector3(side * 0.15, terminal_y, heater_face.z + 0.006)
		Wash.fitting(bay, "HeaterTerminal" + ("Upper" if side > 0 else "Lower"), plug, AXIS, 0.010)
		var end_y := 0.648 if side > 0 else 0.157
		var material := Finish.finish("a35d42" if side > 0 else "a88b63", 0.08, 0.50)
		Routing._tube(bay, "SwitchedHeaterLead", [
			HEATER_DOCK + Vector3(0, side * 0.014, 0), Vector3(0.305, terminal_y, -0.430), plug
		], 0.0034, Vector3.UP, material)
		for pole: int in [-1, 1]:
			var end := Vector3(pole * 0.198, end_y, -0.146)
			var dock_y := end_y + (0.023 if side > 0 else -0.023)
			var rail_x := side * (0.294 + pole * 0.014)
			Wash.fitting(bay, "ElementDock%d%d" % [side + 1, pole + 1], end, AXIS, 0.011)
			Routing._tube(bay, "ElementFeed", [
				end, Vector3(end.x, dock_y, -0.176), Vector3(rail_x, dock_y, -0.176),
				Vector3(rail_x, dock_y, -0.306), Vector3(rail_x, terminal_y + pole * 0.007, -0.418),
				Vector3(plug.x, terminal_y + pole * 0.007, plug.z), plug
			], 0.004, Vector3.RIGHT if pole == side else Vector3(1, 0.7, 0.4), material)
			Wash.plate(bay, "ElementLeadClip", Vector3(0.024, 0.035, 0.088),
				Vector3(rail_x, dock_y, -0.205), Wash.steel)
		Wash.plate(bay, "LoomMount", Vector3(0.622, 0.025, 0.041), Vector3(0, end_y, -0.155), Wash.steel)

static func _board_bay(cage: Node3D, pose: Transform3D, points: PackedVector2Array) -> void:
	var bay := Geo.group(cage, Vector3.ZERO, "BoardBay")
	var y := pose.origin.y
	Wash.plate(bay, "BoardTray", Vector3(0.344, 0.014, 0.244), Vector3(0, y - 0.007, 0), Wash.satin)
	for x: float in [-0.303, 0.303]:
		Wash.plate(bay, "TraySupport", Vector3(0.286, 0.027, 0.077), Vector3(x, y - 0.014, 0), Wash.steel)
		Wash.plate(bay, "TrayTie", Vector3(0.040, 0.027, 0.860), Vector3(signf(x) * 0.444, y - 0.028, -0.024), Wash.steel)
	for point: Vector2 in points:
		Wash.seat(bay, pose * Vector3(point.x, point.y, 0), Vector3.ZERO)
	Wash.plate(bay, "LogicRail", Vector3(0.076, 0.025, 0.299), Vector3(0.025, 0.907, 0.257), Wash.steel)
	Wash.plate(bay, "LogicRailTie", Vector3(0.884, 0.022, 0.034), Vector3(0, 0.907, 0.399), Wash.steel)
	Wash.plate(bay, "BoardLogicDock", Vector3(0.174, 0.024, 0.030), Vector3(0, 0.924, 0.107), Wash.dark)
	Wash.plate(bay, "ConsoleLogicPlug", Vector3(0.065, 0.027, 0.022), FASCIA_SOCKET, Wash.satin)
	Wash.plate(bay, "ConsolePlugBracket", Vector3(0.068, 0.036, 0.026), Vector3(0.025, 0.891, 0.393), Wash.steel)
	Routing._logic_ribbon(bay, "LogicRibbon", [Vector3(0, 0.929, 0.107), Vector3(0.025, 0.925, 0.202),
		Vector3(0.025, 0.923, 0.353), FASCIA_SOCKET])
	for z: float in [0.211, 0.321]:
		Wash.plate(bay, "RibbonClip", Vector3(0.048, 0.016, 0.014), Vector3(0.025, 0.923, z), Wash.satin)
	_power_harness(bay)

static func _power_harness(bay: Node3D) -> void:
	Wash.plate(bay, "BoardPowerDock", Vector3(0.078, 0.027, 0.030), Vector3(0, 0.941, -0.095), Wash.dark)
	Wash.plate(bay, "PowerRail", Vector3(0.877, 0.022, 0.095), Vector3(0, 0.906, -0.170), Wash.steel)
	Wash.plate(bay, "RearSocketDock", Vector3(0.056, 0.026, 0.018), AC_INLET, Wash.dark)
	Wash.plate(bay, "SocketMount", Vector3(0.102, 0.056, 0.026), Vector3(0.403, 0.16, -0.451), Wash.steel)
	Wash.plate(bay, "PowerChannel", Vector3(0.048, 0.770, 0.022), Vector3(0.424, 0.543, -0.439), Wash.steel)
	Wash.plate(bay, "CooktopPowerDock", Vector3(0.064, 0.019, 0.037), TOP_SOCKET, Wash.satin)
	Wash.plate(bay, "CooktopDockSupport", Vector3(0.134, 0.035, 0.048), Vector3(-0.395, 0.929, 0.176), Wash.steel)
	for i in WIRE_COLORS.size():
		var at := (i - 1) * 0.011
		var finish := Finish.finish(WIRE_COLORS[i], 0.05, 0.48)
		Routing._tube(bay, "MainsLead%d" % i, [
			AC_INLET + Vector3(at, 0, 0), Vector3(0.417 + at, 0.160 + at, -0.422),
			Vector3(0.417 + at, 0.931, -0.421), Vector3(0.417 + at, 0.931, -0.157 + at),
			Vector3(at, 0.930, -0.157 + at), Vector3(at, 0.941, -0.095)
		], 0.0037, Vector3(1, 1, 1), finish)
		Routing._tube(bay, "CooktopLead%d" % i, [
			Vector3(at, 0.938, -0.095), Vector3(-0.350 + at, 0.929, -0.146 + at),
			Vector3(-0.412 + at, 0.941, -0.092), Vector3(-0.412 + at, 0.941, 0.176 + at),
			TOP_SOCKET + Vector3(at, 0, 0)
		], 0.0037, Vector3.UP, finish)
	for side: int in [-1, 1]:
		var lead := side * 0.010
		Routing._tube(bay, "HeaterPowerLead", [
			Vector3(lead, 0.939, -0.095), Vector3(lead, 0.930, -0.194),
			Vector3(0.400 + lead, 0.930, -0.194), Vector3(0.400 + lead, 0.928, -0.414),
			Vector3(0.400 + lead, 0.500 + lead, -0.414), HEATER_DOCK + Vector3(0, lead, 0)
		], 0.0035, Vector3(1, 1, 1), Finish.finish("a5704e", 0.05, 0.48))
	for y: float in [0.288, 0.659, 0.876]:
		Wash.plate(bay, "MainsClip", Vector3(0.064, 0.014, 0.042), Vector3(0.412, y, -0.425), Wash.satin)
	for x: float in [-0.270, 0.270]:
		Wash.plate(bay, "TrayWireClip", Vector3(0.019, 0.017, 0.055), Vector3(x, 0.927, -0.151), Wash.satin)

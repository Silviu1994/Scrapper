extends RefCounted

const Wash := preload("res://scripts/salvage/dishwasher_wash_art.gd")
const Routing := preload("res://scripts/salvage/fridge_interior_art.gd")
const Finish := preload("res://scripts/salvage/fridge_chassis_art.gd")
const Modules := preload("res://scripts/salvage/device_module_art.gd")
const Casing := preload("res://scripts/salvage/washer_casing.gd")
const AXIS := Vector3(90, 0, 0)
const CROSS := Vector3(0, 0, 90)
const SOCKET := Vector3(0.400, 0.083, -0.208)
const FASCIA_SOCKET := Vector3(0.347, 0.353, 0.168)
const LINER_X := -0.150
const LINER_BACK := -0.188
const BASE_Y := 0.025
const ENAMEL := "e2d9c7"
static var _enamel := Geo.rust_material(ENAMEL)
static var _seal := Finish.finish("3b3330", 0.07, 0.59)
static var _glass := Routing._glass("c2d4c568")
static var _mica := Finish.finish("b79a72", 0.08, 0.56)

static func _box(center: Vector3, size: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)

static func _rails() -> Array[AABB]:
	var rails: Array[AABB] = []
	for x: float in [-0.456, 0.456]:
		for z: float in [-0.204, 0.153]:
			rails.append(_box(Vector3(x, 0.257, z), Vector3(0.044, 0.414, 0.036)))
		for y: float in [0.063, 0.449]:
			rails.append(_box(Vector3(x, y, -0.025), Vector3(0.038, 0.031, 0.357)))
	for y: float in [0.067, 0.443]:
		for z: float in [-0.207, 0.163]:
			rails.append(_box(Vector3(0, y, z), Vector3(0.919, 0.032, 0.037)))
	for x: float in [-0.461, 0.167]:
		rails.append(_box(Vector3(x, 0.260, 0.169), Vector3(0.035, 0.385, 0.025)))
	return rails

static func frame_sections() -> Array[AABB]:
	var sections := _rails()
	# Leave the food compartment and rear service face open to the tool.
	for x: float in [-0.421, 0.121]:
		sections.append(_box(Vector3(x, 0.257, -0.007), Vector3(0.016, 0.289, 0.351)))
	for y: float in [0.112, 0.395]:
		sections.append(_box(Vector3(LINER_X, y, -0.007), Vector3(0.535, 0.016, 0.351)))
	sections.append(_box(Vector3(LINER_X, 0.257, LINER_BACK), Vector3(0.535, 0.283, 0.018)))
	for i in sections.size():
		sections[i].position.y -= BASE_Y
	return sections

static func build(root: Node3D, spec: Dictionary) -> void:
	var chassis := Geo.group(root, Vector3.DOWN * BASE_Y, "Chassis")
	Casing.plinth(root, spec.size)
	Modules.lid_tabs(root, spec)
	for rail: AABB in _rails():
		Wash.plate(chassis, "FoldedRail", rail.size, rail.get_center(), Wash.steel)
	_panel_seats(chassis)
	_cavity(chassis)
	_service(chassis, spec.brackets)

static func _panel_seats(root: Node3D) -> void:
	for side: int in [-1, 1]:
		for y: float in [0.090, 0.430]:
			Wash.plate(root, "BackPanelTab", Vector3(0.041, 0.039, 0.019),
				Vector3(side * 0.460, y, -0.214), Wash.steel)
			Wash.seat(root, Vector3(side * 0.460, y, -0.223), AXIS)
			for z: float in [-0.180, 0.140]:
				Wash.plate(root, "SidePanelTab", Vector3(0.027, 0.039, 0.054),
					Vector3(side * 0.462, y, z), Wash.steel)
				Wash.seat(root, Vector3(side * 0.474, y, z), CROSS)
	# The inner pair uses the liner's right jamb, inside the fascia.
	for x: float in [-0.460, 0.167]:
		for y: float in [0.090, 0.430]:
			Wash.seat(root, Vector3(x, y, 0.180), AXIS)
	for y: float in [0.148, 0.372]:
		Wash.plate(root, "HingePostReturn", Vector3(0.040, 0.057, 0.018),
			Vector3(-0.448, y, 0.172), Wash.steel)

static func _cavity(root: Node3D) -> void:
	var cavity := Geo.group(root, Vector3(LINER_X, 0, 0), "MicrowaveCavity")
	var liner := Routing._mold(cavity, "RoundedEnamelLiner", [
		Vector4(0.236, 0.135, 0.371, LINER_BACK),
		Vector4(0.257, 0.118, 0.390, LINER_BACK + 0.008),
		Vector4(0.272, 0.107, 0.401, LINER_BACK + 0.027),
		Vector4(0.272, 0.107, 0.401, 0.160),
		Vector4(0.275, 0.103, 0.404, 0.179),
		Vector4(0.285, 0.094, 0.411, 0.187)
	], 0.041, _enamel, -1)
	# Both the food well and its service-side enamel are visible in teardown.
	liner.material_override = Geo.rust_material(ENAMEL, false, false, true)
	Routing._mold(cavity, "LinerMouth", [
		Vector4(0.287, 0.095, 0.411, 0.172), Vector4(0.287, 0.095, 0.411, 0.185),
		Vector4(0.282, 0.100, 0.406, 0.187), Vector4(0.272, 0.107, 0.401, 0.184)
	], 0.030, _seal)
	for z: float in [-0.163, 0.133]:
		Wash.plate(root, "LinerCrossmember", Vector3(0.918, 0.026, 0.036),
			Vector3(0, 0.094, z), Wash.steel)
	Wash.plate(root, "TurntableMountRail", Vector3(0.080, 0.016, 0.312),
		Vector3(LINER_X, 0.080, -0.015), Wash.steel)
	var drive := Geo.group(cavity, Vector3(0, 0, -0.005), "TurntableDrive")
	Wash._disc(drive, 0.041, 0.029, Vector3(0, 0.090, 0), Vector3.ZERO, Wash.steel).name = "DriveMotor"
	Wash._disc(drive, 0.018, 0.024, Vector3(0, 0.114, 0), Vector3.ZERO, Wash.dark).name = "DriveCoupling"
	var carrier := TorusMesh.new()
	carrier.inner_radius = 0.108
	carrier.outer_radius = 0.119
	carrier.rings = 40
	carrier.ring_segments = 8
	var ring := Geo.mesh_node(drive, carrier, Vector3(0, 0.112, 0), Geo.DARK, Vector3.ZERO, false)
	ring.material_override = Wash.steel
	ring.name = "RollerRing"
	for i in 3:
		var angle := i * TAU / 3.0
		var point := Vector3(0.113, 0.116, 0).rotated(Vector3.UP, angle)
		Wash._disc(drive, 0.010, 0.017, point, Vector3(0, rad_to_deg(angle), 90),
			_mica).name = "Roller%d" % i
	var glass := Wash._disc(drive, 0.155, 0.009, Vector3(0, 0.130, 0), Vector3.ZERO, _glass)
	glass.name = "GlassTurntable"
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lip := TorusMesh.new()
	lip.inner_radius = 0.145
	lip.outer_radius = 0.157
	lip.rings = 48
	lip.ring_segments = 8
	var rim := Geo.mesh_node(drive, lip, Vector3(0, 0.132, 0), Geo.rust(Geo.STEEL, true), Vector3.ZERO, false)
	rim.name = "TurntableRim"
	rim.material_override = _glass
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Wash.plate(cavity, "WaveguideMicaCover", Vector3(0.004, 0.105, 0.097),
		Vector3(0.270, 0.166, 0.035), _mica)
	for z: float in [0.002, 0.068]:
		Wash._disc(cavity, 0.006, 0.004, Vector3(0.267, 0.166, z), CROSS, Wash.steel)
	for y: float in [0.292, 0.308, 0.324]:
		for i in 9:
			Wash._disc(cavity, 0.004, 0.002, Vector3(-0.144 + i * 0.015, y, LINER_BACK + 0.003), AXIS, _seal)

static func _service(root: Node3D, brackets: Array) -> void:
	var bay := Geo.group(root, Vector3.ZERO, "ServiceBay")
	var board := Transform3D.IDENTITY
	var transformer := Transform3D.IDENTITY
	var magnetron := Transform3D.IDENTITY
	for bracket: Dictionary in brackets:
		var pose: Transform3D = bracket.pose
		pose.origin.y += BASE_Y
		var points: PackedVector2Array = bracket.points
		var axis := AXIS if bracket.module == "magnetron" else Vector3.ZERO
		for point: Vector2 in points:
			Wash.seat(bay, pose * Vector3(point.x, point.y, 0), axis)
		match bracket.module:
			"motherboard": board = pose
			"transformer": transformer = pose
			"magnetron": magnetron = pose
	_board_tray(bay, board)
	_transformer_cradle(bay, transformer)
	_waveguide(bay, magnetron)
	_harness(bay, board, transformer, magnetron)

static func _board_tray(bay: Node3D, pose: Transform3D) -> void:
	var at := pose.origin
	Wash.plate(bay, "BoardTray", Vector3(0.322, 0.012, 0.227), at + Vector3.DOWN * 0.008, Wash.satin)
	# A folded crossmember carries the tray from both upper side rails.
	# Its front position leaves the transformer and its extraction path clear.
	Wash.plate(bay, "TrayCrossmember", Vector3(0.918, 0.014, 0.044),
		Vector3(0, at.y - 0.018, 0.112), Wash.steel)
	for side: int in [-1, 1]:
		Wash.plate(bay, "BoardTrayHangerLeft" if side < 0 else "BoardTrayHangerRight",
			Vector3(0.036, 0.057, 0.046), Vector3(side * 0.456, at.y + 0.012, 0.112), Wash.steel)
	Wash.plate(bay, "FrontHarnessRail", Vector3(0.910, 0.018, 0.029),
		Vector3(0, 0.395, 0.151), Wash.steel)

static func _transformer_cradle(bay: Node3D, pose: Transform3D) -> void:
	var at := pose.origin
	Wash.plate(bay, "TransformerCradle", Vector3(0.326, 0.018, 0.226),
		Vector3(0.302, at.y - 0.009, at.z), Wash.steel)
	for z: float in [-0.102, 0.063]:
		for x: float in [0.164, 0.441]:
			Wash.plate(bay, "CradleUpright", Vector3(0.029, 0.186, 0.032),
				Vector3(x, 0.148, z), Wash.steel)
			Wash.plate(bay, "CradleFoot", Vector3(0.044, 0.014, 0.065),
				Vector3(x, 0.051, z), Wash.satin)

static func _waveguide(bay: Node3D, pose: Transform3D) -> void:
	var at := pose.origin
	Wash.plate(bay, "WaveguideFlange", Vector3(0.177, 0.117, 0.018),
		Vector3(at.x, at.y, at.z + 0.008), Wash.steel)
	Wash._disc(bay, 0.044, 0.014, at + Vector3.BACK * 0.005, AXIS, Wash.satin).name = "MagnetronCoupling"
	Wash._disc(bay, 0.025, 0.016, at + Vector3.BACK * 0.004, AXIS, Wash.dark).name = "AntennaPort"
	Wash.plate(bay, "WaveguideElbow", Vector3(0.201, 0.077, 0.070),
		Vector3(0.219, at.y + 0.020, at.z + 0.039), Wash.satin)
	Wash.plate(bay, "WaveguideCavityFlange", Vector3(0.020, 0.127, 0.116),
		Vector3(0.128, at.y + 0.024, at.z + 0.037), Wash.steel)

static func _harness(bay: Node3D, board: Transform3D, transformer: Transform3D,
		magnetron: Transform3D) -> void:
	var logic_dock := board * Vector3(0, -0.091, 0.027)
	var socket_plug := FASCIA_SOCKET - Vector3.BACK * 0.010
	Wash.plate(bay, "BoardLogicDock", Vector3(0.176, 0.016, 0.026), logic_dock, Wash.dark)
	Wash.plate(bay, "FasciaLogicPlug", Vector3(0.056, 0.021, 0.013), socket_plug, Wash.satin)
	Wash.plate(bay, "FasciaPlugSupport", Vector3(0.065, 0.058, 0.038),
		Vector3(socket_plug.x, 0.372, socket_plug.z - 0.014), Wash.steel)
	Routing._logic_ribbon(bay, "LogicRibbon", [
		logic_dock, Vector3(-0.109, 0.429, 0.146), Vector3(0.156, 0.423, 0.146),
		Vector3(0.288, 0.418, 0.141), Vector3(socket_plug.x, 0.403, 0.144), socket_plug
	])
	Wash.plate(bay, "RibbonClip", Vector3(0.033, 0.024, 0.041), Vector3(0.162, 0.417, 0.146), Wash.satin)

	var power_dock := board * Vector3(0, 0.074, 0.048)
	Wash.plate(bay, "BoardPowerDock", Vector3(0.065, 0.015, 0.023), power_dock, Wash.dark)
	Wash.plate(bay, "RearSocketDock", Vector3(0.055, 0.037, 0.026), SOCKET, Wash.dark)
	Wash.plate(bay, "SocketMount", Vector3(0.121, 0.033, 0.022), Vector3(0.403, 0.065, -0.202), Wash.steel)
	Wash.plate(bay, "RearLoomRail", Vector3(0.032, 0.392, 0.026), Vector3(0.434, 0.245, -0.196), Wash.steel)
	var colors: Array[String] = ["b2683f", "477382", "528271"]
	for i in colors.size():
		var offset := (i - 1) * 0.009
		var color := Finish.finish(colors[i], 0.05, 0.47)
		Routing._tube(bay, "MainsLead%d" % i, [
			SOCKET + Vector3(offset, 0, 0), Vector3(0.419 + offset, 0.100, -0.193),
			Vector3(0.419 + offset, 0.406, -0.193), Vector3(0.370, 0.417, -0.143 + offset),
			Vector3(-0.061, 0.444, -0.143 + offset), power_dock + Vector3(offset, 0, 0)
		], 0.0035, Vector3(1, 1, 1), color)
	for y: float in [0.151, 0.276, 0.377]:
		Wash.plate(bay, "MainsClip", Vector3(0.047, 0.014, 0.023), Vector3(0.418, y, -0.193), Wash.satin)
	for side: int in [-1, 1]:
		var color := Finish.finish("a54f38" if side < 0 else "4e4750", 0.05, 0.50)
		var primary := transformer * Vector3(side * 0.069, -0.076, 0.198)
		var secondary := transformer * Vector3(side * 0.019, -0.076, 0.198)
		var filament := magnetron * Vector3(side * 0.019, -0.052, 0.177)
		Wash.plate(bay, "TransformerPlug", Vector3(0.013, 0.013, 0.014), primary, Wash.dark)
		Wash.plate(bay, "MagnetronPlug", Vector3(0.012, 0.013, 0.012), filament, Wash.dark)
		Routing._tube(bay, "TransformerPrimary", [
			power_dock + Vector3(side * 0.025, 0, 0), Vector3(0.187, 0.434, -0.126 + side * 0.010),
			Vector3(0.412, 0.435, -0.120 + side * 0.010), Vector3(0.420, 0.438, 0.047 + side * 0.008), primary
		], 0.0034, Vector3(1, 1, 1), color)
		Routing._tube(bay, "MagnetronFeed", [
			secondary, Vector3(0.407, 0.445, 0.089 + side * 0.008),
			Vector3(0.425 + side * 0.008, 0.386, 0.097),
			Vector3(0.425 + side * 0.008, 0.102 + side * 0.014, 0.081),
			Vector3(0.392, 0.100 + side * 0.014, -0.168), filament
		], 0.0040, Vector3(1, 1, 1), color)
	for y: float in [0.131, 0.277]:
		Wash.plate(bay, "FilamentClip", Vector3(0.047, 0.015, 0.028), Vector3(0.424, y, 0.089), Wash.satin)
	Wash.plate(bay, "FilamentChannel", Vector3(0.024, 0.321, 0.025),
		Vector3(0.443, 0.209, 0.088), Wash.steel)

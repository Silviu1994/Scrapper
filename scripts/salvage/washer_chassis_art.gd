extends RefCounted

const Finish := preload("res://scripts/salvage/fridge_chassis_art.gd")
const Routing := preload("res://scripts/salvage/fridge_interior_art.gd")
const DryerAir := preload("res://scripts/salvage/dryer_air_art.gd")
const AXIS := Vector3(90, 0, 0)
const ACROSS := Vector3(0, 0, 90)
const STEEL := "575a59"
const ZINC := "9a968b"
const INK := "272723"
static var _steel := Finish.finish(STEEL, 0.63, 0.40)
static var _zinc := Finish.finish(ZINC, 0.64, 0.37)
static var _dark := Finish.finish(INK, 0.08, 0.57)

static func build(root: Node3D, spec: Dictionary) -> void:
	# The coordinates inside the chassis group are measured from the floor.
	var chassis := Geo.group(root, Vector3(0, -0.0275, 0.025), "Chassis")
	_base(chassis)
	_cage(chassis)
	_cradle(root, spec.cradle)
	for tab: Dictionary in spec.lid_tabs:
		var at: Vector3 = chassis.transform.affine_inverse() * tab.rim
		_plate(chassis, Vector3(0.038, 0.020, 0.016), at - tab.out * 0.017)
		var rear_anchor := -0.444 if tab.out.z < 0 else 0.401
		_span(chassis, at - tab.out * 0.02 + Vector3.DOWN * 0.018,
			Vector3(at.x, at.y - 0.018, rear_anchor), 0.039, 0.009)
		_seat(chassis, at - tab.out * 0.009, AXIS, 0.006)
	for mount: Dictionary in spec.brackets:
		var pose: Transform3D = chassis.transform.affine_inverse() * mount.pose
		var points: PackedVector2Array = mount.points
		match mount.module:
			"motherboard": _board_bay(chassis, pose, points)
			"drum": _suspension(chassis, pose, points)
			"heating_element": _heater_seats(chassis, pose, points, spec.map_symbol == "dryer")
			"motor": _base_seats(chassis, pose, points)
			"generic_pump":
				_base_seats(chassis, pose, points)
				_plumbing(chassis, pose.origin + pose.basis.z * 0.1)
	if spec.map_symbol == "dryer":
		DryerAir.chassis(chassis)

static func _plate(root: Node3D, size: Vector3, at: Vector3, title := "", material: Material = null) -> MeshInstance3D:
	var radius := minf(0.008, size[size.min_axis_index()] * 0.37)
	var piece := Geo.rounded_box(root, size, at, STEEL, radius)
	if not title.is_empty():
		piece.name = title
	piece.material_override = material if material else _steel
	return piece

static func _span(root: Node3D, a: Vector3, b: Vector3, width: float, gauge: float,
		title := "", material: Material = null) -> MeshInstance3D:
	var piece := _plate(root, Vector3(width, gauge, a.distance_to(b)), a.lerp(b, 0.5), title, material)
	piece.basis = Basis.looking_at(b - a)
	return piece

static func _seat(root: Node3D, at: Vector3, axis: Vector3, radius: float, title := "") -> void:
	var cup := Geo.drum(root, radius * 2.0, 0.008, at, ZINC, axis, 24)
	if not title.is_empty():
		cup.name = title
	cup.material_override = _zinc
	Geo.drum(root, radius, 0.009, at, INK, axis, 18).material_override = _dark

static func _base(root: Node3D) -> void:
	_plate(root, Vector3(0.936, 0.029, 0.923), Vector3(0, 0.042, -0.024), "PressedBase")
	# Recess the service well below the motor's lower cooling fins.
	_plate(root, Vector3(0.62, 0.008, 0.80), Vector3(-0.105, 0.059, -0.02), "FloorPan", _zinc)
	_plate(root, Vector3(0.21, 0.008, 0.442), Vector3(0.31, 0.059, 0.159), "", _zinc)
	_plate(root, Vector3(0.95, 0.062, 0.077), Vector3(0, 0.048, 0.405), "KickRail", _dark)
	_plate(root, Vector3(0.938, 0.048, 0.057), Vector3(0, 0.053, -0.442))
	for side: int in [-1, 1]:
		var x := side * 0.437
		_plate(root, Vector3(0.070, 0.048, 0.865), Vector3(x, 0.058, -0.025))
		_plate(root, Vector3(0.006, 0.033, 0.865), Vector3(x - side * 0.032, 0.085, -0.025))
		for z: float in [-0.411, 0.397]:
			var foot := Vector3(side * 0.418, 0.015, z)
			Geo.drum(root, 0.045, 0.030, foot, INK, Vector3.ZERO, 24, 0.92).material_override = _dark
			Geo.drum(root, 0.030, 0.014, foot + Vector3.UP * 0.014, ZINC).material_override = _zinc

static func _cage(root: Node3D) -> void:
	for side: int in [-1, 1]:
		var x := side * 0.444
		for z: float in [-0.452, 0.393]:
			var end := signf(z)
			if side > 0 and z < 0:
				# Fold the upright outboard at the motor's wrench opening.
				_plate(root, Vector3(0.045, 0.067, 0.014), Vector3(x, 0.0935, z), "CabinetPost")
				_plate(root, Vector3(0.012, 0.071, 0.034), Vector3(0.456, 0.1625, z + 0.010), "WrenchNotch")
				_plate(root, Vector3(0.045, 0.755, 0.014), Vector3(x, 0.5755, z), "CabinetPost")
			else:
				_plate(root, Vector3(0.045, 0.893, 0.014), Vector3(x, 0.507, z), "CabinetPost")
			_plate(root, Vector3(0.014, 0.893, 0.041), Vector3(x + side * 0.016, 0.507, z - end * 0.017))
			_plate(root, Vector3(0.052, 0.050, 0.045), Vector3(x, 0.092, z - end * 0.010))
			for y: float in [0.098, 0.918]:
				_seat(root, Vector3(side * 0.462, y, -0.429 if z < 0 else 0.395), ACROSS, 0.006)
				if z < 0:
					_plate(root, Vector3(0.051, 0.035, 0.017), Vector3(x, y, -0.459))
					_seat(root, Vector3(side * 0.435, y, -0.467), AXIS, 0.006)
		for y: float in [0.10, 0.70, 0.85]:
			_plate(root, Vector3(0.044, 0.042, 0.026), Vector3(x, y, 0.40))
			_seat(root, Vector3(side * 0.435, y, 0.411), AXIS, 0.006)
		_plate(root, Vector3(0.038, 0.029, 0.865), Vector3(x, 0.94, -0.027), "CabinetTopRail")
	_plate(root, Vector3(0.899, 0.029, 0.055), Vector3(0, 0.94, 0.39))
	_plate(root, Vector3(0.899, 0.029, 0.052), Vector3(0, 0.94, -0.444))

static func _cradle(root: Node3D, sections: Array[AABB]) -> void:
	var cradle := Geo.group(root, Vector3.ZERO, "DrumCradle")
	for section in sections:
		var at := section.get_center()
		# Keep the existing service and collision route. The top rail is
		# flush with the lid's return, and unsupported edges are hemmed.
		var size := section.size
		var trim := maxf(section.end.y - 0.928, 0)
		size.y -= trim
		at.y -= trim * 0.5
		_plate(cradle, size, at)
		if size.y > 0.30:
			var flange := Vector3(at.x, 0.037, at.z)
			_plate(cradle, Vector3(0.071, 0.025, 0.071), flange, "", _zinc)

static func _suspension(root: Node3D, pose: Transform3D, points: PackedVector2Array) -> void:
	for i in points.size():
		var p := pose * Vector3(points[i].x, points[i].y, 0)
		var outer := signf(p.x)
		_span(root, p + Vector3(0, 0, -0.016), Vector3(outer * 0.345, p.y, 0.382),
			0.054, 0.044, "SuspensionArm%d" % i)
		var bush := Geo.drum(root, 0.035, 0.031, p + Vector3.FORWARD * 0.012, INK, AXIS, 32)
		bush.material_override = _dark
		bush.name = "IsolationBush%d" % i
		_seat(root, p + Vector3.FORWARD * 0.002, AXIS, 0.012, "DrumSeat%d" % i)
	# The rear of the vessel nests between two rubber saddles carried by
	# the lower cradle, removing any cantilever at its four front ears.
	for side: int in [-1, 1]:
		_plate(root, Vector3(0.046, 0.049, 0.29), Vector3(side * 0.239, 0.170, -0.104))
		var pad := _plate(root, Vector3(0.065, 0.025, 0.214),
			Vector3(side * 0.213, 0.220, -0.103), "TubSaddle", _dark)
		pad.rotation_degrees.z = side * 44.0
		_plate(root, Vector3(0.053, 0.137, 0.045), Vector3(side * 0.235, 0.129, -0.070))

static func _base_seats(root: Node3D, pose: Transform3D, points: PackedVector2Array) -> void:
	for p: Vector2 in points:
		var at := pose * Vector3(p.x, p.y, 0)
		_seat(root, at - pose.basis.z * 0.003, AXIS, 0.010)
		# Individual pressed legs leave the middle free for the low tub.
		var foot := at - pose.basis.z * 0.024
		_plate(root, Vector3(0.030, 0.024, 0.044), foot + Vector3.DOWN * 0.010, "ModuleSeat", _zinc)
		var lower := Vector3(foot.x, 0.054, foot.z)
		var rise := maxf(0.011, foot.y - lower.y)
		_plate(root, Vector3(0.024, rise, 0.029), lower + Vector3.UP * rise * 0.5)
	if pose.origin.z > 0:
		var pad_height := pose.origin.y - 0.147
		_plate(root, Vector3(0.176, pad_height, 0.149),
			Vector3(pose.origin.x, 0.058 + pad_height * 0.5, pose.origin.z + 0.089), "PumpCradle")

static func _heater_seats(root: Node3D, pose: Transform3D, points: PackedVector2Array, dryer: bool) -> void:
	for pt: Vector2 in points:
		var p := pose * Vector3(pt.x, pt.y, 0)
		_seat(root, p + Vector3.DOWN * 0.004, Vector3.ZERO, 0.010)
	var at := pose.origin
	if dryer:
		# Separate outriggers leave an opening for the hot-air plenum.
		for side: int in [-1, 1]:
			_plate(root, Vector3(0.29, 0.014, 0.039), at + Vector3(side * 0.305, -0.014, 0), "HeaterChannel")
	else:
		_plate(root, Vector3(0.9, 0.014, 0.039), at + Vector3.DOWN * 0.014, "HeaterChannel")
	for side: int in [-1, 1]:
		_span(root, at + Vector3(side * 0.44, -0.014, 0),
			Vector3(side * 0.44, at.y - 0.014, -0.452), 0.035, 0.025)

static func _board_bay(root: Node3D, pose: Transform3D, points: PackedVector2Array) -> void:
	var bay := Geo.group(root, Vector3.ZERO, "BoardBay")
	var y := pose.origin.y
	_plate(bay, Vector3(0.380, 0.005, 0.254), Vector3(0, y - 0.005, 0.003), "BoardTray", _zinc)
	_plate(bay, Vector3(0.38, 0.022, 0.008), Vector3(0, y + 0.002, -0.124), "", _zinc)
	_plate(bay, Vector3(0.38, 0.011, 0.008), Vector3(0, y - 0.002, 0.129), "", _zinc)
	for side: int in [-1, 1]:
		_plate(bay, Vector3(0.008, 0.025, 0.251), Vector3(side * 0.186, y + 0.002, 0.003), "", _zinc)
		_plate(bay, Vector3(0.266, 0.012, 0.102), Vector3(side * 0.313, y - 0.008, 0.014))
		_plate(bay, Vector3(0.032, 0.044, 0.110), Vector3(side * 0.434, y + 0.017, 0.014))
	for i in points.size():
		var p := pose * Vector3(points[i].x, points[i].y, 0)
		_seat(bay, p + Vector3.DOWN * 0.004, Vector3.ZERO, 0.007, "BoardSeat%d" % i)
	_electrics(bay)

static func _electrics(bay: Node3D) -> void:
	_plate(bay, Vector3(0.155, 0.014, 0.039), Vector3(0, 0.909, 0.117))
	_plate(bay, Vector3(0.15, 0.022, 0.027), Vector3(0, 0.926, 0.110), "BoardLogicSocket", _dark)
	_plate(bay, Vector3(0.074, 0.009, 0.281), Vector3(0, 0.920, 0.252), "LogicSupport")
	_plate(bay, Vector3(0.059, 0.052, 0.018), Vector3(0, 0.902, 0.392))
	_plate(bay, Vector3(0.048, 0.019, 0.022), Vector3(0, 0.882, 0.397), "ConsolePlug", _zinc)
	Routing._logic_ribbon(bay, "LogicRibbon", [Vector3(0, 0.932, 0.111),
		Vector3(0, 0.932, 0.36), Vector3(0, 0.932, 0.38),
		Vector3(0, 0.882, 0.387), Vector3(0, 0.882, 0.398)])
	for z: float in [0.218, 0.315]:
		_plate(bay, Vector3(0.046, 0.007, 0.016), Vector3(0, 0.936, z), "RibbonClip", _zinc)
	_plate(bay, Vector3(0.092, 0.034, 0.036), Vector3(0, 0.936, -0.092), "BoardPowerPlug", _dark)
	_plate(bay, Vector3(0.065, 0.038, 0.039), Vector3(0.422, 0.929, -0.443), "RearPowerSocket", _dark)
	var colors := ["b24832", "b98449", "526779"]
	for i in colors.size():
		var offset := i * 0.009
		Routing._tube(bay, "PowerWire%d" % i, [Vector3(-0.016 + offset, 0.940, -0.100),
			Vector3(-0.016 + offset, 0.933, -0.155 - offset),
			Vector3(0.405 + offset, 0.933, -0.155 - offset),
			Vector3(0.405 + offset, 0.933, -0.437)], 0.0035, Vector3.UP,
			Finish.finish(colors[i], 0.07, 0.43))
	_plate(bay, Vector3(0.09, 0.026, 0.090), Vector3(0.168, 0.914, -0.158), "WireBridge")
	_plate(bay, Vector3(0.021, 0.009, 0.047), Vector3(0.166, 0.939, -0.166), "PowerClip", _zinc)
	_plate(bay, Vector3(0.055, 0.018, 0.017), Vector3(0.415, 0.935, -0.30), "PowerClip", _zinc)

static func _plumbing(root: Node3D, pump: Vector3) -> void:
	var plumbing := Geo.group(root, Vector3.ZERO, "DrainPlumbing")
	var suction := pump + Vector3(0, -0.022, 0.099)
	Routing._tube(plumbing, "SumpHose", [suction, Vector3(pump.x, suction.y, 0.380),
		Vector3(-0.265, 0.121, 0.377), Vector3(-0.18, 0.121, 0.347), Vector3(-0.15, 0.125, 0.23),
		Vector3(-0.15, 0.148, 0.18)], 0.019, Vector3.RIGHT, _dark)
	Geo.drum(plumbing, 0.024, 0.016, suction + Vector3.BACK * 0.011, ZINC, AXIS).material_override = _zinc
	var drain := pump + Vector3(0.032, 0.099, 0.034)
	Routing._tube(plumbing, "DrainHose", [drain, drain + Vector3.UP * 0.040,
		Vector3(-0.404, 0.343, 0.337), Vector3(-0.424, 0.18, 0.185),
		Vector3(-0.424, 0.15, -0.388), Vector3(-0.431, 0.49, -0.431),
		Vector3(-0.429, 0.81, -0.444)], 0.014, Vector3.RIGHT, Finish.finish("41676a", 0.02, 0.49))
	Geo.drum(plumbing, 0.021, 0.013, drain + Vector3.UP * 0.007, ZINC).material_override = _zinc
	for z: float in [-0.22, 0.03]:
		_plate(plumbing, Vector3(0.031, 0.078, 0.034), Vector3(-0.427, 0.111, z))
		_seat(plumbing, Vector3(-0.424, 0.16, z), AXIS, 0.011)
	for y: float in [0.36, 0.67]:
		_plate(plumbing, Vector3(0.035, 0.026, 0.033), Vector3(-0.439, y, -0.427), "DrainClip", _zinc)
	_plate(plumbing, Vector3(0.045, 0.044, 0.041), Vector3(-0.43, 0.819, -0.451), "DrainBulkhead")
	_plate(plumbing, Vector3(0.049, 0.042, 0.032), Vector3(-0.265, 0.100, 0.377), "SumpHoseStay")
	_plate(plumbing, Vector3(0.065, 0.039, 0.082), Vector3(-0.385, 0.342, 0.364), "DrainStay")

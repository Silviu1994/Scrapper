extends RefCounted

const Finish := preload("res://scripts/salvage/fridge_chassis_art.gd")
const Routing := preload("res://scripts/salvage/fridge_interior_art.gd")
const AXIS := Vector3(90, 0, 0)
const CROSS := Vector3(0, 0, 90)
const INLET := Vector3(0.351, 0.151, -0.465)
const DRAIN := Vector3(-0.352, 0.151, -0.465)
const SUMP := Vector3(0, 0.098, 0.130)
const TUB_FEED := Vector3(0.09, 0.169, -0.102)
const WASH_IN := Vector3(0.161, 0.158, -0.176)
const WASH_OUT := Vector3(0.196, 0.264, -0.178)
const HEATER_IN := Vector3(0.144, 0.440, -0.235)
const HEATER_OUT := Vector3(-0.144, 0.440, -0.235)
const WIRE_COLORS := ["a94c37", "b98449", "526779"]
const STEEL := "616868"

static var satin := Geo.rust_material("a9b5b3", true)
static var steel := Geo.rust_material(STEEL, true)
static var sheet_steel := Geo.rust_material(STEEL, true, false, true)
static var dark := Finish.finish("282a27", 0.09, 0.55)
static var rubber := Finish.finish("386461", 0.05, 0.44)
static var brass := Finish.finish("a17b51", 0.69, 0.30)

static func plate(root: Node3D, title: String, size: Vector3, at: Vector3, finish: Material) -> MeshInstance3D:
	var mesh := Geo.rounded_box(root, size, at, Geo.STEEL, minf(0.012, size[size.min_axis_index()] * 0.32))
	mesh.material_override = finish
	mesh.name = title
	return mesh

static func _disc(root: Node3D, radius: float, length: float, at: Vector3, axis: Vector3, finish: Material) -> MeshInstance3D:
	var mesh := Geo.drum(root, radius, length, at, Geo.STEEL, axis, 24)
	mesh.material_override = finish
	return mesh

static func seat(root: Node3D, at: Vector3, axis: Vector3) -> void:
	_disc(root, 0.016, 0.009, at, axis, satin)
	_disc(root, 0.007, 0.010, at, axis, dark)

static func fitting(root: Node3D, title: String, at: Vector3, axis: Vector3, radius: float) -> void:
	_disc(root, radius * 1.25, 0.021, at, axis, brass).name = title
	_disc(root, radius * 0.61, 0.022, at, axis, dark)

static func tub_sections() -> Array[AABB]:
	return [
		AABB(Vector3(-0.415, 0.121, -0.105), Vector3(0.83, 0.018, 0.505)),
		AABB(Vector3(-0.415, 0.753, -0.105), Vector3(0.83, 0.018, 0.505)),
		AABB(Vector3(-0.415, 0.139, -0.105), Vector3(0.017, 0.614, 0.505)),
		AABB(Vector3(0.398, 0.139, -0.105), Vector3(0.017, 0.614, 0.505)),
		AABB(Vector3(-0.398, 0.139, -0.105), Vector3(0.796, 0.614, 0.018)),
	]

static func build(root: Node3D, spec: Dictionary, offset: Vector3) -> void:
	_tub(root)
	for mount: Dictionary in spec.brackets:
		var pose: Transform3D = mount.pose
		pose.origin += offset
		if mount.module == "motherboard":
			_board_bay(root, pose, mount.points)
		else:
			_mount(root, pose, mount.points, mount.module)
	_services(root, spec, offset)

static func _tub(root: Node3D) -> void:
	var tub := Geo.group(root, Vector3.ZERO, "StainlessTub")
	for section: AABB in tub_sections():
		plate(tub, "TubWall", section.size, section.get_center(), satin)
	for side: int in [-1, 1]:
		var x := 0.415 * side
		plate(tub, "TubFlange", Vector3(0.042, 0.641, 0.029), Vector3(x, 0.447, 0.397), satin)
		plate(tub, "DoorSeal", Vector3(0.011, 0.623, 0.015), Vector3(0.399 * side, 0.446, 0.404), dark)
		plate(tub, "TubSaddle", Vector3(0.076, 0.064, 0.49), Vector3(0.386 * side, 0.097, 0.146), steel)
	for y: float in [0.132, 0.755]:
		plate(tub, "TubFlange", Vector3(0.83, 0.024, 0.028), Vector3(0, y, 0.397), satin)
		plate(tub, "DoorSeal", Vector3(0.805, 0.011, 0.015), Vector3(0, y, 0.404), dark)
	_plate_basket(tub, "LowerBasket", 0.253, 0.105)
	_plate_basket(tub, "UpperBasket", 0.522, 0.073)
	_spray(tub)

static func _plate_basket(tub: Node3D, title: String, y: float, lip: float) -> void:
	var basket := Geo.group(tub, Vector3(0, y, 0), title)
	for side: int in [-1, 1]:
		var x := side * 0.365
		plate(basket, "BasketSlide", Vector3(0.057, 0.027, 0.445), Vector3(side * 0.371, -0.028, 0.145), steel)
		plate(basket, "SlideRunner", Vector3(0.014, 0.009, 0.428), Vector3(x, -0.013, 0.145), satin)
		for z: float in [-0.032, 0.285]:
			_disc(basket, 0.019, 0.014, Vector3(x, 0.004, z), CROSS, dark).name = "BasketRoller"
			_disc(basket, 0.006, 0.020, Vector3(x, 0.004, z), CROSS, satin)
		for height: float in [0.0, lip]:
			Geo.box(basket, Vector3(0.72, 0.008, 0.008), Vector3(0, height, 0.145 + side * 0.205), "9ca39e")
			Geo.box(basket, Vector3(0.008, 0.008, 0.416), Vector3(side * 0.357, height, 0.145), "9ca39e")
		for i in 9:
			var z := -0.060 + i * 0.05125
			Geo.box(basket, Vector3(0.008, lip, 0.008), Vector3(side * 0.357, lip * 0.5, z), "9ca39e")
	for i in 15:
		var x := (i - 7) * 0.0495
		Geo.box(basket, Vector3(0.005, 0.005, 0.410), Vector3(x, 0, 0.145), "bec5bf")
		for z: float in [-0.060, 0.349]:
			Geo.box(basket, Vector3(0.006, lip, 0.006), Vector3(x, lip * 0.5, z), "9ca39e")
	for i in 7:
		var z := -0.043 + i * 0.060
		Geo.box(basket, Vector3(0.712, 0.005, 0.005), Vector3(0, 0.003, z), "bec5bf")
		for x: float in [-0.225, 0.235]:
			var tine_height := 0.127 if title == "LowerBasket" else 0.067
			Geo.box(basket, Vector3(0.006, tine_height, 0.006), Vector3(x, tine_height * 0.46, z),
				"bec5bf", false, Vector3(14, 0, 0))
	plate(basket, "BasketGrip", Vector3(0.163, 0.027, 0.017), Vector3(0, lip, 0.353), dark)
	Geo.batch_static(basket)

static func _spray(tub: Node3D) -> void:
	var well := Geo.group(tub, Vector3(SUMP.x, 0.139, SUMP.z), "SprayAndFilter")
	_disc(well, 0.110, 0.011, Vector3.ZERO, Vector3.ZERO, steel).name = "FilterSeat"
	_disc(well, 0.096, 0.010, Vector3.UP * 0.008, Vector3.ZERO, satin).name = "FilterScreen"
	for i in 20:
		var angle := i * TAU / 20
		for radius: float in [0.061, 0.079, 0.088]:
			var at := Vector3(radius, 0.014, 0).rotated(Vector3.UP, angle)
			Geo.drum(well, 0.003, 0.0015, at, Geo.RUBBER, Vector3.ZERO, 8)
	_disc(well, 0.037, 0.049, Vector3.UP * 0.026, Vector3.ZERO, dark).name = "SprayHub"
	var arm := Geo.group(well, Vector3.UP * 0.047, "LowerSprayArm")
	arm.rotation_degrees.y = -19
	plate(arm, "SprayBar", Vector3(0.59, 0.027, 0.049), Vector3.ZERO, rubber)
	_disc(arm, 0.041, 0.029, Vector3.ZERO, Vector3.ZERO, steel)
	for i in [-5, -4, -3, -2, 2, 3, 4, 5]:
		_disc(arm, 0.006, 0.003, Vector3(i * 0.047, 0.015, signf(i) * 0.009), Vector3.ZERO, dark)
	Geo.batch_static(well)

static func _mount(root: Node3D, pose: Transform3D, points: PackedVector2Array, key: String) -> void:
	var mount := Geo.group(root, Vector3.ZERO, key.to_pascal_case() + "Mount")
	for pt: Vector2 in points:
		var at := pose * Vector3(pt.x, pt.y, 0)
		seat(mount, at - pose.basis.z * 0.004, AXIS)
		var z := -0.105
		var depth := z - at.z
		plate(mount, "Channel", Vector3(0.041, 0.040, depth), Vector3(at.x, at.y, at.z + depth * 0.5), steel)
		plate(mount, "TubAnchor", Vector3(0.057, 0.049, 0.022), Vector3(at.x, at.y, z), satin)

static func _services(root: Node3D, spec: Dictionary, offset: Vector3) -> void:
	var bay := Geo.group(root, Vector3.ZERO, "RearServiceBay")
	var pump := Vector3.ZERO
	var motor := Vector3.ZERO
	for mount: Dictionary in spec.brackets:
		var pose: Transform3D = mount.pose
		if mount.module == "generic_pump":
			pump = pose.origin + offset + pose.basis.z * 0.100
		elif mount.module == "motor":
			motor = pose.origin + offset + pose.basis.z * 0.150
	var suction := pump + Vector3(0, -0.022, -0.098)
	var discharge := pump + Vector3(-0.032, 0.099, -0.034)
	# The motor's shaft meets the volute. The separate shared pump drains
	# the same sump through a diverging pickup below the tank floor.
	fitting(bay, "MotorCoupling", motor + Vector3.BACK * 0.140, AXIS, 0.027)
	_disc(bay, 0.064, 0.051, motor + Vector3.BACK * 0.181, AXIS, steel).name = "CirculationVolute"
	fitting(bay, "CirculationInlet", WASH_IN, AXIS, 0.018)
	fitting(bay, "CirculationOutlet", WASH_OUT, Vector3.ZERO, 0.017)
	plate(bay, "HeaterWaterJacket", Vector3(0.355, 0.108, 0.111),
		Vector3(0, 0.501, -0.178), satin)
	for at: Vector3 in [HEATER_IN, HEATER_OUT]:
		fitting(bay, "JacketUnion", at, Vector3.ZERO, 0.018)
	_disc(bay, 0.084, 0.049, SUMP + Vector3.UP * 0.016, Vector3.ZERO, steel).name = "SumpHousing"
	fitting(bay, "TubFeedUnion", TUB_FEED, AXIS, 0.019)
	plate(bay, "SprayFeedDuct", Vector3(0.052, 0.023, 0.25), Vector3(0.045, 0.116, 0.017), satin)
	Routing._tube(bay, "SumpToVolute", [SUMP, Vector3(0.147, 0.094, 0.118), Vector3(0.153, 0.094, -0.155),
		Vector3(0.153, 0.119, -0.176), WASH_IN], 0.015, Vector3.RIGHT, rubber)
	Routing._tube(bay, "VoluteToHeater", [WASH_OUT, WASH_OUT + Vector3.UP * 0.043, Vector3(0.18, 0.382, -0.247),
		HEATER_IN + Vector3.DOWN * 0.040, HEATER_IN], 0.014, Vector3.RIGHT, rubber)
	Routing._tube(bay, "HeaterToSprayFeed", [HEATER_OUT, HEATER_OUT + Vector3.DOWN * 0.052,
		Vector3(-0.152, 0.283, -0.241), Vector3(-0.113, 0.176, -0.192),
		Vector3(0.09, 0.169, -0.169), TUB_FEED], 0.015, Vector3.RIGHT, rubber)
	Routing._tube(bay, "SumpToDrainPump", [SUMP + Vector3.LEFT * 0.035, Vector3(-0.188, 0.097, 0.112),
		Vector3(-0.31, 0.100, -0.24), Vector3(-0.32, 0.116, -0.411),
		Vector3(suction.x, 0.133, suction.z), suction], 0.015, Vector3.RIGHT, dark)
	Routing._tube(bay, "PumpToDrainFitting", [discharge, discharge + Vector3.UP * 0.03,
		Vector3(-0.35, 0.322, -0.394), Vector3(-0.394, 0.205, -0.413), DRAIN], 0.013, Vector3.RIGHT, dark)
	Routing._tube(bay, "FreshWaterFeed", [INLET, Vector3(INLET.x, 0.153, -0.353), Vector3(0.365, 0.264, -0.297),
		Vector3(0.356, 0.273, -0.171), Vector3(0.356, 0.273, -0.103)], 0.012, Vector3.RIGHT, rubber)
	fitting(bay, "InletValve", Vector3(0.356, 0.273, -0.103), AXIS, 0.019)
	fitting(bay, "DrainPumpPickup", suction, AXIS, 0.015)
	fitting(bay, "DrainPumpDischarge", discharge, Vector3.ZERO, 0.015)
	for at: Vector3 in [INLET, DRAIN]:
		plate(bay, "BulkheadPedestal", Vector3(0.061, 0.088, 0.049), Vector3(at.x, 0.108, -0.445), steel)
		fitting(bay, "BulkheadUnion", at, AXIS, 0.021)

static func _board_bay(root: Node3D, pose: Transform3D, points: PackedVector2Array) -> void:
	var bay := Geo.group(root, Vector3.ZERO, "BoardBay")
	var y := pose.origin.y
	plate(bay, "BoardTray", Vector3(0.350, 0.012, 0.238), Vector3(0, y - 0.011, 0), satin)
	for side: int in [-1, 1]:
		plate(bay, "TraySupportRail", Vector3(0.280, 0.015, 0.080), Vector3(side * 0.309, y - 0.015, 0), steel)
		plate(bay, "TraySeat", Vector3(0.026, 0.060, 0.066), Vector3(side * 0.438, y + 0.011, 0), steel)
	for p: Vector2 in points:
		seat(bay, pose * Vector3(p.x, p.y, 0), Vector3.ZERO)
	plate(bay, "LogicRail", Vector3(0.074, 0.013, 0.283), Vector3(0, 0.914, 0.254), steel)
	plate(bay, "BoardLogicSocket", Vector3(0.159, 0.021, 0.022), Vector3(0, 0.927, 0.109), dark)
	plate(bay, "ConsoleLogicPlug", Vector3(0.055, 0.027, 0.023), Vector3(0, 0.883, 0.391), satin)
	Routing._logic_ribbon(bay, "LogicRibbon", [Vector3(0, 0.932, 0.11), Vector3(0, 0.932, 0.36),
		Vector3(0, 0.93, 0.389), Vector3(0, 0.883, 0.396)])
	for z: float in [0.213, 0.317]:
		plate(bay, "RibbonClip", Vector3(0.047, 0.011, 0.016), Vector3(0, 0.935, z), satin)
	plate(bay, "BoardPowerPlug", Vector3(0.066, 0.026, 0.020), Vector3(0, 0.940, -0.091), dark)
	plate(bay, "PowerRail", Vector3(0.424, 0.017, 0.076), Vector3(0.218, 0.913, -0.162), steel)
	plate(bay, "RearPowerSocket", Vector3(0.048, 0.038, 0.035), Vector3(0.421, 0.933, -0.443), dark)
	for i in WIRE_COLORS.size():
		var lead := (i - 1) * 0.009
		Routing._tube(bay, "PowerLead%d" % i, [Vector3(lead, 0.941, -0.093),
			Vector3(lead, 0.932, -0.164 + lead), Vector3(0.420 + lead, 0.932, -0.164 + lead),
			Vector3(0.420 + lead, 0.932, -0.447)], 0.003, Vector3.UP,
			Finish.finish(WIRE_COLORS[i], 0.08, 0.43))
	plate(bay, "PowerClip", Vector3(0.024, 0.016, 0.05), Vector3(0.237, 0.931, -0.166), satin)
	plate(bay, "PowerClip", Vector3(0.048, 0.029, 0.018), Vector3(0.424, 0.929, -0.278), satin)

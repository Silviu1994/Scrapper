extends RefCounted

const Oven := preload("res://scripts/salvage/oven_art.gd")
const Cavity := preload("res://scripts/salvage/countertop_oven_cavity_art.gd")
const Washer := Oven.Washer
const Sol := Oven.Sol
const Press := Oven.Fridge
const Routing := Oven.Routing
const Wash := Oven.Wash
const AXIS := Oven.AXIS
const WINDOW := Vector4(0.386, -0.134, 0.097, 0.046)
# The shorter door puts the hinge wells closer to the rolled lower corners.
const DOOR_FRONT_ROLL := Vector2(0.006, 0.014)
const PULL_SPAN := 0.650

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"base": Cavity.build(root, spec)
		"top": _top(root, size)
		"left", "right": _side(root, size)
		"rear": _rear(root, size)
		"console": _console(root, size)
		"door": _door(root, spec)

static func frame_sections() -> Array[AABB]:
	return Cavity.frame_sections()

static func _top(root: Node3D, size: Vector3) -> void:
	var vent := Vector4(0.327, 0.079, 0.169, 0.022)
	Press._place(root, "EnameledLid", Oven._sheet_pressing(size, vent, Vector2(0.005, 0.009)),
		Vector3.ZERO, Oven._enamel_sheet)
	for i in 4:
		Wash.plate(root, "LidLouvre%d" % i, Vector3(0.647, 0.011, 0.008),
			Vector3(0, 0.091 + i * 0.022, 0.005), Wash.steel)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			Wash.plate(root, "LidRimReturn", Vector3(0.086, 0.047, 0.023),
				Vector3(side * 0.435, end * 0.225, -0.003), Wash.steel)

static func _side(root: Node3D, size: Vector3) -> void:
	Washer._skin(root, "EnamelSide", size, 0.033, Vector2(0.012, 0.008), Vector3.ZERO, Washer._enamel)
	Washer._skin(root, "SidePressing", Vector3(0.355, 0.478, 0.006), 0.040, Vector2(0.010, 0.003),
		Vector3(0, -0.006, size.z * 0.5 - 0.001), Washer._enamel)
	for x: float in [-0.19, 0.19]:
		for y: float in [-0.235, 0.265]:
			Wash.plate(root, "SideRimReturn", Vector3(0.060, 0.049, 0.013),
				Vector3(x, y, -0.008), Wash.steel)

static func _rear(root: Node3D, size: Vector3) -> void:
	var face := size.z * 0.5
	Washer._skin(root, "EnamelRear", size, 0.030, Vector2(0.010, 0.008), Vector3.ZERO, Washer._enamel)
	Washer._skin(root, "RearPressing", Vector3(0.720, 0.329, 0.009), 0.035, Vector2(0.009, 0.005),
		Vector3(0, 0.034, face), Wash.steel)
	for i in 5:
		var y := 0.143 - i * 0.041
		Wash.plate(root, "RearLouvre", Vector3(0.552, 0.014, 0.007), Vector3(0, y, face + 0.005), Wash.dark)
		Wash.plate(root, "LouvreLip", Vector3(0.560, 0.008, 0.009), Vector3(0, y + 0.008, face + 0.007), Wash.satin)
	var port := Vector3(-Cavity.AC_INLET.x, Cavity.AC_INLET.y - 0.335, face)
	Wash.plate(root, "PowerInletFlange", Vector3(0.079, 0.053, 0.010), port, Wash.steel)
	Wash.plate(root, "PowerInlet", Vector3(0.059, 0.039, 0.014), port + Vector3.BACK * 0.004, Wash.dark)
	for i in 3:
		Wash.plate(root, "InletPin", Vector3(0.004, 0.012, 0.003),
			port + Vector3((i - 1) * 0.011, 0, 0.012), Oven._brushed_chrome)
	Wash.plate(root, "PowerInletMatingPlug", Vector3(0.057, 0.034, 0.018),
		Vector3(port.x, port.y, -face - 0.004), Wash.dark)
	var label := Vector3(0.026, -0.198, face)
	Wash.plate(root, "RatingPlate", Vector3(0.206, 0.044, 0.006), label, Wash.satin)
	Geo.label(root, "SOL      C2 / 240 V", label + Vector3.BACK * 0.004, 0.018, Oven.INK)

static func _console(root: Node3D, size: Vector3) -> void:
	var face := size.z * 0.5
	Washer._skin(root, "EnamelFascia", size, 0.029, Vector2(0.011, 0.010), Vector3.ZERO, Washer._enamel)
	Sol.badge(root, Vector3(-0.350, 0.004, face + 0.001), 0.122)
	var clock := Vector3(-0.199, 0.007, face)
	Washer._skin(root, "ClockBezel", Vector3(0.136, 0.060, 0.010), 0.014, Vector2(0.006, 0.004),
		clock, Oven._brushed_chrome)
	Wash.plate(root, "ClockGlass", Vector3(0.120, 0.047, 0.007), clock + Vector3.BACK * 0.002, Washer._screen)
	Geo.label(root, "12:00", clock + Vector3.BACK * 0.008, 0.030, "ffba71")
	for i in 2:
		var control := Geo.group(root, Vector3(-0.056 + i * 0.118, 0.007, face), "RotaryControl")
		_dial(control, "TEMP" if i == 0 else "TIME")
	var keys := Geo.group(root, Vector3(0.252, 0.010, face), "CookingModes")
	for i in 3:
		_mode_key(keys, i)
	for side: int in [-1, 1]:
		var suffix := "Left" if side < 0 else "Right"
		Wash.plate(root, "FasciaSleeve" + suffix, Vector3(0.044, 0.037, 0.026),
			Vector3(side * 0.435, 0, -0.022), Wash.steel)
	Wash.plate(root, "SocketCarrier", Vector3(0.072, 0.038, 0.062), Vector3(0.024, 0.012, -0.039), Wash.steel)
	Wash.plate(root, "FasciaSocket", Vector3(0.063, 0.022, 0.017), Vector3(0.024, 0.012, -0.070), Wash.dark)

static func _dial(root: Node3D, label: String) -> void:
	for i in 7:
		var angle := deg_to_rad((i - 3) * 32.0)
		var mark := Vector3.UP.rotated(Vector3.BACK, angle) * 0.041 + Vector3.BACK * 0.0015
		Geo.box(root, Vector3(0.0025, 0.005, 0.002), mark, Oven.INK, false, Vector3(0, 0, rad_to_deg(angle)))
	Wash._disc(root, 0.033, 0.010, Vector3(0, 0, 0.003), AXIS, Oven._brushed_chrome)
	Wash._disc(root, 0.028, 0.021, Vector3(0, 0, 0.015), AXIS, Oven._cast_iron).name = "Selector"
	Wash._disc(root, 0.027, 0.005, Vector3(0, 0, 0.027), AXIS, Wash.steel)
	Wash.plate(root, "OrangePointer", Vector3(0.0045, 0.018, 0.003), Vector3(0, 0.014, 0.030), Washer._orange)
	Geo.label(root, label, Vector3(0, -0.043, 0.002), 0.014, Oven.INK)

static func _mode_key(root: Node3D, index: int) -> void:
	var key := Geo.group(root, Vector3((index - 1) * 0.054, 0, 0), "ModeButton%d" % index)
	Wash.plate(key, "Bezel", Vector3(0.048, 0.044, 0.009), Vector3.ZERO, Oven._brushed_chrome)
	Wash.plate(key, "Key", Vector3(0.040, 0.035, 0.011), Vector3(0, 0, 0.007), Wash.dark)
	if index == 2:
		for i in 3:
			var blade := Vector3.UP.rotated(Vector3.BACK, i * TAU / 3)
			Geo.box(key, Vector3(0.003, 0.008, 0.002), blade * 0.004 + Vector3.BACK * 0.013,
				"eee4ce", false, Vector3(0, 0, i * 120.0))
	else:
		Geo.box(key, Vector3(0.020, 0.002, 0.002), Vector3(0, 0.006, 0.013), "eee4ce")
		if index == 0:
			Geo.box(key, Vector3(0.020, 0.002, 0.002), Vector3(0, -0.006, 0.013), "eee4ce")

static func _door(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var seat := ScrapComponent.seat_plane(spec)
	var skin := Oven._sheet_pressing(size, WINDOW, Oven.WINDOW_ROLL, spec.points, seat, DOOR_FRONT_ROLL, true)
	Press._place(root, "EnamelDoor", skin, Vector3.ZERO, Oven._enamel_sheet)
	for point: Vector2 in spec.points:
		var suffix := "Left" if point.x < 0 else "Right"
		Wash.plate(root, "HingeLeaf" + suffix, Vector3(0.060, 0.064, 0.045),
			Vector3(point.x, point.y, seat - 0.020), Wash.steel)
		Wash.plate(root, "HingeWellFloor" + suffix, Vector3(0.045, 0.046, 0.007),
			Vector3(point.x, point.y, seat - 0.004), Wash.dark)
	Routing._mold(root, "DoorInnerLiner", [
		Vector4(0.453, -0.200, 0.202, -face + 0.006), Vector4(0.453, -0.200, 0.202, -face),
		Vector4(0.365, -0.114, 0.078, -face), Vector4(0.350, -0.103, 0.067, -face + 0.012)
	], 0.032, Wash.sheet_steel)
	Routing._mold(root, "WindowGasket", [
		Vector4(0.374, -0.123, 0.086, face - 0.017), Vector4(0.374, -0.123, 0.086, face - 0.011),
		Vector4(0.369, -0.118, 0.081, face - 0.007), Vector4(0.344, -0.094, 0.057, face - 0.006),
		Vector4(0.338, -0.087, 0.050, face - 0.014)
	], 0.032, Washer._screen)
	var glass := Washer._skin(root, "SmokedGlass", Vector3(0.695, 0.171, 0.004), 0.025, Vector2(0.001, 0.001),
		Vector3(0, -0.0185, face - 0.007), Oven._range_glass)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var at := Vector3(0, 0.152, face)
	var pull := Press._place(root, "ChromePull", Press._bow(PULL_SPAN), at, Oven._brushed_chrome)
	pull.rotation_degrees.z = -90
	pull.scale = Vector3(0.68, 1, 0.52)
	for side: int in [-1, 1]:
		Washer._skin(root, "PullMount" + ("Left" if side < 0 else "Right"), Vector3(0.050, 0.043, 0.016),
			0.020, Vector2(0.005, 0.005), at + Vector3(side * PULL_SPAN * 0.5, 0, 0.004), Oven._brushed_chrome)

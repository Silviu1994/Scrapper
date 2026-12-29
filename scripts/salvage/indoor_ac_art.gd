extends RefCounted

const Modules := preload("res://scripts/salvage/device_module_art.gd")
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Tubes := preload("res://scripts/salvage/fridge_interior_art.gd")

const CREAM := "e7d4b5"
const PANEL := "d7bb95"
const STEEL := "829092"
const ZINC := "a9b5b4"
const INK := "272c2d"
const ORANGE := "c65a29"
const BRASS := "c79652"
const COPPER := "b57145"
const BLUE := "475d76"
const AXIS := Vector3(90, 0, 0)
const CROSS := Vector3(0, 0, 90)
const BACK := Vector3(0, 0, -0.012)
const DRAIN_TRAY := AABB(Vector3(-0.488, -0.1385, -0.1615), Vector3(0.343, 0.021, 0.235))
const DRAIN_RETURN := AABB(Vector3(-0.145, -0.1385, -0.1615), Vector3(0.124, 0.021, 0.050))

static func build(root: Node3D, spec: Dictionary) -> void:
	match _piece(spec):
		"cover": _cover(root)
		"coil": _coil(root)
		"fan": _fan(root)
		"motor":
			Modules.build(root, spec)
			_drum(root, "DriveSpigot", 0.015, 0.020, Vector3(0, 0, 0.156), Geo.rust(ZINC, true), AXIS)
			_box(root, "MotorSocket", Vector3(0.023, 0.020, 0.038), Vector3(-0.102, -0.019, -0.083), ORANGE, 0.003)
		"board": Modules.build(root, spec)
		"backplate": _backplate(Geo.group(root, -BACK, "SteelMount"))

static func _piece(spec: Dictionary) -> String:
	return spec.key.get_slice("_", spec.key.get_slice_count("_") - 1)

static func _box(root: Node3D, title: String, size: Vector3, at: Vector3, tint: String, radius := 0.0) -> void:
	var mesh := Geo.rounded_box(root, size, at, tint, radius) if radius > 0 else Geo.box(root, size, at, tint)
	mesh.name = title

static func _drum(root: Node3D, title: String, radius: float, length: float, at: Vector3,
		tint: String, axis: Vector3, sides := 20) -> void:
	Geo.drum(root, radius, length, at, tint, axis, sides).name = title

static func _cover(root: Node3D) -> void:
	# The continuous front meets the top intake and the closed electronics bay.
	for side: int in [-1, 1]:
		_box(root, "RolledCheek", Vector3(0.033, 0.30, 0.345), Vector3(side * 0.4835, 0, -0.0025), Geo.rust(CREAM), 0.015)
	_box(root, "EnamelFascia", Vector3(0.978, 0.204, 0.026), Vector3(0, 0.046, 0.162), Geo.rust(CREAM), 0.012)
	_box(root, "GrilleHeader", Vector3(0.949, 0.024, 0.054), Vector3(0, 0.138, -0.140), Geo.rust(CREAM), 0.009)
	_box(root, "ElectronicsHood", Vector3(0.229, 0.008, 0.282), Vector3(0.373, 0.146, 0.011), Geo.rust(CREAM), 0.003)
	_box(root, "LowerEnamelReturn", Vector3(0.739, 0.024, 0.307), Vector3(-0.109, -0.138, -0.003), Geo.rust(CREAM), 0.011)
	_box(root, "ElectronicsBayFloor", Vector3(0.229, 0.008, 0.307), Vector3(0.373, -0.146, -0.003), Geo.rust(CREAM), 0.003)
	_box(root, "OutletSill", Vector3(0.949, 0.031, 0.034), Vector3(0, -0.1345, 0.157), Geo.rust(CREAM), 0.011)
	_box(root, "OutletWell", Vector3(0.906, 0.067, 0.017), Vector3(0, -0.073, 0.113), INK, 0.007)
	for side: int in [-1, 1]:
		_box(root, "OutletEndCap", Vector3(0.032, 0.084, 0.041), Vector3(side * 0.455, -0.074, 0.1545), PANEL, 0.010)
	# Tilted discharge vane with swing pins at either end and directional fins behind it.
	for i in 21:
		var at := Vector3((i - 10) * 0.041, -0.075, 0.131)
		Geo.box(root, Vector3(0.003, 0.049, 0.034), at, STEEL, false, Vector3(0, 15, 0)).name = "GuideFin"
	Geo.box(root, Vector3(0.882, 0.009, 0.044), Vector3(0, -0.087, 0.150), PANEL,
			false, Vector3(-27, 0, 0)).name = "DischargeVane"
	for side: int in [-1, 1]:
		_drum(root, "VanePivot", 0.011, 0.014, Vector3(side * 0.443, -0.087, 0.147), INK, CROSS)
	# A dark filter sits under the raised slats and shades the evaporator.
	var grille := Geo.group(root, Vector3(-0.105, 0.145, 0.008), "IntakeGrille")
	_box(grille, "IntakeFilter", Vector3(0.736, 0.002, 0.279), Vector3(0, -0.006, -0.002), "151919")
	for i in 12:
		var z := (i - 5.5) * 0.024
		_box(grille, "IntakeRib", Vector3(0.736, 0.010, 0.015), Vector3(0, 0, z), INK, 0.004)
	for x: float in [-0.294, -0.147, 0.0, 0.147, 0.294]:
		_box(grille, "IntakeBrace", Vector3(0.008, 0.007, 0.281), Vector3(x, -0.002, 0), INK, 0.003)
	Sol.badge(root, Vector3(-0.360, 0.019, 0.176), 0.105)
	_box(root, "SignalLens", Vector3(0.082, 0.025, 0.006), Vector3(0.365, 0.014, 0.175), INK, 0.005)
	for i in 3:
		_drum(root, "StatusWindow", 0.0035, 0.002, Vector3(0.348 + i * 0.016, 0.014, 0.179),
				ORANGE if i == 0 else STEEL, AXIS, 12)

static func _coil(root: Node3D) -> void:
	for x: float in [-0.209, 0.209]:
		_box(root, "FinnedCoreEndPlate", Vector3(0.028, 0.076, 0.094), Vector3(x, 0, 0), Geo.rust(STEEL, true), 0.004)
	var fins := Geo.group(root, Vector3.ZERO, "AluminiumFins")
	for i in 59:
		var x := lerpf(-0.187, 0.187, i / 58.0)
		Geo.box(fins, Vector3(0.0015, 0.064, 0.078), Vector3(x, 0, 0.004), ZINC)
	Geo.batch_static(fins)
	for y: float in [-0.033, 0.033]:
		_box(root, "CrimpedRail", Vector3(0.39, 0.009, 0.087), Vector3(0, y, 0), Geo.rust(STEEL, true), 0.003)
	var route: Array[Vector3] = [
		Vector3(-0.205, -0.020, -0.044), Vector3(-0.205, -0.020, -0.019),
		Vector3(0.201, -0.020, -0.019), Vector3(0.201, -0.020, 0.019),
		Vector3(-0.197, -0.020, 0.019), Vector3(-0.197, 0.020, 0.019),
		Vector3(0.201, 0.020, 0.019), Vector3(0.201, 0.020, -0.019),
		Vector3(-0.205, 0.020, -0.019), Vector3(-0.205, 0.020, -0.044),
	]
	_tube(root, "EvaporatorPasses", route, 0.0045, COPPER)
	for y: float in [-0.020, 0.020]:
		_drum(root, "RefrigerantUnion", 0.009, 0.012, Vector3(-0.205, y, -0.04), BRASS, AXIS, 8)

static func _fan(root: Node3D) -> void:
	var cage := Geo.group(root, Vector3.ZERO, "CrossflowCage")
	for x: float in [-0.180, 0.0, 0.180]:
		Geo.drum(cage, 0.073, 0.006, Vector3(x, 0, 0), INK, CROSS, 40)
	for i in 30:
		var a := i * TAU / 30
		var at := Vector3(0, cos(a), sin(a)) * 0.065
		Geo.box(cage, Vector3(0.365, 0.024, 0.0028), at, STEEL, false,
				Vector3(rad_to_deg(a) + 32, 0, 0))
	Geo.batch_static(cage)
	_drum(root, "DriveSleeve", 0.024, 0.039, Vector3(0.200, 0, 0), BRASS, CROSS)
	for side: int in [-1, 1]:
		_drum(root, "BearingHousing", 0.026, 0.017, Vector3(side * 0.203, 0, 0), Geo.rust(STEEL, true), CROSS)
		_box(root, "BearingEar", Vector3(0.030, 0.027, 0.077), Vector3(side * 0.205, 0.004, 0.0385), Geo.rust(STEEL, true), 0.004)

# Formed sheet and stamped stays are welded together. Three main mount zones
# can be aimed at once the frame is bare, without colliding with hollow space.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	if _piece(spec) != "backplate":
		return [AABB(-size * 0.5, size)]
	var sections: Array[AABB] = [
		_section(Vector3(0.986, 0.294, 0.026), Vector3(0, 0, -0.162)),
		_section(DRAIN_TRAY.size, DRAIN_TRAY.get_center()),
		_section(DRAIN_RETURN.size, DRAIN_RETURN.get_center()),
		_section(Vector3(0.022, 0.215, 0.235), Vector3(0.284, -0.009, -0.032)),
	]
	return sections

static func _section(size: Vector3, center: Vector3) -> AABB:
	return AABB(center - BACK - size * 0.5, size)

static func _backplate(root: Node3D) -> void:
	_box(root, "StampedBackplate", Vector3(0.986, 0.294, 0.026), Vector3(0, 0, -0.162), Geo.rust(STEEL, true), 0.008)
	for x: float in [-0.44, -0.29, -0.14, 0.010, 0.16, 0.44]:
		_box(root, "PressRib", Vector3(0.018, 0.215, 0.007), Vector3(x, 0, -0.147), Geo.rust(ZINC, true), 0.003)
	# The wet-side pan narrows against the wall under the fan's drive end,
	# leaving the service path to the rear motor bolt and the board open.
	_box(root, "DrainTrough", DRAIN_TRAY.size, DRAIN_TRAY.get_center(), Geo.rust(STEEL, true), 0.005)
	_box(root, "DrainReturn", DRAIN_RETURN.size, DRAIN_RETURN.get_center(), Geo.rust(STEEL, true), 0.005)
	_box(root, "MotorBulkhead", Vector3(0.022, 0.215, 0.235), Vector3(0.284, -0.009, -0.032), Geo.rust(STEEL, true), 0.005)
	for y: float in [-0.095, 0.055]:
		for z: float in [-0.096, 0.104]:
			_drum(root, "MotorBore", 0.012, 0.002, Vector3(0.271, y, z), INK, CROSS)
		_box(root, "MotorMountFlange", Vector3(0.018, 0.036, 0.294), Vector3(0.281, y, -0.012), Geo.rust(STEEL, true), 0.004)
	for x: float in [-0.455, 0.455]:
		_stay(root, "CoverSeat", x, -0.109, 0.166)
	for x: float in [-0.456, -0.046]:
		_stay(root, "FanBearingSeat", x, -0.016, 0.068)
	for x: float in [-0.453, -0.035]:
		_stay(root, "CoilSeat", x, 0.096, 0.123)
	var board_tilt := deg_to_rad(25.0)
	for y: float in [-0.125, 0.125]:
		var seat := Vector3(0, y, -0.025).rotated(Vector3.RIGHT, board_tilt) + Vector3(0.381, 0, -0.070)
		var length := seat.z + 0.149
		_drum(root, "BoardStandoff", 0.014, length, seat - Vector3.BACK * length * 0.5, Geo.rust(ZINC, true), AXIS)
		_drum(root, "BoardBore", 0.006, 0.002, seat, INK, AXIS)
	for x: float in [-0.34, 0.34]:
		for y: float in [-0.067, 0.071]:
			_drum(root, "WallAnchorBore", 0.011, 0.002, Vector3(x, y, -0.148), INK, AXIS)
	_services(root)

static func _stay(root: Node3D, title: String, x: float, y: float, end: float) -> void:
	_box(root, title, Vector3(0.029, 0.023, end + 0.149), Vector3(x, y, (end - 0.149) * 0.5), Geo.rust(STEEL, true), 0.004)
	_drum(root, "SeatBore", 0.008, 0.002, Vector3(x, y, end), INK, AXIS)

static func _tube(root: Node3D, title: String, route: Array[Vector3], radius: float, color: String) -> void:
	Tubes._tube(root, title, route, radius, Vector3(1, 1, 1).normalized(), Geo.material(color))

static func _services(root: Node3D) -> void:
	for side: int in [-1, 1]:
		var y := 0.096 + side * 0.020
		var x := -0.453 + side * 0.008
		var exit := -0.085 + side * 0.012
		var radius := 0.005 if side > 0 else 0.008
		_tube(root, "CopperToWall", [Vector3(-0.449, y, 0.040), Vector3(x, y, -0.05),
				Vector3(x, y - 0.019, -0.092), Vector3(x, exit + 0.019, -0.115),
				Vector3(x, exit, -0.139), Vector3(x, exit, -0.175)], radius, COPPER)
		_drum(root, "OpenFlareNut", radius + 0.004, 0.012, Vector3(-0.449, y, 0.038), BRASS, AXIS, 8)
		_drum(root, "TubeBore", radius * 0.55, 0.002, Vector3(-0.449, y, 0.045), INK, AXIS)
		_drum(root, "WallSleeve", radius + 0.005, 0.022, Vector3(x, exit, -0.162), INK, AXIS)
		_box(root, "PipeClamp", Vector3(0.024, 0.023, 0.024), Vector3(x, exit + 0.02, -0.119), Geo.rust(ZINC, true), 0.005)
		_box(root, "ClampFoot", Vector3(0.026, 0.013, 0.032), Vector3(x, exit + 0.02, -0.137), Geo.rust(STEEL, true), 0.003)
	var socket := Vector3(0.306, -0.010, -0.044)
	var motor := Vector3(0.218, -0.039, -0.102)
	var wall := Vector3(0.461, -0.103, -0.173)
	_box(root, "BoardPlug", Vector3(0.033, 0.045, 0.016), socket, INK, 0.004)
	_box(root, "FanPlug", Vector3(0.022, 0.018, 0.018), motor - Vector3.BACK * 0.014, ORANGE, 0.004)
	_drum(root, "CableGland", 0.014, 0.024, wall + Vector3.BACK * 0.01, INK, AXIS)
	for side: int in [-1, 1]:
		var offset := Vector3.UP * side * 0.005
		_tube(root, "SupplyLead", [wall + offset, Vector3(0.452, -0.095, -0.14) + offset,
				Vector3(0.330, -0.067, -0.131) + offset, Vector3(0.306, -0.024, -0.092) + offset,
				socket + offset], 0.0037, BLUE if side > 0 else INK)
		_tube(root, "FanLead", [socket + offset, Vector3(0.292, -0.015, -0.111) + offset,
				Vector3(0.266, -0.034, -0.132) + offset, motor + offset - Vector3.BACK * 0.014],
				0.0034, ORANGE if side > 0 else INK)
	for clip: Vector3 in [Vector3(0.41, -0.086, -0.136), Vector3(0.263, -0.034, -0.133)]:
		_box(root, "HarnessRetainer", Vector3(0.015, 0.029, 0.036), clip, Geo.rust(STEEL, true), 0.004)

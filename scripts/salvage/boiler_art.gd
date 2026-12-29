extends "res://scripts/salvage/appliance.gd"

const Press := preload("res://scripts/salvage/fridge_art.gd")
const Finishes := preload("res://scripts/salvage/fridge_chassis_art.gd")
const Tubes := preload("res://scripts/salvage/fridge_interior_art.gd")
const Sol := preload("res://scripts/salvage/washer_casing.gd")

const AXIS := Vector3(90, 0, 0)
const CROSS := Vector3(0, 0, 90)
const FRAME_CENTER := Vector3(0, 0.735, 0)
const POST_X := 0.305
const POST_Z := 0.255
const BOARD_SOCKET := Vector3(0, -0.097, -0.005)
const BURNER_SOCKET := Vector3(0.071, 0.069, -0.030)
const PUMP_SOCKET := Vector3(-0.049, 0.042, -0.040)
const BURNER_PORT := Vector3(0, 0.56, 0.055)
const PUMP_DISCHARGE := Vector3(0.068, 0.287, -0.174)
const PUMP_RETURN := Vector3(0.10, 0.168, -0.239)
const HEAT_INLET := Vector3(0.068, 0.384, -0.199)

static var _enamel := Finishes.finish("e4caa7", 0.08, 0.27)
static var _steel := Finishes.finish("56534f", 0.55, 0.36)
static var _nickel := Finishes.finish("bcc0bf", 0.72, 0.27)
static var _charcoal := Finishes.finish("302f2b", 0.12, 0.52)
static var _cast := Finishes.finish("55574f", 0.36, 0.66)
static var _copper := Finishes.finish("c77843", 0.61, 0.29)
static var _brass := Finishes.finish("b98b49", 0.61, 0.31)
static var _orange := Finishes.finish("cc571d", 0.13, 0.31)
static var _wire := Finishes.finish("39404b", 0.02, 0.51)
static var _glass := Finishes.finish("5e3926", 0.12, 0.14)

# The boiler's connector adapters travel with the shared modules.
func mount(catalog: Dictionary, instance_id: String, origin: Vector3, yaw: float) -> void:
	super.mount(catalog, instance_id, origin, yaw)
	for key: String in ["board", "burner", "pump"]:
		catalog[_prefix(instance_id) + key].art = art

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"lid": _lid(root, spec.size)
		"console": _console(root, spec.size)
		"door": _door(root, spec)
		"back": _back(root, spec.size)
		"left", "right": _skin(root, "EnamelSide", spec.size)
		"frame": _frame(root, spec)
		"board", "burner", "pump":
			ModuleArt.build(root, spec)
			_module_socket(root, spec.key)

# Large surfaces block the tool. The service openings stay clear between
# the uprights, and the narrow pipes and loom never mask a fastener.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	if spec.key != "frame":
		var size: Vector3 = spec.size
		return [AABB(-size * 0.5, size)]
	var sections: Array[AABB] = [
		_section(Vector3(0.68, 0.044, 0.58), Vector3(0, 0.025, 0)),
		_section(Vector3(0.442, 0.78, 0.25), Vector3(0, 0.73, -0.074)),
	]
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			sections.append(_section(Vector3(0.03, 1.43, 0.03), Vector3(x * POST_X, 0.755, z * POST_Z)))
	return sections

static func _section(size: Vector3, center: Vector3) -> AABB:
	return AABB(center - FRAME_CENTER - size * 0.5, size)

static func _box(root: Node3D, title: String, size: Vector3, at: Vector3, finish: Material,
		radius := 0.0) -> void:
	var mesh := Geo.rounded_box(root, size, at, Geo.EDGE, radius) if radius > 0 else Geo.box(root, size, at, Geo.EDGE)
	mesh.material_override = finish
	mesh.name = title

static func _drum(root: Node3D, title: String, radius: float, length: float, at: Vector3,
		finish: Material, rotation := AXIS, sides := 24) -> void:
	var mesh := Geo.drum(root, radius, length, at, Geo.EDGE, rotation, sides)
	mesh.material_override = finish
	mesh.name = title

static func _skin(root: Node3D, title: String, size: Vector3) -> void:
	Press._place(root, title, Press._skin(size, 0.025, Vector2(0.013, 0.011)), Vector3.ZERO, _enamel)

static func _lid(root: Node3D, size: Vector3) -> void:
	_skin(root, "RolledEnamelLid", size)
	_box(root, "InsideLidPan", Vector3(0.652, 0.55, 0.008), Vector3(0, 0, -0.014), _steel, 0.003)

static func _console(root: Node3D, size: Vector3) -> void:
	_skin(root, "EnamelConsole", size)
	_box(root, "ControlBezel", Vector3(0.48, 0.184, 0.012), Vector3(0.034, 0, 0.016), _charcoal, 0.006)
	var gauge := Vector3(-0.116, 0.013, 0.024)
	_drum(root, "GaugeRing", 0.055, 0.012, gauge, _nickel)
	_drum(root, "GaugeFace", 0.047, 0.006, gauge + Vector3.BACK * 0.006, _enamel)
	for i in 9:
		var angle := -116.0 + i * 29.0
		var mark := Vector3(0, 0.036, 0.0095).rotated(Vector3.BACK, deg_to_rad(angle))
		Geo.box(root, Vector3(0.0025, 0.006, 0.001), gauge + mark, Sol.INK, false, Vector3(0, 0, angle))
	Geo.box(root, Vector3(0.003, 0.033, 0.002), gauge + Vector3(0.01, 0.011, 0.0105),
		Sol.ORANGE, false, Vector3(0, 0, -42))
	_drum(root, "GaugePivot", 0.006, 0.004, gauge + Vector3.BACK * 0.0114, _charcoal)
	Geo.label(root, "°C", gauge + Vector3(0, -0.021, 0.0105), 0.012, Sol.INK)
	_drum(root, "HeatIndicator", 0.010, 0.008, Vector3(0.025, 0.023, 0.024), _orange)
	_drum(root, "PowerIndicator", 0.009, 0.006, Vector3(0.054, 0.023, 0.024), _glass)
	Sol.dial(root, Vector3(0.154, 0.007, 0.024), 0.69)
	Geo.label(root, "HEAT", Vector3(0.04, -0.041, 0.025), 0.014, "dbcdb4")
	Sol.badge(root, Vector3(-0.256, 0.014, 0.016), 0.075)
	Geo.label(root, "B–18", Vector3(-0.255, -0.045, 0.016), 0.016, Sol.INK)
	_box(root, "ConsoleInterface", Vector3(0.080, 0.035, 0.022), Vector3(0, 0.073, -0.024), _charcoal, 0.003)

static func _door(root: Node3D, spec: Dictionary) -> void:
	_skin(root, "EnamelDoor", spec.size)
	_box(root, "InnerDoorPan", Vector3(0.613, 1.013, 0.012), Vector3(0, 0, -0.014), _steel, 0.004)
	_box(root, "HandleWell", Vector3(0.036, 0.174, 0.011), Vector3(0.256, 0.228, 0.014), _charcoal, 0.005)
	_box(root, "SatinGrip", Vector3(0.022, 0.121, 0.013), Vector3(0.260, 0.228, 0.019), _nickel, 0.004)
	var sight := Vector3(0, 0.10, 0.015)
	_drum(root, "SightGlassBezel", 0.037, 0.008, sight, _nickel)
	_drum(root, "SightGlass", 0.028, 0.006, sight + Vector3.BACK * 0.003, _glass)
	_box(root, "IntakeGrille", Vector3(0.39, 0.141, 0.009), Vector3(0, -0.325, 0.015), _steel, 0.004)
	_louvres(root, 0.336, -0.325, 0.021, 5)
	for point: Vector2 in spec.points:
		_box(root, "DoorHingeLeaf", Vector3(0.056, 0.076, 0.011), Vector3(point.x - 0.006, point.y, 0.014), _nickel, 0.003)
		_drum(root, "DoorHingePin", 0.008, 0.071, Vector3(-0.338, point.y, 0.022), _steel, Vector3.ZERO)

static func _back(root: Node3D, size: Vector3) -> void:
	_skin(root, "EnamelBack", size)
	_box(root, "RearLouvrePlate", Vector3(0.46, 0.145, 0.008), Vector3(0, -0.465, 0.015), _steel, 0.004)
	_louvres(root, 0.405, -0.465, 0.020, 6)
	_box(root, "ServicePlate", Vector3(0.213, 0.084, 0.003), Vector3(0, 0.434, 0.016), _nickel, 0.003)
	Geo.label(root, "SOL  B–18", Vector3(0, 0.451, 0.018), 0.019, Sol.INK)
	Geo.label(root, "HEATING BOILER", Vector3(0, 0.420, 0.018), 0.011, Sol.INK)

static func _louvres(root: Node3D, width: float, center: float, depth: float, count: int) -> void:
	for i in count:
		var y := center + (i - (count - 1) * 0.5) * 0.020
		_box(root, "LouvreSlot", Vector3(width, 0.010, 0.003), Vector3(0, y, depth), _charcoal, 0.001)
		_box(root, "LouvreLip", Vector3(width, 0.004, 0.004), Vector3(0, y + 0.005, depth + 0.002), _nickel, 0.001)

static func _frame(root: Node3D, spec: Dictionary) -> void:
	# The welded assembly uses floor coordinates. Its collision remains local to the load.
	var stand := Geo.group(root, -FRAME_CENTER, "SteelStand")
	_box(stand, "Plinth", Vector3(0.68, 0.038, 0.58), Vector3(0, 0.028, 0), _charcoal, 0.012)
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			_drum(stand, "LevelingFoot", 0.032, 0.014, Vector3(x * 0.278, 0.007, z * 0.229), _charcoal, Vector3.ZERO)
			_box(stand, "CornerPost", Vector3(0.03, 1.43, 0.03), Vector3(x * POST_X, 0.755, z * POST_Z), _steel, 0.003)
		_box(stand, "TopRail", Vector3(0.030, 0.021, 0.512), Vector3(x * POST_X, 1.466, 0), _steel, 0.003)
		_box(stand, "LowerRail", Vector3(0.033, 0.030, 0.51), Vector3(x * POST_X, 0.085, 0), _steel, 0.003)
		_box(stand, "ExchangerLeg", Vector3(0.052, 0.33, 0.069), Vector3(x * 0.172, 0.205, -0.073), _steel, 0.004)
	_box(stand, "FasciaSill", Vector3(0.62, 0.022, 0.026), Vector3(0, 1.152, 0.253), _steel, 0.003)
	_box(stand, "RearPipeRail", Vector3(0.62, 0.040, 0.025), Vector3(0, 0.102, -0.234), _steel, 0.003)
	_box(stand, "HarnessCrossRail", Vector3(0.62, 0.042, 0.032), Vector3(0, 1.103, 0.225), _steel, 0.003)
	_box(stand, "LowerLoomRail", Vector3(0.62, 0.031, 0.024), Vector3(0, 0.238, -0.109), _steel, 0.003)
	_box(stand, "LowerLoomArm", Vector3(0.025, 0.031, 0.16), Vector3(0.30, 0.238, -0.185), _steel, 0.003)
	_box(stand, "BurnerLoomRail", Vector3(0.262, 0.023, 0.038), Vector3(0.184, 0.679, 0.095), _steel, 0.003)
	_box(stand, "BurnerLoomArm", Vector3(0.026, 0.023, 0.148), Vector3(0.305, 0.679, 0.173), _steel, 0.003)
	_exchanger(stand)
	_mounts(stand, spec)
	_pipes(stand)
	_harness(stand)
	ModuleArt.lid_tabs(root, spec)

static func _exchanger(root: Node3D) -> void:
	for i in 5:
		var x := (i - 2) * 0.088
		_box(root, "CastSection", Vector3(0.082, 0.780, 0.25), Vector3(x, 0.73, -0.074), _cast, 0.038)
		_box(root, "RaisedCastingRib", Vector3(0.015, 0.652, 0.019), Vector3(x, 0.732, 0.049), _cast, 0.004)
	for y: float in [0.423, 1.017]:
		_drum(root, "TieRod", 0.012, 0.464, Vector3(0, y, 0.004), _nickel, CROSS)
		for x: float in [-0.225, 0.225]:
			_drum(root, "TieRodNut", 0.021, 0.014, Vector3(x, y, 0.004), _steel, CROSS, 6)
	_drum(root, "FlueCollar", 0.081, 0.094, Vector3(0, 1.141, -0.070), _steel, Vector3.ZERO)
	_drum(root, "FlueThroat", 0.064, 0.003, Vector3(0, 1.189, -0.070), _charcoal, Vector3.ZERO)
	_box(root, "BurnerFlange", Vector3(0.291, 0.145, 0.028), BURNER_PORT - Vector3.BACK * 0.014, _steel, 0.007)
	_drum(root, "CombustionSeat", 0.063, 0.008, BURNER_PORT - Vector3.BACK * 0.003, _nickel)
	_drum(root, "CombustionThroat", 0.047, 0.004, BURNER_PORT + Vector3.BACK * 0.001, _charcoal)

static func _mounts(root: Node3D, spec: Dictionary) -> void:
	_box(root, "BoardMountingRail", Vector3(0.62, 0.039, 0.015), Vector3(0, 1.315, 0.195), _steel, 0.002)
	for x: int in [-1, 1]:
		_box(root, "BoardMountingReturn", Vector3(0.024, 0.039, 0.067), Vector3(x * POST_X, 1.315, 0.226), _steel, 0.002)
	_box(root, "PumpCradle", Vector3(0.223, 0.036, 0.024), Vector3(0.10, 0.19, -0.029), _steel, 0.003)
	for x: float in [0.011, 0.189]:
		_box(root, "PumpStand", Vector3(0.025, 0.145, 0.031), Vector3(x, 0.117, -0.029), _steel, 0.003)
	for mount: Dictionary in spec.brackets:
		var pose: Transform3D = mount.pose
		for point: Vector2 in mount.points:
			var at := FRAME_CENTER + pose * Vector3(point.x, point.y, 0)
			_drum(root, "ModuleSeat", 0.022, 0.012, at - pose.basis.z * 0.006, _nickel, AXIS, 16)
			_drum(root, "ModuleThread", 0.008, 0.002, at + pose.basis.z * 0.001, _charcoal, AXIS, 16)
	for side: int in [-1, 1]:
		_drum(root, "ConsoleThread", 0.007, 0.002, Vector3(side * POST_X, 1.315, 0.271), _charcoal)
		for y: float in [0.095, 1.415]:
			_drum(root, "RearPanelThread", 0.006, 0.002, Vector3(side * POST_X, y, -0.271), _charcoal)
			for z: float in [-0.245, 0.245]:
				_drum(root, "SidePanelThread", 0.006, 0.002, Vector3(side * 0.321, y, z), _charcoal, CROSS)
	for y: float in [0.20, 1.00]:
		_box(root, "WeldedHingeSeat", Vector3(0.050, 0.070, 0.012), Vector3(-0.315, y, 0.265), _nickel, 0.002)
		_drum(root, "HingeThread", 0.010, 0.002, Vector3(-POST_X, y, 0.272), _charcoal)

static func _pipes(root: Node3D) -> void:
	_drum(root, "PumpDischargeUnion", 0.026, 0.017, PUMP_DISCHARGE + Vector3.UP * 0.009, _brass, Vector3.ZERO, 12)
	_drum(root, "DischargeUnionBore", 0.015, 0.002, PUMP_DISCHARGE, _charcoal, Vector3.ZERO)
	_drum(root, "ExchangerInletBoss", 0.033, 0.028, HEAT_INLET + Vector3.BACK * 0.005, _steel)
	_drum(root, "ExchangerInletUnion", 0.024, 0.022, HEAT_INLET - Vector3.BACK * 0.014, _brass, AXIS, 12)
	Tubes._tube(root, "ExchangerFeed", [
		PUMP_DISCHARGE + Vector3.UP * 0.013, Vector3(0.068, 0.322, -0.174),
		Vector3(0.068, 0.322, -0.231), Vector3(0.068, 0.384, -0.231), HEAT_INLET,
	], 0.015, Vector3.RIGHT, _copper)
	_drum(root, "PumpReturnUnion", 0.027, 0.010, PUMP_RETURN - Vector3.BACK * 0.005, _brass, AXIS, 12)
	_drum(root, "ReturnUnionBore", 0.015, 0.002, PUMP_RETURN, _charcoal)
	Tubes._tube(root, "ReturnFeed", [
		PUMP_RETURN, Vector3(0.10, 0.168, -0.256), Vector3(-0.117, 0.168, -0.256),
		Vector3(-0.117, 0.067, -0.256),
	], 0.013, Vector3(1, 1, 0.7), _copper)
	_box(root, "ReturnPipeSaddle", Vector3(0.043, 0.026, 0.036), Vector3(-0.117, 0.102, -0.245), _steel, 0.004)
	_drum(root, "ReturnBulkhead", 0.025, 0.035, Vector3(-0.117, 0.062, -0.256), _brass, Vector3.ZERO, 12)
	Tubes._tube(root, "BurnerGasFeed", [
		Vector3(-0.112, 0.462, 0.165), Vector3(-0.216, 0.462, 0.165),
		Vector3(-0.216, 0.071, 0.165), Vector3(-0.216, 0.071, -0.20),
	], 0.012, Vector3(1, 1, 1), _copper)
	_drum(root, "GasBurnerUnion", 0.021, 0.020, Vector3(-0.122, 0.462, 0.165), _brass, CROSS, 12)
	_box(root, "GasPipeBrace", Vector3(0.030, 0.022, 0.133), Vector3(-0.187, 0.402, 0.102), _steel, 0.003)
	_box(root, "GasPipeSaddle", Vector3(0.049, 0.026, 0.034), Vector3(-0.207, 0.402, 0.164), _steel, 0.004)
	_box(root, "GasPipeFoot", Vector3(0.044, 0.041, 0.044), Vector3(-0.216, 0.052, 0.165), _steel, 0.004)
	_drum(root, "GasBulkhead", 0.019, 0.035, Vector3(-0.216, 0.071, -0.201), _brass, AXIS, 12)
	_box(root, "GasBulkheadSeat", Vector3(0.039, 0.04, 0.03), Vector3(-0.216, 0.053, -0.201), _steel, 0.004)

static func _module_socket(root: Node3D, key: String) -> void:
	match key:
		"board":
			_box(root, "BoardSocket", Vector3(0.084, 0.016, 0.018), BOARD_SOCKET, _charcoal, 0.002)
		"burner":
			_box(root, "BurnerSocket", Vector3(0.026, 0.026, 0.024), BURNER_SOCKET, _charcoal, 0.002)
			_drum(root, "BurnerSpigot", 0.049, 0.010, Vector3(0, 0, -0.096), _steel)
		"pump":
			_box(root, "PumpSocket", Vector3(0.029, 0.026, 0.025), PUMP_SOCKET, _charcoal, 0.002)
			_drum(root, "PumpDischargeFace", 0.020, 0.004, Vector3(0.032, 0.098, 0.034), _brass, Vector3.ZERO)
			_drum(root, "PumpReturnFace", 0.020, 0.004, Vector3(0, -0.022, 0.098), _brass)

static func _harness(root: Node3D) -> void:
	var board := Vector3(0, 1.315, 0.23) + BOARD_SOCKET
	var burner := Vector3(0, 0.56, 0.155) + BURNER_SOCKET
	var pump := Vector3(0.10, 0.19, -0.14) + PUMP_SOCKET * Vector3(-1, 1, -1)
	_box(root, "BoardPlug", Vector3(0.077, 0.018, 0.017), board - Vector3.UP * 0.014, _orange, 0.002)
	_box(root, "BurnerPlug", Vector3(0.024, 0.021, 0.021), burner + Vector3.UP * 0.019, _orange, 0.002)
	_box(root, "PumpPlug", Vector3(0.023, 0.023, 0.022), pump + Vector3.RIGHT * 0.024, _orange, 0.002)
	Tubes._tube(root, "ControlLoom", [
		board - Vector3.UP * 0.016, Vector3(0, 1.103, 0.246),
		Vector3(0.286, 1.103, 0.246), Vector3(0.286, 0.679, 0.246),
	], 0.007, Vector3(1, 1, 1), _wire)
	Tubes._tube(root, "IgnitionLoom", [
		Vector3(0.286, 0.697, 0.246), Vector3(0.285, 0.692, 0.120),
		Vector3(0.071, 0.692, 0.120), burner + Vector3.UP * 0.019,
	], 0.005, Vector3(1, 1, 1), _wire)
	Tubes._tube(root, "PumpLoom", [
		Vector3(0.286, 0.679, 0.246), Vector3(0.286, 0.247, 0.246), Vector3(0.286, 0.247, -0.099),
		Vector3(0.222, 0.247, -0.099), pump + Vector3.RIGHT * 0.024,
	], 0.006, Vector3(1, 1, 1), _wire)
	_box(root, "SideLoomRail", Vector3(0.023, 0.021, 0.523), Vector3(0.299, 0.244, 0), _steel, 0.002)
	for at: Vector3 in [Vector3(0.081, 1.103, 0.246), Vector3(0.211, 1.103, 0.246),
			Vector3(0.288, 0.914, 0.248), Vector3(0.288, 0.771, 0.248),
			Vector3(0.288, 0.563, 0.248), Vector3(0.288, 0.385, 0.248),
			Vector3(0.174, 0.688, 0.119), Vector3(0.286, 0.247, 0.073),
			Vector3(0.286, 0.247, -0.063), Vector3(0.233, 0.247, -0.098)]:
		_box(root, "HarnessClip", Vector3(0.022, 0.023, 0.021), at, _nickel, 0.004)

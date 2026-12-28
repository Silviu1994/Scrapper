extends RefCounted

const Fridge := preload("res://scripts/salvage/fridge_art.gd")
const Finish := preload("res://scripts/salvage/fridge_chassis_art.gd")
const WasherWindow := preload("res://scripts/salvage/washer_window.gd")
const Porthole := preload("res://scripts/salvage/porthole_panel.gd")
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const DryerAir := preload("res://scripts/salvage/dryer_air_art.gd")
const AXIS := Vector3(90, 0, 0)
const ENAMEL := "e2ceb3"
const CHROME := "d0c8b9"
const STEEL := "71685e"
const RUBBER := "292522"
const ORANGE := "d05c28"

static var _enamel := Finish.finish(ENAMEL, 0.18, 0.27)
static var _chrome := Finish.finish(CHROME, 0.82, 0.19)
static var _steel := Finish.finish(STEEL, 0.58, 0.34)
static var _rubber := Finish.finish(RUBBER, 0.02, 0.69)
static var _orange := Finish.finish(ORANGE, 0.17, 0.34)
static var _screen := Finish.finish("211e1d", 0.18, 0.13)
static var _smoked_glass: ShaderMaterial

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"top":
			_skin(root, "EnamelLid", size, 0.048, Vector2(0.030, 0.013), Vector3.ZERO, _enamel)
			_skin(root, "LidReturn", Vector3(0.976, 0.955, 0.009), 0.044,
				Vector2(0.003, 0.003), Vector3(0, 0, -0.015), _steel)
		"left", "right":
			_skin(root, "EnamelSide", size, 0.036, Vector2(0.012, 0.010), Vector3.ZERO, _enamel)
			_pressing(root, size)
		"rear":
			_rear(root, size)
		"front":
			_front(root, spec)
		"door":
			_door(root, spec)
		"console":
			_console(root, size, spec.map_symbol == "dryer")

static func _skin(root: Node3D, title: String, size: Vector3, radius: float, roll: Vector2,
		at: Vector3, material: Material) -> MeshInstance3D:
	return Fridge._place(root, title, Fridge._skin(size, radius, roll), at, material)

static func _pressing(root: Node3D, size: Vector3) -> void:
	# Two nested draws, rising from the parent sheet by only a few millimetres.
	var centre := Vector3(0, -0.018, size.z * 0.5 - 0.002)
	_skin(root, "SidePressing", Vector3(0.773, 0.752, 0.010), 0.098,
		Vector2(0.017, 0.004), centre, _enamel)
	_skin(root, "SidePressingReturn", Vector3(0.717, 0.692, 0.008), 0.081,
		Vector2(0.012, 0.004), centre + Vector3.FORWARD * 0.001, _enamel)

static func _rear(root: Node3D, size: Vector3) -> void:
	_skin(root, "RearPressing", size - Vector3.BACK * 0.014, 0.025, Vector2(0.011, 0.005), Vector3.ZERO, _steel)
	var face := size.z * 0.5 - 0.007
	var at := Vector3(0, -0.073, face)
	_skin(root, "DriveRelief", Vector3(0.72, 0.58, 0.010), 0.066,
		Vector2(0.009, 0.004), at, _steel)
	for i in 7:
		var p := at + Vector3(0, -0.184 + i * 0.062, 0.005)
		_skin(root, "RearLouvre%d" % i, Vector3(0.56, 0.016, 0.007), 0.006,
			Vector2(0.002, 0.003), p, _rubber)
		var lip := Geo.box(root, Vector3(0.57, 0.010, 0.010),
			p + Vector3(0, 0.009, -0.003), STEEL, false, Vector3(25, 0, 0))
		lip.material_override = _steel
	Sol.badge(root, Vector3(0, 0.315, face + 0.001), 0.105)

static func _front(root: Node3D, spec: Dictionary) -> void:
	var sheet := Porthole.build(root, spec, ENAMEL, 0.029)
	sheet.name = "EnamelFront"
	sheet.material_override = _enamel
	var y: float = spec.porthole.height
	# The concentric bellows joins the pressed front to the drum mouth.
	var seal := WasherWindow._surface(root, "sol_washer_bellows", [
		Vector3(0.232, 0.004, 0), Vector3(0.231, -0.010, 0),
		Vector3(0.220, -0.021, 0), Vector3(0.216, -0.031, 0),
		Vector3(0.224, -0.039, 0), Vector3(0.209, -0.049, 0),
		Vector3(0.203, -0.063, 0), Vector3(0.209, -0.073, 0),
		Vector3(0.196, -0.086, 0), Vector3(0.191, -0.097, 0),
		Vector3(0.197, -0.104, 0), Vector3(0.185, -0.116, 0),
		Vector3(0.183, -0.126, 0), Vector3(0.192, -0.126, 0)], RUBBER)
	seal.name = "DrumBellows"
	seal.position.y = y
	seal.material_override = _rubber
	for pt: Vector2 in spec.points:
		_skin(root, "PanelScrewReturn", Vector3(0.055, 0.050, 0.009), 0.010,
			Vector2(0.004, 0.003), Vector3(pt.x, pt.y, -0.015), _steel)
	# Receivers directly behind the hinge leaves travel with the front.
	var dryer: bool = spec.map_symbol == "dryer"
	var hinge_x := 0.29 if dryer else -0.29
	for i in 2:
		var p := Vector3(hinge_x, y + (0.10 if i == 0 else -0.10), 0.019)
		var socket := Geo.drum(root, 0.024, 0.009, p, STEEL, AXIS, 32)
		socket.name = "HingeSocket%d" % i
		socket.material_override = _steel
		Geo.drum(root, 0.009, 0.002, p + Vector3.BACK * 0.005, RUBBER, AXIS)

	if dryer:
		DryerAir.front(root)

static func _door(root: Node3D, spec: Dictionary) -> void:
	var rim := WasherWindow._surface(root, "sol_washer_chrome", [
		Vector3(0.250, -0.028, 0), Vector3(0.275, -0.028, 0), Vector3(0.294, -0.023, 0),
		Vector3(0.304, -0.013, 0), Vector3(0.308, 0.003, 0), Vector3(0.306, 0.012, 0),
		Vector3(0.299, 0.021, 0), Vector3(0.289, 0.026, 0), Vector3(0.259, 0.026, 0),
		Vector3(0.249, 0.024, 0), Vector3(0.243, 0.018, 0), Vector3(0.240, 0.009, 0),
		Vector3(0.242, -0.021, 0), Vector3(0.250, -0.028, 0)], CHROME)
	rim.name = "ChromePorthole"
	rim.material_override = _chrome
	var seal := WasherWindow._surface(root, "sol_washer_door_seal", [
		Vector3(0.214, -0.027, 0), Vector3(0.253, -0.027, 0), Vector3(0.254, -0.018, 0),
		Vector3(0.248, 0.006, 0), Vector3(0.240, 0.015, 0), Vector3(0.226, 0.015, 0),
		Vector3(0.219, 0.010, 0), Vector3(0.214, -0.027, 0)], RUBBER)
	seal.name = "DoorSeal"
	seal.material_override = _rubber
	var glass := WasherWindow._surface(root, "sol_washer_lens", [
		Vector3(0.226, 0.007, 0), Vector3(0.215, 0.014, 0), Vector3(0.188, 0.019, 0),
		Vector3(0.145, 0.023, 0), Vector3(0.080, 0.026, 0), Vector3(0, 0.027, 0)], RUBBER)
	if not _smoked_glass:
		_smoked_glass = ShaderMaterial.new()
		_smoked_glass.shader = WasherWindow.GLASS
		_smoked_glass.set_shader_parameter("tint", Vector3(0.046, 0.049, 0.053))
		_smoked_glass.set_shader_parameter("reflection_tint", Vector3(0.48, 0.48, 0.49))
		_smoked_glass.set_shader_parameter("smoke", 0.57)
	glass.name = "SmokedGlass"
	glass.material_override = _smoked_glass
	var handle_side := -1.0 if spec.map_symbol == "dryer" else 1.0
	_skin(root, "HandleRecess", Vector3(0.039, 0.166, 0.012), 0.018,
		Vector2(0.004, 0.005), Vector3(0.286 * handle_side, 0, 0.018), _rubber)
	_skin(root, "ChromePull", Vector3(0.024, 0.128, 0.013), 0.011,
		Vector2(0.005, 0.005), Vector3(0.306 * handle_side, 0, 0.022), _chrome)
	for i in spec.points.size():
		var p: Vector2 = spec.points[i]
		_skin(root, "Hinge%d" % i, Vector3(0.066, 0.056, 0.047), 0.015,
			Vector2(0.004, 0.006), Vector3(p.x, p.y, 0.004), _chrome)
		var pivot := Geo.drum(root, 0.013, 0.07, Vector3(p.x - 0.016 * handle_side, p.y, -0.012), CHROME)
		pivot.material_override = _chrome

static func _console(root: Node3D, size: Vector3, dryer: bool) -> void:
	var face := size.z * 0.5
	_skin(root, "EnamelConsole", size, 0.025, Vector2(0.012, 0.012), Vector3.ZERO, _enamel)
	Sol.badge(root, Vector3(-0.314, -0.014, face + 0.001), 0.139)
	if dryer:
		var badge := Vector3(-0.188, 0.002, face + 0.002)
		_skin(root, "DryBadge", Vector3(0.077, 0.035, 0.005), 0.007,
			Vector2(0.002, 0.002), badge, _orange)
		Geo.label(root, "DRY", badge + Vector3.BACK * 0.003, 0.024, "fcf1d8")
	var panel := Vector3(0.120, 0.007, face)
	_skin(root, "ControlBezel", Vector3(0.47, 0.131, 0.015), 0.029,
		Vector2(0.006, 0.006), panel, _steel)
	var display := Vector3(0.073, 0.008, face + 0.007)
	_skin(root, "DisplayGlass", Vector3(0.175, 0.061, 0.011), 0.014,
		Vector2(0.003, 0.004), display, _screen)
	var readout := Geo.label(root, "0:58" if dryer else "0:46", display + Vector3.BACK * 0.007, 0.039, "76e1e5")
	readout.shaded = false
	for i in 4:
		_skin(root, "CycleIndicator", Vector3(0.022, 0.004, 0.003), 0.0018,
			Vector2(0.001, 0.001), display + Vector3(-0.057 + 0.038 * i, -0.040, 0.002),
			_orange if i == 1 else _rubber)
	var dial := Vector3(-0.057, 0.008, face + 0.006)
	Geo.drum(root, 0.048, 0.009, dial, RUBBER, AXIS, 48).material_override = _rubber
	Geo.drum(root, 0.037, 0.018, dial + Vector3.BACK * 0.009, CHROME, AXIS, 48, 0.85).material_override = _chrome
	Geo.box(root, Vector3(0.0035, 0.012, 0.003), dial + Vector3(0.009, 0.022, 0.0185),
		ORANGE, false, Vector3(0, 0, -22)).material_override = _orange
	for i in 2:
		var at := Vector3(0.222 + 0.066 * i, 0.007, face + 0.010)
		_skin(root, "ButtonRebate%d" % i, Vector3(0.057, 0.056, 0.012), 0.014,
			Vector2(0.004, 0.004), at, _rubber)
		_skin(root, "ControlButton%d" % i, Vector3(0.046, 0.044, 0.014), 0.011,
			Vector2(0.004, 0.005), at, _orange if i == 0 else _chrome)
	# Socket on the removable back. Its mating plug stays in the chassis.
	_skin(root, "ConsoleSocket", Vector3(0.061, 0.031, 0.013), 0.006,
		Vector2(0.003, 0.003), Vector3(0, 0.032, -0.021), _rubber)

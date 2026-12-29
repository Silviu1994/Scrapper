extends RefCounted

const Oven := preload("res://scripts/salvage/oven_art.gd")
const Cavity := preload("res://scripts/salvage/microwave_cavity_art.gd")
const Washer := Oven.Washer
const Wash := Oven.Wash
const Press := Oven.Fridge
const Routing := Oven.Routing
const Sol := Oven.Sol
const AXIS := Oven.AXIS
const WINDOW := Vector4(0.223, -0.150, 0.132, 0.046)
const WINDOW_ROLL := Vector2(0.008, 0.011)
const FASCIA_X := 0.347
const FASCIA_DEPTH := 0.055
const HINGE_X := -0.442
const HINGE_LEVELS := [-0.112, 0.112]
static var _smoke := Routing._glass("65595543")
static var _mesh := preload("res://scripts/salvage/microwave_screen.gdshader")

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"shell": Cavity.build(root, spec)
		"door": _door(root, spec)
		"top": _top(root, size)
		"left", "right": _side(root, size, spec.key == "right")
		"rear": _rear(root, size)

static func frame_sections(_symbol: String) -> Array[AABB]:
	return Cavity.frame_sections()

static func _top(root: Node3D, size: Vector3) -> void:
	Washer._skin(root, "EnamelLid", size, 0.029, Vector2(0.012, 0.009), Vector3.ZERO, Washer._enamel)
	for end: float in [-1.0, 1.0]:
		Wash.plate(root, "FoldedLidRim", Vector3(0.944, 0.015, 0.018),
			Vector3(0, end * (size.y * 0.5 - 0.010), -0.006), Wash.steel)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			Wash.plate(root, "LidRimReturn", Vector3(0.074, 0.058, 0.023),
				Vector3(side * 0.460, end * 0.220, -0.003), Wash.steel)

static func _side(root: Node3D, size: Vector3, service: bool) -> void:
	Washer._skin(root, "EnamelSide", size, 0.025, Vector2(0.009, 0.008), Vector3.ZERO, Washer._enamel)
	Washer._skin(root, "SidePressing", Vector3(0.294, 0.312, 0.008), 0.032, Vector2(0.006, 0.003),
		Vector3(0, 0, 0.014), Washer._enamel)
	if service:
		_vent(root, Vector3(-0.027, -0.046, 0.019), 0.192, 5)

static func _rear(root: Node3D, size: Vector3) -> void:
	Washer._skin(root, "SteelRear", size, 0.025, Vector2(0.010, 0.008), Vector3.ZERO, Wash.steel)
	Washer._skin(root, "ServicePressing", Vector3(0.772, 0.316, 0.009), 0.031, Vector2(0.008, 0.004),
		Vector3(0, 0.013, 0.014), Wash.satin)
	_vent(root, Vector3(-0.230, -0.001, 0.019), 0.230, 7)
	_vent(root, Vector3(0.233, -0.005, 0.019), 0.225, 7)
	var port := Vector3(-Cavity.SOCKET.x, Cavity.SOCKET.y - 0.260, 0.017)
	Wash.plate(root, "PowerInletFlange", Vector3(0.077, 0.047, 0.012), port, Wash.steel)
	Wash.plate(root, "PowerInlet", Vector3(0.059, 0.033, 0.014), port + Vector3.BACK * 0.004, Wash.dark)
	for i in 3:
		Wash.plate(root, "InletPin", Vector3(0.004, 0.010, 0.003),
			port + Vector3((i - 1) * 0.012, 0, 0.011), Oven._brushed_chrome)
	Wash.plate(root, "PowerInletMatingPlug", Vector3(0.050, 0.033, 0.025),
		Vector3(port.x, port.y, -0.017), Wash.dark)
	var rating := Vector3(0.205, -0.139, 0.019)
	Wash.plate(root, "RatingPlate", Vector3(0.191, 0.030, 0.004), rating, Wash.steel)
	Geo.label(root, "SOL  /  MW-01", rating + Vector3.BACK * 0.003, 0.016, "e3d6c3")

static func _vent(root: Node3D, at: Vector3, width: float, count: int) -> void:
	for i in count:
		var row := at + Vector3.UP * ((i - (count - 1) * 0.5) * 0.020)
		Wash.plate(root, "VentSlot%d" % i, Vector3(width, 0.009, 0.004), row, Wash.dark)
		Wash.plate(root, "VentLip%d" % i, Vector3(width + 0.006, 0.005, 0.005),
			row + Vector3(0, 0.006, 0), Wash.satin)

# The cabinet sheet sits under the door and supports the projected control housing.
static func opening_trim(root: Node3D, spec: Dictionary) -> void:
	var i := 0
	for child in root.get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh:
			child.name = "BackingSheet%d" % i
			child.material_override = Wash.steel
			i += 1
	var fascia := Vector3(FASCIA_X, 0, FASCIA_DEPTH)
	Washer._skin(root, "EnamelFascia", Vector3(0.298, 0.398, 0.040), 0.038,
		Vector2(0.008, 0.014), fascia - Vector3.BACK * 0.020, Washer._enamel)
	Sol.badge(root, fascia + Vector3(0, 0.142, 0.001), 0.113)
	var timer := fascia + Vector3(0, 0.063, 0)
	Washer._skin(root, "TimerBezel", Vector3(0.151, 0.058, 0.009), 0.014,
		Vector2(0.005, 0.004), timer, Oven._brushed_chrome)
	Wash.plate(root, "TimerGlass", Vector3(0.135, 0.046, 0.007), timer + Vector3.BACK * 0.002, Washer._screen)
	Geo.label(root, "0:00", timer + Vector3.BACK * 0.006, 0.032, "ffbf79")
	Sol.dial(root, fascia + Vector3(0, -0.030, 0), 0.71)
	Sol.buttons(root, fascia + Vector3(0, -0.124, 0), 0.72)
	Geo.label(root, "STOP      POWER      START", fascia + Vector3(0, -0.163, 0.002), 0.012, Oven.INK)
	var opening_x: float = spec.opening_x
	Routing._mold(root, "FrontMouthSeal", [
		Vector4(0.285, -0.161, 0.161, 0.008), Vector4(0.285, -0.161, 0.161, 0.016),
		Vector4(0.278, -0.156, 0.156, 0.021), Vector4(0.270, -0.150, 0.150, 0.013),
		Vector4(0.270, -0.150, 0.150, -0.011)
	], 0.026, Washer._rubber).position.x = opening_x
	for y: float in HINGE_LEVELS:
		var suffix := "Upper" if y > 0 else "Lower"
		Wash.plate(root, "DoorHingeSeat" + suffix, Vector3(0.059, 0.059, 0.014),
			Vector3(HINGE_X, y, 0.017), Wash.steel)
		Wash.seat(root, Vector3(HINGE_X, y, 0.024), AXIS)
	var socket := Vector3(Cavity.FASCIA_SOCKET.x, Cavity.FASCIA_SOCKET.y - 0.260,
		Cavity.FASCIA_SOCKET.z - 0.195)
	Wash.plate(root, "FasciaSocket", Vector3(0.064, 0.023, 0.022), socket, Wash.dark)
	Wash.plate(root, "SocketCarrier", Vector3(0.073, 0.040, 0.025),
		socket + Vector3.BACK * 0.015, Wash.steel)

static func _door(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var seat := ScrapComponent.seat_plane(spec)
	var pressing := Oven._sheet_pressing(size, WINDOW, WINDOW_ROLL, spec.points, seat, Vector2(0.008, 0.014), true)
	Press._place(root, "EnamelDoor", pressing, Vector3.ZERO, Oven._enamel_sheet)
	Routing._mold(root, "DoorInnerLiner", [
		Vector4(0.333, -0.185, 0.185, -0.014), Vector4(0.330, -0.182, 0.182, -0.020),
		Vector4(0.220, -0.146, 0.128, -0.020), Vector4(0.208, -0.134, 0.116, -0.012)
	], 0.030, Wash.sheet_steel)
	Routing._mold(root, "WindowGasket", [
		Vector4(0.219, -0.146, 0.128, 0.008), Vector4(0.2175, -0.1445, 0.1265, 0.010),
		Vector4(0.210, -0.137, 0.119, 0.010), Vector4(0.206, -0.133, 0.115, 0.003)
	], 0.033, Washer._rubber)
	var glass := Washer._skin(root, "SmokedGlass", Vector3(0.425, 0.266, 0.004), 0.030,
		Vector2(0.001, 0.001), Vector3(0, -0.009, 0.005), _smoke)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var screen := QuadMesh.new()
	screen.size = Vector2(0.436, 0.270)
	var material := ShaderMaterial.new()
	material.shader = _mesh
	var screen_node := Press._place(root, "PerforatedScreen", screen, Vector3(0, -0.009, 0.002), material)
	screen_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for point: Vector2 in spec.points:
		var suffix := "Upper" if point.y > 0 else "Lower"
		Wash.plate(root, "HingeLeaf" + suffix, Vector3(0.056, 0.062, 0.021),
			Vector3(point.x, point.y, -0.017), Wash.steel)
		Wash._disc(root, 0.021, 0.003, Vector3(point.x, point.y, seat - 0.002), AXIS, Wash.dark).name = "HingeWellFloor" + suffix
	for side: int in [-1, 1]:
		Washer._skin(root, "PullMount" + ("Upper" if side > 0 else "Lower"), Vector3(0.040, 0.044, 0.029),
			0.011, Vector2(0.005, 0.006), Vector3(0.284, side * 0.098, face + 0.013), Oven._brushed_chrome)
	Washer._skin(root, "ChromePull", Vector3(0.038, 0.245, 0.022), 0.018, Vector2(0.009, 0.009),
		Vector3(0.284, 0, face + 0.028), Oven._brushed_chrome)

extends "res://scripts/salvage/appliance.gd"

const Sol := preload("res://scripts/salvage/sol_component.gd")
const Enamel := preload("res://scripts/salvage/washer_finish.gd")
const Finish := preload("res://scripts/salvage/fridge_chassis_art.gd")
const Tubes := preload("res://scripts/salvage/fridge_interior_art.gd")
const AXIS := Vector3(90, 0, 0)
const JACKET := Vector3(0, 0.855, 0.15)
const TANK := Vector3(0, 0.85, 0)
const OPEN_HALF := 0.267
const OPEN_LOW := 0.190
const OPEN_HIGH := 0.780
const BOARD_JACK := Vector3(0, 0.525, 0.249)
const ELEMENT_POST := Vector3(0.15, 0.046, 0.226)
const NICKEL := "b6b9b3"
const BLUE := "496d89"
const RED := "a34a34"

# Width, corner radius and crown depth at each band of the pressed jacket.
# The opening sits on the flattened lower face. The upper shell rolls away.
const JACKET_BANDS := [
	Vector4(0.100, 0.274, 0.046, 0.265),
	Vector4(0.120, 0.292, 0.044, 0.284),
	Vector4(0.150, 0.299, 0.051, 0.296),
	Vector4(0.170, 0.299, 0.050, 0.292),
	Vector4(OPEN_LOW, 0.299, 0.030, 0.298),
	Vector4(OPEN_HIGH, 0.299, 0.030, 0.298),
	Vector4(0.840, 0.299, 0.075, 0.299),
	Vector4(1.330, 0.299, 0.095, 0.299),
	Vector4(1.520, 0.299, 0.051, 0.292),
	Vector4(1.553, 0.292, 0.059, 0.283),
	Vector4(1.585, 0.271, 0.060, 0.254),
	Vector4(1.603, 0.246, 0.050, 0.228),
	Vector4(1.610, 0.227, 0.043, 0.208),
]

func mount(catalog: Dictionary, instance_id: String, origin: Vector3, yaw: float) -> void:
	super.mount(catalog, instance_id, origin, yaw)
	for key: String in ["board", "element"]:
		catalog[_prefix(instance_id) + key].art = art

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"cover":
			_cover(root, spec.size)
		"tank":
			_tank(root, spec)
		"board", "element":
			ModuleArt.build(root, spec)
			_module_socket(root, spec.key)
		_:
			_jacket(root, spec.key == "front")

# Keep the service opening clear of physical shapes so the wrench can reach it.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	match spec.key:
		"tank":
			return [
				_box(Vector3(0, -0.800, 0), Vector3(0.55, 0.10, 0.55)),
				_box(Vector3(0, 0.256, -0.035), Vector3(0.39, 0.89, 0.39)),
				_box(Vector3(0, -0.487, -0.142), Vector3(0.37, 0.56, 0.20)),
			]
		"cover", "board", "element":
			return [_box(Vector3.ZERO, size)]
	var sections: Array[AABB] = [
		_box(Vector3(0, 0.737, -0.038), Vector3(0.48, 0.022, 0.212)),
	]
	for side: int in [-1, 1]:
		sections.append(_box(Vector3(side * 0.287, -0.018, -0.028), Vector3(0.025, 1.43, 0.22)))
	if spec.key == "back":
		sections.append(_box(Vector3(0, -0.013, 0.136), Vector3(0.535, 1.45, 0.025)))
	else:
		var low := OPEN_LOW - JACKET.y
		var high := OPEN_HIGH - JACKET.y
		sections.append(_box(Vector3(0, (high + 0.716) * 0.5, 0.137), Vector3(0.535, 0.716 - high, 0.025)))
		sections.append(_box(Vector3(0, (low - 0.73) * 0.5, 0.137), Vector3(0.535, low + 0.73, 0.025)))
	return sections

static func _box(center: Vector3, size: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)

static func _quad(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for point: Vector3 in [a, b, c, a, c, d]:
		mesh.add_vertex(point)

static func _shell_point(x: float, band: Vector4, back_corner: bool) -> Vector3:
	var across := x * band.y / 0.299
	var radius := band.z if not back_corner else maxf(band.z, 0.055)
	var corner := maxf(0.0, absf(across) - band.y + radius)
	var depth := band.w - radius + sqrt(maxf(0.0, radius * radius - corner * corner))
	return Vector3(across, band.x, depth) - JACKET

static func _jacket(root: Node3D, front: bool) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns: Array[float] = [-0.299, -0.297, -0.293, -0.287, -0.280, -0.269, -OPEN_HALF,
		-0.254, -0.240, -0.218, -0.195, -0.090, 0.0, 0.090, 0.195,
		0.218, 0.240, 0.254, OPEN_HALF, 0.269, 0.280, 0.287, 0.293, 0.297, 0.299]
	for row in range(JACKET_BANDS.size() - 1):
		var low: Vector4 = JACKET_BANDS[row]
		var high: Vector4 = JACKET_BANDS[row + 1]
		for col in range(columns.size() - 1):
			var x := columns[col]
			var next := columns[col + 1]
			if front and is_equal_approx(low.x, OPEN_LOW) and absf((x + next) * 0.5) < OPEN_HALF:
				continue
			_quad(mesh, _shell_point(x, low, not front), _shell_point(x, high, not front),
				_shell_point(next, high, not front), _shell_point(next, low, not front))
		# The rolled long sides return to the seam between the two jacket loads.
		for side: int in [-1, 1]:
			var a := _shell_point(side * 0.299, low, not front)
			var b := _shell_point(side * 0.299, high, not front)
			var c := Vector3(b.x, b.y, -0.148)
			var d := Vector3(a.x, a.y, -0.148)
			if side > 0:
				_quad(mesh, a, b, c, d)
			else:
				_quad(mesh, d, c, b, a)
	_crown(mesh, columns, front)
	mesh.generate_normals()
	var skin := Geo.mesh_node(root, mesh.commit(), Vector3.ZERO, Sol.CREAM, Vector3.ZERO, false)
	skin.name = "PressedJacket"
	Enamel.metal(skin, Sol.CREAM, 0.0, true, 0.0, true, true)
	if front:
		_rim(root)
		Sol.tag(root, Vector3(0, 1.22, 0.301) - JACKET, 0.152, "H1")
	else:
		Sol.plate(root, Vector3(0.14, 0.070, 0.004), Vector3(0, 1.20, 0.299) - JACKET, NICKEL, 0.003)
		Geo.label(root, "SOL  •  H1", Vector3(0, 1.20, 0.302) - JACKET, 0.017, Sol.INK)
	# Small flat lands in the deep draw receive the jacket screws.
	for x: float in [-0.24, 0.24]:
		for y: float in [0.17, 1.52]:
			Geo.drum(root, 0.025, 0.004, Vector3(x, y, 0.290) - JACKET, Geo.rust(Sol.CREAM), AXIS, 20)

static func _crown(mesh: SurfaceTool, columns: Array[float], front: bool) -> void:
	var rim: Vector4 = JACKET_BANDS.back()
	# The fittings sit over the joint and pass through two split circular
	# notches, so either half slides off without taking the fittings with it.
	var cuts := columns.duplicate()
	for pipe_x: float in [-0.090, 0.090]:
		for step in range(-4, 5):
			var x := (pipe_x + step * 0.008) * 0.299 / rim.y
			if not cuts.has(x):
				cuts.append(x)
	cuts.sort()
	for col in range(cuts.size() - 1):
		var a := _shell_point(cuts[col], rim, not front)
		var b := _shell_point(cuts[col + 1], rim, not front)
		var close_a := Vector3(a.x, a.y, _notch(a.x) - JACKET.z)
		var close_b := Vector3(b.x, b.y, _notch(b.x) - JACKET.z)
		_quad(mesh, a, close_a, close_b, b)

static func _notch(x: float) -> float:
	var offset := absf(x) - 0.090
	return maxf(0.002, sqrt(maxf(0, 0.032 * 0.032 - offset * offset)))

static func _rim(root: Node3D) -> void:
	for side: int in [-1, 1]:
		Sol.plate(root, Vector3(0.019, 0.59, 0.019),
			Vector3(side * 0.265, 0.485, 0.282) - JACKET, Sol.IRON, 0.006)
	for y: float in [OPEN_LOW, OPEN_HIGH]:
		Sol.plate(root, Vector3(0.530, 0.018, 0.019), Vector3(0, y, 0.282) - JACKET, Sol.IRON, 0.005)

static func _cover(root: Node3D, size: Vector3) -> void:
	Sol.plate(root, Vector3(size.x, size.y, 0.016), Vector3(0, 0, -0.005), Sol.IRON, 0.013)
	Sol.plate(root, Vector3(size.x - 0.014, size.y - 0.014, 0.016),
		Vector3(0, 0, 0.004), Sol.CREAM, 0.013)
	Sol.plate(root, Vector3(0.166, 0.052, 0.005), Vector3(0, 0.065, 0.012), Sol.IRON, 0.008)
	Geo.drum(root, 0.0065, 0.003, Vector3(-0.061, 0.065, 0.015), Sol.ORANGE, AXIS, 16)
	Geo.label(root, "THERMOSTAT", Vector3(0.014, 0.065, 0.016), 0.014, Sol.CREAM)

static func _tank(root: Node3D, spec: Dictionary) -> void:
	# Tank geometry and fittings share world-height measurements with the jacket.
	var body := Geo.group(root, -TANK, "TankBody")
	Sol.cylinder(body, 0.293, 0.100, Vector3(0, 0.05, 0), Sol.IRON)
	Sol.cylinder(body, 0.274, 0.031, Vector3(0, 0.111, 0), Sol.STEEL)
	_vessel(body)
	_fittings(body)
	_jacket_mounts(body)
	_service_mounts(body, spec.brackets)

static func _vessel(root: Node3D) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	# In the lower band the vessel wall is recessed. The flat welded flange
	# closes that pocket behind the element, next to the shallow board bracket.
	var profiles: Array[Vector3] = [
		Vector3(0.115, 0.180, 0.143), Vector3(0.144, 0.227, 0.134),
		Vector3(0.195, 0.246, -0.026), Vector3(0.455, 0.246, -0.026),
		Vector3(0.535, 0.246, 0.208), Vector3(1.449, 0.246, 0.208),
		Vector3(1.505, 0.225, 0.187), Vector3(1.548, 0.171, 0.133),
		Vector3(1.567, 0.099, 0.061), Vector3(1.570, 0.001, 0.001),
	]
	const SIDES := 64
	for row in range(profiles.size() - 1):
		for step in SIDES:
			var a := step * TAU / SIDES
			var b := (step + 1) * TAU / SIDES
			_quad(mesh, _vessel_point(a, profiles[row]), _vessel_point(a, profiles[row + 1]),
				_vessel_point(b, profiles[row + 1]), _vessel_point(b, profiles[row]))
	mesh.generate_normals()
	var vessel := Geo.mesh_node(root, mesh.commit(), Vector3.ZERO, Sol.STEEL, Vector3.ZERO, false)
	vessel.name = "WeldedSteelVessel"
	Enamel.metal(vessel, Sol.STEEL, 0.0, true)
	Sol.cylinder(root, 0.248, 0.015, Vector3(0, 1.404, -0.052), NICKEL)

static func _vessel_point(angle: float, profile: Vector3) -> Vector3:
	return Vector3(sin(angle) * profile.y, profile.x, minf(cos(angle) * profile.y - 0.052, profile.z))

static func _fittings(root: Node3D) -> void:
	for side: int in [-1, 1]:
		var color := RED if side == -1 else BLUE
		var x := side * 0.090
		# Welded socket, insulating collar and hex union sit in that order.
		Sol.cylinder(root, 0.044, 0.030, Vector3(x, 1.566, 0), Sol.IRON)
		Geo.drum(root, 0.024, 0.078, Vector3(x, 1.609, 0), Sol.COPPER, Vector3.ZERO, 24)
		Geo.drum(root, 0.036, 0.018, Vector3(x, 1.624, 0), color, Vector3.ZERO, 24)
		var union := Geo.drum(root, 0.034, 0.025, Vector3(x, 1.645, 0), Sol.BRASS, Vector3.ZERO, 6)
		union.name = "HotUnion" if side == -1 else "ColdUnion"
		for y: float in [1.661, 1.669, 1.677, 1.685]:
			Geo.drum(root, 0.024, 0.005, Vector3(x, y, 0), Geo.rust(NICKEL, true), Vector3.ZERO, 24)
		Geo.drum(root, 0.018, 0.003, Vector3(x, 1.688, 0), Sol.INK, Vector3.ZERO, 24)
		Geo.label(root, "HOT" if side == -1 else "COLD", Vector3(x, 1.626, 0.037), 0.012, color)

static func _jacket_mounts(root: Node3D) -> void:
	for x: float in [-0.24, 0.24]:
		for y: float in [0.17, 1.52]:
			for side: int in [-1, 1]:
				var foot := Vector3(x * 0.61, y, side * 0.094 - 0.038)
				var seat := Vector3(x, y, side * 0.277)
				_bar(root, foot, seat, 0.029, Sol.IRON)
				_seat(root, seat + Vector3.BACK * side * 0.007, 0.023, side)
	# Two cover screws pass through the cover into the upturned ends of the jamb.
	for y: float in [0.211, 0.759]:
		_bar(root, Vector3(0, y, -0.029 if y < 0.3 else 0.200), Vector3(0, y, 0.266), 0.025, Sol.IRON)
		_seat(root, Vector3(0, y, 0.267), 0.019, 1)

static func _bar(root: Node3D, from: Vector3, to: Vector3, width: float, color: String) -> void:
	var mid := (from + to) * 0.5
	var beam := Geo.box(root, Vector3(width, width, from.distance_to(to)), mid, Geo.rust(color, true))
	beam.basis = Basis.looking_at(to - from)

static func _seat(root: Node3D, point: Vector3, radius: float, face: int) -> void:
	Geo.drum(root, radius, 0.016, point - Vector3.BACK * face * 0.008, Geo.rust(NICKEL, true), AXIS, 20)
	Geo.drum(root, radius * 0.36, 0.002, point + Vector3.BACK * face * 0.001, Sol.INK, AXIS, 16)

static func _service_mounts(root: Node3D, brackets: Array) -> void:
	Sol.plate(root, Vector3(0.346, 0.228, 0.022), Vector3(0, 0.625, 0.190), Sol.IRON, 0.012)
	Sol.plate(root, Vector3(0.500, 0.182, 0.037), Vector3(0, 0.360, -0.024), NICKEL, 0.031)
	Geo.drum(root, 0.071, 0.008, Vector3(0, 0.360, -0.002), Geo.rust(Sol.IRON, true), AXIS, 48)
	Geo.drum(root, 0.050, 0.009, Vector3(0, 0.360, 0), Sol.INK, AXIS, 40)
	for x: float in [-0.125, 0.125]:
		_bar(root, Vector3(x, 0.625, 0.150), Vector3(x, 0.625, 0.199), 0.032, Sol.IRON)
	for mount: Dictionary in brackets:
		var pose: Transform3D = mount.pose
		for point: Vector2 in mount.points:
			_seat(root, TANK + pose * Vector3(point.x, point.y, 0), 0.024, 1)
	_harness(root)

static func _module_socket(root: Node3D, key: String) -> void:
	if key == "board":
		Sol.plate(root, Vector3(0.079, 0.024, 0.023), Vector3(0, -0.092, 0.011), Sol.INK, 0.004)
		Sol.plate(root, Vector3(0.053, 0.010, 0.006), Vector3(0, -0.098, 0.024), Sol.ORANGE, 0.003)
	else:
		for side: int in [-1, 1]:
			var at := Vector3(side * ELEMENT_POST.x, side * ELEMENT_POST.y, 0.116)
			Geo.drum(root, 0.012, 0.015, at, Sol.BRASS, AXIS, 16)
			Geo.drum(root, 0.009, 0.012, at + Vector3.BACK * 0.011, Sol.INK, AXIS, 16)

static func _harness(root: Node3D) -> void:
	# A carrier reaches from the pressed flange to the board bracket. Its
	# sockets and clips stay with the tank when the salvage loads are lifted.
	var rack := Sol.IRON
	Sol.plate(root, Vector3(0.340, 0.031, 0.028), Vector3(0, 0.479, 0.219), rack, 0.006)
	for x: float in [-0.171, 0.171]:
		_bar(root, Vector3(x, 0.479, -0.022), Vector3(x, 0.479, 0.219), 0.019, rack)
	Sol.plate(root, Vector3(0.072, 0.022, 0.025), BOARD_JACK + Vector3.DOWN * 0.010, Sol.ORANGE, 0.006)
	_bar(root, Vector3(0, 0.513, 0.156), BOARD_JACK + Vector3.DOWN * 0.012, 0.022, rack)
	for side: int in [-1, 1]:
		var socket := Vector3(side * ELEMENT_POST.x, 0.36 + side * ELEMENT_POST.y + 0.015, 0.246)
		var clip := Vector3(side * 0.136, 0.479, 0.238)
		var color := RED if side == -1 else BLUE
		var terminal := Sol.BRASS
		Sol.plate(root, Vector3(0.024, 0.022, 0.017), socket, terminal, 0.004)
		if side == -1:
			_bar(root, Vector3(-0.178, socket.y, -0.024), Vector3(-0.178, socket.y, 0.245), 0.015, rack)
			_bar(root, Vector3(-0.178, socket.y, 0.245), socket, 0.012, rack)
		else:
			_bar(root, Vector3(socket.x, 0.479, 0.218), socket, 0.015, rack)
		var path: Array[Vector3] = [
			BOARD_JACK + Vector3(side * 0.017, -0.019, 0),
			Vector3(side * 0.066, 0.492, 0.243), clip,
			Vector3(socket.x, 0.450 if side == 1 else 0.377, socket.z), socket,
		]
		Tubes._tube(root, "HeaterLead", path, 0.0055, Vector3(1, 1, 1).normalized(),
			Finish.finish(color, 0.03, 0.46))
		Sol.plate(root, Vector3(0.017, 0.019, 0.015), clip, NICKEL, 0.003)

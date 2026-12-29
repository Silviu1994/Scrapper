extends RefCounted

const Fridge := preload("res://scripts/salvage/fridge_art.gd")
const Chassis := preload("res://scripts/salvage/fridge_chassis_art.gd")
const Interior := preload("res://scripts/salvage/fridge_interior_art.gd")
const Sol := preload("res://scripts/salvage/washer_casing.gd")

const AXIS := Vector3(90, 0, 0)
const CROSS := Vector3(0, 0, 90)
const RIM := 0.78
const STEP := 0.492
const FLOOR := 0.098
const STEP_EDGE := 0.158
const WALL := 0.268
const CORNER_STEPS := 8
const WIRE := "cbd3d6"
const SHEET_CENTER_Y := 0.4105
const LINER_CENTER_Y := 0.435
const SHEET_FIXING_Y := [0.101, 0.700]
const LONG_FIXING_X := 0.656
const END_FIXING_Z := 0.296
const LINER_FIXING_Z := 0.307

# Height, half-width, half-depth and plan-view corner radius of the pressings.
const SHEET_PROFILE := [
	Vector4(0.043, 0.685, 0.334, 0.026),
	Vector4(0.048, 0.698, 0.347, 0.026),
	Vector4(0.057, 0.700, 0.350, 0.026),
	Vector4(0.432, 0.700, 0.350, 0.026),
	Vector4(0.738, 0.700, 0.350, 0.026),
	Vector4(0.752, 0.700, 0.350, 0.029),
	Vector4(0.767, 0.697, 0.347, 0.031),
	Vector4(0.775, 0.688, 0.338, 0.034),
	Vector4(0.778, 0.675, 0.325, 0.034),
]

const ENAMEL := "e4caa7"
static var _enamel := Geo.rust_material(ENAMEL)
static var _liner := Chassis.finish("f4f2e9", 0.03, 0.28)
static var _steel := Geo.rust_material("56534f", true)
static var _nickel := Geo.rust_material("bcc0bf", true)
static var _rubber := Chassis.finish("2e2a26", 0.0, 0.59)
static var _copper := Chassis.finish("c76a37", 0.6, 0.27)
static var _wire := Geo.rust_material(WIRE, true)

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"lid": _lid(root, spec)
		"basket": _basket(root, spec.size)
		"control": _control(root, spec)
		"cover": _cover(root, spec)
		"left", "right": _sheet(root, spec, true)
		"liner": _liner_part(root, spec)
		"frame": _frame(root, spec)

static func build_opening(root: Node3D, spec: Dictionary) -> void:
	_sheet(root, spec, false)

static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	match spec.key:
		"front", "rear":
			var sections := ModularObject.opening_sections(size, spec.opening, spec.opening_y, spec.opening_x)
			for i in sections.size():
				var section := sections[i]
				# Keep the collision on the sheet rather than across its return depth.
				sections[i] = AABB(Vector3(section.position.x, section.position.y, 0.014),
						Vector3(section.size.x, section.size.y, 0.005))
			return sections
		"left", "right":
			return [
				_box_bounds(Vector3(0.64, size.y, 0.006), Vector3(0, 0, 0.027)),
				_box_bounds(Vector3(0.026, size.y, 0.023), Vector3(-0.334, 0, 0.013)),
				_box_bounds(Vector3(0.026, size.y, 0.023), Vector3(0.334, 0, 0.013)),
			]
		"liner":
			return _liner_sections()
		"frame":
			var sections: Array[AABB] = []
			for member: Array in _frame_members():
				sections.append(_box_bounds(member[1], member[2] - Vector3.UP * RIM * 0.5))
			for x: float in [-0.59, 0.59]:
				for z: float in [-0.265, 0.265]:
					sections.append(_box_bounds(Vector3(0.074, 0.03, 0.074),
							Vector3(x, 0.015 - RIM * 0.5, z)))
			return sections
	return [AABB(-size * 0.5, size)]

static func _box_bounds(size: Vector3, center: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)

static func _liner_sections() -> Array[AABB]:
	var sections: Array[AABB] = []
	# These boxes follow the tub walls, rim and two floor levels. Its cavity
	# and the compressor bay beneath its step are empty.
	var to_local := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.FORWARD * LINER_CENTER_Y)
	for piece: Array in [
		[Vector3(0.76, 0.018, 0.408), Vector3(-0.241, 0.099, 0)],
		[Vector3(0.448, 0.018, 0.49), Vector3(0.366, 0.492, 0)],
		[Vector3(0.025, 0.40, 0.475), Vector3(STEP_EDGE, 0.299, 0)],
		[Vector3(0.022, 0.63, 0.49), Vector3(-0.612, 0.443, 0)],
		[Vector3(0.026, 0.285, 0.49), Vector3(0.611, 0.635, 0)],
		[Vector3(0.069, 0.02, 0.56), Vector3(-0.641, 0.77, 0)],
		[Vector3(0.069, 0.02, 0.56), Vector3(0.641, 0.77, 0)],
	]:
		sections.append(to_local * _box_bounds(piece[0], piece[1]))
	for side: int in [-1, 1]:
		sections.append(to_local * _box_bounds(Vector3(1.28, 0.018, 0.048), Vector3(0, 0.771, side * 0.301)))
		sections.append(to_local * _box_bounds(Vector3(1.224, 0.29, 0.022), Vector3(0, 0.627, side * 0.261)))
		sections.append(to_local * _box_bounds(Vector3(0.755, 0.39, 0.022), Vector3(-0.233, 0.298, side * 0.238)))
	return sections

# A rounded rectangle in the horizontal plane.
static func _ring(x0: float, x1: float, z: float, y: float, radius: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for corner in 4:
		var quadrant := Vector2.from_angle((corner + 0.5) * PI * 0.5).sign()
		var x := x1 - radius if quadrant.x > 0 else x0 + radius
		for i in CORNER_STEPS + 1:
			var arc := Vector2.from_angle((corner + float(i) / CORNER_STEPS) * PI * 0.5)
			ring.append(Vector3(x + arc.x * radius, y, quadrant.y * (z - radius) + arc.y * radius))
	return ring

static func _tri(mesh: SurfaceTool, a: int, b: int, c: int, points: PackedVector3Array) -> void:
	if (points[b] - points[a]).cross(points[c] - points[a]).length_squared() > 0.00000000000001:
		mesh.add_index(a)
		mesh.add_index(b)
		mesh.add_index(c)

# Every section shares its adjacent row of vertices, including the roll
# where the liner meets the rim, the compressor step and the deep floor.
static func _loft(root: Node3D, title: String, rings: Array[PackedVector3Array], finish: Material,
		cap := false, flipped := false) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := PackedVector3Array()
	var count := rings[0].size()
	for row: int in rings.size():
		var ring := rings[row]
		points.append_array(ring)
		for p: Vector3 in ring:
			mesh.add_vertex(p)
		if row == 0:
			continue
		for i in count:
			var a := (row - 1) * count + i
			var b := (row - 1) * count + (i + 1) % count
			var c := a + count
			var d := b + count
			if flipped:
				_tri(mesh, a, c, d, points)
				_tri(mesh, a, d, b, points)
			else:
				_tri(mesh, a, d, c, points)
				_tri(mesh, a, b, d, points)
	if cap:
		var start := (rings.size() - 1) * count
		var middle := (rings[-1][0] + rings[-1][count >> 1]) * 0.5
		points.append(middle)
		mesh.add_vertex(middle)
		for i in count:
			_tri(mesh, points.size() - 1, start + i, start + (i + 1) % count, points)
	mesh.generate_normals()
	Fridge._place(root, title, mesh.commit(), Vector3.ZERO, finish)

static func _sheet(root: Node3D, spec: Dictionary, end_panel: bool) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size: Vector3 = spec.size
	var points := PackedVector3Array()
	var cutout: Vector2 = spec.get("opening", Vector2.ZERO)
	var offset: float = spec.get("opening_x", 0.0)
	var opening_y: float = spec.get("opening_y", 0.0)
	var count := (CORNER_STEPS + 1) * 2 if end_panel else 4
	for row in SHEET_PROFILE.size():
		var profile: Vector4 = SHEET_PROFILE[row]
		var y := profile.x - SHEET_CENTER_Y
		var radius := profile.w
		if end_panel:
			for side: int in [-1, 1]:
				for i in CORNER_STEPS + 1:
					var arc := Vector2.from_angle((i if side < 0 else CORNER_STEPS - i) * PI * 0.5 / CORNER_STEPS)
					points.append(Vector3(side * (profile.z - radius + arc.x * radius), y,
							profile.y - radius + arc.y * radius - 0.670))
		else:
			var edge := profile.y - radius - 0.0015
			for x: float in [-edge, clampf(offset - cutout.x * 0.5, -edge, edge),
					clampf(offset + cutout.x * 0.5, -edge, edge), edge]:
				points.append(Vector3(x, y, profile.z - 0.331))
		for i in count:
			mesh.add_vertex(points[points.size() - count + i])
		if row == 0:
			continue
		var above_opening := y > opening_y + cutout.y * 0.5 + 0.0001
		var below_opening: bool = SHEET_PROFILE[row - 1].x - SHEET_CENTER_Y < opening_y - cutout.y * 0.5 - 0.0001
		for i in count - 1:
			if not end_panel and i == 1 and not (above_opening or below_opening):
				continue
			var a := (row - 1) * count + i
			var b := a + 1
			var c := a + count
			var d := b + count
			_tri(mesh, a, c, d, points)
			_tri(mesh, a, d, b, points)
	mesh.generate_normals()
	var finish := Geo.rust_material(ENAMEL, false, false, true)
	var pressing := Fridge._place(root, "PressedEnamel", mesh.commit(), Vector3.ZERO, finish)
	# Opposite pressings use the same tooling, but their corrosion developed separately.
	pressing.set_instance_shader_parameter("rust_seed", float(["front", "rear", "left", "right"].find(spec.key)) * 0.27)
	if not end_panel:
		# Fold the edge into the opening. The control and rear cover lift
		# independently through this reveal, which stays with the sheet.
		var opening := Vector3(offset, opening_y, size.z * 0.5 - 0.008)
		for side: int in [-1, 1]:
			_box(root, "OpeningJamb", Vector3(0.004, cutout.y + 0.008, 0.014),
					opening + Vector3(side * (cutout.x + 0.004) * 0.5, 0, 0), _enamel)
			_box(root, "OpeningHem", Vector3(cutout.x, 0.004, 0.014),
					opening + Vector3(0, side * (cutout.y + 0.004) * 0.5, 0), _enamel)
	if spec.key == "front":
		_mark_badge(root, Vector3(-0.51, 0.666 - SHEET_CENTER_Y, size.z * 0.5 + 0.001), 0.128)

# The welded members carry the cabinet independent of the four pressings.
# Collision uses these same rails and posts, leaving the openings usable.
static func _frame_members() -> Array[Array]:
	var members: Array[Array] = [
		["BasePan", Vector3(1.364, 0.035, 0.66), Vector3(0, 0.032, 0)],
		["LinerSaddle", Vector3(0.052, 0.046, 0.63), Vector3(-0.48, 0.075, 0)],
		["EvaporatorBackplate", Vector3(0.47, 0.025, 0.65), Vector3(0.44, 0.44, 0)],
		["BayBottomCrossmember", Vector3(0.046, 0.032, 0.665), Vector3(0.181, 0.061, 0)],
		["BayTopCrossmember", Vector3(0.046, 0.045, 0.665), Vector3(0.181, 0.417, 0)],
		["BayEndCrossmember", Vector3(0.042, 0.047, 0.665), Vector3(0.656, 0.414, 0)],
	]
	for face: int in [-1, 1]:
		members.append(["UpperRimRail", Vector3(1.328, 0.032, 0.049), Vector3(0, 0.752, face * 0.320)])
		members.append(["LowerRail", Vector3(1.328, 0.044, 0.045), Vector3(0, 0.055, face * 0.318)])
		for jamb_x: float in [0.181, 0.652]:
			members.append(["ServiceJamb", Vector3(0.041, 0.391, 0.027),
					Vector3(jamb_x, 0.245, face * 0.326)])
		for y: float in [0.065, 0.416]:
			members.append(["CoverReturn", Vector3(0.49, 0.022, 0.027),
					Vector3(0.417, y, face * 0.326)])
		for side: int in [-1, 1]:
			members.append(["CornerPost", Vector3(0.058, 0.688, 0.051), Vector3(side * LONG_FIXING_X, 0.395, face * 0.321)])
			members.append(["CornerReturn", Vector3(0.051, 0.688, 0.05), Vector3(side * 0.67, 0.395, face * END_FIXING_Z)])
	for side: int in [-1, 1]:
		members.append(["UpperEndRail", Vector3(0.055, 0.032, 0.653), Vector3(side * 0.657, 0.752, 0)])
		members.append(["LowerEndRail", Vector3(0.051, 0.044, 0.652), Vector3(side * 0.665, 0.055, 0)])
	for x: float in [-0.50, 0.50]:
		members.append(["HingeRail", Vector3(0.096, 0.103, 0.027), Vector3(x, 0.779, -0.329)])
	return members

static func _frame(root: Node3D, spec: Dictionary) -> void:
	var steel := Geo.group(root, Vector3.DOWN * RIM * 0.5, "WeldedFrame")
	for member: Array in _frame_members():
		_box(steel, member[0], member[1], member[2], _steel, 0.005)
	for x: float in [-0.59, 0.59]:
		for z: float in [-0.265, 0.265]:
			_drum(steel, "LevelingFoot", 0.037, 0.03, Vector3(x, 0.015, z), _rubber, Vector3.ZERO)
	for x: float in [-0.50, 0.50]:
		_drum(steel, "HingeKnuckle", 0.013, 0.11, Vector3(x, 0.783, -0.357), _nickel, CROSS)
		_drum(steel, "HingeBore", 0.008, 0.004, Vector3(x, 0.815, -0.343), _rubber)
		for side: int in [-1, 1]:
			var seat := Vector3(x, 0.768, side * LINER_FIXING_Z)
			_drum(steel, "LinerThreadedSeat", 0.022, 0.018, seat, _nickel, Vector3.ZERO)
			var bore_name := "LinerBore_%d_%d" % [int(signf(x)), side]
			_drum(steel, bore_name, 0.009, 0.002, seat + Vector3.UP * 0.01, _rubber, Vector3.ZERO)
	for face: int in [-1, 1]:
		for side: int in [-1, 1]:
			for y: float in SHEET_FIXING_Y:
				var suffix := "%d_%d_%d" % [face, side, roundi(y * 1000)]
				_sheet_seat(steel, "Long_" + suffix, Vector3(side * LONG_FIXING_X, y, face * 0.347),
						AXIS, Vector3.BACK * face)
				_sheet_seat(steel, "End_" + suffix, Vector3(side * 0.696, y, face * END_FIXING_Z),
						CROSS, Vector3.RIGHT * side)
		for x: float in [0.203, 0.613]:
			var heights := [0.08, 0.4] if face < 0 else [0.24]
			for y: float in heights:
				var jamb_x := 0.181 if x < 0.4 else 0.652
				_box(steel, "ServiceMountTab", Vector3(absf(x - jamb_x) + 0.035, 0.033, 0.02),
						Vector3((x + jamb_x) * 0.5, y, face * 0.329), _steel, 0.004)
				_drum(steel, "ServiceThreadedSeat", 0.013, 0.012, Vector3(x, y, face * 0.337), _nickel)
				_drum(steel, "ServiceBore", 0.006, 0.002, Vector3(x, y, face * 0.344), _rubber)
	_service(steel, spec)

static func _sheet_seat(root: Node3D, label: String, at: Vector3, axis: Vector3, normal: Vector3) -> void:
	_drum(root, "SheetThreadedSeat_" + label, 0.016, 0.008, at - normal * 0.003, _nickel, axis)
	_drum(root, "SheetBore_" + label, 0.0065, 0.002, at + normal * 0.002, _rubber, axis)

static func _liner_part(root: Node3D, spec: Dictionary) -> void:
	var body := Geo.group(root, Vector3.FORWARD * LINER_CENTER_Y, "LinerBody")
	body.rotation.x = PI * 0.5
	_tub(body)
	Fridge._washers(root, spec)

static func _tub(root: Node3D) -> void:
	var profile: Array[PackedVector3Array] = [
		_ring(-0.675, 0.675, 0.325, RIM, 0.034),
		_ring(-0.640, 0.640, 0.289, RIM, 0.033),
		_ring(-0.628, 0.628, 0.275, 0.774, 0.034),
		_ring(-0.622, 0.622, WALL, 0.758, 0.037),
		_ring(-0.614, 0.614, WALL - 0.006, STEP + 0.032, 0.041),
		_ring(-0.614, 0.609, WALL - 0.007, STEP + 0.015, 0.039),
		_ring(-0.614, 0.596, WALL - 0.014, STEP + 0.004, 0.033),
		_ring(-0.613, 0.578, WALL - 0.023, STEP, 0.028),
		_ring(-0.611, STEP_EDGE + 0.028, WALL - 0.024, STEP, 0.023),
		_ring(-0.611, STEP_EDGE + 0.012, WALL - 0.024, STEP - 0.005, 0.022),
		_ring(-0.610, STEP_EDGE + 0.002, WALL - 0.024, STEP - 0.017, 0.022),
		_ring(-0.603, STEP_EDGE, WALL - 0.03, FLOOR + 0.034, 0.038),
		_ring(-0.598, STEP_EDGE - 0.005, WALL - 0.035, FLOOR + 0.018, 0.038),
		_ring(-0.585, STEP_EDGE - 0.018, WALL - 0.048, FLOOR + 0.005, 0.038),
		_ring(-0.569, STEP_EDGE - 0.034, WALL - 0.064, FLOOR, 0.038),
	]
	var finish := _liner.duplicate() as StandardMaterial3D
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	_loft(root, "MoldedLiner", profile, finish, true)
	for side: int in [-1, 1]:
		_box(root, "BasketSeat", Vector3(0.53, 0.017, 0.033),
				Vector3(0.363, 0.753, side * 0.26), _liner, 0.006)
	_drum(root, "DrainRecess", 0.019, 0.004, Vector3(-0.514, FLOOR + 0.001, 0.144), _nickel, Vector3.ZERO)
	_drum(root, "DrainPlug", 0.013, 0.006, Vector3(-0.514, FLOOR + 0.003, 0.144), _liner, Vector3.ZERO)

static func _lid(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var cap := Fridge._place(root, "EnamelLid",
			Fridge._skin(Vector3(size.x, size.z, size.y - 0.007), 0.047, Vector2(0.031, 0.026)),
			Vector3.UP * 0.0035, _enamel)
	cap.set_instance_shader_parameter("rust_seed", 0.43)
	cap.rotation_degrees.x = -90
	var seal: Array[PackedVector3Array] = [
		_ring(-0.684, 0.684, 0.333, -0.026, 0.043),
		_ring(-0.682, 0.682, 0.331, -0.033, 0.042),
		_ring(-0.674, 0.674, 0.323, -0.036, 0.041),
		_ring(-0.650, 0.650, 0.298, -0.036, 0.034),
		_ring(-0.642, 0.642, 0.290, -0.030, 0.034),
	]
	_loft(root, "MagneticGasket", seal, _rubber, false, true)
	_box(root, "InsulatedInnerPan", Vector3(1.28, 0.026, 0.576), Vector3.DOWN * 0.027, _liner, 0.012)
	var grip := Geo.group(root, Vector3(0, -0.006, -0.342), "ChromeGrip")
	grip.rotation_degrees = Vector3(0, 180, -90)
	grip.scale = Vector3(0.72, 1, 0.60)
	Fridge._handle(grip, Vector3.ZERO, 0.33)
	for child: MeshInstance3D in grip.get_children():
		if not String(child.name).begins_with("FootGasket"):
			child.material_override = _nickel
	for p: Vector2 in spec.points:
		_box(root, "HingeLeaf", Vector3(0.097, 0.055, 0.016),
				Vector3(p.x, -0.007, size.z * 0.5 - 0.005), _nickel, 0.007)
	Fridge._washers(root, spec)

static func _basket(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	var x := half.x - 0.011
	var z := half.z - 0.012
	var top := half.y - 0.008
	var bottom := -half.y + 0.012
	var hoop: Array[Vector3] = [
		Vector3(0, top, z + 0.014), Vector3(x, top, z + 0.014),
		Vector3(x, top, -z - 0.014), Vector3(-x, top, -z - 0.014),
		Vector3(-x, top, z + 0.014), Vector3(0.002, top, z + 0.014),
	]
	Interior._tube(root, "RolledRim", hoop, 0.007, Vector3.UP, _wire)
	for i in 12:
		var rib := lerpf(-x + 0.012, x - 0.012, i / 11.0)
		Interior._tube(root, "DepthWire%d" % i, [
			Vector3(rib, top, -z - 0.012), Vector3(rib, bottom, -z + 0.015),
			Vector3(rib, bottom, z - 0.015), Vector3(rib, top, z + 0.012),
		], 0.0034, Vector3.RIGHT, _wire)
	for i in 11:
		var rib := lerpf(-z + 0.01, z - 0.01, i / 10.0)
		Interior._tube(root, "WidthWire%d" % i, [
			Vector3(-x, top, rib), Vector3(-x + 0.014, bottom - 0.004, rib),
			Vector3(x - 0.014, bottom - 0.004, rib), Vector3(x, top, rib),
		], 0.0034, Vector3.BACK, _wire)
	for side: int in [-1, 1]:
		for y: float in [-0.036, 0.035]:
			_box(root, "LongBrace", Vector3(size.x - 0.054, 0.005, 0.005),
					Vector3(0, y, side * (z + y * 0.16)), _wire, 0.002)
			_box(root, "EndBrace", Vector3(0.005, 0.005, size.z - 0.044),
					Vector3(side * (x - 0.005 + y * 0.08), y, 0), _wire, 0.002)
		var end := side * (x - 0.014)
		Interior._tube(root, "LiftGrip%d" % side, [
			Vector3(end, top, -0.113), Vector3(end - side * 0.035, top + 0.005, -0.087),
			Vector3(end - side * 0.035, top + 0.005, 0.087), Vector3(end, top, 0.113),
		], 0.006, Vector3.UP, _wire)

static func _control(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	Fridge._place(root, "EnamelControlPlate",
			Fridge._skin(size, 0.021, Vector2(0.008, 0.005)), Vector3.ZERO, _enamel)
	Fridge._washers(root, spec)
	var fascia := Vector3(0, -0.024, face)
	_box(root, "ThermostatBezel", Vector3(0.277, 0.144, 0.017), fascia, _rubber, 0.008)
	var dial := fascia + Vector3(-0.061, 0.006, 0.017)
	_drum(root, "DialSeat", 0.049, 0.014, dial - Vector3.BACK * 0.005, _nickel)
	var amber := Chassis.finish(Sol.ORANGE, 0.08, 0.3)
	_drum(root, "ThermostatDial", 0.034, 0.026, dial + Vector3.BACK * 0.009, amber)
	for i in 21:
		var radial := Vector3.UP.rotated(Vector3.BACK, TAU * i / 21)
		_drum(root, "DialFlute", 0.0021, 0.018, dial + radial * 0.033 + Vector3.BACK * 0.009, amber)
	for i in 7:
		var angle := lerpf(-2.10, 2.10, i / 6.0)
		var radial := Vector3.UP.rotated(Vector3.BACK, angle)
		var tick := _box(root, "ScaleTick", Vector3(0.002, 0.007, 0.001),
				dial + radial * 0.056 - Vector3.BACK * 0.008, _liner)
		tick.rotation.z = angle
	_box(root, "DialPointer", Vector3(0.003, 0.018, 0.002),
			dial + Vector3(0, 0.016, 0.022), _liner, 0.0007)
	var lamp := fascia + Vector3(0.073, 0.018, 0.009)
	_drum(root, "IndicatorRing", 0.015, 0.006, lamp, _nickel)
	var glass := Chassis.finish("ee8e33", 0.12, 0.18)
	glass.emission_enabled = true
	glass.emission = Color("ef8c31")
	glass.emission_energy_multiplier = 0.32
	_drum(root, "PowerIndicator", 0.011, 0.008, lamp + Vector3.BACK * 0.003, glass)
	Geo.label(root, "COLD", fascia + Vector3(0.073, -0.023, 0.010), 0.019, "f4f2e9")

static func _cover(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	Fridge._place(root, "ServiceCover",
			Fridge._skin(size, 0.022, Vector2(0.012, 0.007)), Vector3.ZERO, _steel)
	Fridge._washers(root, spec)
	Fridge.service_louvres(root, size.z * 0.5, 9, 0.029, 0.325, _rubber, _steel)
	Geo.label(root, "SERVICE", Vector3(0, -0.151, size.z * 0.5 + 0.002), 0.019, "ddd1bd")

static func _mark_badge(root: Node3D, point: Vector3, width: float) -> void:
	Sol.badge(root, point, width)
	root.get_child(-1).name = "SolBadge"

static func _box(root: Node3D, title: String, size: Vector3, at: Vector3, finish: Material,
		radius := 0.0) -> MeshInstance3D:
	var mesh := Geo.rounded_box(root, size, at, Geo.EDGE, radius) if radius > 0.0 \
			else Geo.box(root, size, at, Geo.EDGE)
	mesh.material_override = finish
	mesh.name = title
	return mesh

static func _drum(root: Node3D, title: String, radius: float, length: float, at: Vector3,
		finish: Material, rotation := AXIS) -> MeshInstance3D:
	var mesh := Geo.drum(root, radius, length, at, Geo.EDGE, rotation, 24)
	mesh.material_override = finish
	mesh.name = title
	return mesh

static func _service(root: Node3D, spec: Dictionary) -> void:
	var bay := Geo.group(root, Vector3.ZERO, "ServiceBay")
	var mounts := spec.brackets as Array
	for mount: Dictionary in mounts:
		var pose: Transform3D = mount.pose
		pose.origin.y += RIM * 0.5
		if mount.module == "compressor":
			_cradle(bay, pose, mount.points)
		elif mount.module == "motherboard":
			_board_bay(bay, pose, mount.points)
	_connections(bay)

static func _cradle(bay: Node3D, pose: Transform3D, points: PackedVector2Array) -> void:
	var cradle := Geo.group(bay, Vector3.ZERO, "CompressorCradle")
	for side: int in [-1, 1]:
		var x := pose.origin.x + side * absf(points[0].x)
		_box(cradle, "IsolatorSkid", Vector3(0.063, 0.025, 0.43),
				Vector3(x, 0.061, -0.09), _steel, 0.006)
		_box(cradle, "CradleUpright", Vector3(0.057, 0.292, 0.031),
				Vector3(x, 0.215, pose.origin.z + 0.018), _steel, 0.005)
		_box(cradle, "LoadBearingSaddle", Vector3(0.056, 0.024, 0.2),
				Vector3(x, 0.087, -0.004), _rubber, 0.011)
	for point: Vector2 in points:
		var at := pose * Vector3(point.x, point.y, 0)
		_drum(cradle, "VibrationMount", 0.031, 0.014, at - pose.basis.z * 0.006, _rubber)
		_drum(cradle, "ThreadedCup", 0.016, 0.003, at, _nickel)
		_drum(cradle, "CradleBore", 0.008, 0.002, at + pose.basis.z * 0.002, _rubber)

static func _board_bay(bay: Node3D, pose: Transform3D, points: PackedVector2Array) -> void:
	var tray := Geo.group(bay, Vector3.ZERO, "ThermostatTray")
	var p := pose.origin
	_box(tray, "Pressing", Vector3(0.454, 0.263, 0.014),
			p - Vector3.BACK * 0.019, _steel, 0.006)
	for side: int in [-1, 1]:
		_box(tray, "SideFlange", Vector3(0.021, 0.262, 0.089),
				p + Vector3(side * 0.216, 0, 0.023), _steel, 0.006)
	for point: Vector2 in points:
		var at := pose * Vector3(point.x, point.y, 0)
		_drum(tray, "Standoff", 0.019, 0.014, at - Vector3.BACK * 0.006, _nickel)
		_drum(tray, "TrayBore", 0.008, 0.002, at + Vector3.BACK * 0.002, _rubber)

static func _connections(bay: Node3D) -> void:
	# The two stock C1 unions face back. The detachable stubs stay with the
	# compressor, while the longer pipes stay clamped to the evaporator plate.
	for side: int in [-1, 1]:
		var port := Vector3(0.432 + side * 0.063, 0.278, -0.296)
		var top := Vector3(0.44 + side * 0.118, 0.429, -0.301)
		var elbow := port + Vector3.FORWARD * 0.016
		_drum(bay, "CopperUnion", 0.013, 0.017, elbow + Vector3.BACK * 0.009, _nickel)
		_drum(bay, "UnionBore", 0.008, 0.003, port, _rubber)
		Interior._tube(bay, "EvaporatorLine%d" % side, [
			elbow, elbow + Vector3.UP * 0.071,
			Vector3(top.x, 0.389, elbow.z), top,
		], 0.008 if side < 0 else 0.006, Vector3.BACK, _copper)
		_box(bay, "PipeClipFoot", Vector3(0.034, 0.043, 0.015),
				top + Vector3(0, -0.012, 0.011), _steel, 0.003)
		_drum(bay, "EvaporatorGland", 0.019, 0.022, top + Vector3.UP * 0.004, _nickel, Vector3.ZERO)
	# The relay and connector housings bolt to the bay. Empty terminals stay
	# in place when the board and compressor have gone to the rack.
	var board := Vector3(0.44, 0.336, 0.293)
	var relay := Vector3(0.51, 0.163, -0.255)
	_box(bay, "BoardConnectorBridge", Vector3(0.226, 0.024, 0.048),
			board + Vector3(0.105, 0.016, -0.028), _steel, 0.003)
	_box(bay, "BoardRibbonPlug", Vector3(0.092, 0.018, 0.031), board, _rubber, 0.003)
	_box(bay, "RibbonMouth", Vector3(0.071, 0.004, 0.003),
			board + Vector3(0, -0.003, 0.016), _nickel)
	var carrier := Geo.group(bay, relay, "RelayCarrier")
	_box(bay, "RelayPost", Vector3(0.026, 0.109, 0.027),
			Vector3(0.589, 0.103, -0.271), _steel, 0.004)
	_box(carrier, "RelayBracket", Vector3(0.109, 0.035, 0.033), Vector3(0.039, -0.008, -0.02), _steel, 0.003)
	_box(carrier, "RelayHousing", Vector3(0.053, 0.059, 0.032), Vector3.ZERO, _rubber, 0.005)
	_box(carrier, "CompressorPlug", Vector3(0.018, 0.023, 0.026), Vector3(-0.028, 0, 0.009), _nickel, 0.003)
	var rail := Vector3(0.642, 0.401, 0)
	Interior._logic_ribbon(bay, "ClippedControlRibbon", [
		board + Vector3.FORWARD * 0.016, Vector3(board.x, board.y, 0.227),
		Vector3(rail.x, rail.y, 0.182), Vector3(rail.x, rail.y, -0.216),
		Vector3(rail.x, 0.179, -0.26), relay + Vector3.RIGHT * 0.026,
	])
	for z: float in [0.123, -0.125]:
		_box(bay, "RibbonClip", Vector3(0.045, 0.016, 0.021), Vector3(rail.x + 0.007, rail.y, z), _steel, 0.004)
	var socket := Vector3(0.157, 0.097, -0.323)
	_box(bay, "SocketBracket", Vector3(0.11, 0.09, 0.032), socket + Vector3(0, -0.02, 0.019), _steel, 0.004)
	_box(bay, "PowerSocket", Vector3(0.087, 0.062, 0.032), socket, _rubber, 0.009)
	_box(bay, "SocketInset", Vector3(0.055, 0.035, 0.004), socket + Vector3.FORWARD * 0.017, _steel, 0.001)
	for x: float in [-0.015, 0, 0.015]:
		_box(bay, "SocketPin", Vector3(0.005, 0.012, 0.004),
				socket + Vector3(x, 0, -0.02), _nickel)
	_drum(bay, "PowerGrommet", 0.013, 0.016, Vector3(0.212, 0.093, -0.28), _nickel, CROSS)
	Interior._tube(bay, "SocketHarness", [
		socket + Vector3.BACK * 0.015, Vector3(socket.x, 0.093, -0.28),
		Vector3(0.274, 0.093, -0.28), Vector3(0.476, 0.093, -0.28),
		relay + Vector3(0, -0.029, -0.007),
	], 0.005, Vector3.UP, _rubber)
	_box(bay, "HarnessRail", Vector3(0.405, 0.023, 0.035),
			Vector3(0.374, 0.061, -0.28), _steel, 0.004)
	for x: float in [0.30, 0.415]:
		_box(bay, "PowerClip", Vector3(0.02, 0.036, 0.022),
				Vector3(x, 0.081, -0.28), _steel, 0.004)

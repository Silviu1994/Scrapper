extends "res://scripts/salvage/appliance.gd"

const Piston := preload("res://scripts/salvage/piston_compressor_head_art.gd")
const BeltCase := preload("res://scripts/salvage/air_compressor_guard_art.gd")
const Finish := preload("res://scripts/salvage/fridge_chassis_art.gd")
const Tubes := preload("res://scripts/salvage/fridge_interior_art.gd")
const Badge := preload("res://scripts/salvage/washer_casing.gd")
const ENAMEL := "ead9ba"
const STEEL := "45423d"
const DARK := "292824"
const ORANGE := "d86416"
const BRASS := "ba853d"
const COPPER := "bc7049"
const ZINC := "aaa696"
const AXIS := Vector3(90, 0, 0)
const CROSS := Vector3(0, 0, -90)
const TANK_RADIUS := 0.222
const TANK_BODY := 0.594
const DOME_DEPTH := 0.151
const TANK_Y := 0.307
const RAIL_TOP := 0.551
const MOTOR_PULLEY := Vector2(-0.350, 0.699)
const HEAD_PULLEY := Vector2(0.198, 0.718)
const MOTOR_RADIUS := 0.065
const DRIVE_Z := 0.175
const HEAD_CENTER := Vector3(0.198, 0.775, 0)
const GAUGE := Vector3(0.502, 0.661, 0.083)
const REGULATOR := Vector3(0.629, 0.574, 0.015)

func mount(catalog: Dictionary, instance_id: String, origin: Vector3, yaw: float) -> void:
	super.mount(catalog, instance_id, origin, yaw)
	var prefix := _prefix(instance_id)
	catalog[prefix + "motor"].art = art
	catalog[prefix + "head"].art = art
	var receiver: Dictionary = catalog[prefix + "receiver"]
	var receiver_pose := Transform3D(receiver.basis, receiver.center)
	receiver.drive_mounts = []
	for key: String in ["motor", "head"]:
		var part: Dictionary = catalog[prefix + key]
		var local := receiver_pose.affine_inverse() * Transform3D(part.basis, part.center)
		for point: Vector2 in part.points:
			receiver.drive_mounts.append(local * Vector3(point.x, point.y, ScrapComponent.seat_plane(part)))

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"guard":
			var service := Geo.group(root, Vector3(0.06, -0.685, -0.207), "GuardService")
			BeltCase.build(service, MOTOR_PULLEY, HEAD_PULLEY)
		"motor":
			_motor(root, spec)
		"head":
			Piston.build(root, spec)
		"receiver":
			_receiver(root, spec)
		"frame":
			_frame(root)

static func part_sections(spec: Dictionary) -> Array[AABB]:
	var pose := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
	match spec.key:
		"guard":
			return [
				_box(Vector3(0.65, 0.137, 0.030), Vector3(-0.019, 0.022, 0.013)),
				_box(Vector3(0.288, 0.211, 0.042), Vector3(0.240, 0.047, 0.004)),
				_box(Vector3(0.79, 0.032, 0.036), Vector3(-0.031, -0.141, 0.004)),
			]
		"motor":
			var sections: Array[AABB] = [
				pose * _box(Vector3(0.275, 0.23, 0.255), Vector3(0, 0.008, -0.023)),
				pose * _box(Vector3(0.13, 0.13, 0.043), Vector3(0, 0, 0.174)),
			]
			# The feet sit over the receiver rails with a tool path from each end.
			for point: Vector2 in spec.points:
				sections.append(pose * _box(Vector3(0.078, 0.014, 0.066), Vector3(point.x, -0.142, -point.y)))
			return sections
		"head":
			return [
				pose * _box(Vector3(0.214, 0.20, 0.160), Vector3(0, -0.107, -0.007)),
				pose * _box(Vector3(0.265, 0.245, 0.208), Vector3(0, 0.084, -0.008)),
				pose * _box(Vector3(0.235, 0.235, 0.043), Piston.DRIVE_CENTER),
			]
		"receiver":
			return [
				_box(Vector3(1.206, 0.410, 0.426), Vector3.ZERO),
				_box(Vector3(1.41, 0.31, 0.312), Vector3.ZERO),
				_box(Vector3(1.48, 0.18, 0.190), Vector3.ZERO),
				_box(Vector3(0.958, 0.040, 0.313), Vector3(-0.064, RAIL_TOP - TANK_Y - 0.021, 0)),
			]
		"frame":
			return [
				_box(Vector3(0.166, 0.028, 0.48), Vector3(-0.445, -0.086, 0)),
				_box(Vector3(0.166, 0.028, 0.48), Vector3(0.445, -0.086, 0)),
				_box(Vector3(0.143, 0.156, 0.401), Vector3(-0.445, -0.006, 0)),
				_box(Vector3(0.143, 0.156, 0.401), Vector3(0.445, -0.006, 0)),
				_box(Vector3(0.88, 0.030, 0.093), Vector3(0, -0.077, 0)),
			]
	return []

# The receiver owns the non-recoverable dressings. The belt disappears
# when its two wheels part, and the clipped power lead unplugs at the motor.
static func sync_assembly(part: ScrapComponent, line: ScrapLine) -> void:
	if part.data.key != "receiver":
		return
	var body := part.shell.get_node("ReceiverAssembly")
	var belt := body.get_node("DriveBelt") as Node3D
	var lead := body.get_node("PowerLead") as Node3D
	var prefix: String = part.data.object_id + "/"
	var motor := not line.detached(prefix + "motor") or prefix + "motor" in line.ready
	var head := not line.detached(prefix + "head") or prefix + "head" in line.ready
	var mounted := not line.detached(part.id) or part.id in line.ready
	belt.visible = mounted and motor and head
	lead.visible = mounted and motor

static func _box(size: Vector3, at: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)

static func _plate(root: Node3D, size: Vector3, at: Vector3, color: String, radius: float,
		weathered := true) -> MeshInstance3D:
	var mesh := Geo.rounded_box(root, size, at, color, radius)
	if weathered:
		mesh.material_override = Geo.rust_material(color, true)
	return mesh

static func _metal(root: Node3D, radius: float, length: float, at: Vector3,
		color: String, axis := Vector3.ZERO, sides := 40, taper := 1.0) -> MeshInstance3D:
	var mesh := Geo.drum(root, radius, length, at, color, axis, sides, taper)
	mesh.material_override = Finish.finish(color, 0.65, 0.34)
	return mesh

static func _motor(root: Node3D, spec: Dictionary) -> void:
	var motor := Geo.group(root, Vector3.ZERO, "FootMountedMotor")
	motor.rotation_degrees.x = 90
	# Both cast end bells support the bearing shaft, which meets the small sheave.
	_metal(motor, 0.111, 0.194, Vector3(0, 0, -0.019), DARK, AXIS)
	for i in 22:
		var angle := TAU * i / 22
		var fin := _plate(motor, Vector3(0.010, 0.035, 0.176),
			Vector3.UP.rotated(Vector3.BACK, angle) * 0.113 + Vector3(0, 0, -0.022), ZINC, 0.004)
		fin.rotation.z = angle
	for side: int in [-1, 1]:
		var z := side * 0.109 - 0.022
		_metal(motor, 0.134, 0.031, Vector3(0, 0, z), STEEL, AXIS)
		_metal(motor, 0.130, 0.013, Vector3(0, 0, z + side * 0.018), STEEL, AXIS, 40, 0.91 if side > 0 else 1.085)
	_metal(motor, 0.135, 0.010, Vector3(0, 0, -0.109), ORANGE, AXIS)
	_metal(motor, 0.128, 0.019, Vector3(0, 0, 0.066), ZINC, AXIS)
	_metal(motor, 0.096, 0.012, Vector3(0, 0, 0.112), DARK, AXIS)
	_metal(motor, 0.035, 0.028, Vector3(0, 0, 0.125), STEEL, AXIS)
	_metal(motor, 0.023, 0.047, Vector3(0, 0, 0.144), ZINC, AXIS)
	_metal(motor, MOTOR_RADIUS - 0.007, 0.040, Vector3(0, 0, DRIVE_Z), DARK, AXIS)
	for z: float in [DRIVE_Z - 0.017, DRIVE_Z + 0.017]:
		_metal(motor, MOTOR_RADIUS, 0.009, Vector3(0, 0, z), ZINC, AXIS, 40, 0.96)
	_metal(motor, 0.036, 0.008, Vector3(0, 0, 0.198), ZINC, AXIS)
	_metal(motor, 0.018, 0.013, Vector3(0, 0, 0.207), ZINC, AXIS, 6)
	_plate(motor, Vector3(0.153, 0.025, 0.086), Vector3(0, 0.132, -0.018), STEEL, 0.007)
	_plate(motor, Vector3(0.166, 0.015, 0.096), Vector3(0, 0.15, -0.018), DARK, 0.005)
	_metal(motor, 0.018, 0.022, Vector3(0, 0.129, -0.071), DARK, AXIS, 16)
	for point: Vector2 in spec.points:
		var foot := Vector3(point.x, -0.142, -point.y)
		_plate(motor, Vector3(0.078, 0.014, 0.066), foot, STEEL, 0.005)
		_plate(motor, Vector3(0.037, 0.054, 0.047), foot + Vector3(-signf(point.x) * 0.02, 0.030, 0), STEEL, 0.008)
		_metal(motor, 0.024, 0.004, foot + Vector3.UP * 0.008, ZINC)

static func _receiver(root: Node3D, spec: Dictionary) -> void:
	var body := Geo.group(root, Vector3.DOWN * TANK_Y, "ReceiverAssembly")
	_receiver_tank(body)
	var badge := Geo.group(body, Vector3(0.001, TANK_Y + 0.012, TANK_RADIUS + 0.002), "SOLBadge")
	Badge.badge(badge, Vector3.ZERO, 0.128)
	# The rail deck sits on two brackets welded over the receiver's curved crown.
	for x: float in [-0.413, 0.193]:
		_plate(body, Vector3(0.106, 0.075, 0.240), Vector3(x, 0.512, 0), STEEL, 0.008)
	for z: float in [-0.114, 0.114]:
		_plate(body, Vector3(0.973, 0.037, 0.092), Vector3(-0.064, RAIL_TOP - 0.0185, z), STEEL, 0.008)
	_plate(body, Vector3(0.973, 0.031, 0.059), Vector3(-0.064, 0.519, 0.167), STEEL, 0.008)
	for at: Vector3 in spec.drive_mounts:
		var seat := at + Vector3.UP * TANK_Y
		var plate := seat - Vector3.UP * ((seat.y - RAIL_TOP) * 0.5 + 0.010)
		_plate(body, Vector3(0.069, seat.y - RAIL_TOP + 0.001, 0.060), plate, DARK, 0.004)
		_metal(body, 0.019, 0.008, seat - Vector3.UP * 0.021, ZINC, Vector3.ZERO, 20)
		Geo.drum(body, 0.009, 0.0015, seat - Vector3.UP * 0.0168, DARK, Vector3.ZERO, 16)
	for x: float in [-0.422, -0.149, 0.299]:
		_plate(body, Vector3(0.053, 0.053, 0.042), Vector3(x, 0.539, 0.199), STEEL, 0.008)
		Geo.drum(body, 0.009, 0.002, Vector3(x, 0.539, 0.221), DARK, AXIS, 18)
	for x: float in [-0.445, 0.445]:
		# Receiver lugs overlap the steel cheeks and carry the two front bolts.
		_plate(body, Vector3(0.128, 0.071, 0.060), Vector3(x, 0.174, 0.197), ENAMEL, 0.011)
	_receiver_controls(body)
	var belt := Geo.group(body, Vector3.ZERO, "DriveBelt")
	BeltCase.belt(belt, MOTOR_PULLEY, HEAD_PULLEY, MOTOR_RADIUS, Piston.DRIVE_RADIUS, DRIVE_Z)
	var lead := Geo.group(body, Vector3.ZERO, "PowerLead")
	Tubes._tube(lead, "MotorCable", [Vector3(-0.350, 0.834, -0.081), Vector3(-0.350, 0.834, -0.182),
		Vector3(-0.371, 0.576, -0.182), Vector3(0.497, 0.557, -0.155),
		Vector3(0.594, 0.546, -0.067)], 0.008, Vector3.FORWARD, Finish.finish(DARK, 0.02, 0.49))
	for x: float in [-0.28, 0.014, 0.306]:
		_plate(body, Vector3(0.019, 0.026, 0.032), Vector3(x, 0.561, -0.153), STEEL, 0.004)
	_plate(body, Vector3(0.077, 0.050, 0.064), Vector3(0.596, 0.534, -0.067), DARK, 0.009)

static func _receiver_tank(root: Node3D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 64
	const STEPS := 14
	for row in (STEPS + 1) * 2:
		var side := -1.0 if row <= STEPS else 1.0
		var step := row if side < 0 else 2 * STEPS + 1 - row
		var angle := (1.0 - step / float(STEPS)) * PI / 2.0
		var rad := TANK_RADIUS * maxf(cos(angle), 0.001)
		var x := side * (TANK_BODY + DOME_DEPTH * sin(angle))
		for i in SIDES:
			var spin := TAU * i / SIDES
			var normal := Vector3(side * sin(angle) / DOME_DEPTH,
				cos(spin) * cos(angle) / TANK_RADIUS, sin(spin) * cos(angle) / TANK_RADIUS)
			tool.set_normal(normal.normalized())
			tool.set_uv(Vector2(row / float(2 * STEPS + 1), i / float(SIDES)))
			tool.add_vertex(Vector3(x, TANK_Y + cos(spin) * rad, sin(spin) * rad))
			if row > 0:
				var p := (row - 1) * SIDES + i
				var q := (row - 1) * SIDES + (i + 1) % SIDES
				for index: int in [p, p + SIDES, q + SIDES, p, q + SIDES, q]:
					tool.add_index(index)
	var tank := Geo.mesh_node(root, tool.commit(), Vector3.ZERO, ENAMEL, Vector3.ZERO, false)
	tank.name = "DomedEnamelReceiver"
	tank.material_override = Geo.rust_material(ENAMEL)
	for side: int in [-1, 1]:
		for offset: float in [-0.012, 0.010]:
			_metal(root, TANK_RADIUS + 0.002, 0.006 if offset > 0 else 0.009,
				Vector3(side * (TANK_BODY + offset), TANK_Y, 0), ORANGE, CROSS, SIDES)
		_metal(root, 0.025, 0.014, Vector3(side * 0.739, TANK_Y, 0), ZINC, CROSS)
		_metal(root, 0.017, 0.016, Vector3(side * 0.746, TANK_Y, 0), ZINC, CROSS, 6)

static func _receiver_controls(root: Node3D) -> void:
	var flange := Vector3(0.399, 0.561, -0.018)
	_metal(root, 0.026, 0.038, flange - Vector3.UP * 0.016, BRASS, Vector3.ZERO, 6)
	_metal(root, 0.023, 0.016, flange + Vector3.UP * 0.009, BRASS, Vector3.ZERO, 6)
	var discharge := HEAD_CENTER + Piston.DISCHARGE + Vector3.RIGHT * 0.006
	Tubes._tube(root, "BentCopperDischarge", [discharge, Vector3(0.479, discharge.y, flange.z),
		Vector3(0.479, 0.738, flange.z), Vector3(flange.x, 0.654, flange.z), flange],
		0.013, Vector3.BACK, Finish.finish(COPPER, 0.67, 0.29))
	_metal(root, 0.022, 0.025, Vector3(GAUGE.x, 0.523, GAUGE.z), BRASS, Vector3.ZERO, 6)
	_metal(root, 0.014, 0.091, GAUGE - Vector3.UP * 0.098, BRASS)
	_metal(root, 0.016, 0.019, GAUGE - Vector3.UP * 0.073, BRASS, Vector3.ZERO, 6)
	_metal(root, 0.066, 0.037, GAUGE, STEEL, AXIS)
	_metal(root, 0.063, 0.013, GAUGE + Vector3.BACK * 0.019, ZINC, AXIS)
	Geo.drum(root, 0.054, 0.006, GAUGE + Vector3.BACK * 0.027, "e0d4b8", AXIS, 40)
	for i in 13:
		var theta := deg_to_rad(126 - i * 21)
		var radial := Vector3.UP.rotated(Vector3.BACK, theta)
		var big := i % 3 == 0
		Geo.box(root, Vector3(0.0018, 0.010 if big else 0.005, 0.001),
			GAUGE + radial * 0.046 + Vector3.BACK * 0.0305, DARK, false, Vector3(0, 0, rad_to_deg(theta)))
		if big:
			Geo.label(root, str(i / 3), GAUGE + radial * 0.033 + Vector3.BACK * 0.031, 0.007, DARK)
	Geo.label(root, "bar", GAUGE + Vector3(0, -0.022, 0.032), 0.007, DARK)
	Geo.box(root, Vector3(0.0025, 0.047, 0.0012), GAUGE + Vector3(0.008, 0.009, 0.0315),
		DARK, false, Vector3(0, 0, -43))
	_metal(root, 0.005, 0.003, GAUGE + Vector3.BACK * 0.033, BRASS, AXIS, 16)
	_metal(root, 0.025, 0.048, REGULATOR - Vector3.UP * 0.048, BRASS, Vector3.ZERO, 6)
	_metal(root, 0.030, 0.070, REGULATOR, BRASS, CROSS, 16)
	_metal(root, 0.023, 0.022, REGULATOR + Vector3.RIGHT * 0.041, BRASS, CROSS, 6)
	_metal(root, 0.013, 0.001, REGULATOR + Vector3.RIGHT * 0.053, DARK, CROSS, 20)
	_metal(root, 0.042, 0.012, REGULATOR + Vector3.UP * 0.027, DARK)
	_metal(root, 0.046, 0.014, REGULATOR + Vector3.UP * 0.037, ORANGE)
	_metal(root, 0.042, 0.067, REGULATOR + Vector3.UP * 0.074, ORANGE, Vector3.ZERO, 40, 0.83)
	for i in 21:
		var angle := TAU * i / 21
		var pad := Geo.rounded_box(root, Vector3(0.008, 0.060, 0.006),
			REGULATOR + Vector3(0.039 * sin(angle), 0.075, 0.039 * cos(angle)), ORANGE, 0.0025)
		pad.rotation.y = angle
		pad.rotation.z = deg_to_rad(5.0) * sin(angle)
	var drain := Vector3(0.017, 0.076, 0.066)
	_metal(root, 0.023, 0.036, drain, BRASS, Vector3.ZERO, 6)
	_metal(root, 0.017, 0.025, drain - Vector3.UP * 0.022, BRASS, Vector3.ZERO, 6)
	_metal(root, 0.010, 0.050, drain + Vector3(0.019, -0.003, 0), BRASS, CROSS, 16)
	_plate(root, Vector3(0.077, 0.012, 0.015), drain + Vector3(0.065, -0.003, 0), ORANGE, 0.006, false)

static func _frame(root: Node3D) -> void:
	var floor := Geo.group(root, Vector3.DOWN * 0.1, "WeldedSaddle")
	_plate(floor, Vector3(0.904, 0.029, 0.099), Vector3(0, 0.023, 0), STEEL, 0.008)
	for x: float in [-0.445, 0.445]:
		_plate(floor, Vector3(0.170, 0.021, 0.488), Vector3(x, 0.0105, 0), STEEL, 0.008)
		_plate(floor, Vector3(0.160, 0.010, 0.469), Vector3(x, 0.014, 0), "634730", 0.004)
		_plate(floor, Vector3(0.158, 0.017, 0.463), Vector3(x, 0.025, 0), STEEL, 0.005)
		_plate(floor, Vector3(0.132, 0.058, 0.257), Vector3(x, 0.059, 0), STEEL, 0.008)
		# The tapered cheeks run from the skid to the receiver bosses.
		for side: int in [-1, 1]:
			var cheek := _plate(floor, Vector3(0.143, 0.174, 0.061),
				Vector3(x, 0.102, side * 0.165), STEEL, 0.009)
			cheek.rotation.x = side * 0.30
			_plate(floor, Vector3(0.145, 0.047, 0.050), Vector3(x, 0.175, side * 0.187), STEEL, 0.009)
			_metal(floor, 0.024, 0.007, Vector3(x, 0.035, side * 0.203), ZINC)
			_metal(floor, 0.019, 0.017, Vector3(x, 0.043, side * 0.203), ZINC, Vector3.ZERO, 6)
		Geo.drum(floor, 0.012, 0.002, Vector3(x, 0.174, 0.213), DARK, AXIS, 20)

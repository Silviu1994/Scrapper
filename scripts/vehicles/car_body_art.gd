extends RefCounted

# The outside of the hatchback: lids, doors, sides, bumpers, roof and glass.
# Car axes, +Z front and +X left. "side" is +1 or -1 for the paired parts.
const M := preload("res://scripts/vehicles/car_mesh.gd")
const PAINT := M.PAINT
const CREAM := M.CREAM
const TRIM := M.TRIM
const GLASS := M.GLASS
const LAMP := "f3edd2"
const RED := "a23a2e"
const WHEEL_Z := 1.32
const ARCH := 0.38

static func draw(m: M, id: String, side: float) -> void:
	match id:
		"hood": _hood(m)
		"front_wing": _wing(m, side)
		"door_left": _door(m, 1.0)
		"door_right": _door(m, -1.0)
		"side_left": _side(m, 1.0)
		"side_right": _side(m, -1.0)
		"roof": _roof(m)
		"tailgate": _tailgate(m)
		"front_bumper": _front_bumper(m)
		"rear_bumper": _rear_bumper(m)
		"windshield": _windshield(m)
		"rear_window": _rear_window(m)

# Z of the windshield post and of the tailgate's slope at a height.
static func front_slope(y: float) -> float:
	return 0.88 - (y - M.BELT) * 0.93

static func rear_slope(y: float) -> float:
	return -2.03 + maxf(0.0, y - M.BELT) * 0.56

# The middle post stands straight.
static func post_slope(_y: float) -> float:
	return -0.41

# A side view strip that follows a sloping line.
static func _strip(slope: Callable, y0: float, y1: float, back: float, front: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(slope.call(y0) + back, y0), Vector2(slope.call(y0) + front, y0),
		Vector2(slope.call(y1) + front, y1), Vector2(slope.call(y1) + back, y1)])

static func _hood(m: M) -> void:
	m.prism(PAINT, PackedVector2Array([Vector2(0.91, 0.866), Vector2(0.915, 0.904), Vector2(1.25, 0.913),
		Vector2(1.7, 0.899), Vector2(1.96, 0.878), Vector2(2.04, 0.848), Vector2(2.025, 0.833),
		Vector2(1.5, 0.853), Vector2(1.0, 0.864)]), M.X, -0.795, 0.795, 0.03)
	m.box(PAINT, Vector3(-0.795, 0.808, 2.008), Vector3(0.795, 0.85, 2.038), 0.008)
	for x: float in [-0.42, 0.42]:
		m.box(PAINT, Vector3(x - 0.012, 0.89, 1.05), Vector3(x + 0.012, 0.908, 1.72), 0.006)
	m.disc(CREAM, Vector3(0, 0.899, 1.82), M.Y, 0.055, 0.012)
	m.disc(Geo.ORANGE, Vector3(0, 0.905, 1.82), M.Y, 0.032, 0.012, 0.003)
	for side: int in [-1, 1]:
		m.box(TRIM, Vector3(side * 0.51, 0.895, 0.915), Vector3(side * 0.59, 0.91, 0.99), 0.004)

static func _arch_trim(m: M, z: float, side: float, from: float, to: float) -> void:
	var ring := M.arc(Vector2(z, 0.31), ARCH + 0.035, from, to)
	var inner := M.arc(Vector2(z, 0.31), ARCH - 0.002, to, from)
	ring.append_array(inner)
	m.prism(TRIM, ring, M.X, side * 0.845, side * 0.872, 0.008)

static func _wing(m: M, side: float) -> void:
	var outline := PackedVector2Array([Vector2(0.925, 0.4)])
	outline.append_array(M.arc(Vector2(WHEEL_Z, 0.31), ARCH, 166.3, 13.7))
	outline.append_array([Vector2(1.955, 0.4), Vector2(1.962, 0.6), Vector2(1.952, 0.815), Vector2(1.86, 0.835),
		Vector2(1.6, 0.857), Vector2(1.25, 0.878), Vector2(0.925, 0.885)])
	m.prism(PAINT, outline, M.X, side * 0.8, side * 0.86, 0.022)
	_arch_trim(m, WHEEL_Z, side, 166.0, 14.0)
	# The flange under the hood takes the two screws.
	m.box(PAINT, Vector3(side * 0.69, 0.792, 0.95), Vector3(side * 0.81, 0.81, 1.9), 0.004)
	# Lamp nose.
	m.box(PAINT, Vector3(side * 0.52, 0.575, 1.865), Vector3(side * 0.85, 0.8, 1.96), 0.035)
	var face := M.rect(Vector2(minf(side * 0.555, side * 0.775), 0.635), Vector2(maxf(side * 0.555, side * 0.775), 0.765), 0.06)
	m.prism(CREAM, face, M.Z, 1.945, 1.972, 0.008)
	var lens := M.rect(Vector2(minf(side * 0.575, side * 0.755), 0.652), Vector2(maxf(side * 0.575, side * 0.755), 0.748), 0.045)
	m.prism(LAMP, lens, M.Z, 1.955, 1.982, 0.012)
	m.box(Geo.ORANGE, Vector3(side * 0.795, 0.655, 1.955), Vector3(side * 0.835, 0.745, 1.97), 0.006)
	m.box(CREAM, Vector3(side * 0.855, 0.712, 0.925), Vector3(side * 0.866, 0.744, 1.952), 0.003)

static func _door(m: M, side: float) -> void:
	var lower := M.rounded(PackedVector2Array([Vector2(-0.355, 0.43), Vector2(0.835, 0.43), Vector2(0.835, 0.92),
		Vector2(-0.355, 0.92)]), 0.05)
	m.prism(PAINT, lower, M.X, side * 0.8, side * 0.86, 0.018)
	var top := 1.36
	var inner := side * 0.81
	var outer := side * 0.852
	m.prism(PAINT, M.rect(Vector2(-0.355, 0.9), Vector2(-0.3, top)), M.X, inner, outer, 0.012, true)
	m.prism(PAINT, M.rect(Vector2(-0.355, top - 0.05), Vector2(front_slope(top) - 0.06, top)), M.X, inner, outer, 0.012, true)
	m.prism(PAINT, _strip(front_slope, 0.91, top, -0.12, -0.06), M.X, inner, outer, 0.012, true)
	var glass := PackedVector2Array([Vector2(-0.3, 0.92), Vector2(front_slope(0.92) - 0.12, 0.92),
		Vector2(front_slope(top - 0.05) - 0.12, top - 0.05), Vector2(-0.3, top - 0.05)])
	m.prism(GLASS, glass, M.X, side * 0.824, side * 0.832, 0.002, true)
	m.box(TRIM, Vector3(side * 0.82, 0.915, -0.3), Vector3(side * 0.862, 0.93, front_slope(0.92) - 0.12), 0.003)
	m.box(CREAM, Vector3(side * 0.855, 0.712, -0.35), Vector3(side * 0.866, 0.744, 0.83), 0.003)
	# Handle, and the inside trim with its armrest.
	m.box(TRIM, Vector3(side * 0.855, 0.82, -0.23), Vector3(side * 0.866, 0.87, -0.07), 0.012)
	m.box(Geo.ORANGE, Vector3(side * 0.86, 0.833, -0.215), Vector3(side * 0.874, 0.857, -0.1), 0.008)
	m.box("8d8570", Vector3(side * 0.785, 0.48, -0.31), Vector3(side * 0.803, 0.89, 0.78), 0.008)
	m.box(TRIM, Vector3(side * 0.755, 0.66, -0.15), Vector3(side * 0.79, 0.7, 0.3), 0.012)
	for y: float in [0.55, 0.8]:
		m.box(TRIM, Vector3(side * 0.855, y - 0.035, 0.72), Vector3(side * 0.861, y + 0.035, 0.832), 0.002)
	# Mirror.
	m.box(TRIM, Vector3(side * 0.84, 0.955, 0.66), Vector3(side * 0.9, 0.985, 0.71), 0.008)
	m.box(CREAM, Vector3(side * 0.885, 0.945, 0.64), Vector3(side * 0.975, 1.065, 0.735), 0.04)
	m.box("9fb8bd", Vector3(side * 0.9, 0.965, 0.632), Vector3(side * 0.962, 1.045, 0.645), 0.004)

static func _side(m: M, side: float) -> void:
	var quarter := PackedVector2Array([Vector2(-0.365, 0.24)])
	quarter.append_array(M.arc(Vector2(-WHEEL_Z, 0.31), ARCH, -10.6, 172.4))
	quarter.append_array([Vector2(-1.96, 0.36), Vector2(-1.96, 0.58), Vector2(-2.02, 0.58), Vector2(-2.028, 0.93),
		Vector2(-0.365, 0.925)])
	m.prism(PAINT, quarter, M.X, side * 0.8, side * 0.86, 0.022)
	_arch_trim(m, -WHEEL_Z, side, -9.0, 171.0)
	# Sill, front post, and the roof's posts and rail.
	m.box(TRIM, Vector3(side * 0.74, 0.24, -0.4), Vector3(side * 0.855, 0.42, 0.915), 0.02)
	m.box(PAINT, Vector3(side * 0.8, 0.41, 0.845), Vector3(side * 0.858, 0.92, 0.915), 0.015)
	var inner := side * 0.79
	var outer := side * 0.855
	m.prism(PAINT, _strip(front_slope, 0.9, 1.39, -0.035, 0.035), M.X, inner, outer, 0.012, true)
	m.prism(TRIM, M.rect(Vector2(-0.45, 0.91), Vector2(-0.362, 1.37)), M.X, inner, outer, 0.012, true)
	m.prism(PAINT, PackedVector2Array([Vector2(-1.36, 0.91), Vector2(-2.022, 0.91), Vector2(-1.79, 1.34),
		Vector2(-1.73, 1.39), Vector2(-1.43, 1.39)]), M.X, inner, outer, 0.02, true)
	m.prism(PAINT, M.rect(Vector2(-1.75, 1.355), Vector2(0.47, 1.402), 0.015), M.X, side * 0.77, outer, 0.012, true)
	m.prism(GLASS, PackedVector2Array([Vector2(-1.36, 0.93), Vector2(-0.45, 0.93), Vector2(-0.45, 1.36),
		Vector2(-1.42, 1.36)]), M.X, side * 0.818, side * 0.826, 0.002, true)
	m.box(TRIM, Vector3(side * 0.82, 0.915, -1.37), Vector3(side * 0.862, 0.932, -0.45), 0.003)
	m.box(CREAM, Vector3(side * 0.855, 0.712, -1.99), Vector3(side * 0.866, 0.744, -0.368), 0.003)
	# Tail lamp.
	m.box(TRIM, Vector3(side * 0.735, 0.625, -2.035), Vector3(side * 0.858, 0.9, -1.98), 0.025)
	m.box(RED, Vector3(side * 0.75, 0.7, -2.05), Vector3(side * 0.845, 0.885, -2.02), 0.018)
	m.box(Geo.ORANGE, Vector3(side * 0.75, 0.645, -2.048), Vector3(side * 0.845, 0.69, -2.022), 0.01)
	if side > 0:
		# The charging flap.
		m.disc(TRIM, Vector3(0.857, 0.83, -1.52), M.X, 0.072, 0.012)
		m.disc(CREAM, Vector3(0.862, 0.83, -1.52), M.X, 0.06, 0.012)
		m.box(Geo.ORANGE, Vector3(0.865, 0.805, -1.49), Vector3(0.872, 0.855, -1.475), 0.003)
	m.text("Sol", Vector3(side * 0.868, 0.6, -0.66), 0.075, CREAM, side * 90.0)

static func _roof(m: M) -> void:
	m.prism(CREAM, PackedVector2Array([Vector2(-1.755, 1.4), Vector2(0.446, 1.4), Vector2(0.452, 1.462),
		Vector2(0.39, 1.49), Vector2(0.1, 1.503), Vector2(-1.2, 1.503), Vector2(-1.66, 1.49),
		Vector2(-1.755, 1.462)]), M.X, -0.858, 0.858, 0.045, true)
	for x: float in [-0.45, -0.15, 0.15, 0.45]:
		m.box(CREAM, Vector3(x - 0.02, 1.485, -1.45), Vector3(x + 0.02, 1.512, 0.15), 0.01)

static func _windshield(m: M) -> void:
	m.prism(GLASS, _strip(front_slope, 0.93, 1.385, -0.006, 0.006), M.X, -0.77, 0.77, 0.002, true)
	m.prism(TRIM, _strip(front_slope, 0.915, 0.945, -0.02, 0.02), M.X, -0.785, 0.785, 0.008, true)
	m.prism(TRIM, _strip(front_slope, 1.37, 1.4, -0.02, 0.02), M.X, -0.785, 0.785, 0.008, true)
	for side: int in [-1, 1]:
		m.prism(TRIM, _strip(front_slope, 0.92, 1.39, -0.015, 0.015), M.X, side * 0.755, side * 0.785, 0.006, true)
	# Wipers, resting at the foot of the glass.
	for x: float in [-0.35, 0.3]:
		m.box(TRIM, Vector3(x - 0.24, 0.955, 0.862), Vector3(x + 0.18, 0.972, 0.882), 0.005)

static func _rear_window(m: M) -> void:
	m.prism(GLASS, _strip(rear_slope, 0.98, 1.3, -0.03, -0.02), M.X, -0.54, 0.54, 0.002, true)
	m.prism(TRIM, _strip(rear_slope, 0.965, 0.99, -0.036, -0.012), M.X, -0.555, 0.555, 0.006, true)
	m.prism(TRIM, _strip(rear_slope, 1.29, 1.315, -0.036, -0.012), M.X, -0.555, 0.555, 0.006, true)
	for side: int in [-1, 1]:
		m.prism(TRIM, _strip(rear_slope, 0.975, 1.305, -0.036, -0.012), M.X, side * 0.53, side * 0.555, 0.006, true)

static func _tailgate(m: M) -> void:
	m.prism(PAINT, PackedVector2Array([Vector2(-2.05, 0.57), Vector2(-1.995, 0.57), Vector2(-1.99, 0.93),
		Vector2(-2.052, 0.93)]), M.X, -0.732, 0.732, 0.02)
	m.prism(PAINT, _strip(rear_slope, 0.91, 0.975, -0.022, 0.032), M.X, -0.785, 0.785, 0.012, true)
	m.prism(PAINT, _strip(rear_slope, 1.305, 1.4, -0.022, 0.032), M.X, -0.785, 0.785, 0.015, true)
	for side: int in [-1, 1]:
		m.prism(PAINT, _strip(rear_slope, 0.96, 1.32, -0.022, 0.032), M.X, side * 0.55, side * 0.785, 0.012, true)
		# Hinge leaves under the two bolts.
		m.prism(TRIM, _strip(rear_slope, 1.33, 1.405, -0.028, -0.012), M.X, side * 0.49, side * 0.62, 0.003, true)
	m.box(CREAM, Vector3(-0.24, 0.66, -2.062), Vector3(0.24, 0.79, -2.045), 0.006)
	m.box(TRIM, Vector3(-0.15, 0.835, -2.066), Vector3(0.15, 0.885, -2.048), 0.012)
	m.box(Geo.ORANGE, Vector3(-0.11, 0.85, -2.076), Vector3(0.11, 0.872, -2.06), 0.008)
	m.text("SOL 03", Vector3(0, 0.724, -2.064), 0.07, TRIM, 180.0)

static func _bumper_outline(end: float) -> PackedVector2Array:
	var z := PackedFloat32Array([1.96, 2.03, 2.085, 2.1])
	var outline := PackedVector2Array([Vector2(-0.87, z[0]), Vector2(-0.87, z[1]), Vector2(-0.82, z[2]),
		Vector2(-0.66, z[3]), Vector2(0.66, z[3]), Vector2(0.82, z[2]), Vector2(0.87, z[1]), Vector2(0.87, z[0])])
	for i in outline.size():
		outline[i].y *= end
	return outline

static func _front_bumper(m: M) -> void:
	m.prism(CREAM, _bumper_outline(1.0), M.Y, 0.36, 0.57, 0.045)
	m.prism(TRIM, _bumper_outline(0.995), M.Y, 0.3, 0.375, 0.02)
	m.box(PAINT, Vector3(-0.515, 0.56, 1.962), Vector3(0.515, 0.8, 2.055), 0.04)
	m.box(TRIM, Vector3(-0.36, 0.615, 2.04), Vector3(0.36, 0.7, 2.063), 0.028)
	m.box(Geo.ORANGE, Vector3(-0.3, 0.651, 2.055), Vector3(0.3, 0.666, 2.069), 0.004)
	m.disc(CREAM, Vector3(0, 0.745, 2.056), M.Z, 0.038, 0.012)
	m.disc(Geo.ORANGE, Vector3(0, 0.745, 2.063), M.Z, 0.022, 0.01, 0.003)
	m.box(TRIM, Vector3(-0.24, 0.42, 2.092), Vector3(0.24, 0.5, 2.104), 0.008)
	# Two tabs reach back onto the lamp noses.
	for side: int in [-1, 1]:
		m.box(Geo.STEEL, Vector3(side * 0.47, 0.8, 1.915), Vector3(side * 0.61, 0.81, 2.0), 0.003)

static func _rear_bumper(m: M) -> void:
	m.prism(CREAM, _bumper_outline(-1.0), M.Y, 0.36, 0.555, 0.045)
	m.prism(TRIM, _bumper_outline(-0.995), M.Y, 0.3, 0.375, 0.02)
	for side: int in [-1, 1]:
		m.box(RED, Vector3(side * 0.62, 0.42, -2.106), Vector3(side * 0.76, 0.47, -2.092), 0.006)
	# The sill and floor of the boot come out with it.
	m.box(Geo.STEEL, Vector3(-0.62, 0.362, -1.97), Vector3(0.62, 0.398, -1.522), 0.006)
	for x: float in [-0.35, 0.0, 0.35]:
		m.box(TRIM, Vector3(x - 0.05, 0.397, -1.9), Vector3(x + 0.05, 0.406, -1.57), 0.003)

# Solid boxes. Sloping pieces are a short stair of boxes, narrowed like the drawing.
static func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> AABB:
	var from := Vector3(x0, y0, z0)
	var to := Vector3(x1, y1, z1)
	return AABB(from.min(to), (to - from).abs())

static func _stairs(result: Array[AABB], slope: Callable, y0: float, y1: float, x0: float, x1: float,
		back: float, front: float, steps := 4) -> void:
	for i in steps:
		var low := lerpf(y0, y1, float(i) / steps)
		var high := lerpf(y0, y1, float(i + 1) / steps)
		var middle := (low + high) * 0.5
		var narrow := M.narrowed(middle)
		var z: float = slope.call(middle)
		result.append(_box(x0 * narrow, x1 * narrow, low, high, z + back, z + front))

static func sections(id: String, side: float) -> Array[AABB]:
	var s := side if side != 0.0 else 1.0
	var out: Array[AABB] = []
	match id:
		"hood":
			out = [_box(-0.795, 0.795, 0.855, 0.91, 0.91, 1.45), _box(-0.795, 0.795, 0.838, 0.885, 1.45, 2.04),
				_box(-0.795, 0.795, 0.808, 0.838, 2.008, 2.038)]
		"front_wing":
			out = [_box(s * 0.8, s * 0.86, 0.4, 0.87, 0.925, 0.95), _box(s * 0.8, s * 0.86, 0.69, 0.87, 0.95, 1.69),
				_box(s * 0.8, s * 0.86, 0.4, 0.835, 1.69, 1.955), _box(s * 0.69, s * 0.8, 0.792, 0.81, 0.95, 1.86),
				_box(s * 0.52, s * 0.8, 0.575, 0.8, 1.865, 1.975)]
		"door_left", "door_right":
			s = 1.0 if id == "door_left" else -1.0
			out = [_box(s * 0.8, s * 0.86, 0.43, 0.92, -0.355, 0.835),
				_box(s * 0.775, s * 0.8, 0.93, 1.31, -0.3, front_slope(1.31) - 0.12),
				_box(s * 0.74, s * 0.8, 1.31, 1.36, -0.355, front_slope(1.36) - 0.06),
				_box(s * 0.755, s * 0.82, 0.92, 1.31, -0.355, -0.3),
				_box(s * 0.885, s * 0.975, 0.945, 1.065, 0.64, 0.735)]
			_stairs(out, front_slope, 0.92, 1.36, s * 0.81, s * 0.852, -0.115, -0.065, 6)
		"side_left", "side_right":
			s = 1.0 if id == "side_left" else -1.0
			out = [_box(s * 0.8, s * 0.86, 0.24, 0.92, -0.95, -0.365), _box(s * 0.8, s * 0.86, 0.69, 0.92, -1.7, -0.95),
				_box(s * 0.8, s * 0.86, 0.36, 0.58, -1.96, -1.7), _box(s * 0.8, s * 0.86, 0.58, 0.92, -2.02, -1.7),
				_box(s * 0.74, s * 0.855, 0.24, 0.42, -0.365, 0.915), _box(s * 0.8, s * 0.858, 0.42, 0.92, 0.845, 0.915),
				_box(s * 0.69, s * 0.75, 1.362, 1.4, -1.72, 0.44), _box(s * 0.76, s * 0.8, 0.93, 1.36, -1.36, -0.45)]
			_stairs(out, front_slope, 0.92, 1.36, s * 0.79, s * 0.855, -0.03, 0.03, 6)
			_stairs(out, post_slope, 0.92, 1.36, s * 0.79, s * 0.855, -0.04, 0.045, 3)
			_stairs(out, rear_slope, 0.92, 1.36, s * 0.79, s * 0.855, 0.02, 0.4, 4)
		"roof":
			var narrow := M.narrowed(1.45)
			out = [_box(-0.85 * narrow, 0.85 * narrow, 1.402, 1.5, -1.755, 0.45)]
		"tailgate":
			out = [_box(-0.732, 0.732, 0.57, 0.92, -2.05, -1.995)]
			_stairs(out, rear_slope, 0.92, 0.975, -0.785, 0.785, -0.02, 0.03, 1)
			_stairs(out, rear_slope, 1.305, 1.4, -0.785, 0.785, -0.02, 0.03, 2)
			for edge: int in [-1, 1]:
				_stairs(out, rear_slope, 0.975, 1.305, edge * 0.56, edge * 0.785, -0.02, 0.03, 4)
		"front_bumper":
			out = [_box(-0.87, 0.87, 0.3, 0.57, 1.962, 2.1), _box(-0.515, 0.515, 0.57, 0.8, 1.962, 2.06),
				_box(-0.61, -0.47, 0.8, 0.81, 1.915, 2.0), _box(0.47, 0.61, 0.8, 0.81, 1.915, 2.0)]
		"rear_bumper":
			out = [_box(-0.87, 0.87, 0.3, 0.555, -2.1, -1.962), _box(-0.62, 0.62, 0.362, 0.398, -1.962, -1.522)]
		"windshield":
			_stairs(out, front_slope, 0.93, 1.385, -0.75, 0.75, -0.012, 0.012, 6)
		"rear_window":
			_stairs(out, rear_slope, 0.98, 1.3, -0.54, 0.54, -0.04, -0.022, 4)
	return out

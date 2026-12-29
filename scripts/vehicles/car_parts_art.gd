extends RefCounted

# The five parts worth keeping, each about its own middle. Car axes, +Z to the front.
const M := preload("res://scripts/vehicles/car_mesh.gd")
const PARTS := ["battery_pack", "drive_unit", "charger", "driving_computer", "cooling_fan"]
const METAL := "abb5b3"
const CABLE := "e0771f"
const SCREEN := "7ff0d8"
# The pack drawing lies flat in vehicle axes. Its service face turns towards local +Z.
const BATTERY_SERVICE_BASIS := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
const BATTERY_DOCK := Vector3(0.27, -0.075, 0)

static func draw(m: M, id: String) -> void:
	match id:
		"battery_pack": _battery(m)
		"drive_unit": _drive(m)
		"charger": _charger(m)
		"driving_computer": _computer(m)
		"cooling_fan": _fan(m)

# 1.0 across, 0.15 high, 0.4 deep. A handle on each end, the plug on top.
static func _battery(m: M) -> void:
	m.box(M.CREAM, Vector3(-0.4, -0.072, -0.19), Vector3(0.4, 0.058, 0.19), 0.035)
	for x: float in [-0.21, 0.0]:
		m.box(Geo.ORANGE, Vector3(x - 0.025, -0.05, -0.194), Vector3(x + 0.025, 0.063, 0.194), 0.01)
	for z: float in [-0.11, 0.0, 0.11]:
		m.box(M.PAINT, Vector3(-0.35, 0.052, z - 0.028), Vector3(0.14, 0.069, z + 0.028), 0.006)
	for side: int in [-1, 1]:
		m.box(Geo.STEEL, Vector3(side * 0.39, -0.075, -0.13), Vector3(side * 0.5, -0.035, 0.13), 0.006)
		for z: float in [-0.13, 0.13]:
			m.box(M.TRIM, Vector3(side * 0.39, 0.008, z - 0.018), Vector3(side * 0.445, 0.04, z + 0.018), 0.008)
		m.box(M.TRIM, Vector3(side * 0.42, 0.008, -0.14), Vector3(side * 0.452, 0.04, 0.14), 0.012)
	m.box(M.TRIM, Vector3(0.2, 0.05, -0.065), Vector3(0.34, 0.064, 0.065), 0.008)
	m.box(CABLE, Vector3(0.22, 0.058, -0.045), Vector3(0.32, 0.0735, 0.045), 0.012)
	m.text("SOL CELL", Vector3(-0.1, -0.01, 0.196), 0.045, M.TRIM)
	# A flush two-contact shoe docks onto a connector on the host frame.
	m.box(M.TRIM, BATTERY_DOCK + Vector3(-0.055, 0.0015, -0.042), BATTERY_DOCK + Vector3(0.055, 0.017, 0.042), 0.006)
	for side: int in [-1, 1]:
		var terminal := BATTERY_DOCK + Vector3(side * 0.023, 0, 0)
		m.box("b68a51", terminal + Vector3(-0.010, 0, -0.019), terminal + Vector3(0.010, 0.002, 0.019), 0.001)
	for x: float in [0.24, 0.27, 0.30]:
		m.box(M.TRIM, Vector3(x - 0.004, 0.072, -0.025), Vector3(x + 0.004, 0.075, 0.025), 0.001)

# 0.8 across, 0.35 high, 0.4 deep: casing, fins, four feet and an axle each side.
static func _drive(m: M) -> void:
	m.box(METAL, Vector3(-0.215, -0.165, -0.135), Vector3(0.215, 0.105, 0.135), 0.06)
	for i in 7:
		var x := -0.162 + i * 0.054
		m.box(Geo.STEEL, Vector3(x - 0.009, -0.12, -0.15), Vector3(x + 0.009, 0.165, 0.15), 0.007)
	m.box(METAL, Vector3(-0.19, 0.14, -0.1), Vector3(0.19, 0.175, 0.1), 0.008)
	for side: int in [-1, 1]:
		var s := float(side)
		m.disc(METAL, Vector3(s * 0.225, 0.015, 0), M.X, 0.1, 0.05, 0.012)
		m.disc(Geo.RUBBER, Vector3(s * 0.275, 0.015, 0), M.X, 0.062, 0.06, 0.022)
		m.disc("c9cfd0", Vector3(s * 0.345, 0.015, 0), M.X, 0.038, 0.1, 0.006)
		m.disc(Geo.ORANGE, Vector3(s * 0.386, 0.015, 0), M.X, 0.046, 0.024, 0.004)
		for z: float in [-0.14, 0.14]:
			m.box(METAL, Vector3(s * 0.11, -0.175, z - 0.045), Vector3(s * 0.335, -0.135, z + 0.045), 0.008)
	m.box(CABLE, Vector3(-0.09, -0.09, 0.14), Vector3(0.09, -0.03, 0.17), 0.012)
	m.text("SOL DRIVE", Vector3(0, 0.03, 0.156), 0.04, M.CREAM)

# 0.5 across, 0.1 high, 0.3 deep: ribbed box with its cable coiled on top.
static func _charger(m: M) -> void:
	m.box(M.PAINT, Vector3(-0.19, -0.049, -0.135), Vector3(0.19, 0.016, 0.135), 0.018)
	for i in 7:
		var x := -0.162 + i * 0.027
		m.box(METAL, Vector3(x - 0.006, 0.01, -0.12), Vector3(x + 0.006, 0.032, 0.12), 0.004)
	for side: int in [-1, 1]:
		m.box(Geo.STEEL, Vector3(side * 0.18, -0.05, -0.05), Vector3(side * 0.25, -0.02, 0.05), 0.005)
	var coil := PackedVector2Array()
	for i in 9:
		var turn := Vector2.from_angle(i * TAU / 8) * 0.018
		coil.append(Vector2(0.068 + turn.x, turn.y))
	m.spin(CABLE, coil, Vector3(0.09, 0.03, 0), M.Y, 28)
	m.box(CABLE, Vector3(0.0, 0.016, 0.058), Vector3(0.1, 0.048, 0.092), 0.014)
	m.box(M.TRIM, Vector3(-0.05, 0.014, 0.05), Vector3(0.012, 0.05, 0.1), 0.01)
	m.text("SOL CHARGE", Vector3(0, -0.018, 0.137), 0.032, M.CREAM)

# 0.3 across, 0.2 high, 0.05 deep. The screen faces the driver, to -Z.
static func _computer(m: M) -> void:
	m.box(M.TRIM, Vector3(-0.1, -0.1, -0.018), Vector3(0.1, 0.1, 0.025), 0.012)
	m.box(M.CREAM, Vector3(-0.088, -0.088, -0.022), Vector3(0.088, 0.088, -0.012), 0.006)
	m.disc(Geo.ORANGE, Vector3(0, 0.012, -0.02), M.Z, 0.062, 0.01, 0.003)
	m.disc("14343c", Vector3(0, 0.012, -0.0245), M.Z, 0.054, 0.005, 0.001)
	m.disc(SCREEN, Vector3(0, 0.012, -0.027), M.Z, 0.016, 0.003, 0.001)
	for side: int in [-1, 1]:
		m.box(Geo.STEEL, Vector3(side * 0.095, -0.022, -0.006), Vector3(side * 0.15, 0.022, 0.012), 0.003)
	m.text("SOL PILOT", Vector3(0, -0.067, -0.026), 0.022, M.TRIM, 180.0)

# A 0.5 square, 0.1 deep: a round fan in a frame with an ear at each corner.
static func _fan(m: M) -> void:
	for side: int in [-1, 1]:
		m.box(M.TRIM, Vector3(-0.17, side * 0.202, -0.048), Vector3(0.17, side * 0.25, 0.048), 0.012)
		m.box(M.TRIM, Vector3(side * 0.202, -0.17, -0.048), Vector3(side * 0.25, 0.17, 0.048), 0.012)
		for other: int in [-1, 1]:
			m.box(M.TRIM, Vector3(side * 0.165, other * 0.165, -0.048), Vector3(side * 0.25, other * 0.25, -0.01), 0.008)
	m.spin(M.CREAM, PackedVector2Array([Vector2(0.188, -0.04), Vector2(0.21, -0.04), Vector2(0.214, 0.04),
		Vector2(0.196, 0.048), Vector2(0.188, 0.038), Vector2(0.188, -0.04)]), Vector3.ZERO, M.Z, 36)
	for i in 7:
		var blade := PackedVector2Array()
		for p: Vector2 in [Vector2(0.04, -0.02), Vector2(0.12, -0.055), Vector2(0.178, -0.03), Vector2(0.175, 0.045),
				Vector2(0.11, 0.03), Vector2(0.045, 0.025)]:
			blade.append(p.rotated(i * TAU / 7))
		m.prism(METAL, blade, M.Z, -0.006 + 0.002 * (i % 2), 0.014 + 0.002 * (i % 2), 0.005)
	m.disc(Geo.ORANGE, Vector3(0, 0, 0.018), M.Z, 0.058, 0.05, 0.018)
	for spoke: Vector3 in [Vector3(0.4, 0.022, 0.012), Vector3(0.022, 0.4, 0.012)]:
		m.box(M.TRIM, -spoke * 0.5 + Vector3(0, 0, -0.034), spoke * 0.5 + Vector3(0, 0, -0.034), 0.004)

static func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> AABB:
	var from := Vector3(x0, y0, z0)
	var to := Vector3(x1, y1, z1)
	return AABB(from.min(to), (to - from).abs())

static func sections(id: String) -> Array[AABB]:
	var out: Array[AABB] = []
	match id:
		"battery_pack":
			out = [_box(-0.4, 0.4, -0.075, 0.075, -0.19, 0.19), _box(-0.5, -0.4, -0.075, -0.035, -0.13, 0.13),
				_box(0.4, 0.5, -0.075, -0.035, -0.13, 0.13)]
		"drive_unit":
			out = [_box(-0.215, 0.215, -0.175, 0.175, -0.15, 0.15), _box(-0.4, 0.4, -0.04, 0.07, -0.045, 0.045)]
			for side: int in [-1, 1]:
				for z: float in [-0.14, 0.14]:
					out.append(_box(side * 0.215, side * 0.335, -0.175, -0.135, z - 0.045, z + 0.045))
		"charger":
			out = [_box(-0.19, 0.19, -0.05, 0.05, -0.135, 0.135), _box(-0.25, -0.19, -0.05, -0.02, -0.05, 0.05),
				_box(0.19, 0.25, -0.05, -0.02, -0.05, 0.05)]
		"driving_computer":
			out = [_box(-0.1, 0.1, -0.1, 0.1, -0.025, 0.025), _box(-0.15, -0.1, -0.022, 0.022, -0.006, 0.012),
				_box(0.1, 0.15, -0.022, 0.022, -0.006, 0.012)]
		"cooling_fan":
			out = [_box(-0.17, 0.17, -0.17, 0.17, -0.04, 0.02)]
			for side: int in [-1, 1]:
				out.append(_box(-0.17, 0.17, side * 0.202, side * 0.25, -0.048, 0.048))
				out.append(_box(side * 0.202, side * 0.25, -0.17, 0.17, -0.048, 0.048))
				for other: int in [-1, 1]:
					out.append(_box(side * 0.17, side * 0.25, other * 0.17, other * 0.25, -0.048, -0.01))
	return out

extends RefCounted

# Wheels, the cabin and the frame everything hangs on. Car axes, +Z front and +X left.
const M := preload("res://scripts/vehicles/car_mesh.gd")
const PARTS := ["wheel", "front_seat", "rear_bench", "carpet", "dash_cover", "floor_frame"]
const SEAT := "a8644a"
const PIPING := "e2d9c1"
const CARPET := "56594a"
const DASH := "4a4d47"
const IRON := "45443f"

static func draw(m: M, id: String, side: float) -> void:
	match id:
		"wheel": _wheel(m, side)
		"front_seat": _seat(m, side)
		"rear_bench": _bench(m)
		"carpet": _carpet(m)
		"dash_cover": _dash(m)
		"floor_frame": _frame(m)

# About its own middle, hub cap to the outside.
static func _wheel(m: M, side: float) -> void:
	var tyre := [Vector2(0.2, -0.07), Vector2(0.255, -0.088), Vector2(0.29, -0.082), Vector2(0.308, -0.055),
		Vector2(0.31, 0.0), Vector2(0.308, 0.055), Vector2(0.29, 0.082), Vector2(0.255, 0.088), Vector2(0.2, 0.07)]
	var rim := [Vector2(0.205, -0.072), Vector2(0.2, 0.072), Vector2(0.18, 0.076), Vector2(0.165, 0.056),
		Vector2(0.0, 0.056)]
	for profile: Array in [[Geo.RUBBER, tyre], [M.CREAM, rim]]:
		var points := PackedVector2Array()
		for p: Vector2 in profile[1]:
			points.append(Vector2(p.x, p.y * side))
		if side < 0:
			points.reverse()
		m.spin(profile[0], points, Vector3.ZERO, M.X, 32)
	m.disc(Geo.STEEL, Vector3(side * -0.06, 0, 0), M.X, 0.2, 0.02)
	m.disc(M.PAINT, Vector3(side * 0.066, 0, 0), M.X, 0.043, 0.024, 0.01)
	m.disc(Geo.ORANGE, Vector3(side * 0.079, 0, 0), M.X, 0.018, 0.008, 0.003)
	for i in 4:
		var at := Vector3(0, 0.135, 0).rotated(Vector3.RIGHT, i * TAU / 4)
		m.disc(M.TRIM, at + Vector3(side * 0.056, 0, 0), M.X, 0.026, 0.006, 0.002)

static func _seat(m: M, side: float) -> void:
	var x := side * 0.36
	for rail: float in [-0.21, 0.21]:
		m.box(Geo.STEEL, Vector3(x + rail - 0.032, 0.386, -0.1), Vector3(x + rail + 0.032, 0.4, 0.725), 0.004)
		m.box(M.TRIM, Vector3(x + rail - 0.02, 0.4, -0.08), Vector3(x + rail + 0.02, 0.45, 0.4), 0.008)
	m.box(SEAT, Vector3(x - 0.255, 0.44, -0.1), Vector3(x + 0.255, 0.57, 0.425), 0.05)
	m.prism(SEAT, M.rounded(PackedVector2Array([Vector2(-0.12, 0.52), Vector2(0.01, 0.55), Vector2(-0.08, 1.07),
		Vector2(-0.165, 1.06)]), 0.04), M.X, x - 0.25, x + 0.25, 0.045)
	m.box(SEAT, Vector3(x - 0.14, 1.09, -0.165), Vector3(x + 0.14, 1.19, -0.085), 0.03)
	for post: float in [-0.07, 0.07]:
		m.box(Geo.STEEL, Vector3(x + post - 0.01, 1.04, -0.135), Vector3(x + post + 0.01, 1.1, -0.115), 0.003)
	m.box(PIPING, Vector3(x - 0.2, 0.562, 0.3), Vector3(x + 0.2, 0.576, 0.325), 0.004)

static func _bench(m: M) -> void:
	m.box(SEAT, Vector3(-0.66, 0.4, -0.75), Vector3(0.66, 0.56, -0.31), 0.055)
	m.prism(SEAT, M.rounded(PackedVector2Array([Vector2(-0.86, 0.43), Vector2(-0.73, 0.5), Vector2(-0.77, 1.09),
		Vector2(-0.86, 1.08)]), 0.04), M.X, -0.66, 0.66, 0.05)
	for x: float in [-0.22, 0.22]:
		m.box(PIPING, Vector3(x - 0.008, 0.55, -0.72), Vector3(x + 0.008, 0.565, -0.34), 0.003)

static func _carpet(m: M) -> void:
	m.prism(CARPET, M.rect(Vector2(-0.72, -0.74), Vector2(0.72, 0.855), 0.05), M.Y, 0.38, 0.398, 0.006)
	for x: float in [-0.36, 0.36]:
		m.prism(M.TRIM, M.rect(Vector2(x - 0.13, 0.46), Vector2(x + 0.13, 0.82), 0.04), M.Y, 0.396, 0.404, 0.003)
	m.box(CARPET, Vector3(-0.1, 0.39, -0.3), Vector3(0.1, 0.43, 0.6), 0.02)

static func _dash(m: M) -> void:
	m.prism(DASH, M.rounded(PackedVector2Array([Vector2(0.618, 0.855), Vector2(0.66, 0.925), Vector2(0.858, 0.937),
		Vector2(0.858, 0.905), Vector2(0.68, 0.89), Vector2(0.665, 0.855)]), 0.012), M.X, -0.72, 0.72, 0.012)
	m.box(DASH, Vector3(-0.72, 0.645, 0.62), Vector3(0.72, 0.868, 0.652), 0.014)
	m.box(M.CREAM, Vector3(-0.66, 0.765, 0.606), Vector3(0.66, 0.79, 0.625), 0.006)
	# Legs back to the firewall.
	for side: int in [-1, 1]:
		m.box(DASH, Vector3(side * 0.69, 0.645, 0.64), Vector3(side * 0.72, 0.7, 0.858), 0.006)
	# The driver's dial, glovebox and knobs.
	m.disc(M.CREAM, Vector3(0.36, 0.83, 0.612), M.Z, 0.07, 0.02)
	m.disc(M.TRIM, Vector3(0.36, 0.83, 0.6), M.Z, 0.052, 0.008, 0.002)
	m.box(DASH, Vector3(-0.56, 0.665, 0.607), Vector3(-0.18, 0.75, 0.625), 0.012)
	m.box(Geo.ORANGE, Vector3(-0.41, 0.715, 0.596), Vector3(-0.33, 0.73, 0.61), 0.004)
	for x: float in [-0.08, 0.02, 0.12]:
		m.disc(Geo.ORANGE if x < 0 else M.CREAM, Vector3(x, 0.71, 0.605), M.Z, 0.022, 0.03)
	# Steering wheel.
	var hub := Vector3(0.36, 0.8, 0.5)
	m.spin(M.TRIM, PackedVector2Array([Vector2(0.135, -0.017), Vector2(0.152, -0.007), Vector2(0.152, 0.007),
		Vector2(0.135, 0.017), Vector2(0.12, 0.007), Vector2(0.12, -0.007), Vector2(0.135, -0.017)]), hub, M.Z, 32)
	for spoke: Vector2 in [Vector2(-0.125, 0), Vector2(0.125, 0), Vector2(0, -0.125)]:
		var end := hub + Vector3(spoke.x, spoke.y, 0)
		m.box(M.TRIM, hub.min(end) - Vector3(0.012, 0.012, 0.008), hub.max(end) + Vector3(0.012, 0.012, 0.008), 0.006)
	m.disc(M.CREAM, hub + Vector3(0, 0, -0.012), M.Z, 0.042, 0.02)
	m.box(M.TRIM, Vector3(0.335, 0.775, 0.5), Vector3(0.385, 0.815, 0.625), 0.01)
	m.text("Sol", hub + Vector3(0, 0, -0.025), 0.032, Geo.ORANGE, 180.0)

static func _frame(m: M) -> void:
	# Battery tray: a pan with a rail down each side and a member between packs.
	m.box(IRON, Vector3(-0.72, 0.2, -0.7), Vector3(0.72, 0.22, 0.72), 0.004)
	for side: int in [-1, 1]:
		var s := float(side)
		m.box(Geo.STEEL, Vector3(s * 0.62, 0.22, -0.74), Vector3(s * 0.74, 0.375, 0.86), 0.012)
		# Front rail, hub, strut and hub plate.
		m.box(IRON, Vector3(s * 0.24, 0.26, 0.86), Vector3(s * 0.34, 0.358, 1.58), 0.01)
		# Rear rail.
		m.box(IRON, Vector3(s * 0.3, 0.26, -1.52), Vector3(s * 0.4, 0.358, -0.7), 0.01)
		for z: float in [1.32, -1.32]:
			m.box(IRON, Vector3(s * 0.33, 0.265, z - 0.045), Vector3(s * 0.66, 0.345, z + 0.045), 0.014)
			m.box(Geo.STEEL, Vector3(s * 0.415, 0.33, z - 0.03), Vector3(s * 0.465, 0.52, z + 0.03), 0.014)
			m.disc(Geo.RUBBER, Vector3(s * 0.44, 0.33, z), M.Y, 0.05, 0.09, 0.02)
			m.disc(Geo.STEEL, Vector3(s * 0.668, 0.31, z), M.X, 0.105, 0.024)
		# Parking feet.
		for z: float in [-1.2, 1.2]:
			m.box(Geo.RUBBER, Vector3(s * 0.3, 0.0, z - 0.02), Vector3(s * 0.34, 0.27, z + 0.02), 0.008)
			m.box(Geo.RUBBER, Vector3(s * 0.27, 0.0, z - 0.05), Vector3(s * 0.37, 0.02, z + 0.05), 0.006)
	for z: Vector2 in [Vector2(-0.68, -0.625), Vector2(-0.215, -0.185), Vector2(0.225, 0.255), Vector2(0.665, 0.74)]:
		m.box(Geo.STEEL, Vector3(-0.62, 0.22, z.x), Vector3(0.62, 0.372, z.y), 0.006)
	m.box(IRON, Vector3(-0.62, 0.26, -0.9), Vector3(0.62, 0.34, -0.7), 0.012)
	# Boot floor, and the firewall the dashboard sits on.
	m.box(Geo.STEEL, Vector3(-0.6, 0.356, -1.52), Vector3(0.6, 0.376, -0.9), 0.005)
	m.box(IRON, Vector3(-0.7, 0.22, 0.86), Vector3(0.7, 0.855, 0.9), 0.012)
	for x: float in [-0.45, 0.0, 0.45]:
		m.box(Geo.STEEL, Vector3(x - 0.04, 0.45, 0.855), Vector3(x + 0.04, 0.68, 0.905), 0.008)
	# The radiator support holds the fan.
	m.box(IRON, Vector3(-0.34, 0.262, 1.56), Vector3(0.34, 0.33, 1.615), 0.01)
	for side: int in [-1, 1]:
		m.box(IRON, Vector3(side * 0.17, 0.3, 1.575), Vector3(side * 0.25, 0.78, 1.615), 0.01)
	m.box(IRON, Vector3(-0.25, 0.73, 1.575), Vector3(0.25, 0.78, 1.615), 0.01)
	m.text("SOL", Vector3(0, 0.6, 0.906), 0.08, M.CREAM)

static func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> AABB:
	var from := Vector3(x0, y0, z0)
	var to := Vector3(x1, y1, z1)
	return AABB(from.min(to), (to - from).abs())

static func sections(id: String, side: float) -> Array[AABB]:
	var s := side if side != 0.0 else 1.0
	var out: Array[AABB] = []
	match id:
		"wheel":
			# Behind the face of the rim, so the bolts stand clear.
			var near := s * -0.088
			var far := s * 0.056
			out = [_box(near, far, -0.31, 0.31, -0.2, 0.2), _box(near, far, -0.2, 0.2, -0.31, 0.31)]
		"front_seat":
			var x := s * 0.36
			out = [_box(x - 0.242, x - 0.178, 0.386, 0.4, -0.1, 0.725), _box(x + 0.178, x + 0.242, 0.386, 0.4, -0.1, 0.725),
				_box(x - 0.255, x + 0.255, 0.44, 0.57, -0.1, 0.425), _box(x - 0.25, x + 0.25, 0.57, 1.07, -0.165, -0.02),
				_box(x - 0.14, x + 0.14, 1.09, 1.19, -0.165, -0.085)]
		"rear_bench":
			out = [_box(-0.66, 0.66, 0.4, 0.56, -0.75, -0.31), _box(-0.66, 0.66, 0.43, 1.09, -0.86, -0.75)]
		"carpet":
			out = [_box(-0.72, 0.72, 0.38, 0.399, -0.74, 0.855)]
		"dash_cover":
			out = [_box(-0.72, 0.72, 0.87, 0.937, 0.62, 0.858), _box(-0.72, 0.72, 0.645, 0.868, 0.62, 0.652),
				_box(0.21, 0.51, 0.65, 0.95, 0.483, 0.517)]
		"floor_frame":
			out = [_box(-0.72, 0.72, 0.2, 0.22, -0.7, 0.72), _box(-0.7, 0.7, 0.22, 0.855, 0.86, 0.9),
				_box(-0.6, 0.6, 0.356, 0.376, -1.52, -0.9), _box(-0.62, 0.62, 0.26, 0.34, -0.9, -0.7),
				_box(-0.34, 0.34, 0.262, 0.33, 1.56, 1.615), _box(-0.25, 0.25, 0.73, 0.78, 1.575, 1.615)]
			for z: Vector2 in [Vector2(-0.68, -0.625), Vector2(-0.215, -0.185), Vector2(0.225, 0.255), Vector2(0.665, 0.74)]:
				out.append(_box(-0.62, 0.62, 0.22, 0.372, z.x, z.y))
			for edge: int in [-1, 1]:
				out.append_array([_box(edge * 0.62, edge * 0.74, 0.22, 0.375, -0.74, 0.86),
					_box(edge * 0.24, edge * 0.34, 0.26, 0.358, 0.9, 1.56), _box(edge * 0.3, edge * 0.4, 0.26, 0.358, -1.52, -0.9),
					_box(edge * 0.17, edge * 0.25, 0.33, 0.73, 1.575, 1.615)])
				for z: float in [1.32, -1.32]:
					out.append_array([_box(edge * 0.4, edge * 0.68, 0.265, 0.345, z - 0.045, z + 0.045),
						_box(edge * 0.415, edge * 0.465, 0.345, 0.5, z - 0.03, z + 0.03)])
				for z: float in [-1.2, 1.2]:
					out.append(_box(edge * 0.27, edge * 0.37, 0.0, 0.26, z - 0.05, z + 0.05))
	return out

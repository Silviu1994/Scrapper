extends RefCounted

# The Sol mining truck: a tall cab across the whole width, a short high dump bed with a swept-up tail,
# faded yellow over dark steel. Truck axes, +Z front and +X left. The tyre, rim, guard, motor, cover,
# axle, cylinder and cross member are drawn about their own middle, the rest where they sit.
const M := preload("res://scripts/vehicles/car_mesh.gd")
const DriverSeat := preload("res://scripts/vehicles/driver_seat_art.gd")
const PARTS := ["mine_roof", "mine_door_left", "mine_door_right", "mine_back", "mine_side_left", "mine_side_right",
	"mine_nose", "mine_tailgate", "mine_bed_side", "mine_headboard", "mine_floor", "mine_floor_rear", "mine_guard",
	"mine_tyre", "mine_rim", "mine_windscreen", "mine_seat", "mine_dash", "mine_belly_front", "mine_belly_rear",
	"mine_tray", "mine_cover", "mine_motor", "mine_axle", "mine_cylinder", "mine_cross", "mine_rail_front",
	"mine_rail_rear", "mine_rail_last", "mine_cab_frame"]
const OWN := ["mine_guard", "mine_tyre", "mine_rim", "mine_cover", "mine_motor", "mine_axle", "mine_cylinder",
	"mine_cross"]
const OCHRE := "c9973a"
const SLATE := "474a4a"
const DARK := "3d3f3e"
const STEEL := Geo.STEEL
const EDGE := Geo.EDGE
const RUB := Geo.RUBBER
const TYRE := "rubber:565550"
const TREAD := "rubber:63615a"
const TREAD_RADIUS := 0.65
const LAMP := "f3edd2"
const RED := "a23a2e"
const AMBER := "d5832b"
const RUST := "7d5136"
const PRIMER := "8d8575"
const CLOTH := "56594a"
const GREY := "68716f"
const GLASS := M.GLASS
const SEAT_SCALE := 0.85
const SEAT_Y := 1.095 # Where its drawing stands, on the seat box.

static func draw(m: M, id: String, at: Vector3, space: Node3D) -> void:
	var s := -1.0 if at.x < 0.0 else 1.0
	match id:
		"mine_roof": _roof(m)
		"mine_door_left", "mine_door_right": _door(m, s)
		"mine_back": _back(m)
		"mine_side_left", "mine_side_right": _side(m, s)
		"mine_nose": _nose(m)
		"mine_tailgate": _tailgate(m)
		"mine_bed_side": _bed_side(m, s)
		"mine_headboard": _headboard(m)
		"mine_floor": _floor(m, at.z - 0.825, at.z + 0.825)
		"mine_floor_rear": _tail(m)
		"mine_guard": _guard(m, s)
		"mine_tyre": _tyre(m, s)
		"mine_rim": _rim(m, s)
		"mine_windscreen": _windscreen(m)
		"mine_seat": _seat(m, space, at)
		"mine_dash": _dash(m)
		"mine_belly_front": _belly(m, 0.0, 2.04)
		"mine_belly_rear": _belly(m, -1.74, 0.0)
		"mine_tray": _tray(m)
		"mine_cover": _cover(m)
		"mine_motor": _motor(m)
		"mine_axle": _axle(m)
		"mine_cylinder": _cylinder(m)
		"mine_cross": _cross(m)
		"mine_rail_front": _rail_front(m, s)
		"mine_cab_frame": _draw_frame(m, _cab_frame(-1.0) + _cab_frame(1.0))
		"mine_rail_rear", "mine_rail_last": _rail_rear(m, s)

static func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> AABB:
	var a := Vector3(x0, y0, z0)
	var b := Vector3(x1, y1, z1)
	return AABB(a.min(b), (b - a).abs())

# Rust and primer showing through, on a face across X. The same every time.
# `clear` holds what stays clean, in (z, y): lettering and bolt heads.
static func _worn(m: M, x: float, z0: float, z1: float, y0: float, y1: float, count: int,
		clear: Array[Rect2] = []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = roundi((x + z0 * 7.0 + y0 * 31.0) * 100.0) + 977
	var out := signf(x) * 0.004
	for i in count:
		var z := rng.randf_range(z0 + 0.08, z1 - 0.08)
		var y := y0 + 0.04 + (y1 - y0 - 0.08) * rng.randf() * rng.randf()
		var w := rng.randf_range(0.015, 0.06)
		var h := w * rng.randf_range(0.35, 0.8)
		var color: String = [RUST, PRIMER, RUST][rng.randi() % 3]
		var patch := Rect2(z - w, y - h * 0.6, w * 2.0, h * 1.6)
		if clear.any(func(kept: Rect2) -> bool: return kept.intersects(patch)):
			continue
		m.prism(color, PackedVector2Array([Vector2(z - w, y), Vector2(z - w * 0.3, y + h), Vector2(z + w * 0.6, y + h * 0.6),
			Vector2(z + w, y - h * 0.2), Vector2(z, y - h * 0.6)]), M.X, x, x + out, 0.0)

# ---- Cab ----

static func _roof(m: M) -> void:
	m.box(OCHRE, Vector3(-1.42, 2.18, 1.55), Vector3(1.42, 2.26, 3.36), 0.03)
	for side: int in [-1, 1]:
		m.box(OCHRE, Vector3(side * 1.38, 2.12, 1.55), Vector3(side * 1.42, 2.2, 3.36), 0.012)
	for z: float in [1.55, 3.32]:
		m.box(OCHRE, Vector3(-1.3, 2.12, z), Vector3(1.3, 2.2, z + 0.04), 0.008)
	m.box(SLATE, Vector3(-1.42, 2.17, 3.24), Vector3(1.42, 2.24, 3.44), 0.02)
	for x: float in [-1.34, 0.0, 1.34]:
		m.box(OCHRE, Vector3(x - 0.06, 1.62, 3.2), Vector3(x + 0.06, 2.14, 3.27), 0.012)
	for x: float in [-0.9, 0.9]:
		m.disc(SLATE, Vector3(x, 2.275, 3.0), M.Y, 0.095, 0.035, 0.008)
		m.disc(AMBER, Vector3(x, 2.34, 3.0), M.Y, 0.08, 0.11, 0.035)

static func _roof_sections() -> Array[AABB]:
	var out: Array[AABB] = [_box(-1.42, 1.42, 2.19, 2.26, 1.55, 3.36), _box(-1.42, -1.38, 2.12, 2.19, 1.55, 3.36),
		_box(1.38, 1.42, 2.12, 2.19, 1.55, 3.36)]
	for x: float in [-1.34, 0.0, 1.34]:
		out.append(_box(x - 0.06, x + 0.06, 1.62, 2.12, 3.2, 3.22))
	for x: float in [-0.9, 0.9]:
		out.append(_box(x - 0.09, x + 0.09, 2.26, 2.4, 2.91, 3.09))
	return out

# The door with the handle. It hangs by two bolts through its front post.
static func _door(m: M, s: float) -> void:
	m.box(OCHRE, Vector3(s * 1.36, 1.42, 2.35), Vector3(s * 1.42, 1.62, 3.24), 0.015)
	m.box(OCHRE, Vector3(s * 1.36, 2.09, 2.35), Vector3(s * 1.42, 2.12, 3.24), 0.008)
	for z: Vector2 in [Vector2(2.35, 2.42), Vector2(3.12, 3.24)]:
		m.box(OCHRE, Vector3(s * 1.36, 1.6, z.x), Vector3(s * 1.42, 2.1, z.y), 0.012)
	m.box(GLASS, Vector3(s * 1.385, 1.62, 2.42), Vector3(s * 1.392, 2.09, 3.12), 0.001)
	m.box(DARK, Vector3(s * 1.42, 1.5, 2.45), Vector3(s * 1.45, 1.56, 2.7), 0.01)
	m.disc(EDGE, Vector3(s * 1.45, 1.8, 3.08), M.Y, 0.016, 0.5)
	for y: float in [1.57, 2.03]:
		m.box(EDGE, Vector3(s * 1.42, y - 0.012, 3.08), Vector3(s * 1.45, y + 0.012, 3.1), 0.004)
	_worn(m, s * 1.421, 2.4, 3.1, 1.43, 1.6, 7)

static func _door_sections(s: float) -> Array[AABB]:
	return [_box(s * 1.36, s * 1.42, 1.42, 1.62, 2.35, 3.24), _box(s * 1.36, s * 1.42, 2.09, 2.12, 2.35, 3.24),
		_box(s * 1.36, s * 1.42, 1.62, 2.09, 2.35, 2.42), _box(s * 1.36, s * 1.42, 1.62, 2.09, 3.12, 3.24),
		_box(s * 1.385, s * 1.392, 1.62, 2.09, 2.42, 3.12)]

static func _back(m: M) -> void:
	m.box(OCHRE, Vector3(-1.38, 1.42, 1.655), Vector3(1.38, 1.62, 1.7), 0.012)
	m.box(OCHRE, Vector3(-0.96, 1.02, 1.655), Vector3(0.96, 1.45, 1.69), 0.012)
	m.box(OCHRE, Vector3(-1.38, 1.96, 1.655), Vector3(1.38, 2.12, 1.7), 0.012)
	for x: float in [-1.32, -0.46, 0.46, 1.32]:
		m.box(OCHRE, Vector3(x - 0.06, 1.6, 1.655), Vector3(x + 0.06, 1.98, 1.7), 0.01)
	# The ends lap back over the cab frame's rear posts and are screwed to them.
	for side: int in [-1, 1]:
		m.box(OCHRE, Vector3(side * 1.38, 1.42, 1.55), Vector3(side * 1.42, 2.12, 1.7), 0.012)
	for x: float in [-0.91, 0.91]:
		m.box(GLASS, Vector3(x - 0.4, 1.62, 1.672), Vector3(x + 0.4, 1.96, 1.679), 0.001)
	m.box(OCHRE, Vector3(-0.4, 1.6, 1.655), Vector3(0.4, 1.98, 1.69), 0.008)

static func _back_sections() -> Array[AABB]:
	return [_box(-1.38, 1.38, 1.42, 2.12, 1.655, 1.7), _box(-0.96, 0.96, 1.02, 1.42, 1.655, 1.69),
		_box(-1.42, -1.38, 1.42, 2.12, 1.55, 1.7), _box(1.38, 1.42, 1.42, 2.12, 1.55, 1.7)]

# The cab's rear quarter, with the step ladder that hangs from it behind the front wheel.
static func _side(m: M, s: float) -> void:
	m.box(OCHRE, Vector3(s * 1.36, 1.42, 1.7), Vector3(s * 1.42, 1.62, 2.35), 0.015)
	m.box(OCHRE, Vector3(s * 1.36, 2.02, 1.7), Vector3(s * 1.42, 2.12, 2.35), 0.01)
	for z: Vector2 in [Vector2(1.7, 1.8), Vector2(2.22, 2.35)]:
		m.box(OCHRE, Vector3(s * 1.36, 1.6, z.x), Vector3(s * 1.42, 2.04, z.y), 0.012)
	m.box(GLASS, Vector3(s * 1.385, 1.62, 1.8), Vector3(s * 1.392, 2.02, 2.22), 0.001)
	m.text("Sol", Vector3(s * 1.425, 1.52, 2.03), 0.17, SLATE, s * 90.0)
	_worn(m, s * 1.421, 1.72, 2.34, 1.43, 1.6, 6, [Rect2(1.84, 1.4, 0.38, 0.22), Rect2(1.72, 1.44, 0.12, 0.12),
		Rect2(2.21, 1.44, 0.12, 0.12)])
	for y: float in [0.45, 0.72, 0.99]:
		m.box(STEEL, Vector3(s * 1.36, y - 0.025, 1.2), Vector3(s * 1.5, y + 0.025, 1.52), 0.008)
	for z: float in [1.22, 1.5]:
		m.box(SLATE, Vector3(s * 1.445, 0.42, z - 0.022), Vector3(s * 1.49, 1.46, z + 0.022), 0.008)
	m.box(SLATE, Vector3(s * 1.42, 1.42, 1.48), Vector3(s * 1.48, 1.46, 1.76), 0.006)

static func _side_sections(s: float) -> Array[AABB]:
	var out: Array[AABB] = [_box(s * 1.36, s * 1.42, 1.42, 1.62, 1.7, 2.35), _box(s * 1.36, s * 1.42, 2.02, 2.12, 1.7, 2.35),
		_box(s * 1.36, s * 1.42, 1.62, 2.02, 1.7, 1.8), _box(s * 1.36, s * 1.42, 1.62, 2.02, 2.22, 2.35),
		_box(s * 1.385, s * 1.392, 1.62, 2.02, 1.8, 2.22), _box(s * 1.36, s * 1.5, 0.42, 1.02, 1.2, 1.52),
		_box(s * 1.445, s * 1.49, 1.02, 1.46, 1.2, 1.52)]
	return out

# The face of the truck: grille, lamps and the striped bumper.
static func _nose(m: M) -> void:
	m.box(OCHRE, Vector3(-1.42, 0.98, 3.24), Vector3(1.42, 1.58, 3.32), 0.03)
	m.box(SLATE, Vector3(-0.68, 1.04, 3.3), Vector3(0.68, 1.54, 3.34), 0.012)
	for i in 9:
		var x := -0.6 + i * 0.15
		m.box(EDGE, Vector3(x - 0.022, 1.08, 3.33), Vector3(x + 0.022, 1.5, 3.365), 0.006)
	for side: int in [-1, 1]:
		m.disc(SLATE, Vector3(side * 1.05, 1.3, 3.34), M.Z, 0.16, 0.08, 0.025)
		m.disc(LAMP, Vector3(side * 1.05, 1.3, 3.375), M.Z, 0.11, 0.04, 0.012)
		m.box(AMBER, Vector3(side * 1.26, 1.2, 3.31), Vector3(side * 1.36, 1.34, 3.35), 0.01)
	m.box(SLATE, Vector3(-1.5, 0.68, 3.32), Vector3(1.5, 1.0, 3.496), 0.035)
	for i in 9:
		var x := -1.35 + i * 0.32
		m.prism(OCHRE, PackedVector2Array([Vector2(x, 0.72), Vector2(x + 0.14, 0.72), Vector2(x + 0.28, 0.96),
			Vector2(x + 0.14, 0.96)]), M.Z, 3.49, 3.5, 0.0)

static func _nose_sections() -> Array[AABB]:
	return [_box(-1.42, 1.42, 0.98, 1.58, 3.24, 3.32), _box(-1.5, 1.5, 0.68, 1.0, 3.32, 3.5)]

static func _windscreen(m: M) -> void:
	for side: int in [-1, 1]:
		m.box(GLASS, Vector3(side * 0.07, 1.62, 3.232), Vector3(side * 1.28, 2.12, 3.244), 0.001)
		m.box(DARK, Vector3(side * 0.06, 1.62, 3.225), Vector3(side * 1.28, 1.645, 3.25), 0.004)
		m.box(DARK, Vector3(side * 0.06, 2.095, 3.225), Vector3(side * 1.28, 2.12, 3.25), 0.004)
		m.box(DARK, Vector3(side * 0.3, 1.66, 3.25), Vector3(side * 0.95, 1.678, 3.26), 0.004)

static func _windscreen_sections() -> Array[AABB]:
	return [_box(-1.28, -0.06, 1.62, 2.12, 3.225, 3.25), _box(0.06, 1.28, 1.62, 2.12, 3.225, 3.25)]

# The truck driver's seat, on the seat box. A bracket at its door side is bolted to an upright of the
# box, where the heads are seen over the cab's side wall.
static func _seat(m: M, space: Node3D, at: Vector3) -> void:
	for box: AABB in _seat_bracket(at):
		m.box(STEEL, box.position, box.end, 0.005)
	var seat := Geo.group(space, Vector3(at.x, SEAT_Y, at.z), "Seat")
	seat.scale = Vector3.ONE * SEAT_SCALE
	DriverSeat.draw(seat, false)

static func _seat_bracket(at: Vector3) -> Array[AABB]:
	return [_box(at.x + 0.21, at.x + 0.275, 1.5, 1.515, at.z + 0.05, at.z + 0.29),
		_box(at.x + 0.255, at.x + 0.275, 1.43, 1.5, at.z + 0.05, at.z + 0.29)]

static func _seat_sections(at: Vector3) -> Array[AABB]:
	var out: Array[AABB] = _seat_bracket(at)
	# The cushions.
	for box: AABB in [DriverSeat.SOLID[1], DriverSeat.SOLID[2]]:
		out.append(Transform3D(Basis.from_scale(Vector3.ONE * SEAT_SCALE), Vector3(at.x, SEAT_Y, at.z)) * box)
	return out

# A padded hood over the instruments, on the wall behind the nose compartment.
static func _dash(m: M) -> void:
	m.box(CLOTH, Vector3(-1.3, 1.42, 2.7), Vector3(1.3, 1.67, 2.73), 0.012)
	m.box(CLOTH, Vector3(-1.3, 1.635, 2.7), Vector3(1.3, 1.67, 2.88), 0.012)
	for side: int in [-1, 1]:
		m.box(CLOTH, Vector3(side * 1.26, 1.42, 2.72), Vector3(side * 1.3, 1.65, 2.86), 0.008)
	m.box(DARK, Vector3(-1.3, 1.42, 2.68), Vector3(1.3, 1.45, 2.71), 0.008)
	for x: float in [0.45, 0.72]:
		m.disc(M.CREAM, Vector3(x, 1.54, 2.69), M.Z, 0.085, 0.024)
		m.disc(M.TRIM, Vector3(x, 1.54, 2.676), M.Z, 0.064, 0.008, 0.002)
	for x: float in [-0.14, 0.0, 0.14]:
		m.disc(AMBER, Vector3(x, 1.5, 2.685), M.Z, 0.026, 0.032)
	# Steering wheel on its column.
	var hub := Vector3(0.62, 1.42, 2.52)
	m.spin(M.TRIM, PackedVector2Array([Vector2(0.17, -0.02), Vector2(0.19, -0.008), Vector2(0.19, 0.008),
		Vector2(0.17, 0.02), Vector2(0.152, 0.008), Vector2(0.152, -0.008), Vector2(0.17, -0.02)]), hub, M.Z, 24)
	for spoke: Vector2 in [Vector2(-0.16, 0), Vector2(0.16, 0), Vector2(0, -0.16)]:
		var end := hub + Vector3(spoke.x, spoke.y, 0)
		m.box(M.TRIM, hub.min(end) - Vector3(0.014, 0.014, 0.008), hub.max(end) + Vector3(0.014, 0.014, 0.008), 0.006)
	m.disc(M.CREAM, hub + Vector3(0, 0, -0.014), M.Z, 0.05, 0.022)
	m.box(M.TRIM, Vector3(0.595, 1.395, 2.52), Vector3(0.645, 1.445, 2.7), 0.01)

static func _dash_sections() -> Array[AABB]:
	return [_box(-1.3, 1.3, 1.42, 1.67, 2.7, 2.73), _box(-1.3, 1.3, 1.64, 1.67, 2.73, 2.88)]

# ---- Load bed ----

const BED := [Vector2(-3.5, 1.86), Vector2(-2.7, 1.42), Vector2(1.2, 1.42), Vector2(1.34, 2.3), Vector2(-3.5, 2.16)]

static func _bed_side(m: M, s: float) -> void:
	m.prism(OCHRE, PackedVector2Array(BED), M.X, s * 1.32, s * 1.43, 0.02)
	m.prism(SLATE, PackedVector2Array([Vector2(-3.5, 2.13), Vector2(1.19, 2.27), Vector2(1.19, 2.37), Vector2(-3.5, 2.23)]),
		M.X, s * 1.3, s * 1.49, 0.02)
	for z: float in [-2.6, -1.35, -0.1, 1.0]:
		m.box(SLATE, Vector3(s * 1.42, 1.42, z - 0.08), Vector3(s * 1.49, 2.15 if z < -2.0 else 2.22, z + 0.08), 0.02)
	m.prism(SLATE, PackedVector2Array([Vector2(-3.5, 1.82), Vector2(-2.7, 1.38), Vector2(1.2, 1.38), Vector2(1.2, 1.43),
		Vector2(-2.68, 1.43), Vector2(-3.5, 1.9)]), M.X, s * 1.3, s * 1.47, 0.012)
	# The tailgate is bolted to this flange.
	m.box(SLATE, Vector3(s * 1.24, 1.96, -3.42), Vector3(s * 1.33, 2.12, -3.37), 0.006)
	var clear: Array[Rect2] = [Rect2(-1.08, 1.66, 0.7, 0.34)]
	for z: float in [-2.25, -1.05, -0.55, 0.65]:
		clear.append(Rect2(z - 0.06, 1.43, 0.12, 0.12))
	_worn(m, s * 1.431, -2.5, -1.5, 1.48, 2.1, 10, clear)
	_worn(m, s * 1.431, -1.2, -0.25, 1.48, 2.1, 9, clear)
	_worn(m, s * 1.431, 0.05, 0.85, 1.48, 2.1, 9, clear)
	m.text("Sol", Vector3(s * 1.445, 1.82, -0.73), 0.32, SLATE, s * 90.0)

static func _bed_side_sections(s: float) -> Array[AABB]:
	var out: Array[AABB] = [_box(s * 1.32, s * 1.43, 1.42, 2.16, -2.7, 1.3), _box(s * 1.32, s * 1.43, 1.86, 2.16, -3.5, -2.7),
		_box(s * 1.32, s * 1.43, 1.64, 1.86, -3.1, -2.7), _box(s * 1.32, s * 1.49, 2.16, 2.36, -3.5, 1.19),
		_box(s * 1.24, s * 1.32, 1.96, 2.12, -3.42, -3.37)]
	return out

static func _tailgate(m: M) -> void:
	m.box(OCHRE, Vector3(-1.32, 1.86, -3.5), Vector3(1.32, 2.2, -3.42), 0.02)
	m.box(SLATE, Vector3(-1.32, 2.15, -3.5), Vector3(1.32, 2.22, -3.4), 0.015)
	for x: float in [-0.55, 0.55]:
		m.box(SLATE, Vector3(x - 0.05, 1.9, -3.515), Vector3(x + 0.05, 2.14, -3.49), 0.006)

static func _tailgate_sections() -> Array[AABB]:
	return [_box(-1.32, 1.32, 1.86, 2.22, -3.5, -3.42)]

# The bed's front wall, with the shield that reaches out over the cab roof.
static func _headboard(m: M) -> void:
	m.box(OCHRE, Vector3(-1.32, 1.5, 1.28), Vector3(1.32, 2.34, 1.34), 0.02)
	for side: int in [-1, 1]:
		m.box(OCHRE, Vector3(side * 1.28, 1.5, 1.2), Vector3(side * 1.32, 2.34, 1.29), 0.012)
	m.box(OCHRE, Vector3(-1.21, 1.78, 1.2), Vector3(1.21, 2.34, 1.29), 0.02)
	for x: float in [-0.66, 0.0, 0.66]:
		m.box(SLATE, Vector3(x - 0.05, 1.54, 1.19), Vector3(x + 0.05, 2.26, 1.22), 0.008)
	m.prism(SLATE, PackedVector2Array([Vector2(1.2, 2.3), Vector2(2.35, 2.33), Vector2(2.35, 2.4), Vector2(1.2, 2.4)]),
		M.X, -1.45, 1.45, 0.02)

static func _headboard_sections() -> Array[AABB]:
	return [_box(-1.32, 1.32, 1.5, 2.3, 1.28, 1.34), _box(-1.32, -1.28, 1.5, 2.3, 1.2, 1.28),
		_box(1.28, 1.32, 1.5, 2.3, 1.2, 1.28), _box(-1.21, 1.21, 1.78, 2.3, 1.2, 1.28),
		_box(-1.45, 1.45, 2.3, 2.4, 1.2, 2.35)]

# A plate of the bed floor, with its own lengths of the two sills that sit on the chassis rails.
static func _floor(m: M, z0: float, z1: float) -> void:
	m.box(SLATE, Vector3(-1.32, 1.42, z0 + 0.004), Vector3(1.32, 1.5, z1 - 0.004), 0.012)
	for x: float in [-0.9, -0.3, 0.3, 0.9]:
		m.box(PRIMER, Vector3(x - 0.04, 1.498, z0 + 0.05), Vector3(x + 0.04, 1.51, z1 - 0.05), 0.004)
	for side: int in [-1, 1]:
		m.box(DARK, Vector3(side * 0.5, 0.98, z0 + 0.03), Vector3(side * 0.66, 1.42, z1 - 0.03), 0.02)
		if z1 > 1.0:
			m.box(SLATE, Vector3(side * 1.2, 1.49, z1 - 0.004), Vector3(side * 1.28, 1.72, z1 + 0.076), 0.008)

static func _floor_sections(z0: float, z1: float) -> Array[AABB]:
	var out: Array[AABB] = [_box(-1.32, 1.32, 1.42, 1.5, z0, z1), _box(-0.66, -0.5, 0.98, 1.42, z0 + 0.03, z1 - 0.03),
		_box(0.5, 0.66, 0.98, 1.42, z0 + 0.03, z1 - 0.03)]
	if z1 > 1.0:
		for side: int in [-1, 1]:
			out.append(_box(side * 1.2, side * 1.28, 1.5, 1.72, z1, z1 + 0.076))
	return out

# The tail plate sweeps up behind the rear wheels.
static func _tail(m: M) -> void:
	m.prism(SLATE, PackedVector2Array([Vector2(-3.5, 1.78), Vector2(-2.7, 1.42), Vector2(-2.104, 1.42), Vector2(-2.104, 1.5),
		Vector2(-2.68, 1.5), Vector2(-3.5, 1.87)]), M.X, -1.32, 1.32, 0.012)
	for side: int in [-1, 1]:
		m.box(DARK, Vector3(side * 0.5, 0.98, -2.7), Vector3(side * 0.66, 1.42, -2.13), 0.02)

static func _tail_sections() -> Array[AABB]:
	return [_box(-1.32, 1.32, 1.42, 1.5, -2.7, -2.1), _box(-1.32, 1.32, 1.5, 1.72, -3.1, -2.7),
		_box(-1.32, 1.32, 1.72, 1.86, -3.5, -3.1), _box(-0.66, -0.5, 0.98, 1.42, -2.7, -2.13),
		_box(0.5, 0.66, 0.98, 1.42, -2.7, -2.13)]

# ---- Wheels ----

# About the wheel's middle: the arch over it and the two legs it is bolted by.
static func _guard(m: M, s: float) -> void:
	# The wheel's middle is 0.56 below the guard's.
	m.prism(SLATE, PackedVector2Array([Vector2(-0.8, -0.19), Vector2(-0.72, 0.19), Vector2(0.72, 0.19),
		Vector2(0.8, -0.19), Vector2(0.68, -0.19), Vector2(0.62, 0.11), Vector2(-0.62, 0.11), Vector2(-0.68, -0.19)]),
		M.X, -0.25, 0.25, 0.012)
	m.box(OCHRE, Vector3(s * 0.246, 0.11, -0.6), Vector3(s * 0.254, 0.17, 0.6), 0.002)

static func _guard_sections() -> Array[AABB]:
	return [_box(-0.25, 0.25, 0.11, 0.19, -0.72, 0.72), _box(-0.25, 0.25, -0.19, 0.11, -0.79, -0.67),
		_box(-0.25, 0.25, -0.19, 0.11, 0.67, 0.79)]

static func _tyre(m: M, s: float) -> void:
	m.spin(TYRE, PackedVector2Array([Vector2(0.36, -0.2), Vector2(0.56, -0.225), Vector2(0.599, -0.19), Vector2(0.619, -0.1),
		Vector2(0.619, 0.1), Vector2(0.599, 0.19), Vector2(0.56, 0.225), Vector2(0.36, 0.2)]), Vector3.ZERO, M.X)
	for i in 18:
		var a := TAU * i / 18.0
		var p := Vector2(sin(a), cos(a))
		var t := Vector2(p.y, -p.x) * 0.043
		var lug := PackedVector2Array([p * 0.59 - t, p * 0.59 + t, p * TREAD_RADIUS + t * 0.83, p * TREAD_RADIUS - t * 0.83])
		m.prism(TREAD, lug, M.X, -0.207, -0.018, 0.008)
		var offset := 0.078 if i % 2 == 0 else -0.078
		var staggered := PackedVector2Array()
		for point: Vector2 in lug:
			staggered.append(point.rotated(offset))
		m.prism(TREAD, staggered, M.X, 0.018, 0.207, 0.008)
	# The locking ring that holds the tyre on its rim.
	var ring := PackedVector2Array([Vector2(0.29, 0.19), Vector2(0.29, 0.215), Vector2(0.46, 0.215), Vector2(0.47, 0.19)])
	for i in ring.size():
		ring[i].y *= s
	if s < 0.0:
		ring.reverse()
	m.spin(SLATE, ring, Vector3.ZERO, M.X)

static func _tyre_sections(s: float) -> Array[AABB]:
	var out: Array[AABB] = _ring(s * 0.19, s * 0.215, 0.2, 0.37)
	out.append_array([_box(-0.215, 0.215, 0.36, 0.65, -0.36, 0.36), _box(-0.215, 0.215, -0.65, -0.36, -0.36, 0.36),
		_box(-0.215, 0.215, -0.5, 0.5, 0.36, 0.65), _box(-0.215, 0.215, -0.5, 0.5, -0.65, -0.36)])
	return out

# A square ring about the axle, from x0 to x1.
static func _ring(x0: float, x1: float, inner: float, outer: float) -> Array[AABB]:
	return [_box(x0, x1, inner, outer, -outer, outer), _box(x0, x1, -outer, -inner, -outer, outer),
		_box(x0, x1, -inner, inner, inner, outer), _box(x0, x1, -inner, inner, -outer, -inner)]

static func _rim(m: M, s: float) -> void:
	for o: float in [-1.0, 1.0]:
		var dish := PackedVector2Array([Vector2(0.36, o * 0.2), Vector2(0.33, o * 0.205), Vector2(0.3, o * 0.14), Vector2(0, o * 0.15)])
		if o < 0:
			dish.reverse()
		m.spin(SLATE, dish, Vector3.ZERO, M.X)
	m.disc(STEEL, Vector3.ZERO, M.X, 0.34, 0.26, 0.02)
	m.disc(OCHRE, Vector3(s * 0.17, 0, 0), M.X, 0.11, 0.09, 0.03)

static func _rim_sections(s: float) -> Array[AABB]:
	# The outer flange the tyre's ring is bolted into, and the dish the hub bolts sit in.
	var out: Array[AABB] = _ring(s * 0.135, s * 0.19, 0.2, 0.27)
	out.append_array([_box(-0.135, 0.135, -0.24, 0.24, -0.24, 0.24), _box(-0.13, 0.13, 0.24, 0.34, -0.2, 0.2),
		_box(-0.13, 0.13, -0.34, -0.24, -0.2, 0.2), _box(-0.13, 0.13, -0.2, 0.2, 0.24, 0.34),
		_box(-0.13, 0.13, -0.2, 0.2, -0.34, -0.24)])
	return out

# ---- Under the belly ----

# A shallow pan between the rails: its lips reach up and close the sides.
static func _belly(m: M, z0: float, z1: float) -> void:
	m.box(PRIMER, Vector3(-0.5, 0.6, z0 + 0.004), Vector3(0.5, 0.64, z1 - 0.004), 0.012)
	for side: int in [-1, 1]:
		m.box(PRIMER, Vector3(side * 0.475, 0.63, z0 + 0.004), Vector3(side * 0.5, 0.72, z1 - 0.004), 0.004)
	for x: float in [-0.2, 0.2]:
		m.box(SLATE, Vector3(x - 0.03, 0.597, z0 + 0.12), Vector3(x + 0.03, 0.605, z1 - 0.12), 0.002)

static func _belly_sections(z0: float, z1: float) -> Array[AABB]:
	return [_box(-0.5, 0.5, 0.6, 0.64, z0, z1), _box(-0.5, -0.475, 0.64, 0.72, z0, z1),
		_box(0.475, 0.5, 0.64, 0.72, z0, z1)]

# An open frame the packs lie in: their ends rest over the tabs they are bolted through.
static func _tray(m: M) -> void:
	for side: int in [-1, 1]:
		m.box(STEEL, Vector3(side * 0.515, 0.64, -0.9), Vector3(side * 0.6, 0.72, 0.9), 0.012)
		for z: float in [-0.66, -0.22, 0.22, 0.66]:
			m.box(STEEL, Vector3(side * 0.43, 0.68, z - 0.035), Vector3(side * 0.52, 0.7, z + 0.035), 0.004)
	for z: float in [-0.87, 0.87]:
		m.box(STEEL, Vector3(-0.47, 0.64, z - 0.03), Vector3(0.47, 0.7, z + 0.03), 0.008)
		for side: int in [-1, 1]:
			m.box(STEEL, Vector3(side * 0.47, 0.64, z - 0.03), Vector3(side * 0.6, 0.66, z + 0.03), 0.004)
	for x: float in [-0.3, 0.0, 0.3]:
		m.box(DARK, Vector3(x - 0.03, 0.665, -0.85), Vector3(x + 0.03, 0.7, 0.85), 0.006)

static func _tray_sections() -> Array[AABB]:
	var out: Array[AABB] = [_box(-0.6, -0.515, 0.64, 0.72, -0.9, 0.9), _box(0.515, 0.6, 0.64, 0.72, -0.9, 0.9),
		_box(-0.47, 0.47, 0.64, 0.7, -0.9, -0.84), _box(-0.47, 0.47, 0.64, 0.7, 0.84, 0.9)]
	for side: int in [-1, 1]:
		for z: float in [-0.66, -0.22, 0.22, 0.66]:
			out.append(_box(side * 0.43, side * 0.52, 0.68, 0.7, z - 0.035, z + 0.035))
	for x: float in [-0.3, 0.0, 0.3]:
		out.append(_box(x - 0.03, x + 0.03, 0.665, 0.7, -0.84, 0.84))
	return out

# About the motor's height on the axle: an open trough with cooling ribs underneath.
static func _cover(m: M) -> void:
	m.box(GREY, Vector3(-0.4, -0.14, -0.28), Vector3(0.4, -0.11, 0.28), 0.012)
	for side: int in [-1, 1]:
		m.box(GREY, Vector3(side * 0.37, -0.12, -0.28), Vector3(side * 0.4, 0.02, 0.28), 0.01)
		m.box(GREY, Vector3(-0.4, -0.12, side * 0.26), Vector3(0.4, 0.14, side * 0.28), 0.008)
	for i in 4:
		var x := -0.18 + i * 0.12
		m.box(DARK, Vector3(x - 0.02, -0.15, -0.11), Vector3(x + 0.02, -0.135, 0.11), 0.004)

static func _cover_sections() -> Array[AABB]:
	return [_box(-0.4, 0.4, -0.14, -0.11, -0.28, 0.28), _box(-0.4, -0.37, -0.11, 0.02, -0.26, 0.26),
		_box(0.37, 0.4, -0.11, 0.02, -0.26, 0.26), _box(-0.4, 0.4, -0.11, 0.14, -0.28, -0.26),
		_box(-0.4, 0.4, -0.11, 0.14, 0.26, 0.28)]

# The motor's core, bored through for the axle.
static func _motor(m: M) -> void:
	var metal := "abb5b3"
	m.box(metal, Vector3(-0.35, -0.25, -0.25), Vector3(0.35, -0.13, 0.25), 0.04)
	m.box(metal, Vector3(-0.35, 0.04, -0.25), Vector3(0.35, 0.25, 0.25), 0.07)
	for side: int in [-1, 1]:
		m.box(metal, Vector3(-0.35, -0.14, side * 0.1), Vector3(0.35, 0.05, side * 0.25), 0.02)
		m.spin(AMBER, PackedVector2Array([Vector2(0.075, -0.02), Vector2(0.12, -0.012), Vector2(0.12, 0.012), Vector2(0.075, 0.02)]),
			Vector3(side * 0.35, -0.05, 0), M.X, 20)
	for i in 6:
		var x := -0.25 + i * 0.1
		m.box(STEEL, Vector3(x - 0.012, 0.16, -0.262), Vector3(x + 0.012, 0.252, 0.262), 0.006)
	m.box(M.TRIM, Vector3(-0.1, 0.23, -0.07), Vector3(0.1, 0.27, 0.07), 0.012)
	m.box("e0771f", Vector3(-0.06, 0.26, -0.04), Vector3(0.06, 0.28, 0.04), 0.008)
	m.text("SOL TRACTION", Vector3(0, 0.1, 0.253), 0.05, M.TRIM)

static func _motor_sections() -> Array[AABB]:
	return [_box(-0.35, 0.35, -0.25, -0.13, -0.25, 0.25), _box(-0.35, 0.35, 0.04, 0.25, -0.25, 0.25),
		_box(-0.35, 0.35, -0.13, 0.04, -0.25, -0.1), _box(-0.35, 0.35, -0.13, 0.04, 0.1, 0.25)]

# A tube between the two rims, with the saddles that hold it up under the rails.
static func _axle(m: M) -> void:
	m.disc(STEEL, Vector3.ZERO, M.X, 0.05, 2.28, 0.012)
	for side: int in [-1, 1]:
		m.box(SLATE, Vector3(side * 0.52, -0.07, -0.08), Vector3(side * 0.66, 0.07, 0.08), 0.015)
		m.disc(DARK, Vector3(side * 1.07, 0, 0), M.X, 0.12, 0.14, 0.02)
		# The hub the rim is bolted to.
		m.disc(STEEL, Vector3(side * 1.12, 0, 0), M.X, 0.25, 0.04, 0.008)

static func _axle_sections() -> Array[AABB]:
	return [_box(-1.14, -0.66, -0.05, 0.05, -0.05, 0.05), _box(0.66, 1.14, -0.05, 0.05, -0.05, 0.05),
		_box(-0.66, -0.52, -0.07, 0.07, -0.08, 0.08), _box(0.52, 0.66, -0.07, 0.07, -0.08, 0.08),
		_box(-0.52, 0.52, -0.05, 0.05, -0.05, 0.05), _box(-1.14, -1.1, -0.23, 0.23, -0.23, 0.23),
		_box(1.1, 1.14, -0.23, 0.23, -0.23, 0.23)]

# The ram that tips the bed, about its middle: barrel below, bright rod above.
static func _cylinder(m: M) -> void:
	m.disc(STEEL, Vector3(0, -0.07, 0), M.Y, 0.085, 0.49, 0.015)
	m.disc("c8cbc2", Vector3(0, 0.25, 0), M.Y, 0.05, 0.18)
	m.disc(DARK, Vector3(0, 0.335, 0), M.Z, 0.05, 0.12, 0.012)
	m.disc(DARK, Vector3(0, -0.34, 0), M.Z, 0.045, 0.12, 0.012)

static func _cylinder_sections() -> Array[AABB]:
	return [_box(-0.085, 0.085, -0.315, 0.175, -0.085, 0.085), _box(-0.05, 0.05, 0.175, 0.36, -0.06, 0.06)]

static func _cross(m: M) -> void:
	m.box(STEEL, Vector3(-0.496, -0.09, -0.09), Vector3(0.496, 0.09, 0.09), 0.02)
	for side: int in [-1, 1]:
		m.box(SLATE, Vector3(side * 0.34, 0.075, -0.095), Vector3(side * 0.498, 0.092, 0.095), 0.004)

static func _cross_sections() -> Array[AABB]:
	return [_box(-0.5, 0.5, -0.09, 0.09, -0.09, 0.09)]

# Every bracket, post and tab, drawn and solid alike: [colour, box].
# One side of the cab's own frame, which stands on the rail and is bolted to its two outriggers.
static func _cab_frame(s: float) -> Array:
	var out := [
		# The floor, the wheel well, the nose compartment with its walls, the A post.
		[SLATE, _box(0.0, s * 1.0, 0.98, 1.02, 1.55, 3.24)], [SLATE, _box(s * 1.0, s * 1.36, 1.4, 1.42, 1.55, 3.238)],
		[DARK, _box(s * 0.97, s * 1.0, 1.02, 1.41, 1.59, 3.2)], [DARK, _box(0.0, s * 1.0, 1.02, 1.42, 2.86, 2.9)],
		[DARK, _box(0.0, s * 1.34, 1.42, 1.6, 2.86, 2.9)], [SLATE, _box(0.0, s * 1.36, 1.58, 1.62, 2.88, 3.24)],
		[OCHRE, _box(s * 1.31, s * 1.358, 1.42, 2.12, 3.15, 3.238)],
		# The cab frame: a header in front and behind, a rail along the top, the rear and side posts.
		[OCHRE, _box(0.0, s * 1.31, 2.07, 2.12, 3.17, 3.224)], [OCHRE, _box(s * 1.31, s * 1.38, 2.12, 2.19, 1.57, 3.238)],
		[OCHRE, _box(s * 1.31, s * 1.38, 1.42, 2.12, 1.57, 1.655)], [OCHRE, _box(0.0, s * 1.31, 2.07, 2.12, 1.57, 1.63)],
		[OCHRE, _box(s * 1.31, s * 1.358, 1.42, 2.12, 1.74, 1.82)], [OCHRE, _box(s * 1.31, s * 1.358, 1.42, 2.12, 2.23, 2.31)],
		# Behind the lower bolts of the nose, and the brackets of the dashboard cover.
		[STEEL, _box(s * 0.76, s * 0.84, 1.02, 1.12, 3.19, 3.238)], [STEEL, _box(s * 0.96, s * 1.04, 1.47, 1.53, 2.73, 2.86)]]
	# The seat box under the driver.
	if s > 0.0:
		out.append([DARK, _box(0.42, 0.82, 1.02, 1.41, 2.0, 2.44)])
		out.append([STEEL, _box(0.845, 0.875, 1.02, 1.5, 2.2, 2.44)])
	# The radiator frame the cooling fan is screwed to.
	if s < 0.0:
		for x: float in [-0.66, -0.24]:
			out.append([STEEL, _box(x - 0.025, x + 0.025, 1.02, 1.52, 3.046, 3.092)])
	# The ears that hang from the floor's edge, where they are seen from standing.
	for z: float in [1.66, 3.14]:
		out.append([SLATE, _box(s * 0.98, s * 1.0, 0.86, 1.0, z - 0.07, z + 0.07)])
	return out

static func _cab_sections() -> Array[AABB]:
	var out: Array[AABB] = []
	for piece: Array in _cab_frame(-1.0) + _cab_frame(1.0):
		out.append(piece[1])
	return out

static func _front_frame(s: float) -> Array:
	# The beam the front motor hangs from.
	var out := [[STEEL, _box(0.0, s * 0.52, 0.95, 0.98, 2.13, 2.57)]]
	# The outriggers the cab is bolted to.
	for z: float in [1.66, 3.14]:
		out.append([STEEL, _box(s * 0.66, s * 0.98, 0.86, 0.98, z - 0.05, z + 0.05)])
	_hangers(out, s, [0.12, 1.92], [0.95], [0.975])
	# The spring hanger behind the axle. It also hides the axle's bolts from someone beside the truck.
	out.append([STEEL, _box(s * 0.47, s * 0.71, 0.5, 0.72, 2.03, 2.07)])
	# The splice the rear half is bolted to.
	out.append([STEEL, _box(s * 0.48, s * 0.5, 0.74, 0.96, -0.36, 0.0)])
	return out

static func _rear_frame(s: float) -> Array:
	var out := [
		# The motor beam, the rams' bar, the pump's hanger.
		[STEEL, _box(0.0, s * 0.52, 0.95, 0.98, -2.27, -1.83)], [STEEL, _box(0.0, s * 0.52, 0.865, 0.9, -1.62, -1.48)],
		[STEEL, _box(0.0, s * 0.52, 0.71, 0.74, -1.31, -1.19)],
		# The lamps and their bar.
		[SLATE, _box(s * 0.68, s * 1.15, 0.9, 1.0, -3.32, -3.22)], [SLATE, _box(s * 0.75, s * 1.2, 0.96, 1.22, -3.34, -3.24)]]
	# The spring hanger behind the axle. It also hides the axle's bolts from someone crouching behind.
	out.append([STEEL, _box(s * 0.47, s * 0.71, 0.5, 0.72, -2.2, -2.16)])
	# Its twin before the axle does the same for someone beside the truck.
	out.append([STEEL, _box(s * 0.47, s * 0.71, 0.5, 0.72, -1.9, -1.86)])
	# The outriggers the rear wheel guard is bolted to.
	for z: float in [-2.775, -1.325]:
		out.append([STEEL, _box(s * 0.66, s * 1.0, 0.98, 1.14, z - 0.05, z + 0.05)])
	_hangers(out, s, [-0.12, -1.62], [-0.95, -3.25], [-0.225, -0.675, -1.875, -2.2, -2.6])
	out.append([STEEL, _box(s * 0.48, s * 0.5, 0.74, 0.96, 0.0, 0.36)])
	return out

# What the belly pans, the cross members and the sills of the bed floor are bolted to.
static func _hangers(out: Array, s: float, belly: Array, cross: Array, sills: Array) -> void:
	for z: float in belly:
		out.append([STEEL, _box(s * 0.455, s * 0.52, 0.7, 0.72, z - 0.035, z + 0.035)])
		out.append([STEEL, _box(s * 0.455, s * 0.475, 0.64, 0.72, z - 0.035, z + 0.035)])
		out.append([STEEL, _box(s * 0.4, s * 0.46, 0.64, 0.66, z - 0.035, z + 0.035)])
	for z: float in cross:
		out.append([STEEL, _box(s * 0.38, s * 0.5, 0.73, 0.76, z - 0.08, z + 0.08)])
	for z: float in sills:
		out.append([STEEL, _box(s * 0.47, s * 0.5, 0.96, 1.12, z - 0.04, z + 0.04)])

static func _draw_frame(m: M, frame: Array) -> void:
	for piece: Array in frame:
		var box: AABB = piece[1]
		m.box(piece[0], box.position, box.end, 0.008)

static func _frame_sections(beam: AABB, frame: Array) -> Array[AABB]:
	var out: Array[AABB] = [beam]
	for piece: Array in frame:
		out.append(piece[1])
	return out

# A front half of a rail, with its half of the motor beam.
static func _rail_front(m: M, s: float) -> void:
	_beam(m, s, 0.004, 3.25)
	_draw_frame(m, _front_frame(s))

static func _rail_front_sections(s: float) -> Array[AABB]:
	return _frame_sections(_box(s * 0.5, s * 0.68, 0.72, 0.98, 0.0, 3.25), _front_frame(s))

# A rear half, with its halves of the motor beam, the pump's hanger, the rams' bar and the lamps.
static func _rail_rear(m: M, s: float) -> void:
	_beam(m, s, -3.35, -0.004)
	_draw_frame(m, _rear_frame(s))
	m.box(RED, Vector3(s * 0.82, 1.03, -3.37), Vector3(s * 1.13, 1.17, -3.33), 0.012)

static func _rail_rear_sections(s: float) -> Array[AABB]:
	return _frame_sections(_box(s * 0.5, s * 0.68, 0.72, 0.98, -3.35, 0.0), _rear_frame(s))

static func _beam(m: M, s: float, z0: float, z1: float) -> void:
	m.box(DARK, Vector3(s * 0.5, 0.72, z0), Vector3(s * 0.68, 0.98, z1), 0.02)
	for i in 10:
		var z := lerpf(z0 + 0.12, z1 - 0.12, i / 9.0)
		# The splice bolts have the joint to themselves.
		if absf(z) > 0.4:
			m.disc(EDGE, Vector3(s * 0.682, 0.93, z), M.X, 0.02, 0.016)

static func sections(id: String, at: Vector3) -> Array[AABB]:
	var s := -1.0 if at.x < 0.0 else 1.0
	match id:
		"mine_roof": return _roof_sections()
		"mine_door_left", "mine_door_right": return _door_sections(s)
		"mine_back": return _back_sections()
		"mine_side_left", "mine_side_right": return _side_sections(s)
		"mine_nose": return _nose_sections()
		"mine_tailgate": return _tailgate_sections()
		"mine_bed_side": return _bed_side_sections(s)
		"mine_headboard": return _headboard_sections()
		"mine_floor": return _floor_sections(at.z - 0.825, at.z + 0.825)
		"mine_floor_rear": return _tail_sections()
		"mine_guard": return _guard_sections()
		"mine_tyre": return _tyre_sections(s)
		"mine_rim": return _rim_sections(s)
		"mine_windscreen": return _windscreen_sections()
		"mine_seat": return _seat_sections(at)
		"mine_dash": return _dash_sections()
		"mine_belly_front": return _belly_sections(0.0, 2.04)
		"mine_belly_rear": return _belly_sections(-1.74, 0.0)
		"mine_tray": return _tray_sections()
		"mine_cover": return _cover_sections()
		"mine_motor": return _motor_sections()
		"mine_axle": return _axle_sections()
		"mine_cylinder": return _cylinder_sections()
		"mine_cross": return _cross_sections()
		"mine_rail_front": return _rail_front_sections(s)
		"mine_cab_frame": return _cab_sections()
	return _rail_rear_sections(s)

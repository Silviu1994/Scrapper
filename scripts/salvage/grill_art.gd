extends RefCounted

# A kettle grill: a domed lid and a round bowl on a three-legged Sol stand.
# Everything is measured in the grill's own space, floor at zero and front at +Z.
# Each part then moves that into its local pose, which matches grill.tres.
const HomeArt := preload("res://scripts/salvage/home_furniture_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const ENAMEL := "3b3835"
const RUST := "744a32"
const SOOT := "1f1e1d"
const WIRE := "8d8a82"

const RADIUS := 0.29
const RIM := 0.75
# The stand's ring and its four tabs, at the height of the bowl bolts.
const RING := 0.283
const RING_HEIGHT := 0.645
const TAB_X := 0.12
const TAB_FACE := 0.266
# Where the back leg and the two front legs meet the ring and the floor.
const LEG_ANGLES := [270.0, 30.0, 150.0]
const FOOT := 0.3
const BRACE_HEIGHT := 0.2

static func pose(key: String) -> Transform3D:
	match key:
		"grill_lid":
			return Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.8325, -0.0075))
		"grill_grate":
			return Transform3D(Basis.IDENTITY, Vector3(0, 0.718, 0))
		"grill_bowl":
			return Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, RING_HEIGHT, 0))
	return Transform3D(Basis.IDENTITY, Vector3(0, 0.335, 0))

static func build(root: Node3D, spec: Dictionary) -> void:
	var local := pose(spec.key).affine_inverse()
	var body := Geo.group(root, Vector3.ZERO, "Grill")
	body.transform = local
	match spec.key:
		"grill_lid":
			_lid(body)
		"grill_grate":
			_grate(body)
		"grill_bowl":
			_bowl(body)
		_:
			_stand(body, spec)

static func part_sections(spec: Dictionary) -> Array[AABB]:
	var sections: Array[AABB] = []
	match spec.key:
		"grill_lid":
			sections.append_array(_disc(RADIUS, RIM, 0.81))
			sections.append_array(_disc(0.22, 0.81, 0.87))
			sections.append_array(_disc(0.12, 0.87, 0.91))
			# The handle, then the hinge leaf the bolts pass through.
			sections.append(AABB(Vector3(-0.08, 0.91, -0.025), Vector3(0.16, 0.065, 0.05)))
			sections.append(AABB(Vector3(-0.06, 0.69, -0.31), Vector3(0.12, 0.065, 0.025)))
		"grill_grate":
			sections.append_array(_disc(0.265, 0.708, 0.728))
		"grill_bowl":
			sections.append_array(_disc(0.19, 0.54, 0.585))
			# A hollow wall, so the grate and the empty bowl can be told apart.
			for side: int in [-1, 1]:
				sections.append(AABB(Vector3(-0.15, 0.585, side * 0.235 - 0.02), Vector3(0.3, 0.165, 0.04)))
				sections.append(AABB(Vector3(side * 0.25 - 0.025, 0.585, -0.15), Vector3(0.05, 0.165, 0.3)))
				for end: int in [-1, 1]:
					sections.append(AABB(Vector3(side * 0.18 - 0.035, 0.585, end * 0.18 - 0.035), Vector3(0.07, 0.165, 0.07)))
	var local := pose(spec.key).affine_inverse()
	for i in sections.size():
		sections[i] = local * sections[i]
	return sections

# The stand is an open frame: only its legs, ring, tabs and braces are solid.
static func collision(spec: Dictionary) -> Array[AABB]:
	var sections: Array[AABB] = []
	for angle: float in LEG_ANGLES:
		for i in 4:
			var at := _leg_point(angle, (i + 0.5) / 4.0)
			sections.append(AABB(at - Vector3(0.025, RING_HEIGHT / 8, 0.025), Vector3(0.05, RING_HEIGHT / 4, 0.05)))
		sections.append(AABB(_leg_point(angle, 0.0) - Vector3(0.025, 0, 0.025), Vector3(0.05, 0.03, 0.05)))
	for side: int in [-1, 1]:
		sections.append(AABB(Vector3(-0.07, RING_HEIGHT - 0.012, side * 0.274 - 0.012), Vector3(0.14, 0.024, 0.024)))
		sections.append(AABB(Vector3(side * 0.274 - 0.012, RING_HEIGHT - 0.012, -0.12), Vector3(0.024, 0.024, 0.24)))
		for x: int in [-1, 1]:
			sections.append(AABB(Vector3(x * TAB_X - 0.025, RING_HEIGHT - 0.022, side * (TAB_FACE - 0.012) - 0.012),
				Vector3(0.05, 0.044, 0.024)))
	var local := pose(spec.key).affine_inverse()
	for i in sections.size():
		sections[i] = local * sections[i]
	return sections

# Two crossed boxes that stay inside a circle.
static func _disc(radius: float, bottom: float, top: float) -> Array[AABB]:
	var long := radius * 0.866
	var short := radius * 0.5
	return [AABB(Vector3(-long, bottom, -short), Vector3(long * 2, top - bottom, short * 2)),
		AABB(Vector3(-short, bottom, -long), Vector3(short * 2, top - bottom, long * 2))]

static func _lid(root: Node3D) -> void:
	# A dome with a thin underside, listed from the middle outwards and back.
	HomeArt._loft(root, [[0.9, 0.0, 0.0], [0.9, 0.09, 0.09], [0.875, 0.18, 0.18], [0.835, 0.245, 0.245],
		[0.785, 0.282, 0.282], [0.75, RADIUS, RADIUS], [0.75, RADIUS, RADIUS], [0.75, 0.272, 0.272],
		[0.75, 0.272, 0.272], [0.79, 0.262, 0.262], [0.85, 0.215, 0.215], [0.89, 0.09, 0.09], [0.89, 0.0, 0.0]], 2.0, SOOT)
	HomeArt._loft(root, [[0.753, 0.2915, 0.2915], [0.787, 0.2835, 0.2835], [0.836, 0.2465, 0.2465],
		[0.877, 0.1815, 0.1815], [0.902, 0.091, 0.091], [0.906, 0.0, 0.0]], 2.0, ENAMEL)
	# A vent disc and a loop handle.
	Geo.drum(root, 0.04, 0.008, Vector3(0, 0.892, -0.12), WIRE, Vector3(-27, 0, 0))
	for x: float in [-0.012, 0.012]:
		Geo.box(root, Vector3(0.01, 0.003, 0.032), Vector3(x, 0.897, -0.1205), SOOT, false, Vector3(-27, 0, 0))
	for side: int in [-1, 1]:
		Geo.drum(root, 0.008, 0.055, Vector3(side * 0.065, 0.928, 0), WIRE)
	Geo.rounded_box(root, Vector3(0.16, 0.03, 0.036), Vector3(0, 0.96, 0), Geo.RUBBER, 0.012)
	# The hinge: a leaf down the back of the bowl and its barrel on the rim.
	Geo.rounded_box(root, Vector3(0.12, 0.065, 0.01), Vector3(0, 0.7225, -0.305), Sol.STEEL, 0.003)
	Geo.drum(root, 0.011, 0.13, Vector3(0, 0.755, -0.299), Sol.STEEL, Vector3(0, 0, 90), 12)
	# The mark leans back with the dome.
	var mark_plate := Geo.group(root, Vector3(0, 0.776, 0.2878), "Mark")
	mark_plate.rotation_degrees.x = -18
	Sol.tag(mark_plate, Vector3.ZERO, 0.11, "G1")
	for mark: Array in [[35.0, 0.775, 0.022], [42.0, 0.79, 0.014], [200.0, 0.835, 0.028], [192.0, 0.82, 0.016],
			[125.0, 0.766, 0.018], [300.0, 0.86, 0.012]]:
		_rust(root, mark[0], mark[1], mark[2], [[0.753, 0.2915], [0.787, 0.2835], [0.836, 0.2465], [0.877, 0.1815]])

static func _bowl(root: Node3D) -> void:
	HomeArt._loft(root, [[0.54, 0.0, 0.0], [0.541, 0.1, 0.1], [0.567, 0.19, 0.19], [0.605, 0.248, 0.248],
		[0.66, 0.279, 0.279], [RIM, RADIUS, RADIUS], [RIM, RADIUS, RADIUS], [RIM, 0.272, 0.272],
		[RIM, 0.272, 0.272], [0.66, 0.262, 0.262], [0.612, 0.232, 0.232], [0.577, 0.17, 0.17],
		[0.562, 0.0, 0.0]], 2.0, ENAMEL)
	# Old ash and a few lumps of charcoal left in the bottom.
	Geo.drum(root, 0.14, 0.008, Vector3(0, 0.574, 0), "4f4a43", Vector3.ZERO, 11)
	# Each lump is a place, a size and a turn.
	for lump: Array in [[-0.07, 0.03, 0.045, 20.0], [0.05, -0.06, 0.034, 55.0], [0.01, 0.04, 0.038, 10.0],
			[0.08, 0.03, 0.026, 70.0], [-0.02, -0.04, 0.03, 40.0], [-0.06, -0.05, 0.022, 80.0], [0.04, 0.0, 0.02, 30.0]]:
		Geo.drum(root, lump[2] * 0.6, lump[2] * 0.55, Vector3(lump[0], 0.586, lump[1]), SOOT,
			Vector3(14, lump[3], -10), 5, 0.6)
	# The pad the lid's hinge bolts into, with their two holes.
	Geo.rounded_box(root, Vector3(0.11, 0.05, 0.022), Vector3(0, 0.71, -0.289), ENAMEL, 0.004)
	for side: int in [-1, 1]:
		Geo.drum(root, 0.009, 0.002, Vector3(side * 0.035, 0.71, -0.3), Sol.INK, Vector3(90, 0, 0), 12)
	for mark: Array in [[70.0, 0.62, 0.03], [78.0, 0.605, 0.018], [160.0, 0.72, 0.022], [240.0, 0.6, 0.026],
			[315.0, 0.69, 0.016], [15.0, 0.585, 0.02]]:
		_rust(root, mark[0], mark[1], mark[2], [[0.567, 0.19], [0.605, 0.248], [0.66, 0.279], [RIM, RADIUS]])

static func _grate(root: Node3D) -> void:
	const HEIGHT := 0.722
	const HOOP := 0.262
	for i in 24:
		var turn := TAU * i / 24
		Geo.box(root, Vector3(0.072, 0.012, 0.012), Vector3(cos(turn) * HOOP, HEIGHT, sin(turn) * HOOP), WIRE,
			false, Vector3(0, -rad_to_deg(turn) - 90, 0))
	for i in range(-5, 6):
		var z := i * 0.045
		Geo.box(root, Vector3(sqrt(HOOP * HOOP - z * z) * 2, 0.008, 0.008), Vector3(0, HEIGHT + 0.002, z), WIRE)
	for x: float in [-0.12, 0.12]:
		Geo.box(root, Vector3(0.012, 0.008, sqrt(HOOP * HOOP - x * x) * 2), Vector3(x, HEIGHT - 0.006, 0), Sol.IRON)

static func _stand(root: Node3D, spec: Dictionary) -> void:
	for angle: float in LEG_ANGLES:
		var foot := _leg_point(angle, 0.0)
		var top := _leg_point(angle, 1.0)
		_rod(root, foot, top, 0.019, Sol.IRON)
		Geo.drum(root, 0.024, 0.03, foot + Vector3.UP * 0.015, Geo.RUBBER)
		_rod(root, _leg_point(angle, 0.14), _leg_point(angle, 0.18), 0.022, Sol.ORANGE)
	# Three braces low down hold the legs apart.
	for i in 3:
		_rod(root, _leg_point(LEG_ANGLES[i], BRACE_HEIGHT / RING_HEIGHT),
			_leg_point(LEG_ANGLES[(i + 1) % 3], BRACE_HEIGHT / RING_HEIGHT), 0.008, Sol.STEEL)
	for i in 32:
		var turn := TAU * i / 32
		Geo.box(root, Vector3(0.058, 0.022, 0.014), Vector3(cos(turn) * RING, RING_HEIGHT, sin(turn) * RING), Sol.IRON,
			false, Vector3(0, -rad_to_deg(turn) - 90, 0))
	for x: int in [-1, 1]:
		for side: int in [-1, 1]:
			Geo.rounded_box(root, Vector3(0.05, 0.044, 0.014), Vector3(x * TAB_X, RING_HEIGHT, side * (TAB_FACE - 0.007)),
				Sol.STEEL, 0.004)
	# Empty holes in the tabs, seen once the bolts are out.
	for tab: Dictionary in spec.get("lid_tabs", []):
		var hole: Vector3 = tab.rim + pose("grill_stand").origin
		Geo.drum(root, 0.01, 0.002, hole, Sol.INK, Vector3(90, 0, 0), 12)

static func _leg_point(angle: float, height: float) -> Vector3:
	var out := Vector3(cos(deg_to_rad(angle)), 0, sin(deg_to_rad(angle)))
	return out * lerpf(FOOT, RING, height) + Vector3.UP * RING_HEIGHT * height

static func _rod(root: Node3D, from: Vector3, to: Vector3, radius: float, color: String) -> void:
	var rod := Geo.drum(root, radius, from.distance_to(to), (from + to) * 0.5, color, Vector3.ZERO, 12)
	rod.basis = Basis(Quaternion(Vector3.UP, (to - from).normalized()))

# A flat patch lying on a round surface given as [height, radius] rings.
static func _rust(root: Node3D, angle: float, height: float, size: float, rings: Array) -> void:
	for i in rings.size() - 1:
		var low: Array = rings[i]
		var high: Array = rings[i + 1]
		if height < low[0] or height > high[0]:
			continue
		var turn := deg_to_rad(angle)
		var out := Vector3(cos(turn), 0, sin(turn))
		var radius: float = lerpf(low[1], high[1], inverse_lerp(low[0], high[0], height))
		var normal: Vector3 = (out * (high[0] - low[0]) + Vector3.UP * (low[1] - high[1])).normalized()
		var patch := Geo.drum(root, size, 0.002, out * radius + Vector3.UP * height + normal * 0.0005, RUST, Vector3.ZERO, 7)
		patch.basis = Basis(Quaternion(Vector3.UP, normal))
		return

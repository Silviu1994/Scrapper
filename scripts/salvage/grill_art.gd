extends RefCounted

# A kettle grill: a domed lid and a round bowl on a three-legged Sol stand.
# Everything is measured in the grill's own space, floor at zero and front at +Z.
# Each part then moves that into its local pose, which matches grill.tres.
const Rails := preload("res://scripts/salvage/seating_frame_art.gd")
const Bed := preload("res://scripts/salvage/bed_frame_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const ENAMEL := "3b3835"
const STEEL := "403c39"
const BRASS := "d7a364"
const SOOT := "1f1e1d"
const WIRE := "bcbab2"
static var _finishes: Dictionary[String, StandardMaterial3D] = {}
static var _shells: Dictionary[String, ArrayMesh] = {}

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

static func _finish(tint: String) -> StandardMaterial3D:
	if not _finishes.has(tint):
		var mat := Rails._metal(tint, 0.38, 0.4)
		match tint:
			ENAMEL:
				mat.metallic = 0.16
				mat.roughness = 0.26
				mat.clearcoat_enabled = true
				mat.clearcoat = 0.72
				mat.clearcoat_roughness = 0.18
			BRASS, WIRE:
				mat.metallic = 0.7
				mat.roughness = 0.28 if tint == WIRE else 0.33
			SOOT:
				mat.metallic = 0.05
				mat.roughness = 0.91
		_finishes[tint] = mat
	return _finishes[tint]

# Turn each pressing from its radius/height section. Profiles run up the
# exterior and back down the inside, including the rolled edges and grate seat.
static func _turned(root: Node3D, label: String, tint: String, profile: Array[Vector2]) -> void:
	const SIDES := 64
	if not _shells.has(label):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in profile:
			for i in SIDES:
				var turn := Vector2.from_angle(TAU * i / SIDES)
				tool.add_vertex(Vector3(turn.x * p.x, p.y, turn.y * p.x))
		for row in profile.size() - 1:
			for i in SIDES:
				var a := row * SIDES + i
				var b := row * SIDES + (i + 1) % SIDES
				if profile[row].x > 0.0:
					for k: int in [a, b, b + SIDES]:
						tool.add_index(k)
				if profile[row + 1].x > 0.0:
					for k: int in [a, b + SIDES, a + SIDES]:
						tool.add_index(k)
		tool.generate_normals()
		_shells[label] = tool.commit()
	var shell := Geo.mesh_node(root, _shells[label], Vector3.ZERO, tint, Vector3.ZERO, false)
	shell.name = label
	shell.material_override = _finish(tint)

static func _bead(root: Node3D, label: String, tint: String, radius: float, gauge: float, y: float) -> void:
	var ring := TorusMesh.new()
	ring.outer_radius = radius + gauge
	ring.inner_radius = radius - gauge
	ring.rings = 64
	ring.ring_segments = 10
	var roll := Geo.mesh_node(root, ring, Vector3.UP * y, tint, Vector3.ZERO, false)
	roll.name = label
	roll.material_override = _finish(tint)

static func _drum(root: Node3D, radius: float, length: float, at: Vector3, tint: String,
		rot := Vector3.ZERO, sides := 24) -> MeshInstance3D:
	var tube := Geo.drum(root, radius, length, at, tint, rot, sides)
	tube.material_override = _finish(tint)
	return tube

static func _lid(root: Node3D) -> void:
	_turned(root, "LidEnamel", ENAMEL, [
		Vector2(0.274, RIM), Vector2(0.286, RIM), Vector2(0.288, 0.759),
		Vector2(0.285, 0.778), Vector2(0.279, 0.794), Vector2(0.269, 0.811),
		Vector2(0.255, 0.827), Vector2(0.236, 0.843), Vector2(0.212, 0.858),
		Vector2(0.183, 0.872), Vector2(0.15, 0.884), Vector2(0.112, 0.894),
		Vector2(0.072, 0.901), Vector2(0.033, 0.905), Vector2(0, 0.906)])
	_turned(root, "LidLining", SOOT, [
		Vector2(0, 0.897), Vector2(0.07, 0.892), Vector2(0.147, 0.875),
		Vector2(0.208, 0.85), Vector2(0.249, 0.819), Vector2(0.268, 0.791),
		Vector2(0.274, 0.768), Vector2(0.274, RIM)])
	_bead(root, "LidRim", WIRE, 0.285, 0.005, 0.755)
	_handle(root)
	_vent(root)

	# Hinge knuckles on a shared pin. The leaf ends on the bolt plane.
	Geo.rounded_box(root, Vector3(0.12, 0.065, 0.01), Vector3(0, 0.7225, -0.305), Sol.STEEL, 0.003)
	Geo.rounded_box(root, Vector3(0.054, 0.027, 0.022), Vector3(0, 0.765, -0.289), Sol.STEEL, 0.003)
	var axle := Vector3(0, 0, 90)
	_drum(root, 0.007, 0.131, Vector3(0, 0.755, -0.299), BRASS, axle)
	for i in range(-1, 2):
		_drum(root, 0.011, 0.039, Vector3(i * 0.042, 0.755, -0.299), WIRE, axle)
	var badge := Geo.group(root, Vector3(0, 0.782, 0.2865), "Mark")
	badge.rotation_degrees.x = -17
	var bezel := Geo.rounded_box(badge, Vector3(0.106, 0.045, 0.012), Vector3(0, 0, -0.004), BRASS, 0.004)
	bezel.material_override = _finish(BRASS)
	Sol.tag(badge, Vector3.BACK * 0.003, 0.097, "G1")

static func _handle(root: Node3D) -> void:
	for side: int in [-1, 1]:
		var x := side * 0.061
		_drum(root, 0.017, 0.008, Vector3(x, 0.902, 0), STEEL)
		_drum(root, 0.013, 0.005, Vector3(x, 0.907, 0), BRASS)
		_drum(root, 0.008, 0.041, Vector3(x, 0.928, 0), WIRE)
		_drum(root, 0.018, 0.009, Vector3(side * 0.073, 0.958, 0), BRASS, Vector3(0, 0, 90))
	var grip := SurfaceTool.new()
	grip.begin(Mesh.PRIMITIVE_TRIANGLES)
	Rails._sweep(grip, Vector3(0, 0.958, 0), Vector3.RIGHT, [
		Vector4(-0.08, 0.012, 0.013, 0), Vector4(-0.077, 0.015, 0.016, 0),
		Vector4(-0.068, 0.015, 0.016, 0), Vector4(-0.061, 0.017, 0.018, 0),
		Vector4(-0.035, 0.015, 0.016, 0.001), Vector4(0.035, 0.015, 0.016, 0.001),
		Vector4(0.061, 0.017, 0.018, 0), Vector4(0.068, 0.015, 0.016, 0),
		Vector4(0.077, 0.015, 0.016, 0), Vector4(0.08, 0.012, 0.013, 0)])
	var wood := Geo.mesh_node(root, Bed._mesh([grip]), Vector3.ZERO, STEEL, Vector3.ZERO, false)
	wood.name = "WalnutGrip"
	wood.material_override = Bed._wood("ac683c", "512712")

# The damper sits tangent to the crown. Its five punched ports have a
# darkened lip, with a folded thumb tab in the remaining sixth sector.
static func _vent(root: Node3D) -> void:
	var damper := Geo.group(root, Vector3(0.15, 0.884, 0), "Damper")
	damper.rotation.z = -0.305
	_drum(damper, 0.049, 0.009, Vector3.DOWN * 0.002, STEEL, Vector3.ZERO, 48)
	_drum(damper, 0.046, 0.004, Vector3.UP * 0.004, WIRE, Vector3.ZERO, 48).name = "LidVent"
	for i in range(1, 6):
		var turn := Vector2.from_angle(TAU * i / 6)
		var port := Vector3(turn.x * 0.028, 0.006, turn.y * 0.028)
		_drum(damper, 0.0115, 0.001, port, STEEL)
		_drum(damper, 0.0095, 0.001, port + Vector3.UP * 0.0006, SOOT)
	_drum(damper, 0.01, 0.005, Vector3.UP * 0.008, BRASS)
	var tab := Geo.rounded_box(damper, Vector3(0.007, 0.024, 0.025), Vector3(0.041, 0.015, 0), BRASS, 0.003)
	tab.rotation.z = -0.25
	tab.material_override = _finish(BRASS)

static func _bowl(root: Node3D) -> void:
	_turned(root, "BowlEnamel", ENAMEL, [
		Vector2(0, 0.54), Vector2(0.078, 0.54), Vector2(0.12, 0.545),
		Vector2(0.16, 0.556), Vector2(0.192, 0.569), Vector2(0.221, 0.586),
		Vector2(0.244, 0.605), Vector2(0.26, 0.624), Vector2(0.27, 0.645),
		Vector2(0.277, 0.666), Vector2(0.283, 0.696), Vector2(0.286, 0.732),
		Vector2(0.286, 0.746), Vector2(0.284, RIM), Vector2(0.275, RIM),
		Vector2(0.272, 0.747), Vector2(0.272, 0.717), Vector2(0.27, 0.714),
		Vector2(0.254, 0.714), Vector2(0.251, 0.711), Vector2(0.251, 0.708)])
	_turned(root, "Firebox", SOOT, [
		Vector2(0.251, 0.708), Vector2(0.264, 0.698), Vector2(0.26, 0.666),
		Vector2(0.245, 0.634), Vector2(0.22, 0.609), Vector2(0.18, 0.585),
		Vector2(0.13, 0.568), Vector2(0.09, 0.563), Vector2(0, 0.562)])
	_bead(root, "BowlRim", WIRE, 0.285, 0.005, 0.745)
	_bead(root, "GrateSeat", WIRE, 0.254, 0.002, 0.712)
	# Cold charcoal on the shallow bed of ash.
	Geo.drum(root, 0.15, 0.012, Vector3(0, 0.57, 0), "615e58", Vector3.ZERO, 19)
	for i in 18:
		var turn := Vector2.from_angle(2.4 * i) * sqrt(float(i)) * 0.031
		var radius := 0.018 + 0.005 * (i % 3)
		var lump := Geo.drum(root, radius, 0.022, Vector3(turn.x, 0.583, turn.y),
				SOOT if i % 4 else "484541", Vector3(8, i * 57, -13), 6, 0.7)
		lump.scale.z = 0.78
	# When the lid leaves, the two threaded sockets remain on the bowl.
	Geo.rounded_box(root, Vector3(0.11, 0.05, 0.022), Vector3(0, 0.71, -0.289), STEEL, 0.004)
	for side: int in [-1, 1]:
		_drum(root, 0.01, 0.002, Vector3(side * 0.035, 0.71, -0.3), SOOT, Vector3(90, 0, 0))

static func _grate(root: Node3D) -> void:
	const HOOP := 0.26
	_bead(root, "GrateHoop", WIRE, HOOP, 0.006, 0.72)
	# Round wires span chords of the hoop. Two transverse rails are welded beneath.
	for i in range(-10, 11):
		var z := i * 0.024
		_drum(root, 0.0035, sqrt(HOOP * HOOP - z * z) * 2, Vector3(0, 0.724, z), WIRE, Vector3(0, 0, 90), 10)
	for x: float in [-0.12, 0.12]:
		_drum(root, 0.0035, sqrt(HOOP * HOOP - x * x) * 2, Vector3(x, 0.7175, 0), STEEL, Vector3(90, 0, 0), 12)
	Geo.batch_static(root)

static func _stand(root: Node3D, spec: Dictionary) -> void:
	_turned(root, "StandRing", STEEL, [
		Vector2(0.276, 0.634), Vector2(0.284, 0.634), Vector2(0.286, 0.637),
		Vector2(0.286, 0.653), Vector2(0.284, 0.656), Vector2(0.276, 0.656),
		Vector2(0.275, 0.654), Vector2(0.275, 0.636), Vector2(0.276, 0.634)])
	for i in LEG_ANGLES.size():
		var angle: float = LEG_ANGLES[i]
		var foot := _leg_point(angle, 0.0)
		Geo.drum(root, 0.02, 0.025, foot + Vector3.UP * 0.0125, Geo.RUBBER)
		_rod(root, foot + Vector3.UP * 0.015, _leg_point(angle, 0.986), 0.017, STEEL)
		_rod(root, _leg_point(angle, 0.03), _leg_point(angle, 0.075), 0.0195, BRASS)
		_rod(root, _leg_point(angle, 0.92), _leg_point(angle, 0.99), 0.02, STEEL)
		_rod(root, _leg_point(angle, 0.923), _leg_point(angle, 0.934), 0.021, BRASS)
		var brace := BRACE_HEIGHT / RING_HEIGHT
		_rod(root, _leg_point(angle, brace), _leg_point(LEG_ANGLES[(i + 1) % 3], brace), 0.007, STEEL)
		_rod(root, _leg_point(angle, brace - 0.018), _leg_point(angle, brace + 0.018), 0.019, WIRE)
	# Keep all four welded ears, bushings and empty bores on the stand.
	for tab: Dictionary in spec.get("lid_tabs", []):
		var hole: Vector3 = tab.rim + pose("grill_stand").origin
		var ear := Geo.rounded_box(root, Vector3(0.05, 0.044, 0.018), hole - tab.out * 0.009, STEEL, 0.004)
		ear.material_override = _finish(STEEL)
		_drum(root, 0.02, 0.003, hole + tab.out * 0.0015, WIRE, Vector3(90, 0, 0))
		_drum(root, 0.009, 0.002, hole + tab.out * 0.003, SOOT, Vector3(90, 0, 0))

static func _leg_point(angle: float, height: float) -> Vector3:
	var out := Vector3(cos(deg_to_rad(angle)), 0, sin(deg_to_rad(angle)))
	return out * lerpf(FOOT, RING, height) + Vector3.UP * RING_HEIGHT * height

static func _rod(root: Node3D, from: Vector3, to: Vector3, radius: float, color: String) -> void:
	var rod := _drum(root, radius, from.distance_to(to), (from + to) * 0.5, color, Vector3.ZERO, 12)
	rod.basis = Basis(Quaternion(Vector3.UP, (to - from).normalized()))

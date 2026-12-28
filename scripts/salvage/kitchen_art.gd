extends RefCounted

const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Fridge := preload("res://scripts/salvage/fridge_art.gd")
const Washer := preload("res://scripts/salvage/washer_art.gd")
const Wash := preload("res://scripts/salvage/dishwasher_wash_art.gd")
const Modules := preload("res://scripts/salvage/device_module_art.gd")
const AXIS := Vector3(90, 0, 0)
const HINGE_WELL_RADIUS := 0.025
static var _door_presses: Dictionary = {}
static var _brushed_chrome := Wash.Finish.finish("cfcac0", 0.74, 0.30)

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"base":
			_frame(root, spec)
		"top", "left", "right":
			Washer.build(root, spec)
		"rear": _rear(root, size)
		"console": _console(root, size)
		"door": _door(root, spec)
	if spec.key not in ["base", "door"]:
		Sol.hardware(root, spec)

# In floor coordinates so the steel rails can be shared by the shell and collider.
static func _sections() -> Array[AABB]:
	var sections: Array[AABB] = []
	for x: float in [-0.446, 0.446]:
		for z: float in [-0.448, 0.402]:
			sections.append(_section(Vector3(0.038, 0.901, 0.032), Vector3(x, 0.5045, z)))
		for y: float in [0.081, 0.943]:
			sections.append(_section(Vector3(0.038, 0.030, 0.850), Vector3(x, y, -0.023)))
	for z: float in [-0.448, 0.402]:
		for y: float in [0.081, 0.943]:
			sections.append(_section(Vector3(0.892, 0.030, 0.032), Vector3(0, y, z)))
	return sections

static func _section(size: Vector3, at: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)

static func frame_sections(spec: Dictionary) -> Array[AABB]:
	var offset: Vector3 = spec.object_basis.inverse() * (spec.center - spec.origin)
	var sections := _sections()
	sections.append_array(Wash.tub_sections())
	for i in sections.size():
		sections[i].position -= offset
	return sections

static func _frame(root: Node3D, spec: Dictionary) -> void:
	var offset: Vector3 = spec.object_basis.inverse() * (spec.center - spec.origin)
	var cage := Geo.group(root, -offset, "Chassis")
	Sol.base(root, spec.size)
	for section: AABB in _sections():
		Wash.plate(cage, "CabinetRail", section.size, section.get_center(), Wash.steel)
	Wash.plate(cage, "Kickplate", Vector3(0.89, 0.043, 0.029), Vector3(0, 0.046, 0.426), Wash.dark)
	for side: int in [-1, 1]:
		var x := side * 0.435
		Wash.plate(cage, "FrontMount", Vector3(0.047, 0.068, 0.036), Vector3(x, 0.12, 0.423), Wash.steel)
		Wash.seat(cage, Vector3(x, 0.12, 0.444), AXIS)
		var suffix := "Left" if side < 0 else "Right"
		Wash.plate(cage, "ConsoleBracket" + suffix, Vector3(0.047, 0.068, 0.063), Vector3(x, 0.85, 0.4395), Wash.steel)
		Wash.seat(cage, Vector3(x, 0.85, 0.472), AXIS)
		for y: float in [0.098, 0.918]:
			Wash.seat(cage, Vector3(x, y, -0.467), AXIS)
			for z: float in [-0.429, 0.395]:
				Wash.seat(cage, Vector3(side * 0.466, y, z), Vector3(0, 0, 90))
		for z: float in [-0.475, 0.457]:
			var end := -0.448 if z < 0 else 0.402
			Wash.plate(cage, "LidTabAnchor", Vector3(0.038, 0.020, absf(z - end)),
				Vector3(x, 0.949, (z + end) * 0.5), Wash.steel)
	Wash.build(cage, spec, offset)
	Modules.lid_tabs(root, spec)

static func _rear(root: Node3D, size: Vector3) -> void:
	var face := size.z * 0.5
	Washer._skin(root, "EnameledRear", size, 0.032, Vector2(0.010, 0.009), Vector3.ZERO, Washer._enamel)
	Washer._skin(root, "PressedServicePanel", Vector3(0.75, 0.54, 0.010), 0.049,
		Vector2(0.010, 0.004), Vector3(0, 0.051, face), Wash.steel)
	for i in 6:
		Wash.plate(root, "RearLouvre", Vector3(0.50, 0.012, 0.009), Vector3(0, -0.095 + i * 0.060, face + 0.005), Wash.dark)
	for port: Vector3 in [Wash.INLET, Wash.DRAIN]:
		var at := Vector3(-port.x, port.y - 0.508, face)
		Wash.fitting(root, "BulkheadCollar", at + Vector3.BACK * 0.007, AXIS, 0.021)
		Geo.label(root, "INLET" if port == Wash.INLET else "DRAIN", at + Vector3(0, 0.047, 0.004), 0.021, Washer.RUBBER)

static func _console(root: Node3D, size: Vector3) -> void:
	var face := size.z * 0.5
	Washer._skin(root, "EnamelFascia", size, 0.028, Vector2(0.012, 0.009), Vector3.ZERO, Washer._enamel)
	Sol.badge(root, Vector3(-0.299, 0.005, face + 0.002), 0.139)
	Wash.plate(root, "ControlBezel", Vector3(0.502, 0.126, 0.014), Vector3(0.123, 0.004, face + 0.003), Washer._chrome)
	Wash.plate(root, "InsetControls", Vector3(0.480, 0.106, 0.008), Vector3(0.123, 0.004, face + 0.008), Washer._screen)
	Geo.label(root, "1:15", Vector3(0.004, 0.009, face + 0.013), 0.061, "ffc276")
	for i in 3:
		var x := 0.145 + i * 0.077
		Wash.plate(root, "CycleButton", Vector3(0.065, 0.038, 0.009), Vector3(x, -0.021, face + 0.013),
			Washer._orange if i == 2 else Wash.steel)
		Geo.label(root, ["ECO", "AUTO", "START"][i], Vector3(x, -0.023, face + 0.019), 0.014, "f3e7d5")
		Geo.drum(root, 0.005, 0.003, Vector3(x, 0.030, face + 0.014), "ec9844" if i == 0 else "695747", AXIS, 12)
	# The folded returns reach behind the side panels to the cabinet posts.
	# The rear connector stays on the board harness's mating plane.
	for side: int in [-1, 1]:
		var suffix := "Left" if side < 0 else "Right"
		Wash.plate(root, "FasciaReturn" + suffix, Vector3(0.023, 0.183, 0.068),
			Vector3(side * 0.458, 0, -0.045), Washer._enamel)
		Wash.plate(root, "ConsoleBoltSleeve" + suffix, Vector3(0.036, 0.035, 0.028),
			Vector3(side * 0.435, 0, -0.026), Wash.satin)
	for y: float in [-0.093, 0.093]:
		Wash.plate(root, "FasciaHem", Vector3(0.897, 0.016, 0.054),
			Vector3(0, y, -0.037), Washer._enamel)
	Wash.plate(root, "SocketCarrier", Vector3(0.077, 0.039, 0.062), Vector3(0, 0.033, -0.045), Wash.steel)
	Wash.plate(root, "FasciaSocket", Vector3(0.064, 0.025, 0.018), Vector3(0, 0.033, -0.082), Wash.dark)

static func _door(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	Washer._skin(root, "DoorLiner", Vector3(size.x, size.y, 0.037), 0.037,
		Vector2(0.016, 0.012), Vector3(0, 0, -0.0255), Wash.satin)
	var skin_size := Vector3(size.x - 0.002, size.y - 0.004, 0.065)
	var seat := ScrapComponent.seat_plane(spec)
	Fridge._place(root, "EnamelDoor", _door_press(skin_size, spec.points, face - seat),
		Vector3(0, 0, face - skin_size.z * 0.5), Washer._enamel)
	var grip_at := Vector3(0, 0.217, face)
	const SPAN := 0.548
	var pull := Fridge._place(root, "ChromePull", Fridge._bow(SPAN), grip_at, _brushed_chrome)
	pull.rotation_degrees.z = -90
	pull.scale = Vector3(0.71, 1, 0.51)
	for side: int in [-1, 1]:
		var suffix := "Left" if side < 0 else "Right"
		var at := grip_at + Vector3(side * SPAN * 0.5, 0, 0.004)
		Washer._skin(root, "PullMount" + suffix, Vector3(0.047, 0.044, 0.014), 0.021,
			Vector2(0.005, 0.005), at, _brushed_chrome)
		Wash.plate(root, "DoorHinge", Vector3(0.070, 0.071, 0.051), Vector3(side * 0.435, -0.28, seat - 0.026), Wash.steel)
	Wash.plate(root, "DetergentDispenser", Vector3(0.165, 0.110, 0.018), Vector3(0.186, 0.062, -face), Wash.dark)
	Wash.plate(root, "DispenserLid", Vector3(0.138, 0.082, 0.009), Vector3(0.186, 0.062, -face - 0.009), Wash.satin)

# Replace the flat cap of the rolled press with the same face and two drawn
# hinge wells. Both bores remain open for the real fasteners.
static func _door_press(size: Vector3, points: PackedVector2Array, recess: float) -> ArrayMesh:
	var key := [size, points, recess]
	if _door_presses.has(key):
		return _door_presses[key]
	var skin := Fridge._skin(size, 0.039, Vector2(0.012, 0.015))
	var source := skin.surface_get_arrays(0)
	var vertices: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
	var old_indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
	var front := size.z * 0.5
	var cap_start := vertices.size()
	while cap_start > 0 and is_equal_approx(vertices[cap_start - 1].z, front):
		cap_start -= 1
	var indices := PackedInt32Array()
	for i in range(0, old_indices.size(), 3):
		if old_indices[i] < cap_start or old_indices[i + 1] < cap_start or old_indices[i + 2] < cap_start:
			for corner in 3:
				indices.append(old_indices[i + corner])
	var outline := PackedVector2Array()
	for i in range(cap_start, vertices.size()):
		outline.append(Vector2(vertices[i].x, vertices[i].y))
	const SEGMENTS := 32
	for point: Vector2 in points:
		for i in SEGMENTS:
			var at := point + Vector2.from_angle(i * TAU / SEGMENTS) * HINGE_WELL_RADIUS
			outline.append(at)
			vertices.append(Vector3(at.x, at.y, front))
			normals.append(Vector3.BACK)
	var triangles := Geometry2D.triangulate_delaunay(outline)
	for i in range(0, triangles.size(), 3):
		var a := outline[triangles[i]]
		var b := outline[triangles[i + 1]]
		var c := outline[triangles[i + 2]]
		var middle := (a + b + c) / 3.0
		if points[0].distance_to(middle) < HINGE_WELL_RADIUS or points[1].distance_to(middle) < HINGE_WELL_RADIUS:
			continue
		indices.append(cap_start + triangles[i])
		var clockwise := (b - a).cross(c - a) < 0
		indices.append(cap_start + triangles[i + (1 if clockwise else 2)])
		indices.append(cap_start + triangles[i + (2 if clockwise else 1)])
	for point: Vector2 in points:
		var first := vertices.size()
		for row in 2:
			for i in SEGMENTS:
				var inward := -Vector2.from_angle(i * TAU / SEGMENTS)
				var at := point - inward * (HINGE_WELL_RADIUS - row * 0.003)
				vertices.append(Vector3(at.x, at.y, front - row * recess))
				normals.append(Vector3(inward.x, inward.y, 0.13).normalized())
		for i in SEGMENTS:
			var a := first + i
			var b := first + (i + 1) % SEGMENTS
			indices.append_array(PackedInt32Array([a, a + SEGMENTS, b + SEGMENTS, a, b + SEGMENTS, b]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_door_presses[key] = mesh
	return mesh

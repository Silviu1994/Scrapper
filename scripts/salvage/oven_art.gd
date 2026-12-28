extends RefCounted

const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const Fridge := preload("res://scripts/salvage/fridge_art.gd")
const Routing := preload("res://scripts/salvage/fridge_interior_art.gd")
const Washer := preload("res://scripts/salvage/washer_art.gd")
const Wash := preload("res://scripts/salvage/dishwasher_wash_art.gd")
const Cavity := preload("res://scripts/salvage/oven_cavity_art.gd")
const MODULES := preload("res://scripts/salvage/device_module_art.gd")
const INK := "34332f"
const AXIS := Vector3(90, 0, 0)
const PULL_SPAN := 0.650
const HINGE_WELL_RADIUS := 0.025
const WINDOW_HALF_WIDTH := 0.386
const WINDOW_BOTTOM := -0.241
const WINDOW_TOP := 0.214
const WINDOW_ROLL := Vector2(0.015, 0.014)
static var _glass: StandardMaterial3D
static var _door_pressings: Dictionary = {}
static var _range_glass := Routing._glass("75848f3b")
static var _brushed_chrome := Cavity.Finish.finish("cbc8c0", 0.76, 0.31)
static var _cast_iron := Cavity.Finish.finish("35332e", 0.43, 0.50)
static var _ring_groove := Cavity.Finish.finish("171817", 0.30, 0.55)

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"base": Cavity.build(root, spec)
		"top": _cooktop(root, size)
		"left", "right": Washer.build(root, spec)
		"rear": _range_rear(root, size)
		"console": _range_console(root, size)
		"door": _range_door(root, spec)

static func frame_sections() -> Array[AABB]:
	return Cavity.frame_sections()

static func _cooktop(root: Node3D, size: Vector3) -> void:
	var face := size.z * 0.5
	var dock := Vector3(Cavity.TOP_SOCKET.x, -0.186, -face - 0.008)
	Washer._skin(root, "EnameledCooktop", size, 0.044, Vector2(0.026, 0.016), Vector3.ZERO, Washer._enamel)
	Washer._skin(root, "CooktopInsert", Vector3(0.870, 0.863, 0.018), 0.048, Vector2(0.011, 0.008),
		Vector3(0, -0.003, face + 0.001), Wash.dark)
	for x: int in [-1, 1]:
		for y: int in [-1, 1]:
			var center := Vector3(x * 0.211, y * 0.210, face + 0.010)
			var radius := 0.169 if x == y else 0.130
			var ring := Geo.group(root, center, "CastRing")
			Wash._disc(ring, radius + 0.011, 0.013, Vector3.ZERO, AXIS, _brushed_chrome)
			Wash._disc(ring, radius, 0.022, Vector3(0, 0, 0.009), AXIS, _cast_iron).name = "CastPlate"
			for i in 5:
				var groove := TorusMesh.new()
				groove.inner_radius = radius * (0.32 + i * 0.14)
				groove.outer_radius = groove.inner_radius + 0.004
				groove.rings = 42
				groove.ring_segments = 8
				var ring_groove := Geo.mesh_node(ring, groove, Vector3(0, 0, 0.020), Geo.DARK, AXIS, false)
				ring_groove.material_override = _ring_groove
			Wash._disc(ring, radius * 0.14, 0.004, Vector3(0, 0, 0.020), AXIS, Washer._orange)
			Wash._disc(root, radius + 0.007, 0.011, Vector3(center.x, center.y, -face - 0.003), AXIS, Wash.steel)
			var terminal := Vector3(center.x - 0.074, center.y, -face - 0.013)
			Wash.plate(root, "HotplateTerminal", Vector3(0.047, 0.027, 0.021), terminal, Cavity._ceramic)
			var channel := -0.349 + 0.026 * (x + 1) + 0.011 * (y + 1)
			Routing._tube(root, "HotplateLead", [
				dock, Vector3(channel, dock.y + y * 0.039, terminal.z),
				Vector3(channel, center.y, terminal.z), terminal
			], 0.004, Vector3.BACK, Washer._orange)
			Wash.plate(root, "HotplateClip", Vector3(0.031, 0.022, 0.019),
				Vector3(channel, center.y, -face - 0.008), Wash.steel)
	Wash.plate(root, "CooktopSocket", Vector3(0.068, 0.039, 0.020), dock, Wash.dark)
	Wash.plate(root, "CooktopSocketBracket", Vector3(0.105, 0.051, 0.014), dock + Vector3.BACK * 0.010, Wash.steel)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			Wash.plate(root, "CooktopRimReturn", Vector3(0.090, 0.056, 0.022),
				Vector3(side * 0.437, end * 0.451, -0.004), Wash.steel)

static func _range_rear(root: Node3D, size: Vector3) -> void:
	var face := size.z * 0.5
	Washer._skin(root, "EnamelRear", size, 0.034, Vector2(0.011, 0.009), Vector3.ZERO, Washer._enamel)
	Washer._skin(root, "RearPressing", Vector3(0.692, 0.605, 0.012), 0.048, Vector2(0.009, 0.005),
		Vector3(0, 0.031, face), Wash.steel)
	for i in 8:
		var y := 0.219 - i * 0.055
		Wash.plate(root, "RearLouvre", Vector3(0.545, 0.016, 0.012), Vector3(0, y, face + 0.008), Wash.dark)
		Wash.plate(root, "LouvreLip", Vector3(0.552, 0.010, 0.012), Vector3(0, y + 0.009, face + 0.011), Wash.satin)
	var port := Vector3(-Cavity.AC_INLET.x, Cavity.AC_INLET.y - 0.508, face)
	Wash.plate(root, "PowerInletFlange", Vector3(0.085, 0.061, 0.014), port, Wash.steel)
	Wash.plate(root, "PowerInlet", Vector3(0.063, 0.045, 0.018), port + Vector3.BACK * 0.006, Wash.dark)
	for i in 3:
		Wash.plate(root, "InletPin", Vector3(0.004, 0.015, 0.003),
			port + Vector3((i - 1) * 0.012, 0, 0.015), _brushed_chrome)
	Wash.plate(root, "PowerInletMatingPlug", Vector3(0.057, 0.037, 0.015),
		Vector3(port.x, port.y, -face - 0.004), Wash.dark)
	var label := Vector3(0.024, -0.325, face)
	Wash.plate(root, "RatingPlate", Vector3(0.224, 0.058, 0.008), label, Washer._enamel)
	Geo.label(root, "SOL      E4 / 240 V", label + Vector3.BACK * 0.005, 0.022, INK)

static func _range_console(root: Node3D, size: Vector3) -> void:
	var face := size.z * 0.5
	Washer._skin(root, "EnamelFascia", size, 0.029, Vector2(0.011, 0.010), Vector3.ZERO, Washer._enamel)
	Sol.badge(root, Vector3(-0.318, 0.005, face + 0.001), 0.132)
	var clock := Vector3(-0.166, 0.009, face)
	Washer._skin(root, "ClockBezel", Vector3(0.151, 0.077, 0.010), 0.015, Vector2(0.006, 0.004),
		clock, _brushed_chrome)
	Wash.plate(root, "ClockGlass", Vector3(0.133, 0.062, 0.007), clock + Vector3.BACK * 0.001, Washer._screen)
	Geo.label(root, "12:00", clock + Vector3.BACK * 0.008, 0.039, "ffba71")
	for i in 4:
		var control := Geo.group(root, Vector3(-0.026 + i * 0.115, 0.001, face), "RotaryControl")
		_dial(control, i)
	for side: int in [-1, 1]:
		var suffix := "Left" if side < 0 else "Right"
		Wash.plate(root, "FasciaReturn" + suffix, Vector3(0.023, 0.179, 0.068),
			Vector3(side * 0.458, 0, -0.039), Washer._enamel)
		Wash.plate(root, "FasciaSleeve" + suffix, Vector3(0.036, 0.037, 0.028),
			Vector3(side * 0.435, 0, -0.022), Wash.steel)
	Wash.plate(root, "SocketCarrier", Vector3(0.076, 0.038, 0.081), Vector3(0.025, 0.025, -0.047), Wash.steel)
	Wash.plate(root, "FasciaSocket", Vector3(0.064, 0.026, 0.017), Vector3(0.025, 0.025, -0.087), Wash.dark)

static func _dial(root: Node3D, index: int) -> void:
	for i in 7:
		var angle := deg_to_rad((i - 3) * 36.0)
		var mark := Vector3.UP.rotated(Vector3.BACK, angle) * 0.047 + Vector3.BACK * 0.0015
		Geo.box(root, Vector3(0.003, 0.007, 0.002), mark, INK, false, Vector3(0, 0, rad_to_deg(angle)))
	Wash._disc(root, 0.037, 0.010, Vector3(0, 0, 0.003), AXIS, _brushed_chrome)
	Wash._disc(root, 0.031, 0.022, Vector3(0, 0, 0.016), AXIS, _cast_iron).name = "Selector"
	Wash._disc(root, 0.029, 0.005, Vector3(0, 0, 0.028), AXIS, Wash.steel)
	Wash.plate(root, "OrangePointer", Vector3(0.005, 0.021, 0.004), Vector3(0, 0.014, 0.032), Washer._orange)
	# Four small cooktop maps identify which plate each selector switches.
	for x: int in 2:
		for y: int in 2:
			var dot := Vector3((x - 0.5) * 0.010, -0.067 + (y - 0.5) * 0.010, 0.002)
			Wash._disc(root, 0.0033, 0.002, dot, AXIS, Washer._orange if index == x + y * 2 else Wash.steel)

static func _range_door(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var seat := ScrapComponent.seat_plane(spec)
	var points: PackedVector2Array = spec.points
	Fridge._place(root, "EnamelDoor", _door_pressing(size, points, seat), Vector3.ZERO, Washer._enamel)
	for side: int in [-1, 1]:
		var suffix := "Left" if side < 0 else "Right"
		var hinge_x := side * 0.435
		Wash.plate(root, "HingeLeaf" + suffix, Vector3(0.064, 0.072, 0.058),
			Vector3(hinge_x, -0.28, seat - 0.029), Wash.steel)
		Wash.plate(root, "HingeWellFloor" + suffix, Vector3(0.046, 0.048, 0.009),
			Vector3(hinge_x, -0.28, seat - 0.0045), Wash.dark)
	Routing._mold(root, "DoorInnerLiner", [
		Vector4(0.453, -0.322, 0.317, -face + 0.006), Vector4(0.453, -0.322, 0.317, -face),
		Vector4(0.366, -0.217, 0.188, -face), Vector4(0.351, -0.200, 0.172, -face + 0.012)
	], 0.039, Wash.steel)
	# The glazing gasket seats on the rolled return behind the cream face.
	Routing._mold(root, "WindowGasket", [
		Vector4(0.374, -0.229, 0.202, face - 0.017), Vector4(0.374, -0.229, 0.202, face - 0.011),
		Vector4(0.369, -0.224, 0.197, face - 0.007), Vector4(0.344, -0.193, 0.166, face - 0.006),
		Vector4(0.338, -0.187, 0.160, face - 0.014)
	], 0.041, Washer._screen)
	var glass := Washer._skin(root, "SmokedGlass", Vector3(0.695, 0.365, 0.004), 0.031, Vector2(0.001, 0.001),
		Vector3(0, -0.0135, face - 0.006), _range_glass)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var at := Vector3(0, 0.261, face)
	var pull := Fridge._place(root, "ChromePull", Fridge._bow(PULL_SPAN), at, _brushed_chrome)
	pull.rotation_degrees.z = -90
	pull.scale = Vector3(0.76, 1, 0.57)
	for side: int in [-1, 1]:
		Washer._skin(root, "PullMount" + ("Left" if side < 0 else "Right"), Vector3(0.050, 0.046, 0.016),
			0.021, Vector2(0.005, 0.005), at + Vector3(side * PULL_SPAN * 0.5, 0, 0.004), _brushed_chrome)

# Keep the stamped face, both rolled edges and the wells in one indexed mesh.
# The shared outline vertices carry the face into the surrounding curves.
static func _door_pressing(size: Vector3, points: PackedVector2Array, seat: float) -> ArrayMesh:
	var key := [size, points, seat]
	if _door_pressings.has(key):
		return _door_pressings[key]
	var face := size.z * 0.5
	var half := Vector2(size.x, size.y) * 0.5 - Vector2.ONE * 0.001
	var outer := _press_outline(half.x, -half.y, half.y, 0.040)
	var window := _press_outline(WINDOW_HALF_WIDTH, WINDOW_BOTTOM, WINDOW_TOP, 0.055)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var outer_profile: Array[Vector4] = []
	for i in 5:
		var angle := PI * 0.5 * (1.0 - i / 4.0)
		var inset := Fridge._roll(Vector2.ONE * 0.007, angle)
		outer_profile.append(Vector4(inset.x, -face + inset.y, cos(angle), -sin(angle)))
	var front_roll := Vector2(0.010, 0.014)
	for i in 9:
		var angle := PI * 0.5 * i / 8.0
		var inset := Fridge._roll(front_roll, angle)
		var normal := (Vector2.from_angle(angle) / front_roll).normalized()
		outer_profile.append(Vector4(inset.x, face - inset.y, normal.x, normal.y))
	var face_rims := PackedInt32Array()
	face_rims.append(_press_roll(vertices, normals, indices, outer, outer_profile) + (outer_profile.size() - 1) * outer.size())
	face_rims.append(_press_roll(vertices, normals, indices, window, _recess_profile(face, WINDOW_ROLL)))
	var rim_lengths := PackedInt32Array([outer.size(), window.size()])
	for point: Vector2 in points:
		const SEGMENTS := 32
		var well: Array[Vector4] = []
		for i in SEGMENTS:
			var radial := Vector2.from_angle(i * TAU / SEGMENTS)
			var at := point + radial * HINGE_WELL_RADIUS
			well.append(Vector4(at.x, at.y, radial.x, radial.y))
		face_rims.append(_press_roll(vertices, normals, indices, well, _recess_profile(face, Vector2(0.003, face - seat))))
		rim_lengths.append(SEGMENTS)
	_press_face(vertices, indices, face_rims, rim_lengths)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_door_pressings[key] = mesh
	return mesh

# Sample the long straights as well as the corners to retain the aperture edges
# during triangulation. Each point also stores its outward plan normal.
static func _press_outline(half_width: float, bottom: float, top: float, radius: float) -> Array[Vector4]:
	var outline := Routing._ring(Vector4(half_width, bottom, top, 0), radius)
	var samples: Array[Vector4] = []
	for i in outline.size():
		var radial := Vector2.from_angle((floori(i / 9.0) + (i % 9) / 8.0) * PI * 0.5)
		var at := outline[i]
		var next := outline[(i + 1) % outline.size()]
		var steps := ceili(at.distance_to(next) / 0.013) if i % 9 == 8 else 1
		for j in steps:
			var point := at.lerp(next, float(j) / steps)
			samples.append(Vector4(point.x, point.y, radial.x, radial.y))
	return samples

static func _recess_profile(face: float, roll: Vector2) -> Array[Vector4]:
	var profile: Array[Vector4] = []
	for i in 9:
		var angle := PI * 0.5 * i / 8.0
		var normal := Vector2(-roll.y * sin(angle), roll.x * cos(angle)).normalized()
		profile.append(Vector4(roll.x * sin(angle), face - roll.y * (1.0 - cos(angle)), normal.x, normal.y))
	return profile

static func _press_roll(vertices: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array,
		outline: Array[Vector4], profile: Array[Vector4]) -> int:
	var first := vertices.size()
	var count := outline.size()
	for section: Vector4 in profile:
		var start := vertices.size()
		for p: Vector4 in outline:
			vertices.append(Vector3(p.x - p.z * section.x, p.y - p.w * section.x, section.y))
			normals.append(Vector3(p.z * section.z, p.w * section.z, section.w))
		if start == first:
			continue
		for i in count:
			var a := start + i
			var b := start + (i + 1) % count
			indices.append_array(PackedInt32Array([a - count, a, b, a - count, b, b - count]))
	return first

static func _press_face(vertices: PackedVector3Array, indices: PackedInt32Array, rims: PackedInt32Array,
		lengths: PackedInt32Array) -> void:
	var outline := PackedVector2Array()
	var vertex_ids := PackedInt32Array()
	var holes: Array[PackedVector2Array] = []
	for i in rims.size():
		var loop := PackedVector2Array()
		for id in range(rims[i], rims[i] + lengths[i]):
			var point := Vector2(vertices[id].x, vertices[id].y)
			loop.append(point)
			vertex_ids.append(id)
		outline.append_array(loop)
		if i > 0:
			holes.append(loop)
	var triangles := Geometry2D.triangulate_delaunay(outline)
	for i in range(0, triangles.size(), 3):
		var a := triangles[i]
		var b := triangles[i + 1]
		var c := triangles[i + 2]
		var center := (outline[a] + outline[b] + outline[c]) / 3.0
		if holes.any(func(loop: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(center, loop)):
			continue
		var clockwise := (outline[b] - outline[a]).cross(outline[c] - outline[a]) < 0
		indices.append_array(PackedInt32Array([vertex_ids[a], vertex_ids[b if clockwise else c], vertex_ids[c if clockwise else b]]))

# The countertop oven keeps its original fascia, rear and door.
static func console(root: Node3D, size: Vector3, compact: bool) -> void:
	var face := size.z * 0.5
	Geo.rounded_box(root, size - Vector3.BACK * 0.006, Vector3.FORWARD * 0.003, INK, 0.011)
	for side: int in [-1, 1]:
		Finish.plate(root, Vector3(0.081, size.y, 0.04), Vector3(side * 0.437, 0, -0.005), Finish.IRON, 0.012)
	Finish.plate(root, Vector3(0.16, 0.206, 0.022), Vector3(-0.315, 0, 0.004), Finish.CREAM, 0.01)
	Finish.plate(root, Vector3(0.627, 0.206, 0.022), Vector3(0.081, 0, 0.004), Finish.CREAM, 0.01)
	Sol.badge(root, Vector3(-0.315, 0, face + 0.001), 0.123)
	var clock := Vector3(-0.146, 0, face)
	Finish.plate(root, Vector3(0.143, 0.085, 0.021), clock, Finish.STEEL, 0.01)
	Geo.rounded_box(root, Vector3(0.129, 0.068, 0.012), clock + Vector3.BACK * 0.007, "172526", 0.006)
	Geo.label(root, "12:00", clock + Vector3.BACK * 0.015, 0.037, "ede1b5")
	if compact:
		Sol.dial(root, Vector3(0.014, -0.01, face), 0.73)
		Sol.dial(root, Vector3(0.167, -0.01, face), 0.73)
		Sol.buttons(root, Vector3(0.309, -0.004, face), 0.58)
	else:
		for i in 4:
			Sol.dial(root, Vector3(-0.009 + i * 0.114, -0.006, face), 0.55)

static func rear(root: Node3D, size: Vector3, compact: bool) -> void:
	var face := size.z * 0.5
	Finish.plate(root, size, Vector3.ZERO, Finish.STEEL, 0.009)
	var h := 0.29 if compact else 0.60
	Finish.plate(root, Vector3(0.76, h, 0.014), Vector3(0, 0.046, face), Finish.IRON, 0.007)
	var count := 6 if compact else 9
	for i in count:
		var y := 0.046 + h * 0.78 * (float(i) / (count - 1) - 0.5)
		Geo.box(root, Vector3(0.55, 0.016, 0.004), Vector3(0, y, face + 0.006), "211e1a")
		Geo.box(root, Vector3(0.558, 0.009, 0.012), Vector3(0, y + 0.008, face + 0.01), Geo.STEEL,
			false, Vector3(24, 0, 0))
	var label := Vector3(0, -0.16 if compact else -0.34, face)
	Finish.plate(root, Vector3(0.284, 0.076, 0.009), label, Finish.CREAM, 0.004)
	Geo.label(root, "240 V    /    C2" if compact else "240 V    /    E4", label + Vector3.BACK * 0.006, 0.032, INK)

# Build the door around an actual opening so racks and fan remain visible.
# The continuous sheet of glass still shares the door's solid collider.
static func door(root: Node3D, spec: Dictionary, compact: bool) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var aperture := Vector2(0.668, 0.132) if compact else Vector2(0.74, 0.368)
	var y := -0.022 if compact else -0.015
	var w := (size.x - aperture.x) * 0.5
	for side: int in [-1, 1]:
		var h := (size.y - aperture.y) * 0.5 - side * y
		Finish.plate(root, Vector3(size.x, h, size.z),
			Vector3(0, side * (size.y - h) * 0.5, 0), Finish.CREAM, 0.009)
		Finish.plate(root, Vector3(w, aperture.y, size.z),
			Vector3(side * (size.x - w) * 0.5, y, 0), Finish.CREAM, 0.009)
		Finish.plate(root, Vector3(aperture.x + 0.05, 0.032, 0.018),
			Vector3(0, y + side * (aperture.y * 0.5 + 0.006), face), Finish.STEEL, 0.008)
		Finish.plate(root, Vector3(0.032, aperture.y - 0.012, 0.015),
			Vector3(side * (aperture.x * 0.5 + 0.006), y, face), Finish.STEEL, 0.008)
		Geo.box(root, Vector3(aperture.x, 0.018, size.z - 0.002), Vector3(0, y + side * (aperture.y * 0.5 - 0.008), 0), Geo.RUBBER)
		Geo.box(root, Vector3(0.018, aperture.y, size.z - 0.004), Vector3(side * (aperture.x * 0.5 - 0.008), y, 0), Geo.RUBBER)
	for bolt: Vector2 in spec.points:
		Finish.plate(root, Vector3(0.08, 0.07, 0.014), Vector3(bolt.x, bolt.y, face - 0.006), Finish.IRON, 0.007)
	var glass := QuadMesh.new()
	glass.size = aperture - Vector2.ONE * 0.021
	if not _glass:
		_glass = StandardMaterial3D.new()
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		_glass.albedo_color = Color("23383f8d")
		_glass.roughness = 0.16
	var pane := Geo.mesh_node(root, glass, Vector3(0, y, face - 0.008), INK, Vector3.ZERO, false)
	pane.material_override = _glass
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grip := Vector3(0, 0.105 if compact else 0.269, face + 0.042)
	for side: int in [-1, 1]:
		Finish.plate(root, Vector3(0.062, 0.052, 0.057), grip + Vector3(side * 0.33, 0, -0.016), Finish.IRON, 0.01)
	Finish.plate(root, Vector3(0.746, 0.036 if compact else 0.048, 0.046), grip, Finish.STEEL, 0.014)

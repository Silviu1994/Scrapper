extends RefCounted

const Sol := preload("res://scripts/salvage/washer_casing.gd")
const CREAM := "dfc9aa"
const CAST_IRON := "3c3935"
const RIB := "55524b"
const SKID := "4c4640"
const STEEL := "77746c"
const BRIGHT := "aca69a"
const ORANGE := "e56712"
const BORE := "25201c"
const CABLE := "272424"
const X_AXIS := Vector3(0, 0, 90)
const PUMP_AXIS := Vector3(0, -0.125, 0)
const MOTOR_AXIS := Vector3(0, -0.05, 0)
const RAIL := 0.192
const SERVICE_POSE := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)

static func build(root: Node3D, spec: Dictionary) -> void:
	if spec.key == "skid":
		_skid(root)
		return
	# The fastener plane is local +Z, pointing up at the feet when mounted.
	var body := Geo.group(root, Vector3.ZERO, "Casting")
	body.transform = SERVICE_POSE
	match spec.key:
		"guard":
			_guard(body)
		"pump_body":
			_pump(body, spec.points)
		"motor":
			_motor(body, spec.points)

static func _pump(root: Node3D, feet: PackedVector2Array) -> void:
	# The scroll swells towards the discharge and rounds into the neck.
	var casting := _turned(root, PUMP_AXIS, [
		Vector3(-0.219, 0.096, 0), Vector3(-0.219, 0.133, 0),
		Vector3(-0.209, 0.163, 0.015), Vector3(-0.185, 0.192, 0.038),
		Vector3(-0.15, 0.222, 0.093), Vector3(-0.105, 0.239, 0.145),
		Vector3(-0.049, 0.243, 0.164), Vector3(0.008, 0.239, 0.158),
		Vector3(0.068, 0.218, 0.121), Vector3(0.102, 0.187, 0.06),
		Vector3(0.116, 0.124, 0.01)], Geo.rust(CREAM))
	casting.name = "Volute"
	_turned(root, PUMP_AXIS, [
		Vector3(0.028, 0.204, 0), Vector3(0.04, 0.229, 0), Vector3(0.059, 0.238, 0),
		Vector3(0.079, 0.238, 0), Vector3(0.093, 0.228, 0), Vector3(0.108, 0.213, 0),
		Vector3(0.145, 0.179, 0), Vector3(0.161, 0.152, 0), Vector3(0.173, 0.108, 0),
		Vector3(0.173, 0.072, 0)], Geo.rust("c5b39a"))
	for i in 8:
		var angle := TAU * i / 8.0 + PI / 8.0
		var point := PUMP_AXIS + Vector3(0.074, cos(angle) * 0.225, sin(angle) * 0.225)
		Geo.drum(root, 0.024, 0.041, point, Geo.rust(CREAM), X_AXIS, 20)
		_hex(root, point + Vector3.RIGHT * 0.027, X_AXIS, 0.014)
	_inlet(root)
	_outlet(root)
	_feet(root, feet, -0.45, -0.414, CREAM, 0.124)
	var badge := Geo.group(root, Vector3(-0.207, 0.079, 0.047), "SolBadge")
	badge.rotation.y = -PI * 0.46
	Sol.badge(badge, Vector3.ZERO, 0.091)
	# Pump owns the driven shaft and the left coupling half.
	_shaft(root, PUMP_AXIS, 0.16, 0.258, 0.042, BRIGHT)
	_shaft(root, PUMP_AXIS, 0.156, 0.184, 0.075, STEEL)
	_coupling(root, PUMP_AXIS, 0.252, 0.35, -1)

static func _inlet(root: Node3D) -> void:
	# Separate rolled lips, gasket and deep bore. No surface spans the mouth.
	_turned(root, PUMP_AXIS, [
		Vector3(-0.344, 0.119, 0), Vector3(-0.344, 0.151, 0),
		Vector3(-0.339, 0.178, 0), Vector3(-0.327, 0.186, 0),
		Vector3(-0.301, 0.186, 0), Vector3(-0.292, 0.175, 0),
		Vector3(-0.29, 0.112, 0)], Geo.rust(STEEL, true)).name = "SuctionFlange"
	_turned(root, PUMP_AXIS, [
		Vector3(-0.305, 0.164, 0), Vector3(-0.305, 0.181, 0),
		Vector3(-0.3, 0.187, 0), Vector3(-0.289, 0.187, 0),
		Vector3(-0.284, 0.181, 0), Vector3(-0.284, 0.164, 0)], ORANGE)
	_turned(root, PUMP_AXIS, [
		Vector3(-0.287, 0.121, 0), Vector3(-0.287, 0.151, 0),
		Vector3(-0.277, 0.154, 0), Vector3(-0.268, 0.151, 0),
		Vector3(-0.266, 0.132, 0), Vector3(-0.222, 0.132, 0),
		Vector3(-0.213, 0.149, 0), Vector3(-0.21, 0.108, 0)], Geo.rust(CREAM))
	_turned(root, PUMP_AXIS, [
		Vector3(-0.348, 0.111, 0), Vector3(-0.348, 0.119, 0),
		Vector3(-0.343, 0.122, 0), Vector3(-0.34, 0.119, 0),
		Vector3(-0.34, 0.111, 0)], ORANGE)
	_turned(root, PUMP_AXIS, [
		Vector3(-0.161, 0.006, 0), Vector3(-0.169, 0.069, 0),
		Vector3(-0.195, 0.092, 0), Vector3(-0.23, 0.097, 0),
		Vector3(-0.32, 0.102, 0), Vector3(-0.343, 0.108, 0),
		Vector3(-0.348, 0.111, 0)], BORE).name = "SuctionBore"
	for i in 8:
		var angle := TAU * i / 8.0
		var point := PUMP_AXIS + Vector3(-0.344, cos(angle) * 0.148, sin(angle) * 0.148)
		Geo.drum(root, 0.013, 0.0015, point + Vector3.LEFT * 0.002, BRIGHT, X_AXIS, 20)
		Geo.drum(root, 0.01, 0.0015, point + Vector3.LEFT * 0.003, BORE, X_AXIS, 20)

static func _outlet(root: Node3D) -> void:
	var neck := Geo.group(root, Vector3(-0.083, 0, 0.033), "Discharge")
	neck.rotation.z = PI / 2.0
	_turned(neck, Vector3.ZERO, [
		Vector3(0.145, 0.153, 0), Vector3(0.195, 0.137, 0),
		Vector3(0.247, 0.121, 0), Vector3(0.295, 0.113, 0),
		Vector3(0.353, 0.107, 0), Vector3(0.392, 0.109, 0),
		Vector3(0.415, 0.12, 0), Vector3(0.418, 0.081, 0)], Geo.rust(CREAM))
	_turned(neck, Vector3.ZERO, [
		Vector3(0.413, 0.08, 0), Vector3(0.413, 0.143, 0),
		Vector3(0.419, 0.154, 0), Vector3(0.442, 0.154, 0),
		Vector3(0.448, 0.144, 0), Vector3(0.448, 0.083, 0)], Geo.rust(STEEL, true))
	_turned(neck, Vector3.ZERO, [
		Vector3(0.419, 0.151, 0), Vector3(0.419, 0.154, 0), Vector3(0.429, 0.155, 0),
		Vector3(0.431, 0.152, 0)], ORANGE)
	_turned(neck, Vector3.ZERO, [
		Vector3(0.448, 0.083, 0), Vector3(0.438, 0.076, 0),
		Vector3(0.394, 0.071, 0), Vector3(0.371, 0.052, 0), Vector3(0.366, 0.004, 0)], BORE)
	for i in 6:
		var angle := TAU * i / 6.0
		_hex(neck, Vector3(0.449, cos(angle) * 0.122, sin(angle) * 0.122), X_AXIS, 0.012)

static func _motor(root: Node3D, feet: PackedVector2Array) -> void:
	# Ringed cast bells bracket the long, radially ribbed motor body.
	_turned(root, MOTOR_AXIS, [
		Vector3(-0.243, 0.073, 0), Vector3(-0.239, 0.13, 0), Vector3(-0.224, 0.173, 0),
		Vector3(-0.195, 0.202, 0), Vector3(-0.159, 0.215, 0), Vector3(-0.121, 0.215, 0),
		Vector3(-0.105, 0.191, 0), Vector3(0.25, 0.191, 0), Vector3(0.27, 0.216, 0),
		Vector3(0.309, 0.217, 0), Vector3(0.343, 0.211, 0), Vector3(0.368, 0.197, 0),
		Vector3(0.382, 0.177, 0), Vector3(0.387, 0.143, 0), Vector3(0.387, 0.008, 0)],
		Geo.rust(CAST_IRON, true)).name = "MotorHousing"
	for i in 23:
		var angle := TAU * i / 23.0
		var radial := Vector3(0, cos(angle), sin(angle))
		if radial.y < -0.86:
			continue
		var rib := Geo.rounded_box(root, Vector3(0.375, 0.035, 0.022), MOTOR_AXIS +
				Vector3.RIGHT * 0.066 + radial * 0.203, Geo.rust(RIB, true), 0.008)
		rib.rotation.x = angle
	_shaft(root, MOTOR_AXIS, 0.248, 0.267, 0.219, ORANGE)
	_shaft(root, MOTOR_AXIS, -0.261, -0.228, 0.071, STEEL)
	_shaft(root, MOTOR_AXIS, -0.348, -0.248, 0.044, BRIGHT)
	_coupling(root, MOTOR_AXIS, -0.397, -0.31, 1)
	_shaft(root, MOTOR_AXIS, -0.401, -0.386, 0.07, Sol.ORANGE)
	_feet(root, feet, -0.375, -0.338, CAST_IRON, 0.131)
	_motor_switch(root)
	var eye := Geo.group(root, Vector3(0.08, 0.295, 0), "LiftingEye")
	eye.rotation.y = -PI / 2.0
	_turned(eye, Vector3.ZERO, [
		Vector3(-0.016, 0.024, 0), Vector3(-0.017, 0.031, 0), Vector3(-0.012, 0.039, 0),
		Vector3(0, 0.043, 0), Vector3(0.012, 0.039, 0), Vector3(0.017, 0.031, 0),
		Vector3(0.013, 0.024, 0), Vector3(0, 0.022, 0), Vector3(-0.016, 0.024, 0)], Geo.rust(STEEL, true))
	Geo.rounded_box(root, Vector3(0.058, 0.098, 0.054), Vector3(0.08, 0.209, 0), Geo.rust(CAST_IRON, true), 0.012)

static func _motor_switch(root: Node3D) -> void:
	var box := Vector3(0.151, -0.09, 0.202)
	Geo.rounded_box(root, Vector3(0.145, 0.123, 0.051), box, Geo.rust(CREAM), 0.012).name = "SwitchHousing"
	Geo.rounded_box(root, Vector3(0.128, 0.106, 0.01), box + Vector3.BACK * 0.023, Geo.rust("ead5b4"), 0.004)
	Geo.drum(root, 0.037, 0.011, box + Vector3.BACK * 0.029, CREAM, Vector3(90, 0, 0), 32)
	Geo.drum(root, 0.029, 0.013, box + Vector3.BACK * 0.038, ORANGE, Vector3(90, 0, 0), 32)
	Geo.rounded_box(root, Vector3(0.058, 0.015, 0.017), box + Vector3(0.01, 0, 0.048), ORANGE, 0.006)
	for x: float in [-0.052, 0.052]:
		for y: float in [-0.041, 0.041]:
			Geo.drum(root, 0.004, 0.003, box + Vector3(x, y, 0.029), STEEL, Vector3(90, 0, 0), 10)
	# Strain relief at the box, sweep along the casing, gland into the bell.
	var route := PackedVector3Array([
		box + Vector3(-0.045, -0.058, 0.007), Vector3(0.106, -0.163, 0.21),
		Vector3(0.09, -0.175, 0.205), Vector3(0.065, -0.18, 0.195),
		Vector3(-0.08, -0.176, 0.183), Vector3(-0.109, -0.162, 0.176),
		Vector3(-0.131, -0.145, 0.171)])
	for i in route.size() - 1:
		_bar(root, route[i], route[i + 1], 0.009, CABLE)
	_bar(root, route[0], route[0] + Vector3.UP * 0.021, 0.013, CABLE)
	_bar(root, route[-1], Vector3(-0.151, -0.13, 0.151), 0.012, STEEL)
	for x: float in [-0.078, 0.056]:
		Geo.rounded_box(root, Vector3(0.019, 0.023, 0.021), Vector3(x, -0.176, 0.192),
			Geo.rust(STEEL, true), 0.006)

static func _coupling(root: Node3D, axis: Vector3, start: float, end: float, shoulder: int) -> void:
	_turned(root, axis, [
		Vector3(start, 0.048, 0), Vector3(start, 0.069, 0), Vector3(start + 0.009, 0.082, 0),
		Vector3(end - 0.009, 0.082, 0), Vector3(end, 0.069, 0), Vector3(end, 0.045, 0)], Geo.rust(BRIGHT, true))
	var face := start + 0.009 if shoulder < 0 else end - 0.009
	for i in 6:
		var angle := TAU * i / 6.0
		_hex(root, axis + Vector3(face + shoulder * 0.009, cos(angle) * 0.061,
			sin(angle) * 0.061), X_AXIS, 0.01)
		var spline := Geo.rounded_box(root, Vector3(0.022, 0.01, 0.017),
				axis + Vector3((start + end) * 0.5, cos(angle) * 0.078, sin(angle) * 0.078), CAST_IRON, 0.003)
		spline.rotation.x = angle

static func _feet(root: Node3D, feet: PackedVector2Array, rail_top: float, seat: float,
		paint: String, rise: float) -> void:
	for point in feet:
		var z := -point.y
		var side := signf(z)
		var x := point.x
		var outline := PackedVector2Array([
			Vector2(z - side * 0.038, rail_top),
			Vector2(z + side * 0.029, rail_top),
			Vector2(z + side * 0.029, seat),
			Vector2(z - side * 0.026, seat),
			Vector2(z - side * 0.097, seat + rise),
			Vector2(z - side * 0.154, seat + rise),
			Vector2(z - side * 0.132, rail_top + 0.024)])
		Geo.prism(root, outline, x - 0.051, x + 0.051, Geo.rust(paint, paint == CAST_IRON))
		Geo.drum(root, 0.024, 0.003, Vector3(x, seat + 0.001, z), Geo.rust(STEEL, true), Vector3.ZERO, 20)
		Geo.drum(root, 0.008, 0.002, Vector3(x, seat + 0.003, z), BORE, Vector3.ZERO, 16)

static func _guard(root: Node3D) -> void:
	# A bent steel sheet with free ends so the guard can lift off the shaft.
	var profile := PackedVector2Array([Vector2(0.171, -0.253)])
	for i in 33:
		var theta := PI * i / 32.0
		profile.append(Vector2(0.171 * cos(theta), 0.103 + 0.171 * sin(theta)))
	profile.append(Vector2(-0.171, -0.253))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var across := (b - a).normalized()
		var outward := Vector2(across.y, -across.x)
		var inner_a := a - outward * 0.009
		var inner_b := b - outward * 0.009
		var outer := Vector3(0, outward.y, outward.x)
		var slab := PackedVector3Array([
			Vector3(-0.101, a.y, a.x), Vector3(0.101, a.y, a.x),
			Vector3(0.101, b.y, b.x), Vector3(-0.101, b.y, b.x),
			Vector3(-0.101, inner_a.y, inner_a.x), Vector3(0.101, inner_a.y, inner_a.x),
			Vector3(0.101, inner_b.y, inner_b.x), Vector3(-0.101, inner_b.y, inner_b.x)])
		_quad(surface, slab[0], slab[1], slab[2], slab[3], outer)
		_quad(surface, slab[4], slab[5], slab[6], slab[7], -outer)
		_quad(surface, slab[0], slab[3], slab[7], slab[4], Vector3.LEFT)
		_quad(surface, slab[1], slab[2], slab[6], slab[5], Vector3.RIGHT)
	Geo.mesh_node(root, surface.commit(), Vector3.ZERO, Geo.rust(ORANGE), Vector3.ZERO, false).name = "ArchedShield"
	for side: int in [-1, 1]:
		Geo.rounded_box(root, Vector3(0.244, 0.022, 0.087), Vector3(0, -0.264, side * 0.202), Geo.rust(ORANGE), 0.008)
		# A tight rolled edge catches the light along the open ends.
		for x: float in [-0.102, 0.102]:
			for i in profile.size() - 1:
				_bar(root, Vector3(x, profile[i].y, profile[i].x),
					Vector3(x, profile[i + 1].y, profile[i + 1].x), 0.004, ORANGE)

static func _skid(root: Node3D) -> void:
	for side: int in [-1, 1]:
		var z := side * RAIL
		Geo.rounded_box(root, Vector3(1.43, 0.083, 0.087), Vector3(0, 0.008, z), Geo.rust(SKID, true), 0.007)
		for x: float in [-0.682, 0.682]:
			Geo.rounded_box(root, Vector3(0.135, 0.024, 0.115), Vector3(x, -0.038, z),
				Geo.rust(SKID, true), 0.007)
			_hex(root, Vector3(x + signf(x) * 0.048, -0.024, z + side * 0.023), Vector3.ZERO, 0.017)
		for x: float in [-0.42, -0.23, -0.08, 0.08, 0.235, 0.605]:
			Geo.drum(root, 0.01, 0.001, Vector3(x, 0.05, side * (0.217 if absf(x) == 0.08 else 0.216)),
				BORE, Vector3.ZERO, 20)
	for x: float in [-0.34, 0.0, 0.42]:
		Geo.rounded_box(root, Vector3(0.109, 0.048, 0.32), Vector3(x, -0.013, 0), Geo.rust(SKID, true), 0.005)

static func _turned(root: Node3D, origin: Vector3, profile: Array[Vector3], color: String) -> MeshInstance3D:
	# Ring profiles run along X. Each triple is axial position, radius and
	# the extra lift of the volute towards its upper tangential discharge.
	const SIDES := 64
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(0)
	for j in profile.size() - 1:
		for i in SIDES:
			var first := TAU * i / SIDES
			var second := TAU * ((i + 1) % SIDES) / SIDES
			var a := _ring_point(profile[j], first)
			var b := _ring_point(profile[j + 1], first)
			var c := _ring_point(profile[j + 1], second)
			var d := _ring_point(profile[j], second)
			for vertex: Vector3 in [a, b, c, a, c, d]:
				surface.add_vertex(vertex)
	surface.index()
	surface.generate_normals()
	return Geo.mesh_node(root, surface.commit(), origin, color, Vector3.ZERO, false)

static func _ring_point(profile: Vector3, angle: float) -> Vector3:
	var up := cos(angle)
	var around := sin(angle)
	var throat := pow(maxf(0, up * 0.97 + around * 0.24), 2.8) * profile.z
	return Vector3(profile.x, up * profile.y + throat, around * profile.y + throat * 0.19)

static func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	var points := [a, b, c, a, c, d]
	if (b - a).cross(c - a).dot(normal) > 0:
		points = [a, c, b, a, d, c]
	for point: Vector3 in points:
		surface.set_normal(normal)
		surface.add_vertex(point)

static func _shaft(root: Node3D, axis: Vector3, start: float, end: float, radius: float, color: String) -> void:
	Geo.drum(root, radius, end - start, axis + Vector3.RIGHT * ((start + end) * 0.5),
		Geo.rust(color, true) if color in [STEEL, BRIGHT] else color, X_AXIS, 48)

static func _bar(root: Node3D, from: Vector3, to: Vector3, radius: float, color: String) -> void:
	var delta := to - from
	var segment := Geo.drum(root, radius, delta.length() + radius * 0.8, (from + to) * 0.5, color, Vector3.ZERO, 12)
	segment.basis = Basis(Quaternion(Vector3.UP, delta.normalized()))

static func _hex(root: Node3D, point: Vector3, axis: Vector3, radius: float) -> void:
	var outward := Vector3.UP.rotated(Vector3.BACK, deg_to_rad(axis.z))
	Geo.drum(root, radius * 1.16, 0.005, point, STEEL, axis, 20)
	Geo.drum(root, radius, 0.011, point + outward * 0.004, BRIGHT, axis, 6)

static func _section(center: Vector3, size: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)

static func part_sections(spec: Dictionary) -> Array[AABB]:
	var sections: Array[AABB] = []
	match spec.key:
		"skid":
			for side: int in [-1, 1]:
				sections.append(_section(Vector3(0, 0.008, side * RAIL), Vector3(1.43, 0.083, 0.087)))
				for x: float in [-0.682, 0.682]:
					sections.append(_section(Vector3(x, -0.038, side * RAIL), Vector3(0.135, 0.024, 0.115)))
			for x: float in [-0.34, 0.0, 0.42]:
				sections.append(_section(Vector3(x, -0.013, 0), Vector3(0.109, 0.048, 0.32)))
			return sections
		"guard":
			for side: int in [-1, 1]:
				sections.append(_section(Vector3(0, -0.065, side * 0.167), Vector3(0.204, 0.375, 0.017)))
				sections.append(_section(Vector3(0, -0.264, side * 0.202), Vector3(0.244, 0.022, 0.087)))
				sections.append(_section(Vector3(0, 0.177, side * 0.127), Vector3(0.204, 0.129, 0.074)))
			sections.append(_section(Vector3(0, 0.245, 0), Vector3(0.204, 0.056, 0.189)))
		"pump_body":
			sections.append(_section(Vector3(-0.065, -0.124, 0), Vector3(0.293, 0.344, 0.40)))
			sections.append(_section(Vector3(-0.078, -0.072, 0), Vector3(0.269, 0.467, 0.284)))
			sections.append(_section(Vector3(-0.084, 0.305, 0.032), Vector3(0.209, 0.285, 0.212)))
			for side: int in [-1, 1]:
				sections.append(_section(Vector3(-0.28, -0.125, side * 0.132), Vector3(0.115, 0.272, 0.057)))
				sections.append(_section(Vector3(-0.28, -0.125 + side * 0.134, 0), Vector3(0.115, 0.052, 0.215)))
		"motor":
			sections.append(_section(MOTOR_AXIS + Vector3(0.068, 0, 0), Vector3(0.63, 0.391, 0.323)))
			sections.append(_section(MOTOR_AXIS + Vector3(0.068, 0.013, 0), Vector3(0.607, 0.303, 0.417)))
			sections.append(_section(Vector3(0.15, -0.09, 0.213), Vector3(0.148, 0.132, 0.053)))
	if spec.key in ["pump_body", "motor"]:
		var seat := ScrapComponent.seat_plane(spec)
		for point: Vector2 in spec.points:
			sections.append(_section(Vector3(point.x, seat - 0.016, -point.y), Vector3(0.102, 0.032, 0.063)))
	var local := SERVICE_POSE.affine_inverse()
	for i in sections.size():
		sections[i] = local * sections[i]
	return sections

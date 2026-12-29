extends RefCounted

const Finish := preload("res://scripts/salvage/fridge_chassis_art.gd")
const STEEL := "47433d"
const RIM := "79614a"
const RUBBER := "272420"
const FACE := 0.238
const BACK := 0.193
const PITCH := 0.025

static func build(root: Node3D, motor: Vector2, head: Vector2) -> void:
	var outer := _outline(motor + Vector2(-0.005, -0.041), head + Vector2(0, -0.013), 0.114, 0.158)
	var middle := Vector2(-0.041, 0.682)
	var face := _inset(outer, middle, 0.967)
	var lip := _inset(outer, middle, 0.979)
	var edge := SurfaceTool.new()
	edge.begin(Mesh.PRIMITIVE_TRIANGLES)
	_band(edge, lip, outer, BACK, BACK + 0.006)
	_band(edge, outer, outer, BACK + 0.006, FACE - 0.008)
	_band(edge, outer, face, FACE - 0.008, FACE)
	_band(edge, face, lip, FACE, FACE - 0.005)
	_mesh(root, edge, "RolledGuardShell", Geo.rust_material(STEEL, true))
	var trim := SurfaceTool.new()
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seam := _inset(outer, middle, 1.003)
	_band(trim, seam, seam, FACE - 0.011, FACE - 0.008)
	_mesh(root, trim, "SeamBead", Finish.finish(RIM, 0.37, 0.52))
	var screen := SurfaceTool.new()
	screen.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(21, 36):
		for column in range(-20, 15):
			var center := Vector2((column + 0.5 * (row % 2)) * PITCH, row * PITCH)
			_cell(screen, face, center)
	_mesh(root, screen, "OpenPunchings", Geo.rust_material(STEEL, true))
	for x: float in [-0.422, -0.149, 0.299]:
		var tab := Geo.rounded_box(root, Vector3(0.054, 0.062, 0.022),
			Vector3(x, 0.555, 0.223), STEEL, 0.009)
		tab.material_override = Geo.rust_material(STEEL, true)

# Convex hull of the sheaves gives the straight tangent spans and the two arcs.
static func _outline(left: Vector2, right: Vector2, small: float, large: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 64:
		var arm := Vector2.from_angle(i * TAU / 64)
		points.append(left + arm * small)
		points.append(right + arm * large)
	var hull := Geometry2D.convex_hull(points)
	hull.resize(hull.size() - 1)
	return hull

static func _inset(outline: PackedVector2Array, center: Vector2, factor: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point: Vector2 in outline:
		result.append(center.lerp(point, factor))
	return result

static func _cell(tool: SurfaceTool, boundary: PackedVector2Array, center: Vector2) -> void:
	var corners := PackedVector2Array()
	var half := PITCH * 0.5
	for point: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(center + half * point)
	var full := corners.duplicate()
	for i in corners.size():
		if not Geometry2D.is_point_in_polygon(corners[i], boundary):
			full.clear()
			break
	if full.is_empty():
		for patch: PackedVector2Array in Geometry2D.intersect_polygons(boundary, corners):
			for i in range(1, patch.size() - 1):
				_face(tool, patch[0], patch[i], patch[i + 1])
		return
	var edge := PackedVector2Array()
	var hole := PackedVector2Array()
	for i in 12:
		var ray := Vector2.from_angle(PI / 4.0 + i * TAU / 12)
		edge.append(center + ray * (half / maxf(absf(ray.x), absf(ray.y))))
		hole.append(center + ray * 0.0074)
	for i in hole.size():
		var j := (i + 1) % hole.size()
		_face(tool, edge[i], edge[j], hole[j])
		_face(tool, edge[i], hole[j], hole[i])
	_band(tool, hole, hole, FACE, FACE - 0.006)

static func _face(tool: SurfaceTool, a: Vector2, b: Vector2, c: Vector2) -> void:
	if (b - a).cross(c - a) > 0.0:
		_tri(tool, _point(a, FACE), _point(c, FACE), _point(b, FACE))
	else:
		_tri(tool, _point(a, FACE), _point(b, FACE), _point(c, FACE))

static func belt(root: Node3D, motor: Vector2, head: Vector2, small: float, large: float, z: float) -> void:
	var inner := _outline(motor, head, small - 0.005, large - 0.005)
	var outer := _outline(motor, head, small + 0.001, large + 0.001)
	# Uniform radial increase leaves tangent order and hull indexing intact.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_band(tool, inner, outer, z - 0.012, z - 0.012)
	_band(tool, outer, outer, z - 0.012, z + 0.012)
	_band(tool, outer, inner, z + 0.012, z + 0.012)
	_band(tool, inner, inner, z + 0.012, z - 0.012)
	_mesh(root, tool, "TautVeeBelt", Finish.finish(RUBBER, 0.0, 0.78))

static func _band(tool: SurfaceTool, from: PackedVector2Array, to: PackedVector2Array, a: float, b: float) -> void:
	for i in from.size():
		var j := (i + 1) % from.size()
		_tri(tool, _point(from[i], a), _point(to[i], b), _point(to[j], b))
		_tri(tool, _point(from[i], a), _point(to[j], b), _point(from[j], a))

static func _point(point: Vector2, z: float) -> Vector3:
	return Vector3(point.x, point.y, z)

static func _tri(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	if normal.is_zero_approx():
		return
	for point: Vector3 in [a, b, c]:
		tool.set_normal(normal)
		tool.set_uv(Vector2(point.x, point.y))
		tool.add_vertex(point)

static func _mesh(root: Node3D, tool: SurfaceTool, title: String, mat: Material) -> void:
	var mesh := Geo.mesh_node(root, tool.commit(), Vector3.ZERO, STEEL, Vector3.ZERO, false)
	mesh.name = title
	mesh.material_override = mat

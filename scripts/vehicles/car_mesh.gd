extends RefCounted

# Soft-edged shapes for vehicles, drawn in the car's own axes: X across, Y up, Z to the front.
# A whole part becomes one mesh, and a second for its glass, to keep draw calls low.
enum { X, Y, Z }
const PAINT := "6f9d97"
const CREAM := "e2d9c1"
const TRIM := "34332f"
const GLASS := "glass"
# The cabin narrows above the window line.
const BELT := 0.92
const TUMBLE := 0.25
const FINISH := preload("res://data/materials/vehicle_paint.gdshader")
static var _finish: ShaderMaterial
static var _glass: StandardMaterial3D
var _surfaces := {}

static func narrowed(y: float) -> float:
	return 1.0 - maxf(0.0, y - BELT) * TUMBLE

static func rect(from: Vector2, to: Vector2, radius := 0.0) -> PackedVector2Array:
	var low := from.min(to)
	var high := from.max(to)
	var corners := PackedVector2Array([low, Vector2(high.x, low.y), high, Vector2(low.x, high.y)])
	return rounded(corners, radius) if radius > 0.0 else corners

static func rounded(poly: PackedVector2Array, radius: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in poly.size():
		var here := poly[i]
		var back := poly[posmod(i - 1, poly.size())] - here
		var ahead := poly[(i + 1) % poly.size()] - here
		var cut := minf(radius, minf(back.length(), ahead.length()) * 0.45)
		var from := here + back.normalized() * cut
		var to := here + ahead.normalized() * cut
		for step in 4:
			var t := step / 3.0
			result.append(from.lerp(here, t).lerp(here.lerp(to, t), t))
	return result

static func arc(center: Vector2, radius: float, from: float, to: float, steps := 14) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in steps + 1:
		result.append(center + Vector2.from_angle(deg_to_rad(lerpf(from, to, float(i) / steps))) * radius)
	return result

# A side view polygon is (z, y), a top view (x, z) and a front view (x, y).
static func _point(p: Vector2, along: float, axis: int) -> Vector3:
	match axis:
		X: return Vector3(along, p.y, p.x)
		Y: return Vector3(p.x, along, p.y)
	return Vector3(p.x, p.y, along)

static func _axis(axis: int) -> Vector3:
	return [Vector3.RIGHT, Vector3.UP, Vector3.BACK][axis]

func box(color: String, from: Vector3, to: Vector3, bevel := 0.012, tumble := false) -> void:
	var low := from.min(to)
	var high := from.max(to)
	var size := high - low
	bevel = minf(bevel, size[size.min_axis_index()] * 0.3)
	prism(color, rect(Vector2(low.z, low.y), Vector2(high.z, high.y), bevel * 1.5), X, low.x, high.x, bevel, tumble)

# A polygon pushed from a to b along an axis, with rounded-off edges on both faces.
func prism(color: String, outline: PackedVector2Array, axis: int, a: float, b: float,
		bevel := 0.015, tumble := false) -> void:
	var poly := PackedVector2Array()
	for p in outline:
		if poly.is_empty() or poly[-1].distance_to(p) > 0.0005:
			poly.append(p)
	if poly[0].distance_to(poly[-1]) <= 0.0005:
		poly.remove_at(poly.size() - 1)
	var area := 0.0
	for i in poly.size():
		area += poly[i].cross(poly[(i + 1) % poly.size()])
	if area < 0.0:
		poly.reverse()
	var low := minf(a, b)
	var high := maxf(a, b)
	bevel = minf(bevel, (high - low) * 0.45)
	var count := poly.size()
	var edges: Array[Vector2] = []
	for i in count:
		var d := (poly[(i + 1) % count] - poly[i]).normalized()
		edges.append(Vector2(d.y, -d.x))
	var inset := PackedVector2Array()
	for i in count:
		var sum := edges[posmod(i - 1, count)] + edges[i]
		var miter := sum / maxf(1.0 + edges[posmod(i - 1, count)].dot(edges[i]), 0.35)
		inset.append(poly[i] - miter * bevel)
	var faces := Geometry2D.triangulate_polygon(inset)
	if faces.is_empty():
		inset = poly
		faces = Geometry2D.triangulate_polygon(poly)
	assert(not faces.is_empty(), "Outline crosses itself")
	var out := _axis(axis)
	for end: int in [0, 1]:
		var normal := out * (1.0 if end else -1.0)
		var along := high if end else low
		for i in range(0, faces.size(), 3):
			var points: Array[Vector3] = []
			for j in 3:
				points.append(_point(inset[faces[i + j]], along, axis))
			_triangle(color, points, [normal, normal, normal], tumble)
	for i in count:
		var j := (i + 1) % count
		# Smooth over gentle corners, keep sharp ones crisp.
		var ni := edges[i]
		var before := edges[posmod(i - 1, count)]
		if before.dot(ni) > 0.6:
			ni = (ni + before).normalized()
		var nj := edges[i]
		var after := edges[j]
		if after.dot(nj) > 0.6:
			nj = (nj + after).normalized()
		var si := _point(ni, 0, axis)
		var sj := _point(nj, 0, axis)
		var rings := [[low, inset, -out], [low + bevel, poly, Vector3.ZERO],
			[high - bevel, poly, Vector3.ZERO], [high, inset, out]]
		for k in 3:
			var p: Array = rings[k]
			var q: Array = rings[k + 1]
			var corners: Array[Vector3] = [_point(p[1][i], p[0], axis), _point(p[1][j], p[0], axis),
				_point(q[1][j], q[0], axis), _point(q[1][i], q[0], axis)]
			var n: Array[Vector3] = [si if p[2] == Vector3.ZERO else p[2], sj if p[2] == Vector3.ZERO else p[2],
				sj if q[2] == Vector3.ZERO else q[2], si if q[2] == Vector3.ZERO else q[2]]
			_triangle(color, [corners[0], corners[1], corners[2]], [n[0], n[1], n[2]], tumble)
			_triangle(color, [corners[0], corners[2], corners[3]], [n[0], n[2], n[3]], tumble)

# A profile of (radius, distance) spun about an axis through center. Wheels and rings.
func spin(color: String, profile: PackedVector2Array, center: Vector3, axis: int, segments := 28) -> void:
	var out := _axis(axis)
	var side := Vector3.UP if axis != Y else Vector3.RIGHT
	for k in profile.size() - 1:
		var d := profile[k + 1] - profile[k]
		if d.length() < 0.0005:
			continue
		var n := Vector2(d.y, -d.x).normalized()
		for i in segments:
			var p: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for corner: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var radial := side.rotated(out, TAU * corner[0] / segments)
				p.append(center + radial * profile[corner[1]].x + out * profile[corner[1]].y)
				normals.append((radial * n.x + out * n.y).normalized())
			_triangle(color, [p[0], p[1], p[2]], [normals[0], normals[1], normals[2]], false)
			_triangle(color, [p[0], p[2], p[3]], [normals[0], normals[2], normals[3]], false)

func disc(color: String, center: Vector3, axis: int, radius: float, depth: float, bevel := 0.006) -> void:
	var h := depth * 0.5
	bevel = minf(bevel, minf(h, radius))
	spin(color, PackedVector2Array([Vector2(0, -h), Vector2(radius - bevel, -h), Vector2(radius, -h + bevel),
		Vector2(radius, h - bevel), Vector2(radius - bevel, h), Vector2(0, h)]), center, axis, 24)

func _triangle(color: String, points: Array, normals: Array, tumble: bool) -> void:
	if tumble:
		for i in 3:
			var p: Vector3 = points[i]
			points[i] = Vector3(p.x * narrowed(p.y), p.y, p.z)
	var face: Vector3 = (points[1] - points[0]).cross(points[2] - points[0])
	if face.length_squared() < 1e-12:
		return
	# Godot draws clockwise faces, seen from outside.
	var order := [0, 2, 1] if face.dot(normals[0] + normals[1] + normals[2]) > 0.0 else [0, 1, 2]
	var surface := _surface(color == GLASS)
	var shade := Color.WHITE if color == GLASS else tint(color)
	for i: int in order:
		var p: Vector3 = points[i]
		surface[0].append(p)
		surface[1].append(normals[i])
		surface[2].append(Vector2(p.x + p.z, p.y + p.z * 0.5) / 3.0)
		surface[3].append(shade)

func _surface(glass: bool) -> Array:
	if not _surfaces.has(glass):
		_surfaces[glass] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray()]
	return _surfaces[glass]

# A color and, in its alpha, the finish the game's paint gives it: enamel, steel or rubber.
static func tint(color: String) -> Color:
	if color.begins_with("rubber:"):
		return Color(Color(color.trim_prefix("rubber:")), 2.0 / 3.0)
	return (Geo.material(color) as ShaderMaterial).get_shader_parameter("paint")

# Takes a mesh made elsewhere into this one. Without a color it keeps its own.
func add(arrays: Array, pose: Transform3D, color = null) -> void:
	var surface := _surface(false)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: Variant = arrays[Mesh.ARRAY_INDEX]
	var indexed: bool = indices != null and not indices.is_empty()
	for n in (indices.size() if indexed else points.size()):
		var i: int = indices[n] if indexed else n
		surface[0].append(pose * points[i])
		surface[1].append((pose.basis * arrays[Mesh.ARRAY_NORMAL][i]).normalized())
		surface[2].append(arrays[Mesh.ARRAY_TEX_UV][i])
		surface[3].append(arrays[Mesh.ARRAY_COLOR][i] if color == null else color)

# Lettering, as part of the mesh.
func text(caption: String, at: Vector3, height: float, color: String, yaw := 0.0) -> void:
	var mesh := TextMesh.new()
	mesh.text = caption
	mesh.font_size = 64
	mesh.pixel_size = height / 64.0
	mesh.depth = 0.0
	mesh.curve_step = 4.0
	add(mesh.get_mesh_arrays(), Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at), tint(color))

static func material(glass: bool) -> Material:
	if not glass:
		if not _finish:
			_finish = ShaderMaterial.new()
			_finish.shader = FINISH
			_finish.set_shader_parameter("wear", Geo.WEAR)
			_finish.set_shader_parameter("box_face", false)
		return _finish
	if not _glass:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = Color(0.45, 0.66, 0.72, 0.3)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.metallic = 0.3
		_glass.roughness = 0.08
		_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _glass

func commit(root: Node3D) -> MeshInstance3D:
	var opaque: MeshInstance3D
	for glass: bool in _surfaces:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _surfaces[glass][0]
		arrays[Mesh.ARRAY_NORMAL] = _surfaces[glass][1]
		arrays[Mesh.ARRAY_TEX_UV] = _surfaces[glass][2]
		arrays[Mesh.ARRAY_COLOR] = _surfaces[glass][3]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = material(glass)
		root.add_child(node)
		if not glass:
			opaque = node
	_surfaces.clear()
	return opaque

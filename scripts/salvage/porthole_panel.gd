extends RefCounted

# Walk the outside of the sheet counterclockwise. Each edge sample lines
# up with a point on the circular opening, including all four corners.
const STEPS := 16

static func _outline(size: Vector3, height: float, corner := 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	var half := Vector2(size.x, size.y) * 0.5
	var count := 48 if corner > 0 else STEPS
	var core := half - Vector2.ONE * corner
	var corners := [half, Vector2(-half.x, half.y), -half, Vector2(half.x, -half.y)]
	for i in 4:
		var start: Vector2 = corners[i]
		for j in count:
			var p := start.lerp(corners[(i + 1) % 4], float(j) / count)
			var closest := p.clamp(-core, core)
			points.append(closest + (p - closest).normalized() * corner - Vector2(0, height))
	return points

# Join two loops in cross section. A zero radius denotes the outer rectangle.
static func _strip(surface: SurfaceTool, points: PackedVector2Array, r1: float, z1: float, r2: float, z2: float) -> void:
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var inner_a := a.normalized()
		var inner_b := b.normalized()
		var p := a if r1 == 0 else inner_a * r1
		var q := a if r2 == 0 else inner_a * r2
		var s := b if r1 == 0 else inner_b * r1
		var t := b if r2 == 0 else inner_b * r2
		var v0 := Vector3(p.x, p.y, z1)
		var v1 := Vector3(q.x, q.y, z2)
		var v2 := Vector3(t.x, t.y, z2)
		var v3 := Vector3(s.x, s.y, z1)
		surface.set_normal((v3 - v0).cross(v1 - v0).normalized())
		for vertex: Vector3 in [v0, v1, v2, v0, v2, v3]:
			surface.set_uv(Vector2(vertex.x, vertex.y) * 0.5)
			surface.add_vertex(vertex)

static func build(root: Node3D, spec: Dictionary, paint: String, corner := 0.0) -> MeshInstance3D:
	var hole: Dictionary = spec.porthole
	var outline := _outline(spec.size, hole.height, corner)
	var center := Vector3(0, hole.height, 0)
	var face: float = spec.size.z * 0.5
	var seal: float = lerpf(hole.lip, hole.radius, 0.35)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_strip(surface, outline, 0, -face, 0, face)
	_strip(surface, outline, 0, face, hole.lip, face)
	_strip(surface, outline, hole.radius, -face, 0, -face)
	var sheet := Geo.mesh_node(root, surface.commit(), center, paint, Vector3.ZERO, false)

	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_strip(surface, outline, hole.lip, face, seal, face + 0.002)
	Geo.mesh_node(root, surface.commit(), center, Geo.STEEL, Vector3.ZERO, false)

	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_strip(surface, outline, seal, face + 0.002, hole.radius + 0.008, face + 0.002)
	_strip(surface, outline, hole.radius + 0.008, face + 0.002, hole.radius, face - 0.005)
	_strip(surface, outline, hole.radius, face - 0.005, hole.radius, -face)
	Geo.mesh_node(root, surface.commit(), center, Geo.RUBBER, Vector3.ZERO, false)
	return sheet

# Convex wedges keep the hole open even when the panel becomes a loose body.
static func add_collision(body: RigidBody3D, spec: Dictionary) -> Array[CollisionShape3D]:
	var hole: Dictionary = spec.porthole
	var outline := _outline(spec.size, hole.height)
	var shapes: Array[CollisionShape3D] = []
	for i in range(0, outline.size(), 2):
		var vertices := PackedVector3Array()
		for point: Vector2 in [outline[i], outline[(i + 2) % outline.size()]]:
			for xy: Vector2 in [point, point.normalized() * hole.radius]:
				for side in [-1, 1]:
					vertices.append(Vector3(xy.x, xy.y + hole.height, side * spec.size.z * 0.5))
		var hull := ConvexPolygonShape3D.new()
		hull.points = vertices
		var section := CollisionShape3D.new()
		section.shape = hull
		body.add_child(section)
		shapes.append(section)
	return shapes

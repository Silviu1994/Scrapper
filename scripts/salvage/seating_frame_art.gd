extends RefCounted

const WOOD := preload("res://data/materials/furniture_wood.gdshader")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const SIDES := 16
static var _frames: Dictionary[Vector3, ArrayMesh] = {}

# One movable load. Keep the sections used for targeting as the jig for all
# the rails and slats. Both sizes share the same arm, foot and joinery profiles.
static func build(root: Node3D, spec: Dictionary, sections: Array[AABB]) -> void:
	var size: Vector3 = spec.size
	if not _frames.has(size):
		_frames[size] = _make_frame(sections)
	var frame := MeshInstance3D.new()
	frame.mesh = _frames[size]
	frame.name = "LoungeFrame"
	root.add_child(frame)
	var apron := sections[6]
	var tag := apron.get_center() + Vector3.BACK * (apron.size.z * 0.5 + 0.001)
	tag.x = apron.size.x * 0.5 - 0.09
	Sol.tag(root, tag, 0.093, "A1" if spec.key == "armchair_frame" else "S1")

static func _metal(tint: String, metallic: float, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.metallic = metallic
	mat.roughness = roughness
	return mat

static func _surface(material: Material) -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	return tool

static func _make_frame(sections: Array[AABB]) -> ArrayMesh:
	var walnut := ShaderMaterial.new()
	walnut.shader = WOOD
	walnut.set_shader_parameter("honey", Color("ad6638"))
	walnut.set_shader_parameter("grain_color", Color("512913"))
	var wood := _surface(walnut)
	var steel := _surface(Geo.rust_material("403c39", true))
	var brass := _surface(_metal("d7a364", 0.68, 0.33))
	for i in 4:
		var post := sections[i]
		var foot := Vector3(post.get_center().x, post.position.y, post.get_center().z)
		# Taper below the seat. The brass shoe slips over a short dark glide.
		var rise := post.size.y - (0.03 if i % 2 == 0 else 0.036)
		_sweep(steel, foot, Vector3.UP, [
			Vector4(0, 0.014, 0.014, 0), Vector4(0.003, 0.017, 0.017, 0),
			Vector4(0.038, 0.017, 0.017, 0), Vector4(0.22, 0.029, 0.029, 0),
			Vector4(rise, 0.029, 0.029, 0)])
		_bar(brass, foot + Vector3.UP * 0.028, Vector3.UP, 0.034, 0.04, 0.04)
	for i in [4, 6, 8, 9]:
		_rail(steel, sections[i])
	for i in range(12, sections.size()):
		_rail(steel, sections[i])
	# Pad out the intermediate back rail to touch the upholstery. Its rear
	# surface stays flush with the posts, even when the cushions are lifted.
	var support := sections[10]
	support.size.z += 0.012
	_rail(steel, support)
	var crest := sections[11]
	var span := crest.size.x * 0.5 + 0.06
	var top := crest.get_center()
	_sweep(wood, top, Vector3.RIGHT, [
		Vector4(-span, 0.016, 0.018, 0), Vector4(-span + 0.012, 0.030, 0.029, 0),
		Vector4(-span * 0.72, 0.028, 0.026, -0.002), Vector4(0, 0.025, 0.023, -0.005),
		Vector4(span * 0.72, 0.028, 0.026, -0.002), Vector4(span - 0.012, 0.030, 0.029, 0),
		Vector4(span, 0.016, 0.018, 0)])
	for i in [5, 7]:
		var arm := sections[i]
		var at := arm.get_center()
		var half := arm.size.z * 0.5
		_bar(steel, at + Vector3.DOWN * 0.018, Vector3.BACK, arm.size.z + 0.02, 0.024, 0.034)
		# The hand rest narrows at the elbow and rolls over the front post.
		_sweep(wood, at, Vector3.BACK, [
			Vector4(-half - 0.009, 0.017, 0.027, 0.01),
			Vector4(-half + 0.065, 0.019, 0.029, 0.011),
			Vector4(-half * 0.16, 0.014, 0.024, 0.007),
			Vector4(half * 0.64, 0.018, 0.029, 0.01),
			Vector4(half + 0.04, 0.020, 0.030, 0.01),
			Vector4(half + 0.056, 0.016, 0.026, 0.009),
			Vector4(half + 0.06, 0.009, 0.018, 0.008)])
		# Captive brass end plugs at the welded arm rail joints.
		for end in [-1, 1]:
			var plug := Vector3(at.x + signf(at.x) * 0.028, at.y - 0.019, end * (half + 0.03))
			_bar(brass, plug, Vector3.RIGHT, 0.004, 0.017, 0.017)
	var mesh := ArrayMesh.new()
	for tool: SurfaceTool in [wood, steel, brass]:
		tool.generate_normals()
		tool.index()
		tool.commit(mesh)
	return mesh

static func _rail(tool: SurfaceTool, section: AABB) -> void:
	var size := section.size
	var across := size.x > size.z
	_bar(tool, section.get_center(), Vector3.RIGHT if across else Vector3.BACK,
			maxf(size.x, size.z) + 0.02, size.y, minf(size.x, size.z))

static func _bar(tool: SurfaceTool, at: Vector3, axis: Vector3, length: float, height: float, depth: float) -> void:
	var half := length * 0.5
	var bevel := minf(0.002, length * 0.2)
	_sweep(tool, at, axis, [
		Vector4(-half, height * 0.43, depth * 0.43, 0),
		Vector4(-half + bevel, height * 0.5, depth * 0.5, 0),
		Vector4(half - bevel, height * 0.5, depth * 0.5, 0),
		Vector4(half, height * 0.43, depth * 0.43, 0)])

# A profile station contains distance along the rail, the two radii of
# its rounded cross section and a rise. Grain follows each rail's own axis.
static func _sweep(tool: SurfaceTool, at: Vector3, axis: Vector3, profile: Array[Vector4]) -> void:
	var up := Vector3.BACK if axis == Vector3.UP else Vector3.UP
	var side := axis.cross(up)
	var last := profile.size() - 1
	for i in SIDES:
		var a := float(i) / SIDES
		var b := float(i + 1) / SIDES
		var u := _rim(a)
		var v := _rim(b)
		for j in last:
			var start := profile[j]
			var finish := profile[j + 1]
			var p := at + axis * start.x + up * start.w
			var q := at + axis * finish.x + up * finish.w
			var pa := p + up * start.y * u.x + side * start.z * u.y
			var pb := p + up * start.y * v.x + side * start.z * v.y
			var qa := q + up * finish.y * u.x + side * finish.z * u.y
			var qb := q + up * finish.y * v.x + side * finish.z * v.y
			for point: Vector3 in [pa, qa, qb, pa, qb, pb]:
				tool.set_uv(Vector2(start.x if point == pa or point == pb else finish.x,
						a if point == pa or point == qa else b))
				tool.add_vertex(point)
			if j == 0:
				for point: Vector3 in [p, pa, pb]:
					tool.set_uv(Vector2(start.x, a))
					tool.add_vertex(point)
			if j == last - 1:
				for point: Vector3 in [q, qb, qa]:
					tool.set_uv(Vector2(finish.x, b))
					tool.add_vertex(point)

static func _rim(fraction: float) -> Vector2:
	var v := Vector2.from_angle(fraction * TAU if fraction < 1.0 else 0.0)
	return v.sign() * Vector2(sqrt(absf(v.x)), sqrt(absf(v.y)))

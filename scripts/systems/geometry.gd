class_name Geo
extends RefCounted

const DARK := "302f2c"
const RUBBER := "282523"
const STEEL := "535957"
const EDGE := "86847c"
const PAINT := "e1d6be"
const ORANGE := "d5832b"
const ENAMEL := preload("res://data/materials/paint.gdshader")
const ENAMEL_TWO_SIDED := preload("res://data/materials/salvage_clean_two_sided.gdshader")
const PRESSED_STEEL := preload("res://data/materials/washer.gdshader")
const PRESSED_STEEL_TWO_SIDED := preload("res://data/materials/washer_two_sided.gdshader")
const CORROSION := preload("res://data/materials/salvage_rust.gdshader")
const CORROSION_TWO_SIDED := preload("res://data/materials/salvage_rust_two_sided.gdshader")
const FURNITURE_WOOD := preload("res://data/materials/furniture_wood.gdshader")
const FURNITURE_CLOTH := preload("res://data/materials/upholstery.gdshader")
const FURNITURE_LINEN := preload("res://data/materials/bed_linen.gdshader")
const WEAR := preload("res://data/materials/wear.png")
const LIGHT := "a2f9ff"
static var _materials: Dictionary = {}
static var _clean_finishes: Dictionary[ShaderMaterial, ShaderMaterial] = {}
static var _soiled_finishes: Dictionary[Array, ShaderMaterial] = {}
static var _rounded_meshes: Dictionary = {}
static var _batch_materials: Dictionary[Array, ShaderMaterial] = {}
static var _batch_meshes: Dictionary[Vector2i, PrimitiveMesh] = {}

static func _batch_material(shader: Shader, box_face: bool) -> ShaderMaterial:
	var key := [shader, box_face]
	if not _batch_materials.has(key):
		var finish := ShaderMaterial.new()
		finish.shader = shader
		finish.set_shader_parameter("wear", WEAR)
		finish.set_shader_parameter("box_face", box_face)
		finish.set_shader_parameter("use_instance_finish", true)
		_batch_materials[key] = finish
	return _batch_materials[key]

# All batches of a given shape can share the same vertex and index buffers.
# The instance transform supplies dimensions and the local pose.
static func _batch_mesh(shape: Vector2i) -> PrimitiveMesh:
	if not _batch_meshes.has(shape):
		if shape.x == 0:
			_batch_meshes[shape] = BoxMesh.new()
		else:
			var unit := CylinderMesh.new()
			unit.radial_segments = shape.x
			unit.rings = 0
			unit.bottom_radius = 1.0
			unit.top_radius = shape.y / 10000.0
			unit.height = 1.0
			_batch_meshes[shape] = unit
	return _batch_meshes[shape]

# For a drawing node that was merged into another. It leaves its parent at once and is deleted at the end
# of the frame: freeing it here would first update every drawing made since the last free, which over a
# whole street adds up to seconds.
static func drop(node: Node) -> void:
	node.get_parent().remove_child(node)
	node.queue_free()

# Keep each movable part, its joints and its colliders independent. Only combine
# anonymous static primitives that share a parent and the same drawing rules.
static func batch_static(root: Node3D) -> void:
	var groups := {}
	var shell := root.get_parent() is RigidBody3D
	for child in root.get_children():
		if not child is MeshInstance3D or child.get_child_count() > 0:
			continue
		if not child.visible or child.material_overlay or child.visibility_range_end or child.visibility_range_begin:
			continue
		if child.name != &"MeshInstance3D" and not String(child.name).begins_with("@"):
			continue
		var shape := Vector2i.ZERO
		if child.mesh is CylinderMesh:
			var cylinder: CylinderMesh = child.mesh
			shape = Vector2i(cylinder.radial_segments, roundi(10000 * cylinder.top_radius / cylinder.bottom_radius))
		elif not child.mesh is BoxMesh:
			continue
		var finish: Material = child.material_override
		var painted: bool = finish is ShaderMaterial and finish.shader in [ENAMEL, ENAMEL_TWO_SIDED, CORROSION, CORROSION_TWO_SIDED] \
				and not finish.has_meta(&"house_dirt")
		if painted:
			finish = _batch_material(finish.shader, child.mesh is BoxMesh)
		# Group small fittings separately so distant shells can drop that detail.
		var extent: Vector3 = child.get_aabb().size
		var detail := shell and extent[extent.max_axis_index()] < 0.21
		var key := [finish, shape, painted, detail, child.cast_shadow, child.layers]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(child)
	for key: Array in groups:
		var nodes: Array = groups[key]
		if nodes.size() < 2:
			continue
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = key[2]
		batch.mesh = _batch_mesh(key[1])
		batch.instance_count = nodes.size()
		for i in nodes.size():
			var node: MeshInstance3D = nodes[i]
			var pose := node.transform
			if node.mesh is CylinderMesh:
				var r: float = node.mesh.bottom_radius
				pose.basis *= Basis.from_scale(Vector3(r, node.mesh.height, r))
			else:
				pose.basis *= Basis.from_scale(node.mesh.size)
			batch.set_instance_transform(i, pose)
			if batch.use_custom_data:
				var finish := node.material_override as ShaderMaterial
				batch.set_instance_custom_data(i, finish.get_shader_parameter("paint"))
			drop(node)
		var group_node := MultiMeshInstance3D.new()
		group_node.multimesh = batch
		group_node.material_override = key[0]
		group_node.cast_shadow = key[4]
		group_node.layers = key[5]
		if key[3]:
			group_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			group_node.visibility_range_end = 12.0
			group_node.visibility_range_end_margin = 1.0
		root.add_child(group_node)

# Geometry builders accept these finish tags where they normally accept a tint.
# Only ferrous parts explicitly using this finish can corrode.
static func rust(hex: String, steel := false) -> String:
	return ("steel:" if steel else "enamel:") + hex

static func rust_material(hex: String, steel := false, box_face := false, two_sided := false) -> ShaderMaterial:
	var key := [hex, steel, box_face, two_sided]
	if not _materials.has(key):
		var finish := ShaderMaterial.new()
		finish.shader = CORROSION_TWO_SIDED if two_sided else CORROSION
		finish.set_shader_parameter("wear", WEAR)
		var paint := Color(hex)
		paint.a = 1.0 / 3.0 if steel else 0.0
		finish.set_shader_parameter("paint", paint)
		finish.set_shader_parameter("box_face", box_face)
		_materials[key] = finish
	return _materials[key]

# An instance may use the clean version of the same art, including pre-batched
# primitives and cached meshes with multiple surfaces. Leave source resources alone.
static func clean_salvage_finish(root: Node3D) -> void:
	for geometry: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if geometry.material_override:
			var finish := _without_corrosion(geometry.material_override)
			if finish != geometry.material_override:
				geometry.material_override = finish
		elif geometry is MeshInstance3D and geometry.mesh:
			for surface in geometry.mesh.get_surface_count():
				var source: Material = geometry.get_active_material(surface)
				var finish := _without_corrosion(source)
				if finish != source:
					geometry.set_surface_override_material(surface, finish)

static func _without_corrosion(source: Material) -> Material:
	var shader_source := source as ShaderMaterial
	if not shader_source:
		return source
	if _clean_finishes.has(shader_source):
		return _clean_finishes[shader_source]
	var finish: ShaderMaterial
	match shader_source.shader:
		CORROSION, CORROSION_TWO_SIDED:
			finish = ShaderMaterial.new()
			finish.shader = ENAMEL if shader_source.shader == CORROSION else ENAMEL_TWO_SIDED
			for parameter: StringName in [&"wear", &"paint", &"box_face", &"use_instance_finish"]:
				finish.set_shader_parameter(parameter, shader_source.get_shader_parameter(parameter))
		PRESSED_STEEL, PRESSED_STEEL_TWO_SIDED:
			if not shader_source.get_shader_parameter("corroded"):
				return source
			finish = shader_source.duplicate() as ShaderMaterial
			finish.set_shader_parameter("corroded", false)
		_:
			return source
	_clean_finishes[shader_source] = finish
	return finish

static func soil_furniture(root: Node3D, spec: Dictionary) -> void:
	var plain: bool = spec.get("material", "") in ["wood", "fabric", "ceramic"]
	# Sibling meshes get distinct offsets even when they share the same cushion or panel mesh.
	# Use build order, independent of world pose, renderer draw order and node names.
	var part := String(spec.object_id) + "/" + String(spec.key)
	var phase := int(part.hash() % 32)
	for geometry: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if geometry.material_override:
			var finish := _soiled(geometry.material_override, plain, phase)
			if finish:
				geometry.material_override = finish
		elif geometry is MeshInstance3D and geometry.mesh:
			for surface in geometry.mesh.get_surface_count():
				var finish := _soiled(geometry.get_active_material(surface), plain, phase)
				if finish:
					geometry.set_surface_override_material(surface, finish)
		phase = (phase + 7) % 32

static func furniture_finish_accepts(source: Material, plain: bool) -> bool:
	if source is ShaderMaterial:
		return source.shader in [FURNITURE_WOOD, FURNITURE_CLOTH, FURNITURE_LINEN]
	return (plain and source is StandardMaterial3D and source.metallic < 0.15 and source.roughness > 0.12
			and source.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not source.albedo_texture
			and source.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL
			and source.cull_mode == BaseMaterial3D.CULL_BACK and not source.vertex_color_use_as_albedo)

# Project in the load's coordinates so bands and boards share a pattern while the load moves.
static func soil_house_surface(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var wall: bool = spec.house_surface == 1
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var finish := mesh.material_override as ShaderMaterial
		if not finish or finish.shader not in [ENAMEL, CORROSION, FURNITURE_WOOD]:
			continue
		# Only the top face weathers. Leave roof ribs, eaves and the ceiling in their own finishes.
		# Placement previews also build art before it enters the scene tree.
		var pose := Transform3D.IDENTITY
		var node: Node3D = mesh
		while node != root:
			pose = node.transform * pose
			node = node.get_parent_node_3d()
		var bounds := pose * mesh.get_aabb()
		if wall and bounds.position.y + size.y * 0.5 >= 0.9:
			continue
		if not wall and (bounds.size.x < 0.17 or bounds.end.z < 0.0 and spec.kind == "roof"):
			continue
		house_dirt_on_mesh(mesh, spec, pose)

static func house_dirt_on_mesh(mesh: MeshInstance3D, spec: Dictionary, pose: Transform3D) -> void:
	if not spec.get("weathered", true) or not spec.has("house_surface"):
		return
	var seed := float(String(spec.key).hash() % 101) * 0.59
	var finish := mesh.material_override.duplicate() as ShaderMaterial
	if mesh.material_override is StandardMaterial3D:
		var cloth := mesh.material_override as StandardMaterial3D
		finish = ShaderMaterial.new()
		finish.shader = FURNITURE_WOOD
		finish.set_shader_parameter("wood_grain", false)
		finish.set_shader_parameter("honey", cloth.albedo_color)
		finish.set_shader_parameter("base_roughness", cloth.roughness)
		finish.set_shader_parameter("metalness", cloth.metallic)
		finish.set_shader_parameter("gloss", cloth.metallic_specular)
	finish.set_shader_parameter(&"house_dirt_u", Vector4(pose.basis.x.x, pose.basis.y.x, pose.basis.z.x, pose.origin.x))
	finish.set_shader_parameter(&"house_dirt_v", Vector4(pose.basis.x.y, pose.basis.y.y, pose.basis.z.y, pose.origin.y))
	finish.set_shader_parameter(&"house_dirt", Vector4(spec.size.x * 0.5, spec.size.y * 0.5, seed, spec.house_surface))
	# Each projection uses the dimensions of its own mesh.
	finish.set_meta(&"house_dirt", true)
	mesh.material_override = finish

static func _soiled(source: Material, plain: bool, phase: int) -> ShaderMaterial:
	if not furniture_finish_accepts(source, plain):
		return null
	var key := [source, phase]
	if _soiled_finishes.has(key):
		return _soiled_finishes[key]
	var finish: ShaderMaterial
	if source is ShaderMaterial:
		finish = source.duplicate() as ShaderMaterial
	else:
		var surface := source as StandardMaterial3D
		finish = ShaderMaterial.new()
		finish.shader = FURNITURE_WOOD
		finish.set_shader_parameter("wood_grain", false)
		finish.set_shader_parameter("honey", surface.albedo_color)
		finish.set_shader_parameter("base_roughness", surface.roughness)
		finish.set_shader_parameter("metalness", surface.metallic)
		finish.set_shader_parameter("gloss", surface.metallic_specular)
	finish.set_shader_parameter("furniture_dirt", Vector4(phase * 0.231, phase * 0.173, phase * 0.319, 1.0))
	_soiled_finishes[key] = finish
	return finish

static func material(hex: String, lit := false, box_face := false) -> Material:
	if hex.begins_with("steel:"):
		return rust_material(hex.trim_prefix("steel:"), true, box_face)
	if hex.begins_with("enamel:"):
		return rust_material(hex.trim_prefix("enamel:"), false, box_face)
	var key := hex + str(lit) + str(box_face)
	if not _materials.has(key):
		if lit:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(hex)
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_materials[key] = mat
		else:
			var finish := ShaderMaterial.new()
			finish.shader = ENAMEL
			finish.set_shader_parameter("wear", WEAR)
			# The alpha channel encodes the opaque material family in both the
			# uniform and MultiMesh paths. The shader makes the tint linear.
			var paint := Color(hex)
			paint.a = 0.0
			if hex in [STEEL, EDGE, "64777e", "587381", "b6b9ae", "9cb3b8", "abb5b3", "c8cbc2"]:
				paint.a = 1.0 / 3.0
			elif hex == RUBBER:
				paint.a = 2.0 / 3.0
			elif hex in ["193645", "133547"]:
				paint.a = 1.0
			finish.set_shader_parameter("paint", paint)
			finish.set_shader_parameter("box_face", box_face)
			_materials[key] = finish
	return _materials[key]

static func lamp(parent: Node3D, pos: Vector3, tint: String, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = Color(tint)
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.65
	light.light_specular = 0.45
	parent.add_child(light)

static func group(parent: Node, pos: Vector3, title: String) -> Node3D:
	var root := Node3D.new()
	root.name = title
	parent.add_child(root)
	root.position = pos
	return root

static func solid(parent: Node3D, size: Vector3, pos: Vector3, rot := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	parent.add_child(body)
	body.position = pos
	body.rotation_degrees = rot
	hitbox(body, size)
	return body

static func hitbox(body: CollisionObject3D, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)

static func mesh_node(parent: Node3D, mesh: Mesh, pos: Vector3, color: String, rot: Vector3, lit: bool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(color, lit, mesh is BoxMesh)
	parent.add_child(node)
	node.position = pos
	node.rotation_degrees = rot
	return node

# One mesh for each size: a graphics card holds only so many. Never resize a mesh these return.
static var _boxes: Dictionary[Vector3, BoxMesh] = {}
static var _drums: Dictionary[Vector4, CylinderMesh] = {}

static func box(parent: Node3D, size: Vector3, pos: Vector3, color: String, collision := false, rot := Vector3.ZERO, lit := false) -> MeshInstance3D:
	var mesh: BoxMesh = _boxes.get(size)
	if not mesh:
		mesh = BoxMesh.new()
		mesh.size = size
		_boxes[size] = mesh
	if collision:
		solid(parent, size, pos, rot)
	return mesh_node(parent, mesh, pos, color, rot, lit)

# A side outline in (z, y), convex and in order, drawn through from x0 to x1: slopes and raked
# fronts that boxes cannot make.
static func prism(parent: Node3D, outline: PackedVector2Array, x0: float, x1: float, color: String) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := Vector2.ZERO
	for point in outline:
		centre += point / outline.size()
	var middle := Vector3((x0 + x1) * 0.5, centre.y, centre.x)
	var faces: Array[PackedVector3Array] = []
	for x: float in [x0, x1]:
		var cap := PackedVector3Array()
		for point in outline:
			cap.append(Vector3(x, point.y, point.x))
		faces.append(cap)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		faces.append(PackedVector3Array([Vector3(x0, a.y, a.x), Vector3(x0, b.y, b.x),
				Vector3(x1, b.y, b.x), Vector3(x1, a.y, a.x)]))
	for face in faces:
		var normal := (face[1] - face[0]).cross(face[2] - face[0]).normalized()
		if normal.dot(face[0] - middle) < 0:
			normal = -normal
		for i in range(1, face.size() - 1):
			var corners := [face[0], face[i], face[i + 1]]
			# Godot's front faces wind clockwise.
			if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0:
				corners = [face[0], face[i + 1], face[i]]
			for point: Vector3 in corners:
				surface.set_normal(normal)
				surface.set_uv(Vector2(point.x + point.z, point.y) * 0.5)
				surface.add_vertex(point)
	return mesh_node(parent, surface.commit(), Vector3.ZERO, color, Vector3.ZERO, false)

# Reserve actual curved silhouettes for close-up housings. Remap the six
# vertices along each edge into two quarter rounds and a flat centre.
static func rounded_box(parent: Node3D, size: Vector3, pos: Vector3, color: String, radius: float) -> MeshInstance3D:
	var key := Vector4(size.x, size.y, size.z, radius)
	if not _rounded_meshes.has(key):
		var cube := BoxMesh.new()
		cube.subdivide_width = 4
		cube.subdivide_height = 4
		cube.subdivide_depth = 4
		var arrays := cube.get_mesh_arrays()
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var core := size * 0.5 - Vector3.ONE * radius
		for i in vertices.size():
			var point := vertices[i]
			var rim := ((point.abs() - Vector3.ONE * 0.1) / 0.4).max(Vector3.ZERO)
			normals[i] = (point.sign() * rim).normalized()
			vertices[i] = point.sign() * core + normals[i] * radius
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TANGENT] = null
		var surface := ArrayMesh.new()
		surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_rounded_meshes[key] = surface
	return mesh_node(parent, _rounded_meshes[key], pos, color, Vector3.ZERO, false)

static func drum(parent: Node3D, radius: float, length: float, pos: Vector3, color: String, rot := Vector3.ZERO, sides := 20, taper := 1.0) -> MeshInstance3D:
	var key := Vector4(radius, length, sides, taper)
	var mesh: CylinderMesh = _drums.get(key)
	if not mesh:
		mesh = CylinderMesh.new()
		mesh.radial_segments = sides
		mesh.rings = 0
		mesh.top_radius = radius * taper
		mesh.bottom_radius = radius
		mesh.height = length
		_drums[key] = mesh
	return mesh_node(parent, mesh, pos, color, rot, false)

# For many equal things that differ only in size, such as blades of grass: all of them share one unit
# drum and the node's scale is the size. batch_static draws them as instances of it.
static func sized_drum(parent: Node3D, radius: float, length: float, pos: Vector3, color: String, rot := Vector3.ZERO, sides := 20, taper := 1.0) -> MeshInstance3D:
	var node := drum(parent, 1.0, 1.0, pos, color, rot, sides, taper)
	node.scale = Vector3(radius, length, radius)
	return node

static func label(parent: Node3D, caption: String, pos: Vector3, height: float, color := "ffffff", yaw := 0.0) -> Label3D:
	var node := Label3D.new()
	node.text = caption
	node.font_size = 64
	node.pixel_size = height / 64.0
	node.modulate = Color(color)
	node.outline_size = 0
	node.rotation_degrees.y = yaw
	parent.add_child(node)
	node.position = pos
	return node

extends RefCounted

# Picks the drawing for a vehicle part. Drawings and solid boxes use the car's axes;
# this turns them into the part's own.
const Mesh3 := preload("res://scripts/vehicles/car_mesh.gd")
const Body := preload("res://scripts/vehicles/car_body_art.gd")
const Inside := preload("res://scripts/vehicles/car_inside_art.gd")
const Kept := preload("res://scripts/vehicles/car_parts_art.gd")
const Mining := preload("res://scripts/vehicles/mining_truck_art.gd")
# The pump comes from the appliance library, with its drawing.
const PUMP := "generic_pump"
const PumpArt := preload("res://scripts/salvage/device_module_art.gd")
# These are drawn about their own middle, so another model can use them anywhere.
const OWN := ["battery_pack", "drive_unit", "charger", "driving_computer", "cooling_fan", "wheel"]
# Shut inside the car, where a shadow of their own is never seen.
const INSIDE := ["battery_pack", "drive_unit", "charger", "driving_computer", "cooling_fan", "front_seat",
	"rear_bench", "carpet", "dash_cover"]

static var _arrays: Dictionary[PrimitiveMesh, Array] = {}

# Where the part sits on the car.
static func pose(spec: Dictionary) -> Transform3D:
	return Transform3D(spec.object_basis, spec.origin).affine_inverse() * Transform3D(spec.basis, spec.center)

static func _to_part(spec: Dictionary) -> Transform3D:
	var at := pose(spec)
	if spec.vehicle_part in OWN or spec.vehicle_part in Mining.OWN:
		return Transform3D(at.basis.inverse(), Vector3.ZERO)
	return at.affine_inverse()

static func build(root: Node3D, spec: Dictionary) -> void:
	if spec.vehicle_part == PUMP:
		var pump := spec.duplicate()
		pump.module = PUMP
		PumpArt.build(root, pump)
		return
	var space := Geo.group(root, Vector3.ZERO, "CarSpace")
	space.transform = _to_part(spec)
	var mesh := Mesh3.new()
	var at := pose(spec)
	var id: String = spec.vehicle_part
	if id in Kept.PARTS:
		Kept.draw(mesh, id)
	elif id in Inside.PARTS:
		Inside.draw(mesh, id, signf(at.origin.x))
	elif id in Mining.PARTS:
		Mining.draw(mesh, id, at.origin, space)
	else:
		Body.draw(mesh, id, signf(at.origin.x))
	mesh.commit(space)

# The seats under the fasteners join the part's own mesh, and each head becomes one mesh
# of its own, so that it still turns and lights up alone.
static func finish(part: ScrapComponent) -> void:
	for head in part.bolts:
		_merge(head)
	# The pump keeps the appliance library's own finishes.
	if part.data.vehicle_part == PUMP:
		return
	var body := _merge(part.shell)
	if part.data.vehicle_part in INSIDE:
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Their fasteners are only worth drawing from close by: the tool reaches 3 m.
		for head in part.bolts:
			for mesh: MeshInstance3D in head.find_children("*", "MeshInstance3D", true, false):
				mesh.visibility_range_end = 5.0
				mesh.visibility_range_end_margin = 0.5
		# Taken out, it throws one again. Its drawing moves once, when first picked up.
		part.shell.tree_entered.connect(func() -> void:
			body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON, CONNECT_ONE_SHOT)

# Generating a shape's corners takes far longer than looking them up, and the heads share their shapes.
static func _shared_arrays(mesh: PrimitiveMesh) -> Array:
	if not _arrays.has(mesh):
		_arrays[mesh] = mesh.get_mesh_arrays()
	return _arrays[mesh]

# All the painted shapes under a node, as one mesh on that node. Glass stays apart.
static func _merge(root: Node3D) -> MeshInstance3D:
	var mesh := Mesh3.new()
	var glass := Mesh3.material(true)
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var own := node.material_override as ShaderMaterial
		# Cloth keeps its own weave.
		if node.material_override == glass or (own and own != Mesh3.material(false)
				and own.get_shader_parameter("paint") == null):
			continue
		var pose := node.transform
		var parent := node.get_parent() as Node3D
		while parent != root:
			pose = parent.transform * pose
			parent = parent.get_parent() as Node3D
		var color: Variant = null
		if node.material_override != Mesh3.material(false):
			color = (node.material_override as ShaderMaterial).get_shader_parameter("paint")
		var arrays: Array = _shared_arrays(node.mesh) if node.mesh is PrimitiveMesh else node.mesh.surface_get_arrays(0)
		mesh.add(arrays, pose, color)
		Geo.drop(node)
	return mesh.commit(root)

# Only steel, glass and cushions are solid, so what is behind an opening stays in reach.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	var id: String = spec.vehicle_part
	var side := signf(pose(spec).origin.x)
	var boxes: Array[AABB]
	if id == PUMP:
		return [AABB(spec.size * -0.5, spec.size)]
	if id in Kept.PARTS:
		boxes = Kept.sections(id)
	elif id in Inside.PARTS:
		boxes = Inside.sections(id, side)
	elif id in Mining.PARTS:
		boxes = Mining.sections(id, pose(spec).origin)
	else:
		boxes = Body.sections(id, side)
	var to_part := _to_part(spec)
	var result: Array[AABB] = []
	for box in boxes:
		result.append(to_part * box)
	return result

static func between(from: Vector3, to: Vector3) -> AABB:
	return AABB(from.min(to), (to - from).abs())

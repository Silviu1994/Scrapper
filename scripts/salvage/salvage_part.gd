class_name SalvagePart
extends StaticBody3D

var part_id: String
var definition: PartDefinition
var remaining: float
var removed := false
var outline: Node3D
var joint: Node3D
var prerequisites: Array[SalvagePart] = []
var components: Array[String] = []
var vehicle_id := ""

func configure(id: String, data: PartDefinition) -> void:
	part_id = id
	name = id
	definition = data
	remaining = data.durability
	collision_layer = 2
	if data.kind == "structure":
		return # Site builders supply the meshes before finish_structure().
	var s := data.size
	Geo.hitbox(self, s)
	Geo.box(self, s, Vector3.ZERO, data.paint)
	var front := s.z / 2.0
	if data.kind == "plate":
		_panel(s)
	_build_connection(front)
	outline = Geo.group(self, Vector3(0, 0, front + 0.035), "Outline")
	for d in [-1, 1]:
		Geo.box(outline, Vector3(s.x, 0.022, 0.015), Vector3(0, d * s.y / 2, 0), "ffedb9", false, Vector3.ZERO, true)
		Geo.box(outline, Vector3(0.022, s.y, 0.015), Vector3(d * s.x / 2, 0, 0), "ffedb9", false, Vector3.ZERO, true)
	outline.hide()
	Geo.batch_static(self)

func _build_connection(front: float) -> void:
	joint = Geo.group(self, Vector3(0, 0, front + 0.06), "Attachment")
	if definition.connection == "weld":
		joint.position.z += 0.03
		Geo.box(joint, Vector3(0.39, 0.125, 0.04), Vector3.ZERO, Geo.DARK)
		Geo.box(joint, Vector3(0.35, 0.06, 0.05), Vector3.ZERO, Geo.ORANGE)
		for i in 5:
			Geo.box(joint, Vector3(0.04, 0.066, 0.06), Vector3(0.065 * (i - 2), 0, 0), "ffce72", false, Vector3(0, 0, 24), true)
		Geo.batch_static(joint)
	else:
		var axis := Vector3(90, 0, 0)
		var collar := Geo.drum(self, 0.145, 0.081, Vector3(0, 0, front + 0.021), Geo.RUBBER, axis)
		collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var seized := definition.connection == "seized"
		Geo.drum(joint, 0.116, 0.048, Vector3.ZERO, "209d9d" if seized else "f49829", axis, 6)
		Geo.box(joint, Vector3(0.132, 0.025, 0.012), Vector3(0, 0, 0.029), Geo.LIGHT if seized else "ffdf85", false, Vector3.ZERO, true)
		if seized:
			Geo.box(joint, Vector3(0.025, 0.132, 0.012), Vector3(0, 0, 0.03), Geo.LIGHT, false, Vector3.ZERO, true)
	for detail: GeometryInstance3D in joint.get_children():
		detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func on_connection(point: Vector3) -> bool:
	if not joint:
		return false
	var local := to_local(point)
	return local.z >= definition.size.z * 0.5 - 0.005 and Vector2(local.x, local.y).length() <= 0.21

# Short stitch welds on a fixed grid in each collider's own space. Nearby
# stitches share a joint, so a partially cut assembly can be reached from
# either side. Only the nearest stitch on the ray-hit face needs a marker.
const WELD_PITCH := 0.68
const WELD_REACH := 0.18

func _stitch(value: float, half: float) -> float:
	var edge := maxf(0, half - 0.08)
	return clampf(snappedf(value, WELD_PITCH), -edge, edge)

func target_weld(hit: Dictionary, marker: Node3D) -> bool:
	var body := shape_owner_get_owner(shape_find_owner(hit.shape)) as CollisionShape3D
	var point := body.to_local(hit.position)
	var normal: Vector3 = body.global_basis.inverse() * hit.normal
	var joint_point := Vector3.ZERO
	var tangent := Vector3.ZERO
	var length := 0.4
	if body.shape is BoxShape3D:
		var half: Vector3 = body.shape.size * 0.5
		var face := normal.abs().max_axis_index()
		var u := (face + 1) % 3
		var v := (face + 2) % 3
		joint_point[face] = signf(normal[face]) * half[face]
		joint_point[u] = _stitch(point[u], half[u])
		joint_point[v] = _stitch(point[v], half[v])
		var axis := u if half[u] > half[v] else v
		tangent[axis] = 1.0
		length = minf(length, 2.0 * (half[axis] - absf(joint_point[axis])))
		normal = Vector3.ZERO
		normal[face] = signf(joint_point[face])
	else:
		var tube := body.shape as CylinderShape3D
		if absf(normal.y) > 0.7:
			# End caps have concentric rings of short welds, including the hub.
			normal = Vector3.UP * signf(normal.y)
			var radial := Vector3(point.x, 0, point.z)
			var radius := _stitch(radial.length(), tube.radius)
			var spoke := _spoke(point, radius)
			joint_point = normal * (tube.height * 0.5) + spoke * radius
			tangent = spoke.cross(normal)
			length = minf(length, tube.radius * 1.8)
		else:
			normal = _spoke(point, tube.radius)
			joint_point = normal * tube.radius
			joint_point.y = _stitch(point.y, tube.height * 0.5)
			tangent = Vector3.UP
			length = minf(length, tube.height - 2.0 * absf(joint_point.y))
	var pose := Basis(tangent * maxf(0.05, length / 0.45), normal.cross(tangent), normal)
	marker.global_transform = body.global_transform * Transform3D(pose, joint_point + normal * 0.016)
	return point.distance_to(joint_point) <= WELD_REACH

func _spoke(point: Vector3, radius: float) -> Vector3:
	if radius == 0:
		return Vector3.BACK
	var step := PI * 0.5 / maxf(1, roundf(PI * 0.5 * radius / WELD_PITCH))
	var angle := snappedf(atan2(point.x, point.z), step)
	return Vector3(sin(angle), 0, cos(angle))

func update_connection() -> void:
	if not joint:
		return
	var fraction := remaining / definition.durability
	if definition.connection == "weld":
		joint.scale.x = maxf(0.01, fraction)
	else:
		joint.rotation.z = (1.0 - fraction) * TAU * 2.0

func finish_structure() -> void:
	# Match the authored shapes before batching. Every collider belongs to this
	# body, so a cut or save restore removes the trim and collision together.
	var bounds := AABB()
	for child in get_children():
		if not child is MeshInstance3D:
			continue
		var box_bounds: AABB = child.transform * child.mesh.get_aabb()
		bounds = bounds.merge(box_bounds) if bounds.has_volume() else box_bounds
		var shape := CollisionShape3D.new()
		if child.mesh is BoxMesh:
			var box := BoxShape3D.new()
			box.size = child.mesh.size
			shape.shape = box
		elif child.mesh is CylinderMesh:
			var cylinder := CylinderShape3D.new()
			cylinder.height = child.mesh.height
			cylinder.radius = maxf(child.mesh.bottom_radius, child.mesh.top_radius)
			shape.shape = cylinder
		else:
			assert(false, "Unsupported wreck mesh on " + part_id)
		shape.transform = child.transform
		add_child(shape)
	assert(bounds.has_volume(), "Empty part " + part_id)
	definition.size = bounds.size
	var center := bounds.get_center()
	position += basis * center
	for child: Node3D in get_children():
		child.position -= center
	Geo.batch_static(self)

func _panel(s: Vector3) -> void:
	var front := s.z / 2.0
	for side in [-1.0, 1.0]:
		Geo.box(self, Vector3(0.055, s.y, 0.045), Vector3(side * (s.x / 2 - 0.06), 0, front), Geo.DARK)
		for y in [-0.39, 0.39]:
			var bolt := Vector3(side * (s.x / 2 - 0.17), y * s.y, front)
			Geo.drum(self, 0.056, 0.024, bolt, Geo.DARK, Vector3(90, 0, 0), 10)
			Geo.drum(self, 0.038, 0.041, bolt+Vector3.BACK*0.01, Geo.EDGE, Vector3(90, 0, 0), 6)
	if s.y > 0.8:
		for i in 4:
			var lip := Vector3(0, -s.y * 0.31 + i * 0.087, front)
			Geo.box(self, Vector3(s.x * 0.53, 0.052, 0.027), lip, Geo.RUBBER)
			Geo.box(self, Vector3(s.x * 0.54, 0.021, 0.05), lip+Vector3(0,0.026,0.012), Geo.STEEL,false,Vector3(16,0,0))
	var caption := part_id.right(2) if definition.tier == 1 else "T2"
	var label := Geo.label(self, caption, Vector3(0, s.y*0.26, front + 0.006) if s.y > 0.8 else Vector3(0.3, 0, front + 0.006), 0.3 if s.y > 0.8 else 0.19, "fff6da")
	label.outline_size = 3
	label.outline_modulate = Color("5e3827")

func highlight(tier: int) -> void:
	var color := "ffedb9" if locked_reason(tier).is_empty() else "8fd1e2"
	if definition.kind == "structure":
		var overlay := ShaderMaterial.new()
		overlay.shader = preload("res://data/materials/structure_highlight.gdshader")
		overlay.set_shader_parameter("tint", Color(color))
		_set_overlay(overlay)
		return
	for edge: MeshInstance3D in outline.get_children():
		edge.material_override = Geo.material(color, true)
	outline.show()

func unhighlight() -> void:
	if outline:
		outline.hide()
	else:
		_set_overlay(null)

func _set_overlay(overlay: Material) -> void:
	for child in get_children():
		if child is MeshInstance3D or child is MultiMeshInstance3D:
			child.material_overlay = overlay

func locked_reason(tier: int) -> String:
	if part_id.begins_with("Fence") and not prerequisites.is_empty() and prerequisites[0].removed:
		var owner_manager := get_parent() as SalvageManager
		if owner_manager and not owner_manager.state.block_exited:
			return "Walk through the exit gate first"
	if not prerequisites.is_empty() and not prerequisites[0].removed:
		if prerequisites[0].definition.kind == "gate":
			return "Dismantle the exit gate first"
		if prerequisites[0].definition.kind == "latch":
			return "Remove the teal gate lock first"
	if definition.kind == "structure":
		if not components.is_empty():
			var line := (get_parent() as SalvageManager).state.line
			for id in components:
				if line.catalog.has(id) and not line.detached(id):
					return "Remove %s first" % line.catalog[id].title
		if tier < definition.tier:
			return "Requires powered cutter"
		for part in prerequisites:
			if not part.removed:
				var title := part.definition.title
				if part.definition.kind != "structure":
					title += " " + part.part_id.right(2)
				return "Remove %s first" % title.to_lower()
		return ""
	var needed: PackedStringArray = []
	for part in prerequisites:
		if not part.removed:
			needed.append(part.part_id.right(2))
	if not needed.is_empty():
		var kind := prerequisites[0].definition.kind
		return "Remove %s%s %s first" % [kind, "s" if needed.size() > 1 else "", " + ".join(needed)]
	return "Requires powered cutter" if tier < definition.tier else ""

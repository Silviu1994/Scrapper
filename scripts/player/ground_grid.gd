extends RefCounted

# A two-metre guide centred on the snapped placement origin. It has no body,
# so it cannot block the placement ray or collision queries.
static func add_to(parent: Node3D) -> MeshInstance3D:
	var vertices := PackedVector3Array()
	for i in range(-10, 11):
		var offset := float(i) * 0.1
		vertices.append_array(PackedVector3Array([Vector3(offset, 0.025, -1), Vector3(offset, 0.025, 1),
				Vector3(-1, 0.025, offset), Vector3(1, 0.025, offset)]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.55, 0.95, 0.9, 0.7)
	var guide := MeshInstance3D.new()
	guide.mesh = mesh
	guide.material_override = material
	guide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(guide)
	return guide

extends RefCounted

# Cuts a load on its way into the scrapper: every surface of the disposable feed visual
# gets a copy of its finish that stops drawing behind the plane.
const FEED_SHADER := preload("res://data/materials/shredder_feed.gdshader")
const FEED_ENAMEL := preload("res://data/materials/shredder_enamel.gdshader")
const FEED_RUST := preload("res://data/materials/shredder_rust.gdshader")

static func clip(surfaces: Array[GeometryInstance3D], plane: Vector4) -> void:
	var materials := {}
	for geometry in surfaces:
		if geometry.material_override:
			geometry.material_override = _material(geometry.material_override, plane, materials)
		elif geometry is MeshInstance3D and geometry.mesh:
			for i in geometry.mesh.get_surface_count():
				geometry.set_surface_override_material(i, _material(geometry.get_active_material(i), plane, materials))
		elif geometry is MultiMeshInstance3D and geometry.multimesh.mesh:
			var instances := geometry.multimesh.duplicate() as MultiMesh
			var mesh := instances.mesh.duplicate() as Mesh
			for i in mesh.get_surface_count():
				mesh.surface_set_material(i, _material(mesh.surface_get_material(i), plane, materials))
			instances.mesh = mesh
			geometry.multimesh = instances

static func _material(source: Material, plane: Vector4, materials: Dictionary) -> ShaderMaterial:
	if materials.has(source):
		return materials[source]
	var clipped := ShaderMaterial.new()
	if source is ShaderMaterial and source.shader in [Geo.ENAMEL, Geo.ENAMEL_TWO_SIDED, Geo.CORROSION, Geo.CORROSION_TWO_SIDED]:
		clipped.shader = FEED_RUST if source.shader in [Geo.CORROSION, Geo.CORROSION_TWO_SIDED] else FEED_ENAMEL
		for parameter: StringName in [&"wear", &"paint", &"box_face", &"use_instance_finish"]:
			clipped.set_shader_parameter(parameter, source.get_shader_parameter(parameter))
	else:
		clipped.shader = FEED_SHADER
		if source is BaseMaterial3D:
			clipped.set_shader_parameter("color", source.albedo_color)
			clipped.set_shader_parameter("albedo_texture", source.albedo_texture)
			clipped.set_shader_parameter("roughness", source.roughness)
			clipped.set_shader_parameter("metallic", source.metallic)
			clipped.set_shader_parameter("unshaded", source.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)
	clipped.set_shader_parameter("clip_plane", plane)
	materials[source] = clipped
	return clipped

extends RefCounted

const CREAM := "c9ac89"
const IRON := "494641"
const STEEL := "99938a"
static var _finishes: Dictionary = {}

static func metal(mesh: MeshInstance3D, color: String, opening := 0.0, small_part := false,
		opening_y := 0.0, corroded := true, two_sided := false) -> void:
	var bounds := mesh.get_aabb()
	var cylinder := mesh.mesh is CylinderMesh
	var key := [bounds, color, opening, cylinder, small_part, opening_y, corroded, two_sided]
	if not _finishes.has(key):
		var finish := ShaderMaterial.new()
		finish.shader = Geo.PRESSED_STEEL_TWO_SIDED if two_sided else Geo.PRESSED_STEEL
		finish.set_shader_parameter("tint", Color(color))
		finish.set_shader_parameter("wear", Geo.WEAR)
		finish.set_shader_parameter("steel", color != CREAM)
		finish.set_shader_parameter("corroded", corroded)
		finish.set_shader_parameter("half_size", bounds.size * 0.5)
		finish.set_shader_parameter("center", bounds.get_center())
		finish.set_shader_parameter("opening", opening)
		finish.set_shader_parameter("cylindrical", cylinder)
		finish.set_shader_parameter("small_part", small_part)
		finish.set_shader_parameter("opening_y", opening_y)
		_finishes[key] = finish
	mesh.material_override = _finishes[key]

static func plate(root: Node3D, size: Vector3, pos: Vector3, color: String, radius: float) -> void:
	metal(Geo.rounded_box(root, size, pos, color, radius), color)

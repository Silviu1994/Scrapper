extends RefCounted

const Rails := preload("res://scripts/salvage/seating_frame_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
static var _frames: Dictionary[Vector3, ArrayMesh] = {}
static var _panels: Dictionary[Vector3, ArrayMesh] = {}
static var _backing: ShaderMaterial

# Draw the bed from the same sections as its collision. Each size shares
# a welded frame mesh, while the actual screw seats belong to this mount.
static func build(root: Node3D, spec: Dictionary, sections: Array[AABB]) -> void:
	var size: Vector3 = spec.size
	if not _frames.has(size):
		_frames[size] = _make_frame(sections)
	var frame := MeshInstance3D.new()
	frame.name = "BedFrame"
	frame.mesh = _frames[size]
	root.add_child(frame)
	for hole: Vector3 in spec.get("holes", []):
		# The head sits 3 mm beyond the post. Leave the bore on the
		# steel when the player takes the board away.
		Geo.drum(root, 0.01, 0.003, hole, "161515", Vector3(90, 0, 0), 16)
	var end := sections[7]
	var tag := end.get_center() + Vector3.BACK * (end.size.z * 0.5 + 0.001)
	tag.x = end.size.x * 0.5 - 0.10
	Sol.tag(root, tag, 0.094, "B2" if size.x > 1.2 else "B1")

static func _make_frame(sections: Array[AABB]) -> ArrayMesh:
	var steel := Rails._surface(Rails._metal("403c39", 0.38, 0.4))
	var brass := Rails._surface(Rails._metal("d7a364", 0.68, 0.33))
	for i in 4:
		_leg(steel, brass, sections[i], true)
	# Two side rails, the head and foot rails, then seven transverse slats.
	for i in range(4, 15):
		Rails._rail(steel, sections[i])
	if sections.size() > 15:
		# The centre beam touches the underside of all seven slats.
		Rails._rail(steel, sections[15])
		_leg(steel, brass, sections[16], false)
	return _mesh([steel, brass])

static func _leg(steel: SurfaceTool, brass: SurfaceTool, post: AABB, capped: bool) -> void:
	var foot := post.get_center() - Vector3.UP * (post.size.y * 0.5)
	var height := post.size.y
	var top := height - 0.012 if capped else height
	# The tube reaches its full width before the rails meet it. Both
	# headboard screws on each rear leg seat against that straight face.
	Rails._sweep(steel, foot, Vector3.UP, [
		Vector4(0, 0.015, 0.015, 0), Vector4(0.004, 0.017, 0.017, 0),
		Vector4(0.04, 0.017, 0.017, 0), Vector4(0.23, 0.03, 0.03, 0),
		Vector4(top, 0.03, 0.03, 0)])
	Rails._bar(brass, foot + Vector3.UP * 0.029, Vector3.UP, 0.036, 0.04, 0.04)
	if capped:
		Rails._sweep(brass, foot, Vector3.UP, [
			Vector4(top - 0.003, 0.028, 0.028, 0), Vector4(top, 0.03, 0.03, 0),
			Vector4(top + 0.007, 0.03, 0.03, 0), Vector4(height, 0.024, 0.024, 0)])

static func _wood(honey: String, grain: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Rails.WOOD
	mat.set_shader_parameter("honey", Color(honey))
	mat.set_shader_parameter("grain_color", Color(grain))
	return mat

# The separate board is turned 180 degrees in the recipe. Local +Z is
# the flat back against the posts and -Z faces the mattress.
static func headboard(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	if not _backing:
		_backing = _wood("744025", "3e2219")
	var backing := Vector3(size.x, size.y, size.z - 0.008)
	Geo.rounded_box(root, backing, Vector3.BACK * 0.004, "744025", 0.01).material_override = _backing
	if not _panels.has(size):
		_panels[size] = _make_panel(size)
	var panel := MeshInstance3D.new()
	panel.name = "FlutedWalnut"
	panel.mesh = _panels[size]
	root.add_child(panel)

static func _make_panel(size: Vector3) -> ArrayMesh:
	var rim := Rails._surface(_wood("9c5630", "542a14"))
	var flutes := Rails._surface(_wood("b77546", "633319"))
	var brass := Rails._surface(Rails._metal("d7a364", 0.68, 0.33))
	var face := -size.z * 0.5
	var border := 0.042
	var inside := Vector2(size.x, size.y) - Vector2.ONE * (border * 2)
	# Continuous horizontal grain on the cap and sill, upright on the
	# stiles. The relief lies inside the original 30 mm board thickness.
	for side: int in [-1, 1]:
		var rail := Vector3(0, side * (size.y - border) * 0.5, face + 0.006)
		Rails._bar(rim, rail, Vector3.RIGHT, size.x - 0.012, border, 0.012)
		var stile := Vector3(side * (size.x - border) * 0.5, 0, face + 0.006)
		Rails._bar(rim, stile, Vector3.UP, inside.y, 0.012, border)
	var inset := Vector3(0, inside.y * 0.5 + 0.008, face + 0.001)
	Rails._bar(brass, inset, Vector3.RIGHT, inside.x, 0.004, 0.002)
	# Equal spacing and full-width ribs at either edge on both bed sizes.
	var count := roundi(inside.x / 0.046)
	var pitch := inside.x / count
	for i in count:
		var x := (i + 0.5) * pitch - inside.x * 0.5
		Rails._bar(flutes, Vector3(x, 0, face + 0.007), Vector3.UP,
				inside.y - 0.004, 0.01, pitch - 0.003)
	return _mesh([rim, flutes, brass])

static func _mesh(surfaces: Array[SurfaceTool]) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for tool in surfaces:
		tool.generate_normals()
		tool.index()
		tool.commit(mesh)
	return mesh

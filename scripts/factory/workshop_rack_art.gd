extends RefCounted

const Slots := preload("res://scripts/factory/workshop_slots.gd")
const WIDTH := Slots.WIDTH
const DEPTH := Slots.FRAME_DEPTH
const POST_X := WIDTH * 0.5 + 0.02
const RackArt := preload("res://scripts/salvage/rack_art.gd")
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const INK := Sol.INK
const AMBER := "efa035"
const TEAL := "349c92"
# The one cast ingot: width, height and length. Its length runs along Z.
const INGOT_SIZE := Vector3(0.30, 0.15, 0.60)
const PILE_PITCH := 0.32

static var _casting: ArrayMesh

# Local +Z faces the aisle. Preserve the 2 m clear span and extend the
# standard side frames in depth to match the workshop's 80 cm shelves.
static func build(root: Node3D, iron: bool, heights: PackedFloat32Array) -> void:
	var accent := AMBER if iron else TEAL
	var light := "ffbf6c" if iron else "94ffed"
	var frame := Geo.group(root, Vector3.ZERO, "Racking")
	for side: int in [-1, 1]:
		var post := Geo.group(frame, Vector3(POST_X * side, 1, 0), "Upright")
		post.scale.z = DEPTH / 0.60
		RackArt.build(post, {"kind": "rack_side"})
		Geo.batch_static(post)
		# Extend the uprights to carry the illuminated header.
		Geo.box(frame, Vector3(0.04, 0.20, DEPTH), Vector3(POST_X * side, 2.10, 0), Geo.STEEL)
		Geo.box(frame, Vector3(0.04, 0.18, 0.02), Vector3(POST_X * side, 2.10, 0.39), accent)
	Geo.box(frame, Vector3(WIDTH, 2.20, 0.012), Vector3(0, 1.10, -0.394), INK)
	# Flush pressed panels behind the deepest stock. The first 15 U stay clear.
	for i in 4:
		var x := (i - 1.5) * 0.5
		Finish.plate(frame, Vector3(0.487, 2.04, 0.018), Vector3(x, 1.16, -0.389), Finish.CREAM, 0.009)
		for side in [-1, 1]:
			Geo.box(frame, Vector3(0.017, 1.97, 0.006), Vector3(x + side * 0.193, 1.16, -0.38), Finish.STEEL)
	Finish.plate(frame, Vector3(WIDTH, 0.14, 0.74), Vector3(0, 0.07, 0), Finish.IRON, 0.018)
	for slot in 16:
		Geo.box(frame, Vector3(0.082, 0.046, 0.01), Vector3((slot - 7.5) * 0.12, 0.067, 0.37), Geo.RUBBER)
	_header(frame, iron, light)
	for row in heights.size():
		_plate(frame, heights[row], row, iron, accent, light)
	Geo.batch_static(frame)

static func _header(frame: Node3D, iron: bool, light: String) -> void:
	var center := Vector3(0, 2.29, 0)
	Geo.box(frame, Vector3(WIDTH + 0.08, 0.18, 0.78), center, INK)
	Finish.plate(frame, Vector3(WIDTH + 0.066, 0.172, 0.032), center + Vector3(0, 0, 0.384), Finish.CREAM, 0.015)
	Geo.box(frame, Vector3(WIDTH - 0.04, 0.009, 0.055), center + Vector3(0, -0.086, 0.35), light, false, Vector3.ZERO, true)
	Geo.label(frame, "IRON INGOTS" if iron else "COMPONENTS", center + Vector3(0, 0, 0.406), 0.124, INK)
	Geo.box(frame, Vector3(0.222, 0.124, 0.008), center + Vector3(-0.87, 0, 0.401), INK)
	Geo.label(frame, "03" if iron else "04", center + Vector3(-0.87, 0, 0.411), 0.109, light)
	for bar in 3:
		Geo.box(frame, Vector3(0.041, 0.09, 0.008), center + Vector3(0.794 + bar * 0.07, 0, 0.401),
			Sol.ORANGE, false, Vector3(0, 0, -26))

static func _plate(frame: Node3D, height: float, row: int, iron: bool, accent: String, light: String) -> void:
	# Only the bottom component deck extends into the aisle. Steel runners
	# and two outboard feet carry the extra depth of an industrial motor.
	var extension := Slots.EXTENSION if not iron and row == 0 else 0.0
	var plate := Geo.group(frame, Vector3(0, height - 0.03, extension * 0.5), "Plate")
	RackArt.build(plate, {"kind": "shelf", "size": Vector3(WIDTH, 0.06, DEPTH - 0.016 + extension)})
	Geo.batch_static(plate)
	if extension > 0:
		for side: int in [-1, 1]:
			var x := 0.93 * side
			Geo.box(frame, Vector3(0.13, 0.10, 0.12), Vector3(x, 0.05, 0.60), Geo.STEEL)
			Geo.box(frame, Vector3(0.13, 0.04, 0.32), Vector3(x, 0.12, 0.53), Geo.DARK)
			Geo.box(frame, Vector3(0.13, 0.035, 0.01), Vector3(x, 0.12, 0.694), AMBER)
	# Flush wear strip and shelf index. Leave the entire upper surface free.
	var lip := Vector3(0, height - 0.03, DEPTH * 0.5 - 0.005 + extension)
	Geo.box(frame, Vector3(1.68, 0.042, 0.01), lip + Vector3(0, -0.003, -0.005), INK)
	Geo.box(frame, Vector3(1.68, 0.012, 0.01), lip + Vector3(0, -0.024, 0), accent)
	Geo.label(frame, "%s%d" % ["A" if iron else "B", row + 1], lip + Vector3(-0.764, 0, 0.003), 0.04, light)
	for side: int in [-1, 1]:
		for x: float in [0.87, 0.95]:
			Geo.drum(frame, 0.016, 0.009, lip + Vector3(side * x, -0.001, 0), Geo.DARK, Vector3(90, 0, 0), 6)
	if not iron:
		Geo.label(frame, "%d U" % Slots.COLUMNS, lip + Vector3(0.75, 0, 0.003), 0.04, light)
	else:
		for column in range(-2, 3):
			Geo.box(frame, Vector3(0.012, 0.024, 0.005), lip + Vector3(PILE_PITCH * column, 0, 0.001), light)

static func ingot(root: Node3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = ingot_mesh()
	root.add_child(instance)
	return instance

# One cached surface for both carried bars and MultiMesh shelf stacks.
# The tapered casting measures 60 x 30 x 15 cm with its pivot at the base.
static func ingot_mesh() -> ArrayMesh:
	if _casting:
		return _casting
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var base := _rim(0.012, 0)
	var foot := _rim(0, 0.015)
	var shoulder := _rim(0.022, 0.128)
	var top := _rim(0.045, INGOT_SIZE.y)
	_band(mesh, base, foot, Color("465058"))
	_band(mesh, foot, shoulder, Color("8c9ba1"))
	_band(mesh, shoulder, top, Color("c0c9ca"))
	for i in base.size():
		mesh.set_color(Color("4a5357"))
		mesh.add_vertex(Vector3.ZERO)
		mesh.add_vertex(base[i])
		mesh.add_vertex(base[i - 1])
		mesh.set_color(Color("a0afb4"))
		mesh.add_vertex(Vector3.UP * INGOT_SIZE.y)
		mesh.add_vertex(top[i - 1])
		mesh.add_vertex(top[i])
	_stamp(mesh)
	mesh.generate_normals()
	mesh.index()
	var metal := StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.vertex_color_is_srgb = true
	metal.metallic = 0.43
	metal.roughness = 0.47
	mesh.set_material(metal)
	_casting = mesh.commit()
	return _casting

static func _rim(inset: float, y: float) -> PackedVector3Array:
	var x := INGOT_SIZE.x * 0.5 - inset
	var z := INGOT_SIZE.z * 0.5 - inset
	var c := 0.018
	return PackedVector3Array([
		Vector3(x - c, y, -z), Vector3(x, y, -z + c), Vector3(x, y, z - c), Vector3(x - c, y, z),
		Vector3(-x + c, y, z), Vector3(-x, y, z - c), Vector3(-x, y, -z + c), Vector3(-x + c, y, -z)])

static func _band(mesh: SurfaceTool, low: PackedVector3Array, high: PackedVector3Array, color: Color) -> void:
	mesh.set_color(color)
	for i in low.size():
		for p: Vector3 in [low[i - 1], low[i], high[i], low[i - 1], high[i], high[i - 1]]:
			mesh.add_vertex(p)

# Cast the Fe mark into the end face of the mesh, so every bar shows it to the aisle.
static func _stamp(mesh: SurfaceTool) -> void:
	mesh.set_color(Color("26333b"))
	for stroke: Rect2 in [
		Rect2(-4, 0, 1, 6), Rect2(-3, 5, 2.6, 1), Rect2(-3, 2.5, 2, 1),
		Rect2(0, 0, 1, 4), Rect2(1, 0, 2.7, 0.8), Rect2(1, 1.6, 2.7, 0.8),
		Rect2(1, 3.2, 2.7, 0.8), Rect2(2.8, 2.4, 0.9, 0.8)]:
		var a := stroke.position
		var b := stroke.end
		for p: Vector2 in [a, Vector2(a.x, b.y), b, a, b, Vector2(b.x, a.y)]:
			var y := 0.036 + p.y * 0.012
			mesh.add_vertex(Vector3(p.x * 0.012, y, INGOT_SIZE.z * 0.5 + 0.001 - (y - 0.015) * 0.195))

extends RefCounted

const Rails := preload("res://scripts/salvage/seating_frame_art.gd")
const Bed := preload("res://scripts/salvage/bed_frame_art.gd")
const Storage := preload("res://scripts/salvage/storage_art.gd")
const Wardrobe := preload("res://scripts/salvage/wardrobe_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const COVERS := ["96412e", "31645f", "c08a39", "415878", "7a7741", "af613e", "6e3540", "234451"]
static var _frames: Dictionary[Vector3, ArrayMesh] = {}
static var _cube := BoxMesh.new().get_faces()
static var _cloth := StandardMaterial3D.new()

# Turn the grain along the span of the board.
static func board(root: Node3D, size: Vector3) -> void:
	var shelf := Wardrobe._board(root, Vector3(size.y, size.x, size.z), Vector3.ZERO, Storage._walnut, 0.005)
	shelf.rotation.z = -PI * 0.5
	shelf.name = "WalnutShelf"

static func batten(root: Node3D, size: Vector3) -> void:
	var stop := Wardrobe._board(root, Vector3(size.y, size.x, size.z), Vector3.ZERO, Storage._walnut, 0.004)
	stop.rotation.z = PI * 0.5
	stop.name = "RearBatten"

static func frame(root: Node3D, spec: Dictionary, sections: Array[AABB]) -> void:
	var size: Vector3 = spec.size
	if not _frames.has(size):
		_frames[size] = _make_frame(sections)
	var steel := MeshInstance3D.new()
	steel.name = "ShelfFrame"
	steel.mesh = _frames[size]
	root.add_child(steel)
	for i in range(4, sections.size() - 2):
		var rail := sections[i].get_center()
		# Each shelf uses the same side-screw spacing. The recipe resolves it
		# in the last shelf's tabs, and each rail supplies the shelf height.
		for tab: Dictionary in spec.get("lid_tabs", []):
			if signf(tab.rim.x) != signf(rail.x):
				continue
			var point := Vector3(tab.rim.x, rail.y, tab.rim.z)
			var bore := Geo.drum(root, 0.009, 0.002, point, Sol.INK, Vector3(0, 0, 90), 16)
			bore.name = "ShelfBore" + str(root.get_child_count())
	for i in [-2, -1]:
		var crossbar := sections[i]
		for side: int in [-1, 1]:
			var point := Vector3(side * size.x * 0.3, crossbar.get_center().y, crossbar.end.z)
			var bore := Geo.drum(root, 0.008, 0.002, point, Sol.INK, Vector3(90, 0, 0), 16)
			bore.name = "BattenBore" + str(root.get_child_count())
	var lintel: AABB = sections.back()
	var tag := lintel.get_center() + Vector3.BACK * (lintel.size.z * 0.5 + 0.001)
	Sol.tag(root, tag, 0.106, "K1")

static func _make_frame(sections: Array[AABB]) -> ArrayMesh:
	var steel := Rails._surface(Wardrobe._steel)
	var brass := Rails._surface(Wardrobe._brass)
	for i in 4:
		var post := sections[i]
		var height := post.size.y
		var foot := post.get_center() - Vector3.UP * (height * 0.5)
		Rails._sweep(steel, foot, Vector3.UP, [
			Vector4(0, 0.014, 0.014, 0), Vector4(0.01, 0.016, 0.016, 0),
			Vector4(0.044, 0.016, 0.016, 0), Vector4(0.13, 0.02, 0.02, 0),
			Vector4(height - 0.01, 0.02, 0.02, 0)])
		Rails._bar(brass, foot + Vector3.UP * 0.034, Vector3.UP, 0.036, 0.039, 0.039)
		Rails._bar(brass, foot + Vector3.UP * (height - 0.006), Vector3.UP, 0.012, 0.04, 0.04)
	# Two short cross rails per shelf. A folded lip bears the weight of
	# each board. The four screws pass through the side rails into that board.
	for i in range(4, sections.size() - 2):
		var rail := sections[i]
		var at := rail.get_center()
		Rails._bar(steel, at, Vector3.BACK, rail.size.z + 0.02, rail.size.y, rail.size.x)
		var lip := at + Vector3(-signf(at.x) * 0.024, -0.02, 0)
		Rails._bar(brass, lip, Vector3.BACK, rail.size.z - 0.008, 0.01, 0.026)
	for i in [-2, -1]:
		Rails._rail(steel, sections[i])
	return Bed._mesh([steel, brass])

# Batch all jackets, pages and foil bands into one mesh per removable row.
# Object identity gives the two cases distinct, repeatable collections.
static func books(root: Node3D, spec: Dictionary) -> void:
	_cloth.vertex_color_use_as_albedo = true
	_cloth.roughness = 0.75
	var cloth := Rails._surface(_cloth)
	cloth.set_smooth_group(-1)
	var foil := Rails._surface(Wardrobe._brass)
	foil.set_smooth_group(-1)
	var mix := RandomNumberGenerator.new()
	mix.seed = hash(String(spec.get("object_id", "")) + String(spec.key))
	var half: Vector3 = spec.size * 0.5
	var low: bool = spec.key == "books_low"
	var start := -half.x if low else mix.randf_range(-0.15, -0.065)
	var limit := half.x - 0.246 if low else half.x
	var x := start
	while x < limit - 0.026:
		var width := minf(mix.randf_range(0.028, 0.053), limit - x)
		var height := mix.randf_range(0.218 if x == start else 0.176, half.y * 2)
		var depth := mix.randf_range(0.146, 0.176)
		var at := Vector3(x + width * 0.5, (height * 0.5) - half.y, half.z - depth * 0.5 - mix.randf_range(0.003, 0.018))
		_volume(cloth, foil, mix, Transform3D(Basis.IDENTITY, at), Vector3(width - 0.002, height, depth))
		x += width
	if low:
		var y := -half.y
		for i in mix.randi_range(2, 4):
			var thick := mix.randf_range(0.03, 0.041)
			var at := Vector3(half.x - 0.116, y + thick * 0.5, mix.randf_range(-0.008, 0.008))
			var pose := Transform3D(Basis(Vector3.BACK, PI * 0.5), at)
			_volume(cloth, foil, mix, pose, Vector3(thick, 0.224 - i * 0.011, 0.166))
			y += thick
	else:
		# Tilt until the lower right corner touches the board and the upper
		# right corner touches the neighbouring volume.
		var tilt := mix.randf_range(0.23, 0.49)
		var size := Vector3(0.038, 0.219, 0.157)
		var span := cos(tilt) * size.x + sin(tilt) * size.y
		var rise := sin(tilt) * size.x + cos(tilt) * size.y
		var at := Vector3(start + 0.001 - span * 0.5, -half.y + rise * 0.5, 0)
		_volume(cloth, foil, mix, Transform3D(Basis(Vector3.BACK, -tilt), at), size)
	var row := MeshInstance3D.new()
	row.name = "BoundVolumes"
	row.mesh = Bed._mesh([cloth, foil])
	root.add_child(row)

static func _volume(cloth: SurfaceTool, foil: SurfaceTool, mix: RandomNumberGenerator,
		pose: Transform3D, size: Vector3) -> void:
	var cover := Color(COVERS[mix.randi() % COVERS.size()]).srgb_to_linear()
	var half := size * 0.5
	cloth.set_color(Color("ebd5ac").srgb_to_linear())
	_block(cloth, pose, Vector3.ZERO, size - Vector3(0.005, 0.008, 0.012))
	cloth.set_color(cover)
	for side: int in [-1, 1]:
		var edge := Vector3.RIGHT * side * (half.x - 0.00125)
		_block(cloth, pose, edge, Vector3(0.0025, size.y, size.z))
	_block(cloth, pose, Vector3.BACK * (half.z - 0.003), Vector3(size.x - 0.005, size.y, 0.006))
	for side: int in [-1, 1]:
		var band := Vector3(0, side * (half.y - 0.015), half.z)
		_block(foil, pose, band, Vector3(size.x - 0.006, 0.003, 0.001))
	var plaque := Vector3(0, size.y * mix.randf_range(0.1, 0.23), half.z)
	cloth.set_color(cover.darkened(0.55))
	_block(cloth, pose, plaque, Vector3(size.x - 0.006, 0.035, 0.001))
	for i in 3:
		var line := plaque + Vector3(0, 0.007 * (i - 1), 0.001)
		_block(foil, pose, line, Vector3((size.x - 0.01) * mix.randf_range(0.54, 1.0), 0.0024, 0.001))

static func _block(tool: SurfaceTool, pose: Transform3D, center: Vector3, size: Vector3) -> void:
	for corner: Vector3 in _cube:
		tool.add_vertex(pose * (center + corner * size))

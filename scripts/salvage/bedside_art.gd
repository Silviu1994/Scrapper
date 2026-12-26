extends RefCounted

const Bed := preload("res://scripts/salvage/bed_frame_art.gd")
const Rails := preload("res://scripts/salvage/seating_frame_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
static var _frames: Dictionary[Vector3, ArrayMesh] = {}
static var _fronts: Dictionary[Vector3, ArrayMesh] = {}
static var _walnut: ShaderMaterial
static var _lining: ShaderMaterial

# Local Z is the thickness of the top. Leave the entire upper face clear.
static func top(root: Node3D, size: Vector3) -> void:
	if not _walnut:
		_walnut = Bed._wood("ac683c", "522916")
		_walnut.set_shader_parameter("vertical_grain", true)
	var board := Geo.rounded_box(root, size, Vector3.ZERO, "ac683c", 0.011)
	board.name = "BedsideTop"
	board.material_override = _walnut

static func frame(root: Node3D, spec: Dictionary, sections: Array[AABB]) -> void:
	var size: Vector3 = spec.size
	if not _frames.has(size):
		_frames[size] = _make_frame(sections)
	var chassis := MeshInstance3D.new()
	chassis.name = "BedsideFrame"
	chassis.mesh = _frames[size]
	root.add_child(chassis)
	for tab: Dictionary in spec.get("lid_tabs", []):
		Geo.drum(root, 0.009, 0.002, tab.rim, Sol.INK, Vector3(0, 0, 90), 12)
	var shelf := sections[8]
	var tag := Vector3(shelf.end.x - 0.066, shelf.get_center().y, shelf.end.z + 0.001)
	Sol.tag(root, tag, 0.075, "N1")

static func _make_frame(sections: Array[AABB]) -> ArrayMesh:
	var steel := Rails._surface(Rails._metal("403c39", 0.38, 0.4))
	var brass := Rails._surface(Rails._metal("d7a364", 0.68, 0.33))
	var shelf := sections[8]
	for i in 4:
		var post := sections[i]
		var foot := Vector3(post.get_center().x, post.position.y, post.get_center().z)
		# Full width at the shelf weld and both pairs of upper side rails.
		var rise := post.size.y
		Rails._sweep(steel, foot, Vector3.UP, [
			Vector4(0, 0.011, 0.011, 0), Vector4(0.026, 0.012, 0.012, 0),
			Vector4(shelf.position.y - foot.y, 0.02, 0.02, 0),
			Vector4(rise - 0.006, 0.02, 0.02, 0)])
		Rails._bar(brass, foot + Vector3.UP * 0.018, Vector3.UP, 0.025, 0.029, 0.029)
		Rails._bar(brass, foot + Vector3.UP * (rise - 0.004), Vector3.UP, 0.008, 0.04, 0.04)
	for i in [4, 5, 6, 7, 9]:
		Rails._rail(steel, sections[i])
	# Rolled steel shelf with a brass lip. The middle slats run between
	# the two side bearers, leaving narrow shadow gaps.
	var center := shelf.get_center()
	for side: int in [-1, 1]:
		var x := side * (shelf.size.x * 0.5 - 0.009)
		Rails._bar(steel, center + Vector3.RIGHT * x, Vector3.BACK, shelf.size.z, shelf.size.y, 0.022)
	var pitch := shelf.size.z / 8.0
	for i in 8:
		var at := center + Vector3.BACK * (i - 3.5) * pitch
		Rails._bar(steel, at, Vector3.RIGHT, shelf.size.x - 0.028, shelf.size.y, pitch - 0.002)
	var lip := center + Vector3.BACK * (shelf.size.z * 0.5 - 0.002)
	Rails._bar(brass, lip, Vector3.RIGHT, shelf.size.x - 0.036, 0.005, 0.005)
	return Bed._mesh([steel, brass])

static func drawer(root: Node3D, size: Vector3) -> void:
	if not _fronts.has(size):
		_fronts[size] = _make_front(size)
	var front := MeshInstance3D.new()
	front.name = "DrawerFront"
	front.mesh = _fronts[size]
	root.add_child(front)
	# The two cheeks sit directly on the runners. The bottom is let into
	# the sides, with the pale cut edges visible from above.
	if not _lining:
		_lining = Bed._wood("c98b54", "774426")
	var tray := Geo.group(root, Vector3.ZERO, "DrawerTray")
	var half := size * 0.5
	var depth := size.z - 0.04
	for side: int in [-1, 1]:
		var at := Vector3(side * (half.x - 0.015), -0.015, -0.02)
		_board(tray, Vector3(0.014, size.y - 0.03, depth), at)
	_board(tray, Vector3(size.x - 0.044, size.y - 0.03, 0.014), Vector3(0, -0.015, -half.z + 0.007))
	_board(tray, Vector3(size.x - 0.042, 0.012, depth - 0.014), Vector3(0, -half.y + 0.012, -0.013))

static func _board(root: Node3D, size: Vector3, at: Vector3) -> void:
	Geo.rounded_box(root, size, at, "c98b54", 0.002).material_override = _lining

static func _make_front(size: Vector3) -> ArrayMesh:
	var walnut := Rails._surface(Bed._wood("93532f", "482415"))
	var reeds := Rails._surface(Bed._wood("bc7845", "68371b"))
	var brass := Rails._surface(Rails._metal("e8b56e", 0.65, 0.32))
	var face := size.z * 0.5 - 0.018
	var backing := Vector3(0, 0, face - 0.015)
	Rails._bar(walnut, backing, Vector3.RIGHT, size.x, size.y, 0.018)
	var border := 0.015
	var width := size.x - border * 2
	var height := size.y - border * 2
	for side: int in [-1, 1]:
		var edge := Vector3(0, side * (size.y - border) * 0.5, face - 0.006)
		Rails._bar(walnut, edge, Vector3.RIGHT, size.x, border, 0.012)
		var stile := Vector3(side * (size.x - border) * 0.5, 0, face - 0.006)
		Rails._bar(walnut, stile, Vector3.UP, height, 0.012, border)
	var pitch := width / 14.0
	for i in 14:
		var at := Vector3((i - 6.5) * pitch, 0, face - 0.006)
		Rails._bar(reeds, at, Vector3.UP, height, 0.01, pitch - 0.002)
	# Keep the pull and both of its mounting pads within the drawer depth.
	for side: int in [-1, 1]:
		var pad := Vector3(side * 2.5 * pitch, 0, face + 0.002)
		Rails._bar(brass, pad, Vector3.BACK, 0.01, 0.031, 0.023)
		Rails._bar(brass, pad + Vector3.BACK * 0.007, Vector3.BACK, 0.012, 0.012, 0.012)
	Rails._bar(brass, Vector3(0, 0, face + 0.013), Vector3.RIGHT, 0.17, 0.015, 0.01)
	return Bed._mesh([walnut, reeds, brass])

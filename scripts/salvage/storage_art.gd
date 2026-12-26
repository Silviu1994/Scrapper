extends RefCounted

const Bed := preload("res://scripts/salvage/bed_frame_art.gd")
const Rails := preload("res://scripts/salvage/seating_frame_art.gd")
const Wardrobe := preload("res://scripts/salvage/wardrobe_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
static var _faces: Dictionary[Vector3, ArrayMesh] = {}
static var _lining := Bed._wood("c98b54", "774426")
static var _walnut := Bed._wood("a55f37", "552917")

# Both banks travel as a unit. The front sits behind the pull so even the
# handles clear the chair and the aisle within the original footprint.
static func drawers(root: Node3D, size: Vector3, rows: int) -> void:
	var pitch := size.y / rows
	var face_size := Vector3(size.x, pitch - 0.006, size.z)
	# The dressing's hidden screw crosses reach 280 mm. Start its fronts
	# at 282 mm, extending the open trays to meet the back of the timber.
	var setback := 0.018 if rows == 5 else 0.032
	if not _faces.has(face_size):
		_faces[face_size] = _make_face(face_size, setback)
	for row in rows:
		var at := Vector3.UP * ((row + 0.5) * pitch - size.y * 0.5)
		var drawer := Geo.group(root, at, "Drawer" + str(row))
		var front := MeshInstance3D.new()
		front.name = "DrawerFront"
		front.mesh = _faces[face_size]
		drawer.add_child(front)
		var tray := Geo.group(drawer, Vector3.ZERO, "DrawerTray")
		var depth := size.z - setback
		var width := size.x - 0.024
		var height := pitch - 0.052
		var bottom := -pitch * 0.5 + 0.018
		for side: int in [-1, 1]:
			var wall := Vector3(side * (width - 0.012) * 0.5, bottom + height * 0.5, -setback * 0.5)
			Wardrobe._board(tray, Vector3(0.012, height, depth), wall, _lining, 0.002)
		Wardrobe._board(tray, Vector3(width - 0.024, height, 0.012),
				Vector3(0, bottom + height * 0.5, -size.z * 0.5 + 0.006), _lining, 0.002)
		Wardrobe._board(tray, Vector3(width - 0.022, 0.012, depth - 0.012),
				Vector3(0, bottom + 0.008, (0.012 - setback) * 0.5), _lining, 0.002)

# Horizontal grain and a narrow raised frame against the wardrobe's vertical fluting.
static func _make_face(size: Vector3, setback: float) -> ArrayMesh:
	var rim := Rails._surface(Bed._wood("824022", "472218"))
	var panel := Rails._surface(_walnut)
	var pull := Rails._surface(Wardrobe._brass)
	var z := size.z * 0.5
	var wide := size.x > 0.8
	var border := 0.026 if wide else 0.018
	var inside := size.x - 2 * border
	var thickness := 0.012 if wide else 0.005
	var face := z - setback + thickness
	Rails._bar(panel, Vector3(0, 0, face - thickness * 0.5), Vector3.RIGHT, size.x, size.y, thickness)
	for side: int in [-1, 1]:
		var y := (size.y - border) * 0.5 * side
		var x := (size.x - border) * 0.5 * side
		Rails._bar(rim, Vector3(0, y, face + 0.001), Vector3.RIGHT, inside, border, 0.006)
		Rails._bar(rim, Vector3(x, 0, face + 0.001), Vector3.UP, size.y, 0.006, border)
	var handles := 2 if wide else 1
	for i in handles:
		var center := (i - (handles - 1) * 0.5) * size.x * 0.5
		for side: int in [-1, 1]:
			var x := center + side * 0.064
			Rails._bar(pull, Vector3(x, 0, face + 0.002), Vector3.BACK, 0.006, 0.032, 0.023)
			Rails._bar(pull, Vector3(x, 0, z - 0.011 if wide else z - 0.007), Vector3.BACK,
					0.014 if wide else 0.008, 0.012, 0.012)
		var grip := 0.01 if wide else 0.007
		Rails._bar(pull, Vector3(center, 0, z - grip * 0.5), Vector3.RIGHT, 0.164, 0.015, grip)
	return Bed._mesh([rim, panel, pull])

# The tray's lower edge rides 18 mm above its row datum.
static func runners(root: Node3D, width: float, base: float, pitch: float, rows: int, z: float) -> void:
	for side: int in [-1, 1]:
		for row in rows:
			var at := Vector3(side * (width * 0.5 - 0.013), base + pitch * row + 0.011, z)
			var runner := Wardrobe._board(root, Vector3(0.026, 0.014, 0.39), at, Wardrobe._steel, 0.003)
			runner.name = "Runner" + str(root.get_child_count())

static func top(root: Node3D, size: Vector3) -> void:
	var board := Wardrobe._board(root, size, Vector3.ZERO, _walnut, 0.011)
	board.name = "ChestTop"

static func chest(root: Node3D, size: Vector3, wall: float) -> void:
	var half := size * 0.5
	var clear := size.x - wall * 2
	for side: int in [-1, 1]:
		var x := side * (half.x - wall * 0.5)
		Wardrobe._board(root, Vector3(wall, size.y, size.z), Vector3.RIGHT * x, Wardrobe._steel, 0.007)
		var rail := Vector3(0, half.y - 0.02, side * (half.z - wall * 0.5))
		Wardrobe._board(root, Vector3(clear, 0.04, wall), rail, Wardrobe._steel, 0.004)
	Wardrobe._board(root, Vector3(clear, size.y - 0.14, 0.012),
			Vector3(0, 0.03, -half.z + 0.006), Wardrobe._enamel, 0.002)
	Wardrobe._board(root, Vector3(clear, 0.03, size.z),
			Vector3(0, -half.y + 0.085, 0), Wardrobe._steel, 0.005)
	Wardrobe._board(root, Vector3(clear, 0.07, 0.025),
			Vector3(0, -half.y + 0.035, half.z - 0.05), Wardrobe._steel, 0.004)
	Wardrobe._board(root, Vector3(clear - 0.016, 0.005, 0.003),
			Vector3(0, -half.y + 0.086, half.z), Wardrobe._brass, 0.001)
	runners(root, clear, -half.y + 0.10, 0.24, 3, 0.025)
	Sol.tag(root, Vector3(clear * 0.5 - 0.07, half.y - 0.02, half.z + 0.001), 0.09, "D1")

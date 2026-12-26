extends RefCounted

const Bed := preload("res://scripts/salvage/bed_frame_art.gd")
const Rails := preload("res://scripts/salvage/seating_frame_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const STILE := 0.064
const CAP := 0.05
static var _faces: Dictionary[Vector3, ArrayMesh] = {}
static var _trim: Dictionary[Vector4, ArrayMesh] = {}
static var _steel := Rails._metal("403c39", 0.38, 0.4)
static var _brass := Rails._metal("d7a364", 0.68, 0.33)
static var _enamel := Rails._metal("c0af95", 0.15, 0.55)
static var _panel := Bed._wood("8e4928", "4c2415")

# The recipe turns the paired load sideways to put its screws on the edges.
# Build both leaves upright under one pivot, with +Z towards the player.
static func doors(root: Node3D, size: Vector3) -> void:
	var pair := Geo.group(root, Vector3.ZERO, "WardrobeDoors")
	pair.rotation.z = -PI * 0.5
	var leaf := Vector3(size.y * 0.5 - 0.004, size.x, size.z)
	if not _faces.has(leaf):
		_faces[leaf] = _make_face(leaf)
	for side: int in [-1, 1]:
		var x := side * (leaf.x * 0.5 + 0.004)
		var leaf_node := Geo.group(pair, Vector3.RIGHT * x, "LeftDoor" if side < 0 else "RightDoor")
		# The smooth inner panel closes the gaps between the reeds.
		_board(leaf_node, Vector3(leaf.x - 0.008, leaf.y - 0.008, 0.016),
				Vector3.FORWARD * (leaf.z * 0.5 - 0.008), _panel, 0.004)
		var front := MeshInstance3D.new()
		front.name = "FlutedWalnut"
		front.mesh = _faces[leaf]
		leaf_node.add_child(front)
		# A returned brass pull sits on the inner stile of each door.
		var at := Vector3(-side * (leaf.x - STILE) * 0.5, 0, leaf.z * 0.5)
		for end: int in [-1, 1]:
			var pad := at + Vector3.UP * end * 0.106
			_board(leaf_node, Vector3(0.034, 0.042, 0.006), pad + Vector3.BACK * 0.002, _brass, 0.003)
			_board(leaf_node, Vector3(0.015, 0.015, 0.019), pad + Vector3.BACK * 0.012, _brass, 0.005)
		var grip := _board(leaf_node, Vector3(0.019, 0.26, 0.016), at + Vector3.BACK * 0.022, _brass, 0.007)
		grip.name = "Pull"

static func _make_face(size: Vector3) -> ArrayMesh:
	var frame := Rails._surface(Bed._wood("914e2b", "492312"))
	var flutes := Rails._surface(Bed._wood("b77546", "633319"))
	var brass := Rails._surface(_brass)
	var half := size * 0.5
	var width := size.x - STILE * 2
	var sill := -half.y + 0.44
	var face := half.z - 0.007
	for side: int in [-1, 1]:
		var x := side * (half.x - STILE * 0.5)
		Rails._bar(frame, Vector3(x, 0, 0.005), Vector3.UP, size.y, 0.02, STILE)
		var y := side * (half.y - STILE * 0.5)
		Rails._bar(frame, Vector3(0, y, face), Vector3.RIGHT, width, STILE, 0.014)
	Rails._bar(frame, Vector3(0, sill, face), Vector3.RIGHT, width, 0.052, 0.014)
	Rails._bar(brass, Vector3(0, sill + 0.016, half.z), Vector3.RIGHT, width - 0.012, 0.004, 0.002)
	# Keep a quiet recessed kick panel below the fluting.
	var low := -half.y + STILE
	for side: int in [-1, 1]:
		var x := side * (width * 0.5 - 0.008)
		Rails._bar(flutes, Vector3(x, (low + sill - 0.026) * 0.5, 0.004), Vector3.UP,
				sill - 0.026 - low, 0.009, 0.016)
	for y: float in [low + 0.008, sill - 0.034]:
		Rails._bar(flutes, Vector3(0, y, 0.004), Vector3.RIGHT, width - 0.032, 0.016, 0.009)
	var bottom := sill + 0.026
	var top := half.y - STILE
	var count := roundi(width / 0.04)
	var pitch := width / count
	for i in count:
		var x := (i + 0.5) * pitch - width * 0.5
		Rails._bar(flutes, Vector3(x, (bottom + top) * 0.5, 0.004), Vector3.UP,
				top - bottom, 0.013, pitch - 0.0025)
	return Bed._mesh([frame, flutes, brass])

static func _board(root: Node3D, size: Vector3, at: Vector3, finish: Material, radius: float) -> MeshInstance3D:
	var board := Geo.rounded_box(root, size, at, Sol.IRON, radius)
	board.material_override = finish
	return board

static func casing(root: Node3D, spec: Dictionary, wall: float) -> void:
	var size: Vector3 = spec.size
	var half := size * 0.5
	var clear := size.x - wall * 2
	var height := size.y - CAP * 2
	for side: int in [-1, 1]:
		var x := side * (half.x - wall * 0.5)
		_board(root, Vector3(wall - 0.005, height, size.z), Vector3.RIGHT * (x - side * 0.0025), _steel, 0.008)
		_board(root, Vector3(0.004, height, size.z - 0.045),
				Vector3(side * (clear * 0.5 - 0.001), 0, -0.01), _enamel, 0.002)
		var y := side * (half.y - CAP * 0.5)
		_board(root, Vector3(size.x, CAP, size.z), Vector3.UP * y, _steel, 0.01)
	_board(root, Vector3(clear, height, 0.014), Vector3.FORWARD * (half.z - 0.007), _enamel, 0.004)
	var shelf := _board(root, Vector3(clear, 0.022, size.z - 0.05),
			Vector3(0, half.y - 0.35, -0.01), _enamel, 0.006)
	shelf.name = "HatShelf"
	_board(root, Vector3(clear, 0.008, size.z - 0.04), Vector3(0, -height * 0.5, -0.01), _enamel, 0.003)
	var key := Vector4(size.x, size.y, size.z, wall)
	if not _trim.has(key):
		_trim[key] = _make_trim(size, wall)
	var trim := MeshInstance3D.new()
	trim.name = "WardrobeTrim"
	trim.mesh = _trim[key]
	root.add_child(trim)
	var rail := Geo.drum(root, 0.015, clear, Vector3.UP * (half.y - 0.46), Sol.STEEL, Vector3(0, 0, 90))
	rail.material_override = _brass
	rail.name = "HangingRail"
	# These folded tabs continue past the front edge of the casing. The
	# screw head starts 3 mm outside the timber, right on the tab face.
	for tab: Dictionary in spec.get("lid_tabs", []):
		var rim: Vector3 = tab.rim
		var out: Vector3 = tab.out
		_board(root, Vector3(0.003, 0.078, 0.046), rim + out * 0.0015 + Vector3.FORWARD * 0.01, _steel, 0.001)
		var bore := Geo.drum(root, 0.008, 0.001, rim + out * 0.003, Sol.INK, Vector3(0, 0, 90), 16)
		bore.name = "SideBore" + str(root.get_child_count())
	Sol.tag(root, Vector3(0, half.y - 0.19, -half.z + 0.016), 0.125, "R1")

static func _make_trim(size: Vector3, wall: float) -> ArrayMesh:
	var steel := Rails._surface(_steel)
	var brass := Rails._surface(_brass)
	var half := size * 0.5
	var clear := size.x - wall * 2
	for side: int in [-1, 1]:
		var y := side * (half.y - CAP * 0.5)
		Rails._bar(steel, Vector3(0, y, half.z + 0.012), Vector3.RIGHT, size.x, CAP, 0.036)
		Rails._bar(brass, Vector3(0, y, half.z + 0.03), Vector3.RIGHT, size.x - 0.024, 0.006, 0.003)
		# Rolled corners and two shallow pressed ribs on the side panels.
		for end: int in [-1, 1]:
			var edge := Vector3(side * (half.x - 0.008), 0, end * (half.z - 0.018))
			Rails._bar(steel, edge, Vector3.UP, size.y - CAP * 2, 0.036, 0.016)
			var rib := Vector3(side * (half.x - 0.005), 0, end * (half.z - 0.075))
			Rails._bar(steel, rib, Vector3.UP, size.y - 0.22, 0.016, 0.01)
		var socket := Vector3(side * (clear * 0.5 - 0.009), half.y - 0.46, 0)
		Rails._bar(steel, socket, Vector3.RIGHT, 0.022, 0.074, 0.064)
		Rails._bar(brass, socket - Vector3.RIGHT * side * 0.014, Vector3.RIGHT, 0.012, 0.043, 0.043)
	Rails._bar(steel, Vector3(0, half.y - 0.35, half.z - 0.034), Vector3.RIGHT, clear, 0.031, 0.012)
	return Bed._mesh([steel, brass])

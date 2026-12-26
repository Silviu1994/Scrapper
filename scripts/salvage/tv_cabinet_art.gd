extends RefCounted

const Bed := preload("res://scripts/salvage/bed_frame_art.gd")
const Storage := preload("res://scripts/salvage/storage_art.gd")
const Wardrobe := preload("res://scripts/salvage/wardrobe_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const TAB_FACE := 0.696
const TAB := 0.006

# Local X points up on the paired load. Reuse the bed's recessed fluting
# with the face turned outwards and the brass pulls on the meeting stiles.
static func doors(root: Node3D, size: Vector3) -> void:
	var pair := Geo.group(root, Vector3.ZERO, "ConsoleDoors")
	pair.rotation.z = -PI * 0.5
	var leaf := Vector3(size.y * 0.5 - 0.004, size.x, size.z)
	for side: int in [-1, 1]:
		var x := side * (leaf.x * 0.5 + 0.004)
		var door := Geo.group(pair, Vector3.RIGHT * x, "LeftDoor" if side < 0 else "RightDoor")
		door.rotation.y = PI
		Bed.headboard(door, {"size": leaf})
		var at := Vector3(side * (leaf.x * 0.5 - 0.021), 0, -leaf.z * 0.5)
		for end: int in [-1, 1]:
			var pad := at + Vector3.UP * end * 0.058
			Wardrobe._board(door, Vector3(0.026, 0.025, 0.006),
					pad + Vector3.FORWARD * 0.002, Wardrobe._brass, 0.002)
			Wardrobe._board(door, Vector3(0.012, 0.014, 0.014),
					pad + Vector3.FORWARD * 0.01, Wardrobe._brass, 0.004)
		var grip := Wardrobe._board(door, Vector3(0.016, 0.15, 0.012),
				at + Vector3.FORWARD * 0.019, Wardrobe._brass, 0.005)
		grip.name = "BrassPull"

static func top(root: Node3D, size: Vector3) -> void:
	var top_board := Wardrobe._board(root, Vector3(size.y, size.x, size.z), Vector3.ZERO, Storage._walnut, 0.009)
	top_board.basis = Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD)
	top_board.name = "WalnutTop"

# Two enamel-lined equipment bays with cable grommets, above a recessed
# charcoal plinth. The entire insert stays with the welded steel shell.
static func casing(root: Node3D, size: Vector3, wall: float) -> void:
	var half := size * 0.5
	var width := size.x - wall * 2
	var base := 0.05
	var height := size.y - base
	var bottom := -half.y + base
	var middle := base * 0.5
	var plinth := Wardrobe._board(root, Vector3(size.x - 0.14, base, size.z - 0.11),
			Vector3.UP * (bottom - base * 0.5), Wardrobe._steel, 0.008)
	plinth.name = "RecessedBase"
	Wardrobe._board(root, Vector3(width, wall, size.z),
			Vector3.UP * (bottom + wall * 0.5), Wardrobe._steel, 0.004)
	Wardrobe._board(root, Vector3(width - 0.014, 0.005, 0.003),
			Vector3(0, bottom + 0.008, half.z), Wardrobe._brass, 0.001)
	for side: int in [-1, 1]:
		var x := side * (half.x - wall * 0.5)
		Wardrobe._board(root, Vector3(wall, height, size.z),
				Vector3(x, middle, 0), Wardrobe._steel, 0.006)
		Wardrobe._board(root, Vector3(width, wall, wall),
				Vector3(0, half.y - wall * 0.5, side * (half.z - wall * 0.5)), Wardrobe._steel, 0.004)
		var port := Vector3(side * width * 0.25, middle + 0.09, -half.z + 0.012)
		Geo.drum(root, 0.034, 0.006, port, Geo.RUBBER, Vector3(90, 0, 0), 24)
		Geo.drum(root, 0.022, 0.007, port, Sol.INK, Vector3(90, 0, 0), 24)
		_tabs(root, half, side)
	var clear := height - wall * 2
	Wardrobe._board(root, Vector3(width, clear, 0.012),
			Vector3(0, middle, -half.z + 0.006), Wardrobe._enamel, 0.002)
	Wardrobe._board(root, Vector3(wall, clear, size.z - 0.012),
			Vector3(0, middle, 0.006), Wardrobe._steel, 0.003)
	Sol.tag(root, Vector3(width * 0.5 - 0.074, middle, -half.z + 0.013), 0.069, "V1")

# Both sets of side screws leave a bore on their own folded tab.
static func _tabs(root: Node3D, half: Vector3, side: int) -> void:
	var x := side * (TAB_FACE - TAB * 0.5)
	for end: int in [-1, 1]:
		# Box is 15 mm behind the lid centre, 25 mm below the door centre.
		var lid := Vector3(x, half.y, end * 0.18 + 0.015)
		var door := Vector3(x, end * 0.11 + 0.025, half.z + 0.015)
		Wardrobe._board(root, Vector3(TAB, 0.08, 0.05), lid, Wardrobe._steel, 0.001)
		Wardrobe._board(root, Vector3(TAB, 0.05, 0.05), door, Wardrobe._steel, 0.001)
		for seat: Vector3 in [lid + Vector3.UP * 0.02, door]:
			seat.x = side * TAB_FACE
			Geo.drum(root, 0.009, 0.002, seat, Sol.INK, Vector3(0, 0, 90), 16)

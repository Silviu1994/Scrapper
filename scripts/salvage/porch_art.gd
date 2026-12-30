extends RefCounted

# Painted posts and rails, warm boards and an iron roof. See porch.gd for where they go.
const Porch := preload("res://scripts/salvage/porch.gd")
const Wood := preload("res://scripts/salvage/home_furniture_art.gd")
const RoofArt := preload("res://scripts/salvage/gable_roof_art.gd")
const PAINT := "e6dfcc"
const WORN := "cfc6b0"
const GROOVE := "5c3d28"
const GLASS := "183740"
const BOX := "a8553f" # The same paint as the front door.
const NUMBER := "14"
const LEDGER := Vector3(1, 0.14, 0.055) # Its length is the frame's width; tall, and as deep as the gap.

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key.get_slice("_", 1):
		"roof": _iron_roof(root, spec)
		"frame": _frame(root, spec)
		"head": _head(root, size)
		"beam": _beam(root, spec)
		"rail": _rail(root, spec)
		"mailbox": _mailbox(root, size)
		"post": _post(root, size)
		"mat": _mat(root, size)
		"deck": _deck(root, size)

# The library's sheet, with a lip folded down at the front. Local +Z is up, local +Y runs up to the wall.
static func _iron_roof(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5 - RoofArt.RIB_DEEP
	var finish: Dictionary = spec.get("finish", {})
	RoofArt.iron(root, size.x, size.y, face, spec.ribs, finish)
	var lip := face + size.z * 0.5
	Geo.box(root, Vector3(size.x, 0.025, lip), Vector3(0, 0.0125 - size.y * 0.5, face - lip * 0.5), finish.get("iron", RoofArt.IRON))

# Local +Z is the underside, local +Y runs down to the front edge. Rafters and battens are spaced
# evenly, the front batten on the screws. Their upper ends sit in steel hangers on a ledger at the wall.
static func _frame(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var half := size * 0.5
	RoofArt.frame(root, size, _rafters(size), _battens(spec))
	var ledger := _ledger(size)
	Geo.box(root, Vector3(size.x, LEDGER.y, LEDGER.z), ledger, RoofArt.TIMBER_DARK, false, Vector3(-90 - Porch.PITCH, 0, 0))
	for x: float in _rafters(size):
		Geo.box(root, Vector3(RoofArt.TRUSS_WIDE + 0.03, 0.14, 0.008), Vector3(x, 0.06 - half.y, half.z + 0.004), Geo.STEEL)

static func _rafters(size: Vector3) -> Array:
	var edge := (size.x - RoofArt.TRUSS_WIDE) * 0.5
	return range(5).map(func(i: int) -> float: return lerpf(-edge, edge, i / 4.0))

static func _battens(spec: Dictionary) -> Array:
	var back: float = (RoofArt.TRUSS_WIDE - spec.size.y) * 0.5
	var front: float = spec.points[0].y
	return [back, (back + front) * 0.5, front]

# The middle of the upright board between the wall sheets and the frame's upper end.
static func _ledger(size: Vector3) -> Vector3:
	var to_wall := Vector3.BACK.rotated(Vector3.RIGHT, deg_to_rad(-90 - Porch.PITCH))
	return Vector3(0, -size.y * 0.5, 0) - to_wall * LEDGER.z * 0.5

# The frame is open: solid only where there is timber. Every other porch part is its own box.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	if spec.key.get_slice("_", 1) != "frame":
		return [AABB(-size * 0.5, size)]
	var sections: Array[AABB] = []
	for x: float in _rafters(size):
		sections.append(AABB(Vector3(x - RoofArt.TRUSS_WIDE * 0.5, -size.y * 0.5, -size.z * 0.5),
				Vector3(RoofArt.TRUSS_WIDE, size.y, size.z)))
	for y: float in _battens(spec):
		sections.append(AABB(Vector3(-size.x * 0.5, y - RoofArt.TRUSS_WIDE * 0.5, -size.z * 0.5),
				Vector3(size.x, RoofArt.TRUSS_WIDE, size.z)))
	var board: AABB = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90 - Porch.PITCH))) * AABB(-LEDGER * 0.5, LEDGER)
	board.position += _ledger(size)
	board.size.x = size.x
	board.position.x = -size.x * 0.5
	sections.append(board)
	return sections

# The narrow window over the door, seen from both sides.
static func _head(root: Node3D, size: Vector3) -> void:
	Geo.box(root, Vector3(size.x - 0.02, size.y - 0.02, 0.03), Vector3.ZERO, GLASS)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(size.x, 0.12, size.z), Vector3(0, side * (size.y - 0.12) * 0.5, 0), PAINT)
		Geo.box(root, Vector3(0.14, size.y, size.z - 0.002), Vector3(side * (size.x - 0.14) * 0.5, 0, 0), PAINT)
	for i in range(1, 4):
		Geo.box(root, Vector3(0.05, size.y - 0.02, size.z - 0.014), Vector3((i / 4.0 - 0.5) * size.x, 0, 0), PAINT)

static func _beam(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	Geo.box(root, size, Vector3.ZERO, PAINT)
	Geo.box(root, Vector3(size.x + 0.01, 0.018, size.z + 0.02), Vector3(0, -size.y * 0.5 + 0.009, 0.004), WORN)
	var cleat := Porch.cleat_center(size)
	for x: float in spec.get("cleats", []):
		Geo.box(root, Vector3(0.14, Porch.CLEAT, Porch.CLEAT_LENGTH),
				cleat + Vector3.RIGHT * x, WORN, false, Vector3(Porch.PITCH, 0, 0))

static func _rail(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var half := size * 0.5
	Geo.box(root, Vector3(size.x, 0.07, size.z), Vector3(0, half.y - 0.035, 0), PAINT)
	Geo.box(root, Vector3(size.x, 0.022, size.z + 0.04), Vector3(0, half.y + 0.011, 0), WORN)
	Geo.box(root, Vector3(size.x, 0.06, 0.05), Vector3(0, 0.03 - half.y, 0), PAINT)
	var count := roundi(size.x / 0.13)
	for i in range(1, count):
		Geo.box(root, Vector3(0.032, size.y - 0.13, 0.032), Vector3((float(i) / count - 0.5) * size.x, -0.005, 0), PAINT)
	if spec.has("at_wall"):
		Geo.box(root, Vector3(0.07, size.y + 0.1, size.z + 0.02), Vector3(spec.at_wall * (half.x - 0.034), -0.05, 0), PAINT)

static func _post(root: Node3D, size: Vector3) -> void:
	Geo.box(root, size, Vector3.ZERO, PAINT)
	Geo.box(root, Vector3(size.x + 0.05, 0.035, size.z + 0.05), Vector3(0, 0.0175 - size.y * 0.5, 0), WORN)
	for y: float in [0.34, size.y - 0.3]:
		Geo.box(root, Vector3(size.x + 0.03, 0.03, size.z + 0.03), Vector3(0, y - size.y * 0.5, 0), WORN)

static func _mailbox(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	Geo.box(root, Vector3(size.x, size.y - 0.05, size.z), Vector3(0, -0.025, 0), BOX)
	Geo.box(root, Vector3(size.x + 0.03, 0.03, size.z + 0.04), Vector3(0, half.y - 0.04, 0.01), PAINT, false, Vector3(9, 0, 0))
	Geo.box(root, Vector3(size.x - 0.08, 0.018, 0.004), Vector3(0, half.y - 0.095, half.z), Geo.DARK)
	Geo.box(root, Vector3(0.15, 0.13, 0.004), Vector3(0, -0.045, half.z + 0.001), PAINT)
	Geo.label(root, NUMBER, Vector3(0, -0.045, half.z + 0.005), 0.13, "3a3f42")

# Local +Z is up.
static func _mat(root: Node3D, size: Vector3) -> void:
	Geo.box(root, size, Vector3.ZERO, "4d3a2c")
	Geo.box(root, Vector3(size.x - 0.14, size.y - 0.14, 0.002), Vector3(0, 0, size.z * 0.5), "8a6a47")

# Boards run from the wall to the steps. Local +Z is up, local -Y the front.
static func _deck(root: Node3D, size: Vector3) -> void:
	Wood._wood(root, size, Vector3.ZERO, 0.004, true)
	var boards := roundi(size.x / 0.14)
	for i in range(1, boards):
		Geo.box(root, Vector3(0.007, size.y, 0.002), Vector3((float(i) / boards - 0.5) * size.x, 0, size.z * 0.5), GROOVE)
	Geo.box(root, Vector3(size.x, 0.03, 0.06), Vector3(0, -size.y * 0.5 - 0.012, -0.012), PAINT)

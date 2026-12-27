extends RefCounted

# Painted posts and rails, warm boards and a shingled roof. See porch.gd for where they go.
const Porch := preload("res://scripts/salvage/porch.gd")
const Wood := preload("res://scripts/salvage/home_furniture_art.gd")
const PAINT := "e6dfcc"
const WORN := "cfc6b0"
const GROOVE := "5c3d28"
const SHINGLE := "8c4a38"
const SHINGLE_EDGE := "713a2d"
const GLASS := "183740"
const BOX := "a8553f" # The same paint as the front door.
const NUMBER := "14"

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key.get_slice("_", 1):
		"roof": _roof(root, size)
		"head": _head(root, size)
		"beam": _beam(root, spec)
		"rail": _rail(root, spec)
		"mailbox": _mailbox(root, size)
		"post": _post(root, size)
		"mat": _mat(root, size)
		"deck": _deck(root, size)

# Local +Z is the underside, local +Y runs down to the front edge.
static func _roof(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	Wood._wood(root, Vector3(size.x, size.y, 0.03), Vector3(0, 0, half.z - 0.015), 0.004)
	for i in range(1, 9):
		Geo.box(root, Vector3(size.x, 0.006, 0.002), Vector3(0, size.y * (i / 9.0 - 0.5), half.z), GROOVE)
	# Each row of shingles starts a little under the one above it.
	var rows := 7
	var step := size.y / rows
	for i in rows:
		var y := -half.y + step * (i + 0.5)
		var row := Vector3(size.x, step + 0.02, 0.022)
		Geo.box(root, row, Vector3(0, y, half.z - 0.045), SHINGLE, false, Vector3(1.3, 0, 0))
		for j in 10:
			var x := ((j + (0.25 if i % 2 else 0.75)) / 10.0 - 0.5) * size.x
			Geo.box(root, Vector3(0.009, step - 0.01, 0.003), Vector3(x, y, half.z - 0.0575), SHINGLE_EDGE, false, Vector3(1.3, 0, 0))
	# A painted edge at the front, and the ledger that sits against the wall.
	Geo.box(root, Vector3(size.x, 0.025, 0.1), Vector3(0, half.y + 0.0125, 0.01), PAINT)
	Geo.box(root, Vector3(size.x - 0.004, 0.045, 0.1), Vector3(0, 0.0225 - half.y, half.z + 0.05), PAINT)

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
	for x: float in spec.get("cleats", []):
		Geo.box(root, Vector3(0.14, Porch.CLEAT - 0.004, 0.11),
				Vector3(x, size.y * 0.5 + 0.012 - Porch.CLEAT * 0.5, -size.z * 0.5 - 0.055), WORN, false, Vector3(Porch.PITCH, 0, 0))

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

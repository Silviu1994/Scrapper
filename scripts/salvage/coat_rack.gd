extends RefCounted

# A board with hooks screwed to the wall, and the coats still hanging on it. The coats lift off,
# then the two screws at the ends of the board. Local +Z is the front.
const Cabin := preload("res://scripts/factory/cabin.gd")
const Furniture := preload("res://scripts/salvage/home_furniture_art.gd")
const Library := preload("res://data/objects/standard_components.tres")
const RAIL := Vector3(0.96, 0.12, 0.025)
const HEIGHT := 1.62 # Middle of the board above the floor.
const HOOKS := [-0.27, 0.0, 0.27]
# Cloth, length and width. The short yellow one is a child's raincoat.
const COATS := [["365555", 0.86, 0.25], ["b74e32", 0.8, 0.24], ["efab49", 0.54, 0.21]]
const DEPTH := 0.14

# `at` is the middle of the board on the floor plan.
static func attach(recipe: ModularBuilding, key: String, at: Vector2, turn: Vector3) -> void:
	var basis := Basis(Vector3.UP, deg_to_rad(turn.y))
	var middle := Vector3(at.x, HEIGHT, at.y)
	var coats: Array[String] = []
	for i in COATS.size():
		var size := Vector3(COATS[i][2], COATS[i][1], DEPTH)
		coats.append("%s_coat%d" % [key, i])
		recipe.parts.append({"key": coats[i], "title": "Coat", "kind": "part", "material": "fabric",
				"freestanding": true, "art": load("res://scripts/salvage/coat_rack.gd"), "size": size,
				"rotation": turn, "center": middle + basis * Vector3(HOOKS[i], 0.01 - size.y * 0.5,
						(RAIL.z + DEPTH) * 0.5 + 0.005)})
	recipe.parts.append({"key": key + "_rail", "title": "Coat rail", "kind": "part", "material": "wood",
			"art": load("res://scripts/salvage/coat_rack.gd"), "size": RAIL, "rotation": turn, "center": middle,
			"connection": "screw", "seat_depth": 0.0, "hardware": Library.hardware.screw,
			"points": PackedVector2Array([Vector2(-0.44, 0), Vector2(0.44, 0)]), "requires": coats})

static func build(root: Node3D, spec: Dictionary) -> void:
	if spec.key.ends_with("rail"):
		_rail(root, spec.size)
	else:
		_coat(root, spec.size, COATS[spec.key.right(1).to_int()][0])

static func _rail(root: Node3D, size: Vector3) -> void:
	var front := size.z * 0.5
	Furniture._wood(root, size, Vector3.ZERO, 0.008)
	# A hook under each coat, with a knob so nothing slides off.
	for x: float in HOOKS:
		Geo.box(root, Vector3(0.03, 0.06, 0.004), Vector3(x, -0.005, front + 0.002), Geo.DARK)
		Geo.drum(root, 0.008, 0.06, Vector3(x, -0.01, front + 0.03), Geo.EDGE, Vector3(90, 0, 0), 8)
		Geo.drum(root, 0.014, 0.012, Vector3(x, -0.01, front + 0.062), Geo.EDGE, Vector3(90, 0, 0), 10)

static func _coat(root: Node3D, size: Vector3, color: String) -> void:
	var half := size * 0.5
	var shade := Color(color).darkened(0.3).to_html(false)
	var seam := Color(color).darkened(0.16).to_html(false)
	# A loop over the hook, sloping shoulders, then an open skirt that widens to the hem.
	Geo.box(root, Vector3(0.012, 0.07, 0.008), Vector3(0, half.y - 0.035, -0.02), Geo.DARK)
	for side: int in [-1, 1]:
		Geo.rounded_box(root, Vector3(size.x * 0.56, 0.085, 0.085), Vector3(side * size.x * 0.21, half.y - 0.115, 0),
				color, 0.035).rotation_degrees.z = -side * 22.0
	Furniture._cloth(root, Vector3(size.x - 0.05, size.y * 0.5, 0.085), Vector3(0, half.y - 0.11 - size.y * 0.25, 0), color, 0.03)
	Furniture._cloth(root, Vector3(size.x - 0.02, size.y * 0.42, 0.095), Vector3(0, -half.y + size.y * 0.21, 0), color, 0.022)
	for side: int in [-1, 1]:
		# Sleeves lie over the sides, in front of the body.
		var sleeve := Vector3(side * (half.x - 0.035), half.y - 0.13 - size.y * 0.27, 0.038)
		Furniture._cloth(root, Vector3(0.055, size.y * 0.54, 0.05), sleeve, seam, 0.022)
		Furniture._cloth(root, Vector3(0.06, 0.035, 0.055), sleeve - Vector3(0, size.y * 0.27 - 0.015, 0), shade, 0.01)
		# The collar folds out to each side.
		Geo.box(root, Vector3(0.035, 0.09, 0.012), Vector3(side * 0.028, half.y - 0.14, 0.05), shade, false,
				Vector3(0, 0, side * 32))
		Geo.box(root, Vector3(size.x * 0.2, 0.012, 0.008), Vector3(side * size.x * 0.17, -half.y + size.y * 0.27, 0.05), shade)
	Geo.box(root, Vector3(0.008, size.y - 0.22, 0.008), Vector3(0, -0.09, 0.049), shade)
	for i in 3:
		Geo.drum(root, 0.012, 0.008, Vector3(0.022, half.y - 0.23 - i * size.y * 0.16, 0.052), "d8c39a",
				Vector3(90, 0, 0), 10)

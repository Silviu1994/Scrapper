extends RefCounted

# A child's toy box: an open wooden trough closed by two screwed-on ends, and the toys left in it.
const Home := preload("res://scripts/salvage/home_furniture_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const BOARD := 0.022
const FLOOR_BOARD := 0.025
const FUR := "a9764a"
const MUZZLE := "d9bd90"
const BALL := "b8503f"
const STRIPE := "e6d5a8"
const PAINTS := ["b8503f", "4f7b8c", "d6a445"]

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"teddy_bear":
			_bear(root, size)
		"toy_ball":
			_ball(root, size)
		"toy_train":
			_train(root, size)
		"toy_car":
			_car(root, size)
		"toy_box":
			_trough(root, size)
		_:
			Home._wood(root, size, Vector3.ZERO, 0.008, true)

# The trough is open, so the toys inside it can be aimed at.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	if spec.key != "toy_box":
		return [AABB(-size * 0.5, size)]
	var sections: Array[AABB] = [AABB(Vector3(-size.x, -size.y, -size.z) * 0.5, Vector3(size.x, FLOOR_BOARD, size.z))]
	for side: int in [-1, 1]:
		var at := Vector3(0, 0, side * (size.z - BOARD) * 0.5)
		sections.append(AABB(at - Vector3(size.x, size.y, BOARD) * 0.5, Vector3(size.x, size.y, BOARD)))
	return sections

static func _trough(root: Node3D, size: Vector3) -> void:
	for section in part_sections({"key": "toy_box", "size": size}):
		Home._wood(root, section.size, section.get_center(), 0.006)
	# Painted squares on the front, and the holes the end screws leave.
	for i in PAINTS.size():
		Geo.box(root, Vector3(0.09, 0.09, 0.002), Vector3((i - 1) * 0.17, 0, size.z * 0.5), PAINTS[i])
	for side: int in [-1, 1]:
		for face: int in [-1, 1]:
			for y: float in [-0.13, 0.13]:
				Geo.drum(root, 0.007, 0.002, Vector3(side * size.x * 0.5, y, face * (size.z - BOARD) * 0.5), Sol.INK, Vector3(0, 0, 90), 12)

# Sitting up, legs forward, tall enough to look over the front.
static func _bear(root: Node3D, size: Vector3) -> void:
	var floor_y := -size.y * 0.5
	_soft(root, Vector3(0.15, 0.19, 0.11), Vector3(0, floor_y + 0.135, -0.02), FUR)
	_soft(root, Vector3(0.14, 0.13, 0.12), Vector3(0, floor_y + 0.29, -0.01), FUR)
	_soft(root, Vector3(0.07, 0.055, 0.045), Vector3(0, floor_y + 0.27, 0.055), MUZZLE)
	Geo.box(root, Vector3(0.022, 0.016, 0.008), Vector3(0, floor_y + 0.285, 0.08), Sol.INK)
	for side: int in [-1, 1]:
		_soft(root, Vector3(0.055, 0.055, 0.035), Vector3(side * 0.058, floor_y + 0.355, -0.01), FUR)
		_soft(root, Vector3(0.05, 0.12, 0.055), Vector3(side * 0.075, floor_y + 0.15, 0.015), FUR)
		_soft(root, Vector3(0.065, 0.06, 0.12), Vector3(side * 0.052, floor_y + 0.03, 0.03), FUR)
		Geo.box(root, Vector3(0.014, 0.014, 0.008), Vector3(side * 0.03, floor_y + 0.31, 0.05), Sol.INK)

static func _ball(root: Node3D, size: Vector3) -> void:
	_soft(root, size, Vector3.ZERO, BALL)
	Geo.drum(root, size.x * 0.5 + 0.001, 0.035, Vector3.ZERO, STRIPE, Vector3(20, 0, 15), 24)

# An engine and one wagon on painted wheels.
static func _train(root: Node3D, size: Vector3) -> void:
	var floor_y := -size.y * 0.5
	Home._wood(root, Vector3(0.15, 0.03, 0.08), Vector3(0.06, floor_y + 0.04, 0), 0.006)
	Geo.drum(root, 0.035, 0.09, Vector3(0.085, floor_y + 0.09, 0), PAINTS[1], Vector3(0, 0, 90))
	Geo.box(root, Vector3(0.06, 0.085, 0.08), Vector3(0.01, floor_y + 0.097, 0), PAINTS[0])
	Geo.drum(root, 0.015, 0.035, Vector3(0.11, floor_y + 0.125, 0), Sol.INK)
	Home._wood(root, Vector3(0.11, 0.03, 0.08), Vector3(-0.08, floor_y + 0.04, 0), 0.006)
	Geo.box(root, Vector3(0.085, 0.045, 0.065), Vector3(-0.08, floor_y + 0.078, 0), PAINTS[2])
	Geo.box(root, Vector3(0.03, 0.012, 0.012), Vector3(-0.015, floor_y + 0.04, 0), Sol.INK)
	for x: float in [-0.11, -0.05, 0.015, 0.11]:
		for side: int in [-1, 1]:
			Geo.drum(root, 0.025, 0.014, Vector3(x, floor_y + 0.025, side * 0.046), PAINTS[0], Vector3(90, 0, 0), 14)

# A painted wooden car on a bare plank, with wooden wheels. Its nose is at +X.
static func _car(root: Node3D, size: Vector3) -> void:
	var floor_y := -size.y * 0.5
	Home._wood(root, Vector3(size.x - 0.016, 0.014, 0.05), Vector3(0, floor_y + 0.025, 0), 0.005)
	Geo.rounded_box(root, Vector3(size.x, 0.032, 0.058), Vector3(0, floor_y + 0.047, 0), PAINTS[0], 0.013)
	Geo.rounded_box(root, Vector3(0.068, 0.036, 0.054), Vector3(-0.016, floor_y + 0.072, 0), PAINTS[0], 0.015)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.038, 0.017, 0.002), Vector3(-0.016, floor_y + 0.074, side * 0.027), STRIPE)
		for end: int in [-1, 1]:
			var at := Vector3(end * 0.045, floor_y + 0.023, side * 0.034)
			Geo.drum(root, 0.023, 0.014, at, MUZZLE, Vector3(90, 0, 0), 20)
			Geo.drum(root, 0.007, 0.016, at, PAINTS[0], Vector3(90, 0, 0), 10)

static func _soft(root: Node3D, size: Vector3, at: Vector3, color: String) -> void:
	Home._cloth(root, size, at, color, size[size.min_axis_index()] * 0.48)

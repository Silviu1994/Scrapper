extends RefCounted

const RED := "b73425"
const AMBER := "de9227"
const BRASS := "c0924a"
const TEAL := "326963"
const FRONT := Vector3(90, 0, 0)
const ACROSS := Vector3(0, 0, 90)

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"guard":
			_guard(root, spec.points)
		"head", "motor":
			_drive(root, spec.key == "motor")
		"tank":
			_receiver(root)
		"base":
			_cart(root)

static func _guard(root: Node3D, joints: PackedVector2Array) -> void:
	# The belt comes off with the cover so either pulley can leave first.
	Geo.box(root, Vector3(1.45, 0.484, 0.036), Vector3(0, 0, 0.038), AMBER)
	for joint: Vector2 in joints:
		Geo.drum(root, 0.029, 0.08, Vector3(joint.x, joint.y, -0.017), Geo.STEEL, FRONT)
	for sign_y: int in [-1, 1]:
		Geo.box(root, Vector3(1.45, 0.028, 0.098), Vector3(0, sign_y * 0.226, -0.004), AMBER)
		Geo.box(root, Vector3(0.73, 0.023, 0.078), Vector3(0, 0.025 + sign_y * 0.14, -0.018), Geo.RUBBER)
	Geo.box(root, Vector3(1.048, 0.333, 0.012), Vector3(0, 0, 0.055), Geo.DARK)
	for i in 16:
		Geo.box(root, Vector3(0.022, 0.35, 0.017), Vector3((i - 7.5) * 0.061, 0, 0.06), AMBER, false, Vector3(0, 0, -18))

static func _drive(root: Node3D, motor: bool) -> void:
	var side := -1 if motor else 1
	Geo.box(root, Vector3(0.69, 0.152, 0.482), Vector3(0, -0.164, 0.005), Geo.STEEL)
	Geo.box(root, Vector3(0.08, 0.286, 0.05), Vector3(side * 0.27, 0.052, 0.221), Geo.STEEL)
	if motor:
		Geo.drum(root, 0.163, 0.381, Vector3(0, 0.03, -0.049), TEAL, FRONT, 16)
		for i in 6:
			Geo.drum(root, 0.184, 0.019, Vector3(0, 0.03, i * 0.049 - 0.186), TEAL, FRONT, 16)
		Geo.box(root, Vector3(0.156, 0.078, 0.149), Vector3(0, 0.19, -0.014), Geo.DARK)
	else:
		Geo.box(root, Vector3(0.49, 0.14, 0.316), Vector3(0, -0.025, -0.042), Geo.DARK)
		for x: float in [-0.124, 0.124]:
			Geo.drum(root, 0.093, 0.175, Vector3(x, 0.123, -0.04), Geo.STEEL)
			for i in 4:
				Geo.drum(root, 0.119, 0.019, Vector3(x, 0.069 + 0.041 * i, -0.04), Geo.EDGE)
		Geo.box(root, Vector3(0.482, 0.048, 0.236), Vector3(0, 0.215, -0.04), RED)
	# Shafts and flywheels stay on their respective loads.
	Geo.drum(root, 0.066, 0.125, Vector3(0, 0.027, 0.135), Geo.EDGE, FRONT)
	Geo.drum(root, 0.144, 0.053, Vector3(0, 0.027, 0.191), Geo.RUBBER, FRONT, 16)
	Geo.drum(root, 0.12, 0.019, Vector3(0, 0.027, 0.225), Geo.EDGE, FRONT, 16)
	for i in 5:
		var offset := Vector2.from_angle(i * TAU / 5.0) * 0.077
		Geo.drum(root, 0.027, 0.008, Vector3(offset.x, 0.027 + offset.y, 0.234), Geo.DARK, FRONT, 8)

static func _receiver(root: Node3D) -> void:
	Geo.drum(root, 0.3, 1.53, Vector3(0, -0.015, 0), RED, ACROSS, 20)
	for side: int in [-1, 1]:
		var outward := ACROSS * -side
		Geo.drum(root, 0.3, 0.093, Vector3(side * 0.811, -0.015, 0), RED, outward, 20, 0.81)
		Geo.drum(root, 0.243, 0.055, Vector3(side * 0.884, -0.015, 0), RED, outward, 20, 0.39)
		Geo.drum(root, 0.319, 0.132, Vector3(side * 0.569, -0.015, 0), Geo.STEEL, ACROSS, 20)
		Geo.box(root, Vector3(0.132, 0.081, 0.426), Vector3(side * 0.569, -0.295, 0), Geo.STEEL)
		Geo.drum(root, 0.022, 0.28, Vector3(-0.967, 0.103, side * 0.145), RED)
		Geo.drum(root, 0.022, 0.157, Vector3(-0.897, -0.015, side * 0.145), RED, ACROSS)
	Geo.drum(root, 0.031, 0.344, Vector3(-0.967, 0.23, 0), Geo.RUBBER, FRONT)
	Geo.box(root, Vector3(1.456, 0.094, 0.514), Vector3(0, 0.289, 0), RED)
	Geo.box(root, Vector3(0.67, 0.162, 0.024), Vector3(0, -0.015, 0.294), Geo.DARK)
	Geo.label(root, "AIR   /   80 L", Vector3(0, -0.015, 0.309), 0.106, Geo.PAINT)
	_pressure_switch(root)

static func _pressure_switch(root: Node3D) -> void:
	Geo.drum(root, 0.045, 0.172, Vector3(0.843, 0.148, 0.06), BRASS)
	Geo.box(root, Vector3(0.134, 0.129, 0.146), Vector3(0.843, 0.242, 0.067), Geo.DARK)
	Geo.drum(root, 0.035, 0.039, Vector3(0.843, 0.316, 0.067), RED)
	Geo.drum(root, 0.11, 0.093, Vector3(0.843, 0.2, 0.173), Geo.RUBBER, FRONT, 20)
	Geo.drum(root, 0.092, 0.011, Vector3(0.843, 0.2, 0.222), Geo.PAINT, FRONT, 20)
	for i in 9:
		var angle := -124.0 + 31.0 * i
		var tick := Vector2.DOWN.rotated(deg_to_rad(angle)) * 0.071
		Geo.box(root, Vector3(0.009, 0.019, 0.006), Vector3(0.843 + tick.x, 0.2 + tick.y, 0.228), Geo.DARK, false, Vector3(0, 0, angle))
	Geo.box(root, Vector3(0.012, 0.081, 0.007), Vector3(0.815, 0.186, 0.231), RED, false, Vector3(0, 0, -64))
	Geo.drum(root, 0.015, 0.014, Vector3(0.843, 0.2, 0.234), Geo.DARK, FRONT)

static func _cart(root: Node3D) -> void:
	Geo.box(root, Vector3(1.72, 0.142, 0.447), Vector3(0, 0.051, 0), Geo.DARK)
	Geo.drum(root, 0.052, 0.579, Vector3(-0.756, 0, 0), Geo.STEEL, FRONT)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(1.301, 0.139, 0.14), Vector3(0.036, 0.032, side * 0.275), RED)
		Geo.box(root, Vector3(0.166, 0.122, 0.126), Vector3(0.595, -0.061, side * 0.26), Geo.RUBBER)
		Geo.drum(root, 0.122, 0.094, Vector3(-0.756, 0, side * 0.285), Geo.RUBBER, FRONT, 16)
		Geo.drum(root, 0.073, 0.026, Vector3(-0.756, 0, side * 0.332), Geo.EDGE, FRONT)

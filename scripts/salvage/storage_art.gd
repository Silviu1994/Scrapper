extends RefCounted

# Everything here moves with one load. The recipe's boxes form all collision,
# leaving the gaps between the shelf trays completely open.
const OCHRE := "d09942"
const BLUE := "345978"
const ORANGE := "d66b32"
const LINER := "839697"
const INK := "223641"
const IVORY := "e7dfc7"
const ALLOY := "abb5b3"
const SHELF_TAG := {"top": "A1", "middle": "A2", "bottom": "A3"}

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"door":
			_locker_door(root, size, spec.points)
		"rear":
			Geo.box(root, size, Vector3.ZERO, LINER)
			for i in 4:
				Geo.box(root, Vector3(0.047, 1.52, 0.027), Vector3((i - 1.5) * 0.139, 0, 0.033), LINER)
		"shell":
			_locker_case(root)
		"top", "middle", "bottom":
			_tray(root, size, SHELF_TAG[spec.key])
		"left", "right":
			_end_frame(root, size)

static func _locker_door(root: Node3D, size: Vector3, joints: PackedVector2Array) -> void:
	Geo.box(root, size, Vector3.ZERO, OCHRE)
	for joint: Vector2 in joints:
		Geo.box(root, Vector3(0.178, 0.137, 0.019), Vector3(joint.x, joint.y, 0.041), Geo.STEEL)
		Geo.drum(root, 0.027, 0.191, Vector3(-0.418, joint.y, 0.041), INK)
	# Stamped louvres above and below the recessed latch.
	for bank: float in [-0.684, 0.476]:
		for i in 5:
			var y := bank + i * 0.053
			Geo.box(root, Vector3(0.438, 0.032, 0.013), Vector3(0, y, 0.044), INK)
			Geo.box(root, Vector3(0.471, 0.036, 0.028), Vector3(0, y + 0.018, 0.058),
				OCHRE, false, Vector3(-31, 0, 0))
	Geo.box(root, Vector3(0.323, 0.147, 0.019), Vector3(0, 0.247, 0.046), INK)
	Geo.label(root, "1 7", Vector3(0, 0.247, 0.059), 0.134, IVORY)
	Geo.box(root, Vector3(0.157, 0.356, 0.018), Vector3(0.288, -0.02, 0.044), INK)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.061, 0.042, 0.087), Vector3(0.302, 0.021 + side * 0.086, 0.085), ALLOY)
	Geo.box(root, Vector3(0.054, 0.19, 0.043), Vector3(0.302, 0.021, 0.13), ALLOY)
	Geo.drum(root, 0.031, 0.021, Vector3(0.288, -0.141, 0.061), ALLOY, Vector3(90, 0, 0))
	Geo.box(root, Vector3(0.008, 0.034, 0.006), Vector3(0.288, -0.141, 0.072), INK)

static func _locker_case(root: Node3D) -> void:
	Geo.box(root, Vector3(0.9, 0.16, 0.727), Vector3(0, -0.89, -0.0335), INK)
	Geo.box(root, Vector3(0.9, 0.06, 0.794), Vector3(0, 0.94, 0), INK)
	Geo.box(root, Vector3(0.8, 1.72, 0.038), Vector3(0, 0.05, -0.311), LINER)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.059, 1.72, 0.66), Vector3(0.4205 * side, 0.05, 0), INK)
		Geo.box(root, Vector3(0.016, 1.72, 0.617), Vector3(0.387 * side, 0.05, 0.018), LINER)
	# Fixed hat and shoe shelves with a coat rail suspended between the sides.
	for y: float in [-0.525, 0.515]:
		Geo.box(root, Vector3(0.758, 0.036, 0.589), Vector3(0, y, 0.002), LINER)
		Geo.box(root, Vector3(0.758, 0.048, 0.026), Vector3(0, y - 0.006, 0.296), ALLOY)
	Geo.drum(root, 0.018, 0.769, Vector3(0, 0.427, 0.092), ALLOY, Vector3(0, 0, 90))
	for i in 4:
		Geo.box(root, Vector3(0.036, 0.088, 0.017), Vector3((i - 1.5) * 0.12, -0.89, 0.33), LINER)

static func _tray(root: Node3D, size: Vector3, number: String) -> void:
	Geo.box(root, Vector3(size.x, 0.053, 0.626), Vector3(0, 0.0475, 0), ALLOY)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(size.x, 0.124, 0.068), Vector3(0, -0.012, side * 0.286), ORANGE)
		Geo.box(root, Vector3(0.051, 0.098, 0.509), Vector3(side * 0.874, -0.024, 0), BLUE)
	for i in 7:
		Geo.box(root, Vector3(0.032, 0.009, 0.519), Vector3((i - 3) * 0.23, 0.074, 0), LINER)
	Geo.box(root, Vector3(0.22, 0.094, 0.01), Vector3(-0.568, -0.011, 0.321), IVORY)
	Geo.label(root, number, Vector3(-0.568, -0.011, 0.329), 0.078, INK)
	for i in 4:
		Geo.box(root, Vector3(0.033, 0.069, 0.012), Vector3(0.483 + 0.064 * i, -0.011, 0.319),
			IVORY, false, Vector3(0, 0, -24))

static func _end_frame(root: Node3D, size: Vector3) -> void:
	# Each solid steel web stands on its own foot and travels with both posts.
	Geo.box(root, Vector3(0.534, size.y, 0.037), Vector3.ZERO, BLUE)
	Geo.box(root, Vector3(size.x, 0.211, size.z), Vector3(0, -0.7345, 0), INK)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.09, 1.469, size.z), Vector3(side * 0.295, 0.1055, 0), BLUE)
		for i in 11:
			# The two narrow post faces are at +/-X in the end frame's local space.
			var slot := Vector3(side * size.x * 0.5, -0.539 + 0.131 * i, 0)
			Geo.box(root, Vector3(0.008, 0.063, 0.031), slot, INK)
	for i in 3:
		Geo.box(root, Vector3(0.52, 0.057, 0.021), Vector3(0, 0.104 + (i - 1) * 0.669, 0.025), BLUE)
	Geo.box(root, Vector3(0.422, 0.156, 0.014), Vector3(0, 0.476, 0.021), INK)
	Geo.label(root, "250  kg", Vector3(0, 0.476, 0.031), 0.086, IVORY)

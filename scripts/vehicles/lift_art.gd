extends RefCounted

# The two post lift in the lift's own axes: the posts stand at the left (+X) and right of the vehicle,
# the arms reach in under it. Everything is as it stands when down. `at` is the height of the arms'
# middle, which follows the belly of the vehicle they carry.
# Wide enough for the mining truck, 3 m across: a player fits between it and a carriage.
const POST_X := 2.45 # Middle of a post, so 4.9 apart.
const POST := Vector3(0.3, 2.6, 0.26)
const SLEEVE := Vector3(0.38, 0.4, 0.34) # The carriage that rides up a post.
# The control column beside the left post, clear of the carriage. It carries the motor and the button.
const COLUMN := Vector3(0.06, 2.475, 0.1)
const COLUMN_X := POST_X + 0.24 # Its middle.
const ARM := Vector2(0.12, 0.08) # Width and height of an arm.
const UNDER := 0.1 # The arms' middle, this far under the belly.
const PAD := 0.06 # Radius of the rubber pad.
const CREAM := "c9bd9c" # Sol cream, dulled by years underground.
const SCUFF := "8a7a60"
const RUST := "7a4a2c"

# Each arm as {"size", "pose"}, from its carriage to the pad.
static func arms(points: PackedVector3Array, at: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for point in points:
		var from := Vector3(signf(point.x) * (POST_X - SLEEVE.x * 0.5), at, 0)
		var run := Vector3(point.x, at, point.z) - from
		found.append({"size": Vector3(ARM.x, ARM.y, run.length() + PAD),
				"pose": Transform3D(Basis(Vector3.UP, atan2(run.x, run.z)), from + run * 0.5 + run.normalized() * PAD * 0.5)})
	return found

# The posts and what stays on the ground.
static func posts(parent: Node3D) -> void:
	for side: int in [-1, 1]:
		var x := side * POST_X
		var inner := x - side * POST.x * 0.5
		Geo.box(parent, Vector3(0.52, 0.02, 0.62), Vector3(x, 0.01, 0), Geo.DARK)
		for bx: float in [-0.2, 0.2]:
			for bz: float in [-0.25, 0.25]:
				Geo.drum(parent, 0.028, 0.03, Vector3(x + bx, 0.03, bz), Geo.EDGE, Vector3.ZERO, 6)
		Geo.box(parent, POST, Vector3(x, POST.y * 0.5, 0), CREAM)
		# The track the carriage runs in, with its chain.
		Geo.box(parent, Vector3(0.012, POST.y - 0.12, 0.14), Vector3(inner - side * 0.006, POST.y * 0.5, 0), Geo.DARK)
		for i in 22:
			Geo.box(parent, Vector3(0.012, 0.06, 0.035), Vector3(inner - side * 0.018, 0.18 + i * 0.108, 0), Geo.STEEL)
		for z: float in [-1.0, 1.0]:
			Geo.box(parent, Vector3(0.05, POST.y, 0.03), Vector3(x - side * 0.1, POST.y * 0.5, z * 0.145), Geo.DARK)
		# Hazard bands at the foot.
		for i in 4:
			Geo.box(parent, Vector3(POST.x + 0.012, 0.09, POST.z + 0.012), Vector3(x, 0.07 + i * 0.09, 0),
					Geo.ORANGE if i % 2 == 0 else Geo.DARK)
		Geo.box(parent, Vector3(POST.x + 0.04, 0.07, POST.z + 0.04), Vector3(x, POST.y - 0.035, 0), Geo.DARK)
		# Years of knocks.
		for scuff: Array in [[0.9, 0.11, 0.05, 1.0], [1.62, 0.06, 0.09, -1.0], [2.14, 0.13, 0.03, 1.0]]:
			Geo.box(parent, Vector3(scuff[1], scuff[2], 0.004), Vector3(x + 0.05 * scuff[3], scuff[0], scuff[3] * 0.132),
					RUST if scuff[0] > 1.5 else SCUFF)
		Geo.label(parent, "SOL 10 t", Vector3(x + side * 0.035, 1.95, POST.z * 0.5 + 0.004), 0.055, Geo.DARK)
	column(parent)

# The carriage rides all round its post, so nothing on the outer face of the post would be left alone.
# The column stands on its own foot and holds on to the post over the carriage's highest place.
static func column(parent: Node3D) -> void:
	Geo.box(parent, Vector3(0.14, 0.02, 0.18), Vector3(COLUMN_X + 0.02, 0.01, 0), Geo.DARK)
	Geo.box(parent, COLUMN, Vector3(COLUMN_X, COLUMN.y * 0.5, 0), Geo.DARK)
	Geo.box(parent, Vector3(0.09, 0.05, 0.1), Vector3(COLUMN_X - 0.06, COLUMN.y - 0.025, 0), Geo.DARK)
	# The motor and its oil tank.
	Geo.box(parent, Vector3(0.24, 0.34, 0.24), Vector3(COLUMN_X + 0.09, 1.85, 0), Geo.DARK)
	Geo.drum(parent, 0.09, 0.3, Vector3(COLUMN_X + 0.09, 2.17, 0), Geo.STEEL)
	Geo.drum(parent, 0.094, 0.05, Vector3(COLUMN_X + 0.09, 2.1, 0), Geo.ORANGE)
	# Its cable runs down the side of the column, behind the button.
	Geo.box(parent, Vector3(0.025, 1.66, 0.025), Vector3(COLUMN_X - 0.01, 0.85, -0.064), Geo.RUBBER)

# The carriages, arms and pads, which all ride up together.
static func carriage(parent: Node3D, points: PackedVector3Array, at: float) -> void:
	for side: int in [-1, 1]:
		var x := side * POST_X
		for part: Array in [[SLEEVE.y, 0.0, Geo.ORANGE], [0.04, SLEEVE.y * 0.5, Geo.DARK]]:
			Geo.box(parent, Vector3(SLEEVE.x, part[0], SLEEVE.z), Vector3(x, at - 0.06 + SLEEVE.y * 0.5 + part[1], 0), part[2])
	for arm in arms(points, at):
		var holder := Geo.group(parent, arm.pose.origin, "Arm")
		holder.basis = arm.pose.basis
		Geo.box(holder, arm.size, Vector3.ZERO, Geo.STEEL)
		Geo.box(holder, Vector3(arm.size.x + 0.008, 0.02, 0.2), Vector3(0, 0, -arm.size.z * 0.5 + 0.22), Geo.ORANGE)
		Geo.drum(holder, 0.075, ARM.y + 0.02, Vector3(0, 0, -arm.size.z * 0.5 + 0.02), Geo.DARK)
	for point in points:
		var low := at + ARM.y * 0.5
		var high := point.y - 0.02
		Geo.drum(parent, 0.035, high - low, Vector3(point.x, (low + high) * 0.5, point.z), Geo.EDGE)
		Geo.drum(parent, PAD, 0.02, Vector3(point.x, point.y - 0.01, point.z), Geo.RUBBER)

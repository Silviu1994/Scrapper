extends RefCounted

# A small framed photo with a leg behind it: a family as dark shapes against an evening sky. The
# origin is the middle of the frame, its face towards +Z. The shapes are drawn in millimetres.
const SIZE := Vector2(0.2, 0.15)
const RIM := 0.015
const FRAME := "7d5034"
const WORN := "986c48"
const SKY := ["7f6c80", "9d7681", "bd8579", "d9986f", "ecb377", "f4cd8c"]
const SUN := "fbe7b4"
const LAND := "55393a"
const SHADE := "21161b"
const HORIZON := -40.0
const STEP := 0.00003 # Each shape lies this much in front of the last, so that none flickers.

var _face: Node3D
var _depth := 0.001

static func build(parent: Node3D) -> void:
	_frame(parent)
	new()._photo(parent)

static func _frame(parent: Node3D) -> void:
	var half := SIZE * 0.5
	Geo.box(parent, Vector3(SIZE.x - 0.004, SIZE.y - 0.004, 0.008), Vector3(0, 0, -0.004), "4a3023")
	for side: int in [-1, 1]:
		Geo.box(parent, Vector3(SIZE.x, RIM, 0.012), Vector3(0, side * (half.y - RIM * 0.5), 0.004), FRAME)
		Geo.box(parent, Vector3(RIM, SIZE.y - RIM * 2.0, 0.012), Vector3(side * (half.x - RIM * 0.5), 0, 0.004), FRAME)
	# Rubbed pale where hands have held it.
	for mark: Array in [[-0.0985, -0.05, 0.002, 0.028], [0.0985, -0.038, 0.0018, 0.022], [-0.07, -0.0738, 0.03, 0.0014],
			[0.055, 0.0738, 0.018, 0.0014], [0.097, 0.072, 0.004, 0.004]]:
		Geo.box(parent, Vector3(mark[2], mark[3], 0.0004), Vector3(mark[0], mark[1], 0.0102), WORN)
	Geo.box(parent, Vector3(0.05, 0.096, 0.006), Vector3(0, -0.032, -0.032), FRAME, false, Vector3(29, 0, 0))

func _photo(parent: Node3D) -> void:
	# A prism runs along its own x: turned, its outline lies across the picture.
	_face = Geo.group(parent, Vector3.ZERO, "Photo")
	_face.rotation_degrees.y = 90
	var wide := SIZE.x * 500.0 - RIM * 1000.0
	var high := SIZE.y * 500.0 - RIM * 1000.0
	var edges := [high, 34.0, 14.0, -2.0, -15.0, -27.0, HORIZON]
	for i in SKY.size():
		_shape([Vector2(-wide, edges[i + 1]), Vector2(wide, edges[i + 1]), Vector2(wide, edges[i]), Vector2(-wide, edges[i])], SKY[i])
	_disc(Vector2(-8, HORIZON + 3), 13, SUN)
	_shape([Vector2(-wide, -high), Vector2(wide, -high), Vector2(wide, HORIZON - 2), Vector2(30, HORIZON),
			Vector2(-30, HORIZON), Vector2(-wide, HORIZON - 1)], LAND)
	_father()
	_toddler()
	_mother()
	_girl()

func _father() -> void:
	# Legs apart, broad in the shoulder.
	_limb(Vector2(-41, -10), Vector2(-46, -40), 9.5, 6)
	_limb(Vector2(-34, -10), Vector2(-29, -40), 9.5, 6)
	_limb(Vector2(-47, -40), Vector2(-52, -40.5), 4, 3)
	_limb(Vector2(-28, -40), Vector2(-23, -40.5), 4, 3)
	_shape([Vector2(-45, -13), Vector2(-30, -13), Vector2(-25, 22), Vector2(-31, 27), Vector2(-44, 27), Vector2(-49, 22)], SHADE)
	_limb(Vector2(-37, 25), Vector2(-37, 31), 6.5, 6.5)
	_disc(Vector2(-37, 36), 8.5, SHADE)
	# One arm hangs, the other carries: down to the elbow and under the child.
	_limb(Vector2(-29, 22), Vector2(-23, 6), 8, 5.5)
	_limb(Vector2(-23, 6), Vector2(-22, -9), 5.5, 3.6)
	_limb(Vector2(-45, 22), Vector2(-49, 2), 9, 7)
	_limb(Vector2(-49, 2), Vector2(-63, 8), 7, 5)

func _toddler() -> void:
	# Sitting on the arm against his shoulder: a big head, sky between it and his, legs dangling.
	_disc(Vector2(-56, 29), 7.5, SHADE)
	_disc(Vector2(-59, 35.5), 1.8, SHADE)
	_shape([Vector2(-62, 7), Vector2(-50, 7), Vector2(-49, 19), Vector2(-54, 23), Vector2(-59, 23), Vector2(-62, 18)], SHADE)
	_limb(Vector2(-53, 20), Vector2(-44, 22), 4.2, 3.4) # Round his neck.
	_limb(Vector2(-60, 9), Vector2(-67, -5), 6, 4)
	_disc(Vector2(-68, -6), 2.8, SHADE)
	_limb(Vector2(-55, 8), Vector2(-57, -10), 6, 4)
	_disc(Vector2(-58, -11), 2.8, SHADE)

func _mother() -> void:
	# A dress to the knee and long hair down her back.
	_limb(Vector2(14, -20), Vector2(13, -40), 4.6, 3.2)
	_limb(Vector2(21, -20), Vector2(22, -40), 4.6, 3.2)
	_limb(Vector2(12, -40.5), Vector2(8, -40.5), 3, 2.4)
	_limb(Vector2(23, -40.5), Vector2(27, -40.5), 3, 2.4)
	_shape([Vector2(5, -24), Vector2(29, -24), Vector2(21, 7), Vector2(14, 7)], SHADE)
	_shape([Vector2(14, 6), Vector2(21, 6), Vector2(25, 21), Vector2(21, 25), Vector2(14, 25), Vector2(10, 21)], SHADE)
	_limb(Vector2(17.5, 23), Vector2(17.5, 30), 4.5, 4.5)
	_disc(Vector2(18, 33.5), 7.2, SHADE)
	_shape([Vector2(5, 18), Vector2(14, 19), Vector2(18, 39), Vector2(13, 39), Vector2(9, 32)], SHADE)
	_limb(Vector2(11.5, 21), Vector2(5, -4), 4.6, 3)
	# Her hand reaches out and down to the girl's.
	_limb(Vector2(23, 21), Vector2(30, 3), 4.8, 3.6)
	_limb(Vector2(30, 3), Vector2(37, -13), 3.6, 2.8)
	_disc(Vector2(38, -14), 2.8, SHADE)

func _girl() -> void:
	# Up to her mother's waist: pigtails and a little flared dress.
	_disc(Vector2(59, -5), 6.8, SHADE)
	for side: int in [-1, 1]:
		_limb(Vector2(59 + side * 5, -2), Vector2(59 + side * 9, -3), 2.4, 2)
		_disc(Vector2(59 + side * 9.8, -4), 3.1, SHADE)
	_shape([Vector2(50, -30), Vector2(68, -30), Vector2(62, -11), Vector2(56, -11)], SHADE)
	_limb(Vector2(57, -15), Vector2(38, -14), 3.4, 2.6)
	_limb(Vector2(61, -13), Vector2(68, -23), 3.4, 2.4)
	for side: int in [-1, 1]:
		_limb(Vector2(59 + side * 3.5, -28), Vector2(59 + side * 4, -40), 3.6, 2.8)
		_limb(Vector2(59 + side * 4, -40.5), Vector2(59 + side * 7, -40.5), 2.6, 2.2)

# A convex shape, unshaded as print is.
func _shape(points: Array, color: String) -> void:
	_depth += STEP
	var outline := PackedVector2Array()
	for point: Vector2 in points:
		outline.append(point * 0.001)
	Geo.prism(_face, outline, -_depth - STEP * 0.5, -_depth, color).material_override = Geo.material(color, true)

func _disc(at: Vector2, radius: float, color: String) -> void:
	var points := []
	for i in 20:
		points.append(at + Vector2.from_angle(TAU * i / 20.0) * radius)
	_shape(points, color)

# An arm or a leg: a tapered strip with round ends.
func _limb(from: Vector2, to: Vector2, wide: float, narrow: float) -> void:
	var across := (to - from).normalized().orthogonal() * 0.5
	_shape([from + across * wide, to + across * narrow, to - across * narrow, from - across * wide], SHADE)
	_disc(from, wide * 0.5, SHADE)
	_disc(to, narrow * 0.5, SHADE)

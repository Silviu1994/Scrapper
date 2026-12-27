extends RefCounted

# Steel rails and rungs with a little orange. Local +Z is the side the climber stands on.
# Every beam is drawn and made solid in one go, so what is seen can be aimed at.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const HALF := 0.24 # From the middle to each rail.
const RAIL := 0.05
const PITCH := 0.27 # Between rungs.
const OVER := 0.25 # A leaning ladder sticks out this far past what it rests on.
const STEP_TOP := 1.8
const STEP_SPREAD := 0.52 # From the middle of a step ladder to the foot of each side.
const FOLDED := 2.0

# Leaning: `run` is how far the contact is behind the foot, `rise` how high it is.
static func lean(parent: Node3D, body: CollisionObject3D, run: float, rise: float) -> void:
	var along := Vector3(0, rise, -run).normalized()
	var length := Vector2(run, rise).length() + OVER
	_flight(parent, body, Vector3.ZERO, along * length, int(length / PITCH))

static func step(parent: Node3D, body: CollisionObject3D) -> void:
	for side: int in [1, -1]:
		var foot := Vector3(0, 0, STEP_SPREAD * side)
		var head := Vector3(0, STEP_TOP, 0.04 * side)
		# Treads on the climbing side only.
		_flight(parent, body, foot, head, 4 if side > 0 else 0)
	_beam(parent, body, Vector3(HALF * 2 + 0.08, 0.05, 0.16), Vector3(0, STEP_TOP, 0), Basis.IDENTITY, Sol.ORANGE)

static func folded(parent: Node3D, body: CollisionObject3D) -> void:
	_flight(parent, body, Vector3.ZERO, Vector3(0, FOLDED, 0), int(FOLDED / PITCH))
	_flight(parent, null, Vector3(0, 0, -0.07), Vector3(0, FOLDED, -0.07), 0)
	# Folded it is one flat thing, so aiming between the rungs takes it too.
	if body:
		var box := BoxShape3D.new()
		box.size = Vector3(HALF * 2, FOLDED, 0.08)
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position.y = FOLDED * 0.5
		body.add_child(shape)

static func lying(parent: Node3D, body: CollisionObject3D) -> void:
	_flight(parent, body, Vector3(0, 0.035, 0), Vector3(0, 0.035, -FOLDED), int(FOLDED / PITCH))

# Two rails from `from` to `to`, with rungs between them.
static func _flight(parent: Node3D, body: CollisionObject3D, from: Vector3, to: Vector3, rungs: int) -> void:
	var up := (to - from).normalized()
	var turn := Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up))
	var length := from.distance_to(to)
	for side: int in [-1, 1]:
		var offset := Vector3(side * HALF, 0, 0)
		_beam(parent, body, Vector3(RAIL, length, 0.07), (from + to) * 0.5 + offset, turn, Geo.STEEL)
		for end: Vector3 in [from + up * 0.04, to - up * 0.04]:
			_beam(parent, null, Vector3(RAIL + 0.012, 0.08, 0.082), end + offset, turn, Sol.ORANGE)
	for i in range(1, rungs + 1):
		var at := from + up * minf(PITCH * i, length - 0.05)
		_beam(parent, body, Vector3(HALF * 2 - RAIL, 0.035, 0.08), at, turn, Geo.EDGE)

static func _beam(parent: Node3D, body: CollisionObject3D, size: Vector3, at: Vector3, turn: Basis, color: String) -> void:
	var mesh := Geo.box(parent, size, at, color)
	mesh.basis = turn
	if body == null:
		return
	var box := BoxShape3D.new()
	# A little fatter than drawn, so that it is easy to aim at.
	box.size = size.max(Vector3.ONE * 0.08)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.transform = Transform3D(turn, at)
	body.add_child(shape)

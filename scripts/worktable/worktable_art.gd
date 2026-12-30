extends RefCounted

# A sturdy folding table: a steel top with a rubber mat, cream rails under it and two leg frames that
# hinge flat against its underside. Its own origin is on the floor, under the middle; local +Z is the front.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const SIZE := Vector3(1.4, 0.6, 1.0)
const SLAB := 0.07
const UNDER := SIZE.y - SLAB
const HINGE := UNDER - 0.035 # Height of the leg hinges.
const LEG := 0.065
const LEG_X := 0.62 # From the middle to each leg frame.
const LEG_Z := 0.4
const LEG_STEP := 0.30
const THICK := 0.13 # Folded, from the mat to the outside of the legs.
# Folded, it stands on its rear edge with the underside outwards: origin in the middle of the bottom edge.
const FOLD := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(0, SIZE.z * 0.5, SIZE.y))

# Standing on its legs. With a body, what is drawn is made solid too.
static func open(parent: Node3D, body: CollisionObject3D, height := SIZE.y) -> void:
	var extension := height - SIZE.y
	var top := Geo.group(parent, Vector3.UP * extension, "Top")
	_top(top)
	Geo.batch_static(top)
	for side: int in [-1, 1]:
		_leg(parent, side, 0.0, extension)
		for z: float in [-0.25, 0.25]:
			var foot := Vector3(side * (LEG_X - 0.02), 0.17 + extension, z)
			var head := Vector3(side * 0.27, height - SLAB - 0.015, z)
			var knee := foot.lerp(head, 0.5) + Vector3(-side * 0.025, -0.025, 0)
			_bar(parent, foot, knee)
			_bar(parent, knee, head)
			Geo.drum(parent, 0.026, 0.05, knee, Sol.ORANGE, Vector3(90, 0, 0))
		if body:
			for z: float in [-LEG_Z, LEG_Z]:
				_solid(body, Vector3(0.08, height - SLAB, 0.08), Vector3(side * LEG_X, (height - SLAB) * 0.5, z))
	Geo.batch_static(parent)
	Geo.clean_salvage_finish(parent)
	if body:
		_solid(body, Vector3(SIZE.x, SLAB, SIZE.z), Vector3(0, height - SLAB * 0.5, 0))

static func folded(parent: Node3D, body: CollisionObject3D) -> void:
	var table := Geo.group(parent, Vector3.ZERO, "Folded")
	table.transform = FOLD
	_top(table)
	for side: int in [-1, 1]:
		_leg(table, side, -side * PI / 2)
		for z: float in [-0.25, 0.25]:
			_bar(table, Vector3(side * 0.6, UNDER - 0.014, z), Vector3(side * 0.27, UNDER - 0.014, z))
			Geo.drum(table, 0.022, 0.05, Vector3(side * 0.44, UNDER - 0.022, z), Sol.ORANGE, Vector3(90, 0, 0))
	Geo.batch_static(table)
	Geo.clean_salvage_finish(table)
	if body:
		_solid(body, Vector3(SIZE.x, SIZE.z, THICK), Vector3(0, SIZE.z * 0.5, THICK * 0.5))

static func _top(parent: Node3D) -> void:
	Finish.plate(parent, Vector3(SIZE.x, SLAB - 0.004, SIZE.z), Vector3(0, SIZE.y - SLAB * 0.5 - 0.002, 0), Finish.STEEL, 0.012)
	Geo.rounded_box(parent, Vector3(SIZE.x - 0.12, 0.02, SIZE.z - 0.12), Vector3(0, SIZE.y - 0.01, 0), Geo.RUBBER, 0.008)
	Finish.plate(parent, Vector3(SIZE.x - 0.12, 0.012, SIZE.z - 0.1), Vector3(0, UNDER - 0.004, 0), Finish.CREAM, 0.005)
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			Finish.plate(parent, Vector3(0.12, SLAB + 0.004, 0.12),
				Vector3(x * (SIZE.x * 0.5 - 0.057), SIZE.y - SLAB * 0.5 - 0.002, z * (SIZE.z * 0.5 - 0.057)), Sol.ORANGE, 0.012)
		Finish.plate(parent, Vector3(0.04, 0.065, SIZE.z - 0.24), Vector3(x * (SIZE.x * 0.5 - 0.03), UNDER - 0.032, 0), Finish.CREAM, 0.008)
		Finish.plate(parent, Vector3(SIZE.x - 0.24, 0.065, 0.04), Vector3(0, UNDER - 0.032, x * (SIZE.z * 0.5 - 0.03)), Finish.CREAM, 0.008)
	Geo.label(parent, "WORKTABLE", Vector3(0, UNDER - 0.032, SIZE.z * 0.5 - 0.008), 0.05, Sol.INK)

# One end's pair of legs, their foot rail and hinges, swung this far in under the top.
static func _leg(parent: Node3D, side: int, swing: float, extension := 0.0) -> void:
	var leg := Geo.group(parent, Vector3(side * LEG_X, HINGE + extension, 0), "Leg%d" % (side + 1))
	leg.rotation.z = swing
	for z: float in [-LEG_Z, LEG_Z]:
		Geo.box(leg, Vector3(LEG, HINGE, LEG), Vector3(0, -HINGE * 0.5, z), Geo.DARK)
		Geo.box(leg, Vector3(LEG + 0.006, 0.05, LEG + 0.006), Vector3(0, -HINGE + 0.075, z), Sol.ORANGE)
		Geo.drum(leg, 0.035, 0.11, Vector3(0, 0, z), Geo.STEEL, Vector3(90, 0, 0))
		# Each inner tube overlaps the one above, even at full extension.
		var foot := -HINGE - extension
		if extension > 0.0:
			_tube(leg, z, -HINGE - minf(extension, LEG_STEP), LEG - 0.012)
			if extension > LEG_STEP + 0.001:
				_tube(leg, z, foot, LEG - 0.024)
		Geo.box(leg, Vector3(0.075, 0.025, 0.09), Vector3(0, foot + 0.0125, z), Geo.RUBBER)
	Geo.box(leg, Vector3(0.04, 0.04, LEG_Z * 2), Vector3(0, -HINGE - extension + 0.17, 0), Geo.STEEL)
	Geo.batch_static(leg)

static func _tube(parent: Node3D, z: float, bottom: float, width: float) -> void:
	var length := LEG_STEP + 0.09
	Geo.box(parent, Vector3(width, length, width), Vector3(0, bottom + length * 0.5, z), Geo.STEEL)

static func _bar(parent: Node3D, from: Vector3, to: Vector3) -> void:
	var run := to - from
	var bar := Geo.box(parent, Vector3(run.length(), 0.022, 0.035), (from + to) * 0.5, Geo.STEEL)
	bar.rotation.z = atan2(run.y, run.x)

static func _solid(body: CollisionObject3D, size: Vector3, center: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = center
	body.add_child(collider)

extends RefCounted

# The foundation a lined house stands on, and the one place that knows how high the ground is.
# Nothing saves a height: it always follows from the layout. A bare steel frame stands on the yard.
# Part of the ground, like the road: solid, nothing to take, and it stays when the house is gone.
const Porch := preload("res://scripts/salvage/porch.gd")
const Stairs := preload("res://scripts/salvage/frame_stairs.gd")
const HEIGHT := 0.45
const MARGIN := Porch.BACK # How far it reaches past the frame line.
const BOARDS := Porch.BOARDS # The porch deck lies on the concrete and comes level with the floor.
const STEPS := 3
const TREAD := 0.28
const RAMP := 0.75 # The steps are walked as a slope this long.
const GROUND := "ground" # Group of the bodies a load can be set down on.
const STEP_GROUP := "steps" # One node for each flight.
const CONCRETE := "a39c8f"
const FOOTING := "7f786d"
const NOSING := "b9b2a4"

static func raised(fittings: Dictionary) -> bool:
	return fittings.has("lining")

# How high is the ground here? The point is in world space. Its height does not matter.
static func height_at(plot: RefCounted, point: Vector3) -> float:
	for item: Dictionary in plot.items:
		var fittings: Dictionary = item.get("fittings", {})
		if raised(fittings):
			var local: Vector3 = plot.pose_of(item).affine_inverse() * point
			for area in _floors(fittings, item.size):
				if area.has_point(Vector2(local.x, local.z)):
					return HEIGHT
	return 0.0

# Does this whole outline stand at one height? In world metres.
static func is_level(plot: RefCounted, box: AABB) -> bool:
	var height := height_at(plot, box.get_center())
	for i in 4:
		var corner := box.position + Vector3(box.size.x * (i & 1), 0, box.size.z * (i >> 1))
		if height_at(plot, corner) != height:
			return false
	return true

# What the platform covers in house space: under the house, the porch and any roof stairs.
static func _floors(fittings: Dictionary, bays: Vector2i) -> Array[Rect2]:
	var span := Vector2(bays) * BuildingModules.FRAME_CELL
	var areas: Array[Rect2] = [Rect2(-span * 0.5, span).grow(MARGIN)]
	var porch := Porch.plan(fittings, bays)
	if porch:
		areas.append(porch.deck)
	for slot: String in fittings:
		if slot.begins_with("stairs_"):
			areas.append(Stairs.area(Stairs.from_slot(slot, bays)))
	return areas

static func build(parent: Node3D, plot: RefCounted) -> void:
	for item: Dictionary in plot.items:
		var fittings: Dictionary = item.get("fittings", {})
		if not raised(fittings):
			continue
		var house := Geo.group(parent, Vector3.ZERO, "Platform")
		house.transform = plot.pose_of(item)
		var bays: Vector2i = item.size
		var areas := _floors(fittings, bays)
		var porch := Porch.plan(fittings, bays)
		for i in areas.size():
			_block(house, areas[i], BOARDS if porch and i == 1 else 0.0)
		if porch:
			var deck: Rect2 = porch.deck
			_steps(house, Transform3D(Basis.IDENTITY, Vector3(porch.door, 0, deck.end.y)), Porch.STEPS_WIDE)
		for door: Array in _plain_doors(bays, fittings):
			_steps(house, door[0], door[1])
		for slot: String in fittings:
			if slot.begins_with("stairs_"):
				_stair_steps(house, Stairs.from_slot(slot, bays), fittings[slot] == "stairs_reverse")
		Geo.batch_static(house)

# [pose, width of the steps] of each outer door without a porch, in house space. They start at the
# edge of the platform and end well within 1.2 m of the wall.
static func _plain_doors(bays: Vector2i, fittings: Dictionary) -> Array:
	var porch := Porch.plan(fittings, bays)
	var span := Vector2(bays) * BuildingModules.FRAME_CELL
	var result := []
	for door: Array in outer_doors(Transform3D.IDENTITY, span, fittings):
		var at: Transform3D = door[0]
		if porch and at.origin.is_equal_approx(Vector3(porch.door, 0, span.y * 0.5)):
			continue
		result.append([at.translated_local(Vector3.BACK * MARGIN), door[1] + Porch.STEPS_WIDE - Porch.DOOR_WIDE])
	return result

# What those steps cover, in world space. Grass keeps off it.
static func step_boxes(at: Transform3D, bays: Vector2i, fittings: Dictionary) -> Array[AABB]:
	var boxes: Array[AABB] = []
	for door: Array in _plain_doors(bays, fittings):
		boxes.append(at * door[0] * AABB(Vector3(-door[1] * 0.5, 0, 0), Vector3(door[1], 0, RAMP)))
	return boxes

# [pose, width] of each outer door. Local +Z leads away from the house.
static func outer_doors(at: Transform3D, span: Vector2, fittings: Dictionary) -> Array:
	var doors := []
	for slot: String in fittings:
		var kind: String = fittings[slot]
		if kind not in ["single_door", "double_door"]:
			continue
		var edge := slot.get_slice(":", 0)
		var width := float(BuildingBlueprint.wall_width(kind))
		var along := slot.get_slice(":", 1).to_int() + width * 0.5
		var middle := Vector3(along - span.x * 0.5, 0, span.y * (0.5 if edge == "front" else -0.5))
		if edge in ["left", "right"]:
			middle = Vector3(span.x * (0.5 if edge == "right" else -0.5), 0, along - span.y * 0.5)
		var yaw: int = {"front": 0, "rear": 180, "left": -90, "right": 90}[edge]
		doors.append([at * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), middle), width])
	return doors

# Concrete on a wider footing, with a joint every three metres.
static func _block(house: Node3D, area: Rect2, below: float) -> void:
	var tall := HEIGHT - below
	var size := Vector3(area.size.x, tall, area.size.y)
	var middle := Vector3(area.get_center().x, -below - tall * 0.5, area.get_center().y)
	Geo.solid(house, size, middle).add_to_group(GROUND)
	Geo.box(house, size, middle, CONCRETE)
	Geo.box(house, Vector3(size.x + 0.06, 0.12, size.z + 0.06), Vector3(middle.x, 0.06 - HEIGHT, middle.z), FOOTING)
	for i in range(1, ceili(size.x / 3.0)):
		var x := area.position.x + size.x * i / ceilf(size.x / 3.0)
		Geo.box(house, Vector3(0.015, tall - 0.01, size.z + 0.004), Vector3(x, middle.y - 0.005, middle.z), FOOTING)
	for i in range(1, ceili(size.z / 3.0)):
		var z := area.position.y + size.z * i / ceilf(size.z / 3.0)
		Geo.box(house, Vector3(size.x + 0.004, tall - 0.01, 0.015), Vector3(middle.x, middle.y - 0.005, z), FOOTING)

# Steps down to the yard. Local +Z leads away from the edge of the platform.
static func _steps(house: Node3D, at: Transform3D, width: float) -> void:
	var flight := Geo.group(house, Vector3.ZERO, "Steps")
	flight.transform = at
	flight.add_to_group(STEP_GROUP)
	var rise := HEIGHT / STEPS
	for i in range(1, STEPS):
		var top := HEIGHT - rise * i
		var z := TREAD * (i - 0.5)
		Geo.box(flight, Vector3(width, top, TREAD), Vector3(0, top * 0.5 - HEIGHT, z), CONCRETE)
		Geo.box(flight, Vector3(width + 0.02, 0.035, 0.05), Vector3(0, top - 0.0165 - HEIGHT, z + TREAD * 0.5 - 0.02), NOSING)
	Geo.batch_static(flight)
	var body := StaticBody3D.new()
	flight.add_child(body)
	var wedge := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for side: int in [-1, 1]:
		var x := side * width * 0.5
		points.append_array([Vector3(x, 0, 0), Vector3(x, -HEIGHT, 0), Vector3(x, -HEIGHT, RAMP)])
	wedge.points = points
	var shape := CollisionShape3D.new()
	shape.shape = wedge
	body.add_child(shape)

# The roof stairs begin at one end of their bay, so their steps come in from that side.
static func _stair_steps(house: Node3D, root: Transform3D, reverse: bool) -> void:
	var side := 1.0 if reverse else -1.0
	var foot := Vector3(side * (Stairs.BAY * 0.5 - 0.005), 0, Stairs.OFFSET + Stairs.WIDTH * 0.5)
	_steps(house, root * Transform3D(Basis(Vector3.UP, side * PI / 2), foot), Stairs.WIDTH)

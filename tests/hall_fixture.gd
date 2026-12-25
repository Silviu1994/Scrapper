extends "res://tests/play_fixture.gd"

const MAP := preload("res://scripts/ui/block_map.gd")
const BOLTS := ["bolt", "bolt"]
const SCREWS := ["screw", "screw", "screw", "screw"]

var hall_prefix: String
var hall_pose: Transform3D

func corners(width: float, height: float) -> Array:
	var x := width * 0.5 - 0.24
	var y := height * 0.5 - 0.24
	return [Vector2(-x, y), Vector2(x, y), Vector2(x, -y), Vector2(-x, -y)]

# The measurements are from the original yard, independent of the bay generator.
# A saved joint index must still select the same physical head on every non-wall.
func mounted(key: String, kind: String, center: Vector3, size: Vector3, yaw: int,
		metal: int, tools: Array, points: Array, needs: Array = []) -> void:
	var id := hall_prefix + key
	var part: ScrapComponent = parts.get(id)
	if not part:
		check(false, "Missing original ID " + id)
		return
	var spec := part.data
	var pose := hall_pose * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), center)
	var drop := pose * Vector3(0, -center.y, size.z * 0.5)
	var matches: bool = (part.global_transform.is_equal_approx(pose) and spec.size.is_equal_approx(size)
		and spec.kind == kind and spec.connections == tools and spec.metal == metal
		and spec.electronics == (2 if key == "pump" else 0) and spec.board_count == int(key == "pump")
		and spec.drop_origin.is_equal_approx(drop) and spec.release.is_equal_approx(drop + pose.basis.z * 1.32)
		and spec.drop_at_joint == (kind in ["wall", "roof"]) and spec.requires.size() == needs.size()
		and part.bolts.size() == points.size())
	for required: String in needs:
		matches = matches and spec.requires.has(hall_prefix + required)
	for i in points.size():
		var head := Vector3(points[i].x, points[i].y, size.z * 0.5 + 0.084)
		matches = matches and part.bolts[i].position.is_equal_approx(head)
	check(matches, "Placement, joints, supports, drop and yield for " + id)

# Use the original world dimensions and post clearances as the reference,
# independently of how the blueprint divides its footprint into bays.
func check_hall(id: String, blueprint: BuildingBlueprint, origin: Vector3, size: Vector3, opening: float) -> Dictionary:
	hall_prefix = id + "_"
	hall_pose = Transform3D(Basis(Vector3.UP, PI), origin)
	var hall: Dictionary = MAP.building_counts(line)[id]
	var total := Vector2i.ZERO
	for item: Dictionary in hall.remaining:
		total += Vector2i(item.metal, item.electronics)
	var x := size.x * 0.5 - 0.15
	var y := size.y * 0.5
	var z := size.z * 0.5 - 0.15
	var panel := (size.x - 0.6 - opening) * 0.5
	var span := size.x * 0.5 + 0.14
	check(blueprint.dimensions().is_equal_approx(size) and hall.plan.pose.is_equal_approx(hall_pose)
		and hall.plan.size.is_equal_approx(Vector2(size.x, size.z)) and hall.plan.entry.is_equal_approx(Vector3(0, 0, z))
		and hall.remaining.size() == 13 and total == Vector2i(47, 2) and hall.shutter_closed,
		id + " map retains 13 loads worth 47 Metal and 2 Circuits behind the original shutter")
	var shutter_x := opening * 0.5 - 0.19
	mounted("door", "door", Vector3(0, y, z), Vector3(opening, size.y, 0.16), 0,
		4, BOLTS, [Vector2(-shutter_x, 0.52), Vector2(shutter_x, -0.52)])
	# Both hall machines fit the 5 cm shelf grid at mount time. Keep the
	# original art and joint order, then check the scaled sockets on the body.
	var source := Vector3(1.1, 1.22, 0.88)
	var sockets := PackedVector2Array([Vector2(-0.36, -0.29), Vector2(0.36, -0.29)])
	var machine: Dictionary = line.catalog.get(hall_prefix + "pump", {})
	check(machine.get("source_size") == source and machine.get("source_points") == sockets,
		id + " retains the original machine dimensions and joint order")
	var fitted := Vector3(1.05, 1.20, 0.90)
	var scale_xy := Vector2(fitted.x / source.x, fitted.y / source.y)
	mounted("pump", "machine", Vector3(0, 0.61, -0.75), fitted, 0,
		6, ["bolt", "seized"], [sockets[0] * scale_xy, sockets[1] * scale_xy])
	mounted("rear", "wall", Vector3(0, y, -z), Vector3(size.x - 0.6, size.y, 0.16), 180,
		3, SCREWS, corners(size.x - 0.6, size.y))
	for side: int in [-1, 1]:
		var suffix := "_l" if side < 0 else "_r"
		mounted("front" + suffix, "wall", Vector3(side * (opening + panel) * 0.5, y, z), Vector3(panel, size.y, 0.16), 0,
			3, SCREWS, corners(panel, size.y))
		mounted("side" + suffix, "wall", Vector3(side * x, y, 0), Vector3(size.z - 0.6, size.y, 0.16),
			side * 90, 3, SCREWS, corners(size.z - 0.6, size.y))
		mounted("roof" + suffix, "roof", Vector3(side * span * 0.5, size.y + 0.2, 0), Vector3(span, 0.4, size.z + 0.28), 0,
			5, BOLTS, [Vector2(0.19 - span * 0.5, 0), Vector2(span * 0.5 - 0.19, 0)])
		for front: bool in [true, false]:
			var post := ("post" if front else "back") + suffix
			var center := Vector3(side * x, y, z if front else -z)
			mounted(post, "beam", center, Vector3(0.3, size.y, 0.3), 0 if front else 180,
				3, ["seized", "seized"], [Vector2(0, 0.52), Vector2(0, -0.52)],
				["roof" + suffix, "front" + suffix if front else "rear", "side" + suffix])
	return hall

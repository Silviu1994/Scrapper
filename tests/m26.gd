extends "res://tests/play_fixture.gd"

# Fixed measurements from the pre-M19.6 Metal Shack. Check the actual
# spawned parts, including the physical head corresponding to each save index.
const SHACK := preload("res://data/objects/metal_shack.tres")
const MAP := preload("res://scripts/ui/block_map.gd")
const ORIGIN := Vector3(15, 0, -61)
const LOCKER := "locker_01/door"
const BOLTS := ["bolt", "bolt"]
const SCREWS := ["screw", "screw", "screw", "screw"]
const SEIZED := ["seized", "seized"]

func run() -> void:
	await restore()
	manifest()
	custom_bays()
	if not failures:
		await resume_shack()
	finish()

func custom_bays() -> void:
	var original: Dictionary = MAP.building_counts(line).shack
	check(original.shutter_closed and original.remaining.size() == 16
		and original.furniture.has("locker_01"), "Map separates the locker and marks the closed shutter")
	var plan: BuildingBlueprint = SHACK.duplicate(true)
	plan.width = 3
	plan.hall.bay_size = Vector3(3.6, 3.15, 3.5)
	plan.hall.shutter_width = 3.2
	var jobs := {}
	plan.mount(jobs, "test", Vector3.ZERO, PI / 2)
	check(jobs.size() == 16 and jobs.test_door.size.is_equal_approx(Vector3(3.2, 3.15, 0.16))
		and jobs.test_door.center.is_equal_approx(Vector3(3.35, 1.575, 0))
		and jobs.test_front_l.size.is_equal_approx(Vector3(3.5, 3.15, 0.16))
		and jobs.test_rear.size.is_equal_approx(Vector3(10.2, 3.15, 0.16))
		and jobs.test_roof_r.size.is_equal_approx(Vector3(5.54, 0.4, 7.28))
		and jobs.test_back_r.center.is_equal_approx(Vector3(-3.35, 1.575, -5.25))
		and SHACK.dimensions().is_equal_approx(Vector3(9, 2.85, 6.6)),
		"Resizing and rotating another hall recomputes spans, roof and supports independently")
	plan.hall.shutter_width = 7
	check(not plan.expand(), "Reject a shutter leaving too little room for the original glazing")
	plan.hall.shutter_width = 3.2
	plan.wall_fittings.front_r = "window"
	check(not plan.expand(), "Reject duplicate legacy insert keys")
	plan.wall_fittings = {}
	plan.omitted = [Vector2i.ZERO]
	check(not plan.expand(), "Reject missing cells beneath spanning hall assemblies")

func corners(x: float, y: float) -> Array:
	return [Vector2(-x, y), Vector2(x, y), Vector2(x, -y), Vector2(-x, -y)]

func mounted(key: String, kind: String, center: Vector3, size: Vector3, yaw: int,
		metal: int, tools: Array, points: Array, needs: Array = []) -> void:
	var id := "shack_" + key
	var part: ScrapComponent = parts.get(id)
	if not part:
		check(false, "Missing original ID " + id)
		return
	var spec := part.data
	var root_pose := Transform3D(Basis(Vector3.UP, PI), ORIGIN)
	var pose := root_pose * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), center)
	var drop := pose * Vector3(0, -center.y, size.z * 0.5)
	var matches: bool = (part.global_transform.is_equal_approx(pose) and spec.size.is_equal_approx(size)
		and spec.kind == kind and spec.connections == tools and spec.metal == metal
		and spec.electronics == (2 if key == "pump" else 0) and spec.board_count == int(key == "pump")
		and spec.drop_origin.is_equal_approx(drop) and spec.release.is_equal_approx(drop + pose.basis.z * 1.32)
		and spec.drop_at_joint == (kind in ["wall", "roof"]) and spec.requires.size() == needs.size()
		and part.bolts.size() == points.size())
	for required: String in needs:
		matches = matches and spec.requires.has("shack_" + required)
	var seat := size.z * 0.5 + (0.028 if kind in ["panel", "part"] else 0.084)
	for i in points.size():
		var head := Vector3(points[i].x, points[i].y, seat)
		matches = matches and part.bolts[i].position.is_equal_approx(head)
	check(matches, "Preserve placement, fastener order, supports, drop and yield for " + id)

func manifest() -> void:
	check(SHACK is BuildingBlueprint and SHACK.dimensions().is_equal_approx(Vector3(9, 2.85, 6.6))
		and line.catalog.shack_door.footprint.size.is_equal_approx(Vector2(9, 6.6))
		and line.catalog.shack_door.footprint.entry.is_equal_approx(Vector3(0, 0, 3.15)),
		"Keep the original footprint and centered shutter in the generated plan")
	mounted("door", "door", Vector3(0, 1.425, 3.15), Vector3(2.4, 2.85, 0.16), 0,
		4, BOLTS, [Vector2(-1.01, -0.52), Vector2(1.01, 0.52)])
	mounted("pump", "machine", Vector3(0, 0.61, -0.75), Vector3(1.1, 1.22, 0.88), 0,
		6, ["bolt", "seized"], [Vector2(-0.36, -0.29), Vector2(0.36, -0.29)])
	mounted("window", "panel", Vector3(-2.7, 1.66, 3.265), Vector3(2.04, 1.24, 0.18), 0,
		2, SCREWS, corners(0.935, 0.535))
	mounted("vent", "panel", Vector3(2.7, 1.66, 3.335), Vector3(1.4, 1.24, 0.085), 0,
		1, SCREWS, corners(0.615, 0.535))
	mounted("fan", "part", Vector3(2.7, 1.66, 3.162), Vector3(1.19, 1.03, 0.18), 0,
		2, BOLTS, [Vector2(-0.49, 0), Vector2(0.49, 0)], ["vent"])
	mounted("rear", "wall", Vector3(0, 1.425, -3.15), Vector3(8.4, 2.85, 0.16), 180,
		3, SCREWS, corners(3.96, 1.185))
	for side: int in [-1, 1]:
		var suffix := "_l" if side < 0 else "_r"
		mounted("front" + suffix, "wall", Vector3(side * 2.7, 1.425, 3.15), Vector3(3, 2.85, 0.16), 0,
			3, SCREWS, corners(1.26, 1.185), ["window"] if side < 0 else ["vent", "fan"])
		mounted("side" + suffix, "wall", Vector3(side * 4.35, 1.425, 0), Vector3(6, 2.85, 0.16),
			side * 90, 3, SCREWS, corners(2.76, 1.185))
		mounted("roof" + suffix, "roof", Vector3(side * 2.32, 3.05, 0), Vector3(4.64, 0.4, 6.88), 0,
			5, BOLTS, [Vector2(-2.13, 0), Vector2(2.13, 0)])
		for front: bool in [true, false]:
			var post := ("post" if front else "back") + suffix
			var center := Vector3(side * 4.35, 1.425, 3.15 if front else -3.15)
			mounted(post, "beam", center, Vector3(0.3, 2.85, 0.3), 0 if front else 180,
				3, SEIZED, [Vector2(0, -0.52), Vector2(0, 0.52)],
				["roof" + suffix, "front" + suffix if front else "rear", "side" + suffix])
		var wall: Dictionary = line.catalog["shack_front" + suffix]
		check(wall.opening.is_equal_approx(Vector2(1.84 if side < 0 else 1.2, 1.04))
			and is_equal_approx(wall.opening_y, 0.235)
			and is_equal_approx(line.catalog["shack_roof" + suffix].stack_height, 1.72 if side < 0 else 0.53),
			"Original cutout and roof stack on " + suffix)
	check(line.catalog[LOCKER].origin.is_equal_approx(Vector3(17.6, 0, -60.7))
		and line.catalog[LOCKER].basis.is_equal_approx(Basis(Vector3.UP, deg_to_rad(202)))
		and not parts[LOCKER].is_visible_in_tree(), "Locker 17 stays behind the closed shell")

func resume_shack() -> void:
	var old := saves._snapshot().duplicate(true)
	old.version = 7
	old.line.bolts.shack_window = [1, 1, 1, 1]
	old.line.bolts.shack_front_l = [1, 0.375, 0, 1]
	old.line.bolts.shack_door = [1, 1]
	old.line.bolts.shack_roof_r = [1, 1]
	old.line.held = "shack_window"
	old.line.dropped.shack_door = [0, 0.14, -75]
	old.refined.metal = 5
	write_slot(old)
	await restore()
	var wall: ScrapComponent = parts.shack_front_l
	var hall: Dictionary = MAP.building_counts(line).shack
	check(not hall.shutter_closed and hall.remaining.size() == 13 and hall.furniture.has("locker_01"),
		"Map reloads the entrance and excludes detached parts regardless of payment")
	check(line.held == "shack_window" and not parts.shack_window.visible
		and line.dropped.has("shack_door") and parts.shack_door.packed and parts.shack_door.visible
		and not parts.shack_roof_r.visible and state.refined.metal == 5 and parts[LOCKER].is_visible_in_tree()
		and line.progress(wall.id, 1) == 0.375 and wall.bolts[1].visible and not wall.bolts[0].visible,
		"Restore a held window, loose shutter, paid roof and partially unscrewed front panel")
	if failures:
		return
	check(process_load("shack_window", 2) and sight(wall.id, 1), "Deliver the saved frame and target the original screw")
	if failures:
		return
	turn_bolt(4)
	check(line.progress(wall.id, 1) == 1 and not line.progress(wall.id, 2) and saves.save(),
		"Resume only the selected screw after conversion")
	await restore()
	check(state.refined.metal == 7 and not line.pick_up("shack_window") and not line.pick_up("shack_roof_r")
		and line.dropped.has("shack_door") and parts.shack_front_l.bolts[2].visible
		and not parts.shack_front_l.bolts[1].visible, "Reload one payment and the remaining physical fastener")

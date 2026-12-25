extends "res://tests/play_fixture.gd"

const WALL := "garage_01_partition_x_1_0"
const POST := "garage_01_post_1_1"
const REAR := "garage_01_post_1_0"
const PANEL := "garage_01_wall_front_1"

func run() -> void:
	await restore()
	edge_cases()
	if not failures:
		await previous_layout()
	finish()

func edge_cases() -> void:
	var plan := BuildingBlueprint.new()
	plan.width = 3
	plan.depth = 3
	for pair: Vector4i in [Vector4i(0, 0, 0, 0), Vector4i(0, 0, 1, 1), Vector4i(2, 0, 3, 0),
			Vector4i(0, 0, -1, 0), Vector4i(2, 2, 0, 2)]:
		plan.partitions = [pair]
		if plan.expand() != null:
			check(false, "Reject invalid neighbors " + str(pair))
			return
	plan.partitions = [Vector4i(0, 0, 1, 0), Vector4i(0, 1, 0, 0)]
	check(plan.expand() == null, "Reject partitions sealing off a cell from the entrance")
	# Both cells can name an edge. A T junction must still have only one post.
	plan.partitions = [Vector4i(0, 0, 1, 0), Vector4i(1, 0, 0, 0), Vector4i(1, 1, 1, 0),
		Vector4i(0, 1, 1, 1), Vector4i(1, 0, 1, 1)]
	var model := ScrapLine.new()
	model.state = state
	var origin := Vector3(0, 0, -75)
	plan.mount(model.catalog, "a", origin, 0)
	var panels := 0
	var posts := {}
	for part: Dictionary in model.catalog.values():
		if part.get("partition", false):
			panels += 1
		if part.kind == "beam":
			posts[part.center] = true
	check(model.catalog.size() == 32 and panels == 3 and posts.size() == 15,
		"Three interior edges, three new post locations and no duplicates from reverse declarations")
	if failures:
		return
	var supports: Array = model.catalog.a_post_1_1.requires
	check(supports.size() == 5 and supports.has("a_partition_x_1_0") and supports.has("a_partition_x_1_1")
		and supports.has("a_partition_z_1_1") and supports.has("a_roof_0") and supports.has("a_roof_1"),
		"One central post carries all three incident partitions and both adjoining roofs")
	check(model.catalog.a_post_0_0.requires.size() == 3
		and model.catalog.a_post_1_0.requires.has("a_partition_x_1_0")
		and model.catalog.a_post_2_1.requires.has("a_partition_z_1_1"),
		"Perimeter and interior junctions share the same support graph")
	plan.partitions.reverse()
	plan.mount(model.catalog, "b", origin, PI / 2)
	var a: Dictionary = model.catalog.a_partition_z_1_1
	var b: Dictionary = model.catalog.b_partition_z_1_1
	check(a.approach.is_equal_approx(Vector3.BACK) and b.approach.is_equal_approx(Vector3.RIGHT)
		and (b.center - origin).is_equal_approx((a.center - origin).rotated(Vector3.UP, PI / 2))
		and (b.release - origin).is_equal_approx((a.release - origin).rotated(Vector3.UP, PI / 2))
		and model.turn("a_partition_z_1_1", 2, 0.25, origin, "screwdriver")
		and model.progress("b_partition_z_1_1", 2) == 0,
		"Reordering edges and rotating a second placement keeps stable local keys and independent work")

func previous_layout() -> void:
	var original := saves._snapshot().duplicate(true)
	original.line.erase("legacy_partition")
	original.line.erase("steel_frame")
	original.line.erase("wide_cells")
	var early := original.duplicate(true)
	early.line.bolts[PANEL] = [0.65, 0, 0, 1]
	write_slot(early)
	await restore()
	check(not line.steel_frame and parts.has_all([WALL, POST]) and is_equal_approx(line.progress(PANEL, 0), 0.65)
		and line.progress(PANEL, 3) == 1 and saves.save(),
		"An older garage gains the partition without losing existing work")
	var bad := read_file(slot)
	bad.line.bolts[POST] = [1, 0]
	check(not saves.validate(bad), "Reject early work on an interior post")
	var old := original.duplicate(true)
	for id: String in ["garage_01_wall_rear_0", "garage_01_wall_rear_1"]:
		old.line.bolts[id] = [1, 1, 1, 1]
	for id: String in ["garage_01_roof_0", "garage_01_roof_1"]:
		old.line.bolts[id] = [1, 1]
	old.refined.metal = 16
	old.line.bolts[REAR] = [1, 0.5]
	slot = folder + "/old_post.json"
	write_slot(old)
	await restore()
	check(not parts.has(WALL) and not parts.has(POST) and line.progress(REAR, 1) == 0.5
		and not line.blocker(REAR) and state.refined.metal == 16 and saves.save(),
		"Previously loosened post keeps the open floor plan and its 16 Metal of prior deliveries")
	if failures:
		return
	bad = read_file(slot)
	bad.line.legacy_partition = false
	check(not saves.validate(bad), "A current rear post cannot bypass the partition")
	bad = read_file(slot)
	bad.line.bolts[WALL] = [1, 1, 1, 1]
	bad.refined.metal += 3
	check(not saves.validate(bad), "A legacy open bay cannot claim an absent wall")
	await restore()
	check(not parts.has(WALL) and not parts.has(POST) and line.progress(REAR, 1) == 0.5
		and game.town.turn(parts[REAR], 1, 5, "wrench") and line.dropped.has(REAR) and saves.save(),
		"Finish the historical support and save its one physical load")
	var cargo := original.duplicate(true)
	cargo.line.bolts[PANEL] = [1, 1, 1, 1]
	cargo.line.dropped[PANEL] = [24.8, 0.14, -58.5]
	slot = folder + "/old_cargo.json"
	write_slot(cargo)
	await restore()
	check(not parts.has(WALL) and not parts.has(POST) and line.dropped.has(PANEL)
		and game.town.pick_up(parts[PANEL]) and saves.save(), "Leave room to collect a pre-existing pallet")
	await restore()
	check(line.held == PANEL and not parts.has(WALL) and not parts.has(POST) and not state.refined.metal,
		"Carrying the old pallet away never respawns the partition or credits free Metal")

extends "res://tests/play_fixture.gd"

const SHOP_PLAN := preload("res://data/objects/repair_shop.tres")
const MAP := preload("res://scripts/ui/block_map.gd")

func run() -> void:
	await restore()
	variations()
	masks()
	if not failures:
		await old_cargo()
	finish()

func variations() -> void:
	var plan: BuildingBlueprint = SHOP_PLAN.duplicate()
	plan.wide_grid = true
	var model := ScrapLine.new()
	model.state = state
	var origin := Vector3(0, 0, -75)
	plan.mount(model.catalog, "a", origin, 0)
	plan.variation_seed += 1
	plan.mount(model.catalog, "b", origin, 0)
	plan.variation_seed -= 1
	plan.mount(model.catalog, "c", origin, -PI / 2)
	var items := model.catalog
	check(items.has_all(["a_wall_right_1_window", "b_wall_rear_0_window", "b_wall_front_1",
			"c_wall_right_1_window", "a_desk/top", "c_desk/top"])
		and not items.has("b_desk/top") and not items.has("b_wall_right_1_window")
		and items.a_roof_0.paint == items.c_roof_0.paint and items.b_roof_0.paint != items.a_roof_0.paint,
		"Repeated seed restores both entrances, window, paint and desk without mutating resources")
	if failures:
		return
	var pose := Transform3D(Basis(Vector3.UP, -PI / 2), origin)
	for id: String in items:
		if not id.begins_with("a_"):
			continue
		var part: Dictionary = items[id]
		var other: Dictionary = items["c_" + id.trim_prefix("a_")]
		if (not other.center.is_equal_approx(pose * (part.center - origin))
				or not other.release.is_equal_approx(pose * (part.release - origin))
				or not other.basis.is_equal_approx(pose.basis * part.basis)
				or part.points != other.points):
			check(false, "Rotate " + id)
			return
	var halls := MAP.building_counts(model)
	var view: Dictionary = halls.c.plan
	check(view.tiles.size() == 3 and view.tiles.has(Vector3(-2.5, 0, 2.5))
		and not view.tiles.has(Vector3(2.5, 0, 2.5))
		and view.entries.size() == 2 and halls.b.plan.entries.size() == 1
		and (view.pose * view.entries[0]).is_equal_approx(origin + Vector3(-5, 0, -2.5))
		and (view.pose * view.entries[1]).is_equal_approx(origin + Vector3(0, 0, 2.5))
		and halls.c.furniture.c_desk == items["c_desk/top"].origin,
		"Rotate every mount, drop, map tile, entrance and desk marker as one placement")
	for i in 4:
		model.turn("a_wall_right_1_window", i, 5, origin, "screwdriver")
	halls = MAP.building_counts(model)
	check(halls.a.remaining.size() == 16 and halls.c.remaining.size() == 17
		and not model.progress("c_wall_right_1_window", 0), "Independent counts for identical presets")

func masks() -> void:
	var plan := BuildingBlueprint.new()
	plan.wide_grid = true
	plan.omitted = [Vector2i.ZERO]
	check(not plan.expand(), "Reject an empty footprint")
	plan.width = 3
	plan.depth = 3
	plan.omitted = [Vector2i(3, 0)]
	check(not plan.expand(), "Reject out-of-range omissions")
	plan.omitted = [Vector2i.ONE, Vector2i.ONE]
	check(not plan.expand(), "Reject duplicate omissions")
	plan.omitted = [Vector2i(0, 1), Vector2i(1, 0)]
	check(not plan.expand(), "Reject a footprint connected only at a corner")
	plan.omitted = [Vector2i.ONE]
	plan.partitions = [Vector4i(0, 1, 1, 1)]
	check(not plan.expand(), "Reject partitions across a gap")
	plan.partitions = []
	var jobs := {}
	plan.mount(jobs, "ring", Vector3.ZERO, 0)
	check(jobs.has_all(["ring_roof_1", "ring_roof_1_2", "ring_wall_front_1", "ring_wall_rear_1_2"])
		and jobs.ring_roof_1.center.z == -5 and jobs.ring_roof_1_2.center.z == 5
		and is_equal_approx(jobs.ring_roof_1.size.z, 5.32) and is_equal_approx(jobs.ring_roof_1_2.size.z, 5.32)
		and jobs.ring_post_1_1.requires.has("ring_roof_1")
		and not jobs.ring_post_1_1.requires.has("ring_roof_1_2")
		and jobs.ring_post_1_2.requires.has("ring_roof_1_2")
		and not jobs.ring_post_1_2.requires.has("ring_roof_1"),
		"Split roof runs and their support lists across a courtyard")
	plan.omitted = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2)]
	plan.width = 2
	var layout := BuildingPreset.new()
	plan.presets = [layout]
	layout.entrances = [1]
	check(not plan.expand(), "Reject an entrance in an empty column")
	layout.entrances = [0, 0]
	check(not plan.expand(), "Reject duplicate entrances")
	layout.entrances = [0]
	layout.wall_fittings = {"wall_front_0": "window"}
	check(not plan.expand(), "A preset cannot block an entrance with a fitting")
	layout.wall_fittings = {}
	layout.furniture = preload("res://data/objects/office_desk.tres")
	layout.furniture_key = "desk"
	layout.furniture_cell = Vector2i.ONE
	check(not plan.expand(), "Reject a desk in an omitted cell")
	layout.furniture_cell = Vector2i.ZERO
	layout.offset = Vector2(2.1, 0)
	check(not plan.expand(), "Reject furniture crossing a panel")
	layout.offset = Vector2.ZERO
	layout.yaw_degrees = 90
	check(plan.expand() != null, "Accept a rotated desk inside a valid cell")

func old_cargo() -> void:
	var old := saves._snapshot().duplicate(true)
	old.line.wide_cells = false
	old.line.erase("repair_layout")
	var wall := "garage_01_wall_rear_0"
	var desk := "garage_01_wall_rear_1"
	var recess := "garage_01_wall_front_1"
	for id: String in [wall, desk, recess]:
		old.line.bolts[id] = [1, 1, 1, 1]
	old.line.dropped[wall] = [23.65, 0.14, -77.9]
	old.line.dropped[desk] = [27.29, 0.14, -76.4]
	old.line.dropped[recess] = [23.65, 0.14, -76.4]
	write_slot(old)
	await restore()
	check(line.dropped.size() == 3 and parts[wall].global_position.x < 22
		and parts[desk].global_position.x < 22 and parts[wall].position.distance_to(parts[desk].position) > 1
		and parts[recess].global_position.distance_to(Vector3(23.65, 0.14, -76.4)) < 0.06
		and not state.refined.metal and saves.save() and read_file(slot).line.repair_layout,
		"Move two obstructed older loads to separate spaces, leaving the notch pallet where it was")
	var position: Vector3 = parts[wall].global_position
	await restore()
	check(parts[wall].global_position.distance_to(position) < 0.06 and line.dropped.size() == 3
		and line.catalog["repair_01_desk/drawer"].origin.is_equal_approx(Vector3(27.29, 0, -76.4))
		and not read_file(slot).line.wide_cells,
		"Keep all three loads in place on the next reload")

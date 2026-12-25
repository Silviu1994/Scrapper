extends "res://tests/m29.gd"

const FRONT_FACE := GARAGE + "_wall_front_1_sheet_"
const MIDDLE := FRONT_FACE + "1"
const OUTER := FRONT_FACE + "0"
const LAST := FRONT_FACE + "2"
const LOWER := GARAGE + "_rail_x_1_0_2"
const UPPER := GARAGE + "_rail_x_1_1_2"
const SHEET_WIDTH := 5.0 / 3.0
const WIDE_PLAN := preload("res://data/objects/garage.tres")

func run() -> void:
	await restore()
	wide_manifest()
	if not failures:
		rotated_sheets()
	if not failures:
		await previous_steel()
	if not failures:
		await start_sheets()
	if not failures:
		await open_passage()
	if not failures:
		await finish_bay()
	finish()

func wide_manifest() -> void:
	var jobs := preload("res://scripts/ui/block_map.gd").building_counts(line)
	check(line.steel_frame and line.wide_cells and jobs[GARAGE].plan.spacing == 5.0
		and jobs[GARAGE].plan.size == Vector2(10, 10) and jobs[GARAGE].remaining.size() == 60
		and line.catalog.has_all([OUTER, MIDDLE, LAST, LOWER, UPPER]),
		"Four 5 × 5 × 3 m cells form a 10 m square garage with 60 loads")
	if failures:
		return
	var faces := {}
	var metal := 0
	for id: String in line.catalog:
		var part: Dictionary = line.catalog[id]
		if part.get("object_id") != GARAGE:
			continue
		metal += part.metal
		match part.kind:
			"beam": posts.append(id)
			"rail": rails.append(id)
			"roof": roofs.append(id)
			"wall":
				walls.append(id)
				if id == DIVIDER:
					continue
				if (part.get("sheet", -1) not in [0, 1, 2] or not is_equal_approx(part.size.x, SHEET_WIDTH)
						or part.size.y != 3 or part.metal != 1 or part.electronics != 0
						or part.connections != ["bolt", "bolt", "bolt", "bolt"] or parts[id].bolts.size() != 4
						or not parts[id].reverse_heads.is_empty() or not parts[id].is_visible_in_tree()):
					check(false, "One independent exterior sheet with four outside bolts on " + id)
					return
				var corners := {}
				for point: Vector2 in part.points:
					if not point.abs().is_equal_approx(Vector2(0.55, 1.41)):
						check(false, "Bolt on the steel flange for " + id)
						return
					corners[point] = true
				if corners.size() != 4:
					check(false, "Distinct bolt corners on " + id)
					return
				var key := id.trim_suffix("_sheet_%d" % part.sheet)
				faces[key] = int(faces.get(key, 0)) + 1
	check(faces.size() == 7 and faces.values().count(3) == 7 and walls.size() == 22
		and rails.size() == 24 and posts.size() == 9 and roofs.size() == 2 and metal == 105
		and line.catalog[DIVIDER].connections == ["screw", "screw", "screw", "screw"]
		and parts[DIVIDER].reverse_heads.size() == 4,
		"Seven exterior faces have 84 outside bolts while the shared divider keeps four two-sided screws")
	if failures:
		return
	var top: Array = line.catalog[UPPER].requires
	var bottom: Array = line.catalog[LOWER].requires
	check(top.size() == 4 and bottom.size() == 3 and SECOND_ROOF in top
		and OUTER in top and MIDDLE in top and LAST in top
		and OUTER in bottom and MIDDLE in bottom and LAST in bottom,
		"Each of the three sheets is attached to both beams and only the upper beam carries the roof")
	for face: String in faces:
		var mid: Dictionary = line.catalog[face + "_sheet_1"]
		for i in 3:
			var sheet: Dictionary = line.catalog[face + "_sheet_" + str(i)]
			var expected: Vector3 = mid.center + mid.basis.x * (i - 1) * SHEET_WIDTH
			if not sheet.center.is_equal_approx(expected) or (i != 1 and not sheet.requires.is_empty()):
				check(false, "Order sheets left to right with clear side sheets on " + face)
				return
	check(line.catalog[WINDOW_WALL + "_sheet_1"].requires == [FRAME]
		and line.catalog[VENT_WALL + "_sheet_1"].requires == [GUARD, EXHAUST]
		and resisted(WINDOW_WALL + "_sheet_1", KEY_1),
		"Only the middle sheet carries the original window or guarded vent")

func rotated_sheets() -> void:
	var plan: BuildingBlueprint = WIDE_PLAN.duplicate()
	plan.wide_grid = true
	plan.wall_fittings = {}
	plan.partitions = []
	plan.omitted = [Vector2i.ONE]
	var model := {}
	var origin := Vector3(0, 0, -75)
	plan.mount(model, "a", origin, 0)
	plan.mount(model, "b", origin, PI / 2)
	var sheets := 0
	for part: Dictionary in model.values():
		if part.object_id != "a" or part.kind != "wall":
			continue
		sheets += 1
		var copy: Dictionary = model["b_" + part.key]
		if (not copy.center.is_equal_approx(origin + (part.center - origin).rotated(Vector3.UP, PI / 2))
				or not copy.approach.is_equal_approx(part.approach.rotated(Vector3.UP, PI / 2))
				or copy.points != part.points or copy.sheet != part.sheet):
			check(false, "Rotate sheet and outside service face together on " + part.key)
			return
	check(sheets == 21 and not model.has("b_post_2_2") and not model.has("b_rail_x_1_0_2")
		and model.b_rail_x_1_0_1.requires.size() == 3
		and model.b_rail_x_1_0_1.requires.has("b_wall_front_1_sheet_1")
		and is_equal_approx(model.b_post_0_0.center.distance_to(model.b_post_0_1.center), 5.0),
		"The rotated L-shaped plan moves all three sheets onto the recessed edge")

func previous_steel() -> void:
	# Save the same seven paid deliveries as m12, before spending on the cutter.
	var funded := saves._snapshot().duplicate(true)
	funded.block.removed = ["Heap01", "Heap02", "Heap03", "Heap04", "Battery01", "Battery02", "Battery03"]
	funded.purchased = ["wrench"]
	funded.refined = {"metal": 46, "circuits": 12}
	var old := funded.duplicate(true)
	old.line.erase("wide_cells")
	old.line.bolts[LEFT_PANEL] = [1, 0, 0.25, 0]
	write_slot(old)
	await restore()
	check(line.steel_frame and not line.wide_cells and parts.has(SILL) and not parts.has(MIDDLE)
		and line.catalog[SILL].footprint.size == Vector2(6, 6) and line.progress(LEFT_PANEL, 2) == 0.25
		and saves.save() and read_file(slot).line.wide_cells == false,
		"Existing steel garages retain their single panels, 3 m cells and partial screws")
	slot = folder + "/wide_bay.json"
	write_slot(funded)
	await restore()
	check(line.wide_cells and parts.has(MIDDLE) and install("powered") and state.refined.metal == 1,
		"Start the wide garage with the powered cutter and one Metal remaining")

func start_sheets() -> void:
	check(resisted(MIDDLE, KEY_4), "A screwdriver cannot turn an exterior sheet bolt")
	select_key(KEY_1)
	var panel: ScrapComponent = parts[MIDDLE]
	player.global_position = Vector3(28, 0.01, -61)
	player.velocity = Vector3.ZERO
	look(panel.bolts[0].global_position)
	turn_bolt(5)
	check(tool.target != null and tool.bolt_index < 0 and line.progress(MIDDLE, 0) == 0,
		"A ray from inside cannot work the exterior bolt through the sheet")
	for id: String in [MIDDLE, OUTER]:
		if not washer_sight(id, 0):
			check(false, "Reach an outside corner of " + id)
			return
		turn_bolt(0.25 if id == OUTER else 5.0)
	check(washer_sight(MIDDLE, 1), "Reach the second bolt on the middle sheet")
	turn_bolt(0.5)
	var center := line.progress(MIDDLE, 1)
	var neighbor := line.progress(OUTER, 0)
	check(line.progress(MIDDLE, 0) == 1 and center > 0 and center < 1 and neighbor > 0
		and neighbor < center and not line.detached(MIDDLE) and saves.save(),
		"Save distinct work on adjacent sheets before either can drop")
	if failures:
		return
	var bad := read_file(slot)
	bad.line.wide_cells = false
	check(not saves.validate(bad), "An older layout cannot claim separate sheet progress")
	await restore()
	check(not parts[MIDDLE].bolts[0].visible and parts[OUTER].bolts[0].visible
		and is_equal_approx(line.progress(MIDDLE, 1), center) and is_equal_approx(line.progress(OUTER, 0), neighbor)
		and line.progress(LAST, 0) == 0, "Reload one missing bolt, two partial bolts and one untouched sheet")

func open_passage() -> void:
	check(await deliver_member(MIDDLE) and state.refined.metal == 2 and wall_hit(MIDDLE) == null
		and wall_hit(OUTER) == parts[OUTER] and wall_hit(LAST) == parts[LAST],
		"Removing the middle sheet clears only its own collision and pays one Metal")
	if failures:
		return
	player.global_position = Vector3(28, 0.01, -64)
	player.velocity = Vector3.ZERO
	check(await walk_to(Vector2(28, -61)) and await walk_to(Vector2(28, -64)),
		"Walk both ways through the new opening with the ground beam still installed")
	check(await deliver_member(OUTER) and line.blocker(LOWER) and resisted(LOWER, KEY_5)
		and await deliver_member(LAST) and not line.blocker(LOWER) and line.blocker(UPPER),
		"The last sheet releases the ground beam while the roof still holds the top beam")

func finish_bay() -> void:
	for id: String in FITTINGS + walls + roofs + rails + posts:
		if id in [OUTER, MIDDLE, LAST]:
			continue
		if not await deliver_member(id):
			check(false, "Reach every fastener and process exactly once on " + id)
			return
	check(state.refined.metal == 106 and state.refined.circuits == 2 and not line.held
		and line.dropped.is_empty() and saves.save(), "All 60 loads yield 105 additional Metal")
	await restore()
	for id: String in FITTINGS + walls + roofs + rails + posts:
		if not line.detached(id) or parts[id].is_visible_in_tree() or parts[id].collision_layer or line.pick_up(id):
			check(false, "Remove collision and prevent another payout for " + id)
			return
	check(line.wide_cells and state.refined.metal == 106 and not state.pending(),
		"The expanded garage stays empty and fully paid on reload")

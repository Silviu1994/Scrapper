extends "res://tests/play_fixture.gd"

# A cleared plot has nothing on it, and My Plot offers only what is built from the component library.
const CATALOG := ["frame", "family_house", "kitchen", "bathroom", "washer", "dryer", "dishwasher", "oven", "countertop_oven", "fridge", "microwave", "television", "water_heater", "boiler", "air_conditioner", "chest_freezer", "home_battery", "home_battery_2", "home_battery_3", "air_compressor", "distribution_cabinet", "water_pump", "dining_table", "chair", "bed", "double_bed", "low_table", "sofa", "armchair", "toilet", "sink", "shower", "wardrobe", "dressing", "chest_of_drawers", "counter", "sink_counter", "bookshelf", "shoe_rack", "desk", "bedside_table", "tv_cabinet", "kitchen_base", "kitchen_drawers", "kitchen_sink", "kitchen_tall", "washing_line", "garden_table", "garden_chair", "grill", "porch_bench", "toy_box", "workbench", "tool_cabinet", "car", "road", "driveway"]
const PANEL := "plot_000_wall_front_2"
const PLATE := "plot_000_roof_3_1"
const YARD_DOOR := "plot_000_door_front_2"
const YARD_PORCH := "plot_000_porch_"
const TestingPieces := preload("res://tests/testing_pieces.gd")
const Main := preload("res://scripts/main.gd")
const WARE := preload("res://scripts/salvage/kitchenware.gd")

func run() -> void:
	# As a new game, without the test's usual cutter.
	spare_tools = []
	await restore()
	check(game.plot.items.is_empty() and game.plot.floor_devices.is_empty() and game.plot.storage.is_empty()
		and line.catalog.is_empty() and parts.is_empty(), "A cleared plot has nothing to salvage")
	check(game.plot.recipes.keys() == CATALOG, "The editor offers steel frames, the ready-made buildings, appliances, furniture, the car, roads and driveways")
	check(game.town.scrapper != null and not game.town.crawler.has_node("Workbench") and game.radio != null
		and state.purchased.is_empty(), "The workshop and tools are in place, with no Workbench")
	check(not game.town.crawler.has_node("Shredder") and not game.town.crawler.has_node("Rubble bin")
		and game.town.crawler.has_node("Recycler") and game.town.crawler.has_node("Smelter")
		and game.town.crawler.has_node("Burner"), "The Recycler with its smelter and one Burner do the four old jobs")
	check(ProjectSettings.get_setting("application/run/max_fps") == 60,
		"The game draws at most 60 frames a second, so the laptop keeps its power")
	_catalog()
	_library()
	_outdated()
	_menu()
	await _fence()
	await _mounted_sheets()
	await _waste()
	await _test_yard()
	finish()

func _test_yard() -> void:
	var sol_path := folder + "/sol.json"
	var story := SolSave.new(sol_path)
	story.credits = 47
	check(story.finish("One house", 7, [], 7, 5).is_empty(), "Save a separate Sol contract for the isolation check")
	var plot_before := FileAccess.get_file_as_string(slot)
	var sol_before := FileAccess.get_file_as_string(sol_path)
	var clean := Main.requested_test_yard(PackedStringArray(["--test-yard=clean"]))
	var weathered := Main.requested_test_yard(PackedStringArray(["--test-yard=weathered"]))
	check(clean == "clean" and weathered == "weathered"
		and Main.requested_test_yard(PackedStringArray(["--test-yard=unknown"])).is_empty(),
		"The launcher choices select the two finishes")
	await _open_test_yard(clean, sol_path)
	var washer := _test_yard_catalog()
	var plant := "testing_plant" # The hung and loose pieces use building mount IDs.
	var plant_id := ""
	for id: String in parts:
		if line.catalog[id].object_id == plant:
			plant_id = id
			break
	check(game.hud.test_yard and game.editor == null and game.fitter == null and game.seat_pages.is_empty(),
		"The yard has no layout or Sol interactions")
	check(game.town.ladder != null and game.town.worktable != null and game.town.scrapper != null
		and state.purchased == GameState.sold_tools() and not tool.stowed(),
		"The player can use the workshop, ladder and every tool")
	check(game.plot_path.is_empty() and game.save.path.is_empty() and game.save.credits == 0 and not game.save.found
		and not game.plot.save(game.plot_path).is_empty() and not game.save.finish("One house", 1, [] as Array[Dictionary], 1, 1).is_empty(),
		"Both save paths are disconnected from disk")
	game._leave(load("res://data/maps/depot.tres"), null)
	check(not game._leaving, "The yard cannot leave for Sol")
	check(line.catalog.values().all(func(spec: Dictionary) -> bool: return not spec.weathered),
		"Clean finish applies to actual salvage parts, including the wall fixtures")
	var rear := washer + "/rear"
	var reached := false
	var refused_wrong_tool := false
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	if rear in parts and sight(rear, 0):
		var along: Vector3 = player.global_position - parts[rear].global_position
		reached = along.dot(parts[rear].global_basis.z) > 0.0
		select_key(KEY_2)
		turn_bolt(STEP)
		refused_wrong_tool = line.progress(rear, 0) == 0.0
		select_key(KEY_1)
		click.pressed = true
		player.handle_control(click)
		click.pressed = false
		player.handle_control(click)
		tool.scan(STEP)
	check(reached and refused_wrong_tool, "A yard screw still requires the correct tool")
	check(reached and line.progress(rear, 0) == 1.0, "A quick click removes the aimed yard screw in one physics tick")
	var next_screw := false
	if rear in parts and sight(rear, 1):
		click.pressed = true
		player.handle_control(click)
		tool.scan(STEP)
		next_screw = sight(rear, 2)
		tool.scan(STEP)
		click.pressed = false
		player.handle_control(click)
	check(next_screw and line.progress(rear, 1) == 1.0 and line.progress(rear, 2) == 0.0,
		"Holding the button while aiming at another yard screw removes only the first")
	await _test_yard_house()
	var picked := false
	if not plant_id.is_empty() and sight(plant_id):
		press_e()
		picked = line.held == plant_id
	check(picked, "The player can take a yard prop with E")
	var clean_ids := parts.keys()
	await _open_test_yard(weathered, sol_path)
	check(parts.keys() == clean_ids and line.catalog.get(rear, {}).get("weathered", false),
		"Weathered loads the same mounts with the weathered finish")
	check(line.catalog.get(YARD_DOOR, {}).get("weathered", false) and line.progress(YARD_DOOR, 0) == 0.0,
		"The weathered house starts with its door mounted again")
	check(line.progress(rear, 0) == 0.0 and line.held.is_empty() and not line.detached(plant_id),
		"A fresh yard replaces removed items and restores all fasteners")
	check(FileAccess.get_file_as_string(slot) == plot_before and FileAccess.get_file_as_string(sol_path) == sol_before,
		"The separate plot and Sol saves are unchanged after both yard sessions")

func _test_yard_house() -> void:
	var window := "plot_000_wall_right_3"
	var required := [YARD_DOOR, window, "plot_000_roof_0_0", "plot_000_rail_mid_0_0"]
	var built: bool = game.plot.items.size() == 1 and parts.has_all(required) and game.has_node("RoomFloors")
	check(built and line.catalog.get(window, {}).has("opening"),
		"The yard house has a door, window, roof, floor and structural steel")
	if not built:
		return
	var origin: Vector3 = game.plot.pose(0).origin
	var house := Rect2(Vector2(origin.x, origin.z) - Vector2(3, 3), Vector2(6, 6)).grow(2.5)
	var reserved: Rect2i = game.plot.reserved
	var workshop := Rect2(game.plot.corner() + Vector2(reserved.position) * PlotLayout.CELL,
		Vector2(reserved.size) * PlotLayout.CELL)
	var clear: bool = game.map.boards().encloses(house) and not house.intersects(workshop)
	for id: String in parts:
		var spec: Dictionary = line.catalog[id]
		if spec.object_id == "plot_000":
			continue
		var bounds := Transform3D(spec.basis, spec.center) * AABB(-spec.size * 0.5, spec.size)
		clear = clear and not house.intersects(Rect2(Vector2(bounds.position.x, bounds.position.z),
			Vector2(bounds.size.x, bounds.size.z)))
	check(clear, "The house has room to walk and place the ladder around its walls")
	var support := ""
	for id: String in parts:
		if line.catalog[id].kind == "rail" and YARD_DOOR in line.catalog[id].requires:
			support = id
			break
	check(not support.is_empty() and not line.blocker(support).is_empty()
		and not game.town.turn(parts[support], 0, STEP),
		"The house frame cannot be cut before its attached loads come off")
	select_key(KEY_0)
	var door: ScrapComponent = parts[YARD_DOOR]
	var light := YARD_PORCH + "head"
	var roof_panels := [YARD_PORCH + "roof_0", YARD_PORCH + "roof_1"]
	check(line.blocker(YARD_DOOR, 1) == "Remove Light over the front door first"
		and line.blocker(light, 0) == "Remove Porch roof 1 first",
		"The front door waits for its light and the light waits for the porch roof")
	var loads := roof_panels + [light]
	for index in loads.size():
		if not await _remove_yard_porch_load(loads[index], origin + Vector3(6.5, 0.6, 3.0 + index * 2.0)):
			return
	check(line.blocker(YARD_DOOR, 1).is_empty(), "Taking off the porch roof and light unlocks the front door")
	# Work from the ground first. Move the ladder in if the upper hinge needs it.
	var ground := Vector3.ZERO
	for index in [1, 0, 2]:
		var hinge := door.bolts[index].global_position
		var reached := sight(YARD_DOOR, index) and tool.too_far.is_empty()
		if index == 1:
			ground = player.global_position
		elif not reached:
			# Put the feet on flat ground beside the doorstep, clear of the stair slope.
			var stand: Vector3 = hinge + door.global_basis.z * 3.2 + door.global_basis.x * 1.2
			stand.y = 0.02
			var aim: Vector3 = hinge + door.global_basis.x * 0.85
			aim.y = 0.75
			if place_ladder(stand, aim):
				await physics_frame
				reached = mount_ladder() and climb_to(YARD_DOOR, index)
			if not reached:
				reached = ladder_sight(YARD_DOOR, index)
		if reached:
			turn_bolt(STEP)
		check(reached and line.progress(YARD_DOOR, index) == 1.0,
			"Remove house hinge %d (reached %s, target %s, joint %d, reach '%s', blocker '%s')" %
			[index + 1, reached, tool.target, tool.bolt_index, tool.too_far, line.blocker(YARD_DOOR, index, tool.mode)])
	put_ladder_back()
	await physics_frame
	var ready := YARD_DOOR in line.ready
	var removed := false
	if ready:
		player.global_position = ground
		look(door.global_position)
		if tool.target != door:
			sight(YARD_DOOR)
		press_e()
		removed = line.held == YARD_DOOR and game.town.drop_at(origin + Vector3(4.5, 0.6, 0))
	check(removed, "Take the released house door with E (ready %s, target %s, held '%s')" %
		[ready, tool.target, line.held])
	var jamb := YARD_DOOR + "_jamb"
	check(line.blocker(jamb, 0) == "Remove Side front door leaf first",
		"The shared jamb still supports the second leaf")

func _remove_yard_porch_load(id: String, drop_point: Vector3) -> bool:
	var part := parts.get(id) as ScrapComponent
	if not part:
		check(false, "The yard house is missing " + id)
		return false
	for index in part.bolts.size():
		var reached := sight(id, index) and tool.too_far.is_empty()
		if not reached and id.begins_with(YARD_PORCH + "roof_"):
			# The inner screw along the front beam is beside a porch post.
			# A step ladder inside the porch reaches it from the clear side of the post.
			var frame: Transform3D = game.plot.pose(0)
			var bay_x := 2.0 if id.ends_with("_1") else 0.0
			put_ladder_back()
			if place_ladder(frame * Vector3(bay_x, 0.02, 3.65), frame * Vector3(bay_x, 0, 4.45)):
				await physics_frame
				reached = mount_ladder() and climb_to(id, index)
		if reached:
			turn_bolt(STEP)
		if line.progress(id, index) < 1.0:
			check(false, "Remove %s screw %d (reached %s, target %s, joint %d, reach '%s', blocker '%s')" %
				[part.data.title, index + 1, reached, tool.target, tool.bolt_index, tool.too_far, line.blocker(id, index)])
			put_ladder_back()
			return false
	put_ladder_back()
	await physics_frame
	var ready := id in line.ready
	var targeted := ready and sight(id)
	if ready and not targeted and id.begins_with(YARD_PORCH + "roof_"):
		# Aim directly at the roof's underside from the porch floor.
		var under := part.global_position
		under.y = game.plot.Platform.height_at(game.plot, under) + 0.06
		player.global_position = under
		look(part.global_position)
		targeted = tool.target == part
	if targeted:
		press_e()
	var removed: bool = line.held == id and game.town.drop_at(drop_point)
	check(removed, "Take %s (ready %s, aimed %s, held '%s')" % [part.data.title, ready, targeted, line.held])
	await physics_frame
	return removed

func _open_test_yard(finish_name: String, sol_path: String) -> void:
	game.queue_free()
	await process_frame
	game = PLOT.instantiate()
	game.interactive = false
	game.test_yard_finish = finish_name
	game.plot_path = slot
	game.save_path = sol_path
	root.add_child(game)
	player = game.player
	tool = player.tool
	state = game.state
	line = state.line
	parts = game.town.parts
	player.set_physics_process(false)
	tool.set_physics_process(false)
	await physics_frame
	await physics_frame

func _test_yard_catalog() -> String:
	var devices := {}
	var ware := {}
	var footprints: Array[Rect2] = []
	var clear := true
	for id: String in game.plot.floor_devices:
		var device: Dictionary = game.plot.floor_devices[id]
		var area: Rect2 = game.plot.floor_area(device)
		clear = clear and Rect2(Vector2.ZERO, Vector2(game.plot.grid)).encloses(area)
		clear = clear and not area.intersects(Rect2(game.plot.reserved))
		clear = clear and footprints.all(func(other: Rect2) -> bool: return not other.intersects(area.grow(0.25)))
		footprints.append(area)
		devices[device.key] = id
		if device.has("ware"):
			ware[WARE.SETS[device.ware][0][0]] = parts.keys().any(func(key: String) -> bool: return key.begins_with(id + "_ware"))
	var expected := Devices.KEYS.filter(func(key: String) -> bool: return key != "car")
	check(devices.size() == expected.size() and devices.has_all(expected), "The yard stages every catalog device except the car")
	check(clear, "Floor pieces leave aisles and keep the workshop approach clear")
	check(ware.size() == WARE.PIECES.size() and ware.values().all(func(mounted: bool) -> bool: return mounted),
		"All kitchenware is mounted on worktops")
	var mounted := {}
	for spec: Dictionary in line.catalog.values():
		mounted[spec.object_id] = true
	for name: String in TestingPieces.HUNG + TestingPieces.LOOSE:
		check(mounted.has("testing_" + name), "%s is mounted in the decor rows" % name.capitalize())
	check(parts.size() == line.catalog.size() and mounted.has_all(devices.values()),
		"The yard pieces have live salvage bodies")
	var washer: String = devices.get("washer", "")
	if not washer.is_empty():
		var first: Vector3 = game.plot.floor_pose(game.plot.floor_devices[washer]).origin
		var toward := (first - player.global_position).slide(Vector3.UP).normalized()
		check(toward.dot(-player.global_basis.z) > 0.98, "The player arrives facing the first row")
	return washer

# The longest list has to stay clear of the line and the text under it.
func _menu() -> void:
	game._edit_layout()
	game.editor._select("dining_table")
	var rows: Array = game.editor._rows.filter(func(row: Button) -> bool: return row.visible)
	var divider: float = game.editor._offset().y + 565
	check(rows.size() == Devices.FURNITURE.size()
		and rows.all(func(row: Button) -> bool: return row.position.y + row.size.y < divider),
		"Every piece of furniture can be picked from the menu")
	game._cancel_edit()

func _catalog() -> void:
	var layout := PlotLayout.new()
	var current := ["microwave", "washer", "fridge", "dryer", "dishwasher", "oven", "countertop_oven", "dining_table", "chair", "bed", "double_bed", "low_table", "sofa", "armchair", "toilet", "sink", "television", "shower", "wardrobe", "dressing", "chest_of_drawers", "counter", "sink_counter", "bookshelf", "shoe_rack", "desk", "bedside_table", "water_heater", "boiler", "air_conditioner", "chest_freezer", "tv_cabinet", "kitchen_base", "kitchen_drawers", "kitchen_sink", "kitchen_tall", "washing_line", "garden_table", "garden_chair", "grill", "porch_bench", "toy_box", "workbench", "tool_cabinet", "car", "home_battery", "home_battery_2", "home_battery_3", "air_compressor", "distribution_cabinet", "water_pump"]
	check(layout.Devices.KEYS == current and layout.Devices.LIFTED == ["mining_truck"]
		and layout.Devices.FLOOR.size() == current.size() + 1 and layout.Devices.FLOOR.has("mining_truck")
		and layout.Devices.FLOOR.has_all(current), "F6 offers only the appliances, the furniture and the car")
	check(layout.recipes.has_all(current), "B editor offers the same objects")

func _library() -> void:
	var modules: Dictionary = load("res://data/objects/standard_components.tres").components
	var seen := {}
	var shared := true
	for spec: Dictionary in appliances().catalog().values():
		if spec.has("module"):
			seen[spec.module] = true
			shared = shared and modules.has(spec.module)
		shared = shared and ScrapLine.Slots.accepts(spec) == (spec.get("recovery") == "intact")
	check(shared and seen.size() >= 8, "The appliances use %d shared components" % seen.size())

# The fence looks low, but nothing gets over or between its spans.
func _fence() -> void:
	await physics_frame
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var yard: Rect2 = SiteManager.YARD.BOUNDS
	var gaps := 0
	for side: Array in [[yard.position, Vector2.RIGHT, Vector2.UP, yard.size.x], [yard.end, Vector2.LEFT, Vector2.DOWN, yard.size.x],
			[yard.position, Vector2.DOWN, Vector2.LEFT, yard.size.y], [yard.end, Vector2.UP, Vector2.RIGHT, yard.size.y]]:
		for step in int(side[3] * 4) + 1:
			var at: Vector2 = side[0] + side[1] * step * 0.25
			var out: Vector2 = side[2] * 0.5
			for height: float in [0.1, 1.0, 3.5]:
				var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x - out.x, height, at.y - out.y),
					Vector3(at.x + out.x, height, at.y + out.y))
				if space.intersect_ray(ray).is_empty():
					gaps += 1
	check(gaps == 0, "The fence is closed all round, higher than a jump: %d gaps" % gaps)

# A plan from before the catalog was cleared names objects that are gone.
func _outdated() -> void:
	var older := folder + "/older.json"
	var file := FileAccess.open(older, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": PlotLayout.VERSION - 1, "items": [["dumpster", 1, 5, 0, 1, 1]],
		"floor_devices": {}, "storage": {}}))
	file.close()
	var layout := PlotLayout.new()
	check(not layout.read(older) and FileAccess.file_exists(older + ".old")
		and layout.save(older).is_empty() and PlotLayout.new().read(older),
		"An older plan is set aside and the new one can be saved")

func _mounted_sheets() -> void:
	var layout := PlotLayout.new()
	check(layout.place({"key": "frame", "cell": Vector2i(1, 5), "turn": 0, "size": Vector2i.ONE}), "Place a steel frame")
	layout.items[0].fittings = {"front:2:0": "panel", "roof:3:1": "plate"}
	check(layout.save(slot).is_empty(), "Save the fitted frame")
	await restore()
	for id: String in [PANEL, PLATE]:
		var part: ScrapComponent = parts[id]
		var mount := part.global_transform
		for i in part.bolts.size():
			game.town.turn(part, i, 10)
		await physics_frame
		check(id in line.ready and part.freeze and not part.packed and part.global_transform.is_equal_approx(mount),
			part.data.title + " stays mounted once its bolts are out")
		check(game.town.pick_up(part) and line.held == id and game.town.drop_at(Vector3(0, 0.3, -62)),
			"Take the " + part.data.title.to_lower())

# Nothing on the plot is ceramic yet. Relabel a loose panel to keep the Burner taking it.
func _waste() -> void:
	check(appliances().save(slot).is_empty(), "Stage the appliances")
	await restore()
	var id := device_id("dryer") + "/rear"
	var reached := sight(id, 0)
	if reached:
		select_key(KEY_1)
		turn_bolt(STEP)
	check(reached and line.progress(id, 0) > 0.0 and line.progress(id, 0) < 1.0,
		"A normal game still takes time to turn a screw")
	check(strip(id), "Take the dryer panel")
	line.catalog[id].material = "ceramic"
	check(ScrapLine.scrap_for(line.catalog[id]) == 0 and not game.town.use_machine("Recycler")
		and line.held == id, "The Recycler refuses ceramic")
	game.use_station(game.get_node("Crawler/Burner"))
	check(line.held.is_empty() and not line.scrap and not parts[id].visible and not game.town.pick_up(parts[id]),
		"The burner clears ceramic without paying scrap")

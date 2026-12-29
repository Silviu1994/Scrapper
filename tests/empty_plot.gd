extends "res://tests/play_fixture.gd"

# A cleared plot has nothing on it, and My Plot offers only what is built from the component library.
const CATALOG := ["frame", "family_house", "kitchen", "bathroom", "washer", "dryer", "dishwasher", "oven", "countertop_oven", "fridge", "microwave", "television", "water_heater", "boiler", "air_conditioner", "chest_freezer", "home_battery", "home_battery_2", "home_battery_3", "dining_table", "chair", "bed", "double_bed", "low_table", "sofa", "armchair", "toilet", "sink", "shower", "wardrobe", "dressing", "chest_of_drawers", "counter", "sink_counter", "bookshelf", "shoe_rack", "desk", "bedside_table", "tv_cabinet", "kitchen_base", "kitchen_drawers", "kitchen_sink", "kitchen_tall", "washing_line", "garden_table", "garden_chair", "grill", "porch_bench", "toy_box", "car", "road", "driveway"]
const PANEL := "plot_000_wall_front_2"
const PLATE := "plot_000_roof_3_1"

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
	finish()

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
	var current := ["microwave", "washer", "fridge", "dryer", "dishwasher", "oven", "countertop_oven", "dining_table", "chair", "bed", "double_bed", "low_table", "sofa", "armchair", "toilet", "sink", "television", "shower", "wardrobe", "dressing", "chest_of_drawers", "counter", "sink_counter", "bookshelf", "shoe_rack", "desk", "bedside_table", "water_heater", "boiler", "air_conditioner", "chest_freezer", "tv_cabinet", "kitchen_base", "kitchen_drawers", "kitchen_sink", "kitchen_tall", "washing_line", "garden_table", "garden_chair", "grill", "porch_bench", "toy_box", "car", "home_battery", "home_battery_2", "home_battery_3"]
	check(layout.Devices.KEYS == current and layout.Devices.FLOOR.size() == current.size()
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
	check(strip(id), "Take the dryer panel")
	line.catalog[id].material = "ceramic"
	check(ScrapLine.scrap_for(line.catalog[id]) == 0 and not game.town.use_machine("Recycler")
		and line.held == id, "The Recycler refuses ceramic")
	game.use_station(game.get_node("Crawler/Burner"))
	check(line.held.is_empty() and not line.scrap and not parts[id].visible and not game.town.pick_up(parts[id]),
		"The burner clears ceramic without paying scrap")

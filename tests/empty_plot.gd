extends "res://tests/play_fixture.gd"

# My Plot starts empty and offers only what is built from the component library.
const CATALOG := ["frame", "washer", "dryer", "dishwasher", "oven", "countertop_oven", "fridge", "microwave", "road"]
const PANEL := "plot_000_wall_front_2"
const PLATE := "plot_000_roof_3_1"

func run() -> void:
	await restore()
	check(game.plot.items.is_empty() and game.plot.floor_devices.is_empty() and game.plot.storage.is_empty()
		and line.catalog.is_empty() and parts.is_empty(), "A first visit has nothing to salvage on the plot")
	check(game.plot.recipes.keys() == CATALOG, "The editor offers steel frames, the seven appliances and roads")
	check(game.town.shredder != null and game.town.crawler.has_node("Workbench") and game.radio != null
		and state.purchased == ["wrench", "powered", "radio"], "The workshop and tools are in place")
	_library()
	_outdated()
	await _mounted_sheets()
	await _waste()
	finish()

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

# A plan from before the catalog was cleared names objects that are gone.
func _outdated() -> void:
	var older := folder + "/older.json"
	var file := FileAccess.open(older, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": PlotLayout.VERSION - 1, "items": [["dumpster", 1, 5, 0, 1, 1]],
		"floor_devices": {}, "storage": {}}))
	file.close()
	var layout := PlotLayout.new()
	check(not layout.read(older) and layout.items.is_empty() and FileAccess.file_exists(older + ".old")
		and layout.save(older).is_empty() and PlotLayout.new().read(older),
		"An older plan is set aside and the empty plot can be saved")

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

# Nothing on the plot is wood or ceramic yet. Relabel two loose panels to keep the stations working.
func _waste() -> void:
	check(appliances().save(slot).is_empty(), "Stage the appliances")
	await restore()
	for case: Array in [["washer", "wood", "Wood burner", "Rubble bin"], ["dryer", "ceramic", "Rubble bin", "Wood burner"]]:
		var id := device_id(case[0]) + "/rear"
		if not strip(id):
			check(false, "Take the %s panel" % case[0])
			continue
		line.catalog[id].material = case[1]
		check(ScrapLine.scrap_for(line.catalog[id]) == 0 and not game.town.use_machine("Shredder")
			and not game.town.use_machine(case[3]) and line.held == id, "Only the %s takes %s" % [case[2].to_lower(), case[1]])
		game.use_station(game.get_node("Crawler/" + case[2]))
		check(line.held.is_empty() and line.output == 0 and not parts[id].visible and not game.town.pick_up(parts[id]),
			"The %s clears the load without paying scrap" % case[2].to_lower())

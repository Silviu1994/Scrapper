extends "res://tests/play_fixture.gd"

var washer := device_id("washer")

func _oven(key: String, countertop: bool) -> void:
	var machine := device_id(key)
	var oven_scrap := 0
	var oven_fasteners := 0
	for id: String in line.catalog:
		if id.begins_with(machine + "/"):
			oven_fasteners += line.catalog[id].bolts
			if not line.is_valuable(id):
				oven_scrap += ScrapLine.scrap_for(line.catalog[id])
	check(oven_scrap == 70 and oven_fasteners == 24,
		key + " gives the expected scrap with 24 fasteners")
	for panel: String in ["top", "left", "right", "rear"]:
		var spec: Dictionary = line.catalog[machine + "/" + panel]
		check((countertop or spec.size.is_equal_approx(line.catalog[washer + "/" + panel].size))
			and spec.bolts == 4 and ScrapLine.scrap_for(spec) == 10,
			"%s %s has four fasteners and gives 10 scrap" % [key, panel])

func _yields() -> void:
	for key: String in ["microwave", "fridge"]:
		var machine := device_id(key)
		var total := 0
		var count := 0
		var microwave := key == "microwave"
		for id: String in line.catalog:
			if id.begins_with(machine + "/"):
				count += 1
				if not line.is_valuable(id):
					total += ScrapLine.scrap_for(line.catalog[id])
		check(total == (70 if microwave else 125) and count == (10 if microwave else 12)
			and line.catalog[machine + "/shell"].requires.size() == count - 1
			and line.is_valuable(machine + "/board"), key + " has the expected loads, frame lock and scrap")
	check(ScrapLine.SCRAP_PER_INGOT == 100, "One ingot takes 100 scrap")
	_rule()
	var frame: Dictionary = line.catalog[washer + "/base"]
	check(frame.title == "Washer frame" and ScrapLine.scrap_for(frame) == 10,
		"Show Washer frame with a 10 scrap yield")
	var oven := device_id("microwave")
	check(ScrapLine.scrap_for(line.catalog[oven + "/door"]) == 10
		and ScrapLine.scrap_for(line.catalog[oven + "/shell"]) == 10,
		"Recover 10 from the microwave door and 10 from its frame")

# One rule for every metal piece: the area of its two largest sides at the rate for what it is.
func _rule() -> void:
	var house := {"footprint": {}, "key": "piece"}
	for row: Array in [
		["wall", Vector3(1, 1, 0.08), 40, "a 1 x 1 m wall piece"],
		["roof", Vector3(1, 1, 0.08), 10, "a 1 x 1 m roof piece"],
		["wall", Vector3(1, 3, 0.08), 120, "a 3 x 1 m wall sheet"],
		["door", Vector3(0.96, 2.05, 0.044), 80, "a house door"],
		["roof", Vector3(1, 3, 0.08), 30, "a 3 x 1 m roof plate"],
		["slope", Vector3(3, 2.26, 0.09), 70, "an iron roof sheet"],
		["roof", Vector3(0.2, 0.3, 0.02), 5, "the smallest roofing"],
		["wall", Vector3(0.2, 0.3, 0.02), 5, "the smallest wall sheet"],
		["rail", Vector3(5.76, 0.24, 0.12), 15, "a frame beam"],
	]:
		var spec := house.merged({"kind": row[0], "size": row[1]})
		check(ScrapLine.scrap_for(spec) == row[2], "%s gives %d scrap: %d" % [row[3], row[2], ScrapLine.scrap_for(spec)])
	check(ScrapLine.scrap_for(house.merged({"key": "porch_roof_0", "kind": "porch", "size": Vector3(3, 2, 0.05)}, true)) == 60,
		"A porch roof sheet pays as roofing")
	# Off a building the same kinds are ordinary pieces, and the thickness never counts.
	for row: Array in [[Vector3(0.05, 0.1, 0.1), 10], [Vector3(2, 0.02, 1), 20], [Vector3(0.5, 2.5, 1), 25]]:
		check(ScrapLine.scrap_for({"kind": "door", "key": "piece", "size": row[0]}) == row[1],
			"A piece of %s gives %d scrap" % row)
	check(ScrapLine.scrap_for({"kind": "part", "material": "wood", "size": Vector3.ONE}) == 0
		and ScrapLine.scrap_for({"kind": "part", "recovery": "intact", "size": Vector3.ONE}) == 0,
		"Other materials and components that come off whole give nothing")

func run() -> void:
	check(appliances().save(slot).is_empty(), "Stage the seven appliances")
	await restore()
	_oven("oven", false)
	_oven("countertop_oven", true)
	_yields()
	await _rack_board()
	if not failures:
		_collect_scrap()
	if not failures:
		_furnace()
	finish()

func _aim_rack(x: float) -> void:
	player.global_position = game.town.crawler.to_global(Vector3(0, 0.02, game.town.component_rack.position.z))
	look(game.town.component_rack.to_global(Vector3(x, 1.3, 0.4)))

func _rack_board() -> void:
	var id := washer + "/board"
	check(strip(id) and not line.deposit(), "Take the washer motherboard and protect it from the Recycler")
	_aim_rack(0.235)
	press_e()
	var board: ScrapComponent = parts[id]
	check(line.racked_parts.has(id) and board.get_parent() == game.town.component_rack
		and absf(board.position.x - 0.225) < 0.001 and absf(board.basis.x.y) > 0.99,
		"Store the board on edge at its snapped 1 U column")
	await physics_frame
	await physics_frame
	look(board.global_position)
	press_e()
	check(line.held == id and line.racked_parts.is_empty(), "Take the board back")
	_aim_rack(0.235)
	press_e()
	check(line.racked_parts.has(id) and not line.hands_full(), "Store it again")

func _process_panel(key: String, yielded: int) -> bool:
	var id := washer + "/" + key
	var panel: ScrapComponent = parts[id]
	var taken: bool = game.town.pick_up(panel) if line.dropped.has(id) else strip(id)
	return taken and process_load(id, yielded) and not panel.shell.is_visible_in_tree()

func _collect_scrap() -> void:
	check(_process_panel("top", 10), "Keep 10 scrap from the washer top")
	check(_process_panel("rear", 10), "Add 10 scrap from the rear panel")
	check(_process_panel("door", 10), "Recover 10 scrap from the washer door")
	check(_process_panel("console", 10), "Add 10 scrap from the washer control panel")
	check(line.scrap == 40 and state.refined.metal == 0, "Scrap collects and no ingot is made by itself")

# The furnace rules alone. The button itself is pressed in shredder_feed.gd.
func _furnace() -> void:
	check(not line.press_furnace() and line.furnace_blocker() == "Add 60 more scrap" and line.scrap == 40,
		"The button stays dark below 100 scrap")
	line.scrap = 240
	line.advance(100)
	check(state.refined.metal == 0 and not line.melting, "Nothing melts until the button is pressed")
	check(line.press_furnace() and line.scrap == 140 and line.melting, "A press takes exactly 100 scrap")
	check(not line.press_furnace() and line.furnace_blocker() == "Melting" and line.scrap == 140,
		"Refuse a second press while melting")
	line.advance(59.9)
	check(state.refined.metal == 0, "The ingot is not ready before 60 seconds")
	line.advance(0.1)
	check(state.refined.metal == 1 and line.ready_iron == 1 and not line.melting, "One ingot after 60 seconds")
	line.advance(100)
	check(state.refined.metal == 1 and not line.press_furnace()
		and line.furnace_blocker() == "Take the ingot first" and line.scrap == 140,
		"The next ingot waits until the tray is empty")
	check(line.take_iron(false) and line.held_iron == 1 and not line.take_iron(false) and not line.take_iron(true),
		"The hands hold one ingot")
	check(line.press_furnace() and line.scrap == 40, "The button works again once the ingot is taken")
	check(not line.put_iron(false) and line.return_blocker() == "Melting", "No return to the tray while melting")
	line.advance(60)
	check(not line.put_iron(false) and line.ready_iron == 1 and line.held_iron == 1,
		"The tray never holds two")
	check(line.put_iron(true) and line.racked_iron == 1 and state.refined.metal == 2, "Stack the carried ingot")
	check(line.take_iron(false) and line.put_iron(false) and line.ready_iron == 1 and state.refined.metal == 2,
		"Put a carried ingot back into an empty tray, counted once")
	# Fill the rack to its capacity.
	line.racked_iron = 54
	state.refined.metal = 55
	check(ScrapLine.SETTINGS.iron_capacity == 54 and line.take_iron(false) and not line.put_iron(true)
		and line.racked_iron == 54, "The rack holds 54 ingots and no more")
	line.scrap = 100
	check(not line.press_furnace() and line.furnace_blocker() == "Rack full   /   Put the ingot back"
		and line.scrap == 100 and not line.melting, "Refuse a press with an ingot in hand and a full rack")
	check(line.put_iron(false) and line.ready_iron == 1 and not line.hands_full() and state.refined.metal == 55,
		"The carried ingot can still go back into the tray")
	line.slots[0].ingot = false
	line.held_iron = 0
	line.racked_iron = 0
	line.scrap = 0
	state.refined.metal = 0

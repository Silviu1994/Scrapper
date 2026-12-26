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
	check(oven_scrap == (50 if countertop else 65) and oven_fasteners == 24,
		key + " gives the expected scrap with 24 fasteners")
	for panel: String in ["top", "left", "right", "rear"]:
		var spec: Dictionary = line.catalog[machine + "/" + panel]
		var expected := 5 if countertop and panel != "rear" else 10
		check((countertop or spec.size.is_equal_approx(line.catalog[washer + "/" + panel].size))
			and spec.bolts == 4 and ScrapLine.scrap_for(spec) == expected,
			"%s %s has four fasteners and gives %d scrap" % [key, panel, expected])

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
		check(total == (40 if microwave else 115) and count == (10 if microwave else 12)
			and line.catalog[machine + "/shell"].requires.size() == count - 1
			and line.is_valuable(machine + "/board"), key + " has the expected loads, frame lock and scrap")
	check(ScrapLine.SCRAP_PER_INGOT == 100, "One ingot takes 100 scrap")
	check(ScrapLine.scrap_for({"material": "metal", "metal": 2, "kind": "part"}) == 40,
		"A metal 2 part still yields 40 scrap")
	var frame: Dictionary = line.catalog[washer + "/base"]
	check(frame.title == "Washer frame" and ScrapLine.scrap_for(frame) == 15,
		"Show Washer frame with a 15 scrap yield")
	var oven := device_id("microwave")
	check(ScrapLine.scrap_for(line.catalog[oven + "/door"]) == 5
		and ScrapLine.scrap_for(line.catalog[oven + "/shell"]) == 10,
		"Recover 5 from the microwave door and 10 from its frame")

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
	if not failures:
		_craft_from_hand()
	finish()

func _aim_rack(x: float) -> void:
	player.global_position = game.town.crawler.to_global(Vector3(0, 0.02, 9.25))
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
	check(state.available_ingredients("Motherboard") == 1 and state.available_ingredients("Power unit") == 1
		and state.recipe_parts("speed") == ["", id], "Offer the racked board to a recipe")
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
	check(_process_panel("door", 5), "Recover 5 scrap from the washer door")
	check(_process_panel("console", 5), "Add 5 scrap from the washer control panel")
	check(line.scrap == 30 and state.refined.metal == 0, "Scrap collects and no ingot is made by itself")

# The furnace rules alone. The button itself is pressed in shredder_feed.gd.
func _furnace() -> void:
	check(not line.press_furnace() and line.furnace_blocker() == "Add 70 more scrap" and line.scrap == 30,
		"The button stays dark below 100 scrap")
	line.scrap = 240
	line.advance(100)
	check(state.refined.metal == 0 and not line.melting, "Nothing melts until the button is pressed")
	check(line.press_furnace() and line.scrap == 140 and line.melting, "A press takes exactly 100 scrap")
	check(not line.press_furnace() and line.furnace_blocker() == "Melting" and line.scrap == 140,
		"Refuse a second press while melting")
	line.advance(4.9)
	check(state.refined.metal == 0, "The ingot is not ready before 5 seconds")
	line.advance(0.1)
	check(state.refined.metal == 1 and line.ready_iron == 1 and not line.melting, "One ingot after 5 seconds")
	line.advance(100)
	check(state.refined.metal == 1 and not line.press_furnace()
		and line.furnace_blocker() == "Take the ingot first" and line.scrap == 140,
		"The next ingot waits until the tray is empty")
	check(line.take_iron(false) and line.held_iron == 1 and not line.take_iron(false) and not line.take_iron(true),
		"The hands hold one ingot")
	check(line.press_furnace() and line.scrap == 40, "The button works again once the ingot is taken")
	check(not line.put_iron(false) and line.return_blocker() == "Melting", "No return to the tray while melting")
	line.advance(5)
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
	line.held_iron = 0
	line.racked_iron = 0
	line.scrap = 0
	state.refined.metal = 0

func _craft_from_hand() -> void:
	var id := device_id("microwave") + "/transformer"
	check(strip(id) and not state.purchase("smelter"), "A transformer alone cannot pay for the Smelter upgrade")
	line.scrap = 100
	var rate := line.melt_rate
	check(line.press_furnace(), "Melt an ingot to pay with")
	line.advance(5)
	check(state.refined.metal == 1 and install("smelter") and line.held.is_empty()
		and line.crafted.get("smelter") == [id], "Craft Smelter I with the transformer in hand")
	check(state.refined.metal == 0 and line.ready_iron == 0 and is_equal_approx(line.melt_rate, rate * 2)
		and not line.pick_up(id) and not parts[id].shell.is_visible_in_tree(),
		"Spend the exact transformer and ingot once")
	line.scrap = 100
	check(line.press_furnace(), "Press with Smelter I installed")
	line.advance(2.4)
	check(state.refined.metal == 0, "Smelter I is not done before 2.5 seconds")
	line.advance(0.1)
	check(state.refined.metal == 1 and not line.melting, "Smelter I melts in 2.5 seconds")
	check(line.take_iron(false) and line.put_iron(true) and line.racked_iron == 1 and line.ready_iron == 0,
		"Stack the ingot and leave the tray empty")
	# The game starts with the wrench, the only upgrade that needs nothing but iron.
	state.purchased.erase("wrench")
	check(state.purchase("wrench") and state.refined.metal == 0 and line.racked_iron == 0
		and line.ready_iron == 0, "An upgrade takes its ingot from the rack")

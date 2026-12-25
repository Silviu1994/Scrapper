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
	check(ScrapLine.SCRAP_PER_INGOT == 20, "One ingot takes 20 scrap")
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
		_smelt_panels()
	if not failures:
		_craft_from_hand()
	finish()

func _aim_rack(x: float) -> void:
	player.global_position = game.town.crawler.to_global(Vector3(0, 0.02, 9.25))
	look(game.town.component_rack.to_global(Vector3(x, 1.3, 0.4)))

func _rack_board() -> void:
	var id := washer + "/board"
	check(strip(id) and not line.deposit(), "Take the washer motherboard and protect it from the Shredder")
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

func _process_panel(key: String, ingots: int, remainder: int) -> bool:
	var id := washer + "/" + key
	var panel: ScrapComponent = parts[id]
	var taken: bool = game.town.pick_up(panel) if line.dropped.has(id) else strip(id)
	return taken and process_load(id, ingots, remainder) and not panel.shell.is_visible_in_tree()

func _smelt_panels() -> void:
	check(_process_panel("top", 0, 10), "Keep 10 scrap from the washer top")
	check(not line.pending and state.refined.metal == 0, "Half an ingot does not pay early")
	check(_process_panel("rear", 1, 0), "Combine the rear panel with saved scrap for one ingot")
	check(_process_panel("door", 0, 5), "Recover 5 scrap from the washer door")
	check(_process_panel("console", 0, 10), "Add 5 scrap from the washer control panel")

func _craft_from_hand() -> void:
	var id := device_id("microwave") + "/transformer"
	check(strip(id) and not state.purchase("smelter"), "A transformer alone cannot pay for the Smelter upgrade")
	line.pending = 6
	line.advance(100)
	var iron: int = state.refined.metal
	var rate := line.melt_rate
	check(install("smelter") and line.held.is_empty() and line.crafted.get("smelter") == [id],
		"Craft Smelter I with the transformer in hand")
	check(state.refined.metal == iron - 6 and is_equal_approx(line.melt_rate, rate * 2) and not line.pick_up(id)
		and not parts[id].shell.is_visible_in_tree(), "Spend the exact transformer and iron once")

extends "res://tests/play_fixture.gd"

func _oven(machine: String, countertop: bool) -> void:
	var oven_scrap := 0
	var oven_fasteners := 0
	for id: String in line.catalog:
		if id.begins_with(machine + "/"):
			oven_fasteners += line.catalog[id].bolts
			if not line.is_valuable(id):
				oven_scrap += ScrapLine.scrap_for(line.catalog[id])
	check(oven_scrap == (50 if countertop else 65) and oven_fasteners == 24,
		machine + " gives the expected scrap with 24 fasteners")
	for panel: String in ["top", "left", "right", "rear"]:
		var spec: Dictionary = line.catalog[machine + "/" + panel]
		var expected := 5 if countertop and panel != "rear" else 10
		check((countertop or spec.size.is_equal_approx(line.catalog["washer_01/" + panel].size))
			and spec.bolts == 4 and ScrapLine.scrap_for(spec) == expected,
			"%s %s has four fasteners and gives %d scrap" % [machine, panel, expected])

func _yard_devices() -> void:
	print("Fresh First Block catalog: ", line.catalog.size(), " loads")
	var machines := {}
	for id: String in line.catalog:
		machines[id.get_slice("/", 0)] = true
	check(machines.has_all(["microwave_01", "washer_01", "refrigerator_01", "dryer_01",
		"dishwasher_01", "oven_01", "countertop_oven_01"]), "Fresh yard includes all seven appliances")
	for id: String in ["computer_01", "fan_01", "generator_01", "cabinet_01"]:
		check(not machines.has(id), "Fresh yard omits " + id)

func run() -> void:
	await restore()
	_yard_devices()
	_oven("oven_01", false)
	_oven("countertop_oven_01", true)
	for machine: String in ["microwave_01", "refrigerator_01"]:
		var total := 0
		var count := 0
		var microwave := machine == "microwave_01"
		for id: String in line.catalog:
			if id.begins_with(machine + "/"):
				count += 1
				if not line.is_valuable(id):
					total += ScrapLine.scrap_for(line.catalog[id])
		check(total == (40 if microwave else 115) and count == (10 if microwave else 12)
			and line.catalog[machine + "/shell"].requires.size() == count - 1
			and line.is_valuable(machine + "/board"), machine + " has the expected loads, frame lock and scrap")
	check(ScrapLine.SCRAP_PER_INGOT == 20, "One ingot takes 20 scrap")
	var frame: Dictionary = line.catalog["washer_01/base"]
	check(frame.title == "Washer frame" and ScrapLine.scrap_for(frame) == 15,
		"Show Washer frame with a 15 scrap yield")
	check(ScrapLine.scrap_for(line.catalog["microwave_01/door"]) == 5
		and ScrapLine.scrap_for(line.catalog["microwave_01/shell"]) == 10,
		"Recover 5 from the microwave door and 10 from its frame")
	for heap: String in ["Heap01", "Heap02", "Heap03"]:
		check(target_joint(heap), "Aim at " + heap)
		turn_bolt(10)
		check(process_load("block/" + heap, 8), "Process " + heap)
		if heap == "Heap01":
			check(install("wrench"), "Craft ratchet")
	check(target_joint("Battery01"), "Aim at battery")
	turn_bolt(10)
	check(line.held == "block/Battery01" and not line.deposit(), "Protect battery")
	player.global_position = game.town.crawler.to_global(Vector3(0, 0.02, 9.25))
	look(game.town.component_rack.to_global(Vector3(0, 1.35, 0.4)))
	press_e()
	check(line.racked_parts.has("block/Battery01") and saves.save(), "Rack battery")
	await restore()
	check(state.available_ingredients("Power unit") == 1 and state.refined.metal == 20, "Load racked power unit")
	check(install("powered") and line.racked_parts.is_empty() and state.refined.metal == 0 and saves.save(), "Craft cutter from stock")
	await restore()
	check("powered" in state.purchased and not parts.has("block/Battery01"), "Preserve installed cutter without extra yield")
	if failures:
		finish()
		return
	check(target_joint("GateLock"), "Target lock")
	turn_bolt(10)
	check(process_load("block/GateLock", 2), "Remove gate lock")
	check(target_joint("Gate"), "Target gate")
	turn_bolt(10)
	check(not game.sites.is_block_closed(), "Open the gate")
	game.town.drop_at(Vector3(1, 0.25, -70))
	for id: String in ["washer_01/console", "washer_01/top", "washer_01/board"]:
		for index in line.catalog[id].bolts:
			game.town.turn(parts[id], index, 10)
		game.town.pick_up(parts[id])
		if not id.ends_with("board"):
			game.town.drop_at(Vector3(3, 0.25, -70))
	check(line.held == "washer_01/board" and saves.save(), "Save motherboard")
	await restore()
	check(line.held == "washer_01/board", "Reload with the motherboard in hand")
	player.global_position = game.town.crawler.to_global(Vector3(0, 0.02, 9.25))
	look(game.town.component_rack.to_global(Vector3(0.235, 1.3, 0.4)))
	press_e()
	check(line.racked_parts.has("washer_01/board") and saves.save(), "Store on edge")
	await restore()
	var restored: ScrapComponent = parts["washer_01/board"]
	check(restored.get_parent() == game.town.component_rack and absf(restored.position.x - 0.225) < 0.001
		and absf(restored.basis.x.y) > 0.99 and state.available_ingredients("Motherboard") == 1,
		"Restore the upright board on its snapped 1 U column")
	var board := restored
	check(state.recipe_parts("radio") == [board.id], "Offer the racked board to the radio recipe")
	# E with a board in hand should use the same recipe and consume its body.
	player.global_position = game.town.crawler.to_global(Vector3(0, 0.02, 9.25))
	look(board.global_position)
	press_e()
	check(line.held == board.id and not line.deposit(), "Take and protect the board")
	check(install("radio") and not line.held and not board.shell.is_visible_in_tree() and saves.save(), "Install radio from hand")
	await restore()
	check(game.radio != null and line.racked_parts.is_empty() and state.refined.metal == 1, "Radio installed after reload")
	var bad := read_file(slot)
	bad.line.held = "washer_01/board"
	check(not saves.validate(bad), "Reject duplicated board")
	if not failures:
		await _smelt_panels()
	finish()

func _process_panel(id: String, ingots: int, remainder: int) -> bool:
	var panel: ScrapComponent = parts[id]
	for i in panel.bolts.size():
		game.town.turn(panel, i, 10)
	return (game.town.pick_up(panel) and process_load(id, ingots, remainder)
		and not panel.shell.is_visible_in_tree() and saves.save())

func _smelt_panels() -> void:
	check(_process_panel("washer_01/top", 0, 10), "Keep 10 scrap from the washer top")
	if failures:
		return
	await restore()
	check(line.scrap_remainder == 10 and not line.pending and state.refined.metal == 1
		and not parts["washer_01/top"].shell.is_visible_in_tree(), "Reload half an ingot without paying early")
	check(_process_panel("washer_01/rear", 1, 0), "Combine the rear panel with saved scrap for one ingot")
	if failures:
		return
	check(_process_panel("washer_01/door", 0, 5), "Recover 5 scrap from the washer door")
	check(game.town.pick_up(parts["washer_01/console"]) and process_load("washer_01/console", 0, 10)
		and saves.save(), "Add 5 scrap from the washer control panel")

extends "res://tests/play_fixture.gd"

# The smelter and the scrap tank: slots that melt side by side from shared scrap, the tank's limit,
# the counts when the contract ends, and the other workshop sizes.
const SIZES := ScrapLine.SETTINGS.sizes

func run() -> void:
	_sizes()
	_largest_load()
	var layout := PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "microwave", "x": -80, "z": -800, "turn": 0}
	check(layout.save(slot).is_empty(), "Save an isolated layout with one microwave")
	await restore()
	state.set_physics_process(false)
	_storage()
	await _one_slot()
	for size: WorkshopSize in [SIZES[1], SIZES[2]]:
		workshop = size
		await restore()
		state.set_physics_process(false)
		await _slots(size)
	await _pause()
	finish()

func _node(title: String) -> Node3D:
	return game.town.crawler.get_node(title)

func _sizes() -> void:
	check(SIZES.map(func(size: WorkshopSize) -> Array: return [size.slots, size.storage]) == [[1, 500], [2, 1000], [4, 2000]],
		"Three sizes: 1, 2 and 4 slots with 500, 1000 and 2000 scrap")
	check(ScrapLine.SETTINGS.seconds_per_ingot == 60.0 and ScrapLine.SCRAP_PER_INGOT == 100, "100 scrap and a minute an ingot")

# No single load may be too big for the smallest tank.
func _largest_load() -> void:
	var street := PlotLayout.new()
	street.build_street()
	var largest := 0
	var title := ""
	for layout: PlotLayout in [appliances(), street]:
		var catalog := layout.catalog()
		for id: String in catalog:
			if ScrapLine.scrap_for(catalog[id]) > largest:
				largest = ScrapLine.scrap_for(catalog[id])
				title = catalog[id].title
	check(largest > 0 and largest <= SIZES[0].storage, "The largest load is %d scrap, %s" % [largest, title])

# The limit, at the rollers: refused while still in the hands, counting the load being shredded.
func _storage() -> void:
	check(line.workshop == SIZES[0] and line.slots.size() == 1 and _node("Smelter").slots.size() == 1,
		"The game starts with the small workshop")
	# Two of the microwave's own steel parts, made 2 x 2 m so each brings 40, and something of wood.
	var sheets := line.catalog.keys().filter(func(id: String) -> bool:
		return ScrapLine.scrap_for(line.catalog[id]) > 0 and not line.is_valuable(id))
	var first: String = sheets[0]
	var second: String = sheets[1]
	for id: String in [first, second]:
		line.catalog[id] = line.catalog[id].merged({"size": Vector3(2, 2, 0.04)}, true)
	line.catalog["plank"] = {"kind": "wall", "material": "wood", "title": "Plank"}
	var scrapper: Scrapper = _node("Recycler")
	scrapper.snap(true)
	# No body stands for these loads, so the town has nothing to put away.
	line.shredded.disconnect(game.town._finish)
	line.scrap = 461
	line.held = first
	check(not line.accept_component(first) and not game.town.use_machine("Recycler") and line.held == first
		and line.shredding.is_empty() and line.scrap == 461
		and game.hud.message == "Scrap tank 461 / 500   /   This load brings 40",
		"A load that does not fit stays in the hands: " + game.hud.message)
	line.scrap = 460
	check(line.accept_component(first), "One that just fits is taken")
	line.scrap = 440
	line.held = second
	check(not line.accept_component(second) and line.storage_blocker(second)
		== "Scrap tank 440 / 500, 40 coming   /   This load brings 40",
		"The load still being shredded counts: " + line.storage_blocker(second))
	line.held = "plank"
	check(line.storage_blocker("plank").is_empty(), "A load with no scrap in it is never refused")
	line.held = ""
	line.advance(30)
	var tank: ScrapTank = _node("ScrapTank")
	check(line.scrap == 480 and tank.readout.text == "SCRAP  480 / 500" and not tank.full
		and tank.pile.visible_instance_count > tank.pile.instance_count * 0.9, "The tank shows what it holds")
	line.scrap = 500
	state.inventory_changed.emit()
	check(tank.full and tank.pile.visible_instance_count == tank.pile.instance_count, "Full, it says so")
	line.scrap = 0
	state.inventory_changed.emit()
	check(not tank.full and tank.pile.visible_instance_count == 0, "Empty, there is no pile")

func _one_slot() -> void:
	line.scrap = 250
	check(line.press_furnace() and line.scrap == 150 and not line.press_furnace(), "One slot takes one ingot at a time")
	# Away from the workshop.
	player.global_position = Vector3(40, 0.1, -40)
	line.advance(59.9)
	check(line.melting and state.refined.metal == 0, "Still melting just before a minute")
	line.advance(0.1)
	check(not line.melting and line.ready_iron == 1 and state.refined.metal == 1, "The ingot is ready after a minute")
	check(line.furnace_blocker() == "Take the ingot first", "The full tray blocks its slot")
	await physics_frame

# Aim at each button and each tray from the aisle, and use it.
func _use(target: Station) -> bool:
	var smelter: Smelter = _node("Smelter")
	var at := target.global_position
	if target is SmelterTray:
		at = smelter.slots[target.slot].to_global(Vector3(0, 0.22, 0.72))
	var local := smelter.to_local(at)
	player.global_position = smelter.to_global(Vector3(local.x, 0, 1.75))
	await physics_frame
	await physics_frame
	look(at)
	if tool.target != target:
		return false
	press_e()
	return true

func _slots(size: WorkshopSize) -> void:
	var count := size.slots
	var smelter: Smelter = _node("Smelter")
	var tank: ScrapTank = _node("ScrapTank")
	check(line.slots.size() == count and smelter.slots.size() == count and tank.readout.text == "SCRAP  0 / %d" % size.storage,
		"%s: %d slots and a tank of %d" % [size.title, count, size.storage])
	line.scrap = count * 100 + 50
	state.inventory_changed.emit()
	var pressed := 0
	for i in count:
		if await _use(smelter.slots[i].button) and line.slots[i].melting:
			pressed += 1
		line.advance(5)
	check(pressed == count and line.scrap == 50 and line.melting_count == count,
		"Every button is aimed at from the aisle and melts its own ingot: %d of %d" % [pressed, count])
	check(line.iron_to_sell() == count and state.refined.metal == 0, "Ingots still melting are counted for the sale")
	line.advance(60 - 5 * count)
	check(line.ready_iron == 1 and line.slots[0].ingot and smelter.slots[0].tray_ingot.visible
		and line.furnace_blocker(0) == "Take the ingot first" and line.furnace_blocker(1) == "Melting",
		"Each slot finishes on its own and is blocked by its own")
	line.advance(5 * count)
	check(line.ready_iron == count and line.melted == count and state.refined.metal == count, "All are ready")
	var taken := 0
	var last: int = count - 1
	if await _use(smelter.slots[last].tray) and not line.slots[last].ingot and line.held_iron == 1:
		taken += 1
	check(taken == 1 and line.ready_iron == count - 1, "E takes the ingot from the tray aimed at")
	check(await _use(smelter.slots[last].tray) and line.slots[last].ingot and line.held_iron == 0, "And puts it back")
	for i in count:
		check(await _use(smelter.slots[i].tray) and not line.slots[i].ingot, "Tray %d is aimed at from the aisle" % (i + 1))
		line.put_iron(true)
	check(line.racked_iron == count and line.ready_iron == 0, "All are racked")
	_rack_full(count)

# The rack holds 54. The trays hold the rest, and nothing is lost.
func _rack_full(count: int) -> void:
	line.racked_iron = ScrapLine.SETTINGS.iron_capacity
	state.refined.metal = line.racked_iron
	line.melted = line.racked_iron
	line.scrap = 1000
	for i in count:
		line.press_furnace(i)
	line.advance(60)
	var most := ScrapLine.SETTINGS.iron_capacity + count
	check(state.refined.metal == most and line.ready_iron == count and line.iron_to_sell() == most,
		"A full rack and every tray make %d ingots" % most)
	check(line.take_iron(false) and line.furnace_blocker(0) == "Rack full   /   Put the ingot back"
		and line.put_iron(false) and line.ready_iron == count and state.refined.metal == most,
		"With the rack full the carried ingot keeps a tray to go back to")

func _pause() -> void:
	# The last check left the trays full.
	for slot in line.slots:
		slot.ingot = false
	line.scrap = 100
	line.racked_iron = 0
	state.refined.metal = 0
	check(line.press_furnace(1), "Start one more")
	state.set_physics_process(true)
	game.set_paused(true)
	for i in 6:
		await physics_frame
	var held := line.slots[1].fraction
	game.set_paused(false)
	for i in 6:
		await physics_frame
	check(held == 0.0 and line.slots[1].fraction > 0.0, "Pausing stops the melting")

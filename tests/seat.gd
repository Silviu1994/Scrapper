extends "res://tests/play_fixture.gd"

# The seat at the wheel: E sits down, E, Esc or a walking key gets up beside it, and the truck's screen
# drives between the street and the Sol yard. Only the test's own files are used.
const YARD := preload("res://data/maps/sol_yard.tres")
const STREET := preload("res://data/maps/street.tres")
const CONTRACTS := preload("res://data/contracts.tres")
const Travel := preload("res://scripts/factory/travel.gd")
const TruckLayout := preload("res://scripts/factory/truck_layout.gd")
const KeyBar := preload("res://scripts/ui/key_bar.gd")
const UP_KEYS: Array[Key] = [KEY_E, KEY_ESCAPE, KEY_W, KEY_A, KEY_S, KEY_D]

func _initialize() -> void:
	# Each move builds its own scene. Give it the same isolated files.
	node_added.connect(func(node: Node):
		if node.scene_file_path == PLOT.resource_path:
			node.interactive = false
			node.plot_path = slot
			node.save_path = folder + "/sol.json")
	super()

func run() -> void:
	var layout := PlotLayout.new()
	layout.build_street()
	check(layout.save(slot).is_empty(), "Save an isolated street")
	await restore()
	current_scene = game
	await _sit_and_stand("on the street")
	await _doors_open()
	await _full_hands()
	await _during_the_job()
	await _finish_and_drive()
	await _sit_and_stand("in the yard")
	await _back_to_the_job()
	await _after_the_editor()
	await _load_fails()
	finish()

func _adopt() -> void:
	for i in 6:
		await physics_frame
	game = current_scene
	player = game.player
	tool = player.tool
	state = game.state
	line = state.line
	parts = game.town.parts
	player.set_physics_process(false)
	tool.set_physics_process(false)
	await physics_frame
	await physics_frame

func _key(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	root.push_input(key)
	key = key.duplicate()
	key.pressed = false
	root.push_input(key)

# Beside the seat, looking at it.
func _at_the_seat() -> void:
	var cab := wheel().get_parent() as Node3D
	player.global_position = cab.to_global(WheelSeat.STANDS[0] + Vector3.UP * 0.02)
	await physics_frame
	await physics_frame
	look(cab.to_global(WheelSeat.SEAT + Vector3.UP * 0.6))

# Is the player's own capsule clear of everything?
func _clear() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.collider.shape
	query.transform = player.collider.global_transform.translated(Vector3.UP * 0.01)
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _sit_and_stand(where: String) -> void:
	await _at_the_seat()
	check(tool.target == wheel() and game.hud.seat_prompt() == "[ E ]   Sit down", "The seat is aimed at " + where)
	for code: Key in UP_KEYS:
		await _at_the_seat()
		press_e()
		check(game.sitting.seat == wheel() and game.truck_screen.visible and not paused
			and game.sitting.camera.current and not game.hud.visible and not tool.visible,
			"E sits down %s and opens the screen" % where)
		for i in 40:
			await process_frame
		check(game.sitting.camera.global_transform.is_equal_approx(wheel().view()), "The view settles over the wheel")
		_key(code)
		await physics_frame
		await physics_frame
		var at: Vector3 = (wheel().get_parent() as Node3D).to_local(player.global_position)
		check(not game.sitting.seat and not game.truck_screen.visible and not paused and player.eyes.current
			and game.hud.visible and tool.visible and player.can_process() and _clear()
			and at.distance_to(WheelSeat.SEAT) < 1.3,
			"%s gets up %s beside the seat, in nothing" % [OS.get_keycode_string(code), where])
	# Something where the player would get up sends them to another side.
	await _at_the_seat()
	press_e()
	var block := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 1.0, 0.5)
	shape.shape = box
	block.add_child(shape)
	game.add_child(block)
	block.global_position = (wheel().get_parent() as Node3D).to_global(WheelSeat.STANDS[0] + Vector3.UP * 0.6)
	await physics_frame
	await physics_frame
	_key(KEY_E)
	await physics_frame
	await physics_frame
	check(not game.sitting.seat and _clear() and player.global_position.distance_to(block.global_position) > 0.5,
		"With something beside the seat the player gets up elsewhere")
	block.free()

# With the cab's doors standing open the player still gets up inside the cab, in nothing.
func _doors_open() -> void:
	for door: SideDoor in game.town.crawler.side_doors:
		door.snap(true)
	await _at_the_seat()
	press_e()
	_key(KEY_E)
	await physics_frame
	await physics_frame
	var at: Vector3 = (wheel().get_parent() as Node3D).to_local(player.global_position)
	check(not game.sitting.seat and _clear() and absf(at.x) < TruckLayout.CAB_INSIDE
		and at.distance_to(WheelSeat.SEAT) < 1.3, "With the cab doors open the player gets up inside, beside the seat")
	for door: SideDoor in game.town.crawler.side_doors:
		door.snap(false)

# The place has one name on the dash, on the HUD and on the travel list.
func _named(expected: String) -> void:
	var dash := game.town.crawler.find_child("PlaceName", true, false) as Label3D
	var said := travel_says()
	var at := said.find(expected.to_upper())
	check(dash.text == expected.to_upper() and Travel.name_of(game.map) == expected and at >= 0
		and said[at + 1] == "You are here" and said.count("You are here") == 1,
		"%s is named the same on the dash, the HUD and the list, which marks it: %s" % [expected, said])

# A map that does not load lifts the dark and says so.
func _load_fails() -> void:
	await _at_the_seat()
	press_e()
	await game.shade.fall()
	game._by_road = true
	game._leaving = true
	# The engine logs an error of its own for a reload that fails, so the check starts after it.
	game._load_failed()
	for i in 90:
		await process_frame
	check(not game.shade.visible and not game.shade.falling and not game.sitting.seat and not paused
		and player.eyes.current and game.hud.message == "Could not load the map. Reopen the game.",
		"A failed load lifts the dark, gets the player up and says so")

func _full_hands() -> void:
	line.racked_iron = 1
	state.refined.metal = 1
	line.take_iron(true)
	await _at_the_seat()
	press_e()
	check(not game.sitting.seat and game.hud.message == "Put it down first", "Not with an ingot in the hands")
	line.put_iron(true)

func _during_the_job() -> void:
	game.sounds.playback_enabled = true
	game.use_station(game.radio)
	_named("One house")
	line.scrap = ScrapLine.SCRAP_PER_INGOT
	check(line.press_furnace(), "Start an ingot")
	await _at_the_seat()
	press_e()
	var page: TravelPage = game.truck_screen.travel
	var said := page.said()
	check(page.buttons.values().all(func(button: Button) -> bool: return button.disabled),
		"During a job every place is dark")
	check(said[0] == "Finish this job first: 37 components and 45 iron to go."
		and "Bring all components and %d iron" % line.job.minimum_iron in said
		and "Found there: %d components, %d iron" % [line.job.components, line.job.iron] in said,
		"It says what is missing, with the job's own numbers: " + said[0])
	var page_top := func(kinds: Dictionary, components: int) -> String:
		page.show_entries([], {"kinds": kinds, "components": components, "iron": 5})
		return page.said()[0]
	check(page_top.call({"Pump": 2, "Motherboard": 1}, 3) == "Finish this job first: 2 pumps, 1 motherboard, 5 iron",
		"Four kinds or fewer are named: " + page.said()[0])
	game._show_travel()
	for id: String in game.truck_screen.pages:
		var tab: Button = game.truck_screen.pages[id].tab
		check(tab.disabled == (id != "travel") and ("At the Depot" in tab.text) == (id != "travel"),
			"Only the travel page is open: " + tab.text.replace("\n", " "))
	page.buttons["Sol yard"].pressed.emit()
	await physics_frame
	check(current_scene == game and not game.shade.falling, "An unfinished job can't be left")
	var melted := line.melt_fraction
	for i in 30:
		await process_frame
	check(line.melt_fraction > melted or line.melted > 0, "The ingot goes on melting while the player sits")
	check(game.radio.powered and game.radio.speaker.playing and game.radio.can_process(), "The radio plays on")
	line.advance(60.0)
	check(page.said()[0].ends_with("44 iron to go."), "The screen follows what comes out of the smelter: " + page.said()[0])
	_key(KEY_E)

func _finish_and_drive() -> void:
	check(rack_components(), "Every component goes on the rack")
	line.melted = line.job.minimum_iron
	line.set_iron(2)
	# The cart is being pushed as FINISH is confirmed.
	var button := game.get_node("Crawler/ContractButton") as ContractButton
	game.use_station(button)
	check("wheel" in game.contract_screen.body.text, "The question says to drive on from the wheel")
	check(game.town.cart.take_down() and game.town.cart.pushed, "The cart is pushed")
	game.contract_screen.confirm.pressed.emit()
	await physics_frame
	check(current_scene == game and line.contract == null and tool.stowed() and not tool.wrench.visible
		and game.save.iron == 2, "FINISH closes the job where the truck stands and puts the tools away")
	check(not game.town.cart.pushed and player.pushing == null and not line.hands_full(), "and lets go of the cart")
	_way("Contract finished   /   Go to the wheel", "After FINISH")
	for i in 700:
		game.hud._process(1.0 / 60.0)
	check(game.hud.timer <= 0.0 and game.hud._line_hint() == game.hud.way, "and it stays when the message is gone")
	await _at_the_seat()
	press_e()
	check(game.sitting.seat == wheel(), "E works after it")
	_key(KEY_E)
	_way("", "Once the player has sat")
	var part: ScrapComponent = parts[line.racked_parts.keys()[0]]
	tool.target = part
	tool.interact()
	check(line.held.is_empty(), "Nothing more is picked up")
	_key(KEY_B)
	check(not game.editor.visible and not paused, "The plot editor stays shut")
	var said := travel_says()
	check("No room on the rack for this job's 37 components. Sell first at the Depot." in said
		and not travel_open("One house")
		and travel_open("Sol yard"),
		"With the job finished the yard lights, and the job says what is in the way: %s" % [said])
	await _at_the_seat()
	press_e()
	game.truck_screen.travel.buttons["Sol yard"].pressed.emit()
	await process_frame
	await process_frame
	check(game.shade.falling and game.shade.visible, "Leaving goes dark for a moment")
	for i in 120:
		await physics_frame
		if current_scene != null and current_scene != game:
			break
	await _adopt()
	check(game.map == YARD and line.contract == null and not paused and player.global_position.distance_to(YARD.arrival) < 0.1,
		"and the truck is in the Sol yard, the player beside the ramp")
	_named("Sol yard")
	_way("Sell first at the Sol booth", "In the yard with iron unsold")
	said = travel_says()
	var tabs: Array = ["sell", "buy", "bill"].map(func(tab: String) -> String:
		return game.truck_screen.pages[tab].tab.text)
	check(tabs == ["SELL\nAt the Depot", "BUY\nAt the Depot", "BILL\nAt the Depot"],
		"In the yard the seat's pages are dark and name the depot: %s %s" % [tabs, said])
	said = travel_says()
	check("You are here" in said and not travel_open("Sol yard") and not travel_open("One house"),
		"In the yard it says where the truck stands: %s" % [said])

func _back_to_the_job() -> void:
	game.use_station(game.booth)
	game.booth_screen.sell_page.everything.pressed.emit()
	game.booth_screen.sell_page.confirm.pressed.emit()
	check("Go to the wheel" in game.booth_screen.sell_page.total.text, "The booth says where to go next")
	game.booth_screen.close.pressed.emit()
	_way("Contract finished   /   Go to the wheel", "Sold")
	# A saved game that opens in the yard with nothing left to sell.
	await restore()
	current_scene = game
	await _adopt()
	check(game.map.market and game.sitting.seat != null, "The saved game opens in the depot, at the wheel")
	_key(KEY_E)
	_way("", "On foot in the depot")
	await to_yard()
	_way("Contract finished   /   Go to the wheel", "Opened there with nothing to sell")
	check(await drive("One house"), "Sold, the seat drives to the job")
	await _adopt()
	check(game.map == STREET and line.contract != null and not tool.stowed() and line.melted == 0,
		"A fresh job on the street")

func _way(expected: String, when: String) -> void:
	check(game.hud.way == expected, "%s the screen keeps saying: %s" % [when, game.hud.way])

# Something that isn't asked for may be in the hands at FINISH. It can then only be set down.
func _take_something_loose() -> String:
	for id: String in line.catalog:
		if (line.catalog[id].get("freestanding", false) and not line.is_valuable(id) and line.blocker(id).is_empty()
				and game.town.pick_up(parts[id])):
			return id
	return ""

func _held_after_finish(id: String) -> void:
	check(line.held == id and not id.is_empty(), "It is still in the hands after FINISH: " + id)
	var title: String = line.catalog[id].title
	# Down at the aisle's floor, where there is room for it.
	await _at_the_seat()
	look((wheel().get_parent() as Node3D).to_global(WheelSeat.STANDS[0] + Vector3(0, 0, -1.0)))
	var keys := KeyBar.entries(tool)
	check(game.hud._line_hint() == "%s   /   [ G ]   Set it down" % title
		and keys.map(func(entry: Dictionary) -> String: return entry.text) == ["Set down", "Throw"],
		"The keys that work are listed, setting down and throwing: %s" % [keys])
	check(tool.drop() and not line.hands_full(), "and G does it")

# The numbers follow a street changed in the editor, during the job and from the yard.
func _after_the_editor() -> void:
	var components: int = line.job.components
	for id: String in game.plot.floor_devices.keys():
		if game.plot.floor_devices[id].key == "car":
			game.plot.floor_devices.erase(id)
	check(game.plot.save(slot).is_empty(), "Save the street without its car")
	# With no Sol save the game opens at the house again, as after the editor's own reload.
	DirAccess.remove_absolute(folder + "/sol.json")
	await restore()
	current_scene = game
	var expected := "Found there: %d components, %d iron" % [line.job.components, line.job.iron]
	check(line.job.components < components and expected in travel_says(), "The page shows the job's own numbers: " + expected)
	line.melted = line.job.minimum_iron
	check(rack_components(), "The rest of the components go on the rack")
	var carried := _take_something_loose()
	game.use_station(game.get_node("Crawler/ContractButton"))
	game.contract_screen.confirm.pressed.emit()
	await physics_frame
	await _held_after_finish(carried)
	check(expected in travel_says(), "and the same after FINISH")

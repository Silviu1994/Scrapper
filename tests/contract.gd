extends "res://tests/play_fixture.gd"

# The contract: the count of melted iron, the button that ends it and the yard it leads to.
var button: ContractButton

func _initialize() -> void:
	# Each move builds its own scene. Give it the same isolated layout.
	node_added.connect(func(node: Node):
		if node.scene_file_path == PLOT.resource_path:
			node.interactive = false
			node.plot_path = slot
			node.save_path = folder + "/sol.json")
	super()

func run() -> void:
	_counting()
	await _empty_plot()
	var layout := PlotLayout.new()
	layout.build_street()
	check(layout.save(slot).is_empty(), "Save an isolated street")
	await restore()
	current_scene = game
	button = game.get_node("Crawler/ContractButton")
	check(line.job.components == 37 and line.job.kinds.size() == 13 and line.job.iron == 91 and line.job.minimum_iron == 45
		and line.melted == 0 and not button.lit,
		"The street holds 37 components of 13 kinds and 91 iron, so it asks for all 37 and 45: %s" % [line.job])
	_nothing_lost()
	_rack_limit()
	_removing()
	await _placed()
	_melt(45)
	check(line.still_missing().components == 37 and not line.still_missing().iron and not button.lit,
		"45 iron with no components leaves the button dark")
	line.melted = 44
	check(rack_components() and line.still_missing().components == 0 and line.still_missing().iron == 1 and not button.lit,
		"All 37 fit on the rack, and with 44 iron the button is still dark")
	_press()
	check(not game.contract_screen.visible and not paused and game.hud.message == "Still to bring: 1 iron",
		"Pressing then says what is missing and ends nothing: " + game.hud.message)
	_moving()
	game.hud.notify("")
	line.melted = 45
	state.inventory_changed.emit()
	check(button.lit and "Contract met" in game.hud.message and game.hud.timer > 4.0,
		"With all of it the button lights and the contract is said to be met")
	await _off_the_rack()
	game.hud.notify("")
	_melt(1)
	check(line.melted == 46 and button.lit and game.hud.message.is_empty() and not game.contract_screen.visible,
		"Going on counts on, says nothing again and ends nothing")
	await _scrap_left()
	await _ladder_in_hand()
	await _confirm_and_cancel()
	if not failures:
		await _end_and_restart()
	finish()

# From the ground, clear of everything, and not by the CAST button.
func _stand() -> void:
	player.global_position = game.town.crawler.to_global(Vector3(-2.5, -1.06, -1.5))
	await physics_frame
	await physics_frame
	look(button.global_position)

func _placed() -> void:
	await _stand()
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.get_node("Collider").shape
	query.collision_mask = player.collision_mask
	query.transform.origin = player.global_position + player.get_node("Collider").position
	query.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	check(space.intersect_shape(query, 1).is_empty() and player.global_position.y < 0.1 and tool.target == button,
		"The button is aimed at from free ground")
	var town: ScrapTown = game.town
	var near := INF
	for other: Node3D in [town.scrapper, town.scrapper.button, town.crawler.get_node("Smelter"),
			town.crawler.get_node("Smelter").slots[0].button, town.crawler.get_node("Burner"), town.component_rack,
			town.iron_rack, town.crawler.get_node("LadderStand"),
			town.crawler.get_node("WorktableStand")]:
		near = minf(near, button.global_position.distance_to(other.global_position))
	check(near > 1.5, "The button stands more than 1.5 m from every station: " + str(near))

# Melt as the player does: press CAST, then rack the ingot.
func _melt(count: int) -> void:
	for i in count:
		if line.ready_iron:
			line.take_iron(false)
			line.put_iron(true)
		line.scrap = ScrapLine.SCRAP_PER_INGOT
		if not line.press_furnace():
			check(false, "Melt ingot %d: %s" % [i + 1, line.furnace_blocker()])
			return
		line.advance(60.0)

func _press() -> void:
	look(button.global_position)
	press_e()

# Tray, hands and rack: the count never moves.
func _moving() -> void:
	var before := line.melted
	check(line.take_iron(false) and line.put_iron(true) and line.take_iron(true) and line.put_iron(false)
		and line.take_iron(false) and line.put_iron(true) and line.melted == before,
		"Moving an ingot between tray, hands and rack adds nothing")
	line.scrap = 90
	check(line.melted == before, "Loose scrap does not count")

# The rule on its own.
func _counting() -> void:
	var said := JobRule.still_to_bring({"kinds": {"Motherboard": 2, "Pump": 1}, "components": 3, "iron": 12})
	check(said == "Still to bring: 2 motherboards, 1 pump, 12 iron", "What is missing is said by kind: " + said)
	var parts := {"a": {"title": "Motherboard"}, "b": {"title": "Motherboard"}}
	var lacking := JobRule.missing({"kinds": {"Motherboard": 1, "Pump": 1}, "minimum_iron": 0}, parts, {"a": [], "b": []}, 0)
	check(lacking.components == 1 and lacking.kinds == {"Pump": 1}, "A second board stands in for no pump")
	var one := {}
	var two := {}
	var washer := Devices.recipe("washer")
	washer.mount(one, "device_1", Vector3.ZERO, 0)
	washer.mount(two, "device_1", Vector3.ZERO, 0)
	washer.mount(two, "device_2", Vector3.RIGHT * 2, 0)
	var single := JobRule.tally(one, 0.5)
	var pair := JobRule.tally(two, 0.5)
	check(single.components > 0 and pair.components == 2 * single.components and pair.iron >= 2 * single.iron
		and single.minimum_iron == single.iron / 2, "A plot with more in it gets its own numbers: %s %s" % [single, pair])

# The street twice over holds more iron than the rack could take half of.
func _rack_limit() -> void:
	var twice := line.catalog.duplicate()
	for id: String in line.catalog:
		twice[id + "#2"] = line.catalog[id]
	var job := JobRule.tally(twice, line.contract.iron_share)
	check(job.iron > 112 and job.minimum_iron == ScrapLine.SETTINGS.iron_capacity,
		"A place with %d iron asks for no more than the rack holds: %d" % [job.iron, job.minimum_iron])

# F then 6, right-click, during a job.
func _removing() -> void:
	var devices: Node3D = game.fitter._devices
	var placed: Dictionary = game.plot.floor_devices
	var counted := ""
	var bare := ""
	for id: String in placed:
		if placed[id].key == "washer":
			counted = id
		elif not line.job.holders.has(id):
			bare = id
	var said: String = devices._existing(counted, MOUSE_BUTTON_RIGHT)
	check(said == "Finish the job first: it needs these parts" and game.plot.floor_devices.has(counted),
		"An appliance the job counted can't be removed: " + said)
	var row: Dictionary = game.plot.floor_devices[bare]
	devices._existing(bare, MOUSE_BUTTON_RIGHT)
	check(not game.plot.floor_devices.has(bare), "A thing with no components is removed as before")
	devices._change(bare, row)
	devices._change("device_999", {"key": "washer", "x": -80, "z": -800, "turn": 0})
	devices._existing("device_999", MOUSE_BUTTON_RIGHT)
	check(game.plot.floor_devices.has(bare) and not game.plot.floor_devices.has("device_999"),
		"A washer placed during the job may be removed again")

# Neither the Recycler nor the Burner takes a component, and no shell goes in with one.
func _nothing_lost() -> void:
	var all := {}
	for key: String in Devices.KEYS:
		Devices.recipe(key).mount(all, key, Vector3.ZERO, 0)
	all.merge(line.catalog)
	var intake := ScrapLine.new()
	var unsafe: Array[String] = []
	for id: String in all:
		var part: Dictionary = all[id]
		# Isolate each part so a different blocker cannot hide its eligibility.
		intake.catalog = {id: part}
		if not intake.is_valuable(id):
			continue
		intake.held_device = part.object_id
		var shell := intake.held_shell()
		if intake.waste_destination(id) or shell.blocker.is_empty() or id in shell.members:
			unsafe.append(id)
	check(unsafe.is_empty(), "No component anywhere burns or counts as an appliance's shell: %s" % [unsafe])

# A plot with nothing on it asks for nothing.
func _empty_plot() -> void:
	check(PlotLayout.new().save(slot).is_empty(), "Save an empty plot")
	await restore()
	check(line.job.components == 0 and line.job.minimum_iron == 0 and line.job_met()
		and game.get_node("Crawler/ContractButton").lit and game.hud.message.is_empty(),
		"An empty plot asks for nothing and announces nothing")

# One component off the rack, onto the cart and back again, by the game's own steps.
func _off_the_rack() -> void:
	var id := ""
	for key: String in line.racked_parts:
		if line.catalog[key].title == "Motherboard":
			id = key
	var rack: WorkshopRack = game.town.component_rack
	var slot_taken: Array = line.racked_parts[id]
	game.hud.notify("")
	check(game.town.pick_up(game.town.parts[id]) and line.still_missing().components == 1 and not button.lit,
		"A board in the hands is off the count and the button goes dark")
	_press()
	check(game.hud.message == "Still to bring: 1 motherboard" and not game.contract_screen.visible,
		"and FINISH names it: " + game.hud.message)
	check(line.load_cart() and line.still_missing().components == 1 and not button.lit, "On the cart it does not count")
	check(line.pick_up(id), "Back off the cart")
	game.hud.notify("")
	var centre := WorkshopRack.Slots.center(slot_taken, WorkshopRack.Slots.size_of(line.catalog[id]))
	check(rack.store(game.town, {"collider": rack, "position": rack.to_global(centre)}) and line.still_missing().components == 0
		and button.lit and game.hud.message.is_empty(), "Stored again it counts, and nothing is announced twice")
	await physics_frame

# The question names the ingots left in the tank, when there is at least one.
func _scrap_left() -> void:
	var scrap := line.scrap
	await _stand()
	line.scrap = 0
	_press()
	check("37 / 37 components on the rack.\n46 / 45 iron melted.\nFull yield there: 37 components, 91 iron."
		in game.contract_screen.body.text, "The question shows both counts and the full yield: " + game.contract_screen.body.text)
	game._close_screen()
	var said: Array[String] = []
	for amount: int in [99, 100, 320]:
		line.scrap = amount
		_press()
		said.append(game.contract_screen.body.text)
		game._close_screen()
	check(not "tank" in said[0], "Under an ingot's worth of scrap the question says nothing of the tank")
	check(said[1].ends_with("\nScrap for 1 more ingot stays in the tank.")
		and said[2] == said[0] + "\nScrap for 3 more ingots stays in the tank.",
		"It names the ingots that stay behind: " + said[2])
	line.scrap = scrap

func _ladder_in_hand() -> void:
	await _stand()
	check(game.hud.contract_prompt() == "[ E ]   End the contract" and game.town.ladder.take(),
		"Take the ladder to the lit button")
	look(button.global_position)
	check(tool.target == button and game.hud.contract_prompt() == "Put the ladder down first",
		"With the ladder in hand the card asks to put it down")
	press_e()
	check(not game.contract_screen.visible and not paused, "E with the ladder does not end the contract")
	put_ladder_back()

func _confirm_and_cancel() -> void:
	await _stand()
	game.sounds.playback_enabled = true
	# The sound lasts 0.09 s and can be over before it is read, so wait for its end instead. A sound
	# held back by the pause never ends while the game is paused.
	var pick: int = game.sounds.next_voice
	var voice: AudioStreamPlayer = game.sounds.voices[pick]
	var ended := [false]
	voice.finished.connect(func(): ended[0] = true, CONNECT_ONE_SHOT)
	_press()
	var started: bool = game.sounds.next_voice == (pick + 1) % game.sounds.voices.size() and voice.stream == GameAudio.clips.open
	var until := Time.get_ticks_msec() + 2000
	while not ended[0] and Time.get_ticks_msec() < until:
		await process_frame
	check(started and paused and voice.can_process() and ended[0],
		"The press is heard at once, not held back by the pause")
	var next: int
	var screen: ContractScreen = game.contract_screen
	check(screen.visible and paused and not game.hud.visible
		and "in your hands come with you. Everything else stays behind." in screen.body.text, "Pressing with the job met asks before ending")
	press_escape()
	check(not screen.visible and not paused and game.hud.visible and button.lit and line.melted == 46,
		"Esc keeps the contract going")
	_press()
	next = game.sounds.next_voice
	await _click(screen.keep)
	check(not screen.visible and not paused and line.melted == 46, "Keep going closes the question")
	check(game.sounds.next_voice == next, "Keep going starts no sound")
	game.sounds.silence()
	game.sounds.playback_enabled = false

func _click(control: Button) -> void:
	await process_frame
	await process_frame
	await _click_at(control.get_global_rect().get_center())

func _click_at(point: Vector2) -> void:
	await process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = point
	click.pressed = true
	root.push_input(click, true)
	click.pressed = false
	root.push_input(click, true)

func _loosen() -> bool:
	for id: String in line.catalog:
		if line.turn(id, 0, 10.0, Vector3(-15, 0.3, -62)):
			return not line.bolts.is_empty()
	return false

# The scene that a key or a click asked for.
func _arrive(old: int) -> bool:
	for i in 6:
		await physics_frame
	game = current_scene
	if game == null or game.get_instance_id() == old:
		return false
	player = game.player
	tool = player.tool
	state = game.state
	line = state.line
	button = game.get_node("Crawler/ContractButton")
	return true

func _end_and_restart() -> void:
	var saved := FileAccess.get_file_as_bytes(slot)
	check(_loosen(), "Leave a half-loosened part behind")
	game._toggle_sound()
	await _stand()
	_press()
	var screen: ContractScreen = game.contract_screen
	check(game.hud.quit_requested.is_connected(game._quit), "Quit stays in the Esc menu")
	await process_frame
	await process_frame
	var old := game.get_instance_id()
	var ended := screen.confirm.get_global_rect().get_center()
	await _click(screen.confirm)
	await _click_at(ended)
	check(await _arrive(old), "End contract leads to another map")
	check(not paused and line.contract == null and not game.contract_screen.visible and not button.lit,
		"A double-click ends the contract once, in the Sol yard, with none running")
	check("46 iron melted" in game.hud.message and "1 above" in game.hud.message,
		"The yard says how it went: " + game.hud.message)
	game.use_station(game.booth)
	check(game.save.components.size() == 37 and line.racked_parts.size() == 37 and state.refined.metal == 46,
		"The 37 components and 46 ingots are kept")
	game.booth_screen.sell_page.everything.pressed.emit()
	game.booth_screen.sell_page.confirm.pressed.emit()
	game.booth_screen.close.pressed.emit()
	old = game.get_instance_id()
	var board := game.get_node("ContractBoard") as ContractBoard
	player.global_position = board.to_global(Vector3(0, 0.02, 2.0))
	await physics_frame
	await physics_frame
	look(board.global_position + Vector3.UP * 1.4)
	press_e()
	check(await _arrive(old), "The board starts the contract")
	check(line.contract != null and line.melted == 0 and state.refined.metal == 0 and line.racked_iron == 0
		and line.held_iron == 0 and line.scrap == 0 and not line.melting and line.bolts.is_empty()
		and line.racked_parts.is_empty() and line.dropped.is_empty() and line.held.is_empty() and not button.lit
		and not game.contract_screen.visible and state.purchased.is_empty(),
		"Nothing is left from the old contract")
	check(not state.sound_enabled and "Off" in game.hud.sound_button.text, "The new map keeps the sound off")
	check(FileAccess.get_file_as_bytes(slot) == saved and game.plot.floor_devices.has("device_1"),
		"The saved layout is untouched")
	game._toggle_sound()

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
	var layout := PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "microwave", "x": -80, "z": -800, "turn": 0}
	check(layout.save(slot).is_empty(), "Save an isolated layout with one microwave")
	await restore()
	current_scene = game
	button = game.get_node("Crawler/ContractButton")
	check(line.contract.minimum_iron == 20 and line.melted == 0 and not button.lit,
		"A new contract asks for 20 iron, counts none and keeps the button dark")
	await _placed()
	_melt(19)
	check(line.melted == 19 and line.iron_missing() == 1 and not button.lit, "19 iron leaves the button dark")
	_press()
	check(not game.contract_screen.visible and not paused and "1 more iron" in game.hud.message,
		"Pressing at 19 says one is missing and ends nothing")
	_moving()
	game.hud.notify("")
	_melt(1)
	check(line.melted == 20 and button.lit and "Contract met" in game.hud.message,
		"The 20th ingot lights the button and says the contract is met")
	game.hud.notify("")
	_melt(1)
	check(line.melted == 21 and button.lit and game.hud.message.is_empty() and not game.contract_screen.visible,
		"Going on counts on, says nothing again and ends nothing")
	_announced()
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

# The 20th ingot's message.
func _announced() -> void:
	var melted := line.melted
	line.melted = line.contract.minimum_iron - 1
	game.hud.notify("")
	_melt(1)
	check("Contract met" in game.hud.message and game.hud.timer > 4.0, "Contract met is announced")
	game.hud.notify("")
	line.melted = melted

# The question names the ingots left in the tank, when there is at least one.
func _scrap_left() -> void:
	var scrap := line.scrap
	await _stand()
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
		and "Your ingots come with you. Everything else stays behind." in screen.body.text, "Pressing at 21 asks before ending")
	press_escape()
	check(not screen.visible and not paused and game.hud.visible and button.lit and line.melted == 21,
		"Esc keeps the contract going")
	_press()
	next = game.sounds.next_voice
	await _click(screen.keep)
	check(not screen.visible and not paused and line.melted == 21, "Keep going closes the question")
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
	check("21 iron melted" in game.hud.message and "1 above" in game.hud.message,
		"The yard says how it went: " + game.hud.message)
	game.use_station(game.booth)
	game.booth_screen.sell.pressed.emit()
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

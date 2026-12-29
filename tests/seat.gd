extends "res://tests/play_fixture.gd"

# The seat at the wheel: E sits down, E, Esc or a walking key gets up beside it, and the truck's screen
# drives between the street and the Sol yard. Only the test's own files are used.
const YARD := preload("res://data/maps/sol_yard.tres")
const STREET := preload("res://data/maps/street.tres")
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
	await _full_hands()
	await _during_the_job()
	await _finish_and_drive()
	await _sit_and_stand("in the yard")
	await _back_to_the_job()
	await _after_the_editor()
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
	line.scrap = ScrapLine.SCRAP_PER_INGOT
	check(line.press_furnace(), "Start an ingot")
	await _at_the_seat()
	press_e()
	var page: TravelPage = game.truck_screen.travel
	var said := page.said()
	check(page.buttons.values().all(func(button: Button) -> bool: return button.disabled),
		"During a job every place is dark")
	check(said[0].begins_with("Finish this job first: 12 motherboards") and said[0].ends_with("45 iron")
		and "Bring all components and %d iron" % line.job.minimum_iron in said
		and "Found there: %d components, %d iron" % [line.job.components, line.job.iron] in said,
		"It says what is missing, with the job's own numbers: " + said[0])
	for id: String in game.truck_screen.pages:
		var tab: Button = game.truck_screen.pages[id].tab
		check(tab.disabled == (id != "travel") and ("At the depot" in tab.text) == (id != "travel"),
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
	check(page.said()[0].ends_with("44 iron"), "The screen follows what comes out of the smelter: " + page.said()[0])
	_key(KEY_E)

func _finish_and_drive() -> void:
	check(rack_components(), "Every component goes on the rack")
	line.melted = line.job.minimum_iron
	line.racked_iron = 2
	state.inventory_changed.emit()
	var button := game.get_node("Crawler/ContractButton") as ContractButton
	game.use_station(button)
	game.contract_screen.confirm.pressed.emit()
	await physics_frame
	check(current_scene == game and line.contract == null and tool.stowed() and not tool.wrench.visible
		and game.save.unsold() == 2, "FINISH closes the job where the truck stands and puts the tools away")
	var part: ScrapComponent = parts[line.racked_parts.keys()[0]]
	tool.target = part
	tool.interact()
	check(line.held.is_empty(), "Nothing more is picked up")
	_key(KEY_B)
	check(not game.editor.visible and not paused, "The plot editor stays shut")
	var said := travel_says()
	check("Sell your iron at the booth first" in said and not travel_open("One house") and travel_open("Sol yard"),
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
	var place := game.town.crawler.find_child("PlaceName", true, false) as Label3D
	check(place.text == "SOL YARD", "The dash names the place: " + place.text)
	said = travel_says()
	check("You are here" in said and not travel_open("Sol yard") and not travel_open("One house"),
		"In the yard it says where the truck stands: %s" % [said])

func _back_to_the_job() -> void:
	game.use_station(game.booth)
	game.booth_screen.sell.pressed.emit()
	game.booth_screen.close.pressed.emit()
	check(await drive("One house"), "Sold, the seat drives to the job")
	await _adopt()
	check(game.map == STREET and line.contract != null and not tool.stowed() and line.melted == 0,
		"A fresh job on the street")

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
	game.use_station(game.get_node("Crawler/ContractButton"))
	game.contract_screen.confirm.pressed.emit()
	await physics_frame
	check(expected in travel_says(), "and the same after FINISH")

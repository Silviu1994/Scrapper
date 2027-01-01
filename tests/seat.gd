extends "res://tests/play_fixture.gd"

# The seat at the wheel: E sits down, E, Esc or a walking key gets up beside it, and the truck's screen
# drives between the street and the depot. Only the test's own files are used.
const DEPOT := preload("res://data/maps/depot.tres")
const STREET := preload("res://data/maps/street.tres")
const CONTRACTS := preload("res://data/contracts.tres")
const Travel := preload("res://scripts/factory/travel.gd")
const TruckLayout := preload("res://scripts/factory/truck_layout.gd")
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
	await _sit_and_stand("in the depot")
	await _back_to_the_job()
	await _two_visits()
	await _after_the_editor()
	await _load_fails()
	finish()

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

# The dashboard holds what it lists and stays wholly in view, with the long list of what is still missing.
func _on_screen() -> void:
	var window := root.size
	root.size = Vector2i(1600, 900)
	for i in 3:
		await process_frame
	var bezel: Control = game.truck_screen.get_node("Bezel")
	check(game.truck_screen.visible and root.get_visible_rect().encloses(bezel.get_global_rect()),
		"The wheel's screen is wholly on the screen: %s" % [bezel.get_global_rect()])
	root.size = window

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
	check(page.buttons.keys() == ["Depot", "One house"]
		and page.buttons.values().all(func(button: Button) -> bool: return button.disabled),
		"During a job the wheel lists the depot and the job, both dark: %s" % [page.buttons.keys()])
	check(said[1] == "Still to bring: 37 components, 40 iron"
		and said.slice(2) == PackedStringArray(["ONE HOUSE", "You are here"]),
		"It says what is missing and where the truck stands: %s" % [said])
	await _on_screen()
	var buttons: Array = game.truck_screen.find_children("*", "Button", true, false).map(
			func(button: Button) -> String: return button.text)
	check(buttons == ["Drive there", "Drive there", "Stand up   [ E / Esc / W A S D ]"],
		"The screen only drives, with no selling, buying or bill: %s" % [buttons])
	page.buttons["Depot"].pressed.emit()
	await physics_frame
	check(current_scene == game and not game.shade.falling and not game.contract_screen.visible,
		"An unfinished job can't be left")
	var melted := line.melt_fraction
	for i in 30:
		await process_frame
	check(line.melt_fraction > melted or line.melted > 0, "The ingot goes on melting while the player sits")
	check(game.radio.powered and game.radio.speaker.playing and game.radio.can_process(), "The radio plays on")
	line.advance(60.0)
	check(page.said()[1].ends_with(", 39 iron"), "The screen follows what comes out of the smelter: " + page.said()[1])
	_key(KEY_E)

func _finish_and_drive() -> void:
	check(rack_components(), "Every component goes on the rack")
	line.melted = line.job.minimum_iron
	line.set_iron(2)
	await _at_the_seat()
	press_e()
	game.truck_screen.travel.buttons["Depot"].pressed.emit()
	check(game.contract_screen.visible and game.contract_screen.heading.text == "Drive back to the depot?" and paused,
		"Picking the Depot asks first")
	game.contract_screen.confirm.pressed.emit()
	for i in 6:
		await physics_frame
	check(game.shade.falling and game.shade.visible, "Leaving goes dark for a moment")
	for i in 120:
		await physics_frame
		if current_scene != null and current_scene != game:
			break
	await adopt()
	check(game.map == DEPOT and line.contract == null and not paused and game.sitting.seat != null
		and game.save.iron == 2 and game.save.waiting_job() == "One house" and not line.hands_full(),
		"The truck is in the depot, the player at the wheel, the job waiting")
	_key(KEY_E)
	_named("Depot")
	_way("Hand in your job at the Sol kiosk", "Back from the job")
	for i in 700:
		game.hud._process(1.0 / 60.0)
	check(game.hud.timer <= 0.0 and game.hud._line_hint() == game.hud.way, "and it stays with no message")
	var part: ScrapComponent = parts[line.racked_parts.keys()[0]]
	tool.target = part
	tool.interact()
	check(line.held.is_empty(), "Nothing is picked up in the depot")
	_key(KEY_B)
	check(game.editor == null and not paused, "There is no plot editor")
	var said := travel_says()
	check(said == ["DEPOT", "You are here", "Hand in your job at the Sol kiosk."],
		"With a job waiting the wheel shows the depot alone: %s" % [said])

func _back_to_the_job() -> void:
	game.use_station(game.kiosk)
	var jobs: JobPage = game.kiosk_screen.job_page
	check(not jobs.take.has("One house") and jobs.said_lines().count("ONE HOUSE") == 1,
		"While it waits the job has its one card, to hand it in: %s" % [jobs.said_lines()])
	game._take(CONTRACTS.opening)
	check(game.save.waiting_job() == "One house", "and asking for one changes nothing")
	jobs.hand_in.pressed.emit()
	check(game.save.jobs == {"One house": 1} and game.save.job().is_empty(), "Handing in counts it as finished")
	var full := "No room on the rack for this job's 37 components. Sell first."
	check(jobs.take["One house"].disabled and full in jobs.said_lines(),
		"With the truck too full the job is refused: %s" % [jobs.said_lines()])
	game._take(CONTRACTS.opening)
	check(game.save.job().is_empty(), "and not taken")
	game.kiosk_screen.close.pressed.emit()
	_way("Sell first at the Sol kiosk", "With the truck too full")
	var told := travel_says()
	check(told == ["DEPOT", "You are here", "Sell first at the Sol kiosk."], "and the wheel says to sell: %s" % [told])
	game.use_station(game.kiosk)
	jobs = game.kiosk_screen.job_page
	game.kiosk_screen.sell_page.everything.pressed.emit()
	game.kiosk_screen.sell_page.confirm.pressed.emit()
	check(not jobs.take["One house"].disabled, "Sold, it can be taken")
	game.kiosk_screen.close.pressed.emit()
	_way("Take a job at the Sol kiosk", "With no job taken")
	var said := travel_says()
	check(said == ["DEPOT", "You are here", "Take a job at the Sol kiosk."], "The wheel says where jobs are: %s" % [said])
	hand_in_and_take()
	check(game.save.taken_job() == "One house", "The job is taken")
	_way("", "With a job taken")
	# A saved game opens in the depot, and still lists the job.
	await restore()
	current_scene = game
	await adopt()
	check(game.map.market and game.sitting.seat != null and game.save.taken_job() == "One house",
		"The saved game opens in the depot, at the wheel")
	_key(KEY_E)
	said = travel_says()
	check(said == ["DEPOT", "You are here", "ONE HOUSE"] and travel_open("One house") and not travel_open("Depot"),
		"The wheel lists the depot and the taken job: %s" % [said])
	check(await drive("One house"), "The seat drives to the job")
	await adopt()
	check(game.map == STREET and line.contract != null and not tool.stowed() and line.melted == 0,
		"A fresh job on the street")

func _way(expected: String, when: String) -> void:
	check(game.hud.way == expected, "%s the screen keeps saying: %s" % [when, game.hud.way])

# Nothing piles up over the drives there and back: nodes, orphans, what hangs on the root and sound buses.
func _census() -> Array:
	return [game.find_children("*", "", true, false).size(), root.get_child_count(),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), AudioServer.bus_count, paused]

func _two_visits() -> void:
	var depots := []
	var streets := []
	for i in 2:
		iron_job(0)
		check(await drive_back(), "Back to the depot")
		depots.append(_census())
		hand_in_and_take()
		check(await drive("One house"), "and to the next job")
		await adopt()
		streets.append(_census())
	check(depots.size() == 2 and depots[0] == depots[1], "Two visits leave the same depot behind: %s" % [depots])
	check(streets.size() == 2 and streets[0] == streets[1], "Two visits leave the same street behind: %s" % [streets])

# The numbers follow a street changed in the editor, during the job and on the kiosk's card.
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
	check(line.job.components < components, "Without its car the street asks for less")
	game._open_kiosk()
	var said: PackedStringArray = game.kiosk_screen.job_page.said_lines()
	check(expected in said and "12 motherboards" in said and "4 electric motors" in said
			and not "3 battery packs" in said and not "1 drive unit" in said,
		"The kiosk's card shows the job's own numbers: %s" % [said])
	game._close_screen()

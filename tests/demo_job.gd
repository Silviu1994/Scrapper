extends "res://tests/play_fixture.gd"

# The start of a game: a porch bench and a fridge in the depot's bay, taken apart with the truck's own
# machines and handed in at the Sol kiosk, or skipped from the Esc menu. Only the test's own files are used.
const CONTRACTS := preload("res://data/contracts.tres")
const STREET := preload("res://data/maps/street.tres")
const DEPOT := preload("res://data/maps/depot.tres")
const BENCH := "place_0"
const FRIDGE := "place_1"
const CELL := 0.35 # The floor is walked on a grid this fine.

var sol := folder + "/sol.json"
var floor_cells := {} # Cells of the bay the player can walk to, to the steps from the first one.
var steps := 0

func _initialize() -> void:
	spare_tools = []
	# Each move builds its own scene. Give it the same isolated files.
	node_added.connect(func(node: Node):
		if node.scene_file_path == PLOT.resource_path:
			node.interactive = false
			node.new_game = true
			node.plot_path = slot
			node.save_path = sol)
	super()

func run() -> void:
	await _first_visit()
	await _bench_first()
	await _fridge_first()
	await _shell()
	await _quitting()
	await _skipping()
	await _corners()
	await _later_visit()
	finish()

func _open() -> void:
	paused = false
	await restore(true)
	current_scene = game

# A game nobody has played, or the one in the save.
func _new() -> void:
	DirAccess.remove_absolute(sol)
	PlayerName.forget()
	await _open()
	game._signed("Ana")

func _saved() -> SolSave:
	var kept := SolSave.new(sol)
	kept.read()
	return kept

func _whole() -> bool:
	return (line.bolts.is_empty() and line.dropped.is_empty() and line.racked_parts.is_empty()
		and line.racked_iron == 0 and line.ready_iron == 0 and line.scrap == 0
		and _ids(BENCH).size() == 3 and _ids(FRIDGE).size() == 12)

func _ids(thing: String) -> Array:
	return line.catalog.keys().filter(func(id: String) -> bool: return id.begins_with(thing + "/"))

func _first_visit() -> void:
	paused = false
	DirAccess.remove_absolute(sol)
	PlayerName.forget()
	await _open()
	check(game.sheet.visible and game.map == DEPOT and line.contract == CONTRACTS.start and not game.sitting.seat,
		"A new game opens in the depot's bay with the sheet on top, not at the wheel")
	press_escape()
	check(game.hud.buttons.visible and not game.hud.skip_button.visible, "Unsigned, the menu offers no skipping")
	press_escape()
	game._signed("Ana")
	check(not paused and _saved().start_state().fridge == "open" and _saved().has_start(),
		"Signing writes down that the start is open")
	check(_whole() and line.job.components == 2 and line.job.minimum_iron == 1 and line.job.iron == 1
		and line.catalog.size() == 15, "Bench and fridge stand there, and ask for 2 components and 1 iron: %s" % [line.job])
	var scrap := 0
	for spec: Dictionary in line.catalog.values():
		if not line.is_valuable(spec.object_id + "/" + spec.key):
			scrap += ScrapLine.scrap_for(spec)
	check(scrap == 135, "135 scrap stands there: %d" % scrap)
	check(game.town.ladder and game.town.worktable and game.town.cart and game.town.scrapper
		and game.town.crawler.has_node("Compactor") and not game.town.crawler.has_node("ContractButton")
		and game.kiosk != null, "Compactor, rollers, ladder, worktable, cart and Sol's kiosk work here, with no FINISH")
	check(not tool.stowed() and state.stored_tools.is_empty() and state.purchased.is_empty()
		and Connections.owned("screwdriver", state) and Connections.owned("wrench", state), "Both hand tools are with the player")
	check(game.editor == null and game.fitter == null and game.badge.collision_layer == 0,
		"No plot editor, no part fitting, and the badge answers nothing")
	# The player arrives in the trailer, and the job stands behind the truck, down the ramp.
	var ramp: Vector3 = game.town.crawler.global_position
	for thing: String in [BENCH, FRIDGE]:
		check(ramp.distance_to(game.town.parts[_ids(thing)[0]].global_position) < 9.0,
			"%s is a few steps from the foot of the ramp" % thing)
	var said := travel_says()
	check(said == ["DEPOT", "You are here", "Still to bring: 1 motherboard, 1 compressor, 1 iron"] and not travel_open("Depot"),
		"The wheel only says what the bay's job still needs: %s" % [said])
	game.use_station(game.kiosk)
	var jobs: JobPage = game.kiosk_screen.job_page
	check(jobs.hand_in.disabled and jobs.take["One house"].disabled and not game.save.has_stock()
		and "Still to bring: 1 motherboard, 1 compressor, 1 iron" in jobs.said_lines()
		and "Hand in the demo job first" in jobs.said_lines(),
		"The kiosk shows the job, not yet to be handed in, and the house dark: %s" % [jobs.said_lines()])
	jobs.hand_in.pressed.emit()
	game._take(CONTRACTS.opening)
	check(line.contract == CONTRACTS.start and game.save.job().is_empty(), "Neither goes through early")
	game.kiosk_screen.close.pressed.emit()
	_map_floor()

# --- Doing the job -----------------------------------------------------------------------------------

# Every part of a thing off and put where it goes, in an order its requirements allow. "keep" leaves those
# parts on it.
func _take_apart(thing: String, keep: Array = []) -> void:
	var left := _ids(thing).filter(func(id: String) -> bool: return id not in keep)
	for turn in 4:
		for id: String in left.duplicate():
			var spec: Dictionary = line.catalog[id]
			if spec.get("freestanding", false) or not spec.requires.all(func(need: String) -> bool:
					return line.detached(need) and need not in line.ready):
				continue
			if not await _off(id):
				continue
			await _deliver(id)
			left.erase(id)
	# The frame that stands on its own goes last, whole.
	for id: String in left:
		if line.catalog[id].get("freestanding", false):
			check(game.town.pick_up(parts[id]) or game.town.pick_up_device(parts[id]), "Lift " + id)
			await _deliver(id)
			left.erase(id)
	check(left.is_empty(), "All of %s is off, left: %s" % [thing, left])

# The screws and bolts out and the part in the hands.
func _off(id: String) -> bool:
	var part: ScrapComponent = parts[id]
	if line.blocker(id) == "Turn it over first":
		await _turn_over(part)
	for i in part.bolts.size():
		if line.progress(id, i) < 1.0 and not game.town.turn(part, i, 10):
			check(false, "Undo %s %d: %s" % [id, i, line.blocker(id, i)])
			return false
	var held: bool = game.town.pick_up(part) and line.held == id
	check(held, "Take " + id)
	return held

func _turn_over(part: ScrapComponent) -> void:
	check(game.town.pick_up_device(part), "Carry the " + part.data.object_title)
	select_key(KEY_T)
	var goal: Vector3 = part.data.origin
	player.global_position = Vector3(goal.x + 1.5, 0.02, goal.z)
	look(goal + Vector3.UP * 0.4)
	check(game.town.drop_at(goal) and line.held_device.is_empty(), "Set it down upside down")
	await physics_frame
	await physics_frame

# What is in the hands goes to the Compactor, the rollers or the parts rack.
func _deliver(id: String) -> void:
	if line.held_device:
		_feed()
	elif line.waste_destination(id) == "Compactor":
		_compact()
	elif line.is_valuable(id):
		_store()
	else:
		_feed()
	check(not line.hands_full(), "%s is put away" % id)
	line.advance(30)

func _compact() -> void:
	var compactor: Node3D = game.town.crawler.get_node("Compactor")
	player.global_position = compactor.global_position * Vector3(1, 0, 1) + -compactor.global_basis.z * 1.5
	look(compactor.global_position + Vector3.UP * 0.4)
	press_e()

func _feed() -> void:
	check(use_machine("Recycler"), "Aim at the rollers")

func _store() -> void:
	var rack: WorkshopRack = game.town.component_rack
	for height: float in [0.5, 1.1, 1.7, 0.2]:
		for x: float in [-0.8, -0.3, 0.3, 0.8]:
			if not line.held:
				return
			player.global_position = game.town.crawler.to_global(Vector3(0.4, 0.02, rack.position.z + x))
			look(rack.to_global(Vector3(-x, height, 0.2)))
			press_e()

# One ingot, then the job handed in at the kiosk as the player does it.
func _finish_job() -> void:
	line.advance(30)
	check(game.town.press_furnace(0), "Melt: %s, %d scrap" % [line.furnace_blocker(0), line.scrap])
	line.advance(60)
	check(line.job_met() and game.hud.way == "Hand in your job at the Sol kiosk",
		"The job is met and the player is sent to the kiosk: %s / %s" % [line.still_missing(), game.hud.way])
	var said := travel_says()
	check(said == ["DEPOT", "You are here", "Hand in your job at the Sol kiosk."],
		"and the wheel says the same: %s" % [said])
	player.global_position = Vector3(game.kiosk.global_position.x, 0.02, game.kiosk.global_position.z) \
			+ game.kiosk.global_basis.z * 1.8
	look(game.kiosk.global_position + Vector3.UP * 1.4)
	press_e()
	check(game.kiosk_screen.visible and not game.kiosk_screen.job_page.hand_in.disabled, "Hand in lights")
	game.kiosk_screen.job_page.hand_in.pressed.emit()

func _finished(label: String) -> void:
	var kept := _saved()
	var kinds := kept.components.map(func(entry: Dictionary) -> String: return entry.kind)
	kinds.sort()
	check(kept.iron == 1 and kinds == ["compressor", "motherboard"] and kept.jobs.is_empty() and kept.credits == 0
		and kept.start_state().fridge == "done", "%s: one ingot and two parts are saved, the start is done: %s" % [label, kinds])
	check(kept.start_state().placed == [] and game.town.belongings.bag.visible, "%s: the bag still waits" % label)
	check(line.racked_iron + line.ready_iron == 1 and line.racked_parts.size() == 2 and line.held.is_empty(),
		"%s: each is owned once" % label)
	var jobs: JobPage = game.kiosk_screen.job_page
	check("Demo job handed in: 1 iron melted, 0 above the minimum" in jobs.said_lines()
		and not jobs.take["One house"].disabled, "%s: the kiosk says so and offers the house: %s" % [label, jobs.said_lines()])
	game.kiosk_screen.close.pressed.emit()
	check(line.contract == null and tool.stowed() and game.hud.way == "Take a job at the Sol kiosk",
		"%s: the tools are put away and the player is sent to take a job: %s" % [label, game.hud.way])
	var said := travel_says()
	check(said == ["DEPOT", "You are here", "Take a job at the Sol kiosk."],
		"%s: the wheel lists the depot alone: %s" % [label, said])

func _rack_report() -> void:
	var house: ContractTerms = CONTRACTS.opening
	var fresh: Dictionary = game._job_at(house)
	var layout := PlotLayout.new()
	layout.build_street()
	var whole := JobRule.tally(layout.catalog(), house.iron_share)
	print("REPORT: the family house holds %d components; beside the kept two it asks %d, refusal '%s'"
		% [whole.components, fresh.components, fresh.refusal])
	print("REPORT: travel page: ", " | ".join(travel_says()))

func _sell(kind: String) -> Array:
	game.use_station(game.kiosk)
	if kind:
		game.kiosk_screen.sell_requested.emit(kind, 1)
	else:
		game.kiosk_screen.sell_all_requested.emit()
	var sale: Dictionary = game.save.last_sale.duplicate()
	game.kiosk_screen.close.pressed.emit()
	return [sale.get("total", 0), sale.get("share", 0)]

func _bench_first() -> void:
	await _take_apart(BENCH)
	await _take_apart(FRIDGE)
	_finish_job()
	_finished("Bench first")
	_rack_report()
	_take_the_house()
	check(_sell(SolSave.IRON) == [20, 5], "The ingot alone pays 20, with 5 to Sol")
	var kept := _saved()
	await _open()
	var again := _saved()
	check(game.map == DEPOT and line.contract == null and again.credits == kept.credits and again.paid == 5
		and again.credits == 15 and again.iron == 0 and line.racked_parts.size() == 2,
		"After a restart the numbers are the same: %d credits, %d paid" % [again.credits, again.paid])

# Taken at the kiosk, the house is at the wheel, and the player is sent there once.
func _take_the_house() -> void:
	game.use_station(game.kiosk)
	game.kiosk_screen.job_page.take["One house"].pressed.emit()
	game.kiosk_screen.close.pressed.emit()
	check(game.save.taken_job() == "One house" and game.hud.way == "Go to the wheel" and travel_open("One house"),
		"The house is taken and the wheel drives there: %s" % game.hud.way)

func _fridge_first() -> void:
	await _new()
	await _take_apart(FRIDGE)
	await _take_apart(BENCH)
	_finish_job()
	_finished("Fridge first")
	check(_sell("") == [45, 12], "All three pay 45, with 12 to Sol")
	await _open()
	var again := _saved()
	check(again.credits == 33 and again.paid == 12 and again.components.is_empty() and again.iron == 0
		and line.racked_parts.is_empty(), "After a restart: 33 credits, 12 paid, empty racks")

# Only what keeps the board and the compressor in comes off, and the rest goes into the rollers whole.
func _shell() -> void:
	await _new()
	for id: String in [FRIDGE + "/top", FRIDGE + "/board", FRIDGE + "/rear", FRIDGE + "/compressor"]:
		if await _off(id):
			await _deliver(id)
	check(game.town.pick_up_device(parts[FRIDGE + "/shell"]), "Carry the stripped fridge")
	var load := line.held_shell()
	check(not load.blocker, "It goes in as one piece: " + load.blocker)
	_feed()
	check(line.held_device.is_empty() and line.shredding, "The rollers take it")
	line.advance(30)
	_finish_job()
	_finished("Fed whole")

func _quitting() -> void:
	await _new()
	await _take_apart(BENCH)
	for id: String in [FRIDGE + "/top", FRIDGE + "/board"]:
		if await _off(id):
			await _deliver(id)
	await _open()
	var kept := _saved()
	check(game.map == DEPOT and line.contract == CONTRACTS.start and not game.sheet.visible and _whole()
		and kept.iron == 0 and kept.components.is_empty(),
		"Quit before handing in: bench and fridge are whole and the racks empty")

# The menu's button, then the question's. True when the next scene is up.
func _skip(label: String) -> void:
	press_escape()
	check(game.hud.skip_button.visible, "%s: the menu offers to skip" % label)
	game.hud.skip_button.pressed.emit()
	check(game.skip_question.visible and game.skip_question.body.text == "Your truck will be waiting.", "%s: it asks" % label)
	game.skip_question.keep.pressed.emit()
	check(not game.skip_question.visible and game.hud.buttons.visible and line.contract != null,
		"%s: Keep going returns to the menu" % label)
	game.hud.skip_button.pressed.emit()
	var old := game.get_instance_id()
	game.skip_question.confirm.pressed.emit()
	for i in 120:
		await physics_frame
		if current_scene != null and current_scene.get_instance_id() != old:
			break
	game = current_scene
	line = game.state.line
	await physics_frame
	var kept := _saved()
	check(game.map == DEPOT and line.contract == null and game.sitting.seat != null and not paused,
		"%s: at the wheel in the depot" % label)
	check(kept.start_state().fridge == "skipped" and kept.credits == 0 and kept.iron == 0 and kept.components.is_empty()
		and kept.jobs.is_empty() and line.catalog.is_empty(), "%s: nothing paid and nothing on the racks" % label)
	await _open()
	press_escape()
	check(line.contract == null and line.catalog.is_empty() and not game.hud.skip_button.visible,
		"%s: never offered again" % label)
	press_escape()

func _skipping() -> void:
	await _new()
	await _skip("At once")
	await _new()
	await _take_apart(BENCH)
	await _skip("Mid-job")
	await _new()
	await _off(FRIDGE + "/top")
	await _skip("Full hands")
	await _new()
	await _take_apart(FRIDGE)
	check(game.town.press_furnace(0), "An ingot melts")
	line.advance(5)
	await _skip("Ingot melting")

# --- Loads all over the bay -----------------------------------------------------------------------------

# Where the player can walk to from where they arrive, with the steps each cell is away.
func _map_floor() -> void:
	floor_cells.clear()
	var shape: CapsuleShape3D = player.get_node("Collider").shape
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var bounds := DEPOT.boards()
	var start := _cell(Vector3(-7, 0, -80))
	var waiting: Array[Vector2i] = [start]
	floor_cells[start] = 0
	while waiting:
		var at: Vector2i = waiting.pop_front()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := at + step
			var point := Vector3(next.x * CELL, 0.06, next.y * CELL)
			if floor_cells.has(next) or not bounds.has_point(Vector2(point.x, point.z)):
				continue
			query.transform.origin = point + player.get_node("Collider").position
			if space.intersect_shape(query, 1).is_empty():
				floor_cells[next] = floor_cells[at] + 1
				waiting.append(next)

func _cell(point: Vector3) -> Vector2i:
	return Vector2i(roundi(point.x / CELL), roundi(point.z / CELL))

# Aimed at from a place the player can walk to.
func _reach(id: String) -> bool:
	var part: ScrapComponent = parts[id]
	var at := part.global_position
	var near := floor_cells.keys().filter(func(cell: Vector2i) -> bool:
		return Vector2(cell.x * CELL - at.x, cell.y * CELL - at.z).length() < 2.6)
	near.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return Vector2(a.x * CELL - at.x, a.y * CELL - at.z).length() < Vector2(b.x * CELL - at.x, b.y * CELL - at.z).length())
	for cell: Vector2i in near:
		player.global_position = Vector3(cell.x * CELL, 0.02, cell.y * CELL)
		for height: float in [0.0, 0.3, -0.2]:
			look(at + Vector3.UP * height)
			if tool.target == part:
				return true
	return false

# Every load thrown or set down in the corners of the bay and by the truck.
func _corners() -> void:
	await _new()
	var bounds := DEPOT.boards()
	var truck: Node3D = game.town.crawler
	var spots := [Vector3(bounds.position.x + 0.9, 0, bounds.position.y + 0.9), Vector3(bounds.position.x + 0.9, 0, bounds.end.y - 0.9),
		Vector3(bounds.end.x - 0.9, 0, bounds.position.y + 0.9), Vector3(bounds.end.x - 0.9, 0, bounds.end.y - 0.9)]
	var facings := [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]
	# Beside the truck on both sides, towards it, behind the ramp and at the nose.
	for row: Array in [[Vector3(-3.6, 0, 2.0), Vector2(0, -1)], [Vector3(3.6, 0, 2.0), Vector2(0, 1)],
			[Vector3(-3.6, 0, 9.0), Vector2(0, -1)], [Vector3(3.6, 0, 9.0), Vector2(0, 1)],
			[Vector3(0, 0, -5.4), Vector2(1, 0)], [Vector3(3.2, 0, -3.0), Vector2(0, 1)]]:
		var at := truck.to_global(row[0])
		spots.append(Vector3(at.x, 0, at.z))
		facings.append(row[1])
	spots.append(Vector3(bounds.end.x - 1.0, 0, DEPOT.center.y))
	facings.append(Vector2(1, 0))
	var loose: Array = []
	for thing: String in [BENCH, FRIDGE]:
		var left := _ids(thing).filter(func(id: String) -> bool: return not line.catalog[id].get("freestanding", false))
		for turn in 4:
			for id: String in left.duplicate():
				if not line.catalog[id].requires.all(func(need: String) -> bool: return line.detached(need) and need not in line.ready):
					continue
				if not await _off(id):
					continue
				_let_go(spots[loose.size() % spots.size()], facings[loose.size() % spots.size()], loose.size() % 2 == 0)
				for i in 300:
					if tool.throwing.flights.is_empty():
						break
					await physics_frame
				loose.append(id)
				left.erase(id)
	for i in 60:
		await physics_frame
	check(loose.size() == 13 and loose.all(func(id: String) -> bool:
		return line.dropped.has(id) or line.racked_parts.has(id) or line.shredding == id or line.detached(id)),
		"All 13 loads are off: %d" % loose.size())
	_map_floor()
	line.advance(120)
	var lost := []
	for id: String in loose:
		if not line.dropped.has(id):
			continue # Thrown into the Compactor or the rollers.
		var at: Vector3 = parts[id].global_position
		if not _reach(id):
			lost.append("%s at %s" % [id, at])
			continue
		if not game.town.pick_up(parts[id]):
			lost.append("%s not taken at %s" % [id, at])
			continue
		await _deliver(id)
	check(lost.is_empty(), "Every load can be fetched: %s" % [lost])
	for thing: String in [BENCH, FRIDGE]:
		var frame: String = thing + ("/bench_frame" if thing == BENCH else "/shell")
		check(game.town.pick_up(parts[frame]) or game.town.pick_up_device(parts[frame]), "Lift " + frame)
		await _deliver(frame)
	_finish_job()
	_finished("Thrown about")

# Throw or set down what is in the hands, at a corner or beside the truck.
func _let_go(spot: Vector3, facing: Vector2, throw: bool) -> void:
	var turn := facing.normalized()
	player.global_position = spot + Vector3.UP * 0.02 - Vector3(turn.x, 0, turn.y) * 0.3
	player.rotation.y = atan2(-turn.x, -turn.y)
	player.eyes.rotation.x = -0.6
	tool.scan(0)
	if throw:
		tool.throw_held()
		if not line.hands_full():
			return
	for yaw: float in [0.0, 0.8, -0.8, PI / 2, -PI / 2, PI]:
		player.rotation.y = atan2(-turn.x, -turn.y) + yaw
		tool.scan(0)
		if tool.drop():
			return
	check(false, "Could not let go at %s: %s" % [spot, game.hud.message])

# --- After the start -------------------------------------------------------------------------------------

func _later_visit() -> void:
	DirAccess.remove_absolute(sol)
	PlayerName.forget()
	var before := SolSave.new(sol)
	check(before.set_player_name("Ana").is_empty() and before.bring_back("One house", 3, [] as Array[Dictionary], 3, 2).is_empty()
		and before.hand_in().is_empty(),
		"Save a finished job from before this round")
	await _open()
	check(game.map == DEPOT and line.contract == null and line.catalog.is_empty() and game.sitting.seat != null
		and game.town.ladder == null and game.town.cart == null and game.town.scrapper == null
		and not game.town.crawler.has_node("Compactor") and not game.town.crawler.has_node("ContractButton") and tool.stowed(),
		"A finished job opens the depot as before: nothing on the floor, machines off, tools away")
	await _old_save()

# Signed and never finished a job, with nothing of the start written down: it goes on from the depot.
func _old_save() -> void:
	DirAccess.remove_absolute(sol)
	PlayerName.forget()
	var signed := SolSave.new(sol)
	check(signed.set_player_name("Ana").is_empty() and signed._change({"iron": 3, "credits": 100}).is_empty()
		and not signed.has_start() and signed.job().is_empty(), "Save a signed game from before the start")
	await _open()
	check(game.map == DEPOT and line.contract == null and line.catalog.is_empty() and game.sitting.seat != null
		and tool.stowed() and not game.sheet.visible and not game.town.belongings.bag.visible
		and not game.hud.skip_button.visible,
		"It opens at the wheel in the depot: no demo job, no sheet, no bag")
	var said := travel_says()
	check(said == ["DEPOT", "You are here", "Take a job at the Sol kiosk."], "The wheel sends to the kiosk: %s" % [said])
	game.use_station(game.kiosk)
	var jobs: JobPage = game.kiosk_screen.job_page
	check(not jobs.take["One house"].disabled, "The kiosk offers the house: %s" % [jobs.said_lines()])
	game.kiosk_screen.sell_requested.emit("iron", 1)
	check(_saved().iron == 2 and _saved().earned == SolSave.PRICES.iron, "An ingot is sold")
	var paid := _saved().paid
	game.kiosk_screen.pay_requested.emit(50)
	check(_saved().paid == paid + 50, "And 50 paid off the bill")
	jobs.take["One house"].pressed.emit()
	game.kiosk_screen.close.pressed.emit()
	check(_saved().taken_job() == "One house" and await drive("One house"), "The wheel drives to the house")
	await adopt()
	check(game.map == STREET and line.contract == CONTRACTS.opening and not line.catalog.is_empty(),
		"The house stands there with its job running")

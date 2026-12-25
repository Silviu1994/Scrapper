extends "res://tests/play_fixture.gd"

const WASHER := "washer_01/"
const TOP := WASHER + "top"
const BOARD := WASHER + "board"
const MOTOR := WASHER + "motor"
const BASE := WASHER + "base"
const REAR := WASHER + "rear"
const CONSOLE := WASHER + "console"

func run() -> void:
	await restore()
	var ids: Array[String] = []
	for id: String in line.catalog:
		if id.begins_with(WASHER):
			ids.append(id)
	check(ids.size() == 12 and TOP in ids and BOARD in ids and MOTOR in ids and BASE in ids,
		"First Block has a complete 12-part washer")
	check_instances()
	if not failures:
		await panel_progress()
	if not failures:
		await strip_washer(ids)
	if not failures:
		await leave_loads(ids)
	finish()

# Instantiating another copy should never attach it to the first washer's
# console, or change the progress of a matching screw on the other copy.
func check_instances() -> void:
	var recipe := preload("res://data/objects/washing_machine.tres")
	var model := ScrapLine.new()
	model.state = state
	var origin := Vector3(0, 0, -75)
	recipe.mount(model.catalog, "a", origin, 0)
	recipe.mount(model.catalog, "b", origin + Vector3.RIGHT * 5, PI)
	check(model.catalog.size() == 24 and model.catalog["a/board"].requires == ["a/console"]
		and model.catalog["b/board"].requires == ["b/console"]
		and model.catalog["a/console"].approach.dot(model.catalog["b/console"].approach) < -0.99,
		"Two rotated recipe instances keep their own poses and prerequisites")
	check(model.turn("a/top", 0, 0.25, origin, "screwdriver")
		and model.progress("a/top", 0) > 0 and model.progress("b/top", 0) == 0,
		"Separate placements have independent fastener progress")

# The building fixture approaches a vertical wall along its horizontal normal.
# A top-facing screw needs a standing position beside the appliance instead.
func washer_sight(id: String, index := -1) -> bool:
	var part: ScrapComponent = parts[id]
	var point := part.global_position if index == -1 else part.bolts[index].global_position
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.get_node("Collider").shape
	query.collision_mask = player.collision_mask
	var space := player.get_world_3d().direct_space_state
	var direction: Vector3 = line.catalog[id].approach.slide(Vector3.UP)
	if direction.length_squared() < 0.01:
		direction = Vector3.BACK
	for radius: float in [1.35, 0.8, 2.1]:
		for i in 16:
			var pos := point + direction.normalized().rotated(Vector3.UP, TAU * i / 16) * radius
			pos.y = 0.01
			query.transform.origin = pos + player.get_node("Collider").position
			if not inside(pos) or not space.intersect_shape(query, 1).is_empty():
				continue
			player.global_position = pos
			look(point)
			if tool.target == part and game.hud.target == part and tool.bolt_index == index:
				return true
	printerr("No standing ray to ", id, " fastener ", index, " at ", point)
	return false

func panel_progress() -> void:
	check(state.purchased.is_empty() and game.sites.departure_locked() and target_joint("GateLock"),
		"Start unupgraded with the exit lock in place")
	select_key(KEY_4)
	turn_bolt(3600)
	check(tool.mode == "screwdriver" and block.parts.GateLock.remaining == block.parts.GateLock.definition.durability,
		"Starting screwdriver cannot bypass the gate")
	check(not line.blocker(BASE).is_empty() and not line.blocker(BOARD).is_empty(),
		"Base and covered motherboard require earlier removals")
	var board: ScrapComponent = parts[BOARD]
	player.global_position = board.global_position + board.global_basis.z * 1.8
	player.global_position.y = 0.01
	look(board.bolts[0].global_position)
	check(tool.target == parts[WASHER + "console"] and line.progress(BOARD, 0) == 0,
		"Intact fascia blocks a direct camera ray to the motherboard")
	for key: String in ["top", "rear", "left", "right", "front"]:
		var id := WASHER + key
		check(line.catalog.has(id) and line.catalog[id].bolts == 4 and parts[id].bolts.size() == 4
			and line.catalog[id].connections == ["screw", "screw", "screw", "screw"],
			"Four separate screws on " + key)
	if failures:
		return
	select_key(KEY_1)
	check(washer_sight(TOP, 2), "Aim at a top screw from the ground")
	turn_bolt(3600)
	check(tool.mode == "wrench" and line.progress(TOP, 2) == 0, "Manual wrench cannot turn a screw")
	select_key(KEY_4)
	var part: ScrapComponent = parts[TOP]
	var initial := part.bolts[2].transform
	turn_bolt(0.23)
	var partial := line.progress(TOP, 2)
	check(partial > 0 and partial < 1 and initial != part.bolts[2].transform
		and line.progress(TOP, 0) == 0 and line.progress(TOP, 1) == 0 and line.progress(TOP, 3) == 0,
		"Only the targeted screw rotates and backs out")
	for index in [3, 0, 1]:
		if not washer_sight(TOP, index):
			check(false, "Reach top screw " + str(index))
			return
		turn_bolt(5)
	check(not line.detached(TOP) and line.dropped.is_empty() and part.bolts[2].visible
		and part.shell.transform == Transform3D.IDENTITY and part.shape.transform == part.shell.transform
		and not part.bolts[0].visible and not part.bolts[1].visible and not part.bolts[3].visible
		and saves.save(), "Three screws out, last screw partly turned and panel still attached")
	if failures:
		return
	var forged := read_file(slot)
	forged.line.bolts[TOP].pop_back()
	check(not saves.validate(forged), "Reject a missing screw in a saved four-screw panel")
	await restore()
	check(is_equal_approx(line.progress(TOP, 2), partial) and not line.detached(TOP)
		and washer_sight(TOP, 2) and tool.active_tool == "screwdriver",
		"Auto finds the last partially loosened screw after reload")

func strip_washer(ids: Array[String]) -> void:
	var total := 0
	var tested_bolt := false
	for id in ids:
		var spec: Dictionary = line.catalog[id]
		if not line.blocker(id).is_empty():
			check(false, "Unexpected prerequisite on %s: %s" % [id, line.blocker(id)])
			return
		for index in spec.bolts:
			if line.progress(id, index) == 1:
				continue
			if not washer_sight(id, index):
				check(false, "Reach %s fastener %d" % [id, index])
				return
			if not tested_bolt and line.connection(id, index) == "bolt":
				select_key(KEY_4)
				turn_bolt(3600)
				check(line.progress(id, index) == 0 and not line.detached(id),
					"Screwdriver cannot loosen a washer mounting bolt")
				select_key(KEY_1)
				tested_bolt = true
			turn_bolt(5)
			select_key(KEY_0)
		if not line.detached(id) or not line.dropped.has(id) or not line.held.is_empty():
			check(false, "Release one loose part from " + id)
			return
		for i in 40:
			await physics_frame
		if not washer_sight(id):
			check(false, "Reach the released load for " + id)
			return
		press_e()
		if line.held != id or not line.dropped.is_empty() or line.pick_up(id) or state.refined.metal != total:
			check(false, "Pick up exactly one " + id + " without direct payment")
			return
		if id == BOARD:
			await recover_board()
		elif id == MOTOR:
			await recover_motor()
			total += spec.metal
		else:
			check(spec.metal > 0 and spec.electronics == 0 and process_load(id, spec.metal),
				"Shred and smelt once: " + id)
			total += spec.metal
		if failures:
			return
	check(tested_bolt and total == 20 and state.refined.metal == total and state.refined.circuits == 2
		and line.held.is_empty() and line.dropped.is_empty() and saves.save(),
		"All washer materials reconcile with the single motherboard and empty hands")
	if failures:
		return
	var bad := read_file(slot)
	bad.line.held = BOARD
	check(not saves.validate(bad), "Reject a recovered motherboard also claimed as carried")
	await restore()
	for id in ids:
		if not line.detached(id) or parts[id].is_visible_in_tree() or parts[id].collision_layer != 0:
			check(false, "Removed geometry or collision returned for " + id)
			return
	check(state.refined.metal == total and state.refined.circuits == 2 and game.sites.is_block_closed()
		and not state.block_exited and saves.validate(read_file(slot)),
		"Reload an empty washer footprint with exact earnings and the gate still locked")

# The two focused bench suites begin after field removal. Both source
# assemblies and their access panels are detached, with one job in hand.
func bench_fixture(first: String) -> Dictionary:
	var ready := saves._snapshot().duplicate(true)
	for id: String in [REAR, MOTOR, CONSOLE, BOARD]:
		var work := []
		work.resize(line.catalog[id].bolts)
		work.fill(1.0)
		ready.line.bolts[id] = work
	ready.line.held = first
	var waiting := BOARD if first == MOTOR else MOTOR
	ready.line.dropped = {REAR: [0, 0.3, -71], CONSOLE: [0, 0.3, -74], waiting: [0, 0.3, -77]}
	return ready

func recover_motor() -> void:
	var before := state.refined.duplicate()
	check(not line.deposit() and use_machine("Shredder") and line.held == MOTOR
		and line.shredding.is_empty(), "An intact motor cannot bypass the Workbench")
	check(use_machine("Workbench") and game.bench_view.active and not player.can_process()
		and line.bench_id == MOTOR and line.held.is_empty(), "Place the motor on the bench and enter close-up")
	if failures:
		return
	await physics_frame
	bench_key(KEY_4)
	for index in 9:
		if index == 4:
			bench_key(KEY_0)
		if not await bench_step(index):
			check(false, "Remove motor part at bench index %d" % index)
			return
	check(line.shreds == 2 and line.output == 0 and state.refined == before
		and use_machine("Smelter") and line.pending == 2 and line.shreds == 0,
		"Transfer the motor's two shreds directly from the bench to the Smelter")
	line.advance(5)
	check(state.refined.metal == before.metal + 2 and state.refined.circuits == before.circuits
		and not line.pending and not line.pick_up(MOTOR), "Smelt the motor into two ingots exactly once")

func recover_board() -> void:
	player.global_position = Vector3(0, 0.01, -74)
	look(Vector3(0, 0.35, -72.6))
	check(tool.drop() and line.dropped.has(BOARD) and saves.save(), "Set the board down in the lane")
	await restore()
	for i in 40:
		await physics_frame
	check(line.dropped.has(BOARD) and washer_sight(BOARD), "Find the same dropped board after reloading")
	press_e()
	check(not line.deposit() and use_machine("Shredder") and line.held == BOARD
		and line.shredding.is_empty() and state.refined.circuits == 0 and state.raw.electronics == 0
		and saves.save(), "Shredder rejects the intact board without paying for it")
	if failures:
		return
	var bad := read_file(slot)
	bad.line.held = ""
	bad.line.shredding = BOARD
	check(not saves.validate(bad), "Reject a forged motherboard in the Shredder")
	await restore()
	var metal: int = state.refined.metal
	check(line.held == BOARD and use_machine("Workbench") and line.held.is_empty()
		and line.bench_id == BOARD and line.bench_is_board() and game.bench_view.active
		and state.refined.circuits == 0 and state.pending() == 0,
		"Deposit the restored motherboard and enter close-up without payment")
	if failures:
		return
	await physics_frame
	for index in ScrapLine.BOARD_STEPS.size():
		if not await bench_step(index):
			check(false, "Remove motherboard part at bench index %d" % index)
			return
	check(state.refined.circuits == 2 and state.pending() == 0 and state.raw.electronics == 0
		and line.shreds == 0, "Finishing the board credits two Circuits directly")
	check(idle_bench() and state.refined.circuits == 2 and state.refined.metal == metal and line.output == 0
		and state.pending() == 0 and not line.pick_up(BOARD) and saves.save(),
		"A second interaction cannot pay for the same motherboard twice")

# A player can strip everything before hauling a single pallet. Start with
# electronics to ensure the fascia can come off while the top is still on.
func leave_loads(ids: Array[String]) -> void:
	slot = folder + "/pallets.json"
	await restore()
	var order: Array[String] = [WASHER + "console", BOARD]
	for id in ids:
		if id not in order:
			order.append(id)
	for id in order:
		for i in line.catalog[id].bolts:
			if not washer_sight(id, i):
				check(false, "Reach joint amid loose loads on " + id)
				return
			turn_bolt(2)
		if not line.dropped.has(id):
			check(false, "Find free space for " + id)
			return
		for i in 36:
			await physics_frame
	check(line.dropped.size() == 12 and state.refined.metal == 0 and state.refined.circuits == 0
		and saves.save(), "Leave all 12 loads on the ground without payouts")
	await restore()
	for id in ids:
		if not line.dropped.has(id) or not washer_sight(id):
			check(false, "Reach loose " + id + " after restoring the pile")
			return
	check(true, "All 12 loaded pallets are accessible together")
	press_e()
	check(line.held == BASE and not game.town.pick_up(parts[BOARD]) and use_machine("Workbench")
		and line.held == BASE and state.refined.circuits == 0, "One load at a time, bench refuses scrap")

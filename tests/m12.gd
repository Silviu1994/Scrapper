extends "res://tests/play_fixture.gd"

func run() -> void:
	await restore()
	check(block != null and block == game.salvage and block.load_prefix == "block/" and state.purchased.is_empty()
		and state.refined.metal == 0 and state.refined.circuits == 0, "Start a new First Block slot without purchases")
	if not failures:
		await locked_yard()
	if not failures:
		await earn_tools()
	if not failures:
		await open_gate()
	if not failures:
		await cross_gate()
	if not failures:
		await vehicle_stockpile()
	finish()

func barrier(point: Vector3, normal: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(point - normal, point + normal, player.collision_mask)
	return not player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

# Sample more closely than the player's 68 cm capsule width, including
# the seams between fence spans and both edges of the closed gate.
func enclosed() -> bool:
	for i in 136:
		var x := -29.75 + i * 0.5
		if not barrier(Vector3(x, 1, -50), Vector3.BACK) or not barrier(Vector3(x, 1, -100), Vector3.FORWARD):
			printerr("Fence gap along X = ", x)
			return false
	for i in 100:
		var z := -99.75 + i * 0.5
		if not barrier(Vector3(-30, 1, z), Vector3.LEFT) or not barrier(Vector3(38, 1, z), Vector3.RIGHT):
			printerr("Fence gap along Z = ", z)
			return false
	return true

func locked_yard() -> void:
	var crawler := game.get_node("Crawler") as Node3D
	check(inside(player.global_position) and inside(crawler.global_position)
		and game.sites.is_block_closed() and game.sites.departure_locked() and not state.block_exited
		and not game.hud.completion.visible, "Player and factory are inside the locked yard")
	var map_key := InputEventKey.new()
	map_key.physical_keycode = KEY_M
	map_key.pressed = true
	Input.parse_input_event(map_key)
	await physics_frame
	check(game.hud.map_visible() and game.hud._block_marker() == block.parts.Heap01,
		"Hold M for the yard plan and start guidance at the nearest stack")
	map_key.pressed = false
	Input.parse_input_event(map_key)
	await physics_frame
	check(not game.hud.map_visible(), "Release M to return to the yard")
	check(enclosed(), "A continuous 60 by 50 metre perimeter blocks walking out")
	check(sight("vehicle_01/door_l", 0) and tool.active_tool == "wrench"
		and sight("vehicle_02/hood", 0) and tool.active_tool == "screwdriver"
		and sight("vehicle_03/wheel_4", 3) and tool.active_tool == "wrench",
		"Starter tools target a pickup door, van hood and tanker wheel before any upgrades")
	for prefix: String in ["shack_", "workshop_", "shed_"]:
		check(sight(prefix + "door", 0) and sight(prefix + "door", 1)
			and sight(prefix + "roof_l", 0) and sight(prefix + "roof_r", 1)
			and not line.blocker(prefix + "post_l").is_empty(), prefix.trim_suffix("_") + " shutter and roof are reachable while their support is locked")
	var stations: Array[String] = []
	for child in crawler.get_children():
		if child is Station:
			stations.append(child.title)
	stations.sort()
	check(stations == ["Shredder", "Smelter", "Workbench"], "The three processing stations share the factory")
	check(idle_bench(), "E at the empty Workbench opens upgrades and Esc returns to the yard")
	check(game.hud.upgrades.buttons.has_all(["wrench", "shredder", "smelter", "powered", "speed", "radio"])
		and game.hud.upgrades.buttons.size() == 6, "Workbench offers all five equipment upgrades and the radio")
	var bad := saves._snapshot().duplicate(true)
	bad.block_exited = true
	check(not saves.validate(bad), "Reject a completed demo with an intact gate")
	bad.block_exited = false
	bad.crawler = [0.0, 5.5, 0.0]
	check(not saves.validate(bad), "Reject a movable factory pose in the demo save")
	if failures:
		return
	check(target_joint("GateLock"), "The lock can be targeted from inside the yard")
	turn_bolt(3600)
	var lock := block.parts.GateLock
	check(lock.definition.connection == "seized" and lock.remaining == lock.definition.durability
		and line.held.is_empty(), "An hour with the manual wrench leaves the gate lock intact")
	player.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(3, 0.01, -52.5))
	for i in 80:
		await physics_frame
		if i == 8:
			select_key(KEY_SPACE)
		player.step(Vector3.FORWARD, player.sprint_speed, STEP)
	check(player.global_position.z > -51.5 and inside(player.global_position) and not state.block_exited,
		"Sprinting and jumping into the closed leaf stops at the gate")

func earn_tools() -> void:
	select_key(KEY_1)
	check(target_joint("Heap01"), "Find the first heap's orange bolt")
	if failures:
		return
	turn_bolt(10)
	check(line.held == "block/Heap01" and state.refined.metal == 0, "Loose scrap becomes one physical load")
	var mill := game.get_node("Crawler/Shredder") as Station
	var feed := machine_approach(mill)
	for point: Vector2 in [Vector2(-2, -90), Vector2(feed.x, feed.z)]:
		if not await walk_to(point):
			check(false, "Carry heap toward %s, stopped at %s" % [point, player.global_position])
			return
	look(machine_target(mill))
	check(tool.target == mill and player.global_position.y < 0.1 and line.held == "block/Heap01",
		"Walk to the exterior Shredder with a load")
	press_e()
	line.advance(0.75)
	check(line.shredding == "block/Heap01" and line.shred_fraction > 0 and not line.output and saves.save(),
		"Save the first load while the Shredder is still turning")
	await restore()
	check(line.shredding == "block/Heap01" and line.shred_fraction > 0 and line.held.is_empty(),
		"Resume the same Shredder load with empty hands")
	line.advance(5)
	check(line.output == 8 and use_machine("Shredder") and line.shreds == 8 and not line.output
		and use_machine("Smelter"), "Transfer eight shreds to the Smelter")
	line.advance(1.25)
	check(state.refined.metal == 1 and line.pending == 7 and line.melt_fraction > 0 and saves.save(),
		"Save after the first ingot with seven shreds still in the Smelter")
	await restore()
	check(state.refined.metal == 1 and line.pending == 7 and line.melt_fraction > 0 and not line.shreds,
		"Resume the Smelter without duplicating carried shreds")
	line.advance(10)
	check(state.refined.metal == 8 and install("wrench") and state.refined.metal == 4, "Buy the ratchet with the first delivery")
	select_key(KEY_2)
	for id: String in ["Heap02", "Heap03", "Heap04", "Battery01", "Battery02", "Battery03"]:
		if not target_joint(id):
			check(false, "Target " + id + " from inside the fence")
			return
		turn_bolt(10)
		var heap := id.begins_with("Heap")
		if not heap:
			check(await strip_case("block/" + id, 2), "Remove both boards before shredding " + id)
			if failures:
				return
		check(process_load("block/" + id, 8 if heap else 6), "Process " + id + " at the factory exactly once")
		if failures:
			return
	check(state.refined.metal == 46 and state.refined.circuits == 12 and install("powered")
		and state.refined.metal == 1 and state.refined.circuits == 2, "The heaps and batteries fund the powered cutter")

func open_gate() -> void:
	var gate := block.parts.Gate
	var lock := block.parts.GateLock
	select_key(KEY_3)
	var resisted := 0
	for part: SalvagePart in block.parts.values():
		if part.part_id.begins_with("Fence") and gate in part.prerequisites and not block.cut(part, 2, 100000, "powered"):
			resisted += 1
	check(resisted == 38 and enclosed(), "All 38 fence sections resist the cutter until the exit gate is dismantled")
	check(not block.cut(gate, 2, 100000, "powered") and gate.remaining == gate.definition.durability,
		"Even the powered cutter cannot release a locked leaf")
	check(target_joint("GateLock"), "Revisit the intact lock with the powered cutter")
	turn_bolt(3600)
	check(lock.remaining == lock.definition.durability, "The cutter cannot substitute for the ratchet")
	select_key(KEY_2)
	turn_bolt(10)
	check(lock.removed and line.held == "block/GateLock" and game.sites.is_block_closed()
		and enclosed(), "Removing the lock alone keeps the barrier closed")
	if failures:
		return
	check(process_load("block/GateLock", 2), "Process the lock independently")
	check(target_joint("Gate") and gate.definition.connection == "weld", "The exposed gate has a reachable weld")
	turn_bolt(3600)
	check(gate.remaining == gate.definition.durability and game.sites.is_block_closed(), "Ratchet cannot dismantle the gate")
	select_key(KEY_3)
	turn_bolt(0.25)
	var hp := gate.remaining
	check(hp > 0 and hp < gate.definition.durability and enclosed() and saves.save(), "Save a partial weld with collision intact")
	if failures:
		return
	var false_exit := read_file(slot)
	false_exit.block_exited = true
	check(not saves.validate(false_exit), "A partially cut gate cannot authorize departure")
	await restore()
	gate = block.parts.Gate
	check(block.parts.GateLock.removed and is_equal_approx(gate.remaining, hp) and enclosed()
		and not state.block_exited and target_joint("Gate"), "Reload the partly dismantled gate with its lock gone")
	var before := state.refined.duplicate()
	select_key(KEY_3)
	turn_bolt(30)
	check(gate.removed and not gate.is_visible_in_tree() and gate.collision_layer == 0 and line.held == "block/Gate"
		and state.refined == before and not block.cut(gate, 2, 100000, "powered"), "The final cut yields one physical gate and no immediate payment")
	check(not barrier(Vector3(0, 1, -50), Vector3.BACK) and not state.block_exited and read_file(slot).line.held == "block/Gate",
		"Opening the gate clears the path and autosaves the load without counting as leaving")

func cross_gate() -> void:
	await restore()
	var gate := block.parts.Gate
	check(gate.removed and block.parts.GateLock.removed and line.held == "block/Gate"
		and not barrier(Vector3(0, 1, -50), Vector3.BACK), "The physical load and clear exit both survive a restart")
	check(game.sites.departure_locked() and not state.block_exited and not game.hud.completion.visible,
		"Removing the gate alone leaves the objective unfinished")
	if failures:
		return
	check(process_load("block/Gate", 14), "Process the recovered gate only once")
	var fence := block.parts.Fence00
	check(line.held.is_empty() and not block.cut(fence, 2, 100000, "powered") and not fence.removed
		and fence.remaining == fence.definition.durability, "The fence stays intact until the player crosses the opening")
	player.global_position = Vector3(0, 0.01, -53)
	player.velocity = Vector3.ZERO
	player.rotation.y = PI
	player.eyes.rotation.x = 0
	for i in 100:
		await physics_frame
		if paused:
			break
		player.step(Vector3.FORWARD, player.walk_speed, STEP)
	check(player.global_position.z >= -49.5 and state.block_exited and not game.sites.is_block_closed()
		and not game.sites.departure_locked() and read_file(slot).get("block_exited", false),
		"Walking through the opening completes the demo and autosaves the objective")
	check(paused and game.hud.completion.is_visible_in_tree() and not player.can_process(),
		"Completion pauses player controls and displays the end of the demo")
	if failures:
		return
	var resume := game.hud.completion.get_child(0) as Button
	resume.pressed.emit()
	check(not paused and not game.hud.completion.visible and player.can_process(),
		"Keep salvaging restores control")
	if failures:
		return
	check(await walk_to(Vector2(0, -53)) and inside(player.global_position) and state.block_exited
		and not game.hud.completion.visible, "Walk back into the yard without repeating the end screen")
	await restore()
	check(state.block_exited and block.parts.Gate.removed and line.held.is_empty()
		and not line.catalog.has("block/Gate") and inside(player.global_position)
		and not game.hud.completion.visible and not paused, "Completed demo reloads inside with the gate still gone")
	check(block.parts.Fence00.locked_reason(2).is_empty(), "Fence sections become salvageable after clearing the gate")
	if failures:
		return
	await clear_block()
	check(barrier(Vector3(0, 1, LIMITS.position.y), Vector3.BACK)
		and barrier(Vector3(0, 1, LIMITS.end.y), Vector3.BACK)
		and barrier(Vector3(LIMITS.position.x, 1, -70), Vector3.RIGHT)
		and barrier(Vector3(LIMITS.end.x, 1, -70), Vector3.RIGHT),
		"The demo's outer boundaries remain after all fence panels are gone")

func vehicle_control(id: String) -> bool:
	var before := Vector2i(state.refined.metal, state.refined.circuits)
	if (not use_machine("Shredder") or line.held != id or line.shredding
			or not use_machine("Workbench") or line.bench_id != id or not line.bench_is_board()):
		return false
	await physics_frame
	bench_key(KEY_0)
	for step in ScrapLine.BOARD_STEPS.size():
		if not await bench_step(step):
			return false
	return (line.held.is_empty() and not line.pick_up(id)
		and not line.work_bench(ScrapLine.BOARD_STEPS.size() - 1, 5)
		and Vector2i(state.refined.metal, state.refined.circuits) == before + Vector2i(0, 2))

func vehicle_load(id: String, joints: int, joint: String, metal: int) -> bool:
	var before := state.refined.duplicate()
	var part: ScrapComponent = parts[id]
	if part.bolts.size() != joints or line.blocker(id):
		return false
	select_key(KEY_4 if joint == "screw" else KEY_1)
	for index in joints:
		if line.connection(id, index) != joint or not sight(id, index):
			printerr("Inaccessible or incorrect joint ", id, " ", index)
			return false
		turn_bolt(5)
		if line.progress(id, index) != 1 or line.detached(id) != (index == joints - 1):
			printerr("Unexpected release state on ", id, " ", index)
			return false
	if (not line.dropped.has(id) or not part.is_visible_in_tree() or not part.packed
			or line.held or state.refined != before or state.pending()):
		return false
	for i in 40:
		await physics_frame
	if not sight(id):
		printerr("No standing pickup position for ", id, " at ", part.global_position)
		return false
	press_e()
	if line.held != id or line.dropped.has(id) or not part.bundle.is_visible_in_tree():
		return false
	if metal == 0:
		return await vehicle_control(id)
	return process_load(id, metal) and not part.is_visible_in_tree() and part.collision_layer == 0

func blocked_weld(id: String) -> bool:
	var part := block.parts[id]
	return (not part.locked_reason(2).is_empty() and not block.cut(part, 2, 100000, "powered")
		and part.remaining == part.definition.durability and part.is_visible_in_tree() and part.collision_layer != 0)

func vehicle_weld(id: String) -> bool:
	var part := block.parts[id]
	select_key(KEY_3)
	if not aim_structure(part):
		printerr("No standing weld position for ", id)
		return false
	turn_bolt(10)
	return (part.removed and not part.is_visible_in_tree() and part.collision_layer == 0
		and line.held == "block/" + id and process_held())

func strip_vehicle(number: String) -> void:
	var prefix := "vehicle_" + number + "/"
	var before := Vector2i(state.refined.metal, state.refined.circuits)
	var hood := prefix + "hood"
	check(line.blocker(prefix + "control") and line.blocker(prefix + "radiator")
		and not parts[prefix + "control"].is_visible_in_tree()
		and line.blocker(prefix + "engine") and blocked_weld("CarHood" + number),
		"Closed hood protects control board, radiator and engine on " + prefix)
	if failures:
		return
	if number == "01":
		select_key(KEY_3)
		check(sight(hood, 1), "Reach second hood screw with the cutter")
		if failures:
			return
		turn_bolt(3600)
		check(line.progress(hood, 1) == 0, "Cutter cannot loosen a hood screw")
		select_key(KEY_4)
		turn_bolt(0.25)
		var work := line.progress(hood, 1)
		check(work > 0 and work < 1 and saves.save(), "Save partial hood work after gate completion")
		if failures:
			return
		await restore()
		check(is_equal_approx(line.progress(hood, 1), work) and line.progress(hood, 0) == 0
			and line.progress("vehicle_02/hood", 1) == 0 and not line.detached(hood)
			and parts[hood].is_visible_in_tree() and state.block_exited, "Restore only the pickup's second screw")
		if failures:
			return
	check(await vehicle_load(hood, 4, "screw", 2) and line.blocker(prefix + "control").is_empty()
		and parts[prefix + "control"].is_visible_in_tree() and parts[prefix + "engine"].is_visible_in_tree()
		and line.blocker(prefix + "radiator").is_empty(), "Four hood screws expose two independent jobs on " + prefix)
	if failures:
		return
	var order := ["radiator", "control"] if number == "02" else ["control", "radiator"]
	for key: String in order:
		var board := key == "control"
		check(line.blocker(prefix + "engine") and await vehicle_load(prefix + key, 2,
			"screw" if board else "bolt", 0 if board else 2), "Process " + prefix + key + " with engine still supported")
		if failures:
			return
	check(await vehicle_load(prefix + "engine", 2, "bolt", 4)
		and await vehicle_load(prefix + "fender_l", 4, "screw", 1) and blocked_weld("CarHood" + number)
		and await vehicle_load(prefix + "fender_r", 4, "screw", 1) and vehicle_weld("CarHood" + number),
		"Remove engine and both fenders before cutting the cradle on " + prefix)
	if failures:
		return
	check(await vehicle_load(prefix + "door_r", 2, "bolt", 2) and blocked_weld("CarCab" + number)
		and await vehicle_load(prefix + "door_l", 2, "bolt", 2) and vehicle_weld("CarCab" + number)
		and vehicle_weld("CarBed" + number), "Strip both doors, cab and cargo body on " + prefix)
	if failures:
		return
	for i in 4:
		var wheel := prefix + "wheel_" + str(i + 1)
		check(blocked_weld("CarFrame" + number) and await vehicle_load(wheel, 4, "bolt", 2),
			"Four lugs release " + wheel + " before the chassis")
		if failures:
			return
	check(vehicle_weld("CarFrame" + number)
		and Vector2i(state.refined.metal, state.refined.circuits) == before + Vector2i(44, 2),
		"Finish the chassis and reconcile 12 modular loads plus four welds on " + prefix)

func detach_building(id: String) -> bool:
	# The ratchet speeds up bolts only. Screws still take the full interval.
	for index in line.catalog[id].bolts:
		if not sight(id, index):
			printerr("Inaccessible joint ", id, " ", index)
			return false
		var screw := line.connection(id, index) == "screw"
		if tool.active_tool != ("screwdriver" if screw else "ratchet"):
			return false
		turn_bolt(ScrapLine.SETTINGS.seconds_per_bolt if screw else 1.0 / line.bolt_rate)
		if line.progress(id, index) != 1.0:
			return false
	return line.detached(id) and line.dropped.has(id) and not line.held

func clear_block() -> void:
	var metal := state.refined.metal
	var circuits := state.refined.circuits
	for number: String in ["01", "02", "03"]:
		await strip_vehicle(number)
		if failures:
			return
	check(state.refined.metal == metal + 132 and state.refined.circuits == circuits + 6
		and line.dropped.is_empty() and saves.save(), "Save all three processed vehicles after 114 fasteners and 12 welds")
	if failures:
		return
	await restore()
	for number: String in ["01", "02", "03"]:
		var id := "vehicle_" + number + "/control"
		check(block.parts["CarFrame" + number].removed and line.detached(id) and not parts[id].is_visible_in_tree()
			and not line.pick_up(id) and state.refined.metal == metal + 132 and state.refined.circuits == circuits + 6,
			"Reload cleared vehicle " + number + " without a duplicate board or payment")
	if failures:
		return
	var buildings := 0
	for prefix: String in ["shack_", "workshop_", "shed_"]:
		for id: String in line.catalog:
			if not id.begins_with(prefix):
				continue
			if not detach_building(id):
				check(false, "Remove fasteners on " + id)
				return
			for i in 40:
				await physics_frame
			if not sight(id):
				check(false, "Reach loose load " + id)
				return
			press_e()
			if line.catalog[id].kind == "machine":
				check(await strip_case(id, 1), "Recover one board from " + id)
				if failures:
					return
			if line.held != id or not process_held() or parts[id].is_visible_in_tree() or parts[id].collision_layer != 0:
				check(false, "Collect and process " + id)
				return
			buildings += 1
	check(buildings == 42 and state.refined.metal == metal + 132 + 146 and state.refined.circuits == circuits + 6 + 6,
		"Recover all 42 building components for 146 Metal and 6 Circuits")
	for part: SalvagePart in block.parts.values():
		if not part.part_id.begins_with("Fence"):
			continue
		if not aim_structure(part):
			check(false, "Reach fence weld on " + part.part_id)
			return
		turn_bolt(10)
		if not part.removed or part.collision_layer or not process_held():
			check(false, "Detach and process " + part.part_id)
			return
	check(block.snapshot().removed.size() == 59 and state.refined.metal == metal + 132 + 146 + 190,
		"Process all 38 removable fence sections after leaving the block")
	check(line.held.is_empty() and line.dropped.is_empty() and saves.save() and saves.validate(read_file(slot)),
		"Complete vehicle and building removal reconciles with the saved balances")

# Leave the battery route untouched and fill the parking lanes with real
# pallets. Wheels come off before any of the bodywork on this pass.
func vehicle_stockpile() -> void:
	slot = folder + "/vehicle_stockpile.json"
	await restore()
	var loads: Array[String] = []
	for number: String in ["01", "02", "03"]:
		for key: String in ["wheel_1", "wheel_2", "wheel_3", "wheel_4", "door_l", "door_r",
				"fender_l", "fender_r", "hood", "radiator", "control", "engine"]:
			var id := "vehicle_" + number + "/" + key
			if not detach(id) or not line.dropped.has(id) or not parts[id].is_visible_in_tree():
				check(false, "Release " + id + " with loose pallets around the vehicle")
				return
			loads.append(id)
			if key == "fender_l":
				var engine := "vehicle_" + number + "/engine"
				if number == "01":
					check(saves.save(), "Save the pickup with its left fender off and hood in place")
					await restore()
				check(parts[engine].is_visible_in_tree() and line.blocker(engine)
					and not line.detached("vehicle_" + number + "/hood"),
					"An open fender reveals the engine without bypassing the hood on " + number)
			for i in 40:
				await physics_frame
	check(line.dropped.size() == 36 and state.purchased.is_empty() and state.refined.metal == 0
		and state.refined.circuits == 0 and not state.pending() and not line.held and saves.save(),
		"Save all 36 vehicle pallets with only the starter tools and no payouts")
	if failures:
		return
	await restore()
	for id: String in loads:
		if not line.dropped.has(id) or not parts[id].is_visible_in_tree() or not sight(id):
			check(false, "Reach loose " + id + " after restoring the full parking lot")
			return
	check(line.dropped.size() == 36 and state.purchased.is_empty() and state.refined.metal == 0
		and state.refined.circuits == 0 and not state.pending() and not line.shreds and not line.output
		and not line.pending and not line.held and not state.block_exited,
		"Recover 36 reachable pallets on restart without processing or unlocking anything")
	for number: String in ["01", "02", "03"]:
		check(game.sites.vehicle_progress("vehicle_" + number) == Vector2i(12, 17)
			and not block.parts["Battery" + number].removed and target_joint("Battery" + number),
			"Vehicle " + number + " still has four welded supports and a reachable rear battery")

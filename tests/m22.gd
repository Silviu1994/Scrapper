extends "res://tests/play_fixture.gd"

# M19.4. Drive the controller from the factory and back. No repositioning
# between the ramp, stair flight, landing, four screws and station targets.
const PANEL := "mill_01_upper_rear_0"
const DECK := "mill_01_floor"
const STAIRS := "mill_01_stairs"
const ROUTE := [
	Vector2(-2, -90), Vector2(-2, -85.65), Vector2(10, -85.65),
	Vector2(21.18, -85.65), Vector2(21.18, -76.4), Vector2(28, -76.4),
	Vector2(28, -80.3), Vector2(30.5, -80.3), Vector2(30.5, -87.8), Vector2(30.5, -95.3),
]

func run() -> void:
	await restore()
	check(parts.has_all([STAIRS, DECK, PANEL]) and parts[PANEL].bolts.size() == 4
		and line.catalog[PANEL].metal == 3 and state.purchased.is_empty(),
		"Fresh mill has a stair flight, landing and four-screw upper wall")
	if not failures:
		await upstairs()
	if not failures:
		await recover()
	if not failures:
		await deliver()
	if not failures:
		await rear_fence()
	finish()

func rear_fence() -> void:
	# After reloading the paid opening, the player can launch a sprint jump
	# almost level with the old perimeter. Test the actual collision path.
	check(await walk_route() and await walk_to(Vector2(28, -97.18))
		and player.is_on_floor() and player.position.y > 2.95,
		"Return to the exposed upper edge above the rear fence")
	if failures:
		return
	player.rotation.y = 0
	select_key(KEY_SPACE)
	var peak := player.position.y
	var furthest := player.position.z
	for i in 90:
		await physics_frame
		player.step(Vector3.FORWARD, player.sprint_speed, STEP)
		peak = maxf(peak, player.position.y)
		furthest = minf(furthest, player.position.z)
	check(peak > 3.75 and furthest < -99 and furthest > -100
		and player.is_on_floor() and player.position.y < 0.1
		and inside(player.position) and game.sites.is_block_closed() and not state.block_exited,
		"A sprint jump through the cleared wall reaches the high fence and lands inside the yard")

func walk_route(descend := false) -> bool:
	for step: int in ROUTE.size():
		var index: int = ROUTE.size() - 1 - step if descend else step
		var goal: Vector2 = ROUTE[index]
		if not await walk_to(goal):
			printerr("Mill route stopped at ", player.position, " going to ", goal)
			return false
		# Check actual stair and landing heights, including the descent.
		var y := clampf((-82.8 - goal.y) * 0.3, 0, 3) if index >= 7 else 0.0
		if absf(player.position.y - y) > 0.16 or not inside(player.position):
			printerr("Mill height or bounds failure at ", player.position, " expected height ", y)
			return false
		if descend and line.held != PANEL:
			return false
	return true

func access_locked() -> bool:
	return (not game.town.access_blocker(STAIRS).is_empty()
		and not game.town.access_blocker(DECK).is_empty())

func upstairs() -> void:
	check(await walk_route() and player.is_on_floor(), "Walk from spawn up the stairs to the 3 m landing")
	if failures:
		return
	check(access_locked(), "An upstairs player keeps the only stair route and upper floor intact")
	check(await walk_to(Vector2(28, -96.5)), "Move from the landing to the rear upper panel")
	if failures:
		return
	var panel: ScrapComponent = parts[PANEL]
	select_key(KEY_1)
	look(panel.bolts[0].global_position)
	turn_bolt(3600)
	check(tool.target == panel and tool.bolt_index == 0 and not line.progress(PANEL, 0),
		"The wrench cannot undo an upper wall screw")
	select_key(KEY_4)
	for i in 4:
		look(panel.bolts[i].global_position)
		if tool.target != panel or game.hud.target != panel or tool.bolt_index != i:
			check(false, "Reach upper panel screw %d from the landing" % i)
			return
		turn_bolt(5)
	for i in 45:
		await physics_frame
	check(line.detached(PANEL) and panel.packed and line.dropped.size() == 1 and line.dropped.has(PANEL)
		and panel.global_position.y > 3 and panel.global_position.y < 3.4 and not state.refined.metal,
		"All four screws release exactly one unpaid pallet onto the upper floor")
	if failures:
		return
	look(panel.global_position)
	press_e()
	check(line.held == PANEL and line.dropped.is_empty(), "Pick up the released panel from the landing")
	if failures:
		return
	check(await walk_to(Vector2(30.5, -96.5)) and await walk_to(Vector2(30.5, -93.3)),
		"Carry the load to the head of the stairs")
	look(Vector3(30.5, 3, -91.8))
	select_key(KEY_G)
	check(line.held == PANEL and line.dropped.is_empty(), "G cannot put a pallet in the stair opening")
	if failures:
		return
	check(await walk_to(Vector2(30.5, -95.8)), "Back away from the opening to a level floor")
	look(Vector3(31.9, 3, -95.8))
	select_key(KEY_G)
	for i in 45:
		await physics_frame
	check(not line.held and line.dropped.has(PANEL) and panel.global_position.y > 3
		and panel.global_position.x > 31.25 and saves.save(),
		"Set the pallet on the opposite side of the upper landing and save")

func recover() -> void:
	var before: Vector3 = parts[PANEL].global_position
	await restore()
	var panel: ScrapComponent = parts[PANEL]
	check(player.position.y < 0.1 and line.dropped.has(PANEL) and panel.packed
		and panel.global_position.distance_to(before) < 0.1 and not state.refined.metal,
		"Reload beside the factory while the unpaid panel stays upstairs")
	check(access_locked(), "An unattended upstairs load protects the landing and stair flight")
	if failures:
		return
	check(await walk_route(), "Walk the full return route to the saved pallet")
	look(panel.global_position)
	press_e()
	check(line.held == PANEL and line.dropped.is_empty(), "Recover the same panel after reload")
	if failures:
		return
	check(await walk_route(true) and not state.refined.metal and game.sites.is_block_closed(),
		"Walk down the stairs and around the crawler with the same unpaid panel")

func deliver() -> void:
	var mill := game.get_node("Crawler/Shredder") as Station
	var furnace := game.get_node("Crawler/Smelter") as Station
	var feed := machine_approach(mill)
	check(await walk_to(Vector2(feed.x, feed.z)) and player.position.y < 0.1 and line.held == PANEL,
		"Carry the upper wall load to the exterior feed")
	if failures:
		return
	look(machine_target(mill))
	press_e()
	check(not line.held and line.shredding == PANEL and not state.refined.metal,
		"Hand the recovered panel to the Shredder")
	line.advance(10)
	look(machine_target(mill))
	press_e()
	var ramp := mill.get_parent_node_3d().to_global(Vector3(0, 0, -4.5))
	var aisle := machine_approach(furnace)
	check(line.shreds == 3 and not line.output and await walk_to(Vector2(ramp.x, ramp.z))
		and await walk_to(Vector2(aisle.x, aisle.z)), "Take three shreds up the ramp to the Smelter")
	look(furnace.global_position)
	press_e()
	check(line.pending == 3 and not state.refined.metal, "Queue the three shreds before receiving any ingots")
	line.advance(10)
	check(state.refined.metal == 3 and not line.pending and not line.pick_up(PANEL) and saves.save(),
		"Finish exactly three Metal and retire the pallet")
	if failures:
		return
	await restore()
	check(state.refined.metal == 3 and not state.pending() and line.detached(PANEL)
		and not parts[PANEL].is_visible_in_tree() and not parts[PANEL].collision_layer
		and not line.pick_up(PANEL) and not line.accept_component(PANEL),
		"Reload the missing upper wall with no collision or duplicate payment")

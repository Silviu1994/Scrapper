extends "res://tests/m13.gd"

# M19.1–3. Exercise the real garage, including both faces of its shared wall.
const GARAGE := "garage_01"
const DIVIDER := GARAGE + "_partition_x_1_0"
const PILLAR := GARAGE + "_post_1_1"
const WINDOW_WALL := GARAGE + "_wall_right_1"
const VENT_WALL := GARAGE + "_wall_right_0"
const FRAME := WINDOW_WALL + "_window"
const GUARD := VENT_WALL + "_guard"
const EXHAUST := VENT_WALL + "_fan"
const FITTINGS := [FRAME, GUARD, EXHAUST]
const CENTER := Vector2(24.8, -60)
const ENTRY := CENTER + Vector2(1.5, -1.5)
const FRONT := CENTER + Vector2(-1.5, -1.5)
const REAR_WEST := CENTER + Vector2(-1.5, 1.5)
const REAR_EAST := CENTER + Vector2(1.5, 1.5)
const APPROACH := [Vector2(-2, -76), Vector2(2, -68.5), Vector2(7, -66.5),
		Vector2(20.5, -66.5), Vector2(26.3, -66.5), Vector2(26.3, -64.5)]
var walls: Array[String] = []
var roofs: Array[String] = []
var posts: Array[String] = []
var previous_garage: Dictionary

func legacy_slot(filename: String) -> void:
	slot = folder + "/" + filename
	write_slot(previous_garage)
	await restore()

func run() -> void:
	await restore()
	# Keep exercising every pre-steel garage route on its original geometry.
	previous_garage = saves._snapshot().duplicate(true)
	previous_garage.line.steel_frame = false
	previous_garage.line.wide_cells = false
	await legacy_slot("original_garage.json")
	check(not line.steel_frame, "Load the original bolt-on garage")
	blueprints()
	module_options()
	manifest()
	if not failures:
		await walk_garage()
	if not failures:
		await legacy_garage()
	if not failures:
		await resume_panel()
	if not failures:
		await recycle_garage()
	if not failures:
		await legacy_slot("loose_garage.json")
		await stockpile_garage()
	if not failures:
		await legacy_slot("two_garages.json")
		repeated_windows()
	finish()

func module_options() -> void:
	var plan := BuildingBlueprint.new()
	for key: String in ["wall_front_0", "wall_right_1", "wall_left_-1", "wall_back_0"]:
		plan.wall_fittings = {key: "window"}
		if plan.expand() != null:
			check(false, "Reject a fitting at " + key)
			return
	plan.wall_fittings = {"wall_left_0": "unknown"}
	check(plan.expand() == null, "Reject missing fittings and keep the default entrance clear")
	var model := {}
	var center := Vector3(0, 0, -75)
	plan.wall_fittings.wall_left_0 = "window"
	plan.mount(model, "a", center, PI / 2)
	plan.wall_fittings.wall_left_0 = "vent"
	plan.mount(model, "b", center, PI / 2)
	var frame: Dictionary = model.a_wall_left_0_window
	var fan: Dictionary = model.b_wall_left_0_fan
	check(model.a_wall_left_0.opening == model.b_wall_left_0.opening
		and model.a_wall_left_0.requires == ["a_wall_left_0_window"]
		and model.b_wall_left_0.requires == ["b_wall_left_0_guard", "b_wall_left_0_fan"]
		and fan.requires == ["b_wall_left_0_guard"] and frame.approach.is_equal_approx(Vector3.BACK)
		and (frame.center - fan.center).slide(frame.approach).is_zero_approx()
		and (fan.release - fan.center).dot(fan.approach) > 1,
		"Swap the same rotated wall between a frame and a guarded fan without changing the first recipe")

func repeated_windows() -> void:
	# Only the test catalog has a second garage. Reload the save and mount
	# that same extra placement after ScrapLine rebuilds the shipped yard.
	var plan: BuildingBlueprint = preload("res://data/objects/garage.tres").duplicate()
	plan.steel_frame = false
	plan.legacy_grid = true
	var origin := Vector3(0, 0, -75)
	var other := "copy_wall_right_1_window"
	plan.mount(line.catalog, "copy", origin, PI / 2)
	game.town._spawn(other)
	for i in 3:
		game.town.turn(parts[FRAME], i, 5, "screwdriver")
	for i in 4:
		game.town.turn(parts[other], i, 5, "screwdriver")
	check(game.town.pick_up(parts[other]) and game.town.use_machine("Shredder") and not state.refined.metal,
		"Only the complete second frame travels to the Shredder")
	line.advance(60)
	check(line.collect() and line.feed(), "Transfer the recovered frame scrap into the Smelter")
	line.advance(60)
	check(state.refined.metal == 2 and saves.save() and saves.load_progress(),
		"Save and reload three screws out on Bay 04 and one paid frame on the rotated copy")
	if failures:
		return
	plan.mount(line.catalog, "copy", origin, PI / 2)
	var halls := preload("res://scripts/ui/block_map.gd").building_counts(line)
	check(line.bolts[FRAME] == [1.0, 1.0, 1.0, 0.0] and line.blocker(WINDOW_WALL)
		and not line.blocker("copy_wall_right_1") and line.detached(other) and not line.pick_up(other)
		and halls[GARAGE].remaining.size() == 22 and halls.copy.remaining.size() == 21
		and state.refined.metal == 2 and saves.save(),
		"Map counts, locks, screws and delivery stay independent after reload")

func stockpile_garage() -> void:
	# Work from the roof down, leaving every pallet around the narrow
	# passages between the garage, shack and fence until the next visit.
	for id: String in roofs + FITTINGS + walls + posts:
		for i in line.catalog[id].bolts:
			if not washer_sight(id, i):
				check(false, "Reach joint " + str(i) + " on " + id + " with loose loads")
				return
			turn_bolt(4)
		if not line.dropped.has(id):
			check(false, "Find space beside the garage for " + id)
			return
		for i in 36:
			await physics_frame
		if id == roofs.back():
			check(line.blocker(PILLAR) and not line.detached(DIVIDER),
				"With both roofs off, the divider alone still retains its center post")
	check(line.dropped.size() == 22 and not state.refined.metal and saves.save(),
		"Save all 22 loose garage loads before processing")
	await restore()
	for id: String in roofs + FITTINGS + walls + posts:
		if not line.dropped.has(id) or not washer_sight(id):
			check(false, "Recover loose garage load " + id)
			return
	check(line.dropped.size() == 22 and not state.refined.metal and not state.pending(),
		"All loose loads remain reachable on reload with no early payment")

func blueprints() -> void:
	var plan := BuildingBlueprint.new()
	plan.wide_grid = true
	for cells: Vector2i in [Vector2i.ONE, Vector2i(3, 2), Vector2i(4, 6)]:
		plan.width = cells.x
		plan.depth = cells.y
		var recipe := plan.expand()
		var perimeter := (cells.x + cells.y) * 2
		var size := Vector2(cells) * 5.0
		var anchors := {}
		var panel_count := 0
		var roof_count := 0
		var entry_count := 0
		for entry: Dictionary in recipe.parts:
			match entry.kind:
				"wall":
					panel_count += 1
					if entry.edge == "front" and is_equal_approx(entry.center.x, recipe.entry_center.x):
						check(false, "A panel obstructs the generated entrance")
						return
				"roof":
					roof_count += 1
					entry_count += int(entry.entrance)
					if entry.size.z < size.y:
						check(false, "Roof falls short of the rear edge")
						return
				"beam":
					anchors[entry.center] = true
		check(recipe.footprint == size and recipe.entry_center.z == size.y / 2.0
			and plan.dimensions() == Vector3(size.x, 3, size.y)
			and panel_count == perimeter - 1 and roof_count == cells.x and entry_count == 1
			and anchors.size() == perimeter and recipe.parts.size() == perimeter * 2 - 1 + cells.x,
			"One clear entrance, unique posts and full roof coverage for " + str(cells))
	plan.width = 3
	plan.depth = 2
	var model := ScrapLine.new()
	model.state = state
	var origin := Vector3(0, 0, -75)
	var other := origin + Vector3.RIGHT * 12
	plan.mount(model.catalog, "first", origin, 0)
	plan.mount(model.catalog, "other", other, PI / 2)
	var front: Dictionary = model.catalog.first_wall_front_0
	var rotated: Dictionary = model.catalog.other_wall_front_0
	check(rotated.approach.is_equal_approx(Vector3.RIGHT) and front.approach.is_equal_approx(Vector3.BACK)
		and (rotated.release - other).is_equal_approx((front.release - origin).rotated(Vector3.UP, PI / 2))
		and (rotated.footprint.pose * rotated.footprint.entry).is_equal_approx(other + Vector3.RIGHT * 5)
		and model.catalog.other_post_0_2.requires.has("other_wall_front_0")
		and model.turn("first_wall_front_0", 0, 5, origin, "screwdriver")
		and model.progress("other_wall_front_0", 0) == 0,
		"Rotate a non-square recipe including entrance, drops and independent support keys")
	plan.width = 0
	check(plan.expand() == null, "Reject an empty footprint")
	plan.width = 2
	plan.floors = 2
	check(plan.expand() == null, "Refuse an inaccessible second storey")

func manifest() -> void:
	var joints := 0
	var metal := 0
	for id: String in line.catalog:
		var spec: Dictionary = line.catalog[id]
		if spec.get("object_id") != GARAGE:
			continue
		match spec.kind:
			"wall": walls.append(id)
			"roof": roofs.append(id)
			"beam": posts.append(id)
			"panel" when id in [FRAME, GUARD]: pass
			"part" when id == EXHAUST: pass
			_:
				check(false, "Unexpected garage component " + id)
				return
		var screws: bool = spec.kind in ["wall", "panel"]
		var joint_count := 4 if screws else 2
		var yield_count := 3 if spec.kind == "wall" else (5 if spec.kind == "roof" else 2)
		if id == GUARD:
			yield_count = 1
		if (not id.begins_with(GARAGE + "_") or not parts[id].is_visible_in_tree()
				or parts[id].bolts.size() != joint_count or spec.metal != yield_count or spec.electronics != 0
				or spec.connections.count("screw" if screws else "bolt") != joint_count):
			check(false, "Unexpected mount, joint or yield for " + id)
			return
		joints += spec.bolts
		metal += spec.metal
	check(walls.size() == 8 and roofs.size() == 2 and posts.size() == 9 and parts.has_all(FITTINGS)
		and joints == 64 and metal == 57 and DIVIDER in walls and PILLAR in posts
		and line.catalog[DIVIDER].get("partition", false) and parts[DIVIDER].reverse_heads.size() == 4,
		"Garage has eight walls, three fittings, two roofs and nine posts with 64 joints and 57 Metal")

func across_edge(point: Vector2, axis: Vector2) -> Object:
	# Probe below the sill so this checks the actual wall rather than its insert.
	var center := Vector3(point.x, 0.8, point.y)
	var offset := Vector3(axis.x, 0, axis.y) * 0.6
	var ray := PhysicsRayQueryParameters3D.create(center - offset, center + offset, 3)
	return player.get_world_3d().direct_space_state.intersect_ray(ray).get("collider")

func walk_garage() -> void:
	var hit_walls := {}
	for axis: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		for offset: float in [-1.5, 1.5]:
			var point := CENTER + axis * 3 + Vector2(axis.y, axis.x) * offset
			var hit := across_edge(point, axis)
			if point.is_equal_approx(Vector2(26.3, -63)):
				check(hit == null, "Front bay on the fence side has no shutter or hidden collider")
			elif hit is ScrapComponent and hit.id in walls:
				hit_walls[hit.id] = true
	check(hit_walls.size() == 7 and not hit_walls.has(DIVIDER),
		"All seven remaining exterior edges block passage with their own wall")
	var seam := CENTER + Vector2(0, 1.5)
	check(across_edge(seam, Vector2.LEFT) == parts[DIVIDER] and across_edge(seam, Vector2.RIGHT) == parts[DIVIDER]
		and across_edge(CENTER - Vector2(0, 1.5), Vector2.LEFT) == null,
		"One solid rear divider from both sides and an unobstructed shared edge in front")
	if failures:
		return
	var start := Vector2(player.position.x, player.position.z)
	if not await approach_garage():
		return
	var overhead := {}
	for cell: Vector2 in [ENTRY, REAR_EAST, ENTRY, FRONT, REAR_WEST]:
		if not await walk_to(cell):
			check(false, "Walk across the garage to " + str(cell))
			return
		var eye := player.eyes.global_position
		var ray := PhysicsRayQueryParameters3D.create(eye, eye + Vector3.UP * 2.5, 3)
		var hit: Object = player.get_world_3d().direct_space_state.intersect_ray(ray).get("collider")
		if not hit is ScrapComponent or hit.id not in roofs:
			check(false, "Roof over cell " + str(cell))
			return
		overhead[hit.id] = true
	check(overhead.size() == 2 and player.test_move(player.global_transform, Vector3.RIGHT * 3),
		"Walk all four covered cells via the front passage with the direct rear path blocked")
	if failures:
		return
	await shared_panel()
	if failures:
		return
	check(await walk_to(FRONT) and await walk_to(ENTRY), "Carry the shared panel around the center post")
	for i in range(APPROACH.size() - 1, -1, -1):
		if not await walk_to(APPROACH[i]):
			check(false, "Leave the garage via " + str(APPROACH[i]))
			return
	check(await walk_to(start) and not state.block_exited and game.sites.is_block_closed()
		and line.held == DIVIDER and not state.refined.metal,
		"Walk the divider back to spawn without altering the perimeter or receiving early payment")
	check(process_load(DIVIDER, 3) and not line.pick_up(DIVIDER) and saves.save(),
		"One physical divider load yields three Metal after milling and smelting")
	await restore()
	check(state.refined.metal == 3 and line.detached(DIVIDER) and not line.pick_up(DIVIDER)
		and not parts[DIVIDER].is_visible_in_tree() and wall_hit(DIVIDER) == null,
		"Reload the paid opening without collision or another load")
	# The full strip below removes the other roof first.
	check(await release_load(roofs[1]) and line.blocker(PILLAR) and resisted(PILLAR, KEY_1),
		"The first roof alone keeps the center post bolted down after the divider leaves")
	await legacy_slot("before_fittings.json")

func approach_garage() -> bool:
	for waypoint: Vector2 in APPROACH:
		if not await walk_to(waypoint):
			check(false, "Approach garage from the ramp via " + str(waypoint))
			return false
	return true

func aim_divider(index: int, side: int) -> bool:
	var panel: ScrapComponent = parts[DIVIDER]
	var head := panel.bolts[index] if side > 0 else panel.reverse_heads[index]
	look(head.global_position)
	return (panel.to_local(player.eyes.global_position).z * side > 0
		and tool.target == panel and game.hud.target == panel and tool.bolt_index == index)

func shared_panel() -> void:
	select_key(KEY_1)
	check(aim_divider(0, 1), "Target the first divider screw from the west room")
	turn_bolt(3600)
	check(line.progress(DIVIDER, 0) == 0, "The wrench cannot loosen a partition screw")
	select_key(KEY_4)
	turn_bolt(5)
	check(aim_divider(1, 1), "Aim at a second corner without moving off the cell center")
	turn_bolt(0.25)
	var progress := line.progress(DIVIDER, 1)
	check(line.progress(DIVIDER, 0) == 1 and progress > 0 and progress < 1 and saves.save(),
		"Save one removed screw and a second partway out on the shared panel")
	if failures:
		return
	await restore()
	check(await approach_garage() and await walk_to(ENTRY) and await walk_to(REAR_EAST)
		and not aim_divider(0, -1) and not parts[DIVIDER].bolts[0].visible and not parts[DIVIDER].reverse_heads[0].visible
		and is_equal_approx(line.progress(DIVIDER, 1), progress) and aim_divider(1, -1),
		"From the other room the first screw stays gone and the second retains its work")
	if failures:
		return
	select_key(KEY_4)
	var reverse: Node3D = parts[DIVIDER].reverse_heads[1]
	var previous := reverse.transform
	turn_bolt(0.25)
	check(line.progress(DIVIDER, 1) > progress and line.progress(DIVIDER, 1) < 1
		and reverse.transform != previous and reverse.visible,
		"Reverse face drives the same partially loosened fastener")
	for i in [1, 2, 3]:
		if not aim_divider(i, -1):
			check(false, "Reach reverse face screw " + str(i))
			return
		turn_bolt(5)
	for i in 40:
		await physics_frame
	var panel: ScrapComponent = parts[DIVIDER]
	check(panel.global_position.x > CENTER.x and line.dropped.size() == 1 and line.dropped.has(DIVIDER),
		"The last screw releases one pallet on the player's side")
	look(panel.global_position)
	press_e()
	check(line.held == DIVIDER and line.dropped.is_empty() and line.detached(DIVIDER)
		and panel.packed and wall_hit(DIVIDER) == null and not state.refined.metal
		and await walk_to(REAR_WEST), "Pick up the only pallet and walk straight through the newly opened seam")

func legacy_garage() -> void:
	# Both walls used to be solid. A removed wall keeps its original yield.
	# A partially loosened wall keeps the order and progress of all four screws.
	var old := saves._snapshot().duplicate(true)
	old.line.erase("legacy_garage")
	old.line.bolts[VENT_WALL] = [0.25, 1, 0, 0.5]
	old.line.bolts[WINDOW_WALL] = [1, 1, 1, 1]
	old.line.held = WINDOW_WALL
	slot = folder + "/legacy_garage.json"
	write_slot(old)
	await restore()
	check(line.held == WINDOW_WALL and line.detached(WINDOW_WALL)
		and not line.catalog.has(FRAME) and not parts.has(FRAME) and not state.refined.metal
		and process_load(WINDOW_WALL, 3), "Carried solid wall keeps its original yield and leaves no free window")
	if failures:
		return
	check(line.bolts.get(VENT_WALL) == [0.25, 1.0, 0.0, 0.5] and not parts[VENT_WALL].bolts[1].visible
		and wall_hit(EXHAUST) == parts[GUARD] and line.blocker(VENT_WALL) and saves.save(),
		"Preserve four distinct screw states behind a newly fitted vent")
	if failures:
		return
	await restore()
	var saved := read_file(slot)
	check(saves.validate(saved) and not line.catalog.has(FRAME) and not parts.has(FRAME)
		and not line.pick_up(WINDOW_WALL) and state.refined.metal == 3 and line.progress(VENT_WALL, 0) == 0.25,
		"Reload old wall progress after processing with no separate fitting credit")
	var bad := saved.duplicate(true)
	bad.line.bolts[VENT_WALL][0] = 0.75
	check(not saves.validate(bad), "Reject new progress on a legacy wall behind its vent")
	bad = saved.duplicate(true)
	bad.line.bolts[FRAME] = [1, 1, 1, 1]
	bad.refined.metal += 2
	check(not saves.validate(bad), "Reject double payment for a frame already removed with its wall")
	if failures:
		return
	check(await release_load(GUARD) and await release_load(EXHAUST) and await release_load(VENT_WALL)
		and line.dropped.has_all([GUARD, EXHAUST, VENT_WALL]) and state.refined.metal == 3
		and saves.save() and saves.validate(read_file(slot)),
		"Removing the added vent allows the old panel to finish and save all three unpaid loads")
	await legacy_slot("garage.json")

func resume_panel() -> void:
	# Prior v7 layouts have no garage records. Preserve unrelated work.
	var old := saves._snapshot().duplicate(true)
	old.line.erase("legacy_garage")
	old.line.bolts.shack_rear = [0.25, 0, 0, 0]
	write_slot(old)
	await restore()
	check(line.progress("shack_rear", 0) == 0.25 and parts.has_all(FITTINGS)
		and line.dropped.is_empty() and state.purchased.is_empty(),
		"Adding a garage to a slot with no garage work preserves earlier shack progress")
	var id := walls[0]
	if not washer_sight(id, 1):
		check(false, "Reach first garage screw")
		return
	select_key(KEY_1)
	turn_bolt(3600)
	check(line.progress(id, 1) == 0, "Wrench cannot release a garage wall screw")
	select_key(KEY_4)
	turn_bolt(0.25)
	var amount := line.progress(id, 1)
	check(amount > 0 and amount < 1 and saves.save(), "Save one partially turned garage screw")
	if failures:
		return
	var bad := read_file(slot)
	bad.line.bolts[posts[0]] = [1, 1]
	bad.refined.metal += 2
	check(not saves.validate(bad), "Reject a missing post while its supported parts are intact")
	await restore()
	check(is_equal_approx(line.progress(id, 1), amount) and parts[id].bolts[1].visible
		and not parts[id].packed and line.progress("shack_rear", 0) == 0.25,
		"Restore the garage screw separately from the older shack screw")

func recycle_garage() -> void:
	for id: String in posts:
		if not line.blocker(id) or not washer_sight(id, 0):
			check(false, "Find the locked support " + id)
			return
		turn_bolt(3600)
		if line.progress(id, 0) > 0:
			check(false, "Intact structure must keep " + id + " locked")
			return
	check(line.dropped.is_empty() and not state.refined.metal, "Locked posts release no loads or payment")
	check(wall_hit(FRAME) == parts[FRAME] and wall_hit(EXHAUST) == parts[GUARD]
		and line.blocker(EXHAUST) and resisted(WINDOW_WALL, KEY_4) and resisted(VENT_WALL, KEY_4),
		"Both inserts cover their openings and keep the walls locked against a screwdriver")
	if failures:
		return
	for id: String in FITTINGS + walls + roofs + posts:
		var before: int = state.refined.metal
		var spec: Dictionary = line.catalog[id]
		if id in FITTINGS:
			check(resisted(id, KEY_4 if id == EXHAUST else KEY_1),
				"Wrong tool makes no progress on " + id)
			if failures:
				return
		if not (await release_load(id) and state.refined.metal == before and washer_sight(id)):
			check(false, "Reach unpaid garage pallet " + id)
			return
		press_e()
		if not process_load(id, spec.metal) or line.pick_up(id):
			check(false, "Process garage load exactly once " + id)
			return
		if id == FRAME:
			check(opening_clear(FRAME, WINDOW_WALL) and not line.blocker(WINDOW_WALL)
				and wall_hit(EXHAUST) == parts[GUARD] and line.blocker(VENT_WALL),
				"The window opens independently while its sill and neighboring guard stay in place")
		if id == GUARD:
			check(wall_hit(EXHAUST) == parts[EXHAUST] and not line.blocker(EXHAUST)
				and resisted(VENT_WALL, KEY_4), "Guard removal exposes the fan but its wall is still locked")
		if id == EXHAUST:
			check(opening_clear(EXHAUST, VENT_WALL) and not line.blocker(VENT_WALL),
				"Both fan bolts release a clear opening and unlock the wall around it")
		if failures:
			return
		if id == walls.back():
			for post: String in posts:
				if not line.blocker(post):
					check(false, "Roof must still retain " + post)
					return
			check(not line.detached(roofs[0]) and not line.detached(roofs[1]),
				"The roofs remain supported after all eight walls leave")
		if id == roofs[0]:
			var released := 0
			for post: String in posts:
				if not line.blocker(post):
					released += 1
			check(released == 3 and line.blocker(GARAGE + "_post_1_0") and line.blocker(GARAGE + "_post_1_2")
				and line.blocker(PILLAR) and resisted(PILLAR, KEY_1),
				"Second roof retains all three shared posts while three outside posts are free")
			if failures:
				return
	check(state.refined.metal == 57 and state.refined.circuits == 0 and line.dropped.is_empty()
		and not line.held and state.purchased.is_empty() and saves.save(),
		"All 22 garage loads yield 57 Metal with only the starter tools")
	await restore()
	for id: String in FITTINGS + walls + roofs + posts:
		if not line.detached(id) or parts[id].is_visible_in_tree() or parts[id].collision_layer or line.pick_up(id):
			check(false, "Cleared garage still contains " + id)
			return
	check(state.refined.metal == 57 and line.progress("shack_rear", 0) == 0.25 and not state.pending(),
		"Reload an empty garage without leftover collision, duplicate earnings or lost shack work")

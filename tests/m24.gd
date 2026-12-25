extends "res://tests/m13.gd"

# M19.5. World-space waypoints and probes deliberately do not use the
# generated footprint. A missing quarter turn must break this test.
const SHOP := "repair_01"
const CORNER := SHOP + "_post_1_1"
const LONG_ROOF := SHOP + "_roof_0"
const SHORT_ROOF := SHOP + "_roof_1"
const DESK := SHOP + "_desk/"
const DRAWER := DESK + "drawer"
const ALLEY := Vector2(24.3, -68.5)
const RECESS := Vector2(28, -68.5)
const APPROACH := [
	Vector2(-2, -90), Vector2(-2, -85.65), Vector2(10, -85.65),
	Vector2(21.18, -85.65), Vector2(21.18, -76.4), Vector2(24.3, -76.4), ALLEY, RECESS,
]
var frame := ""
var sill := ""
var panels: Array[String] = []
var pillars: Array[String] = []

func run() -> void:
	await restore()
	manifest()
	if not failures:
		await carry_drawer()
	if not failures:
		await strip_shop()
	finish()

func manifest() -> void:
	var totals := Vector4i.ZERO
	for id: String in line.catalog:
		if not id.begins_with(SHOP + "_"):
			continue
		var part: Dictionary = line.catalog[id]
		totals += Vector4i(1, part.bolts, part.metal, part.electronics)
		if part.kind == "wall":
			panels.append(id)
			if part.has("opening"):
				sill = id
		elif part.kind == "beam":
			pillars.append(id)
		elif part.get("fitting") == "window":
			frame = id
	check(totals == Vector4i(20, 56, 52, 0) and panels.size() == 6 and pillars.size() == 8
		and parts.has_all([frame, sill, CORNER, LONG_ROOF, SHORT_ROOF, DRAWER, DESK + "top", DESK + "frame"]),
		"Repair shop has six walls, one window, two roofs, eight posts and three desk loads")
	if failures:
		return
	var desk: Dictionary = line.catalog[DRAWER]
	check(desk.origin.is_equal_approx(Vector3(33.64, 0, -67.5)) and desk.approach.is_equal_approx(Vector3.LEFT)
		and parts[DRAWER].is_visible_in_tree() and not parts["desk_01/drawer"].is_visible_in_tree(),
		"Only the open shop's desk is visible, facing the recessed entrance")
	var supports: Array = line.catalog[CORNER].requires
	check(sill in supports and LONG_ROOF in supports and SHORT_ROOF in supports
		and parts[CORNER].global_position.is_equal_approx(Vector3(30.5, 1.5, -70))
		and parts[frame].global_position.is_equal_approx(Vector3(28, 1.66, -69.885))
		and wall_hit(frame) == parts[frame] and line.blocker(sill),
		"One inside post supports the glazed return and both roof lengths")

func overhead() -> Object:
	var eye := player.eyes.global_position
	var ray := PhysicsRayQueryParameters3D.create(eye, eye + Vector3.UP * 2.5, 3)
	return player.get_world_3d().direct_space_state.intersect_ray(ray).get("collider")

func aim_joint(id: String, index: int) -> bool:
	var part: ScrapComponent = parts[id]
	look(part.bolts[index].global_position)
	return tool.target == part and game.hud.target == part and tool.bolt_index == index

func carry_drawer() -> void:
	for goal: Vector2 in APPROACH:
		if not await walk_to(goal):
			check(false, "Approach the open corner via %s from %s" % [goal, player.position])
			return
	check(overhead() == null and player.test_move(player.global_transform, Vector3.FORWARD * 2)
		and aim_joint(frame, 0), "Stand in the uncovered notch with the return wall blocking a shortcut")
	if failures:
		return
	select_key(KEY_4)
	turn_bolt(0.25)
	var progress := line.progress(frame, 0)
	check(progress > 0 and progress < 1 and not line.progress("garage_01_wall_right_1_window", 0),
		"Start the inner window screw independently of Bay 04")
	check(await walk_to(ALLEY) and await walk_to(Vector2(24.3, -72.5))
		and await walk_to(Vector2(28, -72.5)) and overhead() == parts[LONG_ROOF]
		and await walk_to(Vector2(33, -72.5)) and overhead() == parts[LONG_ROOF],
		"Enter the long wing and cross the open seam under one continuous roof")
	check(await walk_to(Vector2(31.96, -72.5)) and await walk_to(Vector2(31.96, -67.5))
		and overhead() == parts[SHORT_ROOF] and await walk_to(Vector2(31.68, -66.59)),
		"Round the inside post and walk up to the desk below the shorter roof")
	if failures:
		return
	select_key(KEY_1)
	for i in 2:
		if not aim_joint(DRAWER, i):
			check(false, "Reach drawer bolt %d from the desk aisle" % i)
			return
		turn_bolt(5)
	for i in 40:
		await physics_frame
	var drawer: ScrapComponent = parts[DRAWER]
	check(drawer.packed and line.dropped.has(DRAWER) and drawer.global_position.x < 32.75
		and not state.refined.metal, "The drawer drops in front of the rotated desk without credit")
	if failures:
		return
	look(drawer.global_position)
	press_e()
	check(line.held == DRAWER and await walk_to(RECESS) and overhead() == null
		and await walk_to(ALLEY) and line.held == DRAWER and saves.save(),
		"Carry the drawer out the recessed entrance and save in the alley")
	if failures:
		return
	await restore()
	check(line.held == DRAWER and not parts[DRAWER].visible and parts[DESK + "top"].is_visible_in_tree()
		and not line.detached("desk_01/drawer")
		and is_equal_approx(progress, line.progress(frame, 0)) and parts[frame].bolts[0].visible
		and not line.progress("garage_01_wall_right_1_window", 0) and not state.refined.metal,
		"Reload the carried drawer and partial window with both original furnishings unaffected")
	check(process_load(DRAWER, 1) and not line.pick_up(DRAWER) and line.blocker(DESK + "frame"),
		"The recovered drawer pays one Metal once while the desktop still retains its frame")

# Reposition for the remaining jobs. Each fastener and pickup must have
# a clear standing ray inside the yard. Use both actual processing stations.
func strip_shop() -> void:
	for id: String in [DESK + "top", DESK + "frame", frame] + panels + [LONG_ROOF, SHORT_ROOF] + pillars:
		var before: int = state.refined.metal
		if not (await release_load(id) and washer_sight(id) and state.refined.metal == before):
			check(false, "Detach and target one unpaid pallet from " + id)
			return
		press_e()
		if not process_load(id, line.catalog[id].metal) or line.pick_up(id):
			check(false, "Process exactly once " + id)
			return
		if id == frame:
			check(opening_clear(frame, sill) and not line.blocker(sill),
				"Removing the return window clears only its opening and unlocks the surrounding panel")
		if id == LONG_ROOF:
			check(line.blocker(CORNER) and resisted(CORNER, KEY_1),
				"The short roof alone still locks the inside post against the wrench")
		if id == SHORT_ROOF:
			check(not line.blocker(CORNER), "The last roof releases the shared post")
		if failures:
			return
	check(state.refined.metal == 52 and not state.refined.circuits and not line.held and line.dropped.is_empty()
		and state.purchased.is_empty() and not state.pending() and saves.save(),
		"All 20 loads reach the machines for 52 Metal using the starting tools")
	await restore()
	for id: String in line.catalog:
		if not id.begins_with(SHOP + "_"):
			continue
		if not line.detached(id) or parts[id].collision_layer or parts[id].visible or line.pick_up(id):
			check(false, "Cleared workshop still contains " + id)
			return
	check(state.refined.metal == 52 and not state.pending() and not line.detached("desk_01/drawer")
		and not line.detached("garage_01_roof_0") and game.sites.is_block_closed(),
		"Reload the clear footprint without duplicate loads or changes to the old workshop, garage or gate")

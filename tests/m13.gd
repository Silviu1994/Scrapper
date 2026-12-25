extends "res://tests/m14.gd"

const WINDOW := "shack_window"
const VENT := "shack_vent"
const FAN := "shack_fan"
const LEFT := "shack_front_l"
const RIGHT := "shack_front_r"
const LOCKER := "locker_01/door"
const WALLS := [LEFT, RIGHT, "shack_rear", "shack_side_l", "shack_side_r"]

func run() -> void:
	await restore()
	var totals := Vector4i.ZERO
	for id: String in line.catalog:
		if id.begins_with("shack_"):
			var spec: Dictionary = line.catalog[id]
			totals += Vector4i(1, spec.bolts, spec.metal, spec.electronics)
	check(totals == Vector4i(16, 46, 52, 2) and parts.has_all([WINDOW, VENT, FAN]),
		"Metal Shack has 16 loads, 46 joints, 52 Metal and 2 Circuits")
	if not failures:
		repeated_shacks()
	if not failures:
		await ventilation_first()
	if not failures:
		slot = folder + "/shack_stockpile.json"
		await restore()
		await window_first()
	if not failures:
		await loose_shack()
	if not failures:
		slot = folder + "/shack_walk.json"
		await restore()
		await walk_window()
	finish()

# Walk to the actual fixture and back without teleporting between work points.
func walk_window() -> void:
	var window: ScrapComponent = parts[WINDOW]
	var lane := Vector2(-2, -76)
	var crossing := Vector2(2, -68.5)
	var corner := Vector2(7, -66.5)
	var outside := Vector2(window.position.x, window.position.z - 2.2)
	check(await walk_to(lane) and await walk_to(crossing) and await walk_to(corner)
		and await walk_to(outside), "Walk from the factory ramp to the window")
	if failures:
		return
	for head in window.bolts:
		look(head.global_position)
		turn_bolt(4)
	for i in 40:
		await physics_frame
	look(window.global_position)
	press_e()
	check(line.held == WINDOW and opening_clear(WINDOW, LEFT) and not state.refined.metal,
		"Undo all four window screws from the ground and lift the frame")
	if failures:
		return
	var mill := game.get_node("Crawler/Shredder") as Station
	var furnace := game.get_node("Crawler/Smelter") as Station
	var feed := machine_approach(mill)
	check(await walk_to(corner) and await walk_to(crossing) and await walk_to(lane)
		and await walk_to(Vector2(-2, -90)) and await walk_to(Vector2(feed.x, feed.z)),
		"Carry the window back through the yard to the exterior feed")
	if failures:
		return
	look(machine_target(mill))
	press_e()
	line.advance(10)
	look(machine_target(mill))
	press_e()
	var ramp := mill.get_parent_node_3d().to_global(Vector3(0, 0, -4.5))
	var aisle := machine_approach(furnace)
	check(line.shreds == 2 and await walk_to(Vector2(ramp.x, ramp.z))
		and await walk_to(Vector2(aisle.x, aisle.z)), "Collect two shreds and walk up the ramp to the Smelter")
	look(furnace.global_position)
	press_e()
	line.advance(10)
	check(state.refined.metal == 2 and not line.pick_up(WINDOW) and saves.save(),
		"Smelt two ingots from the delivered frame without a second payout")

func repeated_shacks() -> void:
	var recipe := preload("res://data/objects/metal_shack.tres")
	var model := ScrapLine.new()
	model.state = state
	var origin := Vector3(-5, 0, -70)
	recipe.mount(model.catalog, "a", origin, 0)
	recipe.mount(model.catalog, "b", origin + Vector3.RIGHT * 12, PI)
	for index in 4:
		model.turn("a_window", index, 5, origin, "screwdriver")
	check(model.catalog.size() == 32 and model.catalog.a_vent.approach.dot(model.catalog.b_vent.approach) < -0.99
		and model.detached("a_window") and not model.blocker("a_front_l")
		and model.progress("b_window", 0) == 0 and model.blocker("b_front_l"),
		"Two rotated shack recipes have independent fasteners and supports")

# Probe the actual wall plane. Removing an insert should clear the middle
# without removing the solid wall beside and below the opening.
func wall_hit(id: String, offset := Vector3.ZERO) -> Object:
	var spec: Dictionary = line.catalog[id]
	var center: Vector3 = spec.center + spec.basis * offset
	var face: Vector3 = spec.approach * 0.6
	var ray := PhysicsRayQueryParameters3D.create(center + face, center - face, 3)
	return player.get_world_3d().direct_space_state.intersect_ray(ray).get("collider")

func opening_clear(id: String, wall: String) -> bool:
	return (wall_hit(id) == null and wall_hit(id, Vector3.DOWN * 0.82) == parts[wall]
		and wall_hit(id, Vector3.LEFT * 1.21) == parts[wall]
		and wall_hit(id, Vector3.RIGHT * 1.21) == parts[wall])

func resisted(id: String, key: Key, index := 0) -> bool:
	select_key(key)
	if not washer_sight(id, index):
		return false
	turn_bolt(3600)
	select_key(KEY_0)
	return line.progress(id, index) == 0 and not line.detached(id)

func release_load(id: String) -> bool:
	if line.blocker(id):
		printerr(id, " still blocked by ", line.blocker(id))
		return false
	for index in line.catalog[id].bolts:
		if line.progress(id, index) == 1:
			continue
		if not washer_sight(id, index):
			return false
		turn_bolt(5)
		if line.progress(id, index) != 1:
			printerr("Could not undo ", id, " joint ", index)
			return false
	for i in 40:
		await physics_frame
	return (line.detached(id) and line.dropped.has(id) and parts[id].packed
		and parts[id].is_visible_in_tree() and not line.held)

func ventilation_first() -> void:
	check(not parts[LOCKER].is_visible_in_tree() and wall_hit(FAN) == parts[VENT]
		and line.blocker(FAN) and line.blocker(RIGHT) and resisted(RIGHT, KEY_4),
		"Vent guard shields fan and locks its wall against the correct screwdriver")
	check(resisted(VENT, KEY_1) and await release_load(VENT) and wall_hit(FAN) == parts[FAN]
		and not line.blocker(FAN) and line.blocker(RIGHT),
		"Guard needs a screwdriver and exposes two fan bolts")
	check(resisted(FAN, KEY_4) and await release_load(FAN) and opening_clear(FAN, RIGHT)
		and not line.blocker(RIGHT) and line.blocker(LEFT) and parts[LOCKER].is_visible_in_tree()
		and not line.detached("shack_door") and saves.save(),
		"Fan needs the wrench and opens a view into a closed shack")
	if failures:
		return
	await restore()
	check(opening_clear(FAN, RIGHT) and wall_hit(WINDOW) == parts[WINDOW]
		and parts[LOCKER].is_visible_in_tree() and not parts["desk_01/drawer"].is_visible_in_tree()
		and line.dropped.has_all([VENT, FAN]) and state.refined.metal == 0,
		"Restore the open vent without exposing another hall or paying for loose loads")

func window_first() -> void:
	for id: String in WALLS + [WINDOW, VENT]:
		if line.catalog[id].connections != ["screw", "screw", "screw", "screw"] or parts[id].bolts.size() != 4:
			check(false, "Missing panel screws on " + id)
			return
	check(wall_hit(WINDOW) == parts[WINDOW] and resisted(LEFT, KEY_4)
		and resisted(WINDOW, KEY_1) and await release_load(WINDOW),
		"Free the four-screw window frame before its supporting wall")
	check(opening_clear(WINDOW, LEFT) and parts[LOCKER].is_visible_in_tree()
		and not line.blocker(LEFT) and line.blocker(RIGHT) and not line.detached("shack_door"),
		"Window opens independently of the vent and shutter")
	if failures:
		return
	for index in [3, 0, 2, 1]:
		if not washer_sight(LEFT, index):
			check(false, "Reach front panel screw " + str(index))
			return
		turn_bolt(0.25 if index == 1 else 5.0)
	var partial := line.progress(LEFT, 1)
	check(partial > 0 and partial < 1 and not line.detached(LEFT) and line.blocker("shack_post_l")
		and saves.save(), "Save the last partially turned wall screw with its beam still locked")
	if failures:
		return
	await restore()
	check(is_equal_approx(line.progress(LEFT, 1), partial) and parts[LEFT].bolts[1].visible
		and not parts[LEFT].bolts[3].visible and parts[LOCKER].is_visible_in_tree()
		and opening_clear(WINDOW, LEFT) and await release_load(LEFT)
		and wall_hit(WINDOW, Vector3.DOWN * 0.82) == null,
		"Reload the partial wall, finish the last screw and clear the sill collider")

func loose_shack() -> void:
	# Leave every load in the yard. Pay for the ratchet with a separate stack.
	check(await release_load("shack_side_l") and line.blocker("shack_post_l")
		and await release_load("shack_roof_l") and not line.blocker("shack_post_l")
		and resisted("shack_post_l", KEY_1), "Roof holds the beam until only its seized bolts remain")
	if failures:
		return
	check(target_joint("Heap01"), "Find a stack for the ratchet")
	turn_bolt(5)
	check(process_load("block/Heap01", 8) and install("wrench") and state.refined.metal == 4,
		"Buy only the ratchet with the stack")
	if failures:
		return
	var remaining := ["post_l", "vent", "fan", "front_r", "side_r", "rear", "back_l",
		"door", "pump", "roof_r", "post_r", "back_r"]
	for key: String in remaining:
		if not await release_load("shack_" + key):
			check(false, "Release shack " + key + " with nearby loose loads")
			return
	check(line.dropped.size() == 16 and state.refined.metal == 4 and state.refined.circuits == 0
		and not line.held and saves.save(), "Save the full shack as 16 unpaid pallets")
	if failures:
		return
	await restore()
	for id: String in line.catalog:
		if not id.begins_with("shack_"):
			continue
		if not line.detached(id) or not line.dropped.has(id) or not washer_sight(id):
			check(false, "Reach loose " + id + " after restoring every pallet")
			return
	check(parts[LOCKER].is_visible_in_tree() and washer_sight(LOCKER, 0)
		and not line.detached(LOCKER) and not line.detached("shed_door")
		and not line.detached("workshop_door") and line.dropped.size() == 16
		and state.refined.metal == 4 and state.refined.circuits == 0 and not state.pending(),
		"Restore all 16 reachable pallets and leave locker 17 standing independently")
	check(washer_sight(LEFT), "Aim at the packed wall with a window opening")
	press_e()
	check(line.held == LEFT and line.dropped.size() == 15 and not line.pick_up(LEFT)
		and process_load(LEFT, 3) and not line.pick_up(LEFT) and not parts[LEFT].visible,
		"One window wall travels as one load and pays three Metal once")

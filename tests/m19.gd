extends "res://tests/m14.gd"

const CAB := "cabinet_01/"
const BIN := "dumpster_01/"
const FRIDGE := "refrigerator_01/"
const PC := "computer_01/"
const MICROWAVE := "microwave_01/"
const FAN := "fan_01/"
const LOCKER := "locker_01/"
const RACK := "shelving_01/"
const DESK := "desk_01/"
const BOX := "toolbox_01/"
const COMPRESSOR := "compressor_01/"
const GENERATOR := "generator_01/"
const PUMP := "pump_01/"
const MOTOR_UNIT := "motor_01/"
const UTILITY := "utility_01/"
const CABLE := UTILITY + "cable"
const LIGHT_A := "streetlight_01/"
const LIGHT_B := "streetlight_02/"
const PARKING := "sign_01/"
const EXIT_SIGN := "sign_02/"
const SERVICE := "yard_gate_01/"
const SHUTTERS := ["shack_door", "shed_door", "workshop_door"]
const SHUTTER_METAL := 12
# Loads, field fasteners, ingots and Circuits for each complete object.
const OBJECTS := {
	CAB: Vector4i(6, 14, 8, 6), BIN: Vector4i(7, 22, 15, 0), FRIDGE: Vector4i(6, 14, 11, 2),
	PC: Vector4i(5, 12, 7, 2), MICROWAVE: Vector4i(6, 14, 6, 2), FAN: Vector4i(6, 16, 9, 2),
	LOCKER: Vector4i(3, 8, 7, 0), RACK: Vector4i(5, 10, 10, 0), DESK: Vector4i(3, 8, 6, 0),
	BOX: Vector4i(3, 6, 4, 0), COMPRESSOR: Vector4i(5, 12, 13, 0), GENERATOR: Vector4i(6, 14, 15, 4),
	PUMP: Vector4i(5, 11, 10, 0), MOTOR_UNIT: Vector4i(3, 10, 5, 0),
}
const ALL_LOADS := 69
const STREET := {
	UTILITY: Vector4i(3, 8, 11, 0), LIGHT_A: Vector4i(4, 10, 8, 2), LIGHT_B: Vector4i(4, 10, 8, 2),
	PARKING: Vector4i(2, 6, 4, 0), EXIT_SIGN: Vector4i(2, 6, 4, 0), SERVICE: Vector4i(6, 16, 13, 0),
}
const FRONT := CAB + "front"
const SHELL := CAB + "shell"
const A := CAB + "board_a"
const B := CAB + "board_b"
const C := CAB + "board_c"

func run() -> void:
	await street_passage()
	if failures:
		finish()
		return
	slot = folder + "/test.json"
	await restore()
	for prefix: String in OBJECTS:
		var expected: Vector4i = OBJECTS[prefix]
		check(recipe_totals(prefix) == expected, "%s has %d components, %d joints, %d Metal and %d Circuits"
			% [prefix.trim_suffix("/"), expected.x, expected.y, expected.z, expected.w])
	if not failures:
		await cabinet()
	if not failures:
		await dumpster()
	# Try the electronics before the doors, drive or supports. Check what is
	# still locked at each stage as well as which part can actually come off.
	if not failures:
		await strip_object(FRIDGE, {
			"rear": [], "board": ["rear"], "compressor": ["rear"], "door": [], "freezer": [],
			"shell": ["board", "compressor", "door", "freezer"]})
	if not failures:
		await strip_object(PC, {
			"side": [], "power": ["side"], "board": ["side"], "drive": [],
			"chassis": ["power", "board", "drive"]})
	if not failures:
		await strip_object(MICROWAVE, {
			"top": [], "board": ["top"], "door": [], "magnetron": ["top"], "transformer": ["top"],
			"shell": ["top", "door", "board", "transformer", "magnetron"]})
	if not failures:
		await strip_object(FAN, {
			"cover": [], "board": ["cover"], "grille": [], "blades": ["grille"],
			"motor": ["blades"], "stand": ["motor", "board"]})
	if not failures:
		await open_halls()
	if not failures:
		await walk_inside()
	if not failures:
		await strip_object(LOCKER, {"rear": [], "door": [], "shell": ["door", "rear"]})
	if not failures:
		await strip_object(RACK, {
			"middle": [], "bottom": [], "top": [], "right": ["top", "middle", "bottom"],
			"left": ["top", "middle", "bottom"]})
	if not failures:
		await strip_object(DESK, {"top": [], "drawer": [], "frame": ["drawer", "top"]})
	if not failures:
		await strip_object(BOX, {"lid": [], "tray": ["lid"], "case": ["tray"]})
	if not failures:
		await strip_object(COMPRESSOR, {
			"guard": [], "motor": ["guard"], "head": ["guard"], "tank": ["head", "motor"], "base": ["tank"]})
	if not failures:
		# Take B before A, with the engine and alternator already gone. The
		# frame should stay in place until the second board is free.
		await strip_object(GENERATOR, {
			"alternator": [], "panel": [], "engine": [], "board_b": ["panel"], "board_a": ["panel"],
			"frame": ["board_a", "board_b", "engine", "alternator"]})
	if not failures:
		await strip_object(PUMP, {
			"cover": [], "impeller": ["cover"], "housing": ["impeller"], "drive": ["housing"], "base": ["drive"]})
	if not failures:
		await strip_object(MOTOR_UNIT, {"shroud": [], "motor": ["shroud"], "base": ["motor"]})
	if not failures:
		await empty_sites()
	if not failures:
		await stockpile()
	if not failures:
		slot = folder + "/side_entry.json"
		await restore()
		check(not parts[LOCKER + "door"].visible and await metal_part("shack_rear")
			and parts[LOCKER + "door"].visible and not line.detached("shack_door")
			and not parts[DESK + "drawer"].visible, "A removed rear wall reveals only its own furnishing")
		check(saves.save(), "Save the side entrance")
		await restore()
		check(parts[LOCKER + "door"].is_visible_in_tree() and not line.detached("shack_door"),
			"Restore a visible locker without a shutter opening")
	if not failures:
		await street_jobs()
	if not failures:
		await street_stockpile()
	finish()

func recipe_totals(prefix: String) -> Vector4i:
	var total := Vector4i.ZERO
	for id: String in line.catalog:
		if not id.begins_with(prefix):
			continue
		var spec: Dictionary = line.catalog[id]
		if spec.kind == "panel" and spec.connections != ["screw", "screw", "screw", "screw"]:
			printerr("Incorrect panel fasteners on ", id)
			return Vector4i.ZERO
		total += Vector4i(1, spec.bolts, spec.metal, spec.electronics)
	return total

func release_part(id: String) -> bool:
	var before := state.refined.duplicate()
	if line.blocker(id):
		printerr("Cannot remove ", id, " because ", line.blocker(id))
		return false
	for index in line.catalog[id].bolts:
		if not washer_sight(id, index):
			return false
		turn_bolt(5)
		if line.progress(id, index) != 1.0:
			printerr("Failed to turn ", id, " fastener ", index)
			return false
	return (line.detached(id) and line.dropped.has(id) and line.held.is_empty()
		and parts[id].is_visible_in_tree() and state.refined == before and not state.pending())

func collect_part(id: String) -> bool:
	for i in 40:
		await physics_frame
	if not washer_sight(id):
		return false
	press_e()
	return (line.held == id and not line.dropped.has(id) and not line.pick_up(id)
		and parts[id].bundle.is_visible_in_tree())

func metal_part(id: String) -> bool:
	if not await release_part(id) or not await collect_part(id):
		return false
	return line.board_count(id) == 0 and not line.start_bench() and process_load(id, line.catalog[id].metal)

func open_halls() -> void:
	var before := Vector2i(state.refined.metal, state.refined.circuits)
	for id: String in SHUTTERS:
		if not await metal_part(id):
			check(false, "Remove and process the shutter before entering " + id)
			return
	check(Vector2i(state.refined.metal, state.refined.circuits) == before + Vector2i(SHUTTER_METAL, 0)
		and state.purchased.is_empty(), "Three shutters add twelve Metal independently of the furniture")

# The reach tests below search for standing positions. Separately walk in
# through each real doorway, sight the first joint and retrace the route.
func walk_inside() -> void:
	for id: String in [LOCKER + "door", RACK + "middle", DESK + "drawer"]:
		var part: ScrapComponent = parts[id]
		var door: Vector3 = line.catalog[part.data.interior + "_door"].center
		var outside := Vector2(door.x, door.z - 1.4)
		var inside_door := Vector2(door.x, door.z + 1.1)
		var position: Vector3 = part.data.origin + part.basis.z * 1.64
		player.global_position = Vector3(outside.x, 0.01, outside.y)
		player.velocity = Vector3.ZERO
		var reached := await walk_to(inside_door) and await walk_to(Vector2(position.x, position.z))
		look(part.bolts[0].global_position)
		check(reached and part.is_visible_in_tree() and tool.target == part and tool.bolt_index == 0
			and await walk_to(inside_door) and await walk_to(outside), "Enter and leave through shutter for " + id)
		if failures:
			return

func bench_part(id: String, interrupt := false) -> bool:
	var before := Vector2i(state.refined.metal, state.refined.circuits)
	var title: String = line.catalog[id].title
	var motor: bool = line.catalog[id].kind == "motor"
	var steps := ScrapLine.BENCH_STEPS if motor else ScrapLine.BOARD_STEPS
	if (not await collect_part(id) or not use_machine("Shredder") or line.held != id
			or not use_machine("Workbench") or line.bench_id != id or not game.bench_view.active
			or line.bench_is_board() == motor or game.bench_view.assembly_title != title):
		return false
	await physics_frame
	for index in steps.size():
		if interrupt and index == 1:
			var point: Vector2 = game.bench_view.screen_point(index)
			bench_click(point, true)
			game.bench_view.advance(0.25)
			bench_click(point, false)
			var partial := line.bench_work[index]
			bench_key(KEY_ESCAPE)
			await restore()
			if (line.bench_id != id or partial <= 0 or partial >= 1 or line.bench_work[0] != 1
					or not is_equal_approx(line.bench_work[index], partial) or state.refined.circuits != before.y
					or not use_machine("Workbench") or not game.bench_view.active
					or game.bench_view.assembly_title != title or not game.bench_view.tray.get_node("s0").visible):
				printerr("Incorrect assembly title, tray or work after resuming ", id)
				return false
			await physics_frame
		if not await bench_step(index):
			return false
	if motor:
		if line.shreds != 2 or not use_machine("Smelter") or line.pending != 2:
			return false
		line.advance(5)
	var expected := before + (Vector2i(2, 0) if motor else Vector2i(0, 2))
	return (Vector2i(state.refined.metal, state.refined.circuits) == expected
		and line.held.is_empty() and not line.pick_up(id) and not line.shreds and not line.pending
		and not state.pending() and not line.work_bench(steps.size() - 1, 5))

func strip_object(prefix: String, order: Dictionary) -> void:
	var before := Vector2i(state.refined.metal, state.refined.circuits)
	var totals: Vector4i = STREET[prefix] if STREET.has(prefix) else OBJECTS[prefix]
	for key: String in order:
		for other: String in order:
			if line.detached(prefix + other):
				continue
			var blocked := false
			for required: String in order[other]:
				if not line.detached(prefix + required):
					blocked = true
					break
			if line.blocker(prefix + other).is_empty() == blocked:
				check(false, "Unexpected support state on " + prefix + other + " before removing " + key)
				return
		var id := prefix + key
		if not washer_sight(id, 0):
			check(false, "Reach the first fastener on " + id)
			return
		select_key(KEY_1 if line.connection(id, 0) == "screw" else KEY_4)
		turn_bolt(3600)
		if line.progress(id, 0) != 0:
			check(false, "Wrong starter tool turned a fastener on " + id)
			return
		select_key(KEY_0)
		var is_motor := key == "motor" or id == PUMP + "drive"
		if is_motor or key.begins_with("board"):
			var kind := "motor" if is_motor else "board"
			check(line.catalog[id].kind == kind and await release_part(id) and await bench_part(id, true),
				"Resume the named assembly and second screw, then process " + id)
		else:
			check(await metal_part(id), "Release, shred and smelt " + id)
		if failures:
			return
	check(Vector2i(state.refined.metal, state.refined.circuits) == before + Vector2i(totals.z, totals.w)
		and line.dropped.is_empty() and line.held.is_empty(), "Reconcile every part of " + prefix.trim_suffix("/"))

func cabinet() -> void:
	check(line.blocker(A) and line.blocker(B) and line.blocker(C) and line.blocker(SHELL)
		and line.blocker(CAB + "base"), "The closed cabinet protects all three boards and their supports")
	if failures:
		return
	select_key(KEY_1)
	check(washer_sight(FRONT, 0), "Reach the cabinet front from the ground")
	turn_bolt(3600)
	check(line.progress(FRONT, 0) == 0, "A wrench cannot loosen the front panel screws")
	select_key(KEY_0)
	check(await metal_part(FRONT), "Shred the front panel and smelt its metal")
	if failures:
		return
	check(not line.blocker(A) and not line.blocker(B) and not line.blocker(C)
		and washer_sight(A, 1), "All three boards are accessible independently")
	turn_bolt(0.25)
	var partial := line.progress(A, 1)
	check(partial > 0 and partial < 1 and await release_part(B) and saves.save(),
		"Leave the upper board partly unscrewed and the middle board loose")
	if failures:
		return
	var bad := read_file(slot)
	bad.line.bolts.erase(FRONT)
	bad.refined.metal = 0
	check(not saves.validate(bad), "Reject a released middle board behind an intact front")
	await restore()
	check(is_equal_approx(line.progress(A, 1), partial) and not line.detached(A) and line.dropped.has(B)
		and line.progress(C, 1) == 0 and state.refined.circuits == 0 and line.blocker(SHELL),
		"Reload partial, loose and untouched boards without transferring work or payment")
	for id: String in [B, C, A]:
		if failures:
			return
		if id != B:
			check(line.blocker(SHELL) and await release_part(id), "Release " + id + " before its support")
			if failures:
				return
		check(await bench_part(id, id == B), "Recover exactly two Circuits from " + id)
	if failures:
		return
	check(not line.blocker(SHELL) and line.blocker(CAB + "base") and await metal_part(SHELL)
		and await metal_part(CAB + "base"), "The empty cabinet comes off its base before the base releases")
	check(state.refined.metal == 8 and state.refined.circuits == 6 and line.dropped.is_empty(),
		"All cabinet parts yield eight Metal and six Circuits")

func dumpster() -> void:
	var left := BIN + "lid_l"
	var right := BIN + "lid_r"
	check(not line.blocker(left) and not line.blocker(right) and line.blocker(BIN + "front")
		and line.blocker(BIN + "rear") and line.blocker(BIN + "base") and washer_sight(left, 0),
		"Both lids are free to unbolt while the walls and base support them")
	select_key(KEY_4)
	turn_bolt(3600)
	check(line.progress(left, 0) == 0, "The screwdriver cannot release lid bolts")
	select_key(KEY_0)
	check(await metal_part(left) and not line.blocker(BIN + "left") and line.blocker(BIN + "right")
		and line.blocker(BIN + "front") and line.blocker(BIN + "rear"),
		"The remaining lid keeps the other three panels attached")
	for key: String in ["left", "lid_r", "rear", "front", "right"]:
		if failures:
			return
		check(line.blocker(BIN + "base") and await metal_part(BIN + key),
			"Process the dumpster " + key + " with the base still attached")
	if not failures:
		check(await metal_part(BIN + "base") and state.refined.metal == 23 and state.refined.circuits == 6,
			"The last wall releases the base for fifteen Metal in total and no electronics")

func empty_sites() -> void:
	check(saves.save() and saves.validate(read_file(slot)), "Save all fourteen fully processed objects")
	await restore()
	var cleared := 0
	for id: String in line.catalog:
		if (id.get_base_dir() + "/") not in OBJECTS:
			continue
		if not line.detached(id) or parts[id].is_visible_in_tree() or parts[id].collision_layer != 0:
			check(false, "Unexpected residual part at " + id)
			return
		cleared += 1
	check(cleared == ALL_LOADS and state.refined.metal == 126 + SHUTTER_METAL and state.refined.circuits == 18
		and line.detached("shack_door") and line.detached("shed_door") and line.detached("workshop_door")
		and line.held.is_empty()
		and line.dropped.is_empty() and not line.bench_id and not line.detached(BOARD)
		and state.purchased.is_empty(), "Reload fourteen clear sites with the washer untouched and no upgrades")

# A second route follows recipe order and leaves every pallet at its source.
# Existing loose loads must not trap the player or obscure the final supports.
func stockpile() -> void:
	slot = folder + "/stockpile.json"
	await restore()
	await open_halls()
	if failures:
		return
	var partial := {}
	for id: String in [FAN + "grille", LOCKER + "door", RACK + "top", DESK + "drawer", BOX + "lid",
			COMPRESSOR + "guard", GENERATOR + "panel", PUMP + "cover", MOTOR_UNIT + "shroud"]:
		if not washer_sight(id, 1):
			check(false, "Reach the second fastener on " + id)
			return
		turn_bolt(0.25)
		partial[id] = line.progress(id, 1)
	check(saves.save() and partial.values().min() > 0 and partial.values().max() < 1,
		"Save partial starter-tool work on the fan, furniture and four industrial machines")
	await restore()
	for id: String in partial:
		check(is_equal_approx(line.progress(id, 1), partial[id]) and line.progress(id, 0) == 0
			and not line.detached(id) and parts[id].is_visible_in_tree(), "Reload the correct fastener on " + id)
	if failures:
		return
	for id: String in line.catalog:
		if (id.get_base_dir() + "/") not in OBJECTS:
			continue
		if not await release_part(id):
			check(false, "Release " + id + " with loose loads around the base")
			return
		for i in 36:
			await physics_frame
	check(line.dropped.size() == ALL_LOADS and state.refined.metal == SHUTTER_METAL and state.refined.circuits == 0
		and saves.save(), "Leave all modular loads on the ground with only the three shutters paid")
	await restore()
	for id: String in line.dropped:
		if not washer_sight(id):
			check(false, "Reach loose " + id + " after restoring the fourteen piles")
			return
	check(line.dropped.size() == ALL_LOADS, "All 69 pallets remain accessible after a restart")
	check(await bench_part(C) and line.dropped.has(A) and line.dropped.has(B) and line.dropped.size() == ALL_LOADS - 1
		and state.refined.circuits == 2, "Process one board from the pile and leave the other two untouched")
	if not failures:
		check(await bench_part(GENERATOR + "board_a") and line.dropped.has(GENERATOR + "board_b")
			and line.dropped.size() == ALL_LOADS - 2 and state.refined.circuits == 4 and saves.save(),
			"Process just one generator board from the stockpile")
		await restore()
		check(not line.pick_up(GENERATOR + "board_a") and state.refined.circuits == 4
			and await bench_part(GENERATOR + "board_b") and state.refined.circuits == 6
			and line.dropped.size() == ALL_LOADS - 3 and state.refined.metal == SHUTTER_METAL,
			"Recover only the remaining generator board after reload and leave its metal untouched")

func street_jobs() -> void:
	slot = folder + "/street.json"
	await restore()
	for prefix: String in STREET:
		check(recipe_totals(prefix) == STREET[prefix], "Street recipe, fasteners and rewards for " + prefix)
	if failures:
		return
	await strip_object(UTILITY, {"cable": [], "pole_r": ["cable"], "pole_l": ["cable"]})
	if not failures:
		await strip_object(LIGHT_A, {"lamp": [], "cover": [], "board": ["cover"], "post": ["board", "lamp"]})
	if not failures:
		await strip_object(LIGHT_B, {"cover": [], "board": ["cover"], "lamp": [], "post": ["board", "lamp"]})
	for sign_id: String in [PARKING, EXIT_SIGN]:
		if failures:
			return
		await strip_object(sign_id, {"face": [], "post": ["face"]})
	if not failures:
		await strip_object(SERVICE, {
			"panel_l": [], "latch": [], "gate": ["latch"], "post_l": ["panel_l", "gate"],
			"panel_r": [], "post_r": ["panel_r", "gate"]})
	if failures:
		return
	check(saves.save(), "Save processed street loads")
	await restore()
	var cleared := 0
	for id: String in line.catalog:
		if (id.get_base_dir() + "/") not in STREET:
			continue
		if not line.detached(id) or parts[id].is_visible_in_tree() or parts[id].collision_layer != 0:
			check(false, "Unexpected street remnant at " + id)
			return
		cleared += 1
	check(cleared == 21 and state.refined.metal == 48 and state.refined.circuits == 4
		and state.purchased.is_empty() and not line.held and line.dropped.is_empty()
		and not line.pick_up(LIGHT_A + "board") and not line.pick_up(LIGHT_B + "board"),
		"Reload six clear street jobs with 48 Metal, four Circuits and no duplicate boards")
	check(not state.block_exited and game.sites.is_block_closed() and not block.parts.GateLock.removed
		and not block.parts.Gate.locked_reason(2).is_empty() and not block.parts.Fence00.locked_reason(2).is_empty(),
		"Removing the service gate and road signs leaves the exit lock and boundary fence intact")

func lamp_lit(prefix: String) -> bool:
	return parts[prefix + "lamp"].shell.get_node("Lens").material_override.emission_enabled

# Undo one complete clamp, leave the sign post standing and return later.
func street_stockpile() -> void:
	slot = folder + "/street_loose.json"
	await restore()
	var left: Array[int] = []
	var right: Array[int] = []
	for i in parts[CABLE].bolts.size():
		if parts[CABLE].bolts[i].position.x < 0:
			left.append(i)
		else:
			right.append(i)
	check(left.size() == 2 and right.size() == 2, "Two fasteners at each end of the cable")
	if failures:
		return
	for index in left:
		if not washer_sight(CABLE, index):
			check(false, "Reach the first cable clamp")
			return
		turn_bolt(5)
	check(not line.detached(CABLE) and line.dropped.is_empty() and await release_part(PARKING + "face")
		and saves.save(), "Save one disconnected clamp and a loose parking sign")
	if failures:
		return
	check(await release_part(LIGHT_A + "cover") and lamp_lit(LIGHT_A), "Open the cover with the lamp on")
	for i in 36:
		await physics_frame
	check(await release_part(LIGHT_A + "board") and not lamp_lit(LIGHT_A)
		and lamp_lit(LIGHT_B) and saves.save(), "Only the disconnected streetlight goes dark")
	if failures:
		return
	var bad := read_file(slot)
	bad.line.bolts[UTILITY + "pole_l"] = [1, 1]
	bad.refined.metal += 4
	check(not saves.validate(bad), "Reject a missing pole while the cable remains mounted")
	await restore()
	check(not lamp_lit(LIGHT_A) and lamp_lit(LIGHT_B), "Restore independent lamp power from installed boards")
	check(parts[CABLE].is_visible_in_tree() and line.blocker(UTILITY + "pole_l") and line.blocker(UTILITY + "pole_r")
		and line.dropped.has(PARKING + "face") and parts[PARKING + "post"].is_visible_in_tree()
		and line.blocker(PARKING + "post").is_empty() and line.blocker(EXIT_SIGN + "post"),
		"Both utility poles still support the cable and only the bare sign post is free")
	for i in parts[CABLE].bolts.size():
		if line.progress(CABLE, i) != (1.0 if i in left else 0.0) or parts[CABLE].bolts[i].visible != (i in right):
			check(false, "Incorrect cable fastener after reload at " + str(i))
			return
	for index in right:
		if not washer_sight(CABLE, index):
			check(false, "Reach the remaining cable clamp")
			return
		turn_bolt(5)
	check(line.detached(CABLE) and line.dropped.has(CABLE) and line.dropped.size() == 4
		and not line.blocker(UTILITY + "pole_l") and not line.blocker(UTILITY + "pole_r"),
		"Release one cable load and free both poles at the second clamp")
	if failures:
		return
	for id: String in line.catalog:
		if (id.get_base_dir() + "/") not in STREET or line.detached(id):
			continue
		if not await release_part(id):
			check(false, "Release " + id + " with loose street loads nearby")
			return
		for i in 36:
			await physics_frame
	check(line.dropped.size() == 21 and saves.save(), "Leave all 21 street loads on the ground")
	await restore()
	for id: String in line.dropped:
		if not parts[id].is_visible_in_tree() or not washer_sight(id):
			check(false, "Reach loose street load " + id + " after restoring")
			return
	check(line.dropped.size() == 21 and state.refined.metal == 0 and state.refined.circuits == 0
		and not state.pending() and not line.shreds and not line.output and not line.pending and not line.held
		and state.purchased.is_empty(), "Restore 21 reachable loads without paying out on release")

# No repositioning for this route. Use the actual controller, reticle and pickup.
func street_passage() -> void:
	slot = folder + "/street_walk.json"
	await restore()
	var center: Vector3 = parts[SERVICE + "gate"].data.origin
	var front := Vector2(center.x, center.z + 2.9)
	var lane := Vector2(-2, front.y)
	check(await walk_to(lane) and await walk_to(front), "Walk from the factory to the scrap entrance")
	if failures:
		return
	player.rotation.y = 0
	for i in 56:
		await physics_frame
		player.step(Vector3.FORWARD, player.walk_speed, STEP)
	check(player.position.z > center.z and await walk_to(Vector2(center.x, center.z + 1.95)),
		"Closed service gate stops the player")
	for key: String in ["latch", "gate"]:
		var part: ScrapComponent = parts[SERVICE + key]
		for bolt in part.bolts:
			look(bolt.global_position)
			turn_bolt(5)
		check(line.detached(part.id), "Reach both bolts from the lane on " + key)
		if failures:
			return
	check(await walk_to(Vector2(center.x, center.z - 1.8)) and await walk_to(front)
		and not state.block_exited and game.sites.is_block_closed(), "Walk both ways through the new opening")
	check(await walk_to(lane) and await walk_to(Vector2(2.65, -71.5)) and await walk_to(Vector2(6.6, -71.5))
		and await walk_to(Vector2(2.65, -71.5)), "Walk under the intact cable beside Storage")
	if failures:
		return
	var cable: ScrapComponent = parts[CABLE]
	for i in cable.bolts.size():
		var point := cable.bolts[i].global_position
		if i % 2 == 0 and not await walk_to(Vector2(2.65, point.z)):
			check(false, "Walk to clamp " + str(i))
			return
		look(point)
		turn_bolt(5)
	for i in 40:
		await physics_frame
	look(cable.global_position)
	press_e()
	check(line.held == CABLE, "Lift the coil beside the last clamp")
	if failures:
		return
	var mill := game.get_node("Crawler/Shredder") as Station
	var feed := machine_approach(mill)
	check(await walk_to(Vector2(0, -77)) and await walk_to(Vector2(-2, -90))
		and await walk_to(Vector2(feed.x, feed.z)), "Haul cable to the exterior feed")
	look(machine_target(mill))
	press_e()
	check(line.shredding == CABLE and not line.held, "Feed the coil to the Shredder")

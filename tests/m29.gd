extends "res://tests/m20.gd"

# M19.7. Bay 04 uses the same camera, settlement and factory checks as its
# older bolt-on layout, and now the steel can leave one local bay at a time.
const SILL := GARAGE + "_rail_x_0_0_2"
const LINTEL := GARAGE + "_rail_x_0_1_2"
const SHARED := GARAGE + "_rail_z_1_1_0"
const CORNER := GARAGE + "_post_0_2"
const LEFT_PANEL := GARAGE + "_wall_left_1"
const FIRST_ROOF := GARAGE + "_roof_0"
const SECOND_ROOF := GARAGE + "_roof_1"
var rails: Array[String] = []

func run() -> void:
	await restore()
	var previous := saves._snapshot().duplicate(true)
	previous.line.wide_cells = false
	write_slot(previous)
	await restore()
	steel_manifest()
	masked_plan()
	if not failures:
		await approach_garage()
		check(await walk_to(ENTRY) and await walk_to(REAR_EAST) and await walk_to(ENTRY)
			and await walk_to(FRONT) and await walk_to(REAR_WEST),
			"Walk over the entrance sill and interior ground beams into all four cells")
	if not failures:
		await unlock_steel()
	if not failures:
		await resume_cut()
	if not failures:
		await strip_frame()
	finish()

func steel_manifest() -> void:
	var ground := 0
	var unique := {}
	var metal := 0
	for id: String in line.catalog:
		var part: Dictionary = line.catalog[id]
		if part.get("object_id") != GARAGE:
			continue
		metal += part.metal
		match part.kind:
			"wall": walls.append(id)
			"roof": roofs.append(id)
			"beam": posts.append(id)
			"rail":
				rails.append(id)
				ground += int(part.ground)
				if not part.approach.is_equal_approx(Vector3.UP if part.ground else Vector3.DOWN):
					check(false, "Cut from the exposed face of " + id)
					return
			_: continue
		if part.kind in ["rail", "beam"]:
			if (part.connections != ["steel", "steel"] or part.metal != 2 or part.electronics
					or parts[id].bolts.size() != 2 or not parts[id].is_visible_in_tree()):
				check(false, "Two steel cuts and one 2 Metal load for " + id)
				return
			unique[part.center] = true
	var jobs := preload("res://scripts/ui/block_map.gd").building_counts(line)
	check(line.steel_frame and unique.size() == 33 and posts.size() == 9 and ground == 12
		and rails.size() == 24 and walls.size() == 8 and roofs.size() == 2 and metal == 105
		and jobs[GARAGE].remaining.size() == 46, "Bay 04 adds twelve beams at each level with no duplicate steel")
	if failures:
		return
	var supports: Array = line.catalog[PILLAR].requires
	var incident := 0
	for id: String in rails:
		incident += supports.count(id)
	var shared: Array = line.catalog[SHARED].requires
	check(incident == 8 and shared.size() == 3 and DIVIDER in shared and FIRST_ROOF in shared
		and SECOND_ROOF in shared and line.catalog[GARAGE + "_rail_z_1_0_0"].requires == [DIVIDER],
		"Eight beams share the center post and only the upper divider beam carries both roofs")

func masked_plan() -> void:
	var plan := BuildingBlueprint.new()
	plan.width = 2
	plan.depth = 2
	plan.steel_frame = true
	plan.omitted = [Vector2i.ONE]
	var model := {}
	var origin := Vector3(0, 0, -75)
	plan.mount(model, "a", origin, 0)
	plan.mount(model, "b", origin, PI / 2)
	var beams := 0
	var columns := 0
	for id: String in model:
		var part: Dictionary = model[id]
		if part.object_id != "a" or part.kind not in ["rail", "beam"]:
			continue
		beams += int(part.kind == "rail")
		columns += int(part.kind == "beam")
		var copy: Dictionary = model["b_" + part.key]
		if (not copy.center.is_equal_approx(origin + (part.center - origin).rotated(Vector3.UP, PI / 2))
				or not copy.basis.is_equal_approx(Basis(Vector3.UP, PI / 2) * part.basis)
				or not copy.release.is_equal_approx(origin + (part.release - origin).rotated(Vector3.UP, PI / 2))
				or copy.points != part.points):
			check(false, "Rotate member, cut marks and drop together on " + id)
			return
	check(beams == 20 and columns == 8 and not model.has("a_post_2_2")
		and not model.has("a_rail_x_1_1_2") and not model.has("a_rail_z_2_0_1")
		and model.b_post_1_1.requires.has("b_rail_z_1_1_0"),
		"An L-shaped plan keeps only the occupied edges and rotates the local support graph")

func unlock_steel() -> void:
	check(not line.blocker(SILL) and line.blocker(SILL, 0).to_lower().contains("plasma")
		and resisted(SILL, KEY_0) and game.hud._line_hint().contains("Workbench"),
		"An exposed beam directs the player to the Workbench before the plasma upgrade")
	var bad := saves._snapshot().duplicate(true)
	bad.line.bolts[SILL] = [0.2, 0]
	check(not saves.validate(bad), "Reject a steel cut without the powered upgrade")
	var old := saves._snapshot().duplicate(true)
	old.line.erase("steel_frame")
	var parked := old.duplicate(true)
	parked.line.bolts["washer_01/console"] = [1, 1]
	parked.line.dropped["washer_01/console"] = [28.48, 0.14, -61.5]
	write_slot(parked)
	await restore()
	check(not line.steel_frame and line.dropped.has("washer_01/console"),
		"Keep the original garage when the exterior steel skin would overlap a loose pallet")
	var started := old.duplicate(true)
	started.line.bolts[LEFT_PANEL] = [0.25, 0, 0, 0]
	write_slot(started)
	await restore()
	check(not line.steel_frame and not parts.has(SILL) and line.progress(LEFT_PANEL, 0) == 0.25
		and saves.save() and read_file(slot).line.steel_frame == false,
		"Keep a pre-steel garage with unfinished work on its original layout")
	# Resume the seven-delivery route from m12 just before buying the cutter.
	slot = folder + "/funded.json"
	old.block.removed = ["Heap01", "Heap02", "Heap03", "Heap04", "Battery01", "Battery02", "Battery03"]
	old.purchased = ["wrench"]
	old.refined = {"metal": 46, "circuits": 12}
	write_slot(old)
	await restore()
	check(line.steel_frame and parts.has(SILL) and install("powered") and state.refined.metal == 1
		and state.refined.circuits == 2, "Upgrade an untouched garage and buy plasma with the gate cutter")
	if failures:
		return
	check(resisted(SILL, KEY_1) and resisted(SILL, KEY_3) and resisted(LINTEL, KEY_5),
		"Neither wrench nor weld cutter cuts steel, and a mounted roof blocks plasma")

func resume_cut() -> void:
	select_key(KEY_5)
	check(tool.mode == "plasma" and washer_sight(SILL, 0) and game.hud._line_hint().contains("Plasma"),
		"Target the first end of the sill with key 5 and see the plasma hint")
	turn_bolt(5)
	check(washer_sight(SILL, 1), "Target the opposite cut mark")
	turn_bolt(0.25)
	var amount := line.progress(SILL, 1)
	check(line.progress(SILL, 0) == 1 and amount > 0 and amount < 1 and line.dropped.is_empty()
		and saves.save(), "Save partway through the second cut without releasing steel early")
	if failures:
		return
	await restore()
	check(not parts[SILL].bolts[0].visible and parts[SILL].bolts[1].visible
		and is_equal_approx(line.progress(SILL, 1), amount) and state.refined.metal == 1,
		"Reload only the remaining plasma mark and retain its exact work")
	select_key(KEY_0)
	check(await deliver_member(SILL) and state.refined.metal == 3 and saves.save(),
		"Auto finishes the sill, then the Shredder and Smelter pay once")
	var bad := read_file(slot)
	bad.line.steel_frame = false
	check(not saves.validate(bad), "A legacy garage cannot claim the steel payout")
	bad = read_file(slot)
	bad.line.bolts[SHARED] = [0.5, 0]
	check(not saves.validate(bad), "Reject a cut beneath the divider and roofs")

func deliver_member(id: String) -> bool:
	var before: int = state.refined.metal
	if not await release_load(id) or not washer_sight(id) or state.refined.metal != before:
		return false
	press_e()
	return process_load(id, line.catalog[id].metal) and not line.pick_up(id)

func strip_frame() -> void:
	for id: String in [LEFT_PANEL, FIRST_ROOF, LINTEL, GARAGE + "_rail_z_0_0_1"]:
		if not await deliver_member(id):
			check(false, "Strip the entrance corner at " + id)
			return
	var last := GARAGE + "_rail_z_0_1_1"
	check(line.blocker(CORNER) and resisted(CORNER, KEY_5) and await deliver_member(last)
		and not line.blocker(CORNER) and await deliver_member(CORNER)
		and not line.detached(SECOND_ROOF) and line.blocker(PILLAR),
		"Only after the final incident beam leaves can one corner come down beside an intact bay")
	if failures:
		return
	for id: String in FITTINGS + walls + roofs + rails + posts:
		if line.detached(id):
			continue
		if not await deliver_member(id):
			check(false, "Reach both the mounted part and its loose load on " + id)
			return
		if id == DIVIDER:
			check(line.blocker(SHARED) and not line.blocker(GARAGE + "_rail_z_1_0_0"),
				"With the divider gone, the second roof alone retains the shared top beam")
	check(state.refined.metal == 106 and state.refined.circuits == 2 and line.dropped.is_empty()
		and not line.held and saves.save(), "Process all 46 garage loads for 105 additional Metal")
	await restore()
	for id: String in FITTINGS + walls + roofs + rails + posts:
		if not line.detached(id) or parts[id].is_visible_in_tree() or parts[id].collision_layer or line.pick_up(id):
			check(false, "No leftover object or extra load for " + id)
			return
	check(line.steel_frame and state.refined.metal == 106 and not state.pending(),
		"Reload a fully stripped frame without residual collision or duplicate credit")

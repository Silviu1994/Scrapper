extends "res://tests/hall_fixture.gd"

const STORAGE := preload("res://data/objects/storage.tres")
const ORIGIN := Vector3(16, 0, -78)
const RACK := "shelving_01/middle"

func run() -> void:
	await restore()
	manifest()
	if not failures:
		rotated_storage()
		await resume_storage()
	finish()

func manifest() -> void:
	var hall := check_hall("shed", STORAGE, ORIGIN, Vector3(8.4, 2.65, 6), 3.4)
	check(line.catalog.shed_pump.title == "Cooling unit" and line.catalog.shed_pump.machine_model == "cooler"
		and hall.furniture.shelving_01.is_equal_approx(Vector3(18.12, 0, -77.4))
		and line.catalog[RACK].basis.is_equal_approx(Basis(Vector3.UP, deg_to_rad(189)))
		and not parts[RACK].is_visible_in_tree(), "Retain the cooling unit and separately mounted shelving")

func rotated_storage() -> void:
	var model := ScrapLine.new()
	model.state = state
	STORAGE.mount(model.catalog, "a", ORIGIN, PI / 2)
	STORAGE.mount(model.catalog, "b", ORIGIN + Vector3.RIGHT * 10, 0)
	check(model.catalog.size() == 26 and model.catalog.a_door.center.is_equal_approx(ORIGIN + Vector3(2.85, 1.325, 0))
		and model.catalog.a_side_l.release.is_equal_approx(ORIGIN + Vector3(0, 0, 5.45))
		and model.catalog.b_rear.center.is_equal_approx(ORIGIN + Vector3(10, 1.325, -2.85)),
		"Rotated copies have independent centers and outward drop zones")
	for id: String in ["a_front_l", "a_side_l", "a_roof_l"]:
		for i in model.catalog[id].bolts:
			model.turn(id, i, 5, ORIGIN)
		if id == "a_side_l":
			check(model.blocker("a_post_l") != "", "The remaining roof still needs the front beam")
	check(not model.blocker("a_post_l") and model.blocker("a_back_l") != ""
		and model.blocker("a_post_r") != "" and model.blocker("b_post_l") != "",
		"Removing the roof frees only the supported corner of the correct building")

func resume_storage() -> void:
	var old := saves._snapshot().duplicate(true)
	old.version = 7
	old.line.erase("storage_layout")
	old.line.bolts.shed_front_l = [1, 0.375]
	old.line.bolts.shed_front_r = [0.625, 0]
	old.line.bolts.shed_door = [0.25, 1]
	old.line.bolts.shed_side_l = [1, 1]
	old.line.shredding = "shed_side_l"
	old.line.shred_fraction = 0.375
	old.line.bolts.shed_side_r = [1, 1]
	old.line.dropped.shed_side_r = [0, 0.14, -75]
	old.line.bolts.shed_rear = [1, 1]
	old.refined.metal = 3
	var malformed := old.duplicate(true)
	malformed.line.bolts.shed_front_l = [1, 0.375, 0.375, 1]
	write_slot(malformed)
	check(not saves.load_progress() and line.bolts.is_empty() and not line.shredding and state.refined.metal == 0,
		"Reject a mixed two- and four-joint legacy record before applying any progress")
	write_slot(old)
	# Check the exact fraction synchronously. The fixture's scene restore then
	# waits for physics frames, during which GameState advances the machine.
	check(saves.load_progress() and line.shredding == "shed_side_l" and line.shred_fraction == 0.375,
		"Restore the original fraction before the first machine tick")
	await restore()
	var wall: ScrapComponent = parts.shed_front_l
	var hall: Dictionary = MAP.building_counts(line).shed
	check(hall.shutter_closed and hall.remaining.size() == 10 and parts[RACK].is_visible_in_tree()
		and line.progress("shed_door", 0) == 0.25 and not parts.shed_door.bolts[1].visible,
		"Open walls expose shelves while the partly unbolted shutter remains closed")
	check(line.bolts.get(wall.id) == [1.0, 0.375, 0.375, 1.0]
		and line.bolts.get("shed_front_r") == [0.625, 0.0, 0.0, 0.625]
		and not wall.bolts[0].visible and wall.bolts[1].visible and wall.bolts[2].visible and not wall.bolts[3].visible,
		"Map each legacy wall joint to both screws on its own side")
	check(line.shredding == "shed_side_l" and line.shred_fraction > 0.375 and not parts.shed_side_l.visible
		and parts.shed_side_l.bundle.get_parent() == game.town.inlet,
		"Resume the saved shredder batch with its bundle in the hopper")
	check(line.dropped.has("shed_side_r") and parts.shed_side_r.packed and parts.shed_side_r.visible,
		"Restore a loose wall as a visible pickup")
	check(state.refined.metal == 3 and not parts.shed_rear.visible and not line.pick_up("shed_rear"),
		"Keep a paid wall out of the yard")
	if failures:
		return
	line.advance(20)
	check(line.output == 3 and use_machine("Shredder") and line.shreds == 3 and use_machine("Smelter"),
		"Transfer only the saved shredder batch")
	line.advance(30)
	select_key(KEY_1)
	check(state.refined.metal == 6 and sight(wall.id, 1), "Smelt the saved batch and aim at the top right screw")
	if failures:
		return
	turn_bolt(3600)
	check(line.progress(wall.id, 1) == 0.375, "The wrench cannot advance a converted screw")
	select_key(KEY_4)
	turn_bolt(4)
	check(line.bolts[wall.id] == [1.0, 1.0, 0.375, 1.0] and not wall.packed and saves.save(),
		"Only the targeted screw comes out and the last corner holds the wall")
	if failures:
		return
	var saved := read_file(slot)
	check(saved.line.has("storage_layout") and saves.validate(saved), "Mark the new layout on disk")
	var bad := saved.duplicate(true)
	bad.line.bolts.shed_front_l = [1, 0]
	check(not saves.validate(bad), "Reject a two-joint wall in a converted save")
	bad = saved.duplicate(true)
	bad.line.dropped.shed_rear = [1, 0.14, -75]
	check(not saves.validate(bad), "Reject a second pickup for an already paid wall")
	await restore()
	check(line.bolts.get("shed_front_l") == [1.0, 1.0, 0.375, 1.0] and not parts.shed_front_l.bolts[1].visible
		and parts.shed_front_l.bolts[2].visible and sight("shed_front_l", 2),
		"Reload four independent corners without converting a second time")
	if failures:
		return
	select_key(KEY_4)
	turn_bolt(4)
	for i in 45:
		await physics_frame
	check(line.dropped.has("shed_front_l") and parts.shed_front_l.packed and state.refined.metal == 6
		and MAP.building_counts(line).shed.remaining.size() == 9 and sight("shed_front_l"),
		"Final screw releases a physical load with no immediate Metal")
	if failures:
		return
	press_e()
	check(process_load("shed_front_l", 3) and state.refined.metal == 9 and line.dropped.has("shed_side_r"),
		"Deliver and smelt the resumed wall once while the other loose wall stays in the yard")

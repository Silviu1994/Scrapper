extends "res://tests/hall_fixture.gd"

const WORKSHOP := preload("res://data/objects/workshop.tres")
const DESK := "desk_01/drawer"
const REAR := "workshop_rear"
const CARGO := "workshop_front_l"

func run() -> void:
	await restore()
	var hall := check_hall("workshop", WORKSHOP, Vector3(-15, 0, -61), Vector3(11.2, 3.35, 8.8), 4.2)
	check(line.catalog.workshop_pump.title == "Shop compressor"
		and line.catalog.workshop_pump.machine_model == "compressor"
		and hall.furniture.desk_01.is_equal_approx(Vector3(-18.2, 0, -60.1))
		and line.catalog[DESK].basis.is_equal_approx(Basis(Vector3.UP, deg_to_rad(154)))
		and not parts[DESK].is_visible_in_tree(), "Retain the shop compressor and the enclosed office desk")
	if not failures:
		check_roofs()
		check(sight(REAR, 0) and sight(REAR, 1) and sight(REAR, 2) and sight(REAR, 3),
			"Reach all four rear screws from ground level with the entire Workshop intact")
		await load_workshop()
	if not failures:
		await finish_rear()
	finish()

func check_roofs() -> void:
	var catalog := {}
	WORKSHOP.mount(catalog, "annex", Vector3.ZERO, PI / 2)
	check(catalog.size() == 13 and catalog.annex_roof_l.clerestory and catalog.annex_roof_r.clerestory
		and catalog.annex_pump.machine_model == "compressor" and catalog.annex_roof_l.bay == "02"
		and catalog.annex_door.center.is_equal_approx(Vector3(4.25, 1.675, 0))
		and is_equal_approx(parts.workshop_roof_l.roof_trim_height, 1.01)
		and is_equal_approx(parts.workshop_roof_r.roof_trim_height, 1.01),
		"Both raised roof sections travel with their own loads and follow a rotated blueprint")
	var plan: BuildingBlueprint = WORKSHOP.duplicate(true)
	plan.hall.stack_heights = Vector2(1, 0)
	check(not plan.expand(), "Reject stacks occupying a raised roof section")

func load_workshop() -> void:
	# Pre-conversion version 7 could contain two-bolt walls in both halls.
	# The paid front, side and roof are worth 11. The carried front is unpaid.
	var old := saves._snapshot().duplicate(true)
	old.version = 7
	old.line.erase("workshop_layout")
	old.line.erase("storage_layout")
	old.line.bolts.shed_rear = [0.25, 0.375]
	old.line.bolts.workshop_front_l = [1, 1]
	old.line.held = CARGO
	old.line.bolts.workshop_front_r = [1, 1]
	old.line.bolts.workshop_side_l = [1, 1]
	old.line.bolts.workshop_side_r = [0.125, 0.75]
	old.line.bolts.workshop_rear = [0.5, 1]
	old.line.bolts.workshop_roof_l = [1, 1]
	old.line.bolts.workshop_door = [0.25, 1]
	old.refined.metal = 11
	var bad := old.duplicate(true)
	bad.line.bolts.workshop_rear = [0.5, 1, 1]
	write_slot(bad)
	check(not saves.load_progress() and not line.held and line.bolts.is_empty() and not state.refined.metal,
		"Reject malformed Workshop work before either hall changes")
	# A player who saved after the Storage conversion may have unique corner
	# progress in that hall already. Only Workshop needs migrating in this case.
	var interim := old.duplicate(true)
	interim.line.storage_layout = true
	interim.line.bolts.shed_rear = [0.25, 0.375, 0.5, 1]
	write_slot(interim)
	check(saves.load_progress() and line.bolts.get("shed_rear") == [0.25, 0.375, 0.5, 1.0]
		and line.bolts.get(REAR) == [0.5, 1.0, 1.0, 0.5], "Keep existing Storage corners when converting Workshop")
	write_slot(old)
	await restore()
	var hall: Dictionary = MAP.building_counts(line).workshop
	check(hall.remaining.size() == 9 and hall.shutter_closed and hall.furniture.has("desk_01")
		and parts[DESK].is_visible_in_tree() and line.progress("workshop_door", 0) == 0.25
		and not parts.workshop_door.bolts[1].visible, "Wall openings reveal the desk while the shutter stays closed")
	check(line.bolts.get("shed_rear") == [0.25, 0.375, 0.375, 0.25]
		and line.bolts.get("workshop_side_r") == [0.125, 0.75, 0.75, 0.125]
		and line.bolts.get(REAR) == [0.5, 1.0, 1.0, 0.5]
		and not parts[REAR].bolts[1].visible and not parts[REAR].bolts[2].visible,
		"Convert both halls together and hide only the completed rear screws")
	check(line.held == CARGO and parts[CARGO].bundle.get_parent() == game.town.hand
		and not parts[CARGO].visible and not parts.workshop_front_r.visible and state.refined.metal == 11,
		"Restore the unpaid panel in hand and keep the paid panels out of the yard")
	if failures:
		return
	check(process_load(CARGO, 3) and state.refined.metal == 14 and not line.pick_up("workshop_front_r"),
		"Process the carried panel once without reviving the other front panel")
	check(not line.blocker("workshop_post_l") and line.blocker("workshop_back_l") != ""
		and line.blocker("workshop_post_r") != "", "The remaining rear panel still supports the left rear beam")

func finish_rear() -> void:
	select_key(KEY_1)
	check(sight(REAR, 3), "Aim at the remaining lower rear screw")
	if failures:
		return
	turn_bolt(3600)
	check(line.progress(REAR, 3) == 0.5, "A wrench cannot finish an old bolt converted to a screw")
	select_key(KEY_4)
	turn_bolt(4)
	check(line.bolts[REAR] == [0.5, 1.0, 1.0, 1.0] and not parts[REAR].packed and saves.save(),
		"Save with the upper left screw alone supporting the 10.6 m rear wall")
	if failures:
		return
	var saved := read_file(slot)
	check(saved.line.has("workshop_layout") and saved.line.has("storage_layout") and saves.validate(saved),
		"Both hall layouts are recorded after a combined migration")
	var bad := saved.duplicate(true)
	bad.line.bolts.workshop_rear = [0.5, 1]
	check(not saves.validate(bad), "Reject a two-bolt Workshop wall in a converted save")
	bad = saved.duplicate(true)
	bad.line.held = CARGO
	check(not saves.validate(bad), "Reject an already paid panel put back in the hand")
	await restore()
	select_key(KEY_4)
	check(line.bolts.get(REAR) == [0.5, 1.0, 1.0, 1.0] and parts[REAR].bolts[0].visible
		and not parts[REAR].bolts[3].visible and sight(REAR, 0)
		and is_equal_approx(parts[REAR].bolts[0].global_position.y, 3.11) and inside(player.global_position),
		"Return to the 3.11 m high screw from standing height inside the fence")
	if failures:
		return
	var head: Vector3 = parts[REAR].bolts[0].global_position
	turn_bolt(4)
	for i in 45:
		await physics_frame
	var load_position: Vector3 = parts[REAR].global_position
	check(line.dropped.has(REAR) and parts[REAR].packed and parts[REAR].is_visible_in_tree()
		and inside(load_position) and absf(load_position.x - head.x) < 3.5 and sight(REAR)
		and not line.blocker("workshop_back_l") and line.blocker("workshop_back_r") != ""
		and MAP.building_counts(line).workshop.remaining.size() == 8 and state.refined.metal == 14,
		"Release the correct beam and drop one reachable, unpaid pallet near the last screw")
	if failures:
		return
	press_e()
	check(process_load(REAR, 3) and saves.save(), "Deliver the Workshop rear panel to both machines")
	await restore()
	check(state.refined.metal == 17 and line.held.is_empty() and line.dropped.is_empty()
		and not parts[REAR].visible and not line.pick_up(REAR) and not line.pick_up(CARGO)
		and line.bolts.get("shed_rear") == [0.25, 0.375, 0.375, 0.25],
		"Reload both payments once with Storage progress untouched")

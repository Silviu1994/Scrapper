extends "res://tests/play_fixture.gd"

# The Recycler folded out of the workshop's side and the smelter behind it: folding both ways and
# every refusal, a 3 m sheet through the rollers at its real size, and one ingot to the rack.
const FeedClip := preload("res://scripts/factory/feed_clip.gd")
const KeyBar := preload("res://scripts/ui/key_bar.gd")
const WALL := "plot_000_wall_front_2"
const WASHER := "device_2"
const CHAIR := "device_9"
const INDOOR_AC := "plot_001_indoor_ac_rear_2_"
const GROUND := -1.07 # Of the yard, under the workshop's own origin.

var town: ScrapTown
var crawler: Node3D
var scrapper: Scrapper
var smelter: Smelter
var oven: Node3D # Its one slot.
var tank: ScrapTank
var said: Array[String] = []

func run() -> void:
	_check_rust_clip()
	var layout := PlotLayout.new()
	check(layout.place({"key": "frame", "cell": Vector2i(1, 5), "turn": 0, "size": Vector2i.ONE}),
		"Prepare a 6 m bay for a salvaged wall sheet")
	check(layout.place({"key": "frame", "cell": Vector2i(4, 5), "turn": 0, "size": Vector2i.ONE}),
		"Prepare a second bay for a wall-mounted air conditioner")
	if failures:
		finish()
		return
	layout.items[0].fittings["front:2:0"] = "panel"
	layout.items[1].fittings = {"lining": "wood", "rear:2:0": "panel", "indoor_ac:rear:2": "indoor_ac"}
	layout.floor_devices[WASHER] = {"key": "washer", "x": -200, "z": -760, "turn": 2}
	layout.floor_devices[CHAIR] = {"key": "chair", "x": -150, "z": -760, "turn": 2}
	var appliances := Devices.KEYS.filter(func(key: String) -> bool:
		return key not in Devices.FURNITURE and key not in Devices.VEHICLES)
	var other_appliances := appliances.filter(func(key: String) -> bool: return key != "washer")
	check(appliances.size() == 18 and Devices.HOME_BATTERIES.all(func(key: String) -> bool: return key in appliances),
		"The floor fixture includes all 18 appliances and all three home battery sizes")
	for i in other_appliances.size():
		var key: String = other_appliances[i]
		@warning_ignore("integer_division")
		var device := {"key": key, "x": -100 + i % 8 * 50, "z": -760 + i / 8 * 40, "turn": 2}
		var issue := layout.floor_problem(device)
		check(issue.is_empty(), "Place %s in the Recycler fixture: %s" % [key, issue])
		if issue.is_empty():
			layout.floor_devices[device_id(key)] = device
	var model := layout.catalog()
	check(model.has(WALL) and model.has(WASHER + "/base") and model.has(INDOOR_AC + "backplate")
		and layout.save(slot).is_empty(), "Save the walls and appliance fixtures")
	if failures:
		finish()
		return
	await restore()
	state.set_physics_process(false)
	town = game.town
	crawler = town.crawler
	scrapper = crawler.get_node("Recycler")
	smelter = crawler.get_node("Smelter")
	oven = smelter.slots[0]
	tank = crawler.get_node("ScrapTank")
	scrapper.held_up.connect(func(reason: String) -> void: said.append(reason))
	town.notice.connect(func(message: String) -> void: said.append(message))
	_release_sheet(model[WALL])
	await _closed()
	await _fold()
	await _refusals()
	await _feed()
	await _furnace()
	await _appliance_shell()
	for key: String in other_appliances:
		_floor_shell(key)
	await _indoor_ac()
	var chair: ScrapComponent = parts[CHAIR + "/chair_frame"]
	check(town.pick_up_device(chair) and not town.use_machine("Recycler") and line.held_device == CHAIR,
		"Carried furniture cannot enter the Recycler whole")
	finish()

func _unfasten(id: String) -> bool:
	if not parts.has(id):
		return false
	var part: ScrapComponent = parts[id]
	for index in part.bolts.size():
		if not town.turn(part, index, 10.0):
			return false
	return part.id in line.ready

func _take_off(id: String) -> bool:
	if line.detached(id) and id not in line.ready:
		return true
	for required: String in line.catalog[id].requires:
		if not _take_off(required):
			return false
	var part: ScrapComponent = parts[id]
	var pile := line.dropped.size()
	@warning_ignore("integer_division")
	var drop := Vector3(-28 + pile % 12 * 2, 0.3, -95 + pile / 12 * 2)
	return ((id in line.ready or part.bolts.is_empty() or _unfasten(id))
		and town.pick_up(part) and town.drop_at(drop))

func _appliance_shell() -> void:
	var base: ScrapComponent = parts[WASHER + "/base"]
	var left: ScrapComponent = parts[WASHER + "/left"]
	var right: ScrapComponent = parts[WASHER + "/right"]
	var board := WASHER + "/board"
	check(town.pick_up_device(base), "Lift the washer whole")
	await _stand(machine_approach(scrapper))
	look(machine_target(scrapper))
	check(game.hud.target == scrapper and game.hud.recycler_info().action == "Remove Motherboard first"
		and not _has_scrap_key(), "The aimed Recycler card names the attached component and withholds E Scrap")
	await _recycler_picture("shell_blocked")
	said.clear()
	press_e()
	check(tool.target == scrapper and line.held_device == WASHER and line.shredding.is_empty()
		and "Remove Motherboard first" in said, "The Recycler names the first intact component and leaves the washer in hand")
	town.drop_at(base.data.origin, Worktable.ID)
	check(_take_off(WASHER + "/top") and _unfasten(board) and town.pick_up_device(base),
		"Carry with a disconnected board still at its mount")
	look(machine_target(scrapper))
	said.clear()
	press_e()
	check(line.held_device == WASHER and board in line.ready and "Take Motherboard first" in said,
		"The board must be taken away before the shell is eligible")
	town.drop_at(base.data.origin, Worktable.ID)
	for key in ["board", "motor", "pump", "heating_element"]:
		check(_take_off(WASHER + "/" + key), "Remove the washer's " + key + " and its prerequisites")
	check(_unfasten(left.id) and town.pick_up_device(base), "Carry the washer with its drum, console and remaining casing")
	look(machine_target(scrapper))
	var members := [base.id, left.id, right.id, WASHER + "/console", WASHER + "/drum"]
	var wanted := _scrap_total(members)
	var shell := line.held_shell()
	check(shell.blocker.is_empty() and shell.members.size() == members.size() and shell.scrap == wanted
		and members.all(func(id: String) -> bool: return id in shell.members),
		"The steel drum, console and released side panel all count toward the shell")
	right.data.material = "glass"
	said.clear()
	press_e()
	check(line.waste_destination(right.id) == "Compactor" and line.held_device == WASHER and line.shredding.is_empty()
		and "Remove Right panel first" in said, "The Recycler refuses a shell with an attached waste load")
	right.data.erase("material")
	left.data.occupied = true
	check(line.held_shell().blocker == "Take the load off the top first" and not line.deposit_shell(),
		"A load on the shell blocks recycling")
	left.data.erase("occupied")
	line.scrap = line.workshop.storage - wanted + 1
	press_e()
	check(line.held_device == WASHER and line.shredding.is_empty() and not said.is_empty()
		and said[-1].contains("This load brings %d" % wanted),
		"The Recycler refuses the shell when its total will not fit")
	line.scrap = 0
	var top := WASHER + "/top"
	check(line.feed_dropped(top), "A removed panel can still start an individual feed")
	press_e()
	check(line.held_device == WASHER and line.shredding == top and not said.is_empty()
		and said[-1].begins_with("Recycler busy"),
		"An active feed keeps the shell in hand")
	line.advance(10.0)
	line.scrap = line.workshop.storage - wanted
	var card: Dictionary = game.hud.recycler_info()
	check(game.hud.target == scrapper and card.action == "[ E ]   Scrap Washing machine shell"
		and card.status == "+%d scrap" % wanted and _has_scrap_key(),
		"The aimed Recycler card offers E Scrap and the full yield of the eligible shell")
	await _recycler_picture("shell_ready")
	press_e()
	var visual := scrapper.inlet.get_node_or_null("FeedLoad") as Node3D
	check(line.held_device.is_empty() and not line.shredding.is_empty() and line.shredding_title() == "Washing machine shell"
		and visual != null and visual.get_child_count() == members.size() and uses_roller_cut(visual),
		"E feeds the assembled steel pieces through the same cutting rolls")
	check(line.scrap == line.workshop.storage - wanted and line.storage_blocker(top).contains("%d coming" % wanted),
		"The shell reserves all its scrap before crediting any of it")
	check(not line.pick_up(left.id) and not line.can_lift_device(WASHER) and left.id not in line.ready
		and not base.visible and not left.visible and not right.visible,
		"The accepted shell is gone from the yard and its parts cannot be taken back")
	line.advance(10.0)
	await process_frame
	line.advance(10.0)
	check(line.scrap == line.workshop.storage and line.shredding.is_empty() and not is_instance_valid(visual)
		and not line.deposit_shell() and line.dropped.has(board) and line.is_valuable(board),
		"The complete shell pays once and the removed board stays intact")

func _has_scrap_key() -> bool:
	return KeyBar.entries(tool).any(func(entry: Dictionary) -> bool:
		return entry.text == "Scrap" and entry.caps == ["E"])

func _recycler_picture(name: String) -> void:
	if DisplayServer.get_name() == "headless" or "--recycler-pictures" not in OS.get_cmdline_user_args():
		return
	var dir := "user://testing_mode/recycler"
	DirAccess.make_dir_recursive_absolute(dir)
	await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("%s/%s.png" % [dir, name])
	check(root.get_texture().get_image().save_png(file) == OK, "Save " + file)

func _scrap_total(ids: Array) -> int:
	var total := 0
	for id: String in ids:
		total += ScrapLine.scrap_for(line.catalog[id])
	return total

func _floor_shell(key: String) -> void:
	var appliance := device_id(key)
	var ids := line.catalog.keys().filter(func(id: String) -> bool: return line.catalog[id].object_id == appliance)
	var protected := ids.filter(func(id: String) -> bool:
		return line.is_valuable(id) or not line.waste_destination(id).is_empty())
	if ids.is_empty():
		check(false, "Find the restored floor appliance " + key)
		return
	var first: ScrapComponent = parts[ids[0]]
	if not protected.is_empty():
		if not town.pick_up_device(first):
			check(false, "Lift the complete " + key)
			return
		said.clear()
		check(not town.use_machine("Recycler") and line.held_device == appliance and line.shredding.is_empty()
			and "Remove %s first" % line.catalog[protected[0]].title in said,
			"The Recycler refuses %s while its first protected part is still mounted" % key)
		if not town.drop_at(first.data.origin, Worktable.ID):
			check(false, "Set down " + key)
			return
	for id: String in protected:
		if not _take_off(id):
			check(false, "Take off %s before recycling %s" % [id, key])
			return
	var remaining := ids.filter(func(id: String) -> bool: return not line.detached(id))
	if remaining.is_empty() or not town.pick_up_device(parts[remaining[0]]):
		check(false, "Lift the remaining " + key)
		return
	var wanted := _scrap_total(remaining)
	var shell := line.held_shell()
	check(shell.blocker.is_empty() and shell.scrap == wanted and shell.members.size() == remaining.size()
		and remaining.all(func(id: String) -> bool: return id in shell.members),
		"%s can keep all its remaining metal, worth %d scrap" % [key, wanted])
	line.scrap = 0
	if not town.use_machine("Recycler"):
		check(false, "Feed the " + key + " shell into the Recycler: " + shell.blocker)
		town.drop_at(first.data.origin, Worktable.ID)
		return
	check(line.held_device.is_empty() and line.shredding in remaining and line.scrap == 0,
		"The Recycler starts the %s shell without crediting its scrap early" % key)
	line.advance(10.0)
	line.advance(10.0)
	check(line.scrap == wanted and line.shredding.is_empty() and not line.can_lift_device(appliance)
		and remaining.all(func(id: String) -> bool: return not line.pick_up(id) and not parts[id].visible)
		and protected.all(func(id: String) -> bool: return line.dropped.has(id)),
		"%s shell pays exactly once and every protected part stays intact" % key)

func _indoor_ac() -> void:
	var back := INDOOR_AC + "backplate"
	var lining := line.catalog.keys().filter(func(id: String) -> bool:
		return line.catalog[id].kind == "lining" and back in line.catalog[id].requires)
	check(parts.has(back) and lining.size() == 1, "The installed indoor air conditioner holds a real lining board")
	if not parts.has(back) or lining.size() != 1:
		return
	check(not town.pick_up_device(parts[back]) and not town.turn(parts[back], 0, 10.0)
		and line.blocker(lining[0], 0) == "Remove Indoor air conditioner backplate first",
		"The wall unit stays attached and holds the lining at the start")
	for key in ["motor", "board"]:
		if not _take_off(INDOOR_AC + key):
			check(false, "Take off the indoor air conditioner %s and its prerequisites" % key)
			return
	check(["cover", "coil", "fan", "motor", "board"].all(func(key: String) -> bool:
		return line.dropped.has(INDOOR_AC + key)), "Both intact parts and all three prerequisites are off the wall")
	check(not town.pick_up_device(parts[back]) and _unfasten(back)
		and line.blocker(lining[0], 0) == "Take Indoor air conditioner backplate first",
		"The remaining backplate must be unbolted as a normal part")
	line.scrap = 0
	var wanted := ScrapLine.scrap_for(line.catalog[back])
	check(town.pick_up(parts[back]) and process_load(back, wanted),
		"The Recycler accepts the loose indoor air conditioner backplate for its normal %d scrap" % wanted)
	line.advance(10.0)
	check(line.scrap == wanted and not line.pick_up(back) and line.blocker(lining[0], 0).is_empty()
		and line.dropped.has(INDOOR_AC + "board") and line.dropped.has(INDOOR_AC + "motor"),
		"The backplate pays once, the lining is clear and the valuable parts stay separate")

func _check_rust_clip() -> void:
	var disposable := Node3D.new()
	for i in 2:
		Geo.box(disposable, Vector3.ONE, Vector3.RIGHT * i, Geo.rust(Geo.PAINT))
	Geo.batch_static(disposable)
	var batch := disposable.get_child(0) as MultiMeshInstance3D
	var source := batch.material_override as ShaderMaterial
	var plane := Vector4(1, 0, 0, -0.5)
	var surfaces: Array[GeometryInstance3D] = [batch]
	FeedClip.clip(surfaces, plane)
	var clipped := batch.material_override as ShaderMaterial
	check(clipped.shader == FeedClip.FEED_RUST and source.shader == Geo.CORROSION
		and clipped.get_shader_parameter("clip_plane") == plane
		and clipped.get_shader_parameter("use_instance_finish")
		and clipped.get_shader_parameter("wear") == Geo.WEAR,
		"The Recycler clips its rusted copy while preserving the original and the batched finish")
	disposable.free()

# Out from the middle of the workshop on the side of the house, and along it from the ramp.
func _spot(out: float, along: float, height := GROUND) -> Vector3:
	return crawler.to_global(Vector3(-out, height, along))

func _release_sheet(spec: Dictionary) -> void:
	line.catalog[WALL] = spec.duplicate(true)
	for index in spec.bolts:
		line.turn(WALL, index, 10.0, _spot(0, -7.3))
	check(line.detached(WALL) and ScrapLine.scrap_for(spec) == 120, "Release a 120-scrap wall sheet")
	line.pick_up(WALL)
	line.drop_at(_spot(0, -7.3))
	if not parts.has(WALL):
		town._spawn(WALL)
	town._release(parts[WALL], _spot(0, -7.3))

# Set the sheet somewhere and hold it still there.
func _lay(point: Vector3) -> void:
	town._release(parts[WALL], point, Basis.IDENTITY, true)
	await physics_frame
	await physics_frame

func _stand(point: Vector3) -> void:
	player.global_position = point
	await physics_frame
	await physics_frame

# Aim at the roller button from the yard beside it and press E.
func _press_button() -> bool:
	await _stand(_spot(4.3, 4.56))
	look(scrapper.button.global_position)
	if tool.target != scrapper.button:
		return false
	press_e()
	return true

# Let the bed run to where it was sent, and count the frames.
func _settle() -> int:
	var frames := 0
	while scrapper.moving() and frames < 300:
		await physics_frame
		frames += 1
	return frames

func _closed() -> void:
	check(scrapper.progress == 0.0 and not scrapper.is_down() and not scrapper.button.lit,
		"The rollers are folded up when a contract starts")
	var panel := _drawn_bounds(scrapper.get_node("Bed"))
	check(panel.position.x > -0.2 and panel.end.x < 0.2,
		"Folded up, the bed is a panel of the wall: %s" % panel)
	check(await walk_from(_spot(4.02, 4.6), _spot(4.02, 8.2)), "Walk past the folded rollers outside")
	await _lay(_spot(0, -7.3))
	await _stand(_spot(0, -5.2))
	look(parts[WALL].global_position)
	press_e()
	check(line.held == WALL, "Pick up the sheet")
	await _stand(_spot(4.6, 6.0))
	look(_spot(3.1, 6.0, 0.6))
	said.clear()
	press_e()
	check(tool.target == scrapper and line.held == WALL and line.shredding.is_empty()
		and "Fold the rollers down first" in said, "E with metal on the folded panel says why: %s" % [said])
	line.drop_at(_spot(0, -7.3))
	town._release(parts[WALL], _spot(0, -7.3))

func _fold() -> void:
	check(await _press_button() and scrapper.goal == 1.0, "E on the button beside it starts the fold")
	await physics_frame
	var halfway := false
	for i in 50:
		await physics_frame
		halfway = halfway or (scrapper.progress > 0.3 and scrapper.progress < 0.7
			and scrapper._solid.all(func(shape: CollisionShape3D) -> bool: return shape.disabled))
	check(halfway, "Half way it pushes nothing")
	var frames := await _settle() + 51
	check(scrapper.is_down() and frames >= 90 and frames <= 120 and scrapper.button.lit,
		"It is down in about 1.7 seconds: %d frames" % frames)
	var bed: Node3D = scrapper.get_node("Bed")
	var feet := bed.get_children().filter(func(node: Node) -> bool: return String(node.name).begins_with("Leg"))
	check(feet.size() == 2 and feet.all(func(leg: Node3D) -> bool:
		return absf(leg.to_global(Vector3.DOWN * 1.245).y) < 0.02), "Both legs stand on the ground")
	var panel := scrapper._solid[0]
	var under: float = (panel.global_transform * AABB(-panel.shape.size * 0.5, panel.shape.size)).position.y
	check(under > crawler.to_global(Vector3.ZERO).y - 0.005, "The lowered bed clears the tracks: %.2f" % under)
	check(await walk_from(_spot(6.4, 4.56), _spot(4.1, 4.56)) and await walk_from(_spot(6.4, 4.56), _spot(6.4, 8.2)),
		"Walk between the bench and the bed, and round its end")
	check(await _press_button() and scrapper.goal == 0.0, "The button folds it back up")
	await _settle()
	check(scrapper.progress == 0.0, "Folded up again")

func _refusals() -> void:
	# Something where a leg comes down.
	await _lay(_spot(5.3, 7.0, GROUND + 0.3))
	said.clear()
	await _press_button()
	check(scrapper.goal == 0.0 and scrapper.blocker() == "Something is in the way",
		"A load where a leg comes down keeps it up: " + scrapper.blocker())
	check(game.hud.message == "Something is in the way", "And it says so: " + game.hud.message)
	await _lay(_spot(0, -7.3))
	# The player where the bed comes down.
	await _stand(_spot(4.4, 6.0))
	check(scrapper.press() == "Step out of the way first" and scrapper.goal == 0.0,
		"It will not come down on the player")
	# Walking in while it moves: it waits, and goes on once they have left.
	check(await _press_button(), "Send it down")
	for i in 20:
		await physics_frame
	said.clear()
	await _stand(_spot(4.4, 6.0))
	var reached := scrapper.progress
	var here := player.global_position
	for i in 30:
		await physics_frame
	check(scrapper.progress == reached and player.global_position == here
		and said == ["Step out of the way first"], "It waits for the player and moves nobody: %s" % [said])
	var card: String = game.hud.fold_prompt(scrapper)
	check(card == "Step out of the way first   /   [ E ] Send it back", "Its card says why it waits, not Moving: " + card)
	await _stand(_spot(4.3, 4.56))
	await _settle()
	check(scrapper.is_down(), "Once they are clear it comes down")
	# Metal resting on the rollers.
	await _lay(_spot(4.5, 6.0, 0.45))
	var on_rollers := scrapper.blocker()
	check(await _press_button() and scrapper.goal == 1.0 and on_rollers == "Clear the rollers first"
		and game.hud.message == on_rollers, "It will not fold up with metal on it: " + on_rollers)
	await _lay(_spot(0, -7.3))
	await _stand(_spot(4.4, 6.0, 0.23))
	check(scrapper.press() == "Step off the rollers first", "Nor with the player on it")
	await _stand(_spot(4.3, 4.56))
	check(scrapper.blocker().is_empty(), "Cleared, it can fold up: " + scrapper.blocker())

# The sheet from the far end of the bed, at its real size, and out as scrap.
func _feed() -> void:
	await _lay(_spot(0, -7.3))
	var part: ScrapComponent = parts[WALL]
	part.freeze = false
	await _stand(_spot(0, -5.2))
	look(part.global_position)
	press_e()
	check(line.held == WALL and part.shell.basis.get_scale().is_equal_approx(Vector3.ONE)
		and part.loose_size().length() >= 3.0, "Carry the sheet, full size")
	var approach := machine_approach(scrapper)
	check(await walk_from(approach, approach), "Stand at the end of the rollers")
	look(machine_target(scrapper))
	var card: Dictionary = game.hud.recycler_info()
	check(game.hud.target == scrapper and card.action == "[ E ]   Scrap " + part.data.title
		and card.status == "+120 scrap" and _has_scrap_key(),
		"The aimed Recycler card still offers E Scrap and the yield for a loose part")
	press_e()
	var visual := scrapper.inlet.get_node_or_null("FeedLoad") as Node3D
	check(tool.target == scrapper and line.shredding == WALL and line.held.is_empty() and visual != null,
		"E at the end of the bed loads it")
	if visual == null:
		return
	var loaded := visual_bounds(visual)
	var sheet := visual.get_child(0) as Node3D
	check(loaded.size.x >= 2.95 and loaded.size.z >= 0.95 and loaded.size.z <= 1.05
		and loaded.size.y < 0.2 and loaded.position.x >= 0.0 and loaded.end.x > 2.9
		and visual.basis.get_scale().is_equal_approx(Vector3.ONE)
		and absf(sheet.global_basis.y.normalized().dot(scrapper.global_basis.x.normalized())) > 0.999,
		"The 3 m sheet lies lengthwise, full size, out over the end: %s" % loaded)
	check(uses_roller_cut(visual), "Every visible surface of the load is clipped at the cutting rolls")
	await _stand(_spot(4.3, 4.56))
	check(scrapper.press() == "Still shredding   /   Wait for the load", "It will not fold up while shredding")
	var ramp := crawler.to_global(Vector3(0, GROUND, -5.2))
	var aisle := crawler.to_global(Vector3(-1.2, 0.01, 3.0))
	check(await walk_from(ramp, crawler.to_global(Vector3(0, 0.01, 2.14))) and await walk_from(player.global_position, aisle)
		and await walk_from(aisle, crawler.to_global(Vector3(-1.2, 0.01, 6.7))),
		"Walk up the ramp and past the smelter indoors")
	var previous := loaded.position.x
	var contained := true
	for fraction: float in [0.0, 0.15, 0.35, 0.55, 0.75, 0.9]:
		if fraction > 0.0:
			line.advance((fraction - line.shred_fraction) / line.shred_rate)
		await process_frame
		await process_frame
		var bounds := visual_bounds(visual)
		contained = (contained and bounds.position.z >= -0.81 and bounds.end.z <= 0.81
			and bounds.position.y >= -0.01 and bounds.end.y <= 1.11 and bounds.position.x <= previous + 0.01)
		previous = bounds.position.x
	check(contained and previous < 0.0, "It feeds into the mouth without leaving it")
	var before := int(state.refined.metal)
	line.advance(10.0)
	await process_frame
	check(line.shredding.is_empty() and line.scrap == 120 and not is_instance_valid(visual)
		and tank.readout.text == "SCRAP  120 / 500", "120 scrap arrives in the tank indoors")
	line.advance(30.0)
	check(state.refined.metal == before and line.scrap == 120 and not line.melting
		and oven.button.lit and not line.pick_up(WALL), "The sheet pays once and nothing melts by itself")

# Press the real button, take the ingot from the tray and stack it on the rack.
func _furnace() -> void:
	var stand := machine_approach(smelter)
	await _stand(stand)
	# Less than an ingot's worth, as the sheet alone now gives more.
	line.scrap = 60
	state.inventory_changed.emit()
	look(oven.button.global_position)
	press_e()
	check(tool.target == oven.button and line.scrap == 60 and not line.melting,
		"Aim at the dark button: E starts nothing")
	line.scrap = 240
	state.inventory_changed.emit()
	check(oven.button.lit, "The button lights at 100 scrap")
	press_e()
	check(line.melting and line.scrap == 140 and not oven.button.lit,
		"E on the button takes 100 scrap and darkens it")
	line.advance(60.0)
	check(line.ready_iron == 1 and oven.tray_ingot.visible and not oven.button.lit,
		"One ingot drops into the tray and the button stays dark")
	look(machine_target(smelter))
	press_e()
	check(tool.target == oven.tray and line.held_iron == 1 and not oven.tray_ingot.visible
		and oven.button.lit, "Take the ingot with E and the button lights again")
	press_e()
	check(line.held_iron == 0 and line.ready_iron == 1, "It goes back into the tray")
	press_e()
	var rack := town.iron_rack
	await _stand(crawler.to_global(Vector3(0, 0.02, rack.position.z)))
	look(rack.to_global(Vector3(0, 1, 0)))
	press_e()
	check(line.racked_iron == 1 and not line.hands_full() and state.refined.metal == 1,
		"The ingot is stacked on the iron rack")

# Start at one point and walk straight to another on the same level.
func walk_from(from: Vector3, to: Vector3) -> bool:
	await _stand(from)
	var arrived := await walk_to(Vector2(to.x, to.z))
	await physics_frame
	return arrived

# What is drawn under a node, in the scrapper's frame.
func _drawn_bounds(node: Node) -> AABB:
	var combined := AABB()
	var to_scrapper := scrapper.global_transform.affine_inverse()
	for geometry in visible_meshes(node):
		var bounds: AABB = (to_scrapper * geometry.global_transform) * geometry.get_aabb()
		if bounds.has_volume():
			combined = combined.merge(bounds) if combined.has_volume() else bounds
	return combined

func visual_bounds(visual: Node3D) -> AABB:
	var combined := _drawn_bounds(visual)
	# DummyRenderer returns zero-sized MultiMesh AABBs. Still measure the
	# load's actual stage translation against the authored occupied space.
	if not combined.has_volume():
		combined = scrapper.feed_bounds
		combined.position += visual.position + scrapper.inlet.position
	return combined

func visible_meshes(node: Node) -> Array[GeometryInstance3D]:
	var result: Array[GeometryInstance3D] = []
	for geometry: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
		if geometry.is_visible_in_tree() and (geometry is MeshInstance3D or geometry is MultiMeshInstance3D):
			result.append(geometry)
	return result

func uses_roller_cut(visual: Node3D) -> bool:
	var normal := scrapper.global_basis.x.normalized()
	var roller := scrapper.to_global(Vector3(Scrapper.CUT_PLANE_X, 0, 0))
	var expected := Vector4(normal.x, normal.y, normal.z, -normal.dot(roller))
	var materials: Array[Material] = []
	for geometry in visible_meshes(visual):
		if geometry.material_override:
			materials.append(geometry.material_override)
		elif geometry is MeshInstance3D:
			for index in geometry.mesh.get_surface_count():
				materials.append(geometry.get_active_material(index))
		elif geometry is MultiMeshInstance3D:
			var mesh: Mesh = geometry.multimesh.mesh
			for index in mesh.get_surface_count():
				materials.append(mesh.surface_get_material(index))
	for material in materials:
		var clipped := material as ShaderMaterial
		if not clipped or clipped.get_shader_parameter("clip_plane") != expected:
			return false
	return not materials.is_empty()

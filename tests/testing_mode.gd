extends "res://tests/play_fixture.gd"

# The testing mode, for agents. Only the named pieces stand in the yard, and each is taken apart
# the way a player does it: reach, order and payout are checked. With a window it also takes pictures.
#   -- --pieces toy_box,mirror,kettle      -- --changed      add --check-only to skip the pictures
# Add --compare-finishes for matching assembled fronts in place of the usual teardown pictures.
# Add --compressor-pictures-only to capture the compressor without playing its teardown.
const Fixings := preload("res://tests/fixings.gd")
const Pieces := preload("res://tests/testing_pieces.gd")
const Stage := preload("res://tests/testing_stage.gd")
const CarArt := preload("res://scripts/vehicles/car_art.gd")
const SharedBattery := preload("res://data/vehicles/parts/battery_pack.tres")
const ManualCheck := preload("res://tests/manual_check.gd")
const GeneratedHouseCheck := preload("res://tests/generated_houses.gd")
const TruckGarageCheck := preload("res://tests/truck_garage.gd")
const PICTURES := "user://testing_mode"
const FOV := 35.0
const FRONT_TOLERANCE := 0.001
# Each pair gives the distance from the second main plane to the first.
# Named skins use the rendered geometry. The other pairs use the cabinet
# planes from their catalog entries, without glass, handles, buttons or trim.
const APPLIANCE_FRONTS := {
	"boiler": [["door", "console", 0.0, "EnamelDoor", "EnamelConsole"]],
	"washer": [["front", "console", 0.0, "EnamelFront", "EnamelConsole"]],
	"dryer": [["front", "console", 0.0, "EnamelFront", "EnamelConsole"]],
	"dishwasher": [["door", "console", 0.0, "EnamelDoor", "EnamelFascia"]],
	"fridge": [["door", "freezer", 0.0, "EnamelDoor", "EnamelDoor"],
		["door", "console", 0.040, "EnamelDoor", "ControlStrip"]],
	"oven": [["door", "console", 0.0, "EnamelDoor", "EnamelFascia"]],
	"countertop_oven": [["door", "console", 0.0, "EnamelDoor", "EnamelFascia"]],
	"microwave": [["door", "front", 0.040, "EnamelDoor", "BackingSheet0"]],
}
# Part key and mesh name. These sheet profiles have an exposed reverse face.
const APPLIANCE_SHEETS := {
	"washer": [["drum", "TubFace"]],
	"dryer": [["drum", "TubFace"]],
	"oven": [["door", "EnamelDoor"], ["door", "DoorInnerLiner"], ["base", "LinerMouth"]],
	"countertop_oven": [["top", "EnameledLid"], ["door", "EnamelDoor"], ["door", "DoorInnerLiner"],
		["base", "LinerMouth"], ["base", "EnamelRearLiner"]],
	"microwave": [["door", "EnamelDoor"], ["door", "DoorInnerLiner"], ["shell", "RoundedEnamelLiner"]],
	"chest_freezer": [["front", "PressedEnamel"], ["rear", "PressedEnamel"],
		["left", "PressedEnamel"], ["right", "PressedEnamel"]],
	"water_heater": [["front", "PressedJacket"], ["back", "PressedJacket"]],
}
# Control samples on closed covers, in each mesh's local XY plane.
const CLOSED_APPLIANCE_COVERS := {
	"washer": ["top", "EnamelLid", Vector2.ZERO],
	"dryer": ["top", "EnamelLid", Vector2.ZERO],
	"dishwasher": ["door", "EnamelDoor", Vector2.ZERO],
	"oven": ["top", "EnameledCooktop", Vector2.ZERO],
	"microwave": ["top", "EnamelLid", Vector2.ZERO],
	"fridge": ["top", "EnamelLid", Vector2.ZERO],
	"chest_freezer": ["lid", "EnamelLid", Vector2.ZERO],
	"air_conditioner": ["grille", "PressedEnamelFront", Vector2(0.30, 0.05)],
	"television": ["back", "RolledRearCover", Vector2(0.42, 0.10)],
	"indoor_ac": ["cover", "EnamelFascia", Vector2.ZERO],
	"boiler": ["lid", "RolledEnamelLid", Vector2.ZERO],
	"home_battery": ["cover", "RolledEnamelCover", Vector2.ZERO],
}

var stage := Stage.new()
var camera: Camera3D
var pictures := false
var picture_dir := PICTURES
var _shot := 0
var _emptied := 0 # Scrap taken out of a full tank.

func run() -> void:
	var names := _names()
	var arguments := OS.get_cmdline_user_args()
	var compressor_pictures := "--compressor-pictures-only" in arguments
	pictures = DisplayServer.get_name() != "headless" and "--check-only" not in arguments
	if "l2_repairs" in names:
		names.erase("l2_repairs")
		await _l2_repairs()
		if names.is_empty():
			finish()
			return
	if "mechanic_manual" in names:
		names.erase("mechanic_manual")
		await ManualCheck.run(self)
		if names.is_empty():
			finish()
			return
	if "generated_houses" in names:
		names.erase("generated_houses")
		await GeneratedHouseCheck.new().run(self)
		picture_dir = PICTURES
		if names.is_empty():
			finish()
			return
	if "truck_garage" in names:
		names.erase("truck_garage")
		await TruckGarageCheck.new().run(self)
		if names.is_empty():
			finish()
			return
	if compressor_pictures and (names != ["air_compressor"] or not pictures):
		check(false, "Compressor pictures require a window and --pieces air_compressor")
		finish()
		return
	if not names or not _set_out(names):
		finish()
		return
	# Every tool, so that everything can be taken apart.
	spare_tools = GameState.sold_tools()
	await restore()
	stage.finish(game)
	await physics_frame
	await physics_frame
	if compressor_pictures:
		picture_dir = PICTURES + "/air_compressor"
		_prepare_pictures()
		await _capture_compressor(stage.pieces[0])
		finish()
		return
	_check_alone()
	if names.any(func(key: String) -> bool: return APPLIANCE_FRONTS.has(key)):
		_check_appliance_fronts()
	if pictures:
		_prepare_pictures()
	if "--compare-finishes" in arguments:
		for entry: Dictionary in stage.pieces:
			if not entry.get("ids", []).is_empty():
				await _compare_finishes(entry)
	for entry: Dictionary in stage.pieces:
		var comparison_only: bool = "--compare-finishes" in arguments and entry.name != "water_pump"
		var had_pictures := pictures
		pictures = pictures and not comparison_only
		_shot = 0
		match entry.kind:
			"road": await _road(entry)
			"room": await _show_room(entry)
			"lift": await _show_lift(entry)
			"hall": await _show_hall(entry)
			"badge": await _show_badge(entry)
			"kiosk": await _show_kiosk(entry)
			_: await _take_apart(entry)
		pictures = had_pictures
	finish()

func _l2_repairs() -> void:
	const MineHall := preload("res://tools/mine_hall_preview.tscn")
	await restore()
	var fit := InputEventKey.new()
	fit.physical_keycode = KEY_F
	fit.pressed = true
	root.push_input(fit)
	var mode := InputEventKey.new()
	mode.physical_keycode = KEY_5
	mode.pressed = true
	root.push_input(mode)
	var tabs: Array[Dictionary] = game.hud.fit_tabs()
	var used := 0.0
	for tab: Dictionary in tabs:
		used += tab.width + 4
	var caption: Dictionary = tabs[4]
	var ink: float = game.hud.heavy.get_string_size(caption.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	check(game.hud.fit_mode == "double_door" and caption.label.ends_with("Double door")
		and caption.width > ink and used <= 910.0, "F then 5 fits the whole Double door label inside the menu")
	if pictures:
		picture_dir = PICTURES + "/l2_repairs"
		DirAccess.make_dir_recursive_absolute(picture_dir)
		await _capture("01-double-door")
	game.fitter.set_active(false)
	await _close_l2_scene()
	game = MineHall.instantiate()
	game.interactive = false
	root.add_child(game)
	player = game.player
	tool = player.tool
	state = game.state
	parts = game.town.parts
	player.set_physics_process(false)
	player.tool.set_physics_process(false)
	line = game.state.line
	check(line.contract != null and line.job_met()
		and not player.tool.stowed(), "The Mine hall preview has tools")
	var world := game.get_node("World") as WorldEnvironment
	check(not world.environment.fog_enabled and not game.sites.find_child("WindblownDust", true, false),
		"The Mine hall preview has neither airborne dust nor distance haze")
	if pictures:
		await _capture("02-mine-hall-preview")
		var pose: Transform3D = game.plot.pose(0)
		VehicleLift.stand(game.town, "mining_truck", "l2_mining_truck", pose.origin, pose.basis.get_euler().y)
		var tyre: ScrapComponent = game.town.parts["l2_mining_truck/tyre_fl"]
		camera = Camera3D.new()
		camera.fov = 46.0
		game.add_child(camera)
		await _view("03-tyre-in-the-hall", tyre.global_position + pose.basis * Vector3(1.8, 0.53, 1.65), tyre.global_position)
	picture_dir = PICTURES
	await _close_l2_scene()

func _close_l2_scene() -> void:
	game.queue_free()
	camera = null
	player = null
	tool = null
	state = null
	line = null
	parts = {}
	game = null
	await process_frame
	await process_frame

func _names() -> Array:
	var arguments := OS.get_cmdline_user_args()
	var at := arguments.find("--pieces")
	if at >= 0 and at + 1 < arguments.size():
		return Array(arguments[at + 1].split(",", false))
	if "--changed" in arguments:
		var found := Pieces.changed()
		print("Changed in %s: %s" % [found.from, ", ".join(PackedStringArray(found.files))])
		print("Loading: ", ",".join(PackedStringArray(found.names)))
		check(not found.names.is_empty(), "Something to show for the change. Name it with --pieces")
		return found.names
	check(false, "Say what to load: --pieces toy_box,mirror or --changed")
	return []

func _set_out(names: Array) -> bool:
	for name: String in names:
		var found := Pieces.piece(name)
		if not found:
			check(false, "There is no piece called '%s'" % name)
			return false
		var problem := stage.add(found)
		if problem:
			check(false, "Cannot set out " + problem)
			return false
	var error := stage.layout.save(slot)
	check(error.is_empty(), "Set out %s %s" % [names, error])
	return error.is_empty()

# Nothing but the pieces and what holds them.
func _check_alone() -> void:
	if not stage.rooms.is_empty():
		return
	var allowed := {}
	for entry: Dictionary in stage.pieces:
		for id: String in entry.get("ids", []) + entry.get("cabinet_ids", []) + entry.get("backdrop", []):
			allowed[id] = true
		var holder: String = entry.get("holder", "")
		if holder:
			allowed[holder] = true
			if entry.kind == "ware":
				for id: String in parts:
					if id.begins_with(entry.id + "/"):
						allowed[id] = true
	var extra := line.catalog.keys().filter(func(id: String) -> bool: return not allowed.has(id))
	check(extra.is_empty() and parts.size() == line.catalog.size(), "Only the named pieces are loaded: %s" % [extra])

func _take_apart(entry: Dictionary) -> void:
	var name: String = entry.name
	var left: Array = entry.ids.duplicate()
	check(not left.is_empty(), name + " has parts")
	var seen := {}
	var expected_total := 0
	var total_before := _scrap_total()
	_check_holder_locked(entry)
	_check_rust(entry)
	_check_appliance_sheets(entry)
	var battery := name in Devices.HOME_BATTERIES
	var cabinet := name == "distribution_cabinet"
	if cabinet:
		_distribution_cabinet_details(entry)
		await _distribution_cabinet_view(entry, "assembled")
	elif battery:
		_home_battery_details(entry)
		await _home_battery_view(entry, "front")
	elif name == "air_compressor":
		_air_compressor_details(entry)
		if pictures:
			await _compare_finishes(entry)
	elif name == "air_conditioner":
		_air_conditioner_details(entry)
		await _air_conditioner_view(entry, "front")
		await _air_conditioner_view(entry, "rear_coil")
	elif name == "television":
		_television_details(entry)
		if not await _television_on_cabinet(entry):
			return
		await _television_view(entry, "front")
		await _television_view(entry, "rear")
	elif name == "indoor_ac":
		_indoor_ac_details(entry)
		await _whole(entry, "exterior", false)
	elif name == "water_pump":
		_water_pump_details(entry)
		await _water_pump_view(entry, "assembled")
	elif name == "water_heater":
		_water_heater_details(entry)
		await _water_heater_view(entry, "exterior")
	else:
		await _whole(entry, "front", false)
		await _whole(entry, "back", true)
	var lifts := {}
	if entry.kind == "lifted":
		for row: Dictionary in Devices.recipe(name).assembly:
			lifts[entry.id + "/" + row.key] = row.lift
		await _lifted_views(entry)
		var loose := Fixings.loose_bolts(line, parts, entry.id)
		var unheld := Fixings.unheld(line, entry.id)
		check(loose.is_empty() and unheld.is_empty(), "%s: in any order, bolts into nothing %s, parts on nothing %s"
				% [name, loose, unheld])
	if name in ["washer", "dryer"]:
		_laundry_alignment(entry)
	if name == "dryer":
		_dryer_details(entry)
	if name == "dishwasher":
		_dishwasher_details(entry)
	if name == "oven":
		_oven_details(entry)
	if name == "countertop_oven":
		_countertop_oven_details(entry)
	if name == "microwave":
		_microwave_details(entry)
	if name == "chest_freezer":
		_freezer_details(entry)
	if name == "boiler":
		_boiler_details(entry)
	var tool_shot := false
	while left:
		_check_order(name, left)
		var open := left.filter(func(id: String) -> bool: return line.blocker(id).is_empty())
		if not open:
			var under := left.filter(func(id: String) -> bool: return line.blocker(id) == "Turn it over first")
			if under and await _turn_over(entry, left):
				await _step(entry, "turned_over")
				continue
			check(false, "%s: nothing more can be taken. Left: %s" % [name, _blockers(left)])
			return
		# Whatever the game lets the player take must be in reach at that moment, with nothing
		# lying over its screws, and must not leave anything else in the air.
		for id: String in open:
			if not seen.has(id):
				seen[id] = true
				await _lift_for(entry, lifts.get(id, ""))
				await _check_reach(entry, id, left)
				_check_uncovered(name, id)
				var floating := _floating(left, id)
				check(floating.is_empty(), "%s: %s can come off now without leaving %s in the air" % [name,
						parts[id].data.key, floating])
		var id: String = open[0]
		var part: ScrapComponent = parts[id]
		if cabinet and left.size() == 1:
			await _distribution_cabinet_view(entry, "stripped")
			expected_total += _recycle_cabinet_frame(part)
			break
		if name == "water_pump" and part.data.key == "skid":
			expected_total += _recycle_pump_skid(part)
			left.erase(id)
			continue
		await _lift_for(entry, lifts.get(id, ""))
		if pictures and name == "chest_freezer" and part.data.key == "compressor":
			var low := 0
			for i in part.bolts.size():
				if part.bolts[i].global_position.y < part.bolts[low].global_position.y:
					low = i
			if _reach(id, low):
				await _tool_shot(entry, id, low, "chest_freezer_low_bolt")
		for i in part.bolts.size():
			if _reach(id, i):
				if pictures and not tool_shot and not battery and entry.kind != "lifted" \
						and name not in ["air_conditioner", "television", "indoor_ac", "boiler"]:
					tool_shot = true
					await _tool_shot(entry, id, i)
				turn_bolt(10)
			if line.progress(id, i) < 1:
				game.town.turn(part, i, 10)
		await physics_frame
		if not _take(id):
			check(false, "%s: cannot take %s" % [name, part.data.key])
			return
		expected_total += _dispose(entry, id)
		left.erase(id)
		await physics_frame
		if entry.kind == "lifted":
			await _lifted_step(entry, left)
			continue
		if name == "dryer" and part.data.key == "motor" and entry.id + "/drum" in left:
			var drum := parts[entry.id + "/drum"] as ScrapComponent
			check(not (drum.shell.get_node("DriveBelt") as Node3D).visible
				and (drum.shell.get_node("SlackBelt") as Node3D).visible,
				"Dryer belt falls slack when the motor comes away")
		if name == "television":
			match part.data.key:
				"back": await _television_view(entry, "exposed_board")
				"board":
					var casing: Node3D = parts[entry.id + "/case"].shell
					check(casing.has_node("ServiceBay/BoardMount/BoardBore")
						and casing.has_node("ServiceBay/Harness/EmptySocketRecess")
						and casing.has_node("ServiceBay/Harness/HarnessClip"),
						"The empty board seats and clipped, supported sockets stay on the display case")
					await _television_view(entry, "stripped")
		elif name == "chest_freezer":
			await _freezer_step(entry, part.data.key, left)
		elif name == "boiler":
			await _boiler_step(entry, part.data.key, left)
		elif name == "air_conditioner":
			var views := {"top": "top_board", "grille": "grille_off", "fan": "motor", "cover": "right_compressor"}
			if left == [entry.id + "/chassis"]:
				await _air_conditioner_view(entry, "stripped")
			elif views.has(part.data.key):
				await _air_conditioner_view(entry, views[part.data.key])
		elif cabinet:
			if part.data.key == "door":
				await _distribution_cabinet_view(entry, "opened")
		elif battery:
			if left == [entry.id + "/frame"]:
				await _home_battery_view(entry, "stripped")
			elif part.data.key == "cover":
				await _home_battery_view(entry, "open")
		elif name == "air_compressor":
			var receiver := parts[entry.id + "/receiver"] as ScrapComponent
			var belt := receiver.shell.get_node("ReceiverAssembly/DriveBelt") as Node3D
			if part.data.key == "guard":
				check(belt.visible, "The exposed belt stays taut across both mounted sheaves")
				await _air_compressor_view(entry, "opened")
			elif part.data.key == "motor":
				check(not belt.visible, "The belt clears the deck as soon as the motor leaves")
			elif part.data.key == "receiver":
				await _air_compressor_view(entry, "stripped")
		elif name == "indoor_ac":
			if part.data.key.ends_with("_cover"):
				await _indoor_ac_view(entry, "open")
			elif left.size() == 1:
				await _indoor_ac_view(entry, "stripped")
		elif name == "water_pump":
			if part.data.key == "guard":
				await _water_pump_view(entry, "opened")
			elif left == [entry.id + "/skid"]:
				await _water_pump_view(entry, "stripped")
		elif name == "water_heater":
			if part.data.key == "cover":
				_check_heater_cover(entry, false)
				await _water_heater_view(entry, "open")
			elif left == [entry.id + "/tank"]:
				await _water_heater_view(entry, "stripped")
		else:
			await _step(entry, String(part.data.title).to_snake_case())
	check(_scrap_total() - total_before == expected_total,
			"%s pays %d scrap in all" % [name, expected_total])
	_check_holder_free(entry)

func _compare_finishes(entry: Dictionary) -> void:
	var ids: Array = entry.get("ids", [])
	if ids.is_empty():
		check(false, entry.name + " has no mounted parts to compare")
		return
	var furniture: bool = entry.name in Devices.FURNITURE
	if pictures:
		match entry.name:
			"air_compressor": await _air_compressor_view(entry, "assembled_weathered")
			"distribution_cabinet": await _cabinet_finish_views(entry, "weathered", parts)
			"water_pump": pass
			_: await _whole(entry, "soiled_front" if furniture else "rusted_front", false)
	if entry.name == "countertop_oven":
		await _countertop_oven_underside(entry, "rusted", parts)
	var copies := Geo.group(game.town, Vector3.ZERO, "CleanComparison")
	var clean_parts := {}
	var rusted_parts := 0
	var soiled_parts := 0
	var eligible_parts := 0
	var unexpected_dirt: Array[String] = []
	var unexpected_rust: Array[String] = []
	var changed_mounts: Array[String] = []
	for id: String in ids:
		var original: ScrapComponent = parts[id]
		var clean := Stage.clean_copy(copies, line, id)
		clean_parts[id] = clean
		if _has_rust(original.shell):
			rusted_parts += 1
		if _has_rust(clean.shell):
			unexpected_rust.append(clean.data.key)
		if furniture:
			var plain: bool = clean.data.get("material", "") in ["wood", "fabric", "ceramic"]
			if _shell_has_finish(clean.shell, Geo.furniture_finish_accepts.bind(plain)):
				eligible_parts += 1
			if _shell_has_finish(original.shell, _is_soiled):
				soiled_parts += 1
			if _shell_has_finish(clean.shell, _is_soiled):
				unexpected_dirt.append(clean.data.key)
		if not _same_mount(original, clean):
			changed_mounts.append(clean.data.key)
		original.hide()
	if furniture:
		check(soiled_parts == eligible_parts and unexpected_dirt.is_empty() and unexpected_rust.is_empty(),
			"%s uses dirt on %d/%d eligible weathered parts, with dirt or rust on clean parts: %s / %s"
			% [entry.name, soiled_parts, eligible_parts, unexpected_dirt, unexpected_rust])
	else:
		check(rusted_parts > 0 and unexpected_rust.is_empty(),
			"%s uses corrosion on %d weathered parts, with remaining rust on the clean copy: %s"
			% [entry.name, rusted_parts, unexpected_rust])
	check(changed_mounts.is_empty(), "%s keeps the same mounts, fasteners and collision: %s"
		% [entry.name, changed_mounts])
	if pictures:
		match entry.name:
			"air_compressor": await _air_compressor_view(entry, "assembled_clean")
			"distribution_cabinet": await _cabinet_finish_views(entry, "clean", clean_parts)
			"water_pump": await _water_pump_view(entry, "clean")
			_: await _whole(entry, "clean_front", false)
	if entry.name == "countertop_oven":
		await _countertop_oven_underside(entry, "clean", clean_parts)
	copies.free()
	for id: String in ids:
		parts[id].show()

func _distribution_cabinet_details(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	var door := parts[prefix + "door"] as ScrapComponent
	var frame := parts[prefix + "frame"] as ScrapComponent
	var lip := frame.shell.get_node_or_null("Chassis/RecessedDoorLip") as MeshInstance3D
	var bezel := frame.shell.get_node_or_null("Chassis/RolledEnamelBezel") as MeshInstance3D
	var skin := door.shell.get_node_or_null("EnamelDoor") as MeshInstance3D
	check(lip != null and bezel != null and skin != null, "Cabinet door has a formed bezel and continuous seating lip")
	if lip and bezel and skin:
		var door_box := frame.global_transform.affine_inverse() * skin.global_transform * skin.get_aabb()
		var lip_box := frame.global_transform.affine_inverse() * lip.global_transform * lip.get_aabb()
		var bezel_box := frame.global_transform.affine_inverse() * bezel.global_transform * bezel.get_aabb()
		check(absf(door_box.end.z - bezel_box.end.z) < 0.001
			and absf(door_box.position.z - 0.196) < 0.001
			and absf(lip_box.size.x - door_box.size.x - 0.018) < 0.001,
			"The door is flush with the bezel and seats against the recessed lip with a narrow seam")
	var bores := frame.shell.find_children("HingeBore*", "MeshInstance3D", true, false)
	check(bores.size() == 2 and door.bolts.size() == 2, "Two hinges hold the removable door")
	if bores.size() == 2 and door.bolts.size() == 2:
		for i in 2:
			var bore := bores[i] as MeshInstance3D
			var point: Vector2 = door.data.points[i]
			var seat := door.to_global(Vector3(point.x, point.y, ScrapComponent.seat_plane(door.data)))
			check(bore.global_position.distance_to(seat - door.global_basis.z * 0.008) < 0.001,
				"Door hinge %d lines up with its chassis bore" % (i + 1))
	var previous := INF
	for key: String in ["board", "breakers", "transformer"]:
		var part := parts[prefix + key] as ScrapComponent
		var required: Array = part.data.requires
		check(required == [door.id] and line.is_valuable(part.id) and part.global_position.y < previous,
			"%s has an independent intact recovery behind the door, in vertical order" % part.data.title)
		previous = part.global_position.y

func _recycle_cabinet_frame(part: ScrapComponent) -> int:
	var expected := ScrapLine.scrap_for(part.data)
	_make_tank_space(expected)
	var before := _scrap_total()
	var carried: bool = game.town.pick_up_device(part)
	var shell := line.held_shell()
	check(carried and shell.members == [part.id] and shell.blocker.is_empty(),
		"The stripped steel cabinet can be carried to the Recycler as a shell")
	game.town.scrapper.snap(true)
	game.use_station(game.get_node("Crawler/Recycler"))
	var loaded := line.shredding == part.id
	line.advance(30)
	line.advance(60)
	check(loaded and line.shredding.is_empty() and _scrap_total() - before == expected
		and not game.town.pick_up_device(part), "The stripped cabinet shell pays its steel yield once")
	return expected

func _cabinet_finish_views(entry: Dictionary, finish: String, mounted: Dictionary) -> void:
	var door := mounted[entry.id + "/door"] as ScrapComponent
	await _distribution_cabinet_view(entry, finish + "_assembled")
	door.hide()
	await _distribution_cabinet_view(entry, finish + "_opened")
	door.show()

func _distribution_cabinet_view(entry: Dictionary, label: String) -> void:
	if not pictures:
		return
	var box := _bounds(entry.ids)
	var target := box.get_center()
	var distance := box.size.y * 0.58 / tan(deg_to_rad(FOV * 0.5))
	await _view(entry.name + "_" + label, target + Vector3(-0.41, 0.10, -1.0).normalized() * distance, target)

func _same_mount(original: ScrapComponent, clean: ScrapComponent) -> bool:
	if not original.transform.is_equal_approx(clean.transform) or original.bolts.size() != clean.bolts.size():
		return false
	for i in original.bolts.size():
		if not original.bolts[i].transform.is_equal_approx(clean.bolts[i].transform):
			return false
	var original_shapes := original.find_children("*", "CollisionShape3D", true, false)
	var clean_shapes := clean.find_children("*", "CollisionShape3D", true, false)
	if original_shapes.size() != clean_shapes.size():
		return false
	for i in original_shapes.size():
		var source := original_shapes[i] as CollisionShape3D
		var copy := clean_shapes[i] as CollisionShape3D
		if (source.disabled != copy.disabled or not source.transform.is_equal_approx(copy.transform)
				or not source.shape.get_debug_mesh().get_aabb().is_equal_approx(copy.shape.get_debug_mesh().get_aabb())):
			return false
	return true

func _has_rust(shell: Node3D) -> bool:
	return _shell_has_finish(shell, _is_rusted)

func _shell_has_finish(shell: Node3D, matches: Callable) -> bool:
	for geometry: GeometryInstance3D in shell.find_children("*", "GeometryInstance3D", true, false):
		if geometry.material_override:
			if matches.call(geometry.material_override):
				return true
		elif geometry is MeshInstance3D and geometry.mesh:
			for surface in geometry.mesh.get_surface_count():
				if matches.call(geometry.get_active_material(surface)):
					return true
	return false

func _is_soiled(material: Material) -> bool:
	if not material is ShaderMaterial or material.shader not in [Geo.FURNITURE_WOOD, Geo.FURNITURE_CLOTH, Geo.FURNITURE_LINEN]:
		return false
	var dirt: Variant = material.get_shader_parameter("furniture_dirt")
	return dirt is Vector4 and dirt.w > 0.0

func _is_rusted(material: Material) -> bool:
	if not material is ShaderMaterial:
		return false
	if material.shader in [Geo.CORROSION, Geo.CORROSION_TWO_SIDED]:
		return true
	return material.shader in [Geo.PRESSED_STEEL, Geo.PRESSED_STEEL_TWO_SIDED] and material.get_shader_parameter("corroded")

func _check_rust_mesh(root: Node3D, path: String, expected: bool) -> bool:
	var mesh := root.get_node_or_null(path) as MeshInstance3D
	return mesh != null and _is_rusted(mesh.material_override) == expected

func _check_rust(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	match entry.name:
		"television":
			var housing: Node3D = parts[prefix + "case"].shell
			var rear: Node3D = parts[prefix + "back"].shell
			var cabinet: Node3D = parts[entry.cabinet + "/tv_box"].shell
			var top: Node3D = parts[entry.cabinet + "/tv_top"].shell
			check(_check_rust_mesh(housing, "RolledEnamelHousing", true) and _check_rust_mesh(rear, "RolledRearCover", true)
				and _check_rust_mesh(cabinet, "RecessedBase", true)
				and _check_rust_mesh(housing, "ConvexSmokedGlass", false) and _check_rust_mesh(housing, "GlassSeal", false)
				and _check_rust_mesh(top, "WalnutTop", false), "Television and cabinet weather their steel around clean glass, rubber and wood")
		"chest_freezer":
			var front: Node3D = parts[prefix + "front"].shell
			var lid: Node3D = parts[prefix + "lid"].shell
			var liner: Node3D = parts[prefix + "liner"].shell
			check(_check_rust_mesh(front, "PressedEnamel", true) and _check_rust_mesh(lid, "EnamelLid", true)
				and _check_rust_mesh(liner, "LinerBody/MoldedLiner", false), "Freezer skins corrode around the molded liner")
		"sofa":
			var frame: MeshInstance3D = parts[prefix + "sofa_frame"].shell.get_node("LoungeFrame")
			var surfaces: Array[Material] = []
			for i in frame.mesh.get_surface_count():
				surfaces.append(frame.get_active_material(i))
			check(surfaces.size() == 3 and not _is_rusted(surfaces[0]) and _is_rusted(surfaces[1])
				and not _is_rusted(surfaces[2]), "The sofa's merged frame weathers steel around clean walnut and brass")
		"washer":
			var front: Node3D = parts[prefix + "front"].shell
			var door: Node3D = parts[prefix + "door"].shell
			var lid: Node3D = parts[prefix + "top"].shell
			check(_check_rust_mesh(front, "EnamelFront", true) and _check_rust_mesh(lid, "EnamelLid", true)
				and _check_rust_mesh(front, "DrumBellows", false) and _check_rust_mesh(door, "SmokedGlass", false),
				"Washer enamel weathers around the clean bellows and porthole glass")
			var block := Node3D.new()
			for i in 2:
				Geo.box(block, Vector3.ONE, Vector3.RIGHT * i, Geo.rust(Geo.PAINT))
				Geo.box(block, Vector3.ONE, Vector3.LEFT * i, Geo.PAINT)
			Geo.batch_static(block)
			var batches := block.get_children().filter(func(node: Node) -> bool: return node is MultiMeshInstance3D)
			check(batches.size() == 2 and batches.any(func(node: MultiMeshInstance3D) -> bool:
				return node.multimesh.instance_count == 2 and _is_rusted(node.material_override)),
				"Weathered enamel batches separately from clean enamel")
			block.free()

func _air_compressor_details(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	var guard := parts[prefix + "guard"] as ScrapComponent
	var motor := parts[prefix + "motor"] as ScrapComponent
	var head := parts[prefix + "head"] as ScrapComponent
	var receiver := parts[prefix + "receiver"] as ScrapComponent
	var frame := parts[prefix + "frame"] as ScrapComponent
	check(is_equal_approx(_bounds(entry.ids).size.x, 1.5), "Receiver fits the 1.5 m placement envelope")
	check(line.blocker(guard.id).is_empty() and not line.blocker(motor.id).is_empty()
		and not line.blocker(head.id).is_empty(), "Guard covers the drive service parts")
	check(motor.data.module == "motor" and head.data.module == "piston_compressor_head"
		and line.is_valuable(motor.id) and line.is_valuable(head.id), "Two intact drives are recovered")
	check(frame.data.requires.size() == 4 and receiver.data.requires.size() == 3,
		"The receiver cannot leave the drive parts floating, and the saddle is last")
	check([receiver, frame, guard].all(func(part: ScrapComponent) -> bool:
		return line.recyclable(part.id) and ScrapLine.appliance_part(part.data)),
		"The stripped steel assembly qualifies for the Recycler shell route")
	# Verify the alternative grouped payout without consuming the display build.
	var shell_state := GameState.new()
	var shell_line := shell_state.line
	shell_line.setup(shell_state)
	for id: String in entry.ids:
		shell_line.catalog[id] = line.catalog[id]
	shell_line.held_device = entry.id
	check(not shell_line.deposit_shell(), "The whole compressor is refused with its valuable drive fitted")
	for id: String in [motor.id, head.id]:
		var work: Array[float] = []
		work.resize(shell_line.catalog[id].bolts)
		work.fill(1.0)
		shell_line.bolts[id] = work
	var expected := ScrapLine.scrap_for(guard.data) + ScrapLine.scrap_for(receiver.data) + ScrapLine.scrap_for(frame.data)
	check(shell_line.deposit_shell() and shell_line.shredding_shell_scrap == expected,
		"The stripped compressor can feed guard, receiver and frame as one steel load")
	shell_line.advance(60)
	check(shell_line.scrap == expected and not shell_line.deposit_shell(), "The shell pays once")
	shell_state.free()

func _capture_compressor(entry: Dictionary) -> void:
	await _air_compressor_view(entry, "assembled_weathered")
	var guard := parts[entry.id + "/guard"] as ScrapComponent
	guard.hide()
	await _air_compressor_view(entry, "opened")
	guard.show()

func _air_compressor_view(entry: Dictionary, label: String) -> void:
	if not pictures:
		return
	var box := _bounds(entry.ids)
	var spec: Dictionary = line.catalog[entry.ids[0]]
	var basis: Basis = spec.object_basis
	var target := box.get_center()
	var distance := 0.62 / tan(deg_to_rad(FOV * 0.5))
	await _view(entry.name + "_" + label,
		target + basis * Vector3(0.35, 0.14, 1).normalized() * distance, target)

func _home_battery_details(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	var count: int = Devices.HOME_BATTERIES.find(entry.name) + 1
	var frame: Dictionary = line.catalog[prefix + "frame"]
	check(entry.ids.size() == count + 3 and frame.requires.size() == count + 2,
		entry.name + " has the selected pack count and the frame comes away last")
	for i in count:
		var id := prefix + "pack_%d" % (i + 1)
		var pack: Dictionary = line.catalog[id]
		check(pack.vehicle_part == "battery_pack" and pack.title == SharedBattery.definition.title
			and pack.size.is_equal_approx(SharedBattery.definition.size)
			and pack.points == SharedBattery.definition.points and pack.connections == ["bolt", "bolt"]
			and pack.requires == [prefix + "cover"] and pack.no_upgrade and line.is_valuable(id),
			"%s has two front bolts, independent access and the shared intact pack" % id)
	var board: Dictionary = line.catalog[prefix + "board"]
	check(board.module == "motherboard" and board.requires == [prefix + "cover"],
		entry.name + " controller uses the shared motherboard behind the service cover")

func _indoor_ac_details(entry: Dictionary) -> void:
	var ids: Array = entry.ids
	var bounds := _bounds(ids)
	var cover: String = ids.front()
	var backplate: String = ids.back()
	var scrap := 0
	var intact: Array[String] = []
	for id: String in ids:
		if line.is_valuable(id):
			intact.append(line.catalog[id].module)
		else:
			scrap += ScrapLine.scrap_for(line.catalog[id])
	check(ids.size() == 6 and bounds.size.is_equal_approx(Vector3(1, 0.3, 0.35)),
		"Indoor AC has six loads in a one metre by 30 cm by 35 cm case")
	check(cover.ends_with("_cover") and ids.filter(func(id: String) -> bool:
		return line.blocker(id).is_empty()) == [cover], "The cover is the only first step")
	check(backplate.ends_with("_backplate") and line.catalog[backplate].requires == ids.slice(0, -1)
		and line.catalog[entry.holder].requires == [backplate],
		"The backplate waits for every load and keeps the lining up")
	check(intact == ["motor", "motherboard"] and scrap == 40,
		"The motor and board stay intact, with 40 scrap from the other loads")

func _indoor_ac_view(entry: Dictionary, label: String) -> void:
	if not pictures:
		return
	var box: AABB = entry.frame
	var target := box.get_center()
	var eye := target + Vector3(-0.49, -0.22, -1.58)
	await _view("indoor_ac_%s" % label, eye, target)

# A part that still waits for another is refused, by hand and by tool.
func _check_order(name: String, left: Array) -> void:
	var wrong: Array[String] = []
	for id: String in left:
		var waits: Array = line.catalog[id].requires.filter(func(other: String) -> bool:
			return not line.detached(other) or other in line.ready)
		if not waits:
			continue
		var part: ScrapComponent = parts[id]
		if game.town.pick_up(part) or (part.bolts.size() > 0 and game.town.turn(part, 0, 10)):
			wrong.append(part.data.key)
	check(wrong.is_empty(), "%s: what is still covered or holding stays put: %s" % [name, wrong])

# Parts that would no longer touch the ground, a wall or anything that does, without `gone`.
func _floating(left: Array, gone: String) -> Array[String]:
	var boxes := {}
	for id: String in parts:
		var spec: Dictionary = parts[id].data
		if id == gone or id not in left and (line.detached(id) or line.held == id):
			continue
		# An appliance frame carries posts and brackets all through its cabinet.
		if spec.has("brackets"):
			boxes[id] = [_bounds(line.catalog.keys().filter(func(other: String) -> bool:
					return line.catalog[other].object_id == spec.object_id)).grow(0.02)]
		elif spec.has("carried"):
			# A big vehicle's parts are far from box shaped, so their real pieces are what touch.
			boxes[id] = CarArt.part_sections(spec).map(func(box: AABB) -> AABB:
					return (Transform3D(spec.basis, spec.center) * box).grow(0.02))
		else:
			boxes[id] = [_bounds([id]).grow(0.02)]
	var held := boxes.keys().filter(func(id: String) -> bool:
		return (not id in left or parts[id].data.get("carried", false)
				or boxes[id].any(func(box: AABB) -> bool: return box.position.y < 0.03)))
	var more := true
	while more:
		more = false
		for id: String in boxes:
			if id not in held and held.any(func(other: String) -> bool: return _touch(boxes[id], boxes[other])):
				held.append(id)
				more = true
	var result: Array[String] = []
	for id: String in left:
		if boxes.has(id) and id not in held:
			result.append(parts[id].data.key)
	return result

func _touch(ours: Array, theirs: Array) -> bool:
	return ours.any(func(a: AABB) -> bool: return theirs.any(func(b: AABB) -> bool: return a.intersects(b)))

# A cover has to be locked in front of what it covers, not just drawn over it.
func _check_uncovered(name: String, id: String) -> void:
	var part: ScrapComponent = parts[id]
	var covers: Array[String] = []
	var space := player.get_world_3d().direct_space_state
	for head: Node3D in part.bolts:
		var out := head.global_basis.z.normalized()
		var ray := PhysicsRayQueryParameters3D.create(head.global_position, head.global_position + out * 0.04, 3,
				[part.get_rid()])
		ray.hit_from_inside = true
		var over := space.intersect_ray(ray).get("collider") as ScrapComponent
		if over and over.data.key not in covers:
			covers.append(over.data.key)
	if part.bolts:
		check(covers.is_empty(), "%s: nothing lies over the screws of %s: %s" % [name, part.data.key, covers])

func _check_reach(entry: Dictionary, id: String, left: Array) -> void:
	var part: ScrapComponent = parts[id]
	var missed: Array[String] = []
	for i in maxi(part.bolts.size(), 1):
		var bolt := i if part.bolts.size() else -1
		if _reach(id, bolt):
			continue
		# On a piece lying upside down, try it standing again, and back.
		var found := false
		if game.town.line.device_flips.has(part.data.object_id) and await _turn_over(entry, left):
			found = line.blocker(id).is_empty() and _reach(id, bolt)
			await _turn_over(entry, left)
		if not found:
			missed.append("screw %d" % (bolt + 1) if bolt >= 0 else "the part itself")
	var approach := "from the ground or a jump" if _fridge_board(part) else "from where a player can stand"
	check(missed.is_empty(), "%s: %s is in reach %s%s" % [entry.name, part.data.key, approach,
			"" if missed.is_empty() else ": missed " + ", ".join(PackedStringArray(missed))])

# The fixture's own sight first, then every standing spot around the point.
func _reach(id: String, bolt := -1) -> bool:
	return (sight(id, bolt) or _search(id, bolt, [0.9, 1.4, 0.55, 2.0, 2.7])
			or (_fridge_board(parts[id]) and _jump_sight(parts[id], bolt)))

func _fridge_board(part: ScrapComponent) -> bool:
	return part.data.map_symbol == "refrigerator" and part.data.key == "board"

# The tutorial yard has no ladder. Jump to see the upward-facing board screws after the lid is off.
func _jump_sight(part: ScrapComponent, bolt: int) -> bool:
	var point := part.global_position if bolt < 0 else part.bolts[bolt].global_position
	var front: Vector3 = part.data.object_basis.z
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.collider.shape
	query.collision_mask = player.collision_mask
	var space := player.get_world_3d().direct_space_state
	for distance: float in [1.1, 0.85, 1.45]:
		for angle: float in [0, 0.65, -0.65, PI / 2, -PI / 2, PI]:
			var stand := point + front.rotated(Vector3.UP, angle) * distance
			stand.y = game.plot.Platform.height_at(game.plot, stand) + 0.01
			query.transform.origin = stand + player.collider.position
			if not space.intersect_shape(query, 1).is_empty():
				continue
			player.global_position = stand
			player.velocity = Vector3.DOWN
			player.step(Vector3.ZERO, 0.0, STEP)
			select_key(KEY_SPACE)
			for tick in ceili(0.5 / STEP):
				if player.velocity.y <= 0.0:
					break
				player.step(Vector3.ZERO, 0.0, STEP)
				look(point)
				if tool.target == part and (bolt < 0 or tool.bolt_index == bolt):
					return true
	return false

func _search(id: String, bolt: int, distances: Array) -> bool:
	var part: ScrapComponent = parts[id]
	var points: Array[Vector3] = []
	if bolt >= 0:
		points.append(part.bolts[bolt].global_position)
	else:
		# A frame's middle is often inside something, so also aim at its sides and corners.
		for child in part.get_children():
			if child is CollisionShape3D and not child.disabled:
				points.append(child.global_position)
		for x: float in [-0.46, 0.0, 0.46]:
			for y: float in [-0.46, 0.0, 0.46]:
				for z: float in [-0.46, 0.0, 0.46]:
					points.append(part.to_global(Vector3(x, y, z) * part.data.size))
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.get_node("Collider").shape
	query.collision_mask = player.collision_mask
	var space := player.get_world_3d().direct_space_state
	for point: Vector3 in points:
		for radius: float in distances:
			for step in 16:
				var spot := point + Vector3.FORWARD.rotated(Vector3.UP, step * TAU / 16) * radius
				spot.y = 0.01
				query.transform.origin = spot + player.get_node("Collider").position
				if not space.intersect_shape(query, 1).is_empty():
					continue
				player.global_position = spot
				look(point)
				if tool.target == part and (bolt < 0 or tool.bolt_index == bolt):
					return true
	return false

# By hand with E once it is free.
func _take(id: String) -> bool:
	var part: ScrapComponent = parts[id]
	if _reach(id):
		press_e()
	if line.held != id:
		game.town.pick_up(part)
	return line.held == id

# What was emptied from the tank still counts, so a sum taken across it stays whole.
func _scrap_total() -> int:
	return state.refined.metal * ScrapLine.SCRAP_PER_INGOT + line.scrap + _emptied

# Keep mixed previews from filling the tank before the next load.
func _make_tank_space(scrap: int) -> void:
	if line.storage_blocker_for(scrap):
		_emptied += line.scrap
		line.scrap = 0

# Take the load where it belongs, and check that it pays once. Returns what it should pay.
func _dispose(entry: Dictionary, id: String) -> int:
	var part: ScrapComponent = parts[id]
	var title: String = "%s: %s" % [entry.name, part.data.key]
	# The tank is emptied when the next load would not fit. Its limit is checked in smelter.gd.
	if not line.waste_destination(id):
		_make_tank_space(ScrapLine.scrap_for(part.data))
	var before := _scrap_total()
	if line.is_valuable(id):
		check(not game.town.use_machine("Recycler") and line.held == id and _scrap_total() == before,
				title + " is kept whole and the Recycler refuses it")
		if entry.name == "water_pump" or (part.data.get("vehicle_part", "") == "battery_pack"
				and entry.name in Devices.HOME_BATTERIES):
			var rack: WorkshopRack = game.town.component_rack
			for row: float in WorkshopRack.Slots.HEIGHTS:
				for x: float in [-0.5, 0.5]:
					if line.held == id:
						rack.store(game.town, {"collider": rack, "position": rack.to_global(Vector3(x, row, 0.4))})
			check(line.racked_parts.has(id) and line.dropped.has(id) and not line.hands_full()
				and part.get_parent() == rack and id not in line.ready and not line.accept_component(id),
				title + " keeps its original identity and has one stored owner")
			if line.racked_parts.has(id):
				check(game.town.pick_up(part), title + " can be taken back off the rack")
		check(game.town.drop_at(Vector3(-24 + line.dropped.size() % 20, 0.4, -99)) and line.dropped.has(id),
				title + " has one place after it is set down")
		part.hide()
		return 0
	var expected := ScrapLine.scrap_for(part.data)
	if line.waste_destination(id):
		var refused: bool = not game.town.use_machine("Recycler") and line.held == id
		game.use_station(game.get_node("Crawler/Compactor"))
		check(refused and line.held.is_empty() and _scrap_total() == before and expected == 0,
				title + " is pressed and pays nothing")
	else:
		game.town.scrapper.snap(true)
		game.use_station(game.get_node("Crawler/Recycler"))
		var loaded: bool = line.shredding == id
		line.advance(30)
		line.advance(60)
		check(loaded and line.shredding.is_empty() and expected > 0 and _scrap_total() - before == expected,
				"%s pays its %d scrap" % [title, expected])
	var after := _scrap_total()
	check(not game.town.pick_up(part) and not line.accept_component(id) and not line.dispose_waste("Compactor")
			and not line.hands_full() and not part.is_visible_in_tree() and _scrap_total() == after,
			title + " cannot be paid again")
	return expected

func _check_holder_locked(entry: Dictionary) -> void:
	var holder: String = entry.get("holder", "")
	if not holder:
		return
	if entry.kind == "ware":
		check(line.blocker(holder) == "Take the load off the top first", entry.name + " locks what it stands on")
	else:
		check(not line.blocker(holder, 0).is_empty(), entry.name + " holds its wall")

func _check_holder_free(entry: Dictionary) -> void:
	var holder: String = entry.get("holder", "")
	if not holder:
		return
	if entry.kind == "ware":
		check(line.loaded_part(line.catalog[holder].object_id).is_empty(), entry.name + " leaves its unit free")
	else:
		check(line.blocker(holder, 0).is_empty(), entry.name + " leaves its wall free")

func _blockers(left: Array) -> Array:
	return left.map(func(id: String) -> String: return "%s (%s)" % [parts[id].data.key, line.blocker(id)])

# Carried whole and set down again the other way up, with E, T and the drop.
func _turn_over(entry: Dictionary, left: Array, drop_at := Vector3.INF) -> bool:
	var id := left[0] as String
	var object: String = parts[id].data.object_id
	var origin: Vector3 = parts[id].data.origin
	if _reach(id):
		press_e()
	if line.held_device != object and not (line.held_device.is_empty() and game.town.pick_up_device(parts[id])):
		check(false, entry.name + " can be carried")
		return false
	var flipped: bool = line.device_flips.has(object)
	select_key(KEY_T)
	if drop_at.is_finite():
		origin = drop_at
	var done := false
	# Where it stood, or else just in front of the row.
	for shift: float in [0.0, -1.0, -2.0]:
		var goal := Vector3(origin.x, 0, origin.z + shift)
		player.global_position = goal + Vector3(0, 0.01, -1.4)
		look(goal + Vector3.UP * 0.4)
		if game.town.drop_at(goal):
			done = true
			break
	await physics_frame
	await physics_frame
	check(done and line.held_device.is_empty() and line.device_flips.has(object) != flipped,
			entry.name + " is turned over and set down")
	return done

func _check_appliance_fronts() -> void:
	for key: String in APPLIANCE_FRONTS:
		var catalog := {}
		var recipe := Pieces.Devices.recipe(key)
		recipe.mount(catalog, "sample", Vector3(8, 0, -3), PI / 2)
		for pair: Array in APPLIANCE_FRONTS[key]:
			var first: Dictionary = catalog["sample/" + pair[0]]
			var second: Dictionary = catalog["sample/" + pair[1]]
			var offset: float = pair[2]
			var label := "%s %s and %s front planes" % [key.capitalize(), pair[0], pair[1]]
			var depth := _catalog_front(first) - _catalog_front(second)
			check(absf(depth - offset) <= FRONT_TOLERANCE, "%s keep the intended %.0f mm offset" % [label, offset * 1000.0])
			if pair.size() == 5:
				var rendered := _art_front(first, pair[3]) - _art_front(second, pair[4])
				check(absf(rendered - offset) <= FRONT_TOLERANCE,
					"%s rendered skins keep the intended %.0f mm offset" % [label, offset * 1000.0])

func _catalog_front(spec: Dictionary) -> float:
	var normal: Vector3 = spec.object_basis.z
	var front: Vector3 = spec.center - spec.origin + spec.basis.z * (spec.size.z * 0.5)
	return front.dot(normal)

func _art_front(spec: Dictionary, skin: String) -> float:
	var model := Node3D.new()
	var body := ModularObject.build_art(model, spec)
	var mesh := body.get_node_or_null(skin) as MeshInstance3D
	var depth := INF
	if mesh:
		var cabinet := Transform3D(spec.object_basis, spec.origin).affine_inverse()
		var mount := Transform3D(spec.basis, spec.center)
		depth = (cabinet * mount * body.transform * mesh.transform * mesh.get_aabb()).end.z
	model.free()
	return depth

func _laundry_alignment(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	var title: String = entry.name.capitalize()
	var door := parts[prefix + "door"] as ScrapComponent
	var front := parts[prefix + "front"] as ScrapComponent
	var drum := parts[prefix + "drum"] as ScrapComponent
	var console := parts[prefix + "console"] as ScrapComponent
	var axis := Vector2(door.global_position.x, door.global_position.y)
	var opening := front.to_global(Vector3(0, front.data.porthole.height, 0))
	check(absf(axis.y - door.data.origin.y - 0.415) < 0.0005
		and Vector2(opening.x, opening.y).distance_to(axis) < 0.0005
		and Vector2(drum.global_position.x, drum.global_position.y).distance_to(axis) < 0.0005,
		"%s front opening and drum mount share the door's 0.415 m axis" % title)
	var details := {
		door: ["ChromePorthole", "SmokedGlass", "DoorSeal"],
		front: ["DrumBellows"],
		drum: ["DrumMouth", "Basket", "BasketBack", "PulleyRim"],
	}
	for part: ScrapComponent in details:
		for label: String in details[part]:
			var mesh := part.shell.find_child(label, true, false) as MeshInstance3D
			var center := mesh.to_global(mesh.get_aabb().get_center()) if mesh else Vector3.INF
			check(Vector2(center.x, center.y).distance_to(axis) < 0.0005,
				"%s %s is centered on the axis within 0.5 mm" % [title, label])
	var tub := drum.shell.get_node_or_null("TubFace") as MeshInstance3D
	var finish: ShaderMaterial = tub.material_override as ShaderMaterial if tub else null
	check(finish != null and is_zero_approx(finish.get_shader_parameter("opening_y")),
		"%s tub coating uses the centered opening" % title)
	var rim := door.shell.find_child("ChromePorthole", true, false) as MeshInstance3D
	var rim_top := (rim.global_transform * rim.get_aabb()).end.y if rim else INF
	check(console.global_position.y - console.data.size.y * 0.5 - rim_top >= 0.010,
		"%s chrome ring clears the control strip by at least 10 mm" % title)
	for i in door.bolts.size():
		var receiver := front.shell.get_node_or_null("HingeSocket%d" % i) as Node3D
		var bolt := door.bolts[i].global_position
		check(receiver != null and Vector2(receiver.global_position.x, receiver.global_position.y)
			.distance_to(Vector2(bolt.x, bolt.y)) < 0.0005, "%s hinge %d meets the front seat" % [title, i])
	_laundry_clearances(prefix, drum, title)

func _laundry_clearances(prefix: String, drum: ScrapComponent, title: String) -> void:
	var pose := Transform3D(drum.data.object_basis, drum.data.origin).affine_inverse()
	var motor := parts[prefix + "motor"] as ScrapComponent
	var loads: Array[ScrapComponent] = [motor]
	if parts.has(prefix + "pump"):
		loads.append(parts[prefix + "pump"])
	for part: ScrapComponent in loads:
		var size: Vector3 = part.data.size
		var bounds := pose * part.global_transform * AABB(-size * 0.5, size)
		check(bounds.position.x > -0.461 and bounds.end.x < 0.461,
			"%s %s fits between the inner side-panel faces" % [title, part.data.key])
	var pinion := motor.shell.get_node_or_null("DrivePinion") as MeshInstance3D
	var belt := drum.shell.get_node_or_null("DriveBelt") as MeshInstance3D
	var travel: Vector3 = drum.data.drive_offset
	var drop := Vector2(travel.x, travel.y).length()
	var driven := belt.to_global(Vector3(0, -drop, -0.424)) if belt else Vector3.INF
	check(pinion != null and pinion.global_position.distance_to(driven) < 0.001,
		"%s belt reaches the motor pinion within 1 mm" % title)

func _dryer_details(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	var keys: Array[String] = []
	var fasteners := 0
	var scrap := 0
	var intact: Array[String] = []
	for id: String in entry.ids:
		var spec: Dictionary = line.catalog[id]
		keys.append(spec.key)
		fasteners += spec.bolts
		if line.is_valuable(id):
			intact.append(spec.key)
		else:
			scrap += ScrapLine.scrap_for(spec)
	intact.sort()
	check(keys.size() == 12 and fasteners == 36 and scrap == 90
		and intact == ["board", "heating_element", "motor"] and "pump" not in keys,
		"Dryer retains twelve loads, 36 fasteners, three intact components and 90 scrap")
	var door := parts[prefix + "door"] as ScrapComponent
	var pull := door.shell.get_node_or_null("ChromePull") as Node3D
	check(door.bolts.size() == 2 and door.bolts[0].position.x > 0 and door.bolts[1].position.x > 0
		and pull != null and pull.position.x < 0, "Dryer hinge seats and pull are mirrored")
	var attachments := {
		"console": ["DryBadge", "ConsoleSocket"],
		"front": ["LintGrille", "RecessedLintFilter"],
		"drum": ["HotAirDiffuser", "DrumReturnScreen"],
		"base": ["DrumCradle", "BoardTray", "LogicRibbon", "PowerWire0", "PowerClip",
			"ConsolePlug", "SupplyStay", "ExhaustShoeStay"],
	}
	for key: String in attachments:
		var part := parts[prefix + key] as ScrapComponent
		for detail: String in attachments[key]:
			check(part.shell.find_child(detail, true, false) != null,
				"Dryer %s stays attached to %s" % [detail, key])
	var frame := parts[prefix + "base"] as ScrapComponent
	for joint: Array in [
		["heating_element", "OutletCollar", "HeaterDock", Vector3.UP],
		["drum", "DrumSupplyPort", "DrumSupplyDock", Vector3.BACK],
		["drum", "DrumExhaustPort", "DrumExhaustDock", Vector3.FORWARD],
		["front", "FilterInlet", "FilterDock", Vector3.BACK],
	]:
		var part := parts[prefix + joint[0]] as ScrapComponent
		var port := part.shell.find_child(joint[1], true, false) as Node3D
		var dock := frame.shell.find_child(joint[2], true, false) as Node3D
		var direction: Vector3 = joint[3]
		# The two 9 mm flanges meet at their faces instead of sharing a center.
		check(port != null and dock != null
			and (frame.to_local(port.global_position) - frame.to_local(dock.global_position))
				.distance_to(direction * 0.009) < 0.001,
			"Dryer %s meets %s face to face" % [joint[1], joint[2]])
	check(line.catalog[prefix + "heating_element"].requires == [prefix + "top"]
		and line.catalog[prefix + "motor"].requires == [prefix + "rear"],
		"Dryer heater comes out through the top and the motor through the rear")

func _dishwasher_details(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	var fasteners := 0
	var scrap := 0
	var intact: Array[String] = []
	for id: String in entry.ids:
		var spec: Dictionary = line.catalog[id]
		fasteners += spec.bolts
		if line.is_valuable(id):
			intact.append(spec.key)
		else:
			scrap += ScrapLine.scrap_for(spec)
	intact.sort()
	check(entry.ids.size() == 11 and fasteners == 30 and scrap == 70
		and intact == ["board", "heating_element", "motor", "pump"],
		"Dishwasher retains eleven loads, 30 fasteners, four intact components and 70 scrap")
	for key: String in ["motor", "pump", "heating_element"]:
		check(line.catalog[prefix + key].requires == [prefix + "rear"], "Dishwasher " + key + " uses rear service access")
	check(line.catalog[prefix + "board"].requires == [prefix + "top"], "Dishwasher board lifts through the lid")

	var door := parts[prefix + "door"] as ScrapComponent
	var pull := door.shell.get_node_or_null("ChromePull") as MeshInstance3D
	var panel := door.shell.get_node_or_null("EnamelDoor") as MeshInstance3D
	check(panel != null and panel.get_aabb().size.y > 0.66 and door.shell.get_node_or_null("EnamelHeader") == null,
		"Dishwasher has a continuous cream door face")
	check(pull != null and door.shell.has_node("PullMountLeft") and door.shell.has_node("PullMountRight"),
		"Dishwasher pull is attached by both mounts")
	if pull:
		var bounds := pull.transform * pull.get_aabb()
		var width: float = bounds.size.x / door.data.size.x
		var face: float = door.data.size.z * 0.5
		var clearance := INF
		var mesh_vertices: PackedVector3Array = pull.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for vertex in mesh_vertices:
			var at := pull.transform * vertex
			if absf(at.x) < 0.12:
				clearance = minf(clearance, at.z - face)
		check(width > 0.56 and width < 0.65 and absf(bounds.get_center().x) < 0.001 and clearance > 0.03 and clearance < 0.06,
			"Dishwasher pull is centered, spans about 60 percent of the door, and has finger clearance")
	var seated: bool = door.bolts.size() == 2 and door.data.points == PackedVector2Array([Vector2(-0.435, -0.28), Vector2(0.435, -0.28)])
	for bolt: Node3D in door.bolts:
		seated = seated and bolt.position.z + door.data.hardware.height * 0.5 + 0.002 < door.data.size.z * 0.5
	check(seated, "Dishwasher lower hinge bolts sit below the enamel face")

	var frame := parts[prefix + "base"] as ScrapComponent
	var tub := frame.shell.get_node("Chassis/StainlessTub") as Node3D
	var lower := tub.get_node("LowerBasket") as Node3D
	var upper := tub.get_node("UpperBasket") as Node3D
	for basket: Node3D in [lower, upper]:
		var slide := basket.get_node("BasketSlide") as MeshInstance3D
		var roller := basket.get_node("BasketRoller") as MeshInstance3D
		check(absf(slide.get_aabb().end.y + slide.position.y - (roller.position.y - roller.get_aabb().end.z)) < 0.007,
			"Dishwasher %s rollers sit on their slides" % basket.name)
	var arm := tub.get_node("SprayAndFilter/LowerSprayArm") as Node3D
	check(lower.position.y > arm.position.y + arm.get_parent().position.y + 0.05 and upper.position.y - lower.position.y > 0.25,
		"Dishwasher spray arm clears the lower basket and both racks have vertical room")
	var bay := frame.shell.get_node("Chassis/RearServiceBay") as Node3D
	for port: Array in [
		["SumpToVolute", "SumpHousing", "CirculationInlet"],
		["VoluteToHeater", "CirculationOutlet", "JacketUnion"],
		["HeaterToSprayFeed", "JacketUnion", "TubFeedUnion"],
		["SumpToDrainPump", "SumpHousing", "DrainPumpPickup"],
		["PumpToDrainFitting", "DrainPumpDischarge", "BulkheadUnion"],
		["FreshWaterFeed", "BulkheadUnion", "InletValve"],
	]:
		check(bay.get_node_or_null(port[0]) != null and bay.get_node_or_null(port[1]) != null and bay.get_node_or_null(port[2]) != null,
			"Dishwasher %s has a fitting at each end" % port[0])
	var console := parts[prefix + "console"] as ScrapComponent
	var cabinet_pose := Transform3D(console.data.object_basis, console.data.origin).affine_inverse()
	var fascia := console.shell.get_node("EnamelFascia") as MeshInstance3D
	var panel_bounds := cabinet_pose * panel.global_transform * panel.get_aabb()
	var fascia_bounds := cabinet_pose * fascia.global_transform * fascia.get_aabb()
	check(absf(fascia_bounds.end.z - panel_bounds.end.z) <= FRONT_TOLERANCE
		and absf(fascia_bounds.end.z - 0.500) <= FRONT_TOLERANCE,
		"Mounted dishwasher enamel faces are flush at 0.500 m")
	for side: String in ["Left", "Right"]:
		var bracket := frame.shell.get_node("Chassis/ConsoleBracket" + side) as MeshInstance3D
		var sleeve := console.shell.get_node("ConsoleBoltSleeve" + side) as MeshInstance3D
		var bracket_bounds := cabinet_pose * bracket.global_transform * bracket.get_aabb()
		var sleeve_bounds := cabinet_pose * sleeve.global_transform * sleeve.get_aabb()
		check(bracket_bounds.intersects(sleeve_bounds),
			"Dishwasher fascia's %s bolt sleeve meets its cabinet bracket" % side.to_lower())
	var socket := console.shell.get_node("FasciaSocket") as Node3D
	var plug := frame.shell.get_node("Chassis/BoardBay/ConsoleLogicPlug") as Node3D
	check(socket.global_position.distance_to(plug.global_position) < 0.014,
		"Dishwasher ribbon plugs into the detachable console")

func _oven_details(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	var fasteners := 0
	var scrap := 0
	var intact: Array[String] = []
	for id: String in entry.ids:
		var spec: Dictionary = line.catalog[id]
		fasteners += spec.bolts
		if line.is_valuable(id):
			intact.append(spec.key)
		else:
			scrap += ScrapLine.scrap_for(spec)
	intact.sort()
	check(entry.ids.size() == 9 and fasteners == 24 and scrap == 70 and intact == ["board", "heating_element"],
		"Oven retains nine loads, 24 fasteners, two intact components and 70 scrap")
	check(line.catalog[prefix + "board"].requires == [prefix + "top"]
		and line.catalog[prefix + "heating_element"].requires == [prefix + "rear"]
		and line.catalog[prefix + "base"].requires.size() == 8,
		"Oven board lifts through the cooktop, heater has rear access, and frame comes off last")

	var door := parts[prefix + "door"] as ScrapComponent
	var console := parts[prefix + "console"] as ScrapComponent
	var cooktop := parts[prefix + "top"] as ScrapComponent
	var rear := parts[prefix + "rear"] as ScrapComponent
	var frame := parts[prefix + "base"] as ScrapComponent
	var chassis := frame.shell.get_node("Chassis") as Node3D
	var cabinet := chassis.global_transform.affine_inverse()
	var fascia := console.shell.get_node("EnamelFascia") as MeshInstance3D
	var fascia_bounds := cabinet * fascia.global_transform * fascia.get_aabb()
	var panel := door.shell.get_node("EnamelDoor") as MeshInstance3D
	var panel_bounds := cabinet * panel.global_transform * panel.get_aabb()
	check(absf(panel_bounds.end.z - fascia_bounds.end.z) <= FRONT_TOLERANCE
		and absf(panel_bounds.end.z - 0.500) <= FRONT_TOLERANCE,
		"Oven's continuous enamel door sits flush with its control panel")
	_oven_door_press(door, panel)
	for side: String in ["Left", "Right"]:
		check(_oven_mesh_contact(chassis.get_node("FasciaBracket" + side), console.shell.get_node("FasciaSleeve" + side)),
			"Oven " + side.to_lower() + " fascia sleeve meets its support bracket")
		check(_oven_mesh_contact(chassis.get_node("DoorHingeSeat" + side), door.shell.get_node("HingeLeaf" + side)),
			"Oven " + side.to_lower() + " hinge leaf meets its frame seat")
	var recessed: bool = door.bolts.size() == 2 and door.data.points == PackedVector2Array([Vector2(-0.435, -0.28), Vector2(0.435, -0.28)])
	for bolt: Node3D in door.bolts:
		recessed = recessed and bolt.position.z + door.data.hardware.height * 0.5 < door.data.size.z * 0.5 - 0.002
	check(recessed, "Oven has two recessed lower hinge bolts")
	var glass := door.shell.get_node("SmokedGlass") as MeshInstance3D
	var tint := glass.material_override as StandardMaterial3D
	check(glass.get_aabb().size.x > 0.68 and tint.albedo_color.a > 0.10 and tint.albedo_color.a < 0.40,
		"Oven has a large smoked window with a view into the cavity")
	var pull := door.shell.get_node("ChromePull") as MeshInstance3D
	var clearance := INF
	var vertices: PackedVector3Array = pull.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for vertex: Vector3 in vertices:
		var point := pull.transform * vertex
		if absf(point.x) < 0.15:
			clearance = minf(clearance, point.z - door.data.size.z * 0.5)
	check(clearance > 0.038 and clearance < 0.057
		and _oven_mesh_contact(pull, door.shell.get_node("PullMountLeft"))
		and _oven_mesh_contact(pull, door.shell.get_node("PullMountRight")),
		"Oven chrome pull meets both mounts and leaves finger clearance")

	var plates := cooktop.shell.find_children("CastPlate", "MeshInstance3D", true, false)
	var small := 0
	var large := 0
	for plate: MeshInstance3D in plates:
		var diameter := plate.get_aabb().size.x
		small += int(absf(diameter - 0.260) < 0.001)
		large += int(absf(diameter - 0.338) < 0.001)
	check(plates.size() == 4 and small == 2 and large == 2,
		"Oven cooktop has four cast rings in two sizes")
	check(console.shell.find_children("OrangePointer", "MeshInstance3D", true, false).size() == 4
		and console.shell.has_node("ClockGlass"), "Oven fascia has a clock and four orange selector pointers")

	var cavity := chassis.get_node("OvenCavity") as Node3D
	var gasket := cavity.get_node("DoorGasket") as MeshInstance3D
	var gasket_bounds := cabinet * gasket.global_transform * gasket.get_aabb()
	check(absf(gasket_bounds.end.z - (0.500 - door.data.size.z)) < 0.011,
		"Oven door closes onto the cavity gasket")
	for rack: String in ["LowerRack", "UpperRack"]:
		var runners := cavity.get_node(rack + "Runners") as Node3D
		var rack_body := cavity.get_node(rack) as Node3D
		var runner := runners.get_node("Runner") as MeshInstance3D
		var runner_top := runner.position.y + runner.get_aabb().end.y
		var supports := rack_body.find_children("*", "MeshInstance3D", false, false)
		check(supports.any(func(mesh: MeshInstance3D) -> bool:
			var bounds := mesh.transform * mesh.get_aabb()
			return absf(bounds.position.y - runner_top) <= FRONT_TOLERANCE and bounds.end.x < -0.36),
			"Oven " + rack.to_snake_case().replace("_", " ") + " rests on its runners")
	var fan := cavity.get_node("ConvectionFan") as Node3D
	var hub := fan.get_node("FanHub") as MeshInstance3D
	var rim := fan.get_node("GrilleRim") as MeshInstance3D
	check(hub.position.z + hub.get_aabb().end.y < rim.position.z + 0.012
		and fan.get_node("ProtectiveGrille").get_child_count() == 11, "Oven convection fan sits behind its protective grille")

	var bay := chassis.get_node("BoardBay") as Node3D
	var board := parts[prefix + "board"] as ScrapComponent
	var tray := bay.get_node("BoardTray") as MeshInstance3D
	var tray_bounds := cabinet * tray.global_transform * tray.get_aabb()
	var board_underside := cabinet * board.to_global(Vector3.FORWARD * (board.data.size.z * 0.5))
	check(absf(tray_bounds.end.y - board_underside.y) <= FRONT_TOLERANCE,
		"Oven motherboard rests on the raised tray")
	for pair: Array in [
		[bay.get_node("ConsoleLogicPlug"), console.shell.get_node("FasciaSocket")],
		[bay.get_node("CooktopPowerDock"), cooktop.shell.get_node("CooktopSocket")],
		[bay.get_node("RearSocketDock"), rear.shell.get_node("PowerInletMatingPlug")],
	]:
		check(_oven_mesh_contact(pair[0], pair[1]), "Oven " + str(pair[0].name) + " reaches its removable socket")
	var heater := parts[prefix + "heating_element"] as ScrapComponent
	for side: int in [-1, 1]:
		var suffix := "Upper" if side > 0 else "Lower"
		var service := chassis.get_node("RearServiceBay") as Node3D
		var plug := service.get_node("HeaterTerminal" + suffix) as Node3D
		var pin := heater.to_global(Vector3(-side * 0.150, side * 0.046, heater.data.size.z * 0.5 - 0.009))
		check(plug.global_position.distance_to(pin) < 0.010 and cavity.has_node(suffix + "Element/SheathedLoop")
			and service.has_node("ElementDock%d0" % (side + 1)) and service.has_node("ElementDock%d2" % (side + 1)),
			"Oven " + suffix.to_lower() + " element connects through ceramic docks to the rear heater")

func _countertop_oven_details(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	var fasteners := 0
	var scrap := 0
	var intact: Array[String] = []
	for id: String in entry.ids:
		var spec: Dictionary = line.catalog[id]
		fasteners += spec.bolts
		if line.is_valuable(id):
			intact.append(spec.key)
		else:
			scrap += ScrapLine.scrap_for(spec)
	intact.sort()
	check(entry.ids.size() == 9 and fasteners == 24 and scrap == 70 and intact == ["board", "heating_element"],
		"Countertop oven retains nine loads, 24 fasteners, two intact components and 70 scrap")
	check(line.catalog[prefix + "board"].requires == [prefix + "top"]
		and line.catalog[prefix + "heating_element"].requires == [prefix + "rear"]
		and line.catalog[prefix + "base"].requires.size() == 8,
		"Countertop oven has independent top and rear access and a frame that comes off last")
	check(_bounds(entry.ids).size.is_equal_approx(Vector3(1, 0.66, 0.50)),
		"Countertop cabinet keeps its 1 m by 0.5 m footprint and 0.66 m height")

	var door := parts[prefix + "door"] as ScrapComponent
	var console := parts[prefix + "console"] as ScrapComponent
	var lid := parts[prefix + "top"] as ScrapComponent
	_countertop_oven_lid(lid)
	var rear := parts[prefix + "rear"] as ScrapComponent
	var frame := parts[prefix + "base"] as ScrapComponent
	var chassis := frame.shell.get_node("Chassis") as Node3D
	var panel := door.shell.get_node("EnamelDoor") as MeshInstance3D
	var glass := door.shell.get_node("SmokedGlass") as MeshInstance3D
	var gasket := door.shell.get_node("WindowGasket") as MeshInstance3D
	var front := panel.get_aabb().end.z
	var arrays := panel.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	check(_oven_press_is_continuous(door, panel, vertices, indices),
		"Countertop door has one stamped enamel skin with no unwelded front seams")
	check(_oven_door_depth(vertices, indices, Vector2.ZERO) == -INF
		and _oven_door_depth(vertices, indices, Vector2(0.340, 0.052)) == -INF
		and absf(_oven_door_depth(vertices, indices, Vector2(0.383, 0.093)) - front) <= FRONT_TOLERANCE
		and (gasket.transform * gasket.get_aabb()).end.z < front - 0.003
		and (glass.material_override as StandardMaterial3D).albedo_color.a < 0.40,
		"Countertop window has a rounded open cutout, recessed gasket and smoked glass")
	for point: Vector2 in door.data.points:
		var inward := Vector2(-signf(point.x), 0).rotated(0.36)
		var lip := front - _oven_door_depth(vertices, indices, point + inward * 0.023)
		check(_oven_door_depth(vertices, indices, point + inward * 0.020) == -INF and lip > 0.005 and lip < 0.013,
			"Countertop hinge well leaves the bolt bore clear through a rolled lip")
	for side: String in ["Left", "Right"]:
		check(_oven_mesh_contact(chassis.get_node("DoorHingeSeat" + side), door.shell.get_node("HingeLeaf" + side))
			and _oven_mesh_contact(chassis.get_node("FasciaBracket" + side), console.shell.get_node("FasciaSleeve" + side))
			and _oven_mesh_contact(door.shell.get_node("ChromePull"), door.shell.get_node("PullMount" + side)),
			"Countertop door, controls and chrome pull engage their " + side.to_lower() + " mounts")
	var recessed := door.bolts.size() == 2
	for bolt: Node3D in door.bolts:
		recessed = recessed and bolt.position.z + door.data.hardware.height * 0.5 < front - 0.002
	check(recessed, "Countertop door has two recessed bottom hinge bolts")
	check(console.shell.find_children("OrangePointer", "MeshInstance3D", true, false).size() == 2
		and console.shell.find_children("ModeButton*", "Node3D", true, false).size() == 3
		and console.shell.has_node("ClockGlass") and lid.shell.find_children("LidLouvre*", "MeshInstance3D", false, false).size() == 4,
		"Countertop oven has two rotary controls, three cooking buttons, a timer and four lid louvres")

	var cavity := chassis.get_node("OvenCavity") as Node3D
	var rack := cavity.get_node("WireRack") as Node3D
	var levels := cavity.find_children("RackLevel*", "Node3D", false, false)
	check(levels.size() == 3 and levels.all(func(level: Node3D) -> bool:
		return level.has_node("RunnerLeft") and level.has_node("RunnerRight"))
		and cavity.find_children("WireRack", "Node3D", false, false).size() == 1
		and levels[0].position.y == rack.position.y
		and cavity.has_node("ConvectionFan/ProtectiveGrille")
		and cavity.has_node("LowerElement/SheathedLoop") and cavity.has_node("UpperElement/SheathedLoop")
		and chassis.find_children("RubberFoot*", "MeshInstance3D", false, false).size() == 4,
		"Countertop oven has one rack on supported runners, a guarded fan, two heater loops and four feet")
	var back := cavity.get_node("EnamelRearLiner") as MeshInstance3D
	var back_box := back.transform * back.get_aabb()
	var back_finish := back.material_override as ShaderMaterial
	check(back_box.position.x < -0.400 and back_box.end.x > 0.400
		and back_box.position.y < 0.077 and back_box.end.y > 0.361
		and back_finish != null and back_finish.shader == Geo.CORROSION_TWO_SIDED,
		"Countertop fixed rear wall reaches the liner seats and remains visible with the rear cover off")
	var rear_bay := chassis.get_node("RearServiceBay") as Node3D
	var board_bay := chassis.get_node("BoardBay") as Node3D
	check(_oven_mesh_contact(rear_bay.get_node("RearSocketDock"), rear.shell.get_node("PowerInletMatingPlug"))
		and _oven_mesh_contact(board_bay.get_node("ConsoleLogicPlug"), console.shell.get_node("FasciaSocket"))
		and rear_bay.has_node("HeaterTerminalUpper") and rear_bay.has_node("HeaterTerminalLower")
		and rear_bay.has_node("MainsLead0") and board_bay.has_node("LogicRibbon"),
		"Countertop service wiring meets the removable fascia and power inlet and reaches both heater terminals")

func _countertop_oven_lid(lid: ScrapComponent) -> void:
	var skin := lid.shell.get_node("EnameledLid") as MeshInstance3D
	var arrays := skin.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var face := skin.get_aabb().end.z
	check(is_equal_approx(_oven_door_depth(vertices, indices, Vector2(0, -0.10)), face)
		and is_equal_approx(_oven_door_depth(vertices, indices, Vector2(0.36, 0.12)), face)
		and _oven_door_depth(vertices, indices, Vector2(0, 0.12)) == -INF,
		"Countertop lid covers the service bay around its open vent")

func _check_appliance_sheets(entry: Dictionary) -> void:
	var key: String = entry.name
	var prefix: String = entry.id + "/"
	if APPLIANCE_SHEETS.has(key):
		var copies := Geo.group(game.town, Vector3.ZERO, "CleanSheetCheck")
		var clean_parts := {}
		for sheet: Array in APPLIANCE_SHEETS[key]:
			var id: String = prefix + sheet[0]
			if not clean_parts.has(id):
				clean_parts[id] = Stage.clean_copy(copies, line, id)
			var weathered := _sheet_finish(parts[id], sheet[1])
			var clean := _sheet_finish(clean_parts[id], sheet[1])
			check(weathered != null and clean != null and _is_rusted(weathered) and not _is_rusted(clean)
				and ((weathered.shader == Geo.CORROSION_TWO_SIDED and clean.shader == Geo.ENAMEL_TWO_SIDED)
					or (weathered.shader == Geo.PRESSED_STEEL_TWO_SIDED and clean.shader == Geo.PRESSED_STEEL_TWO_SIDED)),
				"%s %s renders on both sides in clean and weathered finishes" % [key, sheet[1]])
		copies.free()
	if key in Devices.HOME_BATTERIES:
		key = "home_battery"
	if CLOSED_APPLIANCE_COVERS.has(key):
		var cover: Array = CLOSED_APPLIANCE_COVERS[key]
		var id: String = entry.ids.front() if key == "indoor_ac" else prefix + cover[0]
		var part := parts[id] as ScrapComponent
		var skin := part.shell.find_child(cover[1], true, false) as MeshInstance3D
		check(skin != null and _has_closed_faces(skin.mesh, cover[2]),
			"%s %s has separate outward-facing surfaces on both sides" % [entry.name, cover[1]])

func _sheet_finish(part: ScrapComponent, label: String) -> ShaderMaterial:
	var sheet := part.shell.find_child(label, true, false) as MeshInstance3D
	return sheet.get_active_material(0) as ShaderMaterial if sheet != null else null

func _has_closed_faces(mesh: Mesh, sample: Vector2) -> bool:
	var faces := mesh.get_faces()
	var front := -INF
	var back := INF
	var from := Vector3(sample.x, sample.y, mesh.get_aabb().end.z + 1.0)
	for i in range(0, faces.size(), 3):
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		var hit: Variant = Geometry3D.ray_intersects_triangle(from, Vector3.FORWARD, a, b, c)
		if hit is Vector3:
			# Clockwise triangles face the camera in Godot.
			if (b - a).cross(c - a).z < 0.0:
				front = maxf(front, hit.z)
			else:
				back = minf(back, hit.z)
	return front > back + 0.001

func _countertop_oven_underside(entry: Dictionary, finish: String, mounted: Dictionary) -> void:
	if not pictures:
		return
	var prefix: String = entry.id + "/"
	var lid := mounted[prefix + "top"] as ScrapComponent
	var door := mounted[prefix + "door"] as ScrapComponent
	var console := mounted[prefix + "console"] as ScrapComponent
	# Show the same access as after removing the door and fascia, with the lid still attached.
	door.hide()
	console.hide()
	var at := lid.global_position
	await _view("countertop_oven_00_" + finish + "_lid_underside",
		at + Vector3(-0.10, -0.26, -0.91), at + Vector3(0, -0.08, -0.025))
	door.show()
	console.show()

func _air_conditioner_details(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	var fasteners := 0
	var scrap := 0
	var intact: Array[String] = []
	for id: String in entry.ids:
		var spec: Dictionary = line.catalog[id]
		fasteners += spec.bolts
		if line.is_valuable(id):
			intact.append(spec.key)
		else:
			scrap += ScrapLine.scrap_for(spec)
	intact.sort()
	check(entry.ids.size() == 10 and fasteners == 29 and scrap == 70 and intact == ["board", "compressor", "motor"],
		"Air conditioner has ten loads, 29 fasteners, 70 scrap and three intact components")
	check(_bounds(entry.ids).size.is_equal_approx(Vector3(1, 0.76, 0.5))
		and line.catalog[prefix + "chassis"].requires.size() == 9,
		"Air conditioner retains its envelope and the frame comes off last")
	for route: Array in [["grille", "fan"], ["top", "board"], ["cover", "compressor"]]:
		check(line.catalog[prefix + route[0]].requires.is_empty()
			and line.catalog[prefix + route[1]].requires == [prefix + route[0]],
			"Air conditioner %s gives independent access to %s" % route)
	check(line.catalog[prefix + "motor"].requires == [prefix + "fan"]
		and line.catalog[prefix + "coil"].requires == [prefix + "top", prefix + "compressor"],
		"The fan stays ahead of the motor and the coil comes out behind the lid and compressor")

	var front: Node3D = parts[prefix + "grille"].shell
	var skin := front.get_node_or_null("PressedEnamelFront") as MeshInstance3D
	if skin:
		var arrays := skin.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		check(_oven_door_depth(vertices, indices, Vector2(-0.21, 0.008)) == -INF
			and _oven_door_depth(vertices, indices, Vector2(0.30, 0.13)) > 0.013
			and front.has_node("WireGuard/ConcentricWire") and front.has_node("SolBadge"),
			"The one-piece enamel pressing has an open round throat behind the wire guard and Sol badge")
	else:
		check(false, "The front has a one-piece enamel pressing")
	var fan: Node3D = parts[prefix + "fan"].shell
	var motor: Node3D = parts[prefix + "motor"].shell
	var coil: Node3D = parts[prefix + "coil"].shell
	var board: Node3D = parts[prefix + "board"].shell
	var compressor: Node3D = parts[prefix + "compressor"].shell
	var frame: Node3D = parts[prefix + "chassis"].shell.get_node("SteelChassis")
	var first_blade := fan.get_node_or_null("CamberedBlade") as MeshInstance3D
	var blade_count := 0
	for child: Node in fan.get_children():
		var blade := child as MeshInstance3D
		if blade and first_blade and blade.mesh == first_blade.mesh:
			blade_count += 1
	check(blade_count == 4 and _oven_mesh_contact(fan.get_node("ImpellerHub"), motor.get_node("DriveShaft"))
		and frame.has_node("MotorUpright") and frame.has_node("MotorBore"),
		"The four cambered blades seat on the removable motor shaft and the threaded seats stay on the frame")
	check(frame.has_node("ControlTray") and frame.has_node("BoardStandoff") and frame.has_node("VibrationMount")
		and _oven_mesh_contact(frame.get_node("ControlEdgePlug"), board.get_node("ControlSocket"))
		and _oven_mesh_contact(frame.get_node("MotorPlug"), motor.get_node("MotorSocket"))
		and _oven_mesh_contact(frame.get_node("CompressorPlug"), compressor.get_node("CompressorSocket")),
		"The supported modules meet the clipped harness at detachable keyed plugs")
	check(coil.has_node("FinPack") and coil.has_node("SerpentineCopper")
		and _oven_mesh_contact(frame.get_node("CondenserLineCoupling"), coil.get_node("CoilUnion"))
		and frame.has_node("CompressorUnionBore") and frame.has_node("PipeSaddle")
		and frame.has_node("ValveBody") and frame.has_node("MainsInlet"),
		"The rear condenser and the fixed service lines meet at unions, with supported copper and a mains inlet")

func _air_conditioner_view(entry: Dictionary, view: String) -> void:
	if not pictures:
		return
	var spec: Dictionary = line.catalog[entry.id + "/chassis"]
	var pose := Transform3D(spec.object_basis, spec.origin)
	var target: Vector3
	var eye: Vector3
	match view:
		"front":
			target = Vector3(0, 0.38, 0.02)
			eye = Vector3(0.66, 0.91, 1.66)
		"rear_coil":
			target = Vector3(0, 0.41, -0.22)
			eye = Vector3(0.58, 0.83, -1.87)
		"grille_off":
			target = Vector3(-0.21, 0.413, 0.17)
			eye = target + Vector3(0.10, 0.19, 1.03)
		"motor":
			target = Vector3(-0.20, 0.41, 0)
			eye = target + Vector3(-0.39, 0.29, 0.93)
		"right_compressor":
			target = Vector3(0.34, 0.32, 0.01)
			eye = target + Vector3(0.83, 0.18, 0.14)
		"top_board":
			target = Vector3(0.24, 0.64, 0)
			eye = target + Vector3(0.14, 0.74, 0.27)
		"stripped":
			target = Vector3(0, 0.38, 0)
			eye = target + Vector3(1.13, 0.77, 1.33)
	await _view(entry.name + "_" + view, pose * eye, pose * target)

func _television_details(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	var back := parts[prefix + "back"] as ScrapComponent
	var board := parts[prefix + "board"] as ScrapComponent
	var casing := parts[prefix + "case"] as ScrapComponent
	check(entry.ids.size() == 3 and _bounds(entry.ids).size.is_equal_approx(Vector3(1, 0.7, 0.4)),
		"The television is three loads in the original 1.0 x 0.7 x 0.4 m envelope")
	check(back.bolts.size() == 4 and board.bolts.size() == 2 and casing.bolts.is_empty()
		and back.data.requires.is_empty() and board.data.requires == [back.id]
		and casing.data.requires.has(back.id) and casing.data.requires.has(board.id),
		"Four rear cover screws, then two board screws, then the case")
	check(ScrapLine.scrap_for(back.data) == 10 and ScrapLine.scrap_for(casing.data) == 10
		and ScrapLine.scrap_for(board.data) == 0 and line.is_valuable(board.id) and board.data.module == "motherboard",
		"20 scrap and shared intact motherboard are preserved")

	var glass := casing.shell.get_node_or_null("ConvexSmokedGlass") as MeshInstance3D
	if glass:
		var arrays := glass.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		check(_oven_door_depth(vertices, indices, Vector2.ZERO)
			> _oven_door_depth(vertices, indices, Vector2(0.320, 0.0)) + 0.006,
			"The screen glass has a shallow convex face")
	else:
		check(false, "The screen has smoked glass")
	check(casing.shell.has_node("RolledEnamelHousing") and casing.shell.has_node("SpeakerGrille")
		and casing.shell.has_node("OrangePowerIndicator") and casing.shell.has_node("SolBadge"),
		"The rounded shell, physical grille, power lamp and Sol badge are on the front")
	check(back.shell.has_node("RearLouvres") and casing.data.back_tabs.size() == 4
		and _oven_mesh_contact(back.shell.get_node_or_null("CornerScrewBoss"),
			casing.shell.get_node_or_null("ServiceBay/CoverTabs/ThreadedCup")),
		"The ventilated cover seats on the four matching corner tabs")
	var wiring := casing.shell.get_node("ServiceBay/Harness")
	check(_oven_mesh_contact(wiring.get_node_or_null("DockSocket"), board.shell.get_node_or_null("DockTongue"))
		and wiring.has_node("ShieldSocketBracket") and wiring.has_node("DisplayLead") and wiring.has_node("ControlLead")
		and wiring.has_node("DisplayTerminal") and wiring.has_node("ControlTerminal"),
		"The recoverable board docks into a fixed socket with clipped leads to the display and controls")

func _television_on_cabinet(entry: Dictionary) -> bool:
	var casing := parts[entry.id + "/case"] as ScrapComponent
	var top := parts[entry.cabinet + "/tv_top"] as ScrapComponent
	var floor_point: Vector3 = casing.data.origin
	var original_bounds := _bounds(entry.ids)
	var carried: bool = game.town.pick_up_device(casing)
	check(carried, "Carry the assembled television to the cabinet")
	if not carried:
		return false
	var over := top.global_position + Vector3.UP * 0.020
	player.global_position = Vector3(over.x, 0.01, over.z - 1.3)
	await physics_frame
	look(over)
	press_e()
	await physics_frame
	var mounted := line.held_device.is_empty()
	check(mounted and absf(casing.global_position.y - 0.85) < 0.02
		and line.load_blocker(top.id) == "Take the load off the top first",
		"The television stands on the existing TV cabinet and holds its top in place")
	if mounted and pictures:
		var cabinet_bounds := _bounds(entry.cabinet_ids)
		var box := cabinet_bounds.merge(_bounds(entry.ids))
		var pose := Transform3D(casing.data.object_basis, cabinet_bounds.get_center())
		await _view("television_on_cabinet", pose * Vector3(1.05, 0.93, 2.26), box.get_center())
	if mounted and not game.town.pick_up_device(casing):
		check(false, "Lift the television back off the cabinet")
		return false
	player.global_position = floor_point + Vector3(0, 0.01, -1.60)
	await physics_frame
	look(original_bounds.get_center())
	var returned: bool = game.town.drop_at(floor_point)
	await physics_frame
	check(returned and line.load_blocker(top.id).is_empty(), "Return the television to the floor and free the cabinet")
	return returned

func _television_view(entry: Dictionary, view: String) -> void:
	if not pictures:
		return
	var spec: Dictionary = line.catalog[entry.id + "/case"]
	var pose := Transform3D(spec.object_basis, spec.origin)
	var target := Vector3(0, 0.36, 0)
	var eye := Vector3(0.67, 0.83, 1.64)
	match view:
		"rear": eye = Vector3(0.53, 0.81, -1.64)
		"exposed_board", "stripped":
			target = Vector3(0, 0.36, -0.07)
			eye = Vector3(-0.31, 0.68, -1.56)
	await _view("television_" + view, pose * eye, pose * target)

func _water_pump_details(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	var guard: ScrapComponent = parts[prefix + "guard"]
	var pump: ScrapComponent = parts[prefix + "pump_body"]
	var motor: ScrapComponent = parts[prefix + "motor"]
	var skid: ScrapComponent = parts[prefix + "skid"]
	var size := Devices.bounds("water_pump").size
	check(size.is_equal_approx(Vector3(1.5, 1.0, 0.5)), "The pump stands within its 1.5 m skid")
	check(line.blocker(guard.id).is_empty() and pump.data.requires == [guard.id]
		and motor.data.requires == [guard.id] and skid.data.requires.size() == 3,
		"The guard comes off first, either machine can come off next and the skid stays to the end")
	for part: ScrapComponent in [pump, motor]:
		check(line.is_valuable(part.id) and ScrapLine.Slots.fits(ScrapLine.Slots.size_of(part.data), 0),
			part.data.title + " is recovered intact and fits the rack")
	check(is_equal_approx(pump.global_position.y - 0.125, motor.global_position.y - 0.05)
		and pump.shell.has_node("Casting/SuctionBore") and motor.shell.has_node("Casting/SwitchHousing"),
		"The pump and motor share a shaft axis, with an open inlet and a side switch")


func _water_pump_view(entry: Dictionary, label: String) -> void:
	if not pictures:
		return
	var spec: Dictionary = line.catalog[entry.id + "/skid"]
	var basis: Basis = spec.object_basis
	var target: Vector3 = spec.origin + Vector3.UP * 0.48
	var offset := basis * Vector3(-1.07, 0.53, 1.65)
	await _view("water_pump_" + label, target + offset, target)


func _recycle_pump_skid(part: ScrapComponent) -> int:
	var wanted := ScrapLine.scrap_for(part.data)
	_make_tank_space(wanted)
	var before := _scrap_total()
	var lifted: bool = game.town.pick_up_device(part)
	var shell := line.held_shell()
	check(lifted and shell.blocker.is_empty() and shell.members == [part.id] and shell.scrap == wanted,
		"The stripped skid is accepted as one steel shell")
	game.town.scrapper.snap(true)
	game.use_station(game.get_node("Crawler/Recycler"))
	var loaded: bool = line.shredding == part.id and line.shredding_shell_scrap == wanted
	line.advance(30)
	line.advance(60)
	check(loaded and line.shredding.is_empty() and _scrap_total() == before + wanted
		and not line.can_lift_device(part.data.object_id) and not game.town.pick_up(part),
		"The Recycler pays for the stripped pump skid once")
	return wanted


func _water_heater_details(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	var fasteners := 0
	var intact: Array[String] = []
	var scrap := 0
	for id: String in entry.ids:
		var part: ScrapComponent = parts[id]
		fasteners += part.bolts.size()
		if line.is_valuable(id):
			intact.append(part.data.key)
		else:
			scrap += ScrapLine.scrap_for(part.data)
	check(entry.ids.size() == 6 and fasteners == 14 and intact == ["board", "element"] and scrap == 40,
		"The water heater has six loads, 14 fasteners, 40 scrap, and the board and element recover intact")
	var tank := parts[prefix + "tank"] as ScrapComponent
	check(tank.data.requires.size() == 5 and not line.blocker(tank.id).is_empty(),
		"The tank carries both jacket halves and both service mounts until everything comes off")
	var body := tank.shell.get_node("TankBody")
	check(body.has_node("WeldedSteelVessel") and body.has_node("HotUnion") and body.has_node("ColdUnion"),
		"The bare steel vessel carries both keyed pipe fittings")
	_check_heater_cover(entry, true)

func _check_heater_cover(entry: Dictionary, closed: bool) -> void:
	var prefix: String = entry.id + "/"
	var space := player.get_world_3d().direct_space_state
	for key: String in ["board", "element"]:
		var part := parts[prefix + key] as ScrapComponent
		var expected: ScrapComponent = parts[prefix + "cover"] if closed else part
		for head: Node3D in part.bolts:
			var point := head.global_position
			var out := part.global_basis.z
			var ray := PhysicsRayQueryParameters3D.create(point + out * 0.6, point - out * 0.02, 3)
			check(space.intersect_ray(ray).get("collider") == expected,
				"%s fastener meets the %s on a straight front approach" % [key, expected.data.title.to_lower()])

func _water_heater_view(entry: Dictionary, view: String) -> void:
	if not pictures:
		return
	var spec: Dictionary = line.catalog[entry.id + "/tank"]
	var pose := Transform3D(spec.object_basis, spec.origin)
	var target := Vector3(0, 0.85, 0)
	var eye := Vector3(1.12, 1.65, 2.92)
	match view:
		"open":
			target = Vector3(0, 0.482, 0.218)
			eye = Vector3(0.19, 0.84, 1.56)
		"stripped":
			eye = Vector3(1.04, 1.61, 2.77)
	await _view(entry.name + "_" + view, pose * eye, pose * target)

func _boiler_details(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	var fasteners := 0
	var scrap := 0
	var intact: Array[String] = []
	for id: String in entry.ids:
		var spec: Dictionary = line.catalog[id]
		fasteners += spec.bolts
		if line.is_valuable(id):
			intact.append(spec.key)
		else:
			scrap += ScrapLine.scrap_for(spec)
	intact.sort()
	check(entry.ids.size() == 10 and fasteners == 26 and scrap == 70 and intact == ["board", "burner", "pump"],
		"Boiler has ten loads, 26 fasteners, 70 scrap and three intact components")
	check(_bounds(entry.ids).size.is_equal_approx(Vector3(0.7, 1.5, 0.6))
		and line.catalog[prefix + "frame"].requires.size() == 9,
		"Boiler retains its envelope and the exchanger frame comes off last")
	for route: Array in [["console", "board"], ["door", "burner"], ["back", "pump"]]:
		check(line.catalog[prefix + route[0]].requires.is_empty()
			and line.catalog[prefix + route[1]].requires == [prefix + route[0]],
			"Boiler %s independently opens the way to %s" % route)

	var stand: Node3D = parts[prefix + "frame"].shell.get_node("SteelStand")
	var links := [
		["board", "BoardSocket", "BoardPlug"],
		["burner", "BurnerSocket", "BurnerPlug"],
		["burner", "BurnerSpigot", "CombustionSeat"],
		["pump", "PumpSocket", "PumpPlug"],
		["pump", "PumpDischargeFace", "PumpDischargeUnion"],
		["pump", "PumpReturnFace", "PumpReturnUnion"],
	]
	for link: Array in links:
		var module: Node3D = parts[prefix + link[0]].shell
		check(_oven_mesh_contact(module.get_node_or_null(link[1]), stand.get_node_or_null(link[2])),
			"Boiler %s meets the frame-mounted %s" % [link[0], link[2]])
	check(_oven_mesh_contact(stand.get_node("ExchangerFeed"), stand.get_node("ExchangerInletUnion"))
		and _oven_mesh_contact(stand.get_node("ExchangerFeed"), stand.get_node("PumpDischargeUnion"))
		and _oven_mesh_contact(stand.get_node("ReturnFeed"), stand.get_node("ReturnPipeSaddle"))
		and _oven_mesh_contact(stand.get_node("ReturnFeed"), stand.get_node("ReturnBulkhead")),
		"The return line is supported at the rail and the pump outlet reaches the cast exchanger")
	check(stand.has_node("HarnessCrossRail") and stand.has_node("HarnessClip")
		and stand.has_node("BurnerLoomRail") and stand.has_node("SideLoomRail")
		and _oven_mesh_contact(stand.get_node("ControlLoom"), stand.get_node("BoardPlug"))
		and _oven_mesh_contact(stand.get_node("IgnitionLoom"), stand.get_node("BurnerPlug"))
		and _oven_mesh_contact(stand.get_node("PumpLoom"), stand.get_node("PumpPlug")),
		"The clipped electrical loom reaches the board, burner and pump plugs")

func _boiler_step(entry: Dictionary, key: String, left: Array) -> void:
	if not pictures:
		return
	var spec: Dictionary = line.catalog[entry.id + "/frame"]
	var pose := Transform3D(spec.object_basis, spec.origin)
	var target: Vector3
	var eye: Vector3
	var view: String
	match key:
		"console":
			view = "board"
			target = Vector3(0, 1.31, 0.23)
			eye = target + Vector3(0.25, 0.19, 0.81)
		"door":
			view = "front_open"
			target = Vector3(0, 0.67, 0.10)
			eye = target + Vector3(0.37, 0.29, 1.64)
		"back":
			view = "rear_open"
			target = Vector3(0.0, 0.36, -0.12)
			eye = target + Vector3(-0.15, 0.39, -1.32)
		_:
			if left != [entry.id + "/frame"]:
				return
			view = "stripped"
			target = Vector3(0, 0.735, 0)
			eye = target + Vector3(1.04, 0.55, 2.45)
			await _view(entry.name + "_stripped_rear",
				pose * (target + Vector3(0.96, 0.55, -2.52)), pose * target)
	await _view(entry.name + "_" + view, pose * eye, pose * target)

func _freezer_details(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	var fasteners := 0
	var scrap := 0
	var intact: Array[String] = []
	for id: String in entry.ids:
		var spec: Dictionary = line.catalog[id]
		fasteners += spec.bolts
		if line.is_valuable(id):
			intact.append(spec.key)
		else:
			scrap += ScrapLine.scrap_for(spec)
	intact.sort()
	check(entry.ids.size() == 12 and fasteners == 34 and scrap == 100
		and intact == ["board", "compressor"],
		"Chest freezer has twelve loads, 34 fasteners, two intact components and 100 scrap")
	for route: Array in [["basket", "lid"], ["board", "control"], ["compressor", "cover"]]:
		check(line.catalog[prefix + route[1]].requires.is_empty()
			and line.catalog[prefix + route[0]].requires == [prefix + route[1]],
			"Chest freezer %s independently opens the way to %s" % [route[1], route[0]])
	check(line.catalog[prefix + "liner"].requires == [prefix + "lid", prefix + "basket"]
		and line.catalog[prefix + "frame"].requires.size() == 11
		and _bounds(entry.ids).size.is_equal_approx(Vector3(1.4, 0.85, 0.7)),
		"Chest freezer retains the envelope, frees the liner after the lid and basket, and lifts the steel frame last")

	var frame := parts[prefix + "frame"] as ScrapComponent
	var lid := parts[prefix + "lid"] as ScrapComponent
	var basket := parts[prefix + "basket"] as ScrapComponent
	var liner_part := parts[prefix + "liner"] as ScrapComponent
	var body := liner_part.shell.get_node("LinerBody")
	for route: Array in [["front", "control"], ["rear", "cover"]]:
		var sheet := parts[prefix + route[0]] as ScrapComponent
		var cover := parts[prefix + route[1]] as ScrapComponent
		var center := sheet.to_local(cover.global_position)
		var opening_center := Vector2(sheet.data.opening_x, sheet.data.opening_y)
		var opening: Vector2 = sheet.data.opening
		var sections: Array[AABB] = sheet.data.art.part_sections(sheet.data)
		var pressing := sheet.shell.get_node("PressedEnamel") as MeshInstance3D
		var surface := pressing.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = surface[Mesh.ARRAY_INDEX]
		check(Vector2(center.x, center.y).is_equal_approx(opening_center)
			and opening.x > cover.data.size.x and opening.y > cover.data.size.y
			and sections.all(func(section: AABB) -> bool:
				return not section.has_point(Vector3(center.x, center.y, 0.016)))
			and _oven_door_depth(vertices, indices, opening_center) == -INF
			and is_finite(_oven_door_depth(vertices, indices, Vector2(0, 0.20)))
			and sheet.bolts.size() == 4
			and sheet.data.requires.is_empty() and cover.data.requires.is_empty(),
			"The %s sheet and its independent cover fit a cutout in the mesh and collision" % route[0])
	var liner := body.get_node("MoldedLiner") as MeshInstance3D
	var vertices: PackedVector3Array = liner.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var left_floor := false
	var right_floor := false
	var right_step := false
	for p: Vector3 in vertices:
		left_floor = left_floor or (p.y < 0.103 and p.x < 0.0)
		right_floor = right_floor or (p.y < 0.103 and p.x > 0.16)
		right_step = right_step or (absf(p.y - 0.492) < 0.001 and p.x > 0.5)
	check(left_floor and not right_floor and right_step,
		"One liner mesh has a deep left floor and a raised right compressor step")
	check(_oven_mesh_contact(body.get_node("BasketSeat"), basket.shell.get_node("RolledRim"))
		and lid.shell.has_node("MagneticGasket") and lid.shell.has_node("ChromeGrip/BowHandle"),
		"The basket rides on the liner rim, and the lid owns its gasket and centered handle")
	var steel := frame.shell.get_node("WeldedFrame")
	check(steel.has_node("BasePan") and steel.has_node("UpperRimRail") and steel.has_node("CornerPost")
		and steel.has_node("HingeRail") and steel.has_node("BayTopCrossmember")
		and steel.find_children("SheetBore*", "MeshInstance3D", true, false).size() == 16
		and steel.find_children("LinerBore*", "MeshInstance3D", true, false).size() == 4,
		"The welded base and rails own all sheet and liner seats after the pressings come off")
	var bay := steel.get_node("ServiceBay")
	check(_oven_mesh_contact(bay.get_node("EvaporatorLine-1"), bay.get_node("EvaporatorGland"))
		and bay.has_node("EvaporatorLine1") and bay.has_node("PowerSocket")
		and bay.has_node("SocketHarness") and bay.has_node("ClippedControlRibbon")
		and bay.has_node("ThermostatTray") and bay.has_node("CompressorCradle"),
		"The fixed service bay holds both cooling pipes, clipped wiring, socket and component mounts")


func _freezer_step(entry: Dictionary, key: String, left: Array) -> void:
	if not pictures:
		return
	var spec: Dictionary = line.catalog[entry.id + "/frame"]
	var pose := Transform3D(spec.object_basis, spec.origin)
	var target: Vector3
	var eye: Vector3
	var view: String
	match key:
		"lid", "basket":
			view = "basket" if key == "lid" else "empty_liner"
			target = Vector3(0, 0.52, 0)
			eye = Vector3(0.52, 2.34, 1.16)
		"right":
			view = "sheets_off"
			target = Vector3(0, 0.42, 0)
			eye = target + Vector3(0.90, 0.74, 1.58)
		"liner":
			view = "liner_removed"
			target = Vector3(0.12, 0.32, 0)
			eye = target + Vector3(0.72, 1.24, -1.61)
		"control":
			view = "front_board"
			target = Vector3(0.43, 0.245, 0.29)
			eye = target + Vector3(0.19, 0.21, 0.86)
		"cover":
			view = "rear_bay"
			target = Vector3(0.43, 0.237, -0.29)
			eye = target + Vector3(0.20, 0.23, -0.88)
		_:
			if left != [entry.id + "/frame"]:
				return
			view = "stripped"
			target = Vector3(0.29, 0.34, -0.16)
			eye = target + Vector3(0.78, 0.79, -1.30)
	await _view(entry.name + "_" + view, pose * eye, pose * target)


func _microwave_details(entry: Dictionary) -> void:
	var prefix: String = entry.id + "/"
	var fasteners := 0
	var scrap := 0
	var intact: Array[String] = []
	for id: String in entry.ids:
		var spec: Dictionary = line.catalog[id]
		fasteners += spec.bolts
		if line.is_valuable(id):
			intact.append(spec.key)
		else:
			scrap += ScrapLine.scrap_for(spec)
	intact.sort()
	check(entry.ids.size() == 10 and fasteners == 28 and scrap == 70
		and intact == ["board", "magnetron", "transformer"],
		"Microwave retains ten loads, 28 fasteners, three intact components and 70 scrap")
	for key: String in ["top", "rear", "left", "right", "door"]:
		check(line.catalog[prefix + key].requires.is_empty(), "Microwave %s comes off independently" % key)
	for route: Array in [["front", "door"], ["board", "top"], ["transformer", "top"], ["magnetron", "rear"]]:
		check(line.catalog[prefix + route[0]].requires == [prefix + route[1]],
			"Microwave %s comes out after %s" % route)
	check(line.catalog[prefix + "shell"].requires.size() == 9
		and _bounds(entry.ids).size.is_equal_approx(Vector3(1.0, 0.5, 0.5)),
		"Microwave keeps its 1 m by 0.5 m footprint and 0.5 m height, with frame last")

	var door := parts[prefix + "door"] as ScrapComponent
	var front := parts[prefix + "front"] as ScrapComponent
	var rear := parts[prefix + "rear"] as ScrapComponent
	var frame := parts[prefix + "shell"] as ScrapComponent
	var enamel := door.shell.get_node("EnamelDoor") as MeshInstance3D
	var fascia := front.shell.get_node("EnamelFascia") as MeshInstance3D
	var glass := door.shell.get_node("SmokedGlass") as MeshInstance3D
	var panel_box := _microwave_box(enamel, door.data)
	var fascia_box := _microwave_box(fascia, front.data)
	var seam := fascia_box.position.x - panel_box.end.x
	check(absf(panel_box.end.z - fascia_box.end.z) <= FRONT_TOLERANCE
		and seam >= 0.004 and seam <= 0.008
		and absf(panel_box.end.y - fascia_box.end.y) <= FRONT_TOLERANCE,
		"Microwave door and visible controls align within 1 mm and meet at a 4 to 8 mm vertical joint")
	var arrays := enamel.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	check(_oven_press_is_continuous(door, enamel, vertices, indices),
		"Microwave has one continuous pressed enamel door")
	check(_oven_door_depth(vertices, indices, Vector2.ZERO) == -INF
		and _oven_door_depth(vertices, indices, Vector2(0.208, 0.092)) == -INF
		and absf(_oven_door_depth(vertices, indices, Vector2(0.220, 0.129)) - enamel.get_aabb().end.z) <= FRONT_TOLERANCE
		and door.shell.has_node("PerforatedScreen")
		and (glass.material_override as StandardMaterial3D).albedo_color.a < 0.40,
		"Microwave has an open rounded enamel cutout covered by smoked glass and perforated metal")
	for i in door.data.points.size():
		var point: Vector2 = door.data.points[i]
		var bolt: Node3D = door.bolts[i]
		var suffix := "Upper" if point.y > 0 else "Lower"
		check(point.x < 0 and _oven_door_depth(vertices, indices, point) == -INF
			and bolt.position.z + door.data.hardware.height * 0.5 < enamel.get_aabb().end.z - 0.002
			and _oven_mesh_contact(front.shell.get_node("DoorHingeSeat" + suffix),
				door.shell.get_node("HingeLeaf" + suffix))
			and _oven_mesh_contact(door.shell.get_node("ChromePull"), door.shell.get_node("PullMount" + suffix)),
			"Microwave %s left hinge bolt sits recessed and both the hinge and right pull meet their mounts" % suffix)
	var drive := frame.shell.get_node("Chassis/MicrowaveCavity/TurntableDrive")
	var supported_glass := drive.has_node("DriveMotor") and drive.has_node("DriveCoupling")
	for i in 3:
		supported_glass = supported_glass and _oven_mesh_contact(drive.get_node("GlassTurntable"), drive.get_node("Roller%d" % i))
	check(supported_glass, "Microwave glass turntable sits over its drive and on all three rollers")
	check(_oven_mesh_contact(drive.get_node("DriveMotor"), frame.shell.get_node("Chassis/TurntableMountRail")),
		"Microwave turntable motor sits on its chassis mount")
	var bay := frame.shell.get_node("Chassis/ServiceBay")
	var tray_rail := bay.get_node("TrayCrossmember")
	check(_oven_mesh_contact(bay.get_node("BoardTray"), tray_rail)
		and _oven_mesh_contact(tray_rail, bay.get_node("BoardTrayHangerLeft"))
		and _oven_mesh_contact(tray_rail, bay.get_node("BoardTrayHangerRight")),
		"Microwave motherboard tray seats on its chassis crossmember")
	check(_oven_mesh_contact(bay.get_node("RearSocketDock"), rear.shell.get_node("PowerInletMatingPlug"))
		and _oven_mesh_contact(bay.get_node("FasciaLogicPlug"), front.shell.get_node("FasciaSocket"))
		and _oven_mesh_contact(bay.get_node("WaveguideFlange"), bay.get_node("WaveguideElbow"))
		and _oven_mesh_contact(bay.get_node("WaveguideElbow"), bay.get_node("WaveguideCavityFlange"))
		and _oven_mesh_contact(bay.get_node("WaveguideCavityFlange"),
			frame.shell.get_node("Chassis/MicrowaveCavity/RoundedEnamelLiner"))
		and bay.has_node("BoardTray") and bay.has_node("TransformerCradle")
		and bay.has_node("MainsLead0") and bay.has_node("MainsClip")
		and bay.has_node("LogicRibbon") and bay.has_node("BoardLogicDock") and bay.has_node("MagnetronPlug"),
		"Microwave service loads use a tray, cradle and waveguide, with clipped leads and seated connectors")


func _microwave_box(mesh: MeshInstance3D, spec: Dictionary) -> AABB:
	var appliance := Transform3D(spec.object_basis, spec.origin)
	return appliance.affine_inverse() * mesh.global_transform * mesh.get_aabb()


func _oven_door_press(door: ScrapComponent, panel: MeshInstance3D) -> void:
	var arrays := panel.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var face := panel.get_aabb().end.z
	check(_oven_press_is_continuous(door, panel, vertices, indices),
		"Oven door has one stamped enamel skin with no unwelded front seams")
	var clear := true
	for sample: Vector2 in [Vector2.ZERO, Vector2(0.340, 0.166), Vector2(-0.340, -0.194)]:
		clear = clear and _oven_door_depth(vertices, indices, sample) == -INF
	var rounded := true
	for sample: Vector2 in [Vector2(0.381, 0.208), Vector2(-0.381, -0.235), Vector2(0.421, 0)]:
		rounded = rounded and absf(_oven_door_depth(vertices, indices, sample) - face) <= FRONT_TOLERANCE
	var gasket := door.shell.get_node("WindowGasket") as MeshInstance3D
	check(clear and rounded and (gasket.transform * gasket.get_aabb()).end.z < face - 0.003,
		"Oven's rounded glass aperture is open through the enamel and the gasket is recessed")
	for point: Vector2 in door.data.points:
		var bore := _oven_door_depth(vertices, indices, point) == -INF
		var shaped := true
		var inward := Vector2(-signf(point.x), 0)
		# Probe the 20 mm fastener radius and two depths of the drawn lip on both
		# sides of the well, away from the circular mesh's radial triangle edges.
		for angle: float in [-0.31, 0.47]:
			var radial := inward.rotated(angle)
			bore = bore and _oven_door_depth(vertices, indices, point + radial * 0.020) == -INF
			var lip := face - _oven_door_depth(vertices, indices, point + radial * 0.023)
			var return_depth := face - _oven_door_depth(vertices, indices, point + radial * 0.0225)
			shaped = shaped and (lip > 0.005 and lip < 0.013 and return_depth - lip > 0.004
				and return_depth < face - ScrapComponent.seat_plane(door.data))
		var side := "left" if point.x < 0.0 else "right"
		check(bore and shaped, "Oven " + side + " hinge well has a drawn lip and a clear fastener bore")

func _oven_press_is_continuous(door: ScrapComponent, panel: MeshInstance3D,
		vertices: PackedVector3Array, indices: PackedInt32Array) -> bool:
	var face := panel.get_aabb().end.z
	var edges := {}
	for i in range(0, indices.size(), 3):
		for corner in 3:
			var a := indices[i + corner]
			var b := indices[i + (corner + 1) % 3]
			if is_equal_approx(vertices[a].z, face) and is_equal_approx(vertices[b].z, face):
				var edge := Vector2i(mini(a, b), maxi(a, b))
				edges[edge] = edges.get(edge, 0) + 1
	var enamel_meshes := PackedStringArray()
	for child: Node in door.shell.get_children():
		var mesh := child as MeshInstance3D
		if mesh and mesh.material_override == panel.material_override:
			enamel_meshes.append(mesh.name)
	var unmatched := 0
	var examples := PackedStringArray()
	for edge: Vector2i in edges:
		if edges[edge] != 2:
			unmatched += 1
			if examples.size() < 5:
				examples.append("%s to %s (%d uses)" % [vertices[edge.x], vertices[edge.y], edges[edge]])
	var continuous := enamel_meshes.size() == 1 and not edges.is_empty() and unmatched == 0
	if not continuous:
		printerr("%s enamel meshes %s, %d of %d front edges unmatched. %s" %
			[door.data.map_symbol, enamel_meshes, unmatched, edges.size(), ", ".join(examples)])
	return continuous

# Find the nearest enamel along its local Z axis. Work in the XY projection
# because the general-purpose segment test treats the small rolled strips as parallel.
func _oven_door_depth(vertices: PackedVector3Array, indices: PackedInt32Array, sample: Vector2) -> float:
	var nearest := -INF
	for i in range(0, indices.size(), 3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i + 1]] - a
		var c := vertices[indices[i + 2]] - a
		var base := Vector2(b.x, b.y)
		var edge := Vector2(c.x, c.y)
		var area := base.cross(edge)
		if absf(area) < 1e-12:
			continue
		var offset := sample - Vector2(a.x, a.y)
		var u := offset.cross(edge) / area
		var v := base.cross(offset) / area
		if u >= -1e-5 and v >= -1e-5 and u + v <= 1.00001:
			nearest = maxf(nearest, a.z + u * b.z + v * c.z)
	return nearest

func _oven_mesh_contact(first: Node, second: Node) -> bool:
	var a := first as MeshInstance3D
	var b := second as MeshInstance3D
	return a != null and b != null and (
		a.global_transform * a.get_aabb()).grow(FRONT_TOLERANCE).intersects(b.global_transform * b.get_aabb())

# ---- Pictures ----

func _prepare_pictures() -> void:
	DirAccess.make_dir_recursive_absolute(picture_dir)
	for file: String in DirAccess.get_files_at(picture_dir):
		DirAccess.remove_absolute(picture_dir + "/" + file)
	camera = Camera3D.new()
	camera.fov = FOV
	game.add_child(camera)

func _capture(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("%s/%s.png" % [picture_dir, label.replace(":", "_")])
	root.get_texture().get_image().save_png(file)
	print(file)

func _view(label: String, eye: Vector3, target: Vector3) -> void:
	game.hud.hide()
	camera.look_at_from_position(eye, target)
	camera.make_current()
	await _capture(label)
	player.eyes.make_current()

# The space these parts take where they are mounted.
func _bounds(ids: Array) -> AABB:
	var box := AABB()
	var first := true
	for id: String in ids:
		var spec: Dictionary = line.catalog[id]
		var own := Transform3D(spec.basis, spec.center) * AABB(-spec.size * 0.5, spec.size)
		box = own if first else box.merge(own)
		first = false
	return box

func _whole(entry: Dictionary, view: String, behind: bool) -> void:
	if not pictures:
		return
	if not entry.has("frame"):
		entry.frame = _bounds(entry.ids)
	var box: AABB = entry.frame
	var radius := maxf(box.size.length() * 0.5, 0.3)
	var distance := radius / sin(deg_to_rad(FOV * 0.5)) * 1.05
	# The front faces the ramp, which is towards -Z.
	var way := Vector3(-0.45, 0.55, 1.0 if behind else -1.0).normalized()
	await _view("%s_00_%s" % [entry.name, view], box.get_center() + way * distance, box.get_center())

func _step(entry: Dictionary, label: String) -> void:
	if not pictures:
		return
	_shot += 1
	if label == "turned_over":
		entry.frame = _bounds(entry.ids)
	var box: AABB = entry.frame
	var radius := maxf(box.size.length() * 0.5, 0.3)
	var distance := radius / sin(deg_to_rad(FOV * 0.5)) * 1.05
	await _view("%s_%02d_%s" % [entry.name, _shot, label],
			box.get_center() + Vector3(-0.45, 0.9, -1.0).normalized() * distance, box.get_center())

# Keep the front service chamber in view below the cap in all three stages.
func _home_battery_view(entry: Dictionary, label: String) -> void:
	if not pictures:
		return
	var box := _bounds(entry.ids)
	var target := box.get_center()
	var distance := maxf(box.size.y, box.size.x * 0.66) * 0.57 / tan(deg_to_rad(FOV * 0.5))
	await _view(entry.name + "_" + label, target + Vector3(-0.21, 0.11, -1.0).normalized() * distance, target)

# What the player sees while working the first fastener, up close with the tool in hand.
func _tool_shot(entry: Dictionary, id: String, bolt: int, label := "") -> void:
	if not _search(id, bolt, [0.8, 1.1]):
		_reach(id, bolt)
	game.hud.show()
	tool.trigger = true
	tool.scan(0.15)
	await _capture(entry.name + "_00_tool" if label.is_empty() else label)
	tool.trigger = false
	tool.scan(0)
	_reach(id, bolt)

# ---- A vehicle that stands on the lift ----

# Raised for the parts that are reached from underneath, down for the rest.
func _lift_for(entry: Dictionary, where: String) -> void:
	if entry.kind == "lifted":
		entry.lift.snap(where == "up")
		await physics_frame

func _lifted_views(entry: Dictionary) -> void:
	if not pictures:
		return
	var at: Vector3 = Stage.TRUCK_AT
	# Its front looks towards -Z and its left, the driver's side, towards -X.
	await _view("mtruck_front", at + Vector3(-3.6, 2.2, -9.0), at + Vector3(0, 1.1, 0))
	await _view("mtruck_side", at + Vector3(-11.0, 1.6, 0), at + Vector3(0, 1.2, 0))
	await _view("mtruck_back", at + Vector3(3.6, 2.4, 9.0), at + Vector3(0, 1.1, 0))
	await _view("mtruck_cab", at + Vector3(-2.9, 2.0, -2.5), at + Vector3(-0.4, 1.6, -2.5))
	await _lift_for(entry, "up")
	await _view("mtruck_below", at + Vector3(-1.2, 0.5, -2.2), at + Vector3(0.1, 2.1, 0.2))
	await _view("mtruck_raised", at + Vector3(-6.0, 1.6, -7.0), at + Vector3(0, 2.0, 0))
	await _lift_for(entry, "down")

# Half way, and with little more than the chassis left.
func _lifted_step(entry: Dictionary, left: Array) -> void:
	var label := {27: "half", 8: "nearly_done"}
	if pictures and label.has(left.size()):
		await _lift_for(entry, "down")
		var at: Vector3 = Stage.TRUCK_AT
		await _view("mtruck_" + label[left.size()], at + Vector3(-5.5, 4.2, -7.0), at + Vector3(0, 0.9, 0))

# ---- Places that are not pieces ----

func _road(entry: Dictionary) -> void:
	var road := game.get_node("Road")
	var tiles := stage.layout.items.filter(func(item: Dictionary) -> bool: return item.key == "road")
	check(road.get_child_count() > 0 and road.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"The road is laid and flat")
	if not pictures:
		return
	var corner := stage.layout.corner()
	var z: float = corner.y + (tiles[0].cell.y + 0.5) * PlotLayout.CELL
	var from: float = corner.x + tiles[0].cell.x * PlotLayout.CELL
	var to: float = from + tiles.size() * PlotLayout.CELL
	await _view(entry.name + "_along", Vector3(from - 1.5, 1.7, z), Vector3(to, 0.3, z))
	await _view(entry.name + "_above", Vector3((from + to) * 0.5, 12, z - 7), Vector3((from + to) * 0.5, 0, z))

# The lift is not taken apart. It is raised and lowered with its own button, and walked under.
func _show_lift(entry: Dictionary) -> void:
	var lift: VehicleLift = entry.lift
	var at: Vector3 = entry.at
	var where := func() -> Array:
		return entry.ids.map(func(id: String) -> Vector3: return parts[id].global_position)
	var down: Array = where.call()
	await _lift_view(entry, "down")
	_press_lift(entry, "raises")
	for i in 600:
		if lift.progress >= 0.5:
			break
		await physics_frame
	await _lift_view(entry, "halfway")
	await _lift_rest(lift)
	var high: Array = where.call()
	check(lift.progress == 1.0 and range(down.size()).all(func(i: int) -> bool:
			return high[i].is_equal_approx(down[i] + Vector3.UP * lift.rise)),
			"vehicle_lift: every part of the car is up %.2f m" % lift.rise)
	await _lift_view(entry, "up")
	player.global_position = at + Vector3(3, 0.01, 0.7)
	check(await walk_to(Vector2(at.x - 3, at.z + 0.7)) and player.global_position.y < 0.05 and not player.is_crouching,
			"vehicle_lift: walked under upright")
	_press_lift(entry, "lowers")
	await _lift_rest(lift)
	check(lift.progress == 0.0 and where.call() == down, "vehicle_lift: every part is back in its place")

func _press_lift(entry: Dictionary, what: String) -> void:
	var button: FoldButton = entry.lift.buttons[0]
	player.global_position = entry.at + Vector3(3.3, 0.01, 0)
	look(button.global_position + Vector3(0.05, 0, 0))
	var aimed := tool.target == button
	press_e()
	check(aimed and entry.lift.moving(), "vehicle_lift: its button is aimed at and %s the car" % what)

func _lift_rest(lift: VehicleLift) -> void:
	for i in 600:
		if not lift.moving():
			return
		await physics_frame

func _lift_view(entry: Dictionary, label: String) -> void:
	if pictures:
		await _view("vehicle_lift_" + label, entry.at + Vector3(7.5, 2.6, 8.0), entry.at + Vector3(0, 1.6, 0))

# A hall is looked at whole, half stripped and bare. The tall_hall suite takes it apart.
func _show_hall(entry: Dictionary) -> void:
	var frame: Array = entry.ids.filter(func(id: String) -> bool: return line.catalog[id].get("stays", false))
	check(not frame.is_empty() and entry.ids.size() > frame.size(),
			"%s stands: %d loads on a frame of %d" % [entry.name, entry.ids.size() - frame.size(), frame.size()])
	if not pictures:
		return
	var pose: Transform3D = game.plot.pose(entry.item)
	var at := func(x: float, y: float, z: float) -> Vector3: return pose * Vector3(x, y, z)
	await _view("hall_outside", at.call(-13.0, 4.5, 17.0), at.call(0.0, 2.0, 0.0))
	await _view("hall_outside_back", at.call(12.0, 7.5, -15.0), at.call(0.0, 1.8, 0.0))
	await _view("hall_inside_door", at.call(-4.6, 1.65, -5.0), at.call(2.2, 1.7, 6.0))
	await _view("hall_inside_back", at.call(4.6, 1.65, 5.0), at.call(-2.5, 1.7, -6.0))
	var sheets: Array = entry.ids.filter(func(id: String) -> bool: return not id in frame)
	for i in sheets.size():
		if i % 2 == 0:
			_hide_part(sheets[i])
	await _view("hall_half", at.call(-13.0, 6.5, 16.0), at.call(0.0, 2.0, 0.0))
	for id: String in sheets:
		if line.catalog[id].kind != "roof":
			_hide_part(id)
		else:
			parts[id].show()
	await _view("hall_from_roof", at.call(-5.0, 5.9, 5.0), at.call(2.0, 4.2, -2.0))
	for id: String in sheets:
		_hide_part(id)
	await _view("hall_bare_frame", at.call(-13.0, 6.5, 16.0), at.call(0.0, 2.0, 0.0))

func _hide_part(id: String) -> void:
	parts[id].hide()

# The ID badge is only seen: the longest name stays on the card.
func _show_badge(entry: Dictionary) -> void:
	var badge: IdBadge = entry.badge
	for row: Array in [["name", "Ionuț Gîrjă"], ["longest", "Alexandru-Ștefan Ţîţ"]]:
		PlayerName.sign_as(row[1])
		badge.show_name()
		var wide := badge.font.get_string_size(row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, IdBadge.PIXELS).x
		check(badge.name_label.text == row[1] and wide * badge.name_label.pixel_size <= IdBadge.SIZE.x,
				"The badge shows %s on the card" % row[1])
		if pictures:
			await _view("%s_%s" % [entry.name, row[0]], entry.origin + Vector3(-0.1, 0.05, -0.55), entry.origin)
	PlayerName.forget()

# Aimed at from in front, it opens its screen. Walked into from any side, it stands.
func _show_kiosk(entry: Dictionary) -> void:
	var kiosk: SolKiosk = entry.kiosk
	player.global_position = kiosk.to_global(Vector3(0, 0.02, 2.0))
	await physics_frame
	await physics_frame
	look(kiosk.to_global(Vector3(0, 1.45, SolKiosk.DEPTH * 0.5)))
	check(tool.target == kiosk and game.hud.kiosk_prompt(kiosk) == "[ E ]   Open", "The kiosk is aimed at")
	press_e()
	check(game.kiosk_screen.visible and paused and game.kiosk_screen.job_page.is_visible_in_tree(), "E opens its screen on the jobs")
	game.kiosk_screen.close.pressed.emit()
	for side: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
		player.global_position = kiosk.to_global(side * 2.0 + Vector3.UP * 0.02)
		player.velocity = Vector3.ZERO
		for i in 90:
			await physics_frame
			player.rotation.y = atan2(side.x, side.z)
			player.step(Vector3.FORWARD, player.walk_speed, STEP)
		var at := kiosk.to_local(player.global_position)
		check(absf(at.x) > SolKiosk.WIDTH * 0.5 + 0.2 or absf(at.z) > SolKiosk.DEPTH * 0.5 + 0.2,
				"It can't be walked through from %s: stopped at %s" % [side, at])
	if pictures:
		await _view(entry.name + "_front", kiosk.to_global(Vector3(0, 1.6, 4.6)), kiosk.to_global(Vector3(0, 1.25, 0)))
		await _view(entry.name + "_side", kiosk.to_global(Vector3(3.6, 1.9, 3.0)), kiosk.to_global(Vector3(0, 1.2, 0)))

# A wall, floor or roof change is looked at, not taken apart: the house suites do that.
func _show_room(entry: Dictionary) -> void:
	var pose := stage.layout.pose(entry.item)
	var size := Vector2(entry.plan.width, entry.plan.depth) * BuildingBlueprint.SPACING
	var own := parts.keys().filter(func(id: String) -> bool: return id.begins_with("plot_%03d_" % entry.item))
	check(not own.is_empty(), "%s is built: %d parts" % [entry.name, own.size()])
	if entry.name == "house:family_house":
		await _house_doors("plot_%03d_" % entry.item)
		await _house_roof("plot_%03d_" % entry.item, pose)
		if pictures:
			await _view("house_siding_foot", pose * Vector3(-11.1, 1.10, 8.0), pose * Vector3(-8.8, 0.42, 5.85))
			await _view("house_floor_boards_and_rug", pose * Vector3(1.0, 1.9, 4.4), pose * Vector3(0, 0.02, 2.7))
			await _view("house_floor_tiles_and_rug", pose * Vector3(6.7, 1.8, 2.7), pose * Vector3(5.8, 0.02, 1.05))
	if entry.bare:
		await _top_screw(entry.name, own)
	if not pictures:
		return
	var middle := pose.origin + Vector3.UP * 1.2
	var far := maxf(size.x, size.y) * 1.6
	await _view(entry.name + "_front", pose * Vector3(-far * 0.5, 4, size.y * 0.5 + far), middle)
	await _view(entry.name + "_back", pose * Vector3(far * 0.5, 4, -size.y * 0.5 - far), middle)
	# From one corner of each room to the other.
	var rooms: Array = entry.plan.rooms if entry.plan is HousePlan else [{"at": Vector2i.ZERO, "room": {"size": size}}]
	for i in rooms.size():
		var area: Vector2 = rooms[i].room.size
		var centre := Vector2(rooms[i].at) + area * 0.5 - size * 0.5
		if entry.plan is HousePlan and rooms[i].room.title.is_empty():
			continue # The empty strip that completes the bays.
		var corner := Vector3(area.x * 0.5 - 0.4, 0, area.y * 0.5 - 0.4)
		var at := Vector3(centre.x, 0, centre.y)
		await _view("%s_inside_%d" % [entry.name, i], pose * (at + corner + Vector3.UP * 2.4),
				pose * (at - corner * 0.5 + Vector3.UP * 0.5))
	# Lift the lid to see the whole floor.
	var lid := own.filter(func(id: String) -> bool: return line.catalog[id].kind in ["plate", "beam", "roof"])
	for id: String in lid:
		parts[id].hide()
	await _view(entry.name + "_plan", pose * Vector3(0, maxf(size.x, size.y) * 2.2, 2.0), pose.origin)
	for id: String in lid:
		parts[id].show()

# A screw over the head comes out from the floor beside the wall, with no ladder.
func _top_screw(name: String, own: Array) -> void:
	select_key(KEY_1)
	for id: String in own:
		if line.catalog[id].kind != "siding":
			continue
		for bolt in parts[id].bolts.size():
			var head: Node3D = parts[id].bolts[bolt]
			var stand := head.global_position + head.global_basis.z.slide(Vector3.UP).normalized() * 1.3
			stand.y = game.plot.Platform.height_at(game.plot, stand) + 0.01
			var up := head.global_position.y - stand.y
			if up <= 2.4 or line.connection(id, bolt) != "screw" or not line.blocker(id, bolt, tool.mode).is_empty():
				continue
			player.global_position = stand
			await physics_frame
			look(head.global_position)
			if tool.target != parts[id] or tool.bolt_index != bolt:
				continue
			if pictures:
				select_key(KEY_V)
				tool.mechanic.refresh()
				game.hud.show()
				await _capture(name + "_top_screw")
				select_key(KEY_V)
			turn_bolt(10)
			check(line.progress(id, bolt) == 1.0, "%s: a screw %.2f up comes out from the floor" % [name, up])
			return
	check(false, name + ": no screw over the head found to try")

# The roofs come off from the top: caps before iron, iron before timber.
func _house_roof(prefix: String, pose: Transform3D) -> void:
	var needs := func(key: String) -> Array: return line.catalog[prefix + key].requires
	check(needs.call("gable_sheet_front_2_2") == [prefix + "gable_ridge_2"]
		and needs.call("gable_sheet_front_2_0") == [prefix + "gable_sheet_front_2_1"]
		and needs.call("gable_ridge_2").is_empty()
		and needs.call("porch_frame_0") == [prefix + "porch_roof_0"] and needs.call("porch_roof_0").is_empty(),
		"Ridge cap, then sheets from the top down, and the porch's iron before its frame")
	if not pictures:
		return
	await _view("house_ridge", pose * Vector3(-7.0, 8.0, 5.0), pose * Vector3(-2.0, 5.6, 0))
	await _view("house_roof_seams", pose * Vector3(-5.4, 6.1, 4.4), pose * Vector3(-3.0, 4.55, 2.4))
	await _view("house_porch_iron", pose * Vector3(-4.5, 4.2, 11.5), pose * Vector3(0, 2.6, 7.2))
	await _view("house_porch_under", pose * Vector3(-1.0, 0.9, 9.0), pose * Vector3(0.3, 2.7, 7.0))
	# With the iron off the porch, its frame.
	var iron: Array[ScrapComponent] = [parts[prefix + "porch_roof_0"], parts[prefix + "porch_roof_1"]]
	for sheet in iron:
		sheet.hide()
	await _view("house_porch_frame", pose * Vector3(-3.0, 4.6, 10.5), pose * Vector3(0, 2.6, 7.2))
	for sheet in iron:
		sheet.show()

func _house_doors(prefix: String) -> void:
	var front := parts[prefix + "door_front_8"] as ScrapComponent
	var other := parts[front.id + "_right"] as ScrapComponent
	var jamb := parts[front.id + "_jamb"] as ScrapComponent
	var inner := parts[prefix + "inner_600_835_600_965"] as ScrapComponent
	check(front.data.size.x > other.data.size.x and front.bolts.size() == 3 and other.bolts.size() == 3
		and jamb.data.requires == [front.id, other.id, prefix + "porch_head"]
		and line.catalog[prefix + "porch_head"].requires.is_empty()
		and is_equal_approx(jamb.data.size.y, preload("res://scripts/salvage/porch.gd").DOOR_TALL - 0.01),
		"The unequal glazed leaves have three hinges each and share a jamb below the porch light")
	check(parts.has(prefix + "porch_head") and parts.has(prefix + "porch_roof_0")
		and [front, other].all(func(leaf: ScrapComponent) -> bool:
			return leaf.data.requires.is_empty() and line.blocker(leaf.id, 0).is_empty()),
		"Neither front leaf waits for the porch light or roof")
	check(inner.bolts.size() == 3 and line.catalog[inner.id + "_jamb"].requires == [inner.id]
		and line.catalog.values().any(func(spec: Dictionary) -> bool: return spec.title == "Inner wall" and inner.id + "_jamb" in spec.requires),
		"Three bolts hold the inner leaf to its jamb, which comes off before the partition panels")
	var front_pose := Transform3D(jamb.global_basis, Vector3(jamb.global_position.x, front.global_position.y, jamb.global_position.z))
	var inner_pose := inner.global_transform
	if pictures:
		camera.fov = 58.0
		await _view("house_front_doors_closed", front_pose * Vector3(0, 0.23, 3.40), front_pose * Vector3(0, 0.25, 0))
		await _view("house_front_doors_inside", front_pose * Vector3(0, 0.23, -3.2), front_pose * Vector3(0, 0.25, 0))
		await _view("house_inner_door_closed", inner_pose * Vector3(0.55, 0.28, 2.7), inner_pose.origin)
	# Check the actual obstruction query before moving the leaves.
	var old_player := player.global_position
	player.global_position = front_pose * Vector3(-0.3, -1.02, 0.75)
	await physics_frame
	await physics_frame
	check(front.toggle_door() == "Clear the door's swing", "The main leaf detects a player in its swing")
	player.global_position = old_player
	await physics_frame
	await physics_frame
	check(front.toggle_door().is_empty() and other.toggle_door().is_empty() and inner.toggle_door().is_empty(),
		"Both exterior leaves and the room door swing in their fitted openings")
	for step in 26:
		await physics_frame
	check(front.door_open and other.door_open and inner.door_open and front.bolt_at(front.bolts[0].global_position) < 0,
		"Open leaves have followed their hinges and cannot be unbolted while open")
	if pictures:
		await _view("house_front_doors_open", front_pose * Vector3(0.05, 0.15, 3.70), front_pose * Vector3(0, 0.22, 0))
		await _view("house_inner_door_open", inner_pose * Vector3(0.52, 0.22, 3.1), inner_pose.origin)
		camera.fov = FOV

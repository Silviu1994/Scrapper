extends SceneTree

# Simulate both slots in a unique folder. Never open either player file.
const SCENE := preload("res://scenes/first_block.tscn")
var folder := "user://test-demo-save-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var old_file := folder + "/old.json"
var new_file := folder + "/demo.json"
var passed := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(result: bool, label: String) -> void:
	if result:
		passed += 1
	else:
		printerr("FAIL: ", label)
		failures += 1

func write_slot(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func boot(path := "") -> Node:
	var game := SCENE.instantiate()
	game.interactive = false
	game.save_path = path
	root.add_child(game)
	return game

func vehicles() -> void:
	var path := folder + "/vehicles.json"
	var game := boot()
	var saves: SaveManager = game.saves
	var old := saves._snapshot().duplicate(true)
	old.line.erase("absorbed")
	# Stacks and batteries less both tools leave 1 Metal and 2 Circuits.
	# The pickup's four structures paid 22 Metal. Only wheel 4 paid its 2.
	old.purchased = ["wrench", "powered"]
	old.refined.metal = 25
	old.refined.circuits = 2
	old.block.removed = ["Heap01", "Heap02", "Heap03", "Heap04", "Battery01", "Battery02",
		"Battery03", "CarCab01", "CarHood01", "CarBed01", "CarFrame01",
		"CarWheel011", "CarWheel012", "CarWheel013", "CarWheel014"]
	old.block.partial = {"CarWheel023": 21.875, "CarCab02": 23}
	old.line.held = "block/CarWheel011"
	old.line.dropped["block/CarWheel012"] = [-6, 0.2, -75]
	old.line.shredding = "block/CarWheel013"
	old.line.shred_fraction = 0.4
	var bad := old.duplicate(true)
	bad.line.dropped[bad.line.held] = [-6, 0.2, -76]
	check(saves._migrate_vehicles(bad) and not saves.validate(bad), "Reject a wheel in two places during migration")
	bad = old.duplicate(true)
	bad.block.removed.erase("CarWheel014")
	bad.refined.metal -= 2
	check(saves._migrate_vehicles(bad) and not saves.validate(bad), "A missing wheel weld cannot release the old frame")
	bad = old.duplicate(true)
	bad.block.partial.CarWheel023 = 35
	check(not saves._migrate_vehicles(bad), "Reject out-of-range wear on a former wheel weld")
	game.free()
	write_slot(path, old)
	game = boot(path)
	var line: ScrapLine = game.state.line
	check(line.held == "vehicle_01/wheel_1" and line.dropped.has("vehicle_01/wheel_2")
		and line.shredding == "vehicle_01/wheel_3" and is_equal_approx(line.shred_fraction, 0.4)
		and line.detached("vehicle_01/wheel_4") and game.state.refined.metal == 25
		and game.state.refined.circuits == 2, "All four wheel owners and balances survive the change to lug bolts")
	check(not game.town.parts.has("vehicle_01/door_l") and not game.town.parts.has("vehicle_01/control")
		and game.town.parts.has("vehicle_02/door_l") and game.sites.block.parts.CarFrame01.removed,
		"An already stripped pickup cannot generate loose doors or a second set of electronics")
	var cab: SalvagePart = game.sites.block.parts.CarCab02
	check(line.progress("vehicle_02/wheel_3", 0) == 1 and line.progress("vehicle_02/wheel_3", 1) == 0.5
		and line.progress("vehicle_02/wheel_3", 2) == 0 and cab.remaining == 23 and not cab.locked_reason(2).is_empty(),
		"Preserve fractional lug work and lock the partly cut cab until its doors come off")
	if failures:
		game.free()
		return
	check(game.saves.save(), "Save migrated vehicles with unpaid loads and partial work")
	game.free()
	game = boot(path)
	saves = game.saves
	line = game.state.line
	var saved := saves._snapshot().duplicate(true)
	check(line.held == "vehicle_01/wheel_1" and line.progress("vehicle_02/wheel_3", 1) == 0.5
		and game.sites.block.parts.CarCab02.remaining == 23 and not line.catalog.has("vehicle_01/engine")
		and saves.validate(saved), "A second load preserves the original weld and omitted parts")
	bad = saved.duplicate(true)
	bad.block.partial.CarCab02 = 22
	check(not saves.validate(bad), "Cannot advance a legacy weld behind attached doors")
	bad = saved.duplicate(true)
	bad.block.partial.CarHood03 = 10
	check(not saves.validate(bad), "A new engine cradle cannot be cut before its components")
	bad = saved.duplicate(true)
	bad.line.absorbed.append("CarFrame01")
	check(not saves.validate(bad), "Only legacy cabs and engine bays can include their child loads")
	bad = saved.duplicate(true)
	bad.line.bolts["vehicle_01/door_l"] = [1, 1]
	bad.refined.metal += 2
	check(not saves.validate(bad), "No payment for a door already removed with its cab")
	line.advance(20)
	check(line.output == 2 and line.shredding.is_empty() and not line.pick_up("vehicle_01/wheel_3")
		and game.state.refined.metal == 25 and saves.save(), "The migrated Shredder pays exactly once")
	game.free()

func shack() -> void:
	var path := folder + "/shack.json"
	var game := boot()
	var saves: SaveManager = game.saves
	var old := saves._snapshot().duplicate(true)
	old.line.erase("legacy_walls")
	old.line.bolts = {
		"shack_front_l": [0.25, 1], "shack_front_r": [1, 1], "shack_side_l": [1, 1],
		"shack_side_r": [1, 1], "shack_rear": [0.5, 0],
	}
	old.line.shredding = "shack_front_r"
	old.line.shred_fraction = 0.375
	old.line.dropped.shack_side_l = [23, 0.2, -62]
	old.refined.metal = 3
	var bad := old.duplicate(true)
	bad.line.bolts.shack_front_l = [1, 0, 0]
	check(not saves._migrate_shack(bad.line), "Reject a malformed legacy shack wall")
	bad = old.duplicate(true)
	bad.line.bolts.shack_vent = [1, 1, 1, 1]
	check(not saves._migrate_shack(bad.line), "A legacy wall cannot also have separate fittings")
	game.free()
	write_slot(path, old)
	game = boot(path)
	var line: ScrapLine = game.state.line
	check(line.bolts.get("shack_front_l") == [0.25, 1.0, 1.0, 0.25]
		and line.bolts.get("shack_rear") == [0.5, 0.0, 0.0, 0.5]
		and line.blocker("shack_front_l") and line.blocker("shack_window").is_empty(),
		"Preserve both sides of partial walls and require the new window before resuming")
	check(line.shredding == "shack_front_r" and line.shred_fraction == 0.375
		and line.dropped.has("shack_side_l") and line.detached("shack_side_r")
		and not game.town.parts.has("shack_vent") and not game.town.parts.has("shack_fan")
		and game.state.refined.metal == 3 and game.saves.save(),
		"Restore a wall in the Shredder, one dropped and one processed without new payouts")
	game.free()
	if failures:
		return
	game = boot(path)
	saves = game.saves
	line = game.state.line
	var saved := saves._snapshot().duplicate(true)
	check(saves.validate(saved) and not line.catalog.has("shack_fan") and not line.catalog.has("shack_vent")
		and line.progress("shack_front_l", 0) == 0.25, "Reload absorbed fittings and fractional screw progress")
	bad = saved.duplicate(true)
	bad.line.bolts.shack_front_l[0] = 0.5
	check(not saves.validate(bad), "Reject new work behind the window on a partly undone old wall")
	bad = saved.duplicate(true)
	bad.line.bolts.shack_rear = [1, 0]
	check(not saves.validate(bad), "A current snapshot must have four screws per shack wall")
	bad = saved.duplicate(true)
	bad.line.bolts.shack_vent = [1, 1, 1, 1]
	bad.refined.metal += 1
	check(not saves.validate(bad), "No separate payment for a vent already removed with its wall")
	line.advance(20)
	check(line.output == 3, "The original panel yields only three shreds")
	# All previously booted scenes in this test were freed in the same frame.
	# Let the physics server refresh the yard before searching for a drop.
	await physics_frame
	await physics_frame
	for i in 4:
		if not game.town.turn(game.town.parts.shack_window, i, 5):
			check(false, "Release window fastener " + str(i))
			game.free()
			return
	check(line.detached("shack_window") and game.town.turn(game.town.parts.shack_front_l, 0, 5),
		"Removing the window lets the player resume the original wall")
	check(saves.save()
		and not saves._snapshot().line.legacy_walls.has("shack_front_l"),
		"Save resumed wall work without the legacy exception")
	game.free()

func run() -> void:
	if DirAccess.make_dir_absolute(folder) != OK:
		quit(1)
		return
	var game := boot()
	# Stage migration with a separate writer so it cannot sync unspawned loads.
	var saves := SaveManager.new()
	game.add_child(saves)
	saves.setup(new_file, game.sites)
	var old := saves._snapshot().duplicate(true)
	old.version = 6
	old.line.erase("absorbed")
	old.line.erase("legacy_walls")
	old.line.bolts.shack_front_l = [1, 1]
	old.line.dropped.shack_front_l = [19, 0.2, -67]
	old.crawler = []
	old.current_site = "01"
	old.line.inherited_work = {}
	old.sound_enabled = false
	old.block.removed = ["Heap01", "Heap02", "Heap03", "Heap04"]
	old.line.bolts["washer_01/top"] = [0.25, 0, 0, 0]
	old.line.held = "block/Heap02"
	old.line.dropped["block/Heap03"] = [0, 0.2, -75]
	old.line.shredding = "block/Heap04"
	old.line.shred_fraction = 0.5
	# One 8 Metal stack paid for a ratchet. Four ingots remain in the furnace.
	old.purchased = ["wrench"]
	old.line.pending = 4
	old.line.melt_fraction = 0.125
	var incompatible := old.duplicate(true)
	incompatible.refined.metal = 13
	write_slot(old_file, incompatible)
	check(not saves._load_slot(old_file, true) and not game.sites.block.parts.Heap01.removed
		and not FileAccess.file_exists(new_file), "Unexplained earnings leave the demo and previous slot alone")
	write_slot(old_file, old)
	var original := FileAccess.get_file_as_string(old_file)
	check(saves._load_slot(old_file, true) and saves.save(), "Import consistent First Block progress")
	if failures:
		game.free()
		quit(1)
		return
	check(FileAccess.get_file_as_string(old_file) == original and not FileAccess.file_exists(old_file + ".bak"),
		"Migration never rotates the old file")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(new_file))
	check(saved.version == 7 and not saved.has("crawler") and not saved.has("current_site")
		and not saved.line.has("inherited_work"), "Write a demo-only snapshot")
	game.free()
	game = boot(new_file)
	var line: ScrapLine = game.state.line
	check(line.held == "block/Heap02" and line.dropped.has("block/Heap03")
		and line.shredding == "block/Heap04" and line.shred_fraction == 0.5,
		"Restore three distinct physical stack owners")
	check(line.dropped.has("shack_front_l") and line.detached("shack_front_l")
		and not line.catalog.has("shack_window") and line.catalog.has("shack_vent"),
		"A version 6 wall on the ground keeps its window and leaves the other front panel intact")
	check(not game.state.sound_enabled and "wrench" in game.state.purchased
		and line.pending == 4 and line.melt_fraction == 0.125
		and line.progress("washer_01/top", 0) == 0.25, "Restore purchases, furnace, screw and mute state")
	line.advance(20)
	check(game.state.refined.metal == 4 and line.output == 8 and game.saves.save(),
		"Imported machine contents finish once and the new save rotates")
	game.free()
	write_slot(new_file, {})
	game = boot(new_file)
	check(game.state.line.pending == 4 and game.state.line.shredding == "block/Heap04",
		"Restore the last good demo backup on primary damage")
	game.free()
	write_slot(new_file, {"version": SaveManager.VERSION + 1})
	game = boot(new_file)
	check(game.saves.path.is_empty() and not game.saves.save(), "Never replace a newer demo slot")
	game.free()
	vehicles()
	await shack()
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + "/" + file)
	DirAccess.remove_absolute(folder)
	print("%d/%d passed" % [passed, passed + failures])
	quit(1 if failures else 0)

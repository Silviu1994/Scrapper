extends "res://tests/play_fixture.gd"

func _corrupt(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{broken")
	file.close()

func _set_aside() -> int:
	var count := 0
	for name in DirAccess.get_files_at(folder):
		count += int(".invalid-" in name)
	return count

func run() -> void:
	await restore()
	check(saves.save(), "Save an untouched yard")
	game.town.turn(parts["washer_01/top"], 0, 0.2)
	var turned: float = line.progress("washer_01/top", 0)
	check(target_joint("Heap01"), "Aim at a scrap stack")
	turn_bolt(10)
	check(line.held == "block/Heap01" and turned > 0 and turned < 1 and saves.save(), "Save a part-turned screw and a load in hand")
	await restore()
	check(line.held == "block/Heap01" and is_equal_approx(line.progress("washer_01/top", 0), turned)
		and block.parts.Heap01.removed, "Reload the same screw progress and load")
	check(process_load("block/Heap01", 8) and saves.save(), "Smelt the load and save")
	var good := read_file(slot)
	await restore()
	check(state.refined.metal == 8 and not parts.has("block/Heap01") and block.parts.Heap01.removed,
		"A smelted load pays once and stays gone")

	# Never accept progress that would create or repeat a payout.
	var richer := good.duplicate(true)
	richer.refined.metal = 9
	check(not saves.validate(richer), "Reject an unexplained ingot")
	var repeated := good.duplicate(true)
	repeated.line.held = "block/Heap01"
	check(not saves.validate(repeated), "Reject a smelted load back in hand")
	var lost := good.duplicate(true)
	lost.line.bolts["washer_01/top"] = [1, 1, 1, 1]
	lost.line.bolts["washer_01/board"] = [1, 1]
	lost.line.dropped["washer_01/top"] = [3, 0.2, -70]
	check(not saves.validate(lost), "Reject an intact component without an owner")

	# The backup is one save behind the primary file.
	state.sound_enabled = false
	check(saves.save(), "Rotate a backup")
	_corrupt(slot)
	await restore()
	check(state.refined.metal == 8 and state.sound_enabled and saves.status.contains("backup"),
		"Recover the previous save from its backup")

	# Older versions are set aside and never overwritten.
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + "/" + name)
	var older := good.duplicate(true)
	older.version = SaveManager.VERSION - 1
	write_slot(older)
	await restore()
	check(state.refined.metal == 0 and not block.parts.Heap01.removed and _set_aside() == 1 and saves.save(),
		"Set an older save aside and start fresh")
	var newer := good.duplicate(true)
	newer.version = SaveManager.VERSION + 1
	write_slot(newer)
	await restore()
	check(saves.path.is_empty() and not saves.save() and read_file(slot).version == SaveManager.VERSION + 1,
		"Leave a newer save untouched")
	finish()

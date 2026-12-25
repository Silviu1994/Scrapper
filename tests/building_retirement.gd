extends "res://tests/play_fixture.gd"

func run() -> void:
	await restore()
	var id := "shed_side_r"
	check(line.catalog.has(id) and ScrapLine.LAYOUT.retired_building_part(line.catalog[id]), "Historical building entry remains available")
	check(not parts.has(id), "Mounted building part is absent")
	game.town._spawn(id)
	check(not parts.has(id), "Spawn callback cannot recreate a mounted building part")
	check(parts.has("shelving_01/shelf_0") or parts.has("locker_01/door"), "Independent furniture remains in the yard")
	var record: Dictionary = saves._snapshot().duplicate(true)
	var joint_count: int = line.catalog[id].bolts
	var completed: Array = []
	completed.resize(joint_count)
	completed.fill(1.0)
	record.line.bolts[id] = completed
	record.line.held = id
	check(saves.validate(record), "Historical carried building load validates")
	write_slot(record)
	await restore()
	check(line.held == id and parts.has(id) and line.detached(id), "Historical carried load survives reload")
	check(line.catalog.has("shed_side_l") and not parts.has("shed_side_l"), "Other mounted building pieces stay absent after reload")
	finish()

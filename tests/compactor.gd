extends "res://tests/play_fixture.gd"

# The compactor by the ramp: what it takes and refuses, that its bin never fills, and its ram.
# With -- --pictures and a window it saves demo_compactor_*.png. Throwing into it is in throwing.gd.
var press: Compactor

func run() -> void:
	await restore(true)
	press = game.town.compactor
	check(press != null and press == game.get_node("Crawler/Compactor"), "The compactor stands by the ramp")
	check(ScrapLine.WASTE_STATIONS.Compactor == ["wood", "fabric", "ceramic", "glass", "rubber"],
			"It takes everything that is not metal")
	await _kinds()
	await _refusals()
	await _many()
	DirAccess.remove_absolute(slot)
	finish()

# Every screw out without the climbing, and into the hands.
func _take(id: String, quietly := false) -> bool:
	var work := []
	work.resize(line.catalog[id].bolts)
	work.fill(1.0)
	line.bolts[id] = work
	for i in parts[id].bolts.size():
		parts[id].update_bolt(i, 1.0)
	line.ready.append(id)
	var held: bool = game.town.pick_up(parts[id]) and line.held == id
	if not quietly:
		check(held, "Take %s" % id)
	return held

func _of(material: String) -> Array:
	return line.catalog.keys().filter(func(id: String) -> bool:
		return (line.catalog[id].get("material", "metal") == material and not line.is_valuable(id)
				and not line.detached(id) and parts.has(id)))

func _settle() -> void:
	for i in 100:
		press._process(0.1)

func _kinds() -> void:
	for material: String in ["wood", "fabric", "ceramic", "glass"]:
		var id: String = _of(material)[0]
		_take(id)
		game.use_station(press)
		check(line.held.is_empty() and press.pressing() and not parts[id].is_visible_in_tree(),
				"%s goes in and the ram starts" % material.capitalize())
		check(press.get_node("Loads").get_child(0).get_child_count() > 0, "It is seen under the ram")
		check(not line.dispose_waste("Compactor") and not game.town.pick_up(parts[id]), "And it goes only once")
		var before := press.blocks
		_settle()
		check(not press.pressing() and press.blocks == before + 1, "One block drops into the bin")
	if "--pictures" in OS.get_cmdline_user_args():
		await _pictures()

func _refusals() -> void:
	var iron: Array = _of("metal")
	_take(iron[0])
	game.use_station(press)
	check(line.held == iron[0] and not press.pressing(), "Metal stays in the hands")
	check(game.town.drop_at(Vector3(-15, 0.4, -62)), "Set it down")
	var kept: Array = line.catalog.keys().filter(func(id: String) -> bool: return line.is_valuable(id))
	check(kept.all(func(id: String) -> bool: return line.waste_destination(id) != "Compactor"),
			"No component is ever waste")

func _many() -> void:
	var loads: Array = _of("wood") + _of("fabric") + _of("ceramic") + _of("glass")
	var fed := 0
	var refused := 0
	for id: String in loads:
		# What still holds something up stays where it is.
		if not _take(id, true):
			continue
		# Some go in while the ram is moving: they wait for the next stroke.
		game.use_station(press)
		if line.held.is_empty():
			fed += 1
		else:
			refused += 1
		press._process(0.05)
	check(not refused and fed >= 100, "%d loads in a row, none refused" % fed)
	_settle()
	var shown := press.get_node("Blocks").get_child_count()
	check(not press.pressing() and press.get_node("Loads").get_child_count() == 0
			and press.get_node("Waiting").get_child_count() == 0, "All of them are pressed")
	check(press.blocks > Compactor.SHOWN and shown == Compactor.SHOWN,
			"%d blocks made, the bin shows %d and never fills" % [press.blocks, shown])

func _pictures() -> void:
	game.hud.hide()
	player.hide()
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 55.0
	camera.make_current()
	# A long load, to see it go in.
	var wide: Array = _of("wood")
	wide.sort_custom(func(a: String, b: String) -> bool: return _bulk(a) > _bulk(b))
	for row: Array in [["whole", Vector3(-1.6, 1.5, 3.0), 0.0], ["loaded", Vector3(0.3, 1.08, 1.5), 0.05],
			["pressing", Vector3(0.3, 1.08, 1.5), 0.4], ["block", Vector3(3.0, 1.3, 1.7), 5.0],
			["house_side", Vector3(1.2, 1.4, -3.2), 0.0]]:
		if row[0] == "loaded":
			_take(wide[0])
			game.use_station(press)
		press.set_process(false)
		for i in roundi(row[2] / 0.05):
			press._process(0.05)
		camera.look_at_from_position(press.to_global(row[1]), press.to_global(Vector3(0.1, 0.0, 0)))
		for i in 30:
			await process_frame
		await RenderingServer.frame_post_draw
		var file := ProjectSettings.globalize_path("user://demo_compactor_%s.png" % row[0])
		root.get_texture().get_image().save_png(file)
		print(file)
	press.set_process(true)
	camera.queue_free()
	player.show()

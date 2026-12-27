extends "res://tests/play_fixture.gd"

# Check the playable shortcut and both installed wardrobes in an isolated house.
func run() -> void:
	game = preload("res://tools/wardrobe_preview.tscn").instantiate()
	game.interactive = false
	game.plot_path = slot
	root.add_child(game)
	player = game.player
	tool = player.tool
	line = game.state.line
	parts = game.town.parts
	var start := player.global_position
	for tick in 12:
		await physics_frame
	check(player.is_on_floor() and player.global_position.distance_to(start) < 0.1, "Clear wardrobe start")
	player.set_physics_process(false)
	tool.set_physics_process(false)
	tool.scan(0)
	var doors := tool.target as ScrapComponent
	if not doors or doors.data.get("key") != "wardrobe_doors":
		check(false, "Start within reach of the wardrobe doors")
		await _photo("arrival")
		game.free()
		finish()
		return
	check(doors.bolts.size() == 4, "Four door fasteners on the wardrobe at spawn")
	await _photo("arrival")
	if "--arrival-only" in OS.get_cmdline_user_args():
		game.free()
		finish()
		return
	game.hud.hide()
	player.hide()
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.make_current()
	var center := doors.global_position
	camera.fov = 46.0
	camera.look_at_from_position(center + Vector3(-1.36, 0.29, 2.67), center + Vector3(0, 0, -0.08))
	await _photo("room")
	camera.fov = 39.0
	camera.look_at_from_position(center + Vector3(0.61, 0.21, 0.87), center + Vector3(0.03, 0, 0))
	await _photo("handles")
	var installed := 0
	for part: ScrapComponent in parts.values():
		if part.data.get("key") != "wardrobe_doors":
			continue
		installed += 1
		for i in part.bolts.size():
			check(sight(part.id, i), "%s screw %d reachable in room" % [part.id, i + 1])
	check(installed == 2, "Both bedrooms use the wardrobe")
	for i in doors.bolts.size():
		if sight(doors.id, i):
			turn_bolt(10)
	check(game.town.pick_up(doors), "Lift both doors in the bedroom")
	camera.fov = 46.0
	camera.look_at_from_position(center + Vector3(-0.88, 0.22, 2.85), center + Vector3(0, 0, -0.08))
	await _photo("interior")
	game.free()
	finish()

func _photo(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("user://wardrobe_" + label + ".png")
	check(root.get_texture().get_image().save_png(file) == OK, file)

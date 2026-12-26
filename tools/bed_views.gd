extends "res://tests/play_fixture.gd"

# Check the two playable starting views and capture how each bed fits its room.
func run() -> void:
	for key: String in ["single", "double"]:
		var scene := load("res://tools/%s_bed_preview.tscn" % key) as PackedScene
		game = scene.instantiate()
		game.interactive = false
		game.plot_path = slot
		root.add_child(game)
		player = game.player
		var start := player.global_position
		for tick in 12:
			await physics_frame
		check(player.is_on_floor() and player.global_position.distance_to(start) < 0.1, key + " clear start")
		var frame: ScrapComponent
		for part: ScrapComponent in game.town.parts.values():
			if part.data.get("key") == "bed_frame" and (part.data.size.x > 1.2) == (key == "double"):
				frame = part
				break
		if not frame:
			check(false, key + " missing bed")
			game.free()
			continue
		check(player.eyes.is_position_in_frustum(frame.global_position), key + " bed visible at spawn")
		player.tool.scan(0)
		var linen: ScrapComponent = game.town.parts[frame.data.object_id + "/bedding"]
		check(player.tool.target == linen, key + " bedding reachable at spawn")
		await _photo(key + "_arrival")
		game.hud.hide()
		player.hide()
		var camera := Camera3D.new()
		game.add_child(camera)
		camera.make_current()
		var center := frame.global_position
		camera.fov = 43.0
		camera.look_at_from_position(center + Vector3(2.4, 1.12, 1.61), center + Vector3(0, 0.03, 0))
		await _photo(key + "_bed")
		camera.fov = 49.0
		camera.look_at_from_position(center + Vector3(0.52, 0.84, 0.92), center + Vector3(-0.49, 0.14, 0))
		await _photo(key + "_linen")
		game.free()
		await process_frame
	finish()

func _photo(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("user://" + label + ".png")
	check(root.get_texture().get_image().save_png(file) == OK, file)

extends "res://tests/play_fixture.gd"

# Check the playable starting views and capture each bedroom.
func run() -> void:
	for key: String in ["single", "double", "bedside"]:
		var subject := key if key == "bedside" else key + "_bed"
		var scene := load("res://tools/%s_preview.tscn" % subject) as PackedScene
		game = scene.instantiate()
		game.interactive = false
		game.plot_path = slot
		root.add_child(game)
		player = game.player
		var start := player.global_position
		for tick in 12:
			await physics_frame
		check(player.is_on_floor() and player.global_position.distance_to(start) < 0.1, key + " clear start")
		player.tool.scan(0)
		if key == "bedside":
			var target := player.tool.target as ScrapComponent
			check(target != null and target.data.get("key") == "drawer", "Drawer reachable at spawn")
			await _photo("bedside_arrival")
			game.free()
			await process_frame
			continue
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
		var mattress: ScrapComponent = game.town.parts[frame.data.object_id + "/mattress"]
		check(player.tool.target == mattress, key + " mattress reachable at spawn")
		check(not game.town.parts.has(frame.data.object_id + "/bedding"), key + " no bedding")
		await _photo(key + "_mattress_arrival")
		game.hud.hide()
		player.hide()
		var camera := Camera3D.new()
		game.add_child(camera)
		camera.make_current()
		var center := frame.global_position
		if key == "single":
			camera.fov = 43.0
			camera.look_at_from_position(center + Vector3(2.4, 1.12, 1.61), center + Vector3(0, 0.03, 0))
			await _photo("single_mattress")
			var table := center + Vector3(-0.85, -0.2, 0.8)
			camera.fov = 39.0
			camera.look_at_from_position(table + Vector3(0.94, 0.42, 0.54), table + Vector3(0, 0.015, 0))
			await _photo("bedside_detail")
		else:
			camera.fov = 43.0
			camera.look_at_from_position(center + Vector3(2.83, 1.31, 0.93), center)
			await _photo("double_mattress")
		check(game.town.pick_up(mattress), key + " mattress lifts first")
		game.free()
		await process_frame
	finish()

func _photo(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("user://" + label + ".png")
	check(root.get_texture().get_image().save_png(file) == OK, file)

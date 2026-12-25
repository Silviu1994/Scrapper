extends SceneTree

# Visual fixture: use a unique layout path and the real appliance preview.
func _initialize() -> void:
	if "--offscreen" in OS.get_cmdline_user_args():
		process_frame.connect(RenderingServer.force_draw.bind(false))
	run.call_deferred()

func run() -> void:
	var game := preload("res://scenes/plot.tscn").instantiate()
	game.interactive = false
	game.plot_path = "user://grid-render-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await physics_frame
	await physics_frame
	var preview := preload("res://scripts/player/device_tool.gd").new()
	game.add_child(preview)
	preview.setup(game.plot, game.plot_path, game.town, game.hud)
	var target := Vector3(-19.9, 0, -80)
	preview._floor(target, MOUSE_BUTTON_NONE)
	game.hud.hide()
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.make_current()
	camera.look_at_from_position(target + Vector3(2.0, 2.3, 2.5), target)
	await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("user://grid_preview.png")
	root.get_texture().get_image().save_png(path)
	print(path)
	game.free()
	quit()

extends SceneTree

const Plot := preload("res://scripts/salvage/plot_layout.gd")
var path := "user://house-render-%d.json" % Time.get_ticks_usec()

func _initialize() -> void:
	if "--offscreen" in OS.get_cmdline_user_args():
		process_frame.connect(RenderingServer.force_draw.bind(false))
	_run.call_deferred()

func _capture(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var output := ProjectSettings.globalize_path("user://house_" + label + ".png")
	print(output)
	root.get_texture().get_image().save_png(output)

func _run() -> void:
	var layout := Plot.new()
	if not layout.place({"key": "small_house", "cell": Vector2i(1, 5), "turn": 0, "size": Vector2i.ONE}) or not layout.save(path).is_empty():
		push_error("Unable to stage isolated house layout")
		quit(1)
		return
	var game := preload("res://scenes/plot.tscn").instantiate()
	game.interactive = false
	game.plot_path = path
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.hud.hide()
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.current = true
	camera.fov = 55.0
	var pose: Transform3D = game.plot.pose(0)
	camera.look_at_from_position(pose * Vector3(8, 5, 10), pose * Vector3(0, 1.5, 0))
	await _capture("exterior")
	camera.look_at_from_position(pose * Vector3(0, 1.6, 1.8), pose * Vector3(0, 1.5, -2.5))
	await _capture("interior")
	camera.look_at_from_position(pose * Vector3(1.45, 1.52, -0.6), pose * Vector3(0, 1.0, -2.62))
	await _capture("bathroom")
	var bin := game.get_node("Crawler/Rubble bin") as Node3D
	var burner := game.get_node("Crawler/Wood burner") as Node3D
	var waste_center := (bin.global_position + burner.global_position) * 0.5
	camera.look_at_from_position(waste_center + Vector3(4.0, 2.3, -3.0), waste_center)
	await _capture("waste_stations")
	game.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit()

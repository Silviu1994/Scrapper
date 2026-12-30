extends "res://tests/testing_mode.gd"

# Photograph the furnished yard before setting out the five pieces for teardown.
# Coordinates follow the street map's yard devices, relative to the centre of the Family house.
const HOUSE := Vector3(-18.5, 0, -85.5)

func run() -> void:
	if DisplayServer.get_name() != "headless":
		await _backyard()
	await super.run()

func _backyard() -> void:
	var scene := load("res://tools/backyard_preview.tscn") as PackedScene
	game = scene.instantiate()
	game.interactive = false
	game.plot_path = folder + "/backyard.json"
	root.add_child(game)
	player = game.player
	var start := player.global_position
	for tick in 12:
		await physics_frame
	check(player.is_on_floor() and player.global_position.distance_to(start) < 0.1, "Clear backyard start")
	player.tool.scan(0)
	var target := player.tool.target as ScrapComponent
	check(target != null and target.data.get("object_title") == Devices.recipe("garden_table").title
		and target.data.get("key") == "top", "Garden tabletop in reach at spawn")
	var chairs := 0
	for part: ScrapComponent in game.town.parts.values():
		if part.data.get("key") == "garden_cloth" and player.eyes.is_position_in_frustum(part.global_position):
			chairs += 1
	check(chairs == 2, "Both garden chairs in view at spawn")
	await _photo("arrival")
	player.hide()
	game.hud.hide()
	camera = Camera3D.new()
	game.add_child(camera)
	camera.make_current()
	await _yard_view("wide", 62, Vector3(2.65, 2.4, -13.93), Vector3(1.14, 0.86, -8.8))
	await _yard_view("terrace", 43, Vector3(4.27, 1.3, -10.92), Vector3(1.68, 0.43, -8.8))
	await _yard_view("dining", 37, Vector3(1.47, 1.24, -11.15), Vector3(1.94, 0.39, -8.8))
	await _yard_view("table", 39, Vector3(1.45, 0.87, -6.6), Vector3(1.96, 0.415, -8.8))
	await _yard_view("slats", 38, Vector3(2.55, 1.65, -7.75), Vector3(2, 0.65, -8.8))
	await _yard_view("chair", 45, Vector3(2.01, 0.92, -10.07), Vector3(1.22, 0.39, -8.8))
	await _yard_view("grill", 40, Vector3(4.17, 1.04, -6.29), Vector3(5.2, 0.405, -7.8))
	await _yard_view("lid", 34, Vector3(4.69, 1.49, -8.43), Vector3(5.2, 0.81, -7.8))
	await _yard_view("line", 48, Vector3(-5.19, 1.47, -11.64), Vector3(-4.5, 0.92, -8.8))
	await _yard_view("laundry", 41, Vector3(-4.06, 1.63, -6.84), Vector3(-4.44, 1.35, -8.8))
	await _yard_view("porch", 43, Vector3(4.6, 1.3, 9.89), Vector3(1.1, 0.94, 6.45))
	await _yard_view("bench", 38, Vector3(3.74, 1.04, 8.35), Vector3(2.5, 0.38, 6.5))
	game.free()
	game = null
	await process_frame

func _yard_view(label: String, angle: float, eye: Vector3, focus: Vector3) -> void:
	camera.fov = angle
	camera.look_at_from_position(HOUSE + eye, HOUSE + focus)
	await _photo(label)

func _photo(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("user://backyard_" + label + ".png")
	check(root.get_texture().get_image().save_png(file) == OK, file)

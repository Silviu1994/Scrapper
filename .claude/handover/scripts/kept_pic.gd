extends "res://tests/play_fixture.gd"

# One picture set for each process, with one map loaded in it: -- job or -- board.
const OUT := "OLDPC-TEMP/new/kept/"
const CONTRACTS := preload("res://data/contracts.tres")
const STREET := preload("res://data/maps/street.tres")
const Main := preload("res://scripts/main.gd")
const Kept := preload("res://scripts/factory/kept_stock.gd")

var sol := folder + "/sol.json"

func _initialize() -> void:
	node_added.connect(func(node: Node):
		if node.scene_file_path == PLOT.resource_path:
			node.interactive = false
			node.plot_path = slot
			node.save_path = sol)
	super()

func shot(name: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")
	print("SHOT ", OUT + name + ".png")

func stocked(iron: int, kinds: Dictionary) -> void:
	var entries := []
	for kind: String in kinds:
		for i in kinds[kind]:
			entries.append({"kind": kind, "place": []})
	var file := FileAccess.open(sol, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 4, "iron": iron, "components": entries, "jobs": {"One house": 1},
		"last": {"melted": 46, "minimum": 45}}))
	file.close()

func rack_view(name: String) -> void:
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 70.0
	camera.make_current()
	game.hud.hide()
	var crawler: Node3D = game.town.crawler
	var z: float = crawler.stand("components")
	camera.look_at_from_position(crawler.to_global(Vector3(-0.9, 1.75, z - 0.2)), crawler.to_global(Vector3(2.0, 0.95, z)))
	await shot(name)
	var iz: float = crawler.stand("iron")
	camera.look_at_from_position(crawler.to_global(Vector3(-1.3, 1.75, (z + iz) * 0.5)), crawler.to_global(Vector3(2.0, 0.9, (z + iz) * 0.5)))
	camera.fov = 85.0
	await shot(name + "_both")
	camera.queue_free()
	player.eyes.make_current()
	game.hud.show()

func face_board() -> void:
	var board: Node3D = game.board
	player.global_position = board.to_global(Vector3(0, 0.02, 2.0))
	await physics_frame
	await physics_frame
	look(board.global_position + Vector3.UP * 1.4)
	game.hud.notify("")

func run() -> void:
	var layout := PlotLayout.new()
	layout.build_street()
	layout.save(slot)
	var many := {"motherboard": 9, "heating_element": 4, "motor": 3, "pump": 1, "generic_pump": 1, "compressor": 2,
		"heat_pump": 1, "transformer": 1, "gas_burner": 1, "magnetron": 1, "battery_pack": 2, "charger": 1,
		"cooling_fan": 1, "drive_unit": 1, "driving_computer": 1}
	if "job" in OS.get_cmdline_user_args():
		stocked(27, many)
		Main._next = [STREET, CONTRACTS.opening]
		await restore()
		print("on rack ", line.racked_parts.size(), " iron ", line.iron_to_sell())
		await rack_view("parts_rack_new_job")
		var crawler: Node3D = game.town.crawler
		var z: float = crawler.stand("components")
		player.global_position = crawler.to_global(Vector3(-0.2, 0.02, z))
		await physics_frame
		await physics_frame
		look(crawler.to_global(Vector3(1.9, 1.3, z)))
		game.hud.notify("")
		await shot("parts_job_player")
		iron_job(0)
		game.use_station(game.get_node("Crawler/ContractButton"))
		await shot("parts_finish_question")
	else:
		stocked(10, many)
		await restore()
		await face_board()
		print("refusal: ", game.board.prompt())
		await shot("parts_refused_iron")
		game.save.iron = 0
		var full: Array[Dictionary] = []
		for i in 40:
			full.append({"kind": "compressor", "place": []})
		game.save.components = full
		game.board.update(Kept.refusal(game.save, game.board.job, game._offered), game.board._keeps)
		await face_board()
		print("refusal: ", game.board.prompt())
		await shot("parts_refused_components")
	print("meshes kept: boxes ", Geo._boxes.size(), " drums ", Geo._drums.size(), " rounded ", Geo._rounded_meshes.size())
	DirAccess.remove_absolute(sol)
	finish()

extends RefCounted

# The truck from outside and in, for looking at: `render.gd -- --truck-only`. With `--depot` as well,
# only the loading bay.
const PREVIEW := preload("res://tools/sol_base_preview.tscn")
const DEPOT := preload("res://tools/sol_depot_preview.tscn")
const Layout := preload("res://scripts/factory/truck_layout.gd")

# A graphics card out of room floods the log and hangs the window: end at the first such error.
class Stop extends Logger:
	func _log_error(_f: String, _file: String, _line: int, code: String, rationale: String, _n: bool,
			_t: int, _b: Array[ScriptBacktrace]) -> void:
		if "create buffer" in code + rationale:
			printraw("Out of graphics memory, stopping.\n")
			OS.kill(OS.get_process_id())

var tree: SceneTree
var game: Node
var camera: Camera3D
var crawler: Node3D

func run(render: SceneTree) -> void:
	tree = render
	OS.add_logger(Stop.new())
	# `--lengths` draws only the longer trailers, `--yard` only the Sol yard, `--depot` only the loading bay.
	var only := OS.get_cmdline_user_args()
	if "--depot" in only:
		await _depot()
		return
	if "--lengths" not in only and "--yard" not in only:
		await _outside_and_in()
	if "--yard" not in only:
		for panels: int in [5, 7]:
			await _length(panels)
	if "--lengths" not in only:
		await _yard()

func _outside_and_in() -> void:
	await _open(Layout.SMALL.duplicate(true))
	var cab := Layout.cab_start(3)
	var radio: Vector3 = crawler.radio_spot()
	for row: Array in [
			["front", 45.0, Vector3(-9.5, 1.7, 20.0), Vector3(0, 0.9, 7.5)],
			["nose", 45.0, Vector3(1.2, 1.0, 21.0), Vector3(0, 1.3, 11)],
			["back", 45.0, Vector3(3.5, 1.9, -11.0), Vector3(0, 0.9, 1)],
			["house_side", 45.0, Vector3(-17, 1.2, 5.6), Vector3(0, 1.0, 5.6)],
			["far_side", 45.0, Vector3(17, 1.2, 5.6), Vector3(0, 1.0, 5.6)],
			["from_house", 50.0, Vector3(-12, 3.4, -5.0), Vector3(-0.5, 0.8, 6)],
			["from_far_front", 50.0, Vector3(10, 4.5, 18.0), Vector3(0, 0.8, 7)],
			["wheels", 55.0, Vector3(-7.2, 0.3, 6.0), Vector3(-3, -0.2, 8.0)],
			["inside_from_ramp", 75.0, Vector3(0.1, 1.6, -0.2), Vector3(-0.2, 1.25, 8)],
			["inside_from_cab_door", 75.0, Vector3(0.2, 1.62, 7.0), Vector3(-0.3, 1.0, 0)],
			["rack_side", 70.0, Vector3(-1.5, 1.6, 2.0), Vector3(2.2, 1.0, 4.3)],
			["passage", 70.0, Vector3(0.15, 1.6, 5.6), Vector3(0, 1.35, 10)],
			["passage_close", 80.0, Vector3(-0.5, 1.6, cab - 0.75), Vector3(0.5, 1.2, cab + 1)],
			["cab_from_door", 80.0, Vector3(0, 1.65, cab + 0.25), Vector3(0, 1.1, cab + 4)],
			["cab_bed", 75.0, Vector3(1.0, 1.75, cab + 3.0), Vector3(-1.9, 0.6, cab + 1.2)],
			["cab_radio_side", 75.0, Vector3(-1.0, 1.65, cab + 2.6), Vector3(2.0, 1.1, cab + 1.0)],
			["cab_from_windscreen", 80.0, Vector3(-0.3, 1.65, cab + 3.6), Vector3(0.2, 1.0, cab)],
			["cab_console", 65.0, Vector3(0.1, 1.65, cab + 2.3), Vector3(0.2, 1.0, cab + 4.2)],
			["cab_driver", 70.0, Vector3(0.74, 1.66, cab + 2.9), Vector3(0.45, 1.15, cab + 4.1)],
			["cab_toy_car", 35.0, Vector3(0.78, 1.55, cab + 3.1), Vector3(1.05, 1.17, cab + 3.95)],
			["cab_bear", 45.0, Vector3(-0.75, 1.65, cab + 1.7), Vector3(-1.75, 0.88, cab + 1.93)],
			["cab_seat", 50.0, Vector3(-1.0, 1.35, cab + 2.0), Vector3(0.74, 0.72, cab + 3.3)],
			["cab_wheel", 75.0, Vector3(1.9, 1.65, cab + 2.6), Vector3(0.6, 0.8, cab + 3.7)],
			["radio_close", 45.0, radio + Vector3(1.2, 0.2, 0.15), radio + Vector3(0, -0.1, 0)],
			["tool_wall_hand", 50.0, Vector3(0.2, 1.65, 1.6), Vector3(-2.7, 1.6, 1.41)]]:
		await _shot(row[0], row[1], row[2], row[3])
	# The cab's side doors, shut and then open.
	var door := cab + (Layout.SIDE_DOOR_FROM + Layout.SIDE_DOOR_TO) * 0.5
	for open: bool in [false, true]:
		for side_door: SideDoor in crawler.side_doors:
			side_door.snap(open)
		var state := "open" if open else "shut"
		for row: Array in [
				["cab_strip", 95.0, Vector3(-0.1, 2.45, cab + 1.2), Vector3(0, 0.2, door + 0.2)],
				["cab_far_door", 80.0, Vector3(-0.7, 1.65, door - 0.9), Vector3(2.6, 0.8, door + 0.2)],
				["cab_house_door", 80.0, Vector3(0.7, 1.65, door - 0.9), Vector3(-2.6, 0.8, door + 0.2)],
				["outside_far_door", 55.0, Vector3(8.0, 0.9, door - 3.2), Vector3(2.8, 0.5, door)],
				["outside_house_door", 55.0, Vector3(-8.0, 0.9, door - 3.2), Vector3(-2.8, 0.5, door)],
				["corner", 50.0, Vector3(-12.0, 2.6, Layout.front(3) + 8.0), Vector3(0, 0.9, 7.5)]]:
			await _shot("%s_%s" % [row[0], state], row[1], row[2], row[3])
	crawler.show_tools(GameState.booth_tools(), ["screwdriver", "wrench", "powered"])
	await _shot("tool_wall_electric", 50.0, Vector3(0.2, 1.65, 1.6), Vector3(-2.7, 1.6, 1.41))
	game.free()
	await tree.process_frame

func _length(panels: int) -> void:
	var sections := Layout.SMALL.duplicate(true)
	while sections.size() < panels:
		sections.append({})
	await _open(sections)
	var middle := Layout.front(panels) * 0.5
	await _shot("length_%d" % panels, 45.0, Vector3(-(15 + panels * 2.0), 2.0, middle), Vector3(0, 0.7, middle))
	game.free()
	await tree.process_frame

# Backed into the Sol yard's open gate.
func _yard() -> void:
	var path := "user://render-%d.json" % Time.get_ticks_usec()
	game = PREVIEW.instantiate()
	game.interactive = false
	game.plot_path = path
	game.save_path = path + ".sol"
	tree.root.add_child(game)
	await _look_from_here()
	for row: Array in [["yard_from_inside", 70.0, Vector3(5.5, 1.9, -7.5), Vector3(-0.5, 0.9, 1.5)],
			["yard_up_the_ramp", 65.0, Vector3(0.6, 0.7, -7.5), Vector3(0, 1.1, 2)],
			["yard_from_outside", 55.0, Vector3(-11, 1.8, 17), Vector3(0, 0.9, 5)],
			["yard_gate_beside", 60.0, Vector3(8.5, 1.5, 6), Vector3(1, 0.8, 0)],
			["yard_cab_door", 60.0, Vector3(9.0, 1.2, 9.0), Vector3(2.6, 0.7, 11.8)],
			["yard_cab_inside", 80.0, Vector3(0, 1.65, 9.6), Vector3(2.0, 0.9, 12.3)]]:
		await _shot(row[0], row[1], row[2], row[3])
	DirAccess.remove_absolute(path + ".sol")
	game.free()
	await tree.process_frame

# The loading bay with the whole truck in it, from where the player will see it, and the frame rate.
func _depot() -> void:
	var path := "user://render-%d.json" % Time.get_ticks_usec()
	game = DEPOT.instantiate()
	game.interactive = false
	game.plot_path = path
	game.save_path = path + ".sol"
	tree.root.add_child(game)
	await _look_from_here()
	var cab := Layout.cab_start(3)
	var door := cab + (Layout.SIDE_DOOR_FROM + Layout.SIDE_DOOR_TO) * 0.5
	var wheel := Vector3(0.74, 1.62, cab + 3.1)
	for row: Array in [
			["seat", 75.0, wheel, Vector3(0.6, 1.4, cab + 10)],
			["seat_window_house", 75.0, wheel + Vector3(-0.3, 0, 0), Vector3(-6, 1.3, cab + 4)],
			["seat_window_far", 75.0, wheel, Vector3(6, 1.3, cab + 4)],
			["ramp_foot", 75.0, Vector3(0.6, 0.55, -7.2), Vector3(0, 1.0, 2)],
			["beside", 75.0, Vector3(-6.0, 0.55, -3.0), Vector3(-1.5, 0.6, 7)],
			["beside_far", 75.0, Vector3(5.6, 0.55, 16.0), Vector3(2.0, 0.6, 5)],
			["from_gate", 70.0, Vector3(-2.5, 0.55, 21.0), Vector3(0.5, 0.9, 6)],
			["gate_near", 75.0, Vector3(3.5, 0.55, 14.5), Vector3(-1.0, 0.6, 23)],
			["work_floor", 75.0, Vector3(4.5, 0.55, -4.0), Vector3(-5, -0.5, -9)],
			["overview", 55.0, Vector3(-24, 19, -16), Vector3(1, -1, 8)],
			["from_roof", 75.0, Vector3(0, 5.2, 4), Vector3(-10, 3, -8)]]:
		await _shot(row[0], row[1], row[2], row[3])
	for side_door: SideDoor in crawler.side_doors:
		side_door.snap(true)
	await _shot("door_open", 70.0, Vector3(-6.2, 0.55, door - 4.0), Vector3(-2.6, 0.3, door))
	# The frame rate as the player sees it, standing and then seated.
	game.player.show()
	game.hud.show()
	for row: Array in [["on arrival", null], ["at the wheel", wheel]]:
		if row[1] == null:
			camera.global_transform = game.player.eyes.global_transform
			camera.fov = game.player.eyes.fov
		else:
			camera.fov = 75.0
			camera.look_at_from_position(crawler.to_global(wheel), crawler.to_global(Vector3(0.6, 1.4, cab + 10)))
		for i in 30:
			await tree.process_frame
		if row[1] == null:
			await tree.capture("truck_arrival")
		var from := Time.get_ticks_usec()
		var frames := 0
		while Time.get_ticks_usec() - from < 4000000:
			await tree.process_frame
			frames += 1
		print("FPS %s at %s: %.0f" % [row[0], tree.root.size, frames / ((Time.get_ticks_usec() - from) / 1000000.0)])
	DirAccess.remove_absolute(path + ".sol")
	game.free()
	await tree.process_frame

func _open(sections: Array[Dictionary]) -> void:
	var path := "user://render-%d.json" % Time.get_ticks_usec()
	preload("res://scripts/salvage/plot_layout.gd").new().save(path)
	game = preload("res://scenes/plot.tscn").instantiate()
	game.interactive = false
	game.plot_path = path
	game.save_path = path + ".sol"
	game.get_node("Crawler").sections = sections
	tree.root.add_child(game)
	DirAccess.remove_absolute(path)
	await _look_from_here()

func _look_from_here() -> void:
	await tree.physics_frame
	await tree.physics_frame
	game.player.set_physics_process(false)
	game.player.hide()
	game.hud.hide()
	camera = Camera3D.new()
	game.add_child(camera)
	camera.make_current()
	crawler = game.get_node("Crawler")

func _shot(label: String, fov: float, from: Vector3, to: Vector3) -> void:
	camera.fov = fov
	camera.look_at_from_position(crawler.to_global(from), crawler.to_global(to))
	for i in 6:
		await tree.process_frame
	await tree.capture("truck_" + label)

extends "res://tests/play_fixture.gd"

const OUT := "OLDPC-TEMP/old/bench_"
const BENCH := Vector3(-19, 0, -80)
const CABINET := Vector3(-16.9, 0, -80)
var lens: Camera3D

func run() -> void:
	var yard := (load("res://tools/garage_preview.tscn") as PackedScene).instantiate()
	yard.interactive = false
	yard.yard_path = folder + "/yard.json"
	root.add_child(yard)
	game = yard.game
	player = game.player
	tool = player.tool
	state = game.state
	line = state.line
	parts = game.town.parts
	for tick in 20:
		await physics_frame
	player.set_physics_process(false)
	tool.set_physics_process(false)
	lens = Camera3D.new()
	game.add_child(lens)
	await mine("both_player")
	await view("both_side", Vector3(-17.6, 2.1, -83.2), Vector3(-17.9, 0.85, -80.0), 55.0)
	await view("bench_near", Vector3(-19.5, 1.65, -81.8), Vector3(-19.1, 0.95, -80.0), 50.0)
	await view("bench_end", Vector3(-21.3, 1.3, -80.9), Vector3(-19.8, 0.75, -80.0), 40.0)
	await view("cabinet_near", Vector3(-16.2, 1.5, -82.4), Vector3(-16.9, 0.9, -80.0), 45.0)
	await view("cabinet_castors", Vector3(-16.2, 0.5, -81.4), Vector3(-16.9, 0.12, -80.1), 40.0)
	await view("workbench_00_front", BENCH + Vector3(-1.4, 2.0, -2.9), BENCH + Vector3.UP * 0.7, 45.0)
	await view("workbench_00_back", BENCH + Vector3(-1.4, 2.0, 2.9), BENCH + Vector3.UP * 0.7, 45.0)
	await view("tool_cabinet_00_front", CABINET + Vector3(-1.4, 2.2, -2.9), CABINET + Vector3.UP * 0.9, 45.0)
	await view("tool_cabinet_00_back", CABINET + Vector3(1.4, 2.2, 2.9), CABINET + Vector3.UP * 0.9, 45.0)
	# The pegboard aimed at from the front, as the card shows it.
	var board: ScrapComponent = parts["device_1/hook_panel"]
	player.global_position = Vector3(board.global_position.x - 0.3, 0.02, -81.7)
	look(Vector3(board.global_position.x - 0.3, 1.3, board.global_position.z))
	tool.scan(0.1)
	await mine("pegboard_card")
	await off("device_1/vise")
	await bench("workbench_01_vise")
	await off("device_1/hook_panel")
	await bench("workbench_02_hook_panel")
	strip("device_1/drawer_unit")
	player.global_position = Vector3(-19, 0.02, -82.6)
	look(Vector3(-19, 1.2, -80))
	tool.scan(0.1)
	await mine("drawer_unit_held")
	game.town.drop_at(Vector3(-21.6, 0.4, -82.4))
	await bench("workbench_03_drawer_unit")
	await off("device_1/shelf")
	await bench("workbench_04_bench_shelf")
	game.town.pick_up_device(parts["device_1/legs"])
	select_key(KEY_T)
	player.global_position = BENCH + Vector3(0, 0.02, -1.5)
	look(BENCH + Vector3.UP * 0.4)
	print("turned ", game.town.drop_at(BENCH))
	await physics_frame
	await physics_frame
	look(parts["device_1/legs"].bolts[0].global_position)
	tool.scan(0.1)
	await mine("workbench_05_turned_over")
	await off("device_1/legs")
	await bench("workbench_06_bench_legs")
	for row: Array in [["left_door", "01_left_cabinet_door"], ["right_door", "02_right_cabinet_door"],
			["shelf", "03_cabinet_shelf"], ["top_drawer", "04_top_drawer"], ["middle_drawer", "05_middle_drawer"],
			["bottom_drawer", "06_bottom_drawer"]]:
		await off("device_2/" + row[0])
		await view("tool_cabinet_" + row[1], CABINET + Vector3(-1.1, 2.3, -2.7), CABINET + Vector3.UP * 0.85, 45.0)
	finish()

func off(id: String) -> void:
	check(strip(id) and game.town.drop_at(Vector3(-23 + line.dropped.size() * 0.3, 0.4, -86)), "Off " + id)
	await physics_frame

func bench(label: String) -> void:
	await view(label, BENCH + Vector3(-1.4, 2.3, -2.7), BENCH + Vector3.UP * 0.6, 45.0)

# What the player sees, with the hands and the cards.
func mine(label: String) -> void:
	player.show()
	game.hud.show()
	player.eyes.make_current()
	await shot(label)

func view(label: String, eye: Vector3, target: Vector3, fov: float) -> void:
	player.hide()
	game.hud.hide()
	lens.fov = fov
	lens.look_at_from_position(eye, target)
	lens.make_current()
	await shot(label)

func shot(label: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + label + ".png")
	print(OUT + label + ".png")

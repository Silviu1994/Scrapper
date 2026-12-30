extends "res://tests/play_fixture.gd"

const OUT := "OLDPC-TEMP/new/lifttest/"
var car: Vector3
var lift: VehicleLift

func run() -> void:
	var yard = load("res://tools/vehicle_lift_preview.tscn").instantiate()
	yard.interactive = false
	root.add_child(yard)
	game = yard.game
	player = game.player
	tool = player.tool
	line = game.state.line
	player.set_physics_process(false)
	tool.set_physics_process(false)
	car = yard.CAR_AT
	lift = yard.lift
	await frames(30)
	await shot("button_down", Vector3(3.1, 0, 0.0), Vector3(1.98, 1.28, 0))
	for amount: float in [0.55, 1.0]:
		lift.snap(true)
		lift.progress = amount
		lift.goal = amount
		lift._pose()
		await frames(3)
		await shot("button_%d" % int(amount * 100), Vector3(3.1, 0, 0.5), Vector3(1.95, 1.5 if amount < 1.0 else 1.8, 0))
	await shot("pad_front", Vector3(1.9, 0, 1.7), Vector3(0.68, 2.0, 0.6))
	await shot("pad_side", Vector3(2.5, 0, -0.55), Vector3(0.68, 2.02, -0.55))
	await shot("pad_inside", Vector3(-0.2, 0, -0.1), Vector3(0.68, 2.0, 0.6))
	# Stopped half way down with the ladder underneath: what the button and a car part then say.
	lift.press()
	await frames(150)
	var ladder: Node3D = game.town.ladder
	ladder.global_position = car + Vector3(0, 0.01, 0.4)
	await frames(10)
	print("waiting='", lift.waiting, "' progress=", lift.progress)
	await shot("waiting_button", Vector3(3.1, 0, 0.0), Vector3(1.98, 1.28, 0))
	var y: float = 0.86 + lift.rise * lift.progress
	await shot("waiting_part", Vector3(0.2, 0, 3.4), Vector3(0.0, y, 1.9))
	quit()

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func shot(label: String, from: Vector3, at: Vector3) -> void:
	await frames(3)
	player.global_position = car + from
	look(car + at)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + label + ".png")
	print(label)

extends RefCounted

# Views of the car for render.gd --car-only, whole and on the way apart.
const Fixture := preload("res://tests/play_fixture.gd")
const HOME := Vector3(0, 0, -70)
var view: SceneTree
var game: Node
var town: ScrapTown
var camera: Camera3D
var _dropped := 0

func run(tree: SceneTree) -> void:
	view = tree
	var layout := Fixture.PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "car", "x": 0, "z": -700, "turn": 0}
	game = view._open(layout)
	await view.physics_frame
	await view.physics_frame
	game.hud.timer = 0
	game.hud.hide()
	town = game.town
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(12, 0.01, -66)
	camera = Camera3D.new()
	game.add_child(camera)
	camera.fov = 45.0
	camera.make_current()
	# Eye level is 1.6 m.
	await _shot("front", Vector3(0, 1.6, 6.2), Vector3(0, 0.7, 0))
	await _shot("side", Vector3(6.8, 1.6, 0), Vector3(0, 0.6, 0))
	await _shot("behind", Vector3(-1.6, 1.6, -5.6), Vector3(0, 0.7, 0))
	await _shot("three_quarter", Vector3(3.9, 1.7, 4.3), Vector3(0, 0.55, 0))
	await _draw_calls()
	await _off(["door_l"])
	await _shot("doorway", Vector3(2.6, 1.6, -0.3), Vector3(0, 0.7, 0.35))
	await _off(["hood"])
	await _shot("hood_open", Vector3(1.0, 2.0, 3.2), Vector3(0, 0.55, 1.35))
	await _off(["front_bumper", "charger"])
	await _shot("bumper_off", Vector3(-0.9, 1.3, 3.5), Vector3(0, 0.5, 1.5))
	await _off(["door_r"])
	await _shot("cabin", Vector3(2.0, 2.1, -0.7), Vector3(-0.1, 0.65, 0.35))
	await _off(["dash"])
	await _shot("computer", Vector3(1.5, 1.5, -0.2), Vector3(0.3, 0.7, 0.8))
	await _off(["computer", "seat_l", "seat_r", "bench", "carpet"])
	await _shot("battery_packs", Vector3(2.0, 2.2, -0.9), Vector3(0, 0.25, 0.05))
	await _off(["battery_front", "battery_middle", "battery_rear", "drive", "fan", "rear_window", "tailgate",
		"rear_bumper", "windshield", "roof", "wing_l", "wing_r", "side_l", "side_r", "wheel_fl", "wheel_rl",
		"wheel_fr", "wheel_rr"])
	await _shot("bare_frame", Vector3(3.6, 1.9, 2.8), Vector3(0, 0.3, 0))
	await _shot("bare_frame_side", Vector3(4.6, 1.0, 0), Vector3(0, 0.3, 0))
	await _kept()
	game.hud.show()
	camera.current = false
	game.player.eyes.make_current()
	game._edit_layout()
	game.editor._select("car")
	await view.capture("car_editor")
	game.free()
	await view.process_frame

func _shot(label: String, from: Vector3, at: Vector3) -> void:
	camera.look_at_from_position(HOME + from, HOME + at)
	await view.capture("car_" + label)

func _off(keys: Array) -> void:
	for key: String in keys:
		var part: ScrapComponent = town.parts["device_1/" + key]
		for i in part.bolts.size():
			town.turn(part, i, 10)
		if not town.pick_up(part):
			push_error("Could not take off " + key + ": " + town.line.blocker(part.id))
			continue
		town.drop_at(Vector3(-24 + _dropped % 8 * 3, 0.5, -55 - _dropped / 8 * 2))
		_dropped += 1
		await view.physics_frame

# Draw calls with and without the car from the same spot, shadows included.
func _draw_calls() -> void:
	var drawn := 0
	for part: ScrapComponent in town.parts.values():
		drawn += part.find_children("*", "GeometryInstance3D", true, false).size()
	print("Drawn objects in the car: ", drawn)
	for at: Vector3 in [Vector3(3.9, 1.7, 4.3), Vector3(1.8, 1.6, 0.3), Vector3(12, 1.7, 14)]:
		var counts: Array[int] = []
		for shown: bool in [true, false]:
			for part: ScrapComponent in town.parts.values():
				part.visible = shown
			camera.look_at_from_position(HOME + at, HOME + Vector3(0, 0.6, 0))
			for i in 3:
				await view.process_frame
			await RenderingServer.frame_post_draw
			counts.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		for part: ScrapComponent in town.parts.values():
			part.visible = true
		print("Draw calls from %s: %d with the car, %d without, car %d" % [at, counts[0], counts[1], counts[0] - counts[1]])

# The five kinds of part, side by side, then on the rack.
func _kept() -> void:
	var keys := ["battery_front", "drive", "charger", "computer", "fan"]
	var places := [-2.0, -0.85, 0.15, 0.85, 1.55]
	var stage := HOME + Vector3(0, 0, 6)
	for part: ScrapComponent in town.parts.values():
		part.visible = part.data.key in keys
	# Freeze first and let physics settle, or a freshly dropped body snaps back.
	for part: ScrapComponent in town.parts.values():
		part.freeze = true
	for i in 3:
		await view.physics_frame
	for i in keys.size():
		var part: ScrapComponent = town.parts["device_1/" + keys[i]]
		part.global_transform = Transform3D(Basis.IDENTITY, stage + Vector3(places[i], part.loose_size().y * 0.5, 0))
	camera.fov = 40.0
	camera.look_at_from_position(stage + Vector3(-0.1, 2.3, 3.6), stage + Vector3(-0.2, 0.1, 0))
	await view.capture("car_five_parts")
	camera.look_at_from_position(stage + Vector3(1.0, 0.9, 1.3), stage + Vector3(1.1, 0.1, 0))
	await view.capture("car_five_parts_close")
	var rack: WorkshopRack = town.component_rack
	var spots := {"battery_front": Vector3(-0.45, 0.3, 0.6), "drive": Vector3(0.55, 0.3, 0.6),
		"charger": Vector3(-0.6, 1.25, 0.4), "computer": Vector3(0.05, 1.25, 0.4), "fan": Vector3(0.6, 1.25, 0.4)}
	for key: String in keys:
		var id := "device_1/" + key
		town.pick_up(town.parts[id])
		if not rack.store(town, {"collider": rack, "position": rack.to_global(spots[key])}):
			push_error("No room on the rack for " + key)
	camera.fov = 55.0
	var front := rack.to_global(Vector3(0, 1.7, 2.3))
	camera.look_at_from_position(front, rack.to_global(Vector3(0, 0.9, 0)))
	await view.capture("car_rack")

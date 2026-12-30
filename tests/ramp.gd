extends "res://tests/play_fixture.gd"

# The ramp as the back door: closed and opened from both buttons, what it waits for, that the
# closed truck lets nothing through, and that it stays down with no buttons in the Sol yard.
const SOL_YARD := preload("res://data/maps/sol_yard.tres")
const ART := preload("res://scripts/factory/ramp_art.gd")

var crawler: Node3D
var ramp: RampDoor
var outside: FoldButton
var inside: FoldButton
var said: Array[String] = []

func run() -> void:
	var layout := PlotLayout.new()
	check(layout.save(slot).is_empty(), "Save an empty layout")
	await restore()
	_find()
	check(ramp.progress == 0.0 and ramp.buttons.size() == 2, "Open at the start, with two buttons")
	await _walk_up("Walk up the ramp and down")
	await _from_each_button()
	await _closed()
	await _waits()
	await _player_inside()
	await _the_rest()
	await _yard()
	finish()

func _find() -> void:
	crawler = game.get_node("Crawler")
	ramp = crawler.ramp
	if ramp.buttons.size() == 2:
		outside = ramp.buttons[0]
		inside = ramp.buttons[1]
	game.town.notice.connect(func(message: String) -> void: said.append(message))
	ramp.held_up.connect(func(reason: String) -> void: said.append(reason))

# A spot by the workshop, in its own coordinates: z runs forward from the ramp's top.
func _spot(x: float, z: float, y := 0.02) -> Vector3:
	return crawler.to_global(Vector3(x, y, z))

func _stand(at: Vector3) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.force_update_transform()
	await physics_frame
	await physics_frame

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _settle() -> int:
	var frames := 0
	while ramp.moving() and frames < 600:
		await physics_frame
		frames += 1
	await _frames(2)
	return frames

# Walks the player from one spot to another, falling where there is no floor.
func _walk(from: Vector3, to: Vector3) -> Vector3:
	await _stand(from)
	await walk_to(Vector2(to.x, to.z))
	return crawler.to_local(player.global_position)

func _walk_up(label: String) -> void:
	var ground := -1.08
	var top := await _walk(_spot(0, -5.0, ground + 0.02), _spot(0, 1.5))
	check(top.z > 1.3 and absf(top.y) < 0.05, "%s: up into the truck %s" % [label, top])
	var bottom := await _walk(_spot(0.6, 1.5), _spot(0.6, -5.0))
	check(bottom.z < -4.8 and absf(bottom.y - ground) < 0.08, "%s: and down again %s" % [label, bottom])

# Aim at a button from a standing spot and press E.
func _press(button: FoldButton) -> bool:
	var at := _spot(2.6, -1.3, -1.06) if button == outside else _spot(1.6, 1.6)
	await _stand(at)
	look(button.global_position)
	if tool.target != button:
		return false
	press_e()
	return true

func _from_each_button() -> void:
	check(game.hud.fold_prompt(ramp) == "[ E ]   Close the back", "The card: " + game.hud.fold_prompt(ramp))
	check(await _press(outside) and ramp.goal == 1.0, "E outside starts closing it")
	await _frames(60)
	check(ramp.progress > 0.2 and ramp.progress < 0.8 and ramp._lowered[0].disabled and ramp._closed[0].disabled,
		"Part way it pushes nothing")
	var frames := await _settle() + 60
	check(ramp.progress == 1.0 and frames >= 165 and frames <= 200 and outside.lit and inside.lit,
		"Closed in about 3 seconds, both buttons lit: %d frames" % frames)
	check(game.hud.fold_prompt(ramp) == "[ E ]   Open the back", "The card: " + game.hud.fold_prompt(ramp))
	check(await _press(inside) and ramp.goal == 0.0, "E inside starts opening it")
	await _settle()
	check(ramp.progress == 0.0 and not outside.lit, "Open again")
	await _walk_up("Reopened")
	check(await _press(inside) and ramp.goal == 1.0, "E inside closes it")
	await _settle()
	check(await _press(outside) and ramp.goal == 0.0, "E outside opens it")
	await _settle()
	check(ramp.progress == 0.0, "Down")

# Nothing gets through it: not the player, not the eye, not a load.
func _closed() -> void:
	ramp.snap(true)
	await _frames(2)
	for x: float in [-1.9, -1.0, 0.0, 1.0, 1.9]:
		var out := await _walk(_spot(x, 2.0), _spot(x, -3.0))
		check(out.z > 0.3, "Not out at x %.1f: %s" % [x, out])
	var at_back := await _walk(_spot(0, -3.0, -1.06), _spot(0, 2.0))
	check(at_back.z < 0.0, "Nor in from the ground: %s" % at_back)
	var space := crawler.get_world_3d().direct_space_state
	var holes: Array[String] = []
	for x in 40:
		for y in 30:
			var point := Vector3(-1.95 + x * 0.1, 0.05 + y * 0.105, 0.0)
			var ray := PhysicsRayQueryParameters3D.create(crawler.to_global(point + Vector3(0, 0, -1.5)),
					crawler.to_global(point + Vector3(0, 0, 1.5)), 3)
			if space.intersect_ray(ray).is_empty():
				holes.append(str(point))
	check(holes.is_empty(), "No ray gets through the back: %s" % [holes.slice(0, 5)])
	# A load in the hands, at the door from inside and from outside.
	for from: Array in [[_spot(0, 0.9), _spot(0, -3, 0.3)], [_spot(0, -0.8, -1.06), _spot(0, 3, 0.3)]]:
		await _stand(from[0])
		look(from[1])
		var point := tool._drop_point(player.eyes.global_position - player.eyes.global_basis.z.slide(Vector3.UP).normalized() * 1.4)
		var side := signf(crawler.to_local(player.global_position).z)
		check(not point.is_finite() or signf(crawler.to_local(point).z) == side,
			"A load cannot be set down on the other side: %s" % point)
	ramp.snap(false)
	await _frames(2)

# Something set down, the worktable or the ladder in the way keeps it where it is.
func _waits() -> void:
	var block := _block()
	await _stand(_spot(0, -9, -1.06))
	for case: Array in [["lying on the ramp", Vector3(0.5, -0.35, -2.0), "Clear the ramp first"],
			["just inside, where it swings", Vector3(0.5, 2.3, 0.25), "Something is in the way"]]:
		block.global_position = crawler.to_global(case[1])
		await _frames(2)
		check(ramp.press() == case[2] and ramp.goal == 0.0, "A load %s: %s" % [case[0], ramp.blocker()])
	block.global_position = _spot(0, -20)
	await _stand(_spot(0, -2.0, -0.45))
	check(ramp.press() == "Step off the ramp first", "The player on the ramp: " + ramp.blocker())
	# The ladder or the table set down on it counts too.
	var table: Gear = game.town.worktable
	await _stand(_spot(0, -6, -1.06))
	table.global_position = _spot(0, -2.0, -0.5)
	await _frames(2)
	check(ramp.press() == "Clear the ramp first", "The worktable on it: " + ramp.blocker())
	table.go_home()
	await _frames(2)
	# In the way once it moves: it waits, says why, and goes on once that is gone.
	check(ramp.press().is_empty(), "Send it up: " + ramp.blocker())
	await _frames(30)
	said.clear()
	block.global_position = crawler.to_global(Vector3(0.5, 2.3, 0.25))
	await _frames(100)
	var reached := ramp.progress
	await _frames(30)
	check(reached < 1.0 and ramp.progress == reached and said == ["Something is in the way"],
		"It waits for the load: %.2f %s" % [reached, said])
	check(game.hud.fold_prompt(ramp) == "Something is in the way   /   [ E ] Send it back",
		"The card says why: " + game.hud.fold_prompt(ramp))
	check(ramp.press().is_empty() and ramp.goal == 0.0, "Pressing again sends it back")
	await _settle()
	check(ramp.progress == 0.0, "Down again")
	block.global_position = _spot(0, -20)
	await _frames(2)
	ramp.press()
	await _frames(30)
	block.global_position = crawler.to_global(Vector3(0.5, 2.3, 0.25))
	await _frames(100)
	block.global_position = _spot(0, -20)
	await _settle()
	check(ramp.progress == 1.0, "With the load gone it goes on: %.2f %s %s" % [ramp.progress, ramp.goal, ramp.waiting])
	# Opening, with the player where it comes down: before it starts, and walking in.
	await _stand(_spot(0.3, -2.5, -1.06))
	var refused := ramp.press()
	check(refused == "Step out of the way first" and ramp.goal == 1.0, "It will not come down on the player: " + refused)
	await _stand(_spot(0, -9, -1.06))
	check(ramp.press().is_empty(), "Send it down: " + ramp.blocker())
	await _frames(40)
	said.clear()
	await _stand(_spot(0.3, -2.5, -1.06))
	reached = ramp.progress
	var here := player.global_position
	await _frames(40)
	check(ramp.progress == reached and player.global_position == here and said == ["Step out of the way first"],
		"It waits for the player and moves nobody: %s" % [said])
	await _stand(_spot(0, -9, -1.06))
	await _settle()
	check(ramp.progress == 0.0, "Once clear it comes down")
	block.queue_free()

# A loose load, as far as the ramp can tell.
func _block() -> StaticBody3D:
	var block := Geo.solid(game, Vector3(0.6, 0.3, 0.4), _spot(0, -20))
	block.collision_layer = 2
	return block

# Standing right inside the opening, it closes past them without a push.
func _player_inside() -> void:
	await _stand(_spot(0.4, 0.42))
	var here := player.global_position
	check(ramp.press().is_empty(), "Close with someone right inside: " + ramp.blocker())
	await _settle()
	player.step(Vector3.ZERO, 0, STEP)
	check(ramp.progress == 1.0 and Vector2(player.global_position.x - here.x, player.global_position.z - here.z).length() < 0.02,
		"Closed, and they are not pushed: %s" % crawler.to_local(player.global_position))

# With the back closed: FINISH and the Burner from outside, and leaving through FINISH.
func _the_rest() -> void:
	var finish_button: Node3D = crawler.get_node("ContractButton")
	await _stand(_spot(-2.5, -1.3, -1.06))
	look(finish_button.global_position)
	check(tool.target == finish_button, "FINISH is in reach and in sight")
	var press: Node3D = crawler.get_node("Compactor")
	await _stand(_spot(-3.28, -6.0, -1.06))
	look(press.global_position)
	await _stand(_spot(-3.28, -5.8, -1.06))
	look(press.global_position)
	check(tool.target == press, "The Compactor too")
	current_scene = game
	game.save = SolSave.new(slot + ".sol")
	line.melted = line.job.minimum_iron
	await _stand(_spot(-2.5, -1.3, -1.06))
	look(finish_button.global_position)
	press_e()
	check(game.contract_screen.visible, "FINISH asks")
	game.contract_screen.confirmed.emit()
	await process_frame
	check(current_scene == game and game.state.line.contract == null, "And closes the job where the truck stands")
	check(await drive("Sol yard") and current_scene.map.title == SOL_YARD.title, "The seat leaves")
	if current_scene:
		current_scene.queue_free()
		current_scene = null
	game = null
	await process_frame

func _yard() -> void:
	game = preload("res://tools/sol_base_preview.tscn").instantiate()
	game.interactive = false
	game.plot_path = slot
	game.save_path = slot + ".sol"
	root.add_child(game)
	await _frames(3)
	var yard_ramp: RampDoor = game.get_node("Crawler").ramp
	check(yard_ramp.progress == 0.0 and yard_ramp.buttons.is_empty()
		and yard_ramp.find_children("*", "FoldButton", false, false).is_empty(),
		"In the Sol yard it is down and has no buttons")

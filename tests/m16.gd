extends "res://tests/m14.gd"

func run() -> void:
	await restore()
	var ready := bench_fixture(MOTOR)
	check(saves.validate(ready), "Start with four detached loads and no payment")
	if not failures:
		write_slot(ready)
		await restore()
		await interrupted_job()
	if not failures:
		await resume_job()
	if not failures:
		await previous_slot(ready)
	finish()

func interrupted_job() -> void:
	check(line.held == MOTOR and use_machine("Workbench") and game.bench_view.active
		and line.bench_id == MOTOR and line.bench_work.size() == 9 and not player.can_process()
		and not tool.visible and not game.hud.visible,
		"Start a nine-step motor job with first-person controls disabled")
	if failures:
		return
	await physics_frame
	bench_key(KEY_1)
	var point: Vector2 = game.bench_view.screen_point(2)
	bench_click(point, true)
	game.bench_view.advance(3600.0)
	bench_click(point, false)
	check(line.bench_work.max() == 0 and not line.work_bench(2, 3600, "wrench"),
		"A wrench cannot turn a casing screw, even after an hour")
	check(not line.work_bench(4, 3600, "auto") and not line.work_bench(8, 3600, "auto")
		and line.bench_work.max() == 0, "The closed motor cannot be pulled apart by hand")
	bench_key(KEY_4)
	bench_click(point, true)
	for i in 8:
		await physics_frame
	check(game.bench_view.driver.is_visible_in_tree() and root.get_camera_3d() == game.bench_view.camera
		and tool.wrenching, "Close-up camera and turning driver are active during a screw hold")
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(30, 30)
	root.push_input(motion, true)
	check(game.bench_view.pressed == 2, "Unrelated desktop motion cannot release a screw")
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion, true)
	check(game.bench_view.pressed == -1 and not tool.wrenching, "Dragging away stops the screwdriver")
	bench_click(point, false)
	var partial: float = line.bench_work[2]
	for i in 4:
		await physics_frame
	check(partial > 0 and partial < 1 and line.bench_work[2] == partial and line.bench_work.count(0.0) == 8,
		"Releasing the mouse stops only the third screw partway through its travel")
	bench_key(KEY_ESCAPE)
	check(not paused and player.can_process() and not game.bench_view.active and line.bench_id == MOTOR
		and line.held.is_empty() and line.shreds == 0 and tool.visible and game.hud.visible
		and root.get_camera_3d() == player.eyes,
		"Escape leaves one unpaid motor on the bench and returns control")
	if failures:
		return
	var saved := read_file(slot)
	check(saved.line.bench_id == MOTOR and is_equal_approx(saved.line.bench_work[2], partial),
		"Leaving the bench autosaves the exact screw and progress")
	reject_bad_jobs(saved)
	await restore()
	check(not game.bench_view.active and line.bench_id == MOTOR and is_equal_approx(line.bench_work[2], partial)
		and not line.pick_up(MOTOR) and not parts[MOTOR].is_visible_in_tree(),
		"Reload into the yard with the motor still on the bench")
	if failures:
		return
	for id: String in [REAR, BOARD]:
		if not washer_sight(id):
			check(false, "Reach loose " + id)
			return
		press_e()
		check(line.held == id and use_machine("Workbench") and line.held == id and not game.bench_view.active
			and line.bench_id == MOTOR and is_equal_approx(line.bench_work[2], partial)
			and state.refined.circuits == 0, "Occupied bench keeps the job and refuses " + id)
		player.global_position = Vector3(0, 0.01, -81 if id == REAR else -85)
		look(player.global_position + Vector3(0, 0.35, 1.4))
		check(tool.drop() and line.dropped.has(id), "Set down " + id + " to free both hands")

func reject_bad_jobs(saved: Dictionary) -> void:
	var bad := saved.duplicate(true)
	bad.line.held = MOTOR
	check(not saves.validate(bad), "Reject a motor owned by both the player and bench")
	bad = saved.duplicate(true)
	bad.line.shredding = MOTOR
	check(not saves.validate(bad), "Reject a motor being shredded and dismantled simultaneously")
	bad.line.bench_id = ""
	bad.line.bench_work = []
	check(not saves.validate(bad), "A current save cannot bypass the bench by putting a motor in the Shredder")
	bad = saved.duplicate(true)
	bad.line.shreds = 2
	check(not saves.validate(bad), "Reject prepayment for an unfinished bench job")
	bad = saved.duplicate(true)
	bad.line.bench_work[5] = 0.25
	check(not saves.validate(bad), "Reject a partially extracted terminal behind an intact cover")
	bad = saved.duplicate(true)
	bad.line.bench_work.pop_back()
	check(not saves.validate(bad), "Reject a truncated job")
	bad = saved.duplicate(true)
	bad.line.bench_work[1] = 1.1
	check(not saves.validate(bad), "Reject screw progress above one")
	bad.line.bench_work.fill(1.0)
	check(not saves.validate(bad), "Reject an already completed motor that still occupies the bench")

func resume_job() -> void:
	check(use_machine("Workbench") and game.bench_view.active and not player.can_process(),
		"Return to the existing motor job with empty hands")
	if failures:
		return
	await physics_frame
	bench_key(KEY_4)
	# A complete hold across real physics frames cannot spill into a second screw.
	var point: Vector2 = game.bench_view.screen_point(3)
	bench_click(point, true)
	for i in 94:
		await physics_frame
	bench_click(point, false)
	check(line.bench_work.count(1.0) == 1 and line.bench_work[3] == 1
		and not game.bench_view.parts.s3.visible, "One continuous click removes one head")
	for index in [1, 2, 0]:
		if not await bench_step(index):
			check(false, "Finish screws out of order, stopped at %d" % index)
			return
	check(not line.work_bench(5, 3600, "auto") and line.bench_work[5] == 0,
		"All four screws are out but the cover still blocks the terminal")
	bench_key(KEY_0)
	check(await bench_step(4) and not line.work_bench(6, 3600, "auto"),
		"Lift the cover and keep the rotor locked behind the terminal")
	bench_key(KEY_E)
	check(not game.bench_view.active and player.can_process() and line.bench_work[4] == 1
		and saves.save(), "E leaves the opened motor on the bench")
	if failures:
		return
	await restore()
	check(line.bench_id == MOTOR and line.bench_work[4] == 1 and use_machine("Workbench")
		and game.bench_view.active, "Resume inside the opened housing after reload")
	if failures:
		return
	await physics_frame
	for index in range(5, 9):
		if index < 8 and line.work_bench(index + 1, 3600, "auto"):
			check(false, "Skipped motor extraction step %d" % index)
			return
		if not await bench_step(index):
			check(false, "Extract motor part %d" % index)
			return
	check(line.shreds == 2 and state.refined.metal == 0 and not line.work_bench(8, 5, "auto")
		and idle_bench() and line.shreds == 2 and saves.save(),
		"Final extraction credits two shreds once and leaves an empty bench")
	if failures:
		return
	await restore()
	check(line.bench_id.is_empty() and line.shreds == 2 and not line.pick_up(MOTOR)
		and use_machine("Smelter") and line.pending == 2, "Reload the completed job and deliver both shreds")
	line.advance(10)
	check(state.refined.metal == 2 and state.refined.circuits == 0 and saves.save()
		and saves.validate(read_file(slot)), "Two ingots from one motor with every other load still unpaid")

func previous_slot(data: Dictionary) -> void:
	slot = folder + "/previous.json"
	data.line.erase("bench_id")
	data.line.erase("bench_work")
	data.line.held = ""
	data.line.shredding = MOTOR
	data.line.shred_fraction = 0.5
	write_slot(data)
	await restore()
	check(line.shredding == MOTOR and line.shred_fraction >= 0.5 and line.bench_id.is_empty() and saves.save(),
		"An older demo save resumes its already-running motor in the Shredder")
	await restore()
	check(line.shredding == MOTOR and line.bench_id.is_empty() and line.shreds == 0,
		"Resaving a legacy motor mid-cycle preserves the same unpaid batch")
	line.advance(10)
	check(line.output == 2 and line.shredding.is_empty() and not line.pick_up(MOTOR)
		and use_machine("Shredder") and use_machine("Smelter"), "Finish the previous delivery exactly once")
	line.advance(10)
	check(state.refined.metal == 2 and line.output == 0 and line.shreds == 0 and saves.save(),
		"Previous motor saves reconcile after smelting")

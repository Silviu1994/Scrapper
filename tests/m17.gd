extends "res://tests/m14.gd"

func run() -> void:
	await restore()
	var ready := bench_fixture(BOARD)
	# Pre-close-up slots can contain a held board or an already-paid board.
	ready.line.erase("bench_id")
	ready.line.erase("bench_work")
	check(saves.validate(ready), "Accept an older slot with a board in hand")
	if not failures:
		write_slot(ready)
		await restore()
		await interrupt_board()
	if not failures:
		await open_board()
	if not failures:
		await finish_board()
	if not failures:
		await previous_board(ready)
	finish()

func interrupt_board() -> void:
	check(line.held == BOARD and use_machine("Workbench") and line.held.is_empty()
		and line.bench_is_board() and line.bench_id == BOARD and line.bench_work.size() == 7
		and state.refined.circuits == 0 and game.bench_view.active and not player.can_process()
		and not tool.visible and not game.hud.visible, "Board enters close-up with no early credit")
	if failures:
		return
	await physics_frame
	var view: Control = game.bench_view
	var point: Vector2 = view.screen_point(1)
	bench_key(KEY_1)
	bench_click(point, true)
	view.advance(3600.0)
	bench_click(point, false)
	check(line.bench_work.max() == 0 and not line.work_bench(1, 3600, "wrench"),
		"A wrench cannot release the heat sink screws")
	check(not line.work_bench(2, 3600, "auto") and not line.work_bench(6, 3600, "auto")
		and not line.work_bench(7, 3600, "auto") and line.bench_work.max() == 0,
		"The attached heat sink and board cannot be lifted or skipped")
	bench_key(KEY_4)
	var initial: Transform3D = view.parts.s1.transform
	bench_click(point, true)
	for i in 12:
		await physics_frame
	check(view.driver.is_visible_in_tree() and root.get_camera_3d() == view.camera
		and view.parts.s1.transform != initial and tool.wrenching, "Driver turns the second screw in close-up")
	bench_click(point, false)
	var amount := line.bench_work[1]
	for i in 4:
		await physics_frame
	check(amount > 0 and amount < 1 and line.bench_work[1] == amount and line.bench_work.count(0.0) == 6
		and not tool.wrenching, "Mouse release pauses just the selected screw")
	bench_key(KEY_ESCAPE)
	check(not paused and not view.active and player.can_process() and root.get_camera_3d() == player.eyes
		and tool.visible and game.hud.visible and view.parts.board.is_visible_in_tree()
		and state.refined.circuits == 0, "Escape leaves the unpaid board visible on the mat")
	if failures:
		return
	var saved := read_file(slot)
	check(saved.line.bench_id == BOARD and is_equal_approx(saved.line.bench_work[1], amount),
		"Leaving the bench saves a partial board screw")
	reject_bad_boards(saved)
	await restore()
	check(not game.bench_view.active and line.bench_id == BOARD and is_equal_approx(line.bench_work[1], amount)
		and not parts[BOARD].is_visible_in_tree() and not line.pick_up(BOARD)
		and game.bench_view.parts.board.is_visible_in_tree(), "Reload the partial job with one physical board")
	if failures:
		return
	check(washer_sight(MOTOR), "Find the loose motor while the motherboard occupies the bench")
	press_e()
	check(line.held == MOTOR and use_machine("Workbench") and line.held == MOTOR and line.bench_id == BOARD
		and not game.bench_view.active and is_equal_approx(line.bench_work[1], amount)
		and state.refined.circuits == 0, "A motor cannot displace or finish the motherboard")
	player.global_position = Vector3(0, 0.01, -81)
	look(player.global_position + Vector3(0, 0.35, 1.4))
	check(tool.drop() and line.dropped.has(MOTOR), "Free both hands to resume electronics recovery")

func reject_bad_boards(saved: Dictionary) -> void:
	var bad := saved.duplicate(true)
	bad.line.held = BOARD
	check(not saves.validate(bad), "Reject a board claimed by the player and Workbench")
	bad = saved.duplicate(true)
	bad.refined.circuits = 2
	check(not saves.validate(bad), "Reject prepayment for an unfinished board")
	bad = saved.duplicate(true)
	bad.line.bench_work[2] = 0.5
	check(not saves.validate(bad), "Reject a lifted heat sink with its screws attached")
	bad = saved.duplicate(true)
	bad.line.bench_work[1] = -0.5
	check(not saves.validate(bad), "Reject negative board screw progress")
	bad = saved.duplicate(true)
	bad.line.bench_work = [1, 1, 1, 0, 0.25, 0, 0]
	check(not saves.validate(bad), "Reject out-of-order capacitor extraction")
	bad.line.bench_work = [0, 0, 0, 0, 0, 0, 0, 0, 0]
	check(not saves.validate(bad), "Reject a motor work array on a motherboard")
	bad.line.bench_work = [1, 1, 1, 1, 1, 1, 1]
	check(not saves.validate(bad), "A completed motherboard cannot remain on the mat")

func open_board() -> void:
	check(use_machine("Workbench") and game.bench_view.active and line.bench_is_board(),
		"Resume the motherboard with empty hands")
	if failures:
		return
	await physics_frame
	bench_key(KEY_0)
	check(await bench_step(1) and not game.bench_view.parts.s1.visible and game.bench_view.parts.s0.visible
		and not line.work_bench(2, 3600, "auto"), "Remove the second screw first and keep the heat sink attached")
	check(await bench_step(0) and not line.work_bench(3, 3600, "auto"),
		"Both screws are out but the heat sink still covers the chip")
	check(await bench_step(2) and not game.bench_view.parts.heatsink.visible
		and game.bench_view.parts.chip.is_visible_in_tree(), "Lift the heat sink to expose the chip")
	if failures:
		return
	var point: Vector2 = game.bench_view.screen_point(3)
	bench_click(point, true)
	game.bench_view.advance(0.12)
	bench_click(point, false)
	var partial := line.bench_work[3]
	bench_key(KEY_E)
	check(partial > 0 and partial < 1 and not game.bench_view.active and player.can_process()
		and line.bench_id == BOARD and state.refined.circuits == 0, "Step away mid-lift without payment")
	await restore()
	check(line.bench_id == BOARD and is_equal_approx(line.bench_work[3], partial)
		and use_machine("Workbench") and game.bench_view.active and not game.bench_view.parts.heatsink.visible
		and game.bench_view.parts.chip.is_visible_in_tree(), "Resume the open board at the interrupted chip")

func finish_board() -> void:
	await physics_frame
	for index in range(3, 7):
		if index < 6 and line.work_bench(index + 1, 3600, "auto"):
			check(false, "Skipped board extraction step %d" % index)
			return
		if not await bench_step(index):
			check(false, "Extract motherboard part %d" % index)
			return
	check(state.refined.circuits == 2 and state.refined.metal == 0 and state.raw.electronics == 0
		and line.shreds == 0 and line.output == 0 and line.pending == 0 and not line.work_bench(6, 5, "auto")
		and not game.bench_view.active and game.hud.visible and tool.visible,
		"The last lift credits two Circuits once and restores first-person controls")
	await restore()
	check(state.refined.circuits == 2 and line.bench_id.is_empty() and line.bench_work.is_empty()
		and not line.pick_up(BOARD) and idle_bench()
		and state.refined.circuits == 2 and saves.validate(read_file(slot)),
		"Reload the automatic completion save with no second payout")

func previous_board(ready: Dictionary) -> void:
	slot = folder + "/paid.json"
	ready.line.held = ""
	ready.refined.circuits = 2
	write_slot(ready)
	await restore()
	check(state.refined.circuits == 2 and line.detached(BOARD) and not parts[BOARD].is_visible_in_tree()
		and not line.pick_up(BOARD) and idle_bench()
		and state.refined.circuits == 2 and saves.save(),
		"An already-recovered motherboard in an older save stays consumed")

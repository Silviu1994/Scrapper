extends "res://tests/play_fixture.gd"

const CASE := "block/Battery01"
const LANE := Vector3(0, 0.01, -74)

func run() -> void:
	await restore()
	var previous := saves._snapshot().duplicate(true)
	await first_board()
	if not failures:
		await second_board()
	if not failures:
		await process_case()
	if not failures:
		await previous_batch(previous)
	finish()

func first_board() -> void:
	check(target_joint("Battery01"), "Find a two-board vehicle assembly with the starter tools")
	turn_bolt(10)
	check(line.held == CASE and line.board_count(CASE) == 2 and line.boards_done(CASE) == 0
		and line.needs_bench(CASE) and not line.deposit() and use_machine("Shredder")
		and line.held == CASE and line.shredding.is_empty() and state.refined.circuits == 0,
		"The Shredder refuses the intact load through direct deposit and player interaction")
	check(use_machine("Workbench") and game.bench_view.active and line.bench_id == CASE
		and line.held.is_empty() and line.bench_is_board(), "Start the first board with the case on the mat")
	if failures:
		return
	await physics_frame
	inspect_controls()
	for index in ScrapLine.BOARD_STEPS.size():
		if not await bench_step(index, true):
			check(false, "First board stopped at step %d" % index)
			return
		if index == 0:
			check(game.bench_view.tray.get_node("s0").is_visible_in_tree()
				and not game.bench_view.tray.get_node("s1").visible and not game.bench_view.parts.s0.visible,
				"The first screw moves from the rotated board into the magnetic tray")
	check(line.boards_done(CASE) == 1 and state.refined.circuits == 2 and state.refined.metal == 0
		and line.needs_bench(CASE) and game.bench_view.parts.s0.is_visible_in_tree()
		and game.bench_view.parts.s1.is_visible_in_tree() and not game.bench_view.tray.get_node("s0").visible
		and not game.bench_view.tray.get_node("s1").visible and not line.work_bench(6, 10),
		"The second board has fresh screws and cannot replay the first payout")
	var saved := read_file(slot)
	check(saved.line.bench_id == CASE and saved.line.board_counts.get(CASE) == 1
		and saved.line.bench_work.max() == 0 and saved.refined.circuits == 2 and saves.validate(saved),
		"The first board autosaves before any work on the next one")
	if failures:
		return
	reject_bad_cases(saved)
	var point: Vector2 = game.bench_view.screen_point(0)
	bench_click(point, true)
	game.bench_view.advance(0.25)
	bench_click(point, false)
	var partial := line.bench_work[0]
	bench_key(KEY_ESCAPE)
	check(partial > 0 and partial < 1 and player.can_process() and line.bench_id == CASE
		and not game.bench_view.active and state.refined.circuits == 2, "Leave the second board partly loosened")
	await restore()
	check(line.bench_id == CASE and line.boards_done(CASE) == 1 and is_equal_approx(line.bench_work[0], partial)
		and state.refined.circuits == 2 and block.parts.Battery01.removed and not line.pick_up(CASE)
		and line.held.is_empty() and line.shredding.is_empty() and not game.bench_view.active,
		"Reload one paid board, one partial screw and a single owner of the vehicle case")

func inspect_controls() -> void:
	var view: Control = game.bench_view
	var camera: Camera3D = view.camera
	var mount: Node3D = view.mount
	var start := mount.basis
	var fov := camera.fov
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_RIGHT
	drag.relative = Vector2(42, 0)
	drag.position = view.screen_point(0)
	root.push_input(drag, true)
	check(mount.basis != start and view.screen_point(0) != drag.position and line.bench_work.max() == 0,
		"Right drag rotates the model and its screw targets without turning them")
	var zoom := InputEventMouseButton.new()
	zoom.position = view.screen_point(0)
	zoom.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom.pressed = true
	root.push_input(zoom, true)
	zoom.pressed = false
	root.push_input(zoom, true)
	check(camera.fov < fov and line.bench_work.max() == 0, "Mouse wheel zooms the service camera")

func reject_bad_cases(saved: Dictionary) -> void:
	var bad := saved.duplicate(true)
	bad.line.board_counts[CASE] = 1.5
	check(not saves.validate(bad), "Reject a fractional completed board")
	bad.line.board_counts[CASE] = 3
	bad.refined.circuits = 6
	check(not saves.validate(bad), "A third board cannot inflate the vehicle yield")
	bad.line.board_counts[CASE] = 2
	bad.refined.circuits = 4
	check(not saves.validate(bad), "A fully paid case cannot occupy the bench")
	bad = saved.duplicate(true)
	bad.line.board_counts.erase(CASE)
	check(not saves.validate(bad), "Reject a replay of the first board with its original payment retained")
	bad = saved.duplicate(true)
	bad.line.held = CASE
	check(not saves.validate(bad), "Reject case ownership by both hands and bench")
	bad.line.held = ""
	bad.line.bench_id = ""
	bad.line.bench_work = []
	bad.line.shredding = CASE
	check(not saves.validate(bad), "A case with a remaining board cannot be in the rollers")

func second_board() -> void:
	check(use_machine("Workbench") and game.bench_view.active and not game.hud.upgrades.visible,
		"Empty hands resume an occupied Workbench before opening upgrades")
	if failures:
		return
	await physics_frame
	for index in ScrapLine.BOARD_STEPS.size():
		if not await bench_step(index):
			check(false, "Second board stopped at step %d" % index)
			return
	check(line.boards_done(CASE) == 2 and not line.needs_bench(CASE) and line.held == CASE
		and state.refined.circuits == 4 and state.refined.metal == 0 and not line.output and not line.shreds
		and parts[CASE].bundle.get_parent() == game.town.hand and not parts[CASE].shell.visible
		and parts[CASE].bundle.get_node("Casing").is_visible_in_tree(),
		"The original case returns visibly to the player's hands after the second payment")
	await restore()
	check(line.held == CASE and line.boards_done(CASE) == 2 and parts[CASE].bundle.get_node("Casing").is_visible_in_tree()
		and state.refined.circuits == 4, "Reload the stripped case in hand")
	player.global_position = LANE
	look(LANE + Vector3(0, 0.35, 1.4))
	check(tool.drop() and line.dropped.has(CASE) and line.held.is_empty() and saves.save(),
		"Drop the empty metal case in the lane")

func process_case() -> void:
	await restore()
	for i in 40:
		await physics_frame
	player.global_position = LANE
	look(parts[CASE].global_position)
	check(tool.target == parts[CASE] and line.dropped.has(CASE) and line.boards_done(CASE) == 2,
		"Face the same dropped case after reloading")
	press_e()
	check(line.held == CASE and not line.start_bench() and use_machine("Workbench") and line.held == CASE
		and not game.hud.upgrades.visible and not game.bench_view.active and state.refined.circuits == 4,
		"The stripped case cannot start another teardown or open the shop")
	check(use_machine("Shredder") and line.shredding == CASE and line.held.is_empty(),
		"Only the stripped casing reaches the Shredder")
	if failures:
		return
	line.advance(0.4)
	check(line.shred_fraction > 0 and saves.save(), "Save the stripped case mid-cycle")
	await restore()
	check(line.shredding == CASE and line.boards_done(CASE) == 2 and state.refined.circuits == 4,
		"Restore a paid case in the Shredder")
	line.advance(10)
	check(line.output == 6 and line.board_counts.is_empty() and state.pending() == 0
		and state.refined.circuits == 4 and use_machine("Shredder") and use_machine("Smelter"),
		"Collect six shreds and retire the case without automatic electronics")
	line.advance(10)
	check(state.refined.metal == 6 and state.refined.circuits == 4 and saves.save(),
		"One two-board case yields exactly six ingots and four Circuits")
	await restore()
	check(not line.catalog.has(CASE) and not line.pick_up(CASE) and idle_bench()
		and state.refined.metal == 6 and state.refined.circuits == 4, "The consumed case stays gone")

func previous_batch(previous: Dictionary) -> void:
	slot = folder + "/legacy-case.json"
	previous.block.removed = ["Battery01"]
	previous.line.erase("board_counts")
	previous.line.shredding = CASE
	previous.line.shred_fraction = 0.5
	write_slot(previous)
	await restore()
	check(line.shredding == CASE and line.shred_fraction >= 0.5 and line.boards_done(CASE) == 2
		and state.refined.circuits == 4 and saves.save(), "Honor a pre-board processing batch once")
	await restore()
	line.advance(10)
	check(line.output == 6 and state.refined.circuits == 4 and state.pending() == 0
		and not line.pick_up(CASE) and saves.save(), "Resaving a legacy case preserves both original yields")

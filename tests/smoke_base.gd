extends SceneTree

# Shared steps for the suites that drive My Plot through its keys and mouse.
const PlayFixture := preload("res://tests/play_fixture.gd")

const SCENE := "res://scenes/plot.tscn"
var path := "user://plot-smoke-%d.json" % Time.get_ticks_usec()
var passed := 0
var total := 0

func _initialize() -> void:
	# Inject before _ready, including the scene reload from Save & play.
	node_added.connect(func(node: Node):
		if node.scene_file_path == SCENE:
			node.interactive = false
			node.plot_path = path
			node.spare_tools.assign(["powered"]))
	if "--offscreen" in OS.get_cmdline_user_args():
		process_frame.connect(RenderingServer.force_draw.bind(false))
	_run.call_deferred()

# Each suite replaces this with its own steps.
func _run() -> void:
	pass

func _check(ok: bool, label: String) -> void:
	total += 1
	if ok:
		passed += 1
	else:
		print("FAIL: ", label)

func _key(code: Key, ctrl := false) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.ctrl_pressed = ctrl
		event.pressed = pressed
		root.push_input(event, true)

func _click(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	_click_viewport(point + ((root.get_visible_rect().size - Vector2(1600, 900)) / 2).round(), button)

func _click_viewport(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = button
		event.pressed = pressed
		root.push_input(event, true)

func _capture(label: String) -> void:
	if "--offscreen" in OS.get_cmdline_user_args():
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://plot_smoke_" + label + ".png")

func _aim(player: FirstPersonController, point: Vector3) -> void:
	var offset := point - player.eyes.global_position
	player.rotation.y = atan2(-offset.x, -offset.z)
	player.eyes.rotation.x = asin(offset.normalized().y)
	await physics_frame
	await physics_frame

func _use(player: FirstPersonController) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = true
	player.handle_control(key)

func _fit(button := MOUSE_BUTTON_LEFT) -> void:
	_click(Vector2(800, 450), button)
	await physics_frame
	await physics_frame

func _storage_parts(town: ScrapTown, kind: String) -> Array[ScrapComponent]:
	var result: Array[ScrapComponent] = []
	for part: ScrapComponent in town.parts.values():
		if part.data.kind == kind and part.data.get("storage", false):
			result.append(part)
	return result

# Set the ladder down from `stand`, looking at `aim`, and get on it, as the player does.
func _on_ladder(player: FirstPersonController, stand: Vector3, aim: Vector3) -> bool:
	var ladder: Ladder = player.tool.town.ladder
	if not ladder.take():
		return false
	player.global_position = stand
	await _aim(player, aim)
	if not player.tool.drop():
		ladder.go_home()
		return false
	player.global_position = ladder.stand_point(0.0)
	player.rotation.y = ladder.global_rotation.y
	player.step(Vector3.FORWARD, player.walk_speed, 1.0 / 60.0)
	return ladder.in_use()

# Climb until the aimed screw is within reach.
func _climb_to(player: FirstPersonController, part: ScrapComponent, i: int) -> bool:
	for step in 40:
		await _aim(player, part.bolts[i].global_position)
		player.tool.scan(0)
		if player.tool.target == part and player.tool.bolt_index == i and player.tool.too_far.is_empty():
			return true
		if not player.ladder:
			break
		player.ladder.climb_move(Vector3.FORWARD, 4.0 / 60.0)
	return false

func _leave_ladder(player: FirstPersonController) -> void:
	if player.ladder:
		player.ladder.dismount()
	player.tool.town.ladder.go_home()

func _unfasten(player: FirstPersonController, part: ScrapComponent, expected := "screwdriver") -> bool:
	var mount := part.global_transform
	var line := player.tool.town.line
	var rim: bool = part.data.get("edge_screws", false)
	var stand := player.global_position
	for i in part.bolts.size():
		if rim:
			# Lid screws face the front and the back. Walk around for them.
			var spot := part.bolts[i].global_position + part.bolts[i].global_basis.z * 1.3
			player.global_position = Vector3(spot.x, stand.y, spot.z)
			# The body dips for a moment after the jump. Aim once it stands still.
			for frame in 6:
				await physics_frame
		await _aim(player, part.bolts[i].global_position)
		var tool := player.tool
		tool.scan(0)
		if tool.target != part or tool.bolt_index != i or tool.active_tool != expected:
			print("Aim at ", part.id, " joint ", i, " hit ", tool.target, " joint ", tool.bolt_index)
			return false
		if i == part.bolts.size() - 1 and part.data.kind == "panel":
			_check(part.shell.global_transform.is_equal_approx(mount)
				and part.shape.global_transform.is_equal_approx(mount), "panel stays flush on the last screw")
		tool.trigger = true
		tool.scan(2.0)
		tool.stop()
	if rim:
		player.global_position = stand
		await _aim(player, part.global_position)
	return (part.id in line.ready and not part.packed and part.freeze
		and part.global_transform.is_equal_approx(mount) and player.tool.target == part
		and part.shell.global_basis.get_scale().is_equal_approx(Vector3.ONE))

func _finish() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	print("%d/%d passed" % [passed, total])
	quit(0 if passed == total else 1)

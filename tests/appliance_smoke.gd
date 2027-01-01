extends "res://tests/smoke_base.gd"

# Appliances: placing them, taking them apart, carrying and storing them.
const KeyBar := preload("res://scripts/ui/key_bar.gd")
# A finished frame with an outside storage rack, as the plot editor saves them.
const START := {"version": PlayFixture.PlotLayout.VERSION, "floor_devices": {},
	"items": [["frame", 7, 6, 1, 1, 1, {"front:1:0": "panel", "front:2:0": "panel", "front:3:0": "single_door",
		"rear:1:0": "double_door", "roof:3:1": "plate", "roof:4:1": "plate", "roof:5:1": "plate"}]],
	"storage": {
		"storage/1": {"kind": "rack_side", "turn": 0, "width": 1, "x": 2980, "y": 1000, "z": -72500},
		"storage/2": {"kind": "rack_side", "turn": 0, "width": 1, "x": 4020, "y": 1000, "z": -72500},
		"storage/3": {"kind": "rack_side", "turn": 0, "width": 1, "x": 6060, "y": 1000, "z": -72500},
		"storage/6": {"kind": "shelf", "left": "storage/1", "right": "storage/2", "turn": 0, "width": 1,
			"x": 3500, "y": 870, "z": -72500},
		"storage/7": {"kind": "shelf", "left": "storage/2", "right": "storage/3", "turn": 0, "width": 2,
			"x": 5040, "y": 1270, "z": -72500}}}

func _component_rack(player: FirstPersonController, part: ScrapComponent) -> void:
	var town := player.tool.town
	var line := town.line
	var start := player.global_transform
	var eyes := player.eyes.transform
	var rack := town.component_rack
	_check(not town.crawler.has_node("BoardRack"), "remove the dedicated motherboard rack")
	player.global_position = town.crawler.to_global(Vector3(0, 0.02, rack.position.z))
	# Aim 1 cm off the centre of column 24.
	await _aim(player, rack.to_global(Vector3(0.235, 1.3, 0.4)))
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	for tick in 8:
		player.handle_control(wheel)
	_use(player)
	var stored := line.racked_parts.has(part.id) and line.dropped.has(part.id) and not line.hands_full()
	_check(stored and part.position.z < 0, "use the mouse wheel to place a part at the back of the shelf")
	_check(stored and part.get_parent() == rack and absf(part.position.x - 0.225) < 0.001
		and line.racked_parts[part.id] == [1, 24, 8, "unit"]
		and absf(part.basis.x.y) > 0.99, "snap the upright board to the nearest 1 U column at the selected depth")
	_check(stored and part.freeze and part.shell.is_visible_in_tree()
		and part.shell.global_basis.get_scale().is_equal_approx(Vector3.ONE),
		"store the intact full-size washer motherboard on the component rack")
	if stored:
		player.global_position = town.crawler.to_global(Vector3(0, 0.02, rack.position.z - 0.85))
		await _aim(player, part.global_position)
		await _capture("component_rack")
		_use(player)
		_check(line.held == part.id and not line.racked_parts.has(part.id)
			and not line.dropped.has(part.id) and town.hand.is_ancestor_of(part.shell),
			"retrieve the original motherboard from the workshop shelf")
	player.global_transform = start
	player.eyes.transform = eyes
	player.velocity = Vector3.ZERO

func _device_size(catalog: Dictionary) -> Vector3:
	var bounds := AABB()
	for spec: Dictionary in catalog.values():
		if spec.get("object_id") == "device_1":
			var pose := Transform3D(spec.basis, spec.center - spec.origin)
			bounds = bounds.merge(pose * AABB(-spec.size * 0.5, spec.size))
	return bounds.size

func _mesh_depth(shell: Node3D, name: String) -> Vector2:
	var mesh := shell.get_node_or_null(name) as MeshInstance3D
	if mesh == null:
		return Vector2(INF, -INF)
	var bounds := mesh.transform * mesh.get_aabb()
	return Vector2(bounds.position.z, bounds.end.z)

func _component_faces(part: ScrapComponent) -> void:
	var separated := true
	var back: float = -part.data.size.z * 0.5
	for index in part.data.points.size():
		var sleeve := _mesh_depth(part.shell, "MountSleeve%d" % index)
		var collar := _mesh_depth(part.shell, "RearMountCollar%d" % index)
		separated = separated and collar.x < back - 0.001 and sleeve.x > back + 0.005 and sleeve.x < collar.y
	_check(separated, part.data.title + " keeps the rear collar clear of the body and sleeve faces while carried")
	if part.data.module != "heating_element":
		return
	var tray := _mesh_depth(part.shell, "HeaterBackplate")
	var seated := is_equal_approx(tray.x, back)
	for side in [-1, 1]:
		var rail := _mesh_depth(part.shell, "HeaterRail%d" % side)
		var block := _mesh_depth(part.shell, "HeaterInsulator%d" % side)
		seated = seated and is_equal_approx(rail.x, tray.y) and is_equal_approx(block.x, tray.y)
	_check(seated, "The carried heater rails and insulators meet the inside of the backplate")

func _capture_held_heater(player: FirstPersonController, part: ScrapComponent) -> void:
	if "--offscreen" not in OS.get_cmdline_user_args():
		return
	var player_pose := player.global_transform
	var eyes_pose := player.eyes.transform
	var load_pose := part.bundle.transform
	player.global_position = Vector3(24, 0.02, -62)
	await _aim(player, Vector3(28, 0.9, -57))
	await _capture("held_heating_element")
	var rotate_key := InputEventKey.new()
	rotate_key.physical_keycode = KEY_R
	rotate_key.pressed = true
	for step in 2:
		player.handle_control(rotate_key)
	# R turns the placement preview. Match that quarter-turn sequence on
	# the held model for the pictures, alongside two nearby viewing angles.
	for angle: int in [166, 194]:
		part.bundle.transform = load_pose * Transform3D(Basis(Vector3.UP, deg_to_rad(angle)), Vector3.ZERO)
		await _capture("held_heating_element_back_%d" % angle)
	part.bundle.transform = load_pose
	for step in 2:
		player.handle_control(rotate_key)
	player.global_transform = player_pose
	player.eyes.transform = eyes_pose
	player.velocity = Vector3.ZERO
	await physics_frame

func _take_and_drop(player: FirstPersonController, part: ScrapComponent, side: Vector3) -> bool:
	var tool := player.tool
	var line := tool.town.line
	await physics_frame
	await physics_frame
	tool.interact()
	if line.held != part.id or line.held_device != "" or not part.shell.global_basis.get_scale().is_equal_approx(Vector3.ONE):
		return false
	if part.id == "device_1/board":
		await _component_rack(player, part)
	await _aim(player, player.global_position + side * 1.4)
	if part.id == "device_1/board":
		await _capture("held_board")
	if part.data.get("module", "") in ["heating_element", "transformer"]:
		_component_faces(part)
		if part.data.module == "heating_element":
			await _capture_held_heater(player, part)
		else:
			await _capture("held_transformer")
	if not tool.drop():
		return false
	await physics_frame
	return (part.id in line.dropped and part.id not in line.ready
		and part.shell.global_basis.get_scale().is_equal_approx(Vector3.ONE)
		and is_equal_approx(AABB(Vector3.ZERO, part.loose_size()).get_volume(),
			AABB(Vector3.ZERO, part.data.size).get_volume()))

func _washer_cradle(player: FirstPersonController, origin: Vector3) -> void:
	var town := player.tool.town
	var frame := town.parts["device_1/base"]
	var drum := town.parts["device_1/drum"]
	var cradle := frame.shell.get_node_or_null("DrumCradle") as Node3D
	var heater := town.parts["device_1/heating_element"]
	# Approach the front, clear of the control console above the drum.
	player.global_position = frame.data.origin + frame.data.object_basis.z * 1.65 + Vector3.UP * 0.02
	await physics_frame
	await physics_frame
	var front_position := player.global_position
	# Stage the remaining covers and drives away from the service face.
	var offset := -4.0
	for key: String in ["door", "front", "console", "top", "left", "right", "rear", "motor", "pump"]:
		var part := town.parts["device_1/" + key]
		for i in part.bolts.size():
			town.turn(part, i, 5.0)
		if not town.pick_up(part) or not town.drop_at(origin + Vector3(-4, 0.6, offset)):
			_check(false, "stage washer " + key)
			return
		offset += 1.2
		if key == "motor":
			_check(not (drum.shell.get_node("DriveBelt") as Node3D).visible
				and (drum.shell.get_node("SlackBelt") as Node3D).visible,
				"Removing the motor leaves the belt loop supported by the drum pulley")
		if key == "top":
			# Stand close behind the machine to clear the rear upper rail.
			player.global_position = frame.data.origin - frame.data.object_basis.z * 0.94 + Vector3.UP * 0.02
			await physics_frame
			await physics_frame
			var heater_free := await _unfasten(player, heater, "wrench")
			_check(heater_free and await _take_and_drop(player, heater, frame.data.object_basis.x),
				"reach both heater bolts from behind and lift the intact element through the top")
			player.global_position = front_position
			await physics_frame
			await physics_frame
		if key == "door":
			var front := town.parts["device_1/front"]
			_check(ScrapLine.scrap_for(front.data) == 10, "washer front with a door opening yields 10 scrap")
			await _aim(player, front.to_global(Vector3(0, front.data.porthole.height, 0)))
			_check(player.tool.target == drum and town.line.blocker(drum.id) != "",
				"see the drum through the open door without bypassing the front panel")
			await _capture("washer_open")
			var rim: Vector2 = Vector2.ONE.normalized() * (front.data.porthole.radius + 0.017)
			await _aim(player, front.to_global(Vector3(rim.x, front.data.porthole.height + rim.y, 0)))
			_check(player.tool.target == front, "round opening keeps the diagonal rim solid")
	await _aim(player, drum.global_position)
	await _capture("washer_drum")
	var released := await _unfasten(player, drum, "wrench")
	_check(frame.bolts.is_empty() and frame.sockets.is_empty() and not town.pick_up(frame),
		"bare bottom has no fasteners but the loose drum must be lifted first")
	player.tool.interact()
	_check(released and town.line.held == drum.id and cradle != null and cradle.is_visible_in_tree()
		and frame.shell.is_ancestor_of(cradle), "lift drum out of its fixed cradle")
	if not town.drop_at(origin + Vector3(-2, 0.4, 0)):
		return
	await _aim(player, origin + Vector3.UP * 0.5)
	await _capture("washer_cradle")
	await _aim(player, frame.to_global(Vector3(0, 0, frame.data.size.z * 0.5)))
	player.tool.interact()
	_check(town.line.held == frame.id and cradle != null and town.hand.is_ancestor_of(cradle)
		and town.hand.is_ancestor_of(frame.shell) and frame.data.requires.size() == 12,
		"lift the whole frame directly from the bottom plate with E")
	town.drop_at(origin + Vector3(-2, 0.55, 1.5))

func _keeping(game: Node) -> void:
	var player: FirstPersonController = game.player
	var line: ScrapLine = game.state.line
	var town := player.tool.town
	var motor := town.parts["device_1/motor"]
	var id := motor.id
	# The motor released during the washer check is still lying in the yard.
	if not town.pick_up(motor):
		_check(false, "collect the washer motor for the rack")
		return
	var recycler := town.scrapper
	recycler.snap(true)
	player.global_position = PlayFixture.machine_approach(recycler)
	await _aim(player, PlayFixture.machine_target(recycler))
	_use(player)
	_check(player.tool.target == recycler and line.held == id and line.shredding.is_empty()
		and town.hand.is_ancestor_of(motor.shell), "Recycler rejects the intact motor")
	var along := town.component_rack.position.z
	player.global_position = town.crawler.to_global(Vector3(0, 0.02, along))
	await _aim(player, town.crawler.to_global(Vector3(1.94, 1.35, along)))
	await _capture("unit_preview")
	_use(player)
	_check(id in line.racked_parts and is_equal_approx(motor.loose_size().x, 6 * WorkshopRack.Slots.UNIT)
		and absf(motor.position.x) < 0.001, "centre the six-unit motor on the forty-unit shelf")

func _move_microwave(player: FirstPersonController, target: ScrapComponent, destination: Vector3, partial := false) -> void:
	var tool := player.tool
	var town := tool.town
	var line := town.line
	var frame := town.parts["device_2/shell"]
	var origin: Vector3 = frame.data.origin
	await _aim(player, target.bolts[0].global_position if partial else target.global_position)
	tool.scan(0)
	if tool.target != target or (partial and tool.bolt_index != 0):
		_check(false, "aim at attached microwave part " + target.id)
		return
	if partial:
		tool.trigger = true
		tool.scan(0.1)
		tool.stop()
	var progress := line.progress(target.id, 0)
	var mounted: Array[ScrapComponent] = []
	for part: ScrapComponent in town.parts.values():
		if part.id.begins_with("device_2/") and not part.packed:
			mounted.append(part)
	var lid := town.parts["device_2/top"]
	var transformer := town.parts["device_2/transformer"]
	var rotation := Basis(Vector3.UP, PI * 0.5) if partial else Basis.IDENTITY
	var expected: Dictionary[String, Transform3D] = {}
	for part in mounted:
		expected[part.id] = Transform3D(rotation * part.global_basis, destination + rotation * (part.global_position - origin))
	var part_count := town.parts.size()
	tool.interact()
	var carried := line.held_device == "device_2" and line.held == ""
	for part in mounted:
		carried = (carried and town.hand.is_ancestor_of(part.shell) and part.shell.is_visible_in_tree()
			and part.shell.global_basis.get_scale().is_equal_approx(Vector3.ONE))
	if partial:
		carried = (carried and progress > 0 and progress < 1 and not town.hand.is_ancestor_of(lid.shell)
			and not town.hand.is_ancestor_of(transformer.shell))
	_check(carried and mounted.size() == (8 if partial else 10), "E lifts the remaining microwave with a partly turned bolt" if partial else "E lifts all ten full-size microwave parts")
	if line.held_device == "":
		return
	var rotate_key := InputEventKey.new()
	rotate_key.physical_keycode = KEY_R
	rotate_key.keycode = KEY_R
	rotate_key.pressed = true
	for i in range(1 if partial else 4):
		player.handle_control(rotate_key)
	if not partial:
		_check(not town.drop_at(player.global_position) and line.held_device == "device_2",
			"blocked placement keeps the device in hand")
	await _aim(player, destination)
	await _capture("held_rotated" if partial else "held_microwave")
	tool.interact()
	await physics_frame
	await physics_frame
	var placed := (line.held_device == "" and line.held == "" and town.parts.size() == part_count
		and is_equal_approx(line.progress(target.id, 0), progress))
	var aligned := true
	for part in mounted:
		placed = placed and not town.hand.is_ancestor_of(part.shell) and part.shell.is_visible_in_tree()
		aligned = (aligned and part.global_basis.is_equal_approx(expected[part.id].basis)
			and part.global_position.distance_to(expected[part.id].origin) < 0.03)
	_check(aligned, "R rotates every remaining part around the microwave base" if partial else "four R presses restore the intact microwave pose")
	if partial:
		placed = (placed and lid.id in line.dropped and transformer.id in line.dropped
			and town.parts[lid.id] == lid and town.parts[transformer.id] == transformer and lid.packed and transformer.packed)
	_check(placed, "E moves the incomplete microwave without replacing removed parts" if partial else "E puts the intact microwave back down")

func _washer_details(town: ScrapTown, line: ScrapLine) -> void:
	var loads := 0
	var fasteners := 0
	var intact: Array[String] = []
	for id: String in line.catalog:
		if id.begins_with("device_1/"):
			loads += 1
			fasteners += line.catalog[id].bolts
			if line.is_valuable(id):
				intact.append(id.get_file())
	intact.sort()
	_check(loads == 13 and fasteners == 38 and intact == ["board", "heating_element", "motor", "pump"],
		"Washer retains thirteen loads, 38 fasteners and the four recoverable modules")
	var details := {
		"top": ["EnamelLid"], "door": ["ChromePorthole", "SmokedGlass", "Hinge0", "Hinge1"],
		"front": ["EnamelFront", "DrumBellows", "HingeSocket0", "HingeSocket1"],
		"console": ["DisplayGlass", "ConsoleSocket"],
		"drum": ["StainlessTub", "RearPulley", "DriveBelt", "TubSumpPort"],
		"motor": ["DrivePinion"], "heating_element": ["HeatTransferProbe"],
		"base": ["DrumCradle", "BoardTray", "LogicRibbon", "PowerWire0", "PowerClip",
			"ConsolePlug", "SumpHose", "DrainHose", "DrainBulkhead"],
	}
	for key: String in details:
		var part := town.parts["device_1/" + key] as ScrapComponent
		for detail: String in details[key]:
			var node := part.shell.find_child(detail, true, false) as Node3D
			_check(node != null and node.is_visible_in_tree(), detail + " travels on washer " + key)
	var frame := town.parts["device_1/base"] as ScrapComponent
	var board := town.parts["device_1/board"] as ScrapComponent
	for i in board.data.points.size():
		var p: Vector2 = board.data.points[i]
		var point := board.to_global(Vector3(p.x, p.y, -board.data.size.z * 0.5))
		var seat := frame.shell.find_child("BoardSeat%d" % i, true, false) as MeshInstance3D
		_check(seat != null and seat.to_global(Vector3.UP * 0.004).distance_to(point) < 0.001,
			"Board tray seat %d meets the library fastener" % i)

func _laundry_scrap(line: ScrapLine, appliance: String) -> void:
	var scrap := 0
	for id: String in line.catalog:
		if id.begins_with("device_1/") and not line.is_valuable(id):
			scrap += ScrapLine.scrap_for(line.catalog[id])
	_check(scrap == 90 and line.catalog.has_all(["device_1/drum", "device_1/base"])
		and ScrapLine.scrap_for(line.catalog["device_1/drum"]) == 10
		and ScrapLine.scrap_for(line.catalog["device_1/base"]) == 10,
		appliance + " gives 90 scrap including 10 from the drum and 10 from the frame")

func _heater(line: ScrapLine, cover: String) -> void:
	var id := "device_1/heating_element"
	var heater: Dictionary = line.catalog.get(id, {})
	_check(heater.get("module") == "heating_element" and heater.connections == ["bolt", "bolt"]
		and heater.requires == ["device_1/" + cover] and line.is_valuable(id)
		and id in line.catalog["device_1/base"].requires and line.blocker(id) != "",
		"intact two-bolt heater behind " + cover + " locks the frame")

func _dryer(line: ScrapLine, door: ScrapComponent) -> void:
	_check(door.bolts.size() == 2 and is_equal_approx(door.bolts[0].position.x, 0.29)
		and is_equal_approx(door.bolts[1].position.x, 0.29), "both dryer door bolts sit on the right")
	_heater(line, "top")
	_check(not line.catalog.has("device_1/heat_pump") and not line.catalog.has("device_1/pump")
		and line.is_valuable("device_1/motor") and not line.blocker("device_1/base").is_empty(),
		"dryer retains its motor and locked frame without a pump")
	_laundry_scrap(line, "Dryer")

func _kitchen_device(line: ScrapLine, door: ScrapComponent, key: String) -> void:
	_check(door.data.connections == ["bolt", "bolt"] and door.bolts.size() == 2
		and door.bolts[0].position.y < 0 and door.bolts[1].position.y < 0
		and door.bolts[0].position.x * door.bolts[1].position.x < 0,
		key + " door has hinge fasteners on both sides at the bottom")
	var frame: Dictionary = line.catalog.get("device_1/base", {})
	_check(line.is_valuable("device_1/board") and line.catalog["device_1/board"].requires == ["device_1/top"]
		and "device_1/board" in frame.get("requires", []) and not line.blocker("device_1/base").is_empty(),
		key + " top covers the motherboard and the frame starts locked")
	if key == "dishwasher":
		_heater(line, "rear")
		_check(line.is_valuable("device_1/motor") and line.is_valuable("device_1/pump")
			and line.catalog["device_1/pump"].module == "generic_pump"
			and line.catalog["device_1/pump"].requires == ["device_1/rear"],
			"recover the dishwasher motor and shared pump intact")
	else:
		_heater(line, "rear")
		var heater: Dictionary = line.catalog["device_1/heating_element"]
		var local_center: Vector3 = heater.object_basis.inverse() * (heater.center - heater.origin)
		var expected := Vector3(0, 0.46, -0.075) if key == "countertop_oven" else Vector3(0, 0.5, -0.315)
		_check(local_center.distance_to(expected) < 0.001
			and heater.approach.is_equal_approx(-heater.object_basis.z),
			key + " heater faces the rear panel at its service position after rotation")
		_check(not line.catalog.has("device_1/motor") and not line.catalog.has("device_1/pump")
			and frame.get("requires", []).size() == 8,
			"oven frame requires all eight loads without a motor or pump")

func _select_device(game: Node, key: String) -> void:
	var keys := PlayFixture.Devices.KEYS
	var forward := posmod(keys.find(key) - game.hud.device_index, keys.size())
	var backward := keys.size() - forward
	if forward <= backward:
		for i in forward:
			_key(KEY_E)
	else:
		for i in backward:
			_key(KEY_Q)

func _more_devices(game: Node, origin: Vector3) -> void:
	var player: FirstPersonController = game.player
	var saved := preload("res://scripts/salvage/plot_layout.gd").new()
	var line: ScrapLine = game.state.line
	for key: String in ["countertop_oven", "oven", "dishwasher", "dryer"]:
		_select_device(game, key)
		await _aim(player, origin)
		await _fit()
		var door := game.town.parts.get("device_1/door") as ScrapComponent
		var rotated_size := Vector3(0.5, 0.66, 1) if key == "countertop_oven" else Vector3.ONE
		_check(door != null and door.data.map_symbol == key and saved.read(path)
			and saved.floor_devices.get("device_1", {}).get("key") == key
			and saved.floor_devices.get("device_1", {}).get("turn") == 1
			and _device_size(saved.catalog()).is_equal_approx(rotated_size),
			"place and save rotated %s with dimensions %s" % [key, rotated_size])
		if not door:
			continue
		if key == "dryer":
			_dryer(line, door)
		else:
			_kitchen_device(line, door, key)
		await _aim(player, door.global_position)
		await _capture(key)
		await _fit(MOUSE_BUTTON_RIGHT)

func _devices(game: Node) -> void:
	var player: FirstPersonController = game.player
	var frame: Transform3D = game.plot.pose(0)
	# All appliances face world +X after the quarter turn.
	player.global_position = frame.origin + Vector3(1.55, 0.02, -0.5)
	_key(KEY_F)
	_key(KEY_6)
	_key(KEY_R)
	await _aim(player, frame.origin)
	await _capture("devices")
	await _fit()
	var saved := preload("res://scripts/salvage/plot_layout.gd").new()
	var line: ScrapLine = game.state.line
	var oven := game.town.parts.get("device_1/door") as ScrapComponent
	_check(oven != null and saved.read(path) and saved.floor_devices.get("device_1", {}).get("turn") == 1
		and _device_size(saved.catalog()).is_equal_approx(Vector3(0.5, 0.5, 1))
		and not line.catalog.has("device_1/stand"), "save rotated 1 × 0.5 × 0.5 microwave without stand")
	if not oven:
		return
	var board: Dictionary = line.catalog.get("device_1/board", {})
	_check(board.get("size") == Vector3(0.30, 0.20, 0.05) and board.bolts == 2 and board.connections == ["screw", "screw"]
		and line.catalog.has("device_1/shell") and line.blocker("device_1/shell") != "", "microwave board and locked frame")
	await _aim(player, oven.global_position)
	await _capture("devices_floor")
	await _fit(MOUSE_BUTTON_RIGHT)
	_check(game.plot.floor_devices.is_empty() and not game.town.parts.has("device_1/door")
		and saved.read(path) and saved.floor_devices.is_empty(), "remove and save floor device")

	await _more_devices(game, frame.origin)
	_select_device(game, "washer")
	await _aim(player, frame.origin)
	await _fit()
	_key(KEY_F)
	var fascia := game.town.parts.get("device_1/top") as ScrapComponent
	var pcb := game.town.parts.get("device_1/board") as ScrapComponent
	_check(fascia != null and pcb != null and _device_size(line.catalog).is_equal_approx(Vector3.ONE)
		and pcb.data.size == board.get("size") and pcb.data.points == board.get("points")
		and line.blocker(pcb.id) != "", "1 m washer with the same motherboard beneath its top")
	if not fascia or not pcb:
		return
	_laundry_scrap(line, "Washer")
	_washer_details(game.town, line)
	_heater(line, "top")
	_check(line.is_valuable("device_1/pump") and line.catalog["device_1/pump"].module == "generic_pump"
		and line.catalog["device_1/pump"].requires == ["device_1/front"],
		"washer uses the shared pump behind its front panel")
	await _aim(player, frame.origin + Vector3.UP * 0.5)
	await _capture("washer")
	player.global_position = frame.origin + Vector3(1.65, 0.02, 0)
	var opened := await _unfasten(player, fascia)
	_check(opened and line.blocker(pcb.id) != "", "loose top waits at the mount and still covers motherboard")
	_check(opened and await _take_and_drop(player, fascia, Vector3.FORWARD)
		and line.blocker(pcb.id).is_empty(), "take and set aside full-size top")
	await _aim(player, pcb.global_position)
	await _capture("washer_board")
	var released := await _unfasten(player, pcb)
	_check(released and await _take_and_drop(player, pcb, Vector3.BACK) and line.catalog.has("device_1/base")
		and line.blocker("device_1/base") != "", "recover motherboard while the steel frame stays locked")
	await _aim(player, pcb.global_position)
	player.tool.interact()
	_check(line.held == pcb.id and player.tool.drop(), "pick up and set down a loose board again")
	await _washer_cradle(player, frame.origin)
	await _keeping(game)
	# Only the transformer is serviced from above.
	var point := frame.origin + Vector3.RIGHT * 7
	player.global_position = point + Vector3(1.25, 0.02, 0)
	_key(KEY_F)
	_key(KEY_Q)
	await _aim(player, point)
	await _fit()
	_key(KEY_F)
	var lid := game.town.parts.get("device_2/top") as ScrapComponent
	if lid:
		player.global_position = point + Vector3(1.4, 0.02, 0)
		await _move_microwave(player, lid, point)
		player.global_position = point + Vector3(1.25, 0.02, 0)
		await physics_frame
		await physics_frame
	var open := lid != null and await _unfasten(player, lid)
	open = open and await _take_and_drop(player, lid, Vector3.FORWARD)
	_check(open and not line.blocker("device_2/magnetron").is_empty() and line.blocker("device_2/board").is_empty()
		and line.blocker("device_2/transformer").is_empty(), "open microwave service bay")
	if open:
		player.global_position = point + Vector3(0.82, 0.02, 0)
		await _aim(player, point + Vector3.UP * 0.43)
		await _capture("microwave_open")
		var exposed := game.town.parts["device_2/transformer"] as ScrapComponent
		_check(await _unfasten(player, exposed, "wrench") and await _take_and_drop(player, exposed, Vector3.BACK)
			and line.blocker("device_2/shell") != "",
			"recover the transformer from above")
		# The 1.4 m drop distance snaps to the 10 cm grid.
		player.global_position = point + Vector3(0.85, 0.02, 0)
		await _move_microwave(player, game.town.parts["device_2/door"], point + Vector3.RIGHT * 2.2, true)
		await _store_microwave(player, point + Vector3(0, 0.9, 4))

func _store_microwave(player: FirstPersonController, top: Vector3) -> void:
	var tool := player.tool
	var town := tool.town
	var line := town.line
	var plate: ScrapComponent
	for part in _storage_parts(town, "shelf"):
		if is_equal_approx(part.data.size.x, 1):
			plate = part
	_check(plate != null and plate.to_global(Vector3.UP * plate.data.size.y * 0.5).distance_to(top) < 0.002,
		"reload 1 m rack plate with its top at 90 cm")
	if not plate:
		return
	var door := town.parts["device_2/door"]
	player.global_position = door.data.origin + Vector3(0, 0.02, -1.5)
	await _aim(player, door.global_position)
	tool.interact()
	if line.held_device != "device_2":
		_check(false, "lift incomplete microwave for storage")
		return
	player.global_position = Vector3(top.x, 0.02, top.z + 1.6)
	await _aim(player, top)
	tool.rotate_device()
	tool.scan(0)
	var warning := tool.shelf_hint
	tool.interact()
	_check(line.held_device == "device_2" and warning.contains("Does not fit")
		and KeyBar.entries(tool).any(func(entry: Dictionary) -> bool: return entry.text == "Rotate"),
		"reject sideways microwave and offer to rotate it")
	tool.rotate_device()
	tool.scan(0)
	var offered := tool.shelf_hint.begins_with("Place on")
	tool.interact()
	await physics_frame
	await physics_frame
	_check(offered and line.held_device.is_empty() and door.data.origin.distance_to(top) < 0.002
		and door.shell.is_visible_in_tree() and line.dropped.has("device_2/transformer"),
		"rotate and place the open microwave on a 60 cm deep shelf")
	await _capture("stored_microwave")
	_check(not town.turn(plate, 0, 5.0) and line.progress(plate.id, 0) == 0,
		"empty the shelf before loosening its bolts")
	var released := await _unfasten(player, door, "wrench")
	tool.interact()
	var next_top := top + Vector3(1.54, 0.4, 0)
	player.global_position.x = next_top.x
	await _aim(player, next_top)
	_check(released and line.held == door.id and tool.drop() and door.freeze
		and town.shelf_loads.has(door.id) and not line.blocker(plate.id).is_empty(),
		"take the microwave door to the next shelf while the remaining device locks the first")
	player.global_position.x = top.x
	var frame := town.parts["device_2/shell"]
	await _aim(player, frame.global_position)
	tool.interact()
	_check(line.held_device == "device_2" and town.hand.is_ancestor_of(frame.shell)
		and line.blocker(plate.id) == "Put down the device first" and not plate.data.occupied
		and not town.hand.is_ancestor_of(door.shell), "retrieve just the remaining device and release the plate")

func _rack_space_hint() -> void:
	var rack := WorkshopRack.new()
	rack.line = ScrapLine.new()
	var large := Vector3(1.0, 0.65, 0.95)
	var small := {"kind": "motor", "size": Vector3(0.10, 0.05, 0.10)}
	rack.line.catalog = {"left": small, "right": small}
	rack.line.racked_parts = {"left": [0, 12, 8, "unit"], "right": [0, 27, 8, "unit"]}
	var slots := WorkshopRack.Slots
	_check(slots.nearest(rack.line.racked_parts, rack.line.catalog, 0, 0.0, large, 0).is_empty()
		and rack._space_hint(0, large) == "Move small parts to make room",
		"small parts spread across the deep shelf leave room to reclaim by rearranging")
	_check(rack._space_hint(0, Vector3(0.6, 0.25, 0.65)) == "Shelf full   /   Try another row",
		"a fitting free shelf is suggested first")
	var big := {"kind": "motor", "size": large}
	rack.line.catalog = {"left": big, "right": big}
	rack.line.racked_parts = {"left": [0, 0, 0, "unit"], "right": [0, 20, 0, "unit"]}
	_check(rack._space_hint(0, large) == "Rack full", "a genuinely full rack does not ask to move small parts")
	rack.free()

func _ready_load() -> void:
	var state := GameState.new()
	var line := state.line
	line.setup(state)
	line.catalog = PlayFixture.appliances().catalog()
	var washer := PlayFixture.device_id("washer")
	var unit := WorkshopRack.Slots.UNIT
	var board_size := WorkshopRack.Slots.size_of(line.catalog[washer + "/board"])
	_check(is_equal_approx(unit, 0.05) and is_equal_approx(board_size.x, unit)
		and WorkshopRack.Slots.COLUMNS == 40 and is_equal_approx(WorkshopRack.Slots.WIDTH, 40 * unit),
		"measure the two-metre shelf in forty upright motherboard widths")
	var boards := {}
	var catalog := {}
	for index in 40:
		var x := (index - 19.5) * unit
		var slot := WorkshopRack.Slots.nearest(boards, catalog, 1, x + 0.01, board_size, 0)
		if slot.is_empty() or slot[2] != 0:
			break
		boards[str(index)] = slot
		catalog[str(index)] = line.catalog[washer + "/board"]
	var next := WorkshopRack.Slots.nearest(boards, catalog, 1, 0, board_size, 0)
	_check(boards.size() == 40 and not next.is_empty() and next[2] == 4,
		"forty upright boards fill the width before the next board moves behind them")
	_rack_space_hint()
	var stored := 0
	var fitting := 0
	for spec: Dictionary in line.catalog.values():
		if WorkshopRack.Slots.accepts(spec):
			stored += 1
			var size := WorkshopRack.Slots.size_of(spec)
			fitting += int((size / unit).is_equal_approx((size / unit).round()) and WorkshopRack.Slots.fits(size, 0))
	_check(stored > 0 and fitting == stored, "every intact component uses whole units and fits the deep bottom shelf")
	var door := washer + "/door"
	for i in line.catalog[door].bolts:
		line.turn(door, i, 5.0, line.catalog[door].center)
	line.held_device = PlayFixture.device_id("microwave")
	_check(not line.pick_up(door), "no second load while carrying a device")
	line.held_device = ""
	_check(door in line.ready and line.blocker(washer + "/front") != "" and line.pick_up(door)
		and line.held == door and line.ready.is_empty(), "take an unbolted washer door")
	line.drop_at(Vector3(8, 0.4, -72))
	var base := washer + "/base"
	for id: String in line.catalog[base].requires:
		var work := []
		work.resize(line.catalog[id].bolts)
		work.fill(1.0)
		line.bolts[id] = work
		line.dropped[id] = [8, 0.4, -72]
	_check(line.pick_up(base), "a bare washer frame lifts without fasteners")
	state.free()

func _carry_clearance_physics(game: Node) -> void:
	# A separate elevated fixture exercises the real carrying collision query.
	var fixture := Node3D.new()
	game.add_child(fixture)
	var origin := Vector3(20, 15, -80)
	for spec: Array in [[Vector3(4, 0.2, 4), origin + Vector3(0, -0.1, 0)],
			[Vector3(1, 1, 1), origin + Vector3(1, 0.5, 0)]]:
		var body := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = spec[0]
		collision.shape = shape
		body.add_child(collision)
		fixture.add_child(body)
		body.global_position = spec[1]
	await physics_frame
	await physics_frame
	var carry := preload("res://scripts/salvage/device_carry.gd").new()
	carry.bounds = AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
	var space := fixture.get_world_3d().direct_space_state
	var eyes := origin + Vector3(0, 2, 0)
	_check(carry.clear_position(space, origin, eyes, 3.0), "carried appliance can touch a neighboring appliance")
	_check(not carry.clear_position(space, origin + Vector3(0.1, 0, 0), eyes, 3.0),
		"carried appliance cannot overlap its neighbor")
	carry.bounds = AABB(Vector3(-0.5, 0, -0.25), Vector3(1, 1, 0.5))
	carry.orientation = Basis(Vector3.UP, PI / 2)
	_check(carry.clear_position(space, origin + Vector3(0.25, 0, 0), eyes, 3.0),
		"rotated carried appliance can touch its neighbor")
	fixture.queue_free()

func _placement() -> void:
	# Ground appliances share a 10 cm grid and may touch, but not overlap.
	var placement := preload("res://scripts/salvage/plot_layout.gd").new()
	var first := {"key": "washer", "x": -199, "z": -800, "turn": 0}
	var adjacent := {"key": "dryer", "x": -189, "z": -800, "turn": 0}
	var overlap := {"key": "dryer", "x": -190, "z": -800, "turn": 0}
	_check(placement.floor_pose(first).origin.is_equal_approx(Vector3(-19.9, 0, -80))
		and placement.floor_problem(first).is_empty(), "ground appliance uses 10 cm coordinates")
	placement.floor_devices["device_1"] = first
	_check(placement.floor_problem(adjacent).is_empty(), "1 m appliances can touch on the ground")
	_check(not placement.floor_problem(overlap).is_empty(), "ground appliances cannot overlap by 10 cm")
	var restored := preload("res://scripts/salvage/plot_layout.gd").new()
	var saved_devices := {"device_1": first, "device_2": adjacent}
	_check(restored._decode({"version": PlayFixture.PlotLayout.VERSION, "items": [], "floor_devices": saved_devices, "storage": {}})
		and restored.floor_devices == saved_devices
		and restored.floor_pose(restored.floor_devices["device_2"]).origin.is_equal_approx(Vector3(-18.9, 0, -80))
		and restored.catalog().has("device_1/door") and restored.catalog().has("device_2/door"),
		"reload adjacent appliances with 10 cm coordinates and stable IDs")

# Attachments must leave with their owner, even after the game's static batching.
func _fridge() -> void:
	var state := GameState.new()
	root.add_child(state)
	var line := state.line
	PlayFixture.Devices.recipe("fridge").mount(line.catalog, "fridge", Vector3.ZERO, 0)
	var details := {
		"top": ["EnamelLid"], "rear": ["ServiceCover"], "left": ["EnamelSide"], "right": ["EnamelSide"],
		"freezer": ["SolBadge", "EnamelDoor", "Pinstripe", "BowHandle", "MagneticSeal"],
		"door": ["EnamelDoor", "Pinstripe", "BowHandle", "MagneticSeal"],
		"console": ["DisplayGlass", "Temperature", "Rocker"],
		"freezer_liner": ["LinerBasin", "DoorSeal", "CoolingLine", "WiringLoom", "FreezerRack"],
		"fridge_liner": ["LinerBasin", "DoorSeal", "CoolingLine", "WiringLoom", "LampGlass",
				"GlassShelf1", "GlassShelf2", "Crisper", "CrisperCover"],
		"shell": ["VentGrille", "FramePost1", "LinerTab1", "BoardTray", "PowerConnector",
				"PowerSleeve", "RearPowerSocket", "LogicConnector", "LogicRibbon", "LogicJunction",
				"ControlRibbon", "ControlPlug", "CompressorRibbon", "CompressorPlug"],
	}
	var total_scrap := 0
	var joints := 0
	for id: String in line.catalog:
		var spec: Dictionary = line.catalog[id]
		joints += spec.bolts
		if line.is_valuable(id):
			continue
		total_scrap += ScrapLine.scrap_for(spec)
		var part := ScrapTown.COMPONENT.instantiate() as ScrapComponent
		state.add_child(part)
		part.build(id, spec, line)
		for detail: String in details.get(spec.key, []):
			var node := part.shell.find_child(detail, true, false) as Node3D
			_check(node != null and node.is_visible_in_tree(), detail + " travels on " + id)
		if spec.key in ["freezer", "door"]:
			var aligned: bool = spec.connections == ["bolt", "bolt"] and line.blocker(id).is_empty()
			for i in part.bolts.size():
				var hinge := part.shell.find_child("Hinge%d" % i, true, false) as MeshInstance3D
				var seat := part.bolts[i].position
				seat.z = ScrapComponent.seat_plane(spec)
				aligned = aligned and hinge != null and seat.x > 0 and (
					hinge.transform * hinge.get_aabb()).grow(0.001).has_point(seat)
			_check(aligned, id + " has two accessible bolts seated on its right hinges")
		if spec.key == "fridge_liner":
			_fridge_food_liner(part)
		if spec.key == "shell":
			_fridge_board_bay(part, line.catalog["fridge/board"], line.catalog["fridge/top"],
				line.catalog["fridge/rear"], line.catalog["fridge/left"])
			# The division between the two cavities is level with the controls.
			var middle: Vector3 = line.catalog["fridge/console"].center - spec.center
			middle.z = 0.39
			for offset: float in [-0.10, 0.0, 0.10]:
				var point := middle + Vector3.UP * offset
				var solid := part.wall_sections.any(func(section: CollisionShape3D) -> bool:
					var size := (section.shape as BoxShape3D).size
					return not section.disabled and AABB(section.position - size / 2, size).has_point(point))
				_check(solid == (offset == 0), "Front rail collision matches the divider at %.2f m" % point.y)
	_check(total_scrap == 125 and joints == 36 and line.catalog.size() == 12,
			"Fridge retains its twelve loads, 36 fasteners and 125 scrap")
	var covers := {"board": "top", "compressor": "rear", "freezer_liner": "freezer", "fridge_liner": "door"}
	for key: String in covers:
		var id := "fridge/" + key
		_check(line.catalog.has(id) and line.catalog[id].requires == ["fridge/" + covers[key]]
				and line.is_valuable(id) == (key in ["board", "compressor"]), id + " retains its cover and destination")
	var frame: Dictionary = line.catalog.get("fridge/shell", {})
	_check(frame.get("requires", []).size() == 11 and not line.blocker("fridge/shell").is_empty(),
			"All other fridge loads hold the frame")
	state.free()

func _fridge_food_liner(part: ScrapComponent) -> void:
	_check(is_equal_approx(part.data.size.z, 0.79) and part.shape.disabled and part.rim_sections.size() == 2,
		"Stepped liner uses two fitted collision sections")
	for probe: Vector3 in [Vector3(0, 0.30, 0.18), Vector3(0, 0.30, -0.25), Vector3(0, 0.60, -0.25)]:
		var solid := part.rim_sections.any(func(section: CollisionShape3D) -> bool:
			var size := (section.shape as BoxShape3D).size
			return not section.disabled and AABB(-size * 0.5, size).has_point(section.to_local(probe)))
		_check(solid == (probe.y > 0.45 or probe.z > 0), "Liner collision follows the compressor step at %s" % probe)
	for i in 2:
		var shelf := part.shell.find_child("GlassShelf%d" % (i + 1), true, false) as MeshInstance3D
		_check(shelf != null and (shelf.global_transform * shelf.get_aabb()).position.z < -0.30,
			"Glass shelf %d reaches the back of the food liner" % (i + 1))
	var cover := part.shell.find_child("CrisperCover", true, false) as MeshInstance3D
	_check(cover != null and (cover.global_transform * cover.get_aabb()).position.z > 0.05,
		"Shallow crisper cover stays forward of the compressor step")
	for i in part.bolts.size():
		var y := 1.20 if i < 2 else 0.16
		_check(absf(part.bolts[i].global_position.y - y) < 0.001,
			"Food liner bolt %d is seated at its frame tab" % (i + 1))

func _fridge_board_bay(frame: ScrapComponent, board: Dictionary, lid: Dictionary,
		rear: Dictionary, left: Dictionary) -> void:
	var bay := frame.shell.find_child("BoardBay", true, false) as Node3D
	_check(bay != null, "Motherboard bay remains on the frame")
	if bay == null:
		return
	var pose := Transform3D(board.basis, board.center)
	for i in board.points.size():
		var point: Vector2 = board.points[i]
		var mount := pose * Vector3(point.x, point.y, -board.size.z * 0.5)
		var seat := bay.get_node_or_null("BoardSeat%d" % i) as MeshInstance3D
		_check(seat != null and seat.to_global(Vector3.UP * 0.005).distance_to(mount) < 0.001,
			"Motherboard screw %d aligns with its empty seat" % (i + 1))
	var lid_seam: float = lid.center.y - lid.size.z * 0.5 - 0.003
	var clears_lid := bay.find_children("*", "GeometryInstance3D", true, false).all(
		func(detail: GeometryInstance3D) -> bool:
			return (detail.global_transform * detail.get_aabb()).end.y < lid_seam)
	_check(clears_lid, "Motherboard tray and wiring clear the closed lid seam")
	var rear_bounds := Transform3D(rear.basis, rear.center) * AABB(-rear.size * 0.5, rear.size)
	var left_bounds := Transform3D(left.basis, left.center) * AABB(-left.size * 0.5, left.size)
	var overlaps: Array[String] = []
	for detail: GeometryInstance3D in bay.find_children("*", "GeometryInstance3D", true, false):
		var bounds := detail.global_transform * detail.get_aabb()
		if bounds.position.z <= rear_bounds.end.z:
			overlaps.append("%s rear margin %.1f mm" % [bay.get_path_to(detail),
				(bounds.position.z - rear_bounds.end.z) * 1000])
		if bounds.position.x <= left_bounds.end.x:
			overlaps.append("%s left margin %.1f mm" % [bay.get_path_to(detail),
				(bounds.position.x - left_bounds.end.x) * 1000])
	var cover_check := "Wiring clears the installed rear and side covers"
	if not overlaps.is_empty():
		cover_check += " (%s)" % ", ".join(overlaps)
	_check(overlaps.is_empty(), cover_check)
	var control := bay.find_child("ControlPlug", true, false) as MeshInstance3D
	var compressor := bay.find_child("CompressorPlug", true, false) as MeshInstance3D
	_check(control != null and (control.global_transform * control.get_aabb()).has_point(
		Vector3(-0.307, 1.402, 0.419)), "Control ribbon seats against the control strip")
	_check(compressor != null and (compressor.global_transform * compressor.get_aabb()).has_point(
		Vector3(0, 0.280, -0.376)), "Compressor ribbon reaches the pressure vessel's rear face")

func _run() -> void:
	_fridge()
	_placement()
	_ready_load()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(START))
	file.close()
	change_scene_to_file(SCENE)
	await scene_changed
	await process_frame
	await _carry_clearance_physics(current_scene)
	await _devices(current_scene)
	_finish()

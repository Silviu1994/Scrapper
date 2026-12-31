extends "res://tests/play_fixture.gd"

# Water and drain pipes behind the lining of the Family house, made from the appliances against its walls.
const WallPipes := preload("res://scripts/salvage/wall_pipes.gd")

func run() -> void:
	_who()
	_route()
	await _in_game()
	finish()

func _house() -> PlotLayout:
	var layout := PlotLayout.new()
	layout.place({"key": "family_house", "cell": Vector2i(4, 7), "turn": 2, "size": layout.recipes.family_house.size})
	return layout

# Stand a device with its back `gap` metres from the lining of one wall, `along` metres
# from the middle of that wall. House space: +Z is the front, X runs from -9 to 9.
func _stand(layout: PlotLayout, id: String, key: String, edge: String, along: float, gap := 0.08) -> void:
	var out: Vector3 = WallPipes.SIDES[edge]
	var house := layout.pose(0)
	var box := Devices.bounds(key)
	var turn := roundi(Vector3.FORWARD.signed_angle_to(house.basis * out, Vector3.UP) / (PI / 2))
	var half := Vector2(9, 6)
	var depth := (half.x if out.x else half.y) - WallPipes.LINING_FACE - gap
	var tangent := Vector3.RIGHT if out.z else Vector3.BACK
	var back := house * (out * depth + tangent * along)
	var centre := back - Basis(Vector3.UP, turn * PI / 2) * Vector3(box.get_center().x, 0, box.position.z)
	layout.floor_devices[id] = {"key": key, "x": roundi(centre.x / PlotLayout.SNAP),
			"z": roundi(centre.z / PlotLayout.SNAP), "turn": posmod(turn, 4)}

# Pipe runs in house space, as [pipe, from, to, wall].
func _runs(layout: PlotLayout) -> Array:
	var inverse := layout.pose(0).affine_inverse()
	var result := []
	for run: Dictionary in WallPipes.plan(layout):
		result.append([run.pipe, inverse * run.from, inverse * run.to, run.wall])
	return result

func _reaches(runs: Array, point: Vector3) -> bool:
	return ["water", "drain"].all(func(pipe: String) -> bool:
		return runs.any(func(run: Array) -> bool:
			return run[0] == pipe and Vector2(run[2].x - point.x, run[2].z - point.z).length() < 0.3))

func _who() -> void:
	var empty := _house()
	check(_runs(empty).is_empty(), "A house with no appliances has no pipes")
	for key: String in ["washer", "dishwasher"]:
		var layout := _house()
		_stand(layout, "device_1", key, "rear", -2.0)
		check(_reaches(_runs(layout), Vector3(-2, 0, -6)), "Water and drain reach the " + key)
	for key: String in ["fridge", "dryer", "oven"]:
		var layout := _house()
		_stand(layout, "device_1", key, "rear", -2.0)
		check(_runs(layout).is_empty(), "No pipes for the " + key)
	var away := _house()
	_stand(away, "device_1", "washer", "rear", -2.0, 1.0)
	check(_runs(away).is_empty(), "A washer in the middle of the room has none")
	var turned := _house()
	_stand(turned, "device_1", "washer", "rear", -2.0)
	turned.floor_devices.device_1.turn = (turned.floor_devices.device_1.turn + 1) % 4
	check(_runs(turned).is_empty(), "A washer standing sideways to the wall has none")
	var yard := PlotLayout.new()
	yard.floor_devices["device_1"] = {"key": "washer", "x": -150, "z": -760, "turn": 2}
	check(WallPipes.plan(yard).is_empty(), "A washer in the yard has none")

func _route() -> void:
	# Past the front door from the rear entry, so the pipes go round by the left wall.
	var layout := _house()
	_stand(layout, "device_1", "washer", "front", -8.0)
	var runs := _runs(layout)
	check(_reaches(runs, Vector3(-8, 0, 6)) and runs.any(func(run: Array) -> bool: return "_left_" in run[3])
		and not runs.any(func(run: Array) -> bool: return "_right_" in run[3]), "The short way to the front left goes by the left wall")
	_stand(layout, "device_1", "washer", "front", 3.0)
	runs = _runs(layout)
	check(_reaches(runs, Vector3(3, 0, 6)) and runs.any(func(run: Array) -> bool: return "_right_" in run[3]),
		"Beyond the door the pipes go the other way round")
	check(runs.all(func(run: Array) -> bool:
		var middle: Vector3 = (run[1] + run[2]) * 0.5
		return not (middle.z > 5.5 and middle.x > -1.0 and middle.x < 1.0)), "No pipe crosses the doorway")
	# The front and back doors cut the walls in two, so each side of them is fed on its own.
	_stand(layout, "device_2", "washer", "front", -8.0)
	runs = _runs(layout)
	check(_reaches(runs, Vector3(3, 0, 6)) and _reaches(runs, Vector3(-8, 0, 6)) and runs.all(func(run: Array) -> bool:
		var middle: Vector3 = (run[1] + run[2]) * 0.5
		return not (middle.z < -5.5 and middle.x > 0.0 and middle.x < 2.0)),
		"Water reaches both sides of the two doors and crosses neither")
	check(runs.all(func(run: Array) -> bool:
		return maxf(run[1].y, run[2].y) < 1.0 and absf(run[1].x) <= 9.0 and absf(run[1].z) <= 6.0),
		"Pipes stay low and inside the wall")
	# Two on one route share it.
	_stand(layout, "device_2", "dishwasher", "right", 1.0)
	var seen := {}
	var doubled := 0
	for run: Array in _runs(layout):
		var key := [run[0], ((run[1] + run[2]) * 0.5).snappedf(0.1)]
		doubled += int(seen.has(key))
		seen[key] = true
	check(doubled == 0 and _reaches(_runs(layout), Vector3(9, 0, 1)), "Appliances on one route share the pipe")

func _in_game() -> void:
	var layout := _house()
	_stand(layout, "device_1", "washer", "rear", 3.5)
	check(layout.save(slot).is_empty(), "Save a washer against the rear wall")
	await restore()
	var pipes: Node3D = game.pipes
	# Work on the pipe run beside the washer, where there is room to stand.
	var wall := "plot_000_wall_rear_11"
	var piece := pipes.get_node_or_null(NodePath(wall)) as Node3D
	check(piece != null and piece.visible and piece.get_child_count() > 0, "The plot loads with pipes in the rear wall")
	if piece == null:
		return
	var sheet: ScrapComponent = parts[wall]
	var batt: String = sheet.data.inner_cover[1]
	var board: String = line.catalog[batt].behind
	var siding: String = sheet.data.under
	check(not game.town.pick_up(parts[batt]), "The wool can't be pulled through the lining")
	check(strip(board) and parts[batt].shell.visible and piece.visible,
		"Behind the lining the wool shows, with the pipes still there")
	check(game.town.drop_at(Vector3(-20, 0.3, -62)) and strip(batt) and piece.visible, "Pulling the batt leaves the pipes")
	check(game.town.drop_at(Vector3(-24, 0.3, -62)), "Set it down")
	await physics_frame
	await physics_frame
	var missed := []
	for i in sheet.rear_bolts.size():
		if _aim_at_nut(sheet, i):
			turn_bolt(10.0)
		if line.progress(wall, i) < 1.0:
			missed.append(i)
	check(wall in line.ready and piece.visible and line.installed(siding) and not game.town.pick_up(sheet),
		"Every wall bolt can be undone from inside. The siding holds the loose sheet and pipes in place. Missed %s" % [missed])
	check(strip(siding) and game.town.drop_at(Vector3(-28, 0.3, -62)) and game.town.pick_up(sheet),
		"Taking the siding now lets you lift the sheet")
	check(not piece.visible, "The pipes in that metre of wall go with the sheet, so nothing floats")

func _aim_at_nut(sheet: ScrapComponent, index: int) -> bool:
	var head := sheet.rear_bolts[index]
	var point := head.global_position
	var inward := head.global_basis.z
	for away: float in [1.0, 1.4, 2.0]:
		for angle: float in [0.0, 0.35, -0.35, 0.7, -0.7]:
			var stand := point + inward.rotated(Vector3.UP, angle) * away
			stand.y = game.plot.Platform.height_at(game.plot, stand) + 0.01
			player.global_position = stand
			look(point)
			if tool.target == sheet and tool.bolt_index == index:
				return true
	return false

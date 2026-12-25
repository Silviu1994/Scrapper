extends "res://tests/play_fixture.gd"

# The empty Family house: placed from the Buildings menu, walked into, saved and stripped to the ground.
const HOUSE := "family_house"
const DOOR := "plot_000_door_front_2"
var at: Transform3D

func run() -> void:
	_place()
	await restore()
	at = game.plot.pose(0)
	_saved()
	_frame_edit()
	await _door()
	await _take_apart()
	finish()

func _place() -> void:
	var layout := PlotLayout.new()
	var item := {"key": HOUSE, "cell": Vector2i(8, 7), "turn": 2, "size": layout.recipes[HOUSE].size}
	check(layout.recipes[HOUSE].group == "Buildings" and layout.place(item), "Place the Family house")
	check(layout.items[0].key == "frame" and layout.items[0].size == Vector2i(2, 1)
		and layout.bounds(layout.items[0]).size == Vector2i(4, 2), "It is an ordinary 12 x 6 m frame")
	layout.items[0].fittings.erase("front:0:0")
	check(layout.recipes[HOUSE].source.fittings.has("front:0:0"), "Changing a placed house leaves the menu entry whole")
	layout.undo()
	check(layout.items.is_empty() and layout.place(item) and layout.save(slot).is_empty(), "Undo, place again and save")

func _saved() -> void:
	var fittings: Dictionary = game.plot.items[0].fittings
	var windows := fittings.keys().filter(func(key: String) -> bool: return fittings[key] == "window_panel")
	windows.sort()
	check(windows == ["left:4:0", "rear:2:0", "right:1:0", "right:4:0"], "Four windows after reloading")
	var fasteners := 0
	for spec: Dictionary in line.catalog.values():
		fasteners += spec.bolts
	check(parts.size() == 102 and fasteners == 272, "102 loads and 272 fasteners: got %d and %d" % [parts.size(), fasteners])
	_lining()

func _lining() -> void:
	var boards := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].kind == "lining")
	var sheets := parts.keys().filter(func(id: String) -> bool: return line.catalog[id].kind == "wall")
	check(boards.size() == 21 and sheets.all(func(id: String) -> bool:
		return line.catalog[id].requires.size() == 1 and line.catalog[id].requires[0] in boards),
		"Every wall sheet waits behind one of 21 lining panels")
	check(boards.all(func(id: String) -> bool:
		var spec: Dictionary = line.catalog[id]
		return (line.waste_destination(id) == "Burner" and spec.connections == ["screw", "screw"]
			and absf(spec.center.y + spec.points[0].y - 1.3) < 0.01)), "Two screws at chest height, then the Burner")
	var sheet: String = sheets[0]
	var cover: String = line.catalog[sheet].requires[0]
	check(line.blocker(sheet, 0) == "Remove %s first" % line.catalog[cover].title, "A covered sheet names its lining")
	var bare := BuildingBlueprint.new()
	check(bare.expand().parts.all(func(part: Dictionary) -> bool: return part.kind != "lining"), "A plain frame has no lining")

# F must leave a lined wall alone.
func _frame_edit() -> void:
	var frame_tool: Node = game.fitter
	var item: Dictionary = game.plot.items[0]
	for mode: String in ["panel", "single_door", "window_panel"]:
		frame_tool.mode = mode
		check(frame_tool._blocker({"index": 0, "slot": "front:0:0", "part": "panel", "width": 1, "id": "plot_000", "x": 0})
			== "Lined walls can't be changed", "F leaves a lined wall alone with " + mode)
	check(item.fittings.has("front:0:0"), "The wall is still there")

# Positions are in house space: +Z is the front, X runs from -6 to 6.
func _walk_house(x: float, z: float) -> bool:
	var goal := at * Vector3(x, 0, z)
	return await walk_to(Vector2(goal.x, goal.z))

func _door() -> void:
	# Stand just outside the leaf's swing.
	player.global_position = at * Vector3(-3, 0.01, 5.8)
	await physics_frame
	await physics_frame
	look(at * Vector3(-3, 1.2, 3.16))
	check(tool.target == parts[DOOR], "Aim at the front door")
	press_e()
	for i in 40:
		await physics_frame
	check(parts[DOOR].door_open, "The front door opens")
	check(await _walk_house(-3, 1) and await _walk_house(3, 0) and await _walk_house(3, -2), "Walk in and across both halves")
	check(await _walk_house(3, 0) and await _walk_house(-3, 1) and await _walk_house(-3, 5), "Walk back out")

func _take_apart() -> void:
	var left := parts.keys()
	var stuck := false
	var count := 0
	while left and not stuck:
		stuck = true
		for id: String in left.duplicate():
			var covered: bool = line.catalog[id].requires.any(func(required: String) -> bool: return required in left)
			if covered:
				continue
			var part: ScrapComponent = parts[id]
			for i in part.bolts.size():
				game.town.turn(part, i, 10)
			if game.town.pick_up(part) and game.town.drop_at(Vector3(-20 + count % 20 * 2, 0.4, -58 - count / 20 * 2)):
				left.erase(id)
				count += 1
				stuck = false
			await physics_frame
	check(left.is_empty(), "Strip the house to bare ground: left %s" % [left])

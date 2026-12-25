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
	check(parts.size() == 81 and fasteners == 230, "81 loads and 230 fasteners: got %d and %d" % [parts.size(), fasteners])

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

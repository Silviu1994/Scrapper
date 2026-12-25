extends SceneTree

const Layout := preload("res://scripts/salvage/plot_layout.gd")
const SCENE := "res://scenes/plot.tscn"
var path := "user://house-smoke-%d.json" % Time.get_ticks_usec()
var passed := 0
var total := 0

func _initialize() -> void:
	node_added.connect(func(node: Node):
		if node.scene_file_path == SCENE:
			node.interactive = false
			node.plot_path = path)
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	total += 1
	if ok:
		passed += 1
	else:
		print("FAIL: ", label)

func _run() -> void:
	var layout := Layout.new()
	var old := {"version": 4, "items": [["frame", 1, 5, 0, 1, 1, {}], ["washer", 5, 5, 0, 1, 1]], "floor_devices": {}, "storage": {}}
	_check(layout._decode(old) and layout.items.size() == 1 and layout.items[0].key == "washer", "legacy frame removed while appliance remains")
	layout.items.clear()
	var item := {"key": "small_house", "cell": Vector2i(1, 5), "turn": 0, "size": Vector2i.ONE}
	_check(layout.place(item), "place small house")
	if layout.items.is_empty():
		quit(1)
		return
	var fittings: Dictionary = layout.items[0].fittings
	_check(layout.items[0].key == "frame" and fittings.size() == 35 and fittings.get("front:2:0") == "single_door", "house uses frame and library fittings")
	_check(layout.save(path).is_empty(), "save house")
	var restored := Layout.new()
	_check(restored.read(path) and restored.items.size() == 1 and restored.items[0].fittings == fittings, "reload house fittings")
	change_scene_to_file(SCENE)
	await scene_changed
	await process_frame
	var game := current_scene
	var wall: ScrapComponent
	var roof: ScrapComponent
	for part: ScrapComponent in game.town.parts.values():
		if part.data.kind == "wall" and wall == null:
			wall = part
		if part.data.kind == "roof" and roof == null:
			roof = part
	_check(wall != null and roof != null, "house wall and roof spawn")
	if wall != null:
		var mount := wall.global_transform
		for i in wall.bolts.size():
			game.town.turn(wall, i, 10.0)
		_check(game.state.line.detached(wall.id), "remove house wall fasteners")
		await physics_frame
		_check(wall.id in game.state.line.ready and wall.id not in game.state.line.dropped
			and wall.freeze and not wall.packed and wall.global_transform.is_equal_approx(mount),
			"unfastened house wall remains mounted and ready to take")
	if roof != null:
		var mount := roof.global_transform
		for i in roof.bolts.size():
			game.town.turn(roof, i, 10.0)
		_check(game.state.line.detached(roof.id), "remove house roof fasteners")
		await physics_frame
		_check(roof.id in game.state.line.ready and roof.id not in game.state.line.dropped
			and roof.freeze and not roof.packed and roof.global_transform.is_equal_approx(mount),
			"unfastened roof plate remains mounted and ready to take")
		_check(game.town.pick_up(roof) and game.state.line.held == roof.id,
			"take the unfastened roof plate from its mount")
	var again := Layout.new()
	_check(again.read(path) and again.items.size() == 1 and again.items[0].fittings == fittings, "house layout persists after salvage")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	print("%d/%d passed" % [passed, total])
	quit(0 if passed == total else 1)

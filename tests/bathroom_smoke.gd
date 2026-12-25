extends SceneTree

const Layout := preload("res://scripts/salvage/plot_layout.gd")
const SCENE := "res://scenes/plot.tscn"
const BATHROOM_KEYS := ["sink_tap", "sink_basin", "sink_bracket", "sink_liner", "sink_pipe",
	"flush_fitting", "toilet_cistern", "toilet_bowl", "toilet_liner", "toilet_pipe"]

var path := "user://bathroom-smoke-%d.json" % Time.get_ticks_usec()
var town: ScrapTown
var line: ScrapLine
var parts: Dictionary[String, ScrapComponent] = {}
var stations: Dictionary[String, Station] = {}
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

func _take(key: String) -> bool:
	var part: ScrapComponent = parts[key]
	for index in part.bolts.size():
		if not town.turn(part, index, 10.0):
			return false
	return town.pick_up(part) and line.held == part.id

func _aim_at_joint(key: String, index: int, expected: String) -> bool:
	var part: ScrapComponent = parts[key]
	if index >= part.bolts.size():
		return false
	var player := town.player
	var joint := part.bolts[index].global_position
	var approach: Vector3 = part.data.approach
	var feet := joint + approach.slide(Vector3.UP).normalized() * 1.15
	feet.y = 0.02
	player.global_position = feet
	player.velocity = Vector3.ZERO
	var offset := joint - player.eyes.global_position
	player.rotation.y = atan2(-offset.x, -offset.z)
	player.eyes.rotation.x = asin(offset.normalized().y)
	await physics_frame
	await physics_frame
	player.tool.scan(0.0)
	return player.tool.target == parts[expected] and (key != expected or player.tool.bolt_index == index)

func _shred(key: String) -> bool:
	if not _take(key):
		return false
	var part: ScrapComponent = parts[key]
	var yield_amount := ScrapLine.scrap_for(part.data)
	var previous := line.output
	if yield_amount <= 0 or not town.use_machine("Shredder") or line.shredding != part.id:
		return false
	for _frame in 600:
		if line.shredding.is_empty():
			break
		await physics_frame
	return line.shredding.is_empty() and line.output == previous + yield_amount

func _dispose(key: String, station: String, wrong_station: String) -> bool:
	if not _take(key):
		return false
	var part: ScrapComponent = parts[key]
	var previous := line.output
	if town.use_machine("Shredder") or town.use_machine(wrong_station) or line.held != part.id:
		return false
	if not stations.has(station):
		return false
	current_scene.use_station(stations[station])
	return line.held.is_empty() and line.shredding.is_empty() and line.output == previous \
		and not part.visible and part.collision_layer == 0 and not town.pick_up(part)

func _run() -> void:
	var first := Layout.new()
	_check(first.place({"key": "frame", "cell": Vector2i(1, 5), "turn": 0, "size": Vector2i.ONE}),
		"place a bare frame next to the house")
	_check(first.place({"key": "small_house", "cell": Vector2i(4, 5), "turn": 1, "size": Vector2i.ONE}),
		"place and rotate a small house")
	var original := first.catalog()
	var bath_ids := {}
	for id: String in original:
		var key: String = original[id].get("key", "")
		if key in BATHROOM_KEYS:
			bath_ids[id] = original[id].center
	_check(bath_ids.size() == BATHROOM_KEYS.size(), "one bathroom belongs to the house and the bare frame stays empty")
	_check(first.save(path).is_empty(), "save the house and bare frame")
	var restored := Layout.new()
	_check(restored.read(path), "reload the bathroom layout")
	var reloaded := restored.catalog()
	var stable := bath_ids.size() == BATHROOM_KEYS.size()
	for id: String in bath_ids:
		stable = stable and reloaded.has(id) and reloaded[id].center.is_equal_approx(bath_ids[id])
	_check(stable, "bathroom IDs and positions survive rotating, saving and reloading")
	if not stable:
		_finish()
		return
	if change_scene_to_file(SCENE) != OK:
		_check(false, "load My Plot")
		_finish()
		return
	await scene_changed
	await physics_frame
	town = current_scene.town
	line = current_scene.state.line
	for node: Node in current_scene.find_children("*", "StaticBody3D", true, false):
		var station := node as Station
		if station:
			stations[station.title] = station
	_check(stations.has_all(["Wood burner", "Rubble bin"]), "both waste stations spawn in My Plot")
	for id: String in bath_ids:
		if town.parts.has(id):
			var part: ScrapComponent = town.parts[id]
			parts[part.data.key] = part
	_check(parts.size() == BATHROOM_KEYS.size(), "all bathroom parts spawn in My Plot")
	if parts.size() != BATHROOM_KEYS.size():
		_finish()
		return
	var pipe: ScrapComponent = parts["sink_pipe"]
	var liner: ScrapComponent = parts["sink_liner"]
	_check(liner.id in pipe.data.requires and not town.turn(pipe, 0, 10.0),
		"the installed wood lining blocks pipe removal")
	_check(await _shred("sink_tap"), "the sink tap passes through the usual Shredder")
	_check(_dispose("sink_basin", "Rubble bin", "Wood burner"),
		"the ceramic basin disappears into the rubble bin without producing scrap")
	_check(await _aim_at_joint("sink_bracket", 0, "sink_bracket"), "a sink bracket bolt can be aimed at from the room")
	_check(await _shred("sink_bracket"), "the sink wall bracket produces metal scrap")
	_check(await _aim_at_joint("sink_pipe", 0, "sink_liner"), "the visible wood lining covers the concealed pipe bolt")
	_check(_take("sink_liner") and ScrapLine.scrap_for(liner.data) == 0
		and not town.use_machine("Shredder") and not town.use_machine("Rubble bin") and line.held == liner.id,
		"the wood lining stays in hand when offered to either wrong station")
	_check(town.use_machine("Wood burner") and line.held.is_empty() and not liner.visible and not town.pick_up(liner),
		"the burner disposes of the wood lining")
	_check(await _aim_at_joint("sink_pipe", 0, "sink_pipe"), "the same view can target the exposed pipe bolt")
	_check(await _shred("sink_pipe"), "the exposed steel pipe can be removed and shredded")
	_check(await _shred("flush_fitting"), "remove and recycle the toilet fitting")
	_check(_dispose("toilet_cistern", "Rubble bin", "Wood burner"), "dispose of the ceramic cistern")
	_check(await _aim_at_joint("toilet_bowl", 0, "toilet_bowl"), "the toilet floor bolt can be aimed at from the room")
	_check(_dispose("toilet_bowl", "Rubble bin", "Wood burner"), "dispose of the ceramic bowl")
	_check(_dispose("toilet_liner", "Wood burner", "Rubble bin"), "dispose of the second wood liner")
	_check(await _shred("toilet_pipe"), "remove and recycle the second concealed pipe")
	_finish()

func _finish() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	print("%d/%d passed" % [passed, total])
	quit(0 if passed == total else 1)

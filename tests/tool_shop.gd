extends "res://tests/play_fixture.gd"

# The tools: what each takes over a fastener, owned or not, the cutter a steel joint asks for, and the
# booth's tools page, which sells them once, in one write. Only the test's own files are used.
const PREVIEW := preload("res://tools/sol_base_preview.tscn")
const SINGLE := preload("res://tools/bathroom_preview.tscn")
const ElectricWrench := preload("res://scripts/player/electric_wrench.gd")
const ElectricScrewdriver := preload("res://scripts/player/electric_screwdriver.gd")
const ToolWall := preload("res://scripts/factory/tool_wall.gd")
const TOOLS := ["electric_screwdriver", "electric_wrench", "powered"]

var sol := folder + "/sol.json"

func _initialize() -> void:
	# Each move builds its own scene. Give it the same isolated files.
	node_added.connect(func(node: Node):
		if node.scene_file_path in [PLOT.resource_path, PREVIEW.resource_path, SINGLE.resource_path]:
			node.interactive = false
			node.plot_path = slot
			node.save_path = sol)
	super()

func run() -> void:
	# A new game, not the test's usual cutter.
	spare_tools = []
	var layout := appliances()
	check(layout.place({"key": "frame", "cell": Vector2i(18, 12), "turn": 0, "size": Vector2i.ONE}),
		"Stage a steel frame")
	check(layout.save(slot).is_empty(), "Stage the appliances")
	_times()
	await _new_game()
	await _short_and_bought()
	await _failed_write()
	await _next_contract()
	await _bad_saves()
	await _previews()
	if FileAccess.file_exists(sol + ".old"):
		DirAccess.remove_absolute(sol + ".old")
	finish()

# A fresh start of the game, as after closing it.
func _reopen() -> void:
	paused = false
	await restore()
	current_scene = game
	await to_yard()

func _times() -> void:
	var expected := [["screwdriver", 1.5, 0.5], ["wrench", 1.5, 0.5]]
	for row: Array in expected:
		check(is_equal_approx(Connections.seconds(row[0], []), row[1])
			and is_equal_approx(Connections.seconds(row[0], TOOLS), row[2]),
			"A %s takes %.1f s by hand and %.1f s bought" % row)
	check(Connections.seconds("powered", TOOLS) == 1.0 and Connections.seconds("plasma", TOOLS) == 1.0,
		"The cutter takes 1 s a cut")

# The first part that shows this joint and waits for nothing but the right tool.
func _ready_joint(joint: String) -> String:
	for id: String in line.catalog:
		var spec: Dictionary = line.catalog[id]
		if spec.get("bolts", 0) and spec.connections[0] == joint and line.progress(id, 0) == 0.0:
			var reason := line.blocker(id, 0)
			if reason.is_empty() or reason == Connections.CUTTER_BLOCKER:
				return id
	return ""

# One fastener is still in just short of the time, and out at it.
func _takes(joint: String, seconds: float) -> bool:
	var id := _ready_joint(joint)
	if id.is_empty() or not game.town.turn(parts[id], 0, seconds - 0.05):
		return false
	var early := line.progress(id, 0)
	game.town.turn(parts[id], 0, 0.06)
	return early < 1.0 and line.progress(id, 0) == 1.0

func _new_game() -> void:
	await _reopen()
	check(state.purchased.is_empty() and game.town.crawler.tool_wall.hung.is_empty() and tool.wrench.get_script() != ElectricWrench
		and tool.screwdriver.get_script() != ElectricScrewdriver, "A new game carries both hand tools")
	_rack()
	check(_takes("screw", 1.5), "A screw takes 1.5 s by hand")
	check(_takes("bolt", 1.5), "So does a bolt")
	var steel := _ready_joint("steel")
	check(not steel.is_empty() and line.blocker(steel, 0) == Connections.CUTTER_BLOCKER
		and not game.town.turn(parts[steel], 0, 10.0) and line.progress(steel, 0) == 0.0,
		"Without the cutter a steel joint refuses and says where it is sold")
	game.hud.notify("")
	select_key(KEY_5)
	check(tool.mode == "auto" and "sold at the Depot" in game.hud.message, "Key 5 says the same: " + game.hud.message)
	select_key(KEY_4)
	check(tool.mode == "auto", "Key 4 is empty")

func _rack_e(mode: String) -> void:
	var wall: Node3D = game.town.crawler.tool_wall
	var slot := wall.get_node(mode.capitalize() + "Slot") as ToolWall.Slot
	player.global_position = wall.global_position + wall.global_basis.z * 1.4
	look(slot.global_position)
	check(tool.target == slot, "The camera can aim at the %s slot from the aisle" % mode)
	select_key(KEY_E)

func _rack() -> void:
	var wall: Node3D = game.town.crawler.tool_wall
	var bolt := _ready_joint("bolt")
	select_key(KEY_2)
	_rack_e("wrench")
	check(wall.hung == ["wrench"] and tool.mode == "auto" and not tool.wrench.visible,
		"Hanging the active wrench leaves it in the rack and returns to Auto")
	check(Connections.blocker("bolt", "auto", state) == "Manual wrench is on the tool rack"
		and Connections.blocker("bolt", "wrench", state) == "Manual wrench is on the tool rack"
		and not bolt.is_empty() and not game.town.turn(parts[bolt], 0, 10.0) and line.progress(bolt, 0) == 0.0,
		"A stored wrench cannot turn a bolt")
	select_key(KEY_2)
	check(tool.mode == "auto" and "on the tool rack" in game.hud.message,
		"The wrench shortcut points back to the rack")
	_rack_e("powered")
	check(wall.hung == ["wrench"] and not Connections.owned("powered", state),
		"The empty cutter slot grants no tool")
	_rack_e("screwdriver")
	check(wall.hung == ["screwdriver", "wrench"] and tool.active_tool.is_empty(),
		"Both hand tools can be stored at once")
	_rack_e("wrench")
	_rack_e("screwdriver")
	check(wall.hung.is_empty() and Connections.available("wrench", state) and Connections.available("screwdriver", state),
		"Both tools can be taken from their own hooks")

# A save in the yard: these credits and tools, and this many ingots sold or still waiting.
func _set_up(credits: int, owned: Array, iron: int) -> void:
	_write(JSON.stringify({"version": 4, "money": {"credits": credits}, "owned": {"upgrades": owned}, "iron": iron,
		"jobs": {"One house": 1}}))
	await _reopen()

func _write(text: String) -> void:
	var file := FileAccess.open(sol, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _shop() -> BoothScreen:
	game.use_station(game.booth)
	game.booth_screen.see_tools.pressed.emit()
	return game.booth_screen

func _says(page: ToolsPage) -> Array:
	return TOOLS.map(func(id: String) -> String: return page.buttons[id].text)

func _dark(page: ToolsPage) -> Array:
	return TOOLS.map(func(id: String) -> bool: return page.buttons[id].disabled)

func _spent() -> int:
	return game.save.upgrades.reduce(func(sum: int, id: String) -> int: return sum + GameState.UPGRADES[id].price, 0)

func _short_and_bought() -> void:
	await _set_up(0, [], 40)
	var screen := _shop()
	var page := screen.tools_page
	check(page.is_visible_in_tree() and not screen.sell_page.visible and page.buttons.keys() == TOOLS,
		"The booth has a page with the three tools")
	check(_says(page) == ["Need 250 more", "Need 250 more", "Need 400 more"] and _dark(page) == [true, true, true],
		"With no credits each button is dark and says what is missing: %s" % [_says(page)])
	screen.back.pressed.emit()
	screen.sell_page.rows[SolSave.IRON].all.pressed.emit()
	screen.see_tools.pressed.emit()
	check(game.save.credits == 300 and _says(page) == ["Buy", "Buy", "Need 100 more"] and _dark(page) == [false, false, true],
		"300 credits buy one electric tool, and are 100 short of the cutter: %s" % [_says(page)])
	page.buttons.electric_screwdriver.pressed.emit()
	page.buttons.electric_screwdriver.pressed.emit()
	check(game.save.credits == 50 and game.save.upgrades == ["electric_screwdriver"], "Pressed twice, it is bought once")
	check(game.save.credits + game.save.paid + _spent() == 400,
		"Credits, paid debt and money spent make what the iron was worth")
	check(_says(page) == ["Bought", "Need 200 more", "Need 350 more"] and page.buttons.electric_screwdriver.disabled,
		"The button says it is bought: %s" % [_says(page)])
	page.buttons.electric_wrench.pressed.emit()
	check(game.save.credits == 50 and game.save.upgrades.size() == 1, "Nothing is bought on credit")
	var before := FileAccess.get_file_as_bytes(sol)
	await _reopen()
	check(game.save.credits == 50 and game.save.upgrades == ["electric_screwdriver"]
		and state.purchased.has("electric_screwdriver")
		and game.town.crawler.tool_wall.hung.is_empty() and FileAccess.get_file_as_bytes(sol) == before,
		"Closing the game keeps the tool")

func _failed_write() -> void:
	await _set_up(900, [], 20)
	_rack_e("wrench")
	var page := _shop().tools_page
	var before := FileAccess.get_file_as_bytes(sol)
	DirAccess.make_dir_absolute(sol + ".tmp")
	page.buttons.electric_wrench.pressed.emit()
	check(game.save.credits == 900 and game.save.upgrades.is_empty() and "Could not save" in page.status.text
		and not page.buttons.electric_wrench.disabled and FileAccess.get_file_as_bytes(sol) == before,
		"A failed write buys nothing and says so")
	DirAccess.remove_absolute(sol + ".tmp")
	page.buttons.electric_wrench.pressed.emit()
	page.buttons.powered.pressed.emit()
	check(game.town.crawler.tool_wall.hung == ["electric wrench"] and Connections.available("powered", state),
		"The electric wrench replaces the stored hand tool and the new cutter is carried")
	check(game.save.credits == 250 and game.save.upgrades == ["electric_wrench", "powered"] and page.status.text.is_empty()
		and game.save.iron == 20, "With the iron still unsold, both are bought")

func _next_contract() -> void:
	game.booth_screen.back.pressed.emit()
	game.booth_screen.sell_page.rows[SolSave.IRON].all.pressed.emit()
	game.booth_screen.close.pressed.emit()
	_rack_e("powered")
	check(Connections.owned("plasma", state) and not Connections.available("powered", state)
		and not Connections.available("plasma", state), "Storing the cutter puts both modes on the rack")
	var old := game.get_instance_id()
	check(await drive("One house") and await _arrived(old), "The next contract starts from the seat")
	check(game.town.crawler.tool_wall.hung == ["electric wrench", "cutter"], "Travel keeps both tools on their hooks")
	_rack_e("powered")
	_rack_e("wrench")
	check(line.contract != null and tool.wrench.get_script() == ElectricWrench
		and tool.screwdriver.get_script() != ElectricScrewdriver, "The electric wrench is in the hand, the screwdriver by hand")
	check(_takes("bolt", 0.5), "A bolt now takes 0.5 s")
	check(_takes("screw", 1.5), "A screw still takes 1.5 s")
	check(_takes("steel", 1.0), "The steel joint is cut in 1 s")
	select_key(KEY_2)
	check(Connections.label(tool.active_tool, state.purchased) == "Electric wrench"
		and Connections.label("screwdriver", state.purchased) == "Screwdriver", "Each tool is named for what is owned")

func _arrived(old: int) -> bool:
	for i in 6:
		await physics_frame
	if current_scene.get_instance_id() == old:
		return false
	game = current_scene
	player = game.player
	tool = player.tool
	state = game.state
	line = state.line
	parts = game.town.parts
	player.set_physics_process(false)
	tool.set_physics_process(false)
	await physics_frame
	await physics_frame
	return true

func _bad_saves() -> void:
	_write('{"version":4,"money":{"credits":7},"owned":{"upgrades":["drill","powered"]}}')
	await _reopen()
	check(game.save.credits == 7 and state.purchased == ["powered"] and game.save.upgrades == ["powered"],
		"A tool this game does not know is left out, the rest loads")
	for owned: String in ['"powered"', '["powered","powered"]', '[3]']:
		var text := '{"version":4,"money":{"credits":1},"owned":{"upgrades":%s}}' % owned
		_write(text)
		await _reopen()
		check(state.purchased.is_empty() and "protected" in game.hud.message
			and FileAccess.get_file_as_string(sol) == text, "A save with these tools is left alone: " + owned)
	var older := '{"version":2,"credits":900,"paid":0,"iron_sold":0,"contract":{}}'
	_write(older)
	await _reopen()
	check(not FileAccess.file_exists(sol) and FileAccess.get_file_as_string(sol + ".old") == older
		and "set aside" in game.hud.message, "A save from before the tools is set aside")

func _launch(scene: PackedScene) -> void:
	paused = false
	game.queue_free()
	await process_frame
	game = scene.instantiate()
	root.add_child(game)
	current_scene = game
	state = game.state
	await physics_frame

func _previews() -> void:
	await _launch(PREVIEW)
	check(game.save.credits == 650 and game.save.upgrades.is_empty() and state.purchased.is_empty(),
		"Sol base.cmd starts with credits and no bought tool")
	var screen := _shop()
	screen.tools_page.buttons.electric_screwdriver.pressed.emit()
	screen.tools_page.buttons.electric_wrench.pressed.emit()
	check(game.save.upgrades.size() == 2 and game.save.credits == 150, "enough for two of them")
	screen.back.pressed.emit()
	screen.sell_page.rows[SolSave.IRON].all.pressed.emit()
	screen.close.pressed.emit()
	var old := game.get_instance_id()
	check(await drive("One house") and await _arrived(old) and line.contract != null and tool.wrench.get_script() == ElectricWrench
		and tool.screwdriver.get_script() == ElectricScrewdriver, "and the seat leads to a contract with them")
	await _launch(PREVIEW)
	check(game.save.credits == 650 and game.save.upgrades.is_empty(), "The next launch starts over")
	check(PlotLayout.new().save(slot).is_empty(), "Give the bathroom preview an isolated empty layout")
	await _launch(SINGLE)
	check(TOOLS.all(func(id: String) -> bool: return id in state.purchased), "A preview of single things owns every tool")
	check(state.line.contract != null and state.line.job_met() and not game.player.tool.stowed()
		and not game.town.crawler.has_node("ContractButton"),
		"The zero-target bathroom preview has usable tools and no FINISH button")

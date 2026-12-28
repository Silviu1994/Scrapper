extends "res://tests/play_fixture.gd"

# The booth: FINISH hands every ingot over once, the booth pays it once, the board waits for the
# sale, and the Sol save holds it all through a restart. Only the test's own files are used.
const YARD := preload("res://data/maps/sol_yard.tres")
const STREET := preload("res://data/maps/street.tres")

var sol := folder + "/sol.json"
var layout_bytes: PackedByteArray

func _initialize() -> void:
	# Each move builds its own scene. Give it the same isolated files.
	node_added.connect(func(node: Node):
		if node.scene_file_path == PLOT.resource_path:
			node.interactive = false
			node.plot_path = slot
			node.save_path = sol)
	super()

func run() -> void:
	var layout := PlotLayout.new()
	layout.build_street()
	check(layout.save(slot).is_empty(), "Save an isolated street")
	layout_bytes = FileAccess.get_file_as_bytes(slot)
	await _first_contract()
	await _sale()
	await _second_contract()
	await _failed_saves()
	await _bad_saves()
	check(FileAccess.get_file_as_bytes(slot) == layout_bytes, "The map layout file is unchanged")
	_clean()
	finish()

# A fresh start of the game, as after closing it.
func _reopen() -> void:
	paused = false
	await restore(true)
	current_scene = game

# Melt as the player does, racking each ingot before the next.
func _melt_to_rack(count: int) -> void:
	for i in count:
		_cast()
		line.take_iron(false)
		line.put_iron(true)

func _cast(seconds := 30.0) -> void:
	line.scrap += ScrapLine.SCRAP_PER_INGOT
	if not line.press_furnace():
		check(false, "Cast an ingot: " + line.furnace_blocker())
	line.advance(seconds)

# Press FINISH and confirm, twice, then wait for the next scene. False: the game stayed.
func _finish() -> bool:
	var button := game.get_node("Crawler/ContractButton") as ContractButton
	game.use_station(button)
	check(game.contract_screen.visible, "FINISH asks first")
	var old := game.get_instance_id()
	game.contract_screen.confirm.pressed.emit()
	game.contract_screen.confirm.pressed.emit()
	return await _arrived(old)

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

func _stored() -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(sol))
	return data if data is Dictionary else {}

# Rack, tray and hands, with loose scrap that is not paid.
func _first_contract() -> void:
	await _reopen()
	check(game.map == STREET and line.contract != null and not FileAccess.file_exists(sol),
		"With no save the game opens at the house, and writes none")
	_melt_to_rack(19)
	_cast()
	check(line.take_iron(true), "One ingot from the rack to the hands")
	line.scrap = 90
	check(line.racked_iron == 18 and line.held_iron == 1 and line.ready_iron == 1 and line.iron_to_sell() == 20,
		"Iron on the rack, in the tray and in the hands counts once each")
	check(await _finish(), "FINISH leads on")
	check(game.map == YARD and game.save.unsold() == 20 and game.save.melted == 20 and game.save.credits == 0,
		"Twenty ingots wait at the booth, none paid yet")
	check(_stored().get("contract", {}).get("iron") == 20.0 and _stored().get("credits") == 0.0
		and not FileAccess.file_exists(sol + ".tmp"), "FINISH saved them, in one piece")
	check("Sol booth" in game.hud.message, "Arriving points at the booth: " + game.hud.message)
	await _reopen()
	check(game.map == YARD and line.contract == null and game.save.unsold() == 20 and game.save.credits == 0,
		"Closed before selling, the game opens in the yard with the iron waiting")
	check("Sell your iron at the Sol booth" in game.hud.message, "and says so")

func _aim_at(station: Node3D, front: float) -> void:
	player.global_position = station.to_global(Vector3(0, 0.02, front))
	await physics_frame
	await physics_frame
	look(station.global_position + Vector3.UP * 1.4)

func _sale() -> void:
	var board: ContractBoard = game.board
	await _aim_at(board, 2.0)
	var old := game.get_instance_id()
	check(tool.target == board and not board.open and board.prompt() == "Sell your iron at the booth first",
		"The board is dark and says to sell first")
	press_e()
	check(not await _arrived(old) and game.hud.message == board.prompt(), "E on the dark board starts nothing")

	await _aim_at(game.booth, 2.6)
	check(tool.target == game.booth and game.booth.prompt() == "[ E ]   Sell your iron", "The booth is aimed at")
	var screen: BoothScreen = game.booth_screen
	press_e()
	check(screen.visible and paused and screen.values["Ingots brought"].text == "20"
		and screen.values["Price per ingot"].text == "10 credits" and screen.values["Total"].text == "200 credits"
		and screen.values["Iron melted"].text == "20" and screen.values["Above the contract"].text == "0"
		and screen.values["Credits"].text == "0" and not screen.sell.disabled, "The screen shows the sale")
	_key(KEY_E)
	check(not screen.visible and not paused and game.hud.visible and game.save.unsold() == 20, "E closes it")
	press_e()
	press_escape()
	check(not screen.visible and not paused, "Esc closes it")

	press_e()
	screen.sell.pressed.emit()
	screen.sell.pressed.emit()
	check(game.save.credits == 200 and game.save.unsold() == 0 and game.save.sell().is_empty()
		and game.save.credits == 200, "Twenty ingots pay 200 credits, once")
	check(screen.sell.disabled and screen.status.text == "Contract finished" and screen.values["Credits"].text == "200",
		"The button is spent and the contract finished")
	check(_stored().get("credits") == 200.0 and _stored().get("contract", {}).get("sold") == true,
		"One write holds the credits and the sold iron")
	check(board.open and board.prompt() == "[ E ]   Start the contract", "The board lights")
	screen.close.pressed.emit()

	await _reopen()
	check(game.map == YARD and game.save.credits == 200 and game.save.unsold() == 0 and game.board.open,
		"Closed after selling, the credits are still there")
	game.use_station(game.booth)
	check(game.booth_screen.sell.disabled and game.booth_screen.values["Credits"].text == "200", "Nothing left to sell")
	game.booth_screen.close.pressed.emit()

func _key(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	root.push_input(key)

func _board_start() -> bool:
	var board: ContractBoard = game.board
	await _aim_at(board, 2.0)
	var old := game.get_instance_id()
	press_e()
	return await _arrived(old)

# Rack, hands and a melt still going.
func _second_contract() -> void:
	check(await _board_start(), "The lit board starts a contract")
	check(game.map == STREET and line.racked_iron == 0 and state.refined.metal == 0 and line.melted == 0,
		"The next contract starts with an empty rack")
	var before := FileAccess.get_file_as_bytes(sol)
	_melt_to_rack(5)
	await _reopen()
	check(game.map == YARD and game.save.credits == 200 and game.save.unsold() == 0
		and FileAccess.get_file_as_bytes(sol) == before, "Quitting during a contract loses only its own iron")
	check(await _board_start(), "Start it again")
	_melt_to_rack(20)
	line.take_iron(true)
	_cast(0.1)
	check(line.melting and line.held_iron == 1 and line.racked_iron == 19 and line.iron_to_sell() == 21,
		"Rack, hands and the melt in progress count once each")
	check(await _finish() and game.save.unsold() == 21 and game.save.melted == 21, "All 21 leave the contract")
	game.use_station(game.booth)
	game.booth_screen.sell.pressed.emit()
	check(game.save.credits == 410 and game.booth_screen.values["Above the contract"].text == "1",
		"They add 210 credits")
	game.booth_screen.close.pressed.emit()

# A folder where the temporary file goes makes every write fail.
func _failed_saves() -> void:
	check(await _board_start(), "Start a third contract")
	_melt_to_rack(20)
	var before := FileAccess.get_file_as_bytes(sol)
	DirAccess.make_dir_absolute(sol + ".tmp")
	check(not await _finish() and line.contract != null and not paused and line.racked_iron == 20
		and "still open" in game.hud.message and FileAccess.get_file_as_bytes(sol) == before,
		"A failed save at FINISH keeps the contract open and says so: " + game.hud.message)
	DirAccess.remove_absolute(sol + ".tmp")
	check(await _finish() and game.save.unsold() == 20, "FINISH works once it can save")
	before = FileAccess.get_file_as_bytes(sol)
	DirAccess.make_dir_absolute(sol + ".tmp")
	game.use_station(game.booth)
	game.booth_screen.sell.pressed.emit()
	check(game.save.credits == 410 and game.save.unsold() == 20 and not game.board.open
		and "Could not save" in game.booth_screen.status.text and not game.booth_screen.sell.disabled
		and FileAccess.get_file_as_bytes(sol) == before, "A failed sale changes nothing and says so")
	DirAccess.remove_absolute(sol + ".tmp")
	game.booth_screen.sell.pressed.emit()
	check(game.save.credits == 610 and game.save.unsold() == 0 and game.board.open, "and sells once it can")
	game.booth_screen.close.pressed.emit()

func _write(text: String) -> void:
	var file := FileAccess.open(sol, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _bad_saves() -> void:
	for text: String in ["not a save", '{"version":99}', '{"version":1,"credits":-5}']:
		_write(text)
		await _reopen()
		check(game.map == STREET and "protected" in game.hud.message, "An unreadable save is reported: " + text)
		_melt_to_rack(20)
		check(not await _finish() and line.contract != null and FileAccess.get_file_as_string(sol) == text,
			"and never overwritten")
	_write('{"version":0}')
	await _reopen()
	check(game.map == STREET and not FileAccess.file_exists(sol)
		and FileAccess.get_file_as_string(sol + ".old") == '{"version":0}' and "set aside" in game.hud.message,
		"An older save is set aside")

func _clean() -> void:
	if FileAccess.file_exists(sol + ".old"):
		DirAccess.remove_absolute(sol + ".old")

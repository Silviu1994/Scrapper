extends "res://tests/play_fixture.gd"

# The booth: FINISH hands every ingot over once, the booth pays it once less Sol's share of the debt,
# the bill takes extra payments, the next job waits for the sale, and the Sol save holds it all through a
# restart. Only the test's own files are used.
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
	await _paying_extra()
	await _last_of_the_debt()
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

func _cast(seconds := 60.0) -> void:
	line.scrap += ScrapLine.SCRAP_PER_INGOT
	if not line.press_furnace():
		check(false, "Cast an ingot: " + line.furnace_blocker())
	line.advance(seconds)

# Press FINISH and confirm, twice, then wait for the next scene. False: the game stayed.
# The booth is paid for iron alone, so its contracts ask for 20 ingots and nothing else.
func _finish() -> bool:
	iron_job(20)
	var button := game.get_node("Crawler/ContractButton") as ContractButton
	game.use_station(button)
	check(game.contract_screen.visible, "FINISH asks first")
	var old := game.get_instance_id()
	game.contract_screen.confirm.pressed.emit()
	game.contract_screen.confirm.pressed.emit()
	if line.contract or not await drive("Sol yard"):
		return false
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
	var said := travel_says()
	check(not travel_open("One house") and "Sell your iron at the Sol booth first" in said,
		"The job is dark and says to sell first: %s" % [said])
	check("Pays at least 450 credits   /   Sol keeps 113 for your debt" in said,
		"The travel page shows the full payment and Sol's share")
	await _aim_at(game.booth, 2.6)
	check(tool.target == game.booth and game.booth.prompt() == "[ E ]   Sell your iron", "The booth is aimed at")
	var screen: BoothScreen = game.booth_screen
	press_e()
	check(screen.visible and paused and screen.values["Ingots brought"].text == "20"
		and screen.values["Price per ingot"].text == "10 credits" and screen.values["Total"].text == "200 credits"
		and screen.values["Iron melted"].text == "20" and screen.values["Above the contract"].text == "0"
		and screen.values["Credits"].text == "0" and not screen.sell.disabled, "The screen shows the sale")
	check(screen.values["Sol's share"].text == "50 credits" and screen.values["You keep"].text == "150 credits"
		and screen.values["Still owed"].text == "750 credits", "with Sol's share, what is kept and what is owed")
	screen.see_bill.pressed.emit()
	var page := screen.bill_page
	check(page.is_visible_in_tree() and not screen.sale_page.visible and page.made_out.text.ends_with("Contractor")
		and page.rows["Mobile workshop"].text == "600" and page.rows["Ladder"].text == "50"
		and page.rows["Radio"].text == "40" and page.rows["Screwdriver"].text == "30" and page.rows["Wrench"].text == "30"
		and page.rows["Total"].text == "750" and page.rows["Paid so far"].text == "0"
		and page.rows["Still owed"].text == "750 credits", "The bill lists the five things, 750 in all")
	check(page.plus.disabled and page.minus.disabled and page.pay.disabled, "With no credits nothing can be paid")
	press_escape()
	check(not screen.visible and not paused, "Esc closes the bill too")
	press_e()
	check(screen.sale_page.visible and not page.visible, "The booth opens on the sale again")
	screen.see_bill.pressed.emit()
	screen.back.pressed.emit()
	check(screen.sale_page.visible and not page.visible, "and the bill leads back to it")
	screen.close.pressed.emit()
	press_e()
	_key(KEY_E)
	check(not screen.visible and not paused and game.hud.visible and game.save.unsold() == 20, "E closes it")
	press_e()
	press_escape()
	check(not screen.visible and not paused, "Esc closes it")

	press_e()
	screen.sell.pressed.emit()
	screen.sell.pressed.emit()
	check(game.save.credits == 150 and game.save.paid == 50 and game.save.unsold() == 0 and game.save.sell().is_empty()
		and game.save.credits == 150 and game.save.paid == 50, "Twenty ingots are sold once: 150 kept, 50 to Sol")
	_adds_up(200)
	check(screen.values["Still owed"].text == "700 credits" and screen.values["Sol's share"].text == "50 credits",
		"The screen shows what was taken and what is left")
	check(screen.sell.disabled and screen.status.text == "Contract finished   /   Go to the wheel" and screen.values["Credits"].text == "150",
		"The button is spent and the contract finished")
	check(_stored().get("credits") == 150.0 and _stored().get("paid") == 50.0 and _stored().get("iron_sold") == 20.0
		and _stored().get("contract", {}).get("sold") == true, "One write holds the credits, the debt and the sold iron")
	screen.close.pressed.emit()
	check(travel_open("One house"), "The job lights")

	await _reopen()
	check(game.map == YARD and game.save.credits == 150 and game.save.owed() == 700 and game.save.unsold() == 0
		and travel_open("One house"), "Closed after selling, the credits and the debt are still there")
	game.use_station(game.booth)
	check(game.booth_screen.sell.disabled and game.booth_screen.values["Credits"].text == "150"
		and game.booth_screen.values["Sol's share"].text == "50 credits", "Nothing left to sell")
	game.booth_screen.close.pressed.emit()

func _key(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	root.push_input(key)

func _job_start() -> bool:
	var old := game.get_instance_id()
	return await drive("One house") and await _arrived(old)

# Rack, hands and a melt still going.
func _second_contract() -> void:
	check(await _job_start(), "The lit job starts from the seat")
	check(game.map == STREET and line.racked_iron == 0 and state.refined.metal == 0 and line.melted == 0,
		"The next contract starts with an empty rack")
	var before := FileAccess.get_file_as_bytes(sol)
	_melt_to_rack(5)
	await _reopen()
	check(game.map == YARD and game.save.credits == 150 and game.save.unsold() == 0
		and FileAccess.get_file_as_bytes(sol) == before, "Quitting during a contract loses only its own iron")
	check(await _job_start(), "Start it again")
	_melt_to_rack(20)
	line.take_iron(true)
	_cast(0.1)
	check(line.melting and line.held_iron == 1 and line.racked_iron == 19 and line.iron_to_sell() == 21,
		"Rack, hands and the melt in progress count once each")
	check(await _finish() and game.save.unsold() == 21 and game.save.melted == 21, "All 21 leave the contract")
	game.use_station(game.booth)
	game.booth_screen.sell.pressed.emit()
	check(game.save.credits == 307 and game.save.paid == 103 and game.booth_screen.values["Above the contract"].text == "1",
		"They fetch 210: Sol's quarter is rounded up to 53")
	_adds_up(410)
	game.booth_screen.close.pressed.emit()

# A folder where the temporary file goes makes every write fail.
func _failed_saves() -> void:
	check(await _job_start(), "Start a third contract")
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
	check(game.save.credits == 307 and game.save.paid == 103 and game.save.unsold() == 20
		and "Could not save" in game.booth_screen.status.text and not game.booth_screen.sell.disabled
		and FileAccess.get_file_as_bytes(sol) == before, "A failed sale changes nothing and says so")
	DirAccess.remove_absolute(sol + ".tmp")
	game.booth_screen.sell.pressed.emit()
	check(game.save.credits == 457 and game.save.paid == 153 and game.save.unsold() == 0, "and sells once it can")
	_adds_up(610)
	game.booth_screen.close.pressed.emit()
	check(travel_open("One house"), "with the job open again")

# The credits kept and the debt paid off are together what all the iron was worth.
func _adds_up(worth: int) -> void:
	var stored := _stored()
	check(game.save.credits + game.save.paid == worth and game.save.iron_sold * 10 == worth
		and stored.get("credits") == float(game.save.credits) and stored.get("paid") == float(game.save.paid),
		"Credits and paid debt make %d: %d + %d" % [worth, game.save.credits, game.save.paid])

# The line of the travel page that says what the job pays.
func _pays() -> String:
	for text: String in travel_says():
		if text.begins_with("Pays at least"):
			return text
	return ""

func _bill() -> BillPage:
	game.use_station(game.booth)
	game.booth_screen.see_bill.pressed.emit()
	return game.booth_screen.bill_page

# One press: down and up.
func _tap(button: Button) -> void:
	button.pressed.emit()
	button.button_up.emit()

func _paying_extra() -> void:
	var page := _bill()
	check(page.amount == 0 and page.pay.disabled and page.minus.disabled and not page.plus.disabled
		and page.credits.text.ends_with("457"), "Paying extra starts at nothing")
	for i in 3:
		_tap(page.plus)
	_tap(page.minus)
	check(page.amount == 20 and page.chosen.text == "20 credits", "Minus and plus go in tens")
	page.plus.pressed.emit()
	for i in 90:
		await process_frame
	page.plus.button_up.emit()
	var reached := page.amount
	for i in 30:
		await process_frame
	check(reached >= 150 and reached % 10 == 0 and page.amount == reached,
		"A held plus keeps stepping, and stops when let go: %d" % reached)
	for i in 100:
		_tap(page.plus)
	check(page.amount == 457 and page.plus.disabled, "Up to all the credits, 457")
	_tap(page.minus)
	check(page.amount == 450, "and back to the tens")
	for i in 50:
		_tap(page.minus)
	var before := FileAccess.get_file_as_bytes(sol)
	for i in 5:
		_tap(page.plus)
	DirAccess.make_dir_absolute(sol + ".tmp")
	page.pay.pressed.emit()
	check(game.save.credits == 457 and game.save.paid == 153 and page.amount == 50 and "Could not save" in page.status.text
		and FileAccess.get_file_as_bytes(sol) == before, "A failed payment changes nothing and says so")
	DirAccess.remove_absolute(sol + ".tmp")
	page.pay.pressed.emit()
	page.pay.pressed.emit()
	check(game.save.credits == 407 and game.save.paid == 203 and page.pay.disabled and page.status.text.is_empty()
		and page.rows["Paid so far"].text == "203" and page.rows["Still owed"].text == "547 credits",
		"Fifty is paid off, once")
	_adds_up(610)
	game.booth_screen.close.pressed.emit()
	await _reopen()
	check(game.save.credits == 407 and game.save.owed() == 547 and game.save.iron_sold == 61,
		"After closing the game the payment holds")

# A save with this much paid off, its last twenty ingots sold or still waiting.
func _set_up(credits: int, paid: int, waiting := false) -> void:
	_write(JSON.stringify({"version": 3, "credits": credits, "paid": paid, "iron_sold": 0, "upgrades": [], "contract":
		{"iron": 20, "melted": 20, "minimum": 20, "price": 10, "sold": not waiting, "taken": 0}}))
	await _reopen()

func _last_of_the_debt() -> void:
	# Fewer than ten credits, much owed.
	await _set_up(7, 100)
	var page := _bill()
	_tap(page.plus)
	check(page.amount == 7 and page.plus.disabled, "Seven credits can all be paid")
	_tap(page.minus)
	check(page.amount == 0, "and taken back")
	_tap(page.plus)
	page.pay.pressed.emit()
	check(game.save.credits == 0 and game.save.owed() == 643 and page.plus.disabled and page.pay.disabled,
		"They go to the last one, and then nothing is left to pay with")
	game.booth_screen.close.pressed.emit()
	# Fewer than ten owed, many credits.
	await _set_up(1000, 743)
	check("Sol keeps 7 for your debt" in _pays(), "The travel page says the real share: " + _pays())
	page = _bill()
	for i in 3:
		_tap(page.plus)
	check(page.amount == 7, "The last payment is only what is owed")
	page.pay.pressed.emit()
	check(game.save.credits == 993 and game.save.owed() == 0 and game.save.paid == 750
		and page.rows["Still owed"].text == "PAID" and not page.controls.visible and "nothing more" in page.terms.text,
		"and the bill says paid")
	check(game.save.pay(10).is_empty() and game.save.paid == 750 and game.save.credits == 993, "Nothing more is taken")
	game.booth_screen.close.pressed.emit()
	check(not "Sol keeps" in _pays() and travel_open("One house"), "The travel page drops the share")
	# A sale with less owed than the share.
	await _set_up(5, 720, true)
	check("Sol keeps 30 for your debt" in _pays(), "With 30 owed Sol keeps 30")
	game.use_station(game.booth)
	check(game.booth_screen.values["Sol's share"].text == "30 credits", "and the sale says so")
	game.booth_screen.sell.pressed.emit()
	check(game.save.credits == 175 and game.save.paid == 750 and game.save.owed() == 0
		and game.booth_screen.values["Still owed"].text == "Paid", "That sale takes 30 and ends the debt")
	game.booth_screen.close.pressed.emit()
	check(not "Sol keeps" in _pays(), "and the travel page says no share")
	await _reopen()
	check(game.save.credits == 175 and game.save.owed() == 0 and game.save.share() == 30, "and it stays ended")
	await _set_up(5, 750, true)
	game.use_station(game.booth)
	game.booth_screen.sell.pressed.emit()
	check(game.save.credits == 205 and game.save.paid == 750 and game.booth_screen.values["Sol's share"].text == "0 credits",
		"With the debt paid Sol takes nothing")
	game.booth_screen.close.pressed.emit()

func _write(text: String) -> void:
	var file := FileAccess.open(sol, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _bad_saves() -> void:
	for text: String in ["not a save", '{"version":99}', '{"version":3,"credits":-5}']:
		_write(text)
		await _reopen()
		check(game.map == STREET and "protected" in game.hud.message, "An unreadable save is reported: " + text)
		_melt_to_rack(20)
		check(not await _finish() and line.contract != null and FileAccess.get_file_as_string(sol) == text,
			"and never overwritten")
	var old := '{"version":1,"credits":200,"contract":{"iron":20,"melted":20,"minimum":20,"price":10,"sold":true}}'
	_write(old)
	await _reopen()
	check(game.map == STREET and not FileAccess.file_exists(sol) and FileAccess.get_file_as_string(sol + ".old") == old
		and "set aside" in game.hud.message,
		"An older save is set aside")

func _clean() -> void:
	if FileAccess.file_exists(sol + ".old"):
		DirAccess.remove_absolute(sol + ".old")

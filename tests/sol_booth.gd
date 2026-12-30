extends "res://tests/play_fixture.gd"

# The booth: FINISH keeps every ingot, the booth pays each ingot and component once less Sol's share of
# the debt, one, a row or everything, the bill takes extra payments, the next job waits while the truck is
# too full, and the Sol save holds it all through a restart. Only the test's own files are used.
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
	await _components()
	await _one_by_one()
	await _second_clicks()
	await _long_list()
	await _ways_out()
	await _bad_saves()
	check(FileAccess.get_file_as_bytes(slot) == layout_bytes, "The map layout file is unchanged")
	_clean()
	finish()

# A fresh start of the game, as after closing it.
func _reopen() -> void:
	paused = false
	await restore(true)
	current_scene = game
	await to_yard()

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
var _report := "" # What FINISH said, before the drive.

func _finish() -> bool:
	iron_job(20)
	var button := game.get_node("Crawler/ContractButton") as ContractButton
	game.use_station(button)
	check(game.contract_screen.visible, "FINISH asks first")
	var old := game.get_instance_id()
	game.contract_screen.confirm.pressed.emit()
	game.contract_screen.confirm.pressed.emit()
	_report = game.hud.message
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
	check(game.map == YARD and game.save.iron == 20 and game.save.last.melted == 20 and game.save.credits == 0,
		"Twenty ingots are kept, none paid yet")
	check(_stored().get("iron") == 20.0 and _stored().get("money", {}).get("credits") == 0.0
		and not FileAccess.file_exists(sol + ".tmp"), "FINISH saved them, in one piece")
	check("20 iron melted" in _report and "Sell first at the Sol booth" in game.hud.message and game.save.iron == 20,
		"FINISH says how it went and arriving points at the booth, selling nothing: %s / %s" % [_report, game.hud.message])
	await _reopen()
	check(game.map == YARD and line.contract == null and game.save.iron == 20 and line.racked_iron == 20,
		"Closed before selling, the game opens in the yard with the iron on the rack")

func _aim_at(station: Node3D, front: float) -> void:
	player.global_position = station.to_global(Vector3(0, 0.02, front))
	await physics_frame
	await physics_frame
	look(station.global_position + Vector3.UP * 1.4)

func _page() -> SellPage:
	return game.booth_screen.sell_page

func _row(kind := SolSave.IRON) -> Dictionary:
	return _page().rows[kind]

func _everything() -> void:
	_page().everything.pressed.emit()
	_page().confirm.pressed.emit()

func _sale() -> void:
	var said := travel_says()
	check(not travel_open("One house") and "Room for 34 more ingots, this job needs 45. Sell first." in said,
		"The job is dark and says why: %s" % [said])
	check("Pays at least 450 credits   /   Sol keeps 113 for your debt" in said,
		"The travel page shows the full payment and Sol's share")
	await _aim_at(game.booth, 2.6)
	check(tool.target == game.booth and game.booth.prompt() == "[ E ]   Sell from the truck", "The booth is aimed at")
	var screen: BoothScreen = game.booth_screen
	press_e()
	var list := _page()
	check(screen.visible and paused and list.rows.keys() == [SolSave.IRON] and _row().count.text == "x 20"
		and not _row().one.disabled and _row().all.text == "Sell all 20"
		and list.last_job.text == "Last job: 20 iron melted, 0 above the minimum", "The screen lists the ingots")
	check(list.total.text == "Everything: 200 credits   /   Sol keeps 50   /   You get 150"
		and list.account.text == "Still owed: 750 credits   /   Your credits: 0",
		"with Sol's share, what is kept and what is owed: " + list.total.text)
	screen.see_bill.pressed.emit()
	var page := screen.bill_page
	check(page.is_visible_in_tree() and not screen.sell_page.visible and page.made_out.text.ends_with("Contractor")
		and page.rows["Mobile workshop"].text == "600" and page.rows["Ladder"].text == "50"
		and page.rows["Radio"].text == "40" and page.rows["Screwdriver"].text == "30" and page.rows["Wrench"].text == "30"
		and page.rows["Total"].text == "750" and page.rows["Paid so far"].text == "0"
		and page.rows["Still owed"].text == "750 credits", "The bill lists the five things, 750 in all")
	check(page.plus.disabled and page.minus.disabled and page.pay.disabled, "With no credits nothing can be paid")
	press_escape()
	check(not screen.visible and not paused, "Esc closes the bill too")
	press_e()
	check(screen.sell_page.visible and not page.visible, "The booth opens on selling again")
	screen.see_bill.pressed.emit()
	screen.back.pressed.emit()
	check(screen.sell_page.visible and not page.visible, "and the bill leads back to it")
	screen.close.pressed.emit()
	press_e()
	_key(KEY_E)
	check(not screen.visible and not paused and game.hud.visible and game.save.iron == 20, "E closes it")
	press_e()
	press_escape()
	check(not screen.visible and not paused, "Esc closes it")

	press_e()
	list.everything.pressed.emit()
	check(list.question.visible and list.question.text.begins_with("Sell 20 ingots and 0 components?")
		and "200 credits, Sol keeps 50, you get 150." in list.question.text and game.save.iron == 20,
		"Sell everything asks first, with the numbers: " + list.question.text)
	list.keep.pressed.emit()
	check(not list.question.visible and list.everything.visible and game.save.iron == 20, "and keeping them sells nothing")
	_everything()
	list.confirm.pressed.emit()
	check(game.save.credits == 150 and game.save.paid == 50 and game.save.iron == 0 and game.save.sell_all().is_empty()
		and game.save.credits == 150 and game.save.paid == 50, "Twenty ingots are sold once: 150 kept, 50 to Sol")
	_adds_up(200)
	check(not "Contract met" in game.hud.message, "A sale with no contract running announces none: " + game.hud.message)
	check(list.status.text == "Sold 20 x iron ingot for 200 credits. Sol kept 50."
		and list.account.text == "Still owed: 700 credits   /   Your credits: 150",
		"The screen shows what was taken and what is left: " + list.status.text)
	check(_row().all.disabled and _row().one.disabled and _row().all.text == "Sold" and list.everything.disabled
		and list.total.text == "Nothing to sell   /   Go to the wheel" and line.racked_iron == 0 and state.refined.metal == 0,
		"The row is spent and the rack is empty")
	check(_stored().get("money") == {"credits": 150.0, "paid": 50.0, "iron_sold": 20.0, "earned": 200.0}
		and _stored().get("iron") == 0.0, "One write holds the credits, the debt and the sold iron")
	screen.close.pressed.emit()
	check(travel_open("One house"), "The job lights")

	await _reopen()
	check(game.map == YARD and game.save.credits == 150 and game.save.owed() == 700 and game.save.iron == 0
		and travel_open("One house"), "Closed after selling, the credits and the debt are still there")
	game.use_station(game.booth)
	check(_page().rows.is_empty() and _page().total.text == "Nothing to sell   /   Go to the wheel" and _page().everything.disabled
		and game.booth.prompt() == "[ E ]   Open", "Nothing left to sell")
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
		"The next contract starts with what was not sold, here nothing")
	var before := FileAccess.get_file_as_bytes(sol)
	_melt_to_rack(5)
	await _reopen()
	check(game.map == YARD and game.save.credits == 150 and game.save.iron == 0
		and FileAccess.get_file_as_bytes(sol) == before, "Quitting during a contract loses only its own iron")
	check(await _job_start(), "Start it again")
	_melt_to_rack(20)
	line.take_iron(true)
	_cast(0.1)
	check(line.melting and line.held_iron == 1 and line.racked_iron == 19 and line.iron_to_sell() == 21,
		"Rack, hands and the melt in progress count once each")
	check(await _finish() and game.save.iron == 21 and game.save.last.melted == 21, "All 21 leave the contract")
	game.use_station(game.booth)
	check(_page().last_job.text == "Last job: 21 iron melted, 1 above the minimum", "One above the minimum")
	_everything()
	check(game.save.credits == 307 and game.save.paid == 103, "They fetch 210: Sol's quarter is rounded up on 410 in all")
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
	check(await _finish() and game.save.iron == 20, "FINISH works once it can save")
	before = FileAccess.get_file_as_bytes(sol)
	DirAccess.make_dir_absolute(sol + ".tmp")
	game.use_station(game.booth)
	_row().one.pressed.emit()
	_row().all.pressed.emit()
	_everything()
	check(game.save.credits == 307 and game.save.paid == 103 and game.save.iron == 20
		and "Could not save" in _page().status.text and not _row().all.disabled and line.racked_iron == 20
		and FileAccess.get_file_as_bytes(sol) == before, "A failed sale changes nothing and says so")
	DirAccess.remove_absolute(sol + ".tmp")
	_row().all.pressed.emit()
	_row().all.pressed.emit()
	check(game.save.credits == 457 and game.save.paid == 153 and game.save.iron == 0,
		"and sells once it can, once")
	_adds_up(610)
	game.booth_screen.close.pressed.emit()
	check(travel_open("One house"), "with the job open again")

# The credits kept and the debt paid off are together what all the iron was worth.
func _adds_up(worth: int) -> void:
	var stored: Dictionary = _stored().get("money", {})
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

# A save with this much paid off and these ingots waiting.
func _set_up(credits: int, paid: int, iron := 0) -> void:
	_write(JSON.stringify({"version": 4, "money": {"credits": credits, "paid": paid}, "iron": iron,
		"jobs": {"One house": 1}}))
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
	await _set_up(5, 720, 20)
	check("Sol keeps 30 for your debt" in _pays(), "With 30 owed Sol keeps 30")
	game.use_station(game.booth)
	check("Sol keeps 30 /" in _page().total.text.replace("   /", " /"), "and the sale says so: " + _page().total.text)
	_everything()
	check(game.save.credits == 175 and game.save.paid == 750 and game.save.owed() == 0
		and _page().account.text.begins_with("Debt paid"), "That sale takes 30 and ends the debt")
	game.booth_screen.close.pressed.emit()
	check(not "Sol keeps" in _pays(), "and the travel page says no share")
	await _reopen()
	check(game.save.credits == 175 and game.save.owed() == 0, "and it stays ended")
	await _set_up(5, 750, 20)
	game.use_station(game.booth)
	_everything()
	check(game.save.credits == 205 and game.save.paid == 750 and "Sol kept 0." in _page().status.text,
		"With the debt paid Sol takes nothing")
	game.booth_screen.close.pressed.emit()

# Every body on the parts rack, by kind.
func _on_rack() -> Dictionary:
	var found := {}
	for child: Node in game.town.component_rack.get_children():
		if child is ScrapComponent and not child.is_queued_for_deletion():
			var kind: String = child.data.get("module", child.data.get("vehicle_part", ""))
			found[kind] = found.get(kind, 0) + 1
	return found

# The list and the rack hold the same.
func _listed_as_racked() -> bool:
	var goods: Dictionary = game.save.stock()
	var ingots: int = goods.get(SolSave.IRON, 0)
	goods.erase(SolSave.IRON)
	return goods == _on_rack() and line.racked_iron == ingots and line.racked_parts.size() == game.save.components.size()

func _kept(kinds: Dictionary, iron: int) -> void:
	var entries := []
	for kind: String in kinds:
		for i in kinds[kind]:
			entries.append({"kind": kind, "place": []})
	_write(JSON.stringify({"version": 4, "iron": iron, "components": entries, "jobs": {"One house": 1}}))
	await _reopen()

# One, a row and everything, each part paid once.
func _components() -> void:
	await _kept({"motherboard": 6, "motor": 2, "battery_pack": 1}, 3)
	game.use_station(game.booth)
	var list := _page()
	check(list.rows.keys() == ["iron", "motherboard", "motor", "battery_pack"] and _listed_as_racked()
		and list.total.text == "Everything: 134 credits   /   Sol keeps 34   /   You get 100",
		"One row for each kind, as on the rack: " + list.total.text)
	_row("motherboard").one.pressed.emit()
	check(game.save.count_of("motherboard") == 5 and _listed_as_racked() and game.save.credits == 7
		and game.save.paid == 3 and list.status.text == "Sold 1 x motherboard for 10 credits. Sol kept 3."
		and _row("motherboard").count.text == "x 5", "Sell 1 takes one off the rack and pays it")
	_row("motherboard").all.pressed.emit()
	_row("motherboard").all.pressed.emit()
	check(game.save.count_of("motherboard") == 0 and game.save.credits == 45 and game.save.paid == 15
		and list.rows.size() == 4 and _row("motherboard").all.disabled and _listed_as_racked()
		and game.save.count_of("motor") == 2,
		"The row goes once, stays in its place and a second click sells nothing else")
	list.everything.pressed.emit()
	check(list.question.text.begins_with("Sell 3 ingots and 3 components?"), "Everything is counted: " + list.question.text)
	list.confirm.pressed.emit()
	list.confirm.pressed.emit()
	check(game.save.stock().is_empty() and game.save.credits == 100 and game.save.paid == 34 and _listed_as_racked()
		and game.town.parts.is_empty(), "Everything goes once: 134 in all, 34 of it to Sol")
	game.booth_screen.close.pressed.emit()
	await _reopen()
	check(_listed_as_racked() and line.racked_parts.is_empty() and game.save.credits == 100, "and it stays sold")
	await _kept({"motherboard": 3, "motor": 2}, 2)
	game.use_station(game.booth)
	_row("motor").one.pressed.emit()
	await _reopen()
	check(_listed_as_racked() and game.save.count_of("motor") == 1 and line.racked_parts.size() == 4,
		"After a restart the rack and the save agree")

# Ten sold one by one cost what ten in a row do.
func _one_by_one() -> void:
	var ends := []
	for one_at_a_time: bool in [true, false]:
		await _kept({"heating_element": 10}, 0)
		game.use_station(game.booth)
		if one_at_a_time:
			for i in 10:
				_row("heating_element").one.pressed.emit()
		else:
			_row("heating_element").all.pressed.emit()
		ends.append([game.save.credits, game.save.paid, game.save.owed()])
		game.booth_screen.close.pressed.emit()
	check(ends[0] == ends[1] and ends[0] == [37, 13, 737], "Ten one by one and ten in a row leave the same: %s" % [ends])

# A real click, through the window, on whatever is at that place.
func _click(at: Vector2, double_click := false) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.double_click = double_click and down
		click.position = at
		click.global_position = at
		root.push_input(click, true)
	for i in 3:
		await process_frame

# Places all over a button, its edges and corners too.
func _all_over(button: Control) -> Array:
	var rect := button.get_global_rect().grow(-1.0)
	var places := []
	for x: float in [0.0, 0.1, 0.25, 0.4, 0.5, 0.6, 0.75, 0.9, 1.0]:
		for y: float in [0.0, 0.5, 1.0]:
			places.append(rect.position + rect.size * Vector2(x, y))
	return places

# The same goods again, as at a fresh visit.
func _again(kinds: Dictionary) -> void:
	var entries: Array[Dictionary] = []
	for kind: String in kinds:
		for i in kinds[kind]:
			entries.append({"kind": kind, "place": []})
	game.save.components = entries
	game.save.iron = 3
	game.save.last_sale = {}
	_page().open(game.save)
	for i in 3:
		await process_frame

# The second click of a double click lands where the first did, wherever on the button that was.
func _second_clicks() -> void:
	root.size = Vector2i(1600, 900)
	var goods := {"motherboard": 3, "motor": 3, "pump": 3}
	await _kept(goods, 3)
	game.use_station(game.booth)
	var list := _page()
	var wrong := []
	await _again(goods)
	for at: Vector2 in _all_over(list.everything):
		await _again(goods)
		var before: Dictionary = game.save.stock()
		await _click(at)
		var asked := list.confirm.visible
		await _click(at)
		if not asked or game.save.stock() != before:
			wrong.append(at)
	check(wrong.is_empty(), "No second click on Sell everything sells: %s" % [wrong])
	await _again(goods)
	await _click(list.everything.get_global_rect().get_center())
	await _click(list.confirm.get_global_rect().get_center())
	check(game.save.stock().is_empty(), "A click on the yes beside it does")
	for button: String in ["one", "all"]:
		wrong = []
		for kind: String in [SolSave.IRON, "motherboard", "motor"]:
			await _again(goods)
			for at: Vector2 in _all_over(list.rows[kind][button]):
				await _again(goods)
				var others: Dictionary = game.save.stock()
				others.erase(kind)
				var had: int = game.save.count_of(kind)
				await _click(at)
				var sold: bool = game.save.count_of(kind) < had
				var after_one: int = game.save.count_of(kind)
				await _click(at, true)
				var left: Dictionary = game.save.stock()
				left.erase(kind)
				if not sold or left != others or game.save.count_of(kind) != after_one:
					wrong.append([kind, at])
		check(wrong.is_empty(), "A double click on 'Sell %s' sells only once: %s" % [button, wrong])
	await _again(goods)
	var one: Vector2 = list.rows.motherboard.one.get_global_rect().get_center()
	await _click(one)
	await _click(one)
	check(game.save.count_of("motherboard") == 1, "Two quick separate clicks sell two motherboards")
	game.booth_screen.close.pressed.emit()

# Every kind there is, ingots and a few more to come: the ways out stay on the screen, the rest scrolls.
func _long_list() -> void:
	var prices: Dictionary = SolSave.PRICES.components
	var real := prices.duplicate()
	for i in 6:
		prices["later_%d" % i] = 5
	var goods := {}
	for kind: String in prices:
		goods[kind] = 1
	await _kept({}, 3)
	for window: Vector2i in [Vector2i(1600, 900), Vector2i(1280, 720)]:
		root.size = window
		game.use_station(game.booth)
		await _again(goods)
		var screen: BoothScreen = game.booth_screen
		var list := _page()
		var view := Rect2(Vector2.ZERO, root.get_visible_rect().size)
		var out := [screen.close, screen.see_bill, screen.see_tools, list.everything].filter(
				func(button: Button) -> bool: return not view.encloses(button.get_global_rect()))
		check(list.rows.size() == prices.size() + 1 and out.is_empty()
			and list.columns.size.y > list.scroll.size.y, "With %d rows at %d x %d all the buttons are on the screen" % [
				list.rows.size(), window.x, window.y])
		list.scroll.scroll_vertical = 100000
		for i in 3:
			await process_frame
		var last: Button = list.rows.values().back().one
		check(list.scroll.get_global_rect().encloses(last.get_global_rect()), "and the last row can be scrolled to")
		screen.close.pressed.emit()
	for kind: String in prices.keys():
		if not real.has(kind):
			prices.erase(kind)
	root.size = Vector2i(1600, 900)

# A booth with much to lose: credits, a debt, ingots, parts and an amount already chosen on the bill.
func _rich(page: Button) -> void:
	game.save.credits = 2000
	game.save.paid = 0
	game.save.upgrades.clear()
	game.save.last_sale = {}
	await _again({"motherboard": 2, "motor": 2, "pump": 2, "drum": 2})
	game.booth_screen.open(game.save)
	game.booth_screen.bill_page.amount = 0
	game.booth_screen.see_bill.pressed.emit()
	for i in 3:
		await process_frame
	game.booth_screen.bill_page.plus.button_down.emit()
	game.booth_screen.bill_page.plus.button_up.emit()
	(page if page else game.booth_screen.back).pressed.emit()
	for i in 3:
		await process_frame

# A double click on a way to another page, or out, buys, pays and sells nothing on the page it opens.
func _ways_out() -> void:
	root.size = Vector2i(1600, 900)
	await _kept({}, 3)
	game.use_station(game.booth)
	var screen: BoothScreen = game.booth_screen
	var wrong := []
	for from: Button in [null, screen.see_bill, screen.see_tools]:
		await _rich(from)
		var ways := [screen.back, screen.see_bill, screen.see_tools].filter(
			func(button: Button) -> bool: return button.is_visible_in_tree())
		var page_height := 0.0
		for page: Control in [screen.sell_page, screen.bill_page, screen.tools_page]:
			page_height = maxf(page_height, page.get_combined_minimum_size().y)
		check(page_height <= BoothScreen.PAGE_HEIGHT, "No page is taller than the room for it: %d" % page_height)
		for way: Button in ways:
			await _rich(from)
			for at: Vector2 in _all_over(way):
				await _rich(from)
				var before := [game.save.credits, game.save.paid, game.save.upgrades.duplicate(), game.save.stock()]
				await _click(at)
				await _click(at)
				if before != [game.save.credits, game.save.paid, game.save.upgrades.duplicate(), game.save.stock()]:
					wrong.append([way.text, at])
	check(wrong.is_empty(), "No second click on a button under the pages buys, pays or sells: %s" % [wrong.slice(0, 4)])
	screen.close.pressed.emit()

func _write(text: String) -> void:
	var file := FileAccess.open(sol, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _bad_saves() -> void:
	for text: String in ["not a save", '{"version":99}', '{"version":4,"iron":-5}']:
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

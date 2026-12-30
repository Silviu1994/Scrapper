extends "res://tests/play_fixture.gd"

# The whole round, as a new player plays it: sign, do the demo job in the bay and hand it in at the kiosk,
# sell, take the street's job and drive there, do it at the numbers it asks, take the wheel to the depot, hand
# it in, sell some, buy a tool, take the next job and drive to it with that tool and what was not sold on the
# racks. Once straight through, and once closed and reopened between the steps.
# Only the test's own files are used.
const STREET := preload("res://data/maps/street.tres")
const ElectricScrewdriver := preload("res://scripts/player/electric_screwdriver.gd")
const TOOL := "electric_screwdriver"
const KEPT := 2 # Motherboards not sold.

var sol := folder + "/sol.json"

func _initialize() -> void:
	# Each move builds its own scene. Give it the same isolated files.
	node_added.connect(func(node: Node):
		if node.scene_file_path == PLOT.resource_path:
			node.interactive = false
			node.new_game = true
			node.plot_path = slot
			node.save_path = sol)
	super()

func run() -> void:
	spare_tools = []
	var layout := PlotLayout.new()
	layout.build_street()
	check(layout.save(slot).is_empty(), "Save an isolated street")
	for reopening: bool in [false, true]:
		DirAccess.remove_absolute(sol)
		PlayerName.forget()
		await _round(reopening)
	finish()

func _round(reopening: bool) -> void:
	var how := "closed and reopened between" if reopening else "straight through"
	await _open()
	check(game.sheet.visible and paused and line.contract != null, "%s: a new game opens on the sheet" % how)
	game.sheet.field.text = "Ana"
	game.sheet.button.pressed.emit()
	check(not game.sheet.visible and not paused and game.save.player_name() == "Ana", "Signing is kept at once")
	if reopening:
		await _open()
		check(not game.sheet.visible and game.map.market and line.contract == game.CONTRACTS.start,
				"Signed and closed, the game opens in the bay, with no second sheet")
	await _start()
	var job := line.job.duplicate(true)
	check(job.components == job.found and job.components > 0, "The first job asks for all that stands there")
	_do_the_job()
	var asked := "%d / %d components on the rack.\n%d / %d iron melted." % [job.components, job.components,
			job.minimum_iron, job.minimum_iron]
	var question := leaving_says()
	check(question.begins_with(asked), "Leaving counts the same numbers: " + question)
	check(await drive_back(), "The seat drives to the depot")
	check(game.map.market and game.sitting.seat != null and line.contract == null,
			"The truck is in the depot, the player at the wheel")
	check(game.save.iron == job.minimum_iron and game.save.components.size() == job.components
			and line.racked_parts.size() == job.components and line.racked_iron == job.minimum_iron,
			"with everything kept and on the racks")
	check(game.save.waiting_job() == "One house" and game.save.jobs.is_empty() and game.save.credits == 0,
			"The job waits, not yet counted and nothing paid")
	if reopening:
		await _open()
		check(game.map.market and game.save.waiting_job() == "One house" and line.racked_parts.size() == job.components,
				"Closed before handing it in, the job still waits in the depot")
	game.use_station(game.kiosk)
	var screen: KioskScreen = game.kiosk_screen
	screen.job_page.hand_in.pressed.emit()
	check(game.save.waiting_job() == "" and game.save.jobs == {"One house": 1} and game.save.credits == 0,
			"Handing in counts it and pays nothing by itself")
	var sell: SellPage = screen.sell_page
	screen.ways[sell].pressed.emit()
	var kind: String = game.save.components[0].kind
	var had: int = game.save.count_of(kind)
	sell.rows[kind].one.pressed.emit()
	check(game.save.count_of(kind) == had - 1 and line.racked_parts.size() == job.components - 1,
			"One component is sold at the kiosk, and leaves the rack")
	# The next job wants the room: all go but two motherboards.
	for other: String in game.save.stock().keys():
		if other not in [SolSave.IRON, "motherboard"]:
			sell.rows[other].all.pressed.emit()
	while game.save.count_of("motherboard") > KEPT:
		sell.rows["motherboard"].one.pressed.emit()
	sell.rows[SolSave.IRON].all.pressed.emit()
	var credits: int = game.save.credits
	check(game.save.iron == 0 and game.save.components.size() == KEPT and credits > GameState.UPGRADES[TOOL].price
			and line.racked_parts.size() == KEPT and line.racked_iron == 0,
			"The iron and the rest are sold, and leave the racks: %d credits" % credits)
	screen.ways[screen.tools_page].pressed.emit()
	screen.tools_page.buttons[TOOL].pressed.emit()
	check(game.save.upgrades == [TOOL] and game.save.credits == credits - GameState.UPGRADES[TOOL].price,
			"and a tool is bought")
	var owed: int = game.save.owed()
	screen.ways[screen.bill_page].pressed.emit()
	screen.bill_page.plus.pressed.emit()
	screen.bill_page.plus.button_up.emit()
	screen.bill_page.pay.pressed.emit()
	check(game.save.owed() == owed - BillPage.STEP, "and some of the debt is paid off")
	credits = game.save.credits
	screen.close.pressed.emit()
	if reopening:
		await _open()
		check(game.map.market and game.save.credits == credits and game.save.upgrades == [TOOL]
				and game.save.jobs == {"One house": 1} and line.racked_parts.size() == KEPT,
				"Reopened in the depot, nothing is lost")
	var kept := _on_rack()
	# The card's numbers for the next job, then the job's own.
	game.use_station(game.kiosk)
	var jobs: JobPage = game.kiosk_screen.job_page
	var said := jobs.said_lines()
	var next: Dictionary = game._job_at(game.CONTRACTS.opening)
	check(next.components == next.found and "Bring all components and %d iron" % next.minimum_iron in said
			and not jobs.take["One house"].disabled, "With room made, the next job is open: %s" % [next.refusal])
	jobs.take["One house"].pressed.emit()
	game.kiosk_screen.close.pressed.emit()
	check(game.save.taken_job() == "One house" and travel_open("One house"), "Taken, it lights at the wheel")
	if reopening:
		await _open()
		check(game.map.market and game.save.taken_job() == "One house" and travel_open("One house"),
				"Closed with the job taken, the wheel still lists it")
	check(await drive("One house"), "The seat drives back to the street")
	await adopt()
	_at_the_next_job(kept, next, "Back on the street")
	if reopening:
		await _open()
		check(game.map.market and game.save.upgrades == [TOOL] and game.save.taken_job() == "One house",
				"Closed during a job, the game opens in the depot with the job still taken")
		check(await drive("One house"), "and the job is driven to again")
		await adopt()
		_at_the_next_job(kept, next, "Taken again")

func _at_the_next_job(kept: Array, next: Dictionary, when: String) -> void:
	check(game.map == STREET and line.contract != null and TOOL in state.purchased
			and tool.screwdriver.get_script() == ElectricScrewdriver, "%s: the bought screwdriver is in the tool's place" % when)
	check(_on_rack() == kept and line.racked_iron == 0, "%s: what was not sold is on the rack" % when)
	check(line.job.components == next.components and line.job.minimum_iron == next.minimum_iron
			and line.job.kinds == next.kinds, "%s: the job's numbers are the card's" % when)
	check(rack_components(line.job.parts) and line.still_missing().components == 0, "%s: all asked fits" % when)

# The demo job at its numbers, everything it gave sold, then the first drive.
func _start() -> void:
	_do_the_job()
	game.use_station(game.kiosk)
	game.kiosk_screen.job_page.hand_in.pressed.emit()
	game.kiosk_screen.sell_all_requested.emit()
	game.kiosk_screen.job_page.take["One house"].pressed.emit()
	game.kiosk_screen.close.pressed.emit()
	check(line.contract == null and not game.save.has_stock() and line.racked_parts.is_empty(),
			"The demo job is finished and what it gave is sold")
	check(await drive("One house"), "The seat drives to the first house")
	await _adopt()
	check(game.map == STREET and line.contract != null and line.racked_parts.is_empty(), "Its job begins")

# Every asked component on the rack and every asked ingot melted and racked.
func _do_the_job() -> void:
	check(rack_components(line.job.parts), "Every asked component goes on the rack")
	for i in line.job.minimum_iron:
		line.scrap += ScrapLine.SCRAP_PER_INGOT
		line.press_furnace()
		line.advance(60.0)
		line.take_iron(false)
		line.put_iron(true)

# What is kept on the rack, by kind and place.
func _on_rack() -> Array:
	var found := line.racked_parts.keys().filter(func(id: String) -> bool:
		return line.catalog[id].get("kept", false)).map(func(id: String) -> String:
			return "%s %s" % [line.catalog[id].title, line.racked_parts[id].slice(0, 3)])
	found.sort()
	return found

func _open() -> void:
	paused = false
	await restore(true)
	current_scene = game

extends Node3D

const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const Asphalt := preload("res://scripts/sites/asphalt.gd")
const Driveway := preload("res://scripts/sites/driveway.gd")
const FrontYard := preload("res://scripts/sites/front_yard.gd")
const Grass := preload("res://scripts/sites/grass.gd")
const RoomFloor := preload("res://scripts/sites/room_floor.gd")
const WallPipes := preload("res://scripts/salvage/wall_pipes.gd")
const Fence := preload("res://scripts/sites/fence.gd")
const PlotEditor := preload("res://scripts/ui/plot_editor.gd")
const FrameTool := preload("res://scripts/player/frame_tool.gd")
const CONTRACTS := preload("res://data/contracts.tres")
const DEPOT := preload("res://data/maps/depot.tres")
const KeptStock := preload("res://scripts/factory/kept_stock.gd")
const Travel := preload("res://scripts/factory/travel.gd")
const MobileFactory := preload("res://scripts/factory/mobile_factory.gd")
const MechanicManual := preload("res://scripts/ui/mechanic_manual.gd")
const Settings := preload("res://scripts/systems/settings.gd")
const FrameCounter := preload("res://scripts/ui/frame_counter.gd")
const LoadingScreen := preload("res://scripts/ui/loading_screen.gd")
const TESTING_STAGE_PATH := "res://tests/testing_stage.gd"
const SCREEN_DELAY := 0.6 # From arriving at the wheel to the screen coming on.
const TEST_YARD_FINISHES := ["clean", "weathered"]
## The game itself. The previews in tools/ are scenes built on it.
const GAME := "res://scenes/plot.tscn"
## A preview opens this map, with no contract running. Empty opens the game's first contract.
@export var opens_on: MapPlan
## Made-up ingots a preview brings to the booth.
@export var preview_iron := 0
## Made-up credits it starts with, to try the booth's tools.
@export var preview_credits := 0
## A preview of a new game: it asks for the name, and keeps to files of its own.
@export var new_game := false
# The next map, contract (or null) and tools left on its rack. Read once on arrival.
static var _next: Array = []
static var _report := "" # What to say on arriving.
static var _by_road := false # The next scene is driven to, and comes out of the dark.
var map: MapPlan
var _leaving := false
var plot: PlotLayout
var editor: PlotEditor
var fitter: FrameTool
var contract_screen: ContractScreen
var booth_screen: BoothScreen
var manual: MechanicManual
var sheet: AgreementSheet
var badge: IdBadge
var booth: SolBooth
var save: SolSave
var sitting := Sitting.new()
var truck_screen := TruckScreen.new()
var shade := RoadShade.new()
var seat_pages := {} # Where Sol deals, the pages the truck's screen shares with the booth.
var _places_read := {} # A job to the parts of its place, read again each time the player sits down.
## Tools a preview or a test starts with, on top of the bought ones.
var spare_tools: Array[String] = []
var plot_path := ""
var save_path := ""
var test_yard_finish := ""
var _test_yard := false
var _job_announced := false

## Set while this place is built under the loading screen. Without one it is built in one go.
var loading: LoadingScreen
var _missed_focus := false
var frame_counter := FrameCounter.new()
@onready var player: FirstPersonController = $Player
@onready var sites: SiteManager = $SiteManager
@onready var hud: SalvageHUD = $HUD
@onready var state: GameState = $GameState
var sounds := GameAudio.new()
var radio: WorkshopRadio
var town := ScrapTown.new()
var pipes := WallPipes.new()
var interactive := true

func _ready() -> void:
	loading = LoadingScreen.current
	if loading:
		# Nothing moves and nobody acts until the place is whole.
		get_tree().paused = true
		await _built(0.12)
	# Before anything reads the sound choice, which is kept with the settings. The tests leave the window alone.
	if interactive and DisplayServer.get_name() != "headless":
		Settings.start(Settings.PATH)
		state.sound_enabled = GameState.sound_choice
	Settings.dress($World.environment, $Sun)
	add_child(sounds)
	sounds.playback_enabled = interactive and DisplayServer.get_name() != "headless"
	add_child(town)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for child in get_children():
		child.process_mode = Node.PROCESS_MODE_PAUSABLE
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	if interactive and scene_file_path == GAME:
		test_yard_finish = requested_test_yard(OS.get_cmdline_user_args())
	_test_yard = test_yard_finish in TEST_YARD_FINISHES
	var stage: Variant
	if _test_yard:
		plot_path = ""
		save_path = ""
		# Exported builds exclude the testing tools.
		if not ResourceLoader.exists(TESTING_STAGE_PATH):
			push_error("The test yard is available from the project checkout.")
			get_tree().quit(1)
			return
		var stage_script := load(TESTING_STAGE_PATH) as GDScript
		stage = stage_script.new()
		if interactive and DisplayServer.get_name() != "headless":
			get_window().title = "Colony Salvage / Test Yard / " + test_yard_finish.capitalize()
	# Fixtures only save when given an isolated path.
	elif interactive and DisplayServer.get_name() != "headless":
		get_window().title = "Colony Salvage"
		plot_path = PlotLayout.PATH
		save_path = SolSave.PATH if scene_file_path == GAME else SolSave.PREVIEW_PATH
		if new_game:
			plot_path = "user://new_game_plot.json"
			save_path = "user://new_game_sol.json"
			# Every launch starts over. The reloads after signing keep what was saved.
			if not PlayerName.signed():
				DirAccess.remove_absolute(plot_path)
				DirAccess.remove_absolute(save_path)
	# The one place that says where a scene opens and whether a contract runs there.
	var here: Array
	if _test_yard:
		here = [_test_yard_map(stage.ARRIVAL), CONTRACTS.opening]
	else:
		here = _next
		_next = []
	save = SolSave.new(save_path)
	PlayerName.use(save)
	if here.is_empty() and preview_iron:
		# Every launch of the preview starts over.
		save.credits = preview_credits
		var minimum: int = _job_at(CONTRACTS.opening).minimum_iron
		save.finish(CONTRACTS.opening.title, preview_iron, [], preview_iron, minimum)
	else:
		save.read()
	if here.is_empty():
		if opens_on:
			here = [opens_on, null]
		# Once a job is finished, the game opens in the depot's loading bay.
		elif scene_file_path == GAME and not save.jobs.is_empty():
			here = [DEPOT, null]
		else:
			here = [CONTRACTS.opening.map, CONTRACTS.opening]
	map = here[0]
	state.line.contract = here[1]
	$Crawler.transform = map.workshop_pose()
	var stage_errors := PackedStringArray()
	var clean := test_yard_finish == "clean"
	if _test_yard:
		stage_errors = stage.set_out_manual()
		plot = stage.layout
	else:
		plot = PlotLayout.new()
		if map.keeps_layout and not plot.read(plot_path):
			hud.notify(plot.read_error)
	state.line.catalog = plot.catalog()
	if clean:
		stage.clean_finish(state.line.catalog)
	if state.line.contract:
		state.line.start_job(KeptStock.asked_job(save, state.line.catalog, state.line.contract.iron_share))
		# A place that asks for nothing has nothing to announce.
		_job_announced = state.line.job_met()
	KeptStock.restore(state.line, save)
	# The previews of single things own every tool, so that everything comes apart there.
	if _test_yard or (scene_file_path != GAME and not preview_iron and not new_game):
		spare_tools = GameState.booth_tools()
	for id: String in save.upgrades + spare_tools:
		if id not in state.purchased:
			state.purchased.append(id)
	if here.size() > 2 and $Crawler.tool_wall:
		for slot: String in here[2]:
			if Connections.owned(slot, state):
				state.stored_tools.append(slot)
	sites.prepare(map)
	await _built(0.15)
	if map.keeps_layout:
		Asphalt.build(self, plot)
		await _built(0.16)
		Driveway.build(self, plot)
		await _built(0.17)
		FrontYard.build(self, plot)
		await _built(0.18)
		Grass.build(self, plot)
		await _built(0.21)
		Fence.build(self, plot)
		await _built(0.23)
		RoomFloor.build(self, plot)
	else:
		player.position = map.arrival
		player.rotation.y = deg_to_rad(map.arrival_yaw)
	await _built(0.25)
	if map.booth != Vector3.ZERO:
		booth = SolBooth.new()
		add_child(booth)
		booth.position = map.booth
		booth.rotation.y = deg_to_rad(map.booth_yaw)
		booth.setup(save)
	# The Recycler folds out of the side that faces the house, the smelter it feeds stands
	# inside against the same wall. Without the kit both are only seen.
	var scrapper := Scrapper.new()
	$Crawler.add_child(scrapper)
	scrapper.position = Vector3(-MobileFactory.WALL, 0.22, MobileFactory.MIDDLE_BAY)
	scrapper.rotation.y = PI
	scrapper.setup(state.line, map.kit)
	scrapper.held_up.connect(hud.notify)
	# The ramp closes the back. In the Sol yard it has no buttons and stays down.
	$Crawler.ramp.held_up.connect(hud.notify)
	$Crawler.name_place(Travel.name_of(map))
	# The cab's side doors stay locked where that cab stands outside the fence.
	for door: SideDoor in $Crawler.side_doors:
		door.held_up.connect(hud.notify)
		if map.backed_in():
			door.locked = "Locked in the %s" % map.title
	if map.kit:
		$Crawler.ramp.add_buttons($World)
	var smelter := Smelter.new()
	$Crawler.add_child(smelter)
	smelter.position = Vector3(-2.65, 0, MobileFactory.MIDDLE_BAY)
	smelter.rotation.y = PI / 2
	smelter.setup(state.line, map.kit)
	# The tank that feeds it stands beside it, towards the ramp.
	var tank := ScrapTank.new()
	$Crawler.add_child(tank)
	tank.position = smelter.position + smelter.basis.x * ScrapTank.BESIDE
	tank.rotation.y = smelter.rotation.y
	tank.setup(state.line, smelter.inlet - Vector3.RIGHT * ScrapTank.BESIDE, map.kit)
	# No job is ever worked in the depot, so it has no FINISH.
	if not _test_yard and not map.market:
		var finish := ContractButton.new()
		$Crawler.add_child(finish)
		# On the rear wall beside the ramp, on the Burner's side, away from the CAST button.
		finish.position = Vector3(-2.5, 0.2, -0.085)
		finish.setup(state.line)
		state.inventory_changed.connect(_announce_contract)
	await _built(0.26)
	player.tool.town = town
	player.tool.quick_removal = _test_yard
	player.tool.throwing.yard = map.boards()
	var meanwhile := Callable()
	if loading:
		# Most of the building is the parts of the place.
		meanwhile = func(share: float) -> void: await _built(lerpf(0.27, 0.9, share), false)
	await town.setup(state.line, $Crawler, player.tool, scrapper if map.kit else null, map.kit, meanwhile)
	if stage:
		stage.finish(self, clean)
	if town.ladder:
		town.ladder.plot = plot
	add_child(pipes)
	pipes.setup(plot, state.line)
	# Before the radio, which may come on already playing.
	sounds.setup(state, player.tool)
	radio = WorkshopRadio.new()
	radio.sounds = sounds
	town.add_radio(radio, map.kit)
	town.add_picture(map.kit)
	_apply_upgrades()
	player.tool.station_used.connect(use_station)
	player.tool.focus_changed.connect(hud.focus)
	player.tool.notice.connect(hud.notify)
	hud.resume_requested.connect(_resume)
	hud.quit_requested.connect(_quit)
	hud.sound_requested.connect(_choose_sound)
	hud.place = map
	hud.test_yard = _test_yard
	hud.initialize(player.tool, player)
	hud.settings.changed.connect(Settings.dress.bind($World.environment, $Sun))
	# Beside the HUD, which is hidden at the wheel.
	frame_counter.setup(hud.heavy)
	hud.get_parent().add_child(frame_counter)
	await _built(0.92)
	manual = MechanicManual.new()
	add_child(manual)
	manual.setup(hud.font, hud.heavy)
	manual.closed.connect(_close_screen)
	await _built(0.94)
	if map.keeps_layout:
		editor = PlotEditor.new()
		editor.hide()
		add_child(editor)
		editor.setup(plot, hud.font, hud.heavy, player.position)
		editor.cancel_requested.connect(_cancel_edit)
		editor.apply_requested.connect(_apply_layout)
	contract_screen = ContractScreen.new()
	add_child(contract_screen)
	contract_screen.setup(hud.font, hud.heavy)
	contract_screen.cancelled.connect(_close_screen)
	contract_screen.confirmed.connect(_end_contract)
	booth_screen = BoothScreen.new()
	add_child(booth_screen)
	booth_screen.setup(hud.font, hud.heavy)
	booth_screen.closed.connect(_close_screen)
	booth_screen.sell_requested.connect(_sell)
	booth_screen.sell_all_requested.connect(_sell_all)
	booth_screen.pay_requested.connect(_pay)
	booth_screen.buy_requested.connect(_buy)
	add_child(sitting)
	sitting.setup(player)
	add_child(truck_screen)
	truck_screen.setup(hud.font, hud.heavy)
	truck_screen.stand_requested.connect(_stand_up)
	truck_screen.travel_requested.connect(_drive)
	state.inventory_changed.connect(_show_travel)
	if map.market:
		_add_seat_pages()
	sheet = AgreementSheet.new()
	add_child(sheet)
	sheet.setup(hud.font, hud.heavy)
	sheet.signed.connect(_signed)
	badge = $Crawler.find_child("IdBadge", true, false)
	badge.show_name()
	# The name can only be changed between jobs, when nothing is lost by saving.
	if not state.line.contract:
		badge.make_renamable()
	if map.keeps_layout:
		fitter = FrameTool.new()
		fitter.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(fitter)
		fitter.setup(plot, plot_path, town, hud)
		fitter.ground_changed.connect(_rebuild_floors)
	town.notice.connect(hud.notify)
	town.cue.connect(sounds.cue)
	add_child(shade)
	if map.kit:
		sounds.attach_line(scrapper, smelter)
	if loading:
		await loading.finish()
		loading = null
	# Out of the dark of the drive, once the screen is gone.
	if _by_road:
		_by_road = false
		shade.lift()
	set_paused(false)
	if _test_yard:
		if stage_errors.is_empty():
			hud.notify("WASD  Move   /   E  Interact   /   Click LMB  Salvage   /   0  Auto tool", 10.0)
		else:
			hud.notify("Could not place " + ", ".join(stage_errors), 10.0)
		return
	_point_the_way()
	if booth and _must_sell():
		_report += ("   /   " if _report else "") + hud.way
	if save.read_error:
		_report = save.read_error
	if _report:
		hud.notify(_report, 8.0)
		_report = ""
	if map.market:
		_arrive_at_the_wheel()
	# Last, over everything: a game that nobody has signed for yet.
	if (new_game or interactive and scene_file_path == GAME) and not PlayerName.signed():
		_ask_name()
	# The window was left while loading: the menu, as when it is left in play.
	if _missed_focus and not _screen_open() and not sitting.seat:
		set_paused(true)

# Under the loading screen, lets a frame through so the truck drives on.
func _built(share: float, mark := true) -> void:
	if loading:
		await loading.step(share, mark)

static func requested_test_yard(arguments: PackedStringArray) -> String:
	for finish_name: String in TEST_YARD_FINISHES:
		if ("--test-yard=" + finish_name) in arguments:
			return finish_name
	return ""

func _test_yard_map(arrival: Vector3) -> MapPlan:
	var yard := PlotLayout.STREET.duplicate() as MapPlan
	yard.title = "Test Yard / " + test_yard_finish.capitalize()
	yard.keeps_layout = false
	yard.arrival = arrival
	yard.arrival_yaw = 180.0
	return yard

# What a job's place asks of the truck as it is now, and why it can't be taken.
func _job_at(terms: ContractTerms) -> Dictionary:
	if terms not in _places_read:
		var there := PlotLayout.new()
		if terms.map.keeps_layout and not there.read(plot_path):
			_report = there.read_error
		_places_read[terms] = there.catalog()
	var job := KeptStock.asked_job(save, _places_read[terms], terms.iron_share)
	return job.merged({"refusal": KeptStock.refusal(save, job, _places_read[terms])})

# The truck's screen deals here as Sol's booth does, with the same pages and the same calls.
func _add_seat_pages() -> void:
	seat_pages = {"sell": SellPage.new(), "buy": ToolsPage.new(), "bill": BillPage.new()}
	for id: String in seat_pages:
		var page: Control = seat_pages[id]
		page.narrow = true
		page.setup(hud.font, hud.heavy)
		truck_screen.add_page(id, id.to_upper(), page)
	seat_pages.sell.sell_requested.connect(_sell)
	seat_pages.sell.sell_all_requested.connect(_sell_all)
	seat_pages.buy.buy_requested.connect(_buy)
	seat_pages.bill.pay_requested.connect(_pay)

# The truck has just come: the player is already at the wheel, and the screen comes on a moment later.
func _arrive_at_the_wheel() -> void:
	sitting.sit($Crawler.find_child("Wheel", true, false) as WheelSeat, true)
	hud.hide()
	var wait := create_tween()
	wait.tween_interval(SCREEN_DELAY)
	wait.tween_callback(_show_screen)

func _show_screen() -> void:
	if not sitting.seat or truck_screen.visible:
		return
	_places_read.clear()
	truck_screen.open(Travel.market())
	_show_travel()
	if seat_pages:
		seat_pages.sell.open(save)
		seat_pages.buy.refresh(save)
		seat_pages.bill.refresh(save)
	if interactive:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _sit_down(seat: WheelSeat) -> void:
	if state.line.hands_full():
		hud.notify(hud.seat_prompt())
		return
	if player.tool.mechanic.on:
		player.tool.mechanic.toggle()
	player.tool.stop()
	sounds.cutter.stop()
	sounds.cue("open")
	# At the job the way to the wheel has been found. The booth's line stays, for its own place.
	if not booth:
		hud.way = ""
	sitting.sit(seat)
	hud.hide()
	_show_screen()

func _stand_up() -> void:
	if not sitting.seat or _leaving or shade.falling:
		return
	sitting.stand()
	truck_screen.hide()
	hud.show()
	set_paused(false)

# Again whenever an ingot comes out of the smelter while the player sits.
func _show_travel() -> void:
	if not sitting.seat:
		return
	var running := state.line.contract
	var count := func(terms: ContractTerms) -> Dictionary:
		return state.line.job if terms == running else _job_at(terms)
	truck_screen.travel.show_entries(Travel.entries(CONTRACTS.places, map, running, save, count),
			state.line.still_missing() if running else {})

# A short dark moment, then the truck is there.
func _drive(place: TravelPlace) -> void:
	if _test_yard or _leaving or shade.falling or not sitting.seat or state.line.contract:
		return
	if Travel.blocker(place, map, save, _job_at(place.contract) if place.contract else {}):
		return
	await shade.fall()
	_by_road = true
	_leave(place.destination(), place.contract)

func _rebuild_floors() -> void:
	var old := $RoomFloors
	remove_child(old)
	old.free()
	RoomFloor.build(self, plot)

func _edit_layout() -> void:
	player.tool.stop()
	sounds.cutter.stop()
	get_tree().paused = true
	hud.hide()
	plot.begin()
	editor.begin()
	editor.show()
	if interactive:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _cancel_edit() -> void:
	plot.cancel()
	editor.hide()
	hud.show()
	set_paused(false)

func _apply_layout() -> void:
	var error := plot.save(plot_path)
	if not error.is_empty():
		editor.show_error(error)
		return
	# All temporary salvage state belongs to this run, including carried parts.
	# Rebuild from the saved plan so no joints or claims survive a layout edit.
	# The screen goes up over the editor before the building holds the game still.
	if _cover():
		await LoadingScreen.current.show_now()
	get_tree().paused = false
	_next = [map, state.line.contract]
	if get_tree().reload_current_scene() != OK:
		LoadingScreen.take_down()
		_next = []
		get_tree().paused = true
		editor.show_error("Layout saved. Reopen the game to play it.")

func _announce_contract() -> void:
	# Said once, however often a component leaves the rack and comes back.
	if state.line.contract and not _job_announced and state.line.job_met():
		_job_announced = true
		hud.notify("Contract met   /   Finish it at the workshop", 5.0)

func _press_contract() -> void:
	if not state.line.job_met():
		hud.notify(JobRule.still_to_bring(state.line.still_missing()), 6.0)
		return
	_hold_for_screen()
	@warning_ignore("integer_division")
	var spare := state.line.scrap / ScrapLine.SCRAP_PER_INGOT
	contract_screen.ask(state.line.job, state.line.still_missing(), state.line.melted, spare,
			KeptStock.left_in_hand(state.line), not state.line.shredding.is_empty(), KeptStock.left_behind(state.line))

func _open_booth() -> void:
	_hold_for_screen()
	booth_screen.open(save)

func _ask_name() -> void:
	_hold_for_screen()
	sheet.open(PlayerName.current() if PlayerName.signed() else "")

func _signed(typed: String) -> void:
	var error := PlayerName.sign_as(typed)
	if error:
		sheet.show_error(error)
		return
	badge.show_name()
	_close_screen()

# Back from the menu: to the sheet, if it still waits for a name.
func _resume() -> void:
	if not sheet.waiting:
		set_paused(false)
		return
	hud.show_pause(false)
	hud.hide()
	sheet.show()
	sheet.write()

# A screen of its own pauses the game and frees the mouse.
func _hold_for_screen() -> void:
	player.tool.stop()
	sounds.cutter.stop()
	sounds.cue("open", false, true)
	get_tree().paused = true
	hud.hide()
	if interactive:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _screen_open() -> bool:
	return ((contract_screen and contract_screen.visible) or (booth_screen and booth_screen.visible)
			or (sheet and sheet.visible) or (manual and manual.visible))

func _close_screen() -> void:
	contract_screen.hide()
	booth_screen.hide()
	sheet.close()
	manual.search.release_focus()
	manual.hide()
	hud.visible = not sitting.seat
	set_paused(false)
	if sitting.seat and interactive:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

# At the booth, or on the screen at the seat where that deals.
func _trading() -> bool:
	return booth_screen.visible or truck_screen.visible and not seat_pages.is_empty()

func _sell(kind: String, count: int) -> void:
	if _trading():
		_sold(save.sell(kind, count))

func _sell_all() -> void:
	if _trading():
		_sold(save.sell_all())

# What was paid for leaves the racks at once.
func _sold(error: String) -> void:
	if not error and save.last_sale:
		KeptStock.sold(state.line, town, save)
		_booth_done("")
	else:
		_refresh_shop(error)

func _pay(amount: int) -> void:
	if _trading():
		_booth_done(save.pay(amount))

func _buy(id: String) -> void:
	if _trading():
		_booth_done(save.buy(id))

# After a sale, a payment or a purchase, or why it did not happen.
func _booth_done(error: String) -> void:
	if error.is_empty():
		sounds.cue("upgrade", false, true)
		_apply_upgrades()
		_point_the_way()
	_refresh_shop(error)

# The booth's screen and the seat's pages show the same save.
func _refresh_shop(error: String) -> void:
	booth_screen.refresh(save, error)
	for page: Control in seat_pages.values():
		page.refresh(save, error)

func _end_contract() -> void:
	if _test_yard or not contract_screen.visible or _leaving:
		return
	var line := state.line
	# The ingots still melting were paid for in scrap, so they count too.
	var melted := line.melted + line.melting_count
	var error := save.finish(line.contract.title, line.iron_to_sell(), KeptStock.components(line, save), melted,
			line.job.minimum_iron)
	if error:
		_close_screen()
		hud.notify(error + "   The contract is still open.", 8.0)
		return
	KeptStock.rack_held(state.line, town)
	var report := "Contract complete   /   %d iron melted, %d above" % [melted, melted - line.job.minimum_iron]
	_close_screen()
	_close_job()
	_point_the_way()
	hud.notify(report, 8.0)

# With no job running: at the booth, sell what there is to sell, and then take the wheel. The depot's truck
# deals from its own seat, so nothing there needs pointing out.
func _point_the_way() -> void:
	if state.line.contract or _test_yard or map.market:
		hud.way = ""
	elif booth and _must_sell():
		hud.way = "Sell first at the %s" % booth.title
	else:
		hud.way = "Contract finished   /   Go to the wheel"

# Iron is waiting to be sold, or what is kept stands in the way of a job.
func _must_sell() -> bool:
	return save.iron > 0 or CONTRACTS.places.any(func(place: TravelPlace) -> bool:
		return place.contract != null and _job_at(place.contract).refusal != "")

# The job is over where the truck stands: the tools are put away and the workshop's own things go
# back to it. The player leaves from the seat.
func _close_job() -> void:
	if fitter and fitter.active:
		fitter.set_active(false)
	if player.tool.mechanic.on:
		player.tool.mechanic.toggle()
	player.tool.stop()
	sounds.cutter.stop()
	if town.cart:
		town.cart.let_go()
	# It was counted with the rest. The rack takes it, or else a tray. It never stays in the hands.
	if state.line.held_iron and not state.line.put_iron(true) and not state.line.put_iron(false):
		state.line.held_iron = 0
	for gear: Gear in [town.ladder, town.worktable, town.radio, town.picture]:
		if gear:
			gear.fetch()
	for gear: StandingGear in [town.radio, town.picture]:
		gear.portable = false
	state.line.contract = null
	badge.make_renamable()
	player.tool._equip()
	state.inventory_changed.emit()

# Travel carries the rack contents to the next scene without writing them to disk.
func _leave(to: MapPlan, contract: ContractTerms) -> void:
	if _test_yard or _leaving:
		return
	_leaving = true
	_next = [to, contract, state.stored_tools.duplicate()]
	sounds.silence()
	_cover()
	# After the key or click that asked for it is done with this scene.
	_reload.call_deferred()

# Puts the loading screen up for a rebuild of a place. The tests and the previews without a window have none.
func _cover() -> bool:
	if interactive and LoadingScreen.shows:
		LoadingScreen.put_up(get_tree())
	return LoadingScreen.current != null

func _reload() -> void:
	if LoadingScreen.current:
		await LoadingScreen.current.show_now()
	if get_tree().reload_current_scene() != OK:
		_load_failed()

func _load_failed() -> void:
	LoadingScreen.take_down()
	_leaving = false
	_next = []
	_report = ""
	# Out of the dark and off the seat, so the message is seen.
	if _by_road:
		_by_road = false
		shade.lift()
	_stand_up()
	hud.show()
	set_paused(false)
	hud.notify("Could not load the map. Reopen the game.", 8.0)

# A bought tool takes the older model's place, in hand or on its hooks.
func _apply_upgrades() -> void:
	for id: String in save.upgrades:
		if id not in state.purchased:
			state.purchased.append(id)
	player.tool.apply_upgrades(state)
	$Crawler.show_tools(state.purchased, state.stored_tools)
	hud.queue_redraw()

func _press_fold(fold: Folding) -> void:
	var refused := fold.press()
	if refused:
		hud.notify(refused)
	else:
		sounds.cue("open")

func use_station(station: Station) -> void:
	if station is MobileFactory.ToolWall.Slot:
		player.tool.toggle_storage(station.tool)
		return
	if station is SolBooth:
		_open_booth()
		return
	if station is IdBadge:
		_ask_name()
		return
	if station is SideDoor:
		_press_fold(station)
		return
	if station is WheelSeat:
		_sit_down(station)
		return
	# A vehicle lift is no machine of the line, and the ramp is the way back in: both answer also with the job closed.
	if station is FoldButton and (station.fold is VehicleLift or station.fold == $Crawler.ramp):
		_press_fold(station.fold)
		return
	# With no contract running the machines stand idle. The radio always plays.
	if not state.line.contract and station != radio:
		return
	if ScrapLine.WASTE_STATIONS.has(station.title):
		town.use_machine(station.title)
		return
	if station is WorkshopRack and not station.iron:
		if state.line.held:
			station.store(town, player.tool._camera_hit(player.tool.reach))
		return
	if station is FurnaceButton:
		town.press_furnace((station as FurnaceButton).slot)
		return
	if station is FoldButton:
		_press_fold(station.fold)
		return
	if station is ContractButton:
		_press_contract()
		return
	if station == town.iron_rack or state.line.held_iron:
		town.use_machine(station.title)
		return
	if station == radio:
		if not state.line.hands_full():
			radio.toggle()
		return
	if station.title in ["Recycler", "Smelter"]:
		town.use_machine(station.title, (station as SmelterTray).slot if station is SmelterTray else -1)

func _input(event: InputEvent) -> void:
	if _leaving or shade.falling or LoadingScreen.current:
		return
	if editor and editor.visible:
		if event.is_action_pressed("ui_cancel"):
			_cancel_edit()
			get_viewport().set_input_as_handled()
		return
	if hud.settings.visible:
		if event.is_action_pressed("ui_cancel"):
			hud.close_settings()
			get_viewport().set_input_as_handled()
		return
	# While the sheet waits, keys only type. Esc opens the menu and closes it, and never signs.
	# Once signed, Esc leaves the name as it was.
	if sheet and sheet.waiting:
		if event.is_action_pressed("ui_cancel"):
			if PlayerName.signed():
				_close_screen()
			elif sheet.visible:
				sheet.hide()
				hud.show()
				set_paused(true)
			else:
				_resume()
			get_viewport().set_input_as_handled()
		return
	if _screen_open():
		# E also closes the booth, as it opened it.
		if (event.is_action_pressed("ui_cancel") or (booth_screen.visible and _pressed_e(event))
				or (manual.visible and _pressed_m(event) and not manual.is_search_editing())):
			_close_screen()
			get_viewport().set_input_as_handled()
		return
	if sitting.seat:
		if event.is_action_pressed("ui_cancel") or _pressed_e(event) or _pressed_walk(event):
			_stand_up()
			get_viewport().set_input_as_handled()
		return
	if not get_tree().paused and _pressed_m(event):
		var aimed := player.tool.target as ScrapComponent
		_hold_for_screen()
		manual.open(aimed)
		get_viewport().set_input_as_handled()
		return
	if map.keeps_layout and state.line.contract and not get_tree().paused:
		if event.is_action_pressed("edit_plot"):
			if fitter.active:
				fitter.set_active(false)
			_edit_layout()
			get_viewport().set_input_as_handled()
			return
		if fitter.handle(event):
			get_viewport().set_input_as_handled()
			return
	if radio and player.tool.target == radio and not state.line.hands_full() and not get_tree().paused:
		if radio.handle(event):
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel"):
		set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()

func _pressed_e(event: InputEvent) -> bool:
	return event is InputEventKey and event.physical_keycode == KEY_E and event.pressed and not event.echo

func _pressed_walk(event: InputEvent) -> bool:
	return (event is InputEventKey and event.physical_keycode in [KEY_W, KEY_A, KEY_S, KEY_D]
			and event.pressed and not event.echo)

func _pressed_m(event: InputEvent) -> bool:
	return event is InputEventKey and event.physical_keycode == KEY_M and event.pressed and not event.echo

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	# Still being built: nothing to pause yet.
	if loading:
		_missed_focus = _missed_focus or interactive and what == NOTIFICATION_APPLICATION_FOCUS_OUT
		return
	if (interactive and what == NOTIFICATION_APPLICATION_FOCUS_OUT and not (editor and editor.visible)
			and not _screen_open() and not hud.settings.visible and not sitting.seat):
		set_paused(true)

func _quit() -> void:
	sounds.silence()
	get_tree().quit()

func _choose_sound(on: bool) -> void:
	state.sound_enabled = on
	Settings.save()
	sounds.silence()
	if radio:
		radio.sync_sound()
	hud.settings.refresh()

func set_paused(value: bool) -> void:
	player.tool.stop()
	if value:
		sounds.cutter.stop()
	get_tree().paused = value
	hud.show_pause(value)
	if interactive:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED

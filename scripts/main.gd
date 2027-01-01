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
const FirstDay := preload("res://scripts/factory/first_day.gd")
const PlaceThings := preload("res://scripts/salvage/place_things.gd")
const SkipStart := preload("res://scripts/ui/skip_start.gd")
const TO_THE_WHEEL := "Go to the wheel"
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
## A preview opens this map. A place with its own job opens with that job running.
@export var opens_on: MapPlan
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
var kiosk_screen: KioskScreen
var manual: MechanicManual
var sheet: AgreementSheet
var skip_question: SkipStart
var badge: IdBadge
var kiosk: SolKiosk
var save: SolSave
var _handed := "" # What the kiosk has just been handed, said on its screen until it closes.
var _places_read := {} # A job to the parts of its place, read again each time a screen opens.
## Tools a preview or a test starts with, on top of the bought ones.
var spare_tools: Array[String] = []
var plot_path := ""
var save_path := ""
var test_yard_finish := ""
var test_house := ""
var _test_yard := false
var _preview_job := false
var _job_announced := false

## Set while this place is built under the loading screen. Without one it is built in one go.
var loading: LoadingScreen
var _missed_focus := false
var frame_counter: FrameCounter
@onready var player: FirstPersonController = $Player
@onready var sites: SiteManager = $SiteManager
@onready var hud: SalvageHUD = $HUD
@onready var state: GameState = $GameState
# Inherited previews can replace this script before entering the tree.
@onready var sitting := Sitting.new()
@onready var truck_screen := TruckScreen.new()
@onready var shade := RoadShade.new()
@onready var sounds := GameAudio.new()
@onready var town := ScrapTown.new()
@onready var pipes := WallPipes.new()
var radio: WorkshopRadio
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
		test_house = requested_test_house(OS.get_cmdline_user_args())
	_test_yard = not test_house.is_empty() or test_yard_finish in TEST_YARD_FINISHES
	_preview_job = opens_on != null and not opens_on.job_title.is_empty()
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
	elif _preview_job:
		plot_path = ""
		save_path = ""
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
	# A game that somebody plays, not a preview of single things nor a test that opens the street.
	var played := new_game or interactive and scene_file_path == GAME
	if _test_yard:
		here = [_test_yard_map(stage.ARRIVAL), CONTRACTS.opening]
	else:
		here = _next
		_next = []
	save = SolSave.new(save_path)
	PlayerName.use(save)
	save.read()
	if here.is_empty():
		if opens_on:
			var job: ContractTerms
			if _preview_job:
				job = ContractTerms.new()
				job.title = opens_on.job_title
				job.map = opens_on
				job.iron_share = opens_on.job_iron_share
			here = [opens_on, job]
		elif scene_file_path == GAME or new_game:
			here = FirstDay.opens(save, played)
		if here.is_empty():
			here = [CONTRACTS.opening.map, CONTRACTS.opening]
	map = here[0]
	state.line.contract = here[1]
	var job := state.line.contract
	var kit: bool = map.kit or job != null and job.machines
	$Crawler.transform = map.workshop_pose()
	var stage_errors := PackedStringArray()
	var clean := test_yard_finish == "clean"
	if _test_yard:
		if test_house.is_empty():
			stage_errors = stage.set_out_manual()
		else:
			var fields := test_house.split(":")
			if fields.size() != 2 or not fields[1].is_valid_int():
				push_error("Use --generated-house=small:42, medium:42 or large:42")
				if interactive:
					get_tree().quit(1)
				return
			var issue: String = stage.set_out_generated(fields[0], fields[1].to_int())
			if not issue.is_empty():
				push_error(issue)
				if interactive:
					get_tree().quit(1)
				return
			map.arrival = stage.generated_arrival()
			map.title = stage.layout.items[0].plan.title
			if interactive:
				get_window().title = "Colony Salvage / " + map.title
		plot = stage.layout
	else:
		plot = PlotLayout.new(map)
		if map.keeps_layout:
			if not plot.read(plot_path):
				hud.notify(plot.read_error)
		else:
			plot.build_default()
	state.line.catalog = plot.catalog()
	if job:
		PlaceThings.mount(state.line.catalog, job.standing)
	if clean:
		stage.clean_finish(state.line.catalog)
	if state.line.contract:
		state.line.start_job(KeptStock.asked_job(save, state.line.catalog, state.line.contract.iron_share))
		# A place that asks for nothing has nothing to announce.
		_job_announced = state.line.job_met()
	KeptStock.restore(state.line, save)
	# The previews of single things own every tool, so that everything comes apart there.
	if _test_yard or (scene_file_path != GAME and not new_game and not _preview_job):
		spare_tools = GameState.sold_tools()
	for id: String in save.upgrades + spare_tools:
		if id not in state.purchased:
			state.purchased.append(id)
	if here.size() > 2 and $Crawler.tool_wall:
		for slot: String in here[2]:
			if Connections.owned(slot, state):
				state.stored_tools.append(slot)
	sites.prepare(map)
	await _built(0.15)
	if map.keeps_layout or map.road_strip.has_area():
		Asphalt.build(self, plot)
		await _built(0.16)
	if map.keeps_layout:
		Driveway.build(self, plot)
		await _built(0.17)
		FrontYard.build(self, plot)
		await _built(0.18)
		Grass.build(self, plot)
		await _built(0.21)
		Fence.build(self, plot)
		await _built(0.23)
	else:
		var own := job != null and job.arrival != Vector3.ZERO
		player.position = job.arrival if own else map.arrival
		player.rotation.y = deg_to_rad(job.arrival_yaw if own else map.arrival_yaw)
	if map.keeps_layout or not test_house.is_empty():
		RoomFloor.build(self, plot, not clean)
	await _built(0.25)
	if map.kiosk != Vector3.ZERO:
		kiosk = SolKiosk.new()
		add_child(kiosk)
		kiosk.position = map.kiosk
		kiosk.rotation.y = deg_to_rad(map.kiosk_yaw)
		kiosk.setup(save)
	# The Recycler folds out of the side that faces the house, the smelter it feeds stands
	# inside against the same wall. Without the kit both are only seen.
	var scrapper := Scrapper.new()
	$Crawler.add_child(scrapper)
	scrapper.position = Vector3(-MobileFactory.WALL, 0.22, MobileFactory.MIDDLE_BAY)
	scrapper.rotation.y = PI
	scrapper.setup(state.line, kit)
	scrapper.held_up.connect(hud.notify)
	# The ramp closes the back. Without the kit it has no buttons and stays down.
	$Crawler.ramp.held_up.connect(hud.notify)
	$Crawler.name_place(Travel.name_of(map))
	for door: SideDoor in $Crawler.side_doors:
		door.held_up.connect(hud.notify)
	if kit:
		$Crawler.ramp.add_buttons($World)
	var smelter := Smelter.new()
	$Crawler.add_child(smelter)
	smelter.position = Vector3(-2.65, 0, MobileFactory.MIDDLE_BAY)
	smelter.rotation.y = PI / 2
	smelter.setup(state.line, kit)
	# The tank that feeds it stands beside it, towards the ramp.
	var tank := ScrapTank.new()
	$Crawler.add_child(tank)
	tank.position = smelter.position + smelter.basis.x * ScrapTank.BESIDE
	tank.rotation.y = smelter.rotation.y
	tank.setup(state.line, smelter.inlet - Vector3.RIGHT * ScrapTank.BESIDE, kit)
	# Previews assembled after startup use a zero-target job to keep their tools available.
	var empty_preview: bool = (scene_file_path != GAME and not state.line.job.get("components", 0)
		and not state.line.job.get("minimum_iron", 0))
	if job and not _test_yard and not empty_preview:
		state.inventory_changed.connect(_announce_contract)
	await _built(0.26)
	player.tool.town = town
	player.tool.quick_removal = _test_yard
	player.tool.throwing.yard = map.boards()
	var meanwhile := Callable()
	if loading:
		# Most of the building is the parts of the place.
		meanwhile = func(share: float) -> void: await _built(lerpf(0.27, 0.9, share), false)
	await town.setup(state.line, $Crawler, player.tool, scrapper if kit else null, kit, meanwhile)
	for entry in map.lifts:
		var lift := VehicleLift.new()
		town.add_child(lift)
		lift.setup(town, entry.key, entry.id)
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
	town.add_radio(radio, kit)
	town.add_picture(kit)
	town.add_belongings(save, job != null and job.first and not PlayerName.signed())
	_apply_upgrades()
	player.tool.station_used.connect(use_station)
	player.tool.focus_changed.connect(hud.focus)
	player.tool.notice.connect(hud.notify)
	hud.resume_requested.connect(_resume)
	hud.quit_requested.connect(_quit)
	hud.sound_requested.connect(_choose_sound)
	hud.stuck_requested.connect(_unstick)
	hud.skip_requested.connect(_ask_skip)
	hud.place = map
	hud.test_yard = _test_yard
	hud.initialize(player.tool, player)
	hud.settings.changed.connect(Settings.dress.bind($World.environment, $Sun))
	# Create it at attachment so inherited previews can replace this script before entering the tree.
	# It sits beside the HUD, which is hidden at the wheel.
	frame_counter = FrameCounter.new()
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
	kiosk_screen = KioskScreen.new()
	add_child(kiosk_screen)
	kiosk_screen.setup(hud.font, hud.heavy)
	kiosk_screen.closed.connect(_close_screen)
	kiosk_screen.hand_in_requested.connect(_hand_in)
	kiosk_screen.take_requested.connect(_take)
	kiosk_screen.sell_requested.connect(_sell)
	kiosk_screen.sell_all_requested.connect(_sell_all)
	kiosk_screen.pay_requested.connect(_pay)
	kiosk_screen.buy_requested.connect(_buy)
	add_child(sitting)
	sitting.setup(player)
	add_child(truck_screen)
	truck_screen.setup(hud.font, hud.heavy)
	truck_screen.stand_requested.connect(_stand_up)
	truck_screen.travel_requested.connect(_drive)
	state.inventory_changed.connect(_show_travel)
	sheet = AgreementSheet.new()
	add_child(sheet)
	sheet.setup(hud.font, hud.heavy)
	sheet.signed.connect(_signed)
	skip_question = SkipStart.new()
	add_child(skip_question)
	skip_question.setup(hud.font, hud.heavy)
	skip_question.cancelled.connect(_keep_start)
	skip_question.confirmed.connect(_skip_start)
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
	if loading:
		await loading.finish()
		loading = null
	# Out of the dark of the drive, once the screen is gone.
	if _by_road:
		_by_road = false
		shade.lift()
	if kit:
		sounds.attach_line(scrapper, smelter)
		if town.compactor:
			sounds.attach_compactor(town.compactor)
	set_paused(false)
	if _test_yard:
		if not test_house.is_empty():
			hud.notify("%d rooms   /   E  Open door   /   0  Auto tool" % plot.items[0].plan.rooms.size(), 10.0)
		elif stage_errors.is_empty():
			hud.notify("WASD  Move   /   E  Interact   /   Click LMB  Salvage   /   0  Auto tool", 10.0)
		else:
			hud.notify("Could not place " + ", ".join(stage_errors), 10.0)
		return
	_point_the_way()
	if save.read_error:
		_report = save.read_error
	if _report:
		hud.notify(_report, 8.0)
		_report = ""
	# For a job in the bay the player stands behind the truck, not at the wheel.
	if map.market and not job:
		_arrive_at_the_wheel()
	# Last, over everything: a game that nobody has signed for yet.
	if played and not PlayerName.signed():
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

static func requested_test_house(arguments: PackedStringArray) -> String:
	for argument: String in arguments:
		if argument.begins_with("--generated-house="):
			var selector := argument.trim_prefix("--generated-house=")
			return selector if not selector.is_empty() else ":"
	return ""

func _test_yard_map(arrival: Vector3) -> MapPlan:
	var yard := PlotLayout.STREET.bare_yard()
	yard.title = "Test Yard / " + test_yard_finish.capitalize()
	yard.arrival = arrival
	yard.arrival_yaw = 180.0
	return yard

# What a job's place asks of the truck as it is now, and why it can't be taken.
func _job_at(terms: ContractTerms) -> Dictionary:
	if terms not in _places_read:
		var there := PlotLayout.new(terms.map)
		if terms.map.keeps_layout:
			if not there.read(plot_path):
				_report = there.read_error
		else:
			there.build_default()
		var catalog := there.catalog()
		PlaceThings.mount(catalog, terms.standing)
		_places_read[terms] = catalog
	var job := KeptStock.asked_job(save, _places_read[terms], terms.iron_share)
	return job.merged({"refusal": KeptStock.refusal(save, job, _places_read[terms])})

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
	truck_screen.open()
	_show_travel()
	if interactive:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _sit_down(seat: WheelSeat) -> void:
	if _preview_job:
		return
	if state.line.hands_full():
		hud.notify(hud.seat_prompt())
		return
	if player.tool.mechanic.on:
		player.tool.mechanic.toggle()
	player.tool.stop()
	sounds.cutter.stop()
	sounds.cue("open")
	# The way to the wheel has been found. What waits at the kiosk stays said.
	if hud.way == TO_THE_WHEEL:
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
	var lacking := state.line.still_missing() if running else {}
	var hint := ""
	if running and running.first:
		# The job stands in the depot itself, and is handed in there on foot.
		hint = ("Hand in your job at the %s." % SolKiosk.TITLE if state.line.job_met()
				else "Still to bring: " + JobRule.shortly(lacking))
	elif not running and save.waiting_job():
		hint = "Hand in your job at the %s." % SolKiosk.TITLE
	elif not running and not save.taken_job():
		hint = ("Sell first at the %s." if _must_sell() else "Take a job at the %s.") % SolKiosk.TITLE
	truck_screen.travel.show_entries(Travel.entries(CONTRACTS.places, map, running, save, lacking, _job_at), hint)

# A short dark moment, then the truck is there. From a job it asks first what stays behind.
func _drive(place: TravelPlace) -> void:
	if _test_yard or _preview_job or _leaving or shade.falling or not sitting.seat:
		return
	if state.line.contract:
		if not place.contract and place.destination() != map and state.line.job_met():
			_ask_to_leave()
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
	RoomFloor.build(self, plot, test_yard_finish != "clean")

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
	if not state.line.contract:
		return
	# Said once, however often a component leaves the rack and comes back.
	if not _job_announced and state.line.job_met():
		_job_announced = true
		hud.notify("Contract met   /   " + ("Hand it in at the %s" % SolKiosk.TITLE if state.line.contract.first
				else "Drive to the Depot from the wheel"), 5.0)
	if state.line.contract.first:
		_point_the_way()

func _ask_to_leave() -> void:
	_hold_for_screen()
	@warning_ignore("integer_division")
	var spare := state.line.scrap / ScrapLine.SCRAP_PER_INGOT
	contract_screen.ask(state.line.job, state.line.still_missing(), state.line.melted, spare,
			not state.line.shredding.is_empty(), KeptStock.left_behind(state.line))

func _open_kiosk() -> void:
	_hold_for_screen()
	_places_read.clear()
	_handed = ""
	kiosk_screen.open(save, _jobs(), _start())

# Every job Sol has, as the kiosk's card shows it.
func _jobs() -> Array[Dictionary]:
	var jobs: Array[Dictionary] = []
	for place: Resource in CONTRACTS.places:
		if place.contract:
			var job := _job_at(place.contract)
			var pays: int = job.minimum_iron * SolSave.PRICES.iron
			jobs.append({"terms": place.contract, "job": job, "pays": pays, "keeps": save.share_of(pays)})
	return jobs

func _hand_in() -> void:
	if not kiosk_screen.visible:
		return
	if state.line.contract:
		_hand_in_start()
		return
	var title := save.waiting_job()
	if not title:
		return
	var error := save.hand_in()
	if not error:
		_handed = _handed_in(title, save.last.melted, save.last.minimum)
	_shop_done(error)

# The job that starts a game is done in the depot, so it is handed in where it stands: one write, then
# the job is closed with nothing driven. It is not counted among the finished ones.
func _hand_in_start() -> void:
	var line := state.line
	if not line.contract.first or not line.job_met():
		return
	if line.hands_full():
		_refresh_shop("Put it down first")
		return
	# The ingots still melting were paid for in scrap, so they count too.
	var melted := line.melted + line.melting_count
	var minimum: int = line.job.minimum_iron
	var title := line.contract.title
	var error := save.finish_start(line.iron_to_sell(), KeptStock.components(line, save), melted, minimum)
	if error:
		_refresh_shop(error)
		return
	_handed = _handed_in(title, melted, minimum)
	_close_job()
	_shop_done("")

static func _handed_in(title: String, melted: int, minimum: int) -> String:
	return "%s handed in: %d iron melted, %d above the minimum" % [title, melted, maxi(0, melted - minimum)]

func _take(terms: ContractTerms) -> void:
	if not kiosk_screen.visible or state.line.contract or save.job() or _job_at(terms).refusal:
		return
	_shop_done(save.take(terms.title))

func _ask_name() -> void:
	_hold_for_screen()
	sheet.open(PlayerName.current() if PlayerName.signed() else "")

func _signed(typed: String) -> void:
	var error := ""
	# The start is written down first, so that a signed save never lacks it.
	if state.line.contract and state.line.contract.first and not PlayerName.signed():
		error = save.set_start_state({"signed": true, "fridge": "open", "placed": []})
	if not error:
		error = PlayerName.sign_as(typed)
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

# Only the job that starts a signed game can be skipped.
func _can_skip() -> bool:
	return state.line.contract != null and state.line.contract.first and PlayerName.signed()

func _ask_skip() -> void:
	_hold_for_screen()
	skip_question.show()

# Back to the menu it was asked from.
func _keep_start() -> void:
	skip_question.hide()
	hud.show()
	set_paused(true)

# One write, then the truck's wheel, with nothing paid and the racks empty.
func _skip_start() -> void:
	if not skip_question.visible or _leaving:
		return
	# The same write puts the player's things in their places.
	var error := save.set_start_state({"fridge": "skipped", "placed": town.belongings.all()})
	_close_screen()
	if error:
		hud.notify(error, 8.0)
		return
	_leave(DEPOT, null)

# "I'm stuck", from the menu: onto the truck's floor, from wherever they are.
func _unstick() -> void:
	_stand_up()
	town.belongings.put_back()
	player.tool._equip()
	if not player.into_truck($Crawler):
		hud.notify("No room in the truck")
	set_paused(false)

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
	return ((contract_screen and contract_screen.visible) or (skip_question and skip_question.visible)
			or (kiosk_screen and kiosk_screen.visible)
			or (sheet and sheet.visible) or (manual and manual.visible))

func _close_screen() -> void:
	contract_screen.hide()
	skip_question.hide()
	kiosk_screen.hide()
	sheet.close()
	manual.search.release_focus()
	manual.hide()
	hud.visible = not sitting.seat
	set_paused(false)
	if sitting.seat and interactive:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _sell(kind: String, count: int) -> void:
	if kiosk_screen.visible:
		_sold(save.sell(kind, count))

func _sell_all() -> void:
	if kiosk_screen.visible:
		_sold(save.sell_all())

# What was paid for leaves the racks at once.
func _sold(error: String) -> void:
	if not error and save.last_sale:
		KeptStock.sold(state.line, town, save)
		_shop_done("")
	else:
		_refresh_shop(error)

func _pay(amount: int) -> void:
	if kiosk_screen.visible:
		_shop_done(save.pay(amount))

func _buy(id: String) -> void:
	if kiosk_screen.visible:
		_shop_done(save.buy(id))

# After a sale, a payment, a purchase, a job handed in or taken, or why it did not happen.
func _shop_done(error: String) -> void:
	if error.is_empty():
		sounds.cue("upgrade", false, true)
		_apply_upgrades()
		_point_the_way()
	_refresh_shop(error)

func _refresh_shop(error: String) -> void:
	kiosk_screen.refresh(save, _jobs(), _handed, error, _start())

# The job that starts the game while it runs, as the kiosk's card shows it, or nothing.
func _start() -> Dictionary:
	var running := state.line.contract
	if not running or not running.first:
		return {}
	return {"title": running.title, "lacking": state.line.still_missing(),
			"melted": state.line.melted + state.line.melting_count, "minimum": state.line.job.minimum_iron}

# The minimum is met and the player drives back: what stays in the truck is saved, to be handed in at
# the depot.
func _end_contract() -> void:
	if _test_yard or _preview_job or not contract_screen.visible or _leaving:
		return
	var line := state.line
	# The ingots still melting were paid for in scrap, so they count too.
	var error := save.bring_back(line.contract.title, line.iron_to_sell(), KeptStock.components(line, save),
			line.melted + line.melting_count, line.job.minimum_iron)
	_close_screen()
	if error:
		_stand_up()
		hud.notify(error + "   The contract is still open.", 8.0)
		return
	await shade.fall()
	_by_road = true
	_leave(DEPOT, null)

# The line at the foot of the screen: in the depot, what waits at the kiosk or at the wheel.
func _point_the_way() -> void:
	hud.way = ""
	if not kiosk or _test_yard or _preview_job:
		return
	var running := state.line.contract
	if running:
		if running.first and state.line.job_met():
			hud.way = "Hand in your job at the %s" % SolKiosk.TITLE
	elif save.waiting_job():
		hud.way = "Hand in your job at the %s" % SolKiosk.TITLE
	elif not save.taken_job():
		hud.way = ("Sell first at the %s" if _must_sell() else "Take a job at the %s") % SolKiosk.TITLE
	elif save.jobs.is_empty():
		hud.way = TO_THE_WHEEL

# Every job is refused for room, so the racks are emptied at the kiosk before one can be taken.
func _must_sell() -> bool:
	return _jobs().all(func(entry: Dictionary) -> bool: return not String(entry.job.refusal).is_empty())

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
	if town.compactor:
		town.compactor.go_home()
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
	if station is SolKiosk:
		_open_kiosk()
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
		# E also closes the kiosk, as it opened it.
		if (event.is_action_pressed("ui_cancel") or (kiosk_screen.visible and _pressed_e(event))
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
	# Nobody is anywhere yet while the sheet waits for a name.
	hud.stuck_button.visible = not (sheet and sheet.waiting)
	hud.offer_skip(value and _can_skip())
	hud.show_pause(value)
	if interactive:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED

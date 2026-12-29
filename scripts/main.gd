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
const SOL_YARD := preload("res://data/maps/sol_yard.tres")
const MobileFactory := preload("res://scripts/factory/mobile_factory.gd")
const TESTING_STAGE_PATH := "res://tests/testing_stage.gd"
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
# The map and the running contract, or null, of the next fresh scene. It reads them once.
static var _next: Array = []
static var _report := "" # How the last contract went, said on arriving.
static var _there: Array = [] # The titles of the parts on the street as last left, for the board.
var map: MapPlan
var _leaving := false
var plot: PlotLayout
var editor: PlotEditor
var fitter: FrameTool
var contract_screen: ContractScreen
var booth_screen: BoothScreen
var sheet: AgreementSheet
var badge: IdBadge
var board: ContractBoard
var booth: SolBooth
var save: SolSave
## Tools a preview or a test starts with, on top of the bought ones.
var spare_tools: Array[String] = []
var plot_path := ""
var save_path := ""
var test_yard_finish := ""
var _test_yard := false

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
	if here.is_empty() and preview_iron:
		# Every launch of the preview starts over.
		var opening := CONTRACTS.opening
		save.credits = preview_credits
		save.finish(preview_iron, preview_iron, opening.minimum_iron, opening.iron_price)
	else:
		save.read()
	if here.is_empty():
		if opens_on:
			here = [opens_on, null]
		elif save.found and scene_file_path == GAME:
			here = [SOL_YARD, null]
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
	# The previews of single things own every tool, so that everything comes apart there.
	if _test_yard or (scene_file_path != GAME and not preview_iron and not new_game):
		spare_tools = GameState.booth_tools()
	for id: String in save.upgrades + spare_tools:
		if id not in state.purchased:
			state.purchased.append(id)
	sites.prepare(map)
	if map.keeps_layout:
		Asphalt.build(self, plot)
		Driveway.build(self, plot)
		FrontYard.build(self, plot)
		Grass.build(self, plot)
		Fence.build(self, plot)
		RoomFloor.build(self, plot)
	else:
		player.position = map.arrival
		player.rotation.y = deg_to_rad(map.arrival_yaw)
	if map.board != Vector3.ZERO:
		board = ContractBoard.new()
		add_child(board)
		board.position = map.board
		board.rotation.y = deg_to_rad(map.board_yaw)
		board.setup(CONTRACTS.contracts[0], _there, save.unsold() == 0, _board_share(CONTRACTS.contracts[0]))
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
	# The cab's side doors stay locked without the kit, as that cab stands outside the fence.
	for door: SideDoor in $Crawler.side_doors:
		door.held_up.connect(hud.notify)
		if not map.kit:
			door.locked = "Locked in the Sol yard"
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
	if not _test_yard:
		var finish := ContractButton.new()
		$Crawler.add_child(finish)
		# On the rear wall beside the ramp, on the Burner's side, away from the CAST button.
		finish.position = Vector3(-2.5, 0.2, -0.085)
		finish.setup(state.line)
		state.line.smelted.connect(_announce_contract)
	player.tool.town = town
	player.tool.quick_removal = _test_yard
	player.tool.throwing.yard = map.boards()
	town.setup(state.line, $Crawler, player.tool, scrapper if map.kit else null, map.kit)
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
	hud.sound_requested.connect(_toggle_sound)
	hud.place = map
	hud.test_yard = _test_yard
	hud.initialize(player.tool, player)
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
	booth_screen.pay_requested.connect(_pay)
	booth_screen.buy_requested.connect(_buy)
	sheet = AgreementSheet.new()
	add_child(sheet)
	sheet.setup(hud.font, hud.heavy)
	sheet.signed.connect(_signed)
	badge = $Crawler.find_child("IdBadge", true, false)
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
	if map.kit:
		sounds.attach_line(scrapper, smelter)
	set_paused(false)
	if _test_yard:
		if stage_errors.is_empty():
			hud.notify("WASD  Move   /   E  Interact   /   Click LMB  Salvage   /   0  Auto tool", 10.0)
		else:
			hud.notify("Could not place " + ", ".join(stage_errors), 10.0)
		return
	if booth and save.unsold():
		_report += ("   /   " if _report else "") + "Sell your iron at the Sol booth"
	if save.read_error:
		_report = save.read_error
	if _report:
		hud.notify(_report, 8.0)
		_report = ""
	# Last, over everything: a game that nobody has signed for yet.
	if (new_game or interactive and scene_file_path == GAME) and not PlayerName.signed():
		_ask_name()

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
	get_tree().paused = false
	_next = [map, state.line.contract]
	if get_tree().reload_current_scene() != OK:
		_next = []
		get_tree().paused = true
		editor.show_error("Layout saved. Reopen the game to play it.")

func _announce_contract(_amount: int) -> void:
	# The count only goes up, so this is true once.
	if state.line.melted == state.line.contract.minimum_iron:
		hud.notify("Contract met   /   Finish it at the workshop", 5.0)

func _press_contract() -> void:
	var missing := state.line.iron_missing()
	if missing:
		hud.notify("Contract not met   /   %d more iron" % missing)
		return
	_hold_for_screen()
	@warning_ignore("integer_division")
	var spare := state.line.scrap / ScrapLine.SCRAP_PER_INGOT
	contract_screen.ask(state.line.melted, state.line.contract.minimum_iron, spare)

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
			or (sheet and sheet.visible))

func _close_screen() -> void:
	contract_screen.hide()
	booth_screen.hide()
	sheet.close()
	hud.show()
	set_paused(false)

func _sell() -> void:
	if not booth_screen.visible or not save.unsold():
		return
	_booth_done(save.sell())

func _pay(amount: int) -> void:
	if booth_screen.visible:
		_booth_done(save.pay(amount))

func _buy(id: String) -> void:
	if booth_screen.visible:
		_booth_done(save.buy(id))

# After a sale, a payment or a purchase, or why it did not happen.
func _booth_done(error: String) -> void:
	if error.is_empty():
		sounds.cue("upgrade", false, true)
		_apply_upgrades()
		if board:
			board.update(save.unsold() == 0, _board_share(board.terms))
	booth_screen.refresh(save, error)

func _board_share(terms: ContractTerms) -> int:
	return save.share_of(terms.minimum_iron * terms.iron_price)

func _end_contract() -> void:
	if _test_yard or not contract_screen.visible or _leaving:
		return
	var line := state.line
	# The ingots still melting were paid for in scrap, so they count too.
	var melted := line.melted + line.melting_count
	var error := save.finish(line.iron_to_sell(), melted, line.contract.minimum_iron, line.contract.iron_price)
	if error:
		_close_screen()
		hud.notify(error + "   The contract is still open.", 8.0)
		return
	contract_screen.hide()
	_report = "Contract complete   /   %d iron melted, %d above" % [melted, melted - line.contract.minimum_iron]
	if map.keeps_layout:
		_there = plot.catalog().values().map(func(spec: Dictionary) -> String: return spec.title)
	_leave(SOL_YARD, null)

# A fresh scene holds nothing of this one. The saved layout is only read.
func _leave(to: MapPlan, contract: ContractTerms) -> void:
	if _test_yard or _leaving:
		return
	_leaving = true
	_next = [to, contract]
	sounds.silence()
	# After the key or click that asked for it is done with this scene.
	_reload.call_deferred()

func _reload() -> void:
	if get_tree().reload_current_scene() != OK:
		_leaving = false
		_next = []
		_report = ""
		hud.show()
		set_paused(false)
		hud.notify("Could not load the map. Reopen the game.", 8.0)

# What is owned goes into the hands and onto the tool wall.
func _apply_upgrades() -> void:
	for id: String in save.upgrades:
		if id not in state.purchased:
			state.purchased.append(id)
	player.tool.apply_upgrades(state)
	$Crawler.show_tools(state.purchased)
	hud.queue_redraw()

func _press_fold(fold: Folding) -> void:
	var refused := fold.press()
	if refused:
		hud.notify(refused)
	else:
		sounds.cue("open")

func use_station(station: Station) -> void:
	if station is ContractBoard:
		if station.open:
			_leave(station.terms.map, station.terms)
		else:
			hud.notify(station.prompt())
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
	if _leaving:
		return
	if editor and editor.visible:
		if event.is_action_pressed("ui_cancel"):
			_cancel_edit()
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
		if event.is_action_pressed("ui_cancel") or (booth_screen.visible and _pressed_e(event)):
			_close_screen()
			get_viewport().set_input_as_handled()
		return
	if map.keeps_layout and not get_tree().paused:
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

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if (interactive and what == NOTIFICATION_APPLICATION_FOCUS_OUT and not (editor and editor.visible)
			and not _screen_open()):
		set_paused(true)

func _quit() -> void:
	sounds.silence()
	get_tree().quit()

func _toggle_sound() -> void:
	state.sound_enabled = not state.sound_enabled
	sounds.silence()
	if radio:
		radio.sync_sound()
	hud.update_sound()

func set_paused(value: bool) -> void:
	player.tool.stop()
	if value:
		sounds.cutter.stop()
	get_tree().paused = value
	hud.show_pause(value)
	if interactive:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED

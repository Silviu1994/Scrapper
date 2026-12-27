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
## A preview opens this map, with no contract running. Empty opens the game's first contract.
@export var opens_on: MapPlan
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
var plot_path := ""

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
	# Fixtures only save when given an isolated path.
	if interactive and DisplayServer.get_name() != "headless":
		get_window().title = "Scrap Town"
		plot_path = PlotLayout.PATH
	# The one place that says where a scene opens and whether a contract runs there.
	var here: Array = _next
	_next = []
	if here.is_empty():
		here = [opens_on, null] if opens_on else [CONTRACTS.opening.map, CONTRACTS.opening]
	map = here[0]
	state.line.contract = here[1]
	$Crawler.transform = map.workshop_pose()
	plot = PlotLayout.new()
	if map.keeps_layout and not plot.read(plot_path):
		hud.notify(plot.read_error)
	state.line.catalog = plot.catalog()
	state.purchased.assign(["wrench", "powered", "radio"])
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
		var board := ContractBoard.new()
		add_child(board)
		board.position = map.board
		board.rotation.y = deg_to_rad(map.board_yaw)
		board.setup(CONTRACTS.contracts[0], _there)
	var recycler: ProcessingStation
	if map.kit:
		recycler = _processing_station("Recycler", Vector3(3.2, -0.03, -4.4), PI / 2)
	var bench := preload("res://scripts/factory/workbench.gd").new()
	$Crawler.add_child(bench)
	bench.position = Vector3(-2.15, 1.05, 1.43)
	bench.setup("Workbench")
	var finish := ContractButton.new()
	$Crawler.add_child(finish)
	# On the rear wall beside the ramp, on the Burner's side, away from the CAST button.
	finish.position = Vector3(-2.5, 0.2, -0.085)
	finish.setup(state.line)
	state.line.smelted.connect(_announce_contract)
	player.tool.town = town
	town.setup(state.line, $Crawler, player.tool, recycler, map.kit)
	if town.ladder:
		town.ladder.plot = plot
	add_child(pipes)
	pipes.setup(plot, state.line)
	# Before the radio, which may come on already playing.
	sounds.setup(state, player.tool)
	_apply_upgrades()
	player.tool.station_used.connect(use_station)
	player.tool.focus_changed.connect(hud.focus)
	player.tool.notice.connect(hud.notify)
	hud.resume_requested.connect(set_paused.bind(false))
	hud.quit_requested.connect(_quit)
	hud.sound_requested.connect(_toggle_sound)
	hud.close_requested.connect(show_station.bind(""))
	hud.place = map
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
	contract_screen.cancelled.connect(_close_contract)
	contract_screen.confirmed.connect(_end_contract)
	if map.keeps_layout:
		fitter = FrameTool.new()
		fitter.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(fitter)
		fitter.setup(plot, plot_path, town, hud)
		fitter.ground_changed.connect(_rebuild_floors)
	town.notice.connect(hud.notify)
	town.cue.connect(sounds.cue)
	state.upgrade_purchased.connect(_apply_upgrades)
	if recycler:
		sounds.attach_line(recycler)
	state.upgrade_purchased.connect(func(_id: String): sounds.cue("upgrade"))
	set_paused(false)
	if _report:
		hud.notify(_report, 8.0)
		_report = ""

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
		hud.announce("Contract met   /   Finish it at the workshop", 5.0)

func _press_contract() -> void:
	var missing := state.line.iron_missing()
	if missing:
		hud.notify("Contract not met   /   %d more iron" % missing)
		return
	player.tool.stop()
	sounds.cutter.stop()
	sounds.cue("open", false, true)
	get_tree().paused = true
	hud.hide()
	contract_screen.ask(state.line.melted, state.line.contract.minimum_iron)
	if interactive:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _close_contract() -> void:
	contract_screen.hide()
	hud.show()
	set_paused(false)

func _end_contract() -> void:
	if not contract_screen.visible:
		return
	contract_screen.hide()
	var melted := state.line.melted
	_report = "Contract complete   /   %d iron melted, %d above" % [melted, melted - state.line.contract.minimum_iron]
	if map.keeps_layout:
		_there = plot.catalog().values().map(func(spec: Dictionary) -> String: return spec.title)
	_leave(SOL_YARD, null)

# A fresh scene holds nothing of this one. The saved layout is only read.
func _leave(to: MapPlan, contract: ContractTerms) -> void:
	if _leaving:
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

func _processing_station(title: String, location: Vector3, yaw: float) -> ProcessingStation:
	var station := ProcessingStation.new()
	$Crawler.add_child(station)
	station.position = location
	station.rotation.y = yaw
	station.setup_line(title, state.line)
	return station

func _apply_upgrades(_id := "") -> void:
	player.tool.apply_upgrades(state)
	if "radio" in state.purchased and not radio:
		radio = WorkshopRadio.new()
		$Crawler.add_child(radio)
		radio.setup(sounds, player.eyes)
	hud.queue_redraw()

func use_station(station: Station) -> void:
	if station is ContractBoard:
		_leave(station.terms.map, station.terms)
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
		town.press_furnace()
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
	if station.title == "Workbench":
		if state.line.held and not state.line.is_valuable(state.line.held):
			var destination := state.line.waste_destination(state.line.held)
			hud.notify("Take this load to the " + destination if destination else "Take scrap to the Recycler")
			return
		sounds.cue("open")
		show_station("Upgrades")
	elif station.title == "Recycler":
		town.use_machine(station.title)

func show_station(title: String) -> void:
	var open := not title.is_empty()
	player.tool.stop()
	player.process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_PAUSABLE
	hud.show_station(title)
	if interactive:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED

func _input(event: InputEvent) -> void:
	if _leaving:
		return
	if editor and editor.visible:
		if event.is_action_pressed("ui_cancel"):
			_cancel_edit()
			get_viewport().set_input_as_handled()
		return
	if contract_screen and contract_screen.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_contract()
			get_viewport().set_input_as_handled()
		return
	if map.keeps_layout and not get_tree().paused and not hud.monitor_open:
		if event.is_action_pressed("edit_plot"):
			if fitter.active:
				fitter.set_active(false)
			_edit_layout()
			get_viewport().set_input_as_handled()
			return
		if fitter.handle(event):
			get_viewport().set_input_as_handled()
			return
	if radio and player.tool.target == radio and not state.line.hands_full() and not get_tree().paused and not hud.monitor_open:
		if radio.handle(event):
			get_viewport().set_input_as_handled()
			return
	if hud.monitor_open and (event.is_action_pressed("ui_cancel") or
			(event is InputEventKey and event.physical_keycode == KEY_E and event.pressed and not event.echo)):
		show_station("")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if (interactive and what == NOTIFICATION_APPLICATION_FOCUS_OUT and not (editor and editor.visible)
			and not (contract_screen and contract_screen.visible)):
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
	if hud.monitor_open:
		show_station("")
	player.tool.stop()
	if value:
		sounds.cutter.stop()
	get_tree().paused = value
	hud.show_pause(value)
	if interactive:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED

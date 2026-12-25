extends Node3D

const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const PlotEditor := preload("res://scripts/ui/plot_editor.gd")
const FrameTool := preload("res://scripts/player/frame_tool.gd")
@export var custom_plot := false
var plot: PlotLayout
var editor: PlotEditor
var fitter: FrameTool
var plot_path := ""

@onready var player: FirstPersonController = $Player
@onready var sites: SiteManager = $SiteManager
@onready var saves: SaveManager = $SaveManager
@onready var hud: SalvageHUD = $HUD
@onready var state: GameState = $GameState
@onready var refinery: Refinery = $Refinery
var salvage: SalvageManager
var sounds := GameAudio.new()
var radio: WorkshopRadio
var effects := RemovalEffects.new()
var town := ScrapTown.new()
var interactive := true
var save_path := ""

func _ready() -> void:
	add_child(sounds)
	sounds.playback_enabled = interactive and DisplayServer.get_name() != "headless"
	add_child(effects)
	add_child(town)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for child in get_children():
		child.process_mode = Node.PROCESS_MODE_PAUSABLE
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	# Fixtures only save when given an isolated path.
	if interactive and DisplayServer.get_name() != "headless":
		if custom_plot:
			get_window().title = "Scrap Town — My Plot"
			plot_path = PlotLayout.PATH
		else:
			get_window().title = "Scrap Town — The First Block"
			save_path = SaveManager.BLOCK_PATH
	if custom_plot:
		plot = PlotLayout.new()
		if not plot.read(plot_path):
			hud.notify("Layout unreadable. Original file protected.")
		state.line.catalog = plot.catalog()
		state.line.wide_cells = false
		state.purchased.assign(["wrench", "powered", "radio"])
	sites.prepare(state, custom_plot)
	salvage = sites.block
	saves.setup("" if custom_plot else save_path, sites)
	saves.load_progress()
	sites.update_budget()
	var shredder := _processing_station("Shredder", Vector3(3.2, -0.03, -4.4), PI / 2)
	var smelter := _processing_station("Smelter", Vector3(2.15, 1.05, 2.14), PI)
	var bench := preload("res://scripts/factory/workbench.gd").new()
	$Crawler.add_child(bench)
	bench.position = Vector3(-2.15, 1.05, 1.43)
	bench.setup("Workbench")
	player.tool.manager = salvage
	player.tool.town = town
	refinery.state = state
	town.setup(state.line, $Crawler, player.tool, shredder)
	_apply_upgrades()
	player.tool.station_used.connect(use_station)
	player.tool.focus_changed.connect(hud.focus)
	player.tool.notice.connect(hud.notify)
	hud.resume_requested.connect(set_paused.bind(false))
	hud.continue_requested.connect(continue_demo)
	hud.quit_requested.connect(_quit)
	hud.sound_requested.connect(_toggle_sound)
	hud.close_requested.connect(show_station.bind(""))
	hud.initialize(sites, player.tool, player, $Crawler)
	if custom_plot:
		editor = PlotEditor.new()
		editor.hide()
		add_child(editor)
		editor.setup(plot, hud.font, hud.heavy, player.position)
		editor.cancel_requested.connect(_cancel_edit)
		editor.apply_requested.connect(_apply_layout)
		fitter = FrameTool.new()
		fitter.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(fitter)
		fitter.setup(plot, plot_path, town, hud)
	salvage.part_removed.connect(_part_removed)
	town.notice.connect(hud.notify)
	town.cue.connect(sounds.cue)
	saves.before_snapshot.connect(town.capture_positions)
	state.upgrade_purchased.connect(_apply_upgrades)
	state.upgrade_purchased.connect(func(_id: String): saves.save())
	saves.save_failed.connect(func(): hud.notify(saves.status))
	sounds.setup(state, player.tool, bench)
	sounds.attach_line(shredder, smelter)
	state.upgrade_purchased.connect(func(_id: String): sounds.cue("upgrade"))
	set_paused(false)
	if saves.status:
		hud.notify(saves.status)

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
	if get_tree().reload_current_scene() != OK:
		get_tree().paused = true
		editor.show_error("Layout saved. Reopen the game to play it.")

func _processing_station(title: String, location: Vector3, yaw: float) -> ProcessingStation:
	var station := ProcessingStation.new()
	$Crawler.add_child(station)
	station.position = location
	station.rotation.y = yaw
	station.setup_line(title, state.line)
	return station

func _part_removed(id: String) -> void:
	var source := salvage.parts[id]
	var part := source.definition
	effects.play(source, player.tool.sparks.global_position)
	sounds.cue("detach")
	hud.notify("")
	if part.kind in ["gate", "latch"]:
		saves.save()
	if part.kind == "gate":
		hud.notify("Gate removed   /   Walk through to the road")

func _apply_upgrades(_id := "") -> void:
	player.tool.apply_upgrades(state)
	$Crawler.apply_upgrades(state)
	if "radio" in state.purchased and not radio:
		radio = WorkshopRadio.new()
		$Crawler.add_child(radio)
		radio.setup(sounds, player.eyes)
	hud.queue_redraw()

func use_station(station: Station) -> void:
	if ScrapLine.WASTE_STATIONS.has(station.title):
		town.use_machine(station.title)
		return
	if station is WorkshopRack and not station.iron:
		if state.line.held and station.store(town, player.tool._camera_hit(player.tool.reach)):
			saves.save()
		return
	if station == town.iron_rack or state.line.held_iron:
		if town.use_machine(station.title):
			saves.save()
		return
	if station == radio:
		if not state.line.hands_full():
			radio.toggle()
		return
	if station.title == "Workbench":
		if state.line.held and not state.line.is_valuable(state.line.held):
			var destination := state.line.waste_destination(state.line.held)
			hud.notify("Take this load to the " + destination if destination else "Take scrap to the Shredder")
			return
		sounds.cue("open")
		show_station("Upgrades")
	elif station.title in ["Shredder", "Smelter"] and town.use_machine(station.title):
		saves.save()

func show_station(title: String) -> void:
	var open := not title.is_empty()
	player.tool.stop()
	player.process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_PAUSABLE
	hud.show_station(title)
	if interactive:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED

func _physics_process(_delta: float) -> void:
	if get_tree().paused or state.block_exited or sites.is_block_closed():
		return
	if player.global_position.z > -49.5 and absf(player.global_position.x) < 6.0:
		state.block_exited = true
		player.tool.stop()
		player.velocity = Vector3.ZERO
		saves.save()
		get_tree().paused = true
		hud.show_completion(true, not saves.path.is_empty())
		if interactive:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func continue_demo() -> void:
	hud.show_completion(false)
	set_paused(false)

func _input(event: InputEvent) -> void:
	if editor and editor.visible:
		if event.is_action_pressed("ui_cancel"):
			_cancel_edit()
			get_viewport().set_input_as_handled()
		return
	if custom_plot and not get_tree().paused and not hud.monitor_open:
		if event.is_action_pressed("edit_plot"):
			if fitter.active:
				fitter.set_active(false)
			_edit_layout()
			get_viewport().set_input_as_handled()
			return
		if fitter.handle(event):
			get_viewport().set_input_as_handled()
			return
	if hud.completion.visible:
		if event.is_action_pressed("ui_cancel"):
			continue_demo()
			get_viewport().set_input_as_handled()
		return
	if hud.map_visible() and not event.is_action_pressed("ui_cancel"):
		player.tool.stop()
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
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		saves.save()
	elif interactive and what == NOTIFICATION_APPLICATION_FOCUS_OUT and not hud.completion.visible and not (editor and editor.visible):
		set_paused(true)

func _quit() -> void:
	if hud.quit_failed or saves.path.is_empty() or saves.save():
		sounds.silence()
		get_tree().quit()
	else:
		hud.save_error()

func _toggle_sound() -> void:
	state.sound_enabled = not state.sound_enabled
	sounds.silence()
	if radio:
		radio.sync_sound()
	saves.save()
	hud.update_sound()

func set_paused(value: bool) -> void:
	if hud.monitor_open:
		show_station("")
	player.tool.stop()
	if value:
		sounds.cutter.stop()
	var saved := value and saves.save()
	get_tree().paused = value
	var status := "Progress saved locally" if saved else saves.status
	if custom_plot:
		status = "Your layout is kept. Salvage resets each session."
	hud.show_pause(value, status, not saves.path.is_empty())
	if interactive:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED

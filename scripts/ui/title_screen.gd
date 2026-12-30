extends Node3D

# Where the game opens: the truck in the desert, with Play, Settings and Quit. The game itself is built after Play.
const Settings := preload("res://scripts/systems/settings.gd")
const SettingsPage := preload("res://scripts/ui/settings_page.gd")
const FrameCounter := preload("res://scripts/ui/frame_counter.gd")
const Desert := preload("res://scripts/sites/desert.gd")
const GAME := "res://scenes/plot.tscn"
const LOGO := preload("res://data/materials/colony_salvage.png")

var play: Button
var options: Button
var quit: Button
var loading: Label
var settings: SettingsPage
var menu: VBoxContainer

func _ready() -> void:
	# The test yard and its launcher go straight to the yard.
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--test-yard="):
			get_tree().change_scene_to_file.call_deferred(GAME)
			return
	if DisplayServer.get_name() != "headless":
		Settings.start(Settings.PATH)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var ground := Desert.new()
	add_child(ground)
	ground.track_crawler($Truck)
	$Camera.look_at(Vector3(22, 2.6, -90))
	_build_menu()

func _build_menu() -> void:
	play = Button.new()
	options = Button.new()
	quit = Button.new()
	loading = Label.new()
	settings = SettingsPage.new()
	menu = VBoxContainer.new()
	var font := SystemFont.new()
	font.font_names = SalvageHUD.FONTS
	var heavy := SystemFont.new()
	heavy.font_names = SalvageHUD.FONTS
	heavy.font_weight = 700
	var screen := Control.new()
	$Layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	menu.offset_left = 110
	menu.add_theme_constant_override("separation", 14)
	var logo := TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.custom_minimum_size = Vector2(500, 270)
	menu.add_child(logo)
	ContractScreen.add_button(menu, play, "Play", heavy, "ff9c46", "132431", _play)
	ContractScreen.add_button(menu, options, "Settings", heavy, "294552", "f5f5ec", _open_settings)
	ContractScreen.add_button(menu, quit, "Quit", heavy, "294552", "f5f5ec", get_tree().quit)
	loading.text = "Loading"
	ContractScreen.add_line(menu, loading, heavy, 30, Color("132431"))
	loading.hide()
	screen.add_child(settings)
	settings.setup(font, heavy)
	settings.closed.connect(_close_settings)
	settings.sound_requested.connect(_choose_sound)
	settings.changed.connect(_dress)
	_dress()
	var counter := FrameCounter.new()
	screen.add_child(counter)
	counter.setup(heavy)

# The word is on the screen before the building starts.
func _play() -> void:
	for button: Button in [play, options, quit]:
		button.hide()
	loading.show()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(GAME)

func _open_settings() -> void:
	menu.hide()
	settings.open()

func _close_settings() -> void:
	settings.hide()
	menu.show()

func _dress() -> void:
	Settings.shade($Sun)

func _choose_sound(on: bool) -> void:
	GameState.sound_choice = on
	Settings.save()
	settings.refresh()

func _input(event: InputEvent) -> void:
	if settings.visible and event.is_action_pressed("ui_cancel"):
		_close_settings()
		get_viewport().set_input_as_handled()

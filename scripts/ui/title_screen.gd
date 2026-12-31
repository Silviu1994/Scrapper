extends Node3D

# Where the game opens: the truck in the desert, with Play, Settings and Quit. The game itself is built after Play.
const Settings := preload("res://scripts/systems/settings.gd")
const SettingsPage := preload("res://scripts/ui/settings_page.gd")
const FrameCounter := preload("res://scripts/ui/frame_counter.gd")
const Desert := preload("res://scripts/sites/desert.gd")
const LoadingScreen := preload("res://scripts/ui/loading_screen.gd")
const GAME := "res://scenes/plot.tscn"
const LOAD_SHARE := 0.12 # How far along the road the reading of the game's files takes the truck.
const LOGO := preload("res://data/materials/colony_salvage.png")

var play: Button
var options: Button
var quit: Button
var settings: SettingsPage
var menu: VBoxContainer

func _ready() -> void:
	# The test yard and its launcher go straight to the yard.
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--test-yard=") or argument.begins_with("--generated-house="):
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
	screen.add_child(settings)
	settings.setup(font, heavy)
	settings.closed.connect(_close_settings)
	settings.sound_requested.connect(_choose_sound)
	settings.changed.connect(_dress)
	_dress()
	var counter := FrameCounter.new()
	screen.add_child(counter)
	counter.setup(heavy)

# The loading screen is up before anything holds the game still. The scene is read on the side, so the truck drives meanwhile.
func _play() -> void:
	var screen := LoadingScreen.put_up(get_tree())
	await screen.show_now()
	ResourceLoader.load_threaded_request(GAME)
	var done := []
	while ResourceLoader.load_threaded_get_status(GAME, done) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await screen.step(LOAD_SHARE * done[0], true)
	get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(GAME))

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

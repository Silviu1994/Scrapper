extends "res://tests/play_fixture.gd"

# The title screen, the menu behind Esc and the settings they share. Only the test's own files are used.
const Settings := preload("res://scripts/systems/settings.gd")
const TITLE := "res://scenes/title.tscn"

var file := folder + "/settings.json"

func run() -> void:
	_sizes()
	_chips()
	_kept()
	await _title()
	restore()
	await process_frame
	_in_play()
	finish()

func _sizes() -> void:
	check(Settings.sizes_for(Vector2i(1920, 1080)) == [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)],
			"Only sizes that fit the screen are offered")
	check(Settings.sizes_for(Vector2i.ZERO) == Settings.SIZES, "A screen that can't be measured offers them all")
	Settings.size = Vector2i(1600, 900)
	check(is_equal_approx(Settings.share_of(Vector2i(2560, 1440)), 0.625) and Settings.share_of(Vector2i(1600, 900)) == 1.0
			and Settings.share_of(Vector2i(1280, 720)) == 1.0, "A larger window is drawn at the chosen size, a smaller one at its own")

func _chips() -> void:
	var card := RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
	check(["AMD Radeon 760M Graphics", "AMD Radeon(TM) Graphics", "Intel(R) UHD Graphics"].all(func(chip: String) -> bool:
		return Settings.weak_chip(card, chip)), "A chip inside the processor starts on Low, even when it is called a card")
	check(not ["AMD Radeon RX 7600", "NVIDIA GeForce RTX 4060", "Intel(R) Arc(TM) A770 Graphics"].any(func(chip: String) -> bool:
		return Settings.weak_chip(card, chip)), "A graphics card starts on High")

func _kept() -> void:
	Settings.path = file
	Settings.read()
	check(Settings.size == Settings.FIRST_SIZE and not Settings.full_screen, "With no file the first choices count")
	Settings.low = true
	Settings.size = Vector2i(1920, 1080)
	Settings.full_screen = true
	GameState.sound_choice = false
	check(Settings.save(), "Save the choices")
	Settings.low = false
	Settings.size = Settings.FIRST_SIZE
	Settings.full_screen = false
	GameState.sound_choice = true
	Settings.read()
	check(Settings.low and Settings.size == Vector2i(1920, 1080) and Settings.full_screen and not GameState.sound_choice,
			"Every choice comes back")
	GameState.sound_choice = true
	for broken: String in ["{", "[]", '{"graphics": 3, "resolution": [1], "full_screen": "yes", "sound": 1}']:
		var written := FileAccess.open(file, FileAccess.WRITE)
		written.store_string(broken)
		written.close()
		Settings.read()
		check(Settings.size == Settings.FIRST_SIZE and not Settings.full_screen and GameState.sound_choice,
				"A damaged file falls back to the first choices: " + broken)

func _title() -> void:
	check(ProjectSettings.get_setting("application/run/main_scene") == TITLE, "The game opens on the title screen")
	var title: Node = load(TITLE).instantiate()
	root.add_child(title)
	await process_frame
	var screen := root.get_visible_rect()
	check([title.play, title.options, title.quit].all(func(button: Button) -> bool:
		return button.is_visible_in_tree() and screen.encloses(button.get_global_rect())), "Play, Settings and Quit are on screen")
	title.options.pressed.emit()
	await process_frame
	check(title.settings.visible and not title.menu.visible, "Settings open over the title")
	check(title.settings.choices.values().all(func(row: Dictionary) -> bool: return row.values().all(
			func(button: Button) -> bool: return screen.encloses(button.get_global_rect()))), "Every choice is on screen")
	press_escape()
	check(not title.settings.visible and title.menu.visible, "Esc returns to the title")
	title.free()

func _in_play() -> void:
	var page: Control = game.hud.settings
	var drawn: Environment = game.get_node("World").environment
	press_escape()
	check(paused and game.hud.buttons.visible, "Esc opens the menu")
	game.hud.open_settings()
	check(page.visible and not game.hud.buttons.visible, "Settings open over the menu")
	page.choices.low[true].pressed.emit()
	check(Settings.low and not drawn.ssao_enabled and not drawn.ssil_enabled and root.msaa_3d == Viewport.MSAA_2X
			and page.choices.low[true].disabled, "Low leaves out the soft shadows at once")
	page.choices.low[false].pressed.emit()
	check(drawn.ssao_enabled and drawn.ssil_enabled and root.msaa_3d == Viewport.MSAA_4X, "High brings them back")
	page.choices.size[Vector2i(1280, 720)].pressed.emit()
	check(Settings.size == Vector2i(1280, 720) and page.choices.size[Vector2i(1280, 720)].disabled, "Pick a resolution")
	page.choices.sound[false].pressed.emit()
	check(not state.sound_enabled and page.choices.sound[false].disabled, "Turn the sound off")
	Settings.read()
	check(Settings.size == Vector2i(1280, 720) and not Settings.low and not GameState.sound_choice, "All of it is kept at once")
	page.choices.sound[true].pressed.emit()
	press_escape()
	check(paused and not page.visible and game.hud.buttons.visible, "Esc goes back to the menu")
	press_escape()
	check(not paused and not game.hud.buttons.visible, "Esc again goes on playing")

extends "res://tests/play_fixture.gd"

# The title screen, the menu behind Esc and the settings they share. Only the test's own files are used.
const Settings := preload("res://scripts/systems/settings.gd")
const TITLE := "res://scenes/title.tscn"
const FrameCounter := preload("res://scripts/ui/frame_counter.gd")

var file := folder + "/settings.json"

func run() -> void:
	_sizes()
	_chips()
	_kept()
	await _title()
	restore()
	await process_frame
	await _in_play()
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
	Settings.choose(true)
	Settings.shadows = Settings.Shadows.NEAR
	Settings.smoothing = Viewport.MSAA_2X
	Settings.limit = 30
	Settings.size = Vector2i(1920, 1080)
	Settings.full_screen = true
	Settings.frame_counter = true
	GameState.sound_choice = false
	check(Settings.save(), "Save the choices")
	Settings.choose(false)
	Settings.limit = 60
	Settings.size = Settings.FIRST_SIZE
	Settings.full_screen = false
	Settings.frame_counter = false
	GameState.sound_choice = true
	Settings.read()
	check(Settings.shadows == Settings.Shadows.NEAR and Settings.smoothing == Viewport.MSAA_2X and Settings.limit == 30
			and not Settings.corners and not Settings.glow and Settings.graphics().is_empty() and Settings.size == Vector2i(1920, 1080) and Settings.full_screen and Settings.frame_counter and not GameState.sound_choice,
			"Every choice comes back")
	GameState.sound_choice = true
	for broken: String in ["{", "[]", '{"version": 2, "shadows": 9, "smoothing": "a", "limit": 1000, "corners": 1, "glow": [], "resolution": [1], "full_screen": "yes", "frame_counter": 1, "sound": 1}']:
		var written := FileAccess.open(file, FileAccess.WRITE)
		written.store_string(broken)
		written.close()
		Settings.read()
		check(Settings.size == Settings.FIRST_SIZE and not Settings.full_screen and not Settings.frame_counter and GameState.sound_choice
				and Settings.graphics() in ["low", "high"] and Settings.limit == 60,
				"A damaged file falls back to the first choices: " + broken)

	var old := FileAccess.open(file, FileAccess.WRITE)
	old.store_string('{"version": 1, "graphics": "high", "full_screen": true}')
	old.close()
	Settings.read()
	check(not Settings.full_screen and not FileAccess.file_exists(file) and FileAccess.file_exists(file + ".old"), "An older file is put aside")

	for version: String in ['"2"', "[2]", "{}", "true"]:
		DirAccess.remove_absolute(file + ".old")
		var odd := FileAccess.open(file, FileAccess.WRITE)
		odd.store_string('{"version": %s, "full_screen": true}' % version)
		odd.close()
		Settings.read()
		check(not Settings.full_screen and not FileAccess.file_exists(file) and FileAccess.file_exists(file + ".old"),
				"An odd version is put aside: " + version)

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
	await _title_counter()

func _title_counter() -> void:
	Settings.frame_counter = true
	var title: Node = load(TITLE).instantiate()
	root.add_child(title)
	await process_frame
	await process_frame
	var counter: Label = title.get_node("Layer").find_children("*", "Label", true, false).filter(
			func(label: Node) -> bool: return label.get_script() == FrameCounter)[0]
	var shown := counter.get_global_rect()
	var screen := root.get_visible_rect()
	check(counter.is_visible_in_tree() and screen.encloses(shown) and absf(shown.get_center().x - screen.get_center().x) <= 1.0,
			"The title's frame counter is at the top middle, wholly on screen: " + str(shown))
	title.free()
	Settings.frame_counter = false

func _counter(page: Control) -> void:
	var counter: Label = game.frame_counter
	counter._process(0)
	check(not counter.visible, "The frame counter starts hidden")
	page.choices.frame_counter[true].pressed.emit()
	counter._process(0)
	check(counter.is_visible_in_tree() and page.choices.frame_counter[true].disabled, "Switch it on")
	counter.text = ""
	await process_frame
	await process_frame
	check(counter.text == "%d FPS" % Engine.get_frames_per_second(), "It fills itself in with the current frame rate: " + counter.text)
	check(counter.get_global_rect().end.y <= 34, "It stays above the panels")
	game.hud.hide()
	check(counter.is_visible_in_tree(), "It stays on at the wheel, where the HUD is hidden")
	game.hud.show()
	Settings.read()
	check(Settings.frame_counter, "That is kept")
	page.choices.frame_counter[false].pressed.emit()
	counter._process(0)
	check(not counter.visible, "Switch it off")

# From Low, each effect comes on by itself.
func _effects(page: Control, drawn: Environment, sun: DirectionalLight3D) -> void:
	page.choices.shadows[Settings.Shadows.NEAR].pressed.emit()
	var near := sun.directional_shadow_max_distance
	check(sun.shadow_enabled and not drawn.ssao_enabled and not drawn.glow_enabled and root.msaa_3d == Viewport.MSAA_DISABLED,
			"Shadows come on alone")
	check(not page.choices.graphics.low.disabled and not page.choices.graphics.high.disabled, "A mix of one's own is neither Low nor High")
	page.choices.shadows[Settings.Shadows.FAR].pressed.emit()
	check(sun.directional_shadow_max_distance > near, "Far shadows reach further than near ones")
	page.choices.shadows[Settings.Shadows.OFF].pressed.emit()
	check(not sun.shadow_enabled and page.choices.graphics.low.disabled, "Shadows go off alone")
	page.choices.corners[true].pressed.emit()
	check(drawn.ssao_enabled and drawn.ssil_enabled and not sun.shadow_enabled and not drawn.glow_enabled, "Corner shading alone")
	page.choices.glow[true].pressed.emit()
	page.choices.corners[false].pressed.emit()
	check(drawn.glow_enabled and not drawn.ssao_enabled and not drawn.ssil_enabled, "Glow alone")
	page.choices.smoothing[Viewport.MSAA_2X].pressed.emit()
	check(root.msaa_3d == Viewport.MSAA_2X, "Edges alone")
	page.choices.limit[30].pressed.emit()
	check(Engine.max_fps == 30 and page.choices.limit[30].disabled, "The frame limit can be 30")
	page.choices.limit[60].pressed.emit()
	check(Engine.max_fps == 60, "And 60 again")

func _in_play() -> void:
	var page: Control = game.hud.settings
	var drawn: Environment = game.get_node("World").environment
	var sun: DirectionalLight3D = game.get_node("Sun")
	press_escape()
	check(paused and game.hud.buttons.visible, "Esc opens the menu")
	game.hud.open_settings()
	check(page.visible and not game.hud.buttons.visible, "Settings open over the menu")
	page.choices.graphics.low.pressed.emit()
	check(Settings.graphics() == "low" and not drawn.ssao_enabled and not drawn.ssil_enabled and not drawn.glow_enabled and not sun.shadow_enabled
			and root.msaa_3d == Viewport.MSAA_DISABLED and page.choices.graphics.low.disabled, "Low leaves out every shadow and effect at once")
	_effects(page, drawn, sun)
	page.choices.graphics.high.pressed.emit()
	check(drawn.ssao_enabled and drawn.ssil_enabled and drawn.glow_enabled and sun.shadow_enabled and root.msaa_3d == Viewport.MSAA_4X, "High brings them back")
	page.choices.size[Vector2i(1280, 720)].pressed.emit()
	check(Settings.size == Vector2i(1280, 720) and page.choices.size[Vector2i(1280, 720)].disabled, "Pick a resolution")
	await _counter(page)
	page.choices.sound[false].pressed.emit()
	check(not state.sound_enabled and page.choices.sound[false].disabled, "Turn the sound off")
	Settings.read()
	check(Settings.size == Vector2i(1280, 720) and Settings.graphics() == "high" and not GameState.sound_choice, "All of it is kept at once")
	page.choices.sound[true].pressed.emit()
	press_escape()
	check(paused and not page.visible and game.hud.buttons.visible, "Esc goes back to the menu")
	press_escape()
	check(not paused and not game.hud.buttons.visible, "Esc again goes on playing")

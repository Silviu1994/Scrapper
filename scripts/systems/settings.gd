extends RefCounted

# What the player chose on the settings page: the picture's size, the window, how much is drawn and the sound.
# Kept in a file of its own, apart from the game's saves.
const SafeFile := preload("res://scripts/systems/safe_file.gd")
const PATH := "user://settings.json"
const VERSION := 1
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080),
		Vector2i(2560, 1440), Vector2i(3840, 2160)]
const FIRST_SIZE := Vector2i(1600, 900)

static var path := "" # Empty: nothing is read or written, as in the tests.
static var low := false
static var size := FIRST_SIZE
static var full_screen := false

# Once in a launch, by whichever scene opens first.
static func start(file: String) -> void:
	if path:
		return
	path = file
	read()
	apply()

static func read() -> void:
	low = weak_chip(RenderingServer.get_video_adapter_type(), RenderingServer.get_video_adapter_name())
	size = FIRST_SIZE
	full_screen = false
	var text := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	var json := JSON.new()
	if text.is_empty() or json.parse(text) != OK or not json.data is Dictionary:
		return
	var kept: Dictionary = json.data
	if kept.get("graphics") in ["low", "high"]:
		low = kept.graphics == "low"
	for choice in SIZES:
		if str(kept.get("resolution")) == "%dx%d" % [choice.x, choice.y]:
			size = choice
	if kept.get("full_screen") is bool:
		full_screen = kept.full_screen
	if kept.get("sound") is bool:
		GameState.sound_choice = kept.sound

static func save() -> bool:
	if path.is_empty():
		return false
	return SafeFile.write(path, JSON.stringify({"version": VERSION, "graphics": "low" if low else "high",
			"resolution": "%dx%d" % [size.x, size.y], "full_screen": full_screen, "sound": GameState.sound_choice}, "\t"))

# A graphics chip inside the processor can't keep up with High. Direct3D calls some of them separate cards,
# so the name counts too: "AMD Radeon 760M Graphics" is inside, "AMD Radeon RX 7600" and "Intel Arc A770 Graphics" are cards.
static func weak_chip(type: int, chip: String) -> bool:
	if type == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		return true
	return chip.strip_edges().ends_with("Graphics") and RegEx.create_from_string("Arc.* [AB]\\d{3}").search(chip) == null

# The sizes this screen can show. A screen that can't be measured offers them all.
static func sizes_for(screen: Vector2i) -> Array[Vector2i]:
	var fitting := SIZES.filter(func(choice: Vector2i) -> bool: return choice.x <= screen.x and choice.y <= screen.y)
	return fitting if fitting else SIZES

# The window first, then what is drawn in it.
static func apply() -> void:
	var window := (Engine.get_main_loop() as SceneTree).root
	if not window.size_changed.is_connected(fit):
		window.size_changed.connect(fit)
	if full_screen:
		window.mode = Window.MODE_FULLSCREEN
	else:
		window.mode = Window.MODE_WINDOWED
		var room := DisplayServer.screen_get_usable_rect(window.current_screen).size
		if size.x < room.x and size.y < room.y:
			window.size = size
			window.move_to_center()
		elif room.x > 0:
			window.mode = Window.MODE_MAXIMIZED
	fit()

# A window larger than the chosen size is drawn at that size and sharpened. The text on top stays crisp.
static func fit() -> void:
	var window := (Engine.get_main_loop() as SceneTree).root
	var share := share_of(window.size)
	window.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if share < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	window.scaling_3d_scale = share
	window.msaa_3d = Viewport.MSAA_2X if low else Viewport.MSAA_4X

static func share_of(shown: Vector2i) -> float:
	return clampf(float(size.y) / maxi(shown.y, 1), 0.25, 1.0)

# The two soft shadings in corners cost the most of all effects.
static func dress(environment: Environment) -> void:
	environment.ssao_enabled = not low
	environment.ssil_enabled = not low

extends RefCounted

# What the player chose on the settings page: the picture, HUD, frame counter and sound.
# Kept in a file of its own, apart from the game's saves.
const SafeFile := preload("res://scripts/systems/safe_file.gd")
const PATH := "user://settings.json"
const VERSION := 2
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080),
		Vector2i(2560, 1440), Vector2i(3840, 2160)]
const FIRST_SIZE := Vector2i(1600, 900)
const HUD_SIZES: Array[int] = [80, 100, 120]
const FIRST_HUD_SIZE := 100
enum Shadows { OFF, NEAR, FAR }
# How far from the player the sun casts shadows, in metres, and how fine they are.
const REACH: Array[float] = [0.0, 20.0, 55.0]
const FINENESS: Array[int] = [2048, 2048, 4096]
const SMOOTHINGS: Array[int] = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
const LIMITS: Array[int] = [30, 60, 0] # 0 is unlimited, only by the player's choice: the other two keep a laptop from drawing too much power.

static var path := "" # Empty: nothing is read or written, as in the tests.
static var shadows: int = Shadows.FAR
static var corners := true
static var glow := true
static var smoothing: int = Viewport.MSAA_4X
static var limit := 60
static var size := FIRST_SIZE
static var full_screen := false
static var frame_counter := false
static var hud_size := FIRST_HUD_SIZE

# Once in a launch, by whichever scene opens first.
static func start(file: String) -> void:
	if path:
		return
	path = file
	read()
	apply()

static func read() -> void:
	choose(weak_chip(RenderingServer.get_video_adapter_type(), RenderingServer.get_video_adapter_name()))
	limit = 60
	size = FIRST_SIZE
	full_screen = false
	frame_counter = false
	hud_size = FIRST_HUD_SIZE
	var text := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	var json := JSON.new()
	if text.is_empty() or json.parse(text) != OK or not json.data is Dictionary:
		return
	var kept: Dictionary = json.data
	var version: Variant = kept.get("version")
	if not version is float or version != VERSION:
		SafeFile.set_aside(path)
		return
	shadows = _one_of(kept.get("shadows"), Shadows.values(), shadows)
	smoothing = _one_of(kept.get("smoothing"), SMOOTHINGS, smoothing)
	limit = _one_of(kept.get("limit"), LIMITS, limit)
	hud_size = _one_of(kept.get("hud_size"), HUD_SIZES, hud_size)
	if kept.get("corners") is bool:
		corners = kept.corners
	if kept.get("glow") is bool:
		glow = kept.glow
	for choice in SIZES:
		if str(kept.get("resolution")) == "%dx%d" % [choice.x, choice.y]:
			size = choice
	if kept.get("full_screen") is bool:
		full_screen = kept.full_screen
	if kept.get("frame_counter") is bool:
		frame_counter = kept.frame_counter
	if kept.get("sound") is bool:
		GameState.sound_choice = kept.sound

static func save() -> bool:
	if path.is_empty():
		return false
	return SafeFile.write(path, JSON.stringify({"version": VERSION, "shadows": shadows, "corners": corners,
			"glow": glow, "smoothing": smoothing, "limit": limit,
			"resolution": "%dx%d" % [size.x, size.y], "full_screen": full_screen,
			"frame_counter": frame_counter, "hud_size": hud_size, "sound": GameState.sound_choice}, "\t"))

# A file holds numbers as fractions, and may hold anything.
static func _one_of(kept: Variant, allowed: Array, otherwise: int) -> int:
	return int(kept) if kept is float and kept in allowed.map(func(value: int) -> float: return value) else otherwise

# Low is for weak computers: no shadows and no effects. High is all of them. Each can be changed by itself afterwards.
static func choose(low: bool) -> void:
	shadows = Shadows.OFF if low else Shadows.FAR
	corners = not low
	glow = not low
	smoothing = Viewport.MSAA_DISABLED if low else Viewport.MSAA_4X

# "low", "high", or empty when the player mixed their own.
static func graphics() -> String:
	if shadows == Shadows.OFF and not corners and not glow and smoothing == Viewport.MSAA_DISABLED:
		return "low"
	if shadows == Shadows.FAR and corners and glow and smoothing == Viewport.MSAA_4X:
		return "high"
	return ""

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
	window.msaa_3d = smoothing as Viewport.MSAA
	Engine.max_fps = limit
	# The screen's own rate holds the game back too.
	var vsync := vsync_for(limit)
	if DisplayServer.window_get_vsync_mode() != vsync:
		DisplayServer.window_set_vsync_mode(vsync)

static func vsync_for(cap: int) -> DisplayServer.VSyncMode:
	return DisplayServer.VSYNC_DISABLED if cap == 0 else DisplayServer.VSYNC_ENABLED

static func share_of(shown: Vector2i) -> float:
	return clampf(float(size.y) / maxi(shown.y, 1), 0.25, 1.0)

static func dress(environment: Environment, sun: DirectionalLight3D) -> void:
	environment.ssao_enabled = corners
	environment.ssil_enabled = corners
	environment.glow_enabled = glow
	shade(sun)

# The dearest of all: far shadows make six times as much to draw in the street.
static func shade(sun: DirectionalLight3D) -> void:
	sun.shadow_enabled = shadows != Shadows.OFF
	if sun.shadow_enabled:
		sun.directional_shadow_max_distance = REACH[shadows]
		RenderingServer.directional_shadow_atlas_set_size(FINENESS[shadows], true)

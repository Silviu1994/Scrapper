extends SceneTree
const DIR := "OLDPC-TEMP/new/sheettest/"
var game: Node
var files := DIR + "tmp-%d" % Time.get_ticks_usec()

func _initialize() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _size(size: Vector2i) -> void:
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	root.position = Vector2i.ZERO
	root.size = size
	await _frames(8)

func _shot(name: String) -> void:
	await _frames(8)
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(DIR + name + ".png")
	print("SHOT ", DIR + name + ".png  ", image.get_size())

func _open(map: String = "") -> void:
	if game:
		game.free()
		await process_frame
	paused = false
	game = load("res://scenes/plot.tscn").instantiate()
	game.interactive = false
	game.new_game = true
	game.plot_path = files + ".plot"
	game.save_path = files + ".sol"
	if map:
		game.opens_on = load(map)
	root.add_child(game)
	current_scene = game
	game.player.set_physics_process(false)
	await physics_frame
	await physics_frame
	await _frames(3)

func _key(code: int, uni := 0, shift := false, ctrl := false) -> void:
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.unicode = uni if down else 0
		key.shift_pressed = shift
		key.ctrl_pressed = ctrl
		key.pressed = down
		root.push_input(key)

func _type(text: String) -> void:
	for letter in text:
		_key(OS.find_keycode_from_string(letter.to_upper()), letter.unicode_at(0))
	await _frames(2)

func _click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	await process_frame
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.global_position = at
		ev.pressed = down
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(ev, true)
		await _frames(4)

func _state(what: String) -> void:
	var s = game.sheet
	print("STATE ", what, " | visible=", s.visible, " paused=", paused, " signed=", PlayerName.signed(), " name='", PlayerName.current(),
		"' field='", s.field.text, "' editing=", s.field.is_editing(), " focus=", root.gui_get_focus_owner(), " caret=", s.field.caret_column,
		" px=", s.field.get_theme_font_size("font_size"))

func _from(eye: Vector3, at: Vector3, name: String) -> void:
	var cab: Node3D = game.badge.get_parent().get_parent()
	var player: FirstPersonController = game.player
	player.global_position = cab.to_global(eye) - player.eyes.position
	await physics_frame
	var offset := cab.to_global(at) - player.eyes.global_position
	player.rotation.y = atan2(-offset.x, -offset.z)
	player.eyes.rotation.x = asin(offset.normalized().y)
	await physics_frame
	player.tool.scan(0)
	print("STATE ", name, " aim=", player.tool.target)
	await _shot(name)

func _badge_views(tag: String) -> void:
	var dash: float = load("res://scripts/factory/cabin.gd").DASH
	var badge: Vector3 = game.badge.get_parent().get_parent().to_local(game.badge.global_position)
	var seat := Vector3(0.74, 1.25, dash - 0.75)
	await _from(seat, Vector3(0.74, 0.95, dash), "badge_" + tag + "_seat_ahead")
	await _from(seat, badge, "badge_" + tag + "_seat_look")
	await _from(badge + Vector3(0, 0.12, -0.45), badge, "badge_" + tag + "_close")

func _run() -> void:
	var longest := "Alexandru-Ștefan Ţîţ"
	await _size(Vector2i(1600, 900))
	PlayerName.forget()
	await _open()
	_state("start")
	await _shot("sheet_empty_900")
	await _type("Ionuț Gîrjă")
	_state("typed normal")
	await _shot("sheet_normal_900")
	# click on the paper beside the line, then type
	await _click(game.sheet.rows["You owe"].get_global_rect().get_center())
	await _type("x")
	_state("after click on paper, typed x")
	await _click(Vector2(30, 30))
	await _type("y")
	_state("after click on shade, typed y")
	for code in [KEY_TAB, KEY_UP, KEY_DOWN, KEY_PAGEUP]:
		_key(code)
	await _frames(3)
	_key(KEY_TAB, 0, true)
	await _type("z")
	_state("after tab/arrows/shift-tab, typed z")
	game.sheet.field.text = longest
	game.sheet._typed(longest)
	game.sheet.field.caret_column = 20
	await _shot("sheet_longest_900")
	game.sheet.field.text = "WWWWWWWWWWWWWWWWWWWW"
	game.sheet._typed(game.sheet.field.text)
	await _shot("sheet_widest_900")
	# pasting: same truncation LineEdit.paste_text uses
	for pasted in ["   Maria Magdalena Popescu   ", "No. 1234567890123456 Ana", "Ana\nMaria", "李小龙 Иван 🙂"]:
		game.sheet.field.clear()
		game.sheet.field.insert_text_at_caret(pasted)
		game.sheet._typed(game.sheet.field.text)
		print("PASTE ", pasted.c_escape(), " -> '", game.sheet.field.text, "' caret ", game.sheet.field.caret_column)
	# Esc menu
	_key(KEY_ESCAPE)
	await _frames(3)
	_state("menu")
	await _shot("sheet_esc_menu_900")
	_key(KEY_ENTER)
	_key(KEY_SPACE)
	await _frames(3)
	_state("menu then enter/space")
	if not game.sheet.visible:
		_key(KEY_ESCAPE)
	await _frames(3)
	_state("back")
	# refused?  only spaces, then the mouse
	game.sheet.field.text = "     "
	await _shot("sheet_spaces_900")
	await _click(game.sheet.button.get_global_rect().get_center())
	_state("mouse click Sign with spaces only")
	await _shot("after_sign_no_name_900")
	await _badge_views("noname")

	# 1920x1080, signing by mouse with a normal name
	PlayerName.forget()
	await _size(Vector2i(1920, 1080))
	await _open()
	await _shot("sheet_empty_1080")
	await _type("Ionuț Gîrjă")
	await _shot("sheet_normal_1080")
	game.sheet.field.text = longest
	game.sheet._typed(longest)
	await _shot("sheet_longest_1080")
	game.sheet.field.clear()
	await _type("Ionuț Gîrjă")
	await _click(game.sheet.button.get_global_rect().get_center())
	_state("mouse click Sign normal")

	# badge and renaming at the depot
	await _size(Vector2i(1600, 900))
	await _open("res://data/maps/sol_yard.tres")
	_state("depot")
	await _badge_views("normal")
	var dash: float = load("res://scripts/factory/cabin.gd").DASH
	var badge: Vector3 = game.badge.get_parent().get_parent().to_local(game.badge.global_position)
	print("STATE badge in cab ", badge, " dash ", dash)
	await _from(Vector3(0.3, 1.65, dash - 1.25), badge, "badge_normal_standing_aisle")
	await _from(Vector3(0.0, 1.65, dash - 2.3), Vector3(0.3, 1.0, dash), "badge_normal_aisle_wide")
	await _from(Vector3(1.6, 1.15, dash - 0.55), badge, "badge_normal_side")
	await _from(Vector3(0.74, 1.25, dash - 0.75), badge, "badge_normal_card")
	_key(KEY_E)
	await _frames(3)
	_state("E on badge")
	if not game.sheet.visible:
		game.use_station(game.badge)
		await _frames(3)
		_state("use_station badge")
	await _shot("sheet_rename_900")
	await _type("Bo")
	_key(KEY_ESCAPE)
	await _frames(3)
	_state("rename then esc")
	game.use_station(game.badge)
	await _frames(3)
	await _type(longest)
	_key(KEY_ENTER)
	await _frames(3)
	_state("renamed longest")
	await _badge_views("longest")
	game.booth_screen.open(game.save)
	game.booth_screen._turn_to(game.booth_screen.bill_page)
	game.hud.hide()
	await _shot("bill_longest_900")
	game.booth_screen.hide()
	game.hud.show()
	paused = false
	game.use_station(game.badge)
	await _frames(3)
	await _type("WWWWWWWWWWWWWWWWWWWW")
	_key(KEY_ENTER)
	await _frames(3)
	await _badge_views("widest")
	for ext in [".sol", ".plot"]:
		DirAccess.remove_absolute(files + ext)
	quit()

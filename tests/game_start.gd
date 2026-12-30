extends "res://tests/play_fixture.gd"

# The start of a game: the contract sheet, the name signed on it and kept in the save, and the name on
# the ID badge and on the bill. Only the test's own files are used.
const Layout := preload("res://scripts/factory/truck_layout.gd")
const Cabin := preload("res://scripts/factory/cabin.gd")
const LETTERS := "șțăâîȘȚĂÂÎşţŞŢ"
const LONGEST := "WWWWWWWWWWWWWWWWWWWW"

var sol := folder + "/sol.json"

func _initialize() -> void:
	node_added.connect(func(node: Node):
		if node.scene_file_path == PLOT.resource_path:
			node.interactive = false
			node.new_game = true
			node.plot_path = slot
			node.save_path = sol)
	super()

func run() -> void:
	_letters()
	_names()
	await _signing()
	await _asked_once_and_renamed()
	finish()

# Read from the font files, with no borrowing from other fonts.
func _letters() -> void:
	for family: String in SalvageHUD.FONTS + ([AgreementSheet.HANDWRITING] as Array[String]):
		var at := OS.get_system_font_path(family)
		var file := FontFile.new()
		var missing := LETTERS
		if at and file.load_dynamic_font(at) == OK:
			file.allow_system_fallback = false
			missing = ""
			for letter in LETTERS:
				if not file.has_char(letter.unicode_at(0)):
					missing += letter
		check(missing.is_empty(), "%s has every letter %s" % [family, missing])

func _names() -> void:
	for row: Array in [["", "Contractor"], ["     ", "Contractor"], ["123 456", "Contractor"], ["  Ana 7  ", "Ana"],
			["Jean-Luc O'Neil", "Jean-Luc O'Neil"], ["abcdefghijklmnopqrst", "abcdefghijklmnopqrst"],
			["abcdefghijklmnopqrstu", "abcdefghijklmnopqrst"], [LETTERS, LETTERS],
			["   Maria Magdalena Popescu   ", "Maria Magdalena Pope"], ["Ana    Pop", "Ana Pop"]]:
		PlayerName.sign_as(row[0])
		check(PlayerName.current() == row[1], "\"%s\" signs as \"%s\", got \"%s\"" % [row[0], row[1], PlayerName.current()])
	PlayerName.forget()

func _open() -> void:
	paused = false
	await restore(true)
	current_scene = game

func _type(text: String) -> void:
	for letter in text:
		var key := InputEventKey.new()
		key.unicode = letter.unicode_at(0)
		key.keycode = OS.find_keycode_from_string(letter.to_upper())
		key.physical_keycode = key.keycode
		key.pressed = true
		root.push_input(key)
	# The line reports a change at the end of the frame.
	await process_frame

func _key(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	root.push_input(key)

# A real press and release of the mouse.
func _click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.global_position = at
		click.pressed = down
		root.push_input(click, true)
		await process_frame

# What the field does on a paste, without touching the computer's clipboard.
func _paste(text: String) -> String:
	var field: LineEdit = game.sheet.field
	field.clear()
	game.sheet._typed("")
	field.insert_text_at_caret(text)
	field.text_changed.emit(field.text)
	return field.text

func _badge_name() -> String:
	return game.badge.name_label.text

func _signing() -> void:
	await _open()
	var sheet: AgreementSheet = game.sheet
	check(sheet.visible and paused and not PlayerName.signed(), "A new game opens on the unsigned sheet")
	await process_frame
	check(sheet.button.get_global_rect().end.y <= root.get_visible_rect().size.y, "The whole sheet is on screen")
	check(sheet.rows["You owe"].text == "750 credits" and sheet.rows["Mobile workshop"].text == "600", "It owes the bill")
	var at := player.global_position
	for code: Key in [KEY_V, KEY_E, KEY_G, KEY_F, KEY_F6, KEY_W, KEY_1]:
		_key(code)
	check(sheet.visible and paused and player.global_position == at and not game.editor.visible
			and not game.hud.buttons.visible, "No key does anything in the game")
	sheet.field.text = ""
	await _type("Ion7")
	check(sheet.field.text == "Ion", "Typing writes on the line, digits are not typed: " + sheet.field.text)
	_key(KEY_ESCAPE)
	check(not sheet.visible and paused and game.hud.buttons.visible and not PlayerName.signed(),
			"Esc opens the menu and does not sign")
	_key(KEY_ESCAPE)
	check(sheet.visible and paused and sheet.field.text == "Ion", "Esc again returns to the sheet, the text kept")
	_key(KEY_ESCAPE)
	game.hud.resume_requested.emit()
	check(sheet.visible and paused, "So does Resume")

	await _open()
	sheet = game.sheet
	check(sheet.visible and sheet.field.text.is_empty(), "Left unsigned, the sheet comes again")
	await _type(LETTERS)
	check(sheet.field.text == LETTERS, "The accented letters can be typed: " + sheet.field.text)
	_key(KEY_ENTER)
	check(not sheet.visible and not paused and PlayerName.current() == LETTERS, "Enter signs")
	check(_badge_name() == LETTERS, "The badge shows the name")
	var bill := _bill()
	check(bill.made_out.text.ends_with(LETTERS), "The bill is made out to the name")
	bill.free()

	await _open()
	check(not game.sheet.visible and not paused and _badge_name() == LETTERS, "A new scene does not ask again")

	var kept := SolSave.new(sol)
	kept.read()
	check(kept.player_name() == LETTERS, "The name is in the save at once: " + kept.player_name())

	DirAccess.remove_absolute(sol)
	await _open()
	await _type("Ana   Pop")
	check(game.sheet.field.text == "Ana Pop", "Two spaces in a row are one: " + game.sheet.field.text)
	# The first name is rewritten: the space before the last one stays while there is nothing before it.
	game.sheet.field.text = " Pop"
	game.sheet._typed(" Pop")
	game.sheet.field.caret_column = 0
	await _type("Dan")
	check(game.sheet.field.text == "Dan Pop", "A first name can be rewritten: " + game.sheet.field.text)
	game.sheet.field.clear()
	game.sheet._typed("")
	await _type(LONGEST + "W")
	check(game.sheet.field.text == LONGEST, "No more than 20 letters are typed")
	var written: int = game.sheet.field.get_theme_font_size("font_size")
	check(game.sheet.handwriting.get_string_size(LONGEST, HORIZONTAL_ALIGNMENT_LEFT, -1, written).x
			<= AgreementSheet.NAME_WIDTH, "The longest name fits on the signature line")
	# A letter more in the middle of a full line is refused, not pushing the last one off.
	game.sheet.field.caret_column = 3
	await _type("x")
	check(game.sheet.field.text == LONGEST and game.sheet.field.caret_column == 3, "A full line takes no more")
	for row: Array in [["   Maria Magdalena Popescu   ", " Maria Magdalena Pope"], ["No. 1234567890123456 Ana", "No Ana"]]:
		var pasted := _paste(row[0])
		check(pasted == row[1], "Pasting \"%s\" writes \"%s\", got \"%s\"" % [row[0], row[1], pasted])
	_paste(LONGEST)
	await _click(game.sheet.button.get_global_rect().get_center())
	check(not game.sheet.visible and PlayerName.current() == LONGEST, "A click on the button signs")
	var badge: IdBadge = game.badge
	check(badge.font.get_string_size(LONGEST, HORIZONTAL_ALIGNMENT_LEFT, -1, IdBadge.PIXELS).x
			* badge.name_label.pixel_size <= IdBadge.SIZE.x, "The longest name fits on the badge")
	var long_bill := _bill()
	await process_frame
	check(long_bill.made_out.size.x <= BillPage.WIDTH - 48, "The longest name fits on the bill")
	long_bill.free()

# The bill as the truck's screen shows it, made out from the game's save. The seat has its pages only in
# the depot.
func _bill() -> BillPage:
	var page := BillPage.new()
	root.add_child(page)
	page.setup(game.hud.font, game.hud.heavy)
	page.refresh(game.save)
	return page

# A save with a finished job and no name: asked once, at the depot, where the badge renames.
func _asked_once_and_renamed() -> void:
	var before := SolSave.new(sol)
	before.credits = 90
	check(before.finish("One house", 3, [] as Array[Dictionary], 3, 2).is_empty() and before.sell_all().is_empty(),
			"Save a finished job")
	var owned := before.credits
	await _open()
	check(game.sheet.visible and line.contract == null and game.map.market, "A finished job with no name is asked")
	await _type("Ana")
	_key(KEY_ENTER)
	check(game.save.credits == owned and game.save.paid == before.paid and line.contract == null,
			"Signing keeps the credits and what was paid")

	game._stand_up()
	var badge: IdBadge = game.badge
	var cab: Node3D = badge.get_parent().get_parent()
	var middle := cab.to_local(badge.global_position)
	# The wheel and the dial end at x 0.99, and the wheel stands nearer the driver than the badge.
	check(middle.x - IdBadge.SIZE.x * 0.5 > 1.1, "The badge is clear of the wheel and the dial")
	for row: Array in [["from the seat", Vector3(0.74, 1.25, Cabin.DASH - 0.75)],
			["from the aisle", Vector3(0.1, 1.65, Cabin.DASH - 1.6)]]:
		player.global_position = cab.to_global(row[1]) - player.eyes.position
		await physics_frame
		look(badge.global_position)
		check(tool.target == badge, "The badge is seen and aimed at %s" % row[0])
	press_e()
	var sheet: AgreementSheet = game.sheet
	check(sheet.visible and paused and sheet.field.text == "Ana", "E on the badge opens the sheet with the name")
	await _type("Bo")
	_key(KEY_ESCAPE)
	check(not sheet.visible and not paused and PlayerName.current() == "Ana", "Esc leaves the name as it was")
	look(badge.global_position)
	press_e()
	await _type("Maria")
	_key(KEY_ENTER)
	check(PlayerName.current() == "Maria" and _badge_name() == "Maria" and not paused, "Signing again renames")

	# During a job the badge is only seen.
	DirAccess.remove_absolute(sol)
	await _open()
	check(line.contract != null and game.badge.collision_layer == 0, "During a job the badge answers nothing")

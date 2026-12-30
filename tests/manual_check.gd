extends RefCounted

const Manual := preload("res://scripts/ui/mechanic_manual.gd")
const Catalog := preload("res://scripts/ui/manual_catalog.gd")
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const WASHER := "device_1"

static func run(test: SceneTree) -> void:
	var layout := PlotLayout.new()
	layout.floor_devices[WASHER] = {"key": "washer", "x": -190, "z": -780, "turn": 2}
	test.check(layout.save(test.slot).is_empty(), "Stage the washer for the manual")
	await test.restore()
	var manual: Manual = test.game.manual
	test.check(test.sight(WASHER + "/top"), "Aim at the actual washer before opening the manual")
	var old_catalog: Dictionary = test.line.catalog.duplicate(true)
	var old_bolts: Dictionary = test.line.bolts.duplicate(true)
	var old_save := FileAccess.get_file_as_bytes(test.slot)
	test.tool.trigger = true
	_press(test, KEY_M)
	test.check(manual.visible and test.paused and not test.game.hud.visible and not test.tool.trigger
		and manual.key == "washer", "M pauses, stops work and opens the aimed washer")
	if not manual.visible:
		return
	var library := manual.catalog
	var expected := Devices.KEYS.filter(func(id: String) -> bool: return id not in Devices.VEHICLES)
	expected.append_array(["indoor_ac", "cupboard"])
	test.check(library.entries.size() == expected.size() and expected.all(func(id: String) -> bool: return library.entries.has(id)),
		"Manual covers the device catalog and the two wall fittings")
	test.check(manual._sections.keys() == ["Appliances", "Furniture"]
		and (library.search("", "Appliances") + library.search("", "Furniture")).size() == expected.size()
		and library.search("", "Appliances").has("indoor_ac") and library.search("", "Furniture").has("cupboard"),
		"The physical book has exactly two sections with complete catalog coverage")
	var pages := _opening_pages(library)
	test.check(_on_page(manual, pages["washer"]), "The aimed washer opens on its catalog page")
	manual._index_tab.pressed.emit()
	test.check(manual.index.item_count == library.search("", "Appliances").size() and manual.index.get_selected_items().size() == 1
		and manual.index.get_item_metadata(manual.index.get_selected_items()[0]) == "washer",
		"The appliance index selects the aimed washer")
	test.check(_index_pages(manual, library.search("", "Appliances"), pages) and manual._right_folio.text == "Index",
		"Every appliance row shows its opening page in alphabetical order")
	await test.process_frame
	await test.process_frame
	test.check(_selected_index_visible(manual.index), "The aimed equipment row is visible inside the index")
	await _picture(test, "00-equipment-index")
	manual._sections["Furniture"].pressed.emit()
	test.check(manual.index.item_count == library.search("", "Furniture").size()
		and manual._sections["Furniture"].button_pressed and not manual._sections["Appliances"].button_pressed,
		"The Furniture section opens its own list and updates the active tab")
	test.check(_index_pages(manual, library.search("", "Furniture"), pages),
		"Furniture pages continue after the appliances and appear in alphabetical order")
	var first_furniture: String = manual.index.get_item_metadata(0)
	manual.index.item_selected.emit(0)
	test.check(manual.key == first_furniture and manual.mode == "overview" and _on_page(manual, pages[first_furniture]),
		"The furniture row opens the overview at its listed page")
	manual._index_tab.pressed.emit()
	manual._sections["Appliances"].pressed.emit()
	test.check(manual.index.item_count == library.search("", "Appliances").size(),
		"The Appliances tab returns to its own list")
	manual.index.item_selected.emit(0)
	test.check(manual.mode == "overview" and _on_page(manual, 1) and manual._previous.disabled,
		"The first appliance opens at page 001")
	manual._next.pressed.emit()
	test.check(manual.mode == "steps" and manual.step == 0 and _on_page(manual, 2),
		"Start turns from page 001 to the first removal step on page 002")
	await _picture(test, "05-page-002")
	test.check(manual.illustration.view.find_world_3d() != test.game.get_world_3d(),
		"Illustrations render in a separate world")
	for id: String in expected:
		var entry: Dictionary = library.entries[id]
		test.check(_complete(entry), "%s has each part in working dependency order" % entry.title)
		if not test.pictures:
			manual.select_entry(id)
			test.check(_on_page(manual, pages[id]), "%s opens at its indexed page" % entry.title)
			var clean: bool = manual.illustration._bodies.size() == entry.parts.size()
			for body: ScrapComponent in manual.illustration._bodies.values():
				clean = clean and not body.data.weathered and not _has_wear(test, body)
			test.check(clean, "Build every part of %s without rust or furniture dirt" % entry.title)
	test.check(test._has_rust(test.parts[WASHER + "/top"].shell), "The yard washer keeps its rust")
	test.check(library.entries.home_battery.steps.size() < library.entries.home_battery_2.steps.size()
		and library.entries.home_battery_2.steps.size() < library.entries.home_battery_3.steps.size(),
		"The three home battery variants have different teardown contents")
	test.check(library.search("motherboard").has("washer") and library.search("motherboard").has("indoor_ac")
		and not library.search("motherboard", "Furniture").has("washer"), "Search finds real parts and honors the category")
	manual.select_entry("washer")
	await _picture(test, "01-washer-overview")
	manual._index_tab.pressed.emit()
	manual.search.text = "motherboard"
	manual.search.text_changed.emit("motherboard")
	test.check(_index_pages(manual, library.search("motherboard"), pages),
		"Part search keeps the original overview page for each listed item")
	for i in manual.index.item_count:
		if manual.index.get_item_metadata(i) == "washer":
			manual.index.item_selected.emit(i)
			break
	test.check(manual.mode == "parts" and manual._heading.text.contains("Motherboard")
		and manual._route.text == "Keep intact · Component rack"
		and _on_page(manual, pages["washer"] + 1 + library.entries.washer.steps.size()
			+ library.matching_part("washer", "motherboard")),
		"A part result opens the isolated part and its recovery route")
	await _picture(test, "02-washer-motherboard")
	manual._show("steps", 0)
	test.check(manual.illustration._markers.get_child_count() > 0 and manual._tools.text.contains("Screwdriver"),
		"The first washer step marks its real rim screws")
	var first_face := manual.illustration.view_label()
	manual._turn_view()
	test.check(manual.illustration.view_label() != first_face and manual.illustration._markers.get_child_count() > 0,
		"The other edge shows its own sockets")
	await _picture(test, "03-washer-rim-fasteners")
	manual.select_entry("low_table")
	manual._show("steps", 0)
	test.check(manual.illustration._assembly.basis.y.y < 0 and manual._approach.text.contains("[ T ]"),
		"An underside step turns the table over and gives the controls")
	await _picture(test, "04-table-underside")
	_check_turns(test, manual, pages["bookshelf"])
	manual.search.grab_focus()
	test.press_escape()
	test.check(not manual.visible and not test.paused and test.game.hud.visible, "Escape returns to the game from search")
	_press(test, KEY_M)
	_press(test, KEY_M)
	test.check(not manual.visible and not test.paused, "M also closes the manual during play")
	test.check(test.line.catalog == old_catalog and test.line.bolts == old_bolts and not test.line.hands_full()
		and FileAccess.get_file_as_bytes(test.slot) == old_save,
		"Browsing and dismantling the illustrations leaves the real state and save untouched")

static func _opening_pages(library: Catalog) -> Dictionary[String, int]:
	var pages: Dictionary[String, int] = {}
	var page := 1
	for section: String in ["Appliances", "Furniture"]:
		for id: String in library.search("", section):
			pages[id] = page
			page += 1 + 2 * library.entries[id].steps.size()
	return pages

static func _index_pages(manual: Manual, ids: Array[String], pages: Dictionary[String, int]) -> bool:
	if manual.index.item_count != ids.size():
		return false
	var last_group := ""
	var last_title := ""
	for i in ids.size():
		var id := ids[i]
		var entry := manual.catalog.entries[id]
		if manual.index.get_item_metadata(i) != id or manual.index.get_item_text(i) != "p. %03d   %s" % [pages[id], entry.title]:
			return false
		if entry.group == last_group and last_title.naturalnocasecmp_to(entry.title) > 0:
			return false
		last_group = entry.group
		last_title = entry.title
	return true

static func _on_page(manual: Manual, page: int) -> bool:
	return manual._left_folio.text.begins_with("%03d   /" % page) and manual._right_folio.text.is_empty()

static func _check_turns(test: SceneTree, manual: Manual, first_page: int) -> void:
	manual.select_entry("bookshelf")
	var count: int = manual.catalog.entries.bookshelf.steps.size()
	var forward := _on_page(manual, first_page)
	for slot in range(1, count * 2 + 1):
		forward = forward and not manual._next.disabled
		manual._next.pressed.emit()
		var part := slot > count
		forward = forward and _on_page(manual, first_page + slot)
		forward = forward and manual.mode == ("parts" if part else "steps")
		forward = forward and manual.step == (slot - count - 1 if part else slot - 1)
	test.check(forward and manual._next.disabled, "Next counts continuously through the removal steps and individual parts")
	var reverse := true
	for slot in range(count * 2 - 1, -1, -1):
		reverse = reverse and not manual._previous.disabled
		manual._previous.pressed.emit()
		reverse = reverse and _on_page(manual, first_page + slot)
	test.check(reverse and manual.mode == "overview" and manual._previous.disabled, "Previous returns through every page to the overview")
	manual._parts.pressed.emit()
	var books := manual.list.get_selected_items()
	var group_ok := books.size() == 1 and manual.list.get_item_text(books[0]).begins_with("2 ×")
	manual._next.pressed.emit()
	test.check(group_ok and manual.list.get_selected_items() == books
		and manual._heading.text.contains("Books") and _on_page(manual, first_page + count + 2),
		"Two individual books have consecutive pages under the same grouped parts row")

static func _complete(entry: Dictionary) -> bool:
	var removed := {}
	var parts: Dictionary = entry.parts
	for id: String in entry.steps:
		var spec: Dictionary = parts[id]
		if removed.has(id) or not spec.requires.all(func(needed: String) -> bool: return removed.has(needed)):
			return false
		if Catalog.route(spec).is_empty() or spec.connections.size() != spec.bolts:
			return false
		removed[id] = true
	return removed.size() == parts.size()

static func _has_wear(test: SceneTree, body: ScrapComponent) -> bool:
	return test._has_rust(body) or test._shell_has_finish(body, test._is_soiled)

static func _selected_index_visible(index: ItemList) -> bool:
	var selection := index.get_selected_items()
	if selection.size() != 1:
		return false
	# Test the on-screen hit area so a selected but scrolled-off item fails.
	for y in range(2, floori(index.size.y) - 2, 4):
		if index.get_item_at_position(Vector2(index.size.x * 0.5, y), true) == selection[0]:
			return true
	return false

static func _press(test: SceneTree, key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	test.root.push_input(event)

static func _picture(test: SceneTree, caption: String) -> void:
	if not test.pictures:
		return
	await test.create_timer(0.42).timeout
	var old_dir: String = test.picture_dir
	test.picture_dir = old_dir + "/mechanic_manual"
	DirAccess.make_dir_recursive_absolute(test.picture_dir)
	await test._capture(caption)
	test.picture_dir = old_dir

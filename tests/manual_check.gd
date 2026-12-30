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
	manual._index_tab.pressed.emit()
	test.check(manual.index.item_count == library.search("", "Appliances").size() and manual.index.get_selected_items().size() == 1
		and manual.index.get_item_metadata(manual.index.get_selected_items()[0]) == "washer",
		"The appliance index selects the aimed washer")
	await test.process_frame
	await test.process_frame
	test.check(_selected_index_visible(manual.index), "The aimed equipment row is visible inside the index")
	await _picture(test, "00-equipment-index")
	manual._sections["Furniture"].pressed.emit()
	test.check(manual.index.item_count == library.search("", "Furniture").size()
		and manual._sections["Furniture"].button_pressed and not manual._sections["Appliances"].button_pressed,
		"The Furniture section opens its own list and updates the active tab")
	manual._sections["Appliances"].pressed.emit()
	test.check(manual.index.item_count == library.search("", "Appliances").size(),
		"The Appliances tab returns to its own list")
	manual._index_tab.pressed.emit()
	test.check(manual.illustration.view.find_world_3d() != test.game.get_world_3d(),
		"Illustrations render in a separate world")
	for id: String in expected:
		var entry: Dictionary = library.entries[id]
		test.check(_complete(entry), "%s has each part in working dependency order" % entry.title)
		if not test.pictures:
			manual.select_entry(id)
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
	for i in manual.index.item_count:
		if manual.index.get_item_metadata(i) == "washer":
			manual.index.item_selected.emit(i)
			break
	test.check(manual.mode == "parts" and manual._heading.text.contains("Motherboard")
		and manual._route.text == "Keep intact · Component rack",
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
	manual.search.grab_focus()
	test.press_escape()
	test.check(not manual.visible and not test.paused and test.game.hud.visible, "Escape returns to the game from search")
	_press(test, KEY_M)
	_press(test, KEY_M)
	test.check(not manual.visible and not test.paused, "M also closes the manual during play")
	test.check(test.line.catalog == old_catalog and test.line.bolts == old_bolts and not test.line.hands_full()
		and FileAccess.get_file_as_bytes(test.slot) == old_save,
		"Browsing and dismantling the illustrations leaves the real state and save untouched")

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

extends Control

signal closed

const ManualCatalog := preload("res://scripts/ui/manual_catalog.gd")
const Illustration := preload("res://scripts/ui/manual_illustration.gd")
const Book := preload("res://scripts/ui/manual_book.gd")
const INK := Book.INK
const NOTE := Color("66533b")
const RUST_INK := Color("8c4026")
const GREEN_INK := Color("3c5847")
const TOP_MARGIN := 52.0

var catalog: ManualCatalog
var illustration := Illustration.new()
var search := LineEdit.new()
var index := ItemList.new()
var list := ItemList.new()
var key := ""
var step := -1
var mode := "overview"
var _book := Book.new()
var _index_page: VBoxContainer
var _notes_page: VBoxContainer
var _sections: Dictionary[String, Button] = {}
var _section := ""
var _scroll_to_aim := false
var _left_folio := Label.new()
var _right_folio := Label.new()
var _index_tab: Button
var _name := Label.new()
var _category_label := Label.new()
var _view_label := Label.new()
var _heading := Label.new()
var _tools := Label.new()
var _approach := Label.new()
var _route := Label.new()
var _slot_label := Label.new()
var _empty := Label.new()
var _count := Label.new()
var _overview: Button
var _steps: Button
var _parts: Button
var _previous: Button
var _next: Button
var _turn: Button

func setup(normal: Font, bold: Font) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = _theme(normal)
	var shade := ColorRect.new()
	shade.color = Color("14100db0")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_book)
	_book.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_book.offset_left = 88
	_book.offset_right = -88
	_book.offset_top = TOP_MARGIN
	_book.offset_bottom = -57
	var inset := MarginContainer.new()
	_book.add_child(inset)
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for pair: Array in [["left", 35], ["right", 35], ["top", 26], ["bottom", 33]]:
		inset.add_theme_constant_override("margin_" + pair[0], pair[1])
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 78)
	inset.add_child(spread)
	var center := _column(spread, 13)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right := _column(spread, 13)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Cambria"])

	var title_row := HBoxContainer.new()
	center.add_child(title_row)
	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(title_row, title, "Scrapper Manual", 32, INK)
	title.add_theme_font_override("font", serif)
	_index_tab = _button(title_row, "Index", _toggle_index)
	_index_tab.toggle_mode = true
	_rule(center)
	_label(center, _category_label, "", 18, RUST_INK)
	_label(center, _name, "", 34, INK)
	_name.add_theme_font_override("font", serif)
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var stage := Book.Plate.new()
	stage.add_theme_stylebox_override("panel", _style(Color("e5d7b4"), Color("a58b5e"), 2, 14))
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size.y = 220
	center.add_child(stage)
	stage.add_child(illustration)
	var view_bar := HBoxContainer.new()
	center.add_child(view_bar)
	_view_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(view_bar, _view_label, "", 18, NOTE)
	_turn = _button(view_bar, "Other side", _turn_view)
	_rule(center)
	_label(center, _left_folio, "", 17, NOTE)

	var right_head := HBoxContainer.new()
	right.add_child(right_head)
	var reference := Label.new()
	reference.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(right_head, reference, "Workshop handbook", 23, NOTE)
	reference.add_theme_font_override("font", serif)
	_button(right_head, "Close   M / Esc", closed.emit)
	_rule(right)

	_index_page = _column(right, 10)
	_index_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var index_heading := Label.new()
	_label(_index_page, index_heading, "Equipment index", 31, INK)
	index_heading.add_theme_font_override("font", serif)
	search.placeholder_text = "Search equipment or parts"
	search.clear_button_enabled = true
	_index_page.add_child(search)
	search.text_changed.connect(_search_edited)
	var categories := HBoxContainer.new()
	categories.add_theme_constant_override("separation", 8)
	_index_page.add_child(categories)
	for category: String in ManualCatalog.SECTIONS:
		var tab := _button(categories, category, _browse_section.bind(category))
		tab.toggle_mode = true
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_sections[category] = tab
	_label(_index_page, _count, "", 17, NOTE)
	_index_list(_index_page, index)
	index.item_selected.connect(_picked_index)
	index.draw.connect(_scroll_selected, CONNECT_DEFERRED)
	_label(_index_page, _empty, "No matching equipment", 18, NOTE)
	_empty.hide()

	_notes_page = _column(right, 10)
	_notes_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_notes_page.add_child(tabs)
	_overview = _button(tabs, "Overview", _turn_to.bind("overview", -1))
	_steps = _button(tabs, "Steps", _turn_to.bind("steps", 0))
	_parts = _button(tabs, "Parts", _turn_to.bind("parts", 0))
	for tab: Button in [_overview, _steps, _parts]:
		tab.toggle_mode = true
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(_notes_page, _slot_label, "", 18, GREEN_INK)
	_index_list(_notes_page, list)
	list.item_selected.connect(_picked_list)
	_label(_notes_page, _heading, "", 27, INK)
	_heading.add_theme_font_override("font", bold)
	_label(_notes_page, _tools, "", 20, RUST_INK)
	_label(_notes_page, _approach, "", 20, NOTE)
	_label(_notes_page, _route, "", 20, GREEN_INK)
	for label: Label in [_heading, _tools, _approach, _route]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var travel := HBoxContainer.new()
	travel.add_theme_constant_override("separation", 8)
	_notes_page.add_child(travel)
	_previous = _button(travel, "Previous", _move.bind(-1))
	_next = _button(travel, "Next", _move.bind(1))
	for button: Button in [_previous, _next]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rule(right)
	_label(right, _right_folio, "", 17, NOTE)
	_right_folio.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hide()

func open(aimed: ScrapComponent) -> void:
	if not catalog:
		catalog = ManualCatalog.new()
		for section: String in _sections:
			_sections[section].text = "%s  ·  %d" % [section, catalog.search("", section).size()]
	var aimed_key := catalog.key_for(aimed) if aimed else ""
	var first_open := key.is_empty()
	search.clear()
	if not aimed_key.is_empty():
		select_entry(aimed_key)
	elif first_open:
		select_entry(catalog.search("", ManualCatalog.APPLIANCES)[0])
	show()
	_set_index(first_open and aimed_key.is_empty())
	_book.lift(TOP_MARGIN)

func is_search_editing() -> bool:
	return search.has_focus() and search.is_editing()

func _toggle_index() -> void:
	_set_index(not _index_page.visible)
	_book.turn()

func _set_index(value: bool) -> void:
	_index_page.visible = value
	_notes_page.visible = not value
	_index_tab.set_pressed_no_signal(value)
	if value:
		_section = catalog.entries[key].group if search.text.is_empty() else ""
		_filter()
	else:
		search.release_focus()
	_folios()

func _browse_section(section: String) -> void:
	_section = section
	_filter()

func _search_edited(_text: String) -> void:
	# Typing searches both sections. The section buttons can narrow the results.
	_section = catalog.entries[key].group if search.text.strip_edges().is_empty() else ""
	_filter()

func _filter() -> void:
	if not catalog:
		return
	for section: String in _sections:
		_sections[section].set_pressed_no_signal(section == _section)
	var matches := catalog.search(search.text, _section)
	index.clear()
	for id: String in matches:
		var entry := catalog.entries[id]
		var item := index.item_count
		index.add_item("p. %03d   %s" % [entry.opening_page, entry.title])
		index.set_item_metadata(item, id)
		index.set_item_tooltip(item, "%s\nOverview · Page %03d" % [entry.title, entry.opening_page])
	_empty.visible = matches.is_empty()
	index.visible = not matches.is_empty()
	var label := "Both sections" if _section.is_empty() else _section
	_count.text = "%s  /  %d" % [label, matches.size()]
	_select_index()

func _select_index() -> void:
	_scroll_to_aim = false
	for i in index.item_count:
		if index.get_item_metadata(i) == key:
			index.select(i)
			_scroll_to_aim = true
			index.queue_redraw()
			return

func _scroll_selected() -> void:
	if not _scroll_to_aim or not index.is_visible_in_tree():
		return
	_scroll_to_aim = false
	var selected := index.get_selected_items()
	if selected.is_empty():
		return
	# All entries are single-line rows. The list has now measured the row block
	# and the scrollbar knows its content and viewport heights.
	var scroll := index.get_v_scroll_bar()
	var row := scroll.max_value / index.item_count
	scroll.value = (selected[0] + 0.5) * row - scroll.page * 0.5

func _picked_index(item: int) -> void:
	var id: String = index.get_item_metadata(item)
	select_entry(id)
	if not catalog.matches_item(id, search.text):
		var match_index := catalog.matching_part(id, search.text)
		if match_index >= 0:
			_show("parts", match_index)
	_set_index(false)
	_book.turn()

func select_entry(id: String) -> void:
	key = id
	var entry := catalog.entries[key]
	_name.text = entry.title
	_category_label.text = entry.group
	illustration.load_entry(entry)
	_show("overview", -1)
	_select_index()

func _show(page: String, selected: int) -> void:
	mode = page
	step = selected
	var entry := catalog.entries[key]
	var parts: Dictionary = entry.parts
	var steps: Array[String] = entry.steps
	_overview.set_pressed_no_signal(page == "overview")
	_steps.set_pressed_no_signal(page == "steps")
	_parts.set_pressed_no_signal(page == "parts")
	illustration.show_step(step, page == "parts")
	_view_label.text = illustration.view_label()
	_turn.visible = illustration.has_other_side()
	list.clear()
	list.visible = true
	if page == "parts":
		_fill_parts(entry)
	else:
		for i in steps.size():
			var title: String = parts[steps[i]].title
			var row := list.item_count
			list.add_item("%02d   %s" % [i + 1, title])
			list.set_item_metadata(row, i)
			list.set_item_tooltip(row, title)
	_slot_label.text = ("Recoverable parts" if page == "parts" else "%d removal steps" % steps.size())
	if step < 0:
		_heading.text = "Assembled"
		_tools.text = ""
		_approach.text = "Select a step to see where to work."
		_route.text = ""
	else:
		var spec: Dictionary = parts[steps[step]]
		_heading.text = "%02d  %s" % [step + 1, spec.title]
		_tools.text = ManualCatalog.tools(spec)
		_approach.text = _part_steps(spec, steps) if page == "parts" else illustration.approach()
		if page == "steps" and not spec.connections.is_empty():
			_approach.text += " Release the marked fasteners, then take the part [ E ]."
		elif page == "steps":
			_approach.text += " Take the part [ E ]."
		_route.text = ManualCatalog.route(spec)
	for label: Label in [_tools, _approach, _route]:
		label.visible = not label.text.is_empty()
	_previous.disabled = step < 0
	_next.disabled = steps.is_empty() or (page == "parts" and step == steps.size() - 1)
	_next.text = "Start" if step < 0 else "Next"
	_select_step()
	_folios()

func _turn_to(page: String, selected: int) -> void:
	if mode != page or step != selected:
		_show(page, selected)
		_book.turn()
	else:
		_show(page, selected)

func _folios() -> void:
	var entry := catalog.entries[key]
	var folio: int = entry.opening_page
	if mode == "steps":
		folio += 1 + step
	elif mode == "parts":
		folio += 1 + entry.steps.size() + step
	_left_folio.text = "%03d   /   %s" % [folio, entry.group]
	_right_folio.text = "Index" if _index_page.visible else ""

func _part_steps(spec: Dictionary, steps: Array[String]) -> String:
	var exposed := 0
	for prerequisite: String in spec.requires:
		exposed = maxi(exposed, steps.find(prerequisite) + 1)
	var access := "Exposed after step %d." % exposed if exposed > 0 else "Accessible when assembled."
	return "%s Recovered at step %d." % [access, step + 1]

func _fill_parts(entry: Dictionary) -> void:
	var steps: Array[String] = entry.steps
	var parts: Dictionary = entry.parts
	var groups := {}
	for i in steps.size():
		var spec: Dictionary = parts[steps[i]]
		var group: String = "%s\n%s" % [spec.title, ManualCatalog.route(spec)]
		if not groups.has(group):
			groups[group] = []
		groups[group].append(i)
	for group: String in groups:
		var members: Array = groups[group]
		var spec: Dictionary = parts[steps[members[0]]]
		var row := list.item_count
		list.add_item("%d ×   %s" % [members.size(), spec.title])
		list.set_item_metadata(row, members)
		var numbers := PackedStringArray()
		for i: int in members:
			numbers.append(str(i + 1))
		list.set_item_tooltip(row, "%s\nRemoval steps %s" % [group, ", ".join(numbers)])

func _select_step() -> void:
	if step < 0:
		return
	for i in list.item_count:
		var data: Variant = list.get_item_metadata(i)
		if (step in data if data is Array else step == data):
			list.select(i)
			list.ensure_current_is_visible()
			return

func _picked_list(item: int) -> void:
	var data: Variant = list.get_item_metadata(item)
	_turn_to("parts" if mode == "parts" else "steps", data[0] if data is Array else data)

func _move(change: int) -> void:
	if (change > 0 and _next.disabled) or (change < 0 and _previous.disabled):
		return
	var next := step + change
	var count: int = catalog.entries[key].steps.size()
	if mode == "steps" and next == count:
		_turn_to("parts", 0)
	elif mode == "parts" and next < 0:
		_turn_to("steps", count - 1)
	else:
		_turn_to("overview" if next < 0 else ("parts" if mode == "parts" else "steps"), next)

func _turn_view() -> void:
	illustration.turn_view()
	_view_label.text = illustration.view_label()

func _index_list(parent: Container, control: ItemList) -> void:
	parent.add_child(control)
	control.size_flags_vertical = Control.SIZE_EXPAND_FILL
	control.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	control.clip_contents = true

func _column(parent: Container, gap: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", gap)
	parent.add_child(column)
	return column

func _rule(parent: Container) -> void:
	var rule := ColorRect.new()
	rule.color = Color("ac9166")
	rule.custom_minimum_size.y = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)

func _label(parent: Container, label: Label, caption: String, font_size: int, color: Color) -> void:
	label.text = caption
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)

func _button(parent: Container, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 42
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _theme(font: Font) -> Theme:
	var result := Theme.new()
	result.default_font = font
	result.default_font_size = 18
	for type: String in ["Button", "LineEdit"]:
		result.set_stylebox("normal", type, _style(Color("e5cf9f"), Color("ab8a59"), 3, 10))
		result.set_stylebox("hover", type, _style(Color("efd9aa"), Color("936d41"), 3, 10))
		result.set_stylebox("pressed", type, _style(Color("ab6b49"), Color("643f2b"), 3, 10))
		result.set_stylebox("disabled", type, _style(Color("e9d8b2"), Color("beaa83"), 3, 10))
		result.set_stylebox("focus", type, _style(Color.TRANSPARENT, RUST_INK, 3))
		result.set_color("font_color", type, INK)
		result.set_color("font_hover_color", type, INK)
		result.set_color("font_focus_color", type, INK)
		result.set_color("font_pressed_color", type, Color("fff5d8"))
		result.set_color("font_disabled_color", type, Color("927e5d"))
		result.set_color("font_placeholder_color", type, NOTE)
		result.set_color("caret_color", type, INK)
	result.set_stylebox("normal", "LineEdit", _style(Color("f6e8c8"), Color("ab8a59"), 3, 10))
	result.set_stylebox("panel", "ItemList", _style(Color("e8d8ae"), Color("bca677"), 2, 8))
	result.set_stylebox("selected_focus", "ItemList", _style(Color("dcb984"), RUST_INK, 2))
	result.set_stylebox("selected", "ItemList", _style(Color("dec496"), Color("a98b59"), 2))
	result.set_color("font_color", "ItemList", INK)
	result.set_color("font_selected_color", "ItemList", INK)
	result.set_color("guide_color", "ItemList", Color("ac91664a"))
	result.set_constant("v_separation", "ItemList", 11)
	return result

func _style(fill: Color, edge: Color, rounding: int, inset := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_corner_radius_all(rounding)
	box.set_border_width_all(1)
	box.set_content_margin_all(inset)
	return box

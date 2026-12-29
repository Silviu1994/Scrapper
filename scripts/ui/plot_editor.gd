extends Control

const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")

signal apply_requested
signal cancel_requested

const PAPER := Color("10222c")
const PANEL := Color("192f39")
const EDGE := Color("40616b")
const WHITE := Color("f5f5ec")
const MUTED := Color("bdd2d8")
const TEAL := Color("7fdfce")
const AMBER := Color("ffac51")
const ALERT := Color("ff9c86")
const ROAD := Color("617481")
const ORIGIN := Vector2(74, 132)
const STEP := 44.0
const SIDEBAR := 1074

var _model: PlotLayout
var _spawn: Vector2
var _font: Font
var _heavy: Font
var _groups: Dictionary = {}
var _tabs: Array[Button] = []
var _rows: Array[Button] = []
var _steppers: Array[Button] = []
var _rotate_button: Button
var _painting := false
var _selected := "frame"
var _building_size := Vector2i.ONE
var _turn := 0
var _hover := Vector2i(-1, -1)
var _message := ""
var _error := ""
var _show_result := false

func setup(model: PlotLayout, font: Font, heavy: Font, start: Vector3) -> void:
	_model = model
	_spawn = ORIGIN + (Vector2(start.x, start.z) - model.corner()) / model.CELL * STEP
	_font = font
	_heavy = heavy
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var longest := 0
	for key: String in _model.recipes:
		var group: String = _model.recipes[key].group
		if not _groups.has(group):
			_groups[group] = []
		_groups[group].append(key)
		longest = maxi(longest, _groups[group].size())
	var tab_width := 460.0 / _groups.size()
	for group: String in _groups:
		var rect := Rect2(SIDEBAR + _tabs.size() * tab_width, 134, tab_width - 6, 43)
		var tab := _button(rect, group.capitalize(), _select_group.bind(group))
		tab.add_theme_font_size_override("font_size", 16)
		# Five names share the sidebar, so their buttons pad them very little.
		for state: String in ["normal", "hover", "pressed"]:
			var box := tab.get_theme_stylebox(state)
			box.content_margin_left = 2
			box.content_margin_right = 2
		tab.toggle_mode = true
		_tabs.append(tab)
	# Two columns keep a long list above the controls, and the rows close up as it grows.
	@warning_ignore("integer_division")
	var pitch := mini(26, 372 / maxi(1, (longest + 1) / 2))
	for index in longest:
		@warning_ignore("integer_division")
		var rect := Rect2(SIDEBAR + index % 2 * 231, 190 + index / 2 * pitch, 223, pitch - 2)
		var row := _button(rect, "", _select_row.bind(index))
		row.add_theme_font_size_override("font_size", 16)
		row.toggle_mode = true
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_rows.append(row)
	for axis in 2:
		for delta in [-1, 1]:
			var x := SIDEBAR + axis * 232 + (90 if delta < 0 else 182)
			var action := _resize_building.bind(axis, delta)
			_steppers.append(_button(Rect2(x, 615, 40, 38), "−" if delta < 0 else "+", action))
	_rotate_button = _button(Rect2(SIDEBAR, 669, 175, 44), "Rotate     R", _rotate)
	_button(Rect2(SIDEBAR + 232, 669, 222, 44), "Undo     Ctrl + Z", _undo)
	_button(Rect2(SIDEBAR, 796, 178, 57), "Cancel    Esc", cancel_requested.emit)
	_button(Rect2(SIDEBAR + 188, 796, 266, 57), "Save & play", apply_requested.emit, true)

func begin() -> void:
	_error = ""
	_message = "Choose an item, then click the grid to place it."
	_hover = Vector2i(-1, -1)
	_select(_selected)

func show_error(message: String) -> void:
	_error = message
	queue_redraw()

func _style(fill: Color, outline: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 12
	style.content_margin_right = 12
	return style

func _button(rect: Rect2, caption: String, action: Callable, primary := false) -> Button:
	var button := Button.new()
	add_child(button)
	button.set_anchors_preset(Control.PRESET_CENTER)
	button.position = _offset() + rect.position
	button.size = rect.size
	button.text = caption
	button.clip_text = true
	button.add_theme_font_override("font", _heavy)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_stylebox_override("normal", _style(AMBER if primary else PAPER, AMBER if primary else EDGE))
	button.add_theme_stylebox_override("hover", _style(Color("ffca88") if primary else EDGE, WHITE))
	button.add_theme_stylebox_override("pressed", _style(TEAL, TEAL))
	button.add_theme_stylebox_override("disabled", _style(PANEL, EDGE))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, WHITE))
	for state in ["font_color", "font_hover_color", "font_focus_color"]:
		button.add_theme_color_override(state, PAPER if primary else WHITE)
	for state in ["font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, PAPER)
	button.pressed.connect(action)
	return button

func _group() -> String:
	return _model.recipes[_selected].group

func _select_group(group: String) -> void:
	_select(_selected if group == _group() else _groups[group][0])

func _select_row(index: int) -> void:
	var entries: Array = _groups[_group()]
	if index < entries.size():
		_select(entries[index])

func _select(key: String) -> void:
	_painting = false
	_show_result = false
	if key != _selected:
		_turn = 0
	_selected = key
	_rotate_button.visible = key != "road"
	var entries: Array = _groups[_group()]
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(_groups.keys()[i] == _group())
	for i in _rows.size():
		_rows[i].visible = i < entries.size()
		if _rows[i].visible:
			_rows[i].text = "%d     %s" % [i + 1, _model.recipes[entries[i]].title]
			_rows[i].set_pressed_no_signal(entries[i] == key)
	for i in _steppers.size():
		_steppers[i].visible = key == "frame"
		_steppers[i].disabled = _building_size[i >> 1] == (1 if i % 2 == 0 else 6)
	queue_redraw()

func _resize_building(axis: int, delta: int) -> void:
	_building_size[axis] = clampi(_building_size[axis] + delta, 1, 6)
	_select(_selected)

func _rotate() -> void:
	if _selected == "road":
		return
	_turn = (_turn + 1) % 4
	_show_result = false
	queue_redraw()

func _undo() -> void:
	_painting = false
	var before: int = _model.items.size()
	_model.undo()
	_message = "Last change undone." if before != _model.items.size() else "Nothing to undo."
	_show_result = true
	_error = ""
	queue_redraw()

func _draft() -> Dictionary:
	var cells: Vector2i = _building_size if _selected == "frame" else _model.recipes[_selected].size
	return {"key": _selected, "cell": _hover, "turn": _turn, "size": cells}

func _offset() -> Vector2:
	return ((size - Vector2(1600, 900)) * 0.5).round()

func _inside() -> bool:
	return Rect2i(Vector2i.ZERO, _model.grid).has_point(_hover)

func _paint_to(previous: Vector2i) -> void:
	# Mouse motion can span multiple squares. Cross each grid line in order,
	# including one connecting square when a stroke passes through a corner.
	var item := _draft()
	var distance := (_hover - previous).abs()
	var direction := (_hover - previous).sign()
	var steps := Vector2i.ZERO
	while steps != distance:
		if (2 * steps.x + 1) * distance.y <= (2 * steps.y + 1) * distance.x:
			steps.x += 1
		else:
			steps.y += 1
		item.cell = previous + steps * direction
		_show_result = _model.place(item)
		if _show_result:
			_message = "Road placed. Drag to extend it."

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	accept_event()
	var cell := Vector2i(((event.position - _offset() - ORIGIN) / STEP).floor())
	if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_painting = false
	if cell != _hover:
		var previous := _hover
		_hover = cell
		_show_result = false
		if not _inside():
			_painting = false
		elif _painting and event is InputEventMouseMotion:
			_paint_to(previous)
		queue_redraw()
	if not (_inside() and event is InputEventMouseButton and event.pressed):
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		_painting = _selected == "road"
		var item := _draft()
		_error = ""
		if _model.place(item):
			_message = "%s placed." % _model.recipes[_selected].title
			_show_result = true
		else:
			_show_result = false
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		_painting = false
		_error = ""
		_message = "Item removed." if _model.erase(_hover) else "Nothing removable here."
		_show_result = true
	queue_redraw()

func _shortcut_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_R:
		_rotate()
	elif event.keycode == KEY_Z and event.is_command_or_control_pressed():
		_undo()
	elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
		_select_row(event.keycode - KEY_1)
	else:
		return
	get_viewport().set_input_as_handled()

func _label(x: float, y: float, caption: String, points: int, tint: Color, bold := false, width := -1.0) -> void:
	var alignment := HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(_heavy if bold else _font, Vector2(x, y), caption, alignment, width, points, tint)

func _area(cells: Rect2i) -> Rect2:
	return Rect2(ORIGIN + Vector2(cells.position) * STEP, Vector2(cells.size) * STEP)

func _arrow(rect: Rect2, turn: int, tint: Color) -> void:
	var direction := Vector2.DOWN.rotated(turn * PI / 2.0)
	var tip := rect.get_center() + direction * (rect.size * 0.5 - Vector2.ONE * 3)
	var base := tip - direction * 7
	var side := direction.orthogonal() * 6
	draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), tint)

func _marker(rect: Rect2, key: String, turn: int) -> void:
	var title: String = _model.recipes[key].title
	_arrow(rect, turn, WHITE)
	var caption := title if rect.size.x > 165 else title.left(2).to_upper()
	if key == "frame":
		# Each structural cell spans two placement steps in both directions.
		var span := STEP * BuildingModules.FRAME_CELL / _model.CELL
		for i in range(1, roundi(rect.size.x / span)):
			var x := rect.position.x + i * span + 2
			draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), TEAL, 2)
		for i in range(1, roundi(rect.size.y / span)):
			var y := rect.position.y + i * span + 2
			draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), TEAL, 2)
		var badge := _heavy.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14) + Vector2(12, 4)
		draw_rect(Rect2(rect.get_center() - badge * 0.5, badge), PAPER)
	_label(rect.position.x, rect.get_center().y + 5, caption, 14, WHITE, true, rect.size.x)

func _draw_roads(roads: Dictionary) -> void:
	for cell: Vector2i in roads:
		var rect := _area(Rect2i(cell, Vector2i.ONE))
		var horizontal := false
		var vertical := false
		# Extend only the joined edges to form one continuous surface.
		for side in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
			if roads.has(cell + side):
				horizontal = horizontal or side.x != 0
				vertical = vertical or side.y != 0
		var tile := rect.grow_individual(
			0 if roads.has(cell + Vector2i.LEFT) else -2,
			0 if roads.has(cell + Vector2i.UP) else -2,
			0 if roads.has(cell + Vector2i.RIGHT) else -2,
			0 if roads.has(cell + Vector2i.DOWN) else -2)
		draw_rect(tile, ROAD)
		if horizontal != vertical:
			var dash := Vector2(9, 0) if horizontal else Vector2(0, 9)
			draw_line(rect.get_center() - dash, rect.get_center() + dash, MUTED, 2)

func _draw_grid() -> void:
	var grid: Vector2i = _model.grid
	var field := _area(Rect2i(Vector2i.ZERO, grid))
	draw_rect(field, PANEL)
	for x in grid.x:
		var point := ORIGIN + Vector2(x * STEP, 0)
		draw_line(point, point + Vector2(0, field.size.y), EDGE)
		_label(point.x, point.y - 12, String.chr(65 + x), 15, MUTED, true, STEP)
	for y in grid.y:
		var point := ORIGIN + Vector2(0, y * STEP)
		draw_line(point, point + Vector2(field.size.x, 0), EDGE)
		_label(26, point.y + 27, str(y + 1), 15, MUTED, true, STEP)
	draw_rect(field, MUTED, false, 2)
	var factory := _area(_model.reserved).grow(-3)
	draw_rect(factory, Color("503e30"))
	draw_rect(factory, AMBER, false, 2)
	_label(factory.position.x, factory.get_center().y - 2, "FACTORY", 16, AMBER, true, factory.size.x)
	_label(factory.position.x, factory.get_center().y + 18, "+ ramp", 15, WHITE, false, factory.size.x)
	_label(_spawn.x - 42, _spawn.y - 16, "START", 14, TEAL, true, 84)
	draw_circle(_spawn, 6, TEAL)
	_arrow(Rect2(_spawn - Vector2(22, 22), Vector2(44, 44)), 0, TEAL)
	var occupant := ""
	var roads := {}
	for item: Dictionary in _model.items:
		var cells: Rect2i = _model.bounds(item)
		var rect := _area(cells).grow(-2)
		if cells.has_point(_hover):
			occupant = _model.recipes[item.key].title
		if item.key == "road":
			roads[item.cell] = true
			continue
		draw_rect(rect, Color("255451"))
		draw_rect(rect, TEAL, false, 2)
		_marker(rect, item.key, item.turn)
	_draw_roads(roads)
	for area in _model.stair_areas():
		var stair := Rect2(ORIGIN + area.position * STEP, area.size * STEP)
		draw_rect(stair, Color("255451"))
		draw_rect(stair, TEAL, false, 1.5)
		var along := Vector2.RIGHT if stair.size.x > stair.size.y else Vector2.DOWN
		for i in range(1, 12):
			var start := stair.position + stair.size * along * (i / 12.0)
			draw_line(start, start + stair.size * (Vector2.ONE - along), TEAL, 1.0)
	for item: Dictionary in _model.storage.values():
		var area := _model.storage_area(_model.Storage.pose(item), _model.Storage.size(item))
		var mark := Rect2(ORIGIN + area.position * STEP, area.size * STEP)
		draw_rect(mark.grow(0.65), PAPER if item.kind != "shelf" else TEAL)
	for device: Dictionary in _model.floor_devices.values():
		var area := _model.floor_area(device)
		var mark := Rect2(ORIGIN + area.position * STEP, area.size * STEP)
		draw_rect(mark, AMBER)
		draw_rect(mark, PAPER, false, 1.5)
	var note := _message
	var tint := TEAL
	if _inside() and not _show_result:
		var draft := _draft()
		var issue: String = _model.problem(draft)
		var preview := _area(_model.bounds(draft)).intersection(field).grow(-2)
		var road_hover := _selected == "road" and (issue.is_empty() or roads.has(_hover))
		tint = TEAL if issue.is_empty() else ALERT
		if road_hover:
			tint = AMBER
			draw_rect(preview, ROAD)
		draw_rect(preview, Color(tint, 0.22))
		draw_rect(preview, tint, false, 3)
		var coordinate := "%s%d" % [String.chr(65 + _hover.x), _hover.y + 1]
		if road_hover:
			note = "%s    Drag to extend this road or right-click to remove." % coordinate if roads.has(_hover) else "%s    Click or drag to lay road tiles." % coordinate
		elif issue.is_empty():
			_marker(preview, _selected, _turn)
			note = "%s    Place %s" % [coordinate, _model.recipes[_selected].title]
		elif not occupant.is_empty():
			note = "%s    %s here. Right-click to remove." % [coordinate, occupant]
		else:
			note = "%s    %s" % [coordinate, issue]
	_label(74, 834, _error if not _error.is_empty() else note, 21, ALERT if not _error.is_empty() else tint, true)
	if _selected == "road":
		_label(74, 869, "Click or drag to lay roads      •      Right-click to remove      •      Ctrl + Z to undo one tile", 18, MUTED)
	else:
		_label(74, 869, "Left-click to place      •      Right-click to remove      •      R to rotate      •      1–9 to select", 18, MUTED)

func _draw() -> void:
	if _model == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	draw_set_transform(_offset())
	_label(74, 44, "COLONY SALVAGE    /    SITE PLAN", 16, AMBER, true)
	_label(72, 85, "Plot editor", 36, WHITE, true)
	_label(328, 44, "In first person, use F then 4 for storage or 6 for devices.", 18, MUTED)
	var span := BuildingModules.FRAME_CELL
	_label(328, 80, "%d m snap grid     /     %d × %d × %d m frame cells" % [_model.CELL, span, span, BuildingModules.HEIGHT], 19, WHITE, true)
	var count := _model.items.size() + _model.floor_devices.size() + _model.storage.size()
	_label(820, 80, "1 item placed" if count == 1 else "%d items placed" % count, 19, TEAL, true)
	_draw_grid()
	draw_rect(Rect2(1050, 36, 502, 840), PANEL)
	_label(SIDEBAR, 99, "Choose an item", 28, WHITE, true)
	draw_line(Vector2(SIDEBAR, 565), Vector2(1528, 565), EDGE)
	var cells: Rect2i = _model.bounds(_draft())
	var footprint := Vector2(cells.size) * _model.CELL
	if _selected == "frame":
		_label(SIDEBAR, 598, "Frame cells    /    %d × %d m footprint" % [footprint.x, footprint.y], 20, TEAL, true)
		for axis in 2:
			var x := SIDEBAR + 232 * axis
			_label(x, 641, "Width" if axis == 0 else "Depth", 18, WHITE)
			_label(x + 130, 641, str(_building_size[axis]), 20, WHITE, true, 52)
	elif _selected == "road":
		_label(SIDEBAR, 598, "Road tile    /    %d × %d m" % [footprint.x, footprint.y], 20, TEAL, true)
		_label(SIDEBAR, 641, "Drag across empty squares to lay a road.", 18, WHITE)
		_label(SIDEBAR, 698, "Tiles join automatically", 18, MUTED)
	else:
		_label(SIDEBAR, 598, "%s    /    %d × %d m" % [_model.recipes[_selected].title, footprint.x, footprint.y], 20, TEAL, true)
		_label(SIDEBAR, 641, "Fixed footprint    /    %d × %d grid squares" % [cells.size.x, cells.size.y], 18, MUTED)
	if _selected != "road":
		var compass := Rect2(SIDEBAR + 183, 673, 36, 36)
		draw_circle(compass.get_center(), 18, PAPER)
		draw_circle(compass.get_center(), 3, TEAL)
		_arrow(compass, _turn, TEAL)
	_label(SIDEBAR, 750, "Saving restarts the plot with this layout.", 18, WHITE)
	_label(SIDEBAR, 774, "Current salvage progress will be lost.", 18, AMBER, true)

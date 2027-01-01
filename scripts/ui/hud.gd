class_name SalvageHUD
extends Control

const Travel := preload("res://scripts/factory/travel.gd")
signal resume_requested
signal quit_requested
signal sound_requested(on: bool)
signal stuck_requested
signal skip_requested

const PANEL := Color("0d1b23e8")
const WHITE := Color("f5f5ec")
const ACCENT := Color("ff9c46")
const MUTED := Color("bdd2d8")
const TEAL := Color("7fdfce")
const SHADOW := Color("10100cce")
const HUD_INSET := 58.0
const BAR_BOTTOM := 20.0
const STOCK_WIDTH := 228.0
const HINT_HEIGHT := 34.0
# The Smelter card can show a title, an action, a scrap conversion and a progress bar together.
const TALLEST_CARD := 95.0
const MESSAGE_WIDTH := 840.0 # A longer message with commas takes more lines,
const MESSAGE_LINE := 26.0 # this far apart.
## The screens' own letters, also on the ID badge.
const FONTS: Array[String] = ["Bahnschrift", "Arial"]
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const KeyBar := preload("res://scripts/ui/key_bar.gd")
const ToolWall := preload("res://scripts/factory/tool_wall.gd")
const SettingsPage := preload("res://scripts/ui/settings_page.gd")
const Settings := preload("res://scripts/systems/settings.gd")
const FIT_OPTIONS := {
	"panel": "Panel", "single_door": "Door", "plate": "Roof plate",
	"shelf": "Storage", "double_door": "Double door", "device": "Devices", "stairs": "Stairs",
	"window_panel": "Window", "vent_panel": "Vent",
}
var font := SystemFont.new()
var heavy := SystemFont.new()
var tool: SalvageTool
var player: FirstPersonController
var state: GameState
var place: MapPlan # The map of this scene.
var test_yard := false
var frame_height: float = BuildingModules.HEIGHT # A yard with a taller hall says its own.
var way := "" # With no job running, what to do next. Stays up until it is done.
var target: Node3D
var message := ""
var timer := 0.0
var buttons := VBoxContainer.new()
var stuck_button: Button
var skip_button: Button # Only while the start can be skipped.
var settings := SettingsPage.new()
var fit_mode := ""
var fit_hint := ""
var device_title := ""
var storage_title := ""
var device_index := 0
var _bar: Array[Dictionary] = [] # What the key bar shows in this frame.
var _gameplay_scale := 1.0
var _gameplay_size := Vector2.ZERO # The visible extent in HUD drawing units after scaling.
var _messages_floor := 0.0
var _top := 0.0 # The lowest a card may reach: above the hint and the messages.

func initialize(cutter: SalvageTool, pilot: FirstPersonController) -> void:
	tool = cutter
	player = pilot
	state = tool.state
	state.inventory_changed.connect(_inventory_changed)
	font.font_names = FONTS
	heavy.font_names = font.font_names
	heavy.font_weight = 700
	add_child(buttons)
	buttons.set_anchors_preset(Control.PRESET_CENTER)
	buttons.offset_left = -124
	buttons.offset_right = 124
	buttons.offset_top = -57
	buttons.add_theme_constant_override("separation", 10)
	_menu_button(buttons, "Resume", resume_requested.emit, true)
	stuck_button = _menu_button(buttons, "I'm stuck", stuck_requested.emit)
	skip_button = _menu_button(buttons, "Skip the start", skip_requested.emit)
	skip_button.hide()
	_menu_button(buttons, "Settings", open_settings)
	_menu_button(buttons, "Quit", quit_requested.emit)
	buttons.hide()
	add_child(settings)
	settings.setup(font, heavy)
	settings.closed.connect(close_settings)
	settings.sound_requested.connect(sound_requested.emit)
	settings.hud_size_changed.connect(queue_redraw)
	get_window().size_changed.connect(queue_redraw)
	resized.connect(queue_redraw)

func _menu_button(parent: Container, caption: String, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(248, 50)
	button.add_theme_font_override("font", heavy)
	button.add_theme_font_size_override("font_size", 22)
	for mode in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(4)
		style.bg_color = Color("294552") if mode == "normal" else Color("396172")
		if primary:
			style.bg_color = ACCENT if mode == "normal" else Color("ffc586")
		button.add_theme_stylebox_override(mode, style)
	if primary:
		for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(key, Color("132431"))
	button.pressed.connect(action)
	parent.add_child(button)
	return button

# The menu grows by one button, as much up as down.
func offer_skip(value: bool) -> void:
	skip_button.visible = value
	buttons.offset_top = -87 if value else -57
	queue_redraw()

# Over the menu, and back to it.
func open_settings() -> void:
	buttons.hide()
	settings.open()
	queue_redraw()

func close_settings() -> void:
	settings.hide()
	buttons.show()
	queue_redraw()

func _inventory_changed() -> void:
	queue_redraw()

func show_pause(value: bool) -> void:
	settings.hide()
	buttons.visible = value
	queue_redraw()

func focus(node: Node3D) -> void:
	target = node
	queue_redraw()

func notify(text: String, seconds := 2.0) -> void:
	message = text
	timer = 0.0 if text.is_empty() else seconds
	queue_redraw()

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if timer > 0.0:
		timer -= delta
	queue_redraw()

func _text(pos: Vector2, text: String, px: int, color := WHITE, bold := false, width := -1.0) -> void:
	if text.is_empty():
		return
	var face := heavy if bold else font
	var align := HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT
	if not get_tree().paused and fit_mode.is_empty():
		draw_string_outline(face, pos + Vector2(0, 1), text, align, width, px, 4, SHADOW)
	draw_string(face, pos, text, align, width, px, color)

func _rule(at: Vector2, length: float, color := WHITE, thickness := 1.5) -> void:
	var end := at + Vector2(length, 0)
	draw_line(at + Vector2.DOWN, end + Vector2.DOWN, SHADOW, thickness + 1.5, true)
	draw_line(at, end, color, thickness, true)

func _key_width(key: String) -> float:
	return 30.0 if key == KeyBar.CLICK else maxf(31.0, _label_width(key, 17, true) + 17.0)

func _key_cap(at: Vector2, key: String, tint: Color) -> void:
	var width := _key_width(key)
	if key == KeyBar.CLICK:
		var mouse := Rect2(at - Vector2(9, 12), Vector2(18, 24))
		draw_rect(mouse.grow(1), SHADOW, false, 3.0)
		draw_rect(Rect2(mouse.position, Vector2(9, 11)), tint)
		draw_rect(mouse, tint, false, 1.8)
		draw_line(at + Vector2(-9, -1), at + Vector2(9, -1), tint, 1.8)
		draw_line(at + Vector2(0, -12), at + Vector2(0, -1), tint, 1.8)
		return
	var left := at.x - width / 2.0
	var right := at.x + width / 2.0
	var top := at.y - 12.0
	var bottom := at.y + 12.0
	var edge := PackedVector2Array([Vector2(left + 4, top), Vector2(right - 4, top), Vector2(right, top + 4),
		Vector2(right, bottom - 4), Vector2(right - 4, bottom), Vector2(left + 4, bottom),
		Vector2(left, bottom - 4), Vector2(left, top + 4), Vector2(left + 4, top)])
	draw_polyline(edge, SHADOW, 4.0, true)
	draw_polyline(edge, tint, 1.8, true)
	_text(Vector2(left, at.y + 6), key, 17, tint, true, width)

func _label_width(label: String, px: int, bold := false) -> float:
	return (heavy if bold else font).get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

# Draw the key notation already supplied by each interaction as outlined keycaps.
func _prompt_runs(prompt: String) -> Array[Dictionary]:
	var chunks := prompt.split("[")
	var runs: Array[Dictionary] = [{"text": chunks[0]}]
	for i in range(1, chunks.size()):
		var pair := chunks[i].split("]", true, 1)
		if pair.size() == 2:
			runs.append({"key": pair[0].strip_edges()})
			runs.append({"text": pair[1]})
		else:
			runs.append({"text": "[" + chunks[i]})
	return runs

func _prompt(at: Vector2, prompt: String, tint := WHITE, centered := true) -> void:
	if prompt.is_empty():
		return
	var runs := _prompt_runs(prompt)
	var x := at.x
	if centered:
		for run: Dictionary in runs:
			x -= _run_width(run) / 2.0
	for run: Dictionary in runs:
		var width := _run_width(run)
		if run.has("key"):
			_key_cap(Vector2(x + width / 2.0, at.y), run.key, tint)
		else:
			_text(Vector2(x, at.y + 7.0), run.text, 22, tint)
		x += width

func _run_width(run: Dictionary) -> float:
	return _key_width(run.key) if run.has("key") else _label_width(run.text, 22)

func _panel(rect: Rect2) -> void:
	draw_rect(rect, PANEL)
	draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), ACCENT)

# At 1080p Medium matches the reference. On smaller displays the HUD keeps more pixels,
# while on larger displays it takes up less of the screen.
static func scale_for_height(display_height: int, percent: int) -> float:
	var relative := maxi(display_height, 1) / 1080.0
	return clampf(pow(relative, -0.3), 0.82, 1.15) * (percent / 100.0)

func _draw_gameplay_at(at := Vector2.ZERO, rotation := 0.0) -> void:
	draw_set_transform(at * _gameplay_scale, rotation, Vector2.ONE * _gameplay_scale)

func _draw() -> void:
	if not state:
		return
	var mid := size / 2
	if get_tree().paused:
		draw_rect(Rect2(Vector2.ZERO, size), Color("09151ddc"))
		if settings.visible:
			return
		var more := 30.0 if skip_button.visible else 0.0
		draw_rect(Rect2(mid - Vector2(206, 194 + more), Vector2(412, 393 + more * 2)), Color("10232e"))
		draw_rect(Rect2(mid - Vector2(206, 194 + more), Vector2(412, 4)), ACCENT)
		_text(mid - Vector2(300, 148 + more), "COLONY SALVAGE   /   " + Travel.name_of(place).to_upper(), 18, ACCENT, true, 600)
		_text(mid - Vector2(300, 94 + more), "Paused", 44, WHITE, true, 600)
		var kept := ("Your credits are kept. Quitting now brings the truck back as this job began." if state.line.contract
				else "Your credits, iron and components are kept.")
		if test_yard:
			kept = "The yard resets each time you open it."
		_text(mid + Vector2(-325, 231 + more), kept, 19, MUTED, true, 650)
		var walking := "WASD   Move     Shift   Sprint     Space   Jump / Climb     E   Interact"
		if state.line.contract:
			walking += " / Carry / Set down     G   Drop     "
			walking += "Click LMB   Salvage" if test_yard else "Hold LMB   Salvage"
		_text(mid + Vector2(-550, 272 + more), walking, 20, MUTED, false, 1100)
		if state.line.contract:
			var keys := "0  Auto    1  Screwdriver    2  Wrench    3  Cutter    5  Plasma    "
			keys += "B  Edit plot    F  Fit parts    " if place.keeps_layout else ""
			_text(mid + Vector2(-550, 312 + more), keys + "V  Mechanic view    M  Scrapper Manual", 20, MUTED, false, 1100)
		else:
			_text(mid + Vector2(-550, 312 + more), "M  Scrapper Manual", 20, MUTED, false, 1100)
		return
	_gameplay_scale = scale_for_height(get_window().size.y, Settings.hud_size)
	_gameplay_size = size / _gameplay_scale
	_draw_gameplay_at()
	mid = _gameplay_size / 2.0
	if not state.line.contract:
		_prompt(Vector2(HUD_INSET, 56), "[ M ]  Scrapper Manual", MUTED, false)
		_bar = KeyBar.entries(tool)
		_draw_idle(mid)
		return
	var carrying_device := not state.line.held_device.is_empty()
	var hands_free := not state.line.hands_full()
	_draw_corner(carrying_device)
	if fit_mode in FIT_OPTIONS:
		_crosshair(mid, TEAL)
		draw_set_transform(Vector2.ZERO)
		_draw_fitting(size / 2.0)
		return
	_stock(_gameplay_size.y - 28.0)
	_bar = KeyBar.entries(tool)
	var hint := "" if timer > 0 and hands_free else _line_hint()
	_stack_messages(hint)
	var cart := tool.town.cart
	var press := tool.town.compactor
	var at_cart := cart != null and cart.owns(target)
	var at_press := press != null and press.owns(target) and (press.pushed or hands_free)
	if at_cart:
		_cart_card(mid, cart.card(target))
	elif at_press:
		_cart_card(mid, press.card(target))
	elif _belonging_card():
		_cart_card(mid + _belonging_aside(), _belonging_card())
	elif hands_free and target is ScrapComponent:
		_component_card(mid, target)
	elif target is WorkshopRadio:
		if hands_free:
			_radio_card(mid, target)
	elif target is Gear or target is GearStand:
		var gear: Gear = target if target is Gear else target.gear
		if hands_free or state.line.held_gear == gear.title:
			_gear_card(mid, gear)
	elif target is ToolWall.Slot:
		if hands_free:
			_tool_rack_card(mid, target)
	elif target is WorkshopRack and not carrying_device:
		var rack := target as WorkshopRack
		var at := Vector2(mid.x, _top - 54)
		_card_title(at, rack.title, rack.status())
		_prompt(at + Vector2(0, 27), rack.prompt())
	elif not carrying_device and target is FurnaceButton:
		_furnace_card(mid, target.slot)
	elif target is SolKiosk:
		_kiosk_card(mid, target)
	elif not carrying_device and target is FoldButton:
		_fold_card(mid, target.fold)
	elif target is SideDoor:
		if not carrying_device:
			_door_card(mid, target)
	elif target is WheelSeat:
		_seat_card(mid, target)
	elif target is Station and (target is Scrapper or not carrying_device):
		_machine_card(mid, target.title)
	_draw_messages(mid, hint)

# Of the bag, or of the place of what came out of it. Empty at anything else.
func _belonging_card() -> Array:
	var belongings := tool.town.belongings
	return belongings.card(target) if belongings and target else []

# With a thing in the hands its card and the mechanic view prompt sit beside the crosshair, clear of the
# outline and of the thing.
func _belonging_aside() -> Vector2:
	var belongings := tool.town.belongings
	return Vector2(300, 30) if belongings and belongings.held() else Vector2.ZERO

# While carrying, the prompt is only present if mechanic view is already on.
func mechanic_key() -> String:
	return "[ V ]" if state.line.hands_full() else ""

# With no contract running: nothing is counted, held or worked, so only what still answers is shown.
func _draw_idle(mid: Vector2) -> void:
	# A message that already says where to go stands alone.
	var said := timer > 0 and not state.line.held_gear and (way.is_empty() or way in message)
	var hint := "" if said else _line_hint()
	var full := state.line.hands_full()
	# With an appliance in the hands E sets it down, so no door or button offers it.
	var device := not state.line.held_device.is_empty()
	_stack_messages(hint)
	if _belonging_card():
		_cart_card(mid + _belonging_aside(), _belonging_card())
	elif target is WorkshopRadio and not full:
		_radio_card(mid, target)
	elif not full and (target is StandingGear or target is GearStand and target.gear is StandingGear):
		_gear_card(mid, target if target is Gear else target.gear)
	elif target is ToolWall.Slot and not full:
		_tool_rack_card(mid, target)
	elif target is WheelSeat:
		_seat_card(mid, target)
	elif target is FoldButton and not device:
		_fold_card(mid, target.fold)
	elif target is SolKiosk:
		_kiosk_card(mid, target)
	elif target is SideDoor and not device:
		_door_card(mid, target)
	elif target is IdBadge:
		_badge_card(mid, target)
	_draw_messages(mid, hint)

# Keep the information stack above the bar when it fits below the target card.
# At large HUD sizes, put the hint and message above the crosshair if that stack runs out of room.
func _stack_messages(hint: String) -> void:
	var has_tools := KeyBar.has_tools(_bar)
	var floor_y := _gameplay_size.y - BAR_BOTTOM - (KeyBar.HEIGHT if has_tools else 0.0)
	var messages_height := _messages_height(hint)
	var card_end := _card_start() + TALLEST_CARD
	var tight := target != null and floor_y - messages_height < card_end
	var hits_stock := state.line.contract and not has_tools and hint != "" and _hint_hits_stock(hint)
	if tight or hits_stock:
		_messages_floor = _gameplay_size.y / 2.0 - 24.0
		_top = floor_y
	else:
		_messages_floor = floor_y
		_top = floor_y - messages_height

func _hint_hits_stock(hint: String) -> bool:
	var half_width := 0.0
	for run: Dictionary in _prompt_runs(hint):
		half_width += _run_width(run) / 2.0
	return _gameplay_size.x / 2.0 - half_width < HUD_INSET + STOCK_WIDTH + 16.0

func _messages_height(hint: String) -> float:
	return (HINT_HEIGHT if hint else 0.0) + (_message_height() if timer > 0.0 else 0.0)

func _draw_messages(mid: Vector2, hint: String) -> void:
	KeyBar.draw_tools(self, _bar, mid.x, _gameplay_size.y - BAR_BOTTOM - KeyBar.HEIGHT)
	var key_row := mid + Vector2(_belonging_aside().x, _prompt_offset())
	KeyBar.draw_prompts(self, _bar, key_row)
	if _separate_mechanic_prompt():
		_prompt(key_row + Vector2(0, 37), mechanic_key() + "  Mechanic view", KeyBar.SELECTED)
	if hint:
		_prompt(Vector2(mid.x, _messages_floor - 19), hint)
	if timer > 0:
		var lines := _message_lines()
		var y := _messages_floor - _messages_height(hint) + 23.0
		for i in lines.size():
			_center_text(Vector2(mid.x, y + i * MESSAGE_LINE), lines[i], 20, WHITE, true)
	_crosshair(mid, ACCENT if target else WHITE)

func _message_width(text: String) -> float:
	return _label_width(text, 20, true)

# A long list, as what a contract still lacks, is broken after a comma.
func _message_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	var line := ""
	for piece in message.split(", "):
		var longer := piece if line.is_empty() else line + ", " + piece
		if line and _message_width(longer) > MESSAGE_WIDTH:
			lines.append(line + ",")
			longer = piece
		line = longer
	lines.append(line)
	return lines

func _message_height() -> float:
	return 36.0 + (_message_lines().size() - 1) * MESSAGE_LINE

func _draw_fitting(mid: Vector2) -> void:
	var origin := Vector2(mid.x - 460, size.y - 190)
	var device := fit_mode == "device"
	var extra := 68 if device or fit_mode == "shelf" else 0
	_panel(Rect2(origin - Vector2(0, extra), Vector2(920, 154 + extra)))
	if device:
		_text(origin + Vector2(24, -33), "%d / %d    %s" % [device_index + 1, Devices.KEYS.size(), device_title], 23, TEAL, true)
		_text(origin + Vector2(350, -34), "Mouse wheel or Q / E   Cycle     •     R   Rotate on floor", 19, WHITE, true, 550)
		_text(origin + Vector2(10, 0), "Aim at clear floor space. Leave room to reach the sides and back.", 19, MUTED, false, 900)
	elif fit_mode == "shelf":
		_text(origin + Vector2(24, -33), storage_title, 23, TEAL, true)
		_text(origin + Vector2(350, -34), "Mouse wheel or Q / E   Cycle     •     R   Rotate rack", 19, WHITE, true, 550)
		_text(origin + Vector2(10, 0), "Start with a rack or wall brackets. Fit plates between supports at 10 cm intervals.", 19, MUTED, false, 900)
	_text(origin + Vector2(10, 35), fit_hint, 22, WHITE, true, 900)
	var x := 10.0
	for option: Dictionary in fit_tabs():
		var selected: bool = fit_mode == option.key
		var pos := origin + Vector2(x, 54)
		var wide: float = option.width
		draw_rect(Rect2(pos, Vector2(wide, 46)), TEAL if selected else Color("294552"))
		_text(pos + Vector2(0, 29), option.label, 15, Color("10222c") if selected else WHITE, true, wide)
		if selected:
			draw_rect(Rect2(pos + Vector2((wide - 40) * 0.5, 46), Vector2(40, 4)), ACCENT)
		x += wide + 4
	var action := "Place" if device else "Fit"
	_text(origin + Vector2(0, 133), "LMB   %s       •       RMB   Remove       •       F   Back" % action, 19, MUTED, true, 920)

func fit_tabs() -> Array[Dictionary]:
	var tabs: Array[Dictionary] = []
	for key: String in FIT_OPTIONS:
		var label := "%d   %s" % [tabs.size() + 1, FIT_OPTIONS[key]]
		var wide := ceilf(heavy.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x) + 22
		tabs.append({"key": key, "label": label, "width": maxf(76, wide)})
	return tabs

func _crosshair(mid: Vector2, tint: Color) -> void:
	for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(mid + d * 4, mid + d * 11, SHADOW, 5.0, true)
		draw_line(mid + d * 4, mid + d * 11, tint, 2.5, true)

func _draw_corner(carrying_device: bool) -> void:
	var at := Vector2(HUD_INSET, 80)
	if not test_yard and (state.line.job.components or state.line.job.minimum_iron):
		_contract_count(at)
		at.y += 142.0
	_text(at, Travel.name_of(place).to_upper(), 19, WHITE, true)
	if test_yard:
		at.y += 29.0
		_prompt(at, "[ Esc ]  Controls    [ M ]  Scrapper Manual", MUTED, false)
	elif place.keeps_layout:
		at.y += 29.0
		var span := BuildingModules.FRAME_CELL
		_text(at, "%d × %d × %s m cells" % [span, span, String.num(frame_height).trim_suffix(".0")], 18, MUTED)
	else:
		at.y += 25.0
		_prompt(at, "[ M ]  Scrapper Manual", MUTED, false)
	if fit_mode in FIT_OPTIONS:
		_text(at + Vector2(0, 39), "Fitting   /   " + FIT_OPTIONS[fit_mode], 24, WHITE, true)
		if tool.mechanic.on:
			_prompt(at + Vector2(0, 69), mechanic_key() + "  Mechanic view", KeyBar.SELECTED, false)
	elif place.keeps_layout:
		at.y += 36.0
		_prompt(at, "[ B ]  Edit layout    [ F ]  Fit parts", WHITE, false)
		if not carrying_device:
			at.y += 36.0
			_prompt(at, "[ F ]  then  [ 6 ]  Place devices", MUTED, false)
			if not test_yard:
				_prompt(at + Vector2(0, 36), "[ M ]  Scrapper Manual", MUTED, false)

func _stock(bottom: float) -> void:
	var pos := Vector2(HUD_INSET, bottom)
	_text(pos - Vector2(0, 39), "FACTORY STOCK", 16, MUTED, true)
	_rule(pos - Vector2(0, 29), STOCK_WIDTH)
	_text(pos, "%02d   Iron     ·     %02d   On rack" % [state.refined.metal, state.line.racked_parts.size()], 20)

func _contract_count(at: Vector2) -> void:
	var line := state.line
	var job := line.job
	var lacking := line.still_missing()
	var components := "Components %d/%d" % [job.components - lacking.components, job.components]
	var iron := "Iron %d/%d" % [line.melted, job.minimum_iron]
	var width := maxf(330.0, maxf(_label_width(components, 39), _label_width(iron, 39)))
	_text(at, components, 39)
	_rule(at + Vector2(0, 17), width)
	_text(at + Vector2(0, 70), iron, 39)
	_rule(at + Vector2(0, 87), width)

func _center_text(at: Vector2, label: String, px: int, tint := WHITE, bold := false) -> void:
	_text(at - Vector2(_label_width(label, px, bold) / 2.0, 0), label, px, tint, bold)

func _card_title(at: Vector2, title: String, status := "") -> void:
	if status.is_empty():
		_center_text(at, title, 23, WHITE, true)
		return
	var caption := "   ·   " + status
	var title_width := _label_width(title, 23, true)
	var left := at - Vector2((title_width + _label_width(caption, 20)) / 2.0, 0)
	_text(left, title, 23, WHITE, true)
	_text(left + Vector2(title_width, 0), caption, 20, MUTED)

func _prompt_offset() -> float:
	return clampf(36.0 + (_gameplay_size.y - 650.0) * 0.1, 36.0, 60.0)

func _separate_mechanic_prompt() -> bool:
	return state.line.contract != null and tool.mechanic.on and not KeyBar.has_tools(_bar)

func _card_start() -> float:
	return _gameplay_size.y / 2.0 + _prompt_offset() + (78.0 if _separate_mechanic_prompt() else 41.0)

func _card_at(mid: Vector2, height: float) -> Vector2:
	return Vector2(mid.x, minf(_card_start(), _top - height))

func _kiosk_card(mid: Vector2, kiosk: SolKiosk) -> void:
	var at := _card_at(mid, 48)
	_card_title(at, kiosk.title, "%d credits" % kiosk.save.credits)
	var text := kiosk_prompt(kiosk)
	_prompt(at + Vector2(0, 27), text, ACCENT if text.begins_with("Put ") else WHITE)

func kiosk_prompt(kiosk: SolKiosk) -> String:
	var own := tool.town.belongings
	var held: Gear = own.held() if own else null
	return "Put the %s down first" % held.title if held else _offer(kiosk.prompt())

func _seat_card(mid: Vector2, seat: WheelSeat) -> void:
	var at := _card_at(mid, 48)
	_card_title(at, seat.title)
	_prompt(at + Vector2(0, 27), seat_prompt(), ACCENT if state.line.hands_full() else WHITE)

func seat_prompt() -> String:
	if not state.line.hands_full():
		return "[ E ]   Sit down"
	var held := state.line.held_gear
	return "Put the %s down first" % held if held else "Put it down first"

func _tool_rack_card(mid: Vector2, slot: ToolWall.Slot) -> void:
	var at := _card_at(mid, 48)
	var owned := Connections.owned(slot.tool, state)
	_card_title(at, slot.title, "Tool rack")
	var action := "Sold at the %s" % Travel.market()
	if owned:
		action = "[ E ]   Take" if Connections.stored(slot.tool, state) else "[ E ]   Hang up"
	_prompt(at + Vector2(0, 27), action, WHITE if owned else ACCENT)

func _gear_card(mid: Vector2, gear: Gear) -> void:
	var held := state.line.held_gear == gear.title
	var action := "[ E ]   Pick up"
	var status := ""
	if gear is StandingGear:
		action = "[ G ]   Pick up" if (gear as StandingGear).portable else ""
	if target is GearStand:
		action = ("[ E ]   Put the %s back" if gear.worked else "[ E ]   Hang the %s up") % gear.title if held else (
				"The %s is here" % gear.title if gear.at_home() else "[ E ]   Bring the %s back" % gear.title)
	elif gear is Ladder and (gear as Ladder).form != Ladder.Form.FOLDED:
		action = "[ E ]   Pick up   /   Walk into it to climb"
	elif gear is Worktable and not gear.folded:
		action = "[ E ]   Pick up     [ H / Shift+H ]   Height"
		status = "%d cm" % roundi(gear.height() * 100.0)
	var at := _card_at(mid, 48)
	_card_title(at, gear.title.capitalize(), status)
	_prompt(at + Vector2(0, 27), action)

func _cart_card(mid: Vector2, card: Array) -> void:
	var at := _card_at(mid, 48)
	_card_title(at, card[0], card[1])
	_prompt(at + Vector2(0, 27), card[2], WHITE if card[3] else ACCENT)

func _line_hint() -> String:
	var line := state.line
	if line.held_gear in [Cart.ID, Compactor.ID]:
		return ""
	# With the job closed nothing is to be taken anywhere: a load can only be set down.
	if not line.contract and not line.held_gear and not player.ladder:
		if not line.hands_full():
			return way
		var load_title: String = (tool.town.carried_title() if line.held_device
				else line.catalog[line.held].title)
		return "%s   /   [ G ]   Set it down" % load_title
	if line.held_gear:
		var issue: String = tool.town.held_gear().spot.get("problem", "")
		return issue if issue else line.held_gear.capitalize()
	if player.ladder:
		return "W / S   Climb   •   S at the bottom steps off"
	if target is WorkshopRack and not line.held_device:
		return ""
	if line.held_iron:
		return "Iron ingot"
	if line.held and target is ScrapComponent and target.id in line.racked_parts:
		return "Aim at a free shelf space"
	if line.hands_full() and tool.shelf_hint:
		return tool.shelf_hint
	if line.held_device:
		return tool.town.carried_title()
	if line.held:
		var title: String = line.catalog[line.held].title
		if line.catalog[line.held].kind == "board":
			return "Motherboard   /   For the rack"
		var destination := line.waste_destination(line.held)
		if target is Station and target.title == destination:
			return ""
		if destination.is_empty():
			destination = "Component rack" if line.is_valuable(line.held) else "Recycler"
		return "%s   /   Take to the %s" % [title, destination]
	if target is WorkshopRadio:
		return ""
	if target is PushButton or target is Station and (target.title in ["Recycler", "Smelter"]
			or ScrapLine.WASTE_STATIONS.has(target.title)):
		return ""
	if target is ScrapComponent and target.data.has("object_id") and not line.detached(target.id):
		if target.data.get("freestanding", false) and line.blocker(target.id).is_empty():
			return ""
		if (not target.data.has("footprint") and ScrapLine.device_part(target.data)
				and not target.data.get("fixed", false)):
			var loaded := line.loaded_part(target.data.object_id)
			if loaded:
				return line.load_blocker(loaded)
			return "[ E ] Carry " + target.data.object_title.to_lower()
		if "steel" in target.data.connections and not Connections.owned("plasma", state):
			return "The cutter is sold at the depot"
		return ""
	if line.shredding:
		return "Shredding %s   /   %d%%" % [line.shredding_title(), floori(100 * line.shred_fraction)]
	if line.melting:
		var count := "" if line.melting_count < 2 else " %d ingots" % line.melting_count
		return "Melting%s   /   %d%%" % [count, floori(100 * line.melt_fraction)]
	if not target:
		for id: String in line.dropped:
			if id not in line.racked_parts and tool.town.parts[id].global_position.distance_to(player.global_position) < 3.0:
				return "Look down at a loose part   /   [ E ] Pick up"
	return ""

func _component_card(mid: Vector2, part: ScrapComponent) -> void:
	var line := state.line
	var index := tool.bolt_index
	var loose := line.detached(part.id)
	var valuable := line.is_valuable(part.id)
	var waste := line.waste_destination(part.id)
	var label := "For the rack" if valuable else "%d scrap" % ScrapLine.scrap_for(part.data)
	var prompt := "[ E ]   Pick up   /   Take to Recycler"
	if not waste.is_empty():
		label = "%s waste" % String(part.data.material).capitalize()
		prompt = "[ E ]   Take to the " + waste
	if loose and valuable:
		var width := WorkshopRack.Slots.span(WorkshopRack.Slots.size_of(part.data))
		label = "For the rack  ·  %d U" % width
		prompt = "[ E ]   Retrieve from rack" if part.id in line.racked_parts else "[ E ]   Take   /   Component rack"
	var reason := line.mount_blocker(part.id) if loose else ""
	if not loose and part.data.get("freestanding", false):
		reason = line.blocker(part.id)
	elif not loose:
		# Both ends need plasma. Show the tool requirement along the whole member.
		var steel: bool = "steel" in part.data.connections
		reason = line.blocker(part.id, maxi(index, 0) if steel else index, tool.mode)
		if part.data.get("frame_slot", "").begins_with("stairs_"):
			var access := tool.town.access_blocker(part.id)
			if access:
				reason = access
		var removed := 0
		for i in part.bolts.size():
			removed += int(line.progress(part.id, i) == 1.0)
		var screws: bool = "screw" in part.data.connections
		var noun := "screw" if screws else "bolt"
		if screws and part.data.connections.count("screw") < part.bolts.size():
			noun = "fastener"
		if part.bolts.size() > 1:
			noun += "s"
		if not waste.is_empty():
			label = String(part.data.material).capitalize()
		label = "%d/%d %s  ·  %s" % [removed, part.bolts.size(), "ends cut" if steel else noun,
			"Intact" if valuable else label]
		prompt = "Aim at a fastener"
		if part.data.get("stays", false):
			label = "Steel"
			prompt = "Nothing to undo"
		elif part.bolts.is_empty():
			label = String(part.data.material).capitalize() if not waste.is_empty() else "%d scrap" % ScrapLine.scrap_for(part.data)
			prompt = "[ E ]   Lift it off"
		if part.data.get("key") in ["wardrobe_doors", "left_doors", "right_doors"]:
			prompt = "Two screws on each side" if removed == 0 else "Screws on the sides"
		elif part.data.get("edge_screws", false):
			prompt = ("Screws through both side rails" if part.data.rim > part.data.size.y * 0.5
				else "Screws in the front and back rim")
		if part.data.has("hint"):
			prompt = part.data.hint
		if part.data.kind == "wall":
			prompt = "Four bolts on the outside"
		if part.data.get("inner_door", false):
			prompt = "[ E ]   Close door" if part.door_open else "[ E ]   Open door   /   Two hinge bolts"
		elif part.data.get("storage", false):
			prompt = "Four bolts on the front lip" if part.data.kind == "shelf" else "Two bolts on the front"
		elif part.data.has("frame_slot"):
			match part.data.kind:
				"wall":
					prompt = "Four bolts on the outside"
				"door":
					prompt = "[ E ]   Close door" if part.door_open else "[ E ]   Open door   /   Two exterior hinge bolts"
				"roof":
					prompt = "Bolts on top   /   Climb up with the ladder" if player.eyes.global_position.y < part.global_position.y else ("Four bolts on top, two over each beam" if part.bolts.size() == 4
							else "Two bolts on top, one over each beam")
				"stair_treads", "stair_landing":
					prompt = "Two bolts on the outside of the stairs"
		var salvage_input := "Click [ LMB ]" if test_yard else "Hold [ LMB ]"
		if steel:
			if index >= 0:
				prompt = "End %d   /   %s to cut" % [index + 1, salvage_input]
			else:
				prompt = "Aim at the other teal cut line" if removed else "Aim at a teal cut line near either end"
		elif index >= 0:
			var joint := "Screw" if line.connection(part.id, index) == "screw" else "Bolt"
			prompt = "%s %d   /   %s" % [joint, index + 1, salvage_input]
			if reason.begins_with("Requires"):
				reason = joint + "   /   " + reason
	var show_progress := not loose and not reason and index >= 0
	var height := 82 if show_progress else 48
	var at := _card_at(mid, height)
	# Keep the entire service face visible while working on a small object.
	if part.data.has("object_id"):
		at.y = minf(_gameplay_size.y - 204.0, _top - height)
	_card_title(at, part.data.title, label)
	_prompt(at + Vector2(0, 27), reason if reason else prompt, ACCENT if reason else WHITE)
	if show_progress:
		var amount := line.progress(part.id, index)
		_center_text(at + Vector2(0, 60), "%d%%" % floori(amount * 100), 16, WHITE, true)
		_progress_bar(at + Vector2(0, 71), amount)

func _radio_card(mid: Vector2, radio: WorkshopRadio) -> void:
	var at := _card_at(mid, 72)
	var nameplate := radio.station_name if radio.powered else "Workshop radio   /   Off"
	_card_title(at, nameplate)
	if not state.sound_enabled:
		_center_text(at + Vector2(0, 25), "Sound off in pause menu", 16, ACCENT, true)
	else:
		_text(at + Vector2(-75, 25), "VOL", 16, MUTED, true)
		for i in 5:
			var color := WHITE if i < radio.level else MUTED.darkened(0.5)
			_rule(at + Vector2(-34 + 22 * i, 20), 16, color, 3.0)
	var action := "[ E ]  Switch %s" % ("off" if radio.powered else "on")
	if radio.portable:
		action += "    [ G ]  Pick up"
	_prompt(at + Vector2(0, 52), action + "    [ R ]  Tune    Wheel  or  + / −   Volume")

func _machine_card(mid: Vector2, title: String) -> void:
	var line := state.line
	var smelter := title == "Smelter"
	var progress := 0.0
	var active := false
	var status := "%d iron stored" % state.refined.metal
	var action := "Bring a salvage load"
	var waste := line.waste_destination(line.held)
	if ScrapLine.WASTE_STATIONS.has(title):
		var materials: Array = ScrapLine.WASTE_STATIONS[title]
		status = "%s only" % " and ".join(materials).capitalize()
		action = "[ E ]   Dispose of load" if waste == title else "Bring %s waste" % " or ".join(materials)
	elif not waste.is_empty():
		status = "Waste in hand"
		action = "Take this load to the " + waste
	elif line.held_iron:
		status = "Ingot in hand"
		action = "Take it to the Smelter or the iron rack"
		if smelter:
			var blocked := line.return_blocker()
			action = blocked if blocked else "[ E ]   Put it back in the tray"
	elif smelter:
		# Aimed at one tray, the card speaks of that slot. At the casing, of them all.
		var tray: int = (target as SmelterTray).slot if target is SmelterTray else -1
		var slot := tray if tray >= 0 else maxi(line.free_tray(), 0)
		var ingot := line.slots[tray].ingot if tray >= 0 else line.ready_iron > 0
		progress = line.slots[tray].fraction if tray >= 0 else line.melt_fraction
		active = line.slots[tray].melting if tray >= 0 else line.melting
		if ingot:
			status = "Ingot in the tray"
		if line.held:
			action = tool.town.smelter_refusal()
		elif ingot and not line.hands_full():
			action = "[ E ]   Take the ingot"
		elif active:
			action = "Melting an ingot"
		elif not line.furnace_blocker(slot):
			action = "Press the button by the furnace door"
		elif line.scrap:
			action = line.furnace_blocker(slot)
		else:
			action = "Scrap comes to the tank beside it"
	else:
		active = line.shredding != ""
		progress = line.shred_fraction
		var info := recycler_info()
		status = info.status
		action = info.action
	var height := 68 if active else 48
	var at := _card_at(mid, height + (27 if smelter else 0))
	_card_title(at, title, status)
	_prompt(at + Vector2(0, 27), action)
	if smelter:
		_center_text(at + Vector2(0, 57), "%d scrap = 1 iron ingot   ·   %d / %d scrap" % [
			ScrapLine.SCRAP_PER_INGOT, line.scrap, line.workshop.storage], 18, MUTED)
		at.y += 27
	if active:
		_progress_bar(at + Vector2(0, 56), progress)

func recycler_info() -> Dictionary:
	var line := state.line
	var down := tool.town.scrapper.is_down()
	var status := "%d / %d scrap" % [line.scrap, line.workshop.storage]
	var action := "Bring a metal load"
	if line.held_device:
		var shell := line.held_shell()
		action = tool.town.shell_recycler_blocker(shell)
		if action.is_empty():
			action = "[ E ]   Scrap " + tool.town.carried_title() + " shell"
			status = "+%d scrap" % shell.scrap
	elif line.is_valuable(line.held):
		action = "Keep intact   /   For the rack"
	elif line.held and not down:
		action = "Fold the rollers down first"
	elif line.held and line.storage_blocker(line.held):
		action = line.storage_blocker(line.held)
		status = "No room in the tank"
	elif line.held and not line.shredding:
		var part: Dictionary = line.catalog[line.held]
		action = "[ E ]   Scrap " + part.title
		status = "+%d scrap" % ScrapLine.scrap_for(part)
	elif line.shredding:
		action = "Shredding " + line.shredding_title()
	elif not down:
		action = "Folded up   /   Use the button beside it"
	return {"status": status, "action": action}

# A tool or the cart in the hands takes E for itself, so nothing else may offer it.
func _offer(prompt: String) -> String:
	return "" if state.line.held_gear and prompt.begins_with("[ E ]") else prompt

func furnace_prompt(slot: int) -> String:
	var reason := state.line.furnace_blocker(slot)
	return reason if reason else _offer("[ E ]   Melt one ingot")

func fold_prompt(fold: Folding) -> String:
	if fold.waiting:
		var refused := fold.blocker()
		if refused:
			return refused
		return fold.waiting if state.line.held_gear else "%s   /   [ E ] Send it back" % fold.waiting
	var reason := "Moving" if fold.moving() else fold.blocker()
	return reason if reason else _offer("[ E ]   " + fold.action())

# With the workshop's gear in the hands E only sets it down: no card, unless the door has a reason to give.
func _door_card(mid: Vector2, door: SideDoor) -> void:
	if fold_prompt(door):
		_fold_card(mid, door)

func _badge_card(mid: Vector2, badge: IdBadge) -> void:
	var at := Vector2(mid.x, _top - 54) # Low, so the whole badge stays in sight.
	_card_title(at, badge.title)
	_prompt(at + Vector2(0, 27), badge.prompt())

func _fold_card(mid: Vector2, fold: Folding) -> void:
	var at := _card_at(mid, 48)
	var text := fold_prompt(fold)
	_card_title(at, fold.card)
	_prompt(at + Vector2(0, 27), text, WHITE if text.begins_with("[") else ACCENT)

func _progress_bar(at: Vector2, fraction: float) -> void:
	var left := at - Vector2(120, 0)
	_rule(left, 240.0, MUTED.darkened(0.5), 3.0)
	if fraction > 0.0:
		_rule(left, 240.0 * fraction, ACCENT, 3.0)

func _furnace_card(mid: Vector2, slot: int) -> void:
	var line := state.line
	var reason := line.furnace_blocker(slot)
	var melting := line.slots[slot].melting
	var text := furnace_prompt(slot)
	var at := _card_at(mid, 68 if melting else 48)
	_card_title(at, "Smelter", "%d / %d scrap" % [line.scrap, line.workshop.storage])
	_prompt(at + Vector2(0, 27), text, ACCENT if reason else WHITE)
	if melting:
		_progress_bar(at + Vector2(0, 56), line.slots[slot].fraction)

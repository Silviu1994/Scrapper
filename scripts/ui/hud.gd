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
const MESSAGE_WIDTH := 840.0 # A longer message with commas takes more lines,
const MESSAGE_LINE := 26.0 # this far apart.
## The screens' own letters, also on the ID badge.
const FONTS: Array[String] = ["Bahnschrift", "Arial"]
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const KeyBar := preload("res://scripts/ui/key_bar.gd")
const ToolWall := preload("res://scripts/factory/tool_wall.gd")
const SettingsPage := preload("res://scripts/ui/settings_page.gd")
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
var _floor := 0.0 # The lowest the hint and the messages reach: above the key bar.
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
	draw_string(heavy if bold else font, pos, text, HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT, width, px, color)

func _panel(rect: Rect2) -> void:
	draw_rect(rect, PANEL)
	draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), ACCENT)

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
	if not state.line.contract:
		_text(Vector2(36, 36), "M   Scrapper Manual", 18, MUTED)
		_bar = KeyBar.entries(tool)
		_draw_idle(mid)
		return
	if tool.mechanic.on:
		# Right under the contract count, as wide and on the same right edge.
		_panel(Rect2(size.x - 359, 118, 323, 45))
		_text(Vector2(size.x - 340, 147), "MECHANIC VIEW", 17, ACCENT, true)
		_text(Vector2(size.x - 102, 147), mechanic_key(), 17, WHITE, true)
	var carrying_device := not state.line.held_device.is_empty()
	var hands_free := not state.line.hands_full()
	# A yard with a contract of its own has no layout to edit.
	var show_device_key := place.keeps_layout and fit_mode.is_empty() and not carrying_device
	_panel(Rect2(36, 34, 349, 141 if show_device_key else 83 if test_yard or place.keeps_layout else 49))
	_text(Vector2(56, 64), Travel.name_of(place).to_upper(), 17, ACCENT, true)
	if test_yard:
		_text(Vector2(56, 98), "Esc   Controls", 21, WHITE, true)
		_text(Vector2(210, 98), "M   Scrapper Manual", 18, MUTED)
	else:
		# A preview's yard is bare when its job starts, so that job asks for nothing and nothing is counted.
		if state.line.job.components or state.line.job.minimum_iron:
			_contract_count()
		if place.keeps_layout:
			var span := BuildingModules.FRAME_CELL
			_text(Vector2(215, 64), "%d × %d × %s m cells" % [span, span, String.num(frame_height).trim_suffix(".0")], 17, TEAL, true)
		else:
			_text(Vector2(218, 64), "M   Scrapper Manual", 17, MUTED)
	if fit_mode in FIT_OPTIONS:
		_text(Vector2(56, 98), "Fitting   /   " + FIT_OPTIONS[fit_mode], 24, WHITE, true)
		_draw_fitting(mid)
		return
	if place.keeps_layout:
		_text(Vector2(56, 98), "B   Edit layout", 21, WHITE, true)
		_text(Vector2(228, 98), "F   Fit parts", 21, WHITE, true)
	if show_device_key:
		_text(Vector2(56, 129), "F then 6   Place devices", 18, MUTED, true)
		_text(Vector2(56, 158), "M   Scrapper Manual", 18, MUTED)
	_stock(size.y - 36)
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
		var pos := Vector2(mid.x - 204, _top - 76)
		_panel(Rect2(pos, Vector2(408, 76)))
		_text(pos + Vector2(17, 30), rack.title, 21, WHITE, true)
		_text(pos + Vector2(203, 30), rack.status(), 17, TEAL, false, 190)
		_text(pos + Vector2(17, 58), rack.prompt(), 18, WHITE)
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

# With a thing in the hands its card sits beside the crosshair, clear of the outline and of the thing.
func _belonging_aside() -> Vector2:
	return Vector2(300, 30) if tool.town.belongings.held() else Vector2.ZERO

# The key beside MECHANIC VIEW. With empty hands the key bar already says it.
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

# From the bottom up: the key bar, the hint, the message, then any card that sits low.
func _stack_messages(hint: String) -> void:
	_floor = size.y - 36 - (KeyBar.HEIGHT + 8 if _bar else 0.0)
	_top = _floor - (59 if hint else 0) - (_message_height() + 8 if timer > 0 else 0.0)

func _draw_messages(mid: Vector2, hint: String) -> void:
	KeyBar.draw(self, _bar, mid.x, size.y - 36 - KeyBar.HEIGHT)
	if hint:
		# Wider for a long line, so none is cut off.
		var width := maxf(496, font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 32)
		draw_rect(Rect2(mid.x - width / 2, _floor - 51, width, 51), PANEL)
		_text(Vector2(mid.x - width / 2, _floor - 18), hint, 20, WHITE, false, width)
	if timer > 0:
		var lines := _message_lines()
		var y := _floor - (59 if hint else 0) - _message_height()
		var width := 496.0
		for line in lines:
			width = maxf(width, _message_width(line) + 32)
		draw_rect(Rect2(mid.x - width / 2, y, width, _message_height()), PANEL)
		for i in lines.size():
			_text(Vector2(mid.x - width / 2, y + 31 + i * MESSAGE_LINE), lines[i], 20, WHITE, true, width)
	_crosshair(mid, ACCENT if target else WHITE)

func _message_width(text: String) -> float:
	return heavy.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x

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
	return 48.0 + (_message_lines().size() - 1) * MESSAGE_LINE

func _draw_fitting(mid: Vector2) -> void:
	_crosshair(mid, TEAL)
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
	draw_circle(mid, 4, PANEL)
	draw_circle(mid, 2.5, WHITE)
	for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(mid + d * 6, mid + d * 12, PANEL, 4)
		draw_line(mid + d * 6, mid + d * 12, tint, 2)

func _stock(bottom: float) -> void:
	var pos := Vector2(36, bottom - 106)
	_panel(Rect2(pos, Vector2(323, 106)))
	_text(pos + Vector2(19, 32), "FACTORY STOCK", 17, ACCENT, true)
	draw_rect(Rect2(pos + Vector2(19, 46), Vector2(285, 2)), Color("415660"))
	_text(pos + Vector2(19, 84), "%02d   Iron" % state.refined.metal, 20, WHITE, true)
	_text(pos + Vector2(146, 84), "%02d   On rack" % state.line.racked_parts.size(), 20, TEAL, true)

func _contract_count() -> void:
	var line := state.line
	var job := line.job
	var lacking := line.still_missing()
	var pos := Vector2(size.x - 359, 34)
	_panel(Rect2(pos, Vector2(323, 76)))
	_text(pos + Vector2(19, 30), "Components %d / %d" % [job.components - lacking.components, job.components],
			21, WHITE if lacking.components else TEAL, true)
	_text(pos + Vector2(19, 60), "Iron %d / %d" % [line.melted, job.minimum_iron], 21, WHITE if lacking.iron else TEAL, true)

func _kiosk_card(mid: Vector2, kiosk: SolKiosk) -> void:
	var pos := Vector2(mid.x - 204, minf(size.y - 208, _top - 76))
	var text := kiosk_prompt(kiosk)
	_panel(Rect2(pos, Vector2(408, 76 if text else 46)))
	_text(pos + Vector2(17, 30), kiosk.title, 21, WHITE, true)
	_text(pos + Vector2(203, 30), "%d credits" % kiosk.save.credits, 17, TEAL, false, 190)
	_text(pos + Vector2(17, 58), text, 18, ACCENT if text.begins_with("Put ") else WHITE)

func kiosk_prompt(kiosk: SolKiosk) -> String:
	var own := tool.town.belongings
	var held: Gear = own.held() if own else null
	return "Put the %s down first" % held.title if held else _offer(kiosk.prompt())

func _seat_card(mid: Vector2, seat: WheelSeat) -> void:
	var pos := Vector2(mid.x - 204, minf(size.y - 204, _top - 76))
	_panel(Rect2(pos, Vector2(408, 76)))
	_text(pos + Vector2(17, 30), seat.title, 21, WHITE, true)
	_text(pos + Vector2(17, 58), seat_prompt(), 18, ACCENT if state.line.hands_full() else WHITE)

func seat_prompt() -> String:
	if not state.line.hands_full():
		return "[ E ]   Sit down"
	var held := state.line.held_gear
	return "Put the %s down first" % held if held else "Put it down first"

func _tool_rack_card(mid: Vector2, slot: ToolWall.Slot) -> void:
	var pos := mid + Vector2(-204, 52)
	var owned := Connections.owned(slot.tool, state)
	_panel(Rect2(pos, Vector2(408, 76)))
	_text(pos + Vector2(17, 30), slot.title, 21, WHITE, true)
	_text(pos + Vector2(203, 30), "Tool rack", 17, TEAL, false, 190)
	var action := "Sold at the %s" % Travel.market()
	if owned:
		action = "[ E ]   Take" if Connections.stored(slot.tool, state) else "[ E ]   Hang up"
	_text(pos + Vector2(17, 58), action, 18, WHITE if owned else ACCENT)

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
	var pos := mid + Vector2(-204, 52)
	_panel(Rect2(pos, Vector2(408, 76)))
	_text(pos + Vector2(17, 30), gear.title.capitalize(), 21, WHITE, true)
	if status:
		_text(pos + Vector2(304, 30), status, 17, TEAL)
	_text(pos + Vector2(17, 58), action, 18, WHITE)

func _cart_card(mid: Vector2, card: Array) -> void:
	var pos := mid + Vector2(-204, 52)
	_panel(Rect2(pos, Vector2(408, 76)))
	_text(pos + Vector2(17, 30), card[0], 21, WHITE, true)
	_text(pos + Vector2(203, 30), card[1], 17, TEAL, false, 190)
	_text(pos + Vector2(17, 58), card[2], 18, WHITE if card[3] else ACCENT)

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
	var pos := mid + Vector2(-204, 52)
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
			prompt = "E   Close door" if part.door_open else "E   Open door   /   Two hinge bolts"
		elif part.data.get("storage", false):
			prompt = "Four bolts on the front lip" if part.data.kind == "shelf" else "Two bolts on the front"
		elif part.data.has("frame_slot"):
			match part.data.kind:
				"wall":
					prompt = "Four bolts on the outside"
				"door":
					prompt = "E   Close door" if part.door_open else "E   Open door   /   Two exterior hinge bolts"
				"roof":
					prompt = "Bolts on top   /   Climb up with the ladder" if player.eyes.global_position.y < part.global_position.y else ("Four bolts on top, two over each beam" if part.bolts.size() == 4
							else "Two bolts on top, one over each beam")
				"stair_treads", "stair_landing":
					prompt = "Two bolts on the outside of the stairs"
		var salvage_input := "Click LMB" if test_yard else "Hold LMB"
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
	# The label sits centred on the right, and a long title pushes it along and widens the card.
	var named := heavy.get_string_size(part.data.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var labelled := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var at := maxf(203.0 + (190.0 - labelled) * 0.5, 17.0 + named + 18.0)
	var wide := ceilf(maxf(408.0, at + labelled + 17.0))
	pos.x -= (wide - 408.0) * 0.5
	# Keep the entire service face visible while working on a small object.
	if part.data.has("object_id"):
		pos.y = minf(size.y - 204, _top - (94 if show_progress else 76))
	_panel(Rect2(pos, Vector2(wide, 94 if show_progress else 76)))
	_text(pos + Vector2(17, 30), part.data.title, 21, WHITE, true)
	_text(pos + Vector2(at, 30), label, 17, MUTED)
	_text(pos + Vector2(17, 58), reason if reason else prompt, 18, ACCENT if reason else WHITE)
	if show_progress:
		var amount := line.progress(part.id, index)
		_text(pos + Vector2(wide - 76, 58), "%d%%" % floori(amount * 100), 18, ACCENT, true, 60)
		draw_rect(Rect2(pos + Vector2(17, 72), Vector2(wide - 34, 6)), Color("415660"))
		draw_rect(Rect2(pos + Vector2(17, 72), Vector2((wide - 34) * amount, 6)), ACCENT)

func _radio_card(mid: Vector2, radio: WorkshopRadio) -> void:
	# Wider where it can be carried, for the key that does that.
	var more := 140.0 if radio.portable else 0.0
	var pos := Vector2(mid.x - 246 - more / 2, minf(size.y - 144, _top - 96))
	_panel(Rect2(pos, Vector2(492 + more, 96)))
	var nameplate := radio.station_name if radio.powered else "Workshop radio   /   Off"
	_text(pos + Vector2(20, 35), nameplate, 22, WHITE, true)
	if not state.sound_enabled:
		_text(pos + Vector2(299 + more, 34), "Sound off in pause menu", 16, ACCENT, true)
	else:
		_text(pos + Vector2(309 + more, 34), "VOL", 16, MUTED, true)
		for i in 5:
			var color := TEAL if i < radio.level else Color("405664")
			draw_rect(Rect2(pos + Vector2(354 + more + 24 * i, 20), Vector2(18, 15)), color)
	_text(pos + Vector2(20, 72), "[ E ]  Switch %s" % ("off" if radio.powered else "on"), 18, WHITE, true)
	if radio.portable:
		_text(pos + Vector2(171, 72), "[ G ]  Pick up", 18, WHITE, true)
	_text(pos + Vector2(171 + more, 72), "[ R ]  Tune", 18, WHITE, true)
	_text(pos + Vector2(293 + more, 72), "Wheel  or  + / −   Volume", 17, WHITE)

func _machine_card(mid: Vector2, title: String) -> void:
	var line := state.line
	var smelter := title == "Smelter"
	var pos := mid + Vector2(-204, -172 if smelter else -144)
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
	var height := 94 if active else 76
	_panel(Rect2(pos, Vector2(408, height + 28 if smelter else height)))
	_text(pos + Vector2(17, 30), title, 21, WHITE, true)
	_text(pos + Vector2(203, 30), status, 17, TEAL, false, 190)
	_text(pos + Vector2(17, 58), action, 18, WHITE)
	if smelter:
		_text(pos + Vector2(17, 85), "%d scrap = 1 iron ingot" % ScrapLine.SCRAP_PER_INGOT, 17, MUTED)
		_text(pos + Vector2(203, 85), "%d / %d scrap" % [line.scrap, line.workshop.storage], 17, TEAL, false, 190)
		pos.y += 28
	if active:
		_progress_bar(pos, progress)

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
	var pos := Vector2(mid.x - 204, _top - 76) # Low, so the whole badge stays in sight.
	_panel(Rect2(pos, Vector2(408, 76)))
	_text(pos + Vector2(17, 30), badge.title, 21, WHITE, true)
	_text(pos + Vector2(17, 58), badge.prompt(), 18, WHITE)

func _fold_card(mid: Vector2, fold: Folding) -> void:
	var pos := mid + Vector2(-204, -144)
	var text := fold_prompt(fold)
	_panel(Rect2(pos, Vector2(408, 76 if text else 46)))
	_text(pos + Vector2(17, 30), fold.card, 21, WHITE, true)
	_text(pos + Vector2(17, 58), text, 18, WHITE if text.begins_with("[") else ACCENT)

func _progress_bar(pos: Vector2, fraction: float) -> void:
	draw_rect(Rect2(pos + Vector2(17, 72), Vector2(374, 6)), Color("415660"))
	draw_rect(Rect2(pos + Vector2(17, 72), Vector2(374 * fraction, 6)), ACCENT)

func _furnace_card(mid: Vector2, slot: int) -> void:
	var line := state.line
	var pos := mid + Vector2(-204, -172)
	var reason := line.furnace_blocker(slot)
	var melting := line.slots[slot].melting
	var text := furnace_prompt(slot)
	_panel(Rect2(pos, Vector2(408, 94 if melting else 76 if text else 46)))
	_text(pos + Vector2(17, 30), "Smelter", 21, WHITE, true)
	_text(pos + Vector2(203, 30), "%d / %d scrap" % [line.scrap, line.workshop.storage], 17, TEAL, false, 190)
	_text(pos + Vector2(17, 58), text, 18, ACCENT if reason else WHITE)
	if melting:
		_progress_bar(pos, line.slots[slot].fraction)

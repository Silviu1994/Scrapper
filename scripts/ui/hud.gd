class_name SalvageHUD
extends Control

signal resume_requested
signal close_requested
signal quit_requested
signal sound_requested

const PANEL := Color("0d1b23e8")
const WHITE := Color("f5f5ec")
const ACCENT := Color("ff9c46")
const MUTED := Color("bdd2d8")
const TEAL := Color("7fdfce")
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const KeyBar := preload("res://scripts/ui/key_bar.gd")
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
var target: Node3D
var message := ""
var timer := 0.0
var _kept := "" # An announcement made while the monitor hid the screen.
var _kept_seconds := 0.0
var upgrades := UpgradePanel.new()
var buttons := VBoxContainer.new()
var sound_button: Button
var fit_mode := ""
var fit_hint := ""
var device_title := ""
var storage_title := ""
var device_index := 0
var _bar: Array[Dictionary] = [] # What the key bar shows in this frame.
var _floor := 0.0 # The lowest the hint and the messages reach: above the key bar.
var _top := 0.0 # The lowest a card may reach: above the hint and the messages.
var monitor_open: bool:
	get: return upgrades.visible

func initialize(cutter: SalvageTool, pilot: FirstPersonController) -> void:
	tool = cutter
	player = pilot
	state = tool.state
	state.inventory_changed.connect(_inventory_changed)
	font.font_names = PackedStringArray(["Bahnschrift", "Arial"])
	heavy.font_names = font.font_names
	heavy.font_weight = 700
	add_child(upgrades)
	upgrades.setup(tool, font, heavy)
	upgrades.close_requested.connect(close_requested.emit)

	add_child(buttons)
	buttons.set_anchors_preset(Control.PRESET_CENTER)
	buttons.offset_left = -124
	buttons.offset_right = 124
	buttons.offset_top = -27
	buttons.add_theme_constant_override("separation", 10)
	_menu_button(buttons, "Resume", resume_requested.emit, true)
	sound_button = _menu_button(buttons, "Sound", sound_requested.emit)
	_menu_button(buttons, "Quit", quit_requested.emit)
	update_sound()
	buttons.hide()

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

func update_sound() -> void:
	sound_button.text = "Sound   /   On" if state.sound_enabled else "Sound   /   Off"

func _inventory_changed() -> void:
	queue_redraw()

func show_station(title: String) -> void:
	upgrades.visible = title == "Upgrades"
	if upgrades.visible:
		upgrades.refresh()
	timer = 0
	if _kept and not upgrades.visible:
		notify(_kept, _kept_seconds)
		_kept = ""
	queue_redraw()

func show_pause(value: bool) -> void:
	buttons.visible = value
	queue_redraw()

func focus(node: Node3D) -> void:
	target = node
	queue_redraw()

func notify(text: String, seconds := 2.0) -> void:
	message = text
	timer = 0.0 if text.is_empty() else seconds
	queue_redraw()

# A message that must be seen. It waits for the monitor to close.
func announce(text: String, seconds: float) -> void:
	if monitor_open:
		_kept = text
		_kept_seconds = seconds
	else:
		notify(text, seconds)

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if timer > 0.0:
		timer -= delta
	if not monitor_open:
		queue_redraw()

func _text(pos: Vector2, text: String, px: int, color := WHITE, bold := false, width := -1.0) -> void:
	draw_string(heavy if bold else font, pos, text, HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT, width, px, color)

func _panel(rect: Rect2) -> void:
	draw_rect(rect, PANEL)
	draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), ACCENT)

func _draw() -> void:
	if not state or monitor_open:
		return
	var mid := size / 2
	if get_tree().paused:
		draw_rect(Rect2(Vector2.ZERO, size), Color("09151ddc"))
		draw_rect(Rect2(mid - Vector2(206, 164), Vector2(412, 333)), Color("10232e"))
		draw_rect(Rect2(mid - Vector2(206, 164), Vector2(412, 4)), ACCENT)
		_text(mid - Vector2(300, 118), "SCRAP TOWN   /   " + place.title.to_upper(), 18, ACCENT, true, 600)
		_text(mid - Vector2(300, 64), "Paused", 44, WHITE, true, 600)
		var kept := ("Your credits are kept. Quitting now loses this contract's ingots." if state.line.contract
				else "Your credits and your iron are kept.")
		_text(mid + Vector2(-325, 201), kept, 19, MUTED, true, 650)
		var walking := "WASD   Move     Shift   Sprint     Space   Jump     E   Interact"
		if state.line.contract:
			walking += " / Carry / Set down     G   Drop     Hold LMB   Salvage"
		_text(mid + Vector2(-550, 242), walking, 20, MUTED, false, 1100)
		if state.line.contract:
			var keys := "0  Auto    1  Screwdriver    2  Wrench    3  Cutter    5  Plasma    "
			keys += "B  Edit plot    F  Fit parts    " if place.keeps_layout else ""
			_text(mid + Vector2(-550, 282), keys + "V  Mechanic view", 20, MUTED, false, 1100)
		return
	if not state.line.contract:
		_bar = KeyBar.entries(tool)
		_draw_idle(mid)
		return
	if tool.mechanic.on:
		# Right under the contract count, as wide and on the same right edge.
		_panel(Rect2(size.x - 359, 87, 323, 45))
		_text(Vector2(size.x - 340, 116), "MECHANIC VIEW", 17, ACCENT, true)
		_text(Vector2(size.x - 102, 116), mechanic_key(), 17, WHITE, true)
	var carrying_device := not state.line.held_device.is_empty()
	var hands_free := not state.line.hands_full()
	# A yard with a contract of its own has no layout to edit.
	var show_device_key := place.keeps_layout and fit_mode.is_empty() and not carrying_device
	_panel(Rect2(36, 34, 349, 112 if show_device_key else 83))
	_text(Vector2(56, 64), place.title.to_upper(), 17, ACCENT, true)
	_contract_count()
	var span := BuildingModules.FRAME_CELL
	_text(Vector2(215, 64), "%d × %d × %d m cells" % [span, span, BuildingModules.HEIGHT], 17, TEAL, true)
	if fit_mode in FIT_OPTIONS:
		_text(Vector2(56, 98), "Fitting   /   " + FIT_OPTIONS[fit_mode], 24, WHITE, true)
		_draw_fitting(mid)
		return
	if place.keeps_layout:
		_text(Vector2(56, 98), "B   Edit layout", 21, WHITE, true)
		_text(Vector2(228, 98), "F   Fit parts", 21, WHITE, true)
	if show_device_key:
		_text(Vector2(56, 129), "F  then  6     Place devices", 18, MUTED, true)
	_stock(size.y - 36)
	_bar = KeyBar.entries(tool)
	var hint := "" if timer > 0 and hands_free else _line_hint()
	_stack_messages(hint)
	if hands_free and target is ScrapComponent:
		_component_card(mid, target)
	elif target is WorkshopRadio:
		if hands_free:
			_radio_card(mid, target)
	elif target is Gear or target is GearStand:
		var gear: Gear = target if target is Gear else target.gear
		if hands_free or state.line.held_gear == gear.title:
			_gear_card(mid, gear)
	elif target is WorkshopRack and not carrying_device:
		var rack := target as WorkshopRack
		var pos := Vector2(mid.x - 204, _top - 76)
		_panel(Rect2(pos, Vector2(408, 76)))
		_text(pos + Vector2(17, 30), rack.title, 21, WHITE, true)
		_text(pos + Vector2(203, 30), rack.status(), 17, TEAL, false, 190)
		_text(pos + Vector2(17, 58), rack.prompt(), 18, WHITE)
	elif not carrying_device and target is FurnaceButton:
		_furnace_card(mid)
	elif target is ContractBoard:
		_board_card(mid, target)
	elif target is SolBooth:
		_booth_card(mid, target)
	elif not carrying_device and target is RollerButton:
		_roller_card(mid, target.scrapper)
	elif not carrying_device and target is ContractButton:
		_contract_card(mid)
	elif not carrying_device and target is Station:
		_machine_card(mid, target.title)
	_draw_messages(mid, hint)

# The key beside MECHANIC VIEW. With empty hands the key bar already says it.
func mechanic_key() -> String:
	return "[ V ]" if state.line.hands_full() else ""

# With no contract running: nothing is counted, held or worked, so only what still answers is shown.
func _draw_idle(mid: Vector2) -> void:
	var hint := "" if timer > 0 and not state.line.held_gear else _line_hint()
	_stack_messages(hint)
	if target is WorkshopRadio:
		_radio_card(mid, target)
	elif target is Gear or target is GearStand:
		_gear_card(mid, target if target is Gear else target.gear)
	elif target is ContractBoard:
		_board_card(mid, target)
	elif target is SolBooth:
		_booth_card(mid, target)
	_draw_messages(mid, hint)

# From the bottom up: the key bar, the hint, the message, then any card that sits low.
func _stack_messages(hint: String) -> void:
	_floor = size.y - 36 - (KeyBar.HEIGHT + 8 if _bar else 0.0)
	_top = _floor - (59 if hint else 0) - (56 if timer > 0 else 0)

func _draw_messages(mid: Vector2, hint: String) -> void:
	KeyBar.draw(self, _bar, mid.x, size.y - 36 - KeyBar.HEIGHT)
	if hint:
		# Wider for a long line, so none is cut off.
		var width := maxf(496, font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 32)
		draw_rect(Rect2(mid.x - width / 2, _floor - 51, width, 51), PANEL)
		_text(Vector2(mid.x - width / 2, _floor - 18), hint, 20, WHITE, false, width)
	if timer > 0:
		var y := _floor - (107 if hint else 48)
		var width := maxf(496, heavy.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 32)
		draw_rect(Rect2(mid.x - width / 2, y, width, 48), PANEL)
		_text(Vector2(mid.x - width / 2, y + 31), message, 20, WHITE, true, width)
	_crosshair(mid, ACCENT if target else WHITE)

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
	var options := FIT_OPTIONS.keys()
	for i in options.size():
		var selected: bool = fit_mode == options[i]
		var label := "%d   %s" % [i + 1, FIT_OPTIONS[options[i]]]
		var pos := origin + Vector2(10 + i * 100, 54)
		draw_rect(Rect2(pos, Vector2(96, 46)), TEAL if selected else Color("294552"))
		_text(pos + Vector2(0, 29), label, 15, Color("10222c") if selected else WHITE, true, 96)
		if selected:
			draw_rect(Rect2(pos + Vector2(28, 46), Vector2(40, 4)), ACCENT)
	var action := "Place" if device else "Fit"
	_text(origin + Vector2(0, 133), "LMB   %s       •       RMB   Remove       •       F   Back" % action, 19, MUTED, true, 920)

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
	var pos := Vector2(size.x - 359, 34)
	_panel(Rect2(pos, Vector2(323, 45)))
	_text(pos + Vector2(19, 30), "Contract %d / %d iron" % [line.melted, line.contract.minimum_iron],
			21, TEAL if line.iron_missing() == 0 else WHITE, true)

func _board_card(mid: Vector2, board: ContractBoard) -> void:
	var terms := board.terms
	var pos := Vector2(mid.x - 204, minf(size.y - 208, _top - 76))
	_panel(Rect2(pos, Vector2(408, 76)))
	_text(pos + Vector2(17, 30), terms.title, 21, WHITE, true)
	_text(pos + Vector2(203, 30), "at least %d iron" % terms.minimum_iron, 17, TEAL, false, 190)
	var held := state.line.held_gear
	_text(pos + Vector2(17, 58), "Put the %s down first" % held if held else board.prompt(), 18,
			ACCENT if held or not board.open else WHITE)

func _booth_card(mid: Vector2, booth: SolBooth) -> void:
	var pos := Vector2(mid.x - 204, minf(size.y - 208, _top - 76))
	_panel(Rect2(pos, Vector2(408, 76)))
	_text(pos + Vector2(17, 30), booth.title, 21, WHITE, true)
	_text(pos + Vector2(203, 30), "%d credits" % booth.save.credits, 17, TEAL, false, 190)
	_text(pos + Vector2(17, 58), booth.prompt(), 18, WHITE)

func _contract_card(mid: Vector2) -> void:
	var line := state.line
	var pos := mid + Vector2(-204, 52)
	var missing := line.iron_missing()
	_panel(Rect2(pos, Vector2(408, 76)))
	_text(pos + Vector2(17, 30), "Contract", 21, WHITE, true)
	_text(pos + Vector2(203, 30), "%d / %d iron" % [line.melted, line.contract.minimum_iron], 17, TEAL, false, 190)
	var usable := not missing and not line.held_gear
	_text(pos + Vector2(17, 58), contract_prompt(), 18, WHITE if usable else ACCENT)

func contract_prompt() -> String:
	var missing := state.line.iron_missing()
	if missing:
		return "%d more iron to melt" % missing
	# E sets the ladder down first, whatever is aimed at.
	var held := state.line.held_gear
	return "Put the %s down first" % held if held else "[ E ]   End the contract"

func _gear_card(mid: Vector2, gear: Gear) -> void:
	var held := state.line.held_gear == gear.title
	var action := "[ E ]   Pick up"
	if target is GearStand:
		action = "[ E ]   Hang the %s up" % gear.title if held else (
				"The %s is here" % gear.title if gear.at_home() else "[ E ]   Bring the %s back" % gear.title)
	elif gear is Ladder and (gear as Ladder).form != Ladder.Form.FOLDED:
		action = "[ E ]   Pick up   /   Walk into it to climb"
	var pos := mid + Vector2(-204, 52)
	_panel(Rect2(pos, Vector2(408, 76)))
	_text(pos + Vector2(17, 30), gear.title.capitalize(), 21, WHITE, true)
	_text(pos + Vector2(17, 58), action, 18, WHITE)

func _line_hint() -> String:
	var line := state.line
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
		if target is Station and target.title == "Workbench" and line.is_valuable(line.held):
			return ""
		if line.catalog[line.held].kind == "board":
			return "Motherboard   /   Workbench or component rack"
		var destination := line.waste_destination(line.held)
		if target is Station and target.title == destination:
			return ""
		if destination.is_empty():
			destination = "Workbench" if line.is_valuable(line.held) else "Recycler"
		return "%s   /   Take to the %s" % [title, destination]
	if target is WorkshopRadio:
		return ""
	if target is PushButton or target is Station and (target.title in ["Recycler", "Smelter", "Workbench"]
			or ScrapLine.WASTE_STATIONS.has(target.title)):
		return ""
	if target is ScrapComponent and target.data.has("object_id") and not line.detached(target.id):
		if target.data.get("freestanding", false) and line.blocker(target.id).is_empty():
			return ""
		if ScrapLine.device_part(target.data) and not target.data.get("fixed", false):
			var loaded := line.loaded_part(target.data.object_id)
			if loaded:
				return line.load_blocker(loaded)
			return "[ E ] Carry " + target.data.object_title.to_lower()
		if "steel" in target.data.connections and not Connections.owned("plasma", state):
			return "The cutter is sold at the Sol booth"
		return ""
	if line.shredding:
		return "Shredding %s   /   %d%%" % [line.catalog[line.shredding].title, floori(100 * line.shred_fraction)]
	if line.melting:
		return "Melting   /   %d%%" % floori(100 * line.melt_fraction)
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
	var label := "Crafting part" if valuable else "%d scrap" % ScrapLine.scrap_for(part.data)
	var prompt := "[ E ]   Pick up   /   Take to Recycler"
	if not waste.is_empty():
		label = "%s waste" % String(part.data.material).capitalize()
		prompt = "[ E ]   Take to the " + waste
	if loose and valuable:
		var width := WorkshopRack.Slots.span(WorkshopRack.Slots.size_of(part.data))
		label = "Crafting part  ·  %d U" % width
		prompt = "[ E ]   Retrieve from rack" if part.id in line.racked_parts else "[ E ]   Take   /   Workbench or rack"
		if part.data.get("no_upgrade", false):
			label = "Salvaged part  ·  %d U" % width
			prompt = prompt.replace("Workbench or rack", "Component rack")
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
		if not reason and index >= 0:
			reason = tool.too_far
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
		if part.bolts.is_empty():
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
					prompt = "Bolts on top   /   Climb up with the ladder" if player.eyes.global_position.y < part.global_position.y else "Two bolts on top, one over each beam"
				"stair_treads", "stair_landing":
					prompt = "Two bolts on the outside of the stairs"
		if steel:
			if index >= 0:
				prompt = "End %d   /   Hold LMB to cut" % (index + 1)
			else:
				prompt = "Aim at the other teal cut line" if removed else "Aim at a teal cut line near either end"
		elif index >= 0:
			var joint := "Screw" if line.connection(part.id, index) == "screw" else "Bolt"
			prompt = "%s %d   /   Hold LMB" % [joint, index + 1]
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
	var pos := Vector2(mid.x - 246, minf(size.y - 144, _top - 96))
	_panel(Rect2(pos, Vector2(492, 96)))
	var nameplate := radio.station_name if radio.powered else "Workshop radio   /   Off"
	_text(pos + Vector2(20, 35), nameplate, 22, WHITE, true)
	if not state.sound_enabled:
		_text(pos + Vector2(299, 34), "Sound off in pause menu", 16, ACCENT, true)
	else:
		_text(pos + Vector2(309, 34), "VOL", 16, MUTED, true)
		for i in 5:
			var color := TEAL if i < radio.level else Color("405664")
			draw_rect(Rect2(pos + Vector2(354 + 24 * i, 20), Vector2(18, 15)), color)
	_text(pos + Vector2(20, 72), "[ E ]  Switch %s" % ("off" if radio.powered else "on"), 18, WHITE, true)
	_text(pos + Vector2(171, 72), "[ R ]  Tune", 18, WHITE, true)
	_text(pos + Vector2(293, 72), "Wheel  or  + / −   Volume", 17, WHITE)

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
	elif title == "Workbench":
		status = "%d parts on rack" % line.racked_parts.size()
		action = "[ E ]   Craft equipment"
		if line.is_valuable(line.held):
			status = "Part in hand"
			action = "[ E ]   Open crafting recipes"
		elif line.held:
			action = "Take this load to the Recycler"
	elif smelter:
		progress = line.melt_fraction
		active = line.melting
		if line.ready_iron:
			status = "Ingot in the tray"
		if line.held:
			action = tool.town.smelter_refusal()
		elif line.ready_iron and not line.hands_full():
			action = "[ E ]   Take the ingot"
		elif line.melting:
			action = "Melting an ingot"
		elif not line.furnace_blocker():
			action = "Press the button by the furnace door"
		elif line.scrap:
			action = line.furnace_blocker()
		else:
			action = "Scrap comes through the wall"
	else:
		var scrapper := tool.town.scrapper
		active = line.shredding != ""
		progress = line.shred_fraction
		status = "%d / %d scrap" % [line.scrap, ScrapLine.SCRAP_PER_INGOT]
		action = "Bring a metal load"
		if line.is_valuable(line.held):
			action = "Keep intact   /   Workbench or rack"
		elif line.held and not scrapper.is_down():
			action = "Fold the rollers down first"
		elif line.held and not active:
			action = "[ E ]   Deposit " + line.catalog[line.held].title
			status = "+%d scrap" % ScrapLine.scrap_for(line.catalog[line.held])
		elif active:
			action = "Shredding " + line.catalog[line.shredding].title
		elif not scrapper.is_down():
			action = "Folded up   /   Use the button beside it"
	var height := 94 if active else 76
	_panel(Rect2(pos, Vector2(408, height + 28 if smelter else height)))
	_text(pos + Vector2(17, 30), title, 21, WHITE, true)
	_text(pos + Vector2(203, 30), status, 17, TEAL, false, 190)
	_text(pos + Vector2(17, 58), action, 18, WHITE)
	if smelter:
		_text(pos + Vector2(17, 85), "%d scrap = 1 iron ingot" % ScrapLine.SCRAP_PER_INGOT, 17, MUTED)
		_text(pos + Vector2(203, 85), "%d / %d scrap" % [line.scrap, ScrapLine.SCRAP_PER_INGOT], 17, TEAL, false, 190)
		pos.y += 28
	if active:
		_progress_bar(pos, progress)

func roller_prompt(scrapper: Scrapper) -> String:
	if scrapper.waiting:
		var refused := scrapper.blocker()
		return refused if refused else "%s   /   [ E ] Send it back" % scrapper.waiting
	var reason := "Moving" if scrapper.moving() else scrapper.blocker()
	return reason if reason else "[ E ]   Fold the rollers " + ("up" if scrapper.goal > 0.0 else "down")

func _roller_card(mid: Vector2, scrapper: Scrapper) -> void:
	var pos := mid + Vector2(-204, -144)
	var text := roller_prompt(scrapper)
	_panel(Rect2(pos, Vector2(408, 76)))
	_text(pos + Vector2(17, 30), "Recycler rollers", 21, WHITE, true)
	_text(pos + Vector2(17, 58), text, 18, WHITE if text.begins_with("[") else ACCENT)

func _progress_bar(pos: Vector2, fraction: float) -> void:
	draw_rect(Rect2(pos + Vector2(17, 72), Vector2(374, 6)), Color("415660"))
	draw_rect(Rect2(pos + Vector2(17, 72), Vector2(374 * fraction, 6)), ACCENT)

func _furnace_card(mid: Vector2) -> void:
	var line := state.line
	var pos := mid + Vector2(-204, -172)
	var reason := line.furnace_blocker()
	_panel(Rect2(pos, Vector2(408, 94 if line.melting else 76)))
	_text(pos + Vector2(17, 30), "Smelter", 21, WHITE, true)
	_text(pos + Vector2(203, 30), "%d / %d scrap" % [line.scrap, ScrapLine.SCRAP_PER_INGOT], 17, TEAL, false, 190)
	_text(pos + Vector2(17, 58), reason if reason else "[ E ]   Melt one ingot", 18, ACCENT if reason else WHITE)
	if line.melting:
		_progress_bar(pos, line.melt_fraction)

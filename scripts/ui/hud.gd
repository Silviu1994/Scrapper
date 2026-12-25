class_name SalvageHUD
extends Control

signal resume_requested
signal continue_requested
signal close_requested
signal quit_requested
signal sound_requested

const PANEL := Color("0d1b23e8")
const WHITE := Color("f5f5ec")
const ACCENT := Color("ff9c46")
const MUTED := Color("bdd2d8")
const TEAL := Color("7fdfce")
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const FIT_OPTIONS := {
	"panel": "Panel", "single_door": "Door", "plate": "Roof plate",
	"shelf": "Storage", "double_door": "Double door", "device": "Devices", "stairs": "Stairs",
	"window_panel": "Window", "vent_panel": "Vent",
}
var font := SystemFont.new()
var heavy := SystemFont.new()
var tool: SalvageTool
var player: FirstPersonController
var crawler: Node3D
var region: SiteManager
var state: GameState
var target: Node3D
var message := ""
var timer := 0.0
var last_pending := 0
var upgrades := UpgradePanel.new()
var buttons := VBoxContainer.new()
var completion := HBoxContainer.new()
var quit_button: Button
var completion_quit: Button
var sound_button: Button
var quit_failed := false
var block_map := preload("res://scripts/ui/block_map.gd").new()
var pause_status := ""
var fit_mode := ""
var fit_hint := ""
var device_title := ""
var storage_title := ""
var device_index := 0
var monitor_open: bool:
	get: return upgrades.visible

func initialize(sites: SiteManager, cutter: SalvageTool, pilot: FirstPersonController, factory: Node3D) -> void:
	region = sites
	tool = cutter
	player = pilot
	crawler = factory
	state = tool.state
	last_pending = state.pending()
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
	quit_button = _menu_button(buttons, "Save and quit", quit_requested.emit)
	update_sound()
	buttons.hide()

	add_child(completion)
	completion.set_anchors_preset(Control.PRESET_CENTER)
	completion.offset_left = -256
	completion.offset_right = 256
	completion.offset_top = 92
	completion.add_theme_constant_override("separation", 16)
	_menu_button(completion, "Keep salvaging", continue_requested.emit, true)
	completion_quit = _menu_button(completion, "Save and quit", quit_requested.emit)
	completion.hide()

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

func show_completion(value: bool, can_save := true) -> void:
	completion.visible = value
	quit_failed = false
	completion_quit.text = "Save and quit" if can_save else "Quit"
	if value:
		buttons.hide()
		timer = 0
		completion.get_child(0).grab_focus()
	queue_redraw()

func save_error() -> void:
	var button := completion_quit if completion.visible else quit_button
	button.text = "Quit without saving"
	quit_failed = true
	queue_redraw()

func update_sound() -> void:
	sound_button.text = "Sound   /   On" if state.sound_enabled else "Sound   /   Off"

func _inventory_changed() -> void:
	if last_pending > 0 and state.pending() == 0 and not monitor_open:
		notify("Stored   /   %d iron ingots" % state.refined.metal)
	last_pending = state.pending()
	queue_redraw()

func show_station(title: String) -> void:
	upgrades.visible = title == "Upgrades"
	if upgrades.visible:
		upgrades.refresh()
	timer = 0
	queue_redraw()

func show_pause(value: bool, save_status := "", can_save := true) -> void:
	buttons.visible = value
	quit_failed = false
	pause_status = save_status
	quit_button.text = "Save and quit" if can_save else "Quit"
	queue_redraw()

func focus(node: Node3D) -> void:
	target = node
	queue_redraw()

func notify(text: String) -> void:
	message = text
	timer = 0.0 if text.is_empty() else 2.0
	queue_redraw()

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if timer > 0.0:
		timer -= delta
	# Foot waypoints also track the player's position and heading while walking.
	if not monitor_open:
		queue_redraw()

func _text(pos: Vector2, text: String, px: int, color := WHITE, bold := false, width := -1.0) -> void:
	draw_string(heavy if bold else font, pos, text, HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT, width, px, color)

func _panel(rect: Rect2) -> void:
	draw_rect(rect, PANEL)
	draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), ACCENT)

func _draw_completion(mid: Vector2) -> void:
	# Block mounts and the line's fixed mounts are distinct. A pallet from a
	# block mount can also be in the line while carried, dropped or shredding.
	var total := region.block.parts.size()
	var removed_count := 0
	for part: SalvagePart in region.block.parts.values():
		removed_count += int(part.removed)
	for id: String in state.line.catalog:
		if not state.line.custom_plot and ScrapLine.LAYOUT.retired_building_part(state.line.catalog[id]):
			continue
		if state.line.catalog[id].has("bolts"):
			total += 1
			removed_count += int(state.line.detached(id))
	draw_rect(Rect2(Vector2.ZERO, size), Color("06141da8"))
	draw_rect(Rect2(mid - Vector2(318, 202), Vector2(636, 404)), Color("10232efb"))
	draw_rect(Rect2(mid - Vector2(318, 202), Vector2(636, 5)), TEAL)
	_text(mid + Vector2(-310, -150), "SCRAP TOWN     /     DEMO COMPLETE", 18, TEAL, true, 620)
	_text(mid + Vector2(-310, -94), "The First Block cleared", 43, WHITE, true, 620)
	_text(mid + Vector2(-310, -52), "The gate is down. You can now salvage the fence.", 21, MUTED, false, 620)
	draw_rect(Rect2(mid + Vector2(-256, -16), Vector2(512, 3)), Color("415660"))
	draw_rect(Rect2(mid + Vector2(-256, -16), Vector2(512.0 * removed_count / total, 3)), TEAL)
	_text(mid + Vector2(-256, 21), "PARTS REMOVED", 16, MUTED, true)
	_text(mid + Vector2(-256, 56), "%d / %d" % [removed_count, total], 28, WHITE, true)
	_text(mid + Vector2(-34, 21), "IRON INGOTS", 16, MUTED, true)
	_text(mid + Vector2(-34, 56), str(state.refined.metal), 28, WHITE, true)
	_text(mid + Vector2(122, 21), "PARTS ON RACK", 16, MUTED, true)
	_text(mid + Vector2(122, 56), str(state.line.racked_parts.size()), 28, WHITE, true)
	if quit_failed:
		_text(mid + Vector2(-310, 178), "Save failed. Keep salvaging to retry or quit without saving.", 18, ACCENT, true, 620)
	else:
		_text(mid + Vector2(-310, 178), "Esc   /   Keep salvaging", 17, MUTED, false, 620)

func _draw() -> void:
	if not state or monitor_open:
		return
	var mid := size / 2
	if completion.visible:
		_draw_completion(mid)
		return
	if get_tree().paused:
		draw_rect(Rect2(Vector2.ZERO, size), Color("09151ddc"))
		draw_rect(Rect2(mid - Vector2(206, 164), Vector2(412, 333)), Color("10232e"))
		draw_rect(Rect2(mid - Vector2(206, 164), Vector2(412, 4)), ACCENT)
		var title := "MY PLOT" if region.custom_plot else "THE FIRST BLOCK"
		_text(mid - Vector2(300, 118), "SCRAP TOWN   /   " + title, 18, ACCENT, true, 600)
		_text(mid - Vector2(300, 64), "Paused", 44, WHITE, true, 600)
		if quit_failed:
			_text(mid + Vector2(-325, 201), "Save failed. Resume to retry or quit without saving.", 19, ACCENT, true, 650)
		elif pause_status:
			_text(mid + Vector2(-325, 201), pause_status, 19, MUTED, true, 650)
		_text(mid + Vector2(-550, 242), "WASD   Move     Shift   Sprint     Space   Jump     E   Interact / Carry / Set down     G   Drop     Hold LMB   Salvage", 20, MUTED, false, 1100)
		var shortcut := "B  Edit plot     F  Fit parts" if region.custom_plot else "M  Map"
		_text(mid + Vector2(-550, 282), "0  Auto     1  Wrench     2  Ratchet     3  Cutter     4  Screwdriver     5  Plasma     " + shortcut, 20, MUTED, false, 1100)
		return
	if map_visible():
		block_map.draw(self)
		return
	var carrying_device := not state.line.held_device.is_empty()
	var hands_free := not state.line.hands_full()
	var show_device_key := region.custom_plot and fit_mode.is_empty() and not carrying_device
	_panel(Rect2(36, 34, 349, 112 if show_device_key else 83))
	if carrying_device:
		_text(Vector2(56, 64), "MY PLOT" if region.custom_plot else "THE FIRST BLOCK", 17, ACCENT, true)
		_text(Vector2(56, 98), "[ R ]  Rotate 90°", 21, WHITE, true)
	elif region.custom_plot:
		_text(Vector2(56, 64), "MY PLOT", 17, ACCENT, true)
		var span := BuildingModules.FRAME_CELL
		_text(Vector2(215, 64), "%d × %d × %d m cells" % [span, span, BuildingModules.HEIGHT], 17, TEAL, true)
		if fit_mode in FIT_OPTIONS:
			_text(Vector2(56, 98), "Fitting   /   " + FIT_OPTIONS[fit_mode], 24, WHITE, true)
			_draw_fitting(mid)
			return
		_text(Vector2(56, 98), "B   Edit layout", 21, WHITE, true)
		_text(Vector2(228, 98), "F   Fit parts", 21, WHITE, true)
		if show_device_key:
			_text(Vector2(56, 129), "F  then  6     Place devices", 18, MUTED, true)
	else:
		_block_goal()
		_waypoint()
	var bottom := size.y - 36
	_stock(bottom)
	if hands_free:
		_panel(Rect2(36, bottom - 153, 323, 45))
		var selector := "AUTO" if tool.mode == "auto" else "TOOL"
		_text(Vector2(55, bottom - 124), selector, 16, ACCENT, true)
		_text(Vector2(127, bottom - 124), Connections.LABEL[tool.active_tool], 19, WHITE, true)
	var hint := ""
	if hands_free and target is SalvagePart and not target.removed:
		_part_card(mid, target)
	elif hands_free and target is ScrapComponent:
		_component_card(mid, target)
	elif target is WorkshopRadio:
		if hands_free:
			_radio_card(mid, target)
	elif target is WorkshopRack and not carrying_device:
		var rack := target as WorkshopRack
		var pos := Vector2(mid.x - 204, bottom - (145 if timer > 0 else 76))
		_panel(Rect2(pos, Vector2(408, 76)))
		_text(pos + Vector2(17, 30), rack.title, 21, WHITE, true)
		_text(pos + Vector2(203, 30), rack.status(), 17, TEAL, false, 190)
		_text(pos + Vector2(17, 58), rack.prompt(), 18, WHITE)
	elif not carrying_device and target is Station:
		_machine_card(mid, target.title)
	elif hands_free and not region.custom_plot and region.departure_locked() and region.is_block_closed():
		hint = "Aim at an orange bolt and hold LMB" if not state.purchased else "0 Auto  1 Wrench  2 Ratchet  3 Cutter  4 Driver  5 Plasma"
	var task := _line_hint()
	if task:
		hint = task
	elif state.carried() == state.capacity and not target is Station and not target is ScrapComponent:
		hint = "Backpack full   /   Unload at the Shredder"
	elif not target and state.carried() > 0:
		hint = "Unload at the Shredder beside the ramp"
	elif not target and state.pending() > 0:
		hint = "Refining   /   %d queued     •     %d iron ingots" % [state.pending(), state.refined.metal]
	if timer > 0 and hands_free:
		hint = ""
	if hint:
		draw_rect(Rect2(mid.x - 248, bottom - 51, 496, 51), PANEL)
		_text(Vector2(mid.x - 248, bottom - 18), hint, 20, WHITE, false, 496)
	if timer > 0:
		var y := bottom - 120 if hint else bottom - 51
		draw_rect(Rect2(mid.x - 248, y, 496, 48), PANEL)
		_text(Vector2(mid.x - 248, y + 31), message, 20, WHITE, true, 496)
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

func _line_hint() -> String:
	var line := state.line
	if target is WorkshopRack and not line.held_device:
		return ""
	if line.held_iron:
		return "%d iron   /   [ E ] Iron rack or Smelter" % line.held_iron
	if line.held and target is ScrapComponent and target.id in line.racked_parts:
		return "Aim at a free shelf space"
	if line.hands_full() and tool.shelf_hint:
		return tool.shelf_hint
	if line.held_device:
		return "%s   /   [ E ] Set down" % tool.town.carried_title()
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
			destination = "Workbench" if line.is_valuable(line.held) else "Shredder"
		var action := "[ G ] Drop" if target is Station else "[ E ] Set down"
		return "%s  /  %s  •  %s" % [title, action, destination]
	if target is WorkshopRadio:
		return ""
	if target is Station and (target.title in ["Shredder", "Smelter", "Workbench"] or ScrapLine.WASTE_STATIONS.has(target.title)):
		return ""
	if target is ScrapComponent and target.data.has("object_id") and not line.detached(target.id):
		if target.data.get("freestanding", false) and line.blocker(target.id).is_empty():
			return ""
		if ScrapLine.device_part(target.data):
			return "[ E ] Carry " + target.data.object_title.to_lower()
		if "steel" in target.data.connections:
			return "0 Auto     5 Plasma cutter" if Connections.owned("plasma", state) else "Install the powered cutter at the Workbench"
		if "seized" in target.data.connections:
			return "0 Auto     1 Wrench     2 Ratchet" if "wrench" in state.purchased else "Install the ratchet at the Workbench"
		return "0 Auto     1 Wrench     4 Screwdriver"
	if line.shreds:
		return "%d scrap   /   Smelter up the ramp" % line.shreds
	if line.output:
		return "Shredder   /   Collect %d scrap" % line.output
	if line.shredding:
		return "Shredding %s   /   %d%%" % [line.catalog[line.shredding].title, floori(100 * line.shred_fraction)]
	if line.pending:
		return "Smelting   /   %d queued   •   %d iron stored" % [line.pending, state.refined.metal]
	if not target:
		for id: String in line.dropped:
			if id not in line.racked_parts and tool.town.parts[id].global_position.distance_to(player.global_position) < 3.0:
				return "Look down at a loose part   /   [ E ] Pick up"
	return ""

func _component_card(mid: Vector2, part: ScrapComponent) -> void:
	var line := state.line
	var index := tool.bolt_index
	var pos := mid + Vector2(-204, 52)
	# Keep the entire service face visible while working on a small object.
	if part.data.has("object_id"):
		pos.y = size.y - 204
	var loose := line.detached(part.id)
	var valuable := line.is_valuable(part.id)
	var waste := line.waste_destination(part.id)
	var label := "Crafting part" if valuable else "%d scrap" % ScrapLine.scrap_for(part.data)
	var prompt := "[ E ]   Pick up   /   Take to Shredder"
	if not waste.is_empty():
		label = "%s waste" % String(part.data.material).capitalize()
		prompt = "[ E ]   Take to the " + waste
	if loose and valuable:
		var width := WorkshopRack.Slots.span(WorkshopRack.Slots.size_of(part.data))
		label = "Crafting part  ·  %d U" % width
		prompt = "[ E ]   Retrieve from rack" if part.id in line.racked_parts else "[ E ]   Take   /   Workbench or rack"
	var reason := ""
	if not loose and part.data.get("freestanding", false):
		reason = line.blocker(part.id)
	elif not loose:
		# Both ends need plasma. Show the tool requirement along the whole member.
		var steel: bool = "steel" in part.data.connections
		reason = line.blocker(part.id, maxi(index, 0) if steel else index, tool.mode)
		if part.data.kind in ["stairs", "floor"] or part.data.get("frame_slot", "").begins_with("stairs_"):
			var access := tool.town.access_blocker(part.id)
			if access:
				reason = access
			elif part.data.kind == "stairs" and reason.begins_with("Remove "):
				reason = "Clear upper walls and roof sections first"
		var removed := 0
		for i in part.bolts.size():
			removed += int(line.progress(part.id, i) == 1.0)
		var screws: bool = "screw" in part.data.connections
		var noun := "screw" if screws else "bolt"
		if screws and part.data.connections.count("screw") < part.bolts.size():
			noun = "fastener"
		if part.bolts.size() > 1:
			noun += "s"
		label = "%d/%d %s  ·  %s" % [removed, part.bolts.size(), "ends cut" if steel else noun,
			"Intact" if valuable else label]
		prompt = "Aim at a fastener"
		if part.data.kind == "wall":
			prompt = "Four bolts on the outside" if part.data.has("sheet") else "One screw at each corner"
		if part.data.kind == "road":
			prompt = "Look down for four corner bolts"
		elif part.data.get("storage", false):
			prompt = "Four bolts on the front lip" if part.data.kind == "shelf" else "Two bolts on the front"
		elif part.data.has("frame_slot"):
			match part.data.kind:
				"wall":
					prompt = "Four bolts on the outside"
				"door":
					prompt = "E   Close door" if part.door_open else "E   Open door   /   Two exterior hinge bolts"
				"roof":
					prompt = "E   Go to roof   /   Bolts on top" if player.eyes.global_position.y < part.global_position.y else "Two bolts on top, one over each beam"
				"shelf":
					prompt = "Two bolts on the front of the shelf"
				"stair_treads", "stair_landing":
					prompt = "Two bolts on the outside of the stairs"
		elif part.data.has("footprint"):
			if part.data.kind == "stairs":
				prompt = "Two bolts at the foot of the stairs"
			elif part.data.kind == "floor":
				prompt = "Look up just inside the entrance"
			elif part.data.get("upper", false):
				prompt = "Bolts above the top landing" if part.data.kind == "roof" else "Four corner screws upstairs inside"
			elif part.data.get("partition", false):
				prompt = "Four corner screws  /  Work from either side"
			elif part.data.get("interior_post", false):
				prompt = "Two bolts inside the bay" if part.data.footprint.has("tiles") else "Two bolts facing the entrance"
			elif part.data.kind == "door":
				prompt = "Two bolts outside on the shutter"
			elif part.data.kind == "machine":
				prompt = "Find both bolts on the front"
			elif part.data.kind == "roof":
				prompt = "Two bolts along the front edge" if part.data.footprint.get("shutter", false) else "Two bolts above the front bays"
			elif part.to_local(player.eyes.global_position).z < 0:
				prompt = "Find the screws outside" if screws else "Find the bolts outside"
		if part.data.kind == "cable":
			var left_done := line.progress(part.id, 0) == 1 and line.progress(part.id, 1) == 1
			var right_done := line.progress(part.id, 2) == 1 and line.progress(part.id, 3) == 1
			if left_done or right_done:
				prompt = "Continue at clamp B" if left_done else "Continue at clamp A"
			else:
				prompt = "Two bolts at each pole"
		if steel:
			if index >= 0:
				prompt = "End %d   /   Hold LMB to cut" % (index + 1)
			else:
				prompt = "Aim at the other cyan mark" if removed else "Aim at a cyan mark near either end"
		elif index >= 0:
			var joint: String = {"seized": "Seized bolt", "screw": "Screw"}.get(line.connection(part.id, index), "Bolt")
			prompt = "%s %d   /   Hold LMB" % [joint, index + 1]
			if reason.begins_with("Requires"):
				reason = joint + "   /   " + reason
	var show_progress := not loose and not reason and index >= 0
	_panel(Rect2(pos, Vector2(408, 94 if show_progress else 76)))
	_text(pos + Vector2(17, 30), part.data.title, 21, WHITE, true)
	_text(pos + Vector2(203, 30), label, 17, MUTED, false, 190)
	_text(pos + Vector2(17, 58), reason if reason else prompt, 18, ACCENT if reason else WHITE)
	if show_progress:
		var amount := line.progress(part.id, index)
		_text(pos + Vector2(332, 58), "%d%%" % floori(amount * 100), 18, ACCENT, true, 60)
		draw_rect(Rect2(pos + Vector2(17, 72), Vector2(374, 6)), Color("415660"))
		draw_rect(Rect2(pos + Vector2(17, 72), Vector2(374 * amount, 6)), ACCENT)

func _radio_card(mid: Vector2, radio: WorkshopRadio) -> void:
	var pos := Vector2(mid.x - 246, size.y - 144)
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
	var progress := line.melt_fraction
	var active := line.pending > 0
	var status := "%d iron stored" % state.refined.metal
	var action := "Bring scrap from the Shredder"
	var waste := line.waste_destination(line.held)
	if ScrapLine.WASTE_STATIONS.has(title):
		var material: String = ScrapLine.WASTE_STATIONS[title]
		active = false
		status = "%s only" % material.capitalize()
		action = "[ E ]   Dispose of load" if waste == title else "Bring %s waste" % material
	elif not waste.is_empty():
		active = false
		status = "Waste in hand"
		action = "Take this load to the " + waste
	elif line.held_iron:
		active = false
		status = "%d in hand" % line.held_iron
		action = "[ E ]   Return ingots" if title == "Smelter" else "Put the ingots away first"
	elif title == "Workbench":
		active = false
		status = "%d parts on rack" % line.racked_parts.size()
		action = "[ E ]   Craft equipment"
		if line.is_valuable(line.held):
			status = "Part in hand"
			action = "[ E ]   Open crafting recipes"
		elif line.held:
			action = "Take this load to the Shredder"
	elif title == "Shredder":
		progress = line.shred_fraction
		active = line.shredding != ""
		status = "%d scrap ready" % line.output if line.output else "Tray empty"
		action = "Bring a salvage load"
		if line.is_valuable(line.held):
			action = "Keep intact   /   Workbench or rack"
		elif line.held and not active:
			action = "[ E ]   Deposit " + line.catalog[line.held].title
			status = "+%d scrap" % ScrapLine.scrap_for(line.catalog[line.held])
		elif line.output and not line.held:
			action = "[ E ]   Collect scrap for the Smelter"
		elif state.carried() and not line.held:
			action = "[ E ]   Unload backpack   /   %d units" % state.carried()
		elif active:
			action = "Shredding " + line.catalog[line.shredding].title
	elif line.shreds:
		action = "[ E ]   Add %d scrap" % line.shreds
	elif line.held:
		action = "Keep intact   /   Workbench or rack" if line.is_valuable(line.held) else "Shred this load first"
	elif line.ready_iron and not line.hands_full():
		status = "%d iron ready" % line.ready_iron
		action = "[ E ]   Take %d for the iron rack" % mini(line.ready_iron, ScrapLine.SETTINGS.iron_batch)
	elif active:
		action = "Making ingots   /   %d queued" % line.pending
	elif line.scrap_remainder:
		action = "Add %d more scrap for an ingot" % (ScrapLine.SCRAP_PER_INGOT - line.scrap_remainder)
	var height := 94 if active else 76
	_panel(Rect2(pos, Vector2(408, height + 28 if smelter else height)))
	_text(pos + Vector2(17, 30), title, 21, WHITE, true)
	_text(pos + Vector2(203, 30), status, 17, TEAL, false, 190)
	_text(pos + Vector2(17, 58), action, 18, WHITE)
	if smelter:
		_text(pos + Vector2(17, 85), "%d scrap = 1 iron ingot" % ScrapLine.SCRAP_PER_INGOT, 17, MUTED)
		_text(pos + Vector2(203, 85), "%d scrap saved" % line.scrap_remainder, 17, TEAL, false, 190)
		pos.y += 28
	if active:
		draw_rect(Rect2(pos + Vector2(17, 72), Vector2(374, 6)), Color("415660"))
		draw_rect(Rect2(pos + Vector2(17, 72), Vector2(374 * progress, 6)), ACCENT)

func _part_card(mid: Vector2, part: SalvagePart) -> void:
	var pos := mid + Vector2(-191, 52)
	var data := part.definition
	var reason := part.locked_reason(tool.tier)
	var joint := "Weld" if data.connection == "weld" else "Bolt"
	if data.connection == "seized":
		joint = "Seized bolt"
	if reason.is_empty():
		reason = Connections.blocker(data.connection, tool.mode, state)
	if reason.begins_with("Requires"):
		reason = joint + "   /   " + reason
	var action := joint + "   /   Hold LMB to detach"
	if not tool.on_connection:
		action = "Aim at the marked " + joint.to_lower()
	elif data.kind == "structure":
		action = "Weld   /   Hold LMB   /   %d m reach" % tool.structure_reach
	_panel(Rect2(pos, Vector2(382, 94)))
	_text(pos + Vector2(17, 30), data.title, 21, WHITE, true)
	var scrap: int = data.yield_items.get("scrap", 0) * ScrapLine.SCRAP_PER_INGOT
	var loot := "Power unit" if data.yield_items.get("electronics", 0) > 0 else "%d scrap" % scrap
	_text(pos + Vector2(248, 30), loot, 17, MUTED, false, 126)
	_text(pos + Vector2(17, 58), reason if reason else action, 18, ACCENT if reason else MUTED)
	draw_rect(Rect2(pos + Vector2(17, 72), Vector2(348, 6)), Color("415660"))
	draw_rect(Rect2(pos + Vector2(17, 72), Vector2(348 * (1.0 - part.remaining / data.durability), 6)), ACCENT)

func map_visible() -> bool:
	return region and not region.custom_plot and Input.is_action_pressed("block_map") and not monitor_open and not get_tree().paused and not completion.visible

func _vehicle_goal() -> String:
	var id := ""
	if target is SalvagePart and not target.removed:
		id = target.vehicle_id
	elif target is ScrapComponent and target.data.has("vehicle_index") and not state.line.detached(target.id):
		id = target.data.object_id
	if id.is_empty():
		return ""
	var counts := region.vehicle_progress(id)
	var title: String = region.vehicles[id].title
	return "%s   /   %d of %d removed" % [title, counts.x, counts.y]

func _block_goal() -> void:
	var line := state.line
	var vehicle := _vehicle_goal() if not line.held else ""
	var message_text := "Collect scrap from the stacks"
	var gate := region.block.parts.Gate
	var lock := region.block.parts.GateLock
	if line.is_valuable(line.held):
		message_text = "Workbench   /   Right at the ramp"
	elif line.held_iron:
		message_text = "Iron rack   /   Beyond the bunk"
	elif vehicle:
		message_text = vehicle
	elif target is ScrapComponent and target.data.has("object_id") and not line.detached(target.id):
		var total := 0
		var removed := 0
		for id: String in line.catalog:
			if line.catalog[id].get("object_id", "") == target.data.object_id:
				total += 1
				removed += int(line.detached(id))
		message_text = "%s   /   %d of %d removed" % [target.data.object_title, removed, total]
	elif gate.removed and not state.block_exited:
		message_text = "Walk out through the gate"
	elif line.held == "block/GateLock":
		message_text = "Set the lock down or shred it"
	elif line.held:
		message_text = "Shredder   /   Outside beside the ramp"
	elif line.shreds:
		message_text = "Smelter   /   Up the ramp on the left"
	elif line.output or line.shredding:
		message_text = "Collect scrap at the Shredder"
	elif line.pending:
		message_text = "Smelting   /   %d queued" % line.pending
	elif state.block_exited:
		message_text = "Demo complete   /   Yard open"
	elif "wrench" not in state.purchased:
		if state.refined.metal >= GameState.UPGRADES.wrench.metal:
			message_text = "Craft ratchet at Workbench"
		elif not _block_marker():
			message_text = "Shred a shutter for 4 iron"
	elif "powered" not in state.purchased:
		var cutter := GameState.UPGRADES.powered
		if state.purchase_blocker("powered").is_empty():
			message_text = "Craft cutter at Workbench"
		elif not state.available_ingredients("Power unit"):
			message_text = "Cutter   /   %d iron + battery box" % cutter.metal
		else:
			message_text = "Cutter   /   Smelt %d more iron" % (cutter.metal - state.refined.metal)
	elif not lock.removed:
		message_text = "Ratchet   /   Undo the gate lock"
	else:
		message_text = "Cutter   /   Cut the gate weld"
	_text(Vector2(56, 64), "SCRAP TOWN     /     DEMO", 16, ACCENT, true)
	_text(Vector2(277, 64), "M   MAP", 16, TEAL, true)
	_text(Vector2(56, 98), "The First Block", 26, WHITE, true)
	draw_rect(Rect2(36, 119, 349, 43), PANEL)
	_text(Vector2(55, 147), message_text, 18, MUTED, true)

func _block_marker() -> SalvagePart:
	var parts := region.block.parts
	if parts.Gate.removed or ("powered" in state.purchased and "wrench" in state.purchased):
		return parts.Gate
	var need := "wrench" if "wrench" not in state.purchased else "powered"
	if state.purchase_blocker(need).is_empty():
		return null
	if state.refined.metal < GameState.UPGRADES[need].metal:
		for i in range(1, 5):
			var stack: SalvagePart = parts["Heap%02d" % i]
			if not stack.removed:
				return stack
	if need == "powered" and not state.available_ingredients("Power unit"):
		for i in range(1, 4):
			var battery: SalvagePart = parts["Battery%02d" % i]
			if not battery.removed:
				return battery
	return null

func _waypoint() -> void:
	var line := state.line
	if target is ScrapComponent and target.data.has("object_id") and not line.held:
		return
	var processing := line.hands_full() or line.output > 0 or line.shreds > 0 or line.shredding != "" or line.pending > 0
	if state.block_exited and not processing:
		return
	var delta := crawler.to_global(Vector3(0, -1.08, -4)) - player.global_position
	var caption := "RAMP"
	var threshold := 4.0
	if not state.block_exited:
		var marker := _block_marker()
		var needed := "wrench" if "wrench" not in state.purchased else "powered"
		if marker and (not region.is_block_closed() or not processing):
			delta = marker.global_position - player.global_position
			caption = "GATE" if marker == region.block.parts.Gate else ("SCRAP" if marker.definition.kind == "stack" else "BATTERY")
			threshold = 2.2
		elif not processing and not state.purchase_blocker(needed).is_empty():
			for id: String in line.catalog:
				if not line.detached(id) and line.catalog[id].has("sign") and not ScrapLine.LAYOUT.retired_building_part(line.catalog[id]):
					delta = line.catalog[id].center - player.global_position
					caption = "SALVAGE"
					break
	var local := crawler.to_local(player.global_position)
	if caption == "RAMP" and local.z >= 0 and local.z < 12 and absf(local.x) < 3:
		return
	if delta.length() < threshold:
		return
	var angle := atan2(delta.x, delta.z) - player.rotation.y
	var pos := Vector2(size.x * 0.5, 58)
	draw_rect(Rect2(pos - Vector2(108, 24), Vector2(216, 48)), PANEL)
	_arrow(pos - Vector2(80, 0), Vector2(sin(angle), cos(angle)), TEAL)
	_text(pos + Vector2(-53, 7), "%s   %d m" % [caption, roundi(delta.length())], 18, WHITE, true)

func _arrow(pos: Vector2, forward: Vector2, color: Color) -> void:
	if forward.is_zero_approx():
		draw_circle(pos, 5, color)
		return
	var wing := forward.orthogonal() * 8
	draw_colored_polygon(PackedVector2Array([pos + forward * 12, pos - forward * 9 + wing,
		pos - forward * 5, pos - forward * 9 - wing]), color)

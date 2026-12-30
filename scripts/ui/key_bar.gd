extends RefCounted

# The small bar at the bottom of the screen: the tools owned, or the keys that work with what is carried.
# An entry is {"caps", "text"} with, as they apply, "icon" for a tool, "lit" for what is in use, "row" for
# a carrying key and "dim" for a key that only works somewhere else.
const HEIGHT := 68.0
const TOOL := 84.0 # The width of a tool's cell.
const EDGE := 8.0
# Auto has an entry of its own. Nothing in the game needs the old powered cutter, though its key still works.
const NO_CELL := ["auto", "powered"]
const CLICK := "LMB" # Drawn as a mouse with its left button lit.
const PANEL_LIT := Color(1.0, 0.61, 0.27, 0.2)
const CAP := Color("294552")
const INK := Color("10222c")
const CREAM := Color("efe6cc")
const STEEL := Color("c3ced2")
const DARK := Color("65767f")

static func entries(tool: SalvageTool) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	# With no job running no tool is held. What is still carried keeps its keys.
	if tool.stowed() and not tool.town.line.hands_full():
		return none
	return _carried(tool) if tool.town.line.hands_full() else _tools(tool)

static func _tools(tool: SalvageTool) -> Array[Dictionary]:
	var purchased := tool.state.purchased
	# The powered and the plasma cutter are one tool in the hand.
	var in_hand := "plasma" if tool.active_tool == "powered" else tool.active_tool
	var found: Array[Dictionary] = []
	var codes := Connections.SLOTS.keys()
	codes.sort()
	for code: Key in codes:
		var mode: String = Connections.SLOTS[code]
		var key := OS.get_keycode_string(code)
		if mode == "auto":
			found.append({"caps": [key], "text": "Auto", "lit": tool.mode == "auto"})
		elif mode not in NO_CELL and Connections.owned(mode, tool.state):
			var lit := mode == in_hand
			var stored := Connections.stored(mode, tool.state)
			var text := Connections.label(tool.active_tool, purchased) if lit else ""
			found.append({"caps": [key], "lit": lit, "dim": stored,
				"icon": ("electric_" if Connections.electric(mode, purchased) else "") + mode,
				"text": "On rack" if stored else text})
	found.append({"caps": ["V"], "text": "Mechanic view", "lit": tool.mechanic.on})
	if tool.target is StandingGear and tool.target.portable:
		found.append(_row(["G"], "Pick up"))
	return found

static func _row(caps: Array, text: String, dim := false) -> Dictionary:
	return {"caps": caps, "text": text, "row": true, "dim": dim}

# What SalvageTool does with E, G, R and T for the load in the hands.
static func _carried(tool: SalvageTool) -> Array[Dictionary]:
	var town := tool.town
	var line := town.line
	var target := tool.target
	var found: Array[Dictionary] = []
	# With the job closed nothing takes a load any more: it can only be set down.
	if not line.contract and not line.held_gear:
		found.append(_row(["G"], "Set down"))
		if line.held_device or ScrapLine.device_part(town.parts[line.held].data):
			found.append(_row(["R"], "Rotate"))
		if line.held_device and town.device.can_turn_over():
			found.append(_row(["T"], "Turn over"))
		if tool.throwing.ready_to_throw():
			found.append(_row([CLICK], "Throw"))
		return found
	# At the cart, and pushing it, the cart says which keys work.
	var at_rigs: Array = town.cart.keys(target) if town.cart else []
	if not at_rigs and town.compactor:
		at_rigs = town.compactor.keys(target)
	for row: Array in at_rigs:
		found.append(_row(row[0], row[1], row[2]))
	if found:
		if tool.throwing.ready_to_throw():
			found.append(_row([CLICK], "Throw"))
		return found
	var own := town.belongings.held() if town.belongings else null
	if own:
		# Set down only on its outline, and back only into the bag.
		if target == own.hooks:
			found.append(_row(["E", "G"], "Set down"))
		elif target == town.belongings.bag:
			found.append(_row(["E"], "Put back"))
		return found
	if line.held_gear:
		var gear := town.held_gear()
		if target is GearStand and target.gear == gear:
			found.append(_row(["E"], "Put back" if gear.worked else "Hang up"))
			found.append(_row(["G"], "Set down"))
		else:
			found.append(_row(["E", "G"], "Set down"))
		# A ladder leans square to the wall.
		if gear.spot.get("form") != Ladder.Form.LEAN:
			found.append(_row(["R"], "Turn"))
	elif line.held_device:
		if target is Scrapper:
			if town.shell_recycler_blocker(line.held_shell()).is_empty():
				found.append(_row(["E"], "Scrap"))
			found.append(_row(["G"], "Set down"))
		else:
			found.append(_row(["E", "G"], "Set down"))
		found.append(_row(["R"], "Rotate"))
		if town.device.can_turn_over():
			found.append(_row(["T"], "Turn over"))
	elif line.held_iron:
		found.append(_iron(town, target))
	else:
		# At a station E works the station, and only G lets go.
		if target is Station and not (target is GearStand or target is Gear and not target.worked):
			var use := _use(town, target)
			if use:
				found.append(_row(["E"], use))
			found.append(_row(["G"], "Drop"))
		elif target is ScrapComponent and target.id in line.racked_parts:
			found.append(_row(["G"], "Drop"))
		else:
			found.append(_row(["E", "G"], "Set down"))
		if ScrapLine.device_part(town.parts[line.held].data):
			found.append(_row(["R"], "Rotate"))
		if tool.throwing.ready_to_throw():
			found.append(_row([CLICK], "Throw"))
	return found

# E is the only key for an ingot. Away from where it works, say where that is.
static func _iron(town: ScrapTown, target: Node3D) -> Dictionary:
	var line := town.line
	var room := line.racked_iron < ScrapLine.SETTINGS.iron_capacity
	if target == town.iron_rack and room:
		return _row(["E"], "Stack")
	if (target is Smelter and not line.return_blocker()
			or target is SmelterTray and not line.return_blocker((target as SmelterTray).slot)):
		return _row(["E"], "Put back")
	if target is PushButton and _presses(town, target):
		return _row(["E"], "Press")
	if target is SideDoor and _door(target):
		return _row(["E"], _door(target))
	var places: Array[String] = []
	if room:
		places.append("iron rack")
	if not line.return_blocker():
		places.append("Smelter")
	return _row(["E"], "At the " + " or ".join(places), true)

# Whether this button would do anything, or only say why not.
static func _presses(town: ScrapTown, button: PushButton) -> bool:
	if button is FoldButton:
		return button.fold.blocker().is_empty()
	return button is FurnaceButton and town.line.furnace_blocker((button as FurnaceButton).slot).is_empty()

static func _door(door: SideDoor) -> String:
	return "" if door.blocker() else ("Close" if door.goal > 0.0 else "Open")

# What E does with a carried part at this station, or nothing where it only refuses.
static func _use(town: ScrapTown, station: Station) -> String:
	var line := town.line
	if station is PushButton:
		return "Press" if _presses(town, station) else ""
	if station is SideDoor:
		return _door(station as SideDoor)
	if station is WorkshopRack:
		return "Store" if not station.iron and line.is_valuable(line.held) else ""
	if ScrapLine.WASTE_STATIONS.has(station.title):
		return "Dispose" if line.waste_destination(line.held) == station.title else ""
	if (station is Scrapper and station.is_down() and not line.shredding and not line.is_valuable(line.held)
			and line.waste_destination(line.held).is_empty() and line.storage_blocker(line.held).is_empty()):
		return "Scrap"
	return ""

static func draw(hud: SalvageHUD, shown: Array[Dictionary], mid: float, top: float) -> void:
	if shown.is_empty():
		return
	var widths := shown.map(func(entry: Dictionary) -> float: return _width(hud, entry))
	var wide: float = widths.reduce(func(sum: float, width: float) -> float: return sum + width, EDGE * 2)
	var panel := Rect2(roundf(mid - wide / 2), top, wide, HEIGHT)
	hud._panel(panel)
	var x := panel.position.x + EDGE
	for i in shown.size():
		var cell := Rect2(x, top, widths[i], HEIGHT)
		if shown[i].get("row", false):
			_draw_row(hud, shown[i], cell)
		else:
			_draw_cell(hud, shown[i], cell)
		x += widths[i]

static func _text_width(hud: SalvageHUD, text: String, px: int) -> float:
	return ceilf(hud.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)

static func _width(hud: SalvageHUD, entry: Dictionary) -> float:
	if entry.has("icon"):
		# The one in hand is as wide as its name needs.
		return maxf(TOOL, _text_width(hud, entry.text, 14) + 18.0)
	if entry.get("row", false):
		return entry.caps.size() * 32.0 + _text_width(hud, entry.text, 19) + 28.0
	return maxf(56.0, _text_width(hud, entry.text, 14) + 22.0)

# A tool, Auto or mechanic view: lit while it is in use.
static func _draw_cell(hud: SalvageHUD, entry: Dictionary, cell: Rect2) -> void:
	var lit: bool = entry.lit
	if lit:
		var box := cell.grow_individual(-2, -4, -2, -4)
		hud.draw_rect(box, PANEL_LIT)
		hud.draw_rect(box, SalvageHUD.ACCENT, false, 2.0)
	var color := SalvageHUD.WHITE if lit else SalvageHUD.MUTED
	if entry.has("icon"):
		var dim: bool = entry.get("dim", false)
		_cap(hud, Rect2(cell.position + Vector2(6, 8), Vector2(20, 20)), entry.caps[0], lit, dim)
		var alpha := 1.0 if lit else (0.4 if dim else 0.75)
		_icon(hud, entry.icon, cell.position + Vector2(cell.size.x / 2 + 8, 26), alpha)
		hud._text(cell.position + Vector2(0, 59), entry.text, 14, color, false, cell.size.x)
		return
	_cap(hud, Rect2(cell.position + Vector2(cell.size.x / 2 - 11, 13), Vector2(22, 22)), entry.caps[0], lit)
	hud._text(cell.position + Vector2(0, 56), entry.text, 14, color, false, cell.size.x)

static func _draw_row(hud: SalvageHUD, entry: Dictionary, cell: Rect2) -> void:
	var dim: bool = entry.dim
	var x := cell.position.x + 12
	for key: String in entry.caps:
		_cap(hud, Rect2(x, cell.position.y + 20, 28, 28), key, false, dim)
		x += 32
	hud._text(Vector2(x + 4, cell.position.y + 41), entry.text, 19, SalvageHUD.MUTED if dim else SalvageHUD.WHITE)

static func _cap(hud: SalvageHUD, rect: Rect2, key: String, lit: bool, dim := false) -> void:
	hud.draw_rect(rect, SalvageHUD.ACCENT if lit else CAP)
	if key == CLICK:
		_mouse(hud, rect.get_center())
		return
	var color := INK if lit else (SalvageHUD.MUTED if dim else SalvageHUD.WHITE)
	hud._text(rect.position + Vector2(0, rect.size.y / 2 + 6), key, 16, color, true, rect.size.x)

static func _mouse(hud: SalvageHUD, at: Vector2) -> void:
	var body := Rect2(at - Vector2(7, 10), Vector2(14, 20))
	hud.draw_rect(Rect2(body.position, Vector2(7, 9)), SalvageHUD.ACCENT)
	hud.draw_rect(body, SalvageHUD.WHITE, false, 1.5)
	hud.draw_line(at + Vector2(-7, -1), at + Vector2(7, -1), SalvageHUD.WHITE, 1.5)
	hud.draw_line(at + Vector2(0, -10), at + Vector2(0, -1), SalvageHUD.WHITE, 1.5)

# About 48 by 40, centred on `at`. A tool with no drawing yet gets a plain box.
static func _icon(hud: SalvageHUD, id: String, at: Vector2, alpha: float) -> void:
	var shade := func(color: Color) -> Color: return Color(color, alpha)
	var box := func(x: float, y: float, w: float, h: float, color: Color) -> void:
		hud.draw_rect(Rect2(x, y, w, h), shade.call(color))
	var orange := SalvageHUD.ACCENT
	var place := func(angle: float) -> void:
		hud.draw_set_transform(at, angle, Vector2.ONE * 1.2)
	match id:
		"screwdriver":
			place.call(-0.6)
			box.call(-20, -6, 17, 12, orange)
			box.call(-16, -6, 2, 12, INK)
			box.call(-11, -6, 2, 12, INK)
			box.call(-3, -4, 4, 8, DARK)
			box.call(1, -2, 15, 4, STEEL)
			box.call(16, -3, 4, 6, STEEL)
		"wrench":
			place.call(-0.6)
			box.call(-13, -3.5, 24, 7, STEEL)
			hud.draw_circle(Vector2(-14, 0), 7, shade.call(STEEL))
			hud.draw_circle(Vector2(-14, 0), 3, INK)
			hud.draw_circle(Vector2(13, 0), 9, shade.call(STEEL))
			box.call(12, -3.5, 11, 7, INK)
		"electric_screwdriver", "electric_wrench":
			place.call(0.0)
			var grip := PackedVector2Array([Vector2(-10, -3), Vector2(0, -3), Vector2(-4, 12), Vector2(-14, 12)])
			hud.draw_colored_polygon(grip, shade.call(DARK))
			box.call(-17, 11, 16, 6, orange)
			box.call(-17, -15, 26, 13, CREAM)
			box.call(-11, -15, 4, 13, orange)
			if id == "electric_screwdriver":
				# A narrow chuck and a long thin bit.
				box.call(9, -11, 4, 5, DARK)
				box.call(13, -9.5, 11, 2, STEEL)
			else:
				# A short, heavy head with a square socket.
				box.call(9, -17, 8, 17, orange)
				box.call(17, -13, 4, 9, STEEL)
				box.call(21, -15, 3, 13, STEEL)
		"plasma":
			place.call(-0.25)
			box.call(-18, -8, 25, 14, DARK)
			box.call(-12, -8, 12, 14, orange)
			for i in 3:
				box.call(-11 + i * 4, -12, 2, 4, Color("b68aff"))
			box.call(-16, 6, 7, 10, DARK)
			box.call(7, -7, 9, 3, STEEL)
			box.call(7, 2, 9, 3, STEEL)
			hud.draw_circle(Vector2(18, -1), 4, shade.call(Color("61f5ff")))
		_:
			place.call(0.0)
			box.call(-12, -12, 24, 24, STEEL)
	hud.draw_set_transform(Vector2.ZERO)

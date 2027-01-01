extends RefCounted

# The small bar at the bottom of the screen: the tools owned, or the keys that work with what is carried.
# An entry is {"caps", "text"} with, as they apply, "icon" for a tool, "lit" for what is in use, "row" for
# a carrying key and "dim" for a key that only works somewhere else.
const HEIGHT := 120.0
const TOOL := 122.0 # The width of a tool's cell.
const TOOL_LABEL_SIZE := 16
# Auto has an entry of its own. Nothing in the game needs the old powered cutter, though its key still works.
const NO_CELL := ["auto", "powered"]
const CLICK := "LMB" # Drawn as a mouse with its left button lit.
const SELECTED := Color("ffcc32")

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


static func draw_tools(hud: SalvageHUD, shown: Array[Dictionary], mid: float, top: float) -> void:
	var cells := shown.filter(_is_tool_cell)
	var widths: Array[float] = []
	var x := mid
	for entry: Dictionary in cells:
		var width := maxf(TOOL, ceilf(hud._label_width(entry.text, TOOL_LABEL_SIZE)) + 22.0)
		widths.append(width)
		x -= width / 2.0
	for i in cells.size():
		var entry: Dictionary = cells[i]
		var width := widths[i]
		var center := x + width / 2.0
		var tint := SELECTED if entry.lit else (SalvageHUD.MUTED if entry.get("dim", false) else SalvageHUD.WHITE)
		if entry.has("icon"):
			_icon(hud, entry.icon, Vector2(center, top + 31), tint)
			hud._center_text(Vector2(center, top + 82), entry.caps[0], 24, tint, true)
			hud._center_text(Vector2(center, top + 103), entry.text, TOOL_LABEL_SIZE, tint)
			if entry.lit:
				hud._rule(Vector2(center - 42, top + 114), 84.0, tint, 4.0)
		else:
			hud._key_cap(Vector2(center, top + 72), entry.caps[0], tint)
			hud._center_text(Vector2(center, top + 103), entry.text, TOOL_LABEL_SIZE)
		x += width

static func _is_tool_cell(entry: Dictionary) -> bool:
	return entry.has("icon") or entry.caps[0] == "0"

static func has_tools(shown: Array[Dictionary]) -> bool:
	return shown.any(_is_tool_cell)

static func draw_prompts(hud: SalvageHUD, shown: Array[Dictionary], at: Vector2) -> void:
	var x := at.x
	var prompts := shown.filter(func(entry: Dictionary) -> bool: return not _is_tool_cell(entry))
	for entry: Dictionary in prompts:
		x -= (_prompt_width(hud, entry) + 22.0) / 2.0
	x += 11.0
	for entry: Dictionary in prompts:
		var tint := SELECTED if entry.get("lit", false) else (
			SalvageHUD.MUTED if entry.get("dim", false) else SalvageHUD.WHITE)
		for key: String in entry.caps:
			var width := hud._key_width(key)
			hud._key_cap(Vector2(x + width / 2.0, at.y), key, tint)
			x += width + 7.0
		hud._text(Vector2(x, at.y + 7.0), entry.text, 22, tint)
		x += _text_width(hud, entry.text) + 22.0

static func _prompt_width(hud: SalvageHUD, entry: Dictionary) -> float:
	var width := _text_width(hud, entry.text)
	for key: String in entry.caps:
		width += hud._key_width(key) + 7.0
	return width

static func _text_width(hud: SalvageHUD, text: String) -> float:
	return ceilf(hud.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x)

# Open line art sized for the bottom bar. The electric variants keep their distinct bits and grips.
static func _icon(hud: SalvageHUD, id: String, at: Vector2, tint: Color) -> void:
	match id:
		"screwdriver":
			hud._draw_gameplay_at(at, -PI / 4.0)
			_stroke(hud, [Vector2(-28, -6), Vector2(-24, -10), Vector2(-8, -10), Vector2(-4, -6),
				Vector2(-4, -2), Vector2(18, -2), Vector2(25, -4), Vector2(28, -4), Vector2(28, 4),
				Vector2(25, 4), Vector2(18, 2), Vector2(-4, 2), Vector2(-4, 6), Vector2(-8, 10),
				Vector2(-24, 10), Vector2(-28, 6), Vector2(-28, -6)], tint)
			_stroke(hud, [Vector2(-22, 0), Vector2(-10, 0)], tint)
		"wrench":
			hud._draw_gameplay_at(at, -PI / 4.0)
			_stroke(hud, [Vector2(26, -11), Vector2(18, -13), Vector2(11, -9), Vector2(9, -5),
				Vector2(-16, -5), Vector2(-24, -8), Vector2(-30, -4), Vector2(-30, 4), Vector2(-24, 8),
				Vector2(-16, 5), Vector2(9, 5), Vector2(11, 9), Vector2(18, 13), Vector2(26, 11),
				Vector2(19, 5), Vector2(19, -5), Vector2(26, -11)], tint)
			_stroke(hud, [Vector2(-26, 0), Vector2(-22, 0)], tint)
		"electric_screwdriver", "electric_wrench":
			hud._draw_gameplay_at(at)
			_stroke(hud, [Vector2(12, -14), Vector2(7, -19), Vector2(-23, -19), Vector2(-28, -15),
				Vector2(-28, -5), Vector2(-23, 0), Vector2(-15, 0), Vector2(-19, 16),
				Vector2(-23, 16), Vector2(-23, 22), Vector2(-4, 22), Vector2(-4, 16), Vector2(-9, 16),
				Vector2(-4, 0), Vector2(7, 0), Vector2(12, -5), Vector2(12, -14)], tint)
			if id == "electric_screwdriver":
				_stroke(hud, [Vector2(12, -13), Vector2(20, -13), Vector2(20, -6), Vector2(12, -6)], tint)
				_stroke(hud, [Vector2(20, -9), Vector2(33, -9)], tint)
			else:
				_stroke(hud, [Vector2(12, -15), Vector2(23, -15), Vector2(23, -3), Vector2(12, -3)], tint)
				_stroke(hud, [Vector2(23, -13), Vector2(31, -13), Vector2(31, -5), Vector2(23, -5)], tint)
		"plasma":
			hud._draw_gameplay_at(at)
			_stroke(hud, [Vector2(-36, -12), Vector2(-30, -18), Vector2(10, -18), Vector2(16, -13),
				Vector2(30, -13), Vector2(30, -3), Vector2(16, -3), Vector2(11, 4), Vector2(-8, 4),
				Vector2(-14, 21), Vector2(-26, 21), Vector2(-25, 4), Vector2(-36, 4), Vector2(-36, -12)], tint)
			_stroke(hud, [Vector2(-29, -7), Vector2(8, -7), Vector2(10, -18)], tint)
			_stroke(hud, [Vector2(30, -8), Vector2(40, -8)], tint)
	hud._draw_gameplay_at()

static func _stroke(hud: SalvageHUD, points: PackedVector2Array, tint: Color) -> void:
	hud.draw_polyline(points, SalvageHUD.SHADOW, 6.0, true)
	hud.draw_polyline(points, tint, 3.2, true)

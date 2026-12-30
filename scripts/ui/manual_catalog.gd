extends RefCounted

const Devices := preload("res://scripts/salvage/device_catalog.gd")
const IndoorAC := preload("res://scripts/salvage/indoor_ac.gd")
const Cupboards := preload("res://scripts/salvage/hung_cupboards.gd")
const APPLIANCES := "Appliances"
const FURNITURE := "Furniture"
const SECTIONS := [APPLIANCES, FURNITURE]

var entries: Dictionary[String, Dictionary] = {}
var _ordered_keys: Array[String] = []

func _init() -> void:
	for key: String in Devices.KEYS:
		if key in Devices.VEHICLES:
			continue
		var recipe := Devices.recipe(key)
		var parts := {}
		recipe.mount(parts, key, Vector3.ZERO, 0.0)
		_add(key, recipe.title, FURNITURE if key in Devices.FURNITURE else APPLIANCES, parts)
	_wall_entry("indoor_ac", IndoorAC.Unit.title, APPLIANCES, IndoorAC, "indoor_ac:rear:2", -IndoorAC.HEIGHT)
	_wall_entry("cupboard", "Wall cupboard", FURNITURE, Cupboards, "hung:rear:2", -Cupboards.HEIGHT)
	_order_pages()

func _order_pages() -> void:
	_ordered_keys.assign(entries.keys())
	_ordered_keys.sort_custom(func(a: String, b: String) -> bool:
		var first := entries[a]
		var second := entries[b]
		if first.group != second.group:
			return SECTIONS.find(first.group) < SECTIONS.find(second.group)
		var order: int = first.title.naturalnocasecmp_to(second.title)
		return a < b if order == 0 else order < 0)
	var page := 1
	for key: String in _ordered_keys:
		var entry := entries[key]
		entry.opening_page = page
		page += 1 + 2 * entry.steps.size()

func _wall_entry(key: String, title: String, group: String, fitting: Script, slot: String, height: float) -> void:
	var recipe := ModularBuilding.new()
	recipe.title = title
	recipe.map_symbol = "building"
	recipe.art = fitting.Art
	fitting.attach(recipe, slot, Vector2i.ONE, {})
	var parts := {}
	recipe.mount(parts, key, Vector3(0, height, 0), 0.0)
	_add(key, title, group, parts)

func _add(key: String, title: String, group: String, parts: Dictionary) -> void:
	# These mounted specifications belong to the book. Keep the recipe and live yard weathered.
	for spec: Dictionary in parts.values():
		spec.weathered = false
	var steps: Array[String] = []
	var remaining := parts.keys()
	while not remaining.is_empty():
		# Recipe order is intentional. Finish the accessible work before overturning a piece.
		var ready := remaining.filter(func(id: String) -> bool:
			return parts[id].requires.all(func(prerequisite: String) -> bool: return prerequisite in steps))
		assert(not ready.is_empty(), "Invalid manual removal order for " + key)
		if ready.is_empty():
			break
		var upright := ready.filter(func(id: String) -> bool: return not parts[id].get("underside", false))
		var id: String = (upright if not upright.is_empty() else ready)[0]
		steps.append(id)
		remaining.erase(id)
	entries[key] = {"title": title, "group": group, "parts": parts, "steps": steps}

func search(query: String, group := "") -> Array[String]:
	var found: Array[String] = []
	for key: String in _ordered_keys:
		var entry := entries[key]
		if not group.is_empty() and entry.group != group:
			continue
		if matches_item(key, query) or matching_part(key, query) >= 0:
			found.append(key)
	return found

func matches_item(key: String, query: String) -> bool:
	var text := query.strip_edges().to_lower()
	return text.is_empty() or text in entries[key].title.to_lower() or text in key.replace("_", " ")

func matching_part(key: String, query: String) -> int:
	var text := query.strip_edges().to_lower()
	if text.is_empty():
		return -1
	var entry := entries[key]
	for index in entry.steps.size():
		var spec: Dictionary = entry.parts[entry.steps[index]]
		if text in spec.title.to_lower() or text in route(spec).to_lower():
			return index
	return -1

func key_for(part: ScrapComponent) -> String:
	var spec := part.data
	var local_key: String = spec.get("key", "")
	if local_key.begins_with("indoor_ac_"):
		return "indoor_ac"
	if local_key.begins_with("hung_") and spec.art == Cupboards.Art:
		return "cupboard"
	for key: String in entries:
		if entries[key].title == spec.get("object_title", ""):
			return key
	return ""

static func route(spec: Dictionary) -> String:
	if WorkshopRack.Slots.accepts(spec):
		return "Keep intact · Component rack"
	var material: String = spec.get("material", "metal")
	for station: String in ScrapLine.WASTE_STATIONS:
		if material in ScrapLine.WASTE_STATIONS[station]:
			return "%s · %s" % [station, material.capitalize()]
	return "Recycler · +%d scrap" % ScrapLine.scrap_for(spec)

static func tools(spec: Dictionary) -> String:
	var joints: Array = spec.connections
	if joints.is_empty():
		return "By hand"
	var list: Array[String] = []
	for joint: String in Connections.ACCEPTS:
		var total := joints.count(joint)
		if total == 0:
			continue
		var tool: String = {"screw": "Screwdriver", "bolt": "Wrench", "weld": "Powered cutter", "steel": "Plasma cutter"}[joint]
		var noun: String = {"screw": "screw", "bolt": "bolt", "weld": "weld", "steel": "cut"}[joint]
		list.append("%s · %d %s%s" % [tool, total, noun, "" if total == 1 else "s"])
	return "  /  ".join(list)

static func side(normal: Vector3) -> String:
	match normal.abs().max_axis_index():
		Vector3.AXIS_X: return "Right" if normal.x > 0 else "Left"
		Vector3.AXIS_Y: return "Top" if normal.y > 0 else "Underside"
		_: return "Front" if normal.z > 0 else "Rear"

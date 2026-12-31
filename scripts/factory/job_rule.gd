class_name JobRule
extends RefCounted

# What a place holds, what a job there asks for and how much of that is still to bring. Kept apart
# from whatever shows it.
const Slots := preload("res://scripts/factory/workshop_slots.gd")

# Counted from the parts standing in the place. "kinds" is every component's title with its number, the
# most numerous first, and "holders" the things they are on. "found" is how many stand there. Iron is the metal to shred, in ingots, without the steel frame of a house. No job
# asks for more of it than the ingot rack holds.
static func tally(catalog: Dictionary, share: float) -> Dictionary:
	var titles := []
	var holders := {}
	var scrap := 0
	for spec: Dictionary in catalog.values():
		# Kept stock and permanent frames contribute nothing to this place's yield.
		if spec.get("kept", false) or spec.get("stays", false):
			continue
		if Slots.accepts(spec):
			titles.append(spec.title)
			holders[spec.object_id] = true
		elif "steel" not in spec.get("connections", []):
			scrap += ScrapLine.scrap_for(spec)
	@warning_ignore("integer_division")
	var iron := scrap / ScrapLine.SCRAP_PER_INGOT
	return {"kinds": _by_title(titles), "holders": holders, "components": titles.size(), "found": titles.size(),
			"iron": iron, "minimum_iron": mini(floori(iron * share), ScrapLine.SETTINGS.iron_capacity)}

# The same job asking for only these of the place's components. "parts" is which ones.
static func only(job: Dictionary, catalog: Dictionary, ids: Array) -> Dictionary:
	var titles := catalog.keys().filter(func(id: String) -> bool: return id in ids).map(
		func(id: String) -> String: return catalog[id].title)
	return job.merged({"kinds": _by_title(titles), "components": ids.size(), "parts": ids}, true)

# Each title with its number, the most numerous first and otherwise as they are met.
static func _by_title(titles: Array) -> Dictionary:
	var count := {}
	for title: String in titles:
		count[title] = count.get(title, 0) + 1
	var order := count.keys()
	var sorted := order.duplicate()
	sorted.sort_custom(func(a: String, b: String) -> bool:
		return count[a] > count[b] or count[a] == count[b] and order.find(a) < order.find(b))
	var kinds := {}
	for title: String in sorted:
		kinds[title] = count[title]
	return kinds

# What the rack and the melted iron still lack. A kind too many never stands in for another.
static func missing(job: Dictionary, catalog: Dictionary, racked: Dictionary, melted: int) -> Dictionary:
	var kinds: Dictionary = job.get("kinds", {}).duplicate()
	for id: String in racked:
		if catalog[id].get("kept", false):
			continue
		var title: String = catalog[id].title
		if kinds.has(title):
			kinds[title] -= 1
			if kinds[title] == 0:
				kinds.erase(title)
	var components := 0
	for count: int in kinds.values():
		components += count
	return {"kinds": kinds, "components": components, "iron": maxi(0, job.get("minimum_iron", 0) - melted)}

# "12 motherboards", "1 pump".
static func counted(title: String, count: int) -> String:
	var name := title.to_lower()
	if count != 1:
		# "body" is "bodies", "tray" is "trays".
		name = (name.left(-1) + "ies" if name.ends_with("y") and name.right(2).left(1) not in "aeiou"
				else name + "s")
	return "%d %s" % [count, name]

# The same for a small screen: past four kinds the components are only counted.
static func shortly(lacking: Dictionary) -> String:
	if lacking.kinds.size() <= 4:
		return listed(lacking)
	var said := counted("component", lacking.components)
	return said + (", %d iron" % lacking.iron if lacking.iron else "")

# "2 motherboards, 1 pump, 12 iron", or nothing.
static func listed(lacking: Dictionary) -> String:
	var rows := PackedStringArray()
	for title: String in lacking.kinds:
		rows.append(counted(title, lacking.kinds[title]))
	if lacking.iron:
		rows.append("%d iron" % lacking.iron)
	return ", ".join(rows)

class_name JobRule
extends RefCounted

# What a place holds, what a job there asks for and how much of that is still to bring. Kept apart
# from whatever shows it.
const Slots := preload("res://scripts/factory/workshop_slots.gd")

# Counted from the parts standing in the place. "kinds" is every component's title with its number, the
# most numerous first, and "holders" the things they are on. Iron is the metal to shred, in ingots, without the steel frame of a house. No job
# asks for more of it than the ingot rack holds.
static func tally(catalog: Dictionary, share: float) -> Dictionary:
	var found := {}
	var holders := {}
	var scrap := 0
	for spec: Dictionary in catalog.values():
		if Slots.accepts(spec):
			found[spec.title] = found.get(spec.title, 0) + 1
			holders[spec.object_id] = true
		elif "steel" not in spec.get("connections", []):
			scrap += ScrapLine.scrap_for(spec)
	var order := found.keys()
	var titles := order.duplicate()
	titles.sort_custom(func(a: String, b: String) -> bool:
		return found[a] > found[b] or found[a] == found[b] and order.find(a) < order.find(b))
	var kinds := {}
	var components := 0
	for title: String in titles:
		kinds[title] = found[title]
		components += found[title]
	@warning_ignore("integer_division")
	var iron := scrap / ScrapLine.SCRAP_PER_INGOT
	return {"kinds": kinds, "holders": holders, "components": components, "iron": iron,
			"minimum_iron": mini(floori(iron * share), ScrapLine.SETTINGS.iron_capacity)}

# What the rack and the melted iron still lack. A kind too many never stands in for another.
static func missing(job: Dictionary, catalog: Dictionary, racked: Dictionary, melted: int) -> Dictionary:
	var kinds: Dictionary = job.get("kinds", {}).duplicate()
	for id: String in racked:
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
	return "%d %s%s" % [count, title.to_lower(), "" if count == 1 else "s"]

# What FINISH says when pressed too early.
static func still_to_bring(lacking: Dictionary) -> String:
	return "Still to bring: " + listed(lacking)

# "2 motherboards, 1 pump, 12 iron", or nothing.
static func listed(lacking: Dictionary) -> String:
	var rows := PackedStringArray()
	for title: String in lacking.kinds:
		rows.append(counted(title, lacking.kinds[title]))
	if lacking.iron:
		rows.append("%d iron" % lacking.iron)
	return ", ".join(rows)

# Why there is no room on the racks for this job, or nothing. There always is: what stays on the
# racks from one job to the next isn't kept yet.
static func room_blocker(_job: Dictionary) -> String:
	return ""

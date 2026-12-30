extends RefCounted

# What the travel page lists and why an entry is dark. Kept apart from the screen that shows it.
const HERE := "You are here"

# A place's one name, as the truck's list has it. A map that is on no list keeps its own.
static func name_of(map: MapPlan) -> String:
	for place: TravelPlace in _places():
		if place.destination() == map:
			return place.title()
	return map.title

# The name of the place where Sol buys and sells.
static func market() -> String:
	for place: TravelPlace in _places():
		if place.destination().booth != Vector3.ZERO:
			return place.title()
	return ""

# What a player standing on this map is told to sell at: the booth where one stands, else its place.
static func seller(here: MapPlan) -> String:
	return SolBooth.TITLE if here.booth != Vector3.ZERO else market()

# Loaded when asked: the places' maps and jobs lead back to scripts that ask for these names.
static func _places() -> Array:
	return (load("res://data/contracts.tres") as ContractList).places

# `here` is the map the truck stands on, `running` the job that isn't finished, or null. `count`
# gives what a job's place holds. See JobRule.tally.
static func entries(places: Array, here: MapPlan, running: ContractTerms, save: SolSave,
		count: Callable) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for place: TravelPlace in places:
		var entry := {"place": place, "title": place.title(), "job": {}, "pays": 0, "keeps": 0,
				"here": place.destination() == here}
		if place.contract:
			entry.job = count.call(place.contract)
			entry.pays = entry.job.minimum_iron * place.contract.iron_price
			entry.keeps = save.share_of(entry.pays)
		entry.closed = running != null
		entry.reason = "" if running else blocker(place, here, save, entry.job)
		found.append(entry)
	return found

# Why the truck doesn't go there now, with no job running.
static func blocker(place: TravelPlace, here: MapPlan, save: SolSave, job: Dictionary) -> String:
	if not place.contract and place.map == here:
		return HERE
	if place.contract:
		# The next job's ingots would take the place of these.
		if save.unsold():
			return "Sell your iron at the %s first" % seller(here)
		var full := JobRule.room_blocker(job)
		if full:
			return full
	return place.blocker(save)

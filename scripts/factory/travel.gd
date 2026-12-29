extends RefCounted

# What the travel page lists and why an entry is dark. Kept apart from the screen that shows it.

# `here` is the map the truck stands on, `running` the job that isn't finished, or null. `count`
# gives what a job's place holds. See JobRule.tally.
static func entries(places: Array, here: MapPlan, running: ContractTerms, save: SolSave,
		count: Callable) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for place: TravelPlace in places:
		var entry := {"place": place, "title": place.title(), "job": {}, "pays": 0, "keeps": 0}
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
		return "You are here"
	if place.contract:
		# The next job's ingots would take the place of these.
		if save.unsold():
			return "Sell your iron at the booth first"
		var full := JobRule.room_blocker(job)
		if full:
			return full
	return place.blocker(save)

extends RefCounted

# What the wheel lists and why an entry is dark. Kept apart from the screen that shows it.
const HERE := "You are here"
const JobRule := preload("res://scripts/factory/job_rule.gd")

# A place's one name, as the truck's list has it. A map that is on no list keeps its own.
static func name_of(map: MapPlan) -> String:
	for place: TravelPlace in _places():
		if place.destination() == map:
			return place.title()
	return map.title

# The name of the place where Sol buys and sells.
static func market() -> String:
	for place: TravelPlace in _places():
		if place.destination().market:
			return place.title()
	return ""

# Loaded when asked: the places' maps and jobs lead back to scripts that ask for these names.
static func _places() -> Array:
	return (load("res://data/contracts.tres") as ContractList).places

# What the wheel lists: the places without a job, and the job taken or running. `here` is the map the truck
# stands on, `running` the job that isn't finished, or null. `lacking` is what that one still needs, and
# `count` gives what another job's place holds, see JobRule.tally.
static func entries(places: Array, here: MapPlan, running: ContractTerms, save: SolSave, lacking: Dictionary,
		count: Callable) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for place: TravelPlace in places:
		if place.contract and place.contract != running and place.contract.title != save.taken_job():
			continue
		var entry := {"place": place, "title": place.title(), "here": place.destination() == here, "note": ""}
		if running:
			# Back from a job only with its minimum, and never from one job to another.
			# The job that starts a game stands in the depot itself: there is nowhere to drive back to.
			var back: bool = not place.contract and place.destination() != here
			var left := JobRule.shortly(lacking) if back else ""
			entry.open = back and left.is_empty()
			if place.contract == running:
				entry.note = HERE
			elif left:
				entry.note = "Still to bring: " + left
		else:
			entry.note = blocker(place, here, save, count.call(place.contract) if place.contract else {})
			entry.open = entry.note.is_empty()
		found.append(entry)
	return found

# Why the truck doesn't go there now, with no job running.
static func blocker(place: TravelPlace, here: MapPlan, save: SolSave, job: Dictionary) -> String:
	if not place.contract and place.map == here:
		return HERE
	# The truck is too full for it, in the words of KeptStock.refusal.
	var refusal: String = job.get("refusal", "")
	return refusal if refusal else place.blocker(save)

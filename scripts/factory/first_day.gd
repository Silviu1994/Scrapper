extends RefCounted

# Where a game opens around its start: the demo job in the depot's bay until it is finished or skipped,
# and the depot after it, also for a save from before there was a start. The job itself is data: `start` in data/contracts.tres.
const CONTRACTS := preload("res://data/contracts.tres")
const DEPOT := preload("res://data/maps/depot.tres")

# The map and the job to open on, or an empty array where the start has no say. "played" is false for a
# test that opens the game on the street.
static func opens(save: SolSave, played: bool) -> Array:
	# Done or skipped, or a job finished: the truck stands in the depot.
	# A job taken or waiting, too: it is driven to or handed in from there.
	if save.start_state().fridge != "open" or save.job():
		return [DEPOT, null]
	if not played:
		return []
	# A signed save that says nothing of the start is from before there was one: it has no demo job to do.
	if save.player_name() and not save.has_start():
		return [DEPOT, null]
	return [CONTRACTS.start.map, CONTRACTS.start]

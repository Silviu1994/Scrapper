class_name Refinery
extends Node

@export var starting_rate := 2.0
var units_per_second: float:
	get: return GameState.UPGRADES.refinery.rate if "refinery" in state.purchased else starting_rate
var state: GameState

func _physics_process(delta: float) -> void:
	advance(delta)

func advance(delta: float) -> void:
	var queued := state.pending()
	if queued == 0 or delta <= 0:
		return
	# Work is shared by the two inputs. Skip whole batches on long ticks.
	var progress := state.refinery_fraction + delta * units_per_second
	var finished := mini(queued, floori(progress + 1e-9))
	state.refinery_fraction = 0.0 if finished == queued else maxf(0, progress - finished)
	if finished > 0:
		state.refine(finished)

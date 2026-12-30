extends Node

# The mining truck on the vehicle lift, in a yard of its own. The lift's button raises and lowers it.
# Nothing here is saved.
const Lift := preload("res://scripts/vehicles/vehicle_lift.gd")
const CONTRACTS := preload("res://data/contracts.tres")
const AT := Vector3(-8, 0, -80)

var game: Node
var lift: VehicleLift

func _ready() -> void:
	game = get_parent()
	# The yard is built after its children are ready.
	_set_out.call_deferred()

func _set_out() -> void:
	# A running job, so that the tools are out.
	game.state.line.contract = CONTRACTS.opening
	lift = Lift.stand(game.town, "mining_truck", "mining_truck_1", AT, PI)

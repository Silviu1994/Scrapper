extends Node

# The mining truck on the vehicle lift, in a yard of its own. The lift's button raises and lowers it.
# Nothing here is saved.
const Lift := preload("res://scripts/vehicles/vehicle_lift.gd")
const Main := preload("res://scripts/main.gd")
const AT := Vector3(-8, 0, -80)

var game: Node
var lift: VehicleLift

func _ready() -> void:
	game = get_parent()
	# A contract runs, so that the tools are out. The game reads this as it sets itself up, which is
	# after its children are ready, and starts the job in a yard that is still bare.
	Main._next = [game.opens_on, Main.CONTRACTS.opening]
	# The yard is built after its children are ready.
	_set_out.call_deferred()

func _set_out() -> void:
	lift = Lift.stand(game.town, "mining_truck", "mining_truck_1", AT, PI)

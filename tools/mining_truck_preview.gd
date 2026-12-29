extends Node

# The mining truck in a yard of its own, carried by the test stand until there is a lift.
# L raises and lowers it. Nothing here is saved.
const Stand := preload("res://tests/mining_stand.gd")
const CONTRACTS := preload("res://data/contracts.tres")
const AT := Vector3(-8, 0, -80)
const UNDER := Vector2(1.8, 3.8) # Half of what the truck covers.

var game: Node
var stand: Node3D

func _ready() -> void:
	game = get_parent()
	# The yard is built after its children are ready.
	_set_out.call_deferred()

func _set_out() -> void:
	# A running job, so that the tools are out.
	game.state.line.contract = CONTRACTS.opening
	stand = Stand.place(game, "mining_truck_1", AT, PI)
	game.hud.notify("L raises and lowers the truck", 8.0)

func _unhandled_input(event: InputEvent) -> void:
	if not stand or not event is InputEventKey or not event.pressed or event.echo or event.physical_keycode != KEY_L:
		return
	var from: Vector3 = game.player.global_position - AT
	if stand.height > 0.0 and absf(from.x) < UNDER.x and absf(from.z) < UNDER.y:
		game.hud.notify("Step out from under the truck")
		return
	stand.set_height(0.0 if stand.height > 0.0 else stand.lift_height)

extends Node

# The yard of "tools/Vehicle lift.cmd": the Sol hatchback on the vehicle lift, with the workshop's ladder,
# worktable and cart and every tool. Nothing of the player's is read or written.
const PLOT := preload("res://scenes/plot.tscn")
const Main := preload("res://scripts/main.gd")
const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const Lift := preload("res://scripts/vehicles/vehicle_lift.gd")
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const CAR := "lift_car"
const CAR_AT := Vector3(4, 0, -76)

var interactive := true
var game: Node
var lift: VehicleLift

func _ready() -> void:
	var yard := PlotLayout.STREET.duplicate() as MapPlan
	yard.title = "Vehicle lift"
	yard.keeps_layout = false
	yard.arrival = CAR_AT + Vector3(5.2, 0.02, 4.2)
	yard.arrival_yaw = 51.0
	# A contract runs, so that the tools are out.
	Main._next = [yard, Main.CONTRACTS.opening]
	game = PLOT.instantiate()
	# Not the game itself, so that it opens none of the player's saves.
	game.scene_file_path = ""
	game.interactive = interactive
	add_child(game)
	var mounted := {}
	Devices.recipe("car").mount(mounted, CAR, CAR_AT, 0.0)
	var town: ScrapTown = game.town
	town.sync_frame(CAR, mounted)
	lift = Lift.new()
	town.add_child(lift)
	lift.setup(town, "car", CAR)

extends Node3D

# A bare street with the garage's bench and tool cabinet, set out anew at every start. The game
# inside reads and writes only a layout of its own, and has no Sol save.
const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const GAME := preload("res://scenes/plot.tscn")

var yard_path := "user://garage_yard.json"
var interactive := true
var game: Node

func _ready() -> void:
	var layout := PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "workbench", "x": -190, "z": -800, "turn": 2}
	layout.floor_devices["device_2"] = {"key": "tool_cabinet", "x": -169, "z": -800, "turn": 2}
	var error := layout.save(yard_path)
	game = GAME.instantiate()
	# While it loads, so that the game keeps the path given here instead of the player's.
	game.interactive = false
	game.plot_path = yard_path
	game.spare_tools = GameState.booth_tools()
	add_child(game)
	# In front of the two, looking at them.
	game.player.position = Vector3(-18.1, 0.02, -82.7)
	game.player.rotation.y = PI
	game.player.eyes.rotation.x = -0.22
	game.interactive = interactive
	game.sounds.playback_enabled = interactive and DisplayServer.get_name() != "headless"
	game.set_paused(false)
	if error:
		game.hud.notify(error, 8.0)

extends "res://scripts/main.gd"

# The tall hall by itself on a bare yard, its door towards the workshop truck, with every tool owned.
# Nothing is read from the player's layout or saves, and nothing is written there.
const HALL := preload("res://data/halls/tall_hall.tres")
const CELL := Vector2i(1, 2) # West of the ramp, with room for the ladder all round.
const TURN := 3 # The front faces east, towards the workshop.
const START := Vector3(-5.0, 0.02, -88.5)

func _ready() -> void:
	var yard := PlotLayout.STREET.duplicate() as MapPlan
	yard.title = "Mine hall"
	yard.keeps_layout = false
	yard.arrival = START
	yard.arrival_yaw = 90.0
	# A contract is running, so that the machines of the workshop take the sheets.
	_next = [yard, CONTRACTS.opening]
	super()
	HALL.stand(self, CELL, TURN)
	hud.frame_height = HALL.height

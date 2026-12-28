class_name LineSettings
extends Resource

## Seconds one fastener takes with each hand tool, by its mode name.
@export var hand_seconds: Dictionary[String, float] = {}
@export_range(0.01, 60.0) var seconds_per_lift := 0.45
@export_range(0.01, 60.0) var seconds_per_component := 3.0
@export_range(0.01, 600.0) var seconds_per_ingot := 60.0
## The workshop sizes, the one the game starts with first.
@export var sizes: Array[WorkshopSize] = []
@export_range(1, 1000) var scrap_per_ingot := 100
# What one unit of a recipe's metal grade recovers. Separate from the ingot price.
@export_range(1, 1000) var scrap_per_metal := 20
@export_range(1, 1000) var wall_scrap := 40
@export_range(1, 1000) var panel_scrap := 10
@export_range(1, 1000) var cutout_scrap := 5
@export_range(1, 54) var iron_capacity := 54

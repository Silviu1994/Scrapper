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
# What a metal piece recovers: its scrap per square metre, and the least any such piece gives.
# A building's roofing, its wall sheets and doors, and everything else. See ScrapLine.scrap_for.
@export_range(1, 1000) var roof_rate := 10
@export_range(0, 1000) var roof_minimum := 5
@export_range(1, 1000) var wall_rate := 40
@export_range(0, 1000) var wall_minimum := 5
@export_range(1, 1000) var appliance_rate := 10
@export_range(0, 1000) var appliance_minimum := 10
@export_range(1, 54) var iron_capacity := 54

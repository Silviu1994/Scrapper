class_name LineSettings
extends Resource

@export_range(0.01, 60.0) var seconds_per_bolt := 1.0
@export_range(0.01, 60.0) var seconds_per_lift := 0.45
@export_range(0.01, 60.0) var seconds_per_component := 3.0
@export_range(0.01, 60.0) var seconds_per_ingot := 1.0
@export_range(1, 1000) var scrap_per_ingot := 20
@export_range(1, 1000) var wall_scrap := 40
@export_range(1, 1000) var panel_scrap := 10
@export_range(1, 1000) var cutout_scrap := 5
@export_range(1, 5) var iron_batch := 5
@export_range(1, 360) var iron_capacity := 360

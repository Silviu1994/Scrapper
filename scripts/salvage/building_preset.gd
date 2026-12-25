class_name BuildingPreset
extends Resource

## A repeatable set of overrides for one footprint. Entrances open at
## the frontmost occupied cell in each selected column.
@export var style := ""
@export var paint := ""
@export var entrances: Array[int] = []
@export var wall_fittings: Dictionary[String, String] = {}
@export var furniture: ModularObject
@export var furniture_key := ""
@export var furniture_cell := Vector2i.ZERO
@export var offset := Vector2.ZERO
@export var yaw_degrees := 0.0

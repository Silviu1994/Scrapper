class_name WorkshopSize
extends Resource

## One size of the workshop: what its smelter and scrap tank can do.
@export var title := ""
@export_range(1, 4) var slots := 1
## Scrap the tank holds.
@export_range(1, 10000) var storage := 500

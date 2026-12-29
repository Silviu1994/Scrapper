class_name ContractTerms
extends Resource

# One contract is a place: what the travel page says about it, its map and what it asks for.
# It always asks for every component there.
@export var title := ""
@export var map: MapPlan
## How much of the place's iron has to be melted.
@export_range(0.0, 1.0) var iron_share := 0.5
## What Sol pays for one ingot, in credits.
@export_range(1, 1000) var iron_price := 10

class_name ContractTerms
extends Resource

# One contract is a place: what the board says about it, its map and what it asks for.
@export var title := ""
@export var map: MapPlan
@export_range(1, 1000) var minimum_iron := 20
## What Sol pays for one ingot, in credits.
@export_range(1, 1000) var iron_price := 10
## What can be found there, as [the board's word, the title of a part that is on that map].
@export var found: Array = []

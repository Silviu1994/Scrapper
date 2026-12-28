class_name WorkshopSize
extends Resource

## One size of the workshop: what its smelter and scrap tank can do, and how big its cart is.
@export var title := ""
@export_range(1, 4) var slots := 1
## Scrap the tank holds.
@export_range(1, 10000) var storage := 500
## Loads the cart holds on its deck, and as many again in its bin.
@export_range(1, 24) var cart_loads := 4
@export var cart_appliances := 1 # Whole ones on the deck, in place of the sheets.
## The cart's deck, width by length, and how long its bin is, in metres.
@export var cart_deck := Vector2(1.2, 1.46)
@export var cart_bin := 0.5

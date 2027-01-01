class_name SolPrices
extends Resource

# What Sol pays, in credits. One price for every ingot, one for each component by its library key,
# in the order the sell page lists them. A kind with no price can't be sold: kept_parts checks for that.
@export_range(1, 1000) var iron := 20
@export var components: Dictionary[String, int] = {}

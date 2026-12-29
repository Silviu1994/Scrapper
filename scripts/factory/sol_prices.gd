class_name SolPrices
extends Resource

# What Sol pays, in credits. One price for every ingot, one for each component by its library key,
# in the order the sell page lists them.
@export_range(1, 1000) var iron := 10
@export var components: Dictionary[String, int] = {}

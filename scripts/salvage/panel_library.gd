extends Resource

@export var panels: Dictionary

# Return an independent copy so appliance-specific overrides remain local.
func panel(id: String) -> Dictionary:
	return panels[id].definition.duplicate(true)

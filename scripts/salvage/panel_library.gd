extends Resource

@export var panels: Dictionary

# Return an independent copy so appliance-specific overrides remain local.
func panel(id: String) -> Dictionary:
	return panels[id].definition.duplicate(true)

# One service face, excluding substantial openings, rounded up in half-square-metre steps.
func scrap_for(part: Dictionary) -> int:
	var size: Vector3 = part.size
	var area := size.x * size.y
	assert(not (part.has("porthole") and part.has("opening")), "Use one opening per panel")
	if part.has("porthole"):
		var radius: float = part.porthole.radius
		area -= PI * radius * radius
	if part.has("opening"):
		var opening: Vector2 = part.opening
		area -= opening.x * opening.y
	assert(area > 0.0, "Panel material area must be positive")
	# Vector3 stores dimensions in single precision. Ignore representation
	# noise at the step (e.g. 0.8 × 0.625), but keep genuine excess material.
	var steps := area * 2.0
	var nearest := roundf(steps)
	if nearest >= 1.0 and absf(steps - nearest) <= 0.0000002 * maxf(1.0, size.x * size.y * 2.0):
		steps = nearest
	return ceili(steps) * 5

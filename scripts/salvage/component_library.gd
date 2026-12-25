extends Resource

const Slots := preload("res://scripts/factory/workshop_slots.gd")

# Dimensions are in local service axes, X across, Y up, Z facing the tool.
@export var components: Dictionary
@export var hardware: Dictionary

func component(id: String) -> Dictionary:
	var part: Dictionary = components[id].definition.duplicate(true)
	assert(part.get("recovery") in ["intact", "scrap"], "Missing or invalid recovery for " + id)
	# Protect an incomplete new definition from shredding in release builds.
	if part.get("recovery") != "scrap":
		part.recovery = "intact"
	# Furniture layers are resized. Each recipe gives the size and fasteners.
	if not part.has("units"):
		return part
	var units: Vector3i = part.units
	part.size = Vector3(units) * Slots.UNIT
	var half: Vector2 = part.spacing * 0.5
	if half == Vector2.ZERO:
		part.points = PackedVector2Array([Vector2.ZERO])
	elif half.y == 0:
		part.points = PackedVector2Array([Vector2(-half.x, 0), half])
	else:
		part.points = PackedVector2Array([Vector2(-half.x, half.y), half, -half, Vector2(half.x, -half.y)])
	return part

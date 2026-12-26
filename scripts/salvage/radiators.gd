extends RefCounted

# Steel radiators of a frame. A fitting "radiator:<wall>:<metre>" hangs one under the window there.
const Art := preload("res://scripts/salvage/radiator_art.gd")
const Library := preload("res://data/objects/standard_components.tres")
const SIZE := Vector3(0.76, 0.5, 0.09)
const HEIGHT := 0.6 # Middle above the floor: clear of the lining screws and the curtains.
const SCRAP := 15 # As much as a large steel frame.
const ANGLES := {"front": 0, "rear": 180, "left": -90, "right": 90}

static func is_slot(slot: String) -> bool:
	return slot.begins_with("radiator:")

static func valid(slot: String, kind: String, bays: Vector2i) -> bool:
	var fields := slot.split(":")
	if fields.size() != 3 or kind != "radiator" or not ANGLES.has(fields[1]):
		return false
	var length := (bays.x if fields[1] in ["front", "rear"] else bays.y) * BuildingModules.FRAME_CELL
	return fields[2].is_valid_int() and fields[2] == str(fields[2].to_int()) and fields[2].to_int() >= 0 \
			and fields[2].to_int() < length

# `held` names the parts that keep each metre of lining up.
static func attach(recipe: ModularBuilding, slot: String, bays: Vector2i, held: Dictionary) -> void:
	var fields := slot.split(":")
	var edge: String = fields[1]
	var angle: int = ANGLES[edge]
	var normal := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(angle))
	var half := Vector2(bays) * BuildingModules.FRAME_CELL * 0.5
	var along := fields[2].to_int() + 0.5
	var line := Vector3(along - half.x, 0, half.y if edge == "front" else -half.y) if edge in ["front", "rear"] \
			else Vector3(half.x if edge == "right" else -half.x, 0, along - half.y)
	var face := BuildingModules.LINING_INSET + BuildingModules.BOARD * 0.5
	var key := "radiator_%s_%s" % [edge, fields[2]]
	# A bolt through the lug at each end, into the wall behind.
	var lug := Vector2(SIZE.x * 0.5 - 0.03, 0.15)
	recipe.parts.append({"key": key, "title": "Radiator", "kind": "part", "material": "metal",
			"metal": 2, "scrap": 2, "scrap_yield": SCRAP, "art": Art, "size": SIZE,
			# It faces into the room.
			"rotation": Vector3(0, angle + 180, 0),
			"center": line - normal * (face + SIZE.z * 0.5) + Vector3.UP * HEIGHT,
			"connection": "bolt", "seat_depth": Art.SET_BACK, "hardware": Library.hardware.bolt,
			"points": PackedVector2Array([Vector2(-lug.x, lug.y), lug])})
	var wall := "%s:%s" % [edge, fields[2]]
	held[wall] = held.get(wall, []) + [key]

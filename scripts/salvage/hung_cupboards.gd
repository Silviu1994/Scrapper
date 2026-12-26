extends RefCounted

# Wall cupboards of a frame. A fitting "hung:<wall>:<metre>" hangs one over that metre of lining.
const Art := preload("res://scripts/salvage/kitchen_unit_art.gd")
const Library := preload("res://data/objects/standard_components.tres")
const SIZE := Vector3(0.98, 0.7, 0.4)
const HEIGHT := 1.85 # Middle of the cupboard above the floor.
const ANGLES := {"front": 0, "rear": 180, "left": -90, "right": 90}

static func is_slot(slot: String) -> bool:
	return slot.begins_with("hung:")

static func valid(slot: String, kind: String, bays: Vector2i) -> bool:
	var fields := slot.split(":")
	if fields.size() != 3 or kind != "cupboard" or not ANGLES.has(fields[1]):
		return false
	var length := (bays.x if fields[1] in ["front", "rear"] else bays.y) * BuildingModules.FRAME_CELL
	return fields[2].is_valid_int() and fields[2] == str(fields[2].to_int()) and fields[2].to_int() >= 0 \
			and fields[2].to_int() < length

# Adds the door and the cupboard. `held` names the part that keeps each metre of lining up.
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
	var center := line - normal * (face + SIZE.z * 0.5) + Vector3.UP * HEIGHT
	var name := "hung_%s_%s" % [edge, fields[2]]
	# Everything faces into the room.
	var turn := Vector3(0, angle + 180, 0)
	recipe.parts.append({"key": name + "_door", "title": "Wall cupboard door", "kind": "part", "material": "wood",
			"freestanding": true, "art": Art, "size": Vector3(0.96, 0.68, 0.02), "rotation": turn,
			"center": center - normal * (SIZE.z * 0.5 + 0.01)})
	recipe.parts.append({"key": name + "_box", "title": "Wall cupboard", "kind": "part", "material": "wood",
			"module": "cupboard_box", "recovery": "scrap", "art": Art, "size": SIZE, "rotation": turn,
			"center": center, "connection": "screw", "seat_depth": SIZE.z - 0.03, "hardware": Library.hardware.screw,
			"points": PackedVector2Array([Vector2(-0.3, 0.2), Vector2(0.3, 0.2)]), "requires": [name + "_door"]})
	var wall := "%s:%s" % [edge, fields[2]]
	held[wall] = held.get(wall, []) + [name + "_box"]

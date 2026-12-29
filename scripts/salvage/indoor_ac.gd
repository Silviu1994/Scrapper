extends RefCounted

# A wall fitting on a solid lined metre of an exterior wall.
const Unit := preload("res://data/objects/indoor_ac.tres")
const Art := preload("res://scripts/salvage/indoor_ac_art.gd")
const Library := preload("res://data/objects/standard_components.tres")
const ANGLES := {"front": 180, "rear": 0, "left": 90, "right": -90}
const HEIGHT := 2.12
const DEPTH := 0.35

static func is_slot(slot: String) -> bool:
	return slot.begins_with("indoor_ac:")

static func valid(slot: String, kind: String, bays: Vector2i) -> bool:
	var edge := slot.get_slice(":", 1)
	var metre := slot.get_slice(":", 2)
	if kind != "indoor_ac" or not ANGLES.has(edge) or not metre.is_valid_int():
		return false
	var index := metre.to_int()
	var across := edge in ["front", "rear"]
	var length := (bays.x if across else bays.y) * BuildingModules.FRAME_CELL
	return slot == "indoor_ac:%s:%d" % [edge, index] and index >= 0 and index < length

static func supported(slot: String, fittings: Dictionary) -> bool:
	var wall := slot.trim_prefix("indoor_ac:")
	return fittings.has("lining") and fittings.get(wall + ":0") == "panel"

static func attach(recipe: ModularBuilding, slot: String, bays: Vector2i, held: Dictionary) -> void:
	var edge := slot.get_slice(":", 1)
	var index := slot.get_slice(":", 2).to_int()
	var along := index + 0.5
	var half := Vector2(bays) * BuildingModules.FRAME_CELL * 0.5
	var center := Vector3(along - half.x, HEIGHT, half.y if edge == "front" else -half.y) if edge in ["front", "rear"] \
			else Vector3(half.x if edge == "right" else -half.x, HEIGHT, along - half.y)
	var angle: int = ANGLES[edge]
	var turn := Basis(Vector3.UP, deg_to_rad(angle))
	center += turn.z * (BuildingModules.LINING_INSET + BuildingModules.BOARD * 0.5 + DEPTH * 0.5)
	var key := "indoor_ac_%s_%d_" % [edge, index]
	for source: Dictionary in Unit.parts:
		var part := source.duplicate()
		part.key = key + source.key
		part.center = center + turn * source.center
		part.rotation = source.get("rotation", Vector3.ZERO) + Vector3(0, angle, 0)
		part.requires = Array(source.get("requires", [])).map(func(local: String) -> String: return key + local)
		part.art = Art
		part.weathered = Unit.weathered
		part.hardware = Library.hardware[part.connection]
		recipe.parts.append(part)
	var wall := "%s:%d" % [edge, index]
	held[wall] = held.get(wall, []) + [key + "backplate"]

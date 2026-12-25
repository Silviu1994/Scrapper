class_name SalvageManager
extends Node3D

signal part_removed(id: String)
const PART := preload("res://scenes/salvage/salvage_part.tscn")
var parts: Dictionary[String, SalvagePart] = {}
var state: GameState
var load_prefix: String
var site: SiteDefinition

func snapshot() -> Dictionary:
	var removed: Array[String] = []
	var partial := {}
	for part: SalvagePart in parts.values():
		if part.removed:
			removed.append(part.part_id)
		elif part.remaining < part.definition.durability:
			partial[part.part_id] = part.remaining
	return {"removed": removed, "partial": partial}

func restore(progress: Dictionary) -> void:
	# Apply to a newly built site without emitting any reward events.
	for id in progress.removed:
		var part := parts[id]
		part.removed = true
		part.remaining = 0.0
		part.collision_layer = 0
		part.hide()
	for id in progress.partial:
		parts[id].remaining = progress.partial[id]
		parts[id].update_connection()

func manifest() -> Dictionary:
	var catalog := {}
	for part: SalvagePart in parts.values():
		var required: Array[String] = []
		for cover in part.prerequisites:
			required.append(cover.part_id)
		catalog[part.part_id] = {"data": part.definition, "requires": required, "components": part.components}
	return catalog

func starting_budget() -> Vector2i:
	var total := Vector2i.ZERO
	for part: SalvagePart in parts.values():
		if part.definition.tier == 1:
			var items := part.definition.yield_items
			total += Vector2i(items.get("scrap", 0), items.get("electronics", 0))
	return total

func structure(id: String, title: String, requires: Array[String] = []) -> SalvagePart:
	return mount(id, site.structure_data(id, title), Vector3.ZERO, 0, requires)

func mount(id: String, data: PartDefinition, pos: Vector3, yaw: float, requires: Array[String] = []) -> SalvagePart:
	assert(not parts.has(id))
	var part := PART.instantiate() as SalvagePart
	# Only earlier parts can be prerequisites, so cycles cannot be constructed.
	for key in requires:
		assert(parts.has(key), "Unknown prerequisite %s for %s" % [key, id])
		part.prerequisites.append(parts[key])
	add_child(part)
	part.position = pos
	part.rotation_degrees.y = yaw
	part.configure(id, data)
	parts[id] = part
	return part

func cut(part: SalvagePart, tier: int, damage: float, mode := "auto") -> bool:
	if not is_finite(damage) or damage <= 0 or not _available(part, tier):
		return false
	if not Connections.blocker(part.definition.connection, mode, state).is_empty():
		return false
	if part.remaining > damage + 1e-8:
		part.remaining -= damage
		part.update_connection()
		return true
	# Reserve before inventory_changed so a listener cannot claim the same part.
	part.removed = true
	if not state.line.release_wreck(load_prefix + part.part_id, part.definition):
		part.removed = false
		return false
	part.remaining = 0
	part.collision_layer = 0
	part.hide()
	part_removed.emit(part.part_id)
	return true

func _available(part: SalvagePart, tier: int) -> bool:
	return (not part.removed and parts.get(part.part_id) == part
		and part.locked_reason(tier) == "" and not state.line.hands_full())

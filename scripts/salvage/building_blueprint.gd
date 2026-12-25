class_name BuildingBlueprint
extends Resource

const Stairs := preload("res://scripts/salvage/frame_stairs.gd")

## Expand a steel frame and its fittings into a normal salvage recipe. Grid
## coordinates run from the rear left corner towards local +X and +Z.
const SPACING := BuildingModules.FRAME_CELL
@export_range(1, 32) var width := 1
@export_range(1, 32) var depth := 1
@export var title := "Steel frame"
@export var paint := "c9ac89" # Sol appliance enamel; individual blueprints may override it.
@export var modules: BuildingModules = preload("res://data/objects/building_modules.tres")
@export var fittings: Dictionary = {}

func dimensions() -> Vector3:
	return Vector3(width * SPACING, BuildingModules.HEIGHT, depth * SPACING)

static func wall_width(kind: String) -> int:
	match kind:
		"single_door": return 2
		"double_door": return 4
	return 1

# Only the first slot is saved. Every covered position selects that fitting.
static func wall_anchor(placements: Dictionary, edge: String, index: int) -> int:
	for offset in range(4):
		var anchor := index - offset
		var slot := "%s:%d:0" % [edge, anchor]
		if placements.has(slot) and wall_width(placements[slot]) > offset:
			return anchor
	return -1

static func door_conflict(slot: String, kind: String, placements: Dictionary) -> bool:
	var face := slot.get_slice(":", 0)
	var start := slot.get_slice(":", 1).to_int()
	for offset in range(1, wall_width(kind)):
		if placements.has("%s:%d:0" % [face, start + offset]):
			return true
	return false

static func valid_frame_slot(slot: String, kind: String, bays: Vector2i) -> bool:
	if bays.x < 1 or bays.y < 1:
		return false
	if slot.begins_with("stairs_"):
		return Stairs.valid(slot, kind, bays)
	var fields := slot.split(":")
	if fields.size() != 3 or not fields[1].is_valid_int() or not fields[2].is_valid_int():
		return false
	var index := fields[1].to_int()
	var row := fields[2].to_int()
	# Reject alternate spellings of the same mount (such as front:01:0).
	if index < 0 or row < 0 or slot != "%s:%d:%d" % [fields[0], index, row]:
		return false
	if fields[0] == "roof":
		return kind == "plate" and index < bays.x * SPACING and row < bays.y * BuildingModules.ROOF_ROWS
	if row != 0 or kind not in ["panel", "single_door", "double_door", "window_panel", "vent_panel"]:
		return false
	if index % SPACING + wall_width(kind) > SPACING:
		return false
	if fields[0] in ["front", "rear"]:
		return index < bays.x * SPACING
	return fields[0] in ["left", "right"] and index < bays.y * SPACING

func validation_error() -> String:
	if width < 1 or depth < 1 or width > 32 or depth > 32:
		return "Width and depth must be between 1 and 32 cells"
	if title.strip_edges().is_empty() or not modules or not modules.art:
		return "Provide a building name and module library"
	for slot: Variant in fittings:
		if not slot is String or not fittings[slot] is String or not valid_frame_slot(slot, fittings[slot], Vector2i(width, depth)):
			return "Invalid frame fitting at " + str(slot)
		if door_conflict(slot, fittings[slot], fittings):
			return "Door overlaps another fitting at " + slot
		if slot.begins_with("stairs_") and Stairs.blocks_door(slot, fittings):
			return "Keep the stairs clear of swinging doors."
	return ""

func _junction(x: float, z: float) -> Vector3:
	return Vector3(x - width * 0.5, 0, z - depth * 0.5) * SPACING

# Edges always run in positive grid order. The second cell to reach a
# boundary reuses both spans and both columns, even inside a large room.
func _frame(joints: Dictionary) -> Dictionary:
	var spans := {}
	for x in width:
		for z in depth:
			var cell := Vector2i(x, z)
			for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				for a: Vector2i in [cell, cell + Vector2i.ONE - step]:
					var b := a + step
					var edge := Vector4i(a.x, a.y, b.x, b.y)
					if spans.has(edge):
						continue
					joints[a] = []
					joints[b] = []
					var midpoint := (_junction(a.x, a.y) + _junction(b.x, b.y)) * 0.5
					var along_z := step == Vector2i.DOWN
					spans[edge] = [modules.span(a, along_z, 0, midpoint, SPACING),
						modules.span(a, along_z, 1, midpoint, SPACING)]
	return spans

# A panel bridges exactly two adjacent joints. A roof strip rests on
# every top span between its joints, including internal cross beams.
func _attach_frame(recipe: ModularBuilding, spans: Dictionary, joints: Dictionary) -> void:
	for edge: Vector4i in spans:
		var a: Array = joints[Vector2i(edge.x, edge.y)]
		var b: Array = joints[Vector2i(edge.z, edge.w)]
		# Publish in removal order so each prerequisite already exists.
		recipe.parts.append_array(spans[edge])
		for rail: Dictionary in spans[edge]:
			a.append(rail.key)
			b.append(rail.key)

func expand() -> ModularBuilding:
	if validation_error():
		return null
	var recipe := ModularBuilding.new()
	recipe.title = title
	recipe.map_symbol = "building"
	recipe.footprint = Vector2(width, depth) * SPACING
	recipe.art = modules.art
	recipe.paint = paint
	recipe.release_radius = 1.18
	var joints := {}
	var spans := _frame(joints)
	# Each pair of 3 m roof rows shares one transverse support between the
	# side beams. Keep it even in a bare frame so fitting a plate only adds a load.
	var middle := {}
	for x in width:
		for z in depth:
			var rail := modules.span(Vector2i(x, z), false, 1, _junction(x + 0.5, z + 0.5), SPACING)
			rail.key = "rail_mid_%d_%d" % [x, z]
			rail.title = "Roof crossbeam %d-%d" % [x + 1, z + 1]
			middle[Vector2i(x, z)] = rail
			for side: int in [x, x + 1]:
				spans[Vector4i(side, z, side, z + 1)][1].requires.append(rail.key)
	var slots := fittings.keys()
	slots.sort()
	for slot: String in slots:
		var kind: String = fittings[slot]
		if slot.begins_with("stairs_"):
			Stairs.attach(recipe, modules, slot, kind == "stairs_reverse", Vector2i(width, depth), spans)
			continue
		var fields := slot.split(":")
		var index := fields[1].to_int()
		if fields[0] == "roof":
			_roof(recipe, slot, index, fields[2].to_int(), spans, middle)
		else:
			_wall(recipe, slot, fields[0], index, kind, spans)
	recipe.parts.append_array(middle.values())
	_attach_frame(recipe, spans, joints)
	_add_columns(recipe, joints)
	return recipe

func _roof(recipe: ModularBuilding, slot: String, index: int, row: int, spans: Dictionary, middle: Dictionary) -> void:
	var along := (index + 0.5) / SPACING
	var bay := floori(along)
	var z := (row + 0.5) / BuildingModules.ROOF_ROWS
	var part := modules.roof_plate(index, row, _junction(along, z))
	var end := roundi(z)
	spans[Vector4i(bay, end, bay + 1, end)][1].requires.append(part.key)
	middle[Vector2i(bay, floori(z))].requires.append(part.key)
	part.frame_slot = slot
	recipe.parts.append(part)

func _wall(recipe: ModularBuilding, slot: String, edge: String, index: int, kind: String, spans: Dictionary) -> void:
	var along := (index + 0.5) / SPACING
	var bay := floori(along)
	var edge_key: Vector4i
	var center: Vector3
	var axis := Vector3.RIGHT
	if edge in ["front", "rear"]:
		var z := depth if edge == "front" else 0
		edge_key = Vector4i(bay, z, bay + 1, z)
		center = _junction(along, z)
	else:
		var x := width if edge == "right" else 0
		edge_key = Vector4i(x, bay, x, bay + 1)
		center = _junction(x, along)
		axis = Vector3.BACK
	var total := wall_width(kind)
	var leaf_width := mini(2, total)
	for offset in range(0, total, leaf_width):
		# Wall index increases towards +X or +Z, while the rear and
		# right faces have their local X pointing in the other direction.
		var right := total == 4 and ((offset > 0) != (edge in ["rear", "right"]))
		var at := center + axis * (offset + (leaf_width - 1) * 0.5)
		var part := modules.frame_wall(edge, index + offset, at, total > 1, leaf_width, right)
		if kind in ["window_panel", "vent_panel"]:
			var window := kind == "window_panel"
			part.opening = Vector2(0.7, 0.9 if window else 0.45)
			part.opening_y = 0.25 if window else 0.7
			part.title = "%s %s %d" % [edge.capitalize(), "window panel" if window else "vent panel", index + 1]
		for rail: Dictionary in spans[edge_key]:
			rail.requires.append(part.key)
		part.frame_slot = slot
		recipe.parts.append(part)

func _add_columns(recipe: ModularBuilding, joints: Dictionary) -> void:
	for joint: Vector2i in joints:
		var angle := 0
		var label := "Front post %d" % (joint.x + 1)
		if joint.y == 0:
			angle = 180
			label = "Rear post %d" % (joint.x + 1)
		elif joint.y != depth and joint.x in [0, width]:
			angle = -90 if joint.x == 0 else 90
			label = "%s post %d" % ["Left" if joint.x == 0 else "Right", joint.y]
		elif joint.y != depth:
			label = "Interior post"
		recipe.parts.append(modules.support(joint, label, _junction(joint.x, joint.y), angle, joints[joint]))

func mount(catalog: Dictionary, instance_id: String, origin: Vector3, yaw: float) -> void:
	var recipe := expand()
	if not recipe:
		push_error(validation_error())
		return
	recipe.mount(catalog, instance_id, origin, yaw)

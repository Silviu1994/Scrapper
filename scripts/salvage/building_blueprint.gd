class_name BuildingBlueprint
extends Resource

const Stairs := preload("res://scripts/salvage/frame_stairs.gd")
const Partitions := preload("res://scripts/salvage/partitions.gd")
const Hung := preload("res://scripts/salvage/hung_cupboards.gd")
const Decor := preload("res://scripts/salvage/decor.gd")
const Gable := preload("res://scripts/salvage/gable_roof.gd")
const Flat := preload("res://scripts/salvage/flat_roof.gd")
const IndoorAC := preload("res://scripts/salvage/indoor_ac.gd")
const Radiators := preload("res://scripts/salvage/radiators.gd")
const Siding := preload("res://scripts/salvage/siding.gd")
const Insulation := preload("res://scripts/salvage/insulation.gd")
const Porch := preload("res://scripts/salvage/porch.gd")

## Expand a steel frame and its fittings into a normal salvage recipe. Grid
## coordinates run from the rear left corner towards local +X and +Z.
const SPACING := BuildingModules.FRAME_CELL
# A fitting that lines every outer wall. Its panels follow the wall fittings.
const LINING := "lining"
# Lining stops short of the corners: front and rear run past the sides.
const CORNER := BuildingModules.LINING_INSET - BuildingModules.BOARD * 0.5
@export_range(1, 32) var width := 1
@export_range(1, 32) var depth := 1
@export var title := "Steel frame"
@export var paint := "c9ac89" # Sol appliance enamel; individual blueprints may override it.
@export var modules: BuildingModules = preload("res://data/objects/building_modules.tres")
@export var fittings: Dictionary = {}
@export var pitched_roof := true
@export var siding_finish: Dictionary = {}
@export var roof_finish: Dictionary = {}
## The frame's "web", "flange" and "band" colours, plain or from Geo.rust, and "patches" for blotches
## of rust in any of them. Empty keeps steel_art's own.
@export var frame_finish: Dictionary = {}
## Appliances and furniture that are placed with a ready-made room. x and z are
## in tenths of a metre from the middle of the frame.
@export var devices: Array[Dictionary] = []

# How high the posts stand and the top beams lie. A hall's frame is taller than a house's.
func frame_height() -> float:
	return BuildingModules.HEIGHT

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
	if slot == LINING:
		return kind == "wood"
	if Partitions.is_slot(slot):
		return Partitions.valid(slot, kind, bays)
	if Hung.is_slot(slot):
		return Hung.valid(slot, kind, bays)
	if Radiators.is_slot(slot):
		return Radiators.valid(slot, kind, bays)
	if IndoorAC.is_slot(slot):
		return IndoorAC.valid(slot, kind, bays)
	if Decor.is_slot(slot):
		return Decor.valid(slot, kind, bays)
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

func _finished(part: Dictionary) -> Dictionary:
	if not frame_finish.is_empty() and part.kind in ["rail", "beam"]:
		part.finish = frame_finish
	return part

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
						modules.span(a, along_z, 1, midpoint, SPACING, frame_height())]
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
	recipe.house_surfaces = fittings.has(LINING)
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
	Porch.attach(recipe, fittings, Vector2i(width, depth), roof_finish)
	# Decor, cupboards and radiators hang on the walls, so they mount first and hold them.
	for slot: String in fittings:
		if Decor.is_slot(slot):
			Decor.attach(recipe, slot, fittings[slot], Vector2i(width, depth))
	var held := {}
	for slot: String in fittings:
		if Hung.is_slot(slot):
			Hung.attach(recipe, slot, Vector2i(width, depth), held)
		elif Radiators.is_slot(slot):
			Radiators.attach(recipe, slot, Vector2i(width, depth), held)
		elif IndoorAC.is_slot(slot) and IndoorAC.supported(slot, fittings):
			IndoorAC.attach(recipe, slot, Vector2i(width, depth), held)
	var covers := _line(recipe, held) if fittings.has(LINING) else {}
	var bays := Vector2i(width, depth)
	var over := {}
	if Gable.wanted(fittings, bays):
		over = Gable.attach(recipe, bays, roof_finish) if pitched_roof else Flat.attach(recipe, bays, roof_finish)
	Insulation.attach(recipe, covers)
	var siding := Siding.attach(recipe, fittings, Vector2i(width, depth), siding_finish) if fittings.has(LINING) else {}
	var slots := fittings.keys()
	slots.erase(LINING)
	slots.sort()
	# Their jambs come off before the partition panels that carry them.
	for slot: String in slots:
		if Partitions.is_slot(slot) and fittings[slot].begins_with("door"):
			Partitions.attach(recipe, modules, slot, fittings[slot], Vector2i(width, depth), spans)
	for slot: String in slots:
		var kind: String = fittings[slot]
		if slot.begins_with("stairs_"):
			Stairs.attach(recipe, modules, slot, kind == "stairs_reverse", Vector2i(width, depth), spans)
			continue
		if Hung.is_slot(slot) or Radiators.is_slot(slot) or IndoorAC.is_slot(slot) or Decor.is_slot(slot):
			continue
		if Partitions.is_slot(slot):
			if not kind.begins_with("door"):
				Partitions.attach(recipe, modules, slot, kind, Vector2i(width, depth), spans)
			continue
		var fields := slot.split(":")
		var index := fields[1].to_int()
		if fields[0] == "roof":
			_roof(recipe, slot, index, fields[2].to_int(), spans, middle, over)
		else:
			_wall(recipe, slot, fields[0], index, kind, spans, covers, siding)
	Decor.hold_walls(recipe)
	Insulation.link_sheets(recipe)
	Porch.hold(recipe, fittings, Vector2i(width, depth))
	recipe.parts.append_array(middle.values())
	_attach_frame(recipe, spans, joints)
	_add_columns(recipe, joints)
	for part: Dictionary in recipe.parts:
		_finished(part)
	return recipe

func _roof(recipe: ModularBuilding, slot: String, index: int, row: int, spans: Dictionary, middle: Dictionary, over: Dictionary) -> void:
	var along := (index + 0.5) / SPACING
	var bay := floori(along)
	var z := (row + 0.5) / BuildingModules.ROOF_ROWS
	var part := modules.roof_plate(index, row, _junction(along, z))
	var end := roundi(z)
	spans[Vector4i(bay, end, bay + 1, end)][1].requires.append(part.key)
	middle[Vector2i(bay, floori(z))].requires.append(part.key)
	part.frame_slot = slot
	# In a home the plate brings the ceiling, which hides the top beams until it is lifted off.
	part.ceiling = fittings.has(LINING)
	# A finished outer roof supplies its own eaves and must be cleared before the deck.
	part.gabled = pitched_roof and over.has(slot)
	if over.has(slot):
		part.requires = over[slot]
		if not pitched_roof:
			part.flat_support = Flat.supports(Vector2i(width, depth), row)
			part.batten_at = Flat.BATTEN
	recipe.parts.append(part)

# Plain sheets share a 2 m panel. A window or vent has its own, with a hole.
# Doors stay bare. Returns the panel over each covered slot; they mount first.
func _line(recipe: ModularBuilding, held: Dictionary) -> Dictionary:
	var covers := {}
	var doorways := _doorways()
	for edge: String in ["front", "rear", "left", "right"]:
		var across := edge in ["front", "rear"]
		var length := (width if across else depth) * SPACING
		var inset := CORNER if not across else CORNER - BuildingModules.BOARD
		var index := 0
		while index < length:
			var kind: String = fittings.get("%s:%d:0" % [edge, index], "")
			if kind not in ["panel", "window_panel", "vent_panel"]:
				index += 1
				continue
			var count := 2 if kind == "panel" and fittings.get("%s:%d:0" % [edge, index + 1], "") == "panel" else 1
			var from := maxf(index, inset)
			var to := minf(index + count, length - inset)
			var middle := (from + to) * 0.5 / SPACING
			var at := _junction(middle, depth if edge == "front" else 0) if across \
					else _junction(width if edge == "right" else 0, middle)
			# Screws sit well in from the joint, but beside a window they keep to the jamb.
			var part := modules.lining(edge, index, at, to - from, 0.22 if kind == "panel" else 0.08)
			if kind != "panel":
				var hole := _opening(kind)
				part.opening = hole[0]
				part.opening_y = hole[1] + BuildingModules.HEIGHT * 0.5 - part.center.y
				# The panel's own X runs backwards on the front and left.
				var side := 1.0 if edge in ["rear", "right"] else -1.0
				part.opening_x = side * (index + 0.5 - (from + to) * 0.5)
			# Beside a doorway the board brings the casing that closes the hollow of the wall.
			var casings := []
			var onward := 1.0 if edge in ["rear", "right"] else -1.0
			if doorways.has("%s:%d" % [edge, index - 1]):
				casings.append(-onward)
			if doorways.has("%s:%d" % [edge, index + count]):
				casings.append(onward)
			if casings:
				part.casings = casings
			for offset in count:
				var wall := "%s:%d" % [edge, index + offset]
				if held.has(wall):
					part.requires = part.get("requires", []) + held[wall]
				covers["%s:%d:0" % [edge, index + offset]] = part.key
			recipe.parts.append(part)
			index += count
	return covers

# Every metre of wall that a door stands in, as "edge:index".
func _doorways() -> Dictionary:
	var result := {}
	for slot: String in fittings:
		var fields := slot.split(":")
		if fields.size() == 3 and fields[2] == "0" and fields[0] != "roof" and fittings[slot] in ["single_door", "double_door"]:
			for offset in wall_width(fittings[slot]):
				result["%s:%d" % [fields[0], fields[1].to_int() + offset]] = true
	return result

# Hole size and height above the middle of the sheet.
static func _opening(kind: String) -> Array:
	var window := kind == "window_panel"
	return [Vector2(0.7, 0.9 if window else 0.45), 0.25 if window else 0.7]

func _wall(recipe: ModularBuilding, slot: String, edge: String, index: int, kind: String,
		spans: Dictionary, covers: Dictionary, siding: Dictionary) -> void:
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
		if edge == "front" and kind == "single_door" and fittings.has(LINING):
			var under_porch := is_equal_approx(at.x, Porch.door_at(fittings, Vector2i(width, depth)))
			for module: Dictionary in modules.house_doorway(part, true, Porch.DOOR_TALL if under_porch else BuildingModules.HEIGHT):
				if module.kind == "door":
					module.frame_slot = slot
				# The jamb carries the light over it, and the beam above waits for the jamb.
				if under_porch and module.kind == "door_jamb":
					module.requires.append("porch_head")
				for rail: Dictionary in spans[edge_key]:
					rail.requires.append(module.key)
				recipe.parts.append(module)
			continue
		if kind in ["window_panel", "vent_panel"]:
			var hole := _opening(kind)
			part.opening = hole[0]
			part.opening_y = hole[1]
			part.title = "%s %s %d" % [edge.capitalize(), "window panel" if kind == "window_panel" else "vent panel", index + 1]
		if covers.has(slot):
			# Put the upper bolts below the beam so their nuts can be reached from inside.
			var points: PackedVector2Array = part.points
			for i in points.size():
				if points[i].y > 0.0:
					points[i] = Vector2(points[i].x, 1.28)
			part.points = points
		if siding.has(slot):
			part.under = siding[slot]
			part.requires = part.get("requires", []) + [siding[slot]]
		for rail: Dictionary in spans[edge_key]:
			rail.requires.append(part.key)
			if covers.has(slot) and covers[slot] not in rail.requires:
				# The frame still supports the inside layers when the steel goes first.
				rail.requires.append(covers[slot])
				rail.requires.append(Insulation.key_for(covers[slot]))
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
		recipe.parts.append(modules.support(joint, label, _junction(joint.x, joint.y), angle, joints[joint], frame_height()))

func mount(catalog: Dictionary, instance_id: String, origin: Vector3, yaw: float) -> void:
	var recipe := expand()
	if not recipe:
		push_error(validation_error())
		return
	recipe.mount(catalog, instance_id, origin, yaw)

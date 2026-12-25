class_name BuildingBlueprint
extends Resource

const Stairs := preload("res://scripts/salvage/frame_stairs.gd")

## Expand an occupied grid into a normal salvage recipe. Grid
## coordinates run from the rear left corner towards local +X and +Z.
# Old saves keep their single panels. First Block can also retain its 5 m bays.
var legacy_grid := false
var wide_grid := false
var editable_frame := false
var fittings: Dictionary = {}
var spacing: float:
	get:
		if editable_frame:
			return BuildingModules.FRAME_CELL
		return BuildingModules.WIDE_CELL if wide_grid and not legacy_grid else BuildingModules.CELL

@export_range(1, 32) var width := 1
@export_range(1, 32) var depth := 1
@export var floors := 1
@export var steel_frame := false
@export var title := "Garage"
@export var bay_number := "04"
@export var paint := "c9ac89" # Sol appliance enamel; individual blueprints may override it.
@export var modules: BuildingModules = preload("res://data/objects/building_modules.tres")
## Shuttered halls span multiple bays with one full side and rear panel.
@export var hall: ShutterHall
@export var wall_fittings: Dictionary[String, String] = {}
## Two neighboring cells (x, z, x, z). Both orders name the same edge.
@export var partitions: Array[Vector4i] = []

@export var omitted: Array[Vector2i] = []
@export var presets: Array[BuildingPreset] = []
@export var variation_seed := 0

func dimensions() -> Vector3:
	var bay := hall.bay_size if hall else Vector3(spacing, BuildingModules.HEIGHT, spacing)
	return Vector3(width, floors, depth) * bay

func validation_error() -> String:
	return _prepare({})

# The original "door" key keeps its 1 m span in existing layouts.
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
		return kind == "plate" and index < bays.x * BuildingModules.FRAME_CELL and row < bays.y * BuildingModules.ROOF_ROWS
	if kind == "shelf":
		if row < 1 or row > BuildingModules.SHELF_HEIGHTS.size():
			return false
	elif row != 0 or kind not in ["panel", "door", "single_door", "double_door", "window_panel", "vent_panel"]:
		return false
	if index % BuildingModules.FRAME_CELL + wall_width(kind) > BuildingModules.FRAME_CELL:
		return false
	if fields[0] in ["front", "rear"]:
		return index < bays.x * BuildingModules.FRAME_CELL
	return fields[0] in ["left", "right"] and index < bays.y * BuildingModules.FRAME_CELL

# Interior decks at the two ends of a corner overlap only at equal height.
static func shelf_corner_neighbor(slot: String, bays: Vector2i) -> String:
	var fields := slot.split(":")
	var edge := fields[0]
	var index := fields[1].to_int()
	var row := fields[2].to_int()
	var last := bays * BuildingModules.FRAME_CELL - Vector2i.ONE
	if edge in ["front", "rear"] and index in [0, last.x]:
		return "%s:%d:%d" % ["left" if index == 0 else "right", last.y if edge == "front" else 0, row]
	if edge in ["left", "right"] and index in [0, last.y]:
		return "%s:%d:%d" % ["rear" if index == 0 else "front", last.x if edge == "right" else 0, row]
	return ""

static func shelf_problem(slot: String, placements: Dictionary, bays: Vector2i) -> String:
	if not valid_frame_slot(slot, "shelf", bays):
		return "Choose a shelf position on a wall."
	var panel := slot.get_slice(":", 0) + ":" + slot.get_slice(":", 1) + ":0"
	if placements.get(panel) != "panel":
		return "Fit a wall panel here first."
	var neighbor := shelf_corner_neighbor(slot, bays)
	if neighbor and placements.get(neighbor) == "shelf":
		return "A shelf around the corner occupies this height."
	return ""

func _prepare(plan: Dictionary) -> String:
	if width < 1 or depth < 1 or width > 32 or depth > 32:
		return "Width and depth must be between 1 and 32 cells"
	if floors not in [1, 2]:
		return "Choose one or two storeys"
	if editable_frame and (not steel_frame or legacy_grid or wide_grid or omitted or partitions or presets or wall_fittings):
		return "Editable frames need a rectangular steel grid with individual fittings"
	if steel_frame and (floors != 1 or hall):
		return "Steel frames currently require standard single-storey cells"
	if hall and (floors != 1 or omitted or partitions or presets):
		return "Shuttered halls require a single rectangular storey with a clear interior"
	if floors == 2:
		if width < 2 or depth < 4:
			return "Stairs and two landings need at least 2 by 4 cells"
		if omitted or presets:
			return "Upper decks require the standard rectangular footprint"
		if partitions or wall_fittings:
			return "The two-storey plan needs a clear stair route and solid perimeter panels"
		if not modules or modules.stairs.is_empty() or modules.deck.is_empty():
			return "Missing stairs or upper floor"
	if title.strip_edges().is_empty() or not modules or not modules.art:
		return "Provide a building name and module library"
	if steel_frame and (modules.rail.get("scrap", 0) < 1 or modules.rail.get("connection") != "steel"):
		return "Provide a cuttable steel beam module"
	if steel_frame and not legacy_grid and (modules.sheet.get("scrap", 0) < 1 or modules.sheet.get("connection") != "bolt"):
		return "Provide a bolted exterior sheet module"
	for template: Dictionary in [modules.wall, modules.roof, modules.post]:
		if template.get("scrap", 0) < 1:
			return "Provide positive structural yields"
	if hall:
		return hall.validation_error(dimensions(), modules, wall_fittings)
	var cells := {}
	for x in width:
		for z in depth:
			cells[Vector2i(x, z)] = true
	if editable_frame:
		for template: Dictionary in [modules.frame_door, modules.frame_plate, modules.frame_shelf]:
			if template.get("scrap", 0) < 1 or template.get("connection") != "bolt":
				return "Provide bolted doors, roof plates and shelves"
		for slot: Variant in fittings:
			if not slot is String or not fittings[slot] is String or not valid_frame_slot(slot, fittings[slot], Vector2i(width, depth)):
				return "Invalid frame fitting at " + str(slot)
			if door_conflict(slot, fittings[slot], fittings):
				return "Door overlaps another fitting at " + slot
			if slot.begins_with("stairs_") and Stairs.blocks_door(slot, fittings):
				return "Keep the stairs clear of swinging doors."
			if fittings[slot] == "shelf":
				var problem := shelf_problem(slot, fittings, Vector2i(width, depth))
				if problem:
					return problem
		plan.cells = cells
		return ""
	for cell: Vector2i in omitted:
		if not cells.erase(cell):
			return "Invalid or repeated omitted cell"
	if cells.is_empty():
		return "A building needs at least one occupied cell"
	# Selection is deterministic and independent of global random state.
	var preset := BuildingPreset.new() if presets.is_empty() else presets[posmod(variation_seed, presets.size())]
	if not preset:
		return "Missing building preset"
	if preset.furniture:
		if not cells.has(preset.furniture_cell) or preset.furniture_key.is_empty() or "/" in preset.furniture_key:
			return "Furniture needs a local key and an occupied cell"
		if not _fits_cell(preset):
			return "Furniture crosses the usable cell boundary"
	for pair: Vector4i in partitions:
		var a := Vector2i(pair.x, pair.y)
		var b := Vector2i(pair.z, pair.w)
		if not cells.has(a) or not cells.has(b) or (a - b).length_squared() != 1:
			return "Partition must join adjacent occupied cells"
	var columns := _runs(cells, true)
	var entries := {}
	var requested := preset.entrances.duplicate()
	if requested.is_empty():
		var middle := floori((width - 1) * 0.5)
		var nearest := columns[0].x
		for run: Vector3i in columns:
			if absi(run.x - middle) < absi(nearest - middle):
				nearest = run.x
		requested.append(nearest)
	for x: int in requested:
		if entries.has(x) or x < 0 or x >= width:
			return "Invalid or duplicate entrance column"
		for run: Vector3i in columns:
			if run.x == x:
				entries[x] = run.z
		if not entries.has(x):
			return "Entrance column is empty"
	var first: int = requested[0]
	if not _all_reachable(cells, Vector2i(first, entries[first] - 1), _edges()):
		return "Every cell must connect to the main entrance"
	var faces := {}
	for run: Vector3i in columns:
		_face(faces, "front", run.x, Vector2i(run.x, run.z), 0, entries.get(run.x) == run.z)
		_face(faces, "rear", run.x, Vector2i(run.x, run.y), 180)
	for run: Vector3i in _runs(cells, false):
		_face(faces, "left", run.x, Vector2i(run.y, run.x), -90)
		_face(faces, "right", run.x, Vector2i(run.z, run.x), 90)
	var inserts := wall_fittings.duplicate()
	inserts.merge(preset.wall_fittings, true)
	for key: String in inserts:
		if not faces.has(key) or faces[key].entrance:
			return "No panel at " + key
		var insert: String = inserts[key]
		if not insert or not modules.fittings.has(insert) or modules.fittings[insert].is_empty():
			return "Unknown fitting on " + key
	plan.merge({"cells": cells, "columns": columns, "entries": entries, "faces": faces,
		"inserts": inserts, "preset": preset})
	return ""

func _fits_cell(preset: BuildingPreset) -> bool:
	var pose := Transform3D(Basis(Vector3.UP, deg_to_rad(preset.yaw_degrees)),
		Vector3(preset.offset.x, 0, preset.offset.y))
	var limit := (spacing - BuildingModules.POST) / 2
	for part: Dictionary in preset.furniture.parts:
		var angles: Vector3 = part.get("rotation", Vector3.ZERO)
		var frame := pose * Transform3D(Basis.from_euler(angles * PI / 180), part.center)
		var bounds := frame * AABB(-part.size * 0.5, part.size)
		if bounds.position.x < -limit or bounds.end.x > limit or bounds.position.z < -limit or bounds.end.z > limit:
			return false
		if bounds.end.y > BuildingModules.HEIGHT or bounds.position.y < -0.001:
			return false
	return true

# Maximal occupied spans (line, start, exclusive end) expose two faces.
# A gap splits a roof into separate loads, each supported only along its run.
func _runs(cells: Dictionary, columns: bool) -> Array[Vector3i]:
	var spans: Array[Vector3i] = []
	for i in (width if columns else depth):
		var start := -1
		for j in (depth if columns else width) + 1:
			if cells.has(Vector2i(i, j) if columns else Vector2i(j, i)):
				if start < 0:
					start = j
			elif start >= 0:
				spans.append(Vector3i(i, start, j))
				start = -1
	return spans

func _face(faces: Dictionary, edge: String, index: int, start: Vector2i, angle: int, entrance := false) -> void:
	var step := Vector2i.RIGHT if angle in [0, 180] else Vector2i.DOWN
	var key := "wall_%s_%d" % [edge, index]
	if faces.has(key):
		key += "_%d" % (start.x + start.y - index)
	faces[key] = {"edge": edge, "index": index, "start": start, "step": step,
		"angle": angle, "entrance": entrance}

func _edge(a: Vector2i, b: Vector2i) -> Vector3i:
	# Axis of the wall normal, then the lower grid junction in X/Z.
	var corner := a.max(b)
	return Vector3i(int(a.x != b.x), corner.x, corner.y)

func _edges() -> Dictionary:
	var edges := {}
	for pair: Vector4i in partitions:
		edges[_edge(Vector2i(pair.x, pair.y), Vector2i(pair.z, pair.w))] = true
	return edges

func _all_reachable(cells: Dictionary, start: Vector2i, blocked: Dictionary) -> bool:
	var seen := {start: true}
	var pending: Array[Vector2i] = [start]
	while pending:
		var cell: Vector2i = pending.pop_back()
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			var neighbor := cell + step
			if cells.has(neighbor) and not seen.has(neighbor) and not blocked.has(_edge(cell, neighbor)):
				seen[neighbor] = true
				pending.append(neighbor)
	return seen.size() == cells.size()

func _junction(x: float, z: float) -> Vector3:
	return Vector3(x - width * 0.5, 0, z - depth * 0.5) * spacing

# Edges always run in positive grid order. The second cell to reach a
# boundary reuses both spans and both columns, even inside a large room.
func _frame(cells: Dictionary, joints: Dictionary) -> Dictionary:
	var spans := {}
	for cell: Vector2i in cells:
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
				spans[edge] = [modules.span(a, along_z, 0, midpoint, spacing),
					modules.span(a, along_z, 1, midpoint, spacing)]
	return spans

# A panel bridges exactly two adjacent joints. A roof strip rests on
# every top span between its joints, including internal cross beams.
func _attach_frame(recipe: ModularBuilding, spans: Dictionary, joints: Dictionary) -> void:
	for edge: Vector4i in spans:
		var a: Array = joints[Vector2i(edge.x, edge.y)]
		var b: Array = joints[Vector2i(edge.z, edge.w)]
		for rail: Dictionary in spans[edge]:
			for key: String in a:
				if key in b and not (rail.ground and key.begins_with("roof_")):
					rail.requires.append(key)
			# Publish in removal order so each prerequisite already exists.
			recipe.parts.append(rail)
		for rail: Dictionary in spans[edge]:
			a.append(rail.key)
			b.append(rail.key)

# Each pair of 3 m roof rows shares one transverse support between the
# side beams. Keep it even in a bare frame so fitting a plate only adds a load.
func _editable_structure(recipe: ModularBuilding, cells: Dictionary) -> void:
	recipe.art = modules.art
	recipe.paint = paint
	recipe.style = "editable_frame"
	recipe.release_radius = 1.18
	var joints := {}
	var spans := _frame(cells, joints)
	var middle := {}
	for cell: Vector2i in cells:
		var center := _junction(cell.x + 0.5, cell.y + 0.5)
		var rail := modules.span(cell, false, 1, center, spacing)
		rail.key = "rail_mid_%d_%d" % [cell.x, cell.y]
		rail.title = "Roof crossbeam %d-%d" % [cell.x + 1, cell.y + 1]
		middle[cell] = rail
		for x: int in [cell.x, cell.x + 1]:
			spans[Vector4i(x, cell.y, x, cell.y + 1)][1].requires.append(rail.key)
	var slots := fittings.keys()
	slots.sort()
	for slot: String in slots:
		if slot.begins_with("stairs_"):
			Stairs.attach(recipe, modules, slot, fittings[slot] == "stairs_reverse", Vector2i(width, depth), spans)
			continue
		# Shelves are published immediately before the panel carrying them.
		if fittings[slot] == "shelf":
			continue
		var fields := slot.split(":")
		var edge := fields[0]
		var index := fields[1].to_int()
		var along := (index + 0.5) / spacing
		var bay := floori(along)
		var part: Dictionary
		if edge == "roof":
			var row := fields[2].to_int()
			var z := (row + 0.5) / BuildingModules.ROOF_ROWS
			part = modules.roof_plate(index, row, _junction(along, z))
			var end := roundi(z)
			spans[Vector4i(bay, end, bay + 1, end)][1].requires.append(part.key)
			middle[Vector2i(bay, floori(z))].requires.append(part.key)
		else:
			var edge_key: Vector4i
			var center: Vector3
			if edge in ["front", "rear"]:
				var z := depth if edge == "front" else 0
				edge_key = Vector4i(bay, z, bay + 1, z)
				center = _junction(along, z)
			else:
				var x := width if edge == "right" else 0
				edge_key = Vector4i(x, bay, x, bay + 1)
				center = _junction(x, along)
			var total := wall_width(fittings[slot])
			var axis := Vector3.RIGHT if edge in ["front", "rear"] else Vector3.BACK
			var leaf_width := mini(2, total)
			for offset in range(0, total, leaf_width):
				# Wall index increases towards +X or +Z, while the rear and
				# right faces have their local X pointing in the other direction.
				var right := total == 4 and ((offset > 0) != (edge in ["rear", "right"]))
				var at := center + axis * (offset + (leaf_width - 1) * 0.5)
				var panel_kind: String = fittings[slot]
				part = modules.frame_wall(edge, index + offset, at, panel_kind not in ["panel", "window_panel", "vent_panel"], leaf_width, right)
				if panel_kind in ["window_panel", "vent_panel"]:
					part.opening = Vector2(0.7, 0.9 if panel_kind == "window_panel" else 0.45)
					part.opening_y = 0.25 if panel_kind == "window_panel" else 0.7
					part.title = "%s %s %d" % [edge.capitalize(), "window panel" if panel_kind == "window_panel" else "vent panel", index + 1]
				if fittings[slot] == "panel":
					modules.add_shelves(recipe, part, fittings)
				for rail: Dictionary in spans[edge_key]:
					rail.requires.append(part.key)
				part.frame_slot = slot
				recipe.parts.append(part)
			continue
		part.frame_slot = slot
		recipe.parts.append(part)
	for rail: Dictionary in middle.values():
		recipe.parts.append(rail)
	_attach_frame(recipe, spans, joints)
	_add_columns(recipe, joints, cells)

func expand() -> ModularBuilding:
	var plan := {}
	if _prepare(plan):
		return null
	var recipe := ModularBuilding.new()
	recipe.spacing = spacing
	recipe.title = title
	recipe.bay_number = bay_number
	recipe.map_symbol = "building"
	var size := dimensions()
	recipe.footprint = Vector2(size.x, size.z)
	if editable_frame:
		_editable_structure(recipe, plan.cells)
		return recipe
	if hall:
		recipe.paint = paint
		hall.build(recipe, size, modules, wall_fittings)
		return recipe
	var preset: BuildingPreset = plan.preset
	recipe.art = preload("res://scripts/salvage/mill_art.gd") if floors == 2 else modules.art
	recipe.paint = preset.paint if preset.paint else paint
	recipe.style = preset.style
	if preset.furniture:
		recipe.furnishing = preset
		recipe.furniture_center = _junction(preset.furniture_cell.x + 0.5, preset.furniture_cell.y + 0.5)
		recipe.furniture_center += Vector3(preset.offset.x, 0, preset.offset.y)
	recipe.release_radius = 1.18
	for x: int in plan.entries:
		recipe.entries.append(_junction(x + 0.5, plan.entries[x]))
	recipe.entry_center = recipe.entries[0]
	if omitted:
		for cell: Vector2i in plan.cells:
			recipe.tile_centers.append(_junction(cell.x + 0.5, cell.y + 0.5))
	var joints := {}
	var spans := _frame(plan.cells, joints) if steel_frame else {}
	for level in floors:
		for key: String in plan.faces:
			var face: Dictionary = plan.faces[key]
			if level == 0 and face.entrance:
				for joint: Vector2i in [face.start, face.start + face.step]:
					if not joints.has(joint):
						joints[joint] = []
				continue
			_wall(recipe, joints, face.edge, face.index, face.start, face.step, face.angle,
				level > 0, "" if level else key, plan.inserts.get(key, "") if not level else "")
	for edge: Vector3i in _edges():
		var start := Vector2i(edge.y, edge.z)
		var step := Vector2i.DOWN if edge.x else Vector2i.RIGHT
		var axis := "x" if edge.x else "z"
		var key := "partition_%s_%d_%d" % [axis, start.x, start.y]
		_wall(recipe, joints, "partition", 0, start, step, 90 if edge.x else 0, false, key)
	var previous := -1
	for run: Vector3i in plan.columns:
		var x := run.x
		var roof := modules.roof_strip(x, _junction(x + 0.5, (run.y + run.z) * 0.5),
			run.z - run.y, plan.entries.get(x) == run.z, floors, spacing)
		if previous == x:
			roof.key += "_%d" % run.y
			roof.title += " / %d" % (run.y + 1)
		previous = x
		recipe.parts.append(roof)
		for joint: Vector2i in joints:
			if joint.x in [x, x + 1] and joint.y >= run.y and joint.y <= run.z:
				joints[joint].append(roof.key)
	if steel_frame:
		_attach_frame(recipe, spans, joints)
	if floors == 2:
		var upper_loads: Array[String] = []
		for part: Dictionary in recipe.parts:
			if part.get("upper", false):
				upper_loads.append(part.key)
		modules.add_access(recipe, upper_loads)
		for loads: Array in joints.values():
			loads.append("floor")
	_add_columns(recipe, joints, plan.cells)
	return recipe

func _add_columns(recipe: ModularBuilding, joints: Dictionary, cells: Dictionary) -> void:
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
		if omitted and joint.x > 0 and joint.x < width and joint.y > 0 and joint.y < depth:
			label = "Corner post"
			# Face the bolts away from the return wall at a recessed corner.
			if cells.has(joint) != cells.has(joint + Vector2i.LEFT):
				angle = 180
		var post := modules.support(joint, label, _junction(joint.x, joint.y), angle, joints[joint], floors, steel_frame)
		post.interior_post = joint.x > 0 and joint.x < width and joint.y > 0 and joint.y < depth
		recipe.parts.append(post)

func _wall(recipe: ModularBuilding, joints: Dictionary, edge: String, index: int,
		start: Vector2i, step: Vector2i, angle: int, upper := false, key := "", fitting := "") -> void:
	if not key:
		key = "%s_%s_%d" % ["upper" if upper else "wall", edge, index]
	var center := Vector2(start) + Vector2(step) * 0.5
	var mount_at := _junction(center.x, center.y)
	var keys: Array[String] = [key]
	if steel_frame and not legacy_grid and edge != "partition":
		keys = modules.add_sheets(recipe, key, edge, index, mount_at, angle, fitting)
	else:
		modules.add_wall(recipe, key, edge, index, mount_at, angle, fitting, upper, steel_frame)
	for joint: Vector2i in [start, start + step]:
		if not joints.has(joint):
			joints[joint] = []
		joints[joint].append_array(keys)

func mount(catalog: Dictionary, instance_id: String, origin: Vector3, yaw: float) -> void:
	var recipe := expand()
	if not recipe:
		push_error(validation_error())
		return
	recipe.mount(catalog, instance_id, origin, yaw)

class_name HallPlan
extends BuildingBlueprint

## A tall industrial hall from the library's modules: a steel frame that stays, wide wall sheets with a
## door and windows, a strip of sheeting above them and a flat roof. The halls are in data/halls.
## One quarter turn or none, 3 m free all round for the ladder, its wide door towards the workshop truck.
## It is never part of the player's saved layout.
const ART := preload("res://scripts/salvage/hall_art.gd")
const SteelArt := preload("res://scripts/salvage/steel_art.gd")
# Metres of wall each thing takes.
const WIDTHS := {"sheet": 2, "window": 1, "door": 4}
const ANGLES := {"front": 0, "rear": 180, "left": -90, "right": 90}
const STRIP := 2 # Width of an upper strip and of a roof sheet.
const WINDOW_SCRAP := 40
const DOOR_SCRAP := 40
const HEAD_BEAM := 0.1 # Shallower than a house's beams: 4.1 m stay free under the roof.
const MIN_STRIP := 0.6 # Room for a strip's two rows of bolts.
const STRIP_BOLT_INSET := 0.09 # From the head and the foot of a strip to its bolts.

@export var height := 4.2
## Where the lower sheets end and the upper strips begin. A beam of the frame runs there.
@export var girt := BuildingModules.HEIGHT
## What stands along each outer wall, from the low end of its X or Z: "sheet", "window" or "door".
@export var walls: Dictionary

func frame_height() -> float:
	return height

func dimensions() -> Vector3:
	return Vector3(width * SPACING, height, depth * SPACING)

func validation_error() -> String:
	if width < 1 or depth < 1 or not modules or walls.size() != ANGLES.size():
		return "A hall needs its size, its modules and four walls"
	if not is_equal_approx(girt, modules.wide_sheet.size.y):
		return "The girt has to lie at the head of the %d m lower sheets" % modules.wide_sheet.size.y
	if height - girt < MIN_STRIP:
		return "The hall is too low for its upper strips"
	for edge: String in ANGLES:
		var length := 0
		for kind: String in walls.get(edge, []):
			if not WIDTHS.has(kind):
				return "Unknown wall piece " + kind
			length += WIDTHS[kind]
		if length != _length(edge):
			return "The %s wall takes %d m, not %d" % [edge, _length(edge), length]
	return ""

func expand() -> ModularBuilding:
	if validation_error():
		push_error(validation_error())
		return null
	var recipe := ModularBuilding.new()
	recipe.title = title
	recipe.map_symbol = "building"
	recipe.footprint = Vector2(width, depth) * SPACING
	recipe.art = ART
	recipe.paint = paint
	recipe.release_radius = 1.18
	_frame_parts(recipe)
	for edge: String in ANGLES:
		_lower(recipe, edge)
		_upper(recipe, edge)
	_roof_sheets(recipe)
	return recipe

func placement(cell: Vector2i, turn: int) -> Dictionary:
	return {"key": "frame", "cell": cell, "turn": turn, "size": Vector2i(width, depth), "fittings": {}, "plan": self}

# Puts the hall up in a running game, on the plot's grid. It is not saved.
func stand(game: Node, cell: Vector2i, turn: int) -> String:
	var index: int = game.plot.items.size()
	game.plot.items.append(placement(cell, turn))
	var mounted := {}
	game.plot.mount(mounted, index)
	var id := "plot_%03d" % index
	game.town.sync_frame(id, mounted)
	return id

func _length(edge: String) -> int:
	return (width if edge in ["front", "rear"] else depth) * SPACING

# Posts, the beams on the ground and on top, the roof's cross beams and the beam between the
# lower sheets and the strips. None of them has anything to undo.
func _frame_parts(recipe: ModularBuilding) -> void:
	var joints := {}
	var spans := _frame(joints)
	for edge: Vector4i in spans:
		for rail: Dictionary in spans[edge]:
			recipe.parts.append(_fixed(rail if rail.ground else _head(rail)))
		var along_z := edge.x == edge.z
		var outer := edge.x in [0, width] if along_z else edge.y in [0, depth]
		if outer:
			var middle := (_junction(edge.x, edge.y) + _junction(edge.z, edge.w)) * 0.5
			var beam := modules.span(Vector2i(edge.x, edge.y), along_z, 1, middle, SPACING, girt)
			beam.key = "girt_%d_%d_%d" % [int(along_z), edge.x, edge.y]
			beam.title = "Wall beam"
			# It is as tall as it is deep, and holds the sheets below and the strips above.
			beam.size.z = BuildingModules.POST
			beam.center.y = girt
			recipe.parts.append(_fixed(beam))
	for x in width:
		for z in depth:
			var beam := modules.span(Vector2i(x, z), false, 1, _junction(x + 0.5, z + 0.5), SPACING, height)
			beam.key = "rail_mid_%d_%d" % [x, z]
			beam.title = "Roof crossbeam %d-%d" % [x + 1, z + 1]
			recipe.parts.append(_fixed(_head(beam)))
	var columns := ModularBuilding.new()
	_add_columns(columns, joints)
	for post: Dictionary in columns.parts:
		post.requires = []
		recipe.parts.append(_fixed(post))

# A beam under the roof, its top where the roof sheets rest.
func _head(part: Dictionary) -> Dictionary:
	part.size.z = HEAD_BEAM
	part.center.y = height - HEAD_BEAM * 0.5
	return part

func _fixed(part: Dictionary) -> Dictionary:
	part.points = PackedVector2Array()
	part.stays = true
	part.art = SteelArt
	return _finished(part)

# The middle of a piece of wall that starts `from` metres along it, on the frame line.
func _wall_point(edge: String, from: float, wide: float) -> Vector3:
	var half := Vector2(width, depth) * SPACING * 0.5
	var along := from + wide * 0.5
	match edge:
		"front": return Vector3(along - half.x, 0, half.y)
		"rear": return Vector3(along - half.x, 0, -half.y)
		"left": return Vector3(-half.x, 0, along - half.y)
	return Vector3(half.x, 0, along - half.y)

# Which end of a wall a piece reaches, along the piece's own X, so that it can close the corner.
func _end(edge: String, from: int, wide: int) -> Vector2:
	var way := 1.0 if edge in ["front", "left"] else -1.0
	if from == 0:
		return Vector2(-way, 0)
	return Vector2(way, 0) if from + wide == _length(edge) else Vector2.ZERO

func _sheeting(template: Dictionary, edge: String, from: int, wide: int, bottom: float) -> Dictionary:
	var part := template.duplicate(true)
	var normal := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(ANGLES[edge]))
	part.rotation = Vector3(0, ANGLES[edge], 0)
	part.center = _wall_point(edge, from, wide) + Vector3.UP * (bottom + part.size.y * 0.5) \
			+ normal * ((BuildingModules.POST + part.size.z) * 0.5)
	part.edge = edge
	part.index = from
	part.ends = _end(edge, from, wide)
	return part

func _lower(recipe: ModularBuilding, edge: String) -> void:
	var from := 0
	var number := 0
	for kind: String in walls[edge]:
		var wide: int = WIDTHS[kind]
		number += 1
		var part: Dictionary
		match kind:
			"sheet":
				part = _sheeting(modules.wide_sheet, edge, from, wide, 0.0)
				part.key = "sheet_%s_%d" % [edge, from]
				part.title = "%s sheet %d" % [edge.capitalize(), number]
				part.sheet = number % BuildingModules.SHEETS
			"window":
				part = modules.frame_wall(edge, from, _wall_point(edge, from, wide), false)
				part.key = "window_%s_%d" % [edge, from]
				part.title = "%s window sheet %d" % [edge.capitalize(), number]
				var hole := _opening("window_panel")
				part.opening = hole[0]
				part.opening_y = hole[1]
				part.scrap_yield = WINDOW_SCRAP
				part.ends = _end(edge, from, wide)
			"door":
				# Two leaves, each hinged at its own outer edge.
				for leaf in 2:
					var door := modules.frame_wall(edge, from + leaf * 2,
							_wall_point(edge, from + leaf * 2, 2), true, 2, (leaf == 1) != (edge in ["rear", "right"]))
					door.title = "%s door, %s leaf" % [edge.capitalize(),
							"left" if (leaf == 0) == (edge in ["front", "left"]) else "right"]
					door.scrap_yield = DOOR_SCRAP
					door.frame_slot = "door:%s:%d" % [edge, from + leaf * 2]
					recipe.parts.append(door)
				_door_post(recipe, edge, from, -1)
				_door_post(recipe, edge, from + wide, 1)
				from += wide
				continue
		part.frame_slot = "%s:%s:%d" % [kind, edge, from]
		recipe.parts.append(part)
		from += wide

# Beside a doorway, where no post of the frame stands: it holds the hinges and stays.
# `side` is -1 before the doorway and 1 after it.
func _door_post(recipe: ModularBuilding, edge: String, at: int, side: int) -> void:
	if at % SPACING == 0:
		return
	var part := modules.door_post.duplicate(true)
	var wide: float = part.size.x
	part.key = "doorpost_%s_%d" % [edge, at]
	part.title = "Door post"
	# Up to the underside of the wall beam.
	part.size.y = girt - BuildingModules.POST * 0.5
	part.center = _wall_point(edge, at + (side - 1) * wide * 0.5, wide) + Vector3.UP * part.size.y * 0.5
	part.rotation = Vector3(0, ANGLES[edge], 0)
	recipe.parts.append(_fixed(part))

func _upper(recipe: ModularBuilding, edge: String) -> void:
	for i in _length(edge) / STRIP:
		var part := _sheeting(modules.wall_strip, edge, i * STRIP, STRIP, girt)
		# The strip fills the frame up to the roof, however tall the hall is.
		part.size.y = height - girt
		part.center.y = (height + girt) * 0.5
		var points: PackedVector2Array = part.points.duplicate()
		for p in points.size():
			points[p].y = signf(points[p].y) * (part.size.y * 0.5 - STRIP_BOLT_INSET)
		part.points = points
		part.key = "strip_%s_%d" % [edge, i]
		part.title = "%s upper sheet %d" % [edge.capitalize(), i + 1]
		part.sheet = i % BuildingModules.SHEETS
		part.frame_slot = "strip:%s:%d" % [edge, i]
		recipe.parts.append(part)

# Flat, bolted from above: each sheet rests on a top beam at one end and a cross beam at the other.
func _roof_sheets(recipe: ModularBuilding) -> void:
	var half := Vector2(width, depth) * SPACING * 0.5
	var deep := float(SPACING) / BuildingModules.ROOF_ROWS
	var columns := width * SPACING / STRIP
	var rows := depth * BuildingModules.ROOF_ROWS
	for x in columns:
		for z in rows:
			var part := modules.wide_plate.duplicate(true)
			part.key = "roof_%d_%d" % [x, z]
			part.title = "Roof sheet %d-%d" % [x + 1, z + 1]
			part.index = x
			part.rotation = Vector3(-90, 0, 0)
			part.center = Vector3((x + 0.5) * STRIP - half.x, height + part.size.z * 0.5, (z + 0.5) * deep - half.y)
			# Its local -Y faces the front. The sheets at the edge carry the eaves.
			part.ends = Vector2(-1 if x == 0 else 1 if x == columns - 1 else 0,
					1 if z == 0 else -1 if z == rows - 1 else 0)
			part.frame_slot = "roof:%d:%d" % [x, z]
			recipe.parts.append(part)

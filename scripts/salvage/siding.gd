extends RefCounted

# Wooden siding over the outer walls of a lined house. Somebody nailed a home over Sol's steel
# box, so it burns and pays nothing. It is worked out from the wall fittings and never saved.
const Art := preload("res://scripts/salvage/siding_art.gd")
const EDGES := {"front": 0, "rear": 180, "left": -90, "right": 90}
# Metres out from the frame line: clear of the steel sheet's folds, and the face of the boards.
const BACK := 0.225
const FACE := 0.27
# The side walls stop just short of the front and rear siding, which runs past them.
const TUCK := 0.003
const BOTTOM := Art.BOTTOM
const TOP := 2.995 # Just under the roof plates.
const LONGEST := 3
const SCREW_INSET := 0.22
const WALLS := ["panel", "window_panel", "vent_panel"]

# Adds the panels, and returns the one over each wall slot. The steel behind waits for it.
static func attach(recipe: ModularBuilding, fittings: Dictionary, bays: Vector2i, finish := {}) -> Dictionary:
	var over := {}
	for edge: String in EDGES:
		var length := (bays.x if edge in ["front", "rear"] else bays.y) * BuildingModules.FRAME_CELL
		var number := 1
		for piece: Vector2i in _pieces(edge, length, fittings):
			var part := _panel(edge, piece, length, fittings, bays)
			part.finish = finish
			part.title = "%s siding %d" % [edge.capitalize(), number]
			number += 1
			recipe.parts.append(part)
			for index in range(piece.x, piece.y):
				over[_slot(edge, index)] = part.key
	return over

static func _slot(edge: String, index: int) -> String:
	return "%s:%d:0" % [edge, index]

static func _pieces(edge: String, length: int, fittings: Dictionary) -> Array[Vector2i]:
	var pieces: Array[Vector2i] = []
	var from := 0
	for index in length + 1:
		if index < length and fittings.get(_slot(edge, index), "") in WALLS:
			continue
		if index > from:
			pieces.append_array(_split(edge, from, index, fittings))
		from = index + 1
	return pieces

# Cut a stretch of wall into as few panels as possible: 2 or 3 m wide, each with one hole at most.
static func _split(edge: String, from: int, to: int, fittings: Dictionary) -> Array[Vector2i]:
	var best := {from: [0.0, [] as Array[Vector2i]]}
	for end in range(from + 1, to + 1):
		for start in range(maxi(from, end - LONGEST), end):
			var holes := 0
			for index in range(start, end):
				holes += int(fittings[_slot(edge, index)] != "panel")
			if holes > 1 or not best.has(start):
				continue
			# A 1 m strip is a last resort.
			var cost: float = best[start][0] + (10.0 if end - start == 1 else 1.0)
			if not best.has(end) or cost < best[end][0]:
				best[end] = [cost, best[start][1] + ([Vector2i(start, end)] as Array[Vector2i])]
	return best[to][1]

static func _panel(edge: String, piece: Vector2i, length: int, fittings: Dictionary, bays: Vector2i, finish := {}) -> Dictionary:
	var across := edge in ["front", "rear"]
	var reach := FACE if across else BACK - TUCK
	# The rear and right panels have their own X against the wall's numbering.
	var way := 1 if edge in ["front", "left"] else -1
	var from := piece.x - (reach if piece.x == 0 else 0.0)
	var to := piece.y + (reach if piece.y == length else 0.0)
	var normal := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(EDGES[edge]))
	var along := (from + to) * 0.5 - length * 0.5
	var half := Vector2(bays) * BuildingModules.FRAME_CELL * 0.5
	var line := Vector3(along, 0, 0) if across else Vector3(0, 0, along)
	line += normal * ((half.y if across else half.x) + (FACE + BACK) * 0.5)
	var height := TOP - BOTTOM
	var middle := BOTTOM + height * 0.5
	var size := Vector3(to - from, height, FACE - BACK)
	var part := {
		"key": "siding_%s_%d" % [edge, piece.x], "kind": "siding", "material": "wood", "connection": "screw",
		"art": Art, "size": size, "center": line + Vector3.UP * middle, "rotation": Vector3(0, EDGES[edge], 0),
		"points": BuildingModules.corner_screws(size.x * 0.5 - SCREW_INSET, Art.SCREW_HEIGHTS, middle),
		"ends": {-way: _end(edge, piece.x - 1, length, across, fittings), way: _end(edge, piece.y, length, across, fittings)},
	}
	for index in range(piece.x, piece.y):
		var kind: String = fittings[_slot(edge, index)]
		if kind != "panel":
			var hole := BuildingBlueprint._opening(kind)
			part.opening = hole[0]
			part.opening_y = hole[1] + BuildingModules.HEIGHT * 0.5 - middle
			part.opening_x = way * (index + 0.5 - (from + to) * 0.5)
	return part

# What a panel meets there: the corner of the house, the next panel, or a doorway.
static func _end(edge: String, beside: int, length: int, across: bool, fittings: Dictionary) -> String:
	if beside < 0 or beside == length:
		return "outer_corner" if across else "inner_corner"
	return "joint" if fittings.get(_slot(edge, beside), "") in WALLS else "casing"

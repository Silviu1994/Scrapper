class_name HousePlan
extends BuildingBlueprint

## A house put together from library rooms. The rooms decide the size, the outer walls,
## the roof and the walls between them.
const DOOR := 130 # Centimetres of wall an inner door takes.
const POST := 12 # An inner wall stops this far from the middle of a post,
const EDGE := 17 # this far from the outer frame,
const JOIN := 5 # and this far from the middle of a wall it runs into.
## {"room": Room, "at": Vector2i}: metres from the rear left corner.
@export var rooms: Array[Dictionary]:
	set(value):
		rooms = value
		_assemble()

# Furniture of all rooms as [key, metres from the middle of the house, quarter turns, loose things if any].
func furnishings() -> Array:
	var half := Vector2(width, depth) * SPACING * 0.5
	var result := []
	for entry: Dictionary in rooms:
		var room: Room = entry.room
		var middle := Vector2(entry.at) + Vector2(room.size) * 0.5 - half
		for row: Array in room.furnishings:
			var piece := row.duplicate()
			piece[1] = middle + row[1]
			result.append(piece)
	return result

func _assemble() -> void:
	var span := Vector2i.ZERO
	for entry: Dictionary in rooms:
		span = span.max(entry.at + entry.room.size)
	assert(span.x % SPACING == 0 and span.y % SPACING == 0, "A house is made of whole frame bays")
	width = span.x / SPACING
	depth = span.y / SPACING
	fittings = {LINING: "wood"}
	for x in span.x:
		for z in depth * BuildingModules.ROOF_ROWS:
			fittings["roof:%d:%d" % [x, z]] = "plate"
		fittings["front:%d:0" % x] = "panel"
		fittings["rear:%d:0" % x] = "panel"
	for z in span.y:
		fittings["left:%d:0" % z] = "panel"
		fittings["right:%d:0" % z] = "panel"
	for entry: Dictionary in rooms:
		_outer(entry.room, entry.at, span)
	_inner(span)
	for entry: Dictionary in rooms:
		_decorate(entry.room, entry.at, span)

# Quarter turns that face into the room from each side.
const FACING := {"rear": 0, "left": 1, "front": 2, "right": 3}
func _decorate(room: Room, at: Vector2i, span: Vector2i) -> void:
	for row: Array in room.decor:
		if row[0] in Decor.DEPTH:
			_hang(row[0], room, at, span, row[1], row[2], Decor.DEPTH[row[0]])
		else:
			fittings[Decor.slot(Vector2(at) + Vector2(room.size) * 0.5 + row[1], row[2])] = row[0]
	if not room.curtains:
		return
	for side: String in room.windows:
		if _outside(side, at, room.size, span):
			for metre: int in room.windows[side]:
				_hang("curtain", room, at, span, side, metre + 0.5, Decor.CURTAIN.z)

# Against the face of the lining, or of the inner wall.
func _hang(kind: String, room: Room, at: Vector2i, span: Vector2i, side: String, along: float, deep: float) -> void:
	var face := BuildingModules.LINING_INSET + BuildingModules.BOARD * 0.5 \
			if _outside(side, at, room.size, span) else Partitions.THICK * 0.5
	var out := face + deep * 0.5
	var low := Vector2(at)
	var high := Vector2(at + room.size)
	var point := Vector2(low.x + along, low.y + out)
	match side:
		"front": point.y = high.y - out
		"left": point = Vector2(low.x + out, low.y + along)
		"right": point = Vector2(high.x - out, low.y + along)
	fittings[Decor.slot(point, FACING[side])] = kind

# Which outer wall of the house this side of a room is, or nothing.
static func _outside(side: String, at: Vector2i, size: Vector2i, span: Vector2i) -> bool:
	match side:
		"rear": return at.y == 0
		"front": return at.y + size.y == span.y
		"left": return at.x == 0
	return at.x + size.x == span.x

func _outer(room: Room, at: Vector2i, span: Vector2i) -> void:
	for side: String in ["front", "rear", "left", "right"]:
		if not _outside(side, at, room.size, span):
			continue
		var start := at.x if side in ["front", "rear"] else at.y
		for metre: int in room.windows.get(side, []):
			fittings["%s:%d:0" % [side, start + metre]] = "window_panel"
		for metre: int in room.radiators.get(side, []):
			fittings["radiator:%s:%d" % [side, start + metre]] = "radiator"
		for metre: int in room.air_conditioners.get(side, []):
			fittings["indoor_ac:%s:%d" % [side, start + metre]] = "indoor_ac"
		for metre: int in room.cupboards.get(side, []):
			fittings["hung:%s:%d" % [side, start + metre]] = "cupboard"
	_door("front", room.front_door, room, at, span)
	_door("rear", room.rear_door, room, at, span)

func _door(side: String, metre: int, room: Room, at: Vector2i, span: Vector2i) -> void:
	if metre < 0:
		return
	assert(_outside(side, at, room.size, span), "An outer door needs an outer wall")
	fittings["%s:%d:0" % [side, at.x + metre]] = "single_door"
	fittings.erase("%s:%d:0" % [side, at.x + metre + 1])

# A wall stands wherever two rooms meet. Walls running front to back go through.
func _inner(span: Vector2i) -> void:
	var lines := {} # Vector2i(axis, centimetres across) to [from, to] stretches.
	var doors := {} # The same key to [from, sign].
	for entry: Dictionary in rooms:
		var room: Room = entry.room
		var low: Vector2i = entry.at * 100
		var high: Vector2i = (entry.at + room.size) * 100
		for side: String in ["left", "right", "rear", "front"]:
			if _outside(side, entry.at, room.size, span):
				assert(side != room.door_side, "An inner door needs an inner wall")
				continue
			var axis := 0 if side in ["left", "right"] else 1
			var first := side in ["left", "rear"]
			var key := Vector2i(axis, (low if first else high)[axis])
			lines[key] = lines.get(key, []) + [Vector2i(low[1 - axis], high[1 - axis])]
			if side == room.door_side:
				doors[key] = doors.get(key, []) + [[low[1 - axis] + roundi(room.door_at * 100), "+" if first else "-"]]
	var bay := SPACING * 100
	for key: Vector2i in lines:
		var axis := key.x
		var across := key.y
		var end := span[1 - axis] * 100
		var stretches: Array = lines[key]
		stretches.sort()
		var merged: Array[Vector2i] = []
		for stretch: Vector2i in stretches:
			if merged and stretch.x <= merged[-1].y:
				merged[-1].y = maxi(merged[-1].y, stretch.y)
			else:
				merged.append(stretch)
		var cuts: Array = [] # [from, to, door sign or ""]
		for door: Array in doors.get(key, []):
			cuts.append([door[0], door[0] + DOOR, door[1]])
		if across % bay == 0:
			for post in range(bay, end, bay):
				cuts.append([post - POST, post + POST, ""])
		cuts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var face := "+" if across * 2 <= span[axis] * 100 else "-"
		for stretch: Vector2i in merged:
			var from := stretch.x
			var to := stretch.y
			if from == 0:
				from = EDGE
			elif axis == 1 and lines.has(Vector2i(0, from)):
				from += JOIN
			if to == end:
				to -= EDGE
			elif axis == 1 and lines.has(Vector2i(0, to)):
				to -= JOIN
			for cut: Array in cuts:
				if cut[1] <= from or cut[0] >= to:
					continue
				_wall_piece(axis, across, from, cut[0], "wall" + face)
				if cut[2]:
					_wall_piece(axis, across, cut[0], cut[1], "door" + cut[2])
				from = cut[1]
			_wall_piece(axis, across, from, to, "wall" + face)

func _wall_piece(axis: int, across: int, from: int, to: int, kind: String) -> void:
	if to - from < 10:
		return
	var slot := "inner:%d:%d:%d:%d" % ([across, from, across, to] if axis == 0 else [from, across, to, across])
	fittings[slot] = kind

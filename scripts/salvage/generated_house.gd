extends RefCounted

## Builds a repeatable, furnished HousePlan from the existing room and device libraries.
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const SIZES := {"small": Vector2i(2, 3), "medium": Vector2i(4, 6), "large": Vector2i(7, 10)}
const SIDES := ["rear", "left", "front", "right"]
const BAY := BuildingBlueprint.SPACING
const DOOR_WIDTH := HousePlan.DOOR * 0.01
const EDGE := 0.25
const WINDOW_SILL_CLEAR := 1.15
const SINGLE_WINDOW_ROOMS := ["Bathroom", "Entry hall", "Laundry"]
const LIVING := preload("res://data/rooms/living_room.tres")
const KITCHEN := preload("res://data/rooms/kitchen.tres")
const BATH := preload("res://data/rooms/bathroom.tres")
const MAIN_BED := preload("res://data/rooms/main_bedroom.tres")
const BED := preload("res://data/rooms/bedroom.tres")
const PALETTES := [
	["cab48e", "99805e", "b6a48b"], # Sand.
	["95a490", "627665", "a6ada2"], # Sage.
	["a9bac0", "6e858f", "b5a99b"], # Blue-grey.
	["bea291", "89695c", "a5a9a0"], # Clay.
]
const ROOF_PALETTES := [
	{"iron": "885548", "rib": "a36b59", "cap": "74463a"},
	{"iron": "596b62", "rib": "728578", "cap": "47564f"},
	{"iron": "526676", "rib": "6a8292", "cap": "405361"},
	{"iron": "8b7865", "rib": "a6917a", "cap": "716152"},
]
# A row is [required objects, optional objects in order of importance].
const CONTENTS := {
	"Entry hall": [["shoe_rack"], ["dressing"]],
	"Living room": [["sofa", "low_table"], ["armchair", "bookshelf", "tv_cabinet"]],
	"Studio": [["kitchen_sink", "oven", "fridge", "bed", "sofa"], ["low_table", "kitchen_base", "shoe_rack"]],
	"Living kitchen": [["kitchen_sink", "oven", "fridge", "sofa"], ["low_table", "kitchen_base", "bookshelf"]],
	"Kitchen": [["kitchen_sink", "oven", "fridge"], ["kitchen_base", "dishwasher", "kitchen_drawers", "kitchen_tall"]],
	"Bathroom": [["shower", "toilet", "sink"], []],
	"Main bedroom": [["double_bed"], ["wardrobe", "bedside_table", "chest_of_drawers"]],
	"Bedroom": [["bed"], ["wardrobe", "bedside_table", "toy_box"]],
	"Study": [["desk"], ["bookshelf", "chest_of_drawers"]],
	"Laundry": [["washer"], ["dryer", "sink_counter", "water_heater"]],
	"Dining room": [[], ["dressing", "bookshelf"]],
}
const WARE := {"kitchen_base": "kettle", "oven": "hob", "kitchen_drawers": "plates", "dining_table": "table"}
const ADDITIONS := ["Bedroom", "Study", "Laundry", "Dining room", "Bedroom", "Bathroom"]

var _rng := RandomNumberGenerator.new()
var _span: Vector2i
var _entries: Array[Dictionary]
var _doors: Array[Dictionary]

static func generate(size: String, house_seed: int, problems: Array[String] = []) -> HousePlan:
	if not SIZES.has(size):
		return null
	var generator := new()
	generator._rng.seed = house_seed
	var limits: Vector2i = SIZES[size]
	var count := generator._rng.randi_range(limits.x, limits.y)
	return generator._generate(size, house_seed, count, problems)

func _generate(size: String, house_seed: int, count: int, problems: Array[String]) -> HousePlan:
	for attempt in 30:
		_entries.clear()
		_doors.clear()
		if count <= 3:
			_small(count)
		else:
			_wings(count)
		var issue := _prepare_rooms()
		if issue.is_empty():
			var plan := HousePlan.new()
			plan.title = "%s house %d" % [size.capitalize(), house_seed]
			plan.pitched_roof = _rng.randf() < 0.67
			var palette: Array = _pick(PALETTES)
			plan.siding_finish = {"board": palette[0], "edge": palette[1]}
			plan.paint = palette[2]
			plan.roof_finish = _pick(ROOF_PALETTES)
			plan.rooms = _entries.duplicate()
			issue = plan.validation_error()
			if issue.is_empty():
				problems.clear()
				return plan
		if issue not in problems:
			problems.append(issue)
	return null

func _pick(options: Array) -> Variant:
	return options[_rng.randi_range(0, options.size() - 1)]

func _shuffled(values: Array) -> Array:
	var result := values.duplicate()
	for i in range(result.size() - 1, 0, -1):
		var other := _rng.randi_range(0, i)
		var value: Variant = result[i]
		result[i] = result[other]
		result[other] = value
	return result

func _room(title: String, rect: Rect2i) -> int:
	var library: Room
	match title:
		"Kitchen": library = KITCHEN
		"Bathroom": library = BATH
		"Main bedroom": library = MAIN_BED
		"Bedroom": library = BED
		_: library = LIVING
	var room := library.duplicate() as Room
	room.title = title
	room.size = rect.size
	room.front_door = -1
	room.rear_door = -1
	room.door_side = ""
	room.windows = {}
	room.cupboards = {}
	room.radiators = {}
	room.air_conditioners = {}
	room.decor = []
	room.furnishings = []
	room.curtains = title in ["Studio", "Living kitchen", "Living room", "Bedroom", "Main bedroom", "Dining room"]
	_entries.append({"room": room, "at": rect.position})
	return _entries.size() - 1

func _small(count: int) -> void:
	if count == 2 and _rng.randf() < 0.5:
		_span = Vector2i(6, 12)
		var bath_depth := _rng.randi_range(3, 4)
		_room("Studio", Rect2i(0, bath_depth, 6, 12 - bath_depth))
		_connect(_room("Bathroom", Rect2i(0, 0, 6, bath_depth)), 0, "front")
		return
	_span = Vector2i(12, 6 if count == 2 else 12)
	if count == 2:
		var bath_width := _rng.randi_range(3, 4)
		var left := _rng.randf() < 0.5
		_room("Studio", Rect2i(bath_width if left else 0, 0, 12 - bath_width, 6))
		_connect(_room("Bathroom", Rect2i(0 if left else 12 - bath_width, 0, bath_width, 6)),
				0, "right" if left else "left")
		return
	var back := _rng.randi_range(4, 6)
	var split := _rng.randi_range(4, 6)
	var left := _rng.randf() < 0.5
	_room("Living kitchen", Rect2i(0, back, 12, 12 - back))
	_connect(_room("Bathroom", Rect2i(0 if left else 12 - split, 0, split, back)), 0, "front")
	_connect(_room("Main bedroom", Rect2i(split if left else 0, 0, 12 - split, back)), 0, "front")

func _wings(count: int) -> void:
	var rooms: Array = ["Bathroom", "Main bedroom", "Living kitchen"]
	if count >= 5:
		rooms[2] = "Living room"
		rooms.append("Kitchen")
	for i in count - 5:
		rooms.append(ADDITIONS[i])
	rooms = _shuffled(rooms)
	@warning_ignore("integer_division")
	var left_count := rooms.size() / 2
	var right_count := rooms.size() - left_count
	var wide: int = _pick([12, 18])
	var deep := ceili((right_count * 4.0 + _rng.randi_range(0, 3)) / BAY) * BAY
	_span = Vector2i(wide, deep)
	# Hall walls sit between interior post lines. The hall itself has room to walk past any post.
	var hall_left := _rng.randi_range(1, 2) + (0 if wide == 12 else BAY)
	if wide == 12:
		hall_left += 3
	var hall_width := 3
	_room("Entry hall", Rect2i(hall_left, 0, hall_width, deep))
	_wing(rooms.slice(0, left_count), 0, hall_left, "right")
	_wing(rooms.slice(left_count), hall_left + hall_width, wide - hall_left - hall_width, "left")

func _wing(titles: Array, x: int, wide: int, side: String) -> void:
	var start := 0
	var extra := _span.y - 4 * titles.size()
	for i in titles.size():
		var addition := extra if i == titles.size() - 1 else _rng.randi_range(0, mini(extra, 3))
		extra -= addition
		var deep := 4 + addition
		_connect(_room(titles[i], Rect2i(x, start, wide, deep)), 0, side)
		start += deep

func _rect(index: int) -> Rect2i:
	var entry := _entries[index]
	return Rect2i(entry.at, entry.room.size)

func _across(side: String) -> bool:
	return side in ["rear", "front"]

func _wall(rect: Rect2i, side: String) -> int:
	match side:
		"rear": return rect.position.y
		"front": return rect.end.y
		"left": return rect.position.x
	return rect.end.x

func _line(rect: Rect2i, side: String) -> int:
	return rect.position.x if _across(side) else rect.position.y

func _length(rect: Rect2i, side: String) -> int:
	return rect.size.x if _across(side) else rect.size.y

func _opposite(side: String) -> String:
	return SIDES[(SIDES.find(side) + 2) % SIDES.size()]

func _outside(rect: Rect2i, side: String) -> bool:
	var wall := _wall(rect, side)
	return wall == 0 or wall == (_span.y if _across(side) else _span.x)

func _connect(child: int, parent: int, side: String) -> void:
	var rect := _rect(child)
	var next := _rect(parent)
	var start := maxi(_line(rect, side), _line(next, side))
	var end := mini(_line(rect, side) + _length(rect, side), _line(next, side) + _length(next, side))
	var positions: Array[float] = []
	for cm in range(start * 100 + 50, end * 100 - HousePlan.DOOR - 49, 25):
		var offset := cm % (BAY * 100)
		if _wall(rect, side) % BAY != 0 or (offset >= 30 and offset + HousePlan.DOOR <= BAY * 100 - 30):
			positions.append(cm * 0.01)
	if positions.is_empty():
		return
	var along: float = _pick(positions)
	var room: Room = _entries[child].room
	room.door_side = side
	room.door_at = along - _line(rect, side)
	_doors.append({"rooms": [child, parent], "side": side, "along": along, "width": DOOR_WIDTH})

func _front() -> bool:
	var rect := _rect(0)
	var positions: Array[int] = []
	for metre in range(rect.position.x, rect.end.x - 1):
		if metre % BAY + 2 <= BAY:
			positions.append(metre)
	if positions.is_empty():
		return false
	var along := positions[0]
	# Centre the entry in the hall, with larger houses free to vary the door position.
	if _entries.size() <= 3:
		along = _pick(positions)
	else:
		positions.sort_custom(func(a: int, b: int) -> bool:
			return absf(a + 1 - Rect2(rect).get_center().x) < absf(b + 1 - Rect2(rect).get_center().x))
		along = positions[0]
	var room: Room = _entries[0].room
	room.front_door = along - rect.position.x
	_doors.append({"rooms": [0], "side": "front", "along": float(along), "width": 2.0})
	return true

func _prepare_rooms() -> String:
	if _doors.size() != _entries.size() - 1:
		return "Could not connect all rooms"
	if not _front():
		return "Could not fit the front door"
	if not _front_windows():
		return "Could not fit windows on the front"
	for i in _entries.size():
		var resident: Room = _entries[i].room
		var rect := _rect(i)
		if resident.windows.is_empty():
			if not _add_required_window(resident, rect):
				return "Could not fit a window in %s" % resident.title
		var use := _space(i, rect)
		var missing := _furnish(resident, rect, use)
		if not missing.is_empty():
			return "%s in %s (%d × %d m)" % [missing, resident.title, rect.size.x, rect.size.y]
		_add_optional_windows(resident, rect, use.items)
	return ""

# Rectangle at the side of a room running from a position on the wall into the room.
func _against(rect: Rect2i, side: String, along: float, width: float, reach: float) -> Rect2:
	var wall := float(_wall(rect, side))
	match side:
		"rear": return Rect2(along, wall, width, reach)
		"left": return Rect2(wall, along, reach, width)
		"front": return Rect2(along, wall - reach, width, reach)
	return Rect2(wall - reach, along, reach, width)

func _space(index: int, rect: Rect2i) -> Dictionary:
	var clear: Array[Rect2] = []
	var points: Array[Vector2] = []
	var posts: Array[Rect2] = []
	var glazing: Array[Rect2] = []
	var room: Room = _entries[index].room
	for side: String in room.windows:
		for metre: int in room.windows[side]:
			glazing.append(_window_space(rect, side, metre))
	for door: Dictionary in _doors:
		var member: int = door.rooms.find(index)
		if member < 0:
			continue
		var side := _opposite(door.side) if member == 1 else String(door.side)
		clear.append(_against(rect, side, door.along - 0.17, door.width + 0.34, 1.65))
		points.append(_against(rect, side, door.along, door.width, 0.95).get_center())
	for x in range(BAY, _span.x, BAY):
		for z in range(BAY, _span.y, BAY):
			var post := Rect2(x - 0.18, z - 0.18, 0.36, 0.36)
			if post.intersects(Rect2(rect)):
				posts.append(post)
	return {"items": [], "clear": clear, "points": points, "posts": posts, "glazing": glazing}

func _furnish(room: Room, rect: Rect2i, use: Dictionary) -> String:
	var contents: Array = CONTENTS[room.title]
	var kitchen := ["kitchen_sink", "oven", "fridge"]
	var grouped: bool = "kitchen_sink" in contents[0] and _kitchen_run(kitchen, room, rect, use)
	if room.title == "Dining room" and not _dining(room, rect, use):
		return "dining set"
	for key: String in contents[0]:
		if grouped and key in kitchen:
			continue
		if not _place(key, room, rect, use):
			return key
	for key: String in contents[1]:
		_place(key, room, rect, use)
	if room.title in ["Kitchen", "Living kitchen", "Studio"]:
		_dining(room, rect, use)
	return ""

func _kitchen_run(keys: Array, room: Room, rect: Rect2i, use: Dictionary) -> bool:
	const GAP := 0.16
	for side: String in _shuffled(SIDES):
		var turn := SIDES.find(side)
		var total := 0.0
		for key: String in keys:
			var box := footprint(key, Vector2.ZERO, turn)
			total += (box.size.x if _across(side) else box.size.y) + GAP
		for start in range(3, floori((_length(rect, side) - total) * 10), 3):
			var along := _line(rect, side) + start * 0.1
			var first: int = use.items.size()
			for key: String in keys:
				var bound := footprint(key, Vector2.ZERO, turn)
				if not _place_by_wall(key, side, along, room, rect, use):
					break
				along += (bound.size.x if _across(side) else bound.size.y) + GAP
			if use.items.size() == first + keys.size():
				return true
			use.items.resize(first)
			room.furnishings.resize(first)
	return false

func _place(key: String, room: Room, rect: Rect2i, use: Dictionary) -> bool:
	if key == "low_table":
		for item: Dictionary in use.items:
			if item.key == "sofa":
				var face: Vector2 = item.face
				var depth: float = item.box.size.dot(face.abs())
				var centre: Vector2 = item.box.get_center() + face * (depth * 0.5 + 1.2)
				if _accept(key, centre, SIDES.find(item.side), face, room, rect, use, 0.65):
					return true
				break
	var sides := _shuffled(SIDES)
	if room.title == "Entry hall":
		sides = ["rear", "front", "left", "right"]
	for side: String in sides:
		var turn := SIDES.find(side)
		var bound := footprint(key, Vector2.ZERO, turn)
		var length := _length(rect, side)
		var start := _line(rect, side)
		var width := bound.size.x if _across(side) else bound.size.y
		var proposals: Array[float] = []
		for step in range(3, floori((length - width - 0.25) * 10) + 1, 2):
			proposals.append(start + step * 0.1)
		for along: float in _shuffled(proposals):
			if _place_by_wall(key, side, along, room, rect, use):
				return true
	return false

func _place_by_wall(key: String, side: String, along: float, room: Room, rect: Rect2i, use: Dictionary) -> bool:
	var turn := SIDES.find(side)
	var bound := footprint(key, Vector2.ZERO, turn)
	var width := bound.size.x if _across(side) else bound.size.y
	var deep := bound.size.y if _across(side) else bound.size.x
	var placed := _against(rect, side, along, width, EDGE + deep)
	var pos := placed.end - bound.size if side in ["rear", "left"] else placed.position
	var anchor := (pos - bound.position).snapped(Vector2.ONE * 0.1)
	return _accept(key, anchor, turn, _inward(turn), room, rect, use, 0.75)

func _dining(room: Room, rect: Rect2i, use: Dictionary) -> bool:
	var middle := Rect2(rect).get_center()
	var options := [middle, middle + Vector2(0, -1), middle + Vector2(0, 1),
		middle + Vector2(1, 0), middle + Vector2(-1, 0)]
	for at: Vector2 in options:
		for turn in [0, 1]:
			var face := _inward(turn)
			var sideways := Vector2(-face.y, face.x)
			var first: int = use.items.size()
			if not _accept("dining_table", at, turn, sideways, room, rect, use, 0.7):
				continue
			for sign_value: int in [-1, 1]:
				_accept("chair", at + face * 0.95 * sign_value, (turn + (2 if sign_value > 0 else 0)) % 4,
						face * sign_value, room, rect, use, 0.55)
			if use.items.size() > first + 1:
				return true
			use.items.resize(first)
			room.furnishings.resize(first)
	return false

func _inward(turn: int) -> Vector2:
	return [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT][turn]

static func footprint(key: String, at: Vector2, turn: int) -> Rect2:
	var pose := Transform3D(Basis(Vector3.UP, turn * PI / 2), Vector3(at.x, 0, at.y))
	var box := pose * Devices.bounds(key)
	return Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))

func _accept(key: String, at: Vector2, turn: int, face: Vector2, room: Room,
		rect: Rect2i, use: Dictionary, service: float) -> bool:
	at = at.snapped(Vector2.ONE * 0.1)
	var box := footprint(key, at, turn)
	# Make sure snapping to the plot's 10 cm grid cannot push anything through the lining.
	if not Rect2(rect).grow(-0.175).encloses(box):
		return false
	var access := box.expand(box.get_center() + face * (box.size.dot(face.abs()) * 0.5 + service))
	if not Rect2(rect).grow(-0.05).encloses(access):
		return false
	for item: Dictionary in use.items:
		if item.box.grow(0.08).intersects(box) or item.box.intersects(access) or item.access.intersects(box):
			return false
	for clear: Rect2 in use.clear:
		if clear.intersects(box):
			return false
	if not use.glazing.is_empty() and Devices.bounds(key).end.y > WINDOW_SILL_CLEAR:
		for window: Rect2 in use.glazing:
			if window.intersects(box):
				return false
	for post: Rect2 in use.posts:
		if post.intersects(access):
			return false
	use.items.append({"key": key, "box": box, "access": access, "side": SIDES[turn], "face": face, "service": service})
	if not _walkable(rect, use):
		use.items.pop_back()
		return false
	var row: Array = [key, at - Rect2(rect).get_center(), turn]
	if WARE.has(key):
		row.append(WARE[key])
	room.furnishings.append(row)
	return true

# A standing player must be able to get from every doorway to a working face.
# The expanded rectangles represent player radius, including beside the steel posts.
func _walkable(rect: Rect2i, use: Dictionary) -> bool:
	const GRID := 0.25
	const RADIUS := 0.34
	var limits := Vector2i(Vector2(rect.size) / GRID)
	var obstacles: Array = use.posts.duplicate()
	var goals: Array = use.points.duplicate()
	for item: Dictionary in use.items:
		obstacles.append(item.box)
		if item.service > 0:
			var face: Vector2 = item.face
			var edge: float = item.access.size.dot(face.abs()) * 0.5
			goals.append(item.access.get_center() + face * (edge - 0.13))
	var targets := {}
	for point: Vector2 in goals:
		var cell := Vector2i((point - Vector2(rect.position)) / GRID)
		targets[cell] = true
	var queue: Array[Vector2i] = [targets.keys()[0]]
	var seen := {queue[0]: true}
	var next := 0
	while next < queue.size() and not targets.is_empty():
		var cell := queue[next]
		next += 1
		var point := Vector2(rect.position) + (Vector2(cell) + Vector2.ONE * 0.5) * GRID
		if not Rect2(rect).grow(-RADIUS).has_point(point):
			continue
		if obstacles.any(func(box: Rect2) -> bool: return box.grow(RADIUS).has_point(point)):
			continue
		targets.erase(cell)
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var neighbour := cell + step
			if not seen.has(neighbour) and Rect2i(Vector2i.ZERO, limits).has_point(neighbour):
				seen[neighbour] = true
				queue.append(neighbour)
	return targets.is_empty()

# Plan the facade as one wall. Where possible, put a window on either side of the entrance.
func _front_windows() -> bool:
	var positions := {}
	for index in _entries.size():
		var rect := _rect(index)
		for metre: int in _window_slots(rect, "front"):
			positions[rect.position.x + metre] = index
	var door: Dictionary = _doors[-1]
	var centre: float = door.along + door.width * 0.5
	var selected: Array[int] = []
	for left: bool in [true, false]:
		var target := (centre if left else _span.x + centre) * 0.5
		var best := _front_slot(positions, selected, target, centre, -1 if left else 1)
		if best >= 0:
			selected.append(best)
	var minimum := 1 if _span.x == BAY else 2
	while selected.size() < minimum:
		var best := _front_slot(positions, selected, _span.x * 0.5, centre, 0)
		if best < 0:
			return false
		selected.append(best)
	for slot: int in selected:
		var index: int = positions[slot]
		_add_window(_entries[index].room, "front", slot - _rect(index).position.x)
	return true

func _front_slot(positions: Dictionary, selected: Array[int], target: float, door: float, side: int) -> int:
	var best := -1
	var score := INF
	for slot: int in positions:
		var middle := slot + 0.5
		if side != 0 and (middle - door) * side < 0:
			continue
		if selected.any(func(other: int) -> bool: return absi(other - slot) < 2):
			continue
		# Prefer a window clear of the two porch posts beside the entrance.
		var near_porch := absf(absf(middle - door) - BuildingBlueprint.Porch.NEAR) < 0.5
		var distance := absf(middle - target) + (4.0 if near_porch else 0.0)
		if distance < score:
			best = slot
			score = distance
	return best

func _add_required_window(room: Room, rect: Rect2i) -> bool:
	for side: String in _shuffled(SIDES):
		var choices := _window_slots(rect, side)
		if not choices.is_empty():
			_add_window(room, side, _pick(choices))
			return true
	return false

func _add_optional_windows(room: Room, rect: Rect2i, furniture: Array) -> void:
	var present := 0
	for slots: Array in room.windows.values():
		present += slots.size()
	var goal := 1 if room.title in SINGLE_WINDOW_ROOMS else _rng.randi_range(1, 2 if rect.get_area() < 36 else 3)
	for side: String in _shuffled(["rear", "left", "right"]):
		if present >= goal:
			break
		var choices := _window_slots(rect, side)
		for metre: int in _shuffled(choices):
			var chosen: Array = room.windows.get(side, [])
			if chosen.any(func(other: int) -> bool: return absi(other - metre) < 2):
				continue
			var clearance := _window_space(rect, side, metre)
			if furniture.any(func(item: Dictionary) -> bool:
				return item.box.intersects(clearance) and Devices.bounds(item.key).end.y > WINDOW_SILL_CLEAR):
				continue
			_add_window(room, side, metre)
			present += 1
			if present >= goal:
				break

func _window_slots(rect: Rect2i, side: String) -> Array[int]:
	var result: Array[int] = []
	var near_posts: Array[int] = []
	if not _outside(rect, side):
		return result
	var door: Dictionary = _doors[-1]
	for metre in range(1, _length(rect, side) - 1):
		var slot := _line(rect, side) + metre
		if side == "front" and slot >= door.along and slot < door.along + door.width:
			continue
		# Prefer an interior metre of a bay. A 70 cm aperture still clears a
		# 24 cm post when it occupies the metre next to one.
		if slot % BAY in [0, BAY - 1]:
			near_posts.append(metre)
		else:
			result.append(metre)
	return near_posts if result.is_empty() else result

func _window_space(rect: Rect2i, side: String, metre: int) -> Rect2:
	return _against(rect, side, _line(rect, side) + metre + 0.04, 0.92, 0.65)

func _add_window(room: Room, side: String, metre: int) -> void:
	room.windows[side] = room.windows.get(side, []) + [metre]

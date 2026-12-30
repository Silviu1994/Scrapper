extends RefCounted

# What stays in the truck from one job to the next: the ingots and the components on the two racks. A kept
# component has no appliance or car around it any more. It is made straight from its library, by the
# library's key, and is an ordinary loose part whose fasteners are all out. One that an appliance builds to
# its own size is made from that appliance's recipe instead, so it stays as it was.
const Slots := preload("res://scripts/factory/workshop_slots.gd")
const Appliances := preload("res://data/objects/standard_components.tres")
const Vehicles := preload("res://data/vehicles/vehicle_parts.tres")
const ModuleArt := preload("res://scripts/salvage/device_module_art.gd")
const CarArt := preload("res://scripts/vehicles/car_art.gd")
const JobRule := preload("res://scripts/factory/job_rule.gd")
# How many of the roomiest parts are tried left out one at a time, before searching by halves.
const ONE_BY_ONE := 6

# The library key of a part, whichever library it came from.
static func kind_of(spec: Dictionary) -> String:
	return spec.get("module", spec.get("vehicle_part", ""))

static func title_of(kind: String) -> String:
	for library: Resource in [Appliances, Vehicles]:
		if library.components.has(kind):
			return library.components[kind].definition.title
	return kind

# The catalog entry of a loose component, or an empty one for a kind no library keeps whole. "made_for" is
# the appliance that built this one to its own size.
static func spec_for(kind: String, id: String, made_for := "") -> Dictionary:
	if made_for:
		var made := _made(kind, id, made_for)
		if not made.is_empty():
			return made
	var vehicle: bool = Vehicles.components.has(kind)
	var library: Resource = Vehicles if vehicle else Appliances
	if not library.components.has(kind):
		return {}
	var part: Dictionary = library.component(kind)
	if not Slots.accepts(part):
		return {}
	var size: Vector3 = part.size
	var points: PackedVector2Array = part.points
	var turn: Vector3 = part.get("drawn", Vector3.ZERO)
	var basis := Basis.from_euler(turn * (PI / 180.0))
	var connections: Array[String] = []
	for i in points.size():
		connections.append(part.connection)
	var spec := {"object_id": id.get_slice("/", 0), "object_title": "Kept", "map_symbol": "kept", "kept": true,
		"origin": Vector3.ZERO, "object_basis": Basis.IDENTITY, "art": CarArt if vehicle else ModuleArt,
		"weathered": true, "key": kind, "title": part.title, "kind": part.kind, "center": Vector3.ZERO,
		"basis": basis, "size": size, "approach": basis.z, "release": Vector3.ZERO, "requires": [],
		"points": points, "bolts": points.size(), "connections": connections,
		"hardware": library.hardware[part.connection], "recovery": part.recovery,
		"metal": int(part.get("scrap", 0)), "electronics": int(part.get("electronics", 0))}
	spec["vehicle_part" if vehicle else "module"] = kind
	var fitted := Slots.standard_size(spec)
	if not fitted.is_equal_approx(size):
		# The drawing keeps its own size and is stretched, as on the mounted part.
		var stretched := points.duplicate()
		for i in stretched.size():
			stretched[i] *= Vector2(fitted.x / size.x, fitted.y / size.y)
		spec.source_size = size
		spec.source_points = points
		spec.size = fitted
		spec.points = stretched
	return spec

static func _made(kind: String, id: String, made_for: String) -> Dictionary:
	var path := "res://data/objects/%s.tres" % made_for
	var recipe := load(path) as ModularObject if ResourceLoader.exists(path) else null
	if recipe == null:
		return {}
	var mounted := {}
	recipe.mount(mounted, "kept", Vector3.ZERO, 0.0)
	for part: Dictionary in mounted.values():
		if part.get("made_for", "") == made_for and part.module == kind and Slots.accepts(part):
			return part.merged({"object_id": id.get_slice("/", 0), "object_title": "Kept", "map_symbol": "kept",
				"kept": true, "origin": Vector3.ZERO, "object_basis": Basis.IDENTITY, "center": Vector3.ZERO,
				"release": Vector3.ZERO, "requires": []}, true)
	return {}

# What the save holds of one component: its kind, its place on the rack and, for one built to an
# appliance's own size, which appliance.
static func _entry(spec: Dictionary, place: Array) -> Dictionary:
	var entry := {"kind": kind_of(spec), "place": place}
	if spec.has("made_for"):
		entry.from = spec.made_for
	return entry

# Where the kept components go: index to [spec, place]. Those whose saved place is still good are put there
# first, so that one without a place never takes another's. The rest take what is free. A kind no library
# has, or one there is no room for, is left out.
static func _arrange(entries: Array[Dictionary]) -> Dictionary:
	var taken := {}
	var catalog := {}
	var found := {}
	var waiting := []
	for i in entries.size():
		var spec := spec_for(entries[i].kind, "kept_%d/%s" % [i, entries[i].kind], entries[i].get("from", ""))
		if spec.is_empty():
			continue
		var place: Variant = _checked(entries[i].place, Slots.size_of(spec), taken, catalog)
		if place == null:
			waiting.append([i, spec])
			continue
		taken[str(i)] = place
		catalog[str(i)] = spec
		found[i] = [spec, place]
	for pair: Array in waiting:
		var place := _free_place(taken, catalog, Slots.size_of(pair[1]))
		if place.is_empty():
			continue
		taken[str(pair[0])] = place
		catalog[str(pair[0])] = pair[1]
		found[pair[0]] = [pair[1], place]
	return found

# Brings what was kept aboard, before the place is built. A part that can't be put on the rack, for want
# of room or because no library has its kind, stays in the save with no place.
static func restore(line: ScrapLine, save: SolSave) -> void:
	line.set_iron(save.iron)
	var found := _arrange(save.components)
	for i in save.components.size():
		var entry := save.components[i]
		entry.place = []
		if not found.has(i):
			continue
		var id := "kept_%d/%s" % [i, entry.kind]
		entry.place = found[i][1]
		line.catalog[id] = found[i][0]
		line.own_loose(id, entry.place)

# What leaves a finished job: the parts rack, a component in the hands, and what was kept without a place.
static func components(line: ScrapLine, save: SolSave) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for entry: Dictionary in save.components:
		if entry.place.is_empty():
			kept.append(entry.duplicate())
	for id: String in line.racked_parts:
		kept.append(_entry(line.catalog[id], line.racked_parts[id]))
	if line.held and line.is_valuable(line.held):
		var place := _free_place(line.racked_parts, line.catalog, Slots.size_of(line.catalog[line.held]))
		if not place.is_empty():
			kept.append(_entry(line.catalog[line.held], place))
	return kept

# A component in the hands that comes along goes to the place the save gave it, so the line and the save agree
# while the truck still stands there.
static func rack_held(line: ScrapLine, town: ScrapTown) -> void:
	var id := line.held
	if not id or not line.is_valuable(id):
		return
	var place := _free_place(line.racked_parts, line.catalog, Slots.size_of(line.catalog[id]))
	if place.is_empty():
		return
	line.racked_parts[id] = place
	line.held = ""
	town.place_on_rack(town.parts[id])

# The title of a component in the hands that the rack has no room left for, or nothing.
static func left_in_hand(line: ScrapLine) -> String:
	if not line.held or not line.is_valuable(line.held):
		return ""
	var size := Slots.size_of(line.catalog[line.held])
	return "" if _free_place(line.racked_parts, line.catalog, size) else line.catalog[line.held].title

# The components brought from earlier jobs that don't lie on the rack, nor come along in the hands: on the
# ground, on the cart or built into something. FINISH leaves them behind. One in the hands that the rack has
# no room for is left_in_hand's.
static func left_behind(line: ScrapLine) -> PackedStringArray:
	var titles := PackedStringArray()
	for id: String in line.catalog:
		if line.catalog[id].get("kept", false) and id != line.held and not line.racked_parts.has(id):
			titles.append(line.catalog[id].title)
	return titles

# What a job at this place asks for: every component there, or only as many as the rack can take. Kept
# parts Sol has no price for can't be sold, so their room is never asked for. The board and the job there
# both get their numbers here.
static func asked_job(save: SolSave, catalog: Dictionary, share: float) -> Dictionary:
	var unsold: Array[Dictionary] = []
	var arranged := _arrange(save.components)
	for i: int in arranged:
		var entry := save.components[i]
		if SolSave.price_of(entry.kind) <= 0:
			unsold.append(entry.merged({"place": arranged[i][1]}, true))
	return JobRule.only(JobRule.tally(catalog, share), catalog, _most(unsold, catalog, _packing_order(catalog)))

# Why a job can't be taken with what is kept, or nothing. "job" is what asked_job gave for this catalog.
static func refusal(save: SolSave, job: Dictionary, catalog: Dictionary) -> String:
	# "Sell first" is said only where there is something to sell.
	var capacity := ScrapLine.SETTINGS.iron_capacity
	if job.minimum_iron > 0 and save.iron > 0 and save.iron + job.minimum_iron > capacity:
		var room := maxi(0, capacity - save.iron)
		var left := "Room for %d more ingot%s" % [room, "" if room == 1 else "s"] if room else "No room for more ingots"
		return "%s, this job needs %d. Sell first." % [left, job.minimum_iron]
	# What has no price fits beside what is asked, so only what can be sold is ever in the way.
	if _pack(save.components, catalog, job.parts).size() == job.parts.size():
		return ""
	return "No room on the rack for this job's %d components. Sell first." % job.components

# Takes off the racks what the save no longer holds, after a sale.
static func sold(line: ScrapLine, town: ScrapTown, save: SolSave) -> void:
	var left := []
	for entry: Dictionary in save.components:
		if not entry.place.is_empty():
			left.append(_mark(entry.kind, entry.place))
	for id: String in line.racked_parts.keys():
		var mark := _mark(kind_of(line.catalog[id]), line.racked_parts[id])
		if mark in left:
			left.erase(mark)
		else:
			town.discard(id)
	line.set_iron(save.iron)

static func _mark(kind: String, place: Array) -> String:
	return "%s %d %d %d" % [kind, place[0], place[1], place[2]]

# The place's components as a player would pack them: those that go on the fewest shelves first, and of
# those the largest.
static func _packing_order(catalog: Dictionary) -> Array:
	var waiting := catalog.keys().filter(func(id: String) -> bool:
		return Slots.accepts(catalog[id]) and not catalog[id].get("kept", false))
	waiting.sort_custom(func(a: String, b: String) -> bool:
		var first := _rows(catalog[a])
		var second := _rows(catalog[b])
		return first < second or first == second and _bulk(catalog[a]) > _bulk(catalog[b]))
	return waiting

# All of the order if it packs. If not, the parts that take the most shelf are left out, as few as let all
# the rest pack. Passing over each part that finds no place is kept where it asks for more.
static func _most(kept: Array[Dictionary], place_catalog: Dictionary, order: Array) -> Array:
	var passed_over := _pack(kept, place_catalog, order)
	if passed_over.size() == order.size():
		return passed_over
	var roomiest := order.duplicate()
	roomiest.sort_custom(func(a: String, b: String) -> bool:
		var first := _floor(place_catalog[a])
		var second := _floor(place_catalog[b])
		return first > second or first == second and _bulk(place_catalog[a]) > _bulk(place_catalog[b]))
	var best := []
	# This many left out is known not to pack, and that many does.
	var low := 0
	var high := order.size()
	while high - low > 1:
		# A few are tried one by one, as a packing can fail with one part more left out. Then by halves.
		@warning_ignore("integer_division")
		var count := low + 1 if low < ONE_BY_ONE else (low + high) / 2
		var left_out := {}
		for id: String in roomiest.slice(0, count):
			left_out[id] = true
		var rest := order.filter(func(id: String) -> bool: return not left_out.has(id))
		var packed := _pack(kept, place_catalog, rest, true)
		if packed.size() == rest.size():
			high = count
			best = packed
		else:
			low = count
	return passed_over if passed_over.size() > best.size() else best

# The kept parts where they lie, then these of the place's, in turn. The ids of those that found a place,
# up to the first that found none where all are wanted.
static func _pack(kept: Array[Dictionary], place_catalog: Dictionary, order: Array, all := false) -> Array:
	var shelves := _shelves({}, {})
	for pair: Array in _arrange(kept).values():
		_fill(shelves, pair[1], Slots.size_of(pair[0]))
	var packed := []
	# The rack only fills, so a size that found no place finds none later.
	var full := {}
	for id: String in order:
		var size := Slots.size_of(place_catalog[id])
		var place: Array = [] if full.has(size) else _first_free(shelves, size)
		if place.is_empty():
			if all:
				break
			full[size] = true
			continue
		_fill(shelves, place, size)
		packed.append(id)
	return packed

static func _rows(spec: Dictionary) -> int:
	var size := Slots.size_of(spec)
	return range(Slots.HEIGHTS.size()).filter(func(row: int) -> bool: return Slots.fits(size, row)).size()

# The shelf a part covers, in units.
static func _floor(spec: Dictionary) -> int:
	var size := Slots.size_of(spec)
	return Slots.span(size) * _deep(size)

static func _deep(size: Vector3) -> int:
	return ceili(size.z / Slots.UNIT - 0.0001)

static func _bulk(spec: Dictionary) -> float:
	var size := Slots.size_of(spec)
	return size.x * size.y * size.z

# A saved place with whole numbers, if the part still fits there. Null where it doesn't.
static func _checked(saved: Array, size: Vector3, taken: Dictionary, catalog: Dictionary) -> Variant:
	if saved.size() < 3 or not saved.slice(0, 3).all(func(n: Variant) -> bool: return n is float or n is int):
		return null
	var place := [int(saved[0]), int(saved[1]), int(saved[2]), "unit"]
	if (place[0] < 0 or place[0] >= Slots.HEIGHTS.size() or not Slots.fits(size, place[0])
			or place[1] < 0 or place[1] + Slots.span(size) > Slots.COLUMNS
			or place[2] < 0 or place[2] > Slots.max_depth(place[0], size)):
		return null
	var mine := Slots._footprint(place, size)
	for id: String in taken:
		if taken[id][0] == place[0] and mine.intersects(Slots._footprint(taken[id], Slots.size_of(catalog[id]))):
			return null
	return place

# The first free place from the bottom shelf up, or an empty array.
static func _free_place(taken: Dictionary, catalog: Dictionary, size: Vector3) -> Array:
	return _first_free(_shelves(taken, catalog), size)

# The shelves in whole units: on each, one mask of the taken columns for every unit of depth.
static func _shelves(taken: Dictionary, catalog: Dictionary) -> Array:
	var shelves := []
	for row in Slots.HEIGHTS.size():
		var lines := []
		lines.resize(Slots.BOTTOM_UNITS)
		lines.fill(0)
		shelves.append(lines)
	for id: String in taken:
		_fill(shelves, taken[id], Slots.size_of(catalog[id]))
	return shelves

static func _fill(shelves: Array, place: Array, size: Vector3) -> void:
	var mask := ((1 << Slots.span(size)) - 1) << int(place[1])
	for depth in range(place[2], place[2] + _deep(size)):
		shelves[place[0]][depth] |= mask

# The place Slots.nearest gives at a shelf's front left, found from the masks, which is far quicker.
static func _first_free(shelves: Array, size: Vector3) -> Array:
	var width := Slots.span(size)
	var mask := (1 << width) - 1
	for row in Slots.HEIGHTS.size():
		if not Slots.fits(size, row):
			continue
		var best := []
		var nearest := Slots.COLUMNS + Slots.BOTTOM_UNITS
		for depth in Slots.max_depth(row, size) + 1:
			var blocked := 0
			for line in range(depth, depth + _deep(size)):
				blocked |= shelves[row][line]
			for column in mini(Slots.COLUMNS - width + 1, nearest - depth):
				if not blocked & (mask << column):
					best = [row, column, depth, "unit"]
					nearest = column + depth
					break
		if best:
			return best
	return []

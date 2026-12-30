extends RefCounted

# Does every bolt of a vehicle go into something, and does every part rest on something? Both hold in
# any order the recipe allows: what a bolt or a part relies on must be unable to leave before it.
const CarArt := preload("res://scripts/vehicles/car_art.gd")
const START := 0.04 # A head sits no further than this from what it is turned into.
const GAP := 0.012 # Air a bolt may cross from one part into the next.
const LONG := 0.56 # The longest bolt, through a traction motor or a wheel guard.
const NEAR := 0.006 # Two parts this close rest on each other.

# World boxes of every part of the vehicle still in place, by catalog id.
static func solids(line: ScrapLine, object_id: String) -> Dictionary:
	var result := {}
	for id: String in line.catalog:
		var spec: Dictionary = line.catalog[id]
		if spec.object_id != object_id or line.detached(id):
			continue
		var pose := Transform3D(spec.basis, spec.center)
		result[id] = CarArt.part_sections(spec).map(func(box: AABB) -> AABB: return pose * box)
	return result

# Everything that has to be off before this part can leave, directly or not.
static func _before(line: ScrapLine, id: String, cache: Dictionary) -> Dictionary:
	if not cache.has(id):
		var all := {}
		cache[id] = all
		for other: String in line.catalog[id].requires:
			all[other] = true
			all.merge(_before(line, other, cache))
	return cache[id]

static func _inside(boxes: Array, point: Vector3) -> bool:
	return boxes.any(func(box: AABB) -> bool: return box.grow(0.003).has_point(point))

# True when a bolt from `head` along `into` passes through both parts without crossing open air.
static func _joins(head: Vector3, into: Vector3, own: Array, other: Array) -> bool:
	var reached := -1.0
	var through := false
	var found := false
	var depth := -0.02
	while depth <= LONG:
		var point := head + into * depth
		var mine := _inside(own, point)
		var theirs := _inside(other, point)
		if mine or theirs:
			if reached < 0.0 and depth > START:
				return false
			if reached >= 0.0 and depth - reached > GAP:
				break
			reached = depth
			through = through or mine
			found = found or theirs
		depth += 0.004
	return through and found

# "part number" of every fastener that goes into nothing that is sure to be there. The chassis
# halves rest on the lift and are spliced to each other, whichever of them leaves first.
static func loose_bolts(line: ScrapLine, parts: Dictionary, object_id: String) -> Array[String]:
	var all := solids(line, object_id)
	var cache := {}
	var result: Array[String] = []
	for id: String in all:
		var part: ScrapComponent = parts[id]
		for i in part.bolts.size():
			var head: Node3D = part.bolts[i]
			var into := -head.global_basis.z.normalized()
			var held := all.keys().any(func(other: String) -> bool:
				if other == id:
					return false
				var lasts: bool = _before(line, other, cache).has(id) or (
						line.catalog[id].get("carried", false) and line.catalog[other].get("carried", false))
				return lasts and _joins(head.global_position, into, all[id], all[other]))
			if not held:
				result.append("%s %d" % [line.catalog[id].key, i + 1])
	result.sort()
	return result

static func _touch(ours: Array, theirs: Array) -> bool:
	return ours.any(func(a: AABB) -> bool:
		return theirs.any(func(b: AABB) -> bool: return a.grow(NEAR).intersects(b)))

# Parts that no chain of touching parts ties to what the lift carries. With `sure`, only supports
# that cannot leave first count, so the answer stands for every order.
static func unheld(line: ScrapLine, object_id: String, sure := true) -> Array[String]:
	var all := solids(line, object_id)
	var cache := {}
	var held := all.keys().filter(func(id: String) -> bool: return line.catalog[id].get("carried", false))
	var more := true
	while more:
		more = false
		for id: String in all:
			if id in held:
				continue
			if held.any(func(other: String) -> bool:
					return (not sure or _before(line, other, cache).has(id)) and _touch(all[id], all[other])):
				held.append(id)
				more = true
	var result: Array[String] = []
	for id: String in all:
		if id not in held:
			result.append(line.catalog[id].key)
	result.sort()
	return result

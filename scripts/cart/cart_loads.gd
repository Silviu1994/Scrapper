extends RefCounted

# What may go on the cart, and where each load lies. A load is judged by the size of its loose form,
# here and nowhere else, and is never turned on edge, squeezed or scaled. Cart coordinates: +Y up,
# the handle at z = 0 and the front towards -Z.
const Art := preload("res://scripts/cart/cart_art.gd")
const DECK := "deck"
const BIN := "bin"
const BULK := "bulk" # A thick single part: it lies along the deck, alone on it.
const THIN := 0.07 # A sheet is no thicker than this,
const BROAD := 0.12 # and covers more than this many square metres.
const SMALL := Vector2(0.44, 0.56) # A part for the bin: its narrow and long side at most.
const SMALL_HIGH := 0.42
const FLAT_HIGH := 0.31 # A flat load is no higher than this. It may be any length,
const WIDEST := 2.05 # and this wide, lying across the deck.
const CHUNK := Vector2(0.75, 1.06) # A thicker part still goes on the deck if no broader than this,
const CHUNK_HIGH := 0.66 # and no higher than this.
const GAP := 0.012 # Between two stacked loads, so each can be seen and aimed at.

# "deck", "bin", "bulk", or nothing for a load too wide for this cart. Any length will do.
static func place_for(size: Vector3) -> String:
	var narrow := minf(size.x, size.z)
	var long := maxf(size.x, size.z)
	var sheet := size.y <= THIN and narrow * long > BROAD
	if not sheet and narrow <= SMALL.x and long <= SMALL.y and size.y <= SMALL_HIGH:
		return BIN
	if narrow > WIDEST:
		return ""
	if size.y <= FLAT_HIGH or (narrow <= CHUNK.x and long <= CHUNK.y and size.y <= CHUNK_HIGH):
		return DECK
	return BULK

static func fits_behind(size: Vector3, workshop: WorkshopSize, taken: float) -> bool:
	return taken + maxf(size.x, size.z) <= Art.deck_area(workshop).size.y + ALONG

# Where a bulky part lies: along the cart, or from the bin forward if longer than the deck.
static func lie(size: Vector3, workshop: WorkshopSize, taken := 0.0) -> Dictionary:
	var area := Art.deck_area(workshop)
	var turned := size.x > size.z
	var extent := Vector3(minf(size.x, size.z), size.y, maxf(size.x, size.z))
	var z := area.get_center().y
	if workshop.cart_appliances > 1 or extent.z > area.size.y:
		z = area.end.y - taken - extent.z * 0.5
	var middle := Vector3(0, Art.DECK_TOP + size.y * 0.5, z)
	return {"pose": Transform3D(Basis(Vector3.UP, PI / 2) if turned else Basis.IDENTITY, middle),
			"box": AABB(middle - extent * 0.5, extent)}

const ACROSS := 0.2 # A whole appliance may overhang this much across, shared by both sides,
const ALONG := 0.3 # and this much past the front.

# Where a whole appliance stands: {"pose", "box"}, or nothing if it is too big. `bounds` is its box
# around its own origin, `facing` how it was carried, seen from the cart, and `taken` the length of
# deck already used from the bin forward. It is turned square to the deck, and a quarter more if
# only that way fits.
static func stand(bounds: AABB, facing: Basis, workshop: WorkshopSize, taken := 0.0) -> Dictionary:
	var area := Art.deck_area(workshop)
	var front := facing.z
	var yaw := snappedf(atan2(front.x, front.z), PI / 2)
	for more: float in [0.0, PI / 2]:
		var square := Basis(Vector3.UP, yaw + more)
		if facing.y.y < 0:
			square = square * Basis(Vector3.BACK, PI)
		var box := Transform3D(square, Vector3.ZERO) * bounds
		if box.size.x > area.size.x + ACROSS or taken + box.size.z > area.size.y + ALONG:
			continue
		# Alone on a small cart it is centred; otherwise it starts at the bin.
		var z := area.get_center().y
		if workshop.cart_appliances > 1 or box.size.z > area.size.y:
			z = area.end.y - taken - box.size.z * 0.5
		var corner := Vector3(-box.size.x * 0.5, Art.DECK_TOP, z - box.size.z * 0.5)
		return {"pose": Transform3D(square, corner - box.position), "box": AABB(corner, box.size)}
	return {}

# Where every load lies, by part id: {"pose", "box"}. `loads` are {"id", "size"} in loading order,
# with "drawn" where the art reaches below and above the middle.
# `taken` is the length of deck that whole appliances already use.
static func arrange(loads: Array, workshop: WorkshopSize, taken := 0.0) -> Dictionary:
	var found := {}
	var deck: Array = []
	var bin: Array = []
	for i in loads.size():
		var one: Dictionary = loads[i].duplicate()
		one.order = i
		var place := place_for(one.size)
		if place == BULK:
			found[one.id] = lie(one.size, workshop, taken)
			taken += found[one.id].box.size.z + GAP
		else:
			(bin if place == BIN else deck).append(one)
	# Sheets first and the broadest at the bottom; thick parts on top of them.
	deck.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var thick_a: bool = a.size.y > FLAT_HIGH
		var thick_b: bool = b.size.y > FLAT_HIGH
		if thick_a != thick_b:
			return thick_b
		return _broader(a, b))
	# The broad parts first, so the small ones fill what is left of the bin.
	bin.sort_custom(_broader)
	_fill(found, deck, Art.deck_area(workshop), Art.DECK_TOP, true)
	_fill(found, bin, Art.bin_area(workshop), Art.BIN_FLOOR, false)
	return found

static func _broader(a: Dictionary, b: Dictionary) -> bool:
	var area_a: float = a.size.x * a.size.z
	var area_b: float = b.size.x * b.size.z
	return area_a > area_b if not is_equal_approx(area_a, area_b) else a.order < b.order

# Each load goes to the lowest place left, nearest the middle. The area is in (x, z).
static func _fill(found: Dictionary, loads: Array, area: Rect2, floor_height: float, lengthwise: bool) -> void:
	var placed: Array[AABB] = []
	for one: Dictionary in loads:
		var size: Vector3 = one.size
		# The long side runs along the cart, or across a bin too short for it, which leaves room beside it.
		var turned := size.x > size.z
		if not lengthwise and maxf(size.x, size.z) > area.size.y:
			turned = not turned
		var wide := size.z if turned else size.x
		var deep := size.x if turned else size.z
		var middle := area.get_center()
		var across := [middle.x, area.position.x + wide * 0.5, area.end.x - wide * 0.5]
		var along := [middle.y, area.position.y + deep * 0.5, area.end.y - deep * 0.5]
		for other in placed:
			across += [other.position.x - wide * 0.5, other.end.x + wide * 0.5]
			along += [other.position.z - deep * 0.5, other.end.z + deep * 0.5]
		# Wider than the deck: it hangs over both sides alike.
		if wide > area.size.x:
			across = [middle.x]
		# Longer than the deck: it starts at the bin and sticks out over the front.
		if deep > area.size.y:
			along = [area.end.y - deep * 0.5]
		var best := Vector3(middle.x, INF, along[0])
		var score := INF
		for x: float in across:
			if wide <= area.size.x and (x - wide * 0.5 < area.position.x - 0.001 or x + wide * 0.5 > area.end.x + 0.001):
				continue
			for z: float in along:
				if deep <= area.size.y and (z - deep * 0.5 < area.position.y - 0.001 or z + deep * 0.5 > area.end.y + 0.001):
					continue
				var height := floor_height
				var under := Rect2(x - wide * 0.5, z - deep * 0.5, wide, deep).grow(-0.005)
				for other in placed:
					if under.intersects(Rect2(other.position.x, other.position.z, other.size.x, other.size.z)):
						height = maxf(height, other.end.y + GAP)
				var cost := height * 100.0 + Vector2(x - middle.x, z - middle.y).length()
				if cost < score:
					score = cost
					best = Vector3(x, height, z)
		var drawn: Vector2 = one.get("drawn", Vector2(-size.y, size.y) * 0.5)
		var box := AABB(best - Vector3(wide * 0.5, 0, deep * 0.5), Vector3(wide, drawn.y - drawn.x, deep))
		placed.append(box)
		var basis := Basis(Vector3.UP, PI / 2) if turned else Basis.IDENTITY
		found[one.id] = {"pose": Transform3D(basis, Vector3(best.x, best.y - drawn.x, best.z)), "box": box}

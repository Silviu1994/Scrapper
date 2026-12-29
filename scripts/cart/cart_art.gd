extends RefCounted

# A low flat Sol trolley: a dark steel frame on four chunky wheels, a long deck for sheets and a cream
# bin for parts at the handle end. Its origin is on the ground under the grip; the front is -Z.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const DECK_TOP := 0.44
const BIN_FLOOR := 0.38 # Over the rear wheels.
const BIN_RIM := 0.63
const BIN_BACK := -0.22 # The back of the bin, nearest the grip.
const WALL := 0.035
const GRIP := 0.93 # Height of the grip.
const GRIP_WIDTH := 0.8
const RADIUS := 0.17
const TYRE := 0.12
const PIVOT := Vector3(0, BIN_RIM + 0.015, BIN_BACK - 0.01) # The handle folds here.
const FOLDED := -2.12 # Radians, down over the bin.
const MAT := "3b3a36"
const ARM_X := 0.32
const ARM_Y := 0.322 # Under the deck's front plate, between the frame rails.
const ARM_HELD := 0.45 # What stays inside the frame.

# The deck and the inside of the bin, in (x, z).
static func deck_area(workshop: WorkshopSize) -> Rect2:
	var size := workshop.cart_deck
	return Rect2(-size.x * 0.5, BIN_BACK - workshop.cart_bin - size.y, size.x, size.y)

static func bin_area(workshop: WorkshopSize) -> Rect2:
	var width := workshop.cart_deck.x - WALL * 2.0
	return Rect2(-width * 0.5, BIN_BACK - workshop.cart_bin + WALL, width, workshop.cart_bin - WALL * 2.0)

static func front(workshop: WorkshopSize) -> float:
	return deck_area(workshop).position.y

# Where the axles are: one under the bin's end of the deck, one near the front.
static func axles(workshop: WorkshopSize) -> Array[float]:
	return [BIN_BACK - workshop.cart_bin * 0.5, front(workshop) + 0.3]

# {"handle", "wheels", "arms", "stops"}: the parts that move or hide.
static func build(parent: Node3D, workshop: WorkshopSize) -> Dictionary:
	var body := Geo.group(parent, Vector3.ZERO, "Body")
	_frame(body, workshop)
	_deck(body, workshop)
	_bin(body, workshop)
	Geo.batch_static(body)
	Geo.clean_salvage_finish(body)
	var wheels: Array[Node3D] = []
	for z: float in axles(workshop):
		for side: int in [-1, 1]:
			wheels.append(_wheel(parent, Vector3(side * wheel_x(workshop), RADIUS, z), side))
	return {"handle": _handle(parent), "wheels": wheels, "arms": _arms(parent, workshop), "stops": _stops(parent, workshop)}

static func wheel_x(workshop: WorkshopSize) -> float:
	return workshop.cart_deck.x * 0.5 - 0.015

static func _frame(body: Node3D, workshop: WorkshopSize) -> void:
	var end := front(workshop)
	var long := BIN_BACK - end
	var mid := (BIN_BACK + end) * 0.5
	var half := workshop.cart_deck.x * 0.5
	for side: int in [-1, 1]:
		Geo.box(body, Vector3(0.07, 0.09, long - 0.04), Vector3(side * (half - 0.13), 0.285, mid), Geo.DARK)
	for z: float in axles(workshop):
		Geo.box(body, Vector3(half * 2.0 - 0.2, 0.06, 0.09), Vector3(0, 0.27, z), Geo.DARK)
		Geo.drum(body, 0.028, half * 2.0 - 0.06, Vector3(0, RADIUS, z), Geo.STEEL, Vector3(0, 0, 90), 10)
		for side: int in [-1, 1]:
			# The fork the axle hangs in.
			var x := side * (half - 0.105)
			Geo.box(body, Vector3(0.035, 0.17, 0.1), Vector3(x, 0.235, z), Geo.DARK)
			Geo.drum(body, 0.045, 0.045, Vector3(x, RADIUS, z), Sol.ORANGE, Vector3(0, 0, 90), 10)
			# A guard over each front tyre. The bin covers the rear ones.
			if z != axles(workshop)[1]:
				continue
			Geo.box(body, Vector3(0.15, 0.022, 0.2), Vector3(side * (half - 0.03), 0.358, z), Geo.DARK)
			for end_side: int in [-1, 1]:
				Geo.box(body, Vector3(0.15, 0.022, 0.1), Vector3(side * (half - 0.03), 0.333, z + end_side * 0.135),
						Geo.DARK, false, Vector3(end_side * 32, 0, 0))

static func _deck(body: Node3D, workshop: WorkshopSize) -> void:
	var area := deck_area(workshop)
	var half := area.size.x * 0.5
	var mid := area.get_center().y
	var long := area.size.y
	# Underneath, seen as it hangs: a ribbed cream belly with the maker's mark.
	Finish.plate(body, Vector3(area.size.x - 0.34, 0.018, long - 0.14), Vector3(0, DECK_TOP - 0.074, mid), Finish.CREAM, 0.008)
	for i in 3:
		Geo.box(body, Vector3(area.size.x - 0.34, 0.014, 0.04), Vector3(0, DECK_TOP - 0.087, mid + (i - 1) * long * 0.31), Geo.DARK)
	var mark := Geo.group(body, Vector3(0, DECK_TOP - 0.085, mid + long * 0.155), "Belly")
	mark.rotation = Vector3(PI / 2, 0, -PI / 2)
	Sol.badge(mark, Vector3.ZERO, 0.38)
	# A steel pan with a rubber mat and raised ribs, so that a cream sheet stands out on it.
	Geo.box(body, Vector3(area.size.x - 0.04, 0.05, long - 0.02), Vector3(0, DECK_TOP - 0.04, mid), Geo.DARK)
	Geo.box(body, Vector3(area.size.x - 0.12, 0.012, long - 0.1), Vector3(0, DECK_TOP - 0.012, mid), MAT)
	for i in 5:
		Geo.box(body, Vector3(0.045, 0.012, long - 0.16), Vector3((i - 2) * (area.size.x - 0.24) / 4.0, DECK_TOP - 0.006, mid), Geo.STEEL)
	for side: int in [-1, 1]:
		var x := side * (half - 0.025)
		# Rounded cream side rails with an orange line, scuffed at the corners.
		Finish.plate(body, Vector3(0.055, 0.095, long), Vector3(x, DECK_TOP - 0.048, mid), Finish.CREAM, 0.022)
		Geo.box(body, Vector3(0.008, 0.02, long - 0.16), Vector3(side * (half + 0.001), DECK_TOP - 0.052, mid), Sol.ORANGE)
		for z: float in [area.position.y + 0.14, area.end.y - 0.14]:
			Geo.drum(body, 0.016, 0.012, Vector3(side * (half + 0.004), DECK_TOP - 0.052, z), Geo.EDGE, Vector3(0, 0, 90), 6)
		var name_on := Geo.label(body, "SUNFINCH  CART", Vector3(side * (half + 0.012), DECK_TOP - 0.015, mid), 0.036, Sol.INK, side * 90)
		name_on.visibility_range_end = 14.0
	Finish.plate(body, Vector3(area.size.x, 0.095, 0.055), Vector3(0, DECK_TOP - 0.048, area.position.y + 0.027), Finish.CREAM, 0.022)
	for side: int in [-1, 1]:
		Geo.rounded_box(body, Vector3(0.17, 0.075, 0.05), Vector3(side * (half - 0.11), DECK_TOP - 0.05, area.position.y - 0.012), Geo.RUBBER, 0.022)

# Stops at the front corners. They drop out of sight under a load wider than the deck.
static func _stops(parent: Node3D, workshop: WorkshopSize) -> Node3D:
	var stops := Geo.group(parent, Vector3.ZERO, "Stops")
	var area := deck_area(workshop)
	for side: int in [-1, 1]:
		Finish.plate(stops, Vector3(0.032, 0.11, 0.13),
				Vector3(side * (area.size.x * 0.5 - 0.006), DECK_TOP + 0.025, area.position.y + 0.085), Sol.ORANGE, 0.012)
	Geo.clean_salvage_finish(stops)
	return stops

# Two support arms in the frame, under the front of the deck, with a cross bar for the far end of a
# long load.
static func _arms(parent: Node3D, workshop: WorkshopSize) -> Node3D:
	var arms := Geo.group(parent, Vector3(0, 0, front(workshop)), "Arms")
	for side: int in [-1, 1]:
		Geo.box(arms, Vector3(0.05, 0.035, 1.0), Vector3(side * ARM_X, ARM_Y, 0), Sol.ORANGE).name = "Bar%d" % (side + 1)
	var head := Geo.group(arms, Vector3.ZERO, "Head")
	for side: int in [-1, 1]:
		Geo.box(head, Vector3(0.05, DECK_TOP - ARM_Y - 0.02, 0.05), Vector3(side * ARM_X, (DECK_TOP + ARM_Y - 0.02) * 0.5, 0), Geo.DARK)
		Geo.rounded_box(head, Vector3(0.14, 0.035, 0.09), Vector3(side * ARM_X, DECK_TOP - 0.018, 0), Geo.RUBBER, 0.012)
	Geo.box(head, Vector3(ARM_X * 2.0 + 0.2, 0.035, 0.05), Vector3(0, DECK_TOP - 0.048, 0), Sol.ORANGE)
	reach(arms, 0.0)
	return arms

# Slide the arms out this far past the front of the deck.
static func reach(arms: Node3D, out: float) -> void:
	arms.visible = out > 0.001
	for bar: Node3D in [arms.get_node("Bar0"), arms.get_node("Bar2")]:
		bar.scale.z = out + ARM_HELD
		bar.position.z = (ARM_HELD - out) * 0.5
	(arms.get_node("Head") as Node3D).position.z = -out

static func _bin(body: Node3D, workshop: WorkshopSize) -> void:
	var half := workshop.cart_deck.x * 0.5
	var long := workshop.cart_bin
	var mid := BIN_BACK - long * 0.5
	var high := BIN_RIM - BIN_FLOOR
	var centre := BIN_FLOOR + high * 0.5
	Geo.box(body, Vector3(half * 2.0 - 0.03, 0.035, long - 0.02), Vector3(0, BIN_FLOOR - 0.018, mid), Geo.DARK)
	Geo.box(body, Vector3(half * 2.0 - 0.1, 0.008, long - 0.09), Vector3(0, BIN_FLOOR - 0.003, mid), MAT)
	for z: float in [BIN_BACK - WALL * 0.5, BIN_BACK - long + WALL * 0.5]:
		Finish.plate(body, Vector3(half * 2.0, high + 0.02, WALL), Vector3(0, centre - 0.01, z), Finish.CREAM, 0.012)
		Geo.drum(body, 0.019, half * 2.0 - 0.02, Vector3(0, BIN_RIM, z), Geo.DARK, Vector3(0, 0, 90), 10)
	for side: int in [-1, 1]:
		var x := side * (half - WALL * 0.5)
		Finish.plate(body, Vector3(WALL, high + 0.02, long - 0.02), Vector3(x, centre - 0.01, mid), Finish.CREAM, 0.012)
		Geo.drum(body, 0.019, long - 0.02, Vector3(x, BIN_RIM, mid), Geo.DARK, Vector3(90, 0, 0), 10)
		for z: float in [BIN_BACK - 0.02, BIN_BACK - long + 0.02]:
			Geo.rounded_box(body, Vector3(0.07, high + 0.06, 0.07), Vector3(side * (half - 0.028), centre - 0.005, z), Sol.ORANGE, 0.022)
		var badge := Geo.group(body, Vector3(side * (half + 0.003), centre + 0.012, mid), "Maker%d" % (side + 1))
		badge.rotation.y = side * PI / 2
		Sol.badge(badge, Vector3.ZERO, 0.17)
	Geo.label(body, "PARTS", Vector3(0, centre, BIN_BACK + 0.003), 0.085, Sol.INK)

static func _wheel(parent: Node3D, at: Vector3, side: int) -> Node3D:
	var wheel := Geo.group(parent, at, "Wheel")
	var axis := Vector3(0, 0, 90)
	var face := Vector3(side * TYRE * 0.5, 0, 0)
	Geo.drum(wheel, RADIUS - 0.012, TYRE, Vector3.ZERO, Geo.RUBBER, axis, 24)
	for i in 14:
		var angle := TAU * i / 14.0
		var out := Vector3(0, cos(angle), sin(angle))
		Geo.box(wheel, Vector3(TYRE - 0.012, 0.022, 0.042), out * (RADIUS - 0.011), Geo.RUBBER, false, Vector3(rad_to_deg(angle), 0, 0))
	Geo.drum(wheel, RADIUS - 0.045, 0.012, face + Vector3(side * 0.002, 0, 0), Geo.DARK, axis, 24)
	Geo.drum(wheel, RADIUS - 0.065, 0.022, face + Vector3(side * 0.006, 0, 0), Finish.CREAM, axis, 24)
	Geo.drum(wheel, 0.036, 0.042, face + Vector3(side * 0.018, 0, 0), Sol.ORANGE, axis, 12)
	Geo.drum(wheel, 0.015, 0.056, face + Vector3(side * 0.022, 0, 0), Geo.DARK, axis, 8)
	for i in 5:
		var angle := TAU * i / 5.0
		Geo.drum(wheel, 0.011, 0.014, face + Vector3(side * 0.02, cos(angle) * 0.07, sin(angle) * 0.07), Geo.STEEL, axis, 6)
	Geo.batch_static(wheel)
	return wheel

# Two orange tubes up to a grip, hinged on the back of the bin.
static func _handle(parent: Node3D) -> Node3D:
	var handle := Geo.group(parent, PIVOT, "Handle")
	var top := Vector3(0, GRIP, 0) - PIVOT
	var x := GRIP_WIDTH * 0.5 - 0.08
	for side: int in [-1, 1]:
		var foot := Vector3(side * x, 0, 0)
		_tube(handle, foot, foot + top, 0.024, Sol.ORANGE)
		Geo.drum(handle, 0.042, 0.075, foot, Geo.DARK, Vector3(0, 0, 90), 12)
		Geo.drum(handle, 0.018, 0.09, foot, Geo.EDGE, Vector3(0, 0, 90), 6)
		Geo.drum(handle, 0.035, 0.17, Vector3(side * (GRIP_WIDTH * 0.5 - 0.085), top.y, top.z), Geo.RUBBER, Vector3(0, 0, 90), 14)
		Geo.drum(handle, 0.041, 0.022, Vector3(side * GRIP_WIDTH * 0.5, top.y, top.z), Geo.DARK, Vector3(0, 0, 90), 14)
	_tube(handle, Vector3(-GRIP_WIDTH * 0.5, top.y, top.z), Vector3(GRIP_WIDTH * 0.5, top.y, top.z), 0.022, Sol.ORANGE)
	_tube(handle, Vector3(-x, top.y * 0.45, top.z * 0.45), Vector3(x, top.y * 0.45, top.z * 0.45), 0.016, Geo.STEEL)
	Geo.batch_static(handle)
	return handle

static func _tube(parent: Node3D, from: Vector3, to: Vector3, radius: float, color: String) -> void:
	var run := to - from
	var tube := Geo.drum(parent, radius, run.length(), (from + to) * 0.5, color, Vector3.ZERO, 12)
	tube.basis = Basis(Quaternion(Vector3.UP, run.normalized()))

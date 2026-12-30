extends RefCounted

# The measures of the truck, and what stands in the trailer, as data. All in the workshop's own
# coordinates: the origin is the top edge of the ramp, +Z runs forward, -X faces the house.

const PITCH := 2.3 # One wall panel of the trailer.
const ENDS := 0.5 # What the two end walls add to the panels.
const GAP := 0.6 # Between the trailer and the cab, bridged by the covered passage.
const CAB_DEPTH := 5.0
# The doorways in the cab's two sides, from and to along it: ahead of the bunk, behind the dashboard.
const SIDE_DOOR_WIDTH := 1.1
const SIDE_DOOR_FROM := CAB_DEPTH - 2.38
const SIDE_DOOR_TO := SIDE_DOOR_FROM + SIDE_DOOR_WIDTH
const CAB_WIDTH := 2.8 # Half widths of the cab, outside and inside.
const CAB_INSIDE := 2.35
const WALL_END := 0.26 # Thickness of the end walls.
const TRAILER_WIDTH := 3.0 # Half the trailer's width, outside.
const TRAILER_CEILING := 3.35 # The middle of the slab that roofs the trailer.
const CAB_CEILING := 2.7 # The same in the cab.
const DOOR_WIDTH := 1.4
const DOOR_HEIGHT := 2.4
const GROUND := -1.08

## One entry to a wall panel, from the ramp. "house" and "far" name what stands against that wall:
## "tools", "smelter" (with the Recycler folded into the wall behind it), "components" or "iron".
## A longer trailer is this list with more entries.
const SMALL: Array[Dictionary] = [{"house": "tools"}, {"far": "components"}, {"house": "smelter", "far": "iron"}]

static func length(panels: int) -> float:
	return panels * PITCH + ENDS

# The boundary before panel i, where a rib and an outer stanchion stand.
static func rib(i: int) -> float:
	return 0.26 + i * PITCH

static func middle(i: int) -> float:
	return rib(i) + PITCH * 0.5

# The panel holding this thing, or -1.
static func panel_of(sections: Array, thing: String) -> int:
	for i in sections.size():
		if thing in sections[i].values():
			return i
	return -1

# Where the cab's rear face stands, behind the trailer and the passage.
static func cab_start(panels: int) -> float:
	return length(panels) + GAP

static func front(panels: int) -> float:
	return cab_start(panels) + CAB_DEPTH

# The trailer's axles: a pair towards the ramp, clear of the Burner, and one or two at the front.
static func axles(panels: int) -> Array[float]:
	var long := length(panels)
	var places: Array[float] = [2.15, 3.45]
	if long > 11.0:
		places.append(long - 2.7)
	places.append(long - 1.4)
	return places

# The air inside, which nothing from outside blows into: the trailer, the passage and the cab. Each box
# ends within the floor, walls and roof round it, so their outer faces stay outside.
static func inside(panels: int) -> Array[AABB]:
	const UNDER_FLOOR := 0.1 # How far below the floor the boxes reach, so the floor itself is inside.
	const TRAILER_SKIN := 0.1 # Short of the trailer's outer side faces.
	const CANVAS_SKIN := 0.1 # Past the passage's doorway, into its canvas walls and roof.
	const CAB_SKIN := 0.02 # Short of the cab's outer side and rear faces, and the trailer's front one.
	const UNDER_ROOF := 0.05 # From the middle of a ceiling slab to the box's top, inside the slab.
	const NOSE := 0.05 # Short of the cab's front.
	var long := length(panels)
	var cab := cab_start(panels)
	var trailer := TRAILER_WIDTH - TRAILER_SKIN
	var passage := DOOR_WIDTH * 0.5 + CANVAS_SKIN
	var sleeper := CAB_WIDTH - CAB_SKIN
	return [
		_box(Vector3(-trailer, -UNDER_FLOOR, -UNDER_FLOOR),
				Vector3(trailer, TRAILER_CEILING - UNDER_ROOF, long - CAB_SKIN)),
		_box(Vector3(-passage, -UNDER_FLOOR, long - WALL_END),
				Vector3(passage, DOOR_HEIGHT + CANVAS_SKIN, cab + WALL_END)),
		_box(Vector3(-sleeper, -UNDER_FLOOR, cab + CAB_SKIN),
				Vector3(sleeper, CAB_CEILING + UNDER_ROOF, front(panels) - NOSE))]

static func _box(from: Vector3, to: Vector3) -> AABB:
	return AABB(from, to - from)

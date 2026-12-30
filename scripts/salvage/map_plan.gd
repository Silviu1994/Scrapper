class_name MapPlan
extends Resource

## One map as data: how big the plot is, where the workshop is parked and which way it faces,
## and what stands on it and around it. The maps are in data/maps.
const CELL := BuildingModules.CELL
const MARGIN := 2.5 # Walking space from the grid to the board fence.
const DECK := 1.08 # Height of the workshop floor at the top of its ramp.
const REAR := 0.05 # How far behind its origin the workshop's rear wall stands.
const BODY := 3.15 # Half the width of its body above the tracks.
const ROOF := 4.5 # World height up to which its roof closes the gate.

@export var title := ""
## The player's saved layout stands on it, and can be edited.
@export var keeps_layout := false
@export var grid := Vector2i.ZERO
@export var center := Vector2(4, -75) # World X and Z of the middle of the map.
## Cells kept clear for the workshop, its ramp and the yard behind the ramp. Unused where it stands in a gate.
@export var workshop := Rect2i()
## Quarter turns, as items turn. At 0 the ramp faces west.
@export var workshop_turn := 0
## Widths of the board fence's spans, from west to east and from north to south.
@export var boards_x := PackedFloat32Array()
@export var boards_z := PackedFloat32Array()
## What the fence is made of.
@export_enum("boards", "steel") var fence := "boards"
## The Compactor stands here, and the Recycler, smelter, worktable and ladder on the workshop can be used.
@export var kit := true
## Where the Compactor stands along the side of the ramp, measured from its top.
@export var compactor_offset := -4.4
## The span of the east fence, counted from the north, that is a gate. -1: none.
@export var gate := -1
## The gate's leaves are closed and the workshop stands inside, on its cells. Otherwise the gate is open
## with the workshop reversed into it: the rear wall and ramp inside, the body outside.
@export var gate_shut := false
## Sol deals on the truck's screen here, and the player arrives at the wheel.
@export var market := false
## Metres of ground inside the fence past the margin, on the east.
@export var east := 0.0
## What the ground inside the fence is paved with.
@export_enum("dirt", "concrete") var paving := "dirt"
## How high the fence holds the player in, well over what is seen of it.
@export var wall := 3.65
## Where the player stands on arriving, and which way they face in degrees. For maps with no saved layout.
@export var arrival := Vector3.ZERO
@export var arrival_yaw := 0.0
## Where Sol's booth stands, and which way it faces in degrees. Zero: no booth.
@export var booth := Vector3.ZERO
@export var booth_yaw := 0.0
## Buildings beyond the fence, never reached, as rows for the shapes of industrial_horizon.gd.
## Empty leaves the far ruins of the desert.
@export var scenery: Array = []
## The default layout, before any saved edits. Buildings can have furnishings in their local axes.
@export var buildings: Array[Dictionary] = []
@export var ground: Array[Dictionary] = []
## A paved lane in world X/Z, independent of the editor's road tiles.
@export var road_strip := Rect2()
## Vehicles mounted on lifts within a building, in that building's local axes.
@export var lifts: Array[Dictionary] = []
## A job that runs when the place opens directly as a preview.
@export var job_title := ""
@export_range(0.0, 1.0) var job_iron_share := 0.5

# The same yard and workshop, left bare for a preview that sets out its own pieces.
func bare_yard() -> MapPlan:
	var yard := duplicate() as MapPlan
	yard.keeps_layout = false
	yard.buildings = []
	yard.ground = []
	yard.lifts = []
	yard.road_strip = Rect2()
	return yard

# World X and Z of the grid's first corner.
func corner() -> Vector2:
	return center - Vector2(grid) * CELL * 0.5

# World area inside the board fence.
func boards() -> Rect2:
	return Rect2(corner(), Vector2(grid) * CELL).grow(MARGIN).grow_side(SIDE_RIGHT, east)

# Whether the workshop is reversed into an open gate, with its body outside the fence.
func backed_in() -> bool:
	return gate >= 0 and not gate_shut

# The workshop's own origin is the top edge of its ramp, in the middle of the cells kept for it.
func workshop_pose() -> Transform3D:
	var middle := corner() + (Vector2(workshop.position) + Vector2(workshop.size) * 0.5) * CELL
	if backed_in():
		middle = Vector2(boards().end.x - REAR, gate_middle())
	return Transform3D(Basis(Vector3.UP, PI / 2 - workshop_turn * PI / 2), Vector3(middle.x, DECK, middle.y))

# World Z of the middle of the gate.
func gate_middle() -> float:
	var z := boards().position.y
	for i in gate:
		z += boards_z[i]
	return z + boards_z[gate] * 0.5

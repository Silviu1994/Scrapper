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
## The Burner stands here, and the Recycler, smelter, worktable and ladder on the workshop can be used.
@export var kit := true
## The span of the east fence, counted from the north, that is a gate. -1: none.
@export var gate := -1
## The gate's leaves are closed and the workshop stands inside, on its cells. Otherwise the gate is open
## with the workshop reversed into it: the rear wall and ramp inside, the body outside.
@export var gate_shut := false
## Metres of ground inside the fence past the margin, on the east.
@export var east := 0.0
## What the ground inside the fence is paved with.
@export_enum("dirt", "concrete") var paving := "dirt"
## How high the fence holds the player in, well over what is seen of it.
@export var wall := 3.65
## Where the player stands on arriving, and which way they face in degrees. For maps with no saved layout.
@export var arrival := Vector3.ZERO
@export var arrival_yaw := 0.0
## Where the contract board stands, and which way it faces in degrees. Zero: no board.
@export var board := Vector3.ZERO
@export var board_yaw := 0.0
## Where Sol's booth stands, and which way it faces in degrees. Zero: no booth.
@export var booth := Vector3.ZERO
@export var booth_yaw := 0.0
## Buildings beyond the fence, never reached, as rows for the shapes of industrial_horizon.gd.
## Empty leaves the far ruins of the desert.
@export var scenery: Array = []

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

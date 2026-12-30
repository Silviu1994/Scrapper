class_name BuildingModules
extends Resource

## Shared modules for steel frames. Copy each template before assigning
## positions or dependencies so two placements never share mutable parts.
const CELL := 3.0
const FRAME_CELL := 6
const ROOF_ROWS := 2
const HEIGHT := 3.0
const SHEETS := 3
const POST := 0.24
const SKIN := 0.16
const RAIL_HEIGHT := 0.12
const CUT_INSET := 0.25
# Wood lining stands clear of the inner face of the posts, up to the top beams.
const BOARD := 0.04
const LINING_INSET := POST * 0.5 + BOARD * 0.5 + 0.005
const LINING_BOTTOM := 0.02
const LINING_TOP := 2.86
# Boards are screwed on in pairs near the foot and the head, in metres above the floor.
const SCREW_HEIGHTS: Array[float] = [2.6, 0.3]
const HouseDoorArt := preload("res://scripts/salvage/house_door_art.gd")
const DOOR_REVEAL := 0.012
const DOOR_HARDWARE := {"diameter": 0.021, "height": 0.009, "target": 0.036}

@export var art: Script
@export var post: Dictionary
@export var rail: Dictionary
@export var sheet: Dictionary
@export var frame_door: Dictionary
@export var frame_plate: Dictionary
@export var frame_steps: Dictionary
@export var frame_landing: Dictionary
# The tall hall's own, 2 m wide: a lower sheet, the strip above it and a roof sheet.
@export var wide_sheet: Dictionary
@export var wall_strip: Dictionary
@export var wide_plate: Dictionary
@export var door_post: Dictionary # Holds the hinges of a wide door where no post of the frame stands.

# Frame slots run in world metres along the unrotated footprint, even on
# the rear and right sides where the panel's own X axis runs backwards.
func frame_wall(edge: String, slot: int, center: Vector3, door: bool, width := 1, right_hinge := false) -> Dictionary:
	var part := frame_door.duplicate(true) if door else sheet.duplicate(true)
	var angle: int = {"front": 0, "rear": 180, "left": -90, "right": 90}[edge]
	var normal := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(angle))
	part.key = "%s_%s_%d" % [part.kind, edge, slot]
	part.title = "%s %s %d" % [edge.capitalize(), "door" if door else "sheet", slot + 1]
	part.size = Vector3(width, HEIGHT, SKIN * 0.5)
	if door:
		part.right_hinge = right_hinge
		var hinge_x := (width * 0.5 - 0.23) * (1 if right_hinge else -1)
		part.points = PackedVector2Array([Vector2(hinge_x, 0.85), Vector2(hinge_x, -0.85)])
	part.rotation = Vector3(0, angle, 0)
	part.center = center + Vector3.UP * HEIGHT * 0.5 + normal * ((POST + part.size.z) * 0.5)
	part.edge = edge
	part.index = slot
	if not door:
		part.sheet = slot % SHEETS
	return part

# Retrofit ordinary frame slots with one shared jamb and one or two independently mounted leaves.
func house_doorway(door: Dictionary, exterior: bool, height: float) -> Array[Dictionary]:
	var width: float = door.size.x
	var frame_depth := 0.444 if exterior else 0.10
	var frame_bottom := 0.01 if exterior else LINING_BOTTOM
	var leaf_bottom := 0.056 if exterior else 0.034
	var leaf_height := 2.084 if exterior else 2.05
	var leaves_width := width - 0.112 if exterior else minf(width - 0.10, 0.96)
	var clear_width := leaves_width + DOOR_REVEAL * (3 if exterior else 2)
	var clear_top := leaf_bottom + leaf_height + DOOR_REVEAL
	var turn := Basis.from_euler(Vector3(door.rotation) * (PI / 180.0))
	var center: Vector3 = door.center
	center.y = (height + frame_bottom) * 0.5
	if exterior:
		# The return reaches the inside of the lining and the face of the outdoor siding.
		center -= turn.z * 0.113
	var jamb_size := Vector3(width, height - frame_bottom, frame_depth)
	var anchor_x := (width + clear_width) * 0.25
	var anchor_y := frame_bottom + 0.155 - center.y
	var jamb := {
		"key": door.key + "_jamb", "kind": "door_jamb", "art": HouseDoorArt, "title": "Front door jamb" if exterior else "Inner door jamb",
		"material": "wood", "connection": "screw", "hardware": DOOR_HARDWARE,
		"size": jamb_size, "center": center, "rotation": door.rotation, "exterior_door": exterior,
		"door_clear": Vector2(clear_width, clear_top - frame_bottom), "leaf_base": leaf_bottom - center.y,
		"leaf_height": leaf_height, "points": PackedVector2Array([Vector2(-anchor_x, anchor_y), Vector2(anchor_x, anchor_y)]),
		"requires": [],
	}
	var result: Array[Dictionary] = []
	for i in (2 if exterior else 1):
		var leaf: Dictionary = door.duplicate(true)
		var right := i == 1
		var side := 1.0 if right else -1.0
		var leaf_width := leaves_width * (0.37 if right else 0.63) if exterior else leaves_width
		leaf.key = door.key + "_right" if right else door.key
		leaf.title = ("Side front door leaf" if right else "Main front door leaf") if exterior else "Inner door"
		leaf.art = HouseDoorArt
		leaf.exterior_door = exterior
		leaf.right_hinge = right
		leaf.size = Vector3(leaf_width, leaf_height, 0.056 if exterior else 0.044)
		leaf.center = center + turn.z * (frame_depth - leaf.size.z) * 0.5
		leaf.center.y = leaf_bottom + leaf_height * 0.5
		if exterior:
			leaf.center += turn.x * side * (clear_width - leaf_width - DOOR_REVEAL * 2.0) * 0.5
			# Retain the former full-width leaf's total metal across the pair.
			leaf.scrap = int(door.scrap) / 2
		leaf.house_hinge = Vector3(side * (leaf_width + DOOR_REVEAL) * 0.5, 0, leaf.size.z * 0.5 + 0.013)
		var bolt_x := side * (leaf_width * 0.5 - 0.028)
		leaf.points = PackedVector2Array([Vector2(bolt_x, HouseDoorArt.HINGE_Y), Vector2(bolt_x, -HouseDoorArt.HINGE_Y)])
		if exterior:
			leaf.points.append(Vector2(bolt_x, 0.0))
		leaf.hardware = DOOR_HARDWARE
		leaf.seat_depth = -0.006
		result.append(leaf)
		jamb.requires.append(leaf.key)
	result.append(jamb)
	return result

# `from` and `to` are metres along the wall, `middle` the matching point on the frame line.
func lining(edge: String, slot: int, middle: Vector3, width: float, inset: float) -> Dictionary:
	var angle: int = {"front": 0, "rear": 180, "left": -90, "right": 90}[edge]
	var normal := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(angle))
	var height := LINING_TOP - LINING_BOTTOM
	var centre := middle + Vector3.UP * (LINING_BOTTOM + height * 0.5) - normal * LINING_INSET
	return {
		"key": "lining_%s_%d" % [edge, slot], "title": "%s lining %d" % [edge.capitalize(), slot + 1],
		"kind": "lining", "material": "wood", "connection": "screw",
		"size": Vector3(width, height, BOARD), "center": centre,
		# It faces into the room.
		"rotation": Vector3(0, angle + 180, 0),
		"points": corner_screws(width * 0.5 - inset, SCREW_HEIGHTS, centre.y),
	}

# Two screws at each height, `out` metres either side of the middle of a board.
static func corner_screws(out: float, heights: Array[float], middle: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for height in heights:
		points.append_array([Vector2(-out, height - middle), Vector2(out, height - middle)])
	return points

func roof_plate(x: int, row: int, center: Vector3) -> Dictionary:
	var part := frame_plate.duplicate(true)
	part.key = "roof_%d_%d" % [x, row]
	part.title = "Roof plate %d-%d" % [x + 1, row + 1]
	part.index = x
	part.quadrant = Vector2i(floori(float(x) / SHEETS), row)
	# Local +Z faces skyward. Each end occupies half of the 24 cm flange.
	# The bolts sit 6 cm in from each edge, centered on that bearing area.
	part.size = Vector3(1, float(FRAME_CELL) / ROOF_ROWS, SKIN * 0.5)
	part.rotation = Vector3(-90, 0, 0)
	part.center = center + Vector3.UP * (HEIGHT + part.size.z * 0.5)
	return part

func span(start: Vector2i, along_z: bool, level: int, center: Vector3, spacing: float, height := HEIGHT) -> Dictionary:
	var part := rail.duplicate(true)
	var axis := "z" if along_z else "x"
	part.key = "rail_%s_%d_%d_%d" % [axis, start.x, level, start.y]
	part.ground = level == 0
	part.title = "%s beam %s%d-%d" % ["Ground" if part.ground else "Top", axis.to_upper(), start.x + 1, start.y + 1]
	# The yard's paving extends slightly above the physics floor. Expose
	# the upper flange just above it. Overhead cuts face down instead.
	var surface := 0.018 if part.ground else height * level
	part.center = center + Vector3.UP * (surface - RAIL_HEIGHT * 0.5)
	part.size = Vector3(spacing - POST, POST, RAIL_HEIGHT)
	part.rotation = Vector3(-90 if part.ground else 90, -90 if along_z else 0, 0)
	var cut := Vector2.RIGHT * ((spacing - POST) * 0.5 - CUT_INSET)
	part.points = PackedVector2Array([-cut, cut])
	part.requires = []
	return part

func support(joint: Vector2i, label: String, center: Vector3, angle: int, loads: Array,
		height := HEIGHT) -> Dictionary:
	var part := post.duplicate(true)
	part.key = "post_%d_%d" % [joint.x, joint.y]
	part.title = label
	part.center = center + Vector3.UP * height * 0.5
	part.size = Vector3(POST, height, POST)
	part.connection = rail.connection
	var cut := Vector2.UP * (height * 0.5 - CUT_INSET)
	part.points = PackedVector2Array([cut, -cut])
	part.rotation = Vector3(0, angle, 0)
	part.requires = loads
	return part

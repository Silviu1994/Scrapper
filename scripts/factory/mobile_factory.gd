extends Node3D

const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const Layout := preload("res://scripts/factory/truck_layout.gd")
const Chassis := preload("res://scripts/factory/truck_chassis.gd")
const TrailerFront := preload("res://scripts/factory/trailer_front.gd")
const CabShell := preload("res://scripts/factory/cab_shell.gd")
const Cabin := preload("res://scripts/factory/cabin.gd")
const ToolWall := preload("res://scripts/factory/tool_wall.gd")
# The side that faces the house is local -X. These are metres out from the middle: the bare wall below
# the panels and the front of the grilles on them.
const WALL := 3.0
const GRILLES := 3.2
# The middle of the third bay between stanchions, where the scrapper folds out of the side that
# faces the house: that bay has no service cover, and the wall behind it has a mouth.
const MIDDLE_BAY := 6.01
const MOUTH := Rect2(5.15, 0.2, 1.72, 1.36) # Along the wall and up.

## What stands along the trailer, one entry to a wall panel. Set it before the truck enters the tree.
var sections: Array[Dictionary] = Layout.SMALL.duplicate(true)
var tool_wall: Node3D # Null in a trailer with no panel for it.
var _panels := 0
var _long := 0.0

func _ready() -> void:
	# Local origin is the top edge of the rear ramp.
	_panels = sections.size()
	_long = Layout.length(_panels)
	_deck()
	for side: int in [-1, 1]:
		var x: float = side * 2.87
		if side < 0 and Layout.panel_of(sections, "smelter") >= 0:
			_wall_with_mouth(x)
		else:
			Geo.box(self, Vector3(0.26, 3.2, _long), Vector3(x, 1.6, _long * 0.5), Finish.IRON, true)
		Geo.box(self, Vector3(0.07, 0.018, _long - 0.06), Vector3(1.55 * side, 0.01, _long * 0.5), Sol.ORANGE)
		Geo.box(self, Vector3(0.16, 0.26, _long - 0.04), Vector3(x + side * 0.18, 2.71, _long * 0.5), Sol.ORANGE)
		for i in _panels + 1:
			Geo.box(self, Vector3(0.24, 3.17, 0.2), Vector3(x + side * 0.18, 1.58, Layout.rib(i)), Geo.EDGE)
		_lining(side)
		for i in _panels + 1:
			var z := Layout.rib(i)
			Geo.box(self, Vector3(0.46, 3.2, 0.36), Vector3(x * 0.92, 1.6, z), Finish.IRON, true)
			Geo.box(self, Vector3(0.78, 0.27, 0.36), Vector3(x * 0.77, 2.79, z), Geo.EDGE, false, Vector3(0, 0, side * -43))
			Geo.box(self, Vector3(0.54, 0.7, 0.42), Vector3(x * 0.92, 0.35, z), Sol.ORANGE, true)
			_wall_light(side, z)
		Geo.box(self, Vector3(0.98, 3.2, 0.27), Vector3(2.49 * side, 1.6, 0.05), Finish.CREAM, true)
		Geo.box(self, Vector3(0.16, 3.2, 0.39), Vector3(2.04 * side, 1.6, 0.05), Geo.DARK, true)
		Geo.lamp(self, Vector3(1.82*side, 1.9, 0.37), "ffd49c", 0.42, 2.45)
		for y in [0.71,2.83]:
			Geo.box(self, Vector3(0.19,0.12,0.44), Vector3(2.04*side,y,0.05),Geo.STEEL)
		for j in 2:
			Geo.drum(self,0.062,_long - 0.2,Vector3(side*(1.68+0.18*j),2.94,_long * 0.5), "80573a" if j else Geo.DARK, Vector3(90,0,0))
		Geo.box(self, Vector3(0.08, 1.87, 0.41), Vector3(2.02 * side, 1.77, 0.05), "ffdb8d", false, Vector3.ZERO, true)
		for i in 6:
			Geo.box(self, Vector3(0.49, 0.072, 0.3), Vector3(2.54 * side, 0.41 + i * 0.13, 0.05), Geo.DARK)
		Geo.box(self, Vector3(0.48, 0.16, 0.31), Vector3(2.54 * side, 2.74, 0.05), "ffb458", false, Vector3.ZERO, true)
	for i in _panels + 1:
		var rail := Vector3(0, 2.98, Layout.rib(i))
		Geo.box(self, Vector3(5, 0.22, 0.36), Vector3(0, 3.1, rail.z), Geo.EDGE)
		Geo.box(self, Vector3(2.70, 0.07, 0.26), rail, Geo.DARK)
		for side in [-1, 1]:
			Geo.box(self, Vector3(1.22, 0.025, 0.13), rail + Vector3(0.64 * side, -0.035, 0),
					"fff2ce", false, Vector3.ZERO, true)
	for i in _panels:
		Geo.lamp(self, Vector3(0, 2.58, Layout.middle(i)), "fff1d9", 0.8, 3.9)
	_nameplate()
	_ramp()
	_roof_and_trim()
	Chassis.build(self, _panels)
	TrailerFront.build(self, _panels)
	var cab := Geo.group(self, Vector3(0, 0, Layout.cab_start(_panels)), "Cab")
	CabShell.build(cab)
	Cabin.build(cab)
	Geo.batch_static(cab)
	_add_tool_wall()
	Geo.batch_static(self)

# Whether this body may be a floor of the truck: the trailer's deck and passage, or the cab's.
# Only at deck height is it one; its walls and fittings stand under the same two nodes.
func is_floor(body: Node) -> bool:
	return body.get_parent() == self or body.get_parent() == get_node_or_null("Cab")

# Where the trailer's loose loads and the cab's floor reach to, measured from the ramp.
func front() -> float:
	return Layout.front(_panels)

# Where along the trailer the panel holding this thing has its middle.
func stand(thing: String) -> float:
	return Layout.middle(maxi(0, Layout.panel_of(sections, thing)))

# Where the radio's shelf is, on the cab's house side.
func radio_spot() -> Vector3:
	return Vector3(0, 0, Layout.cab_start(_panels)) + Cabin.RADIO

func show_tools(purchased: Array) -> void:
	if tool_wall:
		tool_wall.show_owned(purchased)

func _add_tool_wall() -> void:
	if Layout.panel_of(sections, "tools") < 0:
		return
	tool_wall = ToolWall.new()
	tool_wall.name = "ToolWall"
	add_child(tool_wall)
	tool_wall.position = Vector3(-2.63, 0, stand("tools"))
	tool_wall.rotation.y = PI / 2
	tool_wall.show_owned([])

func _deck() -> void:
	Geo.solid(self, Vector3(6, 0.64, _long), Vector3(0, -0.32, _long * 0.5))
	Geo.box(self, Vector3(5.5, 0.3, _long), Vector3(0, -0.15, _long * 0.5), Geo.STEEL)
	Geo.box(self, Vector3(6.25, 0.28, _long + 0.35), Vector3(0, 3.35, _long * 0.5), Geo.DARK, true)
	for i in ceili(_long):
		var deep := minf(1.0, _long - i)
		for side in [-1, 1]:
			for end in [0.1, 0.9]:
				if end < deep:
					Geo.drum(self, 0.031, 0.01, Vector3(1.37 * side, 0.006, i + end), Geo.DARK, Vector3.ZERO, 6)
		Geo.box(self, Vector3(3.43, 0.012, deep - 0.03), Vector3(0, 0, i + deep * 0.5), "69665f")
		# The floor out to the walls.
		for side: int in [-1, 1]:
			Geo.box(self, Vector3(1.02, 0.008, deep - 0.012), Vector3(side * 2.24, -0.001, i + deep * 0.5), Geo.STEEL)

# Over the ramp, for players carrying a load up it.
func _nameplate() -> void:
	Finish.plate(self, Vector3(3.04, 0.34, 0.081), Vector3(0, 2.77, 0.32), Finish.CREAM, 0.035)
	Geo.label(self, "S U N F I N C H", Vector3(0, 2.77, 0.367), 0.15, Sol.INK)
	Geo.label(self, "S U N F I N C H", Vector3(0, 2.77, 0.272), 0.15, Sol.INK, 180)
	for side in [-1, 1]:
		Geo.box(self, Vector3(0.048, 0.1, 0.046), Vector3(1.24 * side, 2.975, 0.3), Geo.DARK)
		Geo.box(self, Vector3(0.051, 0.305, 0.084), Vector3(1.476 * side, 2.77, 0.32), "ffbf72", false, Vector3.ZERO, true)

func _wall_light(side: int, z: float) -> void:
	# Recess the diffuser between two steel end caps on each structural rib.
	var center := Vector3(2.41 * side, 1.82, z)
	Geo.box(self, Vector3(0.105, 1.13, 0.355), center, Geo.DARK)
	for direction in [-1, 1]:
		Geo.box(self, Vector3(0.13, 0.115, 0.37), center + Vector3(0, 0.51 * direction, 0), Geo.STEEL)
		Geo.box(self, Vector3(0.02, 0.84, 0.072), center + Vector3(-0.053 * side, 0, direction * 0.064),
				"ffe4b6", false, Vector3.ZERO, true)
		Geo.box(self, Vector3(0.13, 0.028, 0.36), center + Vector3(0, 0.297 * direction, 0), Geo.EDGE)

func _roof_and_trim() -> void:
	for side in [-1, 1]:
		var rail_x: float = side * 2.64
		var rail := _long - 2.9
		Geo.box(self, Vector3(0.13, 0.13, rail), Vector3(rail_x, 3.78, 2.8 + rail * 0.5), Sol.ORANGE)
		for i in int(rail / 1.45) + 1:
			Geo.box(self, Vector3(0.15, 0.31, 0.15), Vector3(rail_x, 3.63, 2.9 + i * (rail - 0.2) / int(rail / 1.45)), Geo.STEEL)
		for i in range(1, _panels):
			var z := Layout.middle(i)
			var x: float = side * 1.18
			Geo.box(self, Vector3(2.16, 0.15, 2.18), Vector3(x, 3.55, z), Geo.EDGE)
			for j in 5:
				Geo.box(self, Vector3(1.99, 0.05, 0.385), Vector3(x, 3.637, z - 0.82 + j * 0.41), "253e49")
			for j in [-1, 0, 1]:
				Geo.box(self, Vector3(0.023, 0.015, 2.03), Vector3(x + j * 0.5, 3.67, z), "839796")
		Geo.box(self, Vector3(0.31, 0.21, 0.16), Vector3(side * 2.52, 3.53, 0.15), "ff863d", false, Vector3.ZERO, true)
	Geo.box(self, Vector3(3.52,0.29,1.92), Vector3(0,3.61,2.1), Geo.STEEL)
	for i in 12:
		Geo.box(self, Vector3(0.16,0.18,0.09), Vector3((i-5.5)*0.27,3.62,1.12), Geo.RUBBER)
	for side in [-1,1]:
		var x: float = side * 2.56
		Finish.plate(self, Vector3(0.84, 1.26, 0.12), Vector3(x, 1.87, -0.12), Finish.CREAM, 0.05)
		var badge := Geo.group(self, Vector3(x, 1.89, -0.19), "RampBadge")
		badge.rotation.y = PI
		Sol.badge(badge, Vector3.ZERO, 0.61)
		for y in [1.35, 2.39]:
			for sign_x in [-1, 1]:
				Geo.drum(self, 0.036, 0.025, Vector3(x + sign_x * 0.31, y, -0.18), Geo.DARK, Sol.AXIS, 6)
		Geo.box(self,Vector3(0.77,0.34,0.33),Vector3(x,2.74,0.045),Geo.DARK)
		Geo.box(self,Vector3(0.52,0.19,0.35),Vector3(x,2.74,0.045),"ffca80",false,Vector3.ZERO,true)
		for i in 3:
			Geo.box(self,Vector3(0.034,0.25,0.36),Vector3(x+(i-1)*0.16,2.74,0.045),Geo.STEEL)
		var stack := Vector3(side*2.39,3.9,3.1)
		Geo.drum(self,0.23,1.36,stack,Geo.STEEL)
		Geo.drum(self,0.26,0.14,stack+Vector3.UP*0.63,Geo.DARK)
		Geo.drum(self,0.24,0.31,stack+Vector3.UP*0.23,Sol.ORANGE)
		_outer_panels(side)
	Geo.label(self, "MOBILE   WORKSHOP     /     01", Vector3(0, 3.34, -0.19), 0.162, Geo.PAINT, 180)

func _lining(side: int) -> void:
	# Leave the ribs and their lamps exposed between the wall panels.
	for bay in _panels:
		var z := Layout.middle(bay)
		Finish.plate(self, Vector3(0.08, 2.55, 1.9), Vector3(side * 2.713, 1.67, z), Finish.CREAM, 0.033)
		Geo.box(self, Vector3(0.02, 0.14, 1.9), Vector3(side * 2.67, 2.57, z), Sol.ORANGE)
		Geo.box(self, Vector3(0.02, 0.034, 1.9), Vector3(side * 2.67, 2.43, z), Sol.INK)
		# Intake grille above the toe rail, below the optional radio shelf.
		Geo.box(self, Vector3(0.035, 0.29, 1.5), Vector3(side * 2.66, 0.71, z), Finish.IRON)
		for slot in 3:
			Geo.box(self, Vector3(0.054, 0.034, 1.38), Vector3(side * 2.64, 0.63 + slot * 0.08, z), Finish.STEEL)
		for end in [-1, 1]:
			for y in [0.53, 2.27]:
				Geo.drum(self, 0.032, 0.02, Vector3(side * 2.67, y, z + end * 0.84), Geo.DARK, Vector3(0, 0, 90), 6)

# Drawn around the scrapper's mouth. To walk into, it stays one whole wall.
func _wall_with_mouth(x: float) -> void:
	Geo.solid(self, Vector3(0.26, 3.2, _long), Vector3(x, 1.6, _long * 0.5))
	for piece: Rect2 in [Rect2(0, 0, MOUTH.position.x, 3.2), Rect2(MOUTH.end.x, 0, _long - MOUTH.end.x, 3.2),
			Rect2(MOUTH.position.x, 0, MOUTH.size.x, MOUTH.position.y),
			Rect2(MOUTH.position.x, MOUTH.end.y, MOUTH.size.x, 3.2 - MOUTH.end.y)]:
		var middle := piece.get_center()
		Geo.box(self, Vector3(0.26, piece.size.y, piece.size.x), Vector3(x, middle.y, middle.x), Finish.IRON)

func _outer_panels(side: int) -> void:
	# A service cover in every bay between the exterior stanchions.
	@warning_ignore("integer_division")
	var emblem := _panels / 2
	for bay in _panels:
		var z := Layout.middle(bay)
		# The scrapper's folded bed is this cover.
		if side < 0 and bay == Layout.panel_of(sections, "smelter"):
			continue
		Finish.plate(self, Vector3(0.16, 2.18, 2.07), Vector3(side * 3.046, 1.43, z), Finish.CREAM, 0.068)
		for end in [-1, 1]:
			for y in [0.52, 2.34]:
				Geo.drum(self, 0.054, 0.038, Vector3(side * 3.13, y, z + end * 0.87), Sol.INK, Vector3(0, 0, 90), 6)
		if bay == emblem and side > 0:
			var sign := Geo.group(self, Vector3(side * 3.14, 1.45, z), "FleetMark")
			sign.rotation.y = side * PI / 2
			Sol.badge(sign, Vector3.ZERO, 1.59)
		elif bay == 0 or bay == _panels - 1:
			Geo.box(self, Vector3(0.06, 1.02, 1.64), Vector3(side * 3.13, 1.43, z), Geo.DARK)
			for i in 5:
				Geo.box(self, Vector3(0.13, 0.086, 1.52), Vector3(side * 3.17, 1.07 + i * 0.18, z), Finish.STEEL, false, Vector3(0, 0, -side * 24))
		else:
			for i in 3:
				Geo.box(self, Vector3(0.064, 1.12, 0.17), Vector3(side * 3.13, 1.43, z + (i - 1) * 0.42), "b39778")
			Geo.box(self, Vector3(0.06, 0.13, 0.52), Vector3(side * 3.14, 2.19, z), Sol.INK)

func _ramp() -> void:
	var ramp := Geo.group(self, Vector3.ZERO, "Ramp")
	ramp.rotation.x = -atan(1.08 / 4.0)
	var length := Vector2(4, 1.08).length()
	Geo.box(ramp, Vector3(3.95, 0.18, length), Vector3(0, -0.09, -length / 2), Geo.EDGE, true)
	Geo.box(ramp, Vector3(3.45, 0.04, 3.78), Vector3(0, -0.19, -length / 2), Finish.IRON)
	for i in 8:
		Geo.box(ramp, Vector3(0.08, 0.075, 3.55), Vector3((i - 3.5) * 0.42, -0.22, -length / 2), Geo.STEEL)
	for side in [-1, 1]:
		Geo.box(ramp, Vector3(0.21, 0.09, 3.91), Vector3(side * 1.82, -0.22, -length / 2), Sol.ORANGE)
	Geo.box(ramp, Vector3(3.46, 0.09, 0.88), Vector3(0, -0.29, -2.19), Geo.DARK)
	var fleet_name := Geo.label(ramp, "S U N F I N C H", Vector3(0, -0.34, -2.19), 0.34, Geo.PAINT, 180)
	fleet_name.rotation.x = PI / 2
	for i in 13:
		Geo.box(ramp, Vector3(3.23, 0.014, 0.09), Vector3(0, 0.004, -0.16 - i * 0.31), Geo.STEEL)
	for side in [-1, 1]:
		Geo.box(ramp, Vector3(0.24, 0.12, length), Vector3(side * 1.85, 0.05, -length / 2), Sol.ORANGE, true)
		for i in 9:
			Geo.box(ramp, Vector3(0.25, 0.012, 0.14), Vector3(side * 1.85, 0.11, -0.2 - i * 0.46), Geo.DARK, false, Vector3(0, 20, 0))
	Geo.batch_static(ramp)

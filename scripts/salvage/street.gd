extends RefCounted

# What a first visit finds: one furnished Family house with its front door on an asphalt road.
# It is an ordinary layout, so the player can change all of it in the editor.
const HOUSE := Vector2i(0, 2) # Grid cell of the house's rear left corner.
const ROAD_ROW := 7
const DRIVE := Vector2i(10, 4) # From the workshop down to the road.

# Key, position in metres from the middle of the house (X right, Z towards the front door)
# and quarter turns. Turn 0 puts the piece's back to the rear wall, 1 to the left wall.
const FURNISHINGS := [
	# Living room, in the middle.
	["sofa", Vector2(0.0, -5.3), 0],
	["low_table", Vector2(0.0, -4.1), 0],
	["television", Vector2(0.0, -2.6), 2],
	# Kitchen, on the right: units along the back wall, then down the right wall.
	["kitchen_tall", Vector2(4.3, -5.3), 0],
	["kitchen_base", Vector2(5.3, -5.3), 0],
	["oven", Vector2(6.3, -5.3), 0],
	["kitchen_drawers", Vector2(7.3, -5.3), 0],
	["kitchen_base", Vector2(8.3, -5.3), 0],
	["dishwasher", Vector2(8.3, -4.3), 3],
	["kitchen_sink", Vector2(8.3, -3.3), 3],
	["kitchen_drawers", Vector2(8.3, -2.3), 3],
	["fridge", Vector2(8.3, -1.3), 3],
	["countertop_oven", Vector2(8.5, 0.2), 3],
	["microwave", Vector2(8.5, 1.4), 3],
	["dining_table", Vector2(5.8, 1.0), 0],
	["chair", Vector2(5.8, 1.8), 2],
	# Bathroom, middle left.
	["toilet", Vector2(-8.4, -0.9), 1],
	["sink", Vector2(-8.5, 0.0), 1],
	["washer", Vector2(-8.3, 0.9), 1],
	["dryer", Vector2(-7.0, -0.9), 0],
	# Bedrooms, back left and front left.
	["bed", Vector2(-7.5, -4.7), 0],
	["bed", Vector2(-7.5, 4.7), 2],
]

static func lay(layout: RefCounted) -> void:
	_place(layout, "family_house", HOUSE)
	for x in layout.grid.x:
		_place(layout, "road", Vector2i(x, ROAD_ROW))
	for z in range(DRIVE.y, ROAD_ROW):
		_place(layout, "road", Vector2i(DRIVE.x, z))
	var house: Transform3D = layout.pose(0)
	for i in FURNISHINGS.size():
		var row: Array = FURNISHINGS[i]
		var point := house * Vector3(row[1].x, 0, row[1].y)
		var device := {"key": row[0], "x": roundi(point.x / layout.SNAP), "z": roundi(point.z / layout.SNAP),
				"turn": row[2]}
		var problem: String = layout.floor_problem(device)
		assert(problem.is_empty(), "%s: %s" % [row[0], problem])
		layout.floor_devices["device_%d" % (i + 1)] = device

static func _place(layout: RefCounted, key: String, cell: Vector2i) -> void:
	var placed: bool = layout.place({"key": key, "cell": cell, "turn": 0, "size": layout.recipes[key].size})
	assert(placed, "The starting street has to fit the plot")

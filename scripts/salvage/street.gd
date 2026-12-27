extends RefCounted

# What a first visit finds: one furnished Family house with its front door on an asphalt road,
# a driveway beside it with the family's car, a bench by that door and a back yard the family used.
# It is an ordinary layout, so the player can change all of it in the editor.
const HOUSE := Vector2i(0, 1) # Grid cell of the house's rear left corner.
const ROAD_ROW := 7
const DRIVE := Vector2i(10, 4) # From the workshop down to the road.
const DRIVEWAY := Vector2i(7, 4) # The family's own, one cell clear of the house's right side.
# [device key, metres from the middle of the house, quarter turns]. The front is towards +Z.
const YARD := [
	["porch_bench", Vector2(2.5, 6.6), 0],
	["washing_line", Vector2(-4.5, -8.7), 0],
	["garden_table", Vector2(-1.6, -8.3), 0],
	["garden_chair", Vector2(-2.4, -8.3), 1],
	["garden_chair", Vector2(-0.8, -8.3), 3],
	["grill", Vector2(5.2, -8.3), 0],
	["car", Vector2(13.5, 7.5), 0], # On the driveway, nose to the road.
]

static func lay(layout: RefCounted) -> void:
	_place(layout, "family_house", HOUSE)
	for x in layout.grid.x:
		_place(layout, "road", Vector2i(x, ROAD_ROW))
	for z in range(DRIVE.y, ROAD_ROW):
		_place(layout, "road", Vector2i(DRIVE.x, z))
	_place(layout, "driveway", DRIVEWAY)
	var house: Transform3D = layout.pose(0)
	var furnishings: Array = layout.recipes.family_house.source.furnishings() + YARD
	for i in furnishings.size():
		var row: Array = furnishings[i]
		var point := house * Vector3(row[1].x, 0, row[1].y)
		var device := {"key": row[0], "x": roundi(point.x / layout.SNAP), "z": roundi(point.z / layout.SNAP),
				"turn": row[2]}
		if row.size() > 3:
			device.ware = row[3]
		var problem: String = layout.floor_problem(device)
		assert(problem.is_empty(), "%s: %s" % [row[0], problem])
		layout.floor_devices["device_%d" % (i + 1)] = device

static func _place(layout: RefCounted, key: String, cell: Vector2i) -> void:
	var placed: bool = layout.place({"key": key, "cell": cell, "turn": 0, "size": layout.recipes[key].size})
	assert(placed, "The starting street has to fit the plot")

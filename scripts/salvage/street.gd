extends RefCounted

# What a first visit finds: one furnished Family house with its front door on an asphalt road.
# It is an ordinary layout, so the player can change all of it in the editor.
const HOUSE := Vector2i(0, 2) # Grid cell of the house's rear left corner.
const ROAD_ROW := 7
const DRIVE := Vector2i(10, 4) # From the workshop down to the road.

static func lay(layout: RefCounted) -> void:
	_place(layout, "family_house", HOUSE)
	for x in layout.grid.x:
		_place(layout, "road", Vector2i(x, ROAD_ROW))
	for z in range(DRIVE.y, ROAD_ROW):
		_place(layout, "road", Vector2i(DRIVE.x, z))
	var house: Transform3D = layout.pose(0)
	var furnishings: Array = layout.recipes.family_house.source.furnishings()
	for i in furnishings.size():
		var row: Array = furnishings[i]
		var point := house * Vector3(row[1].x, 0, row[1].y)
		var device := {"key": row[0], "x": roundi(point.x / layout.SNAP), "z": roundi(point.z / layout.SNAP),
				"turn": row[2]}
		var problem: String = layout.floor_problem(device)
		assert(problem.is_empty(), "%s: %s" % [row[0], problem])
		layout.floor_devices["device_%d" % (i + 1)] = device

static func _place(layout: RefCounted, key: String, cell: Vector2i) -> void:
	var placed: bool = layout.place({"key": key, "cell": cell, "turn": 0, "size": layout.recipes[key].size})
	assert(placed, "The starting street has to fit the plot")

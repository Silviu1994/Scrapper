extends RefCounted

# What makes a lined house a home from outside: a path of slabs from its door to the driveway, a dead flower
# bed against the front wall, a few slabs from the back door to the table and a picket fence round the lot.
# All of it follows the house, its outer doors and the driveway. Only the fences are solid.
const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const Fence := preload("res://scripts/sites/fence.gd")
const Platform := preload("res://scripts/sites/platform.gd")
const Porch := preload("res://scripts/salvage/porch.gd")
const STEPS_OUT := 3.0 # Metres from the door's wall to where the porch steps end and the path begins.
const PORCH_WIDTH := 5.0 # Kept free in front of a door without a porch, out to STEPS_OUT.
const PATH_WIDTH := 1.0
const PATH_REACH := 24.0 # A driveway farther off than this gets no path.
const SLAB := 0.65 # One paving slab and its gap.
const BED_FROM := Platform.MARGIN + 0.05 # Against the concrete the house stands on.
const BED_DEEP := 0.55
const BED_PIECE := 0.6
const GATE := 4.0 # Width of an opening: straight out from the door, and on the side towards the workshop.
const DRIVE_MARGIN := 0.5 # Open on each side of the driveway.
const FENCE_IN := 0.25 # From the road's edge.
const ROAD_REACH := 5 # Grid cells in front of a door that can hold its road.
const FRONT_YARD := 5.75 # From the door to the front fence where no road says otherwise.
const SIDE_OUT := 2.95 # From a house's end to the fence at its side.
const DRIVE_OUT := 1.0 # From the driveway to the fence outside it: room to open a car door.
const BACK := 3.0 # Depth of the back yard.
const BACK_CLEAR := Vector2(2.5, 2.3) # Kept free before a back door, for its swing.
const SLABS: Array[String] = ["938c7e", "888173", "9c9586"]
const SOIL := "66503c"
const STONE := "8d8574"
const TWIGS: Array[String] = ["6e573c", "7d6446", "8a7050"]
const LEAVES: Array[String] = ["8f7c46", "9a6c3c", "77713f"]
const BLOOMS: Array[String] = ["a95f4c", "bfa15a", "8d6d84"]

static func build(parent: Node3D, plot: PlotLayout) -> void:
	var yard := plan(plot)
	var ground := Geo.group(parent, Vector3.ZERO, "FrontYard")
	var rng := RandomNumberGenerator.new()
	for area: Rect2 in yard.path + yard.back:
		_slab(ground, rng, plot, area)
	for piece: Dictionary in yard.bed:
		_bed(ground, rng, plot, piece)
	Geo.batch_static(ground)
	for mesh in ground.get_children():
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fences := Geo.group(parent, Vector3.ZERO, "YardFences")
	for i in yard.fences.size():
		var run: Dictionary = yard.fences[i]
		var from: Vector2 = plot.corner() + run.from
		var to: Vector2 = plot.corner() + run.to
		Fence.stretch(fences, Vector3(from.x, 0, from.y), Vector3(to.x, 0, to.y), i * 5, run.last)
	Geo.batch_static(fences)

# Ground that grass keeps off, in metres from the plot corner.
static func ground_areas(plot: PlotLayout) -> Array[Rect2]:
	var yard := plan(plot)
	var areas: Array[Rect2] = []
	areas.append_array(yard.path)
	areas.append_array(yard.back)
	for piece: Dictionary in yard.bed:
		areas.append(piece.area)
	return areas

# Where everything goes, in metres from the plot corner:
# "path" from the front door and "back" from the back door, both [Rect2], "bed" [{area, out}],
# "fences" [{from, to, last}], "doors" [Rect2 kept free before a door].
static func plan(plot: PlotLayout) -> Dictionary:
	var houses: Array[Dictionary] = []
	var roads: Array[Rect2] = []
	var drives: Array[Rect2] = []
	var taken: Array[Rect2] = [_metres(Rect2(plot.reserved))] # Nothing of the yard goes here.
	var walls: Array[Rect2] = []
	for i in plot.items.size():
		var item: Dictionary = plot.items[i]
		var area := _metres(Rect2(plot.bounds(item)))
		if item.key == "road":
			roads.append(area)
		elif item.key == "driveway":
			drives.append(area)
		elif plot.recipes[item.key].source is BuildingBlueprint:
			walls.append(area)
			var fittings: Dictionary = item.get("fittings", {})
			if fittings.has(BuildingBlueprint.LINING):
				var doors := Platform.outer_doors(plot.pose(i), Vector2(item.size) * BuildingBlueprint.SPACING, fittings)
				if doors:
					houses.append({"area": area, "porch": _metres(plot.porch_area(item)), "doors": doors.map(func(door: Array) -> Transform3D: return door[0]),
							"front": Porch.door_at(fittings, item.size), "pose": plot.pose(i)})
	for device: Dictionary in plot.floor_devices.values():
		taken.append(_metres(plot.floor_area(device)))
	for item: Dictionary in plot.storage.values():
		taken.append(_metres(plot.storage_area(PlotLayout.Storage.pose(item), PlotLayout.Storage.size(item))))
	for flight in plot.stair_areas():
		taken.append(_metres(flight))
	var porches: Array[Rect2] = []
	for house in houses:
		# The front door is the one with the porch, or else the one nearest a road.
		var front: Transform3D = house.doors[0]
		for door: Transform3D in house.doors:
			if _road_out(plot, door, roads) < _road_out(plot, front, roads):
				front = door
		if is_finite(house.front):
			for door: Transform3D in house.doors:
				var local: Transform3D = house.pose.affine_inverse() * door
				if local.basis.z.z > 0.9 and absf(local.origin.x - house.front) < 0.01:
					front = door
		house.front = front
		for door: Transform3D in house.doors:
			var clear := Vector2(PORCH_WIDTH, STEPS_OUT) if door == front else BACK_CLEAR
			var before := _from_door(plot, door, Rect2(-clear.x * 0.5, 0, clear.x, clear.y))
			if door == front:
				if house.porch.has_area():
					before = house.porch
				house.before = before
			porches.append(before)
	var result := {"path": [] as Array[Rect2], "back": [] as Array[Rect2], "bed": [] as Array[Dictionary],
			"fences": [] as Array[Dictionary], "doors": porches}
	for house in houses:
		var front: Transform3D = house.front
		var solid := walls.duplicate()
		solid.append(taken[0])
		var path := _path(plot, front, drives, solid)
		result.path.append_array(path.filter(func(area: Rect2) -> bool:
			return _free(plot, area, [taken, roads, drives, porches])))
		for door: Transform3D in house.doors:
			if door != front:
				result.back.append_array(_to_table(plot, door).filter(func(area: Rect2) -> bool:
					return _free(plot, area, [walls, taken, roads, drives])))
		result.bed.append_array(_beds(plot, front, house.area, house.before, [walls, taken, roads, drives, porches, result.path]))
		result.fences.append_array(_lot(plot, front, house.area, roads, drives, [walls, taken, roads, porches]))
	return result

static func _metres(cells: Rect2) -> Rect2:
	return Rect2(cells.position * PlotLayout.CELL, cells.size * PlotLayout.CELL)

# Door space has X along the wall and Y out from it.
static func _from_door(plot: PlotLayout, door: Transform3D, area: Rect2) -> Rect2:
	var a := _point(plot, door, area.position)
	return Rect2(a, Vector2.ZERO).expand(_point(plot, door, area.end))

static func _point(plot: PlotLayout, door: Transform3D, at: Vector2) -> Vector2:
	var world := door * Vector3(at.x, 0, at.y)
	return Vector2(world.x, world.z) - plot.corner()

static func _to_door(plot: PlotLayout, door: Transform3D, area: Rect2) -> Rect2:
	var inverse := door.affine_inverse()
	var ends: Array[Vector2] = []
	for point: Vector2 in [area.position, area.end]:
		var local := inverse * Vector3(point.x + plot.corner().x, 0, point.y + plot.corner().y)
		ends.append(Vector2(local.x, local.z))
	return Rect2(ends[0], Vector2.ZERO).expand(ends[1])

# The plot's own board fence, further out than the grid.
static func _boards(plot: PlotLayout) -> Rect2:
	var bounds: Rect2 = SiteManager.YARD.BOUNDS
	return Rect2(bounds.position - plot.corner(), bounds.size)

static func _free(plot: PlotLayout, area: Rect2, lists: Array) -> bool:
	var inner := area.grow(-0.005) # Touching is fine.
	if not _boards(plot).grow(0.06).encloses(inner):
		return false
	return lists.all(func(list: Array) -> bool:
		return not list.any(func(other: Variant) -> bool: return inner.intersects(other if other is Rect2 else other.area)))

# Straight out from where the steps end to the nearest driveway: along the wall, then out if need be.
# A path that would have to cross a house or the workshop is not laid at all.
static func _path(plot: PlotLayout, door: Transform3D, drives: Array[Rect2], solid: Array[Rect2]) -> Array[Rect2]:
	var start := Vector2(0, STEPS_OUT + PATH_WIDTH * 0.5)
	var half := PATH_WIDTH * 0.5
	var drive := Rect2()
	var best := PATH_REACH
	for area in drives:
		var local := _to_door(plot, door, area)
		var near := start.clamp(local.position + Vector2.ONE * half, local.end - Vector2.ONE * half)
		var far := absf(near.x - start.x) + absf(near.y - start.y)
		if far < best:
			best = far
			drive = local
	if not drive.has_area():
		return []
	var goal := start.clamp(drive.position + Vector2.ONE * half, drive.end - Vector2.ONE * half)
	var slabs: Array[Rect2] = []
	var level := is_equal_approx(goal.y, start.y)
	if not is_equal_approx(goal.x, start.x):
		var way := signf(goal.x - start.x)
		var end := (drive.position.x if way > 0 else drive.end.x) if level else goal.x + way * half
		_leg(slabs, plot, door, Vector2(-way * half, start.y), Vector2(end, start.y))
	if not level:
		var way := signf(goal.y - start.y)
		var end := drive.position.y if way > 0 else drive.end.y
		var from := start.y + way * half if not is_equal_approx(goal.x, start.x) else start.y - way * half
		_leg(slabs, plot, door, Vector2(goal.x, from), Vector2(goal.x, end))
	for area in slabs:
		if solid.any(func(other: Rect2) -> bool: return other.intersects(area.grow(-0.005))):
			return []
	return slabs

static func _leg(slabs: Array[Rect2], plot: PlotLayout, door: Transform3D, from: Vector2, to: Vector2) -> void:
	var run := to - from
	var count := maxi(1, roundi(run.length() / SLAB))
	var step := run / count
	var across := Vector2(absf(run.y), absf(run.x)).normalized() * PATH_WIDTH
	for i in count:
		var middle := from + step * (i + 0.5)
		var size := across + step.abs() * 0.88
		slabs.append(_from_door(plot, door, Rect2(middle - size * 0.5, size)))

# Against the wall on both sides of the porch.
static func _beds(plot: PlotLayout, door: Transform3D, house: Rect2, before: Rect2, lists: Array) -> Array[Dictionary]:
	var wall := _to_door(plot, door, house)
	var porch := _to_door(plot, door, before)
	var result: Array[Dictionary] = []
	for side: Vector2 in [Vector2(wall.position.x + 0.3, porch.position.x - 0.1),
			Vector2(porch.end.x + 0.1, wall.end.x - 0.3)]:
		var count := floori((side.y - side.x) / BED_PIECE)
		for i in count:
			var width := (side.y - side.x) / count
			var area := _from_door(plot, door, Rect2(side.x + i * width, BED_FROM, width, BED_DEEP))
			if _free(plot, area, lists):
				result.append({"area": area, "out": Vector2(door.basis.z.x, door.basis.z.z)})
	return result

# How far in front of a door its road begins, or infinity.
static func _road_out(plot: PlotLayout, door: Transform3D, roads: Array[Rect2]) -> float:
	for i in ROAD_REACH:
		var probe := _point(plot, door, Vector2(0, (i + 0.5) * PlotLayout.CELL))
		if roads.any(func(area: Rect2) -> bool: return area.has_point(probe)):
			return i * PlotLayout.CELL
	return INF

# A few slabs from a back door out to the garden table, past the doorstep.
static func _to_table(plot: PlotLayout, door: Transform3D) -> Array[Rect2]:
	var slabs: Array[Rect2] = []
	var start := Vector2(0, Platform.MARGIN + Platform.RAMP)
	for device: Dictionary in plot.floor_devices.values():
		if device.key != "garden_table":
			continue
		var table := _to_door(plot, door, _metres(plot.floor_area(device)))
		var goal := table.get_center()
		if goal.y < start.y or goal.y > 5.0 or absf(goal.x) > 7.0:
			continue
		_leg(slabs, plot, door, start, Vector2(0, goal.y + PATH_WIDTH * 0.5))
		# Stop short of the chair on the near side.
		var way := signf(goal.x)
		var end := goal.x - way * (table.size.x * 0.5 + 0.8)
		if (end - way * PATH_WIDTH * 0.5) * way > 0.3:
			_leg(slabs, plot, door, Vector2(way * PATH_WIDTH * 0.5, goal.y), Vector2(end, goal.y))
		break
	return slabs

# The fence round the lot: along the road, down each side and across the back. Where the plot's
# board fence is close behind or beside the house, the picket fence runs into it instead.
static func _lot(plot: PlotLayout, door: Transform3D, house: Rect2, roads: Array[Rect2],
		drives: Array[Rect2], lists: Array) -> Array[Dictionary]:
	var grid := Rect2(Vector2.ZERO, Vector2(plot.grid) * PlotLayout.CELL).grow(0.06)
	var boards := _to_door(plot, door, _boards(plot))
	var wall := _to_door(plot, door, house)
	var road := _road_out(plot, door, roads)
	var front := FRONT_YARD if road == INF else maxf(road - FENCE_IN, STEPS_OUT)
	var open_front := not grid.has_point(_point(plot, door, Vector2(0, front)))
	if open_front:
		front = boards.end.y
	var back := wall.position.y - BACK
	var open_back := not grid.has_point(_point(plot, door, Vector2(0, back - 0.1)))
	if open_back:
		back = boards.position.y
	var result: Array[Dictionary] = []
	var ends := Vector2.ZERO # Where the two sides stand along the wall.
	for way: float in [-1.0, 1.0]:
		var end := wall.position.x if way < 0 else wall.end.x
		var near := end + way * SIDE_OUT # Beside the house and its back yard.
		var far := near # Beside the driveway, towards the road.
		var head := front
		for area in drives:
			var local := _to_door(plot, door, area)
			var edge := local.position.x if way < 0 else local.end.x
			if (edge - end) * way > 0.0 and local.position.y < front and local.end.y >= front - PlotLayout.CELL:
				far = edge + way * DRIVE_OUT
				head = maxf(local.position.y, back) + 0.05
		var shut := grid.has_point(_point(plot, door, Vector2(near, 0)))
		if not shut:
			near = boards.position.x if way < 0 else boards.end.x
			far = near
		ends[0 if way < 0 else 1] = far
		if not shut:
			continue
		# The upper side has an opening, so loads need not go round by the road.
		var middle := wall.get_center().y
		_line(result, plot, door, Vector2(near, back), Vector2(near, middle - GATE * 0.5), lists)
		_line(result, plot, door, Vector2(near, middle + GATE * 0.5), Vector2(near, head), lists)
		if not is_equal_approx(near, far):
			_line(result, plot, door, Vector2(near, head), Vector2(far, head), lists)
			_line(result, plot, door, Vector2(far, head), Vector2(far, front), lists)
	if not open_back:
		var from := wall.position.x - SIDE_OUT
		var to := wall.end.x + SIDE_OUT
		_line(result, plot, door, Vector2(maxf(from, boards.position.x), back), Vector2(minf(to, boards.end.x), back), lists)
	if open_front:
		return result
	# The front is open before the door and at the driveway.
	var openings: Array[Vector2] = [Vector2(-GATE, GATE) * 0.5]
	for area in drives:
		var local := _to_door(plot, door, area)
		if local.position.y <= front and local.end.y >= front:
			openings.append(Vector2(local.position.x - DRIVE_MARGIN, local.end.x + DRIVE_MARGIN))
	openings.sort()
	var from := ends.x
	for opening: Vector2 in openings + [Vector2(ends.y, ends.y)]:
		if minf(opening.x, ends.y) - from > 0.3:
			_line(result, plot, door, Vector2(from, front), Vector2(minf(opening.x, ends.y), front), lists)
		from = maxf(from, opening.y)
	return result

static func _line(result: Array[Dictionary], plot: PlotLayout, door: Transform3D, from: Vector2, to: Vector2,
		lists: Array) -> void:
	if from.distance_to(to) > 0.3:
		_fence(result, plot, _point(plot, door, from), _point(plot, door, to), lists)

# Cut into lengths of a grid cell or less, leaving out any that something stands on.
static func _fence(result: Array[Dictionary], plot: PlotLayout, from: Vector2, to: Vector2, lists: Array) -> void:
	var count := ceili(from.distance_to(to) / PlotLayout.CELL - 0.001)
	var step := (to - from) / count
	var built: Array[Dictionary] = []
	for i in count:
		var a := from + step * i
		var area := Rect2(a, Vector2.ZERO).expand(a + step).grow(0.05)
		if _free(plot, area, lists):
			built.append({"from": a, "to": a + step, "last": true})
	# A length followed by another leaves the shared post to it.
	for i in built.size() - 1:
		built[i].last = not built[i].to.is_equal_approx(built[i + 1].from)
	result.append_array(built)

static func _slab(ground: Node3D, rng: RandomNumberGenerator, plot: PlotLayout, area: Rect2) -> void:
	var middle := plot.corner() + area.get_center()
	rng.seed = hash(Vector2i(area.position * 20.0))
	# Settled a little out of true after years without care.
	Geo.box(ground, Vector3(area.size.x - 0.03, 0.01, area.size.y - 0.03),
			Vector3(middle.x + rng.randf_range(-0.015, 0.015), 0.016, middle.y + rng.randf_range(-0.015, 0.015)),
			SLABS[rng.randi() % SLABS.size()], false, Vector3(0, rng.randf_range(-2.5, 2.5), 0))

# Bare soil edged with stones, and what is left of the shrubs and flowers.
static func _bed(ground: Node3D, rng: RandomNumberGenerator, plot: PlotLayout, piece: Dictionary) -> void:
	var area: Rect2 = piece.area
	var out: Vector2 = piece.out
	var middle := plot.corner() + area.get_center()
	var along := Vector2(absf(out.y), absf(out.x))
	var width := area.size.dot(along)
	rng.seed = hash(Vector2i(area.position * 20.0))
	Geo.box(ground, Vector3(area.size.x, 0.03, area.size.y), Vector3(middle.x, 0.015, middle.y), SOIL)
	for i in 3:
		var at := middle + out * BED_DEEP * 0.5 + along * width * ((i + 0.5) / 3.0 - 0.5)
		Geo.drum(ground, rng.randf_range(0.06, 0.09), rng.randf_range(0.06, 0.1), Vector3(at.x, 0.035, at.y), STONE,
				Vector3(0, rng.randf() * 360.0, 0), 6, 0.7)
	for i in 2:
		var root := middle + along * width * (i * 0.5 - 0.25 + rng.randf_range(-0.1, 0.1)) - out * rng.randf_range(0.0, 0.14)
		var tall := rng.randf_range(0.25, 0.5)
		for twig in 9:
			var tilt := Vector3(rng.randf_range(-40, 40), 0, rng.randf_range(-40, 40))
			var up := Basis.from_euler(tilt * PI / 180.0) * Vector3.UP
			Geo.drum(ground, 0.011, tall, Vector3(root.x, 0.02, root.y) + up * tall * 0.5,
					TWIGS[rng.randi() % TWIGS.size()], tilt, 3, 0.3)
		var leaf := LEAVES[rng.randi() % LEAVES.size()]
		for clump in rng.randi_range(2, 5):
			var spot := root + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.02, 0.14)
			Geo.drum(ground, rng.randf_range(0.05, 0.1), 0.07, Vector3(spot.x, rng.randf_range(0.1, tall * 0.85), spot.y),
					leaf, Vector3(rng.randf_range(-30, 30), rng.randf() * 360.0, rng.randf_range(-30, 30)), 6, 0.4)
	if rng.randf() < 0.5:
		var at := middle + out * 0.12 + along * width * rng.randf_range(-0.3, 0.3)
		var height := rng.randf_range(0.2, 0.36)
		Geo.drum(ground, 0.008, height, Vector3(at.x, height * 0.5, at.y), TWIGS[2], Vector3.ZERO, 3)
		Geo.drum(ground, 0.045, 0.025, Vector3(at.x, height, at.y), BLOOMS[rng.randi() % BLOOMS.size()],
				Vector3(rng.randf_range(-35, 35), 0, rng.randf_range(-35, 35)), 7)

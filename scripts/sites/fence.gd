extends RefCounted

# Low picket fences between the lots. They are part of the ground: solid, with nothing to take.
const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
# Grid cells the fences cross from top to bottom on the editor map, along the middle of each.
const RUNS: Array[Rect2i] = [Rect2i(16, 0, 1, 7), Rect2i(10, 8, 1, 1)]
const HEIGHT := 1.0
const PICKETS := 20 # In each 3 m cell.
const WOOD := "9a917c" # Paint weathered almost to bare wood.
const POST := "6f6654"

# A fence never moves. A cell built or paved over is left open.
static func cells(plot: PlotLayout) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for run in RUNS:
		for z in range(run.position.y, run.end.y):
			var cell := Vector2i(run.position.x, z)
			var line := Rect2(Vector2(cell) + Vector2(0.48, 0), Vector2(0.04, 1))
			if plot.items.any(func(item: Dictionary) -> bool: return plot.bounds(item).has_point(cell) or plot.porch_area(item).intersects(line)):
				continue
			if plot.floor_devices.values().any(func(device: Dictionary) -> bool: return plot.floor_area(device).intersects(line)):
				continue
			if plot.storage.values().any(func(item: Dictionary) -> bool: return plot.storage_area(PlotLayout.Storage.pose(item), PlotLayout.Storage.size(item)).intersects(line)):
				continue
			result.append(cell)
	return result

static func build(parent: Node3D, plot: PlotLayout) -> void:
	var fence := Geo.group(parent, Vector3.ZERO, "Fences")
	var standing := cells(plot)
	var length := PlotLayout.CELL
	for cell in standing:
		var middle := plot.corner() + (Vector2(cell) + Vector2(0.5, 0.5)) * length
		var at := Vector3(middle.x, 0, middle.y)
		var half := Vector3(0, 0, length * 0.5)
		# The last cell of a run closes it with a third post.
		stretch(fence, at - half, at + half, cell.x * 7 + cell.y * 13, cell + Vector2i.DOWN not in standing)
	Geo.batch_static(fence)

# One solid length of fence, a grid cell long or less, with a post at its start and in its middle.
static func stretch(fence: Node3D, from: Vector3, to: Vector3, seed_value: int, last: bool) -> void:
	var run := to - from
	var length := run.length()
	var at := (from + to) * 0.5
	var turn := Basis(Vector3.UP, atan2(run.x, run.z))
	var yaw := Vector3(0, rad_to_deg(atan2(run.x, run.z)), 0)
	Geo.solid(fence, Vector3(0.1, HEIGHT, length), at + Vector3.UP * HEIGHT * 0.5, yaw)
	for i in 3 if last else 2:
		Geo.box(fence, Vector3(0.1, HEIGHT, 0.1), at + turn * Vector3(0, HEIGHT * 0.5, (i - 1) * length * 0.5), POST, false, yaw)
	for y: float in [0.28, 0.76]:
		Geo.box(fence, Vector3(0.04, 0.08, length), at + Vector3(0, y, 0), POST, false, yaw)
	var pickets := maxi(1, roundi(length / PlotLayout.CELL * PICKETS))
	for i in pickets:
		# Years without care: now and then one is missing or snapped short.
		var wear := posmod(seed_value + i, 23)
		if wear == 0:
			continue
		var tall := 0.55 if wear == 11 else 0.92
		var along := (i + 0.5) / pickets * length - length * 0.5
		Geo.box(fence, Vector3(0.02, tall, 0.09), at + turn * Vector3(0.03, tall * 0.5 + 0.04, along), WOOD, false, yaw)

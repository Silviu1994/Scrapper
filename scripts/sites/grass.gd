extends RefCounted

# Dry patches in the open ground around the houses. Scenery only: nothing to take and nothing to bump into.
const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const RoomFloor := preload("res://scripts/sites/room_floor.gd")
const FrontYard := preload("res://scripts/sites/front_yard.gd")
const STRAW: Array[String] = ["a98f48", "8f793c", "b89f5c", "756b3a"]
const DIRT := "83644a" # Dust that has settled where the grass took hold.
const REACH := 4 # Grid cells from a house that still grow grass.
const TRIES := 3 # Patches a cell can hold.
const BLADES := 80 # Blades in a patch one metre across.
const LEAN := 0.15 # How far a tip can hang past its patch, in metres.

static func build(parent: Node3D, plot: PlotLayout) -> void:
	var grass := Geo.group(parent, Vector3.ZERO, "Grass")
	var houses: Array[Rect2i] = []
	var bare: Array[Rect2i] = [plot.reserved] # Cells that stay clear.
	var steps := RoomFloor.step_areas(plot) # In metres from the plot corner.
	steps.append_array(FrontYard.ground_areas(plot))
	for item: Dictionary in plot.items:
		if item.key in ["road", "driveway"]:
			bare.append(plot.bounds(item))
		elif plot.recipes[item.key].source is BuildingBlueprint:
			houses.append(plot.bounds(item))
			bare.append(plot.bounds(item))
	var rng := RandomNumberGenerator.new()
	for y in plot.grid.y:
		for x in plot.grid.x:
			var cell := Vector2i(x, y)
			if not houses.any(func(house: Rect2i) -> bool: return house.grow(REACH).has_point(cell)):
				continue
			# Seeded by the cell, so a patch stays put when something else moves.
			rng.seed = hash(cell)
			for i in TRIES:
				var middle := (Vector2(cell) + Vector2(rng.randf(), rng.randf())) * PlotLayout.CELL
				var radius := rng.randf_range(0.35, 1.0)
				if rng.randf() < 0.65 and _open(plot, bare, steps, middle, radius + LEAN):
					_patch(grass, rng, plot.corner() + middle, radius)
	Geo.batch_static(grass)
	for piece in grass.get_children():
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Is a circle, in metres from the plot corner, inside the plot, off every bare cell and off the doorsteps?
static func _open(plot: PlotLayout, bare: Array[Rect2i], steps: Array[Rect2], middle: Vector2, radius: float) -> bool:
	if not Rect2(Vector2.ZERO, Vector2(plot.grid) * PlotLayout.CELL).grow(-radius).has_point(middle):
		return false
	if steps.any(func(area: Rect2) -> bool: return middle.distance_to(middle.clamp(area.position, area.end)) < radius):
		return false
	return not bare.any(func(cells: Rect2i) -> bool:
		var area := Rect2(Vector2(cells.position) * PlotLayout.CELL, Vector2(cells.size) * PlotLayout.CELL)
		return middle.distance_to(middle.clamp(area.position, area.end)) < radius)

static func _patch(grass: Node3D, rng: RandomNumberGenerator, middle: Vector2, radius: float) -> void:
	var tint := rng.randi() % STRAW.size()
	# Three overlapping flecks make a ragged edge; their heights differ so they never flicker.
	for i in 3:
		var offset := Vector2.from_angle(rng.randf() * TAU) * radius * 0.35
		Geo.sized_drum(grass, radius * rng.randf_range(0.45, 0.65), 0.002,
				Vector3(middle.x + offset.x, rng.randf_range(0.0125, 0.0155), middle.y + offset.y),
				DIRT, Vector3(0, rng.randf() * 360.0, 0), 7)
	for i in int(BLADES * radius * 2.0):
		# Thicker in the middle, ragged at the rim.
		var spot := middle + Vector2.from_angle(rng.randf() * TAU) * radius * rng.randf()
		var height := rng.randf_range(0.1, 0.32) * (1.0 - 0.4 * spot.distance_to(middle) / radius)
		var tilt := Vector3(rng.randf_range(-28, 28), rng.randf() * 360.0, rng.randf_range(-28, 28))
		var color := STRAW[tint if rng.randf() < 0.75 else rng.randi() % STRAW.size()]
		Geo.sized_drum(grass, 0.018, height, Vector3(spot.x, height * 0.4, spot.y), color, tilt, 3, 0.0)

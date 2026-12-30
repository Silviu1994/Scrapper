extends RefCounted

# The road is part of the ground: nothing to unbolt or carry, and nothing to trip on.
const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const PAINT := "a8a18c" # Faded centre line.

static func build(parent: Node3D, plot: PlotLayout) -> void:
	var road := Geo.group(parent, Vector3.ZERO, "Road")
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://data/materials/asphalt.gdshader")
	surface.set_shader_parameter("aggregate", preload("res://data/materials/quarry.png"))
	var cells := {}
	for item: Dictionary in plot.items:
		if item.key == "road":
			cells[item.cell] = true
	for cell: Vector2i in cells:
		var middle := plot.corner() + (Vector2(cell) + Vector2(0.5, 0.5)) * PlotLayout.CELL
		var at := Vector3(middle.x, 0.017, middle.y)
		Geo.box(road, Vector3(PlotLayout.CELL, 0.012, PlotLayout.CELL), at, Geo.DARK).material_override = surface
		# A dash on straight stretches only, so junctions and corners stay clear.
		var across := cells.has(cell + Vector2i.LEFT) or cells.has(cell + Vector2i.RIGHT)
		var along := cells.has(cell + Vector2i.UP) or cells.has(cell + Vector2i.DOWN)
		if across != along:
			var dash := Vector3(1.4, 0.006, 0.12) if across else Vector3(0.12, 0.006, 1.4)
			Geo.box(road, dash, at + Vector3.UP * 0.006, PAINT)
	var lane := plot.map.road_strip
	if lane.has_area():
		var middle := lane.get_center()
		Geo.box(road, Vector3(lane.size.x, 0.012, lane.size.y), Vector3(middle.x, 0.017, middle.y),
				Geo.DARK).material_override = surface
		var along_x := lane.size.x >= lane.size.y
		var length := lane.size.x if along_x else lane.size.y
		var direction := Vector3.RIGHT if along_x else Vector3.BACK
		var dash := Vector3(1.4, 0.006, 0.12) if along_x else Vector3(0.12, 0.006, 1.4)
		for i in int(length / PlotLayout.CELL):
			var at := Vector3(middle.x, 0.023, middle.y) + direction * (i * PlotLayout.CELL + 1.5 - length * 0.5)
			Geo.box(road, dash, at, PAINT)
	Geo.batch_static(road)
	for piece in road.get_children():
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

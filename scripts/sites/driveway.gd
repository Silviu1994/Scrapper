extends RefCounted

# A pale concrete driveway. Part of the ground, like the road: nothing to take and nothing to trip on.
const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const TOP := 0.022 # Just under the road, over the yard.
const JOINT := "5f5a51"
const CRACK := "6c675d"
const BAY := 3.0 # Metres between expansion joints.

static func build(parent: Node3D, plot: PlotLayout) -> void:
	var drive := Geo.group(parent, Vector3.ZERO, "Driveway")
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://data/materials/driveway.gdshader")
	surface.set_shader_parameter("aggregate", preload("res://data/materials/quarry.png"))
	surface.set_shader_parameter("tint", Color("9b9588"))
	surface.set_shader_parameter("sand", Color("978066"))
	for i in plot.items.size():
		var item: Dictionary = plot.items[i]
		if item.key != "driveway":
			continue
		var slab := Geo.group(drive, Vector3.ZERO, "Slab")
		slab.transform = plot.pose(i)
		_lay(slab, Vector2(item.size) * PlotLayout.CELL, surface, hash(item.cell))
		Geo.batch_static(slab)
		for piece in slab.get_children():
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Drawn along local Z.
static func _lay(slab: Node3D, size: Vector2, surface: Material, seed_value: int) -> void:
	Geo.box(slab, Vector3(size.x, 0.012, size.y), Vector3(0, TOP - 0.006, 0), Geo.DARK).material_override = surface
	for k in range(1, roundi(size.y / BAY)):
		Geo.box(slab, Vector3(size.x, 0.002, 0.035), Vector3(0, TOP, k * BAY - size.y * 0.5), JOINT)
	# A few soft hairline cracks, each wandering in from one side.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for k in 3:
		var side := -1.0 if k % 2 == 0 else 1.0
		var at := Vector2(side * size.x * 0.5, (k + rng.randf_range(0.25, 0.75)) * size.y / 3.0 - size.y * 0.5)
		var heading := Vector2(-side, rng.randf_range(-0.6, 0.6)).normalized()
		for step in rng.randi_range(4, 6):
			var next := at + heading.rotated(rng.randf_range(-0.6, 0.6)) * rng.randf_range(0.14, 0.28)
			var run := next - at
			Geo.box(slab, Vector3(run.length() + 0.004, 0.001, 0.007), Vector3((at.x + next.x) * 0.5, TOP, (at.y + next.y) * 0.5),
					CRACK, false, Vector3(0, -rad_to_deg(run.angle()), 0))
			at = next

extends Station

# One burner takes everything that is not metal.
func setup(caption: String) -> void:
	title = caption
	name = caption
	var color := "6c4a36"
	var width := 1.8
	var depth := 1.2
	var height := 1.08
	var rim := 0.14
	var rim_y := height * 0.5
	var rail_x := width * 0.5 - 0.05
	var rail_z := depth * 0.5 - 0.05
	Geo.hitbox(self, Vector3(width, height, depth))
	Geo.box(self, Vector3(width, 0.12, depth), Vector3(0, -height * 0.5 + 0.06, 0), Geo.DARK)
	for side: int in [-1, 1]:
		Geo.box(self, Vector3(0.10, height, depth), Vector3(side * (width * 0.5 - 0.05), 0, 0), color)
		Geo.box(self, Vector3(width, height, 0.10), Vector3(0, 0, side * (depth * 0.5 - 0.05)), color)
		# The side rails end at the cross rails so only one top face owns each corner.
		Geo.box(self, Vector3(rim, 0.10, 2.0 * rail_z - rim), Vector3(side * rail_x, rim_y, 0), Geo.STEEL)
		Geo.box(self, Vector3(2.0 * rail_x + rim, 0.10, rim), Vector3(0, rim_y, side * rail_z), Geo.STEEL)
	# Recess the lid below the rim while leaving its edges seated behind the rails.
	Geo.box(self, Vector3(width - 0.14, 0.12, depth - 0.12), Vector3(0, rim_y - 0.03, 0), Geo.DARK)
	Geo.drum(self, 0.13, 0.54, Vector3(0.61, height * 0.5 + 0.27, -0.37), Geo.STEEL)
	Geo.drum(self, 0.21, 0.055, Vector3(0.61, height * 0.5 + 0.55, -0.37), Geo.DARK)
	Geo.box(self, Vector3(0.68, 0.28, 0.048), Vector3(0, -0.19, depth * 0.5 + 0.012), Geo.RUBBER)
	Geo.box(self, Vector3(0.18, 0.035, 0.04), Vector3(0, -0.12, depth * 0.5 + 0.043), Geo.ORANGE)
	Geo.label(self, title.to_upper(), Vector3(0, height * 0.32, depth * 0.5 + 0.022), 0.105, Geo.PAINT)

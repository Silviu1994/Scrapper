extends Station

func setup(caption: String) -> void:
	title = caption
	name = caption
	var burner := title == "Wood burner"
	var color := "6c4a36" if burner else "526b69"
	var width := 1.8
	var depth := 1.2
	var height := 1.08 if burner else 0.94
	Geo.hitbox(self, Vector3(width, height, depth))
	Geo.box(self, Vector3(width, 0.12, depth), Vector3(0, -height * 0.5 + 0.06, 0), Geo.DARK)
	for side: int in [-1, 1]:
		Geo.box(self, Vector3(0.10, height, depth), Vector3(side * (width * 0.5 - 0.05), 0, 0), color)
		Geo.box(self, Vector3(width, height, 0.10), Vector3(0, 0, side * (depth * 0.5 - 0.05)), color)
		Geo.box(self, Vector3(0.14, 0.10, depth + 0.03), Vector3(side * (width * 0.5 - 0.05), height * 0.5, 0), Geo.STEEL)
		Geo.box(self, Vector3(width, 0.10, 0.14), Vector3(0, height * 0.5, side * (depth * 0.5 - 0.05)), Geo.STEEL)
	if burner:
		Geo.box(self, Vector3(width - 0.14, 0.12, depth - 0.12), Vector3(0, height * 0.5 - 0.01, 0), Geo.DARK)
		Geo.drum(self, 0.13, 0.54, Vector3(0.61, height * 0.5 + 0.27, -0.37), Geo.STEEL)
		Geo.drum(self, 0.21, 0.055, Vector3(0.61, height * 0.5 + 0.55, -0.37), Geo.DARK)
		Geo.box(self, Vector3(0.68, 0.28, 0.048), Vector3(0, -0.19, depth * 0.5 + 0.012), Geo.RUBBER)
		Geo.box(self, Vector3(0.18, 0.035, 0.04), Vector3(0, -0.12, depth * 0.5 + 0.043), Geo.ORANGE)
	else:
		for side: int in [-1, 1]:
			Geo.box(self, Vector3(0.12, 0.52, 0.05), Vector3(side * 0.64, -0.04, depth * 0.5), Geo.STEEL)
	Geo.label(self, title.to_upper(), Vector3(0, height * 0.32, depth * 0.5 + 0.022), 0.105, Geo.PAINT)

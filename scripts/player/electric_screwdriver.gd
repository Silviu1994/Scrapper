extends CordlessTool

# The booth's screwdriver: a slim motor housing and a thin cross bit.

func _init() -> void:
	name = "ElectricScrewdriver"
	rest = Vector3(0.118, -0.058, -0.37)
	working_offset = Vector3(-0.05, 0.022, -0.03)
	pose = Vector3(9, 27, 7)
	turns = 7.0

func _build(spin: Node3D, body: Node3D) -> void:
	for i in 2:
		Geo.box(spin, Vector3(0.012, 0.003, 0.012), Vector3(0, 0, 0.006), Geo.EDGE, false, Vector3(0, 0, i * 90))
	Geo.drum(spin, 0.0046, 0.052, Vector3(0, 0, 0.034), "bfc7cb", AXIS, 6)
	# The chuck widens to the back. One orange mark shows it turning.
	Geo.drum(spin, 0.011, 0.034, Vector3(0, 0, 0.075), Geo.STEEL, AXIS, 6, 1.55)
	Geo.box(spin, Vector3(0.006, 0.004, 0.022), Vector3(0, 0.0125, 0.077), Sol.ORANGE, false, Vector3(-9, 0, 0))
	Geo.drum(body, 0.024, 0.012, Vector3(0, 0, 0.098), Sol.ORANGE, AXIS)
	Geo.rounded_box(body, Vector3(0.056, 0.062, 0.108), Vector3(0, 0, 0.156), CREAM, 0.022)
	Geo.rounded_box(body, Vector3(0.048, 0.054, 0.024), Vector3(0, 0, 0.212), Geo.STEEL, 0.01)
	for side: int in [-1, 1]:
		for i in 3:
			Geo.box(body, Vector3(0.003, 0.024, 0.005), Vector3(side * 0.028, 0.002, 0.18 + i * 0.01), Geo.DARK)
		Geo.box(body, Vector3(0.003, 0.007, 0.07), Vector3(side * 0.028, -0.019, 0.146), Sol.ORANGE)
	_badge(body, Vector3(-0.0292, 0.004, 0.145), 0.036)
	_grip(body, Vector3(0, -0.022, 0.165), 0.032)

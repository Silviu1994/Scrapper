extends RefCounted

# The cutter, along -Z: in the player's hand and hanging on the workshop's tool wall.

# Returns the arc's tip and the two fittings the plasma cut uses.
static func build(body: Node3D) -> Dictionary:
	Geo.box(body, Vector3(0.19, 0.17, 0.43), Vector3.ZERO, Geo.DARK)
	Geo.box(body, Vector3(0.206, 0.185, 0.23), Vector3(0, 0.005, -0.034), "b65b23")
	Geo.box(body, Vector3(0.21, 0.009, 0.23), Vector3(0, 0.05, -0.034), "cda472")
	for z in [-0.135,0.065]:
		for y in [-0.04,0.071]:
			Geo.drum(body,0.009,0.009,Vector3(-0.104,y,z),Geo.DARK,Vector3(0,0,90),6)
			Geo.drum(body,0.0045,0.01,Vector3(-0.105,y,z),Geo.EDGE,Vector3(0,0,90),6)
	for z in [0.092,0.178]:
		Geo.box(body, Vector3(0.202,0.18,0.014),Vector3(0,0,z),Geo.RUBBER)
	for i in 5:
		Geo.box(body, Vector3(0.211, 0.06, 0.013), Vector3(0, -0.003, -0.11 + 0.03 * i), Geo.DARK, false, Vector3(24, 0, 0))
	Geo.box(body, Vector3(0.164, 0.16, 0.055), Vector3(0, 0, 0.22), Geo.STEEL)
	Geo.rounded_box(body, Vector3(0.13, 0.048, 0.19), Vector3(0, 0.091, 0.03), Geo.STEEL, 0.012)
	Geo.rounded_box(body, Vector3(0.1, 0.01, 0.15), Vector3(0, 0.116, 0.03), Geo.RUBBER, 0.004)
	for i in 5:
		Geo.box(body, Vector3(0.069, 0.005, 0.013), Vector3(0, 0.122, -0.023 + i * 0.026), "68d7e3", false, Vector3.ZERO, true)
	for i in 4:
		Geo.box(body, Vector3(0.19, 0.2, 0.02), Vector3(0, 0, -0.16 - 0.025 * i), Geo.STEEL)
	for side in [-1, 1]:
		Geo.box(body, Vector3(0.038, 0.065, 0.145), Vector3(side * 0.056, 0, -0.297), Geo.PAINT)
		Geo.box(body, Vector3(0.04, 0.04, 0.054), Vector3(side * 0.056, 0, -0.377), Geo.ORANGE)
	Geo.drum(body, 0.039, 0.125, Vector3(0, 0, -0.289), Geo.DARK, Vector3(90, 0, 0))
	var tip := Geo.group(body, Vector3(0, 0, -0.36), "Arc")
	Geo.box(tip, Vector3(0.05, 0.05, 0.035), Vector3.ZERO, Geo.LIGHT, false, Vector3.ZERO, true)
	var power_kit := Geo.group(body, Vector3.ZERO, "PoweredCutter")
	Geo.rounded_box(power_kit, Vector3(0.245, 0.2, 0.235), Vector3(0, 0, -0.035), "167480", 0.017)
	var plasma_coil := Geo.group(power_kit, Vector3.ZERO, "PlasmaCoil")
	for side in [-1, 1]:
		for i in 3:
			Geo.box(plasma_coil, Vector3(0.051, 0.009, 0.018), Vector3(side * 0.106, 0.106, -0.12 + i * 0.048), "b68aff", false, Vector3.ZERO, true)
		Geo.rounded_box(power_kit, Vector3(0.046, 0.074, 0.33), Vector3(side * 0.106, 0.066, -0.081), "b8bcb4", 0.011)
		Geo.rounded_box(power_kit, Vector3(0.009, 0.032, 0.234), Vector3(side * 0.129, 0.062, -0.064), Geo.RUBBER, 0.004)
		Geo.box(power_kit, Vector3(0.005, 0.012, 0.212), Vector3(side * 0.132, 0.062, -0.064), Geo.LIGHT, false, Vector3.ZERO, true)
		for z in [-0.214, 0.058]:
			Geo.drum(power_kit, 0.008, 0.005, Vector3(side * 0.129, 0.062, z), Geo.DARK, Vector3(0, 0, 90), 6)
			Geo.drum(power_kit, 0.004, 0.006, Vector3(side * 0.129, 0.062, z), Geo.EDGE, Vector3(0, 0, 90), 6)
		Geo.drum(power_kit, 0.045, 0.31, Vector3(side * 0.099, -0.024, -0.15), Geo.DARK, Vector3(90, 0, 0))
		for i in 4:
			Geo.drum(power_kit, 0.049, 0.028, Vector3(side * 0.099, -0.024, -0.07 - i * 0.056), Geo.ORANGE, Vector3(90, 0, 0))
	for group: Node3D in [body, power_kit, plasma_coil]:
		Geo.batch_static(group)
	return {"tip": tip, "power": power_kit, "plasma": plasma_coil}

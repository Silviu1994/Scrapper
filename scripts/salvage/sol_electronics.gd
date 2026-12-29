extends RefCounted

const Sol := preload("res://scripts/salvage/sol_component.gd")
const AXIS := Vector3(90, 0, 0)
const JADE := "175842"
const TRACK := "80a751"
const GOLD := "e0b15a"
const TIN := "c8cbc2"

# Service faces point towards +Z. All details belong to the detachable
# shell, including the solder side visible when a board leaves the machine.
static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.module:
		"motherboard": _board(root)
		"transformer": _transformer(root)
		"magnetron": _magnetron(root)

static func _trace(root: Node3D, a: Vector2, b: Vector2, z: float) -> void:
	var mid := (a + b) * 0.5
	var delta := b - a
	Geo.box(root, Vector3(delta.length() + 0.0007, 0.0016, 0.0007),
		Vector3(mid.x, mid.y, z), TRACK, false, Vector3(0, 0, rad_to_deg(delta.angle())))

static func _board(root: Node3D) -> void:
	# Front face at zero leaves 25 mm for the highest packages. Keep the
	# screw sleeves at ±125 mm clear of the two banks of components.
	Geo.rounded_box(root, Vector3(0.30, 0.20, 0.012), Vector3(0, 0, -0.006), JADE, 0.004)
	Geo.box(root, Vector3(0.293, 0.002, 0.003), Vector3(0, 0.099, -0.006), GOLD)
	for side: int in [-1, 1]:
		# Gold fingers wrap the board edge. Fan out to the processor on
		# the front, then to the two rows of solder pads on the reverse.
		for i in 6:
			var x := side * (0.008 + i * 0.016)
			Geo.box(root, Vector3(0.011, 0.02, 0.014), Vector3(x, -0.089, -0.006), GOLD)
			var pin := Vector2(side * (0.004 + i * 0.008), -0.04)
			var start := Vector2(x, -0.08)
			var elbow := Vector2(x, -0.074 + i * 0.002)
			var bend := Vector2(pin.x, elbow.y + absf(x - pin.x))
			_trace(root, start, elbow, 0.0002)
			_trace(root, elbow, bend, 0.0002)
			_trace(root, bend, pin, 0.0002)
			var pad := Vector2(x, 0.066 - i * 0.01)
			_trace(root, start, pad, -0.0122)
			_trace(root, pad, Vector2(side * 0.103, pad.y), -0.0122)
			Geo.drum(root, 0.003, 0.002, Vector3(side * 0.103, pad.y, -0.013), TIN, AXIS, 12)
		# Two narrow memory packages, with independent plated legs.
		var chip_x := side * 0.081
		Geo.box(root, Vector3(0.025, 0.066, 0.011), Vector3(chip_x, 0, 0.006), Sol.INK)
		for i in 8:
			var y := (i - 3.5) * 0.008
			Geo.box(root, Vector3(0.036, 0.003, 0.004), Vector3(chip_x, y, 0.002), TIN)
			Geo.box(root, Vector3(0.01, 0.003, 0.004), Vector3(side * 0.048, y, 0.002), GOLD)
			Geo.box(root, Vector3(0.012, 0.0016, 0.0007), Vector3(side * 0.058, y, 0.0002), TRACK)
		Geo.drum(root, 0.0024, 0.001, Vector3(chip_x, 0.026, 0.0115), Sol.CREAM, AXIS, 12)
		for i in 3:
			var cap := Vector3(side * (0.064 + i * 0.03), 0.069, 0)
			Geo.drum(root, 0.012, 0.021, cap + Vector3.BACK * 0.0105, Sol.IRON, AXIS, 20)
			Geo.drum(root, 0.010, 0.002, cap + Vector3.BACK * 0.022, TIN, AXIS, 20)
			Geo.box(root, Vector3(0.014, 0.0016, 0.001), cap + Vector3.BACK * 0.023, Sol.INK)
			var fuse := Vector3(side * 0.121, -0.041 - i * 0.014, 0.003)
			Geo.box(root, Vector3(0.024, 0.008, 0.005), fuse, TIN)
			Geo.box(root, Vector3(0.015, 0.008, 0.006), fuse, Sol.CREAM)
	Geo.rounded_box(root, Vector3(0.094, 0.083, 0.015), Vector3(0, 0, 0.008), Sol.IRON, 0.003)
	Sol.plate(root, Vector3(0.078, 0.061, 0.005), Vector3(0, 0, 0.017), Sol.STEEL, 0.002, false)
	Sol.tag(root, Vector3(0, 0, 0.0195), 0.069, "MB-01")
	Geo.rounded_box(root, Vector3(0.09, 0.031, 0.021), Vector3(0, 0.073, 0.0105), Sol.ORANGE, 0.003)
	for i in 5:
		var p := Vector3((i - 2) * 0.017, 0.073, 0.021)
		Geo.box(root, Vector3(0.012, 0.017, 0.001), p, Sol.INK)
		Geo.box(root, Vector3(0.004, 0.009, 0.002), p, GOLD)

static func _transformer(root: Node3D) -> void:
	# The iron yokes bridge the coil pair. Each winding is narrow enough
	# to pass between the two through-bolt channels.
	Sol.plate(root, Vector3(0.20, 0.19, 0.012), Vector3(0, 0, -0.093), Sol.IRON, 0.005)
	for side: int in [-1, 1]:
		var y := side * 0.076
		Sol.plate(root, Vector3(0.184, 0.039, 0.18), Vector3(0, y, 0.003), Sol.IRON, 0.007)
		Geo.box(root, Vector3(0.184, 0.007, 0.176), Vector3(0, side * 0.055, 0.002), Sol.CREAM)
		Geo.box(root, Vector3(0.029, 0.125, 0.13), Vector3(side * 0.074, 0, -0.015), Sol.IRON)
		for i in 7:
			Geo.box(root, Vector3(0.003, 0.112, 0.012), Vector3(side * 0.089, 0, -0.069 + i * 0.018), Sol.STEEL)
		var x := side * 0.025
		Geo.box(root, Vector3(0.046, 0.12, 0.143), Vector3(x, 0, 0), Sol.INK)
		for i in 12:
			var p := Vector3(x, (i - 5.5) * 0.0085, 0)
			Geo.box(root, Vector3(0.047, 0.0076, 0.155), p, Sol.COPPER)
			Geo.drum(root, 0.0039, 0.046, p + Vector3.BACK * 0.077, Sol.COPPER, Vector3(0, 0, 90), 12)
		for i in 3:
			var post := Vector3(side * (0.019 + i * 0.025), -0.076, 0.094)
			Geo.drum(root, 0.01, 0.005, post, Sol.ORANGE, AXIS, 16)
			Geo.drum(root, 0.005, 0.005, post + Vector3.BACK * 0.003, Sol.BRASS, AXIS, 16)
		for i in 8:
			Geo.box(root, Vector3(0.132, 0.003, 0.002), Vector3(0, side * 0.076 + (i - 3.5) * 0.004, -0.099), Sol.STEEL)
	Sol.tag(root, Vector3(0, 0.076, 0.093), 0.08, "TX-02")

static func _magnetron(root: Node3D) -> void:
	# Open fins flank the narrow ceramic antenna. The two bolt sleeves
	# take up the middle 50 mm on either side of the antenna.
	Sol.plate(root, Vector3(0.15, 0.15, 0.012), Vector3(0, 0, -0.09), Sol.IRON, 0.006)
	Geo.drum(root, 0.048, 0.004, Vector3(0, 0, -0.097), Sol.STEEL, AXIS, 32)
	Geo.drum(root, 0.032, 0.003, Vector3(0, 0, -0.0985), Sol.INK, AXIS, 32)
	Sol.cylinder(root, 0.041, 0.126, Vector3(0, 0, -0.021), Sol.IRON)
	for side: int in [-1, 1]:
		for i in 8:
			Geo.box(root, Vector3(0.137, 0.038, 0.006), Vector3(0, side * 0.045, -0.074 + i * 0.016), TIN)
		Sol.plate(root, Vector3(0.145, 0.011, 0.132), Vector3(0, side * 0.069, -0.018), Sol.STEEL, 0.004)
		Sol.plate(root, Vector3(0.139, 0.038, 0.017), Vector3(0, side * 0.052, 0.047), Sol.IRON, 0.006)
		Geo.drum(root, 0.01, 0.015, Vector3(side * 0.019, -0.052, 0.06), Sol.ORANGE, AXIS, 16)
		Geo.drum(root, 0.006, 0.01, Vector3(side * 0.019, -0.052, 0.071), GOLD, AXIS, 16)
	Sol.tag(root, Vector3(0, 0.052, 0.0555), 0.077, "MG-03")
	Sol.cylinder(root, 0.024, 0.035, Vector3(0, 0, 0.056), Sol.CREAM, AXIS, 32, false)
	for i in 3:
		Geo.drum(root, 0.025, 0.003, Vector3(0, 0, 0.047 + i * 0.01), Sol.CREAM, AXIS, 24)
	Sol.cylinder(root, 0.016, 0.026, Vector3(0, 0, 0.086), Sol.COPPER)
	Geo.drum(root, 0.009, 0.002, Vector3(0, 0, 0.099), Sol.INK, AXIS, 24)

extends RefCounted

const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const CabShell := preload("res://scripts/factory/cab_shell.gd")
const Toys := preload("res://scripts/salvage/toy_box_art.gd")
const DriverSeat := preload("res://scripts/vehicles/driver_seat_art.gd")
const PLACE_LABEL := "PlaceName" # On the dash's screen: where the truck stands.
const DASH_SCREEN := "DashScreen"
const BEAR := Vector3(0.2, 0.42, 0.18) # The toy box's own bear.
const CAR := Vector3(0.14, 0.09, 0.082)
const AMBER := "ffbf72"
const TEAL := "365555"
const CLAY := "b74e32"
const OCHRE := "efab49"
const WOOD := "925635"
const LINEN := "b99f7c"
const Layout := preload("res://scripts/factory/truck_layout.gd")
const IW := Layout.CAB_INSIDE
const BACK := Layout.WALL_END # The inner face of the rear wall.
const BED_MIDDLE := 1.42 # Along the cab.
const DASH := Layout.CAB_DEPTH - 0.91 # The console stands under the windscreen.
const DOOR := Vector2(Layout.SIDE_DOOR_FROM, Layout.SIDE_DOOR_TO)
const RADIO := Vector3(IW - 0.43, 1.45, 1.35)
const PICTURE := Vector3(IW - 0.33, 1.38, 2.16) # Nose side of the radio, short of the doorway.

static func build(cab: Node3D) -> void:
	# All dimensions are local to the cab: the floor in the middle of its rear face, +Z to the nose.
	_lining(cab)
	_helm(cab)
	# In front of the wheel, swung a little to the aisle as it was left.
	DriverSeat.place(cab, WheelSeat.SEAT, -8.0)
	cab.add_child(WheelSeat.new())
	_berth(cab)
	_house_side(cab)
	_entry(cab)

# A plank floor, warm lower walls of wood under cream panels, and a soft ceiling.
static func _lining(cab: Node3D) -> void:
	var front := Layout.CAB_DEPTH - 0.3
	Geo.solid(cab, Vector3(Layout.CAB_WIDTH * 2.0, 0.64, Layout.CAB_DEPTH), Vector3(0, -0.32, Layout.CAB_DEPTH * 0.5))
	for i in 14:
		var x := (i - 6.5) * IW * 2.0 / 14.0
		Geo.box(cab, Vector3(IW * 2.0 / 14.0 - 0.008, 0.08, front), Vector3(x, -0.04, front * 0.5),
				["7b5237", "704a32", "835a3c"][i % 3])
	for side: int in [-1, 1]:
		_side_wall(cab, side, front)
	# Ceiling liner with its ribs, a roof hatch and the lamp.
	Finish.plate(cab, Vector3(IW * 2.0, 0.04, front - BACK), Vector3(0, 2.645, (front + BACK) * 0.5), Finish.CREAM, 0.015)
	for z: float in [0.9, 2.35, Layout.CAB_DEPTH - 1.1]:
		Geo.box(cab, Vector3(IW * 2.0, 0.05, 0.1), Vector3(0, 2.61, z), WOOD)
	Geo.box(cab, Vector3(0.9, 0.04, 0.8), Vector3(-0.3, 2.615, 1.62), Finish.IRON)
	Geo.box(cab, Vector3(0.78, 0.045, 0.68), Vector3(-0.3, 2.605, 1.62), "7ea2ae", false, Vector3.ZERO, true)
	Geo.drum(cab, 0.17, 0.05, Vector3(0.55, 2.6, 1.62), Geo.DARK, Vector3.ZERO, 24)
	Geo.drum(cab, 0.135, 0.06, Vector3(0.55, 2.585, 1.62), "ffe2ad", Vector3.ZERO, 24).material_override = Geo.material("ffe2ad", true)
	Geo.lamp(cab, Vector3(0.4, 2.3, 1.7), "ffcf95", 0.75, 3.6)
	Geo.lamp(cab, Vector3(-0.2, 2.1, DASH - 0.04), "ffe0b8", 0.3, 2.4)

# Behind the doorway and ahead of it, the doorway's wooden frame, and the quarter window's dressing.
static func _side_wall(cab: Node3D, side: int, front: float) -> void:
	var x := side * (IW - 0.015)
	for span: Vector2 in [Vector2(BACK, DOOR.x), Vector2(DOOR.y, front)]:
		# Wainscot boards and a rail.
		var run := span.y - span.x
		var boards := ceili(run / 0.245)
		for i in boards:
			Geo.box(cab, Vector3(0.03, 0.9, run / boards - 0.007),
					Vector3(x, 0.46, span.x + run / boards * (i + 0.5)), WOOD if i % 2 else "85502f")
		Geo.box(cab, Vector3(0.055, 0.06, run), Vector3(x, 0.94, span.x + run * 0.5), "5f3a23")
	# A cream panel above the rail, and the orange strip along the top.
	var panel := Vector2(BACK + 0.04, DOOR.x - 0.08)
	Finish.plate(cab, Vector3(0.04, 1.6, panel.y - panel.x), Vector3(x, 1.78, (panel.x + panel.y) * 0.5), Finish.CREAM, 0.018)
	Geo.box(cab, Vector3(0.035, 0.12, front - BACK - 0.04), Vector3(x, 2.57, (front + BACK) * 0.5), Sol.ORANGE)
	for z: float in [DOOR.x - 0.035, DOOR.y + 0.035]:
		Geo.box(cab, Vector3(0.06, CabShell.HEAD, 0.07), Vector3(x, CabShell.HEAD * 0.5, z), WOOD)
	Geo.box(cab, Vector3(0.06, 0.07, DOOR.y - DOOR.x + 0.14), Vector3(x, CabShell.HEAD + 0.035, (DOOR.x + DOOR.y) * 0.5), WOOD)
	# The window's sill, frame and a gathered curtain at each end.
	var window: Vector2 = CabShell.WINDOW
	var mid := (window.x + window.y) * 0.5
	var long := window.y - window.x + 0.12
	Geo.box(cab, Vector3(0.14, 0.05, long), Vector3(side * (IW - 0.04), 1.1, mid), WOOD)
	Geo.box(cab, Vector3(0.06, 0.05, long), Vector3(x, 2.44, mid), Finish.STEEL)
	for end: int in [-1, 1]:
		for fold in 3:
			Geo.drum(cab, 0.028, 1.27, Vector3(side * (IW - 0.055 - fold % 2 * 0.02), 1.77, mid + end * (long * 0.5 - 0.03 - fold * 0.04)), CLAY if fold % 2 else "a0432c", Vector3.ZERO, 8, 0.75)
		Geo.box(cab, Vector3(0.11, 0.05, 0.13), Vector3(side * (IW - 0.06), 1.62, mid + end * (long * 0.5 - 0.07)), OCHRE)
	Geo.drum(cab, 0.014, long + 0.1, Vector3(side * (IW - 0.06), 2.41, mid), Geo.DARK, Vector3(90, 0, 0), 8)

static func _helm(cab: Node3D) -> void:
	# A body of its own, so nobody walks into the windscreen.
	var helm := StaticBody3D.new()
	helm.name = "Dashboard"
	cab.add_child(helm)
	helm.position = Vector3(0, 1.05, DASH)
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(IW * 2.0, 1.1, 0.78)
	var collider := CollisionShape3D.new()
	collider.shape = bounds
	collider.position = Vector3(0, -0.5, 0.18)
	helm.add_child(collider)
	# The dash runs on to both walls.
	for side: int in [-1, 1]:
		var x := side * (IW + 1.28) * 0.5
		var width := IW - 1.28
		Finish.plate(helm, Vector3(width, 0.98, 0.6), Vector3(x, -0.55, 0.3), Finish.IRON, 0.03)
		Geo.box(helm, Vector3(width, 0.1, 0.74), Vector3(x, -0.02, 0.24), Geo.DARK)
		Geo.box(helm, Vector3(width, 0.02, 0.76), Vector3(x, 0.035, 0.24), Sol.ORANGE)
		for i in 5:
			Geo.box(helm, Vector3(width - 0.2, 0.03, 0.02), Vector3(x, -0.24 - i * 0.07, -0.005), Geo.RUBBER)
		Geo.box(helm, Vector3(width - 0.36, 0.035, 0.03), Vector3(x, -0.72, -0.01), Finish.STEEL)
	Finish.plate(helm, Vector3(2.4, 1.02, 0.76), Vector3(0, -0.54, 0.2), Finish.CREAM, 0.065)
	var badge := Geo.group(helm, Vector3(0, -0.49, -0.19), "ConsoleBadge")
	badge.rotation.y = PI
	Sol.badge(badge, Vector3.ZERO, 0.46)
	Geo.box(helm, Vector3(2.44, 0.16, 0.8), Vector3(0, -0.96, 0.2), Geo.RUBBER)
	Geo.box(helm, Vector3(2.56, 0.12, 0.86), Vector3(0, 0.01, 0.18), Geo.DARK)
	Geo.box(helm, Vector3(2.56, 0.025, 0.88), Vector3(0, 0.035, 0.18), Sol.ORANGE)
	# A low screen, under the line of the road.
	# On its own, as it is put away while the driver reads the road computer.
	var screen := Geo.group(cab, helm.position, DASH_SCREEN)
	Geo.box(screen, Vector3(0.82, 0.35, 0.2), Vector3(0, 0.23, 0.36), Geo.DARK)
	Geo.box(screen, Vector3(0.86, 0.045, 0.25), Vector3(0, 0.42, 0.34), Sol.ORANGE)
	Geo.box(screen, Vector3(0.74, 0.27, 0.03), Vector3(0, 0.23, 0.25), "0a2730", false, Vector3.ZERO, true)
	Geo.label(screen, "P A R K E D", Vector3(0, 0.27, 0.233), 0.095, Geo.LIGHT, 180)
	Geo.label(screen, "MY PLOT", Vector3(0, 0.155, 0.233), 0.056, AMBER, 180).name = PLACE_LABEL
	# A pressure dial on each side, and the slats below.
	for side: int in [-1, 1]:
		var x: float = side * 0.75
		Finish.plate(helm, Vector3(0.48, 0.36, 0.22), Vector3(x, 0.23, 0.36), Finish.CREAM, 0.043)
		Geo.drum(helm, 0.14, 0.06, Vector3(x, 0.245, 0.23), Geo.RUBBER, Vector3(90, 0, 0), 24)
		Geo.drum(helm, 0.117, 0.02, Vector3(x, 0.245, 0.197), Geo.PAINT, Vector3(90, 0, 0), 24)
		for i in 11:
			var angle := deg_to_rad(-120.0 + i * 24)
			var pos := Vector3(x + sin(angle) * 0.093, 0.245 + cos(angle) * 0.093, 0.184)
			Geo.box(helm, Vector3(0.01, 0.024, 0.01), pos, CLAY if i > 8 else Geo.DARK, false, Vector3(0, 0, -rad_to_deg(angle)))
		Geo.box(helm, Vector3(0.012, 0.11, 0.01), Vector3(x + side * 0.024, 0.275, 0.176), CLAY, false, Vector3(0, 0, -39 * side))
		Geo.drum(helm, 0.022, 0.025, Vector3(x, 0.245, 0.174), Geo.DARK, Vector3(90, 0, 0))
		for i in 6:
			Geo.box(helm, Vector3(0.7, 0.045, 0.05), Vector3(x, -0.32 - i * 0.074, -0.18), Geo.DARK)
	_steering_wheel(helm, Vector3(0.74, 0.14, -0.37))
	for i in 8:
		Geo.box(helm, Vector3(0.084, 0.034, 0.07), Vector3((i - 3.5) * 0.11, 0.08, -0.085), AMBER if i < 2 else Geo.LIGHT, false, Vector3.ZERO, i < 5)
	_mug(helm, Vector3(-1.11, 0.07, -0.04))
	# On a node of its own, as it is one of the player's things.
	var plant := Geo.group(helm, Vector3(1.12, 0.07, 0.14), "Plant")
	_plant(plant, Vector3.ZERO)
	Geo.batch_static(plant)
	# A child's wooden car by the plant, clear of the wheel, the screen and the dials.
	_toy(helm, "toy_car", CAR, "ToyCar", Vector3(1.11, 0.07, -0.12), Vector3(0, -18, 0))
	# Clipped to the edge of the dash, beside the wheel and below everything on top of it.
	IdBadge.hang(helm, Vector3(1.29, -0.05, -0.272), 180.0)
	Geo.batch_static(helm)

static func _steering_wheel(helm: Node3D, at: Vector3) -> void:
	# The column comes out of the dash below the dial.
	Geo.drum(helm, 0.032, 0.36, at + Vector3(0, -0.075, 0.13), Geo.DARK, Vector3(118, 0, 0), 12)
	var wheel := Geo.group(helm, at, "SteeringWheel")
	wheel.rotation_degrees.x = 27
	for i in 32:
		var angle := TAU * i / 32.0
		Geo.box(wheel, Vector3(0.05, 0.036, 0.036), Vector3(cos(angle), sin(angle), 0) * 0.23,
				CLAY if i > 5 and i < 11 else Geo.RUBBER, false, Vector3(0, 0, rad_to_deg(angle) + 90))
	for angle: float in [0.0, PI, PI * 1.5]:
		var out := Vector3(cos(angle), sin(angle), 0)
		Geo.box(wheel, Vector3(0.22, 0.03, 0.018), out * 0.11, Finish.STEEL, false, Vector3(0, 0, rad_to_deg(angle)))
	Geo.drum(wheel, 0.065, 0.045, Vector3.ZERO, Geo.DARK, Vector3(90, 0, 0), 20)
	Geo.drum(wheel, 0.038, 0.015, Vector3(0, 0, -0.026), Sol.ORANGE, Vector3(90, 0, 0), 20)
	Geo.batch_static(wheel)

static func _mug(parent: Node3D, base: Vector3) -> void:
	Geo.drum(parent, 0.064, 0.14, base + Vector3.UP * 0.07, Geo.PAINT)
	Geo.drum(parent, 0.068, 0.012, base + Vector3.UP * 0.143, TEAL)
	Geo.drum(parent, 0.058, 0.012, base + Vector3.UP * 0.144, "421e11")
	for y in [0.038, 0.112]:
		Geo.box(parent, Vector3(0.055, 0.015, 0.018), base + Vector3(-0.084, y, 0), Geo.PAINT)
	Geo.box(parent, Vector3(0.015, 0.085, 0.018), base + Vector3(-0.11, 0.075, 0), Geo.PAINT)

static func _plant(parent: Node3D, base: Vector3) -> void:
	Geo.drum(parent, 0.086, 0.155, base + Vector3.UP * 0.078, CLAY, Vector3.ZERO, 12, 1.3)
	Geo.drum(parent, 0.12, 0.04, base + Vector3.UP * 0.158, OCHRE)
	Geo.drum(parent, 0.105, 0.012, base + Vector3.UP * 0.175, Geo.DARK)
	for i in 13:
		var axis := Vector3.UP.rotated(Vector3.FORWARD, 0.11 + 0.084 * i).rotated(Vector3.UP, 2.4 * i)
		var length := 0.29 - i * 0.009
		var pos := base + Vector3.UP * 0.166 + axis * length * 0.5
		var leaf := Geo.drum(parent, 0.042, length, pos, "8cbd65" if i % 2 else "42846a", Vector3.ZERO, 5, 0.035)
		leaf.basis = Basis(Quaternion(Vector3.UP, axis.normalized()))

static func _berth(cab: Node3D) -> void:
	# Face the aisle. Local +X runs toward the rear wall, +Z toward the player; the pillow is at the helm's end.
	var bunk := Geo.group(cab, Vector3(-(IW - 0.57), 0, BED_MIDDLE), "Sleeper")
	bunk.rotation_degrees.y = 90
	Geo.solid(bunk, Vector3(2.21, 0.8, 1.04), Vector3(0, 0.4, 0))
	Geo.box(bunk, Vector3(2.21, 0.48, 1.04), Vector3(0, 0.24, 0), Geo.DARK)
	for i in 3:
		var x := (i - 1) * 0.727
		Finish.plate(bunk, Vector3(0.69, 0.34, 0.055), Vector3(x, 0.25, 0.524), Finish.CREAM, 0.021)
		Geo.box(bunk, Vector3(0.29, 0.096, 0.024), Vector3(x, 0.287, 0.55), Sol.INK)
		Geo.box(bunk, Vector3(0.24, 0.05, 0.05), Vector3(x, 0.31, 0.578), Finish.STEEL)
	Geo.box(bunk, Vector3(2.26, 0.09, 1.12), Vector3(0, 0.5, 0), "925635")
	Geo.box(bunk, Vector3(2.14, 0.19, 1), Vector3(0, 0.64, 0), Geo.PAINT)
	Geo.box(bunk, Vector3(0.47, 0.145, 0.74), Vector3(-0.8, 0.8, -0.02), "edd7a9", false, Vector3(-3, -5, -8))
	Geo.box(bunk, Vector3(1.43, 0.105, 1.04), Vector3(0.355, 0.775, 0), CLAY)
	Geo.box(bunk, Vector3(1.43, 0.22, 0.045), Vector3(0.355, 0.714, 0.515), CLAY)
	Geo.box(bunk, Vector3(0.21, 0.122, 1.07), Vector3(-0.29, 0.791, 0), OCHRE)
	for x in [-0.02, 0.05, 0.77, 0.84]:
		Geo.box(bunk, Vector3(0.035, 0.01, 1.04), Vector3(x, 0.829, 0), Geo.PAINT)
		Geo.box(bunk, Vector3(0.035, 0.224, 0.01), Vector3(x, 0.714, 0.54), Geo.PAINT)

	Geo.box(bunk, Vector3(2.23, 1.78, 0.09), Vector3(0, 1.6, -0.52), TEAL)
	Geo.box(bunk, Vector3(2.24, 0.07, 0.51), Vector3(0, 2.08, -0.279), "925635", true)
	for i in 7:
		var x := -0.91 + i * 0.1
		var h := 0.235 + 0.033 * (i % 3)
		var color: String = [OCHRE, CLAY, Geo.PAINT, TEAL][i % 4]
		Geo.box(bunk, Vector3(0.091, h, 0.21), Vector3(x, 2.115 + h / 2, -0.2), color)
		Geo.box(bunk, Vector3(0.082, 0.021, 0.008), Vector3(x, 2.18, -0.093), Geo.PAINT)
	Geo.box(bunk, Vector3(1.82, 0.028, 0.04), Vector3(0, 2.037, -0.085), AMBER, false, Vector3.ZERO, true)
	Geo.lamp(bunk, Vector3(0, 1.856, 0.15), "ffb36b", 1.22, 2.35)
	# A pair of clipped prints and a handwritten row of shift tallies.
	_postcard(bunk, 0.61, -6, "557e95", "e79956", "9a513c")
	_postcard(bunk, -0.02, 4, "bb6853", "ffdc8a", "505377")
	for i in 10:
		var x := -0.91 + i * 0.048
		if i % 5 == 4:
			Geo.box(bunk, Vector3(0.22, 0.012, 0.012), Vector3(x - 0.12, 1.52, -0.46), Geo.PAINT, false, Vector3(0, 0, 21))
		else:
			Geo.box(bunk, Vector3(0.013, 0.124, 0.012), Vector3(x, 1.52, -0.46), Geo.PAINT, false, Vector3(0, 0, i % 3 * 5 - 8))
	Geo.label(bunk, "DAYS OUT", Vector3(-0.67, 1.69, -0.455), 0.067, Geo.PAINT)
	# The player's bear, sat back against the pillow.
	_toy(bunk, "teddy_bear", BEAR, "TeddyBear", Vector3(-0.5, 0.739, 0.13), Vector3(-10, 38, 6))
	Geo.batch_static(bunk)
	_runner(cab, BED_MIDDLE)

# Decoration only: no body to aim at. `at` is the surface under it, which it tilts about.
static func _toy(parent: Node3D, key: String, size: Vector3, title: String, at: Vector3, tilt: Vector3) -> void:
	var toy := Geo.group(parent, at, title)
	toy.rotation_degrees = tilt
	var art := Geo.group(toy, Vector3.UP * size.y * 0.5, "Art")
	Toys.build(art, {"key": key, "size": size})

static func _postcard(bunk: Node3D, x: float, tilt: float, sky: String, sun: String, ridge: String) -> void:
	var card := Geo.group(bunk, Vector3(x, 1.53, -0.46), "Postcard")
	card.rotation_degrees.z = tilt
	Geo.box(card, Vector3(0.53, 0.43, 0.014), Vector3.ZERO, Geo.PAINT)
	Geo.box(card, Vector3(0.49, 0.34, 0.012), Vector3(0, 0.025, 0.01), sky)
	Geo.drum(card, 0.083, 0.008, Vector3(-0.09, 0.088, 0.018), sun, Vector3(90, 0, 0), 24)
	for i in 17:
		var h := 0.129 + 0.069 * sin(i * 0.5 + tilt) + 0.023 * cos(i * 1.7)
		Geo.box(card, Vector3(0.029, h, 0.009), Vector3((i - 8) * 0.0287, h / 2 - 0.143, 0.024), ridge)
	Geo.box(card, Vector3(0.484, 0.055, 0.008), Vector3(0, -0.116, 0.031), Geo.DARK)
	Geo.box(card, Vector3(0.155, 0.067, 0.012), Vector3(0.01, 0.215, 0.014), "d9ae77", false, Vector3(0, 0, 3))
	Geo.batch_static(card)

static func _runner(cab: Node3D, rug: float) -> void:
	var x := 0.35
	Geo.box(cab, Vector3(1.9, 0.012, 1.84), Vector3(x, 0.006, rug), TEAL)
	for side in [-1, 1]:
		Geo.box(cab, Vector3(0.084, 0.006, 1.84), Vector3(x + 0.84 * side, 0.013, rug), CLAY)
		for i in 3:
			Geo.box(cab, Vector3(1.9, 0.007, 0.037), Vector3(x, 0.016, rug + side * (0.67 + i * 0.084)), OCHRE if i == 1 else Geo.PAINT)
		for i in range(-3, 4):
			Geo.box(cab, Vector3(0.045, 0.006, 0.3), Vector3(x + i * 0.22, 0.014, rug), CLAY if i % 2 else OCHRE, false, Vector3(0, 46 * side, 0))
	# The slippers by the bed.
	for side: int in [-1, 1]:
		Geo.rounded_box(cab, Vector3(0.11, 0.06, 0.25), Vector3(-0.95 + side * 0.075, 0.042, rug + 0.55), "be894e", 0.028)
		Geo.rounded_box(cab, Vector3(0.115, 0.05, 0.12), Vector3(-0.95 + side * 0.075, 0.075, rug + 0.61), LINEN, 0.022)

# Under and beside the radio: a shelf of odds and ends and a warm lamp.
static func _house_side(cab: Node3D) -> void:
	var x := IW - 0.18
	Geo.box(cab, Vector3(0.34, 0.04, 1.1), Vector3(x, 0.55, RADIO.z), WOOD)
	for z: float in [-0.48, 0.48]:
		Geo.box(cab, Vector3(0.3, 0.035, 0.035), Vector3(x, 0.51, RADIO.z + z), Geo.DARK)
	# A tin, a folded blanket and a stack of paper covers.
	Geo.drum(cab, 0.09, 0.19, Vector3(x, 0.665, RADIO.z - 0.34), TEAL)
	Geo.drum(cab, 0.095, 0.025, Vector3(x, 0.77, RADIO.z - 0.34), Finish.STEEL)
	Geo.rounded_box(cab, Vector3(0.27, 0.13, 0.36), Vector3(x, 0.635, RADIO.z + 0.02), OCHRE, 0.05)
	Geo.box(cab, Vector3(0.276, 0.025, 0.366), Vector3(x, 0.64, RADIO.z + 0.02), CLAY)
	for i in 3:
		Geo.box(cab, Vector3(0.22, 0.03, 0.27), Vector3(x, 0.585 + i * 0.031, RADIO.z + 0.36), [Geo.PAINT, CLAY, TEAL][i], false, Vector3(0, i * 7 - 7, 0))
	# A wall lamp with a cloth shade above the set.
	var lamp := Vector3(IW - 0.17, 2.2, RADIO.z + 0.4)
	Geo.box(cab, Vector3(0.16, 0.022, 0.022), lamp + Vector3(0.09, -0.02, 0), Geo.DARK)
	Geo.drum(cab, 0.11, 0.17, lamp, "ffd79a", Vector3.ZERO, 20, 0.62).material_override = Geo.material("ffd79a", true)
	Geo.drum(cab, 0.114, 0.02, lamp + Vector3(0, -0.085, 0), CLAY)
	Geo.lamp(cab, lamp + Vector3(-0.2, -0.1, 0), "ffb36b", 0.5, 1.8)
	# A print of the yard above the shelf, and the coat on its hook by the door.
	Geo.box(cab, Vector3(0.012, 0.36, 0.5), Vector3(IW - 0.045, 2.2, RADIO.z - 0.25), Geo.PAINT)
	Geo.box(cab, Vector3(0.008, 0.29, 0.43), Vector3(IW - 0.055, 2.2, RADIO.z - 0.25), "557e95")
	Geo.box(cab, Vector3(0.006, 0.1, 0.43), Vector3(IW - 0.06, 2.105, RADIO.z - 0.25), "9a513c")
	Geo.drum(cab, 0.055, 0.006, Vector3(IW - 0.062, 2.25, RADIO.z - 0.33), "ffdc8a", Vector3(0, 0, 90), 16)

# Inside the rear wall: the door's frame and hooks with what hangs on them.
static func _entry(cab: Node3D) -> void:
	var half := Layout.DOOR_WIDTH * 0.5
	var high := Layout.DOOR_HEIGHT
	for side: int in [-1, 1]:
		Geo.box(cab, Vector3(0.1, high + 0.06, 0.07), Vector3(side * (half + 0.045), high * 0.5, BACK + 0.02), WOOD)
		var width := IW - half - 0.14
		Finish.plate(cab, Vector3(width, 1.45, 0.04), Vector3(side * (half + 0.12 + width * 0.5), 1.72, BACK + 0.012), Finish.CREAM, 0.018)
		for i in 4:
			Geo.box(cab, Vector3(width / 4.0 - 0.01, 0.9, 0.03), Vector3(side * (half + 0.12 + width * (i + 0.5) / 4.0), 0.46, BACK + 0.012),
					WOOD if i % 2 else "85502f")
	Geo.box(cab, Vector3(Layout.DOOR_WIDTH + 0.19, 0.1, 0.07), Vector3(0, high + 0.03, BACK + 0.02), WOOD)
	# The work jacket on one peg and the hard hat on the next.
	_jacket(cab, Vector3(1.66, 1.14, BACK + 0.1))
	_hard_hat(cab, Vector3(1.13, 1.74, BACK + 0.13))

static func _peg(cab: Node3D, at: Vector3) -> void:
	Geo.drum(cab, 0.018, 0.12, at, Finish.STEEL, Vector3(90, 0, 0), 8)
	Geo.drum(cab, 0.028, 0.02, at + Vector3(0, 0, 0.06), Geo.DARK, Vector3(90, 0, 0), 10)

# Its front seen flat against the wall, from the hem up.
static func _jacket(cab: Node3D, at: Vector3) -> void:
	var coat := Geo.group(cab, at, "Jacket")
	coat.rotation_degrees.y = 90 # The outline's z now runs across the wall, its x out of it.
	var body := PackedVector2Array([Vector2(-0.2, 0), Vector2(0.2, 0), Vector2(0.23, 0.53), Vector2(0.09, 0.66),
			Vector2(-0.09, 0.66), Vector2(-0.23, 0.53)])
	Geo.prism(coat, body, -0.05, 0.05, "a9521f")
	for side: int in [-1, 1]:
		# Sleeves, cuffs, the collar's two flaps and a pocket on each side.
		var sleeve := Geo.rounded_box(cab, Vector3(0.11, 0.56, 0.085), at + Vector3(side * 0.255, 0.27, 0), "9a4a1c", 0.035)
		sleeve.rotation_degrees.z = side * 9
		Geo.box(cab, Vector3(0.115, 0.055, 0.095), at + Vector3(side * 0.296, 0.02, 0), Geo.DARK, false, Vector3(0, 0, side * 9))
		Geo.box(cab, Vector3(0.055, 0.17, 0.03), at + Vector3(side * 0.055, 0.59, 0.055), "6d3212", false, Vector3(0, 0, side * 32))
		Geo.box(cab, Vector3(0.11, 0.028, 0.012), at + Vector3(side * 0.11, 0.17, 0.053), "6d3212")
	Geo.box(cab, Vector3(0.018, 0.56, 0.012), at + Vector3(0, 0.28, 0.053), Geo.DARK)
	Geo.box(cab, Vector3(0.44, 0.055, 0.108), at + Vector3(0, 0.36, 0), "e7c56b")
	_peg(cab, at + Vector3(0, 0.7, -0.03))

static func _hard_hat(cab: Node3D, at: Vector3) -> void:
	var hat := Geo.group(cab, at, "HardHat")
	hat.rotation_degrees.y = 90
	var dome := PackedVector2Array([Vector2(-0.17, 0), Vector2(0.17, 0), Vector2(0.155, 0.09), Vector2(0.09, 0.16),
			Vector2(-0.09, 0.16), Vector2(-0.155, 0.09)])
	Geo.prism(hat, dome, -0.08, 0.08, OCHRE)
	Geo.rounded_box(cab, Vector3(0.43, 0.035, 0.22), at + Vector3(0, -0.01, 0.01), OCHRE, 0.015)
	Geo.box(cab, Vector3(0.06, 0.15, 0.185), at + Vector3(0, 0.085, 0), "d8992f")
	Geo.box(cab, Vector3(0.345, 0.028, 0.175), at + Vector3(0, 0.035, 0), Geo.DARK)
	_peg(cab, at + Vector3(0, 0.19, -0.05))

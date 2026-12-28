extends RefCounted

# The fold-down scrapper as it is drawn. The frame is the scrapper's own: +X points out of the
# wall it stands in, Y = 0 is the top of the rollers when they are down, and the wall face is X = 0.
# The bed is one piece hinged below its lower edge. It is modelled folded up, around the pivot,
# where X runs from the wall outwards and Y up the wall.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const AXLE := Vector3(90, 0, 0)
const AHEAD := Vector3(0, 0, 90) # A drum along X.
const PIVOT := Vector3(0.1, -0.135, 0)
const WIDTH := 2.07 # Of the folded panel, as wide as the service covers beside it.
const FOOT := 0.255 # Lower edge of the panel above the pivot.
const TOP := 2.435
const INNER := -0.135 # Top of the rollers, towards the wall from the pivot.
const OUTER := 0.026 # The painted face.
const ROLL_RADIUS := 0.055
const CUT_X := -0.14 # Where the cutting rolls take the load.
const CUT_RADIUS := 0.11
const FEED_HEIGHT := 1.1
const FEED_WIDTH := 1.6
# The upper cutting roll floats: it rests here, and rides up over a thicker load.
const PRESS_REST := 0.46
# The legs hang from here, near the far end, and reach the ground when the bed is down.
const LEG_PIVOT := Vector2(-0.08, 2.2)
const LEG_LENGTH := 1.245
const LEG_Z := 0.995

# The mouth in the wall: frame, lintel and the hinge brackets. Hidden while folded up.
static func mouth(root: Node3D) -> Node3D:
	var frame := Geo.group(root, Vector3.ZERO, "Mouth")
	var high := FEED_HEIGHT + 0.24
	Geo.box(frame, Vector3(0.01, high, 1.72), Vector3(-0.232, high * 0.5 - 0.02, 0), Geo.RUBBER)
	for side: int in [-1, 1]:
		Geo.box(frame, Vector3(0.265, high, 0.02), Vector3(-0.125, high * 0.5 - 0.02, side * 0.87), Geo.DARK)
		Geo.box(frame, Vector3(0.022, high, 0.07), Vector3(-0.002, high * 0.5 - 0.02, side * 0.835), Sol.ORANGE)
		for i in 4:
			Geo.box(frame, Vector3(0.012, 0.11, 0.072), Vector3(0.011, 0.14 + i * 0.3, side * 0.835), Sol.INK,
					false, Vector3(36, 0, 0))
		# The hinge, on two small brackets below the panel.
		var bracket := Vector3(PIVOT.x, PIVOT.y, side * LEG_Z)
		Geo.box(frame, Vector3(PIVOT.x, 0.05, 0.05), bracket - Vector3(PIVOT.x * 0.5, 0, 0), Geo.DARK)
		Geo.drum(frame, 0.026, 0.085, bracket, Finish.STEEL, AXLE, 16)
	# Above the mouth, the back of the niche the bed folds into.
	Finish.plate(frame, Vector3(0.02, 0.9, 1.74), Vector3(-0.008, high + 0.48, 0), Finish.IRON, 0.008)
	for i in 4:
		Geo.box(frame, Vector3(0.014, 0.035, 1.5), Vector3(0.006, high + 0.2 + i * 0.13, 0), Finish.STEEL)
	Geo.box(frame, Vector3(0.014, 0.09, 1.74), Vector3(0.006, high + 0.8, 0), Sol.ORANGE)
	Finish.plate(frame, Vector3(0.03, 0.17, 1.74), Vector3(-0.01, high - 0.06, 0), Finish.CREAM, 0.012)
	Geo.label(frame, "RECYCLER", Vector3(0.007, high - 0.06, 0), 0.12, Sol.INK, 90)
	Geo.batch_static(frame)
	return frame

# Plain wall below the folded panel, where the mouth starts a little lower than it.
static func sill(root: Node3D) -> MeshInstance3D:
	return Geo.box(root, Vector3(0.012, 0.16, 1.72), Vector3(-0.006, 0.06, 0), Finish.IRON)

# The lip that bridges the wall and the bed. It lies flat against the wall while folded up.
static func flap(root: Node3D) -> Node3D:
	var lip := Geo.group(root, Vector3(0, -0.03, 0), "Lip")
	Geo.box(lip, Vector3(0.03, 0.36, 1.74), Vector3(-0.015, 0.18, 0), Geo.STEEL)
	Geo.box(lip, Vector3(0.008, 0.05, 1.74), Vector3(0.003, 0.15, 0), Sol.INK)
	Geo.batch_static(lip)
	return lip

static func cutters(root: Node3D) -> Array[Node3D]:
	var rolls: Array[Node3D] = []
	for y: float in [-CUT_RADIUS + 0.035, PRESS_REST]:
		var roll := Geo.group(root, Vector3(CUT_X, y, 0), "CuttingRoll")
		rolls.append(roll)
		Geo.drum(roll, CUT_RADIUS - 0.018, FEED_WIDTH, Vector3.ZERO, Geo.STEEL, AXLE, 24)
		for side: int in [-1, 1]:
			Geo.drum(roll, CUT_RADIUS, 0.04, Vector3(0, 0, side * (FEED_WIDTH * 0.5 + 0.02)), Sol.ORANGE, AXLE, 24)
		for i in 8:
			var angle := TAU * i / 8.0
			for j in 10:
				var tooth := Vector3(0, CUT_RADIUS - 0.017, (j - 4.5) * 0.157).rotated(Vector3.BACK, angle)
				Geo.box(roll, Vector3(0.03, 0.026, 0.087), tooth, Finish.STEEL, false, Vector3(0, 0, rad_to_deg(angle)))
		Geo.batch_static(roll)
	return rolls

# The painted panel with the emblem outside, the rollers on the other face.
static func bed(root: Node3D, rollers: Array[Node3D]) -> Node3D:
	var panel := Geo.group(root, PIVOT, "Bed")
	var long := TOP - FOOT
	var mid := (TOP + FOOT) * 0.5
	Finish.plate(panel, Vector3(0.05, long, WIDTH), Vector3(OUTER - 0.025, mid, 0), Finish.CREAM, 0.024)
	var deep := OUTER - 0.04 - INNER
	var back := INNER + deep * 0.5
	for side: int in [-1, 1]:
		var z: float = side * (WIDTH * 0.5 - 0.04)
		Finish.plate(panel, Vector3(deep, long, 0.08), Vector3(back, mid, z), Finish.CREAM, 0.02)
		# A guide rail that stands over the rollers.
		Geo.box(panel, Vector3(0.11, long - 0.1, 0.05), Vector3(INNER, mid, side * 0.925), Sol.ORANGE)
		Geo.box(panel, Vector3(0.014, long - 0.1, 0.056), Vector3(INNER - 0.06, mid, side * 0.925), Finish.STEEL)
		# The gooseneck that carries the panel on its hinge.
		Geo.box(panel, Vector3(0.04, FOOT + 0.04, 0.05), Vector3(0, FOOT * 0.5 + 0.02, side * LEG_Z), Geo.DARK)
		for y: float in [FOOT + 0.18, TOP - 0.18]:
			Geo.drum(panel, 0.054, 0.038, Vector3(OUTER + 0.004, y, side * 0.87), Sol.INK, AHEAD, 6)
	for y: float in [FOOT + 0.022, TOP - 0.022]:
		Geo.box(panel, Vector3(deep - 0.012, 0.044, WIDTH - 0.16), Vector3(back + 0.006, y, 0), Finish.IRON)
	for i in 12:
		Geo.box(panel, Vector3(0.008, 0.05, 0.075), Vector3(INNER + 0.01, TOP - 0.022, (i - 5.5) * 0.145), Sol.INK,
				false, Vector3(32, 0, 0))
	Geo.box(panel, Vector3(0.008, long - 0.1, 1.82), Vector3(OUTER - 0.052, mid, 0), Geo.DARK)
	for i in 9:
		var roll := Geo.group(panel, Vector3(INNER + ROLL_RADIUS, FOOT + 0.14 + i * 0.235, 0), "FeedRoll")
		rollers.append(roll)
		Geo.drum(roll, ROLL_RADIUS, 1.8, Vector3.ZERO, Geo.STEEL, AXLE, 16)
		Geo.box(roll, Vector3(0.012, 0.018, 1.76), Vector3(ROLL_RADIUS - 0.006, 0, 0), Geo.EDGE)
		Geo.batch_static(roll)
	var emblem := Geo.group(panel, Vector3(OUTER + 0.014, 1.45 - 0.085, 0), "FleetMark")
	emblem.rotation.y = PI / 2
	Sol.badge(emblem, Vector3.ZERO, 1.59)
	Geo.batch_static(panel)
	return panel

# One leg in the bed's frame, modelled folded down the panel.
static func leg(panel: Node3D, side: int) -> Node3D:
	var root := Geo.group(panel, Vector3(LEG_PIVOT.x, LEG_PIVOT.y, side * LEG_Z), "Leg%d" % (side + 2))
	Finish.plate(root, Vector3(0.07, LEG_LENGTH, 0.065), Vector3(0, -LEG_LENGTH * 0.5, 0), Finish.IRON, 0.012)
	Geo.box(root, Vector3(0.076, 0.06, 0.07), Vector3(0, -LEG_LENGTH + 0.14, 0), Sol.ORANGE)
	Finish.plate(root, Vector3(0.11, 0.03, 0.075), Vector3(0, -LEG_LENGTH + 0.015, 0), Finish.STEEL, 0.006)
	Geo.drum(root, 0.04, 0.078, Vector3.ZERO, Sol.ORANGE, AXLE, 16)
	Geo.batch_static(root)
	return root

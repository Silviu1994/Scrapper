extends RefCounted

# The truck's cab from outside and its walls: a flat nose with a raked windscreen, side windows,
# a doorway in each side, mirrors, stacks and a wind deflector up to the trailer's roof.
# Local coordinates: the origin is the floor in the middle of the rear face, +Z towards the nose.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const Layout := preload("res://scripts/factory/truck_layout.gd")
const D := Layout.CAB_DEPTH
const W := Layout.CAB_WIDTH
const IW := Layout.CAB_INSIDE
const SILL := 1.12 # Lower edge of the windows.
const HEAD := 2.42 # Their upper edge.
const TOP := 3.05
const RAKE := 0.34 # How far back the windscreen's top stands.
const DOOR := Vector2(Layout.SIDE_DOOR_FROM, Layout.SIDE_DOOR_TO) # The doorway, from and to along the cab.
const WINDOW := Vector2(DOOR.y + 0.14, D - 0.5) # The quarter window ahead of the door.
const CREAM := "c9ac89" # The trailer's panels, for the shapes a plate cannot make.
const AMBER := "ffbf72"
const PANE := "243c46"

# Where the windscreen's face is, at this height.
static func nose(y: float) -> float:
	return D - RAKE * clampf((y - SILL) / (HEAD - SILL), 0.0, 1.0)

static func build(cab: Node3D) -> void:
	_walls(cab)
	for side: int in [-1, 1]:
		_flank(cab, side)
		_mirror(cab, side)
		_stack(cab, side)
	_nose(cab)
	_windscreen(cab)
	_roof(cab)

# Walls with the doorway and the window left out, solid everywhere but the doorway.
static func _walls(cab: Node3D) -> void:
	var thick := W - IW
	for side: int in [-1, 1]:
		var x := side * (IW + thick * 0.5)
		for span: Vector2 in [Vector2(0, DOOR.x), Vector2(DOOR.y, D)]:
			var long := span.y - span.x
			Geo.solid(cab, Vector3(thick, TOP, long), Vector3(x, TOP * 0.5, span.x + long * 0.5))
			Geo.box(cab, Vector3(thick, SILL, long), Vector3(x, SILL * 0.5, span.x + long * 0.5), Finish.IRON)
		Geo.solid(cab, Vector3(thick, TOP - HEAD, DOOR.y - DOOR.x), Vector3(x, (TOP + HEAD) * 0.5, (DOOR.x + DOOR.y) * 0.5))
		var x0 := side * IW
		var x1 := side * W
		# Under the floor's edge, and the steel plate in the doorway.
		Geo.box(cab, Vector3(thick, 0.1, D), Vector3(x, -0.05, D * 0.5), Finish.IRON)
		Geo.box(cab, Vector3(thick, 0.012, DOOR.y - DOOR.x), Vector3(x, 0.0, (DOOR.x + DOOR.y) * 0.5), Finish.STEEL)
		for span: Vector2 in [Vector2(0, DOOR.x), Vector2(DOOR.y, WINDOW.x)]:
			Geo.box(cab, Vector3(thick, HEAD - SILL, span.y - span.x), Vector3(x, (HEAD + SILL) * 0.5, (span.x + span.y) * 0.5), Finish.IRON)
		Geo.prism(cab, PackedVector2Array([Vector2(0, HEAD), Vector2(nose(HEAD), HEAD), Vector2(nose(HEAD), 2.85),
				Vector2(0, 2.85)]), x0, x1, Finish.IRON)
		# The raked corner post in front of the window.
		Geo.prism(cab, PackedVector2Array([Vector2(WINDOW.y, SILL), Vector2(D, SILL), Vector2(nose(HEAD), HEAD),
				Vector2(WINDOW.y - 0.06, HEAD)]), x0, x1, Finish.IRON)
		# The window itself: dark reveal, pane and rubber.
		var long := WINDOW.y - WINDOW.x
		var mid := (WINDOW.x + WINDOW.y) * 0.5
		glass(cab, Vector3(0.02, HEAD - SILL, long + 0.04), Vector3(side * (W - 0.07), (HEAD + SILL) * 0.5, mid))
		for y: float in [SILL + 0.025, HEAD - 0.025]:
			Geo.box(cab, Vector3(0.11, 0.07, long + 0.08), Vector3(side * (W - 0.02), y, mid), Geo.RUBBER)
		for z: float in [WINDOW.x, WINDOW.y - 0.03]:
			Geo.box(cab, Vector3(0.11, HEAD - SILL, 0.07), Vector3(side * (W - 0.02), (HEAD + SILL) * 0.5, z), Geo.RUBBER)
	# Rear wall with the doorway.
	var half := Layout.DOOR_WIDTH * 0.5
	var high := Layout.DOOR_HEIGHT
	var z := Layout.WALL_END * 0.5
	for side: int in [-1, 1]:
		var width := W - half
		Geo.box(cab, Vector3(width, TOP - 0.2, Layout.WALL_END), Vector3(side * (half + width * 0.5), (TOP - 0.2) * 0.5, z), Finish.IRON, true)
	Geo.box(cab, Vector3(Layout.DOOR_WIDTH, TOP - 0.2 - high, Layout.WALL_END), Vector3(0, (TOP - 0.2 + high) * 0.5, z), Finish.IRON, true)

static func glass(parent: Node3D, size: Vector3, pos: Vector3, tint := Color(0.3, 0.52, 0.6, 0.34), rot := Vector3.ZERO) -> void:
	var finish := StandardMaterial3D.new()
	finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	finish.albedo_color = tint
	finish.roughness = 0.1
	finish.metallic = 0.3
	var pane := Geo.box(parent, size, pos, Geo.DARK, false, rot)
	pane.material_override = finish
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Cream sleeper panel with Sol's mark, the frame of the doorway, and the panel ahead of it. The door
# itself and its steps are a SideDoor.
static func _flank(cab: Node3D, side: int) -> void:
	var face := side * (W + 0.02)
	var out := func(x: float) -> float: return side * (W + x)
	var panel := Vector2(0.11, DOOR.x - 0.24)
	var mid := (panel.x + panel.y) * 0.5
	Finish.plate(cab, Vector3(0.08, 2.3, panel.y - panel.x), Vector3(face, 1.35, mid), Finish.CREAM, 0.036)
	var badge := Geo.group(cab, Vector3(out.call(0.065), 1.74, mid), "CabMark")
	badge.rotation.y = side * PI / 2
	Sol.badge(badge, Vector3.ZERO, 0.92)
	for i in 4:
		Geo.box(cab, Vector3(0.04, 0.045, 1.0), Vector3(out.call(0.065), 0.45 + i * 0.13, mid), Finish.IRON)
	for z: float in [panel.x + 0.11, panel.y - 0.11]:
		for y: float in [0.3, 2.4]:
			Geo.drum(cab, 0.035, 0.03, Vector3(out.call(0.065), y, z), Sol.INK, Vector3(0, 0, 90), 6)
	# Dark seams round the doorway.
	for z: float in [DOOR.x - 0.018, DOOR.y + 0.018]:
		Geo.box(cab, Vector3(0.03, 2.48, 0.035), Vector3(out.call(0.012), 1.3, z), Sol.INK)
	Geo.box(cab, Vector3(0.03, 0.035, DOOR.y - DOOR.x + 0.07), Vector3(out.call(0.012), HEAD + 0.03, (DOOR.x + DOOR.y) * 0.5), Sol.INK)
	# The panel ahead of the door, under the quarter window.
	var ahead := Vector2(DOOR.y + 0.1, D - 0.3)
	var long := ahead.y - ahead.x
	Finish.plate(cab, Vector3(0.08, 0.98, long), Vector3(face, 0.57, ahead.x + long * 0.5), Finish.CREAM, 0.036)
	Geo.box(cab, Vector3(0.016, 0.1, long - 0.1), Vector3(out.call(0.068), 0.36, ahead.x + long * 0.5), Sol.ORANGE)
	# The grab rail beside the door.
	var rail := DOOR.x - 0.11
	Geo.drum(cab, 0.028, 1.35, Vector3(out.call(0.15), 1.25, rail), Finish.STEEL, Vector3.ZERO, 10)
	for y: float in [0.62, 1.9]:
		Geo.box(cab, Vector3(0.13, 0.045, 0.045), Vector3(out.call(0.085), y, rail), Geo.DARK)
	# The stripe that runs on from the trailer.
	Geo.box(cab, Vector3(0.1, 0.26, D - 0.42), Vector3(face, 2.71, (D - 0.42) * 0.5), Sol.ORANGE)
	# The skirts: behind the steps, ahead of them, and the sleeper's behind the wheel.
	Geo.box(cab, Vector3(0.3, 0.5, DOOR.y - DOOR.x + 0.2), Vector3(side * (W - 0.14), -0.34, (DOOR.x + DOOR.y) * 0.5), Geo.DARK)
	var skirt := Vector2(DOOR.y + 0.1, D - 0.15)
	Geo.box(cab, Vector3(0.12, 0.34, skirt.y - skirt.x), Vector3(side * (W - 0.06), -0.19, (skirt.x + skirt.y) * 0.5), Geo.DARK)
	Geo.box(cab, Vector3(0.015, 0.06, skirt.y - skirt.x - 0.1), Vector3(side * (W + 0.006), -0.26, (skirt.x + skirt.y) * 0.5), Finish.STEEL)
	Geo.box(cab, Vector3(0.12, 0.34, 0.45), Vector3(side * (W - 0.06), -0.19, 0.24), Geo.DARK)

static func _nose(cab: Node3D) -> void:
	# The flat front under the windscreen, down to the bumper.
	Geo.box(cab, Vector3(W * 2.0, 1.62, 0.3), Vector3(0, 0.33, D - 0.15), Finish.IRON)
	Finish.plate(cab, Vector3(W * 2.0 - 0.06, 0.3, 0.08), Vector3(0, 0.95, D + 0.02), Finish.CREAM, 0.035)
	Geo.box(cab, Vector3(W * 2.0 + 0.08, 0.09, 0.1), Vector3(0, 0.74, D + 0.02), Sol.ORANGE)
	# Grille with Sol's mark above it.
	Geo.box(cab, Vector3(2.5, 0.78, 0.08), Vector3(0, 0.27, D + 0.02), Geo.DARK)
	for i in 7:
		Geo.box(cab, Vector3(2.32, 0.045, 0.07), Vector3(0, -0.04 + i * 0.105, D + 0.06), Finish.STEEL, false, Vector3(24, 0, 0))
	for side: int in [-1, 1]:
		Geo.box(cab, Vector3(0.09, 0.86, 0.12), Vector3(side * 1.28, 0.27, D + 0.04), Sol.ORANGE)
		# Lamp pods: two round headlamps and an indicator.
		Finish.plate(cab, Vector3(1.06, 0.56, 0.13), Vector3(side * 2.02, 0.28, D + 0.04), Finish.CREAM, 0.055)
		for i in 2:
			var at := Vector3(side * (1.79 + i * 0.4), 0.3, D + 0.115)
			Geo.drum(cab, 0.17, 0.05, at, Geo.DARK, Sol.AXIS, 24)
			Geo.drum(cab, 0.125, 0.04, at + Vector3(0, 0, 0.02), "fff0cc", Sol.AXIS, 24).material_override = Geo.material("fff0cc", true)
			Geo.drum(cab, 0.05, 0.02, at + Vector3(0, 0, 0.038), "ffd690", Sol.AXIS, 16).material_override = Geo.material("ffd690", true)
		Geo.box(cab, Vector3(0.14, 0.34, 0.05), Vector3(side * 2.64, 0.3, D + 0.05), "ff8b2e", false, Vector3.ZERO, true)
	var mark := Geo.group(cab, Vector3(0, 0.95, D + 0.066), "NoseMark")
	Sol.badge(mark, Vector3.ZERO, 0.34)
	# Bumper.
	Finish.plate(cab, Vector3(W * 2.0 + 0.14, 0.42, 0.36), Vector3(0, -0.54, D + 0.04), Finish.IRON, 0.08)
	Geo.box(cab, Vector3(W * 2.0 - 0.3, 0.07, 0.02), Vector3(0, -0.4, D + 0.225), Sol.ORANGE)
	Geo.box(cab, Vector3(2.1, 0.19, 0.03), Vector3(0, -0.57, D + 0.225), Geo.RUBBER)
	Geo.label(cab, "S U N F I N C H   /   01", Vector3(0, -0.57, D + 0.244), 0.11, Geo.PAINT)
	for side: int in [-1, 1]:
		Geo.box(cab, Vector3(0.5, 0.13, 0.03), Vector3(side * 2.2, -0.57, D + 0.225), Geo.DARK)
		Geo.box(cab, Vector3(0.4, 0.075, 0.035), Vector3(side * 2.2, -0.57, D + 0.23), "fff0cc", false, Vector3.ZERO, true)
		Geo.drum(cab, 0.07, 0.14, Vector3(side * 1.45, -0.66, D + 0.25), Sol.ORANGE, Vector3(0, 0, 90), 12)

static func _windscreen(cab: Node3D) -> void:
	var tilt := -rad_to_deg(atan(RAKE / (HEAD - SILL)))
	var high := Vector2(RAKE, HEAD - SILL).length()
	var mid_y := (SILL + HEAD) * 0.5
	var mid_z := D - RAKE * 0.5
	Geo.solid(cab, Vector3(W * 2.0, TOP, 0.34), Vector3(0, TOP * 0.5, D - 0.19))
	glass(cab, Vector3(IW * 2.0 - 0.04, high, 0.02), Vector3(0, mid_y, mid_z - 0.05), Color(0.36, 0.6, 0.68, 0.16), Vector3(tilt, 0, 0))
	for x: float in [-IW, 0.0, IW]:
		Geo.box(cab, Vector3(0.07 if x == 0.0 else 0.1, high, 0.09), Vector3(x, mid_y, mid_z - 0.02), Geo.RUBBER, false, Vector3(tilt, 0, 0))
	for side: int in [-1, 1]:
		# Cream corner posts, and a wiper parked on each pane.
		Geo.prism(cab, PackedVector2Array([Vector2(D - 0.24, SILL), Vector2(D + 0.02, SILL), Vector2(nose(HEAD) + 0.02, HEAD),
				Vector2(nose(HEAD) - 0.24, HEAD)]), side * (IW + 0.04), side * (W + 0.02), CREAM)
		Geo.box(cab, Vector3(0.035, 0.035, 0.05), Vector3(side * 0.55, SILL + 0.07, D + 0.005), Geo.DARK)
		Geo.box(cab, Vector3(0.86, 0.028, 0.025), Vector3(side * 0.95, SILL + 0.17, D - 0.02), Geo.DARK, false, Vector3(0, 0, side * 12))
	Geo.box(cab, Vector3(IW * 2.0 + 0.1, 0.11, 0.14), Vector3(0, SILL, D - 0.03), Geo.RUBBER)
	Geo.box(cab, Vector3(IW * 2.0 + 0.1, 0.11, 0.12), Vector3(0, HEAD, nose(HEAD) - 0.03), Geo.RUBBER)
	# The header over the glass.
	Geo.box(cab, Vector3(W * 2.0, 0.45, 0.24), Vector3(0, 2.66, nose(HEAD) - 0.14), Finish.IRON)
	Finish.plate(cab, Vector3(W * 2.0, 0.32, 0.08), Vector3(0, 2.66, nose(HEAD) - 0.01), Finish.CREAM, 0.035)

static func _roof(cab: Node3D) -> void:
	var front := nose(HEAD)
	# The ceiling and the roof's rounded shell.
	Geo.box(cab, Vector3(IW * 2.0, 0.1, front - 0.2), Vector3(0, Layout.CAB_CEILING, (front - 0.2) * 0.5), Finish.IRON, true)
	Finish.plate(cab, Vector3(W * 2.0 + 0.06, 0.24, front + 0.02), Vector3(0, 2.95, (front + 0.02) * 0.5), Finish.CREAM, 0.1)
	# The wind deflector, rising to the height of the trailer's roof.
	var rise := PackedVector2Array([Vector2(0.02, 3.04), Vector2(front - 0.45, 3.04), Vector2(0.85, 3.5), Vector2(0.02, 3.5)])
	Geo.prism(cab, rise, -2.45, 2.45, CREAM)
	for side: int in [-1, 1]:
		Geo.prism(cab, rise, side * 2.45, side * 2.58, Geo.DARK)
	Geo.box(cab, Vector3(4.94, 0.06, 0.7), Vector3(0, 3.515, 0.43), Sol.ORANGE)
	var slope := rad_to_deg(atan(0.46 / (front - 1.3)))
	var mark := Geo.group(cab, Vector3(0, 3.29, (front + 0.4) * 0.5 + 0.03), "RoofMark")
	mark.rotation_degrees.x = slope - 90
	Sol.badge(mark, Vector3.ZERO, 0.9)
	# Sun visor with its marker lamps.
	Geo.box(cab, Vector3(W * 2.0 + 0.1, 0.1, 0.4), Vector3(0, 2.83, front + 0.1), Sol.ORANGE, false, Vector3(9, 0, 0))
	Geo.box(cab, Vector3(W * 2.0 + 0.1, 0.05, 0.4), Vector3(0, 2.76, front + 0.09), Geo.DARK, false, Vector3(9, 0, 0))
	for i in 5:
		Geo.box(cab, Vector3(0.2, 0.07, 0.06), Vector3((i - 2) * 0.55 if i % 4 else (i - 2) * 1.22, 2.96, front + 0.03), "ffa43e", false, Vector3.ZERO, true)
	# Two horns and a turning beacon.
	for side: int in [-1, 1]:
		Geo.drum(cab, 0.05, 0.6, Vector3(side * 2.18, 3.17, front - 0.55), Finish.STEEL, Sol.AXIS, 16)
		Geo.drum(cab, 0.11, 0.14, Vector3(side * 2.18, 3.17, front - 0.19), Finish.STEEL, Sol.AXIS, 20, 0.45)
	Geo.drum(cab, 0.13, 0.06, Vector3(2.3, 3.11, 0.6), Geo.DARK)
	Geo.drum(cab, 0.09, 0.13, Vector3(2.3, 3.2, 0.6), "ff9a32").material_override = Geo.material("ff9a32", true)

static func _mirror(cab: Node3D, side: int) -> void:
	var at := Vector3(side * (W + 0.55), 1.82, D - 0.28)
	for y: float in [1.35, 2.3]:
		Geo.box(cab, Vector3(0.56, 0.04, 0.04), Vector3(side * (W + 0.28), y, D - 0.28), Geo.DARK)
	Geo.drum(cab, 0.025, 0.95, at + Vector3(0, 0.0, 0), Geo.DARK, Vector3.ZERO, 8)
	Finish.plate(cab, Vector3(0.24, 0.6, 0.15), at + Vector3(side * 0.02, 0.08, 0), Finish.CREAM, 0.05)
	glass(cab, Vector3(0.18, 0.5, 0.01), at + Vector3(side * 0.02, 0.08, -0.082), Color(0.45, 0.62, 0.68, 0.9))
	Finish.plate(cab, Vector3(0.22, 0.2, 0.13), at + Vector3(side * 0.02, -0.38, 0), Geo.DARK, 0.04)

# An exhaust behind the cab's corner, in the gap before the trailer.
static func _stack(cab: Node3D, side: int) -> void:
	var at := Vector3(side * 2.5, 0, -0.3)
	Geo.drum(cab, 0.14, 3.9, at + Vector3(0, 1.65, 0), Finish.STEEL, Vector3.ZERO, 20)
	Geo.drum(cab, 0.19, 1.5, at + Vector3(0, 1.75, 0), Geo.DARK, Vector3.ZERO, 20)
	for i in 8:
		Geo.drum(cab, 0.196, 0.04, at + Vector3(0, 1.14 + i * 0.18, 0), Finish.STEEL, Vector3.ZERO, 20)
	Geo.drum(cab, 0.165, 0.14, at + Vector3(0, 3.55, 0), Sol.ORANGE, Vector3.ZERO, 20)
	Geo.drum(cab, 0.11, 0.05, at + Vector3(0, 3.62, 0), Geo.RUBBER, Vector3.ZERO, 20)
	for y: float in [0.3, 2.9]:
		Geo.box(cab, Vector3(0.09, 0.06, 0.3), at + Vector3(0, y, 0.15), Geo.DARK)

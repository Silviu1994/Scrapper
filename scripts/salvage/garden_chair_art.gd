extends RefCounted

# A sling chair: one striped cloth hung between two rails of a crossed steel frame.
const Sol := preload("res://scripts/salvage/sol_component.gd")
const Home := preload("res://scripts/salvage/home_furniture_art.gd")

const TUBE := 0.014
const SLEEVE := 0.022
const THICK := 0.01
const WIDTH := 0.46
# The side frames stand just outside the cloth.
const SIDE := 0.255
# Points seen from the side, as height and depth above the floor. +Z is the front.
const FRONT_FOOT := Vector3(0, 0.014, 0.28)
const REAR_FOOT := Vector3(0, 0.014, -0.29)
const SEAT_RAIL := Vector3(0, 0.43, 0.25)
const TOP_RAIL := Vector3(0, 0.82, -0.278)
# The cloth sags from the front rail to the small of the back, then runs up.
const CLOTH: Array[Vector3] = [SEAT_RAIL, Vector3(0, 0.392, 0.06), Vector3(0, 0.386, -0.13), TOP_RAIL]
# Sun-faded stripes across the width, as [width, colour].
const STRIPES := [[0.09, "cdbf9f"], [0.05, "a8705a"], [0.04, "cdbf9f"], [0.1, "7c9290"],
	[0.04, "cdbf9f"], [0.05, "a8705a"], [0.09, "cdbf9f"]]

static func build(root: Node3D, spec: Dictionary) -> void:
	if spec.key == "garden_cloth":
		_cloth(root, spec)
	else:
		_frame(root, spec)

# Solid only where there is steel, so the space under the cloth stays open.
static func collision(spec: Dictionary) -> Array[AABB]:
	var sections: Array[AABB] = []
	var down := Vector3(0, -spec.size.y * 0.5, 0)
	for side: int in [-1, 1]:
		var x := Vector3(side * SIDE, 0, 0)
		for leg: Array in _legs():
			sections.append_array(_along(leg[0] + x + down, leg[1] + x + down, TUBE * 2, TUBE * 2, 6))
	for rail: Vector3 in [FRONT_FOOT, REAR_FOOT, SEAT_RAIL, TOP_RAIL]:
		sections.append(AABB(rail + down - Vector3(SIDE, TUBE, TUBE), Vector3(SIDE, TUBE, TUBE) * 2))
	return sections

static func part_sections(spec: Dictionary) -> Array[AABB]:
	var sections: Array[AABB] = []
	var origin := _cloth_origin(spec)
	for i in CLOTH.size() - 1:
		sections.append_array(_along(CLOTH[i] - origin, CLOTH[i + 1] - origin, WIDTH, THICK, 5))
	return sections

static func _legs() -> Array:
	return [[REAR_FOOT, SEAT_RAIL], [FRONT_FOOT, TOP_RAIL]]

# Where the middle of the cloth's box sits above the floor.
static func _cloth_origin(spec: Dictionary) -> Vector3:
	var box := AABB(CLOTH[0], Vector3.ZERO)
	for point: Vector3 in CLOTH:
		box = box.expand(point)
	return box.grow(SLEEVE).get_center() * Vector3(0, 1, 1)

# Small boxes stepped along a slanted run.
static func _along(from: Vector3, to: Vector3, width: float, thick: float, steps: int) -> Array[AABB]:
	var sections: Array[AABB] = []
	var step := (to - from) / steps
	for i in steps:
		var size := Vector3(width, absf(step.y) + thick, absf(step.z) + thick)
		sections.append(AABB(from + step * (i + 0.5) - size * 0.5, size))
	return sections

static func _cloth(root: Node3D, spec: Dictionary) -> void:
	var origin := _cloth_origin(spec)
	var x := -WIDTH * 0.5
	for stripe: Array in STRIPES:
		var width: float = stripe[0]
		var at := Vector3(x + width * 0.5, 0, 0)
		for i in CLOTH.size() - 1:
			var run := CLOTH[i + 1] - CLOTH[i]
			var panel := Geo.group(root, at + (CLOTH[i] + CLOTH[i + 1]) * 0.5 - origin, "Panel")
			panel.rotation.x = atan2(run.z, run.y)
			Home._cloth(panel, Vector3(width, run.length() + THICK * 0.6, THICK), Vector3.ZERO, stripe[1], 0.002)
		# Sleeves sewn round the two rails hold it up.
		for rail: Vector3 in [SEAT_RAIL, TOP_RAIL]:
			var sleeve := Geo.drum(root, SLEEVE, width, at + rail - origin, stripe[1], Vector3(0, 0, 90))
			var material := StandardMaterial3D.new()
			material.albedo_color = Color(stripe[1])
			material.roughness = 0.98
			sleeve.material_override = material
		x += width

static func _frame(root: Node3D, spec: Dictionary) -> void:
	var down := Vector3(0, -spec.size.y * 0.5, 0)
	for side: int in [-1, 1]:
		var x := Vector3(side * SIDE, 0, 0)
		for leg: Array in _legs():
			_tube(root, leg[0] + x + down, leg[1] + x + down)
		# A cap over the joint where the two legs cross.
		Sol.cylinder(root, 0.022, 0.034, x + down + Vector3(0, 0.3, 0.08), Sol.STEEL, Vector3(0, 0, 90))
		for foot: Vector3 in [FRONT_FOOT, REAR_FOOT]:
			Geo.box(root, Vector3(0.045, 0.03, 0.036), x + down + Vector3(0, 0.015, foot.z), Geo.RUBBER)
	for rail: Vector3 in [FRONT_FOOT, REAR_FOOT, SEAT_RAIL, TOP_RAIL]:
		Sol.cylinder(root, TUBE, SIDE * 2 + TUBE * 2, rail + down, Sol.IRON, Vector3(0, 0, 90))
	# Sol's orange band on the front legs, and the model tag on the front foot.
	for side: int in [-1, 1]:
		var band := REAR_FOOT.lerp(SEAT_RAIL, 0.82)
		_tube(root, band - (SEAT_RAIL - REAR_FOOT).normalized() * 0.012 + down + Vector3(side * SIDE, 0, 0),
			band + (SEAT_RAIL - REAR_FOOT).normalized() * 0.012 + down + Vector3(side * SIDE, 0, 0), TUBE + 0.002, Sol.ORANGE)
	Sol.tag(root, FRONT_FOOT + down + Vector3(0, 0.004, TUBE), 0.06, "G1")

static func _tube(root: Node3D, from: Vector3, to: Vector3, radius := TUBE, color: String = Sol.IRON) -> void:
	var run := to - from
	Sol.cylinder(root, radius, run.length(), (from + to) * 0.5, color, Vector3(rad_to_deg(atan2(run.z, run.y)), 0, 0))

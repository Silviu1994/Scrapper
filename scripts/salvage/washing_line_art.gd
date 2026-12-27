extends RefCounted

# Two steel posts on bolted feet, a line between them, and the laundry left on it.
const Cloth := preload("res://scripts/salvage/upholstery_art.gd")
const Rails := preload("res://scripts/salvage/seating_frame_art.gd")
const Bed := preload("res://scripts/salvage/bed_frame_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
# A post lies along its local Z, towards its bolts. Draw it standing up.
const STANDING := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
const POST := 0.06
# Thick enough to show above the yard paving.
const FOOT := Vector3(0.26, 0.035, 0.26)
const HEAD := 0.36
# Where the line hooks on, below the top of the post.
const EYE := 0.08
const SHEET := "adb8b4"
const SHIRT := "c4795a"
const COLLAR := "d9cbb0"
const PEG := "bc7e4c"
const WIRE := "8d979c"
const STEEL := "403c39"
const BRASS := "d7a364"
# Local mounts from washing_line.tres. Keep all three loads on one curve
# even when the entire assembly is turned, previewed or carried.
const SHEET_X := -0.35
const SHIRT_X := 0.62
const SHEET_LINE := 1.82 - 1.355
const SHIRT_LINE := 1.82 - 1.62
const SPAN := 1.06
static var _patterns: Dictionary[String, ArrayMesh] = {}
static var _oak: ShaderMaterial
static var _metal: Dictionary[String, StandardMaterial3D] = {}

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"sheet":
			_sheet(root, size)
		"shirt":
			_shirt(root, size)
		"line":
			_line(root)
		_:
			_post(root, spec)

# Foot plate, post and the crossbar on top, standing up.
static func post_sections(spec: Dictionary) -> Array[AABB]:
	var height: float = spec.size.z
	return [_centered(Vector3(0, (FOOT.y - height) * 0.5, 0), FOOT),
		_centered(Vector3.ZERO, Vector3(POST, height, POST)),
		_centered(Vector3(0, (height - POST) * 0.5, 0), Vector3(POST, POST, HEAD))]

# Only the steel and cloth that show are solid, so bolts and hooks stay in reach.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	if spec.key in ["sheet", "shirt", "line"]:
		return [_centered(Vector3.ZERO, spec.size)]
	var sections: Array[AABB] = []
	for section in post_sections(spec):
		sections.append(Transform3D(STANDING, Vector3.ZERO) * section)
	return sections

static func _finish(tint: String) -> Material:
	if not _metal.has(tint):
		_metal[tint] = Rails._metal(tint, 0.38, 0.4) if tint == STEEL else Rails._metal(tint, 0.68, 0.33)
	return _metal[tint]

static func _post(root: Node3D, spec: Dictionary) -> void:
	var stand := Geo.group(root, Vector3.ZERO, "Post")
	stand.basis = STANDING
	var height: float = spec.size.z
	var floor_y := -height * 0.5
	var sections := post_sections(spec)
	for i in sections.size():
		var center := sections[i].get_center()
		var size := sections[i].size
		if i == 1:
			# The upright nests between the plate and the capped T-bar.
			size.y -= FOOT.y + POST
			center.y += (FOOT.y - POST) * 0.5
		elif i == 2:
			center.y -= 0.0015
		var rail := Geo.rounded_box(stand, size, center, STEEL, 0.005 if i == 2 else 0.003)
		rail.material_override = _finish(STEEL)
	# A flared socket secures the tube, clear of the four anchor bolts.
	for step: Vector3 in [Vector3(0.103, 0.02, 0.044), Vector3(0.079, 0.072, 0.083), Vector3(0.08, 0.01, 0.123)]:
		var tint := BRASS if step.z > 0.12 else STEEL
		var collar := Geo.rounded_box(stand, Vector3(step.x, step.y, step.x), Vector3(0, floor_y + step.z, 0), tint, 0.004)
		collar.material_override = _finish(tint)
	for point: Vector2 in spec.points:
		var at := Vector3(point.x, floor_y + FOOT.y + 0.0015, -point.y)
		Geo.drum(stand, 0.028, 0.003, at, WIRE).material_override = _finish(WIRE)
		Geo.drum(stand, 0.01, 0.002, at + Vector3.UP * 0.001, Sol.INK)
	for side: int in [-1, 1]:
		var cap := Vector3(0, (height - POST) * 0.5 - 0.0015, side * (HEAD * 0.5 - 0.009))
		var band := Geo.rounded_box(stand, Vector3(POST + 0.003, POST + 0.003, 0.012), cap, BRASS, 0.005)
		band.material_override = _finish(BRASS)
	# The horizontal eye remains on the post when the hook lifts out.
	var inner := 1.0 if spec.key == "left_post" else -1.0
	var mount := Vector3(inner * 0.033, height * 0.5 - EYE, 0)
	Geo.drum(stand, 0.022, 0.01, mount, WIRE, Vector3(0, 0, 90)).material_override = _finish(WIRE)
	var eye := TorusMesh.new()
	eye.outer_radius = 0.02
	eye.inner_radius = 0.011
	eye.rings = 24
	eye.ring_segments = 8
	var loop := Geo.mesh_node(stand, eye, Vector3(inner * 0.052, mount.y, 0), BRASS, Vector3.ZERO, false)
	loop.name = "PostEye"
	loop.material_override = _finish(BRASS)

# A 26 mm sag keeps the entire wire inside its original 40 mm target.
static func _sag(x: float) -> float:
	return 0.026 * (x / SPAN) * (x / SPAN) - 0.013

static func _line(root: Node3D) -> void:
	const SIDES := 10
	const STEPS := 32
	if not _patterns.has("line"):
		var wire := SurfaceTool.new()
		wire.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in STEPS + 1:
			var x := SPAN * (2.0 * i / STEPS - 1.0)
			for j in SIDES:
				var p := Vector2.from_angle(TAU * j / SIDES) * 0.005
				wire.add_vertex(Vector3(x, _sag(x) + p.x, p.y))
		for i in STEPS:
			for j in SIDES:
				var a := i * SIDES + j
				var b := i * SIDES + (j + 1) % SIDES
				for k: int in [a, a + SIDES, b + SIDES, a, b + SIDES, b]:
					wire.add_index(k)
		wire.generate_normals()
		_patterns["line"] = wire.commit()
	var cord := Geo.mesh_node(root, _patterns["line"], Vector3.ZERO, WIRE, Vector3.ZERO, false)
	cord.name = "SaggingLine"
	cord.material_override = _finish(WIRE)
	for side: int in [-1, 1]:
		var end := Vector3(side * SPAN, _sag(SPAN), 0)
		Geo.drum(root, 0.007, 0.034, end, BRASS, Vector3(0, 0, 90)).material_override = _finish(BRASS)
		var hook := Geo.rounded_box(root, Vector3(0.041, 0.01, 0.01), end + Vector3.RIGHT * side * 0.022, WIRE, 0.004)
		hook.material_override = _finish(WIRE)
		var tip := Vector3(side * 1.098, -0.002, 0)
		Geo.drum(root, 0.005, 0.031, tip, WIRE).material_override = _finish(WIRE)

# A panel has a grid of vertices running left to right, then top to bottom.
# Reverse the stitching for back panels and the opposite sleeve.
class Fabric:
	var tool := SurfaceTool.new()
	var first := 0

	func _init() -> void:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	func stitch(across: int, down: int, reverse: bool) -> void:
		var stride := across + 1
		for row in down:
			for col in across:
				var a := first + row * stride + col
				var b := a + stride
				var right := a + 1 if not reverse else b
				var below := b if not reverse else a + 1
				for k: int in [a, right, b + 1, a, b + 1, below]:
					tool.add_index(k)
		first += stride * (down + 1)

	func point(at: Vector3, light: float, trim: float) -> void:
		tool.set_uv(Vector2(at.x, -at.y))
		tool.set_color(Color(light, trim, 0))
		tool.add_vertex(at)

	func sew() -> ArrayMesh:
		tool.generate_normals()
		return tool.commit()

static func _hang(root: Node3D, label: String, tint: String) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = Cloth.TWILL
	mat.set_shader_parameter("wear", Geo.WEAR)
	mat.set_shader_parameter("cloth", Color(tint))
	mat.set_shader_parameter("piping", Color(COLLAR if tint == SHIRT else "678581"))
	var item := Geo.mesh_node(root, _patterns[label], Vector3.ZERO, tint, Vector3.ZERO, false)
	item.name = label
	item.material_override = mat

static func _sheet(root: Node3D, size: Vector3) -> void:
	if not _patterns.has("SheetDrape"):
		var cloth := Fabric.new()
		# Both sides of the shorter flap and the exposed back of the long one
		# need their own normals when the player looks up under the fold.
		for side: int in [1, -1]:
			_drape(cloth, size, side, false)
			_drape(cloth, size, side, true)
		_patterns["SheetDrape"] = cloth.sew()
	_hang(root, "SheetDrape", SHEET)
	for x: float in [-size.x * 0.36, size.x * 0.33]:
		_peg(root, Vector3(x, SHEET_LINE + _sag(SHEET_X + x), 0))

static func _drape(cloth: Fabric, size: Vector3, side: int, inside: bool) -> void:
	const ACROSS := 72
	const DOWN := 32
	const BEND := 4
	for row in DOWN + BEND + 1:
		var angle := minf(1.0, float(row) / BEND) * PI * 0.5
		var v := maxf(0.0, float(row - BEND) / DOWN)
		for col in ACROSS + 1:
			var u := float(col) / ACROSS
			var x := (u - 0.5) * size.x
			var wire := SHEET_LINE + _sag(SHEET_X + x)
			# Narrow tension folds fan out from the two pegs. Both panels
			# billow together, so even the deepest valleys stay separated.
			var ridge := minf(absf(u - 0.14 - v * 0.07), absf(u - 0.83 + v * 0.08))
			var pull := exp(-ridge * ridge * 240.0) * (1.0 - v)
			var phase := u * TAU * 4.5 + sin(u * 15.0 + v * 2.0) * 0.82
			var fold := sin(phase + v * 0.75) + sin(phase * 2.3 - v) * 0.25
			var swell := smoothstep(0.0, 0.32, v)
			var radius := 0.007 if inside else 0.008
			var z := side * (radius * sin(angle) + 0.009 * swell)
			z += (0.014 * fold + 0.006 * pull) * smoothstep(0.0, 0.27, v)
			var hem := -0.5 * size.y + (0.24 * size.y if side < 0 else 0.0)
			hem += 0.026 + 0.014 * sin(11.0 * u + side) + 0.008 * cos(phase)
			var y := lerpf(wire, hem, v) + radius * cos(angle)
			y += 0.019 * (pull - 0.5) * sin(PI * v)
			var light := 0.92 + side * fold * swell * 0.065 - pull * 0.13
			var stripe := 0.85 if row == DOWN + BEND - 2 else 0.0
			if row == DOWN + BEND or col == 0 or col == ACROSS:
				light *= 0.79
				stripe = 0.25
			cloth.point(Vector3(x * (1.0 - 0.015 * v), y, z), light, stripe)
	cloth.stitch(ACROSS, DOWN + BEND, (side < 0) != inside)

# Both faces share the shoulder and side seams. The collar is lower at
# the front, with a matching band at the ends of the short sleeves.
static func _shirt(root: Node3D, size: Vector3) -> void:
	const ACROSS := 32
	const DOWN := 32
	const ARM := 10
	if not _patterns.has("ShirtDrape"):
		var cloth := Fabric.new()
		for face: int in [1, -1]:
			for row in DOWN + 1:
				var v := float(row) / DOWN
				for col in ACROSS + 1:
					var u := 2.0 * col / ACROSS - 1.0
					var p := _shirt_point(size, u, v, face)
					var light := 0.94 + 0.06 * sin(10.0 * u + v)
					var trim := 0.0
					if absf(u) <= 0.5 and row <= 1:
						trim = 1.0
					elif col * 2 == ACROSS and row < 20 and face > 0:
						light *= 0.76
					elif row == DOWN:
						light *= 0.77
					cloth.point(p, light, trim)
			cloth.stitch(ACROSS, DOWN, face < 0)
			for side: int in [-1, 1]:
				for row in ARM + 1:
					var seam := _shirt_point(size, side, float(row) / DOWN, face)
					var t := float(row) / ARM
					var cuff := Vector3(side * (size.x * 0.5 - 0.063 * t), 0.087 - 0.095 * t,
							(0.013 * face + 0.004 * side) * sin(PI * t))
					for col in 9:
						var u := float(col) / 8.0
						var p := seam.lerp(cuff, u)
						p.y += 0.009 * sin(PI * u)
						p.z += 0.005 * sin(PI * t) * sin(TAU * u)
						cloth.point(p, 0.94 - t * 0.14, 1.0 if col >= 7 else 0.0)
				cloth.stitch(8, ARM, face != side)
		_patterns["ShirtDrape"] = cloth.sew()
	_hang(root, "ShirtDrape", SHIRT)
	for side: int in [-1, 1]:
		var x := side * 0.098
		_peg(root, Vector3(x, SHIRT_LINE + _sag(SHIRT_X + x), 0))
	for v: float in [0.14, 0.33, 0.52]:
		var at := _shirt_point(size, 0, v, 1)
		Geo.drum(root, 0.008, 0.004, at + Vector3.BACK * 0.001, COLLAR, Vector3(90, 0, 0), 16)

static func _shirt_point(size: Vector3, u: float, v: float, face: int) -> Vector3:
	var x := u * (0.109 + 0.019 * smoothstep(0.0, 0.65, v))
	var neck := sqrt(maxf(0.0, 1.0 - 4.0 * u * u))
	var y := SHIRT_LINE + _sag(SHIRT_X + x) + 0.008
	y -= neck * (0.056 if face > 0 else 0.024)
	var hem := -0.5 * size.y + 0.014 + 0.009 * sin(5.5 * u + 0.7)
	y = lerpf(y, hem, v)
	# Roll the shoulders over the wire, then flatten the panels at the side seams.
	var rise := smoothstep(0.0, 0.03125, v)
	var side_seam := smoothstep(0.19, 0.3125, v) * smoothstep(0.85, 1.0, absf(u))
	var loft := lerpf(0.012 * neck, 0.011 + 0.004 * sin(PI * v), rise)
	var z := face * loft * (1.0 - side_seam)
	z += (sin(10.0 * u - 1.2 * v) * 0.008 + sin(u * 18.0 + v) * 0.004) * smoothstep(0.0, 0.3, v)
	return Vector3(x, y, z)

# A sprung pair of wooden jaws. The wire passes between the jaws and the
# metal coil sits just above the fold, captive to the garment on removal.
static func _peg(root: Node3D, at: Vector3) -> void:
	if not _oak:
		_oak = Bed._wood(PEG, "75401f")
		_oak.set_shader_parameter("vertical_grain", true)
	var clip := Geo.group(root, at, "Peg")
	for side: int in [-1, 1]:
		var jaw := Geo.rounded_box(clip, Vector3(0.017, 0.058, 0.009), Vector3(0, 0.004, side * 0.013), PEG, 0.002)
		jaw.name = "PegJaw" + str(side + 1)
		jaw.rotation.x = side * 0.09
		jaw.material_override = _oak
		var nose := Geo.rounded_box(clip, Vector3(0.017, 0.012, 0.006), Vector3(0, -0.018, side * 0.008), PEG, 0.002)
		nose.material_override = _oak
		var spring := Geo.rounded_box(clip, Vector3(0.003, 0.013, 0.002), Vector3(0, 0.006, side * 0.0175), WIRE, 0.001)
		spring.material_override = _finish(WIRE)
	Geo.drum(clip, 0.0095, 0.02, Vector3.UP * 0.016, WIRE, Vector3(0, 0, 90)).material_override = _finish(WIRE)
	Geo.drum(clip, 0.0055, 0.021, Vector3.UP * 0.016, Sol.INK, Vector3(0, 0, 90))

static func _centered(at: Vector3, size: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)

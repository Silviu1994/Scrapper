extends RefCounted

# A sling chair: one striped cloth hung between two rails of a crossed steel frame.
const Sol := preload("res://scripts/salvage/sol_component.gd")
const Case := preload("res://scripts/salvage/wardrobe_art.gd")
const Cloth := preload("res://scripts/salvage/upholstery_art.gd")
const Rails := preload("res://scripts/salvage/seating_frame_art.gd")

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
const STRIPES := [[0.009, 2], [0.081, 0], [0.05, 1], [0.04, 0], [0.1, 2],
	[0.04, 0], [0.05, 1], [0.081, 0], [0.009, 2]]
const DYES := ["ebdaba", "c56645", "377c79"]
static var _cloth_meshes: Dictionary[String, ArrayMesh] = {}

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
	# The cloth's mounting point sits 8 mm above its stepped collision
	# centre. Centre the rolled cuffs on the steel, even when carried.
	var origin := _cloth_origin(spec)
	origin.y = TOP_RAIL.y + SLEEVE - float(spec.size.y) * 0.5
	if _cloth_meshes.is_empty():
		var fabrics: Array[ShaderMaterial] = []
		for dye: String in DYES:
			var twill := ShaderMaterial.new()
			twill.shader = Cloth.TWILL
			twill.set_shader_parameter("wear", Geo.WEAR)
			twill.set_shader_parameter("cloth", Color(dye))
			twill.set_shader_parameter("piping", Color("f6e1bb"))
			fabrics.append(twill)
		_cloth_meshes["WovenSling"] = _weave(_drape(), fabrics, false)
		_cloth_meshes["FrontSleeve"] = _weave(_wrap(SEAT_RAIL), fabrics, true)
		_cloth_meshes["BackSleeve"] = _weave(_wrap(TOP_RAIL), fabrics, true)
	for label: String in _cloth_meshes:
		var cloth := MeshInstance3D.new()
		cloth.name = label
		cloth.position = -origin
		cloth.mesh = _cloth_meshes[label]
		root.add_child(cloth)

# Tangents meet at the hollow of the seat. The cloth leaves each sleeve
# along its upper surface, with a round fold between seat and back.
static func _drape() -> PackedVector3Array:
	var front := SEAT_RAIL + Vector3(0, 0.018, -0.006)
	var low := Vector3(0, 0.395, -0.064)
	var back := TOP_RAIL + Vector3(0, -0.006, 0.018)
	var path := PackedVector3Array()
	for i in 13:
		path.append(front.bezier_interpolate(Vector3(0, 0.405, 0.13),
			Vector3(0, low.y, 0.016), low, i / 12.0))
	for i in range(1, 21):
		path.append(low.bezier_interpolate(Vector3(0, low.y, -0.146),
			Vector3(0, 0.51, -0.162), back, i / 20.0))
	return path

# The folded sleeve has an opening below so the cloth can lift off.
static func _wrap(rail: Vector3) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i in 25:
		var angle := lerpf(-2.2, 2.2, i / 24.0)
		path.append(rail + Vector3(0, cos(angle), -sin(angle)) * ((TUBE + SLEEVE) * 0.5))
	return path

# Cut each stripe along the same curve. Both faces and the folded edges
# are closed, so the player can view the cloth from underneath as well.
static func _weave(path: PackedVector3Array, fabrics: Array[ShaderMaterial], cuff: bool) -> ArrayMesh:
	var tools: Array[SurfaceTool] = []
	for fabric in fabrics:
		tools.append(Rails._surface(fabric))
	var x := -WIDTH * 0.5
	var left := _column(path, x, cuff)
	for stripe: Array in STRIPES:
		var tool: SurfaceTool = tools[stripe[1]]
		var width: float = stripe[0]
		var count := ceili(width / 0.013)
		for j in count:
			var next := x + width * (j + 1) / count
			var right := _column(path, next, cuff)
			for i in left.size():
				var k := (i + 1) % left.size()
				_quad(tool, left[i], left[k], right[k], right[i])
			left = right
		x += width
	# Close the two hems, bridging the front and back edges of the sheet.
	for side: int in [-1, 1]:
		var edge := _column(path, WIDTH * 0.5 * side, cuff)
		for i in path.size() - 1:
			var a := i if side > 0 else i + 1
			var b := i + 1 if side > 0 else i
			_quad(tools[2], edge[a], edge[b], edge[-1 - b], edge[-1 - a])
	var mesh := ArrayMesh.new()
	for tool in tools:
		tool.generate_normals()
		tool.index()
		tool.commit(mesh)
	return mesh

# X,Y,Z give the cut position. W supplies compression shading to the twill.
static func _column(path: PackedVector3Array, x: float, cuff: bool) -> PackedVector4Array:
	var column := PackedVector4Array()
	var last := path.size() - 1
	var hem := absf(x) > WIDTH * 0.5 - 0.005
	var t := x * 2.0 / WIDTH
	for side: int in [1, -1]:
		for j in path.size():
			var i := j if side > 0 else last - j
			var tangent := path[mini(last, i + 1)] - path[maxi(0, i - 1)]
			var normal := Vector3.RIGHT.cross(tangent).normalized()
			var loft := 0.0038 if cuff else (0.0045 if hem else 0.0025)
			var shade := 0.88 if hem else 1.0
			var p := path[i] + Vector3.RIGHT * x + normal * (side * loft)
			if not cuff:
				var tension := sin(PI * i / last)
				var fold := cos(x * 91 + i * 0.21) * t * t
				p -= normal * tension * (0.011 * (1.0 - t * t) + 0.002 * fold)
				shade *= 1.0 - tension * (0.1 + 0.07 * fold)
			column.append(Vector4(p.x, p.y, p.z, shade))
	return column

static func _quad(tool: SurfaceTool, a: Vector4, b: Vector4, c: Vector4, d: Vector4) -> void:
	for p: Vector4 in [a, b, c, a, c, d]:
		tool.set_color(Color(p.w, 0, 0))
		tool.add_vertex(Vector3(p.x, p.y, p.z))

# The pivot follows the actual crossing in the YZ plane. Offset the two
# tube runs sideways so they turn past one another around the brass pin.
static func _frame(root: Node3D, spec: Dictionary) -> void:
	var down := Vector3.DOWN * float(spec.size.y) * 0.5
	var short := SEAT_RAIL - REAR_FOOT
	var long := TOP_RAIL - FRONT_FOOT
	var along := (FRONT_FOOT - REAR_FOOT).cross(long).x / short.cross(long).x
	var pivot := REAR_FOOT + short * along + down
	var inner := 0.2405
	var outer := 0.2595
	for i in 2:
		var out := Vector3.RIGHT * (2 * i - 1)
		var rear := down + out * inner
		var front := down + out * outer
		_tube(root, REAR_FOOT + rear, SEAT_RAIL + rear, 0.0095, Case._steel)
		_tube(root, FRONT_FOOT + front, TOP_RAIL + front, 0.0095, Case._steel)
		# Wide outer eye, inset washer and peened head, all captive.
		_tube(root, pivot + out * 0.233, pivot + out * 0.265, 0.021, Case._steel)
		var eye := _tube(root, pivot + out * 0.264, pivot + out * 0.2695, 0.017, Case._brass)
		eye.name = "Pivot%d" % (i + 1)
		_tube(root, pivot + out * 0.269, pivot + out * 0.27, 0.009, Case._steel)
		for foot: Vector3 in [REAR_FOOT, FRONT_FOOT]:
			var axis := (short if foot == REAR_FOOT else long).normalized()
			var low := foot + (rear if foot == REAR_FOOT else front)
			_tube(root, low + axis * 0.032, low + axis * 0.053, 0.0105, Case._brass)
			var boot := foot + down
			_tube(root, boot + out * 0.21, boot + out * 0.27, TUBE, Geo.material(Geo.RUBBER))
		for rail: Vector3 in [SEAT_RAIL, TOP_RAIL]:
			var end := rail + down
			var x := inner if rail == SEAT_RAIL else outer
			_tube(root, end + out * 0.23, end + out * (x + 0.006), 0.016, Case._steel)
			_tube(root, end + out * (x + 0.005), end + out * (x + 0.01), 0.012, Case._brass)
	for rail: Vector3 in [FRONT_FOOT, REAR_FOOT, SEAT_RAIL, TOP_RAIL]:
		var radius := TUBE if rail.y > TUBE else 0.011
		_tube(root, rail + down + Vector3.LEFT * 0.232, rail + down + Vector3.RIGHT * 0.232, radius, Case._steel)
	Sol.tag(root, FRONT_FOOT + down + Vector3.BACK * 0.011, 0.052, "G1")

static func _tube(root: Node3D, start: Vector3, end: Vector3, radius: float, finish: Material) -> MeshInstance3D:
	var vector := end - start
	var tube := Geo.drum(root, radius, vector.length(), (start + end) * 0.5, Sol.IRON, Vector3.ZERO, 24)
	tube.quaternion = Quaternion(Vector3.UP, vector.normalized())
	tube.material_override = finish
	return tube

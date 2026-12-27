extends RefCounted

# A continuous length of twill, with a shorter drop behind the bar. Red
# shades compressed cloth, green changes the yarn within the woven bands.
const Upholstery := preload("res://scripts/salvage/upholstery_art.gd")
const COLUMNS := 48
const BEND := 16
const RADIUS := 0.011
# Distances up from each hem, cream yarn fraction and raised selvedge.
const HEM := [
	Vector3(0, 0, 0), Vector3(0.002, 0, 0.001), Vector3(0.009, 0, 0.001),
	Vector3(0.011, 0, -0.001), Vector3(0.013, 0, 0),
	Vector3(0.039, 0, 0), Vector3(0.040, 1, 0), Vector3(0.044, 1, 0),
	Vector3(0.045, 0, 0), Vector3(0.051, 0, 0), Vector3(0.052, 1, 0),
	Vector3(0.071, 1, 0), Vector3(0.072, 0, 0), Vector3(0.078, 0, 0),
	Vector3(0.079, 1, 0), Vector3(0.083, 1, 0), Vector3(0.084, 0, 0)]
static var _towels: Dictionary[Vector3, ArrayMesh] = {}

static func build(root: Node3D, size: Vector3) -> void:
	if not _towels.has(size):
		var cloth := ShaderMaterial.new()
		cloth.shader = Upholstery.TWILL
		cloth.set_shader_parameter("wear", Geo.WEAR)
		cloth.set_shader_parameter("cloth", Color("468686"))
		cloth.set_shader_parameter("piping", Color("f5e4bd"))
		var mesh := Pattern.new().sew(size)
		mesh.surface_set_material(0, cloth)
		_towels[size] = mesh
	var towel := MeshInstance3D.new()
	towel.mesh = _towels[size]
	towel.name = "WovenTowel"
	root.add_child(towel)

class Pattern:
	var shell := Upholstery.Cushion.new()
	var width: float
	var axis: float

	func sew(size: Vector3) -> ArrayMesh:
		width = size.x
		axis = size.y * 0.5 - 0.02
		var outside := _panel(size.y - 0.02, true)
		var inside := _panel(size.y - 0.02, false)
		shell._join(inside, outside)
		return shell._mesh()

	# Follow the cloth from back hem to front. The inside of the bend
	# rests directly on the bar. Both faces meet at the sewn edge.
	func _panel(drop: float, outer: bool) -> PackedInt32Array:
		var first := shell.points.size()
		_flap(drop * 0.58, -1, outer)
		for j in BEND + 1:
			var angle := PI * j / BEND
			for i in COLUMNS + 1:
				var u := float(i) / COLUMNS
				var r := RADIUS + (0.008 if outer else 0.0)
				var p := Vector3((u - 0.5) * width, axis + r * sin(angle), -r * cos(angle))
				_stitch(p, 1.0, 0.0, outer)
		_flap(drop, 1, outer)
		var stride := COLUMNS + 1
		var last := shell.points.size() - stride
		for row in range(first, last, stride):
			for i in COLUMNS:
				var a := row + i
				if outer:
					shell._quad(a, a + 1, a + stride + 1, a + stride)
				else:
					shell._quad(a, a + stride, a + stride + 1, a + 1)
		var border := PackedInt32Array()
		for i in COLUMNS:
			border.append(first + i)
		for row in range(first, last, stride):
			border.append(row + COLUMNS)
		for i in COLUMNS:
			border.append(last + COLUMNS - i)
		for row in range(last, first, -stride):
			border.append(row)
		return border

	func _flap(drop: float, side: int, outer: bool) -> void:
		var rows := HEM.duplicate()
		for i in range(1, 16):
			rows.append(Vector3(lerpf(HEM[-1].x, drop, i / 16.0), 0, 0))
		if side > 0:
			rows.reverse()
		for row: Vector3 in rows:
			var t := 1.0 - row.x / drop
			for i in COLUMNS + 1:
				var u := float(i) / COLUMNS
				var edge := u * 2.0 - 1.0
				# Uneven folds grow below the tight bend. Carry the pattern
				# around each fold instead of laying stripes over the fabric.
				var wave := sin(17.0 * u + 0.65 * t + 0.5 * side) * 0.68 + sin(31.0 * u - t) * 0.32
				var fall := smoothstep(0.0, 0.55, t)
				var x := (u - 0.5) * width - t * (edge * 0.007 + 0.004 * sin(7.0 * u + t))
				var rise := 0.009 + 0.006 * edge * side + 0.003 * wave + 0.004 * edge * edge
				var y := axis - drop * t + rise * t
				var depth := RADIUS + fall * (0.006 * wave - 0.002 * t)
				if outer:
					depth += 0.008 + row.z
				var light := 0.93 + 0.07 * wave * fall + row.z * 150.0
				_stitch(Vector3(x, y, side * depth), light, row.y, outer)

	func _stitch(p: Vector3, light: float, yarn: float, outer: bool) -> void:
		shell.points.append(p)
		shell.colors.append(Color(light if outer else light * 0.73, yarn, 0))

extends RefCounted

# Sew two rounded panels together with a welted boxing strip. All geometry
# is local to the removable load, including the cloth-covered buttons.
const TWILL := preload("res://data/materials/upholstery.gdshader")
const COLUMNS := 32
const ROWS := 20
const INSET := 0.020
const CORNER := 0.051
const CROWN := 0.027
# Offset from the panel edge, height above its rim, ambient shading, cord.
const WELT := [
	Vector4(0.002, -0.003, 0.49, 0.0),
	Vector4(0.004, 0.002, 0.84, 0.82),
	Vector4(0.008, 0.003, 1.0, 1.0),
	Vector4(0.011, -0.001, 0.91, 0.84),
	Vector4(0.010, -0.006, 0.53, 0.0),
	Vector4(0.015, -0.012, 0.90, 0.0),
	Vector4(0.019, -0.028, 0.98, 0.0),
]
static var _patterns: Dictionary[Vector4, ArrayMesh] = {}
static var _finishes: Dictionary[bool, ShaderMaterial] = {}

static func build(root: Node3D, size: Vector3, seat: bool, pair: bool) -> void:
	# The panel faces +Z. Rotate the whole mesh to face up for a seat pad.
	var width := size.x * 0.5 - 0.004 if pair else size.x
	var panel := Vector3(width, size.z, size.y) if seat else Vector3(width, size.y, size.z)
	var key := Vector4(panel.x, panel.y, panel.z, 1.0 if seat else 0.0)
	if not _patterns.has(key):
		var pattern := Cushion.new()
		_patterns[key] = pattern.sew(panel, seat)
	if not _finishes.has(pair):
		var material := ShaderMaterial.new()
		material.shader = TWILL
		material.set_shader_parameter("wear", Geo.WEAR)
		material.set_shader_parameter("cloth", Color("33797a" if pair else "ca883e"))
		material.set_shader_parameter("piping", Color("88b9ac" if pair else "eed098"))
		_finishes[pair] = material
	for side: int in ([-1, 1] if pair else [0]):
		var pad := MeshInstance3D.new()
		pad.mesh = _patterns[key]
		pad.material_override = _finishes[pair]
		pad.position.x = side * (size.x - width) * 0.5
		if seat:
			pad.rotation.x = -PI * 0.5
		root.add_child(pad)

class Cushion:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var face: Vector2
	var rim: float
	var seat: bool

	func sew(dimensions: Vector3, is_seat: bool) -> ArrayMesh:
		face = Vector2(dimensions.x, dimensions.y) * 0.5 - Vector2.ONE * INSET
		rim = dimensions.z * 0.5 - CROWN
		seat = is_seat
		var front := _panel(1)
		var back := _panel(-1)
		var previous := front
		for row: Vector4 in WELT:
			previous = _band(previous, front, row, 1)
		previous = _band(previous, front, Vector4(INSET, -rim, 1.0, 0.0), 1)
		for i in range(WELT.size() - 1, -1, -1):
			previous = _band(previous, back, WELT[i], -1)
		_join(previous, back)
		return _mesh()

	# Ease extra vertices into the rounded corners without pinching the cloth.
	func _cut(x: int, y: int) -> Vector2:
		var uv := Vector2(2.0 * x / COLUMNS - 1.0, 2.0 * y / ROWS - 1.0)
		var point := face * uv * (Vector2.ONE * 1.45 - uv * uv * 0.45)
		var core := face - Vector2.ONE * CORNER
		var offset := (point.abs() - core).max(Vector2.ZERO)
		return point + point.sign() * (offset.normalized() * maxf(offset.x, offset.y) - offset)

	func _panel(side: int) -> PackedInt32Array:
		var start := points.size()
		var stride := COLUMNS + 1
		var button_x := _cut(21, 10).x
		for y in ROWS + 1:
			for x in COLUMNS + 1:
				var p := _cut(x, y)
				var uv := p.abs() / face
				var fill := (1.0 - pow(uv.x, 3.2)) * (1.0 - pow(uv.y, 3.2))
				# The underside has a broad flat contact patch over the steel slats.
				var loft := CROWN * (fill if side == 1 else smoothstep(0.0, 0.5, fill))
				var light := 0.86 + fill * 0.14
				if side == 1 and not seat:
					var d := Vector2(absf(p.x) - button_x, p.y)
					var pinch := exp(-d.length_squared() / 0.0036)
					var fold := exp(-pow(absf(d.x) - absf(d.y), 2.0) / 0.00028)
					loft -= pinch * (0.023 + 0.011 * fold)
					light -= pinch * (0.38 + 0.1 * fold)
				elif side == 1:
					# A shallow sitting hollow leaves the front roll proud.
					loft -= 0.012 * exp(-6.0 * uv.length_squared())
				points.append(Vector3(p.x, p.y, side * (rim + loft)))
				colors.append(Color(light, 0, 0))
				if x > 0 and y > 0:
					var i := points.size() - 1
					if side == 1:
						_quad(i - stride - 1, i - 1, i, i - stride)
					else:
						_quad(i - stride - 1, i - stride, i, i - 1)
		if side == 1 and not seat:
			for x: int in [11, 21]:
				_button(points[start + 10 * stride + x])
		var border := PackedInt32Array()
		for x in COLUMNS:
			border.append(start + x)
		for y in ROWS:
			border.append(start + y * stride + COLUMNS)
		for x in COLUMNS:
			border.append(start + ROWS * stride + COLUMNS - x)
		for y in ROWS:
			border.append(start + (ROWS - y) * stride)
		return border

	func _band(previous: PackedInt32Array, border: PackedInt32Array, row: Vector4, side: int) -> PackedInt32Array:
		var ring := PackedInt32Array()
		for index in border:
			var p := points[index]
			var axis := (Vector2(absf(p.x), absf(p.y)) - face + Vector2.ONE * CORNER).max(Vector2.ZERO).normalized()
			ring.append(points.size())
			points.append(Vector3(p.x + signf(p.x) * axis.x * row.x, p.y + signf(p.y) * axis.y * row.x, p.z + side * row.y))
			colors.append(Color(row.z, row.w, 0))
		_join(previous, ring)
		return ring

	func _button(at: Vector3) -> void:
		var cap := points.size()
		points.append(at + Vector3.BACK * 0.013)
		colors.append(Color(0.88, 0.15, 0))
		for i in 12:
			var angle := TAU * i / 12
			var edge := Vector3(cos(angle), sin(angle), 0.0)
			points.append(at + edge * 0.014 + Vector3.BACK * 0.009)
			colors.append(Color(0.82, 0.08, 0))
			points.append(at + edge * 0.013)
			colors.append(Color(0.42, 0.0, 0))
			var a := cap + 1 + i * 2
			var b := cap + 1 + ((i + 1) % 12) * 2
			indices.append_array(PackedInt32Array([cap, b, a]))
			_quad(a, b, b + 1, a + 1)

	func _join(first: PackedInt32Array, second: PackedInt32Array) -> void:
		for i in first.size():
			var j := (i + 1) % first.size()
			_quad(first[i], first[j], second[j], second[i])

	func _quad(a: int, b: int, c: int, d: int) -> void:
		indices.append_array(PackedInt32Array([a, b, c, a, c, d]))

	func _mesh() -> ArrayMesh:
		var normals := PackedVector3Array()
		normals.resize(points.size())
		for i in range(0, indices.size(), 3):
			var a := indices[i]
			var b := indices[i + 1]
			var c := indices[i + 2]
			var n := (points[c] - points[a]).cross(points[b] - points[a]).normalized()
			normals[a] += n
			normals[b] += n
			normals[c] += n
		for i in normals.size():
			normals[i] = normals[i].normalized()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh

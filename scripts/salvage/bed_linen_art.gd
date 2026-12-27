extends RefCounted

const Upholstery := preload("res://scripts/salvage/upholstery_art.gd")
const LINEN := preload("res://data/materials/bed_linen.gdshader")
static var _patterns: Dictionary[Vector3, ArrayMesh] = {}

# Sew the ticking flat in XY and turn the finished mattress face up.
static func build(root: Node3D, size: Vector3) -> void:
	if not _patterns.has(size):
		var cloth := ShaderMaterial.new()
		cloth.shader = LINEN
		cloth.set_shader_parameter("wear", Geo.WEAR)
		var mesh := Pattern.new().sew(size)
		mesh.surface_set_material(0, cloth)
		_patterns[size] = mesh
	var pad := MeshInstance3D.new()
	pad.name = "Mattress"
	pad.mesh = _patterns[size]
	pad.rotation.x = -PI * 0.5
	root.add_child(pad)

class Pattern:
	var shell := Upholstery.Cushion.new()
	var cells: Vector2i
	var depth: float

	func sew(size: Vector3) -> ArrayMesh:
		cells = Vector2i(6 if size.x > 1.2 else 4, 8)
		depth = size.y * 0.5 - 0.027
		shell.face = Vector2(size.x, size.z) * 0.5 - Vector2.ONE * Upholstery.INSET
		var front := _panel(1)
		var back := _panel(-1)
		var previous := front
		var welt := Upholstery.WELT
		for row: Vector4 in welt:
			previous = shell._band(previous, front, row, 1)
		previous = shell._band(previous, front, Vector4(Upholstery.INSET, -depth, 0.94, 0.0), 1)
		for i in range(welt.size() - 1, -1, -1):
			previous = shell._band(previous, back, welt[i], -1)
		shell._join(previous, back)
		return shell._mesh()

	func _panel(side: int) -> PackedInt32Array:
		# Equal perimeters let each point stitch to its opposing panel.
		var grid := cells * 8
		var start := shell.points.size()
		var stride := grid.x + 1
		var core := shell.face - Vector2.ONE * Upholstery.CORNER
		for y in grid.y + 1:
			for x in grid.x + 1:
				var uv := Vector2(x, y) / Vector2(grid)
				var p := (uv * 2.0 - Vector2.ONE) * shell.face
				var delta := (p.abs() - core).max(Vector2.ZERO)
				p += p.sign() * (delta.normalized() * maxf(delta.x, delta.y) - delta)
				_sew_point(p, uv, side)
				if x > 0 and y > 0:
					var i := shell.points.size() - 1
					if side == 1:
						shell._quad(i - stride - 1, i - 1, i, i - stride)
					else:
						shell._quad(i - stride - 1, i - stride, i, i - 1)
		var border := PackedInt32Array()
		for x in grid.x:
			border.append(start + x)
		for y in grid.y:
			border.append(start + y * stride + grid.x)
		for x in grid.x:
			border.append(start + grid.y * stride + grid.x - x)
		for y in grid.y:
			border.append(start + (grid.y - y) * stride)
		return border

	func _sew_point(p: Vector2, uv: Vector2, side: int) -> void:
		var edge := (uv * 2.0 - Vector2.ONE).abs()
		var turn := smoothstep(0.0, 0.115, 1.0 - maxf(edge.x, edge.y))
		var loft := 0.027 * turn
		var light := 0.88 + 0.12 * turn
		if side == 1:
			var square := uv * Vector2(cells)
			var d := square - square.floor() - Vector2.ONE * 0.5
			var tuft := exp(-d.length_squared() * 65.0)
			loft -= 0.014 * tuft
			light -= 0.36 * tuft
		shell.points.append(Vector3(p.x, p.y, side * (depth + loft)))
		shell.colors.append(Color(light, 0.0, 0.0))

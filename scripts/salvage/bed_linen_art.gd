extends RefCounted

const Upholstery := preload("res://scripts/salvage/upholstery_art.gd")
const LINEN := preload("res://data/materials/bed_linen.gdshader")
enum Piece { QUILT, PILLOW, CUFF, MATTRESS }
static var _patterns: Dictionary[Vector4, ArrayMesh] = {}

static func build(root: Node3D, size: Vector3, mattress: bool) -> void:
	var wide := size.x > 1.2
	if mattress:
		_dress(root, Piece.MATTRESS, Vector2(size.x, size.z), Vector3.ZERO, wide)
		return
	var top := size.z * 0.5
	var length := size.z - 0.48
	_dress(root, Piece.QUILT, Vector2(size.x, length), Vector3(0, -0.019, 0.24), wide)
	_dress(root, Piece.CUFF, Vector2(size.x - 0.012, 0.206), Vector3(0, 0.021, 0.58 - top), wide)
	for direction: int in ([-1, 1] if wide else [0]):
		var at := Vector3(direction * 0.36, 0, 0.245 - top + direction * 0.009)
		var pillow := _dress(root, Piece.PILLOW, Vector2(0.674, 0.398), at, wide)
		pillow.rotate_y((PI if direction == -1 else 0.0) + direction * 0.035)

# Author each pattern flat in XY and turn the finished shell face up. Left and
# right pillowcases share one mesh even though their openings point outwards.
static func _dress(root: Node3D, piece: Piece, size: Vector2, at: Vector3, wide: bool) -> MeshInstance3D:
	var key := Vector4(size.x, size.y, float(piece), 1.0 if wide else 0.0)
	if not _patterns.has(key):
		var cloth := ShaderMaterial.new()
		cloth.shader = LINEN
		cloth.set_shader_parameter("wear", Geo.WEAR)
		cloth.set_shader_parameter("piece", piece)
		cloth.set_shader_parameter("extent", size * 0.5)
		cloth.set_shader_parameter("dye", Color("286a71" if wide else "ad522e"))
		cloth.set_shader_parameter("accent", Color("cf9254" if wide else "e3a34f"))
		var mesh := Pattern.new().sew(piece, size, wide)
		mesh.surface_set_material(0, cloth)
		_patterns[key] = mesh
	var pad := MeshInstance3D.new()
	pad.name = ["Duvet", "Pillow", "Fold", "Mattress"][piece] + str(root.get_child_count())
	pad.mesh = _patterns[key]
	pad.position = at
	pad.rotation.x = -PI * 0.5
	root.add_child(pad)
	return pad

class Pattern:
	var shell := Upholstery.Cushion.new()
	var piece: Piece
	var cells: Vector2i
	var depth: float
	var inset: float

	func sew(kind: Piece, size: Vector2, wide: bool) -> ArrayMesh:
		piece = kind
		cells = Vector2i(6 if wide else 4, 6)
		if piece == Piece.MATTRESS:
			cells.y = 8
		elif piece == Piece.PILLOW:
			cells = Vector2i(4, 3)
		elif piece == Piece.CUFF:
			cells.y = 2
		depth = [0.018, 0.010, 0.009, 0.053][piece]
		inset = Upholstery.INSET if piece == Piece.MATTRESS else 0.011
		shell.face = size * 0.5 - Vector2.ONE * inset
		var front := _panel(1)
		var back := _panel(-1)
		var previous := front
		# Mattress ticking uses the full upholstery cord. Scale it down
		# for a narrow rolled hem around the much thinner cotton covers.
		var welt := Upholstery.WELT if piece == Piece.MATTRESS else [
			Vector4(0.003, -0.003, 0.56, 0.0), Vector4(0.006, -0.001, 0.99, 1.0),
			Vector4(0.009, -0.004, 0.93, 1.0), Vector4(0.009, -0.007, 0.80, 0.0)]
		for row: Vector4 in welt:
			previous = shell._band(previous, front, row, 1)
		previous = shell._band(previous, front, Vector4(inset, -depth, 0.94, 0.0), 1)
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
		var loft := 0.0
		var light := 0.88 + 0.12 * turn
		var ripple := sin(13.0 * p.x + 4.0 * p.y) + 0.46 * cos(29.0 * p.x - 7.0 * p.y)
		var square := uv * Vector2(cells)
		if piece == Piece.PILLOW:
			var fill := sqrt(maxf(0.0, (1.0 - edge.x * edge.x) * (1.0 - edge.y * edge.y)))
			var pleats := sin(88.0 * p.y + 16.0 * p.x) * pow(edge.x, 5.0)
			pleats += sin(75.0 * p.x - 10.0 * p.y) * pow(edge.y, 5.0)
			loft = 0.04 * fill + 0.006 * pleats * turn
			light += 0.12 * pleats
		elif piece == Piece.MATTRESS:
			loft = 0.027 * turn
			if side == 1:
				var d := square - square.floor() - Vector2.ONE * 0.5
				var tuft := exp(-d.length_squared() * 65.0)
				loft -= 0.014 * tuft
				light -= 0.36 * tuft
		elif piece == Piece.CUFF:
			# The fold rises into a soft roll and falls over the top of the duvet.
			loft = (0.008 + 0.009 * sin(uv.y * PI)) * turn if side == 1 else 0.014 * turn
			p.y += ripple * 0.006 * (1.0 - uv.y)
		elif side == 1:
			var channel := absf(sin(square.x * PI)) * absf(sin(square.y * PI))
			var quilt := 1.0 - smoothstep(0.82, 0.92, uv.y)
			var waves := 0.003 * ripple + 0.003 * sin(10.0 * p.y + p.x * 5.0)
			loft = (0.012 + waves + 0.019 * sqrt(channel) * quilt) * turn
			light -= 0.21 * (1.0 - sqrt(channel)) * quilt
		else:
			loft = 0.013 * turn
		var wave := 0.0
		if piece == Piece.CUFF or piece == Piece.QUILT:
			wave = 0.0025 * ripple * (1.0 - turn)
			p.x *= 0.994 + 0.005 * sin(p.y * 16.0 + p.x)
		shell.points.append(Vector3(p.x, p.y, side * (depth + loft) + wave))
		shell.colors.append(Color(light, 0.0, 0.0))

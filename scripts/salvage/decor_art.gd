extends RefCounted

# Rugs, curtains, pictures, floor lamps, the bathroom wall and a dead plant, in the colours of the workshop bunk.
# Local +Z is the front.
const Cabin := preload("res://scripts/factory/cabin.gd")
const Furniture := preload("res://scripts/salvage/home_furniture_art.gd")
const BathLinen := preload("res://scripts/salvage/bath_linen_art.gd")
const Case := preload("res://scripts/salvage/wardrobe_art.gd")
const Rails := preload("res://scripts/salvage/seating_frame_art.gd")
const Bed := preload("res://scripts/salvage/bed_frame_art.gd")
const Table := preload("res://scripts/salvage/coffee_table_art.gd")
const CORNER := 0.095
const BORDER := 0.02
const LINEN := "d8c39a"
const WARM := "ffb36b"
# Sky, sun and ridge of each print.
const PRINTS := [["557e95", "e79956", "9a513c"], ["bb6853", "ffdc8a", "505377"], ["8fb0a6", "efe0b0", "4f6b4a"]]
static var _glow: StandardMaterial3D
static var _steel := Rails._metal("403c39", 0.38, 0.4)
static var _glass: ArrayMesh
static var _backing: ArrayMesh

static func build(root: Node3D, spec: Dictionary) -> void:
	var key: String = spec.key
	var size: Vector3 = spec.size
	if key.ends_with("shade"):
		_shade(root, size)
	elif key.ends_with("stand"):
		_stand(root, size)
	elif spec.title == "Rug":
		_rug(root, size)
		if spec.get("weathered", true):
			var finish := spec.duplicate()
			finish.house_surface = 3
			# Lay the pattern across the whole rug, with +Y facing the room.
			var across := Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3.ZERO)
			for mesh: MeshInstance3D in root.get_children():
				if mesh.get_aabb().size.length() > 0.14: # Leave the loose fringe threads batched.
					Geo.house_dirt_on_mesh(mesh, finish, across * mesh.transform)
	elif spec.title == "Curtains":
		_curtains(root, size)
	elif spec.title == "Mirror glass":
		if not _glass:
			_glass = _mirror_glass(size)
		var pane := MeshInstance3D.new()
		pane.mesh = _glass
		pane.name = "SilveredGlass"
		root.add_child(pane)
	elif spec.title == "Mirror backing":
		if not _backing:
			_backing = _mirror_backing(size)
		var frame := MeshInstance3D.new()
		frame.mesh = _backing
		frame.name = "WalnutFrame"
		root.add_child(frame)
	elif spec.title == "Towel":
		BathLinen.build(root, size)
	elif spec.title == "Towel rail":
		_towel_rail(root, part_sections(spec))
	elif spec.title == "Dead plant":
		_plant(root, size)
	else:
		_picture(root, size, absi(hash(key)) % PRINTS.size())

# Only what is really there can be aimed at: a rug is flat, and a window stays open between curtains.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	var half := size * 0.5
	if spec.title == "Rug":
		# Thin enough to stand furniture on and to walk over.
		return [_at(Vector3(0, -half.y + 0.004, 0), Vector3(size.x, 0.008, size.z))]
	if spec.title == "Curtains":
		var result: Array[AABB] = [_at(Vector3(0, half.y - 0.03, 0), Vector3(size.x, 0.06, size.z))]
		for side: int in [-1, 1]:
			result.append(_at(Vector3(side * (half.x - 0.1), -0.03, 0), Vector3(0.18, size.y - 0.06, 0.05)))
		return result
	if spec.title == "Mirror backing":
		# Keep the sheet, ledge and two top targeting sections under the trim.
		var sheet: Array[AABB] = [_at(Vector3(0, 0, -half.z + 0.003), Vector3(size.x, size.y, 0.006)),
				_at(Vector3(0, -half.y + 0.01, 0), Vector3(size.x, 0.02, size.z))]
		for side: int in [-1, 1]:
			sheet.append(_at(Vector3(side * 0.2, half.y - 0.01, 0), Vector3(0.06, 0.02, size.z)))
		return sheet
	if spec.title == "Towel rail":
		var rail: Array[AABB] = [_at(Vector3(0, 0.02, 0.035), Vector3(0.55, 0.022, 0.022))]
		for side: int in [-1, 1]:
			rail.append(_at(Vector3(side * 0.275, 0, -half.z + 0.003), Vector3(0.05, 0.1, 0.006)))
			rail.append(_at(Vector3(side * 0.275, 0.02, -0.005), Vector3(0.02, 0.02, 0.08)))
		return rail
	if spec.title == "Lamp stand":
		return [_at(Vector3(0, -half.y + 0.025, 0), Vector3(size.x, 0.05, size.z)),
				_at(Vector3.ZERO, Vector3(0.06, size.y, 0.06))]
	if spec.title == "Dead plant":
		return [_at(Vector3(0, -half.y + 0.17, 0), Vector3(0.36, 0.34, 0.36)),
				_at(Vector3(0, 0.17, 0), Vector3(0.24, size.y - 0.34, 0.24))]
	return [AABB(-half, size)]

static func _rug(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	Furniture._cloth(root, Vector3(size.x, 0.008, size.z), Vector3(0, half.y - 0.006, 0), Cabin.TEAL, 0.003)
	var top := half.y - 0.001
	for side: int in [-1, 1]:
		for band: Array in [[0.1, 0.07, Cabin.CLAY], [0.19, 0.03, Cabin.OCHRE]]:
			Geo.box(root, Vector3(band[1], 0.002, size.z - 0.04), Vector3(side * (half.x - band[0]), top, 0), band[2])
			Geo.box(root, Vector3(size.x - 0.04, 0.002, band[1]), Vector3(0, top + 0.001, side * (half.z - band[0])), band[2])
		# A fringe at both ends.
		for i in int(size.z / 0.08):
			Geo.box(root, Vector3(0.07, 0.003, 0.018), Vector3(side * (half.x + 0.03), 0.0085, -half.z + 0.05 + i * 0.08), LINEN)
	for i in [-1, 0, 1]:
		Geo.box(root, Vector3(0.2, 0.003, 0.2), Vector3(i * size.x * 0.2, top, 0), Cabin.CLAY if i == 0 else Cabin.OCHRE,
				false, Vector3(0, 45, 0))

static func _curtains(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	var rod := half.y - 0.03
	Furniture._wood(root, Vector3(size.x, 0.028, 0.028), Vector3(0, rod, 0.015), 0.012)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.025, 0.04, half.z + 0.015), Vector3(side * (half.x - 0.012), rod, -0.02), Geo.DARK)
		# Folds, then a band that ties them back.
		for i in 4:
			var x := side * (half.x - 0.035 - i * 0.045)
			Furniture._cloth(root, Vector3(0.052, size.y - 0.07, 0.04), Vector3(x, -0.035, 0.012 + (i % 2) * 0.018),
					Cabin.CLAY, 0.018)
		Geo.box(root, Vector3(0.19, 0.045, 0.08), Vector3(side * (half.x - 0.1), -0.23, 0.02), Cabin.OCHRE)
	# A short frill between them.
	Furniture._cloth(root, Vector3(size.x - 0.04, 0.11, 0.02), Vector3(0, rod - 0.07, 0.04), Cabin.CLAY, 0.008)

static func _picture(root: Node3D, size: Vector3, print_index: int) -> void:
	var half := size * 0.5
	Geo.box(root, Vector3(size.x - 0.04, size.y - 0.04, 0.012), Vector3(0, 0, -half.z + 0.008), LINEN)
	for side: int in [-1, 1]:
		Furniture._wood(root, Vector3(0.04, size.y, size.z), Vector3(side * (half.x - 0.02), 0, 0), 0.008)
		Furniture._wood(root, Vector3(size.x - 0.08, 0.04, size.z), Vector3(0, side * (half.y - 0.02), 0), 0.008)
	# The print is one of the postcards over the bunk.
	var colors: Array = PRINTS[print_index]
	Cabin._postcard(root, 0, 0, colors[0], colors[1], colors[2])
	var card: Node3D = root.get_child(-1)
	card.position = Vector3(0, -0.015, -0.004)
	card.rotation = Vector3.ZERO

# The sheet stays against the wall. A routed walnut lip with a narrow
# brass bead supports the pane all the way around its rounded perimeter.
static func _mirror_backing(size: Vector3) -> ArrayMesh:
	var steel := Rails._surface(_steel)
	var walnut := Rails._surface(Bed._wood("ac683c", "512712"))
	var brass := Rails._surface(Case._brass)
	var h := size.z * 0.5
	var seat := -h + 0.006
	var rear := _outline(size, CORNER, 0.002, -h)
	var plate := _outline(size, CORNER, 0.002, seat)
	var edge := _outline(size, CORNER, 0, seat + 0.003)
	var shoulder := _outline(size, CORNER, 0, h - 0.008)
	var bevel := _outline(size, CORNER, 0.002, h - 0.003)
	var face := _outline(size, CORNER, 0.007, h)
	var lip := _outline(size, CORNER, 0.015, h)
	var bead := _outline(size, CORNER, 0.019, h - 0.001)
	var rim := _outline(size, CORNER, BORDER, h - 0.003)
	var base := _outline(size, CORNER, BORDER, seat)
	_cap(steel, rear, false)
	_strip(steel, rear, plate)
	_strip(walnut, plate, edge)
	_strip(walnut, edge, shoulder)
	_strip(walnut, shoulder, bevel)
	_strip(walnut, bevel, face)
	_strip(walnut, face, lip)
	_strip(brass, lip, bead)
	_strip(brass, bead, rim)
	_strip(walnut, rim, base)
	_cap(steel, base, true)
	return Bed._mesh([steel, walnut, brass])

# Soft diagonal daylight is part of the silvered face. It stops at the
# polished bevel, and travels with the glass when lifted out of its frame.
static func _mirror_glass(size: Vector3) -> ArrayMesh:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0, 0.24, 0.30, 0.40, 0.42, 0.46, 0.49, 0.506, 0.71, 1])
	ramp.colors = PackedColorArray([Color("819ca8"), Color("c4d6db"), Color("edf3f2"), Color("dae7ea"),
			Color("aec7d2"), Color("bbd0da"), Color("e6f1f3"), Color("aec6d1"), Color("899faa"), Color("d6dedd")])
	var light := GradientTexture1D.new()
	light.gradient = ramp
	var silver := Rails._metal("ffffff", 0.32, 0.14)
	silver.albedo_texture = light
	silver.emission_enabled = true
	silver.emission_texture = light
	silver.emission = Color.WHITE
	silver.emission_energy_multiplier = 0.12
	var face := Rails._surface(silver)
	var edge := Rails._surface(Rails._metal("b5d3d5", 0.46, 0.2))
	var back := Rails._surface(Rails._metal("747e80", 0.32, 0.42))
	var h := size.z * 0.5
	var rear := _outline(size, CORNER - BORDER, 0, -h)
	var bevel := _outline(size, CORNER - BORDER, 0, h - 0.003)
	var pane := _outline(size, CORNER - BORDER, 0.007, h)
	_cap(back, rear, false)
	_strip(edge, rear, bevel)
	_strip(edge, bevel, pane)
	for i in pane.size():
		for p: Vector3 in [Vector3.BACK * h, pane[(i + 1) % pane.size()], pane[i]]:
			face.set_uv(Vector2(0.5 + p.x * 1.05 - p.y * 0.62, 0.5))
			face.add_vertex(p)
	return Bed._mesh([face, edge, back])

static func _outline(size: Vector3, radius: float, inset: float, z: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	var core := Vector2(size.x, size.y) * 0.5 - Vector2.ONE * radius
	for corner in 4:
		var start := corner * PI * 0.5
		var center := Vector2.from_angle(start + PI * 0.25).sign() * core
		for i in Table.ARC_STEPS + 1:
			var angle := start + PI * 0.5 * float(i) / Table.ARC_STEPS
			var p := center + Vector2.from_angle(angle) * (radius - inset)
			ring.append(Vector3(p.x, p.y, z))
	return ring

static func _cap(tool: SurfaceTool, ring: PackedVector3Array, front: bool) -> void:
	var center := Vector3.BACK * ring[0].z
	for i in ring.size():
		var j := (i + 1) % ring.size()
		Table._triangle(tool, center, ring[j] if front else ring[i], ring[i] if front else ring[j])

static func _strip(tool: SurfaceTool, a: PackedVector3Array, b: PackedVector3Array) -> void:
	for i in a.size():
		var j := (i + 1) % a.size()
		Table._triangle(tool, a[i], b[i], b[j])
		Table._triangle(tool, a[i], b[j], a[j])

# The screw seats occupy the lower half of each wall plate. The upper
# half carries a turned brass socket, a short stem and a collared end cap.
static func _towel_rail(root: Node3D, sections: Array[AABB]) -> void:
	var bar := sections[0]
	var tube := Geo.drum(root, BathLinen.RADIUS, bar.size.x, bar.get_center(), Geo.STEEL, Vector3(0, 0, 90), 32)
	tube.material_override = Case._brass
	tube.name = "TowelBar"
	for i in [1, 3]:
		var plate: AABB = sections[i]
		var stem: AABB = sections[i + 1]
		var mount := Geo.rounded_box(root, plate.size, plate.get_center(), Geo.STEEL, 0.0025)
		mount.material_override = _steel
		var anchor := Vector3(plate.get_center().x, stem.get_center().y, plate.end.z)
		var out := Vector3(90, 0, 0)
		var across := Vector3(0, 0, 90)
		var end := Vector3(anchor.x, anchor.y, bar.get_center().z)
		for fitting: Array in [
				[0.020, 0.006, anchor + Vector3.BACK * 0.003, out],
				[0.015, 0.006, anchor + Vector3.BACK * 0.009, out],
				[0.010, 0.060, anchor + Vector3.BACK * 0.041, out],
				[0.015, 0.032, end, across],
				[0.013, 0.006, end - Vector3.RIGHT * signf(end.x) * 0.021, across]]:
			var piece := Geo.drum(root, fitting[0], fitting[1], fitting[2], Geo.STEEL, fitting[3], 24)
			piece.material_override = Case._brass
		var cap := end + Vector3.RIGHT * signf(end.x) * 0.017
		Geo.drum(root, 0.011, 0.002, cap, Geo.STEEL, across, 24).material_override = _steel

static func _shade(root: Node3D, size: Vector3) -> void:
	var cloth := Geo.drum(root, size.x * 0.5, size.y, Vector3.ZERO, LINEN, Vector3.ZERO, 16, 0.66)
	if not _glow:
		_glow = StandardMaterial3D.new()
		_glow.albedo_color = Color(LINEN)
		_glow.emission_enabled = true
		_glow.emission = Color(WARM)
		_glow.emission_energy_multiplier = 0.55
		_glow.roughness = 0.95
	cloth.material_override = _glow
	# It only glows while it sits on its lamp.
	cloth.tree_exiting.connect(func() -> void: cloth.material_override = Geo.material(LINEN), CONNECT_ONE_SHOT)
	for side: int in [-1, 1]:
		var radius := size.x * 0.5 if side < 0 else size.x * 0.33
		Geo.drum(root, radius + 0.004, 0.018, Vector3(0, side * (size.y * 0.5 - 0.009), 0), Cabin.CLAY, Vector3.ZERO, 16)

static func _stand(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	Geo.drum(root, half.x, 0.05, Vector3(0, -half.y + 0.025, 0), "6e4529", Vector3.ZERO, 16)
	Geo.drum(root, 0.022, size.y - 0.06, Vector3(0, 0.0, 0), "9e6843", Vector3.ZERO, 10)
	Geo.drum(root, 0.045, 0.06, Vector3(0, -half.y + 0.08, 0), "6e4529", Vector3.ZERO, 10, 0.5)
	# The light goes out once the stand is carried off.
	var bulb := Geo.group(root, Vector3(0, half.y - 0.07, 0), "Bulb")
	Geo.drum(bulb, 0.04, 0.08, Vector3.ZERO, "ffe2b0", Vector3.ZERO, 10).material_override = Geo.material("ffe2b0", true)
	Geo.lamp(bulb, Vector3.ZERO, WARM, 1.1, 3.2)
	var light: OmniLight3D = bulb.get_child(-1)
	light.distance_fade_enabled = true
	light.distance_fade_begin = 20.0
	bulb.tree_exiting.connect(bulb.hide, CONNECT_ONE_SHOT)

# A clay pot of dry earth and what is left of the plant: bare stems and a few brown leaves.
static func _plant(root: Node3D, size: Vector3) -> void:
	var floor_y := -size.y * 0.5
	Geo.drum(root, 0.12, 0.3, Vector3(0, floor_y + 0.15, 0), "a65f43", Vector3.ZERO, 14, 1.4)
	Geo.drum(root, 0.18, 0.045, Vector3(0, floor_y + 0.32, 0), "b46b4c", Vector3.ZERO, 14)
	Geo.drum(root, 0.15, 0.012, Vector3(0, floor_y + 0.345, 0), "54432f", Vector3.ZERO, 14)
	var soil := Vector3(0, floor_y + 0.34, 0)
	# [lean from upright, heading, length], in degrees and metres.
	for stem: Array in [[6, 20, 0.54], [24, 150, 0.4], [31, 265, 0.36], [19, 330, 0.44]]:
		var up := Basis(Vector3.UP, deg_to_rad(stem[1])) * Basis(Vector3.BACK, deg_to_rad(stem[0]))
		var tip: Vector3 = soil + up.y * stem[2]
		Geo.box(root, Vector3(0.014, stem[2], 0.014), soil + up.y * stem[2] * 0.5, "7c6440").basis = up
		# The top has folded over and hangs down.
		var bent := up * Basis(Vector3.BACK, deg_to_rad(105.0))
		Geo.box(root, Vector3(0.01, 0.1, 0.01), tip + bent.y * 0.05, "7c6440").basis = bent
		_leaf(root, tip + bent.y * 0.1, bent * Basis(Vector3.UP, 0.7))
		_leaf(root, soil + up.y * stem[2] * 0.6, up * Basis(Vector3.UP, stem[1] * 0.1) * Basis(Vector3.BACK, -2.3))
	# Two leaves that have already dropped.
	for side: int in [-1, 1]:
		_leaf(root, Vector3(side * 0.07, floor_y + 0.353, side * 0.05), Basis(Vector3.UP, side * 0.6) * Basis(Vector3.RIGHT, PI / 2))

# Shrivelled: two narrow blades folded along the middle, pointing along the basis' Y.
static func _leaf(root: Node3D, at: Vector3, turn: Basis) -> void:
	for side: int in [-1, 1]:
		var blade := turn * Basis(Vector3.UP, side * 0.6)
		Geo.box(root, Vector3(0.03, 0.075, 0.003), at + blade.x * side * 0.012, "a9772f").basis = blade
		Geo.box(root, Vector3(0.018, 0.035, 0.003), at + blade.x * side * 0.008 + blade.y * 0.05, "8a5f2b").basis = blade

static func _at(center: Vector3, size: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)

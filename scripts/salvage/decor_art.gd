extends RefCounted

# Rugs, curtains, pictures, floor lamps, the bathroom wall and a dead plant, in the colours of the workshop bunk.
# Local +Z is the front.
const Cabin := preload("res://scripts/factory/cabin.gd")
const Furniture := preload("res://scripts/salvage/home_furniture_art.gd")
const LINEN := "d8c39a"
const WARM := "ffb36b"
# Sky, sun and ridge of each print.
const PRINTS := [["557e95", "e79956", "9a513c"], ["bb6853", "ffdc8a", "505377"], ["8fb0a6", "efe0b0", "4f6b4a"]]
static var _glow: StandardMaterial3D

static func build(root: Node3D, spec: Dictionary) -> void:
	var key: String = spec.key
	var size: Vector3 = spec.size
	if key.ends_with("shade"):
		_shade(root, size)
	elif key.ends_with("stand"):
		_stand(root, size)
	elif spec.title == "Rug":
		_rug(root, size)
	elif spec.title == "Curtains":
		_curtains(root, size)
	elif spec.title == "Mirror glass":
		_mirror_glass(root, size)
	elif spec.title == "Mirror backing":
		for section: AABB in part_sections(spec):
			Geo.box(root, section.size, section.get_center(), Geo.STEEL)
	elif spec.title == "Towel":
		_towel(root, size)
	elif spec.title == "Towel rail":
		_towel_rail(root)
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
		# A flat sheet, with a ledge under the glass and two clips over it.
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

static func _mirror_glass(root: Node3D, size: Vector3) -> void:
	Geo.box(root, size, Vector3.ZERO, "a9c4cc")
	# Two slanted streaks of light make it read as a mirror.
	for streak: Array in [[-0.07, 0.07], [0.04, 0.025]]:
		Geo.box(root, Vector3(streak[1], size.y * 0.62, 0.001), Vector3(streak[0], 0.03, size.z * 0.5 + 0.0005),
				"dcebee", false, Vector3(0, 0, -32))

# Folded over the tube: a short flap behind it and a longer one in front.
static func _towel(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	Furniture._cloth(root, Vector3(size.x, 0.022, size.z), Vector3(0, half.y - 0.011, 0), Cabin.TEAL, 0.01)
	Furniture._cloth(root, Vector3(size.x, size.y * 0.6, 0.014), Vector3(0, half.y * 0.4, -half.z + 0.007),
			Cabin.TEAL, 0.006)
	Furniture._cloth(root, Vector3(size.x, size.y - 0.01, 0.016), Vector3(0, -0.005, half.z - 0.008),
			Cabin.TEAL, 0.006)
	for band: float in [0.07, 0.11]:
		Geo.box(root, Vector3(size.x + 0.002, 0.018, 0.002), Vector3(0, -half.y + band, half.z), LINEN)

static func _towel_rail(root: Node3D) -> void:
	Geo.drum(root, 0.01, 0.55, Vector3(0, 0.02, 0.035), "bfc7cb", Vector3(0, 0, 90), 12)
	for side: int in [-1, 1]:
		var x := side * 0.275
		Geo.box(root, Vector3(0.05, 0.1, 0.006), Vector3(x, 0, -0.047), Geo.STEEL)
		Geo.drum(root, 0.01, 0.079, Vector3(x, 0.02, -0.0045), Geo.STEEL, Vector3(90, 0, 0), 10)
		Geo.drum(root, 0.016, 0.02, Vector3(x, 0.02, 0.035), "bfc7cb", Vector3(0, 0, 90), 12)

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

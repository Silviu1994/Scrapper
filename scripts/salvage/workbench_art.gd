extends RefCounted

# The mine workshop's bench: a plank top on a dark steel frame, a pegboard of hooks behind,
# a drawer unit hung at one end, a loose shelf below and an orange vise bolted through the top.
# Every part is drawn along the bench's own axes about its middle, +Z towards the worker.
const Sol := preload("res://scripts/salvage/sol_component.gd")
const Bed := preload("res://scripts/salvage/bed_frame_art.gd")
const POST := 0.05
static var _planks: Array[Material] = [
	Bed._wood("8f5f37", "44291a"), Bed._wood("7d5030", "3a2216"), Bed._wood("9a693d", "4c2e1b")]
static var _oil: StandardMaterial3D = _soaked()

# The frame's bars, about its middle along the bench's own axes.
static func _bars(height: float) -> Array[AABB]:
	var sections: Array[AABB] = []
	var floor_y := -height * 0.5
	for side: int in [-1, 1]:
		var x := side * 0.96
		for z: float in [-0.2975, 0.2975]:
			sections.append(_box(Vector3(x, 0, z), Vector3(POST, height, POST)))
		# End rails: under the top and at the drawers. The low ones carry the shelf.
		for level: Array in [[0.8425, 0.025], [0.70, 0.04]]:
			sections.append(_box(Vector3(side * 0.97, floor_y + level[0], 0), Vector3(0.03, level[1], 0.545)))
		sections.append(_box(Vector3(side * 0.925, floor_y + 0.155, 0), Vector3(0.05, 0.04, 0.545)))
		# Corner plates under the top. Its screws go up through them into the wood.
		for z: float in [-0.2, 0.2]:
			sections.append(_box(Vector3(side * 0.895, floor_y + 0.845, z), Vector3(0.15, 0.02, 0.08)))
	sections.append(_box(Vector3(0, floor_y + 0.83, -0.2975), Vector3(1.87, 0.05, 0.03)))
	# The shelf rests along the front and back rails as well.
	for z: float in [-0.27, 0.275]:
		sections.append(_box(Vector3(0, floor_y + 0.155, z), Vector3(1.87, 0.04, 0.04)))
	# The front apron, last in the list, is thin, so the drawers hang clear behind it.
	sections.append(_box(Vector3(0, floor_y + 0.83, 0.3075), Vector3(1.87, 0.05, 0.028)))
	return sections

static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	match spec.key:
		"legs":
			# Stood up from the recipe's turn, which points its screws down.
			var turned: Array[AABB] = []
			for bar in _bars(size.z):
				var at := bar.get_center()
				turned.append(_box(Vector3(at.x, at.z, -at.y), Vector3(bar.size.x, bar.size.z, bar.size.y)))
			return turned
		"vise":
			# Local +Z is up. The foot stays clear round its four bolts.
			return [_box(Vector3(0, 0, -0.089), Vector3(0.23, 0.2, 0.022)),
				_box(Vector3(0, 0, 0.002), Vector3(0.12, 0.2, 0.16))]
		"drawer_unit":
			return [_box(Vector3(0, 0, -0.03), Vector3(size.x, size.y, 0.5))]
		"hook_panel":
			return [_box(Vector3(-0.955, 0, 0), Vector3(POST, size.y, size.z)),
				_box(Vector3(0.955, 0, 0), Vector3(POST, size.y, size.z)),
				_box(Vector3(0, 0.3, 0.006), Vector3(1.87, 0.58, 0.018))]
	return [_box(Vector3.ZERO, size)]

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"vise":
			_vise(_upright(root, Vector3(-90, 0, 0)))
		"hook_panel":
			_hook_panel(_upright(root, Vector3(0, 180, 0)))
		"drawer_unit":
			_drawers(_upright(root, Vector3(0, 90, 0)))
		"shelf":
			_shelf(root, spec.size)
		"top":
			_top(_upright(root, Vector3(-90, 90, 0)))
		"legs":
			_frame(_upright(root, Vector3(90, 0, 0)), spec)

# The side of a part the player is shown when they take it, in the part's own axes. A loose
# load is otherwise held as it will lie in the world, which can leave the drawers facing away.
static func front(spec: Dictionary) -> Vector3:
	return Vector3.LEFT if spec.key == "drawer_unit" else Vector3.ZERO

# Undo the recipe's turn, so the art reads along the bench's axes.
static func _upright(root: Node3D, turned: Vector3) -> Node3D:
	var group := Geo.group(root, Vector3.ZERO, "Upright")
	group.basis = Basis.from_euler(turned * (PI / 180.0)).inverse()
	return group

static func _soaked() -> StandardMaterial3D:
	var finish := StandardMaterial3D.new()
	finish.albedo_color = Color(0.11, 0.07, 0.04, 0.34)
	finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	finish.roughness = 0.45
	return finish

static func _box(at: Vector3, size: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)

static func _vise(root: Node3D) -> void:
	Sol.plate(root, Vector3(0.23, 0.022, 0.2), Vector3(0, -0.089, 0), Sol.ORANGE, 0.008)
	Sol.cylinder(root, 0.058, 0.026, Vector3(0, -0.065, -0.02), Sol.IRON, Vector3.ZERO, 20)
	Sol.plate(root, Vector3(0.096, 0.08, 0.085), Vector3(0, -0.014, -0.045), Sol.ORANGE, 0.014)
	# A small anvil pad behind the fixed jaw.
	Sol.plate(root, Vector3(0.07, 0.022, 0.05), Vector3(0, 0.03, -0.102), Sol.STEEL, 0.004)
	Sol.plate(root, Vector3(0.052, 0.042, 0.15), Vector3(0, -0.022, 0.048), Sol.STEEL, 0.006)
	Sol.plate(root, Vector3(0.09, 0.076, 0.038), Vector3(0, -0.012, 0.092), Sol.ORANGE, 0.012)
	for z: float in [-0.022, 0.07]:
		Sol.plate(root, Vector3(0.155, 0.048, 0.034), Vector3(0, 0.046, z), Sol.ORANGE, 0.01)
		var face := z + 0.019 if z < 0.0 else z - 0.019
		Geo.box(root, Vector3(0.15, 0.028, 0.006), Vector3(0, 0.056, face), Geo.EDGE)
	var front := Vector3(0, -0.022, 0.122)
	Geo.drum(root, 0.022, 0.024, front, Geo.STEEL, Vector3(90, 0, 0), 16)
	var bar := front + Vector3(0.02, 0, 0.014)
	Geo.drum(root, 0.007, 0.2, bar, Geo.EDGE, Vector3(0, 0, 90), 10)
	for side: int in [-1, 1]:
		Geo.drum(root, 0.012, 0.014, bar + Vector3.RIGHT * side * 0.103, Geo.DARK, Vector3(0, 0, 90), 10)
	for x: float in [-0.09, 0.09]:
		for z: float in [-0.075, 0.075]:
			Geo.drum(root, 0.026, 0.004, Vector3(x, -0.076, z), Geo.DARK, Vector3.ZERO, 16)

static func _hook_panel(root: Node3D) -> void:
	for side: int in [-1, 1]:
		Sol.plate(root, Vector3(POST, 1.22, 0.03), Vector3(side * 0.955, 0, 0), Sol.IRON, 0.006)
	Sol.plate(root, Vector3(1.87, 0.57, 0.018), Vector3(0, 0.295, -0.006), Sol.CREAM, 0.004)
	Sol.plate(root, Vector3(1.96, 0.045, 0.028), Vector3(0, 0.585, 0), Sol.ORANGE, 0.008)
	Sol.plate(root, Vector3(1.87, 0.03, 0.026), Vector3(0, 0.02, -0.002), Sol.IRON, 0.005)
	for column in 17:
		for row in 5:
			Geo.drum(root, 0.008, 0.002, Vector3(-0.84 + column * 0.105, 0.1 + row * 0.095, 0.004),
					Geo.DARK, Vector3(90, 0, 0), 8)
	# Bare hooks, in the pairs and rows the tools left them in.
	for at: Vector2 in [Vector2(-0.735, 0.48), Vector2(-0.525, 0.48), Vector2(-0.315, 0.385), Vector2(-0.21, 0.385),
			Vector2(0.105, 0.48), Vector2(0.42, 0.48), Vector2(0.42, 0.195), Vector2(0.63, 0.385),
			Vector2(0.735, 0.385), Vector2(-0.63, 0.195), Vector2(-0.42, 0.195), Vector2(0.0, 0.29)]:
		var hole := Vector3(at.x, at.y, 0.003)
		Geo.box(root, Vector3(0.012, 0.012, 0.05), hole + Vector3.BACK * 0.025, Geo.EDGE)
		Geo.box(root, Vector3(0.012, 0.034, 0.012), hole + Vector3(0, 0.014, 0.05), Geo.EDGE)
	Sol.tag(root, Vector3(0.78, 0.525, 0.006), 0.11, "B2")

# Two shallow drawers in a steel case, with a lug at each bolt into the end rail.
static func _drawers(root: Node3D) -> void:
	var middle := -0.03
	Sol.plate(root, Vector3(0.5, 0.27, 0.54), Vector3(middle, 0, -0.01), Sol.IRON, 0.008)
	for level: float in [-0.065, 0.065]:
		Sol.plate(root, Vector3(0.47, 0.118, 0.022), Vector3(middle, level, 0.269), Sol.CREAM, 0.006)
		Geo.box(root, Vector3(0.2, 0.018, 0.018), Vector3(middle, level + 0.02, 0.292), Geo.DARK)
		for side: int in [-1, 1]:
			Geo.box(root, Vector3(0.016, 0.018, 0.016), Vector3(middle + side * 0.092, level + 0.02, 0.284), Geo.DARK)
		Sol.plate(root, Vector3(0.07, 0.028, 0.004), Vector3(middle - 0.15, level - 0.026, 0.281), Sol.ORANGE, 0.001)
	for z: float in [-0.14, 0.14]:
		Sol.plate(root, Vector3(0.03, 0.06, 0.06), Vector3(0.235, 0.015, z), Sol.STEEL, 0.004)

static func _shelf(root: Node3D, size: Vector3) -> void:
	Sol.plate(root, Vector3(size.x, 0.016, size.z), Vector3(0, -0.007, 0), Sol.IRON, 0.004)
	for side: int in [-1, 1]:
		Sol.plate(root, Vector3(size.x, 0.03, 0.018), Vector3(0, 0, side * (size.z * 0.5 - 0.009)), Sol.STEEL, 0.004)
	for i in 5:
		Geo.box(root, Vector3(0.022, 0.004, size.z - 0.08), Vector3(-0.64 + i * 0.32, 0.002, 0), Geo.STEEL)

static func _top(root: Node3D) -> void:
	var size := Vector3(1.99, 0.045, 0.66)
	var width := size.z / 5.0
	for i in 5:
		var plank := Geo.rounded_box(root, Vector3(size.x, size.y, width - 0.003),
				Vector3(0, 0, -size.z * 0.5 + (i + 0.5) * width), "8f5f37", 0.006)
		plank.material_override = _planks[i % _planks.size()]
		plank.name = "Plank" + str(i)
	var surface := size.y * 0.5
	# The screw holes underneath, under the frame's corner plates until it comes off.
	for x: float in [-0.86, 0.86]:
		for z: float in [0.1825, -0.2175]:
			Geo.drum(root, 0.012, 0.001, Vector3(x, -surface, z), Geo.DARK, Vector3.ZERO, 12)
	# Oil soaked into the planks, saw cuts and scratches from years of work.
	# Each stain: where along the bench, how far out, its two half widths and its turn.
	for stain: Array in [[-0.3, 0.08, 0.1, 0.055, 0.4], [-0.22, 0.13, 0.06, 0.04, -0.7], [-0.36, 0.04, 0.035, 0.03, 0.0],
			[0.5, -0.1, 0.075, 0.05, 0.9], [0.56, -0.07, 0.03, 0.022, 0.0], [0.14, 0.2, 0.04, 0.025, -0.3]]:
		var blot := Geo.drum(root, 1.0, 0.001, Vector3(stain[0], surface, stain[1]), Geo.DARK, Vector3.ZERO, 11)
		blot.basis = Basis(Vector3.UP, stain[4]) * Basis.from_scale(Vector3(stain[2], 1.0, stain[3]))
		blot.material_override = _oil
		blot.name = "Stain" + str(root.get_child_count())
	for cut: Array in [[-0.02, -0.05, 0.22, 0.3], [0.33, 0.12, 0.17, -0.5], [0.72, 0.16, 0.12, 0.15],
			[-0.82, -0.17, 0.2, -0.2]]:
		Geo.box(root, Vector3(cut[2], 0.001, 0.004), Vector3(cut[0], surface + 0.0003, cut[1]), "3d281a",
				false, Vector3(0, cut[3], 0))
	# The vise's bolt holes, hidden under its foot until it comes off.
	for x: float in [-0.71, -0.53]:
		for z: float in [0.085, 0.235]:
			Geo.drum(root, 0.012, 0.001, Vector3(x, surface, z), Geo.DARK, Vector3.ZERO, 12)

static func _frame(root: Node3D, spec: Dictionary) -> void:
	var floor_y: float = -spec.size.z * 0.5
	var sections := _bars(spec.size.z)
	for i in sections.size():
		var bar := sections[i]
		# The front apron, last in the list, wears the workshop's orange.
		var color: String = Sol.ORANGE if i == sections.size() - 1 else Sol.STEEL if bar.size.y > 0.5 else Sol.IRON
		Sol.plate(root, bar.size, bar.get_center(), color, 0.006)
	for x: float in [-0.96, 0.96]:
		for z: float in [-0.2975, 0.2975]:
			Geo.box(root, Vector3(0.05, 0.016, 0.05), Vector3(x, floor_y + 0.008, z), Geo.RUBBER)
	# Holes left by the hook panel and the drawer unit, under their bolts.
	for x: float in [-0.955, 0.955]:
		for level: float in [0.46, 0.76]:
			Geo.drum(root, 0.012, 0.001, Vector3(x, floor_y + level, -0.3228), Geo.DARK, Vector3(90, 0, 0), 12)
	for z: float in [-0.13, 0.15]:
		Geo.drum(root, 0.012, 0.001, Vector3(0.9854, floor_y + 0.7, z - 0.0025), Geo.DARK, Vector3(0, 0, 90), 12)
	# Washers round the top's screws, on the under face of the plates.
	for x: float in [-0.86, 0.86]:
		for z: float in [-0.2, 0.2]:
			Geo.drum(root, 0.018, 0.001, Vector3(x, floor_y + 0.8345, z), Geo.DARK, Vector3.ZERO, 16)

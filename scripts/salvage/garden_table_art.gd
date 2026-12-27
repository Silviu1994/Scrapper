extends RefCounted

# A slat top on two cross battens, over a thin dark frame welded in one piece.
const Home := preload("res://scripts/salvage/home_furniture_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const Case := preload("res://scripts/salvage/wardrobe_art.gd")
const Rails := preload("res://scripts/salvage/seating_frame_art.gd")
const Bed := preload("res://scripts/salvage/bed_frame_art.gd")
const TUBE := 0.045
const RAIL := 0.05
const RAIL_DEPTH := 0.03
# Welded to the front and back rails, under the battens.
const TAB := Vector3(0.09, 0.008, 0.12)
const SLATS := 7
const GAP := 0.012
const BOARD := 0.025
const BATTEN := 0.07

static var _timber: Array[ShaderMaterial] = [
	Bed._wood("ac683c", "522916"), Bed._wood("a15c34", "492312"),
	Bed._wood("b46f40", "642d15"), Bed._wood("a96539", "512413")]
static var _cuts: Dictionary[Vector4, ArrayMesh] = {}

static func build(root: Node3D, spec: Dictionary) -> void:
	if spec.key == "legs":
		_legs(root, spec)
	else:
		_top(root, spec)

# Four legs, the rails between them, then a tab under each screw. Drawn standing up.
static func leg_sections(spec: Dictionary) -> Array[AABB]:
	var sections: Array[AABB] = []
	var size := Vector3(spec.size.x, spec.size.z, spec.size.y)
	var foot := (size - Vector3.ONE * TUBE) * 0.5
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			sections.append(Home._centered(Vector3(x * foot.x, 0, z * foot.z), Vector3(TUBE, size.y, TUBE)))
	var y := (size.y - RAIL) * 0.5
	for side: int in [-1, 1]:
		sections.append(Home._centered(Vector3(0, y, side * foot.z), Vector3(size.x - TUBE * 2, RAIL, RAIL_DEPTH)))
		sections.append(Home._centered(Vector3(side * foot.x, y, 0), Vector3(RAIL_DEPTH, RAIL, size.z - TUBE * 2)))
	for point: Vector2 in spec.points:
		sections.append(Home._centered(Vector3(point.x, (size.y - TAB.y) * 0.5, point.y), TAB))
	return sections

# Only the steel is solid, so the space between the legs stays open.
static func collision(spec: Dictionary) -> Array[AABB]:
	var sections: Array[AABB] = []
	for section in leg_sections(spec):
		sections.append(Transform3D(Home.STANDING, Vector3.ZERO) * section)
	return sections

# Shared with the porch bench. Each plank samples a different strip of
# timber. Preserve Geo's rounded normals while mapping grain in metres.
static func plank(root: Node3D, size: Vector3, at: Vector3, label: String, cut: int) -> void:
	var board := Case._board(root, size, at, _timber[cut % _timber.size()], size.z * 0.29)
	board.name = label
	var key := Vector4(size.x, size.y, size.z, cut)
	if not _cuts.has(key):
		var arrays := board.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv := PackedVector2Array()
		for p in points:
			uv.append(Vector2(p.x + cut * 0.47, (p.y + p.z) * 2.4 + cut * 0.19))
		arrays[Mesh.ARRAY_TEX_UV] = uv
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_cuts[key] = mesh
	board.mesh = _cuts[key]

# A rolled brass shoe, then a taper to the full steel section at the
# apron. The bench's rear posts have a second cap above the backrest.
static func post(steel: SurfaceTool, brass: SurfaceTool, section: AABB, capped := false) -> void:
	var foot := section.get_center() - Vector3.UP * section.size.y * 0.5
	var radius := section.size.x * 0.5
	var rise := section.size.y - (0.012 if capped else 0.0)
	Rails._sweep(steel, foot, Vector3.UP, [
		Vector4(0, 0.011, 0.011, 0), Vector4(0.004, 0.014, 0.014, 0),
		Vector4(0.05, 0.014, 0.014, 0), Vector4(0.34, radius, radius, 0),
		Vector4(rise, radius, radius, 0)])
	Rails._sweep(brass, foot, Vector3.UP, [
		Vector4(0.009, 0.015, 0.015, 0), Vector4(0.012, 0.017, 0.017, 0),
		Vector4(0.047, 0.017, 0.017, 0), Vector4(0.049, 0.016, 0.016, 0)])
	if capped:
		Rails._bar(brass, foot + Vector3.UP * (rise + 0.006), Vector3.UP, 0.012, TUBE, TUBE)

# One material per mesh keeps the recycler's feed effect on the entire frame.
static func fitting(root: Node3D, surface: SurfaceTool, finish: Material, label: String) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = Bed._mesh([surface])
	node.material_override = finish
	root.add_child(node)

static func _legs(root: Node3D, spec: Dictionary) -> void:
	var stand := Geo.group(root, Vector3.ZERO, "Stand")
	stand.basis = Home.STANDING
	var sections := leg_sections(spec)
	var steel := Rails._surface(Case._steel)
	var brass := Rails._surface(Case._brass)
	for i in 4:
		post(steel, brass, sections[i])
	for i in range(4, 8):
		var rail := sections[i]
		var center := rail.get_center()
		var axis := Vector3.RIGHT if i % 2 == 0 else Vector3.BACK
		Case._board(stand, rail.size + axis * 0.006, center, Case._steel, 0.005)
		var outward := center * Vector3(1, 0, 1)
		var trim := center + outward.normalized() * (RAIL_DEPTH * 0.5) + Vector3.UP * 0.016

		Rails._bar(brass, trim, axis, maxf(rail.size.x, rail.size.z) - 0.01, 0.005, 0.003)
	fitting(stand, steel, Case._steel, "TaperedPosts")
	fitting(stand, brass, Case._brass, "BrassTrim")
	for i in range(8, sections.size()):
		# Extend just the welded end to meet the rail, keeping each
		# screw centred on its original tab and the batten above it.
		var tab := sections[i]
		var weld := Vector3.BACK * signf(tab.get_center().z) * 0.003
		Sol.plate(stand, tab.size + weld.abs() * 2, tab.get_center() + weld, Sol.STEEL, 0.002)
	var front := sections[6]
	Sol.tag(stand, Vector3(0, front.get_center().y - 0.005, front.end.z + 0.001), 0.081, "G1")

# Local Z is up. The slats run left to right, the battens front to back.
static func _top(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var width := (size.y - GAP * (SLATS - 1)) / SLATS
	for i in SLATS:
		var y := (i - (SLATS - 1) * 0.5) * (width + GAP)
		var at := Vector3(0, y, (size.z - BOARD) * 0.5)
		plank(root, Vector3(size.x, width, BOARD), at, "TopSlat%d" % (i + 1), i)
	for i in 2:
		var at := Vector3((i * 2 - 1) * size.x * 0.3, 0, (BOARD - size.z) * 0.5)
		var batten := Case._board(root, Vector3(size.y - 0.08, BATTEN, size.z - BOARD), at, Case._panel, 0.005)
		batten.rotation.z = PI * 0.5
		batten.name = "Batten%d" % (i + 1)
	for hole: Vector3 in spec.get("holes", []):
		Geo.drum(root, 0.009, 0.002, Vector3(hole.x, hole.y, -size.z * 0.5), Sol.INK, Vector3(90, 0, 0), 16)

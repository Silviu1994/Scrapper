extends RefCounted

# Use the lounge seating's tapered posts and brass shoes, with the original
# table's rails, mounting plates, collision and screw positions.
const Home := preload("res://scripts/salvage/home_furniture_art.gd")
const Rails := preload("res://scripts/salvage/seating_frame_art.gd")
const Bed := preload("res://scripts/salvage/bed_frame_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const RADIUS := 0.065
const ARC_STEPS := 8
static var _tops: Dictionary[Vector3, ArrayMesh] = {}
static var _frames: Dictionary[Vector3, ArrayMesh] = {}

static func collision(spec: Dictionary) -> Array[AABB]:
	return Home.collision(spec)

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	if spec.key == "legs":
		_legs(root, spec)
		return
	if not _tops.has(size):
		_tops[size] = _slab(size)
	var top := MeshInstance3D.new()
	top.name = "InlaidWalnut"
	top.mesh = _tops[size]
	root.add_child(top)
	for hole: Vector3 in spec.get("holes", []):
		var at := Vector3(hole.x, hole.y, -size.z * 0.5)
		var bore := Geo.drum(root, 0.009, 0.002, at, Sol.INK, Vector3(90, 0, 0), 16)
		bore.name = "TopBore" + str(root.get_child_count())

static func _legs(root: Node3D, spec: Dictionary) -> void:
	var stand := Geo.group(root, Vector3.ZERO, "Stand")
	stand.basis = Home.STANDING
	var sections := Home.leg_sections(spec)
	var size: Vector3 = spec.size
	if not _frames.has(size):
		var steel := Rails._surface(Geo.rust_material("403c39", true))
		var brass := Rails._surface(Rails._metal("d7a364", 0.68, 0.33))
		for i in 4:
			Bed._leg(steel, brass, sections[i], false)
		for i in range(4, 8):
			Rails._rail(steel, sections[i])
		_frames[size] = Bed._mesh([steel, brass])
	var frame := MeshInstance3D.new()
	frame.mesh = _frames[size]
	frame.name = "CoffeeFrame"
	stand.add_child(frame)
	for i in range(8, sections.size()):
		var plate := Geo.rounded_box(stand, sections[i].size, sections[i].get_center(), Geo.rust(Sol.STEEL, true), 0.002)
		plate.name = "MountPlate" + str(i - 8)
	var front := sections[6]
	Sol.tag(stand, Vector3(front.end.x - 0.085, front.get_center().y, front.end.z + 0.001), 0.085, "T1")

# Local Z is up. Sweep the routed edge around four broad corners. Each
# station gives the inset from the perimeter and height from the centre.
# The brass stringing is flush with the timber, never laid on top of it.
static func _slab(size: Vector3) -> ArrayMesh:
	var walnut := Rails._surface(Bed._wood("ac683c", "512712"))
	var edge := Rails._surface(Bed._wood("894923", "422114"))
	var brass := Rails._surface(Rails._metal("d7a364", 0.68, 0.33))
	var h := size.z * 0.5
	var profile: Array[Vector2] = [
		Vector2(0.005, -h), Vector2(0, -h + 0.009), Vector2(0, h - 0.012),
		Vector2(0.001, h - 0.007), Vector2(0.004, h - 0.003),
		Vector2(0.008, h - 0.001), Vector2(0.012, h),
		Vector2(0.022, h), Vector2(0.025, h)]
	var inset := Vector2(size.x, size.y) * 0.5 - Vector2.ONE * RADIUS
	var rings: Array[PackedVector3Array] = []
	for station in profile:
		var ring := PackedVector3Array()
		for corner in 4:
			var start := corner * PI * 0.5
			var center := Vector2.from_angle(start + PI * 0.25).sign() * inset
			for i in ARC_STEPS + 1:
				var angle := start + PI * 0.5 * float(i) / ARC_STEPS
				var p := center + Vector2.from_angle(angle) * (RADIUS - station.x)
				ring.append(Vector3(p.x, p.y, station.y))
		rings.append(ring)
	for i in rings[0].size():
		var j := (i + 1) % rings[0].size()
		_triangle(walnut, Vector3.FORWARD * h, rings[0][i], rings[0][j])
		for k in rings.size() - 1:
			var surface := brass if k == rings.size() - 2 else edge
			_triangle(surface, rings[k][i], rings[k + 1][i], rings[k + 1][j])
			_triangle(surface, rings[k][i], rings[k + 1][j], rings[k][j])
		_triangle(walnut, Vector3.BACK * h, rings[-1][j], rings[-1][i])
	return Bed._mesh([walnut, edge, brass])

static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for p: Vector3 in [a, b, c]:
		tool.set_uv(Vector2(p.x, (p.y + p.z) * 1.6))
		tool.add_vertex(p)

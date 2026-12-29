extends RefCounted

# The study set shares the bedroom's timber and metal finishes. The desk
# and chair keep the same contact sections as their original recipes.
const Home := preload("res://scripts/salvage/home_furniture_art.gd")
const Bed := preload("res://scripts/salvage/bed_frame_art.gd")
const Rails := preload("res://scripts/salvage/seating_frame_art.gd")
const Cloth := preload("res://scripts/salvage/upholstery_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
static var _steel := Geo.rust_material("403c39", true)
static var _brass := Rails._metal("d7a364", 0.68, 0.33)
static var _walnut := Bed._wood("ac683c", "522916")
static var _edge := Bed._wood("784027", "391d12")
static var _frames: Dictionary[Vector3, ArrayMesh] = {}
static var _pads: Dictionary[Vector3, ArrayMesh] = {}

static func collision(spec: Dictionary) -> Array[AABB]:
	return Home.collision(spec)

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"top":
			_desktop(root, spec)
		"legs":
			_desk_frame(root, spec)
		"chair_seat":
			_seat(root, spec.size)
		"chair_back":
			# Like the headboard, this panel is screwed on through the rear posts.
			Bed.headboard(root, spec)
		"chair_frame":
			_chair_frame(root, spec)

# A rolled edge over a recessed dark apron and a slim brass reveal.
# Local +Z is the unbroken support surface for objects placed on the desk.
static func _desktop(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var lower := -size.z * 0.5
	var top := Geo.rounded_box(root, Vector3(size.x, size.y, size.z - 0.015),
			Vector3.BACK * 0.0075, "ac683c", 0.015)
	top.name = "WalnutTop"
	top.material_override = _walnut
	var lip := Geo.rounded_box(root, Vector3(size.x - 0.018, size.y - 0.018, 0.004),
			Vector3.BACK * (lower + 0.013), "d7a364", 0.002)
	lip.material_override = _brass
	var apron := Geo.rounded_box(root, Vector3(size.x - 0.026, size.y - 0.026, 0.011),
			Vector3.BACK * (lower + 0.0055), "784027", 0.005)
	apron.material_override = _edge
	for hole: Vector3 in spec.get("holes", []):
		var at := Vector3(hole.x, hole.y, lower)
		var bore := Geo.drum(root, 0.009, 0.002, at, Sol.INK, Vector3(90, 0, 0), 16)
		bore.name = "TopBore" + str(root.get_child_count())

static func _desk_frame(root: Node3D, spec: Dictionary) -> void:
	var stand := Geo.group(root, Vector3.ZERO, "Stand")
	stand.basis = Home.STANDING
	var sections := Home.leg_sections(spec)
	_frame(stand, spec.size, sections, false)
	# The original four plates span the corner between two rails. The
	# screw heads stay exposed underneath each plate when turned over.
	for i in range(8, sections.size()):
		var plate := Geo.rounded_box(stand, sections[i].size, sections[i].get_center(), Geo.rust(Sol.STEEL, true), 0.002)
		plate.name = "MountPlate" + str(i - 8)
	var front := sections[6]
	Sol.tag(stand, Vector3(front.end.x - 0.09, front.get_center().y, front.end.z + 0.001), 0.094, "T1")

static func _chair_frame(root: Node3D, spec: Dictionary) -> void:
	var sections := Home.frame_sections(spec)
	_frame(root, spec.size, sections, true)
	for hole: Vector3 in spec.get("holes", []):
		var bore := Geo.drum(root, 0.009, 0.002, hole, Sol.INK, Vector3(90, 0, 0), 16)
		bore.name = "BackBore" + str(root.get_child_count())
	for tab: Dictionary in spec.get("lid_tabs", []):
		var bore := Geo.drum(root, 0.009, 0.002, tab.rim, Sol.INK, Vector3(0, 0, 90), 16)
		bore.name = "SeatBore" + str(root.get_child_count())
	var front := sections[7]
	Sol.tag(root, Vector3(0, front.get_center().y, front.end.z + 0.001), 0.082, "C1")

# Both frames use four turned posts and four welded rails. The chair's
# rear posts continue up to the backrest, with brass end caps.
static func _frame(root: Node3D, size: Vector3, sections: Array[AABB], chair: bool) -> void:
	if not _frames.has(size):
		var steel := Rails._surface(_steel)
		var brass := Rails._surface(_brass)
		for i in 4:
			var post := sections[i]
			var foot := post.get_center() - Vector3.UP * post.size.y * 0.5
			var radius := post.size.x * 0.5
			var neck := 0.33 if chair else 0.54
			var capped := chair and i % 2 == 0
			var length := post.size.y - (0.008 if capped else 0.0)
			Rails._sweep(steel, foot, Vector3.UP, [
				Vector4(0, radius * 0.52, radius * 0.52, 0),
				Vector4(0.03, radius * 0.59, radius * 0.59, 0),
				Vector4(neck, radius, radius, 0),
				Vector4(length, radius, radius, 0)])
			var ferrule := radius * 1.32
			Rails._bar(brass, foot + Vector3.UP * 0.02, Vector3.UP, 0.03, ferrule, ferrule)
			if capped:
				Rails._bar(brass, foot + Vector3.UP * (length + 0.003), Vector3.UP, 0.01, post.size.z, post.size.x)
		for i in range(4, 8):
			Rails._rail(steel, sections[i])
		_frames[size] = Bed._mesh([steel, brass])
	var frame := MeshInstance3D.new()
	frame.mesh = _frames[size]
	frame.name = "ChairFrame" if chair else "DeskFrame"
	root.add_child(frame)

# The seat already lies in local XY with Z up. Sew at full depth so
# the upholstery cord clears the underside, then compress to seat height.
static func _seat(root: Node3D, size: Vector3) -> void:
	var depth := 0.13
	if not _pads.has(size):
		var twill := ShaderMaterial.new()
		twill.shader = Cloth.TWILL
		twill.set_shader_parameter("wear", Geo.WEAR)
		twill.set_shader_parameter("cloth", Color("72784b"))
		twill.set_shader_parameter("piping", Color("c2ba85"))
		var mesh := Cloth.Cushion.new().sew(Vector3(size.x, size.y, depth), true)
		mesh.surface_set_material(0, twill)
		_pads[size] = mesh
	var pad := MeshInstance3D.new()
	pad.name = "PipedSeat"
	pad.mesh = _pads[size]
	pad.scale.z = (size.z - 0.009) / depth
	pad.position.z = 0.0045
	root.add_child(pad)
	# A rigid seat board bears on the two crossbars under the soft pad.
	var pan := Geo.rounded_box(root, Vector3(size.x - 0.008, size.y - 0.002, 0.017),
			Vector3.FORWARD * (size.z * 0.5 - 0.0085), "784027", 0.008)
	pan.material_override = _edge
	# Cleats inside the piping take the two screws through each side rail.
	for side: int in [-1, 1]:
		var center := Vector3(0, side * (size.y * 0.5 - 0.013), -0.009)
		var cleat := Geo.rounded_box(root, Vector3(size.x - 0.12, 0.026, 0.028), center, "784027", 0.004)
		cleat.material_override = _edge

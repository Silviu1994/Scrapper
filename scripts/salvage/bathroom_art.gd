extends RefCounted

const Home := preload("res://scripts/salvage/home_furniture_art.gd")
const Kitchen := preload("res://scripts/salvage/kitchen_unit_art.gd")
const Rails := preload("res://scripts/salvage/seating_frame_art.gd")
const Bed := preload("res://scripts/salvage/bed_frame_art.gd")
const Case := preload("res://scripts/salvage/wardrobe_art.gd")
const Sol := preload("res://scripts/salvage/sol_component.gd")
const UP_PIPE := Vector3(90, 0, 0)
const ACROSS := Vector3(0, 0, 90)
static var _castings: Dictionary[String, ArrayMesh] = {}
static var _seat := Rails._metal("eadbc1", 0.0, 0.32)
static var _water := Rails._metal("82a5aa", 0.0, 0.07)
static var _shade := Rails._metal("3c3934", 0.08, 0.5)
static var _glass: StandardMaterial3D

static func collision(spec: Dictionary) -> Array[AABB]:
	return Home.collision(spec)

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"tap":
			# The kitchen lever sits 8.5 mm higher. Shorten the hardware
			# above the mounting plate to stay within the 900 mm sink.
			var tap := Geo.group(root, Vector3.ZERO, "BrassMixer")
			Kitchen.build(tap, spec)
			var plate_z := Home.tap_sections()[0].end.z
			var factor: float = (spec.size.z * 0.5 - plate_z) / (0.0485 - plate_z)
			for piece: Node3D in tap.get_children():
				if piece.position.z > plate_z:
					piece.transform = piece.transform.scaled(Vector3(1, 1, factor))
					piece.position.z += plate_z * (1.0 - factor)
		"basin":
			_basin(root)
		"sink_stand":
			_stand(root, spec)
		"bowl":
			_toilet(root)
		"screen":
			_screen(root)
		"shower_pipe":
			_pipe(root)
		"tray":
			_tray(root)

# Each ceramic profile runs up the exterior, over the lip and down into
# the well. Stations give height, half-width, half-depth and offset towards
# the room. A power of two makes ellipses, larger values square the corners.
static func _cast(root: Node3D, label: String, profile: Array[Vector4], power: float,
		finish: Material, inner_start := -1, inner_power := 2.0) -> void:
	if not _castings.has(label):
		const SIDES := 64
		var clay := Rails._surface(finish)
		var prev := PackedVector3Array()
		for row in profile.size():
			var p := profile[row]
			var exponent := 2.0 / (inner_power if inner_start >= 0 and row >= inner_start else power)
			var ring := PackedVector3Array()
			for i in SIDES:
				var v := Vector2.from_angle(TAU * i / SIDES)
				# Snap the cardinal axes before taking fractional powers.
				if (i * 4) % SIDES == 0:
					v = v.round()
				ring.append(Vector3(signf(v.x) * pow(absf(v.x), exponent) * p.y, p.x,
						p.w + signf(v.y) * pow(absf(v.y), exponent) * p.z))
			for i in SIDES:
				var j := (i + 1) % SIDES
				if row > 0:
					for point: Vector3 in [prev[i], prev[j], ring[j], prev[i], ring[j], ring[i]]:
						clay.add_vertex(point)
				# The seat loops back on itself, with no central disk.
				if profile[0] != profile[-1]:
					if row == 0 or row == profile.size() - 1:
						clay.add_vertex(Vector3(0, p.x, p.w))
						clay.add_vertex(ring[j] if row == 0 else ring[i])
						clay.add_vertex(ring[i] if row == 0 else ring[j])
			prev = ring
		_castings[label] = Bed._mesh([clay])
	Kitchen._place(root, label, _castings[label], Vector3.ZERO)

static func _drum(root: Node3D, at: Vector3, radius: float, length: float, finish: Material,
		rot := Vector3.ZERO, taper := 1.0) -> MeshInstance3D:
	var part := Geo.drum(root, radius, length, at, Sol.IRON, rot, 32, taper)
	part.material_override = finish
	return part

static func _mounts(root: Node3D, back: float) -> void:
	for side: int in [-1, 1]:
		var bore := Geo.drum(root, 0.011, 0.002, Vector3(side * 0.065, 0.061, back), Sol.INK)
		bore.name = "MountBore" + str(side)

static func _basin(root: Node3D) -> void:
	# A broad bearing surface sits on the four rails. The offset well
	# leaves the rear of the casting flat under the whole mixer plate.
	_cast(root, "WashBasin", [
		Vector4(-0.06, 0.273, 0.223, 0), Vector4(-0.058, 0.28, 0.23, 0),
		Vector4(-0.051, 0.286, 0.236, 0), Vector4(-0.04, 0.29, 0.24, 0),
		Vector4(0.04, 0.299, 0.249, 0), Vector4(0.05, 0.3, 0.25, 0),
		Vector4(0.057, 0.297, 0.247, 0), Vector4(0.06, 0.29, 0.24, 0),
		Vector4(0.06, 0.268, 0.178, 0.043), Vector4(0.057, 0.259, 0.17, 0.043),
		Vector4(0.048, 0.254, 0.165, 0.043), Vector4(0.003, 0.24, 0.15, 0.043),
		Vector4(-0.02, 0.22, 0.13, 0.043), Vector4(-0.034, 0.18, 0.107, 0.043),
		Vector4(-0.041, 0.12, 0.079, 0.043), Vector4(-0.044, 0.04, 0.04, 0.043)
	], 7.0, Kitchen._ceramic, 8, 2.65)
	_mounts(root, -0.17)
	_drum(root, Vector3(0, -0.043, 0.043), 0.032, 0.004, Case._brass)
	_drum(root, Vector3(0, -0.041, 0.043), 0.025, 0.002, _shade)
	_drum(root, Vector3(0, -0.039, 0.043), 0.019, 0.005, Case._brass)

static func _stand(root: Node3D, spec: Dictionary) -> void:
	if not _castings.has("BasinStand"):
		var sections := Home.frame_sections(spec)
		var steel := Rails._surface(Case._steel)
		var brass := Rails._surface(Case._brass)
		for i in 4:
			var post := sections[i]
			var foot := post.get_center() + Vector3.DOWN * post.size.y * 0.5
			Rails._sweep(steel, foot, Vector3.UP, [
				Vector4(0, 0.013, 0.013, 0), Vector4(0.04, 0.014, 0.014, 0),
				Vector4(0.16, 0.02, 0.02, 0), Vector4(0.69, 0.022, 0.022, 0)])
			Rails._bar(brass, foot + Vector3.UP * 0.025, Vector3.UP, 0.036, 0.033, 0.033)
			Rails._bar(brass, foot + Vector3.UP * 0.694, Vector3.UP, 0.012, 0.045, 0.045)
		for i in range(4, sections.size()):
			var rail := sections[i]
			if i >= 8:
				rail.size.y = 0.025
				rail.position.y += 0.0125
			Rails._rail(steel, rail)
		_castings["BasinStand"] = Bed._mesh([steel])
		_castings["BasinFerrules"] = Bed._mesh([brass])
	# Keep each finish on its own instance so the Recycler can clip the
	# disposable copy with a whole-mesh material override.
	for label: String in ["BasinStand", "BasinFerrules"]:
		var piece := MeshInstance3D.new()
		piece.name = label
		piece.mesh = _castings[label]
		piece.material_override = piece.mesh.surface_get_material(0)
		root.add_child(piece)

# One load. The foot grows into the back of the bowl, with a ceramic
# bridge taking the weight of the cistern and the seat hinges.
static func _toilet(root: Node3D) -> void:
	var base := Geo.group(root, Vector3.DOWN * 0.4, "Porcelain")
	_cast(base, "FootAndBowl", [
		Vector4(0, 0.117, 0.204, -0.041), Vector4(0.006, 0.122, 0.209, -0.041),
		Vector4(0.024, 0.122, 0.209, -0.041), Vector4(0.033, 0.116, 0.203, -0.041),
		Vector4(0.042, 0.105, 0.191, -0.041), Vector4(0.07, 0.095, 0.17, -0.041),
		Vector4(0.126, 0.088, 0.149, -0.033), Vector4(0.16, 0.091, 0.145, -0.021),
		Vector4(0.19, 0.104, 0.151, 0.006), Vector4(0.22, 0.123, 0.177, 0.047),
		Vector4(0.248, 0.147, 0.209, 0.077), Vector4(0.285, 0.169, 0.231, 0.093),
		Vector4(0.33, 0.184, 0.243, 0.1), Vector4(0.375, 0.19, 0.245, 0.105),
		Vector4(0.386, 0.19, 0.245, 0.105), Vector4(0.396, 0.186, 0.241, 0.105),
		Vector4(0.4, 0.178, 0.233, 0.105), Vector4(0.4, 0.147, 0.188, 0.115),
		Vector4(0.392, 0.139, 0.18, 0.115), Vector4(0.378, 0.137, 0.178, 0.115),
		Vector4(0.355, 0.14, 0.18, 0.115), Vector4(0.321, 0.122, 0.15, 0.104),
		Vector4(0.283, 0.08, 0.096, 0.072), Vector4(0.255, 0.047, 0.052, 0.042)
	], 2.85, Kitchen._ceramic, 10, 2.12)
	_cast(base, "Water", [
		Vector4(0.301, 0.105, 0.13, 0.088), Vector4(0.303, 0.107, 0.132, 0.088)
	], 2.12, _water)
	_cast(base, "CisternSupport", [
		Vector4(0.112, 0.053, 0.072, -0.117), Vector4(0.19, 0.073, 0.103, -0.151),
		Vector4(0.28, 0.094, 0.115, -0.186), Vector4(0.335, 0.137, 0.136, -0.198),
		Vector4(0.37, 0.17, 0.14, -0.203), Vector4(0.39, 0.17, 0.14, -0.203),
		Vector4(0.399, 0.161, 0.131, -0.203)
	], 3.8, Kitchen._ceramic)
	_cast(base, "SeatRing", [
		Vector4(0.411, 0.134, 0.177, 0.114), Vector4(0.411, 0.18, 0.232, 0.106),
		Vector4(0.415, 0.186, 0.238, 0.106), Vector4(0.429, 0.187, 0.239, 0.106),
		Vector4(0.438, 0.181, 0.233, 0.106), Vector4(0.443, 0.17, 0.222, 0.106),
		Vector4(0.441, 0.147, 0.191, 0.114), Vector4(0.434, 0.131, 0.174, 0.114),
		Vector4(0.425, 0.127, 0.17, 0.114), Vector4(0.415, 0.128, 0.171, 0.114),
		Vector4(0.411, 0.134, 0.177, 0.114)
	], 2.12, _seat)
	for side: int in [-1, 1]:
		_drum(base, Vector3(side * 0.122, 0.405, 0.243), 0.01, 0.013, _seat)
		_drum(base, Vector3(side * 0.087, 0.411, -0.129), 0.015, 0.026, Case._brass)
		Case._board(base, Vector3(0.034, 0.021, 0.056), Vector3(side * 0.087, 0.424, -0.105), _seat, 0.006)
	_drum(base, Vector3(0, 0.426, -0.129), 0.013, 0.22, Case._brass, ACROSS)
	_cast(base, "Cistern", [
		Vector4(0.398, 0.157, 0.073, -0.255), Vector4(0.405, 0.171, 0.081, -0.255),
		Vector4(0.43, 0.179, 0.085, -0.255), Vector4(0.725, 0.196, 0.092, -0.255),
		Vector4(0.746, 0.195, 0.091, -0.255), Vector4(0.751, 0.19, 0.086, -0.255)
	], 4.4, Kitchen._ceramic)
	_cast(base, "LidSeal", [
		Vector4(0.75, 0.189, 0.086, -0.255), Vector4(0.755, 0.189, 0.086, -0.255)
	], 4.4, _shade)
	_cast(base, "CisternLid", [
		Vector4(0.754, 0.195, 0.091, -0.255), Vector4(0.759, 0.2, 0.095, -0.255),
		Vector4(0.774, 0.2, 0.095, -0.255), Vector4(0.784, 0.193, 0.088, -0.255),
		Vector4(0.79, 0.175, 0.07, -0.255), Vector4(0.791, 0.056, 0.042, -0.255)
	], 4.4, Kitchen._ceramic)
	_drum(base, Vector3(0, 0.792, -0.255), 0.036, 0.006, Case._brass)
	_drum(base, Vector3(0, 0.795, -0.255), 0.029, 0.003, _shade)
	_drum(base, Vector3(0, 0.797, -0.255), 0.025, 0.006, Case._brass).name = "FlushButton"

# Both panes and all their edge channels lift together. The left half of
# the front stays open, including at the threshold.
static func _screen(root: Node3D) -> void:
	if not _glass:
		_glass = Rails._metal("91ccd2", 0.0, 0.09)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.albedo_color = Color("91ccd234")
	var panes := Home.screen_sections()
	for i in panes.size():
		var center := panes[i].get_center()
		var size := panes[i].size
		var inset := Vector3(0.026, 0.03, 0.01) if i == 0 else Vector3(0.01, 0.03, 0.026)
		var pane := Case._board(root, size - inset, center, _glass, 0.003)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pane.name = "ClearPane" + str(i)
		for side: int in [-1, 1]:
			var rail := Vector3(size.x - 0.035, 0.019, 0.018) if i == 0 else Vector3(0.018, 0.019, size.z)
			Case._board(root, rail, center + Vector3.UP * side * 0.94, Case._steel, 0.003)
	for corner: Vector3 in [Vector3(0.012, 0, 0.485), Vector3(0.485, 0, 0.485), Vector3(0.485, 0, -0.483)]:
		Case._board(root, Vector3(0.024, 1.9, 0.024), corner, Case._steel, 0.005)
		for side: int in [-1, 1]:
			Case._board(root, Vector3(0.027, 0.045, 0.027), corner + Vector3.UP * side * 0.927,
					Case._brass, 0.005)

# The pipe shares the tap's local axes. +Z rises from the plate, -Y faces
# the bather. Keep the two bolt seats clear on either side of the riser.
static func _pipe(root: Node3D) -> void:
	var sections := Home.shower_pipe_sections()
	var plate := sections[0]
	Case._board(root, plate.size, plate.get_center(), Case._steel, 0.005).name = "RiserPlate"
	_drum(root, Vector3(0, 0.1, -0.968), 0.038, 0.021, Case._brass, UP_PIPE, 0.82)
	_drum(root, Vector3(0, 0.1, -0.939), 0.025, 0.04, Case._steel, UP_PIPE)
	_drum(root, sections[1].get_center(), 0.019, sections[1].size.z, Case._steel, UP_PIPE)
	for height: float in [-0.914, -0.067, 0.047, 0.914]:
		_drum(root, Vector3(0, 0.1, height), 0.022, 0.013, Case._brass, UP_PIPE)
	_drum(root, Vector3(0, 0.1, 0.949), 0.023, 0.057, Case._steel, UP_PIPE)
	_drum(root, Vector3(0, 0.009, 0.956), 0.014, 0.19, Case._steel)
	_drum(root, Vector3(0, 0.064, 0.956), 0.017, 0.019, Case._brass)
	_drum(root, Vector3(0, -0.08, 0.953), 0.02, 0.036, Case._brass, UP_PIPE)
	var head := sections[3].get_center()
	_drum(root, head, 0.085, 0.025, Case._steel, UP_PIPE, 0.72).name = "ShowerRose"
	_drum(root, head - Vector3.BACK * 0.011, 0.085, 0.006, Case._brass, UP_PIPE)
	_drum(root, head - Vector3.BACK * 0.014, 0.079, 0.003, _shade, UP_PIPE)
	_sprays(root, head - Vector3.BACK * 0.015)
	var mixer := sections[4].get_center()
	_drum(root, mixer + Vector3.UP * 0.014, 0.031, 0.095, Case._steel, ACROSS)
	for side: int in [-1, 1]:
		_drum(root, mixer + Vector3(side * 0.049, 0.014, 0), 0.033, 0.008, Case._brass, ACROSS)
		_drum(root, mixer + Vector3(side * 0.062, 0.014, 0), 0.032, 0.019, Case._steel, ACROSS)
	_drum(root, mixer + Vector3.DOWN * 0.023, 0.024, 0.036, Case._brass)
	_drum(root, mixer + Vector3.DOWN * 0.045, 0.021, 0.014, Case._steel)
	Case._board(root, Vector3(0.018, 0.014, 0.064), mixer + Vector3(0, -0.048, -0.025),
			Case._brass, 0.006).name = "MixerLever"

# One mesh for the three concentric rows of rubber jets, each with a
# recessed dark opening. The underside faces local -Z.
static func _sprays(root: Node3D, at: Vector3) -> void:
	if not _castings.has("SprayJets"):
		var jets := Rails._surface(Rails._metal("c0bba9", 0.1, 0.54))
		for row in 3:
			var count := 6 * (row + 1)
			for i in count:
				var p := Vector2.from_angle(TAU * (i + 0.5 * row) / count) * (0.021 * (row + 1))
				var center := Vector3(p.x, p.y, 0)
				for k in 8:
					var a := Vector3.RIGHT.rotated(Vector3.BACK, TAU * k / 8.0)
					var b := Vector3.RIGHT.rotated(Vector3.BACK, TAU * (k + 1) / 8.0)
					var tip := Vector3.FORWARD * 0.004
					var outside := a * 0.004
					var next := b * 0.004
					var lip := tip + a * 0.003
					var edge := tip + b * 0.003
					var hole := tip + a * 0.0015
					var end := tip + b * 0.0015
					for v: Vector3 in [outside, next, edge, outside, edge, lip, lip, edge, end, lip, end, hole]:
						jets.add_vertex(center + v)
		_castings["SprayJets"] = Bed._mesh([jets])
	Kitchen._place(root, "SprayJets", _castings["SprayJets"], at)

static func _tray(root: Node3D) -> void:
	# The broad rear deck carries the pipe plate. The raised perimeter
	# supports all three posts, including the corner between the panes.
	_cast(root, "ShowerTray", [
		Vector4(-0.06, 0.485, 0.485, 0), Vector4(-0.055, 0.496, 0.496, 0),
		Vector4(-0.045, 0.5, 0.5, 0), Vector4(0.05, 0.5, 0.5, 0),
		Vector4(0.057, 0.498, 0.498, 0), Vector4(0.06, 0.493, 0.493, 0),
		Vector4(0.06, 0.46, 0.39, 0.064), Vector4(0.055, 0.452, 0.382, 0.064),
		Vector4(0.026, 0.446, 0.376, 0.064), Vector4(0.015, 0.432, 0.362, 0.064),
		Vector4(0.012, 0.403, 0.337, 0.064), Vector4(0.007, 0.11, 0.11, 0)
	], 60.0, Kitchen._ceramic, 6, 12.0)
	_mounts(root, -0.42)
	_drum(root, Vector3(0, 0.008, 0), 0.056, 0.004, Case._brass)
	_drum(root, Vector3(0, 0.01, 0), 0.049, 0.003, _shade)
	_drum(root, Vector3(0, 0.011, 0), 0.041, 0.004, Case._steel).name = "DrainCap"

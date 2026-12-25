extends RefCounted

const CERAMIC := "e2d7bd"
const CERAMIC_SHADOW := "b8ac93"
const STEEL := "6c777b"
const DARK_STEEL := "37454a"
const COLD := "46889a"
const HOT := "b25e3e"
const WOOD := ["b38a59", "a77e52", "bd9562", "ac8254", "b68e59"]

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"sink_liner", "toilet_liner":
			_liner(root, spec.size)
		"sink_pipe", "toilet_pipe":
			_supply(root, spec.key == "sink_pipe")
		"sink_tap":
			_tap(root)
		"sink_basin":
			_basin(root)
		"sink_bracket":
			_bracket(root)
		"flush_fitting":
			Geo.rounded_box(root, Vector3(0.13, 0.07, 0.05), Vector3.ZERO, DARK_STEEL, 0.014)
			Geo.rounded_box(root, Vector3(0.087, 0.038, 0.025), Vector3(0.012, 0, 0.022), STEEL, 0.009)
		"toilet_cistern":
			Geo.rounded_box(root, Vector3(0.438, 0.415, 0.225), Vector3(0, -0.017, 0), CERAMIC, 0.035)
			Geo.rounded_box(root, Vector3(0.45, 0.047, 0.24), Vector3(0, 0.199, 0), CERAMIC, 0.016)
			Geo.drum(root, 0.028, 0.035, Vector3(0, -0.205, 0), CERAMIC_SHADOW)
		"toilet_bowl":
			_toilet(root)

static func _liner(root: Node3D, size: Vector3) -> void:
	Geo.box(root, size - Vector3(0.004, 0.004, 0.008), Vector3(0, 0, -0.004), "785734")
	var width := size.x / WOOD.size()
	for i in WOOD.size():
		var x := width * (i + 0.5) - size.x * 0.5
		Geo.box(root, Vector3(width - 0.005, size.y, 0.010), Vector3(x, 0, size.z * 0.5 - 0.005), WOOD[i])
		for stripe in 3:
			var y := 0.23 * (i - 2) + 0.36 * (stripe - 1)
			var pos := Vector3(x + (stripe - 1) * width * 0.24, y, size.z * 0.5 + 0.001)
			Geo.box(root, Vector3(0.003, 0.55 + 0.12 * stripe, 0.002), pos, "997248")
	Geo.box(root, Vector3(size.x, 0.064, 0.016), Vector3(0, -size.y * 0.5 + 0.032, size.z * 0.5), "8d6a46")

static func _supply(root: Node3D, sink: bool) -> void:
	Geo.drum(root, 0.032, 0.974, Vector3(0, 0.48, 0), STEEL, Vector3(0, 0, 90), 16)
	Geo.drum(root, 0.026, 0.96, Vector3(0.23, -0.008, 0), STEEL, Vector3.ZERO, 16)
	Geo.drum(root, 0.036, 0.085, Vector3(0.23, 0.48, 0), DARK_STEEL, Vector3.ZERO, 12)
	Geo.drum(root, 0.035, 0.054, Vector3(0.23, -0.51, 0.008), COLD, Vector3(90, 0, 0), 12)
	if sink:
		Geo.drum(root, 0.026, 0.51, Vector3(-0.25, 0.25, 0), STEEL, Vector3(0, 0, 90), 16)
		Geo.drum(root, 0.025, 0.74, Vector3(-0.13, -0.11, 0), STEEL, Vector3.ZERO, 16)
		Geo.drum(root, 0.035, 0.054, Vector3(-0.13, -0.51, 0.008), HOT, Vector3(90, 0, 0), 12)
	for at: Vector3 in [Vector3(-0.22, 0.48, 0), Vector3(0.23, -0.02, 0)]:
		Geo.rounded_box(root, Vector3(0.104, 0.08, 0.10), at, DARK_STEEL, 0.014)

static func _tap(root: Node3D) -> void:
	Geo.drum(root, 0.052, 0.026, Vector3(0, -0.089, -0.063), DARK_STEEL)
	Geo.drum(root, 0.03, 0.168, Vector3(0, -0.002, -0.063), STEEL)
	Geo.drum(root, 0.022, 0.143, Vector3(0, 0.073, 0.002), STEEL, Vector3(90, 0, 0))
	Geo.drum(root, 0.024, 0.043, Vector3(0, 0.055, 0.074), STEEL)
	for side: int in [-1, 1]:
		var x := side * 0.075
		Geo.drum(root, 0.027, 0.047, Vector3(x, -0.074, -0.063), STEEL, Vector3.ZERO, 12)
		Geo.box(root, Vector3(0.036, 0.018, 0.04), Vector3(x, -0.044, -0.063), HOT if side < 0 else COLD)

static func _basin(root: Node3D) -> void:
	Geo.rounded_box(root, Vector3(0.60, 0.093, 0.348), Vector3(0, -0.052, 0.013), CERAMIC, 0.043)
	Geo.rounded_box(root, Vector3(0.48, 0.027, 0.26), Vector3(0, 0.005, 0.044), CERAMIC_SHADOW, 0.012)
	Geo.rounded_box(root, Vector3(0.72, 0.083, 0.117), Vector3(0, 0.0585, -0.1765), CERAMIC, 0.022)
	Geo.rounded_box(root, Vector3(0.72, 0.082, 0.071), Vector3(0, 0.055, 0.1995), CERAMIC, 0.027)
	for side: int in [-1, 1]:
		Geo.rounded_box(root, Vector3(0.078, 0.082, 0.4), Vector3(side * 0.309, 0.055, 0.008), CERAMIC, 0.024)
	Geo.drum(root, 0.032, 0.008, Vector3(0, 0.021, 0.037), STEEL, Vector3.ZERO, 20)
	Geo.drum(root, 0.019, 0.009, Vector3(0, 0.023, 0.037), DARK_STEEL, Vector3.ZERO, 16)

static func _bracket(root: Node3D) -> void:
	for side: int in [-1, 1]:
		var x := side * 0.195
		Geo.rounded_box(root, Vector3(0.12, 0.088, 0.29), Vector3(x, 0.104, 0), STEEL, 0.013)
		Geo.box(root, Vector3(0.064, 0.295, 0.065), Vector3(x, -0.007, -0.109), DARK_STEEL)
		Geo.box(root, Vector3(0.046, 0.282, 0.045), Vector3(x, 0.025, -0.033), STEEL, false, Vector3(49, 0, 0))
	Geo.drum(root, 0.042, 0.28, Vector3(0, 0.039, 0.048), STEEL)
	Geo.drum(root, 0.043, 0.163, Vector3(0, -0.096, -0.035), STEEL, Vector3(90, 0, 0))
	Geo.drum(root, 0.062, 0.05, Vector3(0, -0.096, -0.093), DARK_STEEL, Vector3(90, 0, 0), 12)

# The upper profile folds into the bowl, leaving a visible ceramic well.
static func _toilet(root: Node3D) -> void:
	Geo.rounded_box(root, Vector3(0.325, 0.09, 0.62), Vector3(0, -0.185, -0.105), CERAMIC, 0.038)
	Geo.rounded_box(root, Vector3(0.26, 0.28, 0.52), Vector3(0, -0.061, -0.12), CERAMIC, 0.061)
	Geo.rounded_box(root, Vector3(0.35, 0.10, 0.26), Vector3(0, 0.167, -0.285), CERAMIC, 0.032)
	Geo.rounded_box(root, Vector3(0.12, 0.068, 0.032), Vector3(0, -0.15, 0.399), CERAMIC, 0.014)
	var profile := PackedVector2Array([
		Vector2(0.61, -0.04), Vector2(0.86, 0.047), Vector2(0.97, 0.145),
		Vector2(1.0, 0.20), Vector2(0.95, 0.23), Vector2(0.77, 0.23),
		Vector2(0.67, 0.175), Vector2(0.44, 0.071), Vector2(0.1, 0.065), Vector2(0, 0.065),
	])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 32
	for row in profile.size() - 1:
		for segment in segments:
			var angle := TAU * segment / segments
			var next := TAU * (segment + 1) / segments
			var lower := _bowl_point(profile[row], angle)
			var lower_next := _bowl_point(profile[row], next)
			var upper := _bowl_point(profile[row + 1], angle)
			var upper_next := _bowl_point(profile[row + 1], next)
			for point: Vector3 in [lower, upper_next, upper, lower, lower_next, upper_next]:
				surface.add_vertex(point)
	surface.generate_normals()
	Geo.mesh_node(root, surface.commit(), Vector3.ZERO, CERAMIC, Vector3.ZERO, false)
	Geo.drum(root, 0.073, 0.008, Vector3(0, 0.071, 0.128), "8a9b91", Vector3.ZERO, 24)

static func _bowl_point(profile: Vector2, angle: float) -> Vector3:
	return Vector3(cos(angle) * 0.214 * profile.x, profile.y, sin(angle) * 0.28 * profile.x + 0.134)

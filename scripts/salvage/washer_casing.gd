extends RefCounted

const Finish := preload("res://scripts/salvage/washer_finish.gd")
const Porthole := preload("res://scripts/salvage/washer_window.gd")
const INK := "302a24"
const ORANGE := "ce500e"
const AXIS := Vector3(90, 0, 0)
static var _badge: StandardMaterial3D

# The laundry pair share the 1 m cabinet. Kitchen appliances also use
# these controls and individual panels on their own detachable parts.
static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var dryer: bool = spec.map_symbol == "dryer"
	match spec.key:
		"top": top(root, size)
		"left", "right": side(root, size)
		"console":
			fascia(root, size)
			var face := size.z * 0.5
			dial(root, Vector3(0.022, -0.014, face))
			buttons(root, Vector3(0.259, -0.009, face))
		"front":
			var panel := preload("res://scripts/salvage/porthole_panel.gd").build(root, spec, Finish.CREAM)
			Finish.metal(panel, Finish.CREAM)
			Porthole.liner(root, spec)
			if dryer:
				_lint_vent(root, size.z * 0.5)
		"door":
			Porthole.door(root, spec)
			return
	hardware(root, spec)

static func _lint_vent(root: Node3D, face: float) -> void:
	var p := Vector3(0.342, -0.205, face)
	Finish.plate(root, Vector3(0.191, 0.115, 0.014), p, Finish.IRON, 0.007)
	for i in 4:
		Geo.box(root, Vector3(0.155, 0.011, 0.006), p + Vector3(0, i * 0.023 - 0.035, 0.007), Geo.RUBBER)
		Geo.box(root, Vector3(0.158, 0.007, 0.009), p + Vector3(0, i * 0.023 - 0.029, 0.009), Finish.STEEL, false, Vector3(24, 0, 0))
	var tag := Vector3(-0.339, -0.219, face)
	Finish.plate(root, Vector3(0.16, 0.067, 0.009), tag, Finish.IRON, 0.004)
	Geo.label(root, "DRY", tag + Vector3(0, 0, 0.006), 0.042, "ffc16a")

static func hardware(root: Node3D, spec: Dictionary) -> void:
	if spec.get("edge_screws", false):
		return
	for p: Vector2 in spec.points:
		Geo.drum(root, 0.019, 0.002, Vector3(p.x, p.y, spec.size.z * 0.5 + 0.001), "81522e", AXIS, 24)

static func top(root: Node3D, size: Vector3) -> void:
	Finish.plate(root, size, Vector3.ZERO, Finish.STEEL, 0.015)
	for i in [-1, 1]:
		for j in [-1, 1]:
			# Wide enough to wrap the corner and still hold the rim screw.
			Finish.plate(root, Vector3(0.113, 0.093, 0.049),
				Vector3(i * 0.445, j * 0.445, -0.002), Finish.IRON, 0.013)

static func base(root: Node3D, size: Vector3) -> void:
	# Leave daylight under the sill between the four impact guards.
	Finish.plate(root, Vector3(size.x, 0.046, size.z), Vector3(0, 0.0045, 0), Finish.IRON, 0.008)
	for x in [-1, 1]:
		for z in [-1, 1]:
			var foot := Vector3(x * 0.412, 0, z * 0.403)
			Finish.plate(root, Vector3(0.174, 0.074, 0.16), foot + Vector3.UP * 0.016, Finish.IRON, 0.018)
			Geo.rounded_box(root, Vector3(0.127, 0.015, 0.13), foot - Vector3.UP * 0.02, Geo.RUBBER, 0.006)

# Shorter plinths fit under the side panels on the two countertop machines
# and under the lower door on the refrigerator.
static func plinth(root: Node3D, size: Vector3) -> void:
	Finish.plate(root, size, Vector3.ZERO, Finish.IRON, 0.01)
	for x in [-1, 1]:
		for z in [-1, 1]:
			var foot := Vector3(x * (size.x * 0.5 - 0.077), 0.004, z * (size.z * 0.5 - 0.06))
			Finish.plate(root, Vector3(0.152, size.y + 0.008, 0.127), foot, Finish.IRON, 0.011)

static func side(root: Node3D, size: Vector3) -> void:
	Finish.plate(root, Vector3(size.x, size.y, 0.022), Vector3(0, 0, -0.002), Finish.CREAM, 0.01)
	for x in [-1, 1]:
		Finish.plate(root, Vector3(0.082, 0.168, 0.035), Vector3(x * 0.415, 0.369, -0.0045), Finish.IRON, 0.012)
	for i in 2:
		var y := 0.239 if i == 0 else -0.18
		var h := 0.316 if i == 0 else 0.48
		Geo.rounded_box(root, Vector3(0.813, h, 0.008), Vector3(0, y, 0.007), "64402a", 0.004)
		var cover := Geo.rounded_box(root, Vector3(0.805, h - 0.008, 0.012), Vector3(0, y, 0.007), Finish.CREAM, 0.006)
		Finish.metal(cover, Finish.CREAM)
		if i == 1:
			cover.material_override = cover.material_override.duplicate()
			cover.material_override.set_shader_parameter("pressed", true)
	Finish.plate(root, Vector3(0.293, 0.09, 0.022), Vector3(0, 0.312, 0.018), Finish.STEEL, 0.011)
	Geo.rounded_box(root, Vector3(0.25, 0.056, 0.012), Vector3(0, 0.313, 0.024), INK, 0.006)
	Geo.rounded_box(root, Vector3(0.228, 0.012, 0.008), Vector3(0, 0.292, 0.028), "756959", 0.004)

static func fascia(root: Node3D, size: Vector3) -> void:
	var face := size.z * 0.5
	Geo.rounded_box(root, Vector3(size.x, size.y, 0.025), Vector3(0, 0, -0.0025), INK, 0.011)
	for x in [-1, 1]:
		Finish.plate(root, Vector3(0.081, size.y, 0.04), Vector3(x * 0.438, 0, -0.005), Finish.IRON, 0.013)
	Finish.plate(root, Vector3(0.282, 0.206, 0.023), Vector3(-0.26, 0, 0.0035), Finish.CREAM, 0.011)
	Finish.plate(root, Vector3(0.514, 0.206, 0.023), Vector3(0.144, 0, 0.0035), Finish.CREAM, 0.011)
	badge(root, Vector3(-0.26, 0, face + 0.001), 0.17)

static func badge(root: Node3D, p: Vector3, width: float) -> void:
	if not _badge:
		_badge = StandardMaterial3D.new()
		_badge.albedo_texture = preload("res://data/materials/sol_washer.svg")
		_badge.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_badge.roughness = 0.68
	var quad := QuadMesh.new()
	quad.size = Vector2(width, width * 0.85)
	Geo.mesh_node(root, quad, p, INK, Vector3.ZERO, false).material_override = _badge

static func dial(root: Node3D, p: Vector3, scale_factor: float = 1.0) -> void:
	var s := scale_factor
	for i in 7:
		var angle := (i - 3) * 30.0
		var mark := p + Vector3(0, 0.085, 0.001).rotated(Vector3.BACK, deg_to_rad(angle)) * s
		Geo.box(root, Vector3(0.008, 0.02, 0.003) * s, mark, INK, false, Vector3(0, 0, angle))
	Geo.drum(root, 0.069 * s, 0.01 * s, p, INK, AXIS, 48)
	Geo.drum(root, 0.066 * s, 0.012 * s, p + Vector3.BACK * 0.008 * s, Finish.STEEL, AXIS, 48, 0.92)
	Geo.drum(root, 0.056 * s, 0.03 * s, p + Vector3.BACK * 0.026 * s, ORANGE, AXIS, 48, 0.94)
	Geo.drum(root, 0.053 * s, 0.004 * s, p + Vector3.BACK * 0.042 * s, ORANGE, AXIS, 48, 0.94)
	Geo.rounded_box(root, Vector3(0.007, 0.041, 0.004) * s, p + Vector3(0, 0.027, 0.045) * s, "ffefd1", 0.002 * s)

static func buttons(root: Node3D, p: Vector3, scale_factor: float = 1.0) -> void:
	var s := scale_factor
	for i in 3:
		var key := p + Vector3.RIGHT * (i - 1) * 0.076 * s
		Geo.rounded_box(root, Vector3(0.072, 0.073, 0.014) * s, key, INK, 0.007 * s)
		Geo.rounded_box(root, Vector3(0.064, 0.065, 0.028) * s, key + Vector3.BACK * 0.011 * s, ORANGE if i == 0 else "aba497", 0.008 * s)

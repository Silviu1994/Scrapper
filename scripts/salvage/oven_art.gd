extends RefCounted

const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const ALLOY := "b6bfbe"
const INK := "34332f"
const AXIS := Vector3(90, 0, 0)
const MODULES := preload("res://scripts/salvage/device_module_art.gd")
static var _glass: StandardMaterial3D

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	match spec.key:
		"base":
			_frame(root, size)
			MODULES.brackets(root, spec)
		"top": _top(root, size)
		"left", "right": Sol.side(root, size)
		"rear": rear(root, size, false)
		"console": console(root, size, false)
		"door": door(root, spec, false)
	if spec.key != "base":
		Sol.hardware(root, spec)

# Both models have the same size fascia. The range uses one selector per
# burner, while the countertop oven has a timer, temperature and mode keys.
static func console(root: Node3D, size: Vector3, compact: bool) -> void:
	var face := size.z * 0.5
	Geo.rounded_box(root, size - Vector3.BACK * 0.006, Vector3.FORWARD * 0.003, INK, 0.011)
	for side: int in [-1, 1]:
		Finish.plate(root, Vector3(0.081, size.y, 0.04), Vector3(side * 0.437, 0, -0.005), Finish.IRON, 0.012)
	Finish.plate(root, Vector3(0.16, 0.206, 0.022), Vector3(-0.315, 0, 0.004), Finish.CREAM, 0.01)
	Finish.plate(root, Vector3(0.627, 0.206, 0.022), Vector3(0.081, 0, 0.004), Finish.CREAM, 0.01)
	Sol.badge(root, Vector3(-0.315, 0, face + 0.001), 0.123)
	var clock := Vector3(-0.146, 0, face)
	Finish.plate(root, Vector3(0.143, 0.085, 0.021), clock, Finish.STEEL, 0.01)
	Geo.rounded_box(root, Vector3(0.129, 0.068, 0.012), clock + Vector3.BACK * 0.007, "172526", 0.006)
	Geo.label(root, "12:00", clock + Vector3.BACK * 0.015, 0.037, "ede1b5")
	if compact:
		Sol.dial(root, Vector3(0.014, -0.01, face), 0.73)
		Sol.dial(root, Vector3(0.167, -0.01, face), 0.73)
		Sol.buttons(root, Vector3(0.309, -0.004, face), 0.58)
	else:
		for i in 4:
			Sol.dial(root, Vector3(-0.009 + i * 0.114, -0.006, face), 0.55)

# All sections are relative to the centre of the bottom plate. Keep the
# heater and motherboard openings clear for the wrench and screwdriver.
static func frame_sections() -> Array[AABB]:
	var sections: Array[AABB] = []
	# Behind the cavity wall (machine Z = -0.15) the heater is serviced
	# directly through the rear panel. The board sits above the ceiling.
	for x: float in [-0.46, 0.426]:
		sections.append(AABB(Vector3(x, 0.0275, -0.446), Vector3(0.034, 0.905, 0.88)))
	sections.append(AABB(Vector3(-0.426, 0.0275, -0.125), Vector3(0.852, 0.68, 0.018)))
	sections.append(AABB(Vector3(-0.426, 0.6925, -0.107), Vector3(0.852, 0.015, 0.541)))
	return sections

static func _frame(root: Node3D, size: Vector3) -> void:
	Sol.base(root, size)
	for section: AABB in frame_sections():
		Geo.box(root, section.size, section.get_center(), Geo.STEEL)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.032, 0.664, 0.018), Vector3(side * 0.41, 0.36, 0.425), INK)
		Geo.box(root, Vector3(0.05, 0.11, 0.023), Vector3(side * 0.435, 0.0925, 0.422), Geo.EDGE)
	# Recess the convection fan behind the two wire racks.
	Geo.drum(root, 0.15, 0.016, Vector3(0, 0.37, -0.099), INK, AXIS, 32)
	for i in 12:
		var angle := i * 30.0
		var p := Vector3(0, 0.092, 0).rotated(Vector3.BACK, deg_to_rad(angle))
		Geo.box(root, Vector3(0.014, 0.082, 0.006), Vector3(0, 0.37, -0.089) + p, Geo.EDGE,
			false, Vector3(0, 0, angle - 20))
	Geo.drum(root, 0.043, 0.026, Vector3(0, 0.37, -0.094), ALLOY, AXIS)
	for y: float in [0.148, 0.268, 0.388, 0.508]:
		for side: int in [-1, 1]:
			Geo.box(root, Vector3(0.032, 0.012, 0.47), Vector3(side * 0.41, y, 0.165), Geo.EDGE)
	for rack_y: float in [0.16, 0.4]:
		for side: int in [-1, 1]:
			Geo.box(root, Vector3(0.82, 0.012, 0.012), Vector3(0, rack_y, 0.165 + side * 0.225), ALLOY)
			Geo.box(root, Vector3(0.01, 0.012, 0.438), Vector3(side * 0.405, rack_y, 0.165), ALLOY)
		for i in 16:
			Geo.box(root, Vector3(0.007, 0.007, 0.45), Vector3((i - 7.5) * 0.05, rack_y, 0.165), ALLOY)

static func _top(root: Node3D, size: Vector3) -> void:
	Sol.top(root, size)
	var face := size.z * 0.5
	Finish.plate(root, Vector3(0.858, 0.848, 0.012), Vector3(0, 0, face), Finish.IRON, 0.006)
	for x: int in [-1, 1]:
		for y: int in [-1, 1]:
			var p := Vector3(x * 0.216, y * 0.212, face + 0.006)
			var radius := 0.18 if x == y else 0.145
			# Retaining lip, cast plate, concentric heating rings and a central cap.
			Geo.drum(root, radius + 0.009, 0.009, p, Geo.EDGE, AXIS, 48)
			Geo.drum(root, radius, 0.013, p, Geo.DARK, AXIS, 48)
			for i in 4:
				var r := radius * (0.95 - i * 0.19)
				p.z += 0.0016
				Geo.drum(root, r, 0.012, p, Geo.STEEL, AXIS, 48)
				Geo.drum(root, r - 0.007, 0.013, p, "262321", AXIS, 48)
			Geo.drum(root, radius * 0.17, 0.014, p, "955633", AXIS, 48)

static func rear(root: Node3D, size: Vector3, compact: bool) -> void:
	var face := size.z * 0.5
	Finish.plate(root, size, Vector3.ZERO, Finish.STEEL, 0.009)
	var h := 0.29 if compact else 0.60
	Finish.plate(root, Vector3(0.76, h, 0.014), Vector3(0, 0.046, face), Finish.IRON, 0.007)
	var count := 6 if compact else 9
	for i in count:
		var y := 0.046 + h * 0.78 * (float(i) / (count - 1) - 0.5)
		Geo.box(root, Vector3(0.55, 0.016, 0.004), Vector3(0, y, face + 0.006), "211e1a")
		Geo.box(root, Vector3(0.558, 0.009, 0.012), Vector3(0, y + 0.008, face + 0.01), Geo.STEEL,
			false, Vector3(24, 0, 0))
	var label := Vector3(0, -0.16 if compact else -0.34, face)
	Finish.plate(root, Vector3(0.284, 0.076, 0.009), label, Finish.CREAM, 0.004)
	Geo.label(root, "240 V    /    C2" if compact else "240 V    /    E4", label + Vector3.BACK * 0.006, 0.032, INK)

# Build the door around an actual opening so racks and fan remain visible.
# The continuous sheet of glass still shares the door's solid collider.
static func door(root: Node3D, spec: Dictionary, compact: bool) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var aperture := Vector2(0.668, 0.132) if compact else Vector2(0.74, 0.368)
	var y := -0.022 if compact else -0.015
	var w := (size.x - aperture.x) * 0.5
	for side: int in [-1, 1]:
		var h := (size.y - aperture.y) * 0.5 - side * y
		Finish.plate(root, Vector3(size.x, h, size.z),
			Vector3(0, side * (size.y - h) * 0.5, 0), Finish.CREAM, 0.009)
		Finish.plate(root, Vector3(w, aperture.y, size.z),
			Vector3(side * (size.x - w) * 0.5, y, 0), Finish.CREAM, 0.009)
		Finish.plate(root, Vector3(aperture.x + 0.05, 0.032, 0.018),
			Vector3(0, y + side * (aperture.y * 0.5 + 0.006), face), Finish.STEEL, 0.008)
		Finish.plate(root, Vector3(0.032, aperture.y - 0.012, 0.015),
			Vector3(side * (aperture.x * 0.5 + 0.006), y, face), Finish.STEEL, 0.008)
		Geo.box(root, Vector3(aperture.x, 0.018, size.z - 0.002), Vector3(0, y + side * (aperture.y * 0.5 - 0.008), 0), Geo.RUBBER)
		Geo.box(root, Vector3(0.018, aperture.y, size.z - 0.004), Vector3(side * (aperture.x * 0.5 - 0.008), y, 0), Geo.RUBBER)
	for bolt: Vector2 in spec.points:
		Finish.plate(root, Vector3(0.08, 0.07, 0.014), Vector3(bolt.x, bolt.y, face - 0.006), Finish.IRON, 0.007)
	var glass := QuadMesh.new()
	glass.size = aperture - Vector2.ONE * 0.021
	if not _glass:
		_glass = StandardMaterial3D.new()
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		_glass.albedo_color = Color("23383f8d")
		_glass.roughness = 0.16
	var pane := Geo.mesh_node(root, glass, Vector3(0, y, face - 0.008), INK, Vector3.ZERO, false)
	pane.material_override = _glass
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grip := Vector3(0, 0.105 if compact else 0.269, face + 0.042)
	for side: int in [-1, 1]:
		Finish.plate(root, Vector3(0.062, 0.052, 0.057), grip + Vector3(side * 0.33, 0, -0.016), Finish.IRON, 0.01)
	Finish.plate(root, Vector3(0.746, 0.036 if compact else 0.048, 0.046), grip, Finish.STEEL, 0.014)

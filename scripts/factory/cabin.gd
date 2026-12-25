extends RefCounted

const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const AMBER := "ffbf72"
const TEAL := "365555"
const CLAY := "b74e32"
const OCHRE := "efab49"

static func build(crawler: Node3D) -> void:
	# All dimensions are local to the deck. Keep the two upgrade bays clear.
	_windscreen(crawler)
	_helm(crawler)
	_berth(crawler)
	_entry(crawler)

static func _windscreen(crawler: Node3D) -> void:
	# Retain the full wall collision, including the glass.
	Geo.solid(crawler, Vector3(6, 3.2, 0.26), Vector3(0, 1.6, 11.87))
	Geo.box(crawler, Vector3(6, 1.13, 0.26), Vector3(0, 0.565, 11.87), Geo.STEEL)
	Geo.box(crawler, Vector3(6, 0.48, 0.26), Vector3(0, 2.96, 11.87), Geo.STEEL)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.31, 0.58, 0.64, 0.12)
	glass.roughness = 0.2
	var pane := Geo.box(crawler, Vector3(4.66, 1.62, 0.022), Vector3(0, 1.92, 11.87), Geo.DARK)
	pane.material_override = glass
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for y in [1.13, 2.72]:
		Geo.box(crawler, Vector3(4.7, 0.09, 0.3), Vector3(0, y, 11.87), Geo.RUBBER)
	for side in [-1, 1]:
		Geo.box(crawler, Vector3(0.7, 1.6, 0.26), Vector3(side * 2.65, 1.92, 11.87), Geo.STEEL)
		Geo.box(crawler, Vector3(0.12, 1.6, 0.3), Vector3(side * 2.3, 1.92, 11.87), Geo.RUBBER)
		Geo.box(crawler, Vector3(0.1, 1.68, 0.26), Vector3(side * 1.06, 1.92, 11.87), Geo.DARK, false, Vector3(0, 0, 12 * side))
		Geo.box(crawler, Vector3(0.98, 0.3, 0.18), Vector3(side * 1.85, 0.68, 12.05), Geo.DARK)
		Geo.box(crawler, Vector3(0.83, 0.18, 0.19), Vector3(side * 1.85, 0.68, 12.06), AMBER, false, Vector3.ZERO, true)
		for i in 4:
			Geo.box(crawler, Vector3(0.035, 0.22, 0.2), Vector3(side * (1.55 + i * 0.2), 0.68, 12.08), Geo.STEEL)
	Geo.label(crawler, "S U N F I N C H     /     01", Vector3(0, 0.66, 12.02), 0.2, Geo.PAINT)

static func _helm(crawler: Node3D) -> void:
	# Standard station target so range, occlusion and input work like the other stations.
	var helm := StaticBody3D.new()
	helm.name = "Dashboard"
	crawler.add_child(helm)
	helm.position = Vector3(0, 1.05, 11.1)
	Geo.hitbox(helm, Vector3(2.42, 2.1, 0.4))
	Finish.plate(helm, Vector3(2.4, 1.02, 0.76), Vector3(0, -0.54, 0.2), Finish.CREAM, 0.065)
	var badge := Geo.group(helm, Vector3(0, -0.49, -0.19), "ConsoleBadge")
	badge.rotation.y = PI
	Sol.badge(badge, Vector3.ZERO, 0.46)
	Geo.box(helm, Vector3(2.44, 0.16, 0.8), Vector3(0, -0.96, 0.2), Geo.RUBBER)
	Geo.box(helm, Vector3(2.56, 0.12, 0.86), Vector3(0, 0.01, 0.18), Geo.DARK)
	Geo.box(helm, Vector3(2.56, 0.025, 0.88), Vector3(0, 0.035, 0.18), Sol.ORANGE)
	Geo.box(helm, Vector3(1.05, 0.69, 0.36), Vector3(0, 0.425, 0.22), Geo.DARK)
	Geo.box(helm, Vector3(1.09, 0.07, 0.41), Vector3(0, 0.79, 0.2), Sol.ORANGE)
	Geo.box(helm, Vector3(0.95, 0.55, 0.03), Vector3(0, 0.435, 0.03), "0a2730", false, Vector3.ZERO, true)
	Geo.label(helm, "P A R K E D", Vector3(0, 0.53, 0.008), 0.16, Geo.LIGHT, 180)
	Geo.label(helm, "FIRST BLOCK", Vector3(0, 0.32, 0.008), 0.081, AMBER, 180)
	# Twin track throttles, pressure dials and tread plates.
	for side in [-1, 1]:
		var x: float = side * 0.75
		Finish.plate(helm, Vector3(0.48, 0.46, 0.3), Vector3(x, 0.29, 0.29), Finish.CREAM, 0.043)
		Geo.drum(helm, 0.182, 0.08, Vector3(x, 0.304, 0.115), Geo.RUBBER, Vector3(90, 0, 0), 24)
		Geo.drum(helm, 0.153, 0.02, Vector3(x, 0.304, 0.078), Geo.PAINT, Vector3(90, 0, 0), 24)
		for i in 11:
			var angle := deg_to_rad(-120.0 + i * 24)
			var pos := Vector3(x + sin(angle) * 0.122, 0.304 + cos(angle) * 0.122, 0.065)
			Geo.box(helm, Vector3(0.012, 0.03, 0.01), pos, CLAY if i > 8 else Geo.DARK, false, Vector3(0, 0, -rad_to_deg(angle)))
		Geo.box(helm, Vector3(0.014, 0.145, 0.01), Vector3(x + side * 0.032, 0.344, 0.057), CLAY, false, Vector3(0, 0, -39 * side))
		Geo.drum(helm, 0.025, 0.025, Vector3(x, 0.304, 0.054), Geo.DARK, Vector3(90, 0, 0))
		Geo.box(helm, Vector3(0.135, 0.036, 0.28), Vector3(x, 0.08, -0.08), Geo.RUBBER)
		Geo.drum(helm, 0.022, 0.32, Vector3(x, 0.22, -0.12), Geo.EDGE, Vector3(-23, 0, 0))
		Geo.drum(helm, 0.055, 0.27, Vector3(x, 0.36, -0.18), CLAY, Vector3(0, 0, 90))
		for i in 6:
			Geo.box(helm, Vector3(0.7, 0.045, 0.05), Vector3(x, -0.32 - i * 0.074, -0.18), Geo.DARK)
	for i in 8:
		Geo.box(helm, Vector3(0.084, 0.034, 0.07), Vector3((i - 3.5) * 0.11, 0.08, -0.085), AMBER if i < 2 else Geo.LIGHT, false, Vector3.ZERO, i < 5)
	_mug(helm, Vector3(-1.11, 0.07, -0.04))
	_plant(helm, Vector3(1.12, 0.07, 0.14))
	Geo.batch_static(helm)

static func _mug(parent: Node3D, base: Vector3) -> void:
	Geo.drum(parent, 0.064, 0.14, base + Vector3.UP * 0.07, Geo.PAINT)
	Geo.drum(parent, 0.068, 0.012, base + Vector3.UP * 0.143, TEAL)
	Geo.drum(parent, 0.058, 0.012, base + Vector3.UP * 0.144, "421e11")
	for y in [0.038, 0.112]:
		Geo.box(parent, Vector3(0.055, 0.015, 0.018), base + Vector3(-0.084, y, 0), Geo.PAINT)
	Geo.box(parent, Vector3(0.015, 0.085, 0.018), base + Vector3(-0.11, 0.075, 0), Geo.PAINT)

static func _plant(parent: Node3D, base: Vector3) -> void:
	Geo.drum(parent, 0.086, 0.155, base + Vector3.UP * 0.078, CLAY, Vector3.ZERO, 12, 1.3)
	Geo.drum(parent, 0.12, 0.04, base + Vector3.UP * 0.158, OCHRE)
	Geo.drum(parent, 0.105, 0.012, base + Vector3.UP * 0.175, Geo.DARK)
	for i in 13:
		var axis := Vector3.UP.rotated(Vector3.FORWARD, 0.11 + 0.084 * i).rotated(Vector3.UP, 2.4 * i)
		var length := 0.29 - i * 0.009
		var pos := base + Vector3.UP * 0.166 + axis * length * 0.5
		var leaf := Geo.drum(parent, 0.042, length, pos, "8cbd65" if i % 2 else "42846a", Vector3.ZERO, 5, 0.035)
		leaf.basis = Basis(Quaternion(Vector3.UP, axis.normalized()))

static func _berth(crawler: Node3D) -> void:
	# Face the aisle. Local +X runs toward the helm, +Z toward the player.
	var bunk := Geo.group(crawler, Vector3(2.16, 0, 4.46), "Sleeper")
	bunk.rotation_degrees.y = -90
	Geo.solid(bunk, Vector3(2.21, 0.8, 1.04), Vector3(0, 0.4, 0))
	Geo.box(bunk, Vector3(2.21, 0.48, 1.04), Vector3(0, 0.24, 0), Geo.DARK)
	for i in 3:
		var x := (i - 1) * 0.727
		Finish.plate(bunk, Vector3(0.69, 0.34, 0.055), Vector3(x, 0.25, 0.524), Finish.CREAM, 0.021)
		Geo.box(bunk, Vector3(0.29, 0.096, 0.024), Vector3(x, 0.287, 0.55), Sol.INK)
		Geo.box(bunk, Vector3(0.24, 0.05, 0.05), Vector3(x, 0.31, 0.578), Finish.STEEL)
	Geo.box(bunk, Vector3(2.26, 0.09, 1.12), Vector3(0, 0.5, 0), "925635")
	Geo.box(bunk, Vector3(2.14, 0.19, 1), Vector3(0, 0.64, 0), Geo.PAINT)
	Geo.box(bunk, Vector3(0.47, 0.145, 0.74), Vector3(0.8, 0.8, -0.02), "edd7a9", false, Vector3(-3, 5, 8))
	Geo.box(bunk, Vector3(1.43, 0.105, 1.04), Vector3(-0.355, 0.775, 0), CLAY)
	Geo.box(bunk, Vector3(1.43, 0.22, 0.045), Vector3(-0.355, 0.714, 0.515), CLAY)
	Geo.box(bunk, Vector3(0.21, 0.122, 1.07), Vector3(0.29, 0.791, 0), OCHRE)
	for x in [-0.84, -0.77, -0.05, 0.02]:
		Geo.box(bunk, Vector3(0.035, 0.01, 1.04), Vector3(x, 0.829, 0), Geo.PAINT)
		Geo.box(bunk, Vector3(0.035, 0.224, 0.01), Vector3(x, 0.714, 0.54), Geo.PAINT)

	Geo.box(bunk, Vector3(2.23, 1.78, 0.09), Vector3(0, 1.6, -0.52), TEAL)
	Geo.box(bunk, Vector3(2.24, 0.07, 0.51), Vector3(0, 2.08, -0.279), "925635", true)
	for i in 7:
		var x := 0.31 + i * 0.1
		var h := 0.235 + 0.033 * (i % 3)
		var color: String = [OCHRE, CLAY, Geo.PAINT, TEAL][i % 4]
		Geo.box(bunk, Vector3(0.091, h, 0.21), Vector3(x, 2.115 + h / 2, -0.2), color)
		Geo.box(bunk, Vector3(0.082, 0.021, 0.008), Vector3(x, 2.18, -0.093), Geo.PAINT)
	Geo.box(bunk, Vector3(1.82, 0.028, 0.04), Vector3(0, 2.037, -0.085), AMBER, false, Vector3.ZERO, true)
	Geo.lamp(bunk, Vector3(0, 1.856, 0.15), "ffb36b", 1.22, 2.35)
	# A pair of clipped prints and a handwritten row of shift tallies.
	_postcard(bunk, -0.61, 6, "557e95", "e79956", "9a513c")
	_postcard(bunk, 0.02, -4, "bb6853", "ffdc8a", "505377")
	for i in 10:
		var x := 0.48 + i * 0.048
		if i % 5 == 4:
			Geo.box(bunk, Vector3(0.22, 0.012, 0.012), Vector3(x - 0.12, 1.52, -0.46), Geo.PAINT, false, Vector3(0, 0, 21))
		else:
			Geo.box(bunk, Vector3(0.013, 0.124, 0.012), Vector3(x, 1.52, -0.46), Geo.PAINT, false, Vector3(0, 0, i % 3 * 5 - 8))
	Geo.label(bunk, "DAYS OUT", Vector3(0.67, 1.69, -0.455), 0.067, Geo.PAINT)
	Geo.batch_static(bunk)
	_runner(crawler, bunk.position.z)

static func _postcard(bunk: Node3D, x: float, tilt: float, sky: String, sun: String, ridge: String) -> void:
	var card := Geo.group(bunk, Vector3(x, 1.53, -0.46), "Postcard")
	card.rotation_degrees.z = tilt
	Geo.box(card, Vector3(0.53, 0.43, 0.014), Vector3.ZERO, Geo.PAINT)
	Geo.box(card, Vector3(0.49, 0.34, 0.012), Vector3(0, 0.025, 0.01), sky)
	Geo.drum(card, 0.083, 0.008, Vector3(-0.09, 0.088, 0.018), sun, Vector3(90, 0, 0), 24)
	for i in 17:
		var h := 0.129 + 0.069 * sin(i * 0.5 + tilt) + 0.023 * cos(i * 1.7)
		Geo.box(card, Vector3(0.029, h, 0.009), Vector3((i - 8) * 0.0287, h / 2 - 0.143, 0.024), ridge)
	Geo.box(card, Vector3(0.484, 0.055, 0.008), Vector3(0, -0.116, 0.031), Geo.DARK)
	Geo.box(card, Vector3(0.155, 0.067, 0.012), Vector3(0.01, 0.215, 0.014), "d9ae77", false, Vector3(0, 0, 3))
	Geo.batch_static(card)

static func _runner(crawler: Node3D, rug: float) -> void:
	Geo.box(crawler, Vector3(2.58, 0.012, 1.84), Vector3(0, 0.013, rug), TEAL)
	for side in [-1, 1]:
		Geo.box(crawler, Vector3(0.084, 0.006, 1.84), Vector3(1.18 * side, 0.02, rug), CLAY)
		for i in 3:
			Geo.box(crawler, Vector3(2.57, 0.007, 0.037), Vector3(0, 0.023, rug + side * (0.67 + i * 0.084)), OCHRE if i == 1 else Geo.PAINT)
		for i in range(-4, 5):
			Geo.box(crawler, Vector3(0.045, 0.006, 0.3), Vector3(i * 0.239, 0.021, rug), CLAY if i % 2 else OCHRE, false, Vector3(0, 46 * side, 0))
	Geo.box(crawler, Vector3(0.64, 0.154, 0.24), Vector3(1.97, 0.077, rug - 1.27), Geo.RUBBER)
	for i in 10:
		Geo.box(crawler, Vector3(0.028, 0.075, 0.22), Vector3(1.7 + i * 0.06, 0.188, rug - 1.27), "be894e")

static func _entry(crawler: Node3D) -> void:
	# The back of the nameplate faces players carrying a load up the ramp.
	Finish.plate(crawler, Vector3(3.04, 0.34, 0.081), Vector3(0, 2.77, 0.32), Finish.CREAM, 0.035)
	Geo.label(crawler, "S U N F I N C H", Vector3(0, 2.77, 0.367), 0.15, Sol.INK)
	Geo.label(crawler, "02  SMELTER", Vector3(0.58, 2.77, 0.272), 0.163, Sol.INK, 180)
	Geo.label(crawler, "WORKBENCH", Vector3(-0.77, 2.77, 0.272), 0.163, Sol.INK, 180)
	Geo.box(crawler, Vector3(0.018, 0.2, 0.012), Vector3(-0.117, 2.77, 0.273), Sol.ORANGE)
	for side in [-1, 1]:
		Geo.box(crawler, Vector3(0.048, 0.1, 0.046), Vector3(1.24 * side, 2.975, 0.3), Geo.DARK)
		Geo.box(crawler, Vector3(0.051, 0.305, 0.084), Vector3(1.476 * side, 2.77, 0.32), AMBER, false, Vector3.ZERO, true)
		Geo.box(crawler, Vector3(0.046, 0.14, 0.012), Vector3(1.323, 2.77 + side * 0.045, 0.272), Sol.ORANGE, false, Vector3(0, 0, side * 45))

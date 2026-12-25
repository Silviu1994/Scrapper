extends RefCounted

const MOTOR := preload("res://scripts/factory/motor_art.gd")
const STEEL := "899899"
const LINER := "243237"
const AMBER := "e69b39"

# The seat positions are also the landing points for the screw animation.
# Ownership stays with the current Workbench job. Its UI sets visibility.
static func build(parent: Node3D) -> Node3D:
	var tray := Geo.group(parent, Vector3.ZERO, "ScrewTray")
	var pan := Geo.group(tray, Vector3.ZERO, "Pan")
	Geo.box(pan, Vector3(0.134, 0.008, 0.287), Vector3(0, 0.004, 0), Geo.RUBBER)
	Geo.box(pan, Vector3(0.137, 0.023, 0.29), Vector3(0, 0.0195, 0), Geo.STEEL)
	Geo.box(pan, Vector3(0.121, 0.003, 0.274), Vector3(0, 0.0325, 0), LINER)
	for side: int in [-1, 1]:
		Geo.box(pan, Vector3(0.008, 0.011, 0.29), Vector3(0.0645 * side, 0.0365, 0), STEEL)
		Geo.box(pan, Vector3(0.121, 0.011, 0.008), Vector3(0, 0.0365, 0.141 * side), STEEL)
		Geo.box(pan, Vector3(0.003, 0.013, 0.089), Vector3(0.067 * side, 0.021, 0), AMBER)
	Geo.box(pan, Vector3(0.117, 0.005, 0.032), Vector3(0, 0.0365, 0.119), AMBER)
	var plate := Geo.label(pan, "SCREWS", Vector3(0, 0.04, 0.119), 0.021, "151e21")
	plate.rotation_degrees.x = -90
	for i in 4:
		var z := -0.105 + 0.059 * i
		var center := Vector3(0.012, 0, z)
		# The inset magnet and central bore remain visible in empty slots.
		Geo.drum(pan, 0.027, 0.003, center + Vector3.UP * 0.0355, STEEL, Vector3.ZERO, 24)
		Geo.drum(pan, 0.023, 0.002, center + Vector3.UP * 0.037, Geo.STEEL, Vector3.ZERO, 24)
		Geo.drum(pan, 0.011, 0.002, center + Vector3.UP * 0.038, "10191c", Vector3.ZERO, 16)
		var marker := Geo.label(pan, str(i + 1), Vector3(-0.037, 0.035, z), 0.022, "f1e4c4")
		marker.rotation_degrees.x = -90
		var screw := Geo.group(tray, center + Vector3.UP * 0.032, "s%d" % i)
		MOTOR._screw(screw)
		screw.rotation_degrees.y = 17 + 29 * i
		screw.hide()
	Geo.batch_static(pan)
	return tray

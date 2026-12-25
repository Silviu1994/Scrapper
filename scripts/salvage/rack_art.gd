extends RefCounted

const ZINC := "a9b5b9"
const STEEL := "64777e"
const TEAL := "246762"
const SETBACK := BuildingModules.POST + 0.01

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.kind:
		"rack_side":
			_side(root)
		"bracket":
			_bracket(root)
		"shelf":
			_tray(root, spec.size)

static func _side(root: Node3D) -> void:
	for end: float in [-1.0, 1.0]:
		# Folded channels open towards the braces. Leave real slots in
		# the face sheet. ScrapComponent batches the repeated steelwork.
		var face := end * 0.297
		for side: float in [-1.0, 1.0]:
			Geo.box(root, Vector3(0.012, 1.94, 0.006), Vector3(side * 0.012, 0, face), ZINC)
			Geo.box(root, Vector3(0.005, 1.94, 0.034), Vector3(side * 0.0155, 0, end * 0.277), ZINC)
		for row: int in 19:
			Geo.box(root, Vector3(0.012, 0.076, 0.006), Vector3(0, (row - 9) * 0.1, face), ZINC)
		for top: float in [-1.0, 1.0]:
			Geo.box(root, Vector3(0.012, 0.008, 0.006), Vector3(0, top * 0.966, face), ZINC)
		Geo.box(root, Vector3(0.04, 0.03, 0.05), Vector3(0, -0.985, end * 0.275), TEAL)
		Geo.box(root, Vector3(0.04, 0.03, 0.04), Vector3(0, 0.985, end * 0.28), STEEL)
		Geo.box(root, Vector3(0.024, 0.024, 0.56), Vector3(0, end * 0.94, 0), STEEL)
	# The four diagonals meet inside the channels at alternating ends.
	var rise := 0.47
	var span := 0.55
	var length := Vector2(rise, span).length()
	var angle := rad_to_deg(atan2(rise, span))
	for row: int in 4:
		var center := Vector3(0, (row - 1.5) * rise, 0)
		Geo.box(root, Vector3(0.014, 0.024, length), center, STEEL, false, Vector3(angle, 0, 0))
		angle = -angle

static func _bracket(root: Node3D) -> void:
	# Wall flange, supporting arm, diagonal gusset and front bolt seat.
	Geo.box(root, Vector3(0.05, 0.10, 0.016), Vector3(0, 0, -0.292 - SETBACK), STEEL)
	Geo.box(root, Vector3(0.044, 0.066, SETBACK), Vector3(0, 0.017, -0.292 - SETBACK * 0.5), STEEL)
	Geo.box(root, Vector3(0.044, 0.028, 0.568), Vector3(0, 0.036, 0), ZINC)
	Geo.box(root, Vector3(0.018, 0.016, 0.24), Vector3(0, -0.008, -0.17), STEEL, false, Vector3(-15, 0, 0))
	Geo.box(root, Vector3(0.05, 0.10, 0.016), Vector3(0, 0, 0.292), TEAL)

static func _tray(root: Node3D, size: Vector3) -> void:
	# Fold the edges down to keep the entire upper plane usable.
	var lip := size.y - 0.012
	Geo.box(root, Vector3(size.x, 0.012, size.z), Vector3(0, lip * 0.5, 0), ZINC)
	var face := size.z * 0.5 - 0.008
	Geo.box(root, Vector3(size.x, lip, 0.016), Vector3(0, -0.006, -face), ZINC)
	# Flush inset between the two front mounting areas.
	Geo.box(root, Vector3(size.x - 0.32, lip - 0.012, 0.016), Vector3(0, 0, face), ZINC)
	Geo.box(root, Vector3(size.x - 0.32, 0.012, 0.016), Vector3(0, -size.y * 0.5 + 0.006, face), TEAL)
	for side: float in [-1.0, 1.0]:
		var edge := side * (size.x * 0.5 - 0.008)
		var seat := side * (size.x * 0.5 - 0.08)
		var hem := Vector3(0, -size.y * 0.5 + 0.004, side * (face - 0.02))
		Geo.box(root, Vector3(0.016, lip, size.z - 0.032), Vector3(edge, -0.006, 0), STEEL)
		Geo.box(root, Vector3(0.16, lip, 0.016), Vector3(seat, -0.006, face), ZINC)
		Geo.box(root, Vector3(size.x - 0.032, 0.008, 0.024), hem, STEEL)

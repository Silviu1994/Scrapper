extends RefCounted

# Tailgates face the factory (-Z). The orange box sits proud of the rear
# crossmember so the same standing approach reaches all three service bolts.
const PAINT := ["aa4930", "386985", "cb902d"]
const TANK_AXIS := Vector3(90, 0, 0)
const GLASS := "193645"

static func center(i: int) -> Vector3:
	return Vector3(-9 - 7 * i, 0, -3)

static func build(manager: SalvageManager) -> void:
	var battery := manager.site.plate.duplicate() as PartDefinition
	battery.size = Vector3(1.34, 0.94, 0.22)
	battery.paint = "ed7829"
	for i in PAINT.size():
		var number := "%02d" % (i + 1)
		var origin := center(i)
		var paint: String = PAINT[i]
		var box := manager.mount("Battery" + number, battery, origin + Vector3(0, 1.41, -2.51), 180)
		for side: int in [-1, 1]:
			Geo.label(box, "+" if side == 1 else "−", Vector3(0.35 * side, 0.14, 0.12), 0.19, Geo.PAINT)

		var bed_name: String = ["Pickup bed", "Van body", "Water tank"][i]
		var bed := manager.structure("CarBed" + number, bed_name, [box.part_id])
		bed.position = origin
		_cargo(bed, paint, i)
		var cab := manager.structure("CarCab" + number, "Driver cab")
		cab.position = origin
		_cab(cab, paint, i)
		var cradle := manager.structure("CarHood" + number, "Engine cradle")
		cradle.position = origin
		_cradle(cradle, paint)

		# A grounded skid keeps the chassis supported if the wheels go first.
		var needs: Array[String] = [bed.part_id, cab.part_id, cradle.part_id]
		var frame := manager.structure("CarFrame" + number, "Chassis", needs)
		frame.position = origin
		_frame(frame)

static func _frame(part: SalvagePart) -> void:
	Geo.box(part, Vector3(1.46, 0.42, 2.45), Vector3(0, 0.21, 0), Geo.RUBBER)
	Geo.box(part, Vector3(1.84, 0.66, 4.65), Vector3(0, 0.75, 0), Geo.DARK)
	Geo.box(part, Vector3(2.51, 0.09, 4.8), Vector3(0, 1.125, 0), Geo.STEEL)
	for side: int in [-1, 1]:
		Geo.box(part, Vector3(2.52, 0.25, 0.28), Vector3(0, 0.71, side * 2.43), Geo.STEEL)
		Geo.box(part, Vector3(0.5, 0.11, 1.7), Vector3(side * 1.11, 0.54, 0), Geo.STEEL)
		Geo.box(part, Vector3(0.18, 0.45, 1.52), Vector3(side * 1.02, 0.85, 0), Geo.DARK)
		for end: int in [-1, 1]:
			Geo.drum(part, 0.168, 0.19, Vector3(0.99 * side, 0.55, 1.55 * end), Geo.STEEL, Vector3(0, 0, 90))
			Geo.box(part, Vector3(0.23, 0.28, 0.35), Vector3(0.76 * side, 0.72, 2.43 * end), Geo.RUBBER)

static func _cab(part: SalvagePart, paint: String, variant: int) -> void:
	var top := 2.85 if variant == 1 else 2.62
	var window := top - 1.84
	var mid := 1.84 + window * 0.5
	# Keep the sides hollow so taking a door also clears the collision there.
	Geo.box(part, Vector3(2.45, 0.08, 1.78), Vector3(0, 1.21, 0.39), paint)
	Geo.box(part, Vector3(2.44, 0.59, 0.16), Vector3(0, 1.545, -0.42), paint)
	Geo.box(part, Vector3(2.23, window, 0.07), Vector3(0, mid, -0.42), GLASS)
	Geo.box(part, Vector3(2.43, 0.59, 0.36), Vector3(0, 1.545, 1.1), paint)
	Geo.box(part, Vector3(2.14, 0.185, 0.32), Vector3(0, 1.76, 0.849), Geo.DARK)
	Geo.drum(part, 0.05, 0.29, Vector3(0.535, 1.76, 0.58), Geo.STEEL, Vector3(105, 0, 0))
	Geo.drum(part, 0.205, 0.05, Vector3(0.535, 1.8, 0.45), Geo.RUBBER, Vector3(105, 0, 0), 16)
	var slope := tan(deg_to_rad(13.0)) * window * 0.5
	Geo.box(part, Vector3(2.30, window, 0.24), Vector3(0, mid, 1.13 - slope), GLASS, false, Vector3(-13, 0, 0))
	Geo.box(part, Vector3(2.47, 0.13, 1.87 - 2 * slope), Vector3(0, top, 0.43 - slope), Geo.PAINT)
	for side: int in [-1, 1]:
		Geo.box(part, Vector3(0.13, window, 0.16), Vector3(1.15 * side, mid, -0.42), paint)
		Geo.box(part, Vector3(0.13, window, 0.22), Vector3(1.15 * side, mid, 1.13 - slope), paint, false, Vector3(-13, 0, 0))
		if variant == 1:
			Geo.box(part, Vector3(0.14, 0.24, 1.3), Vector3(1.15 * side, 2.675, 0.31), paint)
		var x := 0.535 * side
		Geo.box(part, Vector3(0.58, 0.15, 0.51), Vector3(x, 1.325, 0.109), Geo.STEEL)
		Geo.box(part, Vector3(0.72, 0.14, 0.65), Vector3(x, 1.47, 0.095), "715136")
		Geo.box(part, Vector3(0.72, 0.59, 0.15), Vector3(x, 1.748, -0.19), "715136", false, Vector3(-9, 0, 0))
		Geo.box(part, Vector3(0.42, 0.23, 0.18), Vector3(x, 2.135, -0.233), Geo.DARK)
		if variant == 2:
			Geo.drum(part, 0.12, 0.21, Vector3(0.83 * side, top + 0.16, 0.54), Geo.ORANGE)

static func _cradle(part: SalvagePart, paint: String) -> void:
	Geo.box(part, Vector3(2.24, 0.09, 1.07), Vector3(0, 1.215, 1.815), Geo.STEEL)
	# The firewall stays with the bay when the cab comes away first.
	Geo.box(part, Vector3(2.24, 0.57, 0.04), Vector3(0, 1.545, 1.305), paint)
	Geo.box(part, Vector3(2.42, 0.08, 0.1), Vector3(0, 1.21, 2.4), paint)
	for side: int in [-1, 1]:
		for z: float in [1.375, 2.255]:
			Geo.box(part, Vector3(0.1, 0.57, 0.19), Vector3(1.07 * side, 1.545, z), Geo.DARK)

static func _cargo(part: SalvagePart, paint: String, variant: int) -> void:
	Geo.box(part, Vector3(2.45, 0.18, 1.90), Vector3(0, 1.26, -1.45), paint)
	Geo.box(part, Vector3(2.45, 0.58, 0.15), Vector3(0, 1.64, -2.325), paint)
	for side: int in [-1, 1]:
		Geo.box(part, Vector3(0.41, 0.51, 0.07), Vector3(side * 0.95, 1.59, -2.4), Geo.DARK)
		Geo.box(part, Vector3(0.29, 0.21, 0.08), Vector3(side * 0.95, 1.68, -2.42), "de4021")
		Geo.box(part, Vector3(0.29, 0.1, 0.08), Vector3(side * 0.95, 1.47, -2.42), "edb95e")
	match variant:
		0:
			for side: int in [-1, 1]:
				Geo.box(part, Vector3(0.14, 0.58, 1.75), Vector3(1.155 * side, 1.64, -1.375), paint)
				Geo.box(part, Vector3(0.17, 0.07, 1.90), Vector3(1.155 * side, 1.94, -1.45), Geo.STEEL)
			for i in 7:
				Geo.box(part, Vector3(0.09, 0.06, 1.74), Vector3(0.31 * (i - 3), 1.35, -1.38), Geo.DARK)
		1:
			Geo.box(part, Vector3(2.44, 1.64, 1.75), Vector3(0, 2.17, -1.375), paint)
			Geo.box(part, Vector3(2.49, 0.12, 1.93), Vector3(0, 3.04, -1.45), Geo.PAINT)
			for side: int in [-1, 1]:
				Geo.box(part, Vector3(1.19, 1.06, 0.15), Vector3(side * 0.61, 2.46, -2.325), paint)
				Geo.box(part, Vector3(0.91, 0.53, 0.05), Vector3(side * 0.61, 2.55, -2.4), GLASS)
				Geo.box(part, Vector3(0.08, 0.19, 0.08), Vector3(side * 0.14, 2.11, -2.4), Geo.DARK)
				Geo.box(part, Vector3(0.05, 0.28, 1.81), Vector3(side * 1.22, 2.34, -1.39), Geo.PAINT)
		2:
			Geo.box(part, Vector3(1.47, 0.35, 1.65), Vector3(0, 1.51, -1.37), Geo.STEEL)
			Geo.drum(part, 0.85, 1.65, Vector3(0, 2.24, -1.37), Geo.PAINT, TANK_AXIS, 20)
			for z: float in [-0.8, -1.94]:
				Geo.drum(part, 0.89, 0.13, Vector3(0, 2.24, z), paint, TANK_AXIS, 20)
			Geo.drum(part, 0.28, 0.18, Vector3(0, 3.11, -1.37), Geo.STEEL)
			Geo.drum(part, 0.22, 0.21, Vector3(0, 2.24, -2.28), paint, TANK_AXIS)

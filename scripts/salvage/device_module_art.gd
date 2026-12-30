extends RefCounted

const BreakerBank := preload("res://scripts/salvage/breaker_bank_art.gd")
const AXIS := Vector3(90, 0, 0)
const Sol := preload("res://scripts/salvage/sol_component.gd")
const INK := "172732"
const ALLOY := "9cb3b8"
const Drives := preload("res://scripts/salvage/sol_drive_art.gd")
const Electronics := preload("res://scripts/salvage/sol_electronics.gd")
const WasherDrive := preload("res://scripts/salvage/washer_drive_art.gd")
const DryerAir := preload("res://scripts/salvage/dryer_air_art.gd")
const DRUM_EAR_DEPTH := 0.05

# Steel angles standing on the frame posts, just inside the rim of a lid.
static func lid_tabs(root: Node3D, spec: Dictionary) -> void:
	for tab: Dictionary in spec.get("lid_tabs", []):
		var out: Vector3 = tab.out
		var height: float = tab.height - 0.008
		Geo.box(root, Vector3(0.04, height, 0.003), tab.rim - out * 0.008, Geo.rust(ALLOY, true))
		Geo.box(root, Vector3(0.04, 0.003, 0.11), tab.rim - out * 0.0615 + Vector3.DOWN * height * 0.5, Geo.rust(ALLOY, true))
		Geo.drum(root, 0.007, 0.001, tab.rim - out * 0.0062, INK, AXIS, 12)

# The steel channels and empty threaded holes live on the frame. The same
# local pattern locates the feet of each module and the removable heads.
static func brackets(root: Node3D, spec: Dictionary) -> void:
	lid_tabs(root, spec)
	if spec.map_symbol == "microwave":
		# One channel across the full width of the service tray.
		Geo.box(root, Vector3(0.96, 0.022, 0.042), Vector3(0, 0.20, 0), Geo.rust(Geo.STEEL, true))
	for mount: Dictionary in spec.brackets:
		var pose: Transform3D = mount.pose
		# Horizontal boards sit above the working compartment on a steel tray
		# welded to the side frames. Keep the two fastener heads exposed above it.
		if mount.module == "motherboard" and pose.basis.z.y > 0.9:
			var width := 0.89 if spec.map_symbol not in ["microwave", "countertop_oven"] else 0.94
			Geo.box(root, Vector3(width, 0.018, 0.25), Vector3(0, pose.origin.y - 0.009, pose.origin.z), Geo.rust(Geo.STEEL, true))
			for pt: Vector2 in mount.points:
				var at := pose * Vector3(pt.x, pt.y, 0)
				Geo.drum(root, 0.022, 0.016, at - pose.basis.z * 0.005, Geo.rust(ALLOY, true), Vector3.ZERO, 12)
				Geo.drum(root, 0.009, 0.003, at + pose.basis.z * 0.003, INK, Vector3.ZERO, 12)
			continue
		var rows: Array[float] = []
		for pt: Vector2 in mount.points:
			var at := pose * Vector3(pt.x, pt.y, 0)
			var axis := Vector3.ZERO if absf(pose.basis.z.y) > 0.9 else AXIS
			Geo.drum(root, 0.022, 0.016, at - pose.basis.z * 0.005, Geo.rust(ALLOY, true), axis, 12)
			Geo.drum(root, 0.009, 0.003, at + pose.basis.z * 0.003, INK, axis, 12)
			if mount.module == "drum":
				# Weld each threaded seat to its adjacent post. Leave the bore open.
				var post_x := signf(pt.x) * 0.345
				var end_x := at.x - signf(pt.x) * 0.026
				Geo.box(root, Vector3(absf(post_x - end_x), 0.052, 0.03),
					Vector3((post_x + end_x) * 0.5, at.y, at.z - 0.017), Geo.STEEL)
				continue
			if not rows.has(pt.y):
				rows.append(pt.y)
		for y in rows:
			var mid := pose * Vector3(0, y, -0.02)
			if spec.map_symbol in ["oven", "countertop_oven"]:
				# Both service rails span the oven's side frames.
				Geo.box(root, Vector3(0.9, 0.036, 0.02), mid, Geo.rust(Geo.STEEL, true))
			elif spec.map_symbol in ["washer", "dryer"]:
				if mount.module == "heating_element" and pose.basis.z.y > 0.9:
					# Support the upright cartridge from below on the rear posts.
					Geo.box(root, Vector3(0.89, 0.026, 0.048), mid, Geo.rust(Geo.STEEL, true))
					for side: int in [-1, 1]:
						Geo.box(root, Vector3(0.028, 0.026, 0.08), Vector3(side * 0.444, mid.y, -0.393), Geo.rust(ALLOY, true))
					continue
				if mount.module == "motherboard":
					# Suspend the pair of tabs from the rim so both upper
					# drum bolts stay clear when the control panel comes off.
					for pt: Vector2 in mount.points:
						var x := pose.origin.x + pt.x
						Geo.box(root, Vector3(0.035, 0.115, 0.015), Vector3(x, 0.87, mid.z), Geo.rust(Geo.STEEL, true))
						Geo.box(root, Vector3(0.035, 0.02, 0.418 - mid.z),
							Vector3(x, 0.915, (0.418 + mid.z) * 0.5), ALLOY)
					continue
				Geo.box(root, Vector3(0.89, 0.036, 0.02), Vector3(0, mid.y, mid.z), Geo.rust(Geo.STEEL, true))
				for side: int in [-1, 1]:
					var anchor := -0.427 if mid.z < 0 else 0.418
					Geo.box(root, Vector3(0.03, 0.036, absf(anchor - mid.z)),
						Vector3(side * 0.444, mid.y, (anchor + mid.z) * 0.5), ALLOY)
			elif mid.y > 0.22:
				for pt: Vector2 in mount.points:
					var x := pose.origin.x + pt.x
					Geo.box(root, Vector3(0.028, mid.y - 0.19, 0.028), Vector3(x, (mid.y + 0.21) / 2, mid.z), Geo.rust(ALLOY, true))

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var symbol: String = spec.get("map_symbol", "")
	var laundry := symbol in ["washer", "dryer"]
	match spec.module:
		"breaker_bank":
			BreakerBank.build(root, size)
		"motherboard", "transformer", "magnetron":
			Electronics.build(root, spec)
		"drum":
			if laundry:
				WasherDrive.drum(root, size, spec.drive_offset, symbol == "dryer")
			else:
				_drum(root, size, face)
		"motor", "pump", "generic_pump", "compressor", "heat_pump", "gas_burner":
			Drives.build(root, spec)
			if laundry and spec.module == "motor":
				WasherDrive.motor(root)
		"piston_compressor_head":
			preload("res://scripts/salvage/piston_compressor_head_art.gd").build(root, spec)
			return
		"centrifugal_pump":
			# A kept one. On its appliance the appliance's own art draws the same casting.
			preload("res://scripts/salvage/water_pump_art.gd").build(root, spec.merged({"key": "pump_body"}, true))
			return
		"heating_element":
			_heating_element(root, size, face)
			if symbol == "washer":
				WasherDrive.heater(root)
			elif symbol == "dryer":
				DryerAir.heater(root, size)
	# The end collar replaces the standard 3 mm backing washer. The bore
	# stays visible when the head comes off and the part goes on a shelf.
	var board: bool = spec.kind == "board"
	var depth := DRUM_EAR_DEPTH if spec.module == "drum" else size.z
	var radius := 0.018 if board else 0.025
	for index in spec.points.size():
		var pt: Vector2 = spec.points[index]
		var p := Vector3(pt.x, pt.y, face)
		# The collars cover the sleeve ends. Recess the sleeve and keep the rear
		# collar's face clear of the housing instead of drawing two caps in one plane.
		var sleeve := Geo.drum(root, radius * 0.84, depth - 0.012, p - Vector3.BACK * depth * 0.5, Sol.IRON, AXIS, 24)
		sleeve.name = "MountSleeve%d" % index
		Geo.drum(root, radius, 0.012, p - Vector3.BACK * 0.004, Sol.BRASS if board else Sol.STEEL, AXIS, 24)
		Geo.drum(root, radius * 0.46, 0.002, p + Vector3.BACK * 0.002, Sol.INK, AXIS, 24)
		if depth > 0.08:
			var collar := Geo.drum(root, radius, 0.012, p - Vector3.BACK * (depth - 0.004), Sol.STEEL, AXIS, 24)
			collar.name = "RearMountCollar%d" % index
			Geo.drum(root, radius * 0.9, 0.005, p - Vector3.BACK * 0.016, Sol.ORANGE, AXIS, 24)

static func _drum(root: Node3D, size: Vector3, face: float) -> void:
	Sol.cylinder(root, 0.30, 0.034, Vector3(0, 0, -face + 0.018), Sol.IRON, AXIS, 64)
	Geo.drum(root, 0.28, size.z - 0.038, Vector3.ZERO, Geo.rust(ALLOY, true), AXIS, 40)
	Geo.drum(root, 0.30, 0.034, Vector3(0, 0, face - 0.018), Geo.rust(Geo.STEEL, true), AXIS, 40)
	# Short radial tabs join the bolt ears to the front rim.
	for i in 4:
		var angle := 45.0 + i * 90
		var radial := Vector3.RIGHT.rotated(Vector3.BACK, deg_to_rad(angle))
		Geo.box(root, Vector3(0.064, 0.044, 0.032), radial * 0.316 + Vector3.BACK * (face - 0.018),
			ALLOY, false, Vector3(0, 0, angle))
	Geo.drum(root, 0.226, 0.006, Vector3(0, 0, face), INK, AXIS, 40)
	Geo.drum(root, 0.197, 0.008, Vector3(0, 0, face), Geo.rust(Geo.EDGE, true), AXIS, 40)
	for i in 24:
		var radial := Vector3.UP.rotated(Vector3.BACK, i * TAU / 24)
		for radius: float in [0.115, 0.162]:
			Geo.drum(root, 0.009, 0.003, radial * radius + Vector3.BACK * (face + 0.004), INK, AXIS, 8)
		if i % 3 == 0:
			Geo.box(root, Vector3(0.026, 0.013, 0.52), radial * 0.28, Geo.rust(Geo.EDGE, true), false, Vector3(0, 0, i * 15))
	Geo.drum(root, 0.06, 0.015, Vector3(0, 0, face), Geo.rust(ALLOY, true), AXIS, 16)

static func _heating_element(root: Node3D, size: Vector3, face: float) -> void:
	var z := face - 0.022
	var backplate := Sol.plate(root, Vector3(size.x, size.y, 0.024), Vector3(0, 0, -face + 0.012), Sol.IRON, 0.007)
	backplate.name = "HeaterBackplate"
	Sol.plate(root, Vector3(0.36, 0.131, 0.018), Vector3(0, 0, -face + 0.027), Sol.STEEL, 0.007)
	for i in 15:
		var x := (i - 7) * 0.021
		Geo.box(root, Vector3(0.01, 0.114, 0.006), Vector3(x, 0, -face + 0.037), Geo.rust(ALLOY, true))
	# The folded rails and ceramic blocks seat against the inside of the
	# backplate. Their forward ends stay in their original positions.
	var seat := -face + 0.024
	for side: int in [-1, 1]:
		var y := 0.046 * side
		var x := -side * 0.15
		var rail := Sol.plate(root, Vector3(0.49, 0.014, face - 0.02 - seat),
			Vector3(0, side * 0.068, (seat + face - 0.02) * 0.5), Sol.STEEL, 0.005)
		rail.name = "HeaterRail%d" % side
		var insulator := Sol.plate(root, Vector3(0.064, 0.135, face - 0.01 - seat),
			Vector3(side * 0.2, 0, (seat + face - 0.01) * 0.5), Sol.CREAM, 0.007)
		insulator.name = "HeaterInsulator%d" % side
		Geo.box(root, Vector3(0.064, 0.009, 0.004), Vector3(side * 0.2, -0.047, face - 0.009), Sol.ORANGE)
		# A ceramic insulator with crimp collars leads into each copper pass.
		Geo.drum(root, 0.013, size.z - 0.022, Vector3(x, y, -0.007), Sol.BRASS, AXIS, 24)
		for i in 4:
			Geo.drum(root, 0.017, 0.014, Vector3(x, y, z - 0.018 - i * 0.018), "eadaba", AXIS, 24)
		Geo.drum(root, 0.014, 0.024, Vector3(x, y, z), Sol.COPPER, AXIS, 24)
		Geo.drum(root, 0.009, 0.007, Vector3(x, y, z + 0.013), Sol.INK, AXIS, 16)
		for bar in [-1, 1]:
			Geo.box(root, Vector3(0.014, 0.012, 0.167), Vector3(bar * 0.073, y, -0.006), Geo.rust(Sol.IRON, true))
			Geo.drum(root, 0.013, 0.017, Vector3(bar * 0.073, y, z), "eadaba", Vector3(0, 0, 90), 20)
			Geo.box(root, Vector3(0.015, 0.018, 0.028), Vector3(bar * 0.073, y, z - 0.017), "eadaba")
	Geo.mesh_node(root, _coil(), Vector3(0, 0, z), Sol.COPPER, Vector3.ZERO, false)
	Sol.tag(root, Vector3(-0.2, 0.042, face - 0.01), 0.052, "H3")

# Sweep a circular cross section through two opposite half-turns. Tangents
# at both ends of each return are parallel to the adjacent straight runs.
static func _coil() -> ArrayMesh:
	var tube := SurfaceTool.new()
	tube.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path: Array[Vector3] = [Vector3(-0.15, 0.046, 0)]
	for side in [1, -1]:
		for i in 17:
			var a := PI * i / 16.0
			path.append(Vector3(side * (0.11 + 0.023 * sin(a)), side * 0.023 + 0.023 * cos(a), -a if side == 1 else a - PI))
	path.append(Vector3(0.15, -0.046, 0))
	for i in path.size():
		var p := path[i]
		var up := Vector3.UP.rotated(Vector3.BACK, p.z)
		for j in 17:
			var a := TAU * j / 16.0
			var normal := up * cos(a) + Vector3.BACK * sin(a)
			tube.set_normal(normal)
			tube.set_uv(Vector2(float(i) / path.size(), j / 16.0))
			tube.add_vertex(Vector3(p.x, p.y, 0) + normal * 0.009)
			if i and j:
				var end := i * 17 + j
				for index: int in [end - 18, end - 1, end, end - 18, end, end - 17]:
					tube.add_index(index)
	return tube.commit()

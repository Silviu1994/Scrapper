extends RefCounted

# A welded cage, service brackets and ventilated footplate come away together.
# Dimensions below are measured up from the floor of the refrigerator.
const STEEL := "49413b"
const SATIN := "b4a28d"
const AXIS := Vector3(90, 0, 0)
const ACROSS := Vector3(0, 0, 90)
static var _finishes: Dictionary[Array, StandardMaterial3D] = {}

static func finish(tint: String, metallic: float, roughness: float) -> StandardMaterial3D:
	var key := [tint, metallic, roughness]
	if not _finishes.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		mat.metallic = metallic
		mat.roughness = roughness
		_finishes[key] = mat
	return _finishes[key]

static func _steel(root: Node3D, size: Vector3, pos: Vector3, radius := 0.006) -> MeshInstance3D:
	var piece := Geo.rounded_box(root, size, pos, STEEL, radius)
	piece.material_override = Geo.rust_material(STEEL, true)
	return piece

static func _hole(root: Node3D, at: Vector3, axis := AXIS, radius := 0.009) -> void:
	var seat := Geo.drum(root, radius * 1.34, 0.002, at, SATIN, axis)
	seat.material_override = Geo.rust_material("8a7969", true)
	Geo.drum(root, radius, 0.003, at, Geo.RUBBER, axis).material_override = finish("181310", 0, 0.8)

static func build(root: Node3D, spec: Dictionary) -> Node3D:
	var cage := Geo.group(root, Vector3.DOWN * spec.size.y * 0.5, "Chassis")
	_base(cage)
	_posts(cage)
	_mounts(root, cage, spec)
	return cage

static func _base(root: Node3D) -> void:
	# Leave the rear well clear under the pressure vessel, which reaches y = 0.10.
	_steel(root, Vector3(0.934, 0.05, 0.888), Vector3(0, 0.063, -0.024), 0.013)
	_steel(root, Vector3(0.85, 0.008, 0.78), Vector3(0, 0.09, -0.021), 0.004)
	_steel(root, Vector3(0.932, 0.049, 0.057), Vector3(0, 0.109, -0.44))
	for side: int in [-1, 1]:
		_steel(root, Vector3(0.06, 0.091, 0.874), Vector3(side * 0.44, 0.088, -0.018), 0.009)
		_steel(root, Vector3(0.038, 0.05, 0.39), Vector3(side * 0.365, 0.116, 0.185))
		for z: float in [-0.411, 0.422]:
			var foot := Vector3(side * 0.412, 0.019, z)
			Geo.drum(root, 0.044, 0.039, foot, Geo.RUBBER, Vector3.ZERO, 24, 1.08)
			Geo.drum(root, 0.049, 0.013, foot + Vector3.UP * 0.014, STEEL).material_override = Geo.rust_material(STEEL, true)
	# Behind the grille the casting drops away below the two low liner washers.
	_steel(root, Vector3(0.938, 0.094, 0.055), Vector3(0, 0.086, 0.399), 0.008)
	var grille := _steel(root, Vector3(0.993, 0.101, 0.074), Vector3(0, 0.0895, 0.459), 0.020)
	grille.name = "VentGrille"
	for row in 3:
		for side: int in [-1, 1]:
			var pos := Vector3(side * 0.196, 0.065 + row * 0.024, 0.495)
			var lip := Geo.rounded_box(root, Vector3(0.375, 0.017, 0.009), pos, STEEL, 0.004)
			lip.material_override = Geo.rust_material("72665a", true)
			var vent := Geo.rounded_box(root, Vector3(0.37, 0.013, 0.012), pos + Vector3(0, 0.001, 0.001), STEEL, 0.0058)
			vent.material_override = finish("130f0d", 0.0, 0.82)

static func _posts(root: Node3D) -> void:
	var index := 0
	var tab_index := 0
	for side: int in [-1, 1]:
		var x := side * 0.44
		for z: float in [0.354, -0.435]:
			index += 1
			var post := _steel(root, Vector3(0.06, 1.84, 0.069), Vector3(x, 1.05, z), 0.009)
			post.name = "FramePost%d" % index
			# Narrow folded return leaves a rebate for the rounded face of each liner.
			if z > 0:
				_steel(root, Vector3(0.049, 1.84, 0.039), Vector3(side * 0.445, 1.05, 0.393), 0.008)
			for y: float in [0.10, 1.93]:
				var side_z := 0.38 if z > 0 else -0.43
				_hole(root, Vector3(side * 0.47, y, side_z), ACROSS, 0.006)
				if z < 0:
					_hole(root, Vector3(side * 0.46, y, -0.469), AXIS, 0.006)
		# The two hinge bolts on each door go into the right front post.
		if side > 0:
			for y: float in [0.165, 1.205, 1.49, 1.89]:
				var pivot := Vector3(0.45, y, 0.413)
				Geo.drum(root, 0.019, 0.014, pivot, STEEL, AXIS).material_override = Geo.rust_material(STEEL, true)
				_hole(root, pivot + Vector3.BACK * 0.007)
		_hole(root, Vector3(side * 0.46, 1.36, 0.413), AXIS, 0.006)
		# Tabs sit on the back of the rim, outside the two food openings.
		for y: float in [0.16, 1.20, 1.517, 1.833]:
			var tab := _steel(root, Vector3(0.071, 0.052, 0.018), Vector3(side * 0.398, y, 0.362))
			tab_index += 1
			tab.name = "LinerTab%d" % tab_index
			_hole(root, Vector3(side * 0.39, y, 0.371))
	for y: float in [1.36, 1.935]:
		_steel(root, Vector3(0.838, 0.07, 0.05), Vector3(0, y, -0.44))
		_steel(root, Vector3(0.838, 0.07, 0.044), Vector3(0, y, 0.344))
		for side: int in [-1, 1]:
			_steel(root, Vector3(0.041, 0.068, 0.764), Vector3(side * 0.448, y, -0.04))
	_steel(root, Vector3(0.936, 0.077, 0.056), Vector3(0, 1.36, 0.389))

# Lid and module seat positions are already in the frame's local coordinates.
static func _mounts(root: Node3D, cage: Node3D, spec: Dictionary) -> void:
	for tab: Dictionary in spec.lid_tabs:
		var out: Vector3 = tab.out
		var rim: Vector3 = tab.rim
		_steel(root, Vector3(0.038, 0.024, 0.01), rim - out * 0.011, 0.003)
		_steel(root, Vector3(0.038, 0.008, 0.121), rim - out * 0.071 + Vector3.DOWN * 0.014, 0.002)
		_hole(root, rim - out * 0.006, AXIS, 0.006)
	for mount: Dictionary in spec.brackets:
		var pose: Transform3D = mount.pose
		if mount.module == "compressor":
			# The sleeves end at z = -0.05. Work from the floor for the folds.
			_cradle(cage, cage.transform.affine_inverse() * pose, mount.points)
		elif mount.module == "motherboard":
			_board_bay(cage, cage.transform.affine_inverse() * pose, mount.points)

static func _board_bay(cage: Node3D, pose: Transform3D, points: PackedVector2Array) -> void:
	var bay := Geo.group(cage, pose.origin, "BoardBay")
	var zinc := Geo.rust_material("817b6e", true)
	# Press the well below the rail flanges. The front fold is open at the
	# front terminal. The short tongue supports the ribbon as it leaves the tray.
	var floor := _steel(bay, Vector3(0.388, 0.007, 0.271), Vector3(0, -0.0105, 0.012), 0.003)
	floor.name = "BoardTray"
	floor.material_override = zinc
	for side: int in [-1, 1]:
		_steel(bay, Vector3(0.008, 0.024, 0.271), Vector3(side * 0.19, 0.001, 0.012), 0.003)
		_steel(bay, Vector3(0.251, 0.010, 0.169), Vector3(side * 0.316, 0.010, 0.014), 0.004)
		_steel(bay, Vector3(0.102, 0.017, 0.008), Vector3(side * 0.141, -0.002, 0.144), 0.003)
	_steel(bay, Vector3(0.388, 0.021, 0.008), Vector3(0, 0.0005, -0.121), 0.003)
	_steel(bay, Vector3(0.106, 0.008, 0.174), Vector3(0, 0.006, 0.231), 0.003)
	# Drawn collars align with the sleeves on the board. The opening is
	# recessed to the tray floor and stays visible when the board is lifted.
	var collar := TorusMesh.new()
	collar.inner_radius = 0.007
	collar.outer_radius = 0.017
	collar.rings = 20
	collar.ring_segments = 10
	for i in points.size():
		var point := points[i]
		var seat := pose.basis * Vector3(point.x, point.y, 0)
		var bore := Geo.drum(bay, 0.010, 0.001, seat + Vector3.DOWN * 0.0065, Geo.RUBBER)
		bore.material_override = finish("181310", 0, 0.8)
		var rim := MeshInstance3D.new()
		rim.name = "BoardSeat%d" % i
		rim.mesh = collar
		rim.material_override = zinc
		bay.add_child(rim)
		rim.position = seat + Vector3.DOWN * 0.005

static func _cradle(cage: Node3D, pose: Transform3D, points: PackedVector2Array) -> void:
	var rubber := finish("211e1d", 0.04, 0.58)
	for point: Vector2 in points:
		var seat := pose * Vector3(point.x, point.y, 0)
		if point.y > 0:
			# One pressing per side. The outer lip turns up with the upright,
			# leaving the original pan 6 mm below the centre of the vessel.
			var edge := seat.x + signf(seat.x) * 0.038
			var height := seat.y + 0.038 - 0.094
			var mid := 0.094 + height * 0.5
			_steel(cage, Vector3(0.078, 0.018, 0.382), Vector3(seat.x, 0.102, -0.222))
			_steel(cage, Vector3(0.008, 0.044, 0.378), Vector3(edge, 0.116, -0.222), 0.004)
			_steel(cage, Vector3(0.076, height, 0.016), Vector3(seat.x, mid, seat.z + 0.018))
			_steel(cage, Vector3(0.008, height, 0.026), Vector3(edge - signf(seat.x) * 0.001, mid, seat.z + 0.013), 0.004)
		else:
			# Support the lower sleeve between its two wider end rings.
			var pad := Geo.rounded_box(cage, Vector3(0.046, 0.019, 0.29),
				Vector3(seat.x, seat.y - 0.0305, -0.25), Geo.RUBBER, 0.006)
			pad.material_override = rubber
		var bush := Geo.drum(cage, 0.032, 0.012, seat + Vector3.BACK * 0.006, Geo.RUBBER, AXIS, 24)
		bush.material_override = rubber
		_hole(cage, seat)

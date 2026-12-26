class_name ProcessingStation
extends Station

# Local +X faces the aisle.
const AXLE := Vector3(0, 0, 90)
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const RUST := "9e462b"
const FEED_WIDTH := 1.6
const FEED_HEIGHT := 1.1
const FEED_LENGTH := 3.3
const FEED_FLOOR := -0.22
const CUT_PLANE_X := -0.08
const FEED_START := 0.12
const FEED_CLEARANCE := 0.015
const FEED_SHADER := preload("res://data/materials/shredder_feed.gdshader")
const FEED_ENAMEL := preload("res://data/materials/shredder_enamel.gdshader")
var inlet: Node3D
var line: ScrapLine
var rollers: Array[Node3D] = []
var tray_ingot: Node3D
var button := FurnaceButton.new()
var embers := CPUParticles3D.new()
var glow := StandardMaterial3D.new()
var firelight: OmniLight3D
var gauge: MeshInstance3D
var heat := 0.0
var feed_start := 0.0
var feed_end := 0.0
var _feed_bounds := AABB()
var feed_bounds: AABB:
	get: return _feed_bounds

func setup_line(caption: String, source: ScrapLine) -> void:
	line = source
	title = caption
	name = caption
	_shredder()
	_furnace()
	_sparks()
	# The surrounding housing already shadows this recessed machinery.
	for mesh: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.state.inventory_changed.connect(_refresh_line)
	_refresh_line()
	_process(0.0)

func _shredder() -> void:
	var frame := Geo.group(self, Vector3.ZERO, "Housing")
	var top := FEED_FLOOR + FEED_HEIGHT
	# The open throat is 1.6 m wide from guard to guard.
	_shredder_hitbox(Vector3(0.90, 0.83, 2.08), Vector3(-0.40, -0.635, 0))
	_shredder_hitbox(Vector3(1.22, 0.36, 2.08), Vector3(-0.49, top + 0.18, 0))
	_shredder_hitbox(Vector3(0.18, FEED_HEIGHT, 1.6), Vector3(-0.90, (FEED_FLOOR + top) * 0.5, 0))
	Finish.plate(frame, Vector3(0.90, 0.81, 2.08), Vector3(-0.40, -0.645, 0), Finish.IRON, 0.025)
	Finish.plate(frame, Vector3(1.22, 0.36, 2.08), Vector3(-0.49, top + 0.18, 0), Finish.CREAM, 0.035)
	Geo.box(frame, Vector3(0.18, FEED_HEIGHT, 1.6), Vector3(-0.90, (FEED_FLOOR + top) * 0.5, 0), Geo.RUBBER)
	for side: int in [-1, 1]:
		var z: float = side * 0.92
		_shredder_hitbox(Vector3(1.08, FEED_HEIGHT, 0.24), Vector3(-0.48, (FEED_FLOOR + top) * 0.5, z))
		Finish.plate(frame, Vector3(1.08, FEED_HEIGHT, 0.24), Vector3(-0.48, (FEED_FLOOR + top) * 0.5, z), Finish.CREAM, 0.026)
		Geo.box(frame, Vector3(0.12, FEED_HEIGHT, 0.235), Vector3(0.035, (FEED_FLOOR + top) * 0.5, z), Sol.ORANGE)
		# The furnace door takes the ribs' place on the ramp side.
		if side > 0:
			for i in 6:
				Geo.box(frame, Vector3(0.45, 0.035, 0.035), Vector3(-0.47, 0.20 + i * 0.075, side * 1.046), Geo.STEEL)
		for i in 4:
			Geo.box(frame, Vector3(0.045, 0.045, 0.13), Vector3(0.104, -0.116 + i * 0.28, z), Sol.INK, false, Vector3(36, 0, 0))
	Geo.label(frame, "RECYCLER", Vector3(0.131, top + 0.18, 0), 0.15, Sol.INK, 90)
	var badge := Geo.group(frame, Vector3(-0.55, top + 0.13, -1.044), "SideBadge")
	badge.rotation.y = PI
	Sol.badge(badge, Vector3.ZERO, 0.245)
	Geo.box(frame, Vector3(0.035, 0.07, 0.80), Vector3(0.066, -0.45, 0), Geo.RUBBER)
	gauge = Geo.box(self, Vector3(0.02, 0.04, 0.64), Vector3(0.091, -0.45, 0), "7cfcd7", false, Vector3.ZERO, true)
	_loading_bed(frame)
	_ingot_port(frame)
	Geo.batch_static(frame)
	inlet = Geo.group(self, Vector3.ZERO, "Feed")
	_cutters()

func _shredder_hitbox(size: Vector3, center: Vector3) -> void:
	var bounds := BoxShape3D.new()
	bounds.size = size
	var collider := CollisionShape3D.new()
	collider.shape = bounds
	collider.position = center
	add_child(collider)

func _loading_bed(frame: Node3D) -> void:
	var mid := FEED_LENGTH * 0.5
	_shredder_hitbox(Vector3(FEED_LENGTH, 0.22, 1.8), Vector3(mid, FEED_FLOOR - 0.11, 0))
	Geo.box(frame, Vector3(FEED_LENGTH, 0.18, 1.80), Vector3(mid, FEED_FLOOR - 0.19, 0), Geo.DARK)
	var axle := Vector3(90, 0, 0)
	for i in 13:
		var x := 0.18 + i * 0.25
		var roll := Geo.group(self, Vector3(x, FEED_FLOOR - 0.065, 0), "FeedRoll")
		rollers.append(roll)
		Geo.drum(roll, 0.065, 1.6, Vector3.ZERO, Geo.STEEL, axle, 16)
		Geo.box(roll, Vector3(0.02, 0.012, 1.55), Vector3(0, 0.059, 0), Geo.EDGE)
		Geo.batch_static(roll)
	for side: int in [-1, 1]:
		var z: float = side * 0.852
		Geo.box(frame, Vector3(FEED_LENGTH, 0.21, 0.102), Vector3(mid, FEED_FLOOR - 0.06, z), Sol.ORANGE)
		Geo.box(frame, Vector3(FEED_LENGTH, 0.036, 0.11), Vector3(mid, FEED_FLOOR + 0.045, z), Finish.STEEL)
		for x: float in [1.16, 2.97]:
			var foot := Vector3(x, -0.78, z)
			_shredder_hitbox(Vector3(0.19, 0.54, 0.15), foot)
			Geo.box(frame, Vector3(0.19, 0.54, 0.15), foot, Finish.IRON)
			Geo.box(frame, Vector3(0.42, 0.07, 0.27), Vector3(x, -1.00, z), Geo.STEEL)
			Geo.box(frame, Vector3(0.56, 0.085, 0.10), foot + Vector3(0.18, 0.14, 0), Geo.EDGE, false, Vector3(0, 0, -38))
			Geo.box(frame, Vector3(0.48, 0.044, 0.025), Vector3(x, FEED_FLOOR - 0.055, side * 0.914), "ffbf72", false, Vector3.ZERO, true)
	Geo.box(frame, Vector3(0.10, 0.12, 1.8), Vector3(FEED_LENGTH - 0.035, FEED_FLOOR - 0.08, 0), Sol.ORANGE)
	for i in 12:
		Geo.box(frame, Vector3(0.019, 0.09, 0.054), Vector3(FEED_LENGTH + 0.018, FEED_FLOOR - 0.08, (i - 5.5) * 0.132), Sol.INK, false, Vector3(32, 0, 0))

func _cutters() -> void:
	var axle := Vector3(90, 0, 0)
	for y: float in [FEED_FLOOR - 0.155, FEED_FLOOR + FEED_HEIGHT + 0.155]:
		var roll := Geo.group(self, Vector3(CUT_PLANE_X, y, 0), "CuttingRoll")
		rollers.append(roll)
		Geo.drum(roll, 0.155, FEED_WIDTH, Vector3.ZERO, Geo.STEEL, axle, 24)
		for i in 8:
			var angle := TAU * i / 8.0
			for j in 10:
				var tooth := Vector3(0, 0.15, (j - 4.5) * 0.157).rotated(Vector3.BACK, angle)
				Geo.box(roll, Vector3(0.042, 0.034, 0.087), tooth, Finish.STEEL, false, Vector3(0, 0, rad_to_deg(angle)))
		Geo.batch_static(roll)

func _ingot_port(frame: Node3D) -> void:
	var port := Vector3(-0.49, -0.68, -1.055)
	_shredder_hitbox(Vector3(0.72, 0.30, 0.16), port)
	Geo.box(frame, Vector3(0.70, 0.31, 0.035), port + Vector3(0, 0.04, 0.011), Geo.RUBBER)
	Finish.plate(frame, Vector3(0.66, 0.16, 0.030), port + Vector3(0, 0.28, -0.024), Finish.CREAM, 0.012)
	readout = Geo.label(frame, "", port + Vector3(0, 0.28, -0.044), 0.07, Sol.INK, 180)

# The disposable feed visual stays at the part's real size if it fits the bed.
func stage_load(visual: Node3D, fallback_bounds := AABB()) -> void:
	var surfaces: Array[GeometryInstance3D] = []
	var bounds := AABB()
	var inverse := visual.global_transform.affine_inverse()
	for geometry: GeometryInstance3D in visual.find_children("*", "GeometryInstance3D", true, false):
		if geometry is Label3D:
			# Pallet tags are readable in hand. The feed only needs the part.
			geometry.hide()
		if not geometry.is_visible_in_tree() or not (geometry is MeshInstance3D or geometry is MultiMeshInstance3D):
			continue
		var extent: AABB = (inverse * geometry.global_transform) * geometry.get_aabb()
		if extent.has_volume():
			bounds = bounds.merge(extent) if bounds.has_volume() else extent
		surfaces.append(geometry)
	if surfaces.is_empty():
		return
	# The headless renderer supplies no computed bounds for batched meshes.
	if not bounds.has_volume():
		bounds = fallback_bounds
	var orientation := Basis(Vector3.UP, PI / 2) if bounds.size.z > bounds.size.x else Basis.IDENTITY
	var aligned := Transform3D(orientation, Vector3.ZERO) * bounds
	var fit := Vector3(FEED_LENGTH - FEED_START, FEED_HEIGHT, FEED_WIDTH) - Vector3.ONE * FEED_CLEARANCE * 2.0
	# Older packed irregular salvage can overshoot the unobstructed envelope.
	var ratios := fit / aligned.size.max(Vector3.ONE * 0.001)
	var visual_scale := minf(1.0, ratios[ratios.min_axis_index()])
	_feed_bounds = Transform3D(Basis.from_scale(Vector3.ONE * visual_scale), Vector3.ZERO) * aligned
	visual.transform = Transform3D(orientation.scaled(Vector3.ONE * visual_scale),
		Vector3(0, FEED_FLOOR + FEED_CLEARANCE - feed_bounds.position.y, -feed_bounds.get_center().z))
	feed_start = FEED_START - feed_bounds.position.x
	feed_end = CUT_PLANE_X - feed_bounds.end.x - FEED_CLEARANCE
	var normal := global_basis.x.normalized()
	var cut := to_global(Vector3(CUT_PLANE_X, 0, 0))
	var plane := Vector4(normal.x, normal.y, normal.z, -normal.dot(cut))
	var materials := {}
	for geometry in surfaces:
		if geometry.material_override:
			geometry.material_override = _feed_material(geometry.material_override, plane, materials)
		elif geometry is MeshInstance3D and geometry.mesh:
			for i in geometry.mesh.get_surface_count():
				geometry.set_surface_override_material(i, _feed_material(geometry.get_active_material(i), plane, materials))
		elif geometry is MultiMeshInstance3D and geometry.multimesh.mesh:
			var instances := geometry.multimesh.duplicate() as MultiMesh
			var mesh := instances.mesh.duplicate() as Mesh
			for i in mesh.get_surface_count():
				mesh.surface_set_material(i, _feed_material(mesh.surface_get_material(i), plane, materials))
			instances.mesh = mesh
			geometry.multimesh = instances
	inlet.position.x = lerpf(feed_start, feed_end, line.shred_fraction)

func _feed_material(source: Material, plane: Vector4, materials: Dictionary) -> ShaderMaterial:
	if materials.has(source):
		return materials[source]
	var clipped := ShaderMaterial.new()
	if source is ShaderMaterial and source.shader == Geo.ENAMEL:
		clipped.shader = FEED_ENAMEL
		for parameter: StringName in [&"wear", &"paint", &"box_face", &"use_instance_finish"]:
			clipped.set_shader_parameter(parameter, source.get_shader_parameter(parameter))
	else:
		clipped.shader = FEED_SHADER
		if source is BaseMaterial3D:
			clipped.set_shader_parameter("color", source.albedo_color)
			clipped.set_shader_parameter("albedo_texture", source.albedo_texture)
			clipped.set_shader_parameter("roughness", source.roughness)
			clipped.set_shader_parameter("metallic", source.metallic)
			clipped.set_shader_parameter("unshaded", source.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)
	clipped.set_shader_parameter("clip_plane", plane)
	materials[source] = clipped
	return clipped

# The furnace sits in the ramp side of the housing and drops bars below.
func _furnace() -> void:
	var door := Geo.group(self, Vector3(-0.49, 0.30, -1.05), "Crucible")
	# Modelled facing +X, then turned to face the ramp.
	door.rotation.y = PI / 2
	Geo.drum(door, 0.34, 0.10, Vector3.ZERO, Finish.STEEL, AXLE, 48)
	Geo.drum(door, 0.302, 0.115, Vector3.ZERO, Geo.RUBBER, AXLE, 48)
	glow.albedo_color = Color("49271d")
	glow.emission_enabled = true
	glow.emission = Color("ff671e")
	var window := Geo.drum(door, 0.238, 0.025, Vector3(0.06, 0, 0), RUST, AXLE, 48)
	window.material_override = glow
	for i in 8:
		var pos := Vector3(0.07, 0.275, 0).rotated(Vector3.RIGHT, i * TAU / 8)
		Geo.drum(door, 0.022, 0.033, pos, Geo.EDGE, AXLE, 6)
	for i in 4:
		Geo.box(door, Vector3(0.036, 0.029, 0.485), Vector3(0.088, (i - 1.5) * 0.101, 0), Geo.DARK)
	Geo.batch_static(door)
	# The finished ingot lies along the housing below the door. The tray protrudes,
	# so aiming at the ingot up close should collect it.
	var mouth := Vector3(-0.49, -0.80, -1.27)
	_shredder_hitbox(Vector3(0.72, 0.30, 0.42), mouth + Vector3(0, 0.08, 0))
	var output := Geo.group(self, mouth, "IronTray")
	Geo.box(output, Vector3(0.72, 0.046, 0.43), Vector3(0, -0.023, 0), Geo.DARK)
	Geo.box(output, Vector3(0.72, 0.036, 0.022), Vector3(0, 0.006, -0.204), Geo.ORANGE)
	for side: int in [-1, 1]:
		Geo.box(output, Vector3(0.024, 0.036, 0.43), Vector3(side * 0.348, 0.006, 0), Geo.STEEL)
	tray_ingot = Geo.group(output, Vector3(0, 0, -0.01), "Ingot")
	# Its stamped end faces the aisle.
	tray_ingot.rotation.y = PI / 2
	preload("res://scripts/factory/workshop_rack_art.gd").ingot(tray_ingot)
	# Beside the door on the aisle side, where the player takes the ingots.
	add_child(button)
	button.position = Vector3(-0.035, 0.20, -1.04)
	button.setup("Furnace button")
	gauge = Geo.box(self, Vector3(0.64, 0.035, 0.02), Vector3(-0.49, -0.085, -1.066), "ffb74f", false, Vector3.ZERO, true)
	firelight = OmniLight3D.new()
	firelight.position = Vector3(-0.49, 0.30, -1.40)
	firelight.light_color = Color("ff772d")
	firelight.omni_range = 1.8
	add_child(firelight)

func _sparks() -> void:
	embers.emitting = false
	embers.amount = 18
	embers.lifetime = 0.38
	embers.local_coords = true
	embers.position = Vector3(CUT_PLANE_X + 0.20, FEED_FLOOR + 0.09, 0)
	embers.direction = Vector3(0.3, 1, 0)
	embers.spread = 58
	embers.initial_velocity_min = 0.6
	embers.initial_velocity_max = 1.5
	embers.gravity = Vector3.DOWN * 5
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var chip := BoxMesh.new()
	chip.size = Vector3(0.014, 0.03, 0.014)
	chip.material = Geo.material("ffcc63", true)
	embers.mesh = chip
	add_child(embers)

func _refresh_line() -> void:
	readout.text = "SCRAP  %d / %d" % [line.scrap, ScrapLine.SCRAP_PER_INGOT]
	tray_ingot.visible = line.ready_iron > 0
	button.set_lit(line.furnace_blocker().is_empty())
	embers.emitting = not line.shredding.is_empty()
	set_process(true)

func _process(delta: float) -> void:
	var fraction := line.shred_fraction
	inlet.position.x = lerpf(feed_start, feed_end, fraction)
	var distance := (feed_start - feed_end) * fraction
	for i in rollers.size() - 2:
		rollers[i].rotation.z = distance / 0.065
	rollers[-2].rotation.z = distance / 0.155
	rollers[-1].rotation.z = -distance / 0.155
	# The bar under the furnace door fills as the ingot melts.
	gauge.visible = line.melt_fraction > 0
	gauge.scale.x = maxf(0.001, line.melt_fraction)
	gauge.position.x = -0.49 + (1.0 - line.melt_fraction) * 0.32
	heat = move_toward(heat, 1.0 if line.melting else 0.0, delta * 2.3)
	glow.emission_energy_multiplier = heat * (1.1 + 1.1 * line.melt_fraction)
	firelight.light_energy = heat * (0.65 + 0.4 * line.melt_fraction)
	firelight.visible = heat > 0
	set_process(not line.shredding.is_empty() or line.melting or heat > 0)

extends RefCounted

const WEB := "1c303c"
const FLANGE := "547182"
const BAND := "edab41"
const PLASMA := "4a9d9a"

# Loose rust, in metres: a torn blot is a few uneven discs close together and small flecks round them.
const BLOT_START := Vector2(0.1, 0.4) # From one end of the part to the first blot.
const BLOT_END := 0.15 # No blot this close to the other end.
const BLOT_GAP := Vector2(0.3, 0.65)
const BLOT_DISCS := Vector2i(9, 14)
const BLOT_CORE := 3 # The first discs are the large ones, the rest are flecks.
const CORE_RADIUS := Vector2(0.032, 0.065)
const CORE_SPREAD := 0.04
const FLECK_RADIUS := Vector2(0.008, 0.022)
const FLECK_SPREAD := 0.11
const DISC_STRETCH := Vector2(0.5, 1.5) # Each disc is squashed by this much both ways.
const DISC_SIDES := 7
const DISC_DEPTH := 0.002

static var _disc: ArrayMesh
static var _rust: ShaderMaterial

# Roll the same I section along local X for a rail or Y for a column.
# The exposed flange always faces +Z, even on the recessed entrance beam.
static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var vertical: bool = spec.kind == "beam"
	var length := size.y if vertical else size.x
	var width := size.x if vertical else size.y
	var axis := Vector3.UP if vertical else Vector3.RIGHT
	var turn := Vector3(0, 0, 90 if vertical else 0)
	var cap := 0.075
	var lip := 0.025
	var span := length - 2.0 * cap
	var depth := size.z - 2.0 * lip
	# A building may give its frame a finish of its own.
	var finish: Dictionary = spec.get("finish", {})
	var dark: String = finish.get("web", WEB)
	var face: String = finish.get("flange", FLANGE)
	var band: String = finish.get("band", BAND)
	Geo.box(root, Vector3(span, 0.045, depth), Vector3.ZERO, dark, false, turn)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(span, width, lip),
				Vector3.BACK * side * (size.z - lip) * 0.5, face, false, turn)
		Geo.box(root, Vector3(cap, width, size.z),
				axis * side * (length - cap) * 0.5, dark, false, turn)
		# Stiffeners inside the channel and a painted band on each end plate.
		Geo.box(root, Vector3(0.035, width, depth), axis * side * span * 0.27, face, false, turn)
		Geo.box(root, Vector3(0.036, width + 0.002, size.z + 0.002),
				axis * side * (length - cap) * 0.5, band, false, turn)
	# The dark seam remains visible when the plasma guide disappears.
	for point: Vector2 in spec.points:
		Geo.box(root, Vector3(0.034, width + 0.004, size.z + 0.004),
				Vector3(point.x, point.y, 0), dark, false, turn)
	if finish.has("patches"):
		_patches(root, spec, finish.patches)

# Blotches of loose rust on both flanges and both sides of the web, each part its own pattern.
# A part has hundreds of discs, so they go straight into one batch, drawn as Geo.batch_static
# draws small fittings: no shadow, and gone beyond 12 m.
static func _patches(root: Node3D, spec: Dictionary, colors: Array) -> void:
	var size: Vector3 = spec.size
	var vertical: bool = spec.kind == "beam"
	var length := size.y if vertical else size.x
	var width := size.x if vertical else size.y
	var axis := Vector3.UP if vertical else Vector3.RIGHT
	var across := Vector3.RIGHT if vertical else Vector3.UP
	var random := RandomNumberGenerator.new()
	random.seed = String(spec.key).hash()
	# Each face: where it lies, which way it looks, the way over it and how wide it is.
	var faces := [[size.z * 0.5, Vector3.BACK, across, width], [size.z * 0.5, Vector3.FORWARD, across, width],
			[0.0225, across, Vector3.BACK, size.z - 0.05], [0.0225, -across, Vector3.BACK, size.z - 0.05]]
	var discs: Array = [] # Pose and paint of each.
	for face: Array in faces:
		var out: Vector3 = face[1]
		var over: Vector3 = face[2]
		var half: float = face[3] * 0.5
		var turn := Vector3(90, 0, 0) if absf(out.z) > 0.5 else Vector3(0, 0, 90) if absf(out.x) > 0.5 else Vector3.ZERO
		var flat := Basis.from_euler(turn * PI / 180.0)
		# A disc has one side. Where "flat" points it into the steel, turn it over; its outline stays.
		var flip := Basis.IDENTITY if (flat * Vector3.UP).dot(out) > 0.0 else Basis(Vector3.BACK, PI)
		var along := -length * 0.5 + random.randf_range(BLOT_START.x, BLOT_START.y)
		while along < length * 0.5 - BLOT_END:
			var color: String = colors[random.randi() % colors.size()]
			var paint: Color = (Geo.material(color) as ShaderMaterial).get_shader_parameter("paint")
			var lift := 0.0015 + random.randf() * 0.001
			var middle: Vector3 = axis * along + over * random.randf_range(-half, half) * 0.5
			_blot(discs, random, middle + out * (face[0] + lift), [axis, over, out, flat, flip], half, paint)
			along += random.randf_range(BLOT_GAP.x, BLOT_GAP.y)
	_scatter(root, discs)

# One torn blot round "middle". "face" is the way along it, over it, out of it, the basis lying flat
# on it and the one that turns a disc to face out; "half" is half its width, which no disc passes.
static func _blot(discs: Array, random: RandomNumberGenerator, middle: Vector3, face: Array,
		half: float, paint: Color) -> void:
	var axis: Vector3 = face[0]
	var over: Vector3 = face[1]
	for disc in random.randi_range(BLOT_DISCS.x, BLOT_DISCS.y):
		var fleck: bool = disc >= BLOT_CORE
		var stretch := Vector2(random.randf_range(DISC_STRETCH.x, DISC_STRETCH.y),
				random.randf_range(DISC_STRETCH.x, DISC_STRETCH.y))
		var sizes := FLECK_RADIUS if fleck else CORE_RADIUS
		var radius := minf(random.randf_range(sizes.x, sizes.y), half / maxf(stretch.x, stretch.y))
		var reach := half - radius * maxf(stretch.x, stretch.y)
		var spread := FLECK_SPREAD if fleck else CORE_SPREAD
		var at: Vector3 = middle + axis * random.randf_range(-spread, spread) * 1.4
		at += over * (clampf(middle.dot(over) + random.randf_range(-spread, spread), -reach, reach) - middle.dot(over))
		# Each disc lies a hair above the one before, so they never flicker.
		at += (face[2] as Vector3) * disc * 0.0001
		var basis: Basis = (face[3] as Basis) * Basis(Vector3.UP, random.randf() * TAU) * (face[4] as Basis)
		discs.append([Transform3D(basis * Basis.from_scale(
				Vector3(radius * stretch.x, DISC_DEPTH, radius * stretch.y)), at), paint])

static func _scatter(root: Node3D, discs: Array) -> void:
	if not _disc:
		_disc = _flat_disc()
		_rust = ShaderMaterial.new()
		_rust.shader = Geo.CORROSION
		_rust.set_shader_parameter("wear", Geo.WEAR)
		_rust.set_shader_parameter("box_face", false)
		_rust.set_shader_parameter("use_instance_finish", true)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = _disc
	batch.instance_count = discs.size()
	for i in discs.size():
		batch.set_instance_transform(i, discs[i][0])
		batch.set_instance_custom_data(i, discs[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = _rust
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 12.0
	node.visibility_range_end_margin = 1.0
	root.add_child(node)

# Only the outer face of a disc is ever seen. Radius 1, and at half the height of a cylinder 1 high,
# with that cylinder's cap corners and UVs.
static func _flat_disc() -> ArrayMesh:
	var corners := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i in DISC_SIDES:
		var angle := TAU * i / DISC_SIDES
		var spot := Vector2(sin(angle), cos(angle))
		corners.append(Vector3(spot.x, 0.5, spot.y))
		normals.append(Vector3.UP)
		uvs.append(Vector2(spot.x + 1.0, spot.y + 3.0) * 0.25)
	var order := PackedInt32Array()
	for i in range(1, DISC_SIDES - 1):
		order.append_array([0, i + 1, i]) # Clockwise from above is the front.
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func cut_mark(parent: Node3D, point: Vector3, vertical: bool) -> Node3D:
	var mark := Geo.group(parent, point, "PlasmaCut")
	if vertical:
		mark.rotation.z = PI * 0.5
	# One painted stripe across the flange, dark in a dark room, bracketed by inward chevrons.
	Geo.box(mark, Vector3(0.038, 0.24, 0.006), Vector3(0, 0, 0.006),
			PLASMA)
	for side: int in [-1, 1]:
		for half: int in [-1, 1]:
			Geo.box(mark, Vector3(0.021, 0.086, 0.006), Vector3(side * 0.063, half * 0.033, 0.006),
					PLASMA, false, Vector3(0, 0, -side * half * 32))
	Geo.batch_static(mark)
	return mark

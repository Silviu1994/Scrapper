extends Node3D

# Mechanic view: the fasteners that fit the tool in hand, marked within one room of the eyes.
# Three batches of marks, one for each look, so no fastener has a material or light of its own.
# The parts nearby come from the physics space; the whole plot is never gone through.
const Reach := preload("res://scripts/player/reach.gd")
const RADIUS := 6.0
enum Look { NONE, BRIGHT, DIM, HIGH } # Ready now, held by something, or out of reach.
const TINTS := {
	Look.BRIGHT: Color(1.0, 0.72, 0.16, 0.95),
	Look.DIM: Color(0.8, 0.55, 0.25, 0.38),
	Look.HIGH: Color(0.5, 0.82, 1.0, 0.95),
}
const SIZE := 0.115
const LIFT := 0.02 # In front of the head, where the sight line ends.
const EVERY := 0.25 # Seconds between looks while nothing has changed.
const WALKED := 0.2 # Metres of the eyes that call for an earlier look.
const BUDGET := 1500 # Microseconds a frame for a look that nothing is waiting on.
const SHADER := """shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform sampler2D art : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color;
void vertex() {
	// Faces the eye, drawn a little nearer so that its own wall does not cut it in half.
	vec3 centre = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float away = length(centre);
	float shrink = max(away - 0.06, away * 0.5) / away;
	VERTEX = centre * shrink + vec3(VERTEX.xy * shrink, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec4 texel = texture(art, UV);
	ALBEDO = texel.rgb * tint.rgb;
	ALPHA = texel.a * tint.a;
}
"""

var on := false
var marked := {} # [part id, fastener] -> Look
var _batches := {} # Look -> MultiMesh
var _tool: SalvageTool
var _sphere := SphereShape3D.new()
var _dirty := true
var _held := ""
# In Auto the hand falls back to the cutter or the wrench when no fastener is aimed at, so the view
# keeps to the tool Auto last picked for one. It only changes what is shown.
var _aimed := "screwdriver"
var _since := 0.0
var _from := Vector3.INF
var _queue: Array = [] # Parts still to be asked in the look under way.
var _found := {}
var _laden := {}
var _floor := 0.0
var _sight: PhysicsRayQueryParameters3D

func setup(tool: SalvageTool) -> void:
	_tool = tool
	top_level = true
	transform = Transform3D.IDENTITY
	_sphere.radius = RADIUS
	var shader := Shader.new()
	shader.code = SHADER
	var ring := _draw_art(_ring)
	var arrows := _draw_art(_arrows)
	for look: Look in TINTS:
		var paint := ShaderMaterial.new()
		paint.shader = shader
		paint.set_shader_parameter("art", arrows if look == Look.HIGH else ring)
		paint.set_shader_parameter("tint", TINTS[look])
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * SIZE
		quad.material = paint
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = quad
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_batches[look] = batch
	hide()

func toggle() -> void:
	if _tool.stowed():
		return
	on = not on
	visible = on
	_dirty = true
	if on:
		update(0.0)
	else:
		_show({})

func look_of(id: String, index: int) -> Look:
	return marked.get([id, index], Look.NONE)

# A part came off, a load moved or a machine finished.
func changed(_what := "") -> void:
	_dirty = true

# Called after every scan of the tool.
func update(delta: float) -> void:
	if _tool.on_connection:
		_aimed = _tool.active_tool
	if not on or not _tool.town:
		return
	var town := _tool.town
	if not town.cue.is_connected(changed):
		town.cue.connect(changed)
		town.line.state.inventory_changed.connect(changed)
	_since += delta
	var held := _shown()
	var walked := _tool.eyes.global_position.distance_to(_from)
	# A change is shown at once. Walking about is followed a few parts at a time.
	if _dirty or held != _held or walked > RADIUS * 0.25:
		refresh()
		return
	if _queue.is_empty() and (_since >= EVERY or (walked > WALKED and _since >= EVERY * 0.4)):
		_begin()
	if not _queue.is_empty():
		_work(BUDGET)

# The tool whose fasteners are lit, or nothing with full hands.
func _shown() -> String:
	if _tool.town.line.hands_full():
		return ""
	return _aimed if _tool.mode == "auto" and not _tool.on_connection else _tool.active_tool

# A whole look, there and then.
func refresh() -> void:
	_begin()
	if not _queue.is_empty():
		_work(0)

func _begin() -> void:
	var town := _tool.town
	_dirty = false
	_since = 0.0
	_from = _tool.eyes.global_position
	_held = _shown()
	_queue = []
	if not on or _held.is_empty():
		_show({})
		return
	var space := get_world_3d().direct_space_state
	var near := PhysicsShapeQueryParameters3D.new()
	near.shape = _sphere
	near.transform.origin = _from
	near.collision_mask = 2
	var parts := {}
	for contact: Dictionary in space.intersect_shape(near, 8192):
		var part := contact.collider as ScrapComponent
		if part:
			parts[part] = true
	_sight = PhysicsRayQueryParameters3D.create(_from, _from, 3)
	var own: Array[RID] = [town.player.get_rid()]
	if town.player.ladder:
		own.append(town.player.ladder.get_rid())
	_sight.exclude = own
	# The objects with something resting on them.
	_laden = {}
	for shelf: String in town.shelf_loads.values():
		if town.parts.has(shelf):
			_laden[town.parts[shelf].data.object_id] = true
	_floor = Reach.floor_under(town.player)
	_found = {}
	_queue = parts.keys()
	if _queue.is_empty():
		_show({})

# Ask the parts waiting, for so many microseconds or, with none given, all of them.
func _work(budget: int) -> void:
	var until := Time.get_ticks_usec() + budget
	var space := get_world_3d().direct_space_state
	while not _queue.is_empty() and (budget == 0 or Time.get_ticks_usec() < until):
		var part: Variant = _queue.pop_back()
		if is_instance_valid(part):
			_mark(part, space)
	if _queue.is_empty():
		_show(_found)

func _mark(part: ScrapComponent, space: PhysicsDirectSpaceState3D) -> void:
	if part.packed or part.door_open or part.door_moving:
		return
	var line := _tool.town.line
	var blocked: Variant = null # Asked once, and only if a fastener of this part shows.
	for i in part.bolts.size():
		var head := part.bolts[i]
		if _held not in Connections.ACCEPTS.get(part.data.connections[i], []):
			continue
		if not head.is_visible_in_tree() or line.progress(part.id, i) >= 1.0:
			continue
		var out := head.global_basis.z.normalized()
		var point := head.global_position + out * LIFT
		if _from.distance_to(head.global_position) > RADIUS or out.dot(_from - point) <= 0.0:
			continue
		# Nothing may stand between, except what touches the head itself.
		_sight.to = point
		var hit := space.intersect_ray(_sight)
		if hit and hit.position.distance_to(point) > (0.15 if hit.collider == part else 0.03):
			continue
		if blocked == null:
			blocked = _blocked(part)
		var look := Look.DIM if blocked else Look.BRIGHT
		if look == Look.BRIGHT and Reach.problem(_tool.town.player, head.global_position, part, _floor):
			look = Look.HIGH
		_found[[part.id, i]] = [look, point]

# Held by another part or a load. The same answer as ScrapLine.blocker, without its search of the
# whole catalog for a load, which is far too slow to repeat for every part in a room.
func _blocked(part: ScrapComponent) -> bool:
	var spec := part.data
	var line := _tool.town.line
	if spec.get("storage", false):
		if spec.get("occupied", false):
			return true
	elif _laden.has(spec.get("object_id", "")):
		return true
	if spec.get("underside", false) and spec.object_basis.y.y > 0:
		return true
	for required: String in spec.requires:
		if required in line.ready or not line.detached(required):
			return true
	# Stairs and porch boards with something still on them.
	if spec.get("deck", false) or spec.get("frame_slot", "").begins_with("stairs_"):
		return not _tool.town.access_blocker(part.id).is_empty()
	return false

func _show(found: Dictionary) -> void:
	marked = {}
	var places := {Look.BRIGHT: [], Look.DIM: [], Look.HIGH: []}
	for key: Array in found:
		marked[key] = found[key][0]
		places[found[key][0]].append(found[key][1])
	for look: Look in _batches:
		var batch: MultiMesh = _batches[look]
		batch.instance_count = places[look].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, places[look][i]))

static func _draw_art(shade: Callable) -> ImageTexture:
	var image := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			image.set_pixel(x, y, shade.call(Vector2(x + 0.5, y + 0.5) / 32.0 - Vector2.ONE))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

# A ring round the head, which keeps its shape in the middle, with a dark edge for pale walls.
static func _ring(at: Vector2) -> Color:
	var r := at.length()
	if r > 0.96:
		return Color(0, 0, 0, 0)
	if r > 0.84 or (r > 0.48 and r <= 0.56):
		return Color(0.08, 0.06, 0.04, 0.8)
	if r > 0.56:
		return Color.WHITE
	return Color(1, 1, 1, 0.2)

# Two arrowheads pointing up: go higher.
static func _arrows(at: Vector2) -> Color:
	var best := 9.0
	for tip: float in [-0.62, 0.02]:
		for side: float in [-0.7, 0.7]:
			var from := Vector2(0, tip)
			var to := Vector2(side, tip + 0.55)
			best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, to)))
	if best < 0.14:
		return Color.WHITE
	if best < 0.24:
		return Color(0.05, 0.07, 0.1, 0.85)
	return Color(0, 0, 0, 0)

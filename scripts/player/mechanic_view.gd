extends Node3D

# Mechanic view: tint fasteners that fit the tool in hand within one room of the eyes.
# The parts nearby come from the physics space; the whole plot is never gone through.
const Reach := preload("res://scripts/player/reach.gd")
const RADIUS := 6.0
enum Look { NONE, BRIGHT, DIM, HIGH } # Ready now, held by something, or out of reach.
const TINTS := {
	Look.BRIGHT: Color(1.0, 0.69, 0.15),
	Look.DIM: Color(0.55, 0.42, 0.28),
	Look.HIGH: Color(0.37, 0.74, 1.0),
}
const LIFT := 0.02 # Beyond the head, where the sight line ends.
const EVERY := 0.25 # Seconds between looks while nothing has changed.
const WALKED := 0.2 # Metres of the eyes that call for an earlier look.
const BUDGET := 1500 # Microseconds a frame for a look that nothing is waiting on.

var on := false
var marked := {} # [part id, fastener] -> Look
var _finishes: Dictionary[Look, StandardMaterial3D] = {}
var _tinted := {} # Mark key -> head, look and original mesh overrides.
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
	_sphere.radius = RADIUS
	for look: Look in TINTS:
		var tint: Color = TINTS[look]
		var finish := StandardMaterial3D.new()
		finish.albedo_color = tint
		finish.roughness = 0.6
		finish.emission_enabled = true
		finish.emission = tint
		finish.emission_energy_multiplier = 0.12 if look == Look.DIM else 0.7
		_finishes[look] = finish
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

func _exit_tree() -> void:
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
	var mode := _aimed if _tool.mode == "auto" and not _tool.on_connection else _tool.active_tool
	return mode if Connections.available(mode, _tool.state) else ""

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
		_found[[part.id, i]] = {"look": look, "head": head, "joint": part.data.connections[i]}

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
	for key: Array in _tinted.keys():
		var previous: Dictionary = _tinted[key]
		var next: Dictionary = found.get(key, {})
		if next.get("head") == previous.head and next.get("look") == previous.look:
			continue
		for mesh: Variant in previous.originals:
			if is_instance_valid(mesh):
				mesh.material_override = previous.originals[mesh]
		_tinted.erase(key)

	marked.clear()
	for key: Array in found:
		var mark: Dictionary = found[key]
		if not is_instance_valid(mark.head):
			continue
		marked[key] = mark.look
		if _tinted.has(key):
			continue
		var originals := {}
		for mesh: GeometryInstance3D in _head_surfaces(mark.head, mark.joint):
			originals[mesh] = mesh.material_override
			mesh.material_override = _finishes[mark.look]
		_tinted[key] = {"head": mark.head, "look": mark.look, "originals": originals}

# Tint a screw's round face, keeping its cross arms. On a bolt the smaller
# cylinder is the dimple, so only the larger hex is tinted.
# Steel has a painted cut mark instead of a head.
func _head_surfaces(head: Node3D, joint: String) -> Array[GeometryInstance3D]:
	var surfaces: Array[GeometryInstance3D] = []
	var face: MeshInstance3D
	var radius := 0.0
	for child: Node in head.get_children():
		if joint == "steel" and child is GeometryInstance3D:
			surfaces.append(child)
		elif child is MeshInstance3D and child.mesh is CylinderMesh:
			var cylinder: CylinderMesh = child.mesh
			if joint == "screw":
				surfaces.append(child)
			elif cylinder.bottom_radius > radius:
				face = child
				radius = cylinder.bottom_radius
	if face:
		surfaces.append(face)
	return surfaces

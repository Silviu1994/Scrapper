class_name VehicleLift
extends Folding

# A two post lift that any vehicle of the vehicle library stands on. A button raises and lowers it.
# The origin is on the ground under the vehicle's middle, in its axes. Progress 0 is down, 1 is up.
# It moves only while the whole room under and around the vehicle is free. It never pushes anything.

const Art := preload("res://scripts/vehicles/lift_art.gd")
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const CLEARANCE := 2.05 # Free under the belly when up, so that a player walks upright.
const SECONDS := 6.0
const MARGIN := 0.2 # Kept free around the vehicle.
const LOW := 0.02 # The room that must be free starts just over the ground.
const ON_IT := 0.25 # Feet this far over the ground are on the vehicle.
const RATE := 22050

static var _hum_clip: AudioStreamWAV

var town: ScrapTown
var word := ""
var rise := 0.0
var _points: PackedVector3Array
var _arm_y := 0.0 # The middle of the arms with the lift down.
var _bounds: AABB
var _ids: Array[String] = []
var _down := {} # Where each part of the vehicle belongs with the lift down.
var _solid := StaticBody3D.new() # What is bumped into; this node is not aimed at.
var _arm_shapes: Array[CollisionShape3D] = []
var _carriage: Node3D
var _hum := AudioStreamPlayer3D.new()

# Mounts a vehicle of the catalog at this place and stands a lift under it.
static func stand(world: ScrapTown, key: String, object_id: String, origin: Vector3, yaw: float) -> VehicleLift:
	var mounted := {}
	Devices.recipe(key).mount(mounted, object_id, origin, yaw)
	world.sync_frame(object_id, mounted)
	var lift := VehicleLift.new()
	world.add_child(lift)
	lift.setup(world, key, object_id)
	return lift

# `key` is the vehicle in the catalog, `object_id` the one of them that stands here.
func setup(world: ScrapTown, key: String, object_id: String) -> void:
	town = world
	var recipe := Devices.recipe(key)
	word = recipe.word
	rise = CLEARANCE - recipe.belly
	_points = recipe.lift_points
	_arm_y = recipe.belly - Art.UNDER
	_bounds = Devices.bounds(key)
	title = "Vehicle lift"
	name = "VehicleLift"
	card = title
	seconds = SECONDS
	collision_layer = 0
	for id: String in town.parts:
		var spec: Dictionary = town.parts[id].data
		if spec.object_id != object_id:
			continue
		_ids.append(id)
		_down[id] = {"center": spec.center, "origin": spec.origin, "release": spec.release}
		spec.lift = self
		global_transform = Transform3D(spec.object_basis, spec.origin)
	_build()
	held_up.connect(town.notice.emit)
	_pose()

func _build() -> void:
	var posts := Geo.group(self, Vector3.ZERO, "Posts")
	Art.posts(posts)
	Geo.batch_static(posts)
	_carriage = Geo.group(self, Vector3.ZERO, "Carriage")
	Art.carriage(_carriage, _points, _arm_y)
	Geo.batch_static(_carriage)
	_solid.name = "Solid"
	add_child(_solid)
	for side: int in [-1, 1]:
		_shape(Art.POST, Transform3D(Basis.IDENTITY, Vector3(side * Art.POST_X, Art.POST.y * 0.5, 0)))
	_shape(Art.COLUMN, Transform3D(Basis.IDENTITY, Vector3(Art.COLUMN_X, Art.COLUMN.y * 0.5, 0)))
	# The arms are only solid at rest up, over the player's head. Down, they are walked over.
	for arm in Art.arms(_points, _arm_y):
		_arm_shapes.append(_shape(arm.size, arm.pose.translated(Vector3.UP * rise)))
	var button := FoldButton.new()
	add_child(button)
	# On the column beside the left post, facing away from the vehicle.
	button.position = Vector3(Art.COLUMN_X + Art.COLUMN.x * 0.5, 1.25, 0)
	button.rotation.y = -PI / 2
	button.setup(self, "Lift button", "LIFT")
	buttons.append(button)
	_hum.stream = _hum_loop()
	_hum.volume_db = -10.0
	_hum.unit_size = 4.0
	_hum.max_distance = 25.0
	_hum.position = Vector3(Art.COLUMN_X, 1.9, 0)
	add_child(_hum)

func _shape(size: Vector3, pose: Transform3D) -> CollisionShape3D:
	var box := BoxShape3D.new()
	box.size = size
	var collider := CollisionShape3D.new()
	collider.shape = box
	collider.transform = pose
	_solid.add_child(collider)
	return collider

func action() -> String:
	return "%s the %s" % ["Lower" if goal > 0.0 else "Raise", word]

# Still on the vehicle: mounted, or unscrewed and hanging in its place.
func _rides(id: String) -> bool:
	return not town.line.detached(id) or id in town.line.ready

# Nothing comes off a vehicle that is on the move.
func holds(id: String) -> bool:
	return moving() and id in _ids and _rides(id)

func _pose() -> void:
	var up := Vector3.UP * rise * progress
	for id in _ids:
		var part: ScrapComponent = town.parts[id]
		for key: String in _down[id]:
			part.data[key] = _down[id][key] + up
		if _rides(id):
			part.position = part.data.center
	_carriage.position = up
	for shape in _arm_shapes:
		shape.disabled = progress < 1.0

func _own() -> Array[RID]:
	var found: Array[RID] = [get_rid(), _solid.get_rid()]
	for id in _ids:
		if _rides(id):
			found.append(town.parts[id].get_rid())
	return found

# Anything in the room the vehicle and the arms sweep through, from the ground to the higher end.
func _path_blocker(to: float) -> String:
	var high := maxf(progress, to) * rise
	var found := []
	var loaded := _ids.any(_rides)
	if loaded:
		var top := _bounds.end.y + high
		var size := Vector3(_bounds.size.x + MARGIN * 2.0, top - LOW, _bounds.size.z + MARGIN * 2.0)
		var middle := _bounds.get_center()
		found.append_array(_in_room(size, Transform3D(Basis.IDENTITY, Vector3(middle.x, (top + LOW) * 0.5, middle.z))))
	for arm in Art.arms(_points, _arm_y):
		var top: float = _arm_y + high + Art.ARM.y
		var pose: Transform3D = arm.pose
		pose.origin.y = (top + LOW) * 0.5
		found.append_array(_in_room(Vector3(arm.size.x + MARGIN, top - LOW, arm.size.z), pose))
	return _complaint(found, loaded)

# What stands or lies in this box, and what is on its way there. A thrown part has no body until its
# art arrives, so it counts where it will come to lie.
func _in_room(size: Vector3, pose: Transform3D) -> Array:
	var found := _overlaps(size, pose)
	for flight: Dictionary in town.player.tool.throwing.flights:
		var bounds: AABB = flight.spot.bounds
		if is_instance_valid(flight.part) and _meet(size, global_transform * pose, bounds.size,
				Transform3D(Basis.IDENTITY, bounds.get_center())):
			found.append({"collider": flight.part})
	return found

# Names what is in the way: the player first, then the workshop's things, then a loose part.
func _complaint(found: Array, loaded: bool) -> String:
	if found.is_empty():
		return ""
	var things := found.map(func(contact: Dictionary) -> Object: return contact.collider)
	for thing: Object in things:
		var player := thing as FirstPersonController
		if player and not player.ladder:
			var at := to_local(player.global_position)
			if not loaded or not Rect2(_bounds.position.x, _bounds.position.z, _bounds.size.x, _bounds.size.z).has_point(Vector2(at.x, at.z)):
				return "Step back from the lift"
			return "Step off the %s first" % word if at.y > ON_IT else "Step out from under the %s" % word
	for thing: Object in things:
		if thing is Compactor or thing is Station and (thing as Station).title == "Compactor handle":
			return "The compactor is in the way"
		if thing is Cart or thing is CartHandle:
			return "The cart is in the way"
		if thing is Gear:
			return "The %s is in the way" % (thing as Gear).title.to_lower()
	# A player on the ladder, and the ladder under them.
	if things.any(func(thing: Object) -> bool: return thing is FirstPersonController):
		return "The ladder is in the way"
	for thing: Object in things:
		if thing is ScrapComponent:
			return "The %s is in the way" % (thing as ScrapComponent).data.title.to_lower()
	return "Something is in the way"

func _physics_process(delta: float) -> void:
	super(delta)
	var running := (moving() and waiting.is_empty() and town.line.state.sound_enabled
			and DisplayServer.get_name() != "headless")
	if running != _hum.playing:
		_hum.playing = running

# A second of an electric motor and its pump, without a seam.
static func _hum_loop() -> AudioStreamWAV:
	if _hum_clip:
		return _hum_clip
	var raw := PackedByteArray()
	raw.resize(RATE * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 205
	var filtered := 0.0
	for i in RATE:
		var p := TAU * float(i) / RATE
		filtered = lerpf(filtered, rng.randf_range(-1, 1), 0.12)
		var sample := 0.3 * sin(p * 74) + 0.16 * sin(p * 148 + sin(p * 9)) + 0.08 * sin(p * 444) + 0.22 * filtered
		raw.encode_s16(i * 2, roundi(clampf(sample, -1.0, 1.0) * 30000))
	_hum_clip = AudioStreamWAV.new()
	_hum_clip.format = AudioStreamWAV.FORMAT_16_BITS
	_hum_clip.mix_rate = RATE
	_hum_clip.data = raw
	_hum_clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_hum_clip.loop_end = RATE
	return _hum_clip

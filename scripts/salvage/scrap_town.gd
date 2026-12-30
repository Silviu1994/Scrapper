class_name ScrapTown
extends Node3D

signal cue(sound: String)
signal notice(message: String)

const Storage := preload("res://scripts/salvage/storage_layout.gd")
var shelf_loads: Dictionary[String, String] = {}
const COMPONENT := preload("res://scenes/salvage/scrap_component.tscn")
const LadderStand := preload("res://scripts/ladder/ladder_stand.gd")
const WorktableStand := preload("res://scripts/worktable/worktable_stand.gd")
const RadioStand := preload("res://scripts/factory/radio_stand.gd")
const PictureStand := preload("res://scripts/gear/picture_stand.gd")
var picture: FamilyPicture
const Belongings := preload("res://scripts/belongings/belongings.gd")
var belongings: Belongings
var radio: WorkshopRadio
var ladder: Ladder # Null on a map without the kit, as is the worktable.
var worktable: Worktable
var cart: Cart # Pushed, not carried. Null without the kit too.
var compactor: Compactor # Null without the workshop kit.
var parts: Dictionary[String, ScrapComponent] = {}
var line: ScrapLine
var crawler: Node3D
var player: FirstPersonController
var hand: Node3D
var device := preload("res://scripts/salvage/device_carry.gd").new()
var component_rack := WorkshopRack.new()
var iron_rack := WorkshopRack.new()
var scrapper: Scrapper
var inlet: Node3D
var feed_load: Node3D

# "kit" is the Compactor and the use of what hangs on the workshop. "station" is the Recycler
# that folds out of its side, or null.
# "meanwhile", if given, is waited for after each part with the share of them done: it lets a frame through.
func setup(model: ScrapLine, base: Node3D, tool: Node3D, station: Scrapper, kit: bool, meanwhile := Callable()) -> void:
	line = model
	crawler = base
	player = tool.get_parent().get_parent() as FirstPersonController
	hand = Geo.group(tool, Vector3.ZERO, "Carried")
	crawler.add_child(component_rack)
	component_rack.setup(model, false, tool)
	component_rack.position.z = crawler.stand("components")
	crawler.add_child(iron_rack)
	iron_rack.setup(model, true, tool)
	iron_rack.position.z = crawler.stand("iron")
	scrapper = station
	inlet = station.inlet if station else null
	_add_fittings(kit)
	# The truck and its fittings are clean before any salvaged cargo is restored.
	Geo.clean_salvage_finish(crawler)
	var spawned := 0
	for id: String in line.catalog:
		_spawn(id)
		if meanwhile.is_valid():
			spawned += 1
			await meanwhile.call(float(spawned) / line.catalog.size())
	# Loose things still where they were put lock what they stand on.
	for id: String in line.catalog:
		var under: String = line.catalog[id].get("rests_on", "")
		if under and not line.bolts.has(id):
			_rest_on_shelf(id, under)
	if line.held_device:
		device.lift(self, line.held_device)
	line.shredded.connect(_finish)

# The hooks of the ladder and the worktable and the brackets of the cart are part of the workshop.
# Without the kit they are only seen.
func _add_fittings(kit: bool) -> void:
	var ladder_hooks := LadderStand.new()
	crawler.add_child(ladder_hooks)
	var table_hooks := WorktableStand.new()
	crawler.add_child(table_hooks)
	var cart_brackets := CartStand.new()
	crawler.add_child(cart_brackets)
	if not kit:
		ladder_hooks.decorate()
		table_hooks.decorate()
		cart_brackets.decorate(line.workshop)
		return
	_add_compactor()
	ladder = Ladder.new()
	_add_gear(ladder, ladder_hooks)
	worktable = Worktable.new()
	_add_gear(worktable, table_hooks)
	player.climbable = ladder
	cart = Cart.new()
	add_child(cart)
	cart.setup(self, cart_brackets)
	cart.notice.connect(notice.emit)
	cart.cue.connect(cue.emit)

func _add_gear(gear: Gear, hooks: GearStand) -> void:
	add_child(gear)
	gear.setup(self, hooks)
	gear.notice.connect(notice.emit)
	gear.cue.connect(cue.emit)

# The radio and the picture, each on its shelf in the cab. They can be carried where the workshop's
# kit can be used.
func add_radio(receiver: WorkshopRadio, movable: bool) -> void:
	radio = receiver
	_add_standing(radio, RadioStand.new(), crawler.radio_spot(), movable)

func add_picture(movable: bool) -> void:
	picture = FamilyPicture.new()
	_add_standing(picture, PictureStand.new(), crawler.picture_spot(), movable)

# The player's own things and the bag they come in. After add_picture().
func add_belongings(save: SolSave, fresh: bool) -> void:
	belongings = Belongings.new()
	add_child(belongings)
	belongings.setup(self, save, fresh)

func _add_standing(gear: StandingGear, shelf: GearStand, at: Vector3, movable: bool) -> void:
	crawler.add_child(shelf)
	shelf.position = at
	gear.portable = movable
	_add_gear(gear, shelf)
	# Only seen: nothing to aim at where it never leaves it.
	if not movable:
		shelf.collision_layer = 0

# The workshop's tool in the hands, or null.
func held_gear() -> Gear:
	for gear: Gear in [ladder, worktable, radio, picture]:
		if gear and gear.title == line.held_gear:
			return gear
	return belongings.held() if belongings else null

func _add_compactor() -> void:
	compactor = Compactor.new()
	crawler.add_child(compactor)
	compactor.position = Vector3(Compactor.DOCK.x, Compactor.SIZE.y * 0.5 - crawler.global_position.y, Compactor.DOCK.y)
	compactor.rotation.y = -PI / 2
	compactor.setup(self)
	compactor.notice.connect(notice.emit)
	compactor.cue.connect(cue.emit)
	# The catches on the truck's side that it latches to.
	var dock := Geo.group(crawler, Vector3(0, -0.2, Compactor.DOCK.y), "CompactorDock")
	for z: float in [-0.8, 0.8]:
		Geo.box(dock, Vector3(0.4, 0.09, 0.1), Vector3(3.1, 0, z), Geo.DARK)
		Geo.box(dock, Vector3(0.06, 0.2, 0.16), Vector3(3.31, 0.03, z), Geo.ORANGE)

func _spawn(id: String) -> void:
	if not line.catalog.has(id):
		return
	var part := COMPONENT.instantiate() as ScrapComponent
	add_child(part)
	parts[id] = part
	var spec: Dictionary = line.catalog[id]
	device.restore_pose(spec, line)
	part.build(id, spec, line)
	if not line.detached(id) or id in line.ready:
		return
	if id in line.racked_parts:
		place_on_rack(part)
	elif id in line.dropped:
		var xyz: Array = line.dropped[id]
		_release(part, Vector3(xyz[0], xyz[1], xyz[2]))
	else:
		_stow(part)
		if id == line.held:
			_carry(part)
		elif id == line.shredding and line.shredding_shell_scrap < 0:
			_load_hopper(part)

func sync_storage(rows: Dictionary) -> void:
	sync_frame("storage", Storage.mount(rows))
	Storage.link_walls(line.catalog, rows)

# Keep working bodies and their bolt progress. Update the supporting beam locks.
func sync_frame(id: String, mounted: Dictionary) -> void:
	if mounted.is_empty():
		line.device_positions.erase(id)
		line.device_turns.erase(id)
		line.device_flips.erase(id)
	if mounted.is_empty() and id in line.carted_devices:
		cart.discard(id)
	for key: String in line.catalog.keys():
		var old: Dictionary = line.catalog[key]
		if old.object_id != id:
			continue
		if not mounted.has(key):
			var part := parts[key]
			_lift_from_shelf(key)
			if key in line.carted:
				line.carted.erase(key)
				line.state.inventory_changed.emit()
			part.collision_layer = 0
			part.hide()
			part.queue_free()
			parts.erase(key)
			line.catalog.erase(key)
	for key: String in mounted:
		if line.catalog.has(key):
			line.catalog[key].requires = mounted[key].requires
		else:
			line.catalog[key] = mounted[key]
			_spawn(key)

# Removes a part for good, with its body.
func discard(id: String) -> void:
	var part := parts[id]
	part.collision_layer = 0
	part.hide()
	part.queue_free()
	parts.erase(id)
	line.forget(id)

# Keep stairs under any loads left on the roof, including machines
# that are still partly assembled.
func _cargo_points() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for key: String in line.dropped:
		result.append(parts[key].global_position)
	for id: String in line.device_positions:
		if line.can_lift_device(id):
			var xyz: Array = line.device_positions[id]
			result.append(Vector3(xyz[0], xyz[1], xyz[2]))
	return result

func access_blocker(id: String) -> String:
	var spec: Dictionary = line.catalog.get(id, {})
	var on_lift := _lift_blocker(id)
	if on_lift:
		return on_lift
	if spec.get("occupied", false):
		return line.load_blocker(id)
	if spec.get("deck", false):
		return _on_deck(parts[id])
	if spec.get("frame_slot", "").begins_with("stairs_"):
		var plan: Dictionary = spec.footprint
		var size := Vector2i(plan.size / BuildingModules.FRAME_CELL)
		var frame: Transform3D = plan.pose
		var stair := BuildingBlueprint.Stairs.from_slot(spec.frame_slot, size)
		var footprint := Rect2(-plan.size * 0.5, plan.size).merge(BuildingBlueprint.Stairs.area(stair))
		var local := frame.affine_inverse() * player.global_position
		if local.y > 0.05 and footprint.grow(0.34).has_point(Vector2(local.x, local.z)):
			return "Return to ground level first"
		for point in _cargo_points():
			local = frame.affine_inverse() * point
			if local.y > 0.2 and footprint.grow(0.5).has_point(Vector2(local.x, local.z)):
				return "Bring loose loads downstairs first"
		return ""
	return ""

const LIFT_MOVING := "Wait for the lift"

# Why nothing comes off this part now: its lift is moving, or waits for something in its way.
func _lift_blocker(id: String) -> String:
	var lift := line.catalog.get(id, {}).get("lift") as VehicleLift
	if lift == null or not lift.holds(id):
		return ""
	return lift.waiting if lift.waiting else LIFT_MOVING

# Whatever stands or lies on the boards of a porch has to go before they do.
func _on_deck(part: ScrapComponent) -> String:
	if not part.is_deck():
		return ""
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = part.data.size + Vector3(-0.02, -0.02, 0.24)
	query.shape = box
	query.collision_mask = 2
	query.transform = part.global_transform.translated_local(Vector3.BACK * (box.size.z * 0.5 - part.data.size.z * 0.5 + 0.03))
	query.exclude = [part.get_rid()]
	for contact: Dictionary in get_world_3d().direct_space_state.intersect_shape(query):
		var other := contact.collider as ScrapComponent
		if other and (other.packed or other.data.object_id != part.data.object_id):
			return "Clear the porch floor first"
	return ""

func turn(part: ScrapComponent, index: int, delta: float, mode := "auto") -> bool:
	var on_lift := _lift_blocker(part.id)
	if on_lift:
		notice.emit(on_lift)
		return false
	if access_blocker(part.id):
		return false
	var point: Vector3 = part.global_position + part.data.approach * (part.data.size.z * 0.5 + 0.61)
	point.y = part.data.origin.y + 0.66
	if ScrapLine.portable(part.data) or part.data.has("footprint"):
		point = part.global_position
	elif part.data.has("release") and line.will_release(part.id, index, delta, mode):
		point = _clear_drop(part.data, index)
		if not point.is_finite():
			notice.emit("Make space for a loose part")
			return false
	if not line.turn(part.id, index, delta, point, mode):
		return false
	var amount := line.progress(part.id, index)
	part.update_bolt(index, amount)
	if line.detached(part.id):
		if part.id in line.ready:
			cue.emit("detach")
			notice.emit("Released   /   [ E ] Take " + part.data.title)
			return true
		_release(part, point)
		cue.emit("detach")
		notice.emit("Released   /   Look down and press E")
	elif amount == 1:
		cue.emit("pickup")
	return true

# An internal motor or a horizontal lid must land outside the housing. Try
# the working face first, then nearby clear spaces if earlier loads remain.
func _clear_drop(spec: Dictionary, index: int) -> Vector3:
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.7, 1.4, 0.8)
	query.shape = box
	query.collision_mask = 7
	# Long panels drop near the last fastener.
	var origin: Vector3 = spec.get("drop_origin", spec.origin)
	var offset: Vector3 = spec.release - origin
	if spec.get("drop_at_joint", false):
		origin += spec.basis.x * spec.points[index].x
	# A clear floor patch may be on the other side of a wall. Ignore the
	# source assembly itself, but require a clear path out of its footprint.
	var source: Array[RID] = []
	var building: bool = spec.get("map_symbol") == "building"
	for key: String in parts:
		# Other walls of the same building must still block the drop path.
		var same_object: bool = parts[key].data.get("object_id") == spec.object_id
		if parts[key].packed or (same_object and (not building or parts[key].data.key == spec.key)):
			source.append(parts[key].get_rid())
	var path := PhysicsRayQueryParameters3D.create(origin + Vector3.UP * 0.58, Vector3.ZERO, 3, source)
	for extra: float in [0.0, 1.0, 2.0]:
		for i in 16:
			var angle := ceilf(i * 0.5) * TAU / 16 * (1 if i % 2 else -1)
			var point: Vector3 = origin + offset.rotated(Vector3.UP, angle).normalized() * (offset.length() + extra)
			query.transform.origin = point + Vector3.UP * 0.76
			path.to = point + Vector3.UP * 0.58
			if space.intersect_shape(query, 1).is_empty() and space.intersect_ray(path).is_empty():
				return path.to
	return Vector3.INF

func place_on_rack(part: ScrapComponent) -> void:
	var slot: Array = line.racked_parts[part.id]
	part.pack()
	var center := WorkshopRack.Slots.center(slot, WorkshopRack.Slots.size_of(part.data))
	_release(part, component_rack.to_global(center), Basis.IDENTITY, true)
	part.reparent(component_rack, false)
	var pose := WorkshopRack.Slots.rack_basis(part.loose_size(), part.data.kind == "board")
	part.transform = Transform3D(pose, center)

func _release(part: ScrapComponent, point: Vector3, turn := Basis.IDENTITY, on_shelf := false) -> void:
	part.pack()
	if part.bundle.get_parent() != part:
		part.bundle.reparent(part, false)
	part.bundle.transform = Transform3D.IDENTITY
	part.show()
	part.collision_layer = 2
	part.collision_mask = 3
	var local := crawler.to_local(point)
	# Keep deck loads stable on the factory floor.
	var aboard: bool = not on_shelf and local.y > 0 and absf(local.x) < 2.6 and local.z > 0 and local.z < crawler.front()
	var parent: Node3D = crawler if aboard else self
	if part.get_parent() != parent:
		part.reparent(parent, false)
	part.transform = Transform3D(turn, Vector3.ZERO)
	if aboard:
		var height := part.loose_size().y
		part.position = Vector3(local.x, height * 0.5 + 0.005 if height else 0.145, local.z)
	else:
		part.global_position = point
		part.freeze = on_shelf
		part.sleeping = on_shelf

func _stow(part: ScrapComponent) -> void:
	part.pack()
	part.freeze = true
	part.linear_velocity = Vector3.ZERO
	part.collision_layer = 0
	part.collision_mask = 0
	part.hide()

func _carry(part: ScrapComponent) -> void:
	var size := part.loose_size()
	if size == Vector3.ZERO:
		hand.position = Vector3(-0.175, -0.164, -0.36)
		hand.rotation_degrees = Vector3(19, 11, -7)
		hand.scale = Vector3.ONE * 0.34
	else:
		# Keep the service face clear of the stock display and crosshair.
		var tilt := Basis(Vector3.RIGHT, deg_to_rad(13.0) if size.z < 0.5 else 0.0)
		hand.transform = Transform3D(tilt,
			Vector3(0.20 + size.x * 0.28, -0.19 - size.y * 0.5, -0.43 - size.z * 0.5))
	part.bundle.reparent(hand, false)

func carried_title() -> String:
	return device.members[0].data.object_title if not device.members.is_empty() else ""

const TOO_BIG := "Too big to take on a ladder   /   Climb down first"

func pick_up_device(part: ScrapComponent) -> bool:
	if part.packed or not ScrapLine.device_part(part.data) or not line.can_lift_device(part.data.object_id):
		return false
	if part.data.get("fixed", false):
		var first := line.blocker(part.id) if part.bolts.is_empty() else ""
		notice.emit(first if first else "Too big to carry   /   Take it apart")
		return false
	var loaded := line.loaded_part(part.data.object_id)
	if loaded:
		notice.emit(line.load_blocker(loaded))
		return false
	if player.ladder:
		notice.emit(TOO_BIG)
		return false
	device.lift(self, part.data.object_id)
	for member in device.members:
		_lift_from_shelf(member.id)
	cue.emit("pickup")
	notice.emit("")
	return true

func pick_up(part: ScrapComponent) -> bool:
	var laden := _on_deck(part)
	if laden:
		if not line.hands_full():
			notice.emit(laden)
		return false
	var on_lift := _lift_blocker(part.id)
	if on_lift:
		notice.emit(on_lift)
		return false
	# Nothing that needs both hands, so nobody is ever stuck on a rung with it.
	if player.ladder and Ladder.is_big(part):
		notice.emit(TOO_BIG)
		return false
	if not line.pick_up(part.id):
		var reason := line.mount_blocker(part.id)
		if reason and not line.hands_full():
			notice.emit(reason)
		return false
	_lift_from_shelf(part.id)
	_stow(part)
	_carry(part)
	cue.emit("pickup")
	notice.emit("")
	return true

# Track each attached member so taking a cover off a stored appliance
# cannot release the shelf lock while its frame remains on the plate.
func _lift_from_shelf(id: String) -> void:
	if not shelf_loads.has(id):
		return
	var shelf := shelf_loads[id]
	shelf_loads.erase(id)
	# The worktable is no part and never comes apart, so it locks nothing.
	if parts.has(shelf) and not shelf in shelf_loads.values():
		parts[shelf].data.occupied = false

func _rest_on_shelf(id: String, shelf: String) -> void:
	shelf_loads[id] = shelf
	if parts.has(shelf):
		parts[shelf].data.occupied = true

func drop_at(point: Vector3, shelf_id := "", turn := Basis.IDENTITY) -> bool:
	var on_shelf := not shelf_id.is_empty()
	var on_table := shelf_id == Worktable.ID
	if on_table and not ScrapLine.valid_drop(point):
		return false
	if on_shelf and not on_table and (not parts.has(shelf_id) or shelf_id in line.bolts or not ScrapLine.valid_drop(point) or parts[shelf_id].packed
			or not (parts[shelf_id].data.kind == "shelf" or ScrapLine.device_part(parts[shelf_id].data))):
		return false
	if line.held_device:
		if not on_shelf and not device.clear_position(get_world_3d().direct_space_state, point, player.eyes.global_position, player.tool.reach):
			return false
		if on_shelf:
			for member in device.members:
				_rest_on_shelf(member.id, shelf_id)
		device.set_down(self, point if on_shelf else device.rest(point))
		cue.emit("detach")
		notice.emit("")
		return true
	var id := line.held
	if not line.drop_at(point):
		return false
	if on_shelf:
		_rest_on_shelf(id, shelf_id)
	_release(parts[id], point, turn, on_shelf)
	cue.emit("detach")
	return true

func _load_hopper(part: ScrapComponent) -> void:
	var size: Vector3 = part.data.size
	var fallback_bounds := AABB()
	if part.data.kind == "wall" and is_equal_approx(size.x, 1.0) and is_equal_approx(size.y, 3.0):
		# Use the mounted sheet art at its original size for the loading bed.
		# The pallet and its collision still belong to the original load.
		feed_load = Node3D.new()
		var sheet := part.shell.duplicate(0) as Node3D
		feed_load.add_child(sheet)
		sheet.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)
		# The headless renderer can omit the bounds of batched sheet art.
		var flat_size := Vector3(size.x, size.z + 0.06, size.y)
		fallback_bounds = AABB(-flat_size / 2.0, flat_size)
	else:
		feed_load = part.bundle.duplicate(0) as Node3D
	feed_load.name = "FeedLoad"
	feed_load.transform = Transform3D.IDENTITY
	inlet.add_child(feed_load)
	feed_load.show()
	part.bundle.reparent(inlet, false)
	part.bundle.hide()
	scrapper.stage_load(feed_load, fallback_bounds)

func _finish(id: String) -> void:
	if is_instance_valid(feed_load):
		inlet.remove_child(feed_load)
		feed_load.queue_free()
		feed_load = null
	var part := parts.get(id) as ScrapComponent
	if part and part.bundle and part.bundle.get_parent() == inlet:
		part.bundle.reparent(part, false)
		part.bundle.show()
	cue.emit("pickup")
	notice.emit("Scrap tank   /   %d / %d" % [line.scrap, line.workshop.storage])

func shell_recycler_blocker(shell: Dictionary) -> String:
	if shell.blocker:
		return shell.blocker
	if not scrapper.is_down():
		return "Fold the rollers down first"
	var no_room := line.storage_blocker_for(shell.scrap)
	if no_room:
		return no_room
	return "Recycler busy   /   Keep holding the shell" if line.shredding else ""

func _feed_shell() -> bool:
	var blocker := shell_recycler_blocker(line.held_shell())
	if blocker:
		notice.emit(blocker)
		return false
	if not line.deposit_shell():
		return false
	feed_load = Geo.group(inlet, Vector3.ZERO, "FeedLoad")
	for member in device.members:
		var visual := member.shell.duplicate(0) as Node3D
		feed_load.add_child(visual)
		visual.transform = member.transform * visual.transform
		member.reparent(self, false)
		_stow(member)
	device.preview(Vector3.INF, false)
	device.forget()
	scrapper.stage_load(feed_load, device.bounds)
	notice.emit("Shredding   /   " + line.shredding_title())
	cue.emit("deposit")
	return true

func press_furnace(slot := 0) -> bool:
	if not line.press_furnace(slot):
		notice.emit(line.furnace_blocker(slot))
		return false
	cue.emit("open")
	notice.emit("")
	return true

# What the Smelter says to a carried part. One to keep intact is never sent to the Recycler.
func smelter_refusal() -> String:
	return "Keep intact   /   For the rack" if line.is_valuable(line.held) else "Take scrap to the Recycler outside"

# "tray" is the smelter tray aimed at, or -1 for the machine itself.
func use_machine(title: String, tray := -1) -> bool:
	if line.held_device:
		return _feed_shell() if title == "Recycler" and scrapper else false
	if line.held_gear:
		return false
	var waste := line.waste_destination(line.held)
	if ScrapLine.WASTE_STATIONS.has(title):
		var id := line.held
		if not parts.has(id) or not line.dispose_waste(title):
			notice.emit("Bring %s waste" % " or ".join(ScrapLine.WASTE_STATIONS[title]))
			return false
		parts[id].bundle.reparent(parts[id], false)
		compactor.take(parts[id])
		_stow(parts[id])
		cue.emit("deposit")
		notice.emit("%s %s" % [String(parts[id].data.material).capitalize(),
			"crushed" if parts[id].data.material in ["ceramic", "glass"] else "pressed"])
		return true
	if not waste.is_empty():
		notice.emit("Take this load to the " + waste)
		return false
	if title == "Recycler" and line.held:
		if line.is_valuable(line.held):
			notice.emit("Keep intact   /   For the rack")
			return false
		if not scrapper.is_down():
			notice.emit("Fold the rollers down first")
			return false
		var no_room := line.storage_blocker(line.held)
		if no_room:
			notice.emit(no_room)
			return false
		if not line.deposit():
			notice.emit("Recycler busy   /   Keep holding the part")
			return false
		_load_hopper(parts[line.shredding])
		notice.emit("Shredding   /   " + line.catalog[line.shredding].title)
		cue.emit("deposit")
		return true
	if title != iron_rack.title and title != "Smelter":
		if title == "Recycler" and line.held_iron:
			notice.emit("Return the ingot to the Smelter")
		return false
	if title == "Smelter" and line.held:
		notice.emit(smelter_refusal())
		return false
	var rack := title == iron_rack.title
	var storing := line.held_iron > 0
	var moved := line.put_iron(rack, tray) if storing else line.take_iron(rack, tray)
	if not moved:
		if rack:
			notice.emit(iron_rack.prompt())
		elif storing:
			notice.emit(line.return_blocker(tray))
		elif not line.hands_full():
			var slot := tray if tray >= 0 else maxi(line.free_tray(), 0)
			if line.slots[slot].melting:
				notice.emit("Melting")
			elif not line.furnace_blocker(slot):
				notice.emit("Press the button by the furnace door")
			elif line.shredding:
				notice.emit("Shredding in progress")
			else:
				notice.emit(line.furnace_blocker(slot))
		return false
	cue.emit("deposit" if storing else "pickup")
	notice.emit("")
	return true

class_name ScrapTown
extends Node3D

signal cue(sound: String)
signal notice(message: String)

const Storage := preload("res://scripts/salvage/storage_layout.gd")
var shelf_loads: Dictionary[String, String] = {}
const COMPONENT := preload("res://scenes/salvage/scrap_component.tscn")
const WasteStation := preload("res://scripts/factory/waste_station.gd")
var parts: Dictionary[String, ScrapComponent] = {}
var line: ScrapLine
var crawler: Node3D
var player: FirstPersonController
var hand: Node3D
var device := preload("res://scripts/salvage/device_carry.gd").new()
var component_rack := WorkshopRack.new()
var iron_rack := WorkshopRack.new()
var shredder: ProcessingStation
var inlet: Node3D
var feed_load: Node3D

func setup(model: ScrapLine, base: Node3D, tool: Node3D, station: ProcessingStation) -> void:
	line = model
	crawler = base
	player = tool.get_parent().get_parent() as FirstPersonController
	hand = Geo.group(tool, Vector3.ZERO, "Carried")
	crawler.add_child(component_rack)
	component_rack.setup(model, false, tool)
	crawler.add_child(iron_rack)
	iron_rack.setup(model, true, tool)
	shredder = station
	inlet = station.inlet
	if model.custom_plot:
		_add_waste_station("Wood burner", -4.4, 0.54)
		_add_waste_station("Rubble bin", -6.8, 0.47)
	var openings := {}
	if not model.custom_plot:
		for owner: String in ["shack", "shed", "workshop", "garage_01", "mill_01", "repair_01"]:
			openings[owner] = true
	for id: String in line.catalog:
		if not model.custom_plot and ScrapLine.LAYOUT.retired_building_part(line.catalog[id]) and not line.detached(id):
			continue
		_spawn(id)
		if line.catalog[id].has("enclosure") and line.detached(id):
			openings[line.catalog[id].enclosure] = true
	# Skip mounted furniture and engine components behind opaque shells.
	# Opening any wall, hood or fender reveals the contents from all sides.
	for part: ScrapComponent in parts.values():
		var interior: String = part.data.get("interior", "")
		if interior and not openings.has(interior) and not part.packed:
			part.hide()
	if line.held_device:
		device.lift(self, line.held_device)
	line.wreck_released.connect(_spawn)
	line.state.component_installed.connect(_install_part)
	line.shredded.connect(_finish)

func _add_waste_station(title: String, ramp_offset: float, half_height: float) -> void:
	var waste := WasteStation.new()
	crawler.add_child(waste)
	# Across the ramp from the Shredder, inside the editor's reserved strip.
	waste.position = Vector3(-3.28, half_height - crawler.global_position.y, ramp_offset)
	waste.rotation.y = PI / 2
	waste.setup(title)

func _spawn(id: String) -> void:
	if not line.catalog.has(id) or (not line.custom_plot and ScrapLine.LAYOUT.retired_building_part(line.catalog[id]) and not line.detached(id)):
		return
	var part := COMPONENT.instantiate() as ScrapComponent
	add_child(part)
	parts[id] = part
	var spec: Dictionary = line.catalog[id]
	device.restore_pose(spec, line)
	part.build(id, spec, line)
	if part.data.kind == "road" and not line.detached(id):
		# Walk on the underlying level ground. The tool and loose loads still
		# collide with the steel, but no seam or bolt can catch the player.
		player.add_collision_exception_with(part)
	if part.data.has("power_source") and (line.detached(id) or line.detached(part.data.power_source)):
		part.data.art.switch_off(part.shell)
	if not line.detached(id) or id in line.ready:
		return
	if line.boards_done(id) > 0 and not line.is_valuable(id):
		part.pack()
		part.strip_casing()
	if id in line.racked_parts:
		place_on_rack(part)
	elif id in line.dropped:
		var xyz: Array = line.dropped[id]
		_release(part, Vector3(xyz[0], xyz[1], xyz[2]))
	else:
		_stow(part)
		if id == line.held:
			_carry(part)
		elif id == line.shredding:
			_load_hopper(part)

func sync_storage(rows: Dictionary) -> void:
	sync_frame("storage", Storage.mount(rows))
	Storage.link_walls(line.catalog, rows)

# Keep working bodies and their bolt progress. Refresh the backing panel
# when its shelf brackets change, and update the supporting beam locks.
func sync_frame(id: String, mounted: Dictionary) -> void:
	if mounted.is_empty():
		line.device_positions.erase(id)
		line.device_turns.erase(id)
	for key: String in line.catalog.keys():
		var old: Dictionary = line.catalog[key]
		if old.object_id != id:
			continue
		if not mounted.has(key) or old.get("shelf_rows", []) != mounted[key].get("shelf_rows", []):
			var part := parts[key]
			_lift_from_shelf(key)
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

# Keep stairs and decks under any loads placed upstairs, including machines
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
	if spec.get("occupied", false):
		return "Empty this shelf first"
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
	if spec.get("kind") not in ["floor", "stairs"] or line.detached(id):
		return ""
	var plan: Dictionary = spec.footprint
	var inverse: Transform3D = plan.pose.affine_inverse()
	var half: Vector2 = plan.size * 0.5
	var feet: Vector3 = inverse * player.global_position
	if feet.y > 0.05 and absf(feet.x) <= half.x + 0.34 and absf(feet.z) <= half.y + 0.34:
		return "Return to ground level first"
	for point in _cargo_points():
		var cargo: Vector3 = inverse * point
		# A pallet rests with its origin 14 cm above the supporting surface.
		if cargo.y > 0.2 and absf(cargo.x) <= half.x + 0.5 and absf(cargo.z) <= half.y + 0.5:
			return "Bring loose loads downstairs first"
	return ""

func turn(part: ScrapComponent, index: int, delta: float, mode := "auto", from_back := false) -> bool:
	if access_blocker(part.id):
		return false
	var point: Vector3 = part.global_position + part.data.approach * (part.data.size.z * 0.5 + 0.61)
	point.y = 0.66
	if ScrapLine.portable(part.data) or part.data.has("footprint"):
		point = part.global_position
	elif part.data.has("release") and line.will_release(part.id, index, delta, mode):
		point = _clear_drop(part.data, index, from_back)
		if not point.is_finite():
			notice.emit("Make space for a loose part")
			return false
	if not line.turn(part.id, index, delta, point, mode):
		return false
	var amount := line.progress(part.id, index)
	part.update_bolt(index, amount)
	if line.detached(part.id):
		if part.data.has("powers"):
			var powered: ScrapComponent = parts[part.data.powers]
			powered.data.art.switch_off(powered.shell)
		if part.data.has("power_source"):
			part.data.art.switch_off(part.shell)
		if part.id in line.ready:
			cue.emit("detach")
			notice.emit("Released   /   [ E ] Take " + part.data.title)
			return true
		_release(part, point)
		if part.data.has("enclosure"):
			for interior: ScrapComponent in parts.values():
				if not interior.packed and interior.data.get("interior") == part.data.enclosure:
					interior.show()
		cue.emit("detach")
		notice.emit("Released   /   Look down and press E")
	elif amount == 1:
		cue.emit("pickup")
	return true

# Both manual and automatic drops need room for the entire pallet. Leave the
# last stretch of the upper landing clear for the turn onto the stairs.
func deck_clearance(plan: Dictionary, point: Vector3) -> bool:
	var local: Vector3 = plan.pose.affine_inverse() * point
	# The walking surface ends at the inner side of the perimeter posts.
	var edge: Vector2 = plan.size * 0.5 - Vector2.ONE * (0.52 + BuildingModules.POST * 0.5)
	var gap: Vector2 = plan.stair_opening * 0.5
	if absf(local.x) > edge.x or absf(local.z) > edge.y:
		return false
	# Reserve a 1.4 m wide path off the top of the flight. Outside that
	# path a load can sit beside the landing but never overhang the hole.
	if absf(local.x) < 1.22 and local.z < 0 and local.z > -gap.y - 1.72:
		return false
	return absf(local.x) >= gap.x + 0.52 or absf(local.z) >= gap.y + 0.52

# An internal motor or a horizontal lid must land outside the housing. Try
# the working face first, then nearby clear spaces if earlier loads remain.
func _clear_drop(spec: Dictionary, index: int, from_back := false) -> Vector3:
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.7, 1.4, 0.8)
	query.shape = box
	query.collision_mask = 7
	# Long panels and cables drop near the last fastener.
	var origin: Vector3 = spec.get("drop_origin", spec.origin)
	var offset: Vector3 = spec.release - origin
	var upper: bool = spec.get("upper", false)
	if upper and spec.kind == "roof":
		# Roof bolts point down, so project the final bolt onto the deck and
		# search horizontally instead of sending the load through the floor.
		origin += spec.basis.y * spec.points[index].y
		offset = spec.footprint.pose.basis.z * offset.length()
	if from_back and spec.get("partition", false):
		# Start the same clearance search at the face the player worked on.
		origin -= spec.approach * spec.size.z
		offset = -offset
	if spec.kind == "cable" or spec.get("drop_at_joint", false):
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
			if upper:
				if not deck_clearance(spec.footprint, point):
					continue
				var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.3, point + Vector3.DOWN * 0.05, 3)
				var deck := space.intersect_ray(ray).get("collider") as ScrapComponent
				if not deck or deck.packed or deck.data.kind != "floor" or deck.data.object_id != spec.object_id:
					continue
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
	if part.data.kind == "road" and not part.packed:
		player.remove_collision_exception_with(part)
	part.pack()
	if part.bundle.get_parent() != part:
		part.bundle.reparent(part, false)
	part.bundle.transform = Transform3D.IDENTITY
	part.show()
	part.collision_layer = 2
	part.collision_mask = 3
	var local := crawler.to_local(point)
	# Keep deck loads stable on the factory floor.
	var aboard := not on_shelf and local.y > 0 and absf(local.x) < 2.6 and local.z > 0 and local.z < 12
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

func capture_positions() -> void:
	# Save settled physical positions, including any moved by the player.
	for id: String in line.dropped:
		var point := parts[id].global_position
		line.dropped[id] = [point.x, point.y, point.z]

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

func pick_up_device(part: ScrapComponent) -> bool:
	if part.packed or not ScrapLine.device_part(part.data) or not line.can_lift_device(part.data.object_id):
		return false
	device.lift(self, part.data.object_id)
	for member in device.members:
		_lift_from_shelf(member.id)
	cue.emit("pickup")
	notice.emit("")
	return true

func pick_up(part: ScrapComponent) -> bool:
	if not line.pick_up(part.id):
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
	if not shelf in shelf_loads.values():
		parts[shelf].data.occupied = false

func _rest_on_shelf(id: String, shelf: String) -> void:
	shelf_loads[id] = shelf
	parts[shelf].data.occupied = true

func drop_at(point: Vector3, shelf_id := "", turn := Basis.IDENTITY) -> bool:
	var on_shelf := not shelf_id.is_empty()
	if on_shelf and (not parts.has(shelf_id) or shelf_id in line.bolts or not ScrapLine.valid_drop(point)
			or parts[shelf_id].data.kind != "shelf" or not parts[shelf_id].data.get("storage", false)):
		return false
	if line.held_device:
		if not on_shelf and not device.clear_position(get_world_3d().direct_space_state, point, player.eyes.global_position, player.tool.reach):
			return false
		if on_shelf:
			for member in device.members:
				_rest_on_shelf(member.id, shelf_id)
		device.set_down(self, point)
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
	shredder.stage_load(feed_load, fallback_bounds)

func _install_part(id: String) -> void:
	var part := parts[id]
	part.bundle.reparent(part, false)
	_stow(part)
	if part.data.kind == "wreck":
		parts.erase(id)
		part.queue_free()

func _finish(id: String) -> void:
	var part := parts[id]
	if is_instance_valid(feed_load):
		inlet.remove_child(feed_load)
		feed_load.queue_free()
		feed_load = null
	part.bundle.reparent(part, false)
	part.bundle.show()
	if part.data.kind == "wreck":
		parts.erase(id)
		part.queue_free()
	cue.emit("pickup")
	notice.emit("Shredder   /   %d ready to collect" % line.output)

func use_machine(title: String) -> bool:
	if line.held_device:
		return false
	var waste := line.waste_destination(line.held)
	if ScrapLine.WASTE_STATIONS.has(title):
		var id := line.held
		if not parts.has(id) or not line.dispose_waste(title):
			notice.emit("Bring %s waste" % ScrapLine.WASTE_STATIONS[title])
			return false
		parts[id].bundle.reparent(parts[id], false)
		_stow(parts[id])
		cue.emit("deposit")
		notice.emit("Wood burned" if title == "Wood burner" else "Ceramic discarded")
		return true
	if not waste.is_empty():
		notice.emit("Take this load to the " + waste)
		return false
	if title == iron_rack.title or (title == "Smelter" and (line.held_iron or not line.shreds)):
		var rack := title == iron_rack.title
		var storing := line.held_iron > 0
		var moved := line.put_iron(rack) if storing else line.take_iron(rack)
		if not moved:
			if rack:
				notice.emit(iron_rack.prompt())
			elif not line.hands_full():
				if line.pending:
					notice.emit("Smelting in progress")
				elif line.scrap_remainder:
					notice.emit("Add %d more scrap for an ingot" % (ScrapLine.SCRAP_PER_INGOT - line.scrap_remainder))
				else:
					notice.emit("Collect scrap from the Shredder")
			return false
		cue.emit("deposit" if storing else "pickup")
		notice.emit("")
		return true
	if line.held_iron:
		notice.emit("Store at the iron rack or return to Smelter")
		return false
	if title == "Shredder":
		if line.held:
			if line.is_valuable(line.held):
				notice.emit("Keep intact   /   Workbench or rack")
				return false
			if not line.deposit():
				notice.emit("Shredder busy   /   Keep holding the part")
				return false
			_load_hopper(parts[line.shredding])
			notice.emit("Shredding   /   " + line.catalog[line.shredding].title)
		elif line.collect():
			notice.emit("%d scrap in hand   /   E at Smelter" % line.shreds)
		elif line.state.carried() > 0:
			var amount := line.state.deposit()
			notice.emit("Unloaded %d units   /   Processing" % amount)
		else:
			notice.emit("Shredder busy" if line.shredding else "Bring a salvage load")
			return false
	elif title == "Smelter":
		if not line.feed():
			notice.emit("Collect scrap from the Shredder")
			return false
		if line.pending:
			notice.emit("Smelting   /   %d queued   ·   %d scrap saved" % [line.pending, line.scrap_remainder])
		else:
			notice.emit("Saved %d of %d scrap" % [line.scrap_remainder, ScrapLine.SCRAP_PER_INGOT])
	else:
		return false
	cue.emit("deposit")
	return true

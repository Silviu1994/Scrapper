class_name Cart
extends Station

# The workshop's push cart: flat loads, or one bulky thing, on its deck and small parts in its bin. A workshop tool like the
# ladder, but pushed instead of carried: not salvage, never saved. Its loads stay the parts they
# were; ScrapLine says which are on it.
signal notice(message: String)
signal cue(sound: String)

const Art := preload("res://scripts/cart/cart_art.gd")
const Loads := preload("res://scripts/cart/cart_loads.gd")
const Push := preload("res://scripts/cart/cart_push.gd")
const DeviceCarry := preload("res://scripts/salvage/device_carry.gd")
const ID := "cart"
const UNLOAD := "Unload the cart first"
const STEP_OFF := "Step off the cart first"
const EDGE := 0.1 # This far inside a load, a player beside the cart is in it.
# Where to stand it when it is taken down: how far out from the truck's middle, then where along it
# the player stands and which way they face.
const BESIDE := [4.35, 4.8, 5.4, 6.1]
const ALONG := [[-0.1, 1.0], [2.9, -1.0], [-1.0, 1.0], [0.9, 1.0], [4.0, -1.0], [-2.2, 1.0], [5.2, -1.0]]

var town: ScrapTown
var player: FirstPersonController
var stand: CartStand
var handle := CartHandle.new()
var size: WorkshopSize
var pushed := false
var _handle_art: Node3D
var _wheels: Array[Node3D] = []
var _aboard: Array[ScrapComponent] = []
var _boxes: Array[AABB] = [] # Where each loaded part is.
var _arms: Node3D
var _stops: Node3D
var reach := 0.0 # How far the support arms are out, or are sliding to.
var _slide: Tween
# The appliances on the deck by object id: {"carry", "holder", "facing", "box"}.
var _devices := {}

func setup(world: ScrapTown, on: CartStand) -> void:
	town = world
	player = world.player
	stand = on
	size = world.line.workshop
	title = "Cart"
	name = "Cart"
	collision_mask = 0
	var art := Art.build(self, size)
	_handle_art = art.handle
	_wheels = art.wheels
	_arms = art.arms
	_stops = art.stops
	_solids()
	handle.cart = self
	handle.title = "Cart handle"
	handle.name = "CartHandle"
	handle.collision_mask = 0
	add_child(handle)
	town.line.state.inventory_changed.connect(arrange)
	go_home()

# What is seen is what can be aimed at, so the bin is open from above.
func _solids() -> void:
	var half := size.cart_deck.x * 0.5
	var deck := Art.deck_area(size)
	_box(self, Vector3(half * 2.0, 0.12, deck.size.y), Vector3(0, Art.DECK_TOP - 0.06, deck.get_center().y))
	var long := size.cart_bin
	var mid := Art.BIN_BACK - long * 0.5
	var high := Art.BIN_RIM - Art.BIN_FLOOR
	_box(self, Vector3(half * 2.0, 0.05, long), Vector3(0, Art.BIN_FLOOR - 0.025, mid))
	for z: float in [Art.BIN_BACK - Art.WALL * 0.5, Art.BIN_BACK - long + Art.WALL * 0.5]:
		_box(self, Vector3(half * 2.0, high, Art.WALL), Vector3(0, Art.BIN_FLOOR + high * 0.5, z))
	for side: int in [-1, 1]:
		_box(self, Vector3(Art.WALL, high, long), Vector3(side * (half - Art.WALL * 0.5), Art.BIN_FLOOR + high * 0.5, mid))
		for z: float in Art.axles(size):
			_box(self, Vector3(Art.TYRE, Art.RADIUS * 2.0, Art.RADIUS * 2.0), Vector3(side * Art.wheel_x(size), Art.RADIUS, z))
	_box(handle, Vector3(Art.GRIP_WIDTH + 0.06, 0.16, 0.14), Vector3(0, Art.GRIP, 0))
	for side: int in [-1, 1]:
		var tube := _box(handle, Vector3(0.09, 0.4, 0.09),
				(Art.PIVOT + Vector3(0, Art.GRIP, 0)) * 0.5 + Vector3(side * 0.32, 0, 0))
		tube.rotation.x = atan2(-Art.PIVOT.z, Art.GRIP - Art.PIVOT.y)

func _box(body: CollisionObject3D, extent: Vector3, at: Vector3) -> CollisionShape3D:
	var box := BoxShape3D.new()
	box.size = extent
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = at
	body.add_child(shape)
	return shape

# The room it takes while rolling, loads and all.
func bulk() -> Array[AABB]:
	var front := Art.front(size)
	var half := Art.wheel_x(size) + Art.TYRE * 0.5 + 0.02
	var found: Array[AABB] = [AABB(Vector3(-half, 0.06, front - 0.03), Vector3(half * 2.0, 0.59, -front - 0.13)),
			AABB(Vector3(-0.42, 0.66, -0.18), Vector3(0.84, 0.34, 0.23))]
	for box in _boxes:
		found.append(box.grow(-0.005))
	for one: Dictionary in _devices.values():
		found.append(one.box.grow(-0.005))
	return found

func own_bodies() -> Array[RID]:
	var found: Array[RID] = [get_rid(), handle.get_rid()]
	for part in _riding():
		found.append(part.get_rid())
	return found

# Every body on it.
func _riding() -> Array[ScrapComponent]:
	var found: Array[ScrapComponent] = _aboard.duplicate()
	for one: Dictionary in _devices.values():
		found.append_array(one.carry.members)
	return found

func laden() -> bool:
	return not town.line.carted.is_empty() or not town.line.carted_devices.is_empty()

func at_home() -> bool:
	return get_parent() == stand

func go_home() -> void:
	_hang_on(stand, Art.FOLDED)
	transform = CartStand.hung(size)
	stand.show_hung(true, size)

func _hang_on(keeper: Node, fold: float) -> void:
	if get_parent() != keeper:
		reparent(keeper, false)
	_handle_art.rotation.x = fold
	var down := keeper == stand
	collision_layer = 0 if down else 2
	handle.collision_layer = collision_layer

# On its wheels at this place.
func stand_at(at: Transform3D) -> void:
	stand.show_hung(false, size)
	_hang_on(town, 0.0)
	global_transform = at
	force_update_transform()
	handle.force_update_transform()

func spin(angle: float) -> void:
	for wheel in _wheels:
		wheel.rotate_x(-angle)

func roll(direction: Vector3, delta: float) -> void:
	Push.roll(self, direction, delta)

# How full it is, from 0 to 1.
func fill() -> float:
	if _wholes():
		return 1.0
	return float(town.line.carted.size()) / (size.cart_loads * 2)

func count(place: String) -> int:
	return town.line.carted.reduce(func(sum: int, id: String) -> int:
		return sum + int(Loads.place_for(_size_of(town.parts[id])) == place), 0)

# Whole appliances and bulky parts, each in place of the sheets.
func _wholes() -> int:
	return town.line.carted_devices.size() + count(Loads.BULK)

func _whole_title() -> String:
	if town.line.carted_devices:
		return _device_title(town.line.carted_devices[0]).to_lower()
	for id: String in town.line.carted:
		if Loads.place_for(_size_of(town.parts[id])) == Loads.BULK:
			return town.parts[id].data.title.to_lower()
	return ""

# The length of deck they use.
func _taken() -> float:
	var taken := 0.0
	for one: Dictionary in _devices.values():
		taken += one.box.size.z + Loads.GAP
	return taken

# And with the bulky parts already on, for one more whole thing.
func _used() -> float:
	var used := _taken()
	for i in _boxes.size():
		if Loads.place_for(_size_of(town.parts[town.line.carted[i]])) == Loads.BULK:
			used += _boxes[i].size.z + Loads.GAP
	return used

func _loads(extra := "") -> Array:
	var ids := town.line.carted.duplicate()
	if extra:
		ids.append(extra)
	return ids.map(func(id: String) -> Dictionary:
		var part := town.parts[id]
		return {"id": id, "size": _size_of(part), "drawn": _drawn(part)})

# How far below and above its middle the art of a load reaches, where that is past its box: trims
# and ribs, so that a stack does not sink into itself. Never more than a little.
func _drawn(part: ScrapComponent) -> Vector2:
	var half := _size_of(part).y * 0.5
	var found := Vector2(-half, half)
	if not part.packed:
		return found
	var to_part := part.global_transform.affine_inverse()
	for art: VisualInstance3D in part.bundle.find_children("*", "VisualInstance3D", true, false):
		if art is Label3D or not art.is_visible_in_tree():
			continue
		var box: AABB = to_part * art.global_transform * art.get_aabb()
		if box.size:
			found.x = minf(found.x, box.position.y - part.shape.position.y)
			found.y = maxf(found.y, box.end.y - part.shape.position.y)
	return Vector2(maxf(found.x, -half - 0.06), minf(found.y, half + 0.06))

func _size_of(part: ScrapComponent) -> Vector3:
	return (part.shape.shape as BoxShape3D).size

# Lay every load where it belongs, and give back the ones taken off.
func arrange() -> void:
	for part in _aboard.duplicate():
		if not is_instance_valid(part) or part.id not in town.line.carted:
			_aboard.erase(part)
			if is_instance_valid(part) and part.get_parent() == self:
				part.reparent(town, true)
	for id: String in _devices.keys():
		if id not in town.line.carted_devices:
			_devices[id].holder.queue_free()
			_devices.erase(id)
	_arrange_devices()
	var places := Loads.arrange(_loads(), size, _taken())
	_boxes.clear()
	for id: String in town.line.carted:
		var part := town.parts[id]
		if part not in _aboard:
			_aboard.append(part)
		if part.get_parent() != self:
			part.reparent(self, false)
		if part.bundle.get_parent() != part:
			part.bundle.reparent(part, false)
		part.bundle.transform = Transform3D.IDENTITY
		var pose: Transform3D = places[id].pose
		part.transform = Transform3D(pose.basis, pose.origin - pose.basis * part.shape.position)
		part.freeze = true
		part.collision_layer = 2
		part.collision_mask = 0
		part.show()
		part.force_update_transform()
		_boxes.append(places[id].box)
	_suit()

# The arms slide out under a load longer than the deck, and the stops make way for a wide one.
func _suit() -> void:
	var front := Art.front(size)
	var end := front
	var wide := 0.0
	for box: AABB in _boxes + _devices.values().map(func(one: Dictionary) -> AABB: return one.box):
		end = minf(end, box.position.z)
		wide = maxf(wide, box.size.x)
	_stops.visible = wide <= size.cart_deck.x - 0.08
	var out := maxf(0.0, front - end - 0.1)
	if is_equal_approx(out, reach):
		return
	if _slide:
		_slide.kill()
	_slide = create_tween()
	_slide.tween_method(func(at: float) -> void: Art.reach(_arms, at), reach, out, 0.3)
	reach = out

func _arrange_devices() -> void:
	var taken := 0.0
	for id: String in town.line.carted_devices:
		if id not in _devices:
			continue
		var one: Dictionary = _devices[id]
		var spot := Loads.stand(one.carry.bounds, one.facing, size, taken)
		one.holder.transform = spot.pose
		one.box = spot.box
		taken += spot.box.size.z + Loads.GAP
		for part: ScrapComponent in one.carry.members:
			part.force_update_transform()

# The plot editor removed the object that stood here.
func discard(id: String) -> void:
	town.line.carted_devices.erase(id)
	_devices[id].carry.forget()
	_devices[id].holder.queue_free()
	_devices.erase(id)
	town.line.state.inventory_changed.emit()

# The appliance on the cart this body belongs to, or nothing.
func _device_at(target: Node3D) -> String:
	var part := target as ScrapComponent
	for id: String in _devices:
		if part and part in _devices[id].carry.members:
			return id
	return ""

func _device_title(id: String) -> String:
	return _devices[id].carry.members[0].data.object_title

# Is this the cart, its handle, its brackets or something on it?
func owns(target: Node3D) -> bool:
	# Pushing, only the brackets have anything to say.
	if pushed:
		return target == stand
	return target != null and (target == self or target == handle or target == stand or _is_load(target)
			or not _device_at(target).is_empty())

func _is_load(target: Node3D) -> bool:
	var part := target as ScrapComponent
	return part != null and part.id in town.line.carted and town.line.hands_full()

# E. False where the cart has nothing to do with it.
func interact(target: Node3D) -> bool:
	if pushed:
		if target != stand:
			let_go()
		elif laden():
			notice.emit(UNLOAD)
		else:
			let_go()
			go_home()
			cue.emit("deposit")
		return true
	var device := _device_at(target)
	var on_cart := target != null and (target == self or target == handle or _is_load(target) or not device.is_empty())
	# With a tool in the hands the cart is left alone: E sets the tool down, as anywhere.
	if town.line.held_gear:
		return false
	if town.line.hands_full():
		if on_cart:
			load_held()
		return on_cart or target == stand
	if device:
		take_off(device)
		return true
	if target == handle:
		grab()
	elif target == stand:
		if at_home():
			take_down()
		elif laden():
			notice.emit(UNLOAD)
		else:
			go_home()
			cue.emit("pickup")
			notice.emit("The cart is back on its brackets")
	return target == handle or target == stand or target == self

# Why what is in the hands can't go on, or nothing.
func load_blocker() -> String:
	var line := town.line
	if line.held_device:
		return _device_blocker()
	if line.held_iron:
		return "No ingots on the cart"
	if line.held_gear:
		return "Put the %s down first" % line.held_gear
	var held := _size_of(town.parts[line.held])
	var place := Loads.place_for(held)
	if place.is_empty():
		return "Too big for the cart"
	if place == Loads.BULK:
		var reason := _whole_blocker()
		if reason:
			return reason
		# The first may stick out as far as it is long; another must still fit behind it.
		if _wholes() and not Loads.fits_behind(held, size, _used()):
			return "Take the %s off first" % _whole_title()
	elif place == Loads.DECK and _wholes():
		return "Take the %s off first" % _whole_title()
	elif count(place) >= size.cart_loads:
		return "The %s is full" % place
	# Where it would lie, and anything that would move for it, must be free.
	var next := Loads.arrange(_loads(line.held), size, _taken())
	for id: String in next:
		var box: AABB = next[id].box
		if not _boxes.any(func(was: AABB) -> bool: return was.is_equal_approx(box)):
			if _around_player(box):
				return STEP_OFF
			if not _room_for(box):
				return "No room for it here"
	return ""

# Why nothing that needs the deck to itself can go on.
func _whole_blocker() -> String:
	if count(Loads.DECK):
		return "Clear the deck first"
	if _wholes() >= size.cart_appliances:
		return "Take the %s off first" % _whole_title()
	return ""

func _device_blocker() -> String:
	var reason := _whole_blocker()
	if reason:
		return reason
	var spot := Loads.stand(town.device.bounds, _facing(), size, _used())
	if spot.is_empty():
		return "Take the %s off first" % _whole_title() if _wholes() else "Too big for the cart"
	if _around_player(spot.box):
		return STEP_OFF
	return "" if _room_for(spot.box) else "No room for it here"

# How the carried appliance is turned, seen from the cart.
func _facing() -> Basis:
	return (global_basis.inverse() * town.device.orientation).orthonormalized()

# Would the player be left in this much more of the cart? Standing on the deck, any part of the body
# counts. Standing beside it only the middle does, so that the edge of a wide sheet is not in the way.
func _around_player(box: AABB) -> bool:
	var at := to_local(player.global_position)
	var feet := Vector2(at.x, at.z)
	var body := player.collider.shape as CapsuleShape3D
	var reach := body.radius if Art.deck_area(size).has_point(feet) else -EDGE
	return (Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(reach).has_point(feet)
			and box.position.y < at.y + body.height and box.end.y > at.y + 0.01)

# Would this much more of the cart be free where it stands? It must not be loaded into a wall.
func _room_for(box: AABB) -> bool:
	var shape := BoxShape3D.new()
	shape.size = box.size - Vector3.ONE * 0.01
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 7
	query.transform = global_transform.translated_local(box.get_center())
	query.exclude = own_bodies() + [player.get_rid()]
	return (get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
			and Push.folding_into(self, shape.size, query.transform) == null)

func load_held() -> bool:
	var reason := load_blocker()
	if reason:
		notice.emit(reason)
		return false
	if town.line.held_device:
		var holder := Geo.group(self, Vector3.ZERO, "Appliance")
		_devices[town.line.held_device] = {"carry": town.device, "holder": holder, "facing": _facing(), "box": AABB()}
		town.device.stow(holder)
		town.device = DeviceCarry.new()
		town.line.load_cart_device()
	else:
		town.line.load_cart()
	cue.emit("deposit")
	notice.emit("")
	return true

# The whole appliance back into the hands, exactly as it was.
func take_off(id: String) -> bool:
	if player.ladder:
		notice.emit(ScrapTown.TOO_BIG)
		return false
	if town.line.hands_full():
		return false
	town.device = _devices[id].carry
	town.device.take_up(town)
	town.line.take_cart_device(id)
	cue.emit("pickup")
	notice.emit("")
	return true

# Off the brackets to the ground beside the truck, with the handle in hand.
func take_down() -> bool:
	if player.ladder:
		notice.emit(ScrapTown.TOO_BIG)
		return false
	var crawler := town.crawler
	for out: float in BESIDE:
		for row: Array in ALONG:
			var at := crawler.to_global(Vector3(out, 0, row[0]))
			at.y = 0.02
			var way: Vector3 = crawler.global_basis.z * row[1]
			var yaw := atan2(-way.x, -way.z)
			var next := Push.pose(at, yaw)
			if Push.clear(self, next) and _room_for_player(at):
				stand_at(next)
				_take_hold(at)
				player.eyes.rotation.x = -0.5
				return true
	notice.emit("No room beside the truck for the cart")
	return false

# Take the handle of the cart where it stands.
func grab() -> bool:
	if player.ladder:
		notice.emit(ScrapTown.TOO_BIG)
		return false
	var at := to_global(Vector3(0, 0, Push.HOLD))
	at.y = player.global_position.y
	if not _room_for_player(at):
		notice.emit("No room to stand at the handle")
		return false
	_take_hold(at)
	return true

func _room_for_player(at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.collider.shape
	query.transform = Transform3D(Basis.IDENTITY, at + player.collider.position + Vector3.UP * 0.02)
	query.collision_mask = player.collision_mask
	query.exclude = own_bodies() + [player.get_rid()]
	var space := get_world_3d().direct_space_state
	return space.intersect_shape(query, 1).is_empty() and not space.intersect_ray(PhysicsRayQueryParameters3D.create(
			at + Vector3.UP * 0.3, at + Vector3.DOWN * 0.3, 3, query.exclude)).is_empty()

func _take_hold(at: Vector3) -> void:
	pushed = true
	town.line.held_gear = ID
	player.global_position = at
	player.global_rotation.y = global_rotation.y
	player.velocity = Vector3.ZERO
	player.pushing = self
	# The hands are on it: it is in front of the player, never in their way.
	for body: CollisionObject3D in [self, handle] + _riding():
		player.add_collision_exception_with(body)
	cue.emit("pickup")
	notice.emit("")

# It stays exactly where it is.
func let_go() -> void:
	if not pushed:
		return
	pushed = false
	town.line.held_gear = ""
	player.pushing = null
	player.velocity = Vector3.ZERO
	for body: CollisionObject3D in [self, handle] + _riding():
		player.remove_collision_exception_with(body)
	cue.emit("detach")

# [title, what is on it, what can be done, whether it can].
func card(target: Node3D) -> Array:
	var sheets := size.cart_loads if _wholes() else count(Loads.DECK)
	var stock := "Deck %d/%d  ·  Bin %d/%d" % [sheets, size.cart_loads, count(Loads.BIN), size.cart_loads]
	var line := town.line
	if target == stand:
		if pushed:
			return ["Cart brackets", stock, UNLOAD if laden() else "[ E ]   Hang the cart up", not laden()]
		if line.hands_full():
			return ["Cart brackets", stock,
					"Put the %s down first" % line.held_gear if line.held_gear else "Empty your hands first", false]
		if at_home():
			return ["Cart brackets", stock, "[ E ]   Take the cart down", true]
		return ["Cart brackets", stock, UNLOAD if laden() else "[ E ]   Bring the cart back", not laden()]
	if pushed:
		return ["Cart", stock, "[ E ]   Let go", true]
	if line.hands_full():
		var reason := load_blocker()
		var bin := line.held and Loads.place_for(_size_of(town.parts[line.held])) == Loads.BIN
		var into := "[ E ]   Load it %s" % ("into the bin" if bin else "on the deck")
		return ["Cart", stock, reason if reason else into, reason.is_empty()]
	var device := _device_at(target)
	if device:
		return [_device_title(device), stock, "[ E ]   Take it off the cart", true]
	if target == handle:
		return ["Cart handle", stock, "[ E ]   Push the cart", true]
	return ["Cart", stock, "Take the handle to push it", true]

# The key bar's rows, [caps, text, dim], or none where the cart changes nothing.
func keys(target: Node3D) -> Array:
	if pushed:
		if target == stand:
			return [[["E"], "Hang up", laden()], [["G"], "Let go", false]]
		return [[["E", "G"], "Let go", false]]
	var device := _device_at(target)
	if device and not town.line.hands_full():
		return [[["E"], "Take off", false]]
	if (not (target == self or target == handle or _is_load(target) or device) or not town.line.hands_full()
			or town.line.held_gear):
		return []
	var rows := [[["E"], "Load", not load_blocker().is_empty()], [["G"], "Set down", false]]
	if town.line.held_device or town.line.held and ScrapLine.device_part(town.parts[town.line.held].data):
		rows.append([["R"], "Rotate", false])
	if town.line.held_device and town.device.can_turn_over():
		rows.append([["T"], "Turn over", false])
	return rows

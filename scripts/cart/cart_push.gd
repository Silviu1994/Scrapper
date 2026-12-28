extends RefCounted

# How the cart rolls. The player holds the grip and walks; the cart stays in front and turns after
# them. It never goes into anything and only rolls on flat ground outside: a step that would not fit
# is not taken, and the player stops with it.
const Art := preload("res://scripts/cart/cart_art.gd")
const HOLD := 0.46 # From the grip back to the middle of the player.
const SPEED := Vector2(3.1, 1.8) # Metres a second, empty and full.
const TURN := Vector2(3.4, 1.9) # Radians a second, empty and full.
const FLAT := 0.99
const GROUND := 0.05 # How far from the ground's height still counts as the ground.
const RAMP := Rect2(-2.05, -4.2, 4.1, 4.35) # The truck's ramp, in its own (x, z).
const TAIL := Rect2(-2.05, -0.1, 4.1, 1.1) # Under the truck, all that is out of bounds with the ramp up.

# Where the cart stands when the player is here and it faces this way.
static func pose(at: Vector3, yaw: float) -> Transform3D:
	var facing := Basis(Vector3.UP, yaw)
	return Transform3D(facing, Vector3(at.x, 0, at.z) + facing * Vector3(0, 0, -HOLD))

static func roll(cart: Cart, direction: Vector3, delta: float) -> void:
	var player := cart.player
	var fill := cart.fill()
	var yaw := cart.global_rotation.y
	var turned := rotate_toward(yaw, player.global_rotation.y, lerpf(TURN.x, TURN.y, fill) * delta)
	var move := Vector3.ZERO
	if direction:
		move = (player.global_basis * direction).slide(Vector3.UP).normalized() * lerpf(SPEED.x, SPEED.y, fill)
	var fall := 0.0 if player.is_on_floor() else player.velocity.y - 15.0 * delta
	var before := cart.global_position
	# All of it, else whatever part of it there is room for.
	var tries: Array = [[move, turned]]
	if move:
		tries += [[move, yaw], [Vector3(move.x, 0, 0), turned], [Vector3(0, 0, move.z), turned],
				[Vector3(move.x, 0, 0), yaw], [Vector3(0, 0, move.z), yaw]]
	tries.append([Vector3.ZERO, turned])
	# Turning about its own middle, when the far end has no room to swing round the player.
	if turned != yaw:
		var middle := Vector3(0, 0, (Art.front(cart.size) - cart.reach) * 0.5)
		var origin: Vector3 = cart.global_transform * middle - Basis(Vector3.UP, turned) * middle
		var shift := (origin + Basis(Vector3.UP, turned) * Vector3(0, 0, HOLD) - player.global_position) / delta
		shift.y = 0
		tries += [[shift + move, turned], [shift, turned]]
	for one: Array in tries:
		if _try(cart, one[0] + Vector3.UP * fall, one[1]):
			break
	var rolled := (cart.global_position - before).dot(-cart.global_basis.z)
	if rolled:
		cart.spin(rolled / Art.RADIUS)

static func _try(cart: Cart, velocity: Vector3, yaw: float) -> bool:
	var player := cart.player
	var was := player.global_position
	player.velocity = velocity
	player.move_and_slide()
	var next := pose(player.global_position, yaw)
	if fits(cart, next):
		cart.global_transform = next
		return true
	player.global_position = was
	return false

# May it move from where it is to here? What it already touches only lets it be drawn straight back.
static func fits(cart: Cart, next: Transform3D) -> bool:
	var found := touching(cart, next)
	if not found.is_empty():
		var already := touching(cart, cart.global_transform)
		var drawn_back := (next.basis.is_equal_approx(cart.global_basis)
				and (next.origin - cart.global_position).dot(cart.global_basis.z) >= 0.0)
		if not drawn_back or found.any(func(body: Object) -> bool: return body not in already):
			return false
	return supported(cart, next) or not supported(cart, cart.global_transform)

# Free of everything, on the ground, as it must be to be stood there.
static func clear(cart: Cart, at: Transform3D) -> bool:
	return touching(cart, at).is_empty() and supported(cart, at)

# Every body the cart and its loads would reach into, standing here.
static func touching(cart: Cart, at: Transform3D) -> Array:
	var space := cart.get_world_3d().direct_space_state
	var found: Array = []
	var shape := BoxShape3D.new()
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 7
	query.exclude = cart.own_bodies() + [cart.player.get_rid()]
	for box: AABB in cart.bulk():
		shape.size = box.size
		query.transform = at.translated_local(box.get_center())
		for contact: Dictionary in space.intersect_shape(query, 16):
			found.append(contact.collider)
		var fold := folding_into(cart, box.size, query.transform)
		if fold:
			found.append(fold)
	return found

# The moving part of the truck the cart or its load is in where it stands, or null.
static func folding_into_cart(cart: Cart) -> Folding:
	for box: AABB in cart.bulk():
		var fold := folding_into(cart, box.size, cart.global_transform.translated_local(box.get_center()))
		if fold:
			return fold
	return null

# The ramp or the rollers, if this box reaches into one that is moving: they are not solid then.
static func folding_into(cart: Cart, size: Vector3, at: Transform3D) -> Folding:
	for fold: Folding in [cart.town.crawler.ramp, cart.town.scrapper]:
		if fold and fold.reaches(size, at):
			return fold
	return null

# Flat ground under all four wheels, and nowhere over the truck's ramp while it is not up.
static func supported(cart: Cart, at: Transform3D) -> bool:
	var half := Art.wheel_x(cart.size)
	var front := Art.front(cart.size)
	var crawler := cart.town.crawler
	var closed: bool = crawler.ramp.progress == 1.0
	var out_of_bounds := TAIL if closed else RAMP
	for x: float in [-half - 0.08, 0.0, half + 0.08]:
		for i in 5:
			var local := crawler.to_local(at * Vector3(x, 0, front * i / 4.0))
			if out_of_bounds.has_point(Vector2(local.x, local.z)):
				return false
	var space := cart.get_world_3d().direct_space_state
	for z: float in Art.axles(cart.size):
		for side: int in [-1, 1]:
			var foot := at * Vector3(side * half, 0, z)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.3,
					foot + Vector3.DOWN * 0.2, 3, cart.own_bodies() + [cart.player.get_rid()]))
			if hit.is_empty() or hit.normal.y < FLAT or absf(hit.position.y) > GROUND:
				return false
	return true

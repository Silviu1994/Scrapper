class_name SalvageTool
extends Node3D

signal focus_changed(target: Node3D)
signal notice(message: String)
signal station_used(station: Station)

const Reach := preload("res://scripts/player/reach.gd")
const Stand := preload("res://scripts/ladder/ladder_stand.gd")
const HandWrench := preload("res://scripts/player/wrench.gd")
const HandScrewdriver := preload("res://scripts/player/screwdriver.gd")
const ElectricWrench := preload("res://scripts/player/electric_wrench.gd")
const ElectricScrewdriver := preload("res://scripts/player/electric_screwdriver.gd")
const TURN_GLOW := Color(0.6, 0.36, 0.08)
const CUT_GLOW := Color(0.1, 0.6, 0.65)

@export var reach := 3.0

var town: ScrapTown
var state: GameState
var _shelf := preload("res://scripts/player/shelf_drop.gd").new()
var shelf_hint: String:
	get: return _shelf.hint
var mode := "auto"
var active_tool := "wrench"
var on_connection := false
var too_far := "" # Why the aimed fastener is out of reach, or nothing.
var target: Node3D
var bolt_index := -1
var release_contact := Vector3.INF
var trigger := false
var wrenching := false
# The one owned of each: the hand tool, or the electric one that takes its place.
var wrench: Node3D = HandWrench.new()
var screwdriver: Node3D = HandScrewdriver.new()
var mechanic := preload("res://scripts/player/mechanic_view.gd").new()
var cutter: Node3D
var sparks: CPUParticles3D
var beam: MeshInstance3D
var _lit: Node3D # The fastener glowing under the aim.
var tip: Node3D
var power_kit: Node3D
var plasma_coil: Node3D
var speed_kit: Node3D
@onready var eyes: Camera3D = get_parent()

func _ready() -> void:
	add_child(wrench)
	add_child(screwdriver)
	screwdriver.hide()
	add_child(mechanic)
	mechanic.setup(self)
	_build_cutter()
	cutter.hide()
	beam = Geo.box(self, Vector3(0.009, 0.009, 1), Vector3.ZERO, "90ffff", false, Vector3.ZERO, true)
	beam.hide()
	sparks = CPUParticles3D.new()
	add_child(sparks)
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.emitting = false
	sparks.amount = 36
	sparks.lifetime = 0.26
	sparks.direction = Vector3.UP
	sparks.spread = 85
	sparks.initial_velocity_min = 1.2
	sparks.initial_velocity_max = 3.6
	sparks.gravity = Vector3.DOWN * 8
	var spark := BoxMesh.new()
	spark.size = Vector3(0.017, 0.042, 0.017)
	spark.material = Geo.material("ffcc57", true)
	sparks.mesh = spark

func _physics_process(delta: float) -> void:
	scan(delta)

func apply_upgrades(inventory: GameState) -> void:
	state = inventory
	power_kit.visible = "powered" in state.purchased
	speed_kit.visible = "speed" in state.purchased
	wrench = _owned_tool(wrench, "wrench", ElectricWrench)
	screwdriver = _owned_tool(screwdriver, "screwdriver", ElectricScrewdriver)
	if wrench is HandWrench:
		wrench.grip.visible = speed_kit.visible
	_equip()

func _owned_tool(held: Node3D, hand_mode: String, powered: GDScript) -> Node3D:
	if not Connections.electric(hand_mode, state.purchased) or held.get_script() == powered:
		return held
	held.queue_free()
	var bought: Node3D = powered.new()
	add_child(bought)
	return bought

func _carrying() -> bool:
	return town != null and town.line.hands_full()

# With no contract running there is nothing to take apart, so no tool is held.
func stowed() -> bool:
	return town != null and town.line != null and town.line.contract == null

func select_mode(value: String) -> bool:
	if not can_process() or stowed() or not Connections.LABEL.has(value):
		return false
	stop()
	if not Connections.owned(value, state):
		# Only the cutter can be missing.
		notice.emit("The cutter is sold at the Sol booth")
		return false
	mode = value
	_equip()
	notice.emit("Tool   /   " + Connections.label(value, state.purchased))
	return true

func _equip() -> void:
	var connection := ""
	if target is ScrapComponent and not town.line.detached(target.id):
		# Keep the correct tool in hand while sweeping across a panel between screws.
		connection = town.line.connection(target.id, maxi(bolt_index, 0))
	active_tool = Connections.select(connection, mode, state)
	var hands_free := not _carrying() and not stowed()
	wrench.visible = hands_free and active_tool == "wrench"
	screwdriver.visible = hands_free and active_tool == "screwdriver"
	cutter.visible = hands_free and active_tool in ["powered", "plasma"]
	var plasma := active_tool == "plasma"
	var fits: bool = (hands_free and on_connection and target is ScrapComponent and bolt_index >= 0
		and not town.line.detached(target.id) and active_tool in Connections.ACCEPTS.get(connection, [])
		and not too_far)
	_light(target.bolts[bolt_index] if fits else null, connection)
	if plasma_coil.visible != plasma:
		plasma_coil.visible = plasma
		beam.material_override = Geo.material("b68aff" if plasma else "90ffff", true, true)
		sparks.material_override = Geo.material("61f5ff", true) if plasma else null

# Fasteners are plain paint until the matching tool is on them.
func _light(head: Node3D, connection := "") -> void:
	var last: Node3D = _lit if is_instance_valid(_lit) else null
	if head == last:
		return
	for pair: Array in [[last, null], [head, _glow(connection) if head else null]]:
		if pair[0]:
			for mesh: GeometryInstance3D in pair[0].find_children("*", "GeometryInstance3D", true, false):
				mesh.material_overlay = pair[1]
	_lit = head

func _glow(connection: String) -> StandardMaterial3D:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.albedo_color = CUT_GLOW if connection == "steel" else TURN_GLOW
	return glow

func _camera_hit(distance: float) -> Dictionary:
	var origin := eyes.global_position
	var end := origin - eyes.global_basis.z * distance
	var ray := PhysicsRayQueryParameters3D.create(origin, end, 3)
	# The rails of the ladder underfoot are never in the way.
	if town and town.player.ladder:
		ray.exclude = [town.player.ladder.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if town and town.line.held:
		return town.component_rack.placement_hit(origin, end, hit)
	return hit

func scan(delta: float) -> void:
	var origin := eyes.global_position
	var hit := _camera_hit(reach)
	if town:
		town.component_rack.aim(hit)
	if town and town.line.held_ladder:
		town.ladder.aim()
		_shelf.sync("")
	elif _carrying() and not town.line.held_iron:
		if town.line.held_device:
			town.device.align_hand(town)
		_find_drop_point(hit, true)
	else:
		_shelf.sync("")
	var collider := hit.get("collider") as Node3D
	var next: Node3D = collider if collider is Station or collider is ScrapComponent else null
	# A disappearing screw head can leave the ray just outside a thin
	# panel. Keep that contact while the player is still aiming at it.
	if release_contact.is_finite():
		var offset := release_contact - origin
		var depth := offset.dot(-eyes.global_basis.z)
		if (target is ScrapComponent and target.id in town.line.ready and depth > 0
				and offset.length() <= reach and (offset + eyes.global_basis.z * depth).length() < 0.04
				and (hit.is_empty() or origin.distance_to(hit.position) >= depth - 0.005)):
			next = target
		else:
			release_contact = Vector3.INF
	var index := -1
	if next is ScrapComponent and not town.line.detached(next.id):
		# A gap next to the sheet can expose the side of a socket to a
		# glancing ray. Operate the wrench only from the exterior face.
		var exterior_only: bool = next.data.has("sheet") or next.roof_plate
		if not exterior_only or next.to_local(origin).z > next.data.size.z * 0.5:
			index = next.bolt_at(hit.position)
	on_connection = index >= 0
	too_far = Reach.problem(town.player, next.bolts[index].global_position, next) if on_connection and town else ""
	if next != target or index != bolt_index:
		target = next
		bolt_index = index
		focus_changed.emit(target)
	_equip()
	var working := trigger and on_connection and not too_far and not _carrying() and delta > 0
	var cutting := false
	wrenching = false
	if working and target is ScrapComponent and bolt_index >= 0:
		var applied := town.turn(target, bolt_index, delta, mode)
		if applied and town.line.detached(target.id):
			if target.id in town.line.ready:
				release_contact = hit.position
				bolt_index = -1
				on_connection = false
				focus_changed.emit(target)
				_equip()
			else:
				clear_focus()
		elif applied:
			cutting = active_tool == "plasma"
			wrenching = not cutting
	if cutting:
		sparks.global_position = hit.position + hit.normal * 0.07
		var end: Vector3 = hit.position
		var start := tip.global_position
		beam.global_position = (start + end) / 2
		beam.look_at(end, eyes.global_basis.y)
		beam.scale.z = start.distance_to(end)
	beam.visible = cutting
	sparks.emitting = cutting
	wrench.animate(delta, wrenching and wrench.visible)
	screwdriver.animate(delta, wrenching and screwdriver.visible)
	mechanic.update(delta)

func interact() -> void:
	if town.line.held_ladder:
		if target is Stand:
			town.ladder.go_home()
			town.cue.emit("deposit")
		else:
			town.ladder.put()
		_equip()
	elif target is Ladder and not _carrying():
		if town.ladder.take():
			clear_focus()
			_equip()
	elif target is Stand and not _carrying():
		if not town.ladder.at_home() and not town.ladder.in_use():
			town.ladder.go_home()
			town.cue.emit("pickup")
			notice.emit("The ladder is back on its hooks")
	elif town.line.held_iron and not target is Station:
		notice.emit("Store at the iron rack or return to Recycler")
	elif town.line.held_device:
		drop()
	elif target is Station and not (target is Ladder or target is Stand):
		station_used.emit(target)
		_equip()
	elif _carrying() and target is ScrapComponent and target.id in town.line.racked_parts:
		notice.emit("Aim at a free shelf space")
	elif _carrying():
		drop()
	elif target is ScrapComponent and (town.line.detached(target.id) and town.line.mount_blocker(target.id).is_empty()
			or target.data.get("freestanding", false) and town.line.blocker(target.id).is_empty()):
		if town.pick_up(target):
			clear_focus()
			_equip()
	elif target is ScrapComponent and ScrapLine.device_part(target.data):
		if town.pick_up_device(target):
			clear_focus()
			_equip()
	elif target is ScrapComponent and target.data.kind == "door" and (target.data.has("frame_slot")
			or target.data.get("inner_door", false)):
		stop()
		var reason: String = target.toggle_door()
		if reason:
			notice.emit(reason)
		else:
			town.cue.emit("open")

func rotate_device() -> void:
	if not can_process() or not _carrying() or town.line.held_iron:
		return
	if town.line.held_ladder:
		town.ladder.rotate_quarter()
		return
	_shelf.sync(town.line.held)
	if town.line.held_device:
		town.device.rotate_quarter(town)
	elif ScrapLine.device_part(town.parts[town.line.held].data):
		_shelf.turn = town.device.QUARTER * _shelf.turn
	else:
		return
	_find_drop_point(_camera_hit(reach), true)

func turn_over() -> void:
	if can_process() and town.line.held_ladder:
		notice.emit("This one stays upright")
	if not can_process() or not town.line.held_device:
		return
	if town.device.turn_over(town):
		_find_drop_point(_camera_hit(reach), true)
	else:
		notice.emit("This one stays upright")

func drop() -> bool:
	if not can_process() or not _carrying():
		return false
	if town.line.held_iron:
		notice.emit("Store at the iron rack or return to Recycler")
		return false
	if town.line.held_ladder:
		var done := town.ladder.put()
		_equip()
		return done
	var point := _find_drop_point(_camera_hit(reach))
	if point.is_finite() and town.drop_at(point, _shelf.shelf_id, _shelf.turn):
		clear_focus()
		_equip()
		return true
	notice.emit(shelf_hint if shelf_hint else "Drop blocked   /   Face clear, level ground")
	return false

func _find_drop_point(hit: Dictionary, preview := false) -> Vector3:
	_shelf.sync(town.line.held)
	var candidate := _shelf.aim(town, eyes, reach, hit)
	# Never turn an invalid shelf placement into a drop on the ground.
	if _shelf.shelf_id or (preview and not town.line.held_device):
		return candidate
	# Keep the release point in sight and leave enough room for a loose component.
	var forward := -eyes.global_basis.z.slide(Vector3.UP).normalized()
	var blocked := Vector3.INF
	for distance: float in [1.4, 1.1, 0.9]:
		var point := _drop_point(eyes.global_position + forward * distance)
		if not point.is_finite():
			continue
		if town.line.held_device:
			if not town.device.clear_position(get_world_3d().direct_space_state, point, eyes.global_position, reach):
				if not blocked.is_finite():
					blocked = point
				continue
			town.device.preview(point, true)
		return point
	if town.line.held_device:
		town.device.preview(blocked, false)
	return Vector3.INF

func _drop_point(start: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	if town.line.held_device:
		start = start.snapped(Vector3(0.1, 0, 0.1))
	var height := town.player.ladder.climb if town.player.ladder else 0.0
	var ray := PhysicsRayQueryParameters3D.create(start, start + Vector3.DOWN * (reach + height), 3)
	var hit := space.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y < 0.999:
		return Vector3.INF
	var floor_point: Vector3 = hit.position
	var deck := hit.collider as ScrapComponent
	var local := town.crawler.to_local(floor_point)
	if deck:
		# The boards of a porch, while they are still in place.
		if not deck.is_deck():
			return Vector3.INF
	elif absf(local.x) < 2.5 and local.z > -4.5 and local.z < 0.6:
		return Vector3.INF
	elif absf(floor_point.y) > 0.01 and not hit.collider.is_in_group("ground") and (absf(local.y) > 0.01 or hit.collider.get_parent() != town.crawler):
		return Vector3.INF
	if town.line.held_device:
		return floor_point
	var size := town.parts[town.line.held].loose_size()
	var device := size != Vector3.ZERO
	var point := floor_point + Vector3.UP * (size.y * 0.5 + 0.025 if device else 0.55)
	ray.from = eyes.global_position
	ray.to = point
	if ray.from.distance_to(point) > reach + height or not space.intersect_ray(ray).is_empty():
		return Vector3.INF
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = size + Vector3.ONE * 0.02 if device else Vector3.ONE * 0.9
	query.shape = box
	query.collision_mask = 7 if deck or device else 3
	query.transform = Transform3D(_shelf.turn, point)
	if not space.intersect_shape(query, 1).is_empty():
		return Vector3.INF
	return point

func stop() -> void:
	trigger = false
	wrenching = false
	beam.hide()
	sparks.emitting = false

func clear_focus() -> void:
	if town:
		town.component_rack.clear_preview()
	_shelf.sync(town.line.held if town else "")
	release_contact = Vector3.INF
	stop()
	target = null
	bolt_index = -1
	on_connection = false
	_light(null)
	focus_changed.emit(null)

func _build_cutter() -> void:
	var body := Geo.group(self, Vector3(0.138, -0.115, -0.178), "HandheldCutter")
	cutter = body
	body.rotation_degrees = Vector3(4, 17, -7)
	body.scale = Vector3.ONE * 0.33
	Geo.box(body, Vector3(0.19, 0.17, 0.43), Vector3.ZERO, Geo.DARK)
	Geo.box(body, Vector3(0.206, 0.185, 0.23), Vector3(0, 0.005, -0.034), "b65b23")
	Geo.box(body, Vector3(0.21, 0.009, 0.23), Vector3(0, 0.05, -0.034), "cda472")
	for z in [-0.135,0.065]:
		for y in [-0.04,0.071]:
			Geo.drum(body,0.009,0.009,Vector3(-0.104,y,z),Geo.DARK,Vector3(0,0,90),6)
			Geo.drum(body,0.0045,0.01,Vector3(-0.105,y,z),Geo.EDGE,Vector3(0,0,90),6)
	for z in [0.092,0.178]:
		Geo.box(body, Vector3(0.202,0.18,0.014),Vector3(0,0,z),Geo.RUBBER)
	for i in 5:
		Geo.box(body, Vector3(0.211, 0.06, 0.013), Vector3(0, -0.003, -0.11 + 0.03 * i), Geo.DARK, false, Vector3(24, 0, 0))
	Geo.box(body, Vector3(0.164, 0.16, 0.055), Vector3(0, 0, 0.22), Geo.STEEL)
	Geo.rounded_box(body, Vector3(0.13, 0.048, 0.19), Vector3(0, 0.091, 0.03), Geo.STEEL, 0.012)
	Geo.rounded_box(body, Vector3(0.1, 0.01, 0.15), Vector3(0, 0.116, 0.03), Geo.RUBBER, 0.004)
	for i in 5:
		Geo.box(body, Vector3(0.069, 0.005, 0.013), Vector3(0, 0.122, -0.023 + i * 0.026), "68d7e3", false, Vector3.ZERO, true)
	for i in 4:
		Geo.box(body, Vector3(0.19, 0.2, 0.02), Vector3(0, 0, -0.16 - 0.025 * i), Geo.STEEL)
	for side in [-1, 1]:
		Geo.box(body, Vector3(0.038, 0.065, 0.145), Vector3(side * 0.056, 0, -0.297), Geo.PAINT)
		Geo.box(body, Vector3(0.04, 0.04, 0.054), Vector3(side * 0.056, 0, -0.377), Geo.ORANGE)
	Geo.drum(body, 0.039, 0.125, Vector3(0, 0, -0.289), Geo.DARK, Vector3(90, 0, 0))
	tip = Geo.group(body, Vector3(0, 0, -0.36), "Arc")
	Geo.box(tip, Vector3(0.05, 0.05, 0.035), Vector3.ZERO, Geo.LIGHT, false, Vector3.ZERO, true)
	power_kit = Geo.group(body, Vector3.ZERO, "PoweredCutter")
	Geo.rounded_box(power_kit, Vector3(0.245, 0.2, 0.235), Vector3(0, 0, -0.035), "167480", 0.017)
	plasma_coil = Geo.group(power_kit, Vector3.ZERO, "PlasmaCoil")
	plasma_coil.hide()
	for side in [-1, 1]:
		for i in 3:
			Geo.box(plasma_coil, Vector3(0.051, 0.009, 0.018), Vector3(side * 0.106, 0.106, -0.12 + i * 0.048), "b68aff", false, Vector3.ZERO, true)
		Geo.rounded_box(power_kit, Vector3(0.046, 0.074, 0.33), Vector3(side * 0.106, 0.066, -0.081), "b8bcb4", 0.011)
		Geo.rounded_box(power_kit, Vector3(0.009, 0.032, 0.234), Vector3(side * 0.129, 0.062, -0.064), Geo.RUBBER, 0.004)
		Geo.box(power_kit, Vector3(0.005, 0.012, 0.212), Vector3(side * 0.132, 0.062, -0.064), Geo.LIGHT, false, Vector3.ZERO, true)
		for z in [-0.214, 0.058]:
			Geo.drum(power_kit, 0.008, 0.005, Vector3(side * 0.129, 0.062, z), Geo.DARK, Vector3(0, 0, 90), 6)
			Geo.drum(power_kit, 0.004, 0.006, Vector3(side * 0.129, 0.062, z), Geo.EDGE, Vector3(0, 0, 90), 6)
		Geo.drum(power_kit, 0.045, 0.31, Vector3(side * 0.099, -0.024, -0.15), Geo.DARK, Vector3(90, 0, 0))
		for i in 4:
			Geo.drum(power_kit, 0.049, 0.028, Vector3(side * 0.099, -0.024, -0.07 - i * 0.056), Geo.ORANGE, Vector3(90, 0, 0))
	speed_kit = Geo.group(body, Vector3.ZERO, "HeatSink")
	for i in 4:
		Geo.box(speed_kit, Vector3(0.205, 0.075, 0.018), Vector3(0, 0.102, -0.15 - i * 0.026), Geo.ORANGE)
		Geo.box(speed_kit, Vector3(0.207, 0.009, 0.018), Vector3(0, 0.142, -0.15 - i * 0.026), "ffce64", false, Vector3.ZERO, true)
	for group: Node3D in [body, power_kit, plasma_coil, speed_kit]:
		Geo.batch_static(group)
	for child in body.find_children("*", "GeometryInstance3D", true, false):
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

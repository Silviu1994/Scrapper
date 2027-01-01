class_name SalvageTool
extends Node3D

const Travel := preload("res://scripts/factory/travel.gd")
signal focus_changed(target: Node3D)
signal notice(message: String)
signal station_used(station: Station)

const HandWrench := preload("res://scripts/player/wrench.gd")
const HandScrewdriver := preload("res://scripts/player/screwdriver.gd")
const ElectricWrench := preload("res://scripts/player/electric_wrench.gd")
const ElectricScrewdriver := preload("res://scripts/player/electric_screwdriver.gd")
const CutterArt := preload("res://scripts/player/cutter_art.gd")
const ToolWall := preload("res://scripts/factory/tool_wall.gd")
const TURN_GLOW := Color(0.6, 0.36, 0.08)
const CUT_GLOW := Color(0.1, 0.6, 0.65)

@export var reach := 3.0

var town: ScrapTown
var state: GameState
var _shelf := preload("res://scripts/player/shelf_drop.gd").new()
var throwing := preload("res://scripts/player/throwing.gd").new()
var shelf_hint: String:
	get: return _shelf.hint
var mode := "auto"
var active_tool := "wrench"
var on_connection := false
var target: Node3D
var bolt_index := -1
var release_contact := Vector3.INF
var quick_removal := false
# A short tap still gets one physics scan. Holding does not work on further fasteners.
var _quick_turn_pending := false
var trigger := false:
	set(value):
		if quick_removal and value and not trigger and not _carrying():
			_quick_turn_pending = true
		trigger = value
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
@onready var eyes: Camera3D = get_parent()

func _ready() -> void:
	throwing.tool = self
	add_child(throwing)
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
	wrench = _owned_tool(wrench, "wrench", ElectricWrench)
	screwdriver = _owned_tool(screwdriver, "screwdriver", ElectricScrewdriver)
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
		notice.emit("The cutter is sold at the %s" % Travel.market())
		return false
	if Connections.stored(value, state):
		notice.emit("%s is on the tool rack" % Connections.rack_label(value, state.purchased))
		return false
	mode = value
	_equip()
	notice.emit("Tool   /   " + Connections.label(value, state.purchased))
	return true

func toggle_storage(slot: String) -> void:
	if _carrying():
		notice.emit("Free your hands first")
		return
	if not Connections.owned(slot, state):
		notice.emit("The cutter is sold at the %s" % Travel.market())
		return
	stop()
	if Connections.stored(slot, state):
		state.stored_tools.erase(slot)
	else:
		state.stored_tools.append(slot)
		if Connections.rack_slot(mode) == slot:
			mode = "auto"
	town.crawler.show_tools(state.purchased, state.stored_tools)
	_equip()
	mechanic.update(0.0)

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
		and not town.line.detached(target.id) and active_tool in Connections.ACCEPTS.get(connection, []))
	_light(target.fastener_head(bolt_index, eyes.global_position) if fits else null, connection)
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
	var ray := PhysicsRayQueryParameters3D.create(origin, end, 3 | ToolWall.SLOT_LAYER)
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
	var gear := town.held_gear() if town else null
	if gear:
		gear.aim()
		_shelf.sync("")
	elif _pushing():
		_shelf.sync("")
	elif _carrying() and not town.line.held_iron:
		if town.line.held_device:
			town.device.align_hand(town)
		_find_drop_point(hit, true)
	else:
		_shelf.sync("")
	var collider := hit.get("collider") as Node3D
	# With no contract running what lies in the truck is only seen.
	var next: Node3D = collider if collider is Station or collider is ScrapComponent and not stowed() else null
	if not next:
		next = _open_door(origin, hit.get("position", origin - eyes.global_basis.z * reach))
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
		# For sheets, require a face of the part even when a gap exposes the side of a socket.
		var local_z: float = next.to_local(origin).z
		if not next.rear_bolts.is_empty() and local_z < -next.data.size.z * 0.5:
			index = next.bolt_at(hit.position, true)
		elif not (next.data.has("sheet") or next.roof_plate) or local_z > next.data.size.z * 0.5:
			index = next.bolt_at(hit.position)
	on_connection = index >= 0
	if next != target or index != bolt_index:
		target = next
		bolt_index = index
		focus_changed.emit(target)
	_equip()
	var turning := trigger
	if quick_removal:
		turning = _quick_turn_pending
		if delta > 0:
			_quick_turn_pending = false
	var working := turning and on_connection and not _carrying() and not stowed() and delta > 0
	var cutting := false
	wrenching = false
	if working and target is ScrapComponent and bolt_index >= 0 and not active_tool.is_empty():
		var work_time := Connections.seconds(active_tool, state.purchased) if quick_removal else delta
		var applied := town.turn(target, bolt_index, work_time, mode)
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

# The open side door looked through, where the ray meets nothing with a prompt of its own. Not with a
# load E would set down.
func _open_door(from: Vector3, to: Vector3) -> SideDoor:
	if not town or _pushing() or town.line.held or town.line.held_device or town.line.held_gear:
		return null
	for door: SideDoor in town.crawler.side_doors:
		if door.seen_through(from, to, town.player.global_position):
			return door
	return null

func _pushing() -> bool:
	return town != null and town.player.pushing != null

func interact() -> void:
	# The bag and what came out of it answer for themselves, with a job running or not.
	if town.belongings and town.belongings.interact(target):
		_equip()
		return
	# With the job closed nothing more is picked up or worked. A load can still be set down.
	if stowed() and not _carrying() and (target is ScrapComponent and target.data.kind != "door"
			and not target.data.get("inner_door", false) or target is GearStand
			or target is Gear and not target.worked):
		return
	if not stowed() and (town.cart and town.cart.interact(target) or town.compactor and town.compactor.interact(target)):
		_equip()
		return
	var gear := town.held_gear()
	if gear:
		if target is GearStand and target.gear == gear:
			gear.go_home()
			town.cue.emit("deposit")
		else:
			gear.put()
		_equip()
	elif target is Gear and not target.worked and not _carrying():
		if target.take():
			clear_focus()
			_equip()
	elif target is GearStand and not _carrying():
		target.gear.fetch()
	elif town.line.held_iron and not target is Station:
		notice.emit("Store at the iron rack or return to Smelter")
	elif town.line.held_device and not target is Scrapper:
		drop()
	elif target is Station and not (target is GearStand or target is Gear and not target.worked):
		station_used.emit(target)
		_equip()
	elif _carrying() and target is ScrapComponent and target.id in town.line.racked_parts:
		notice.emit("Aim at a free shelf space")
	elif _carrying():
		drop()
	elif stowed() and target is ScrapComponent and target.data.kind != "door" and not target.data.get("inner_door", false):
		return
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
	if not can_process() or not _carrying() or town.line.held_iron or _pushing():
		return
	if town.line.held_gear:
		town.held_gear().rotate_quarter()
		return
	_shelf.sync(town.line.held)
	if town.line.held_device:
		town.device.rotate_quarter(town)
	elif ScrapLine.device_part(town.parts[town.line.held].data):
		_shelf.turn = town.device.QUARTER * _shelf.turn
	else:
		return
	_find_drop_point(_camera_hit(reach), true)

func adjust_worktable(backwards: bool) -> void:
	if not can_process() or not town or town.line.hands_full() or _pushing():
		return
	var table := _camera_hit(reach).get("collider") as Worktable
	if table:
		table.cycle_height(backwards)

func turn_over() -> void:
	if can_process() and town.line.held_gear:
		notice.emit("This one stays upright")
	if not can_process() or not town.line.held_device:
		return
	if town.device.turn_over(town):
		_find_drop_point(_camera_hit(reach), true)
	else:
		notice.emit("This one stays upright")

# A fresh left click: only a loose part leaves the hands that way.
func throw_held() -> void:
	if can_process() and _carrying() and throwing.launch():
		_equip()

func drop() -> bool:
	# G takes the one that E works.
	if can_process() and not stowed() and not _carrying() and target is Gear and target.worked:
		var taken: bool = target.take()
		if taken:
			clear_focus()
			_equip()
		return taken
	if not can_process() or not _carrying():
		return false
	if town.line.held_iron:
		notice.emit("Store at the iron rack or return to Smelter")
		return false
	if _pushing():
		town.player.pushing.let_go()
		_equip()
		return true
	if town.line.held_gear:
		var done := town.held_gear().put()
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
	elif absf(floor_point.y) > 0.01 and not hit.collider.is_in_group("ground") and (absf(local.y) > 0.01 or not town.crawler.is_floor(hit.collider)):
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
	_quick_turn_pending = false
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
	var kit := CutterArt.build(body)
	tip = kit.tip
	power_kit = kit.power
	plasma_coil = kit.plasma
	for child in body.find_children("*", "GeometryInstance3D", true, false):
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

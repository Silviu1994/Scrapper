class_name SalvageTool
extends Node3D

signal focus_changed(target: Node3D)
signal notice(message: String)
signal station_used(station: Station)

@export var reach := 3.0
var structure_reach := GameState.UPGRADES.powered.structure_reach
@export var base_damage := 10.0
var damage_per_second := 10.0
var tier := 1

var manager: SalvageManager
var town: ScrapTown
var state: GameState
var _shelf := preload("res://scripts/player/shelf_drop.gd").new()
var shelf_hint: String:
	get: return _shelf.hint
var mode := "auto"
var active_tool := "wrench"
var on_connection := false
var seam: Node3D
var target: Node3D
var bolt_index := -1
var release_contact := Vector3.INF
var trigger := false
var wrenching := false
var wrench := preload("res://scripts/player/wrench.gd").new()
var screwdriver := preload("res://scripts/player/screwdriver.gd").new()
var cutter: Node3D
var sparks: CPUParticles3D
var beam: MeshInstance3D
var tip: Node3D
var power_kit: Node3D
var plasma_coil: Node3D
var speed_kit: Node3D
@onready var eyes: Camera3D = get_parent()

func _ready() -> void:
	add_child(wrench)
	add_child(screwdriver)
	screwdriver.hide()
	_build_cutter()
	cutter.hide()
	seam = Geo.group(self, Vector3.ZERO, "WeldContact")
	seam.top_level = true
	seam.hide()
	for i in 7:
		var dash := Geo.box(seam, Vector3(0.048, 0.06, 0.012), Vector3((i - 3) * 0.065, 0, 0),
			"ffce72", false, Vector3(0, 0, 24), true)
		dash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	wrench.grip.visible = speed_kit.visible
	tier = 2 if power_kit.visible else 1
	damage_per_second = GameState.UPGRADES.powered.base_damage if tier == 2 else base_damage
	if speed_kit.visible:
		damage_per_second *= GameState.UPGRADES.speed.speed_multiplier
	_equip()

func _carrying() -> bool:
	return town != null and town.line.hands_full()

func select_mode(value: String) -> bool:
	if not can_process() or value not in Connections.MODES:
		return false
	stop()
	if not Connections.owned(value, state):
		var upgrade := "powered" if value == "plasma" else value
		notice.emit("Install %s at the Workbench" % Connections.LABEL[upgrade])
		return false
	mode = value
	_equip()
	notice.emit("Tool   /   " + Connections.LABEL[value])
	return true

func _equip() -> void:
	var connection := ""
	if target is SalvagePart:
		connection = target.definition.connection
	elif target is ScrapComponent and not town.line.detached(target.id):
		# Keep the correct tool in hand while sweeping across a panel between screws.
		connection = town.line.connection(target.id, maxi(bolt_index, 0))
	active_tool = Connections.select(connection, mode, state)
	var hands_free := not _carrying()
	wrench.visible = hands_free and active_tool in ["wrench", "ratchet"]
	wrench.collar.visible = active_tool == "ratchet"
	screwdriver.visible = hands_free and active_tool == "screwdriver"
	cutter.visible = hands_free and active_tool in ["powered", "plasma"]
	var plasma := active_tool == "plasma"
	if plasma_coil.visible != plasma:
		plasma_coil.visible = plasma
		beam.material_override = Geo.material("b68aff" if plasma else "90ffff", true, true)
		sparks.material_override = Geo.material("61f5ff", true) if plasma else null

func _camera_hit(distance: float) -> Dictionary:
	var origin := eyes.global_position
	var end := origin - eyes.global_basis.z * distance
	var ray := PhysicsRayQueryParameters3D.create(origin, end, 3)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if town and town.line.held:
		return town.component_rack.placement_hit(origin, end, hit)
	return hit

func scan(delta: float) -> void:
	var origin := eyes.global_position
	var distance := maxf(reach, structure_reach) if tier >= 2 and mode in ["auto", "powered"] and not _carrying() else reach
	var hit := _camera_hit(distance)
	if town:
		town.component_rack.aim(hit)
	if _carrying() and not town.line.held_iron:
		if town.line.held_device:
			town.device.align_hand(town)
		_find_drop_point(hit, true)
	else:
		_shelf.sync("")
	var collider := hit.get("collider") as Node3D
	var next: Node3D = collider if collider is SalvagePart or collider is Station or collider is ScrapComponent else null
	if next and origin.distance_to(hit.position) > reach and not (next is SalvagePart and next.definition.kind == "structure"):
		next = null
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
	on_connection = index >= 0 or (next is SalvagePart and next.on_connection(hit.position))
	seam.visible = next is SalvagePart and next.definition.kind == "structure" and not _carrying()
	if seam.visible:
		on_connection = next.target_weld(hit, seam)
	if next != target or index != bolt_index:
		if target is SalvagePart:
			target.unhighlight()
		target = next
		bolt_index = index
		if target is SalvagePart:
			manager = target.get_parent() as SalvageManager
			target.highlight(tier)
		focus_changed.emit(target)
	_equip()
	var working := trigger and on_connection and not _carrying() and delta > 0
	var cutting := false
	wrenching = false
	var rate := GameState.UPGRADES.wrench.speed_multiplier if active_tool == "ratchet" else 1.0
	if working and target is ScrapComponent and bolt_index >= 0:
		var from_back: bool = target.data.get("partition", false) and target.to_local(hit.position).z < 0
		var applied := town.turn(target, bolt_index, delta, mode, from_back)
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
	elif working and target is SalvagePart:
		if speed_kit.visible:
			rate *= GameState.UPGRADES.speed.speed_multiplier
		var power := damage_per_second if active_tool == "powered" else base_damage * rate
		var applied := manager.cut(target, tier, delta * power, mode)
		wrenching = applied and active_tool != "powered"
		cutting = applied and active_tool == "powered"
		if target.removed:
			seam.hide()
			_equip()
	if cutting:
		sparks.global_position = hit.position + hit.normal * 0.07
		var end: Vector3 = hit.position
		var start := tip.global_position
		beam.global_position = (start + end) / 2
		beam.look_at(end, eyes.global_basis.y)
		beam.scale.z = start.distance_to(end)
	beam.visible = cutting
	sparks.emitting = cutting
	wrench.animate(delta, wrenching and wrench.visible, rate)
	screwdriver.animate(delta, wrenching and screwdriver.visible)

func interact() -> void:
	if town.line.held_iron and not target is Station:
		notice.emit("Store at the iron rack or return to Smelter")
	elif town.line.held_device:
		drop()
	elif target is Station:
		station_used.emit(target)
		_equip()
	elif _carrying() and target is ScrapComponent and target.id in town.line.racked_parts:
		notice.emit("Aim at a free shelf space")
	elif _carrying():
		drop()
	elif target is ScrapComponent and (town.line.detached(target.id)
			or target.data.get("freestanding", false) and town.line.blocker(target.id).is_empty()):
		if town.pick_up(target):
			clear_focus()
			_equip()
	elif target is ScrapComponent and ScrapLine.device_part(target.data):
		if town.pick_up_device(target):
			clear_focus()
			_equip()
	elif target is ScrapComponent and target.roof_plate and eyes.global_position.y < target.global_position.y:
		_access_roof(target)
	elif target is ScrapComponent and target.data.kind == "door" and target.data.has("frame_slot"):
		stop()
		var reason: String = target.toggle_door()
		if reason:
			notice.emit(reason)
		else:
			town.cue.emit("open")

# My Plot's editable plates have exterior bolts. Provide direct access while
# scaffolding is unavailable, without letting the tool work through the roof.
func _access_roof(plate: ScrapComponent) -> void:
	var player := town.player
	var collider := player.get_node("Collider") as CollisionShape3D
	var landing: Vector3 = plate.global_position + Vector3.UP * (plate.data.size.z * 0.5 + 0.03)
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = collider.shape
	query.transform = Transform3D(player.global_basis, landing) * collider.transform
	query.collision_mask = player.collision_mask
	if not space.intersect_shape(query, 1).is_empty():
		notice.emit("Clear the space above this plate")
		return
	clear_focus()
	player.velocity = Vector3.ZERO
	player.global_position = landing
	eyes.rotation.x = -PI / 4

func rotate_device() -> void:
	if not can_process() or not _carrying() or town.line.held_iron:
		return
	_shelf.sync(town.line.held)
	if town.line.held_device:
		town.device.rotate_quarter(town)
	elif ScrapLine.device_part(town.parts[town.line.held].data):
		_shelf.turn = town.device.QUARTER * _shelf.turn
	else:
		return
	_find_drop_point(_camera_hit(reach), true)

func drop() -> bool:
	if not can_process() or not _carrying():
		return false
	if town.line.held_iron:
		notice.emit("Store at the iron rack or return to Smelter")
		return false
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
	var ray := PhysicsRayQueryParameters3D.create(start, start + Vector3.DOWN * reach, 3)
	var hit := space.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y < 0.999:
		return Vector3.INF
	# An upper floor must support the full pallet, clear of the stair opening.
	var floor_point: Vector3 = hit.position
	var deck := hit.collider as ScrapComponent
	var local := town.crawler.to_local(floor_point)
	if deck:
		if deck.packed or deck.data.kind not in ["floor", "road"]:
			return Vector3.INF
		if deck.data.kind == "floor":
			if not town.deck_clearance(deck.data.footprint, floor_point) or town.line.detached(deck.data.object_id + "_stairs"):
				return Vector3.INF
	elif absf(local.x) < 2.5 and local.z > -4.5 and local.z < 0.6:
		return Vector3.INF
	elif absf(floor_point.y) > 0.01 and (absf(local.y) > 0.01 or hit.collider.get_parent() != town.crawler):
		return Vector3.INF
	if town.line.held_device:
		return floor_point
	var size := town.parts[town.line.held].loose_size()
	var device := size != Vector3.ZERO
	var point := floor_point + Vector3.UP * (size.y * 0.5 + 0.025 if device else 0.55)
	ray.from = eyes.global_position
	ray.to = point
	if ray.from.distance_to(point) > reach or not space.intersect_ray(ray).is_empty():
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
	if target is SalvagePart:
		target.unhighlight()
	target = null
	bolt_index = -1
	on_connection = false
	seam.hide()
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

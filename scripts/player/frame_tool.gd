extends Node3D

signal ground_changed # Roof stairs of a house need their own piece of platform.

const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const MODES := ["panel", "single_door", "plate", "shelf", "double_door", "device", "stairs", "window_panel", "vent_panel"]
const Stairs := BuildingBlueprint.Stairs
const REACH := 6.0
const HEIGHT := BuildingModules.HEIGHT
const THICKNESS := BuildingModules.SKIN * 0.5
const OUTSET := (BuildingModules.POST + THICKNESS) * 0.5
const PLATE_LENGTH := float(BuildingModules.FRAME_CELL) / BuildingModules.ROOF_ROWS
const SIDES := {"front": Vector3.BACK, "rear": Vector3.FORWARD, "left": Vector3.LEFT, "right": Vector3.RIGHT}

var plot: PlotLayout
var path: String
var town: ScrapTown
var hud: SalvageHUD
var mode := "panel"
var active := false
var _click := MOUSE_BUTTON_NONE
var _feedback := ""
var _until := 0
var _outline := StandardMaterial3D.new()
var _fill := StandardMaterial3D.new()
var _door: Node3D
var _second_leaf: Node3D
var _section: Node3D
var _face: Node3D
var _storage := preload("res://scripts/player/storage_tool.gd").new()
var _devices := preload("res://scripts/player/device_tool.gd").new()
var _stairs: Node3D
var _reverse := false

func setup(layout: PlotLayout, filename: String, world: ScrapTown, overlay: SalvageHUD) -> void:
	plot = layout
	path = filename
	town = world
	hud = overlay
	set_physics_process(false)
	hide()
	for material: StandardMaterial3D in [_outline, _fill]:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fill.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_face = Geo.group(self, Vector3.ZERO, "Face")
	_box(_face, Vector3(0.98, 2.98, 0.09), Vector3.ZERO, _fill)
	for side: int in [-1, 1]:
		_box(_face, Vector3(0.024, 3, 0.16), Vector3(side * 0.487, 0, 0))
		_box(_face, Vector3(1, 0.024, 0.16), Vector3(0, side * 1.487, 0))
	_door = Geo.group(self, Vector3.ZERO, "Hinges")
	_box(_door, Vector3(0.22, 0.06, 0.17), Vector3(0.79, -0.3, 0))
	_section = Geo.group(self, Vector3.ZERO, "RoofSection")
	for side: int in [-1, 1]:
		_box(_door, Vector3(0.14, 0.24, 0.17), Vector3(-0.9, side * 0.85, 0))
		_box(_section, Vector3(0.012, 3, 0.12), Vector3(side * 1.5, 0, 0))
		_box(_section, Vector3(3, 0.012, 0.12), Vector3(0, side * 1.5, 0))
	_second_leaf = _door.duplicate()
	add_child(_second_leaf)
	_second_leaf.rotation.y = PI
	_second_leaf.position.x = 1
	_box(_second_leaf, Vector3(0.025, 3, 0.17), Vector3(1, 0, 0))
	add_child(_storage)
	_storage.setup(plot, path, town, hud)
	add_child(_devices)
	_devices.setup(plot, path, town, hud)
	_stairs = Geo.group(self, Vector3.ZERO, "StairPreview")
	var along := Vector2(Stairs.RUN, Stairs.RISE)
	for side: int in [-1, 1]:
		var rail := Geo.group(_stairs, Vector3((Stairs.RUN - Stairs.BAY) / 2, Stairs.RISE / 2,
			Stairs.OFFSET + Stairs.WIDTH / 2 + side * 0.60), "Stringer")
		rail.rotation.z = along.angle()
		_box(rail, Vector3(along.length() - 0.46, 0.24, 0.14), Vector3(0.23, -0.30, 0), _fill)
		_box(rail, Vector3(along.length(), 0.025, 0.09), Vector3(0, -0.09, 0))
	for i in 15:
		var point := Vector3(-3.0 + (i + 0.5) * Stairs.RUN / 15, (i + 0.5) * Stairs.RISE / 15, Stairs.OFFSET + Stairs.WIDTH / 2)
		_box(_stairs, Vector3(Stairs.RUN / 15, 0.055, Stairs.WIDTH), point, _fill)
		_box(_stairs, Vector3(0.026, 0.028, Stairs.WIDTH), point - Vector3.RIGHT * Stairs.RUN / 30)
	_box(_stairs, Vector3(Stairs.BAY - Stairs.RUN, 0.18, Stairs.WIDTH + 0.2),
		Vector3(Stairs.RUN / 2, Stairs.RISE - 0.09, Stairs.OFFSET + Stairs.WIDTH / 2 - 0.1), _fill)

func _box(parent: Node3D, size: Vector3, pos: Vector3, material := _outline) -> void:
	var mesh := Geo.box(parent, size, pos, "ffffff")
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_active(value: bool) -> void:
	if value and town.line.hands_full():
		hud.notify("Set down the load before fitting parts")
		return
	active = value
	_click = MOUSE_BUTTON_NONE
	_until = 0
	hide()
	set_physics_process(value)
	var tool := town.player.tool
	tool.clear_focus()
	tool.visible = not value
	tool.set_physics_process(not value)
	hud.fit_mode = mode if value else ""
	hud.fit_hint = ""
	hud.queue_redraw()

func handle(event: InputEvent) -> bool:
	if event.is_action_pressed("fit_frame") or (active and event.is_action_pressed("ui_cancel")):
		set_active(not active)
		return true
	if not active:
		return false
	if mode == "shelf" and _storage.handle(event):
		return true
	if mode == "device" and _devices.handle(event):
		return true
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_click = event.button_index
		return true
	if event is InputEventKey and event.pressed:
		if mode == "stairs" and event.physical_keycode == KEY_R:
			if not event.echo:
				_reverse = not _reverse
			return true
		var number: int = event.physical_keycode - KEY_1
		if number >= 0 and number < MODES.size():
			mode = MODES[number]
			_click = MOUSE_BUTTON_NONE
			hud.fit_mode = mode
			_until = 0
			hud.queue_redraw()
			return true
		return event.physical_keycode in [KEY_0, KEY_4, KEY_5, KEY_E, KEY_G]
	return false

# Fit the door inside the current bay. Shift it back when the reticle is
# near a post or panel, while keeping the aimed square under the preview.
func _wall_start(item: Dictionary, edge: String, x: int) -> int:
	var anchor := BuildingBlueprint.wall_anchor(item.fittings, edge, x)
	if anchor >= 0:
		return anchor
	var width := BuildingBlueprint.wall_width(mode)
	var bay_start := x - x % BuildingModules.FRAME_CELL
	var first := mini(x, bay_start + BuildingModules.FRAME_CELL - width)
	for start in range(first, maxi(x - width + 1, bay_start) - 1, -1):
		var slot := "%s:%d:0" % [edge, start]
		if BuildingBlueprint.wall_anchor(item.fittings, edge, start) < 0 and not BuildingBlueprint.door_conflict(slot, mode, item.fittings):
			return start
	return first

# Raycast the empty faces mathematically, so unfinished bays remain walkable.
# The snap and the generated part both use the frame's unrotated coordinates.
func _target() -> Dictionary:
	var eyes := town.player.eyes
	var origin := eyes.global_position
	var direction := -eyes.global_basis.z
	if mode == "stairs":
		return _stair_target(origin, direction)
	var nearest := REACH
	var best := {}
	for index in plot.items.size():
		var item := plot.items[index]
		if item.key != "frame":
			continue
		var pose := plot.pose(index)
		var start := pose.inverse() * origin
		var ray := pose.basis.inverse() * direction
		var half := Vector2(item.size) * (BuildingModules.FRAME_CELL * 0.5)
		for face: String in (["roof"] if mode == "plate" else SIDES.keys()):
			var roof := face == "roof"
			var normal: Vector3 = Vector3.UP if roof else SIDES[face]
			var denom := ray.dot(normal)
			if absf(denom) < 0.0001:
				continue
			var distance := HEIGHT + THICKNESS / 2 if roof else OUTSET + (half.x if normal.x else half.y)
			var t := (distance - start.dot(normal)) / denom
			if t < 0.05 or t > nearest:
				continue
			var hit := start + ray * t
			var x := floori(hit.x + half.x)
			var row := 0
			var width := 1
			var occupied := ""
			var center: Vector3
			var axes: Basis
			if roof:
				row = floori((hit.z + half.y) / PLATE_LENGTH)
				center = Vector3(x + 0.5 - half.x, distance, (row + 0.5) * PLATE_LENGTH - half.y)
				axes = Basis(Vector3.RIGHT, -PI / 2)
				occupied = item.fittings.get("roof:%d:%d" % [x, row], "")
			else:
				if hit.y < 0 or hit.y > HEIGHT:
					continue
				var tangent := Vector3.RIGHT
				var extent := half.x
				if normal.x:
					tangent = Vector3.BACK
					extent = half.y
					x = floori(hit.z + extent)
				if x < 0 or x >= extent * 2:
					continue
				var aimed := x
				x = _wall_start(item, face, aimed)
				if BuildingBlueprint.wall_anchor(item.fittings, face, aimed) >= 0:
					occupied = item.fittings["%s:%d:0" % [face, x]]
				width = BuildingBlueprint.wall_width(occupied if occupied else mode)
				center = normal * distance + tangent * (x + width * 0.5 - extent) + Vector3.UP * HEIGHT / 2
				axes = Basis(Vector3.UP.cross(normal), Vector3.UP, normal)
			var slot := "%s:%d:%d" % [face, x, row]
			if not BuildingBlueprint.valid_frame_slot(slot, occupied if occupied else mode, item.size):
				continue
			nearest = t
			best = {"index": index, "slot": slot, "x": x, "pose": pose * Transform3D(axes, center),
					"part": occupied, "width": width, "id": "plot_%03d" % index}
	if not best:
		return {}
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * nearest, 3)
	var obstacle := get_world_3d().direct_space_state.intersect_ray(query)
	if obstacle:
		var part := obstacle.collider as ScrapComponent
		if not part or part.packed or part.data.object_id != best.id:
			return {}
		if part.data.get("frame_slot", best.slot) != best.slot or origin.distance_to(obstacle.position) < nearest - 0.55:
			return {}
	return best

func _stair_target(origin: Vector3, direction: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * REACH, 3)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var part := hit.get("collider") as ScrapComponent
	if part and not part.packed and part.data.get("frame_slot", "").begins_with("stairs_"):
		var index := str(part.data.object_id).trim_prefix("plot_").to_int()
		return _flight(index, part.data.frame_slot)
	var nearest := minf(REACH, origin.distance_to(hit.position) + 0.25) if hit else REACH
	var best := {}
	for index in plot.items.size():
		var item := plot.items[index]
		if item.key != "frame":
			continue
		var inverse := plot.pose(index).inverse()
		var start := inverse * origin
		var ray := inverse.basis * direction
		var half := Vector2(item.size) * (Stairs.BAY * 0.5)
		for edge: String in SIDES:
			var normal: Vector3 = SIDES[edge]
			var dot := ray.dot(normal)
			if dot >= -0.0001:
				continue
			var t := ((half.x if normal.x else half.y) - start.dot(normal)) / dot
			if t < 0.0 or t > nearest:
				continue
			var point := start + ray * t
			var along := point.x + half.x if normal.z else point.z + half.y
			var key := Stairs.slot(edge, floori(along / Stairs.BAY))
			if point.y < 0 or point.y > HEIGHT or not Stairs.valid(key, "stairs", item.size):
				continue
			nearest = t
			best = _flight(index, key)
	return best

func _flight(index: int, slot: String) -> Dictionary:
	var item := plot.items[index]
	return {"index": index, "slot": slot, "x": 0, "pose": plot.pose(index) * Stairs.from_slot(slot, item.size),
		"part": item.fittings.get(slot, ""), "id": "plot_%03d" % index}

func _blocker(target: Dictionary) -> String:
	var item := plot.items[target.index]
	if mode not in ["stairs", "plate"] and item.fittings.has(BuildingBlueprint.LINING):
		return "Lined walls can't be changed"
	if mode in ["stairs", "plate"] and BuildingBlueprint.Gable.wanted(item.fittings, item.size):
		return "The pitched roof is in the way"
	if mode == "stairs":
		if target.part:
			var landing := "%s_%s_%s_landing" % [target.id, target.slot.get_slice(":", 0), target.slot.get_slice(":", 1)]
			var access := town.access_blocker(landing)
			if access:
				return access
		else:
			if Stairs.blocks_door(target.slot, item.fittings):
				return "Keep the stairs clear of swinging doors"
			var issue := plot.stair_problem(target.pose)
			if issue:
				return issue
	if not target.part and BuildingBlueprint.wall_width(mode) > 1:
		var face: String = target.slot.get_slice(":", 0)
		if item.fittings.has(Stairs.slot(face, floori(float(target.x) / Stairs.BAY))):
			return "Move the stairs before fitting a door"
		if BuildingBlueprint.wall_anchor(item.fittings, face, target.x) >= 0 or BuildingBlueprint.door_conflict(target.slot, mode, item.fittings):
			return "Clear %d adjacent wall slots first" % target.width
	if target.part == "panel":
		for spec: Dictionary in town.line.catalog.values():
			if spec.get("object_id") == target.id and spec.get("frame_slot") == target.slot and plot.has_brackets(spec):
				return "Remove the shelf brackets inside this panel first"
	for key: String in town.line.bolts:
		if not key.begins_with(target.id + "_"):
			continue
		var part: Dictionary = town.line.catalog[key]
		if part.get("frame_slot", "") == target.slot:
			return "Salvage started on this part. Restart to edit."
		if not part.has("frame_slot") and not target.part:
			return "Frame steel has been cut. Restart to fit parts."
	if target.part:
		return ""
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	query.shape = box
	query.transform = target.pose
	if mode == "stairs":
		box.size = Vector3(5.98, Stairs.RISE - 0.04, Stairs.WIDTH)
		query.transform = query.transform.translated_local(Vector3(0, Stairs.RISE / 2, Stairs.OFFSET + Stairs.WIDTH / 2))
	else:
		box.size = Vector3(target.width - 0.01, 2.98, 0.11)
	query.collision_mask = 7
	for contact: Dictionary in get_world_3d().direct_space_state.intersect_shape(query):
		var part := contact.collider as ScrapComponent
		if not part or part.packed or part.data.object_id != target.id:
			return "Clear the slot or step back"
	return ""

func _physics_process(_delta: float) -> void:
	_stairs.hide()
	_storage.hide()
	_devices.hide()
	if mode in ["device", "shelf"]:
		show()
		_face.hide()
		_door.hide()
		_second_leaf.hide()
		_section.hide()
		if mode == "shelf":
			_storage.aim(_click, REACH)
		else:
			_devices.aim(_click, REACH)
		_click = MOUSE_BUTTON_NONE
		return
	var target := _target()
	visible = not target.is_empty()
	var hint := "Aim up at a roof section" if mode == "plate" else "Aim between the posts of a steel frame"
	var blocker := ""
	if mode == "stairs":
		hint = "Aim at the outside of a 6 m bay   /   R   Reverse"
	if visible:
		global_transform = target.pose
		_face.visible = mode != "stairs"
		_stairs.visible = mode == "stairs"
		if mode == "stairs":
			var flipped: bool = target.part == "stairs_reverse" if target.part else _reverse
			_stairs.scale = Vector3(-1 if flipped else 1, 1, 1)
		var width: int = target.get("width", 1)
		_face.scale.x = width
		_door.visible = width > 1 and not target.part
		_door.position.x = -1 if width == 4 else 0
		_second_leaf.visible = width == 4 and not target.part
		_section.visible = mode == "plate"
		_section.position.x = 1 - target.x % 3
		blocker = _blocker(target)
		var tint := Color("71f4d0")
		if blocker:
			tint = Color("ff6754")
			hint = blocker
		elif target.part:
			tint = Color("ffb04c")
			hint = "Fitted   /   Right-click to remove"
		elif mode == "plate":
			hint = "3 × 3 m section   /   Plate %d of 3" % (target.x % 3 + 1)
		elif mode == "stairs":
			hint = "15 steps to roof level   /   R   Reverse direction"
		elif width > 1:
			hint = "%d × 3 m   /   Wall slots %d–%d" % [width, target.x % 6 + 1, target.x % 6 + width]
		else:
			hint = "1 × 3 m   /   Wall slot %d of 6" % (target.x % 6 + 1)
		_outline.albedo_color = tint
		_fill.albedo_color = Color(tint, 0.12 if target.part else 0.34)
		if not blocker and _click != MOUSE_BUTTON_NONE:
			var remove := _click == MOUSE_BUTTON_RIGHT
			if remove == (target.part != ""):
				_feedback = _change(target, remove)
				_until = Time.get_ticks_msec() + 1050
	_click = MOUSE_BUTTON_NONE
	if not blocker and Time.get_ticks_msec() < _until:
		hint = _feedback
	if hud.fit_hint != hint:
		hud.fit_hint = hint
		hud.queue_redraw()

func _change(target: Dictionary, remove: bool) -> String:
	var item := plot.items[target.index]
	var previous: Dictionary = item.fittings
	item.fittings = previous.duplicate()
	if remove:
		item.fittings.erase(target.slot)
	else:
		item.fittings[target.slot] = "stairs_reverse" if mode == "stairs" and _reverse else mode
	var mounted := {}
	plot.mount(mounted, target.index)
	if not mounted or plot.save(path) != "":
		item.fittings = previous
		return "Could not save this change"
	town.sync_frame(target.id, mounted)
	if mode == "stairs" and item.fittings.has(BuildingBlueprint.LINING):
		ground_changed.emit()
	town.cue.emit("pickup" if remove else "deposit")
	return "Removed and saved" if remove else "Fitted and saved"

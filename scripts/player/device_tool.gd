extends Node3D

const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const GroundGrid := preload("res://scripts/player/ground_grid.gd")

var plot: PlotLayout
var path: String
var town: ScrapTown
var hud: SalvageHUD
var _turn := 0
var _preview: Node3D
var _fill := StandardMaterial3D.new()
var _edge := StandardMaterial3D.new()
var _feedback := ""
var _until := 0

func setup(layout: PlotLayout, filename: String, world: ScrapTown, overlay: SalvageHUD) -> void:
	plot = layout
	path = filename
	town = world
	hud = overlay
	top_level = true
	hide()
	_fill.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hud.device_title = Devices.recipe(Devices.KEYS[0]).title

func handle(event: InputEvent) -> bool:
	var step := 0
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			step = -1
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			step = 1
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_Q: step = -1
			KEY_E: step = 1
			KEY_R:
				_turn = (_turn + 1) % 4
				_until = 0
				return true
	if step == 0:
		return false
	hud.device_index = posmod(hud.device_index + step, Devices.KEYS.size())
	hud.device_title = Devices.recipe(Devices.KEYS[hud.device_index]).title
	hud.queue_redraw()
	_until = 0
	if _preview:
		_preview.queue_free()
		_preview = null
	return true

# Draw the original shells without creating interactive bodies or bolt targets.
func _build_preview(key: String) -> void:
	_preview = Geo.group(self, Vector3.ZERO, "Preview")
	var mounts := {}
	Devices.recipe(key).mount(mounts, "preview", Vector3.ZERO, 0)
	for part: Dictionary in mounts.values():
		var shell := Geo.group(_preview, part.center, part.key)
		shell.basis = part.basis
		ModularObject.build_art(shell, part)
	for mesh: GeometryInstance3D in _preview.find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.material_override = _fill
		if mesh is Label3D:
			mesh.hide()
	for light: Light3D in _preview.find_children("*", "Light3D", true, false):
		light.hide()
	Devices.draw_footprint(_preview, Devices.bounds(key), _edge)
	GroundGrid.add_to(_preview)

func _blocker(device: Dictionary) -> String:
	var issue := plot.floor_problem(device)
	if issue:
		return issue
	var box := Devices.bounds(device.key)
	if not plot.Platform.is_level(plot, plot.floor_pose(device) * box):
		return "Keep it clear of the edge"
	var shape := BoxShape3D.new()
	shape.size = box.size - Vector3(0.01, 0.04, 0.01)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 7
	query.transform = global_transform.translated_local(box.get_center())
	if get_world_3d().direct_space_state.intersect_shape(query, 1):
		return "Clear the space or step back"
	return ""

func aim(click: MouseButton, reach: float) -> void:
	hide()
	var eye := town.player.eyes.global_transform
	var query := PhysicsRayQueryParameters3D.create(eye.origin, eye.origin - eye.basis.z * reach, 3)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var hint := "Aim at the floor inside a frame or out in the yard"
	var part := hit.get("collider") as ScrapComponent
	if part and not part.packed and plot.floor_devices.has(part.data.object_id):
		hint = _existing(part.data.object_id, click)
	elif part and not part.is_deck():
		hint = "Aim at a clear section of floor"
	elif hit and hit.normal.y > 0.99 and absf(hit.position.y - plot.Platform.height_at(plot, hit.position)) < 0.025:
		hint = _floor(hit.position, click)
	if Time.get_ticks_msec() < _until:
		hint = _feedback
	if hud.fit_hint != hint:
		hud.fit_hint = hint
		hud.queue_redraw()

func _floor(point: Vector3, click: MouseButton) -> String:
	var key: String = Devices.KEYS[hud.device_index]
	var device := {"key": key, "turn": _turn, "x": roundi(point.x / plot.SNAP), "z": roundi(point.z / plot.SNAP)}
	if not _preview:
		_build_preview(key)
	global_transform = plot.floor_pose(device)
	show()
	var issue := _blocker(device)
	_edge.albedo_color = Color("ff6754") if issue else Color("71f4d0")
	_fill.albedo_color = Color(_edge.albedo_color, 0.28)
	if issue:
		return issue
	if click == MOUSE_BUTTON_LEFT:
		var number := 1
		while plot.floor_devices.has("device_%d" % number):
			number += 1
		_change("device_%d" % number, device)
		hide()
	return "Floor   /   10 cm grid   /   %d°" % (_turn * 90)

func _existing(id: String, click: MouseButton) -> String:
	for key: String in town.line.bolts:
		if key.begins_with(id + "/"):
			return "Salvage started on this device. Restart to edit."
	var loaded := town.line.loaded_part(id)
	if loaded:
		return town.line.load_blocker(loaded)
	# What the job counted on stays. A thing placed since then may go again.
	if town.line.contract and town.line.job.get("holders", {}).has(id):
		return "Finish the job first: it needs these parts"
	var title := Devices.recipe(plot.floor_devices[id].key).title
	if click == MOUSE_BUTTON_RIGHT:
		_change(id, {})
	return title + "   /   Right-click to remove"

func _change(id: String, device: Dictionary) -> void:
	var previous := plot.floor_devices
	plot.floor_devices = previous.duplicate()
	var mounted := {}
	if device:
		plot.floor_devices[id] = device
		plot.mount_floor(mounted, id, device)
	else:
		plot.floor_devices.erase(id)
	_feedback = plot.save(path)
	_until = Time.get_ticks_msec() + 850
	if _feedback:
		plot.floor_devices = previous
		return
	town.sync_frame(id, mounted)
	town.cue.emit("deposit" if device else "pickup")
	_feedback = "Placed and saved" if device else "Removed and saved"

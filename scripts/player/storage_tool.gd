extends Node3D

const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const Storage := preload("res://scripts/salvage/storage_layout.gd")
const OPTIONS := ["1 m rack", "2 m rack", "Wall bracket", "1 m plate", "2 m plate"]

var plot: PlotLayout
var path: String
var town: ScrapTown
var hud: SalvageHUD
var _index := 0
var _turn := 0
var _preview := Node3D.new()
var _fill := StandardMaterial3D.new()
var _model := ""
var _feedback := ""
var _until := 0
# What stands on the plot, in world space. The layout keeps heights above the ground.
var _rows: Dictionary:
	get: return plot.standing_storage()

func setup(layout: PlotLayout, filename: String, world: ScrapTown, overlay: SalvageHUD) -> void:
	plot = layout
	path = filename
	town = world
	hud = overlay
	top_level = true
	hide()
	add_child(_preview)
	_fill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fill.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_select(0)

func _select(step: int) -> void:
	_index = posmod(_index + step, OPTIONS.size())
	hud.storage_title = "%d / %d    %s" % [_index + 1, OPTIONS.size(), OPTIONS[_index]]
	_until = 0
	hud.queue_redraw()

func handle(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: _select(-1)
			MOUSE_BUTTON_WHEEL_DOWN: _select(1)
			_: return false
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_Q: _select(-1)
			KEY_E: _select(1)
			KEY_R: _turn = (_turn + 1) % 4
			_: return false
	else:
		return false
	return true

func _show_preview(items: Array, blocked: bool) -> void:
	var model := "%s/%d/%d" % [items[0].kind, items[0].width, items.size()]
	if model != _model:
		_model = model
		_preview.queue_free()
		_preview = Geo.group(self, Vector3.ZERO, "Preview")
		for item: Dictionary in items:
			var shell := Geo.group(_preview, Vector3.ZERO, "Steel")
			Storage.Art.build(shell, {"kind": item.kind, "size": Storage.size(item)})
		for mesh: GeometryInstance3D in _preview.find_children("*", "GeometryInstance3D", true, false):
			mesh.material_override = _fill
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in items.size():
		(_preview.get_child(i) as Node3D).global_transform = Storage.pose(items[i])
	_fill.albedo_color = Color(Color("ff6754") if blocked else Color("71f4d0"), 0.62)
	show()

func _clearance(at: Transform3D, size: Vector3, ignore: Array) -> String:
	var area := plot.storage_area(at, size)
	if not Rect2(Vector2.ZERO, Vector2(plot.grid)).encloses(area) or area.intersects(Rect2(plot.reserved)):
		return "Keep storage inside the plot and clear of the factory"
	if plot.overlaps_stairs(area):
		return "Keep the stairs clear"
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = size - Vector3.ONE * 0.006
	query.shape = box
	query.transform = at
	query.collision_mask = 7
	var exclude: Array[RID] = []
	for id: String in ignore:
		if id in town.line.bolts:
			return "This support has been loosened"
		exclude.append(town.parts[id].get_rid())
	query.exclude = exclude
	if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		return "Clear the space or step back"
	return ""

# Existing side frames serve both bays. Aim at an end to extend a run.
func _rack(hit: Dictionary, part: ScrapComponent, width: int) -> Dictionary:
	var gap := width + Storage.POST
	var at := Transform3D(Basis(Vector3.UP, _turn * PI / 2), Vector3.ZERO)
	if part and not part.packed and part.data.kind == "rack_side" and _rows.has(part.id):
		at = part.global_transform
		var side := 1
		for other: Dictionary in _rows.values():
			if other.kind != "rack_side":
				continue
			var offset := at.affine_inverse() * Storage.pose(other).origin
			if absf(offset.z) < 0.002 and offset.x > 0.01 and offset.x <= 2 + Storage.POST + 0.002:
				side = -1
				break
		at = at.translated_local(Vector3.RIGHT * side * gap * 0.5)
	elif hit and not part and hit.normal.y > 0.99 and absf(hit.position.y - plot.Platform.height_at(plot, hit.position)) < 0.01:
		at.origin = hit.position.snapped(Vector3.ONE * 0.1)
		at.origin.y = 1.0 + plot.Platform.height_at(plot, hit.position)
	else:
		return {}
	var items := []
	var ignore := []
	for side: int in [-1, 1]:
		var item := Storage.row("rack_side", at.translated_local(Vector3.RIGHT * side * gap * 0.5))
		var id: Variant = _rows.find_key(item)
		if id == null:
			items.append(item)
		else:
			ignore.append(id)
	var issue := _clearance(at, Vector3(gap + Storage.POST, 2, Storage.DEPTH), ignore)
	if items.is_empty():
		return {"issue": "Both sides already fitted"}
	return {"items": items, "issue": issue, "hint": "Extend rack   /   Shared side" if ignore else "Bare rack   /   R Rotate"}

func _bracket(hit: Dictionary, part: ScrapComponent, origin: Vector3) -> Dictionary:
	if not part or part.packed or part.data.kind != "wall" or not part.data.has("frame_slot") or part.to_local(origin).z >= 0:
		return {}
	var floor_y: float = part.data.origin.y
	var height := clampf(snappedf(hit.position.y - floor_y, 0.1), 0.2, 2.8) + floor_y
	var side := 1 if part.to_local(hit.position).x >= 0 else -1
	var item := Storage.bracket(part.global_transform, side, height)
	if _rows.find_key(item) != null:
		return {"issue": "Bracket already fitted   /   Shared by adjacent plates"}
	var issue := _clearance(Storage.pose(item), Storage.size(item), [])
	for id: String in town.line.bolts:
		if Storage.wall_supports(town.line.catalog[id], item):
			issue = "This panel has been loosened"
	return {"items": [item], "issue": issue, "hint": "Wall bracket   /   Plate height %.1f m" % (height - floor_y)}

# Intersect the open front of a rack even before it has a solid surface.
func _plate(origin: Vector3, ray: Vector3, reach: float, width: int) -> Dictionary:
	var best := {}
	var nearest := INF
	var rows := _rows
	for left: String in rows:
		var a: Dictionary = rows[left]
		if a.kind == "shelf" or left in town.line.bolts:
			continue
		var inverse := Storage.pose(a).affine_inverse()
		var start := inverse * origin
		var direction := inverse.basis * ray
		if absf(direction.z) < 0.001:
			continue
		var front := Storage.DEPTH * 0.5 * signf(start.z)
		var distance := (front - start.z) / direction.z
		if distance < 0 or distance > reach:
			continue
		var point := start + distance * direction
		if point.x < -0.035 or point.x > width + 0.075:
			continue
		var floor_y: float = plot.Platform.height_at(plot, Storage.pose(a).origin)
		var height := clampf(snappedf(point.y + 1.0, 0.1), 0.1, 1.9) + floor_y
		var score := distance
		if a.kind == "bracket":
			height = a.y * 0.001 + Storage.THICKNESS + Storage.ARM * 0.5
			if absf(point.y - 0.11) > 0.55:
				continue
			score += absf(point.y - 0.11)
		elif absf(point.y) > 1:
			continue
		if score >= nearest:
			continue
		for right: String in rows:
			if not Storage.compatible(a, rows[right], width):
				continue
			var item := Storage.plate(rows, left, right, width, height)
			if _rows.find_key(item) != null:
				best = {"issue": "Plate already fitted   /   Right-click the plate to remove"}
				nearest = score
				break
			var issue := _clearance(Storage.pose(item), Storage.size(item), [left, right])
			if a.kind == "bracket" and not Storage.backed(town.line.catalog, item):
				issue = "Fit a panel behind each metre of the shelf"
			best = {"items": [item], "issue": issue, "hint": "%d m plate   /   Height %.1f m" % [width, height - floor_y]}
			nearest = score
			break
	return best

func aim(click: MouseButton, reach: float) -> void:
	var eyes := town.player.eyes
	var origin := eyes.global_position
	var ray := -eyes.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(origin, origin + ray * reach, 3)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var part := hit.get("collider") as ScrapComponent
	var aimed := part != null and not part.packed and plot.storage.has(part.id)
	var hint := "Aim at level ground or at an end frame to extend"
	var target := {}
	if click == MOUSE_BUTTON_RIGHT:
		if aimed:
			_feedback = _remove(part)
			_until = Time.get_ticks_msec() + 1100
	elif aimed and part.data.kind == "shelf":
		hint = part.data.title + "   /   Right-click to remove"
	elif _index < 2:
		target = _rack(hit, part, _index + 1)
	elif _index == 2:
		hint = "Aim at the inside edge of a fitted wall panel"
		target = _bracket(hit, part, origin)
	else:
		hint = "Aim between matching rack sides or two level brackets"
		var limit := minf(reach, origin.distance_to(hit.position) + 0.055) if hit else reach
		target = _plate(origin, ray, limit, _index - 2)
	if target:
		var issue: String = target.issue
		hint = issue if issue else target.hint
		if target.has("items"):
			_show_preview(target.items, not issue.is_empty())
		if click == MOUSE_BUTTON_LEFT and not issue:
			_feedback = _change(target.items, "")
			_until = Time.get_ticks_msec() + 950
			hide()
	elif aimed:
		hint = part.data.title + "   /   Right-click to remove"
	if Time.get_ticks_msec() < _until:
		hint = _feedback
	if hud.fit_hint != hint:
		hud.fit_hint = hint
		hud.queue_redraw()

func _remove(part: ScrapComponent) -> String:
	if part.id in town.line.bolts:
		return "Salvage started on this part. Restart to edit."
	if part.data.get("occupied", false):
		return "Empty this shelf first"
	if not part.data.requires.is_empty():
		return "Remove all attached shelf plates first"
	return _change([], part.id)

func _change(items: Array, remove: String) -> String:
	var previous := plot.storage
	plot.storage = previous.duplicate()
	if remove:
		plot.storage.erase(remove)
	for item: Dictionary in items:
		Storage.add(plot.storage, plot.grounded(item))
	if not Storage.valid(plot.storage) or plot.save(path):
		plot.storage = previous
		return "Could not save this change"
	town.sync_storage(plot.standing_storage())
	town.cue.emit("pickup" if remove else "deposit")
	return "Removed and saved" if remove else "Fitted and saved"

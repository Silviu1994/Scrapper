extends SubViewportContainer

const COMPONENT := preload("res://scenes/salvage/scrap_component.tscn")
const ManualCatalog := preload("res://scripts/ui/manual_catalog.gd")
const FRONT := Vector3(0.66, 0.42, 1)
const REAR := Vector3(-0.66, 0.42, -1)
const AMBER := Color("ffac56")

var view := SubViewport.new()
var _inventory := GameState.new()
var _assembly := Node3D.new()
var _camera := Camera3D.new()
var _bodies: Dictionary[String, ScrapComponent] = {}
var _highlight := StandardMaterial3D.new()
var _marker_material := StandardMaterial3D.new()
var _markers := Node3D.new()
var _bounds := AABB()
var _entry: Dictionary
var _active := -1
var _isolated := false
var _side_index := 0

func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.own_world_3d = true
	view.transparent_bg = true
	view.gui_disable_input = true
	view.physics_object_picking = false
	view.msaa_3d = Viewport.MSAA_2X
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(view)
	view.add_child(_inventory)
	_inventory.set_physics_process(false)
	view.add_child(_assembly)
	view.add_child(_markers)
	view.add_child(_camera)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.current = true
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("dce5ed")
	environment.ambient_light_energy = 0.75
	world.environment = environment
	view.add_child(world)
	_light(Vector3(-48, -32, 0), Color("fff0d6"), 1.5)
	_light(Vector3(38, 156, 0), Color("cde6ff"), 0.83)
	_highlight.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_highlight.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_highlight.albedo_color = Color(AMBER, 0.30)
	_marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker_material.albedo_color = AMBER
	resized.connect(_frame)

func _light(angles: Vector3, color: Color, strength: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = angles
	light.light_color = color
	light.light_energy = strength
	view.add_child(light)

func load_entry(entry: Dictionary) -> void:
	_entry = entry
	for body: ScrapComponent in _bodies.values():
		body.free()
	_bodies.clear()
	var line := _inventory.line
	line.bolts.clear()
	line.catalog = entry.parts
	for id: String in entry.steps:
		var part := COMPONENT.instantiate() as ScrapComponent
		part.collision_layer = 0
		part.collision_mask = 0
		_assembly.add_child(part)
		part.build(id, entry.parts[id], line)
		_bodies[id] = part
	# Art with assembly states follows the private line.
	_inventory.inventory_changed.emit()
	show_step()

func show_step(index := -1, isolated := false) -> void:
	_active = index
	_isolated = isolated
	_side_index = 0
	var line := _inventory.line
	line.bolts.clear()
	for i in range(index):
		var id: String = _entry.steps[i]
		var points: Array[float] = []
		points.resize(_bodies[id].bolts.size())
		points.fill(1.0)
		line.bolts[id] = points
	_inventory.inventory_changed.emit()
	var focus := _active_body()
	var upside_down: bool = focus and not isolated and focus.data.get("underside", false)
	_assembly.basis = Basis(Vector3.RIGHT, PI) if upside_down else Basis.IDENTITY
	_bounds = AABB()
	for i in _entry.steps.size():
		var body := _bodies[_entry.steps[i]]
		body.visible = body == focus if isolated else i >= index
		for mesh: GeometryInstance3D in body.shell.find_children("*", "GeometryInstance3D", true, false):
			mesh.material_overlay = _highlight if body == focus and not isolated else null
		for bolt: Node3D in body.bolts:
			bolt.visible = not isolated
		if body.visible:
			var bounds := _body_bounds(body)
			_bounds = _bounds.merge(bounds) if _bounds.has_volume() else bounds
	_frame()

func _active_body() -> ScrapComponent:
	if _active < 0:
		return null
	return _bodies[_entry.steps[_active]]

func _body_bounds(body: ScrapComponent) -> AABB:
	var size: Vector3 = body.data.size
	return body.global_transform * AABB(-size * 0.5, size)

func has_other_side() -> bool:
	var body := _active_body()
	return body == null or (body.data.get("edge_screws", false) and not _isolated)

func turn_view() -> void:
	_side_index = 1 - _side_index
	_frame()

func approach() -> String:
	var body := _active_body()
	if not body or _isolated:
		return ""
	if body.data.get("underside", false):
		return "Turn over the item while carrying it [ T ], then set it down."
	if body.data.get("edge_screws", false):
		return "Work from the %s and %s edges." % [ManualCatalog.side(body.basis.y).to_lower(),
			ManualCatalog.side(-body.basis.y).to_lower()]
	var side := ManualCatalog.side(body.basis.z)
	return "Approach from %s." % ("above" if side == "Top" else "below" if side == "Underside" else "the " + side.to_lower())

func view_label() -> String:
	var body := _active_body()
	if not body:
		return "Front view" if _side_index == 0 else "Rear view"
	if _isolated:
		return "Isolated part"
	var axis := _direction(body, false)
	return ManualCatalog.side(axis) + (" edge" if body.data.get("edge_screws", false) else " view")

func _direction(body: ScrapComponent, world: bool) -> Vector3:
	var basis := body.global_basis if world else body.basis
	if body.data.get("edge_screws", false):
		return basis.y * (1 if _side_index == 0 else -1)
	return basis.z

func _frame() -> void:
	if not _bounds.has_volume() or not is_inside_tree():
		return
	var focus := _active_body()
	var facing := FRONT if _side_index == 0 else REAR
	var aim := _bounds.get_center()
	var radius := _bounds.size.length() * 0.5
	for marker: Node in _markers.get_children():
		marker.free()
	if focus:
		var normal := _direction(focus, true)
		# A slight oblique angle shows the outline without hiding the sockets.
		facing = normal + Vector3.RIGHT * 0.16 + Vector3.UP * 0.16 + Vector3.BACK * 0.13
		var focus_box := _body_bounds(focus)
		aim = focus_box.get_center() if _isolated else aim.lerp(focus_box.get_center(), 0.68)
		radius = focus_box.size.length() * 0.5 if _isolated else maxf(focus_box.size.length() * 0.61, radius * 0.71)
		if not _isolated:
			_mark_fasteners(focus, normal, radius)
	var aspect := size.x / maxf(size.y, 1.0)
	_camera.size = maxf(0.12, radius * 2.34 / clampf(aspect, 0.3, 1.0))
	_camera.look_at_from_position(aim + facing.normalized() * maxf(2.5, radius * 4.0), aim)

func _mark_fasteners(part: ScrapComponent, normal: Vector3, radius: float) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = maxf(0.012, radius * 0.039)
	mesh.outer_radius = mesh.inner_radius * 1.21
	mesh.rings = 24
	mesh.ring_segments = 8
	for i in part.bolts.size():
		if part.data.get("edge_screws", false) and (part.data.points[i].y > 0) != (_side_index == 0):
			continue
		var mark := MeshInstance3D.new()
		mark.mesh = mesh
		mark.material_override = _marker_material
		_markers.add_child(mark)
		mark.position = part.bolts[i].global_position + normal * 0.018
		var side := normal.cross(Vector3.BACK if absf(normal.z) < 0.9 else Vector3.RIGHT).normalized()
		mark.basis = Basis(side, normal, side.cross(normal)).orthonormalized()

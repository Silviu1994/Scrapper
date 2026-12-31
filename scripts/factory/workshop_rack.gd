class_name WorkshopRack
extends Station

const Slots := preload("res://scripts/factory/workshop_slots.gd")
const Art := preload("res://scripts/factory/workshop_rack_art.gd")
const IRON_HEIGHTS := [0.20, 0.82, 1.44]
# On each shelf, piles of ingots stand side by side, short ends to the aisle.
const IRON_PILES := 6
const IRON_STACK := 3

var iron := false
var _depth := 0
var _previous := ""
var line: ScrapLine
var _stack := MultiMesh.new()
var _carried: Node3D
var _preview: MeshInstance3D
# Where the ingot in hand will go.
var _next: MeshInstance3D
var _slot: Array = []
var _issue := ""

func setup(model: ScrapLine, for_iron: bool, tool: Node3D) -> void:
	line = model
	iron = for_iron
	name = "IronRack" if iron else "ComponentRack"
	title = "Iron ingots" if iron else "Components"
	# Both stand against the far wall. The truck says how far along.
	position.x = 1.94
	rotation.y = -PI / 2
	var heights := PackedFloat32Array(IRON_HEIGHTS if iron else Slots.HEIGHTS)
	Art.build(self, iron, heights)
	if iron:
		_shape(Vector3(Slots.WIDTH + 0.08, 2.38, Slots.FRAME_DEPTH), Vector3(0, 1.19, 0))
		_build_stock(tool)
		line.state.inventory_changed.connect(_refresh)
		_refresh()
	else:
		# Keep the front open so real parts remain individually targetable.
		_shape(Vector3(Slots.WIDTH, 2.2, 0.02), Vector3(0, 1.1, 0.01 - Slots.FRAME_DEPTH * 0.5))
		_shape(Vector3(Slots.WIDTH + 0.08, 0.18, Slots.FRAME_DEPTH), Vector3(0, 2.29, 0))
		for side in [-1, 1]:
			_shape(Vector3(0.04, 2.2, Slots.FRAME_DEPTH), Vector3((Slots.WIDTH * 0.5 + 0.02) * side, 1.1, 0))
		_shape(Vector3(Slots.WIDTH, heights[0], Slots.FRAME_DEPTH + Slots.EXTENSION),
			Vector3(0, heights[0] / 2, Slots.EXTENSION * 0.5))
		for i in range(1, heights.size()):
			_shape(Vector3(Slots.WIDTH, 0.06, Slots.FRAME_DEPTH), Vector3(0, heights[i] - 0.03, 0))
		_preview = Geo.box(self, Vector3.ONE, Vector3.ZERO, "ffffff")
		_preview.material_override = _tint()
		_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_preview.hide()

func _tint() -> StandardMaterial3D:
	var tint := StandardMaterial3D.new()
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.albedo_color = Color("71f4d05a")
	return tint

func _shape(size: Vector3, center: Vector3) -> void:
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	collider.position = center
	add_child(collider)

func _build_stock(tool: Node3D) -> void:
	var bars := MultiMeshInstance3D.new()
	_stack.transform_format = MultiMesh.TRANSFORM_3D
	_stack.mesh = Art.ingot_mesh()
	_stack.instance_count = ScrapLine.SETTINGS.iron_capacity
	# A pile fills upward before the next one begins, from the bottom shelf.
	var per_shelf := IRON_PILES * IRON_STACK
	for i in _stack.instance_count:
		@warning_ignore("integer_division")
		var pile := i % per_shelf / IRON_STACK
		@warning_ignore("integer_division")
		var pos := Vector3((pile - (IRON_PILES - 1) * 0.5) * Art.PILE_PITCH,
			IRON_HEIGHTS[i / per_shelf] + i % IRON_STACK * Art.INGOT_SIZE.y, 0.07)
		_stack.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))
	bars.multimesh = _stack
	add_child(bars)
	_next = Art.ingot(self)
	_next.material_override = _tint()
	_next.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Held low to the right, long side running away from the player.
	_carried = Geo.group(tool, Vector3(0.45, -0.43, -0.94), "CarriedIron")
	_carried.rotation_degrees = Vector3(8, 14, 0)
	var bar := Art.ingot(_carried)
	# It reaches further than the player's body. Draw it in front of walls and racks.
	var close := _stack.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	close.use_z_clip_scale = true
	close.z_clip_scale = 0.5
	bar.material_override = close

func _refresh() -> void:
	_stack.visible_instance_count = line.racked_iron
	_carried.visible = line.held_iron > 0
	_next.visible = line.held_iron > 0 and line.racked_iron < _stack.instance_count
	if _next.visible:
		_next.transform = _stack.get_instance_transform(line.racked_iron)

func status() -> String:
	if iron:
		return "%d / %d ingots" % [line.racked_iron, ScrapLine.SETTINGS.iron_capacity]
	if line.held and line.is_valuable(line.held):
		var width := Slots.span(Slots.size_of(line.catalog[line.held]))
		return "%d U wide  /  %d U" % [width, Slots.COLUMNS]
	return "%d U  ·  %d stored" % [Slots.COLUMNS, line.racked_parts.size()]

func prompt() -> String:
	if iron:
		if line.held_iron:
			if line.racked_iron >= ScrapLine.SETTINGS.iron_capacity:
				return "Rack full   /   Return it to the Smelter"
			return "[ E ]   Stack the ingot"
		if line.hands_full():
			return "Iron only   /   Components opposite"
		if line.racked_iron:
			return "[ E ]   Take an ingot"
		return "Collect iron at the Smelter"
	if line.held_iron:
		return "Iron rack opposite"
	if line.held:
		if _slot.is_empty():
			return _issue if _issue else "Aim inside the rack"
		return "[ E ]  Store %s    •    Wheel  Depth %d U" % [Slots.label(_slot[0]), _slot[2]]
	return "Aim at a stored part to take it" if line.racked_parts else "Bring a loose motor, board or module"

func clear_preview() -> void:
	_preview.hide()
	_slot = []
	_issue = "Aim inside the rack"

# Measure placement reach at the open front. Stop at the first solid hit,
# and leave the front open for targeting individual parts with empty hands.
func placement_hit(origin: Vector3, end: Vector3, hit: Dictionary) -> Dictionary:
	var start := to_local(origin)
	var front := Slots.FRAME_DEPTH * 0.5
	if start.z <= front:
		return hit
	var point: Variant = Plane(Vector3.BACK, front).intersects_segment(start, to_local(hit.get("position", end)))
	if point == null or absf(point.x) > Slots.WIDTH * 0.5 or point.y < 0.14 or point.y > 2.2:
		return hit
	return {"collider": self, "position": to_global(point), "normal": global_basis.z}

func shift_depth(direction: int) -> void:
	if not _slot.is_empty() and line.held:
		var size := Slots.size_of(line.catalog[line.held])
		_depth = clampi(_slot[2] + direction, 0, Slots.max_depth(_slot[0], size))

func aim(hit: Dictionary) -> void:
	clear_preview()
	if not line.held or hit.get("collider") != self:
		return
	if _previous != line.held:
		_previous = line.held
		_depth = 0
	var spec: Dictionary = line.catalog[line.held]
	if not line.is_valuable(line.held):
		_issue = "Only intact components go here"
		return
	var local := to_local(hit.position)
	var row := 0
	for i in range(1, Slots.HEIGHTS.size()):
		if local.y >= Slots.HEIGHTS[i] - 0.061:
			row = i
	var size := Slots.size_of(spec)
	if not Slots.fits(size, row):
		_issue = "Try a lower shelf" if row else "Too large for this rack"
		return
	_slot = Slots.nearest(line.racked_parts, line.catalog, row, local.x, size, _depth)
	if not _slot:
		_issue = _space_hint(row, size)
		return
	_preview.position = Slots.center(_slot, size)
	_preview.scale = size
	_preview.show()
	_issue = ""

func _space_hint(row: int, size: Vector3) -> String:
	var fragmented := false
	for other in Slots.HEIGHTS.size():
		if not Slots.fits(size, other):
			continue
		if row != other and Slots.nearest(line.racked_parts, line.catalog, other, 0.0, size, 0):
			return "Shelf full   /   Try another row"
		fragmented = fragmented or Slots.fragmented(line.racked_parts, line.catalog, other, size)
	if fragmented:
		return "Move small parts to make room"
	return "Rack full"

func store(town: ScrapTown, hit: Dictionary) -> bool:
	aim(hit)
	if _slot.is_empty():
		town.notice.emit(_issue)
		return false
	var id := line.held
	var point := to_global(_preview.position)
	if not line.drop_at(point):
		return false
	line.racked_parts[id] = _slot
	town.place_on_rack(town.parts[id])
	# Only now does it count.
	line.state.inventory_changed.emit()
	clear_preview()
	town.cue.emit("deposit")
	return true

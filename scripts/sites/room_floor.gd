extends RefCounted

# What each room of a house stands on, and the step outside each outer door. Part of the
# ground, like the road: nothing to take, and it stays behind when the house is gone.
const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const TOP := 0.0195 # Just over the ground beams: the floor hides them and only their cut marks show.
const THICK := 0.01
# Lower than the gap under an outer door.
const STEP_TOP := 0.045
const MAT_TOP := 0.055
const STEP_FROM := 0.08 # Metres from the frame line, just behind the door.
const APRON := Vector2(0.9, 1.45) # How much wider than the door, and how far out.
# Light tone, dark tone, and whether it is laid as tiles.
const FINISHES := {
	"boards": ["b98a55", "8f6238", false],
	"painted": ["9fa88a", "87927a", false],
	"kitchen_tiles": ["e2d3ae", "b5694a", true],
	"bath_tiles": ["dfdccb", "7fa39b", true],
}
static var _materials := {}

static func build(parent: Node3D, plot: PlotLayout) -> void:
	var floors := Geo.group(parent, Vector3.ZERO, "RoomFloors")
	for i in plot.items.size():
		var item: Dictionary = plot.items[i]
		var fittings: Dictionary = item.get("fittings", {})
		_doorsteps(floors, plot.pose(i), Vector2(item.size) * BuildingBlueprint.SPACING, fittings)
		if not fittings.has(BuildingBlueprint.LINING):
			continue # A bare frame stands on the yard.
		var house := Geo.group(floors, Vector3.ZERO, "House")
		house.transform = plot.pose(i)
		var span := Vector2(item.size) * BuildingBlueprint.SPACING
		var plan := _plan_of(plot, item.size, fittings)
		if not plan:
			_lay(house, span, Vector2.ZERO, "boards")
			continue
		for entry: Dictionary in plan.rooms:
			var room: Room = entry.room
			var size := Vector2(room.size)
			_lay(house, size, Vector2(entry.at) + size * 0.5 - span * 0.5, room.floor_finish)

# The ground the doorsteps cover, in metres from the plot corner. Grass keeps off it.
static func step_areas(plot: PlotLayout) -> Array[Rect2]:
	var areas: Array[Rect2] = []
	for i in plot.items.size():
		var item: Dictionary = plot.items[i]
		for door: Array in _doors(plot.pose(i), Vector2(item.size) * BuildingBlueprint.SPACING, item.get("fittings", {})):
			var size := Vector2(door[1] + APRON.x, APRON.y)
			var box: AABB = door[0] * AABB(Vector3(-size.x * 0.5, 0, STEP_FROM), Vector3(size.x, 0, size.y))
			areas.append(Rect2(Vector2(box.position.x, box.position.z) - plot.corner(), Vector2(box.size.x, box.size.z)))
	return areas

# [pose, width] of each outer door. Local +Z leads away from the house.
static func _doors(at: Transform3D, span: Vector2, fittings: Dictionary) -> Array:
	var doors := []
	for slot: String in fittings:
		var kind: String = fittings[slot]
		if kind not in ["single_door", "double_door"]:
			continue
		var edge := slot.get_slice(":", 0)
		var width := float(BuildingBlueprint.wall_width(kind))
		var along := slot.get_slice(":", 1).to_int() + width * 0.5
		var middle := Vector3(along - span.x * 0.5, 0, span.y * (0.5 if edge == "front" else -0.5))
		if edge in ["left", "right"]:
			middle = Vector3(span.x * (0.5 if edge == "right" else -0.5), 0, along - span.y * 0.5)
		var yaw: int = {"front": 0, "rear": 180, "left": -90, "right": 90}[edge]
		doors.append([at * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), middle), width])
	return doors

# A paved step with a mat. No collision, so it trips nobody.
static func _doorsteps(parent: Node3D, at: Transform3D, span: Vector2, fittings: Dictionary) -> void:
	for door: Array in _doors(at, span, fittings):
		var width: float = door[1]
		var step := Geo.group(parent, Vector3.ZERO, "Doorstep")
		step.transform = door[0]
		_slab(step, Vector2(width + APRON.x, APRON.y), STEP_FROM, STEP_TOP - 0.015, "6f675c")
		_slab(step, Vector2(width + 0.5, 1.15), STEP_FROM, STEP_TOP, "b3aa9a")
		_slab(step, Vector2(1.0, 0.55), 0.3, MAT_TOP, "4d3a2c")
		_slab(step, Vector2(0.84, 0.39), 0.38, MAT_TOP + 0.001, "8a6a47")
		Geo.batch_static(step)
		for mesh: Node in step.get_children():
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# From the ground up to its top, starting `from` metres out from the frame line.
static func _slab(step: Node3D, size: Vector2, from: float, top: float, paint: String) -> void:
	Geo.box(step, Vector3(size.x, top, size.y), Vector3(0, top * 0.5, from + size.y * 0.5), paint)

# A placed house is saved as a frame with fittings. Its inner walls tell which plan it came from.
static func _plan_of(plot: PlotLayout, size: Vector2i, fittings: Dictionary) -> HousePlan:
	for key: String in plot.recipes:
		var plan := plot.recipes[key].source as HousePlan
		if plan and Vector2i(plan.width, plan.depth) == size and plan.fittings.keys().all(
				func(slot: String) -> bool: return not slot.begins_with("inner:") or fittings.has(slot)):
			return plan
	return null

static func _lay(house: Node3D, size: Vector2, middle: Vector2, finish: String) -> void:
	var slab := Geo.box(house, Vector3(size.x, THICK, size.y), Vector3(middle.x, TOP - THICK * 0.5, middle.y), Geo.DARK)
	slab.material_override = _material(finish)
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _material(finish: String) -> ShaderMaterial:
	if not _materials.has(finish):
		var look: Array = FINISHES[finish]
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://data/materials/floor.gdshader")
		surface.set_shader_parameter("wear", Geo.WEAR)
		surface.set_shader_parameter("light", Color(look[0]))
		surface.set_shader_parameter("dark", Color(look[1]))
		surface.set_shader_parameter("tiles", look[2])
		_materials[finish] = surface
	return _materials[finish]

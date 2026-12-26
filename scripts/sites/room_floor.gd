extends RefCounted

# What each room of a house stands on. Part of the ground, like the road: nothing to take,
# and it stays behind when the house is gone.
const PlotLayout := preload("res://scripts/salvage/plot_layout.gd")
const TOP := 0.0195 # Just over the ground beams: the floor hides them and only their cut marks show.
const THICK := 0.01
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

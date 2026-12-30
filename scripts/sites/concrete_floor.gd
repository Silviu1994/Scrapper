extends RefCounted

# The floor of a loading bay: concrete inside the fence with painted lines for the truck, a darker apron
# round it for the works beyond and a road out through the gate. All of it is only drawn: the desert floor
# below stays the one floor that carries things.
const Layout := preload("res://scripts/factory/truck_layout.gd")
const Art := preload("res://scripts/factory/ramp_art.gd")
const APRON := Rect2(-40, -36, 100, 72) # Round the middle of the bay.
const ROAD := Vector2(22.0, 9.0) # Length past the gate, and width.
const LANE := 4.5 # From the truck's middle to the yellow lines beside it, past its cab steps.
const WALKWAY := 5.9
const YELLOW := "dfa52c"
const WHITE := "e6e0d0"
const DARK := "3b3835"

static func build(yard: Node3D, home_pose: Vector4, map: MapPlan) -> void:
	var bounds := map.boards()
	var mid := map.center.y
	var floor_group := Geo.group(yard, Vector3.ZERO, "YardGround")
	var concrete := _concrete(home_pose, "a7a398", 4.0)
	var inside := Vector3(bounds.size.x, 0.025, bounds.size.y)
	_slab(floor_group, inside, Vector3(bounds.get_center().x, 0, bounds.get_center().y - mid), concrete)
	_slab(floor_group, Vector3(APRON.size.x, 0.016, APRON.size.y),
			Vector3(bounds.get_center().x + APRON.get_center().x, 0, APRON.get_center().y), _concrete(home_pose, "8b857a", 6.0))
	var asphalt := ShaderMaterial.new()
	asphalt.shader = preload("res://data/materials/asphalt.gdshader")
	asphalt.set_shader_parameter("aggregate", preload("res://data/materials/quarry.png"))
	_slab(floor_group, Vector3(ROAD.x, 0.019, ROAD.y), Vector3(bounds.end.x + ROAD.x * 0.5, 0, 0), asphalt)
	_paint(floor_group, map)
	Geo.batch_static(floor_group)
	for node: GeometryInstance3D in floor_group.get_children():
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _concrete(home_pose: Vector4, tone: String, joint: float) -> ShaderMaterial:
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://data/materials/concrete.gdshader")
	finish.set_shader_parameter("aggregate", preload("res://data/materials/quarry.png"))
	finish.set_shader_parameter("tone", Color(tone))
	finish.set_shader_parameter("joint", joint)
	finish.set_shader_parameter("home_pose", home_pose)
	return finish

static func _slab(parent: Node3D, size: Vector3, at: Vector3, finish: Material) -> void:
	Geo.box(parent, size, at, Geo.DARK).material_override = finish

# Lines just over the slab, placed from where the truck stands.
static func _paint(parent: Node3D, map: MapPlan) -> void:
	var bounds := map.boards()
	var ramp_top := map.workshop_pose().origin.x
	var foot := ramp_top - Art.RUN.x
	var gate := bounds.end.x - 1.1
	var put := func(from: Vector2, to: Vector2, color: String) -> void:
		Geo.box(parent, Vector3(absf(to.x - from.x), 0.004, absf(to.y - from.y)),
				Vector3((from.x + to.x) * 0.5, 0.0145, (from.y + to.y) * 0.5), color)
	# The truck's lane, and the line it stops behind before the gate.
	for side: float in [-LANE, LANE]:
		put.call(Vector2(foot, side - 0.07), Vector2(gate, side + 0.07), YELLOW)
	put.call(Vector2(gate - 0.3, -LANE), Vector2(gate, LANE), WHITE)
	# Dashed walkways along both fences.
	var x := bounds.position.x + 0.8
	while x < bounds.end.x - 1.8:
		for side: float in [-WALKWAY, WALKWAY]:
			put.call(Vector2(x, side - 0.05), Vector2(x + 1.0, side + 0.05), WHITE)
		x += 1.8
	# A hatched strip across the bay behind the ramp, where the work floor ends.
	var half := bounds.size.y * 0.5 - 0.3
	var stripes := int(half * 2.0 / 0.55)
	for i in stripes:
		var z := -half + half * 2.0 * i / stripes
		put.call(Vector2(foot - 0.55, z), Vector2(foot - 0.25, z + half * 2.0 / stripes), YELLOW if i % 2 == 0 else DARK)

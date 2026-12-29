extends Node3D

# A test stand in the lift's place: two posts and four arms that carry a vehicle under its chassis,
# never by its wheels, at one of two heights. It moves at once and checks nothing on the way.
const M := preload("res://scripts/vehicles/car_mesh.gd")
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const KEY := "mining_truck"
const POST_X := 1.8 # From the middle of the vehicle to the middle of a post.
const POST_Z := 0.1
const PAD := 0.1 # Thickness of an arm.

var town: ScrapTown
var object_id: String
var height := 0.0
var lift_height: float
var _origin: Vector3
var _arms: Node3D

# Mounts the truck at this place, on the ground, with the stand around it.
static func place(game: Node, id: String, origin: Vector3, yaw: float) -> Node3D:
	var recipe: ModularObject = Devices.recipe(KEY)
	var mounted := {}
	recipe.mount(mounted, id, origin, yaw)
	game.town.sync_frame(id, mounted)
	var stand: Node3D = new()
	game.add_child(stand)
	stand.setup(game.town, id, recipe, Transform3D(Basis(Vector3.UP, yaw), origin))
	return stand

func setup(world: ScrapTown, id: String, recipe: Resource, pose: Transform3D) -> void:
	town = world
	object_id = id
	lift_height = recipe.lift_height
	_origin = pose.origin
	global_transform = pose
	var posts := M.new()
	for side: int in [-1, 1]:
		posts.box("d5832b", Vector3(side * (POST_X - 0.15), 0, POST_Z - 0.2), Vector3(side * (POST_X + 0.15), 2.6, POST_Z + 0.2), 0.03)
		posts.box("3d3f3e", Vector3(side * (POST_X - 0.28), 0, POST_Z - 0.4), Vector3(side * (POST_X + 0.28), 0.05, POST_Z + 0.4), 0.02)
		var body := StaticBody3D.new()
		add_child(body)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.3, 2.6, 0.4)
		shape.shape = box
		shape.position = Vector3(side * POST_X, 1.3, POST_Z)
		body.add_child(shape)
	posts.commit(self)
	_arms = Geo.group(self, Vector3.ZERO, "Arms")
	var arms := M.new()
	for point: Vector3 in recipe.lift_arms:
		var from := Vector2(signf(point.x) * (POST_X - 0.15), POST_Z)
		var to := Vector2(point.x, point.z)
		var across := (to - from).orthogonal().normalized() * 0.07
		arms.prism("3d3f3e", PackedVector2Array([from - across, from + across, to + across, to - across]),
			M.Y, point.y - PAD, point.y - 0.02, 0.012)
		arms.disc(Geo.STEEL, Vector3(point.x, point.y - 0.01, point.z), M.Y, 0.08, 0.02)
	arms.commit(_arms)

# Whatever is still on the vehicle goes up or down with it, unscrewed parts that hang there too.
func set_height(value: float) -> void:
	height = value
	_arms.position.y = value
	for part: ScrapComponent in town.parts.values():
		if part.data.object_id != object_id or part.packed:
			continue
		town.device.relocate(part.data, _origin + Vector3.UP * value, Basis.IDENTITY)
		part.position = part.data.center
		part.force_update_transform()

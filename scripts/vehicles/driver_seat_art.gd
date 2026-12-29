extends RefCounted

# A truck driver's seat on a sprung base bolted to the floor, for any vehicle's cab. It is part of the
# vehicle: solid, and nothing to take apart. The origin is on the floor under it, the sitter faces +Z.
const Cushions := preload("res://scripts/salvage/upholstery_art.gd")
const CLOTH := "33797a"
const PIPING := "e0a240" # The ochre cord along its edges.
const SHELL := "365555"
const POCKET := "b99f7c"
const WIDTH := 0.5
const LEAN := -8.0
# The base, the seat and the back, each a box close around it.
const SOLID := [AABB(Vector3(-0.17, 0, -0.17), Vector3(0.34, 0.37, 0.34)),
	AABB(Vector3(-0.25, 0.37, -0.23), Vector3(WIDTH, 0.15, 0.47)),
	AABB(Vector3(-0.25, 0.52, -0.34), Vector3(WIDTH, 0.74, 0.14))]
static var _finish: ShaderMaterial

static func place(parent: Node3D, at: Vector3, turned: float) -> StaticBody3D:
	var seat := StaticBody3D.new()
	seat.name = "DriverSeat"
	parent.add_child(seat)
	seat.position = at
	seat.rotation_degrees.y = turned
	draw(seat)
	for box: AABB in SOLID:
		var shape := BoxShape3D.new()
		shape.size = box.size
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = box.get_center()
		seat.add_child(collider)
	return seat

# Only the drawing. "bolted" draws the heads on its floor plate; a seat that is taken out has its own.
static func draw(seat: Node3D, bolted := true) -> void:
	_base(seat, bolted)
	_cushions(seat)

# A bolted floor plate, the spring under its rubber gaiter, and the pan with its adjuster.
static func _base(seat: Node3D, bolted: bool) -> void:
	Geo.box(seat, Vector3(0.34, 0.025, 0.34), Vector3(0, 0.0125, 0), Geo.STEEL)
	for x: float in ([-0.135, 0.135] if bolted else []):
		for z: float in [-0.135, 0.135]:
			Geo.drum(seat, 0.018, 0.016, Vector3(x, 0.031, z), Geo.EDGE, Vector3.ZERO, 6)
	Geo.drum(seat, 0.075, 0.3, Vector3(0, 0.175, 0), Geo.DARK, Vector3.ZERO, 16)
	for i in 4:
		Geo.drum(seat, 0.125 - i * 0.008, 0.035, Vector3(0, 0.07 + i * 0.062, 0), Geo.RUBBER, Vector3.ZERO, 20, 0.86)
	Geo.box(seat, Vector3(0.36, 0.03, 0.36), Vector3(0, 0.325, 0), Geo.STEEL)
	Geo.box(seat, Vector3(0.44, 0.05, 0.42), Vector3(0, 0.365, 0), Geo.DARK)
	Geo.box(seat, Vector3(0.02, 0.02, 0.2), Vector3(0.235, 0.345, 0.06), Geo.EDGE)
	Geo.drum(seat, 0.022, 0.05, Vector3(0.235, 0.345, 0.18), PIPING, Vector3(90, 0, 0), 10)

static func _cushions(seat: Node3D) -> void:
	_pad(seat, Vector3(WIDTH, 0.125, 0.47), Vector3(0, 0.452, 0.005), true, 0.0)
	# The hinges that hold the back to the pan.
	for x: float in [-0.247, 0.247]:
		Geo.box(seat, Vector3(0.022, 0.19, 0.07), Vector3(x, 0.465, -0.215), Geo.DARK)
		Geo.drum(seat, 0.028, 0.03, Vector3(x, 0.52, -0.23), Geo.EDGE, Vector3(0, 0, 90), 10)
	# The back leans, with the headrest over it on two posts.
	var back := Geo.group(seat, Vector3(0, 0.52, -0.23), "Back")
	back.rotation_degrees.x = LEAN
	# Its painted shell, with a canvas pocket behind for the maps.
	Geo.rounded_box(back, Vector3(0.4, 0.5, 0.04), Vector3(0, 0.27, -0.06), SHELL, 0.018)
	Geo.rounded_box(back, Vector3(0.3, 0.17, 0.022), Vector3(0, 0.18, -0.085), POCKET, 0.01)
	Geo.box(back, Vector3(0.3, 0.018, 0.026), Vector3(0, 0.265, -0.086), PIPING)
	_pad(back, Vector3(WIDTH - 0.04, 0.54, 0.11), Vector3(0, 0.29, 0), false, 0.0)
	for x: float in [-0.065, 0.065]:
		Geo.drum(back, 0.012, 0.11, Vector3(x, 0.59, -0.012), Geo.EDGE, Vector3.ZERO, 8)
	# A seat pad stood on its edge, so that it has no buttons.
	_pad(back, Vector3(0.28, 0.085, 0.15), Vector3(0, 0.7, 0), true, 90.0)

# The sofa's sewn cushion in the seat's own cloth.
static func _pad(parent: Node3D, size: Vector3, at: Vector3, flat: bool, stood: float) -> void:
	if not _finish:
		_finish = ShaderMaterial.new()
		_finish.shader = Cushions.TWILL
		_finish.set_shader_parameter("wear", Geo.WEAR)
		_finish.set_shader_parameter("cloth", Color(CLOTH))
		_finish.set_shader_parameter("piping", Color(PIPING))
	var pad := Geo.group(parent, at, "Cushion")
	pad.rotation_degrees.x = stood
	Cushions.build(pad, size, flat, false)
	for mesh: MeshInstance3D in pad.get_children():
		mesh.material_override = _finish

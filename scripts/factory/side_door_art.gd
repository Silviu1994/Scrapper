extends RefCounted

# A side door's leaf and the flight of steps under it, in the door's own frame: the origin is the
# outer face of the wall at the floor, at the hinge, and the leaf runs back along -Z.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const Shell := preload("res://scripts/factory/cab_shell.gd")
const THICK := 0.12
const TREADS := 3 # Below the floor; the ground is the last step.
const WOOD := "925635"

# `side` says which way along X is out of the truck.
static func leaf(parent: Node3D, side: int, width: float, height: float) -> void:
	var mid := -width * 0.5
	# A part this far out from the outer face, negative into the cab.
	var out := func(x: float, y: float, z: float) -> Vector3: return Vector3(side * x, y, z)
	var sill: float = Shell.SILL
	Geo.box(parent, Vector3(THICK, sill - 0.02, width), out.call(-THICK * 0.5, sill * 0.5 + 0.01, mid), Finish.IRON)
	for z: float in [-0.06, -width + 0.06]:
		Geo.box(parent, Vector3(THICK, height - sill, 0.12), out.call(-THICK * 0.5, (height + sill) * 0.5 - 0.01, z), Finish.IRON)
	Geo.box(parent, Vector3(THICK, 0.16, width - 0.22), out.call(-THICK * 0.5, height - 0.1, mid), Finish.IRON)
	# The window in it, rubber all round.
	var high := height - 0.18 - sill
	Shell.glass(parent, Vector3(0.02, high, width - 0.22), out.call(-0.05, sill + high * 0.5, mid))
	for y: float in [sill + 0.02, sill + high - 0.02]:
		Geo.box(parent, Vector3(THICK + 0.02, 0.05, width - 0.2), out.call(-THICK * 0.5, y, mid), Geo.RUBBER)
	for z: float in [-0.135, -width + 0.135]:
		Geo.box(parent, Vector3(THICK + 0.02, high, 0.05), out.call(-THICK * 0.5, sill + high * 0.5, z), Geo.RUBBER)
	# Outside: the cream panel with its stripe and handle, and two hinges.
	Finish.plate(parent, Vector3(0.06, 0.98, width - 0.1), out.call(0.02, 0.57, mid), Finish.CREAM, 0.028)
	Geo.box(parent, Vector3(0.016, 0.1, width - 0.2), out.call(0.055, 0.36, mid), Sol.ORANGE)
	Geo.box(parent, Vector3(0.06, 0.07, 0.24), out.call(0.06, 0.95, -width + 0.22), Geo.DARK)
	Geo.box(parent, Vector3(0.035, 0.032, 0.19), out.call(0.1, 0.95, -width + 0.22), Finish.STEEL)
	for y: float in [0.35, 0.85]:
		Geo.drum(parent, 0.03, 0.17, out.call(0.035, y, -0.02), Geo.DARK, Vector3.ZERO, 10)
	# Inside: a cream lining under a wooden sill, an arm rest and the handle.
	Finish.plate(parent, Vector3(0.03, 0.9, width - 0.18), out.call(-THICK - 0.008, 0.55, mid), Finish.CREAM, 0.012)
	Geo.box(parent, Vector3(0.07, 0.05, width - 0.08), out.call(-THICK - 0.02, sill, mid), WOOD)
	Geo.box(parent, Vector3(0.08, 0.07, 0.46), out.call(-THICK - 0.045, 0.76, mid + 0.08), WOOD)
	Geo.box(parent, Vector3(0.05, 0.11, 0.2), out.call(-THICK - 0.025, 0.98, -width + 0.24), Geo.DARK)
	Geo.box(parent, Vector3(0.03, 0.035, 0.17), out.call(-THICK - 0.06, 0.98, -width + 0.24), Finish.STEEL)
	Geo.batch_static(parent)

# The treads and the two rails that carry them, stowed until `place` slides them out.
static func steps(parent: Node3D, side: int, width: float) -> void:
	for i in TREADS:
		var tread := Geo.group(parent, Vector3.ZERO, "Tread%d" % i)
		Geo.box(tread, Vector3(0.34, 0.05, width - 0.06), Vector3(0, -0.025, 0), Finish.STEEL)
		Geo.box(tread, Vector3(0.025, 0.07, width - 0.04), Vector3(side * 0.175, -0.025, 0), Sol.ORANGE)
		for j in 6:
			Geo.box(tread, Vector3(0.28, 0.012, 0.035), Vector3(0, 0.005, (j - 2.5) * 0.15), Geo.DARK)
		Geo.batch_static(tread)
	for end: int in [0, 1]:
		var rail := Geo.box(parent, Vector3.ONE, Vector3.ZERO, Geo.DARK)
		rail.name = "Rail%d" % end
		rail.set_meta("z", -0.02 - end * (width - 0.04))

# `amount` 0 is stowed against the side under the door, 1 the flight down to the ground.
static func place(parent: Node3D, side: int, width: float, amount: float, run: float, drop: float) -> void:
	var rise := drop / (TREADS + 1)
	var last := Vector3.ZERO
	for i in TREADS:
		var stowed := Vector2(0.14 - i * 0.015, -0.2 - i * 0.2)
		var open := Vector2(run * (i + 1) / (TREADS + 1.0), -rise * (i + 1))
		var at := stowed.lerp(open, amount)
		last = Vector3(side * at.x, at.y - 0.02, -width * 0.5)
		(parent.get_node("Tread%d" % i) as Node3D).position = last
	var top := Vector3(side * 0.04, -0.12, 0)
	var along := Vector3(last.x, last.y - 0.04, 0) - top
	for end: int in [0, 1]:
		var rail := parent.get_node("Rail%d" % end) as Node3D
		var z := float(rail.get_meta("z"))
		rail.transform = Transform3D(Basis(Vector3.BACK, atan2(along.y, along.x)), top + along * 0.5 + Vector3(0, 0, z))
		rail.scale = Vector3(along.length(), 0.09, 0.04)

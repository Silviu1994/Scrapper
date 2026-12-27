extends RefCounted

# A company's steel fence: dark posts, light bars the eye passes between and one thin orange line.
# It is art only; the yard holds the collision.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const HEIGHT := 2.0
const BAR_GAP := 0.22
const POST_GAP := 3.0

# One length of fence, with a post at its start and at every few metres. "last" closes it with another.
static func stretch(fence: Node3D, from: Vector3, to: Vector3, last: bool) -> void:
	var run := to - from
	var length := run.length()
	var turn := Basis(Vector3.UP, atan2(run.x, run.z))
	var yaw := Vector3(0, rad_to_deg(atan2(run.x, run.z)), 0)
	var put := func(size: Vector3, along: float, height: float, color: String) -> void:
		Geo.box(fence, size, from + turn * Vector3(0, height, along), color, false, yaw)
	var bays := maxi(1, roundi(length / POST_GAP))
	for i in bays + 1 if last else bays:
		put.call(Vector3(0.1, HEIGHT + 0.08, 0.1), length * i / bays, (HEIGHT + 0.08) * 0.5, Finish.IRON)
	for height: float in [0.2, HEIGHT - 0.08]:
		put.call(Vector3(0.04, 0.05, length), length * 0.5, height, Finish.STEEL)
	put.call(Vector3(0.048, 0.035, length), length * 0.5, HEIGHT - 0.24, Sol.ORANGE)
	var bars := maxi(1, roundi(length / BAR_GAP))
	for i in bars:
		put.call(Vector3(0.022, HEIGHT - 0.12, 0.022), length * (i + 0.5) / bars, HEIGHT * 0.5 + 0.02, Finish.STEEL)

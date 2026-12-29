extends RefCounted

const Sol := preload("res://scripts/salvage/washer_casing.gd")
const CREAM := Sol.Finish.CREAM
const IRON := Sol.Finish.IRON
const STEEL := Sol.Finish.STEEL
const ORANGE := Sol.ORANGE
const COPPER := "c76a37"
const BRASS := "d29a4a"
const INK := "242524"

static func plate(root: Node3D, size: Vector3, pos: Vector3, color: String, radius: float,
		corroded := true) -> MeshInstance3D:
	var mesh := Geo.rounded_box(root, size, pos, color, radius)
	Sol.Finish.metal(mesh, color, 0.0, true, 0.0, corroded and color not in [BRASS, COPPER])
	return mesh

static func cylinder(root: Node3D, radius: float, length: float, pos: Vector3, color: String,
		rotation := Vector3(90, 0, 0), sides := 32, corroded := true) -> void:
	var shell := Geo.drum(root, radius, length, pos, color, rotation, sides)
	# The coating measures local distances. Keep the actual cylinder dimensions
	# instead of replacing this housing with a scaled unit mesh during batching.
	shell.name = "Housing%d" % shell.get_index()
	Sol.Finish.metal(shell, color, 0.0, true, 0.0, corroded and color not in [BRASS, COPPER])

static func tag(root: Node3D, p: Vector3, width: float, code: String) -> void:
	Geo.rounded_box(root, Vector3(width, width * 0.4, width * 0.036), p, CREAM, width * 0.015)
	var print_origin := p + Vector3.BACK * width * 0.024
	Sol.badge(root, print_origin + Vector3.LEFT * width * 0.285, width * 0.35)
	Geo.label(root, code, print_origin + Vector3.RIGHT * width * 0.18, width * 0.17, INK)
